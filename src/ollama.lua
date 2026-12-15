-- The Ollama API (default port 11434): model list and chat.
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local HttpService = game:GetService("HttpService")
local http = ENV.ZenAI_import("http")
local config = ENV.ZenAI_import("config")

local M = {}

local function decode(body)
	local ok, value = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if ok then
		return value
	end
	return nil
end

-- GET /api/tags  ->  ok, list of model names, error
function M.tags(cfg)
	local ok, status, body, err = http.request({
		url = config.url(cfg, "/api/tags"),
		method = "GET",
	})
	if not ok then
		return false, {}, err or ("HTTP " .. tostring(status))
	end
	local data = decode(body)
	if type(data) ~= "table" or type(data.models) ~= "table" then
		return false, {}, "The server answered, but not with an Ollama model list."
	end
	local names = {}
	for _, model in ipairs(data.models) do
		if model.name then
			table.insert(names, model.name)
		end
	end
	table.sort(names)
	return true, names, nil
end

-- POST /api/chat (no streaming)  ->  ok, reply text or error text
function M.chat(cfg, model, messages)
	local payload = HttpService:JSONEncode({
		model = model,
		messages = messages,
		stream = false,
		options = { temperature = 0.7 },
	})
	local ok, status, body, err = http.request({
		url = config.url(cfg, "/api/chat"),
		method = "POST",
		headers = { ["Content-Type"] = "application/json" },
		body = payload,
	})
	if not ok then
		-- Ollama explains errors in JSON, e.g. {"error":"model not found"}
		local failure = decode(body or "")
		if type(failure) == "table" and failure.error then
			return false, tostring(failure.error)
		end
		return false, err or ("HTTP " .. tostring(status))
	end
	local data = decode(body)
	if type(data) ~= "table" then
		return false, "The server answered, but not with JSON."
	end
	if data.error then
		return false, tostring(data.error)
	end
	if type(data.message) ~= "table" or type(data.message.content) ~= "string" then
		return false, "No reply in the answer."
	end
	return true, data.message.content
end

return M
