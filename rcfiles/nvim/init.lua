-- Neovim config (~/.config/nvim -> ~/RCs/rcfiles/nvim)
-- Registers plugins, sources rcfiles/vimrc (its Vim-only parts are wrapped in
-- `if !has('nvim')`), then adds the Neovim replacements below.
-- Tags for comparing with the vimrc:
--   vimrc: <section> > <setting>   what the code replaces or mirrors
--   SYNC      copied from the vimrc; change both
--   DIFFERS   deliberate difference from Vim
--   NVIM      Neovim-only
-- grep -n 'SYNC\|DIFFERS' rcfiles/nvim/init.lua rcfiles/vimrc

-- Plugins {{{
-- vimrc: Vundle. Neovim equivalents:
--   Vundle -> vim.pack    nerdtree -> nvim-tree    ctrlp -> :find (below)
--   ale -> LSP            airline -> lualine       scvim -> scnvim
--   ultisnips, vim-snippets, vim-tidal -> the same plugins
--   vim-toml, nginx.vim, vim-terraform -> built into Neovim
-- SYNC: add new Vundle plugins (or their equivalent) here too.
-- DIFFERS: copilot.vim is Vim-only (~/.vim/pack).
-- Added before the vimrc's `filetype plugin indent on` so their ftdetect
-- scripts load (e.g. *.tidal). Pinned in nvim-pack-lock.json.
-- Update: :lua vim.pack.update()   Remove: :lua vim.pack.del({ 'name' })
vim.pack.add({
  'https://github.com/nvim-lualine/lualine.nvim',
  'https://github.com/nvim-tree/nvim-tree.lua',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/davidgranstrom/scnvim',
  'https://github.com/tidalcycles/vim-tidal',
})

-- UltiSnips, shared with Vim (settings in the vimrc; snippets in
-- ./UltiSnips -> ~/RCs/UltiSnips).
-- DIFFERS: needs pynvim (dnf install python3-neovim); without it there are no
--   snippets and `,s` errors. has('python3') can't tell on Fedora.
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
-- Sets mapleader (,), so <leader> maps must come after. Found via this dir's
-- real path, so it works before ~/.vimrc exists. The colorscheme loads first
-- so the vimrc's `highlight` lines override it.
vim.cmd.colorscheme('vim')
vim.cmd.source(vim.fs.dirname(vim.fn.resolve(vim.fn.stdpath('config'))) .. '/vimrc')
-- }}}

-- UI {{{
-- vimrc: the `highlight` lines. `vim` is Vim's default colours, as in Vim.
-- SYNC: give each vimrc `highlight` gui* colours matching its cterm* ones;
--   with termguicolors, Neovim uses only the gui ones.
vim.o.termguicolors = true

-- Statusline. vimrc: Vundle > vim-airline. ASCII only, no icon font.
require('lualine').setup({
  options = {
    theme = 'auto', -- colours from the colorscheme
    icons_enabled = false,
    component_separators = '|',
    section_separators = '',
  },
})
-- }}}

-- File tree {{{
-- vimrc: nerdTree. The arrows and ignore list come from its NERDTree settings.
-- Keys: nvim-tree's (`g?` lists them) plus NERDTree's i split, s vsplit,
-- t tab, go preview.
-- DIFFERS: other NERDTree keys aren't mapped (x, p, u, m are file operations
--   here), and dotfiles other than .git are shown.
require('nvim-tree').setup({
  on_attach = function(buf)
    local api = require('nvim-tree.api')
    api.map.on_attach.default(buf)
    -- 'n' = Normal mode, in the tree window only. _no_picker splits the last
    -- window used, like NERDTree, instead of asking which.
    local function map(key, action) vim.keymap.set('n', key, action, { buffer = buf }) end
    map('i', api.node.open.horizontal_no_picker)
    map('s', api.node.open.vertical_no_picker)
    map('t', api.node.open.tab)
    map('go', api.node.open.preview_no_picker)
  end,
  renderer = {
    icons = {
      show = { file = false, folder = false, git = false }, -- no icon font
      glyphs = { folder = {
        arrow_closed = vim.g.NERDTreeDirArrowExpandable,
        arrow_open = vim.g.NERDTreeDirArrowCollapsible,
      } },
    },
  },
  filters = {
    git_ignored = false, -- show gitignored files, as NERDTree does
    custom = { '^\\.git$', unpack(vim.g.NERDTreeIgnore) },
  },
})
vim.keymap.set('n', '<leader>f', '<Cmd>NvimTreeToggle<CR>')
-- }}}

