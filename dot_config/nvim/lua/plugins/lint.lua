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
}
