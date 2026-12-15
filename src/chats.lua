-- Chat history, saved to ZenAI/chats.json in the executor workspace.
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local HttpService = game:GetService("HttpService")

local M = {}
local FOLDER = "ZenAI"
local PATH = FOLDER .. "/chats.json"

local function hasFiles()
	return type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"
end

function M.load()
	local data = { chats = {}, currentId = nil }
	if not hasFiles() or not isfile(PATH) then
		return data
	end
	local okRead, text = pcall(readfile, PATH)
	if not okRead or not text or text == "" then
		return data
	end
	local okJson, parsed = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	if okJson and type(parsed) == "table" and type(parsed.chats) == "table" then
		return parsed
	end
	warn("ZenAI: chats.json is damaged. Starting with an empty history.")
	return data
end

function M.save(data)
	if not hasFiles() then
		return false
	end
	if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(FOLDER) then
		makefolder(FOLDER)
	end
	writefile(PATH, HttpService:JSONEncode(data))
	return true
end

function M.newChat(data)
	local id = tostring(os.time()) .. "-" .. tostring(math.random(10000, 99999))
	local chat = { id = id, title = "New chat", messages = {}, updated = os.time() }
	table.insert(data.chats, 1, chat)
	data.currentId = id
	return chat
end

function M.find(data, id)
	for _, chat in ipairs(data.chats) do
		if chat.id == id then
			return chat
		end
	end
	return nil
end

function M.delete(data, id)
	for i, chat in ipairs(data.chats) do
		if chat.id == id then
			table.remove(data.chats, i)
			break
		end
	end
	if data.currentId == id then
		data.currentId = data.chats[1] and data.chats[1].id or nil
	end
end

-- The first question becomes the title of the chat (shortened).
function M.titleFrom(chat, text)
	if chat.title ~= "New chat" then
		return
	end
	local short = tostring(text):gsub("%s+", " "):sub(1, 40)
	chat.title = short
end

return M
