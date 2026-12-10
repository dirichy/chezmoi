local M = {}

function M.setup()
	local has_vimoi, projected = pcall(require, "vimoi.lsp")
	local lsp = has_vimoi and projected or vim.lsp.buf
	local function map(mode, keys, fn, desc)
		vim.keymap.set(mode, keys, fn, { silent = true, desc = "LSP: " .. desc })
	end

	-- Vimoi handles both templates and ordinary files; retain native fallback.
	map("n", "gd", lsp.definition, "Goto definition")
	map("n", "gD", lsp.declaration, "Goto declaration")
	map("n", "gi", lsp.implementation, "Goto implementation")
	map("n", "gy", lsp.type_definition, "Goto type definition")
	map("n", "grt", lsp.type_definition, "Goto type definition")
	map("n", "gri", lsp.implementation, "Goto implementation")
	map("n", "grr", lsp.references, "Find references")
	map("n", "<leader>fr", lsp.references, "Find references")
	map("n", "grn", lsp.rename, "Rename")
	map("n", "<leader>rn", lsp.rename, "Rename")
	map({ "n", "x" }, "gra", lsp.code_action, "Code action")
	map({ "n", "x" }, "<leader>ca", lsp.code_action, "Code action")
	map("n", "gO", lsp.document_symbol, "Document symbols")
	map("i", "<C-s>", lsp.signature_help, "Signature help")
	map("n", "<leader>cl", vim.lsp.codelens.run, "Run CodeLens")
	map("n", "<leader>ul", function()
		local filter = { bufnr = vim.api.nvim_get_current_buf() }
		local enabled = not vim.lsp.codelens.is_enabled(filter)
		vim.lsp.codelens.enable(enabled, filter)
		vim.notify("CodeLens: " .. (enabled and "on" or "off"))
	end, "Toggle CodeLens")
	map("n", "<leader>fd", function()
		require("telescope.builtin").diagnostics()
	end, "Find diagnostics")
	map("n", "<leader>wa", vim.lsp.buf.add_workspace_folder, "Workspace add folder")
	map("n", "<leader>wr", vim.lsp.buf.remove_workspace_folder, "Workspace remove folder")
	map("n", "<leader>wl", function()
		print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
	end, "Workspace list folders")
	map("n", "<leader>uh", function()
		local buf = vim.api.nvim_get_current_buf()
		local hints = has_vimoi and vim.bo[buf].filetype == "gotmpl" and projected.inlay_hint or vim.lsp.inlay_hint
		local enabled = not hints.is_enabled({ bufnr = buf })
		vim.b[buf].user_inlay_hints = enabled
		hints.enable(enabled, { bufnr = buf })
	end, "Toggle inlay hints")

	local group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true })
	local highlight_group = vim.api.nvim_create_augroup("user_lsp_highlight", { clear = true })
	local highlight_method = "textDocument/documentHighlight"
	local function highlights(buf, autocmd_group, document_highlight)
		vim.api.nvim_clear_autocmds({ group = autocmd_group, buffer = buf })
		vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
			group = autocmd_group,
			buffer = buf,
			callback = document_highlight,
		})
		vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave" }, {
			group = autocmd_group,
			buffer = buf,
			callback = vim.lsp.buf.clear_references,
		})
	end
	local function editable(buf)
		-- Generated render buffers are nomodifiable; ordinary unlisted files are allowed.
		return vim.bo[buf].modifiable and vim.bo[buf].filetype ~= "bigfile" and not vim.b[buf].bigfile
	end
	vim.api.nvim_create_autocmd("LspAttach", {
		group = group,
		callback = function(event)
			local buf = event.buf
			local client = vim.lsp.get_client_by_id(event.data.client_id)
			if not client or not editable(buf) then
				return
			end
			if client:supports_method("textDocument/inlayHint", buf) then
				if vim.b[buf].user_inlay_hints == nil then
					vim.b[buf].user_inlay_hints = true
				end
				vim.lsp.inlay_hint.enable(vim.b[buf].user_inlay_hints, { bufnr = buf })
			end
			if client:supports_method(highlight_method, buf) then
				highlights(buf, highlight_group, vim.lsp.buf.document_highlight)
			end
			if client:supports_method("textDocument/linkedEditingRange", buf) then
				vim.lsp.linked_editing_range.enable(true, { client_id = client.id })
			end
		end,
	})
	vim.api.nvim_create_autocmd("LspDetach", {
		group = group,
		callback = function(event)
			vim.lsp.util.buf_clear_references(event.buf)
			vim.schedule(function()
				if
					vim.api.nvim_buf_is_valid(event.buf)
					and #vim.lsp.get_clients({ bufnr = event.buf, method = highlight_method }) == 0
				then
					vim.api.nvim_clear_autocmds({ group = highlight_group, buffer = event.buf })
				end
			end)
		end,
	})
	if has_vimoi then
		local projected_highlight_group = vim.api.nvim_create_augroup("user_vimoi_lsp_highlight", { clear = true })
		vim.api.nvim_create_autocmd("User", {
			group = group,
			pattern = "VimoiLspAttach",
			callback = function(event)
				local data = event.data
				local client = vim.lsp.get_client_by_id(data.client_id)
				if client and editable(data.bufnr) and client:supports_method(highlight_method, data.output_buf) then
					highlights(data.bufnr, projected_highlight_group, projected.document_highlight)
				end
			end,
		})
		vim.api.nvim_create_autocmd("User", {
			group = group,
			pattern = "VimoiLspDetach",
			callback = function(event)
				local data = event.data
				if not vim.api.nvim_buf_is_loaded(data.bufnr) then
					return
				end
				for _, client in ipairs(vim.lsp.get_clients({ bufnr = data.output_buf, method = highlight_method })) do
					if client.id ~= data.client_id then
						return
					end
				end
				vim.api.nvim_clear_autocmds({ group = projected_highlight_group, buffer = data.bufnr })
				vim.lsp.util.buf_clear_references(data.bufnr)
			end,
		})
		local function template(buf)
			if not editable(buf) then
				return
			end
			if vim.b[buf].user_inlay_hints == nil then
				vim.b[buf].user_inlay_hints = true
			end
			projected.inlay_hint.enable(vim.b[buf].user_inlay_hints, { bufnr = buf })
			projected.semantic_tokens.enable(true, { bufnr = buf })
		end
		vim.api.nvim_create_autocmd("FileType", {
			group = group,
			pattern = "gotmpl",
			callback = function(event)
				template(event.buf)
			end,
		})
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "gotmpl" then
				template(buf)
			end
		end
	end
end

return M
