local function configure_servers()
	vim.lsp.config("*", { capabilities = require('cmp_nvim_lsp').default_capabilities() })

	vim.lsp.config("gopls", {
		settings = {
			gopls = {
				env = { GOFLAGS = "-tags=integ" },
				usePlaceholders = true,
				gofumpt = true,
				codelenses = {
					generate = false,
					gc_details = true,
					test = true,
					tidy = true,
				},
			},
		},
	})

	vim.lsp.config("rust_analyzer", {
		settings = {
			["rust-analyzer"] = {
				-- Separate target dir, so checks don't fight terminal `cargo build` for the lock.
				cargo = { targetDir = true },
				-- Analyze on demand instead of indexing everything on startup.
				cachePriming = { enable = false },
			},
		},
	})
end

local navbuddy =
{
	"SmiteshP/nvim-navbuddy",
	dependencies = {
		"SmiteshP/nvim-navic",
		"MunifTanjim/nui.nvim"
	},
	opts = { lsp = { auto_attach = true } }
}

-- Fix gdshader stuff
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
	pattern = { "*.gdshader", "*.gdshaderinc" },
	callback = function()
		vim.bo.filetype = "gdshader"
	end
})


return flatten_plugin_list {
	{ 'mhartington/formatter.nvim', config = function()
		local util = require("formatter.util")
		require("formatter").setup({
			logging = true,
			log_level = vim.log.levels.WARN,
			filetype = {
				gdscript = {
					function()
						return {
							exe = "gdformat",
							args = { util.escape_path(util.get_current_buffer_file_path()) },
						}
					end
				},
			},
		})
	end },
	-- { "neovim/nvim-lspconfig", config = function()
	-- 	vim.lsp.config("gdscript").setup({})
	-- end },
	require("user.lsp.treesitter"),

	{ "folke/lazydev.nvim",                config = true,                 priority = 1000, },
	{ "williamboman/mason.nvim",           config = true },
	-- Servers are opt-in: `:lsp enable <name>`
	{ "williamboman/mason-lspconfig.nvim", opts = { automatic_enable = false } },
	{ "neovim/nvim-lspconfig", dependencies = { navbuddy }, config = function()
		configure_servers()
		vim.lsp.enable("gdscript")
		-- Auto-start server pipe when opening Neovim inside a Godot project
		local gdproject = io.open(vim.fn.getcwd() .. "/project.godot", "r")
		if gdproject then
			io.close(gdproject)
			vim.fn.serverstart("./godothost")
		end
	end },
	require("user.lsp.lspsaga"),
	require("user.lsp.dap"),
	{ 'akinsho/flutter-tools.nvim', config = true, dependencies = { 'nvim-lua/plenary.nvim', lazy = false } },
}
