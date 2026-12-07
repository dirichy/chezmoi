local M = {}

local function native_hover()
	local count = vim.v.count > 0 and tostring(vim.v.count) or ""
	vim.cmd.normal({ count .. "K", bang = true })
end

function M.show()
	local buf = vim.api.nvim_get_current_buf()
	local ft = vim.bo[buf].filetype
	if ft == "help" or ft == "man" then
		return native_hover()
	end

	-- Inspect loaded modules without triggering lazy.nvim's module loader.
	local oil = package.loaded["oil"]
	if ft == "oil" and oil then
		return require("oil.actions").preview.callback()
	end

	local dap = package.loaded["dap"]
	local session = dap and dap.session()
	local frame = session and session.current_frame
	local path = frame and frame.source and frame.source.path
	if session and session.stopped_thread_id and path then
		local name = vim.api.nvim_buf_get_name(buf)
		if vim.fs.normalize(vim.fn.fnamemodify(path, ":p")) == vim.fs.normalize(name) then
			return require("dap.ui.widgets").hover()
		end
	end

	if ft == "gotmpl" then
		local ok, lsp = pcall(require, "vimoi.lsp")
		if ok then
			return lsp.hover()
		end
	end

	if #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/hover" }) > 0 then
		return vim.lsp.buf.hover()
	end

	-- Diagnostics also work without an LSP (for example in later task buffers).
	local win = select(2, vim.diagnostic.open_float({ scope = "cursor" }))
	if win then
		return
	end
	return native_hover()
end

return M
