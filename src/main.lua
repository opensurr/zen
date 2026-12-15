-- ZenAI for Roblox: the window, chat history, Ollama chat and picture generation.
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local FOLDER = "ZenAI"
local BASE = ENV.ZENAI_BASE or ""

-- Loads src/<name>.lua from the executor workspace, or from BASE when no local copy exists.
local cache = {}
local function readSource(path)
	if type(isfile) == "function" and type(readfile) == "function" and isfile(FOLDER .. "/" .. path) then
		return readfile(FOLDER .. "/" .. path)
	end
	if BASE == "" then
		error("ZenAI: no local copy of " .. path .. " and no BASE url. Check loader.lua.")
	end
	return game:HttpGet(BASE .. path)
end

local function import(name)
	if cache[name] then
		return cache[name]
	end
	local chunk, err = loadstring(readSource("src/" .. name .. ".lua"), name)
	if not chunk then
		error("ZenAI: could not load " .. name .. ": " .. tostring(err))
	end
	local module = chunk()
	cache[name] = module
	return module
end
ENV.ZenAI_import = import

local config = import("config")
local ollama = import("ollama")
local assets = import("assets")
local chats = import("chats")
local imagegen = import("imagegen")
local ui = import("ui")

local function trim(value)
	return (tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Only one window at a time
if ENV.ZenAI_Window and ENV.ZenAI_Window.close then
	pcall(ENV.ZenAI_Window.close)
end

local cfg = config.load()
assets.ensure(cfg.assetsBaseUrl ~= "" and cfg.assetsBaseUrl or BASE)

local store = chats.load()
if #store.chats == 0 then
	chats.newChat(store)
	chats.save(store)
end
local current = chats.find(store, store.currentId) or store.chats[1]
store.currentId = current.id
local busy = false
local window

local function persist()
	chats.save(store)
end

local function personaPrompt()
	local persona = (cfg.personas or {})[cfg.persona] or (cfg.personas or {}).helpful or {}
	return tostring(persona.prompt or "You are ZenAI, a helpful assistant.")
end

-- A plain-language message for the most common problems
local function explain(err)
	local text = tostring(err or "")
	local lower = text:lower()
	if lower:find("ssl") or lower:find("tls") or lower:find("handshake") then
		return "SSL error: Ollama uses plain HTTP. Open Settings and turn HTTPS off."
	end
	if lower:find("refused") or lower:find("timed out") or lower:find("timeout") then
		return "Could not reach the server. Check the IP and port, and that Ollama is running."
	end
	return text
end

local function refreshStatus(onDone)
	task.spawn(function()
		local ok, models, err = ollama.tags(cfg)
		if ok then
			window.setStatus(true, "Connected · " .. #models .. " models")
		else
			window.setStatus(false, "Offline · " .. explain(err):sub(1, 60))
		end
		if onDone then
			onDone(ok, models, err)
		end
	end)
end

local function renderChat()
	window.clearMessages()
	for _, m in ipairs(current.messages) do
		if m.kind == "image" then
			window.addImage(m.path, m.caption)
		else
			window.addMessage(m.role, m.content, false)
		end
	end
	window.setTitle(current.title)
	window.setHistory(store.chats, current.id)
end

local function sendChat(text)
	table.insert(current.messages, { role = "user", content = text })
	chats.titleFrom(current, text)
	window.addMessage("user", text, true)
	persist()
	window.setTyping(true, "Thinking…")
	task.spawn(function()
		local messages = { { role = "system", content = personaPrompt() } }
		local from = math.max(1, #current.messages - 19)
		for i = from, #current.messages do
			local m = current.messages[i]
			if (m.role == "user" or m.role == "assistant") and type(m.content) == "string" then
				table.insert(messages, { role = m.role, content = m.content })
			end
		end
		local ok, reply = ollama.chat(cfg, cfg.model, messages)
		window.setTyping(false)
		if ok then
			table.insert(current.messages, { role = "assistant", content = reply })
			window.addMessage("assistant", reply, true)
		else
			table.insert(current.messages, { role = "error", content = explain(reply) })
			window.addMessage("error", explain(reply), true)
		end
		persist()
		busy = false
		window.setBusy(false)
	end)
end

local function sendImage(prompt)
	table.insert(current.messages, { role = "user", content = "/image " .. prompt })
	chats.titleFrom(current, prompt)
	window.addMessage("user", "/image " .. prompt, true)
	persist()
	window.setTyping(true, "Painting…")
	task.spawn(function()
		local ok, pathOrErr = imagegen.generate(cfg, prompt)
		window.setTyping(false)
		if ok then
			table.insert(current.messages, { role = "assistant", kind = "image", path = pathOrErr, caption = prompt })
			window.addImage(pathOrErr, prompt)
		else
			table.insert(current.messages, { role = "error", content = tostring(pathOrErr) })
			window.addMessage("error", tostring(pathOrErr), true)
		end
		persist()
		busy = false
		window.setBusy(false)
	end)
end

local function send(text, mode)
	if busy or text == "" then
		return
	end
	busy = true
	window.setBusy(true)
	local imagePrompt = text:match("^/image%s+(.+)$") or (mode == "image" and text) or nil
	if imagePrompt then
		sendImage(imagePrompt)
	else
		sendChat(text)
	end
end

local function saveSettings(values)
	local parsed, parseErr = config.parseServer(values.ip)
	if not parsed then
		window.setSettingsStatus(parseErr)
		return
	end
	local port = tonumber(values.port) or parsed.port or 11434
	if port % 1 ~= 0 or port < 1 or port > 65535 then
		window.setSettingsStatus("The port must be a whole number from 1 to 65535.")
		return
	end
	local model = trim(values.model)
	if model == "" then
		window.setSettingsStatus("Enter a model name, for example llama3.2.")
		return
	end
	local width, height = tostring(values.imageSize or ""):match("(%d+)%s*[xX×*]%s*(%d+)")
	cfg.server.ip = parsed.host
	cfg.server.port = port
	cfg.server.https = values.https == true or parsed.https
	cfg.model = model
	cfg.persona = values.persona or cfg.persona
	cfg.image.url = trim(values.imageUrl) ~= "" and trim(values.imageUrl) or cfg.image.url
	cfg.image.width = tonumber(width) or cfg.image.width
	cfg.image.height = tonumber(height) or cfg.image.height
	cfg.image.steps = math.max(1, math.min(20, tonumber(values.imageSteps) or cfg.image.steps))
	cfg.image.negative = tostring(values.imageNegative or cfg.image.negative)

	local saved, saveErr = pcall(config.save, cfg)
	window.setModel(cfg.model)
	window.setSettingsStatus(saved and "Saved to ZenAI/config.json. Testing…"
		or ("Could not save config.json: " .. tostring(saveErr)))
	refreshStatus(function(ok, models, err)
		if ok then
			window.setSettingsStatus("Connected to " .. config.url(cfg, "") .. " · " .. #models .. " models.")
		else
			window.setSettingsStatus("Not connected: " .. explain(err))
		end
	end)
end

window = ui.create(cfg, {
	onSend = send,
	onSave = saveSettings,
	onListModels = function()
		task.spawn(function()
			local ok, models, err = ollama.tags(cfg)
			window.showModels(models, (not ok) and explain(err) or nil)
		end)
	end,
	onNewChat = function()
		chats.newChat(store)
		current = store.chats[1]
		persist()
		renderChat()
	end,
	onSelect = function(id)
		local found = chats.find(store, id)
		if found then
			current = found
			store.currentId = id
			persist()
			renderChat()
		end
	end,
	onDelete = function(id)
		chats.delete(store, id)
		if #store.chats == 0 then
			chats.newChat(store)
		end
		current = chats.find(store, store.currentId) or store.chats[1]
		store.currentId = current.id
		persist()
		renderChat()
	end,
	onTheme = function(mode)
		cfg.theme = mode
		pcall(config.save, cfg)
		window.applyTheme(mode)
	end,
	onCopy = function() end,
	onClose = function()
		ENV.ZenAI_Window = nil
	end,
})
ENV.ZenAI_Window = window
window.applyTheme(cfg.theme or "dark")
renderChat()
refreshStatus()
