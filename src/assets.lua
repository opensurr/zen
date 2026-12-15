-- Logo and icons: downloaded once into ZenAI/assets, then shown with getcustomasset.
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local http = ENV.ZenAI_import("http")
local icons = ENV.ZenAI_import("icons")

local M = {}
local FOLDER = "ZenAI"

local function makeFolders(path)
	if type(isfolder) ~= "function" or type(makefolder) ~= "function" then
		return
	end
	local acc = nil
	for part in string.gmatch(path, "[^/]+") do
		acc = acc and (acc .. "/" .. part) or part
		if not isfolder(acc) then
			makefolder(acc)
		end
	end
end

function M.localPath(rel)
	return FOLDER .. "/assets/" .. rel
end

-- rel is e.g. "logo.png" or "icons/send-plane-fill.png". Returns an rbxasset id, or "" if unavailable.
function M.image(rel)
	local path = M.localPath(rel)
	if type(isfile) == "function" and not isfile(path) then
		return ""
	end
	if type(getcustomasset) == "function" then
		local ok, id = pcall(getcustomasset, path)
		if ok and id then
			return id
		end
	end
	if type(getsynasset) == "function" then
		local ok, id = pcall(getsynasset, path)
		if ok and id then
			return id
		end
	end
	return ""
end

-- Downloads anything missing from baseUrl/assets/. Returns how many files were downloaded.
function M.ensure(baseUrl)
	local list = { "logo.png" }
	for _, file in ipairs(icons.files()) do
		table.insert(list, "icons/" .. file)
	end
	local downloaded = 0
	if type(writefile) ~= "function" or not baseUrl or baseUrl == "" then
		return downloaded
	end
	for _, rel in ipairs(list) do
		local path = M.localPath(rel)
		if not (type(isfile) == "function" and isfile(path)) then
			makeFolders(path:match("^(.*)/[^/]+$"))
			local ok, body = pcall(http.get, baseUrl .. "assets/" .. rel)
			if ok and body and body ~= "" then
				writefile(path, body)
				downloaded = downloaded + 1
			else
				warn("ZenAI: could not download " .. rel)
			end
		end
	end
	return downloaded
end

return M
