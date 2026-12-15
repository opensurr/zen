-- ZenAI for Roblox: connects the window to your Ollama server (see config.json).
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
local ui = import("ui")

local function trim(value)
	return (tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Only one copy of the window at a time
if ENV.ZenAI_Window and ENV.ZenAI_Window.close then
	pcall(ENV.ZenAI_Window.close)
end

local cfg = config.load()
local baseUrl = cfg.assetsBaseUrl ~= "" and cfg.assetsBaseUrl or BASE
assets.ensure(baseUrl)

local history = {}
local busy = false
local window

local function personaPrompt()
	local persona = cfg.personas[cfg.persona] or cfg.personas.helpful or {}
	return tostring(persona.prompt or "You are ZenAI, a helpful assistant.")
end

-- Asks the server for its model list and shows the result in the title bar.
local function refreshStatus(onDone)
	task.spawn(function()
		local ok, models, err = ollama.tags(cfg)
		if ok then
			window.setStatus(true, "Connected · " .. #models .. " models")
		else
			window.setStatus(false, "Offline · " .. tostring(err):sub(1, 60))
		end
		if onDone then
			onDone(ok, models, err)
		end
	end)
end

local function send(text)
	if busy then
		return
	end
	busy = true
	window.setBusy(true)
	window.addMessage("user", text, true)
	table.insert(history, { role = "user", content = text })
	window.setTyping(true)

	task.spawn(function()
		-- the persona is the system message; the last 20 turns follow it
		local messages = { { role = "system", content = personaPrompt() } }
		for i = math.max(1, #history - 19), #history do
			table.insert(messages, history[i])
		end
		local ok, reply = ollama.chat(cfg, cfg.model, messages)
		window.setTyping(false)
		if ok then
			table.insert(history, { role = "assistant", content = reply })
			window.addMessage("assistant", reply, true)
		else
			window.addMessage("error", tostring(reply), true)
		end
		busy = false
		window.setBusy(false)
	end)
end

local function saveSettings(values)
	local port = tonumber(values.port)
	if not port or port % 1 ~= 0 or port < 1 or port > 65535 then
		window.setSettingsStatus("The port must be a whole number from 1 to 65535.")
		return
	end
	local ip = trim(values.ip):gsub("%s", "")
	if ip == "" then
		window.setSettingsStatus("Enter the server IP, for example 127.0.0.1.")
		return
	end
	local model = trim(values.model)
	if model == "" then
		window.setSettingsStatus("Enter a model name, for example llama3.2.")
		return
	end
	cfg.server.ip = ip
	cfg.server.port = port
	cfg.server.https = values.https == true
	cfg.model = model
	cfg.persona = values.persona or cfg.persona

	local saved, saveErr = pcall(config.save, cfg)
	window.setModel(cfg.model)
	window.setSettingsStatus(saved and "Saved to ZenAI/config.json. Testing…"
		or ("Could not save config.json: " .. tostring(saveErr)))
	refreshStatus(function(ok, models, err)
		if ok then
			window.setSettingsStatus("Connected to " .. config.url(cfg, "") .. " · " .. #models .. " models found.")
		else
			window.setSettingsStatus("Not connected: " .. tostring(err))
		end
	end)
end

window = ui.create(cfg, {
	onSend = send,
	onSave = saveSettings,
	onListModels = function()
		task.spawn(function()
			local ok, models, err = ollama.tags(cfg)
			window.showModels(models, (not ok) and err or nil)
		end)
	end,
	onNewChat = function()
		history = {}
		window.clearMessages()
	end,
	onClose = function()
		ENV.ZenAI_Window = nil
	end,
})
ENV.ZenAI_Window = window

refreshStatus()
