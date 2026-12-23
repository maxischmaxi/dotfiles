-- SUPER+h/j/k/l is caught by Hyprland, which runs focus-nav.sh
-- (~/.config/hypr/scripts). The script asks this nvim over its server socket
-- to move to the next split and carries on to tmux / Hyprland at the edge.
local M = {}

-- Returns 1 when the focus moved to another split, 0 at the edge.
function M.navigate(key)
	local win = vim.api.nvim_get_current_win()
	-- a float (picker, popup) has no neighbours
	if vim.api.nvim_win_get_config(win).relative ~= "" then
		return 0
	end
	vim.cmd("silent! wincmd " .. key)
	return vim.api.nvim_get_current_win() ~= win and 1 or 0
end

-- Publish the server socket on the tmux pane so the script can find it.
-- Not for an nvim nested in a :terminal, the outer one owns the pane.
local pane = vim.env.TMUX_PANE
if vim.env.TMUX and pane and not vim.env.NVIM then
	local group = vim.api.nvim_create_augroup("custom-tmux-navigator", { clear = true })
	local function publish()
		vim.system({ "tmux", "set-option", "-pt", pane, "@nvim_server", vim.v.servername })
	end
	publish()
	-- another nvim may have taken the pane while this one was suspended
	vim.api.nvim_create_autocmd("VimResume", { group = group, callback = publish })
	vim.api.nvim_create_autocmd("VimLeavePre", {
		group = group,
		callback = function()
			vim.system({ "tmux", "set-option", "-put", pane, "@nvim_server" }):wait(500)
		end,
	})
end

return M
