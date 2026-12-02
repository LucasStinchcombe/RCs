-- Neovim config (~/.config/nvim -> ~/RCs/rcfiles/nvim)
--
-- How this relates to rcfiles/vimrc
-- ---------------------------------
-- Load order:
--   1. Plugins are registered with vim.pack (Plugins section).
--   2. rcfiles/vimrc is sourced. Everything in it applies to Neovim too
--      (options, mappings, functions, folding, UltiSnips settings), except the
--      parts wrapped in `if !has('nvim')`: the Vundle block and the ,a ,z ,f
--      mappings for ALE, CtrlP and NERDTree.
--   3. The rest of this file supplies Neovim replacements for those Vim-only
--      parts, plus a few Neovim-only extras.
--
-- Comment tags, for checking this file against the vimrc:
--   vimrc: <section> > <setting>
--            The vimrc fold section (the name before its {{{) and the setting
--            this code replaces or mirrors.
--   SYNC     A value copied from the vimrc. Change both together; the vimrc
--            copy is tagged SYNC as well.
--   DIFFERS  A known, deliberate difference from what Vim does.
--   NVIM     Neovim-only; there is nothing to compare in the vimrc.
-- List them with: grep -n 'SYNC\|DIFFERS' rcfiles/nvim/init.lua rcfiles/vimrc

-- Plugins {{{
-- vimrc: Vundle > Plugin list. Each Vim plugin and what Neovim uses instead:
--   VundleVim/Vundle.vim      -> vim.pack, built in (0.12+)
--   scrooloose/nerdtree       -> nvim-tree.lua                (File tree)
--   ctrlpvim/ctrlp.vim        -> built-in :find, no plugin    (Fuzzy file finder)
--   dense-analysis/ale        -> built-in LSP + nvim-lspconfig (LSP and diagnostics)
--   vim-airline/vim-airline   -> lualine.nvim                 (UI)
--   sbl/scvim                 -> scnvim                       (SuperCollider)
--   SirVer/ultisnips          -> same plugin                  (added just below)
--   honza/vim-snippets        -> same plugin                  (added just below)
--   tidalcycles/vim-tidal     -> same plugin                  (Tidal)
--   cespare/vim-toml, chr4/nginx.vim, hashivim/vim-terraform
--                             -> nothing: Neovim's runtime has these filetypes
-- DIFFERS: copilot.vim is installed for Vim only (~/.vim/pack), so the
--   vimrc's `g:copilot_enabled` (Windows and Tabs) does nothing here.
-- SYNC: when adding a plugin to the Vundle list, add it (or its Neovim
--   equivalent) here too.
--
-- Plugins are registered before the vimrc is sourced because the vimrc runs
-- `filetype plugin indent on`; plugins added after that never get their
-- ftdetect scripts read (e.g. vim-tidal's *.tidal detection).
-- Versions are pinned in nvim-pack-lock.json next to this file; commit it.
-- Update: :lua vim.pack.update()    Remove: :lua vim.pack.del({ 'name' })
vim.pack.add({
  'https://github.com/nvim-lualine/lualine.nvim',
  'https://github.com/nvim-tree/nvim-tree.lua',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/davidgranstrom/scnvim',
  'https://github.com/tidalcycles/vim-tidal',
})

-- UltiSnips. No Lua snippet engine reads UltiSnips files, so both editors use it.
-- vimrc: UltiSnips > the <Tab>/<S-Tab> triggers and g:tex_flavor are set in the
--   vimrc and shared, so nothing is repeated here.
-- Snippet files: Vim reads ~/.vim/UltiSnips (linked by bootstrap/ultisnips.sh);
--   Neovim reads ./UltiSnips, a symlink in this dir. Both are ~/RCs/UltiSnips.
-- DIFFERS: Neovim needs the pynvim package (Vim uses its built-in +python3).
--   Without it, Neovim runs with no snippets and prints a warning.
--   has('python3') can't be used to check: Fedora's sysinit.vim sets
--   python3_host_prog, which makes it report 1 even when pynvim is missing.
-- DIFFERS: vimrc: Basics > `,s` re-sources the config and then calls
--   UltiSnips#RefreshSnippets(); the second part errors here while UltiSnips
--   is disabled.
local py = vim.fn.expand(vim.g.python3_host_prog or 'python3')
local has_pynvim = vim.fn.executable(py) == 1
  and vim.system({ py, '-c', 'import importlib.util as u, sys; sys.exit(u.find_spec("pynvim") is None)' }):wait().code == 0
if has_pynvim then
  vim.pack.add({ 'https://github.com/SirVer/ultisnips', 'https://github.com/honza/vim-snippets' })
else
  vim.notify('UltiSnips disabled: no Python provider (dnf install python3-neovim)', vim.log.levels.WARN)
end
-- }}}

-- Shared vimrc {{{
-- This sets mapleader to ',' (vimrc: Leader), so every <leader> mapping in this
-- file must come after this line.
-- It's found through this dir's real path, not ~/.vimrc, so it also works
-- before bootstrap/vimrc.sh has created ~/.vimrc.
-- The colorscheme (see UI) loads first, so the vimrc's `highlight` tweaks land
-- on top of it. Loaded after the vimrc, it would wipe them.
vim.cmd.colorscheme('vim')
vim.cmd.source(vim.fs.dirname(vim.fn.resolve(vim.fn.stdpath('config'))) .. '/vimrc')
-- }}}

-- UI {{{
-- Colours: the built-in `vim` colorscheme, which is Vim's own classic default
-- colours (yellow, cyan, pink, magenta, green and orange on the terminal's
-- background), toned down by `punch` below, with the vimrc's colour tweaks on
-- top. It's loaded in Shared vimrc above, just before the vimrc. To try
-- others live: `:colorscheme <Tab>`; to keep one, change the name there.
-- Built-ins from calmest to punchiest: default, habamax, lunaperche, sorbet,
-- slate, retrobox, vim, wildcharm.
-- SYNC: Vim has no :colorscheme either, so both editors use Vim's default
--   colours (the hues match; Neovim's are less saturated).
-- vimrc: UI Config > `background=dark`, `highlight Comment/Search/IncSearch/
--          TrailingSpace`;
--        Tabs and Spaces > `highlight Tabs`;
--        Windows and Tabs > `highlight DiffAdd/DiffDelete/DiffChange/DiffText/
--          Directory`.
-- NVIM: 24-bit colour (kept from the old nvimrc). The vimrc doesn't set it, so
--   Vim draws with each highlight's cterm colours and Neovim with its gui ones.
-- DIFFERS: as a result, where the vimrc gives only cterm colours Neovim
--   ignores them: Search keeps the colorscheme's black on yellow (grey on
--   blue in Vim), and Tabs gets a gui
--   colour below. Where both are given they don't always agree: the Diff
--   groups are bold green on dark blue in Vim (cterm) but red in Neovim
--   (guibg=Red).
vim.o.termguicolors = true

-- TrailingSpace and Tabs. The matching itself (`2match TrailingSpace`,
-- `match Tabs`) comes from the vimrc's BufWinEnter autocmds; only colours are
-- set here. Tabs gets #444444, the same grey as cterm 238, because the vimrc
-- gives it no gui colour. Both are re-applied after any :colorscheme, which
-- wipes user-defined groups.
-- SYNC: the colours (red; cterm 238).
-- `punch` sets how saturated the `vim` colorscheme's syntax colours are:
-- 1 is as in Vim, 0 is grey. Each colour keeps its brightness.
local punch = 0.8
local function tone(rgb)
  local r, g, b = bit.rshift(rgb, 16), bit.band(bit.rshift(rgb, 8), 0xff), bit.band(rgb, 0xff)
  local y = 0.299 * r + 0.587 * g + 0.114 * b
  local function mix(c) return math.floor(y + punch * (c - y) + 0.5) end
  return mix(r) * 0x10000 + mix(g) * 0x100 + mix(b)
end
local function user_highlights()
  vim.api.nvim_set_hl(0, 'TrailingSpace', { ctermbg = 'red', bg = 'red' })
  vim.api.nvim_set_hl(0, 'Tabs', { ctermbg = 238, bg = '#444444' })
  if vim.g.colors_name == 'vim' then
    for _, name in ipairs({ 'Constant', 'Special', 'Identifier', 'Statement', 'PreProc', 'Type' }) do
      local hl = vim.api.nvim_get_hl(0, { name = name })
      if hl.fg then
        hl.fg = tone(hl.fg)
        vim.api.nvim_set_hl(0, name, hl)
      end
    end
  end
end
user_highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('user_highlights', { clear = true }),
  callback = user_highlights,
})

-- Statusline. vimrc: Vundle > vim-airline (the vimrc has no airline settings).
-- ASCII only (no icon font), in keeping with the vimrc's ASCII NERDTree arrows.
require('lualine').setup({
  options = {
    theme = 'auto', -- colours taken from the current colorscheme
    icons_enabled = false,
    component_separators = '|',
    section_separators = '',
  },
})
-- }}}

-- File tree {{{
-- vimrc: nerdTree > `,f` NERDTreeToggle, NERDTreeDirArrow*, NERDTreeIgnore.
-- SYNC: arrows '+' (closed) and '~' (open) = NERDTreeDirArrowExpandable and
--   NERDTreeDirArrowCollapsible.
-- SYNC: filters.custom = NERDTreeIgnore (the same names, in Lua strings,
--   hence the doubled backslashes).
-- DIFFERS: every pattern here ends in $. The vimrc's '\.fls', '\.blg' and
--   '\.bbl' don't, so NERDTree also hides names like foo.bbl.bak.
-- DIFFERS: '^\\.git$' is extra. NERDTree hides every dotfile by default;
--   nvim-tree shows them, so only .git is hidden.
-- git_ignored = false shows gitignored files, as NERDTree does.
-- NERDTree's open keys, added on top of nvim-tree's defaults (`g?` lists them):
--   i  horizontal split    (nvim-tree: <C-x>)
--   s  vertical split      (nvim-tree: <C-v>; replaces its `s` = system open)
--   t  new tab             (nvim-tree: <C-t>)
--   go preview, keeping the cursor in the tree (nvim-tree: <Tab>)
-- The splits open next to the last window you used, as in NERDTree, rather
-- than nvim-tree's default of asking which window to split.
-- DIFFERS: NERDTree's other keys aren't copied, and nvim-tree uses some of
--   them for file operations, e.g. `x` cut, `p` paste, `u` rename, `m` mark.
local function tree_on_attach(bufnr)
  local api = require('nvim-tree.api')
  api.map.on_attach.default(bufnr)
  local function map(lhs, fn, desc)
    vim.keymap.set('n', lhs, fn, { buffer = bufnr, nowait = true, silent = true, desc = 'nvim-tree: ' .. desc })
  end
  map('i', api.node.open.horizontal_no_picker, 'Open: Horizontal Split')
  map('s', api.node.open.vertical_no_picker, 'Open: Vertical Split')
  map('t', api.node.open.tab, 'Open: New Tab')
  map('go', api.node.open.preview_no_picker, 'Open Preview')
end

require('nvim-tree').setup({
  on_attach = tree_on_attach,
  renderer = {
    icons = {
      show = { file = false, folder = false, folder_arrow = true, git = false },
      glyphs = { folder = { arrow_closed = '+', arrow_open = '~' } },
    },
  },
  filters = {
    git_ignored = false,
    custom = { '^\\.git$', '\\.pdf$', '\\.aux$', '\\.axp$', '\\.fdb_latexmk$', '\\.fls$', '\\.blg$', '\\.bbl$' },
  },
})
vim.keymap.set('n', '<leader>f', '<Cmd>NvimTreeToggle<CR>', { silent = true })
-- }}}

-- Fuzzy file finder {{{
-- vimrc: UI Config > `,z` CtrlP; nerdTree > g:ctrlp_custom_ignore;
--        Tabs and Spaces > wildignore; Utils > `set path+=**`.
-- CtrlP is replaced by Neovim's own :find. `findfunc` lists files with
-- ripgrep, and command-line autocompletion shows the matches as you type.
-- `,z` opens `:find `; <Tab>/<S-Tab> pick a match, <CR> opens it.
-- SYNC: `ignore` = the ctrlp_custom_ignore extensions plus the wildignore
--   directories (node_modules, venv).
-- DIFFERS: ripgrep also skips anything listed in .gitignore; CtrlP doesn't.
--   Both skip hidden files.
-- DIFFERS: if rg isn't installed, :find falls back to the vimrc's `path+=**`
--   and wildignore, with no popup.
if vim.fn.executable('rg') == 1 then
  local ignore = {
    'node_modules', 'venv',
    '*.aux', '*.log', '*.toc', '*.bbl', '*.blg', '*.out', '*.fdb_latexmk', '*.fls', '*.pdf',
  }
  local files -- cached for one :find, cleared when the command line closes
  function _G.RgFind(arg, _)
    if not files then
      local cmd = { 'rg', '--files' }
      for _, glob in ipairs(ignore) do
        vim.list_extend(cmd, { '--glob', '!' .. glob })
      end
      files = vim.fn.systemlist(cmd)
    end
    return arg == '' and files or vim.fn.matchfuzzy(files, arg)
  end
  vim.o.findfunc = 'v:lua.RgFind'

  -- The popup only opens for :find. 'wildmode' is changed while a :find is
  -- being typed and restored afterwards, so <Tab> completion in other
  -- commands behaves as before (the vimrc doesn't set 'wildmode').
  local find_group = vim.api.nvim_create_augroup('user_find', { clear = true })
  local saved_wildmode
  vim.api.nvim_create_autocmd('CmdlineChanged', {
    group = find_group,
    pattern = ':',
    callback = function()
      if not vim.fn.getcmdline():match('^%s*fin?d?!?%s') then return end
      if not saved_wildmode then
        saved_wildmode = vim.o.wildmode
        vim.o.wildmode = 'noselect:lastused,full'
      end
      vim.fn.wildtrigger()
    end,
  })
  vim.api.nvim_create_autocmd('CmdlineLeave', {
    group = find_group,
    pattern = ':',
    callback = function()
      files = nil -- rescan on the next :find
      if saved_wildmode then
        vim.o.wildmode = saved_wildmode
        saved_wildmode = nil
      end
    end,
  })
end
vim.keymap.set('n', '<leader>z', ':find ')
-- }}}

-- LSP and diagnostics {{{
-- vimrc: Vundle > ALE; UI Config > `,a` ALEToggle;
--        Windows and Tabs > g:ale_pattern_options.
-- ALE ran external linters; Neovim uses language servers instead. A server is
-- only enabled if its program is installed (e.g. `dnf install texlab`), so
-- with none installed this section does nothing.
-- DIFFERS: the vimrc turns ALE off for .tex files. Here texlab is enabled for
--   .tex when installed (it adds \ref/\cite completion), so .tex files can
--   show diagnostics that Vim doesn't. Remove 'texlab' to match Vim.
-- NVIM: built-in LSP maps: K hover, grn rename, gra code action,
--   grr references, gri implementation, gO symbols, [d / ]d next/previous
--   diagnostic, <C-s> signature help (Insert mode).
for _, name in ipairs({ 'texlab', 'pyright', 'ruff', 'bashls', 'clangd', 'lua_ls', 'terraformls' }) do
  local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
  if type(cmd) == 'table' and vim.fn.executable(cmd[1]) == 1 then
    vim.lsp.enable(name)
  end
end
-- Messages are shown at the end of the line, like ALE's virtual text.
vim.diagnostic.config({ virtual_text = true, severity_sort = true })
-- SYNC: `,a` toggles, like ALEToggle, and reports ON/OFF the way the vimrc's
--   ToggleCmd() does.
vim.keymap.set('n', '<leader>a', function()
  local on = not vim.diagnostic.is_enabled()
  vim.diagnostic.enable(on)
  print('diagnostics ' .. (on and 'ON' or 'OFF'))
end)
-- }}}

-- SuperCollider {{{
-- vimrc: Vundle > sbl/scvim. The vimrc has no scvim settings, so these copy
-- scvim's own defaults: F5 sends the block (or selection), F6 sends the line
-- (or selection), F12 hard-stops, `,sk` recompiles. K opens help, which scnvim
-- sets up itself (through 'keywordprg').
-- DIFFERS: scvim's `,sd` `,sj` `,si` `,sr` (help, definition, implementation,
--   references for the word under the cursor) and <C-Tab> argument hints
--   aren't mapped.
-- NVIM: run :SCNvimGenerateAssets once to get syntax highlighting.
local scnvim = require('scnvim')
local map = scnvim.map
scnvim.setup({
  keymaps = {
    ['<F5>'] = { map('editor.send_block', { 'i', 'n' }), map('editor.send_selection', 'x') },
    ['<F6>'] = { map('editor.send_line', { 'i', 'n' }), map('editor.send_selection', 'x') },
    ['<F12>'] = map('sclang.hard_stop', { 'n', 'x', 'i' }),
    ['<leader>sk'] = map('sclang.recompile'),
  },
})
-- }}}

-- Tidal {{{
-- vimrc: Vundle > vim-tidal. Same plugin with no settings in either file, so
-- it behaves the same in both editors. maplocalleader is unset, so its keys
-- start with `\`: `\s` sends the line (or selection), `\ss` or <C-e> sends the
-- paragraph, `\h` or <C-h> hushes, `\1`..`\9` silence d1..d9.
-- Note (both editors): in .tidal buffers, vim-tidal's <C-h> replaces the
--   vimrc's Movement > `<C-h>` window move.
-- }}}

-- Terminal {{{
-- NVIM: carried over from the old nvimrc; the vimrc has no terminal mappings.
-- `,c` opens a terminal in the current window. Esc returns to Normal mode
-- (to scroll, search, yank; `i` goes back), so Esc no longer reaches programs
-- in the terminal. <C-[> is mapped too: terminals that support extended keys
-- send it as a different key from Esc.
vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]])
vim.keymap.set('t', '<C-[>', [[<C-\><C-n>]])
vim.keymap.set('n', '<leader>c', '<Cmd>terminal<CR>')
-- SYNC: these mirror vimrc: Movement > `nmap <C-j> <C-w>j` etc., so the same
--   keys move between windows from inside a terminal.
vim.keymap.set('t', '<C-j>', [[<C-\><C-n><C-w>j]])
vim.keymap.set('t', '<C-k>', [[<C-\><C-n><C-w>k]])
vim.keymap.set('t', '<C-h>', [[<C-\><C-n><C-w>h]])
vim.keymap.set('t', '<C-l>', [[<C-\><C-n><C-w>l]])
-- The File tree `,f` mapping above, from terminal mode.
vim.keymap.set('t', '<leader>f', [[<C-\><C-n><Cmd>NvimTreeToggle<CR>]])
-- Start Terminal mode when a terminal window opens or is entered.
-- This waits until Neovim is idle, then only acts if a terminal is still the
-- current window. Plugins like vim-tidal open a terminal and jump straight
-- back to your file; acting immediately would leave you in Insert mode there.
-- Opening a terminal fires several of these events at once; `pending` makes
-- sure only one `i` is sent, or the extra ones get typed into the shell.
local pending = false
vim.api.nvim_create_autocmd({ 'TermOpen', 'BufWinEnter', 'WinEnter' }, {
  group = vim.api.nvim_create_augroup('user_terminal', { clear = true }),
  pattern = 'term://*',
  callback = function()
    if pending then return end
    pending = true
    vim.api.nvim_create_autocmd('SafeState', {
      once = true,
      callback = function()
        pending = false
        if vim.bo.buftype == 'terminal' and vim.fn.mode() == 'n' then
          vim.api.nvim_feedkeys('i', 'n', false) -- :startinsert would wait for a key
        end
      end,
    })
  end,
})
-- }}}
