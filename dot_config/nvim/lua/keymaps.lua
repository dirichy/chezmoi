local util = require("util")
-- Key mappings --
local map = vim.keymap.set
require("config.format").setup()
--Let search forward or backward the 'n' and 'N' behave samely.
map("n", "n", "'Nn'[v:searchforward].'zv'", { expr = true, desc = "Next Search Result" })
map("x", "n", "'Nn'[v:searchforward]", { expr = true, desc = "Next Search Result" })
map("o", "n", "'Nn'[v:searchforward]", { expr = true, desc = "Next Search Result" })
map("n", "N", "'nN'[v:searchforward].'zv'", { expr = true, desc = "Prev Search Result" })
map("x", "N", "'nN'[v:searchforward]", { expr = true, desc = "Prev Search Result" })
map("o", "N", "'nN'[v:searchforward]", { expr = true, desc = "Prev Search Result" })
map("n", ";", ":")
--Add undo point.
local commas = { ",", ".", "?", ";", "，", "。", "？", "！", "!", "；" }
for _, comma in ipairs(commas) do
	map("i", comma, comma .. "<c-g>u")
end

--go visual mode after indenting in visual mode.
map("v", ">", ">gv")
map("v", "<", "<gv")

map("n", "o", function()
	local count = vim.v.count1
	local lnum = vim.api.nvim_win_get_cursor(0)[1]
	local indent = vim.api.nvim_get_current_line():match("^%s*") or ""
	local lines = vim.fn["repeat"]({ indent }, count)

	vim.api.nvim_buf_set_lines(0, lnum, lnum, false, lines)
	vim.api.nvim_win_set_cursor(0, { lnum + count, #indent })
	vim.cmd("startinsert")
end, { desc = "Insert counted lines below" })

--Add comment below or above
map("n", "gco", "o<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", { desc = "Add Comment Below" })
map("n", "gcO", "O<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", { desc = "Add Comment Above" })

map("n", "]e", function()
	vim.diagnostic.jump({ count = 1, float = false, severity = vim.diagnostic.severity.ERROR })
end, { desc = "Goto Next Error" })
map("n", "[e", function()
	vim.diagnostic.jump({ count = -1, float = false, severity = vim.diagnostic.severity.ERROR })
end, { desc = "Goto Prev Error" })
map("n", "]w", function()
	vim.diagnostic.jump({ count = 1, float = false, severity = vim.diagnostic.severity.WARN })
end, { desc = "Goto Next Warning" })
map("n", "[w", function()
	vim.diagnostic.jump({ count = -1, float = false, severity = vim.diagnostic.severity.WARN })
end, { desc = "Goto Prev Warning" })

map("v", "J", "<cmd>m '>+1<CR>gv=gv")
map("v", "K", "<cmd>m '<-2<CR>gv=gv")

map("n", "K", function()
	require("hover").show()
end, { desc = "Show context help" })
map({ "v", "n" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
map({ "n" }, "<leader>qq", function()
	require("persistence").save()
	vim.cmd([[qa]])
end, { desc = "Quit" })
--Toggles
map("n", "<leader>uc", require("config.conceal").toggle, { desc = "Toggle source / rendered view" })
map("n", "<leader>up", util.opt_toggle_fun("paste", true, false, "paste"), { desc = "Toggle Paste" })
map("n", "<leader>uw", util.opt_toggle_fun("wrap", true, false, "wrap"), { desc = "Toggle Wrap" })

--Inspect
map("n", "<leader>si", vim.show_pos, { desc = "Show Inspect" })
map("n", "<leader>sI", "<cmd>InspectTree<cr>", { desc = "Show InspectTree" })

map("n", "<leader>-", "<c-w>s", { desc = "Split down" })
map("n", "<leader>|", "<c-w>v", { desc = "Split right" })
map("n", "<Up>", "<cmd>resize +2<cr>", { desc = "Increase window height" })
map("n", "<Down>", "<cmd>resize -2<cr>", { desc = "Decrease window height" })
map("n", "<Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease window width" })
map("n", "<Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase window width" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Enter Normal Mode" })
-- for i = 1, 18 do
-- 	map("i", "<f" .. tostring(i) .. ">", "<nop>", { desc = "disable function keys in insert mode" })
-- end
