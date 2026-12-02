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
		"mfussenegger/nvim-lint",
		event = { "BufReadPost", "BufWritePost", "InsertLeave" },
		config = function()
			local lint = require("lint")
			-- Neovim provides vim as a global in Lua configurations and plugins.
			vim.list_extend(lint.linters.luacheck.args, { "--globals", "vim" })
			lint.linters.later = {
				cmd = "later",
				stdin = true,
				args = { "--check=-", "--json" },
				stream = "stdout",
				ignore_exitcode = true,
				parser = function(output)
					local ok, decoded = pcall(vim.json.decode, output)
					if not ok or type(decoded) ~= "table" then
						return {}
					end
					return vim.tbl_map(function(item)
						return {
							lnum = item.line - 1,
							col = item.column - 1,
							end_col = item.end_column - 1,
							severity = vim.diagnostic.severity.ERROR,
							message = item.message,
							source = "later",
						}
					end, decoded)
				end,
			}
			local candidates = {
				bash = { "shellcheck" },
				dockerfile = { "hadolint" },
				lua = { "luacheck" },
				later = { "later" },
				markdown = { "markdownlint" },
				python = { "ruff" },
				sh = { "shellcheck" },
				yaml = { "yamllint" },
			}

			local function linter_command(name)
				local linter = lint.linters[name]
				if type(linter) == "function" then
					local ok, resolved = pcall(linter)
					if not ok then
						return nil
					end
					linter = resolved
				end
				return type(linter) == "table" and linter.cmd or nil
			end

			for ft, names in pairs(candidates) do
				local available = {}
				for _, name in ipairs(names) do
					local cmd = linter_command(name)
					if cmd and vim.fn.executable(cmd) == 1 then
						table.insert(available, name)
					end
				end
				if #available > 0 then
					lint.linters_by_ft[ft] = available
				end
			end

			vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
				group = vim.api.nvim_create_augroup("user_nvim_lint", { clear = true }),
				callback = function(event)
					if vim.bo[event.buf].filetype == "bigfile" or vim.b[event.buf].bigfile then
						return
					end
					require("lint").try_lint()
				end,
			})
			vim.api.nvim_create_autocmd("CursorHold", {
				group = vim.api.nvim_create_augroup("later_tasks_lint", { clear = true }),
				callback = function(event)
					if vim.bo[event.buf].filetype == "later" then
						lint.try_lint("later")
					end
				end,
			})
		end,
	},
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
			"nvimdev/lspsaga.nvim",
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

			require("lspsaga").setup({
				ui = {
					border = "rounded",
				},
				symbol_in_winbar = {
					enable = false,
				},
				lightbulb = {
					sign = false,
				},
				outline = {
					win_width = 50,
					keys = {
						toggle_or_jump = "<cr>",
					},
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

			-- 所有 LSP attach 后都设置这些 buffer-local 快捷键
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
				callback = function(event)
					local bufnr = event.buf
					local client = vim.lsp.get_client_by_id(event.data.client_id)

					local nmap = function(keys, func, desc)
						vim.keymap.set("n", keys, func, {
							buffer = bufnr,
							desc = desc and ("LSP: " .. desc) or nil,
							silent = true,
						})
					end

					nmap("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")

					nmap("gd", function()
						require("telescope.builtin").lsp_definitions()
					end, "[G]oto [D]efinition")

					nmap("gi", function()
						require("telescope.builtin").lsp_implementations()
					end, "[G]oto [I]mplementation")

					nmap("<leader>fr", function()
						require("telescope.builtin").lsp_references()
					end, "[F]ind [R]eferences")

					nmap("<leader>fd", function()
						require("telescope.builtin").diagnostics()
					end, "[F]ind [D]iagnostics")

					nmap("K", vim.lsp.buf.hover, "Hover Documentation")

					nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
					nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")
					nmap("<leader>wl", function()
						print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
					end, "[W]orkspace [L]ist Folders")

					nmap("<leader>rn", "<cmd>Lspsaga rename ++project<cr>", "[R]e[n]ame")
					nmap("<leader>ca", "<cmd>Lspsaga code_action<cr>", "[C]ode [A]ction")

					nmap("<leader>lf", function()
						vim.lsp.buf.format({ async = true })
					end, "[L]SP [F]ormat")

					-- 可以在这里做 server-specific 逻辑
					-- if client and client.name == "clangd" then
					-- clangd 专属设置可以放这里
					-- end
				end,
			})

			local servers = {
				texlab = {},
				lua_ls = {
					settings = {
						Lua = {
							runtime = {
								version = "LuaJIT",
							},
							diagnostics = {
								globals = { "vim" },
							},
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

			-- 不让 LTeX+ 自动启用
			local enabled_servers = vim.tbl_filter(function(server)
				return server ~= "ltex_plus"
			end, vim.tbl_keys(servers))

			-- 每个 server 的额外配置
			for server, config in pairs(servers) do
				vim.lsp.config(server, config)
			end

			vim.lsp.enable(enabled_servers)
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
			enabled = function(root_dir)
				return vim.g.lazydev_enabled == nil and true or vim.g.lazydev_enabled
			end,
		},
	},
}
