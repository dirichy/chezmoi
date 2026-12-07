return {
	vim.fn.isdirectory(vim.env.HOME .. "/vimoi.nvim/") == 0 and "dirichy/vimoi.nvim",
	dir = vim.fn.isdirectory(vim.env.HOME .. "/vimoi.nvim/") == 1 and vim.env.HOME .. "/vimoi.nvim",
	opts = {
		completion = {
			mask = false,
		},
		format = { gotmpl = true, host = { provider = "conform" } },
	},
	init = function()
		local function format(args)
			local buf = args and args.buf or vim.api.nvim_get_current_buf()
			if vim.bo[buf].filetype == "gotmpl" then
				require("vimoi.api").format({ buf = buf })
			else
				require("conform").format({ bufnr = buf, async = false })
			end
		end
		vim.keymap.set("n", "<leader>F", format, { desc = "Format Code" })
		vim.api.nvim_create_autocmd("BufWritePre", { callback = format })
	end,
	config = function(_, opts)
		require("vimoi").setup(opts)
		-- Markdown fences can load gotmpl queries without a gotmpl FileType event.
		require("vimoi.editor.highlight").setup()
	end,
}
