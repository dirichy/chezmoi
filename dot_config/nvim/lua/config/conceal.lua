local M = {}

function M.toggle()
	local buf = vim.api.nvim_get_current_buf()
	local wins = vim.fn.win_findbuf(buf)
	-- Do not load optional renderers just to toggle a display option.
	local markdown = package.loaded["render-markdown"]
	local csv = package.loaded["csvview"]
	local tex = package.loaded["nvimtex.conceal"]
	local restore = vim.b[buf].user_conceal_restore
	if restore then
		if restore.markdown and markdown then
			markdown.buf_enable()
		end
		if restore.csv and csv then
			csv.enable(buf)
		end
		for _, win in ipairs(wins) do
			local options = restore.windows[tostring(win)] or restore.default
			vim.wo[win].conceallevel = options.level
			vim.wo[win].concealcursor = options.cursor
		end
		vim.b[buf].user_conceal_restore = nil
	else
		local md_enabled = markdown and markdown.get(buf) or false
		local csv_enabled = csv and csv.is_enabled(buf) or false
		local rendered = md_enabled or csv_enabled
		local windows = {}
		for _, win in ipairs(wins) do
			local level = vim.wo[win].conceallevel
			windows[tostring(win)] = { level = level, cursor = vim.wo[win].concealcursor }
			rendered = rendered or level > 0
		end
		if rendered then
			vim.b[buf].user_conceal_restore = {
				windows = windows,
				default = windows[tostring(vim.api.nvim_get_current_win())],
				markdown = md_enabled,
				csv = csv_enabled,
			}
			if md_enabled then
				markdown.buf_disable()
			end
			if csv_enabled then
				csv.disable(buf)
			end
		end
		for _, win in ipairs(wins) do
			vim.wo[win].conceallevel = rendered and 0 or 2
		end
	end
	-- Nvimtex respects conceallevel per window; its toggle() affects all buffers.
	if tex and tex.have_setup[buf] then
		tex.refresh(buf)
	end
	vim.notify(vim.b[buf].user_conceal_restore and "Source view" or "Rendered view")
end

return M
