--- Floating window UI for buflist using nui.nvim.

local Popup = require("nui.popup")
local event = require("nui.utils.autocmd").event

local config   = require("buflist.config")
local frecency = require("buflist.frecency")

-- Link highlight groups to built-in groups so they follow the colorscheme.
vim.api.nvim_set_hl(0, "BuflistModified", { link = "DiagnosticWarn", default = true })

-- Cache devicons at module load time (nil if not installed).
local _devicons = (function()
  local ok, m = pcall(require, "nvim-web-devicons")
  return ok and m or nil
end)()

local M = {}

local ns = vim.api.nvim_create_namespace("buflist")

--- Collect valid, listed buffers sorted by frecency.
local function _listed_buffers()
  local bufs = vim.tbl_filter(function(b)
    return vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted
  end, vim.api.nvim_list_bufs())
  return frecency.sort_buffers(bufs)
end

--- Append a text segment to a line being built, optionally recording a highlight.
--- @param parts     string[]  accumulated string parts
--- @param hls       table[]   accumulated {col_start, col_end, hl_group}
--- @param text      string
--- @param hl_group  string|nil
local function _append(parts, hls, text, hl_group)
  local col_start = 0
  for _, p in ipairs(parts) do col_start = col_start + #p end
  table.insert(parts, text)
  if hl_group and hl_group ~= "" then
    table.insert(hls, { col_start, col_start + #text, hl_group })
  end
end

--- Build a single display line and its highlight specs for one buffer.
--- @return string, table[]
local function _build_line(bufnr)
  local opts  = config.options
  local parts = {}
  local hls   = {}
  local name  = vim.api.nvim_buf_get_name(bufnr)

  -- File icon (requires nvim-web-devicons).
  if _devicons and name ~= "" then
    local fname    = vim.fn.fnamemodify(name, ":t")
    local ext      = vim.fn.fnamemodify(name, ":e")
    local icon, hl = _devicons.get_icon(fname, ext, { default = true })
    _append(parts, hls, icon .. " ", hl)
  else
    _append(parts, hls, "  ", nil)
  end

  -- Filename (relative path or fallback).
  local display = name == "" and ("[No Name] (" .. bufnr .. ")")
                              or vim.fn.fnamemodify(name, ":~:.")
  _append(parts, hls, display, nil)

  -- Padding before decorators.
  _append(parts, hls, "  ", nil)

  -- Modified indicator.
  if vim.bo[bufnr].modified then
    _append(parts, hls, opts.icons.modified .. " ", "BuflistModified")
  end

  -- LSP/diagnostic counts (single call per buffer, then tally by severity).
  local diag_icons = opts.icons.diagnostic
  local sev        = vim.diagnostic.severity
  local diag_map   = {
    [sev.ERROR] = { diag_icons.error, "DiagnosticError" },
    [sev.WARN]  = { diag_icons.warn,  "DiagnosticWarn"  },
    [sev.INFO]  = { diag_icons.info,  "DiagnosticInfo"  },
    [sev.HINT]  = { diag_icons.hint,  "DiagnosticHint"  },
  }
  local counts = {}
  for _, d in ipairs(vim.diagnostic.get(bufnr)) do
    counts[d.severity] = (counts[d.severity] or 0) + 1
  end
  for _, s in ipairs({ sev.ERROR, sev.WARN, sev.INFO, sev.HINT }) do
    local n = counts[s]
    if n and n > 0 then
      local entry = diag_map[s]
      _append(parts, hls, entry[1] .. n .. " ", entry[2])
    end
  end

  return table.concat(parts), hls
end

--- Open the buflist popup.
function M.open()
  local opts = config.options
  local km   = opts.keymaps

  local bufnrs = _listed_buffers()
  if #bufnrs == 0 then
    vim.notify("[buflist] No listed buffers.", vim.log.levels.INFO)
    return
  end

  local idx_map = {} -- line index (1-based) → bufnr
  for i, bufnr in ipairs(bufnrs) do
    idx_map[i] = bufnr
  end

  local popup = Popup({
    enter     = true,
    focusable = true,
    border    = {
      style = opts.border,
      text  = { top = " Buffers ", top_align = "center" },
    },
    position = "50%",
    size     = { width = opts.width, height = math.min(#bufnrs, opts.height) },
    buf_options = {
      modifiable = false,
      filetype   = "buflist",
    },
    win_options = {
      cursorline = true,
      number     = true,
    },
  })

  popup:mount()

  -- ── Rendering ────────────────────────────────────────────────────────────

  local lines   = {}
  local all_hls = {}

  local function _render()
    vim.api.nvim_buf_set_option(popup.bufnr, "modifiable", true)
    vim.api.nvim_buf_set_lines(popup.bufnr, 0, -1, false, lines)
    vim.api.nvim_buf_set_option(popup.bufnr, "modifiable", false)
    vim.api.nvim_buf_clear_namespace(popup.bufnr, ns, 0, -1)
    for i, row_hls in ipairs(all_hls) do
      for _, hl in ipairs(row_hls) do
        vim.api.nvim_buf_add_highlight(popup.bufnr, ns, hl[3], i - 1, hl[1], hl[2])
      end
    end
  end

  -- Mount popup first so the frame appears immediately, then build
  -- and render content on the next event-loop tick.
  vim.schedule(function()
    if not vim.api.nvim_win_is_valid(popup.winid) then return end
    for i, bufnr in ipairs(idx_map) do
      local line, hls = _build_line(bufnr)
      lines[i]   = line
      all_hls[i] = hls
    end
    _render()
  end)

  -- ── Helpers ───────────────────────────────────────────────────────────────

  local function _current()
    local row = vim.api.nvim_win_get_cursor(popup.winid)[1]
    return idx_map[row], row
  end

  local function _refresh()
    lines   = {}
    all_hls = {}
    for i, bufnr in ipairs(idx_map) do
      local line, hls = _build_line(bufnr)
      lines[i]   = line
      all_hls[i] = hls
    end
    _render()
    local row = vim.api.nvim_win_get_cursor(popup.winid)[1]
    vim.api.nvim_win_set_cursor(popup.winid, { math.min(row, math.max(1, #idx_map)), 0 })
  end

  -- ── Keymaps ───────────────────────────────────────────────────────────────

  local function _map(keys, fn)
    if type(keys) == "string" then keys = { keys } end
    for _, k in ipairs(keys) do
      popup:map("n", k, fn, { noremap = true })
    end
  end

  _map(km.open, function()
    local bufnr = _current()
    popup:unmount()
    if bufnr and vim.api.nvim_buf_is_valid(bufnr) then
      vim.api.nvim_set_current_buf(bufnr)
    end
  end)

  _map(km.delete, function()
    local bufnr, row = _current()
    if not bufnr then return end
    local ok, err = pcall(Snacks.bufdelete, bufnr)
    if not ok then
      vim.notify("[buflist] " .. tostring(err), vim.log.levels.WARN)
      return
    end
    table.remove(idx_map, row)
    if #idx_map == 0 then
      popup:unmount()
    else
      _refresh()
    end
  end)

  _map(km.quit, function() popup:unmount() end)

  popup:on(event.BufLeave, function()
    popup:unmount()
  end)
end

return M

