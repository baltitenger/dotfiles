local function autocmd(opts)
	local ev = opts[1]
	local pat = opts[2]
	opts[1] = nil
	opts[2] = nil
	opts.pattern = pat
	vim.api.nvim_create_autocmd(ev, opts)
end

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.scrolloff = 3
vim.opt.sidescrolloff = 6
vim.opt.lazyredraw = true
vim.opt.linebreak = true
vim.opt.breakindent = true
vim.opt.list = true
vim.opt.listchars = { tab = '  ', extends = '>', precedes = '<', trail = '·', nbsp = '␣' }
vim.opt.laststatus = 1
vim.opt.helpheight = 0
vim.opt.title = true
vim.opt.titlestring = 'nvim %f %m'
vim.opt.mouse = 'v'
vim.opt.undofile = true
vim.opt.formatoptions = 'croq1j'
vim.opt.completeopt = { 'menuone', 'noinsert', 'noselect', 'popup' }
vim.opt.tabstop = 2
vim.opt.shiftwidth = 0
vim.opt.smartindent = true
vim.opt.foldlevelstart = 99
vim.opt.foldmethod = 'marker'
-- vim.opt.diffopt = { 'internal', 'filler', 'closeoff', 'indent-heuristic', 'iwhite', 'linematch:60' }
vim.opt.wildmode = { 'longest:full', 'full' }
if vim.env.SSH_TTY == nil then
	vim.opt.clipboard = 'unnamed'
end
vim.opt.winborder = '▗,▄,▖,▌,▘,▀,▝,▐'

autocmd{'BufWritePre', '/tmp/*', command = [[setl undodir=.]]}

autocmd{'BufEnter', '*.sage', command = [[setl ft=python]] }

