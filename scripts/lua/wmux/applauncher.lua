local HOME = os.getenv("HOME") or "~"

if hs or arg and arg[1] == "karabiner" then
	local menu_apps = {
		"Alfred 6",
		"Alfred 5",
		"Raycast",
		"Look",
	}
	local function app_exists(name)
		local path = "/Applications/" .. name .. ".app"
		local result = os.execute("test -d " .. string.format("%q", path))
		return result == true or result == 0
	end
	local menu = menu_apps[1]
	for _, app in ipairs(menu_apps) do
		if app_exists(app) then
			menu = app
			break
		end
	end
	return {
		browser = "open -a zen.app",
		terminal = "/Applications/kitty.app/Contents/MacOS/kitty --detach -1 -d '~'",
		filemgr = "/Applications/kitty.app/Contents/MacOS/kitty --detach -1 -d '~' yazi",
		qq = "open -a QQ.app",
		pdfviewer = "open -a sioyek.app",
		wechat = "open -a WeChat.app",
		menu = "open -a '" .. menu .. ".app'",
	}
elseif hl or arg and arg[1] == "keyd" then
	return {
		terminal = "kitty",
		browser = "zen || zen-browser",
		filemgr = "kitty yazi",
		qq = HOME .. "/.local/bin/qq",
		wechat = "wechat-universal",
		menu = "wofi --show drun -i",
		pdfviewer = HOME .. "/.local/bin/sioyek",
	}
end
return {}
