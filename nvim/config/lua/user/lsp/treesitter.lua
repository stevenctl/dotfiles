vim.opt.smartindent = false

-- nvim-treesitter `main` only installs parsers and ships queries; highlighting
-- is Neovim's own, started per buffer below. Incremental selection is built in
-- since 0.12 (visual mode `an` / `in`).
return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		local ts = require("nvim-treesitter")

		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
			callback = function(ev)
				local lang = vim.treesitter.language.get_lang(ev.match)
				if not lang then
					return
				end

				local function start()
					if vim.api.nvim_buf_is_valid(ev.buf) then
						pcall(vim.treesitter.start, ev.buf, lang)
					end
				end

				if vim.list_contains(ts.get_installed("parsers"), lang) then
					start()
				elseif vim.list_contains(ts.get_available(), lang) then
					-- auto-install on first use, then highlight once it lands
					ts.install(lang):await(vim.schedule_wrap(start))
				end
			end,
		})
	end,
}
