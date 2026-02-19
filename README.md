# buflist.nvim

oil.nvim ライクなバッファ管理プラグインです。フローティングウィンドウにバッファ一覧を表示し、**frecency**（頻度 × 最近のアクセス）順に並べます。バッファの削除・移動をキーマップだけで行えます。

## 機能

- フローティングウィンドウにバッファ一覧を表示
- **frecency** スコアで自動ソート（よく使うバッファが上位に）
- `<CR>` でカーソル下のバッファに移動
- `d` でカーソル下のバッファを即座に削除
- nvim-web-devicons によるファイルアイコン表示
- 未保存バッファに `●` インジケーター表示
- LSP 診断（エラー `✗`・警告 `⚠`・情報 `ℹ`・ヒント `󰌶`）のカウント表示
- frecency データは `stdpath("data")/buflist_frecency.json` に永続化

## 依存プラグイン

- [nui.nvim](https://github.com/MunifTanjim/nui.nvim)
- [plenary.nvim](https://github.com/nvim-lua/plenary.nvim)
- [snacks.nvim](https://github.com/folke/snacks.nvim)
- [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons)（アイコン表示、任意）

## インストール

### lazy.nvim

```lua
{
  "yourname/buflist.nvim",
  dependencies = {
    "MunifTanjim/nui.nvim",
    "nvim-lua/plenary.nvim",
  },
  config = function()
    require("buflist").setup()
    vim.keymap.set("n", "<leader>b", require("buflist").open, { desc = "Buflist" })
  end,
}
```

## 設定

`setup()` にテーブルを渡すとデフォルト値を上書きできます。

```lua
require("buflist").setup({
  width  = 80,
  height = 20,
  border = "rounded",
  keymaps = {
    open   = { "<CR>" },        -- バッファを開く
    delete = { "d" },           -- バッファをその場で削除
    quit   = { "q", "<Esc>" },  -- 閉じる
  },
})
```

## 使い方

| キー          | 動作                                               |
| ------------- | -------------------------------------------------- |
| `<CR>`        | カーソル下のバッファに移動してポップアップを閉じる |
| `d`           | カーソル下のバッファを即座に削除                   |
| `q` / `<Esc>` | ポップアップを閉じる                               |

## ユーザーコマンド

```
:Buflist
```
