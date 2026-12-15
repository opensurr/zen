-- Picture generation through an Automatic1111 (Stable Diffusion WebUI) server started with --api.
-- The picture is saved in ZenAI/images and shown with getcustomasset.
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local HttpService = game:GetService("HttpService")
local http = ENV.ZenAI_import("http")

local M = {}
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

-- base64 text -> raw bytes (the picture data)
local function base64decode(data)
	local map = {}
	for i = 1, 64 do
		map[string.byte(B64, i)] = i - 1
	end
	data = (data:gsub("[^%w%+/=]", ""))
	local out = {}
	for i = 1, #data, 4 do
		local n, pad = 0, 0
		for j = 0, 3 do
			local c = data:byte(i + j)
			if c == nil or c == 61 then
				if c == 61 then
					pad = pad + 1
				end
				n = n * 64
			else
				n = n * 64 + map[c]
			end
		end
		out[#out + 1] = string.char(math.floor(n / 65536) % 256)
		if pad < 2 then
			out[#out + 1] = string.char(math.floor(n / 256) % 256)
		end
		if pad < 1 then
			out[#out + 1] = string.char(n % 256)
		end
	end
	return table.concat(out)
end
M.base64decode = base64decode

local counter = 0

-- Returns ok, path (or error text). The path can be given to getcustomasset.
function M.generate(cfg, prompt)
	local img = cfg.image or {}
	local base = tostring(img.url or ""):gsub("/+$", "")
	if base == "" then
		return false, "Set the image server URL in Settings."
	end
	local text = tostring(prompt or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then
		return false, "Write what the picture should show."
	end
	local steps = math.max(1, math.min(20, tonumber(img.steps) or 10))
	local body = HttpService:JSONEncode({
		prompt = text,
		negative_prompt = tostring(img.negative or ""),
		steps = steps,
		width = tonumber(img.width) or 1024,
		height = tonumber(img.height) or 768,
		cfg_scale = tonumber(img.cfgScale) or 2.0,
		sampler_name = "Euler a",
	})
	local ok, status, reply, err = http.request({
		url = base .. "/sdapi/v1/txt2img",
		method = "POST",
		headers = { ["Content-Type"] = "application/json" },
		body = body,
	})
	if not ok then
		return false, err or ("Image server answered HTTP " .. tostring(status))
	end
	local okJson, data = pcall(function()
		return HttpService:JSONDecode(reply)
	end)
	if not okJson or type(data) ~= "table" or type(data.images) ~= "table" or not data.images[1] then
		return false, "The image server did not return a picture."
	end
	local bytes = base64decode(tostring(data.images[1]))
	counter = counter + 1
	local folder = "ZenAI/images"
	if type(isfolder) == "function" and type(makefolder) == "function" then
		if not isfolder("ZenAI") then
			makefolder("ZenAI")
		end
		if not isfolder(folder) then
			makefolder(folder)
		end
	end
	local path = folder .. "/img-" .. tostring(os.time()) .. "-" .. tostring(counter) .. ".png"
	local wrote, writeErr = pcall(writefile, path, bytes)
	if not wrote then
		return false, "Could not save the picture: " .. tostring(writeErr)
	end
	return true, path
end

return M
