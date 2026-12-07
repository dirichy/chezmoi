local lazydev_library = {
	"~/.luarocks/lib/lua/5.1/",
	{ path = "wezterm-types", mods = { "wezterm" } },
	{ path = "~/Documents/.lib/LuaTeX_Lua-API/library/", words = { "tex" } },
	{ path = "luvit-meta/library", words = { "vim%.uv" } },
	{ path = "~/.hammerspoon/Spoons/EmmyLua.spoon/annotations/", words = { "hs" } },
}
local brew_prefix = vim.env.HOMEBREW_PREFIX or "/opt/homebrew"
if vim.fn.isdirectory(brew_prefix .. "/lib/lua/5.4") == 1 then
	table.insert(lazydev_library, brew_prefix .. "/lib/lua/5.4/")
end

return {
	{
		"rachartier/tiny-inline-diagnostic.nvim",
		-- priority = 1001, -- needs to be loaded in first
		config = function()
			require("tiny-inline-diagnostic").setup({
				options = {
					overwrite_events = { "LspAttach", "DiagnosticChanged" },
				},
			})
			vim.diagnostic.config({ virtual_text = false }) -- Only if needed in your configuration, if you already have native LSP diagnostics
		end,
	},
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
			"folke/neoconf.nvim",
			"barreiroleo/ltex_extra.nvim",
			{
				"j-hui/fidget.nvim",
				tag = "v1.4.5",
			},
		},
		keys = {
			{
				"<leader>dd",
				function()
					local current = vim.diagnostic.config().virtual_lines
					vim.diagnostic.config({ virtual_lines = not current })
				end,
				desc = "Toggle diagnostic virtual lines",
			},
			{
				"<leader>tc",
				function()
					vim.lsp.enable("ltex_plus")
				end,
				desc = "Start LTeX",
			},
		},
		config = function()
			require("neoconf").setup({})

			require("fidget").setup({
				progress = {
					ignore = { "ltex_plus" },
				},
			})

			vim.diagnostic.config({
				virtual_text = false,
				virtual_lines = false,
				underline = true,
				update_in_insert = false,
				severity_sort = true,
				float = {
					border = "rounded",
					source = true,
				},
			})

			require("config.lsp").setup()

			local servers = require("config.lsp_servers")
			local enabled = {}
			for name, config in pairs(servers) do
				vim.lsp.config(name, config)
				-- LTeX+ remains opt-in through <leader>tc.
				if name ~= "ltex_plus" then
					table.insert(enabled, name)
				end
			end
			vim.lsp.enable(enabled)
		end,
	},

	{
		"folke/lazydev.nvim",
		dependencies = {
			{ "Bilal2453/luvit-meta", lazy = true }, -- optional `vim.uv` typings
			{
				"DrKJeff16/wezterm-types",
				lazy = true,
				version = false, -- Get the latest version
			},
		},
		ft = "lua",
		priority = 1000,
		opts = {
			library = lazydev_library,
			enabled = function()
				return vim.g.lazydev_enabled ~= false
			end,
		},
	},
}
