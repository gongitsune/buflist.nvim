# buflist.nvim – Copilot Instructions

Neovim buffer manager plugin written in Lua. Displays a frecency-sorted buffer list in a floating window via nui.nvim.

## Architecture

```
plugin/buflist.lua        ← Neovim loads this automatically; registers :Buflist command
lua/buflist/
  init.lua                ← Public API: setup(), open(). Registers BufEnter autocmd for frecency
  config.lua              ← Defaults + vim.tbl_deep_extend merge. All runtime options live in M.options
  frecency.lua            ← In-memory score table keyed by absolute path, persisted to JSON via plenary
  ui.lua                  ← nui.nvim Popup: renders lines + extmark highlights, handles keymaps
```

**Data flow:**
1. `BufEnter` → `frecency.record(bufnr)` → updates in-memory `_data`, writes JSON to disk
2. `:Buflist` / `M.open()` → `frecency.sort_buffers()` → `ui.open()` mounts Popup → `vim.schedule` renders content

## Runtime dependencies

- **nui.nvim** – `NuiPopup` for the floating window
- **plenary.nvim** – `plenary.path` for frecency JSON persistence
- **snacks.nvim** – `Snacks.bufdelete()` for safe buffer deletion
- **nvim-web-devicons** – optional; cached at `ui.lua` module load time into `_devicons`

## Key conventions

### Config merging
`config.lua` uses `vim.tbl_deep_extend("force", M.defaults, opts)`. When adding new options, always add defaults to `M.defaults` – never read `opts` directly in other modules; always use `config.options`.

### Keymap format
All keymap values in `config.options.keymaps` are **arrays of strings** (e.g., `{ "q", "<Esc>" }`). The `_map(keys, fn)` helper in `ui.lua` accepts both a string and an array, so new keymaps follow the same pattern.

### Line rendering with highlights
`ui.lua` uses an `_append(parts, hls, text, hl_group)` helper that tracks **byte-column** positions for `nvim_buf_add_highlight`. Always use `_append` when adding segments to a display line to keep positions consistent.

### Popup buffer mutability
The popup buffer is kept `modifiable = false` at rest. `_render()` temporarily sets it to `true`, writes lines, then restores `false`. Do **not** set `readonly = true` on the popup buffer – it causes W10 warnings when writing.

### Deferred rendering
`M.open()` calls `popup:mount()` first (frame visible immediately), then defers all `_build_line()` work inside `vim.schedule(...)` so the UI appears before heavy computation runs.

### Frecency scoring
Score formula: `count / (1 + age_in_hours * 0.1)`. Keys in `_data` are **absolute buffer paths** (from `nvim_buf_get_name`). Buffers with empty names are ignored.

### Diagnostic aggregation
Call `vim.diagnostic.get(bufnr)` **once** per buffer and tally counts by `d.severity` in a loop. Never call it once per severity level.
