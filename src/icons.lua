-- Remix Icon names used by the UI (files are in assets/icons, converted from remixicon 4.9.1)
local M = {}

M.map = {
	send = "send-plane-fill",
	new = "chat-new-line",
	settings = "settings-3-line",
	close = "close-line",
	minimize = "subtract-line",
	bot = "robot-2-line",
	history = "history-line",
	refresh = "refresh-line",
	copy = "file-copy-line",
	trash = "delete-bin-line",
	check = "check-line",
	down = "arrow-down-s-line",
	up = "arrow-up-s-line",
	sparkle = "sparkling-2-line",
	menu = "menu-line",
	search = "search-line",
	cpu = "cpu-line",
	stop = "stop-circle-line",
	server = "server-line",
	drag = "drag-move-2-line",
	wifi = "wifi-line",
	warning = "error-warning-line",
	user = "user-3-line",
	chat = "chat-3-line",
	left = "arrow-left-s-line",
	info = "information-line",
	sun = "sun-line",
	moon = "moon-line",
	gallery = "image-2-line",
	image = "image-line",
	back = "arrow-left-line",
	chevron = "arrow-right-s-line",
}

-- "icons/send-plane-fill.png" for the name "send"
function M.path(name)
	local file = M.map[name]
	if not file then
		return nil
	end
	return "icons/" .. file .. ".png"
end

-- every icon file name (used to download the assets)
function M.files()
	local out = {}
	for _, file in pairs(M.map) do
		table.insert(out, file .. ".png")
	end
	return out
end

return M
