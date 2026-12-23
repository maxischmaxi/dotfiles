# Max's neovim config

Needs Neovim 0.12+ (`vim.pack`, `vim.lsp.config`); developed against a nightly
build from source (`~/dotfiles/update-nvim.sh`).

## Installation

Symlinked from `~/dotfiles` via `stow .`. Stow runs with `--no-folding`, so
every file is its own symlink: run `stow .` again after adding a file.

On the first start `vim.pack` installs the plugins, builds
telescope-fzf-native, installs the treesitter parsers and mason installs the
language servers and formatters.

### External tools

Not installed by the config itself:

- `rg`, `make`, a C compiler and the `tree-sitter` CLI (telescope, fzf-native,
  parser builds)
- `node` (prettier configs in yaml/js form, most mason language servers)
- `catimg` (image preview in telescope)
- `tofu`, `rustfmt`, `odinfmt` (formatters that are not in mason)
- `~/.config/hypr/scripts/focus-nav.sh` (`SUPER+h/j/k/l` across splits, tmux
  panes and Hyprland windows)
- `ols` at `~/ols/ols` and Odin at `~/Odin/odin`
- `wcag-lsp`
- `cmake-language-server` via
  `uv tool install --python 3.13 --with 'pygls<2' cmake-language-server`.
  Do not install the mason package as well, it shadows this one and crashes.

## Layout

