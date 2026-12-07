local servers = {
	texlab = {},
	lua_ls = {
		settings = {
			Lua = {
				telemetry = {
					enable = false,
				},
			},
		},
	},
	pyright = {},
	jsonls = {},
	marksman = {},
	dockerls = {},
	docker_compose_language_service = {},
	bashls = {},
	clangd = {
		cmd = {
			"clangd",
			"--background-index",
			"--clang-tidy",
		},
	},

	-- LTeX+ 随 shell 模块安装，手动 <leader>tc 再 enable。
	ltex_plus = {
		on_attach = function()
			require("ltex_extra").setup({ server_start = false })
		end,
		filetypes = {
			"bib",
			"gitcommit",
			"markdown",
			"org",
			"plaintex",
			"rst",
			"rnoweb",
			"tex",
			"pandoc",
		},
	},
}

if vim.uv.os_uname().release:match("android") then
	servers.texlab = nil
	servers.clangd = nil
	servers.lua_ls = nil
end

return servers