autocmd{'FileType', 'tex', command = [[setl spell]] }
autocmd{'FileType', 'markdown', command = [[
	setlocal tw=80
	compiler markdown
]]}
autocmd{'FileType', 'cs', command = [[compiler dotnet]]}
autocmd{'FileType', 'haskell', command = [[setl ts=8 sw=2 et]]}
autocmd{'FileType', {'c', 'cpp', 'cs'}, command = [[setl cms=//\ %s]] }

autocmd{'FileType', callback = function(_)
	local cms = vim.bo.commentstring
	cms = cms:gsub('(%S)(%%s)', '%1 %2')
	cms = cms:gsub('(%%s)(%S)', '%1 %2')
	vim.bo.commentstring = cms
end}

autocmd{'BufNewFile', nested = true, callback = function(info)
	local match = vim.fn.matchlist(info.file, [[^\(.\{-1,}\)[(:]\(\d\+\)\%(:\(\d\+\):\?\)\?$]])
	if #match == 0 then return end
	local file, row, col = match[2], tonumber(match[3]), tonumber('0'..match[4])
	if vim.fn.filereadable(file) == 0 then return end
	vim.cmd('keepalt edit +'..row..' '..vim.fn.fnameescape(file))
	if col > 1 then
		vim.cmd('normal! 0'..(col-1)..'l')
	else
		vim.cmd('normal! 0')
	end
end}

vim.cmd[==[

autocmd BufRead * autocmd FileType <buffer> ++once if &ft !~# 'commit\|rebase' && line("'\"") > 1 && line("'\"") <= line("$") | exe 'normal! g`"' | endif

com! DiffOrig vert new | set bt=nofile | r ++edit # | 0d_ | diffthis | wincmd p | diffthis
com! -bang W lua SudoWrite('<bang>' == '!')

colorscheme vim
hi Error        guibg=DarkRed
hi ErrorMsg     guibg=DarkRed
hi Folded       guibg=NONE guifg=Cyan
hi Pmenu        guibg=#222222
hi PmenuSel     guibg=#444444 guifg=White
hi NormalFloat  guibg=#222222 guifg=White
hi FloatBorder  guifg=#222222
hi SpellBad     NONE guifg=Red
hi SpellCap     NONE guifg=Orange
hi SpellRare    NONE guifg=Yellow
hi Visual       guibg=#403d3d
hi debugPC      guibg=DarkBlue
hi NonText      guifg=DarkCyan
hi manUnderline guifg=Green
hi manBold      gui=bold
hi link texOnlyMath NONE
hi LspSignatureActiveParameter guibg=DarkRed
hi def Dim guifg=grey
]==]

vim.g.netrw_banner = 0
vim.g.python_recommended_style = 0
vim.g.tex_comment_nospell = 1
vim.g.tex_fold_enabled = 1
vim.g.tex_flavor = 'latex'
vim.g.html_indent_script1 = 'inc'
vim.g.html_indent_style1 = 'inc'

local function executable(cmd)
	return vim.fn.executable(cmd) == 1
end

function SudoWrite(sure)
	if not sure then
		print 'Add ! to use sudo.'
	else
		vim.cmd[[
			w! /tmp/sudonvim
			bel 2new
			startinsert
			te sudo tee #:S </tmp/sudonvim >/dev/null; rm /tmp/sudonvim
		]]
	end
end

local function GitBlame()
	if vim.w.gitblame_open then
		vim.cmd('close '..vim.w.gitblame_open)
		vim.w.gitblame_open = nil
	else
		local winnr = vim.fn.winnr()
		local width = vim.fn.winwidth(winnr)
		vim.cmd[[
			vnew
			r !git blame #:S | sed 's/(//;s/\s\+[0-9]\+)\s.*$//'
			0d_
		]]
		vim.w.gitblame_open = winnr
		vim.opt_local.buftype = 'nofile'
		vim.opt_local.filetype = 'gitblame'
		vim.opt_local.wrap = false
		vim.cmd('vert res '..math.min(vim.fn.col('$') - 1, width / 3))
		vim.opt_local.scrollbind = true
		vim.cmd 'winc p'
		vim.opt_local.scrollbind = true
		vim.cmd 'sync'
		vim.w.gitblame_open = winnr
	end
end

function VisualWc()
	local wc = vim.fn.wordcount()
	local lines = 1-vim.fn.line("'<")+vim.fn.line("'>")
	print(lines, wc.visual_words, wc.visual_chars, '\n')
end

local function ToggleBraces()
	local l = vim.api.nvim_win_get_cursor(0)[1] - 2
	local lines = vim.api.nvim_buf_get_lines(0, l, l+3, true)
	local prev, succ1 = string.gsub(lines[1], '%s*{$', '')
	local succ2 = string.match(lines[3], '^%s*}$')
	if succ1 == 1 and succ2 then
		lines[1] = prev
		table.remove(lines)
	else
		lines[1] = lines[1] .. ' {'
		table.insert(lines, #lines, string.match(lines[1], '^%s*') .. '}')
	end
	vim.api.nvim_buf_set_lines(0, l, l+3, true, lines)
end

local nx = {'n', 'x'}
vim.keymap.set('n', '<Leader>/', '<Cmd>noh<CR>')
vim.keymap.set('n', '<M-u>', '<Cmd>noh<CR>')
vim.keymap.set('n', 'gb', GitBlame)
vim.keymap.set('v', '<Leader>w', VisualWc)
-- vim.keymap.set('v', '<Leader>w', '<Cmd>lua VisualWc()<CR>') -- should convert to an operator probably
vim.keymap.set('i', '<C-BS>', '<C-W>')
vim.keymap.set('n', '<M-h>', '<C-W>h')
vim.keymap.set('n', '<M-j>', '<C-W>j')
vim.keymap.set('n', '<M-k>', '<C-W>k')
vim.keymap.set('n', '<M-l>', '<C-W>l')
vim.keymap.set('n', 'É', ':')
vim.keymap.set('n', 'gs', ToggleBraces)
vim.keymap.set('n', '<C-/>', 'gcc', {remap=true})
vim.keymap.set('v', '<C-/>', 'gc',  {remap=true})

vim.diagnostic.config({ virtual_text = true })
vim.keymap.set('n', 'gK', function()
	local old = vim.diagnostic.config()
	vim.diagnostic.config({
		virtual_lines = not old.virtual_lines,
		virtual_text = not old.virtual_text,
	})
end, { desc = 'Toggle diagnostic virtual_{lines,text}' })

-- silence "unused" warnings, based on vim.diagnostic.handlers.underline
-- original is a bit more complicated but this seems to work :)
local orig_diagnostic_set = vim.diagnostic.set
vim.diagnostic.set = function(namespace, bufnr, diags, opts)
	bufnr = vim._resolve_bufnr(bufnr)
	local ns = vim.diagnostic.get_namespace(namespace)
	if not ns.user_data.unnecessary_ns then
		ns.user_data.unnecessary_ns =
			vim.api.nvim_create_namespace(string.format('nvim.%s.diagnostic.unnecessary', ns.name))
	end
	local unnecessary_ns = ns.user_data.unnecessary_ns
	vim.api.nvim_buf_clear_namespace(bufnr, unnecessary_ns, 0, -1)
	diags = vim.tbl_filter(function(diag)
		-- maybe check severity as well?
		if not (diag._tags and diag._tags.unnecessary) then
			return true
		end
		vim.hl.range(bufnr, unnecessary_ns, 'Dim',
		{diag.lnum, diag.col}, {diag.end_lnum, diag.end_col})
	end, diags)
	return orig_diagnostic_set(namespace, bufnr, diags, opts)
end

vim.pack.add{
	'https://codeberg.org/mfussenegger/nvim-jdtls',
	'https://github.com/neovim/nvim-lspconfig',
	'https://github.com/junegunn/vim-easy-align',
	'https://github.com/qpkorr/vim-renamer',
	'https://github.com/PeterRincker/vim-argumentative',
	'https://github.com/tpope/vim-surround',
	'https://github.com/nvim-treesitter/nvim-treesitter',
	-- 'peterhoeg/vim-qml',
	-- 'vito-c/jq.vim',
	-- 'mikebentley15/vim-pio',
	-- 'HiPhish/info.vim',
	-- 'RaafatTurki/hex.nvim'
	-- 'mattn/emmet-vim',
	-- 'ray-x/lsp_signature.nvim',
	-- 'hrsh7th/nvim-cmp', 'hrsh7th/cmp-buffer', 'hrsh7th/cmp-path', 'hrsh7th/cmp-nvim-lsp', 'saadparwaiz1/cmp_luasnip', 'L3MON4D3/LuaSnip', 'hrsh7th/cmp-nvim-lsp-signature-help',
}

vim.lsp.enable{'clangd', 'html', 'cssls', 'jsonls', 'ts_ls', 'pyright', 'texlab', 'omnisharp', 'hls', 'gdscript', 'zls', 'gopls', 'c3_lsp', 'jdtls'}
vim.lsp.config('clangd', {
	cmd = { 'clangd', '--compile-commands-dir=build', '--query-driver=/usr/bin/*-gcc' }
})
vim.lsp.config('texlab', {
	settings = {
		texlab = {
			build = {
				args = { '-interaction=nonstopmode', '%f' },
				onSave = true,
			},
		},
	},
})

autocmd{'LspAttach', callback = function(ev)
	local map = function(mode, keys, func)
		vim.keymap.set(mode, keys, func, { buffer = ev.buf })
	end
	-- see :h lsp-defaults
	map(nx,  ' a',    vim.lsp.buf.code_action)     -- gra
	map('n', 'gI',    vim.lsp.buf.implementation)  -- gri
	map('n', ' r',    vim.lsp.buf.rename)          -- grn
	map('n', 'gr',    vim.lsp.buf.references)      -- grr
	map('n', ' D',    vim.lsp.buf.type_definition) -- grt
	map('n', 'gd',    vim.lsp.buf.definition)      -- ^], ^W^]
	map('n', 'gD',    vim.lsp.buf.declaration)     -- mostly unimplemented
	map('n', '<C-k>', vim.lsp.buf.signature_help)

	local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
	if client:supports_method('textDocument/formatting') then
		map('n', ' f', vim.lsp.buf.format)
	end
	if client:supports_method('textDocument/rangeFormatting') then
		map('v', ' f', function() vim.lsp.buf.format(); vim.api.nvim_input('<Esc>') end)
	end
	if client:supports_method('textDocument/completion') then
		vim.lsp.completion.enable(true, client.id, ev.buf, {
			autotrigger = true,
		})
		vim.bo[ev.buf].complete = 'o'
	end

	-- keep vim internal formatter
	vim.bo[ev.buf].formatexpr = nil
end}

-- junegunn/vim-easy-align
vim.keymap.set(nx, 'ga', '<Plug>(EasyAlign)')
vim.g.easy_align_delimiters = {
	['/'] = {
		pattern         = [[//\+\|/\*\|\ \*]],
		delimiter_align = 'l',
		ignore_groups   = {},
	},
	['\\'] = {
		pattern         = [[\\]],
		indentation     = 'keep',
		left_margin     = 1,
		delimiter_align = 'center',
		ignore_groups   = {'String', 'Comment'},
	},
}
autocmd{'FileType', 'tex', callback = function()
	vim.g.easy_align_delimiters['\\'] = {
		pattern         = [[\\\\]],
		delimiter_align = 'center',
	}
end}

-- qpkorr/vim-renamer
vim.g.RenamerSupportColonWToRename = 1

-- nvim-treesitter/nvim-treesitter
require'nvim-treesitter'.install{'go', 'cpp', 'python', 'javascript', 'typescript'}
autocmd{'FileType', {'c', 'cpp', 'go', 'python', 'javascript', 'typescript', 'smali', 'llvm'}, callback = function()
	vim.treesitter.start()
	vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
	vim.wo.foldmethod = 'expr'
end}
