local M = {}

-- Vimoi calls this on rendered output; keep the callback synchronous.
function M.host(buf)
	local err
	local ran = require("conform").format({ bufnr = buf, async = false, lsp_format = "fallback" }, function(message)
		err = message
	end)
	-- Conform owns notifications; no available formatter still allows template tag formatting.
	return not ran or err == nil
end

function M.format(buf, on_save)
	buf = buf or vim.api.nvim_get_current_buf()
	if not vim.bo[buf].modifiable or vim.bo[buf].buftype ~= "" or vim.b[buf].bigfile then
		return
	end
	local ok, vimoi = pcall(require, "vimoi.api")
	if ok then
		return vimoi.format({ buf = buf, mode = on_save and "atomic" or "interactive" })
	end
	-- Conform must not format template source as if it were rendered host code.
	if vim.bo[buf].filetype == "gotmpl" or vim.api.nvim_buf_get_name(buf):match("%.tmpl$") then
		return
	end
	M.host(buf)
end

function M.setup()
	local function format()
		M.format()
	end
	vim.keymap.set("n", "<leader>F", format, { desc = "Format code" })
	vim.api.nvim_create_autocmd("BufWritePre", {
		group = vim.api.nvim_create_augroup("user_format", { clear = true }),
		callback = function(event)
			M.format(event.buf, true)
		end,
	})
end

return M
