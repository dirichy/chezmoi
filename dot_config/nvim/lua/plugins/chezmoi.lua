return {
	vim.fn.isdirectory(vim.env.HOME .. "/vimoi.nvim/") == 0 and "dirichy/vimoi.nvim",
	dir = vim.fn.isdirectory(vim.env.HOME .. "/vimoi.nvim/") == 1 and vim.env.HOME .. "/vimoi.nvim",
	lazy = false,
	dependencies = { "stevearc/conform.nvim" },
	opts = {
		keymaps = {
			files = "<leader>cf",
			toggle = "<leader>ct",
			diff = "<leader>cd",
			preview = "<leader>cp",
			refresh = "<leader>cr",
			cancel_command = "<leader>cx",
			format = false, -- Shared mappings and save hook live in config.format.
			hover = false, -- K is dispatched by hover.lua.
		},
		completion = {
			mask = false,
		},
		format = {
			formatter = require("config.format").host,
		},
	},
}
