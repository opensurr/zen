-- ZenAI for Roblox: run this with your executor.
-- Put YOUR GitHub raw folder here (the folder that contains src/ and assets/).
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local BASE = "https://raw.githubusercontent.com/opensurr/zen/main/"

-- Use the local copy in the executor workspace if it exists, otherwise download from BASE.
ENV.ZENAI_BASE = BASE
local source
if type(isfile) == "function" and type(readfile) == "function" and isfile("ZenAI/src/main.lua") then
	source = readfile("ZenAI/src/main.lua")
else
	source = game:HttpGet(BASE .. "src/main.lua")
end
local chunk, err = loadstring(source, "ZenAI/main")
if not chunk then
	error("ZenAI: could not load the main module: " .. tostring(err))
end
chunk()
