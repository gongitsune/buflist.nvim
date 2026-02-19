--- Frecency tracking for buflist.
--- Score = count * recency_factor, where recency_factor decays over time.
--- Data is persisted to disk via plenary so it survives Neovim restarts.

local Path = require("plenary.path")

local M = {}

-- { [absolute_path] = { count = N, last_access = unix_timestamp } }
local _data = {}

local function _data_path()
  return vim.fn.stdpath("data") .. "/buflist_frecency.json"
end

local function _load()
  local p = Path:new(_data_path())
  if p:exists() then
    local ok, decoded = pcall(vim.json.decode, p:read())
    if ok and type(decoded) == "table" then
      _data = decoded
    end
  end
end

local function _save()
  local p = Path:new(_data_path())
  p:write(vim.json.encode(_data), "w")
end

--- Record an access for a buffer (identified by its absolute path).
function M.record(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" then return end
  if not _data[name] then
    _data[name] = { count = 0, last_access = 0 }
  end
  _data[name].count = _data[name].count + 1
  _data[name].last_access = os.time()
  _save()
end

--- Compute the frecency score for a buffer path.
--- Score decays with age: score = count / (1 + age_in_hours * 0.1)
function M.score(name)
  local d = _data[name]
  if not d or d.count == 0 then return 0 end
  local age_hours = (os.time() - d.last_access) / 3600
  return d.count / (1 + age_hours * 0.1)
end

--- Sort a list of bufnrs by frecency score (highest first).
function M.sort_buffers(bufnrs)
  table.sort(bufnrs, function(a, b)
    local na = vim.api.nvim_buf_get_name(a)
    local nb = vim.api.nvim_buf_get_name(b)
    return M.score(na) > M.score(nb)
  end)
  return bufnrs
end

-- Load persisted data on module require.
_load()

return M