-- Fuzzy file finder {{{
-- vimrc: `,z` CtrlP. `,z` opens :find with fuzzy matches from ripgrep shown
-- as you type (:help fuzzy-file-picker); <Tab> picks, <CR> opens.
-- SYNC: `ignore` = the ctrlp_custom_ignore extensions + wildignore dirs.
-- DIFFERS: rg also skips gitignored files. Without rg, :find uses the
--   vimrc's `path+=**`, not fuzzy.
if vim.fn.executable('rg') == 1 then
  local ignore = {
    'node_modules', 'venv',
    '*.aux', '*.log', '*.toc', '*.bbl', '*.blg', '*.out', '*.fdb_latexmk', '*.fls', '*.pdf',
  }
  local files -- cached for one :find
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

  -- Popup as you type, for :find only; 'wildmode' is restored afterwards.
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
      files = nil -- rescan next time
      if saved_wildmode then
        vim.o.wildmode = saved_wildmode
        saved_wildmode = nil
      end
    end,
  })
end
vim.keymap.set('n', '<leader>z', ':find ')
-- }}}

-- LSP {{{
-- vimrc: ALE. A server is enabled only if its program is on the PATH
-- (texlab: the GitHub release binary in ~/.local/bin).
-- DIFFERS: no `,a` toggle, and .tex is included (ALE is off for .tex).
-- NVIM: K hover, grn rename, gra code action, grr references,
--   gri implementation, gO symbols, [d ]d diagnostics, <C-s> signature help.
for _, name in ipairs({ 'texlab', 'pyright', 'ruff', 'bashls', 'clangd', 'lua_ls', 'terraformls' }) do
  local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
  if type(cmd) == 'table' and vim.fn.executable(cmd[1]) == 1 then
    vim.lsp.enable(name)
  end
end
-- NVIM: Insert-mode <C-o> opens completion (<C-x><C-o>; replaces "run one
-- Normal command") and, like <C-n>, moves to the next item when pressed
-- again. <Tab> moves back while a completion menu is open.
-- SYNC: otherwise <Tab> is UltiSnips (vimrc: UltiSnips > triggers); set on
--   VimEnter because UltiSnips maps <Tab> after this file runs.
vim.keymap.set('i', '<C-o>', function() return vim.fn.pumvisible() == 1 and '<C-n>' or '<C-x><C-o>' end, { expr = true })
local tab = has_pynvim and '<C-r>=UltiSnips#ExpandSnippetOrJump()<CR>' or '<Tab>'
vim.api.nvim_create_autocmd('VimEnter', {
  callback = function()
    vim.keymap.set('i', '<Tab>', function() return vim.fn.pumvisible() == 1 and '<C-p>' or tab end, { expr = true, silent = true })
  end,
})
-- }}}

-- SuperCollider {{{
-- vimrc: Vundle > scvim. scvim's default keys: F5 block, F6 line (both send
-- the selection in Visual mode), F12 hard stop, `,sk` recompile; K help.
-- DIFFERS: scvim's `,sd` `,sj` `,si` `,sr` and <C-Tab> aren't mapped.
-- NVIM: run :SCNvimGenerateAssets once for syntax highlighting.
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
-- vimrc: Vundle > vim-tidal. Same plugin, no settings in either file. Keys:
-- `\s` line or selection, `\ss` or <C-e> paragraph, `\h` or <C-h> hush
-- (overriding the <C-h> window move), `\1`..`\9` silence d1..d9.
-- }}}

-- Terminal {{{
-- NVIM: `,c` opens a terminal ready to type; in other terminal windows press
-- `i`. Esc goes back to Normal mode (and so never reaches the program).
-- <C-[> too, as some terminals send it as a separate key.
vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]])
vim.keymap.set('t', '<C-[>', [[<C-\><C-n>]])
vim.keymap.set('n', '<leader>c', '<Cmd>terminal<CR>i')
-- SYNC: vimrc: Movement > <C-hjkl> window moves, from terminal mode too.
vim.keymap.set('t', '<C-j>', [[<C-\><C-n><C-w>j]])
vim.keymap.set('t', '<C-k>', [[<C-\><C-n><C-w>k]])
vim.keymap.set('t', '<C-h>', [[<C-\><C-n><C-w>h]])
vim.keymap.set('t', '<C-l>', [[<C-\><C-n><C-w>l]])
vim.keymap.set('t', '<leader>f', [[<C-\><C-n><Cmd>NvimTreeToggle<CR>]])
-- SYNC: the vimrc skips trailing-space/tab highlights in terminals, but
--   :terminal (`,c`) only becomes one after that check.
vim.api.nvim_create_autocmd('TermOpen', { command = 'match none | 2match none' })
-- }}}
