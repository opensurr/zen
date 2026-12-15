-- Palettes for the two modes. Both match the ZenAI site: dark is the default.
local M = {}

local PALETTES = {
	dark = {
		bg = Color3.fromRGB(11, 11, 13),
		panel = Color3.fromRGB(21, 21, 26),
		surface = Color3.fromRGB(30, 30, 36),
		surface2 = Color3.fromRGB(38, 38, 46),
		border = Color3.fromRGB(42, 42, 50),
		text = Color3.fromRGB(236, 236, 240),
		text2 = Color3.fromRGB(154, 154, 163),
		muted = Color3.fromRGB(110, 110, 120),
		user = Color3.fromRGB(38, 38, 46),
		accent = Color3.fromRGB(236, 236, 240),
		accentText = Color3.fromRGB(11, 11, 13),
		icon = Color3.fromRGB(154, 154, 163),
		ok = Color3.fromRGB(74, 222, 128),
		bad = Color3.fromRGB(248, 113, 113),
	},
	light = {
		bg = Color3.fromRGB(244, 244, 246),
		panel = Color3.fromRGB(255, 255, 255),
		surface = Color3.fromRGB(233, 233, 237),
		surface2 = Color3.fromRGB(225, 225, 231),
		border = Color3.fromRGB(214, 214, 222),
		text = Color3.fromRGB(17, 17, 20),
		text2 = Color3.fromRGB(88, 88, 98),
		muted = Color3.fromRGB(140, 140, 150),
		user = Color3.fromRGB(228, 228, 233),
		accent = Color3.fromRGB(17, 17, 20),
		accentText = Color3.fromRGB(255, 255, 255),
		icon = Color3.fromRGB(88, 88, 98),
		ok = Color3.fromRGB(22, 163, 74),
		bad = Color3.fromRGB(220, 38, 38),
	},
}

M.regular = Enum.Font.Gotham
M.bold = Enum.Font.GothamBold

function M.get(mode)
	return PALETTES[mode] or PALETTES.dark
end

function M.modes()
	return { "dark", "light" }
end

return M