| File                        | Content                                               |
| --------------------------- | ----------------------------------------------------- |
| `init.lua`                  | load order                                            |
| `lua/config/options.lua`    | options, leader, file explorer switch                 |
| `lua/config/pack.lua`       | plugin list, build hooks, `:PackUpdate`               |
| `lua/config/keymaps.lua`    | general keymaps                                       |
| `lua/config/autocmds.lua`   | LSP attach/detach behaviour, eslint fix on save       |
| `lua/config/ui.lua`         | lualine, tokyonight, noice                            |
| `lua/config/explorer.lua`   | netrw / oil                                           |
| `lua/config/editing.lua`    | autopairs, surround, treesj, grug-far, custom modules |
| `lua/config/telescope.lua`  | pickers, loaded on first use                          |
| `lua/config/treesitter.lua` | highlighting, indent, text objects                    |
| `lua/config/parsers.lua`    | list of treesitter parsers                            |
| `lua/config/git.lua`        | gitsigns, fugitive                                    |
| `lua/config/format.lua`     | conform, format on save                               |
| `lua/config/lsp.lua`        | blink.cmp, diagnostics, language servers, mason tools |
| `lua/config/dap.lua`        | debugging, loaded on first use                        |
| `lua/custom/`               | own modules, see [Custom modules](#custom-modules)    |
| `scripts/read-prettier.js`  | reads yaml/js prettier configs for the indent sync    |

## Maintenance

- `:PackUpdate` updates all plugins, `:PackUpdate <name>` a single one. The
  pinned revisions live in `nvim-pack-lock.json`.
- Add a plugin: add its url to `lua/config/pack.lua` and restart.
- Remove a plugin: delete the url and run `:lua vim.pack.del({ "<name>" })`.
- `:TSInstallAll` installs every parser from `lua/config/parsers.lua`.
- Mason tools come from the `servers` table and `ensure_installed` in
  `lua/config/lsp.lua` and are checked once a day. `:MasonToolsInstall` runs
  the check now, `:MasonToolsUpdate` updates them, `:MasonToolsClean` removes
  everything that is not in the config.
- Logs are in `~/.local/state/nvim/logs/`.

## Keymaps

Leader is `<Space>`. `[` and `]` are awkward on a german layout, so "next /
previous" lives on `<leader>{scope}n` / `<leader>{scope}p`.

### General

- `SUPER+h` `SUPER+j` `SUPER+k` `SUPER+l` - move between splits, at the edge on
  to the next tmux pane, then to the next Hyprland window
- `<leader>+` / `<leader>-` - make the window four times as wide / a quarter
  as wide
- `j` / `k` - move by display line when no count is given
- `n` / `N`, `<C-d>` / `<C-u>` - same as built in, but keep the cursor centered
- `<leader>i` - hide search highlights
- `<leader>cn` / `<leader>cp` - next / previous quickfix item
- `gK` - man page for the word under the cursor

### Diagnostics

- `<leader>e` - diagnostic of the current line in a float
- `<leader>dn` / `<leader>dp` - next / previous diagnostic
- `<leader>q` - diagnostics into the location list
- `<leader>sd` - diagnostics picker

### Search (telescope)

- `<leader>sf` - files
- `<leader>sg` - live grep
- `<leader>*` - grep the word under the cursor or the visual selection
- `<leader>/` - fuzzy search in the current buffer
- `<leader><leader>` - open buffers
- `<leader>s.` - recent files
- `<leader>sr` - resume the last picker
- `<leader>ss` / `<leader>sS` - document / workspace symbols
- `<leader>sh` help, `<leader>sk` keymaps, `<leader>sc` commands,
  `<leader>sm` marks, `<leader>sq` quickfix, `<leader>sj` jumplist,
  `<leader>st` all pickers

### Search and replace (grug-far)

- `<leader>sw` - workspace; in visual mode prefilled with the selection
- `<leader>sW` - workspace, prefilled with the word under the cursor
- `<leader>sb` - current buffer only

### LSP

- `K` - hover
- `gd` definition, `gr` references, `gI` implementation, `gy` type definition
- `<leader>rn` - rename
- `<leader>ca` - code actions, with extra "fix all" entries
- `<leader>cl` - run code lens
- `<leader>th` - toggle inlay hints

Neovim's default `grr` / `gri` / `grn` / `gra` / `grt` / `grx` maps are
removed, otherwise `gr` would wait for `timeoutlen`.

### Completion (insert mode)

- `<Tab>` - accept
- `<C-Space>` - open / close the menu
- `<Up>` / `<Down>`, `<C-p>` / `<C-n>` - select
- `<C-e>` - cancel
- `<C-b>` / `<C-f>` - scroll the documentation
- `<C-k>` - signature help

### Git

- `<leader>gg` - fugitive status
- `<leader>gn` / `<leader>gp` - next / previous hunk
- `<leader>gs` / `<leader>gr` - stage / reset the hunk or the visual selection
- `<leader>gS` / `<leader>gR` - stage / reset the buffer
- `<leader>gv` / `<leader>gV` - preview the hunk in a float / inline
- `<leader>gb` - blame the line, `<leader>gB` - toggle inline blame
- `<leader>gd` / `<leader>gD` - diff against the index / against HEAD
- `<leader>gx` - toggle deleted lines
- `ih` - hunk text object
- `<leader>gf` status, `<leader>gc` commits, `<leader>gh` commits of this
  file, `<leader>gt` branches (telescope)

### Editing

- `<leader>m` / `<leader>M` - join or split a code block / split recursively
- `<C-Space>` - select the syntax node under the cursor, again to expand;
  `<C-s>` expands to the next scope, `<M-Space>` shrinks
- `ys` / `ds` / `cs` - add / delete / change surroundings (nvim-surround)
- `<leader>an` / `<leader>ap` - swap the parameter with the next / previous
- `<leader>hw` - toggle highlighting of the word under the cursor
- `f` `F` `t` `T` `;` `,` - see [Custom modules](#custom-modules)

Text objects (`a` = around, `i` = inside):

| Keys        | Object                  |
| ----------- | ----------------------- |
| `af` / `if` | function                |
| `ac` / `ic` | class                   |
| `aa` / `ia` | parameter               |
| `al` / `il` | loop                    |
| `an` / `in` | conditional             |
| `ak` / `ik` | call                    |
| `ao` / `io` | comment                 |
| `a=` / `i=` | assignment              |
| `iL` / `iR` | assignment left / right |

Motions: `<leader>fn` / `<leader>fp` next / previous function start,
`<leader>fN` / `<leader>fP` function end, `<leader>Cn` / `<leader>Cp` class
start.

### Debugging

The debugging plugins are downloaded and loaded on the first of these keys.

- `<F5>` - start / continue
- `<F10>` step over, `<F11>` step into, `<F12>` step out
- `<F9>` or `<leader>b` - toggle breakpoint
- `<leader>B` - conditional breakpoint, `<leader>dl` - log point
- `<leader>db` - breakpoints into the quickfix list
- `<leader>dc` - run to cursor
- `<leader>dR` restart, `<leader>dt` terminate
- `<leader>du` - toggle the UI
- `<leader>dh` - value under the cursor

C, C++, Rust and Odin use codelldb, Go uses delve.

## Formatting

conform formats on save, the formatters per filetype are in
`lua/config/format.lua`. Filetypes without one only get trailing whitespace
trimmed; glsl, just and templ are formatted by their language server.
Terraform and HCL use `tofu fmt`.

JavaScript and TypeScript files also get `eslint --fix` on save. The write
waits at most one second for the server.

## Custom modules

- `char_jump` - `f` / `F` / `t` / `T` search the visible window instead of the
  line and highlight every match. The same key or `;` jumps on, the
  opposite-case key or `,` goes back.
- `fix_all` - adds "fix all" entries to `<leader>ca` for diagnostics that
  occur more than once in the buffer.
- `auto_set_tabstop` - takes `tabWidth` / `useTabs` from the project's
  prettier config; without one: width 4, spaces.
- `csv_columns` - one color per column in csv/tsv files. `:CsvColumns`
  toggles it, `:CsvDelimiter [char]` shows or sets the delimiter.
- `word_highlight` - highlights every occurrence of the word under the cursor
  (`<leader>hw`).

## File explorer

The backend is a one-line switch in `lua/config/options.lua`:

```lua
vim.g.file_explorer = "netrw"  -- or "oil"
```

`netrw` is built in, `oil` pulls oil.nvim back in (`lua/config/pack.lua` only
downloads it for that value). Restart nvim after changing it; both backends
live in `lua/config/explorer.lua` and both bind `<C-b>`.

### netrw keys

Config-specific:

- `<C-b>` - open the current file's directory, cursor on the file you came from
- `<C-b>` / `<C-c>` - back to the file you came from (inside netrw)
- `=` - refresh the listing
- `g?` - the full netrw map reference (`:h netrw-quickmap`)

Built into netrw:

- `<CR>` enter directory / open file, `o` horizontal split, `v` vertical split,
  `t` new tab, `p` preview, `P` open in the previously used window
- `-` up one directory, `u` / `U` back / forward through visited directories
- `%` new file, `d` new directory, `R` rename, `D` delete
- `mf` mark file, `mt` set target directory, `mc` copy marked, `mm` move marked,
  `mu` unmark all, `mx` run a shell command on marked files
- `i` cycle thin/long/wide/tree listing, `s` sort by name/time/size, `r` reverse
- `gh` toggle dot-files, `a` cycle show/hide the hide-list
- `x` open with the system handler, `qf` file info, `mb` / `gb` bookmarks
