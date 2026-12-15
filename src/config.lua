-- config.json in the executor workspace:  ZenAI/config.json
local HttpService = game:GetService("HttpService")

local FOLDER = "ZenAI"
local PATH = FOLDER .. "/config.json"

local M = {}

local DEFAULT = {
	server = { ip = "127.0.0.1", port = 11434, https = false },
	model = "llama3.2",
	persona = "helpful",
	personas = {
		helpful = { name = "Helpful", prompt = "You are ZenAI, a clear and friendly assistant. Answer briefly and accurately, in English." },
		coder = { name = "Coder", prompt = "You are ZenAI, an expert programmer. Give short, correct code with a brief explanation." },
		teacher = { name = "Teacher", prompt = "You are ZenAI, a patient teacher. Explain step by step with simple examples." },
	},
	assetsBaseUrl = "",
	timeoutSeconds = 120,
}

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in pairs(value) do
		out[k] = copy(v)
	end
	return out
end

-- values from the file win; missing keys keep the defaults
local function merge(base, over)
	for k, v in pairs(over) do
		if type(v) == "table" and type(base[k]) == "table" then
			merge(base[k], v)
		else
			base[k] = v
		end
	end
	return base
end

local function hasFiles()
	return type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"
end

function M.ensureFolder()
	if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(FOLDER) then
		makefolder(FOLDER)
	end
end

function M.load()
	local cfg = copy(DEFAULT)
	if not hasFiles() then
		return cfg
	end
	if isfile(PATH) then
		local okRead, data = pcall(readfile, PATH)
		if okRead and data and data ~= "" then
			local okJson, parsed = pcall(function()
				return HttpService:JSONDecode(data)
			end)
			if okJson and type(parsed) == "table" then
				merge(cfg, parsed)
			else
				warn("ZenAI: config.json is not valid JSON. Using the defaults until it is fixed.")
			end
		end
	else
		M.save(cfg)
	end
	return cfg
end

function M.save(cfg)
	if not hasFiles() then
		return false
	end
	M.ensureFolder()
	writefile(PATH, HttpService:JSONEncode(cfg))
	return true
end

-- http://ip:port/path  (or https)
function M.url(cfg, path)
	local server = cfg.server or {}
	local scheme = server.https and "https://" or "http://"
	return scheme .. tostring(server.ip) .. ":" .. tostring(server.port) .. path
end

return M
