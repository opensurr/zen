-- The ZenAI window. One layout for every screen:
--   desktop / tablet: a floating window you can drag, with a history column on the left
--   phone: full screen, history slides in from the left
-- Light and dark themes switch with one button and every colour updates.
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Themes = ENV.ZenAI_import("theme")
local assets = ENV.ZenAI_import("assets")
local icons = ENV.ZenAI_import("icons")

local M = {}

local BREAKPOINT = 700          -- below this width the window is full screen
local DRAWER_W = 232            -- history column on desktop
local TOP_H = 52
local COMPOSER_H = 74

local palette = Themes.get("dark")
local painted = {}              -- {obj, prop, key} everything whose colour follows the theme

local function paintAll()
	for i = #painted, 1, -1 do
		local p = painted[i]
		if p.obj.Parent == nil then
			table.remove(painted, i)
		else
			p.obj[p.prop] = palette[p.key]
		end
	end
end

local function themed(obj, prop, key)
	table.insert(painted, { obj = obj, prop = prop, key = key })
	obj[prop] = palette[key]
	return obj
end

local function tween(obj, seconds, props, style, direction)
	local info = TweenInfo.new(seconds or 0.3, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function make(class, props, parent)
	local inst = Instance.new(class)
	for key, value in pairs(props or {}) do
		inst[key] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(parent, radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, parent)
end

local function stroke(parent, key)
	local s = make("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
	themed(s, "Color", key or "border")
	return s
end

local function padding(parent, px)
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px),
		PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px),
	}, parent)
end

local function label(value, props, parent, key)
	local p = {
		Text = value, Font = Themes.regular, TextSize = 14, BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true, RichText = false, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	local t = make("TextLabel", p, parent)
	themed(t, "TextColor3", key or "text")
	return t
end

local function iconImage(name, size, parent, extra, key)
	local path = icons.path(name)
	local p = {
		BackgroundTransparency = 1, Size = UDim2.new(0, size, 0, size), ScaleType = Enum.ScaleType.Fit,
		Image = path and assets.image(path) or "",
	}
	for k, v in pairs(extra or {}) do
		p[k] = v
	end
	local img = make("ImageLabel", p, parent)
	themed(img, "ImageColor3", key or "icon")
	return img
end

-- A square icon button. Hover fills the icon from the bottom (infill), leaving drains it (unfill).
local function iconButton(name, size, parent, props)
	local btn = make("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, ClipsDescendants = true,
		BackgroundTransparency = 1, Size = UDim2.new(0, size, 0, size),
	}, parent)
	corner(btn, math.floor(size / 3))
	local iconSize = math.floor(size * 0.5)
	local img = iconImage(name, iconSize, btn, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	})
	local clip = make("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 0),
	}, btn)
	local path = icons.path(name)
	local hot = make("ImageLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -math.floor((size - iconSize) / 2)),
		Size = UDim2.new(0, iconSize, 0, iconSize), ScaleType = Enum.ScaleType.Fit,
		Image = path and assets.image(path) or "",
	}, clip)
	themed(hot, "ImageColor3", "text")
	btn.MouseEnter:Connect(function()
		tween(clip, 0.42, { Size = UDim2.new(1, 0, 1, 0) })
	end)
	btn.MouseLeave:Connect(function()
		tween(clip, 0.32, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	end)
	btn.Activated:Connect(function()
		tween(btn, 0.1, { Size = UDim2.new(0, size * 0.9, 0, size * 0.9) })
		task.delay(0.1, function()
			tween(btn, 0.25, { Size = UDim2.new(0, size, 0, size) }, Enum.EasingStyle.Back)
		end)
	end)
	for k, v in pairs(props or {}) do
		btn[k] = v
	end
	return btn, img, hot
end

-- Two strokes draw a check mark (used when a reply is copied).
local function drawCheck(button)
	local holder = make("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = (button.ZIndex or 1) + 2,
	}, button)
	local a = make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.42, 0, 0.56, 0),
		Size = UDim2.new(0, 0, 0, 2.5), Rotation = 45,
	}, holder)
	local b = make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.52, 0, 0.5, 0),
		Size = UDim2.new(0, 0, 0, 2.5), Rotation = -45,
	}, holder)
	themed(a, "BackgroundColor3", "ok")
	themed(b, "BackgroundColor3", "ok")
	corner(a, 2)
	corner(b, 2)
	tween(a, 0.22, { Size = UDim2.new(0, 7, 0, 2.5) })
	task.spawn(function()
		task.wait(0.22)
		tween(b, 0.26, { Size = UDim2.new(0, 13, 0, 2.5) })
		task.wait(1.3)
		tween(a, 0.3, { BackgroundTransparency = 1 })
		tween(b, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.32)
		holder:Destroy()
	end)
end

local function safeParent()
	local okHui, hui = pcall(function()
		return gethui and gethui()
	end)
	if okHui and hui then
		return hui
	end
	local okCore, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and core then
		return core
	end
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function viewport()
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize then
		return cam.ViewportSize
	end
	return Vector2.new(1280, 720)
end

local function isPhone()
	local vp = viewport()
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	return vp.X < BREAKPOINT or touch
end

local function assetFor(path)
	if type(getcustomasset) == "function" and path then
		local ok, id = pcall(getcustomasset, path)
		if ok then
			return id
		end
	end
	return ""
end

-- cfg: loaded config. handlers: onSend, onSave, onListModels, onNewChat, onSelect, onDelete, onTheme, onClose, onCopy
function M.create(cfg, handlers)
	palette = Themes.get(cfg.theme or "dark")
	local connections = {}
	local function bind(signal, fn)
		table.insert(connections, signal:Connect(fn))
	end

	local gui = make("ScreenGui", {
		Name = "ZenAI", ResetOnSpawn = false, IgnoreGuiInset = true,
		DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	gui.Parent = safeParent()

	local win = make("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ClipsDescendants = true }, gui)
	themed(win, "BackgroundColor3", "bg")
	local winCorner = corner(win, 16)
	stroke(win)

	local state = { phone = false, drawer = true, settings = false, mode = "chat", selected = nil }

	-- ---------- top bar ----------
	local top = make("Frame", { Name = "TopBar", Size = UDim2.new(1, 0, 0, TOP_H), BorderSizePixel = 0 }, win)
	themed(top, "BackgroundColor3", "panel")
	local menuBtn = iconButton("menu", 36, top, { Position = UDim2.new(0, 8, 0.5, -18) })
	local logo = make("ImageLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(0, 52, 0.5, -13),
		Image = assetFor(assets.localPath("logo.png")), ScaleType = Enum.ScaleType.Fit,
	}, top)
	local titleText = label("ZenAI", {
		Font = Themes.bold, TextSize = 16, Position = UDim2.new(0, 84, 0, 0), Size = UDim2.new(0, 160, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center,
	}, top)
	local statusDot = make("Frame", { BorderSizePixel = 0, Size = UDim2.new(0, 8, 0, 8), Position = UDim2.new(0, 84, 0.5, 9) }, top)
	corner(statusDot, 4)
	themed(statusDot, "BackgroundColor3", "muted")
	local statusText = label("Checking…", {
		TextSize = 11, Position = UDim2.new(0, 98, 0, 0), Size = UDim2.new(0, 170, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, top, "text2")

	local closeBtn = iconButton("close", 36, top, {})
	local settingsBtn = iconButton("settings", 36, top, {})
	local themeBtn, themeIcon, themeHot = iconButton(cfg.theme == "light" and "moon" or "sun", 36, top, {})
	local newBtn = iconButton("new", 36, top, {})

	-- ---------- history column ----------
	local drawer = make("Frame", { Name = "History", BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, TOP_H), ZIndex = 4 }, win)
	themed(drawer, "BackgroundColor3", "panel")
	local drawerTitle = label("Chat history", {
		Font = Themes.bold, TextSize = 12, Position = UDim2.new(0, 14, 0, 12), Size = UDim2.new(1, -28, 0, 16),
		AutomaticSize = Enum.AutomaticSize.None, ZIndex = 4,
	}, drawer, "text2")
	local historyList = make("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 36),
		Size = UDim2.new(1, 0, 1, -36), CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = palette.muted, ZIndex = 4,
	}, drawer)
	padding(historyList, 8)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, historyList)
	local dimmer = make("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -TOP_H), Position = UDim2.new(0, 0, 0, TOP_H),
		Visible = false, ZIndex = 3,
	}, win)

	-- ---------- main column ----------
	local main = make("Frame", { Name = "Main", BackgroundTransparency = 1, BorderSizePixel = 0 }, win)
	local messages = make("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = palette.muted,
	}, main)
	padding(messages, 14)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, messages)

	local emptyFrame = make("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0 }, main)
	local emptyTitle = label("How may I help you today?", {
		Font = Themes.bold, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.new(0, 16, 0.5, -64),
		Size = UDim2.new(1, -32, 0, 60), AutomaticSize = Enum.AutomaticSize.None,
	}, emptyFrame)
	label("Ask anything. Answers come from your own model server.", {
		TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 16, 0.5, 4),
		Size = UDim2.new(1, -32, 0, 40), AutomaticSize = Enum.AutomaticSize.None,
	}, emptyFrame, "text2")

	-- composer
	local composer = make("Frame", { BorderSizePixel = 0 }, main)
	themed(composer, "BackgroundColor3", "panel")
	corner(composer, 22)
	stroke(composer)
	local input = make("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -62, 0, 24),
		ClearTextOnFocus = false, Text = "", PlaceholderText = "Ask me something, or /image a red fox",
		Font = Themes.regular, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, MultiLine = false,
	}, composer)
	themed(input, "TextColor3", "text")
	themed(input, "PlaceholderColor3", "muted")
	local modeBtn = make("TextButton", {
		Text = "Chat", Font = Themes.bold, TextSize = 11, AutoButtonColor = false, BorderSizePixel = 0,
		Position = UDim2.new(0, 12, 1, -30), Size = UDim2.new(0, 84, 0, 22),
	}, composer)
	corner(modeBtn, 11)
	themed(modeBtn, "BackgroundColor3", "surface")
	themed(modeBtn, "TextColor3", "text2")
	local sendBtn = make("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, Position = UDim2.new(1, -46, 1, -44),
		Size = UDim2.new(0, 34, 0, 34),
	}, composer)
	corner(sendBtn, 17)
	themed(sendBtn, "BackgroundColor3", "accent")
	iconImage("send", 17, sendBtn, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) }, "accentText")

	-- ---------- settings (covers the main column) ----------
	local settings = make("Frame", { Name = "Settings", Visible = false, BorderSizePixel = 0, ZIndex = 6 }, win)
	themed(settings, "BackgroundColor3", "bg")
	local form = make("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = palette.muted, ZIndex = 6,
	}, settings)
	padding(form, 18)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, form)
	local order = 0
	local function nextOrder()
		order = order + 1
		return order
	end
	local function row(captionText)
		local holder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = nextOrder(), ZIndex = 6 }, form)
		label(captionText, { TextSize = 11, Size = UDim2.new(1, 0, 0, 14), ZIndex = 6 }, holder, "text2")
		return holder
	end
	local function field(captionText, value, placeholder)
		local holder = row(captionText)
		local box = make("TextBox", {
			BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 20), Size = UDim2.new(1, 0, 0, 34),
			ClearTextOnFocus = false, Text = tostring(value or ""), PlaceholderText = placeholder or "",
			Font = Themes.regular, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
		}, holder)
		themed(box, "BackgroundColor3", "surface")
		themed(box, "TextColor3", "text")
		themed(box, "PlaceholderColor3", "muted")
		corner(box, 10)
		padding(box, 10)
		return box
	end
	local function button(text, key, parent)
		local b = make("TextButton", {
			Text = text, Font = Themes.bold, TextSize = 13, AutoButtonColor = false, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 38), LayoutOrder = nextOrder(), ZIndex = 6,
		}, parent or form)
		themed(b, "BackgroundColor3", key or "surface")
		themed(b, "TextColor3", key == "accent" and "accentText" or "text")
		corner(b, 10)
		return b
	end

	label("Settings", { Font = Themes.bold, TextSize = 20, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = nextOrder(), ZIndex = 6 }, form)
	local ipBox = field("Server (IP or http://ip:port)", cfg.server.ip, "127.0.0.1")
	local portBox = field("Ollama port (default 11434)", cfg.server.port, "11434")
	local modelBox = field("Model name", cfg.model, "llama3.2")

	local httpsOn = cfg.server.https == true
	local httpsBtn = button(httpsOn and "HTTPS: on" or "HTTPS: off (Ollama uses plain HTTP)", "surface")
	bind(httpsBtn.Activated, function()
		httpsOn = not httpsOn
		httpsBtn.Text = httpsOn and "HTTPS: on" or "HTTPS: off (Ollama uses plain HTTP)"
	end)

	local personaKeys = {}
	for k in pairs(cfg.personas or {}) do
		table.insert(personaKeys, k)
	end
	table.sort(personaKeys)
	local personaIndex = 1
	for i, key in ipairs(personaKeys) do
		if key == cfg.persona then
			personaIndex = i
		end
	end
	local personaBtn = button("", "surface")
	local personaPrompt = label("", { TextSize = 11, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), ZIndex = 6 }, form, "text2")
	local function showPersona()
		local key = personaKeys[personaIndex]
		local p = (cfg.personas or {})[key] or {}
		personaBtn.Text = "Persona: " .. tostring(p.name or key) .. "  (tap to change)"
		personaPrompt.Text = tostring(p.prompt or "")
	end
	showPersona()
	bind(personaBtn.Activated, function()
		personaIndex = personaIndex % #personaKeys + 1
		showPersona()
	end)

	label("Image generation (Automatic1111 server)", { Font = Themes.bold, TextSize = 13, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nextOrder(), ZIndex = 6 }, form)
	local imgUrlBox = field("Image server URL", cfg.image.url, "http://127.0.0.1:7860")
	local imgSizeBox = field("Size (width x height)", tostring(cfg.image.width) .. " x " .. tostring(cfg.image.height), "1024 x 768")
	local imgStepsBox = field("Steps (1 to 20, normal 10)", cfg.image.steps, "10")
	local imgNegBox = field("Negative prompt (added to every picture)", cfg.image.negative, "blurry, low quality")

	local listBtn = button("Load models from the server", "surface")
	local modelsHolder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 6 }, form)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, modelsHolder)
	bind(listBtn.Activated, function()
		handlers.onListModels()
	end)

	local saveBtn = button("Save and test", "accent")
	local settingsStatus = label("", { TextSize = 12, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(), ZIndex = 6 }, form, "text2")
	local backBtn = button("Back to chat", "bg")
	themed(backBtn, "TextColor3", "text2")

	bind(saveBtn.Activated, function()
		handlers.onSave({
			ip = ipBox.Text, port = portBox.Text, model = modelBox.Text, https = httpsOn,
			persona = personaKeys[personaIndex], imageUrl = imgUrlBox.Text, imageSize = imgSizeBox.Text,
			imageSteps = imgStepsBox.Text, imageNegative = imgNegBox.Text,
		})
	end)

	-- ---------- layout: floating window on desktop, full screen on phone ----------
	local ctrl = {}

	local function applyLayout()
		local vp = viewport()
		local phone = isPhone()
		state.phone = phone
		local topH = phone and 56 or TOP_H
		top.Size = UDim2.new(1, 0, 0, topH)
		if phone then
			win.Size = UDim2.new(1, 0, 1, 0)
			win.Position = UDim2.new(0.5, 0, 0.5, 0)
			winCorner.CornerRadius = UDim.new(0, 0)
		else
			local w = math.min(820, vp.X - 40)
			local h = math.min(600, vp.Y - 40)
			win.Size = UDim2.new(0, w, 0, h)
			winCorner.CornerRadius = UDim.new(0, 16)
			if not placed then
				win.Position = UDim2.new(0.5, 0, 0.5, 0)
			end
		end
		-- phone: the history slides over the chat; desktop: it sits beside the chat
		local drawerShown = state.drawer
		drawer.Size = phone and UDim2.new(0.78, 0, 1, -topH) or UDim2.new(0, DRAWER_W, 1, -topH)
		drawer.Position = UDim2.new(0, phone and (drawerShown and 0 or -DRAWER_W) or 0, 0, topH)
		drawer.Visible = drawerShown
		dimmer.Visible = phone and drawerShown
		dimmer.Position = UDim2.new(0, 0, 0, topH)
		dimmer.Size = UDim2.new(1, 0, 1, -topH)
		local beside = drawerShown and not phone
		main.Position = UDim2.new(0, beside and DRAWER_W or 0, 0, topH)
		main.Size = UDim2.new(1, beside and -DRAWER_W or 0, 1, -topH)
		messages.Position = UDim2.new(0, 0, 0, 0)
		messages.Size = UDim2.new(1, 0, 1, -(COMPOSER_H + 12))
		emptyFrame.Position = UDim2.new(0, 0, 0, 0)
		emptyFrame.Size = UDim2.new(1, 0, 1, -(COMPOSER_H + 12))
		composer.Position = UDim2.new(0, 12, 1, -(COMPOSER_H + 12))
		composer.Size = UDim2.new(1, -24, 0, COMPOSER_H)
		input.Size = UDim2.new(1, -62, 0, 24)
		settings.Position = UDim2.new(0, 0, 0, topH)
		settings.Size = UDim2.new(1, 0, 1, -topH)
		drawerTitle.Visible = true
		closeBtn.Visible = phone
		closeBtn.Position = UDim2.new(1, -44, 0.5, -18)
		settingsBtn.Position = UDim2.new(1, phone and -132 or -146, 0.5, -18)
		themeBtn.Position = UDim2.new(1, phone and -96 or -110, 0.5, -18)
		newBtn.Position = UDim2.new(1, phone and -60 or -74, 0.5, -18)
		statusText.Size = UDim2.new(0, phone and 110 or 170, 1, 0)
		titleText.Size = UDim2.new(0, 120, 1, 0)
		titleText.Position = UDim2.new(0, phone and 80 or 84, 0, 0)
		statusDot.Position = UDim2.new(0, phone and 80 or 84, 0.5, 9)
		statusText.Position = UDim2.new(0, phone and 94 or 98, 0, 0)
		logo.Position = UDim2.new(0, phone and 46 or 52, 0.5, -13)
		menuBtn.Position = UDim2.new(0, 8, 0.5, -18)
	end

	-- drag the window by its title bar (desktop and tablet; phones are full screen)
	local dragging, dragStart, startPos = false, nil, nil
	local placed = false
	bind(top.InputBegan, function(input2)
		if state.phone then
			return
		end
		if input2.UserInputType == Enum.UserInputType.MouseButton1 or input2.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input2.Position
			startPos = win.Position
			bind(input2.Changed, function()
				if input2.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	bind(UserInputService.InputChanged, function(input2)
		if not dragging then
			return
		end
		if input2.UserInputType ~= Enum.UserInputType.MouseMovement and input2.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local vp = viewport()
		local delta = input2.Position - dragStart
		local x = startPos.X.Offset + delta.X
		local y = startPos.Y.Offset + delta.Y
		local size = win.AbsoluteSize or Vector2.new(400, 300)
		local halfW, halfH = size.X / 2, size.Y / 2
		-- keep the window on screen
		local centreX = vp.X / 2 + x
		local centreY = vp.Y / 2 + y
		local clampedX = math.max(halfW, math.min(vp.X - halfW, centreX)) - vp.X / 2
		local clampedY = math.max(halfH, math.min(vp.Y - halfH, centreY)) - vp.Y / 2
		win.Position = UDim2.new(0.5, clampedX, 0.5, clampedY)
		placed = true
	end)

	-- ---------- chat content ----------
	local rows = {}
	local messageCount = 0
	local typing = nil
	local typingOn = false

	local function scrollToEnd()
		task.defer(function()
			local maxY = math.max(0, messages.AbsoluteCanvasSize.Y - messages.AbsoluteWindowSize.Y)
			messages.CanvasPosition = Vector2.new(0, maxY)
		end)
	end

	local function nextRowOrder()
		messageCount = messageCount + 1
		return messageCount
	end

	local function addRow(role)
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextRowOrder() }, messages)
		make("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6),
			HorizontalAlignment = role == "user" and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left,
		}, row)
		table.insert(rows, row)
		emptyFrame.Visible = false
		return row
	end

	function ctrl.addMessage(role, body, animate)
		local row = addRow(role)
		local isUser = role == "user"
		local bubble = make("Frame", {
			BorderSizePixel = 0, BackgroundTransparency = isUser and 0 or 1,
			Size = isUser and UDim2.new(0.8, 0, 0, 0) or UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		}, row)
		if isUser then
			themed(bubble, "BackgroundColor3", "user")
			corner(bubble, 16)
			padding(bubble, 12)
		end
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, bubble)
		local line = label(body, {
			TextSize = 14, TextTransparency = animate and 1 or 0,
			TextColor3 = role == "error" and palette.bad or palette.text,
		}, bubble)
		if role == "error" then
			themed(line, "TextColor3", "bad")
		end
		if animate then
			tween(line, 0.35, { TextTransparency = 0 })
		end
		if role == "assistant" then
			local actions = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28) }, row)
			local copy = iconButton("copy", 28, actions, {})
			copy.Activated:Connect(function()
				if type(setclipboard) == "function" then
					pcall(setclipboard, body)
				end
				drawCheck(copy)
				if handlers.onCopy then
					handlers.onCopy(body)
				end
			end)
		end
		scrollToEnd()
		return row
	end

	function ctrl.addImage(path, caption)
		local row = addRow("assistant")
		local frame = make("Frame", { BorderSizePixel = 0, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, row)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, frame)
		local img = make("ImageLabel", {
			BorderSizePixel = 0, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, ScaleType = Enum.ScaleType.Fit,
			Image = assetFor(path),
		}, frame)
		corner(img, 14)
		if caption then
			label(caption, { TextSize = 11 }, frame, "text2")
		end
		scrollToEnd()
		return img
	end

	function ctrl.setTyping(on, text)
		typingOn = on
		if not on then
			if typing then
				typing:Destroy()
				typing = nil
			end
			return
		end
		if typing then
			return
		end
		local card = make("Frame", {
			BorderSizePixel = 0, ClipsDescendants = true, Size = UDim2.new(0.86, 0, 0, 84), LayoutOrder = nextRowOrder() + 100000,
		}, messages)
		themed(card, "BackgroundColor3", "panel")
		corner(card, 16)
		local edge = make("UIStroke", { Thickness = 1, Transparency = 0.85, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		themed(edge, "Color", "text")
		local liquid = make("Frame", {
			BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 0),
		}, card)
		themed(liquid, "BackgroundColor3", "surface2")
		local sweep = make("Frame", {
			BorderSizePixel = 0, BackgroundTransparency = 0.93, Size = UDim2.new(0.35, 0, 1, 0), Position = UDim2.new(-0.4, 0, 0, 0),
		}, card)
		themed(sweep, "BackgroundColor3", "text")
		label(text or "Thinking…", {
			Font = Themes.bold, TextSize = 13, Position = UDim2.new(0, 16, 0, 14), Size = UDim2.new(1, -60, 0, 20),
			AutomaticSize = Enum.AutomaticSize.None,
		}, card, "text")
		local seconds = label("0s", {
			TextSize = 11, Position = UDim2.new(0, 16, 0, 38), Size = UDim2.new(1, -60, 0, 16),
			AutomaticSize = Enum.AutomaticSize.None,
		}, card, "text2")
		iconImage("sparkle", 18, card, { Position = UDim2.new(1, -36, 0, 14) }, "text2")
		typing = card
		local mine = card
		task.spawn(function()
			local count, up = 0, true
			while typingOn and typing == mine do
				tween(liquid, 2.4, { Size = UDim2.new(1, 0, up and 0.85 or 0.08, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				tween(sweep, 1.8, { Position = UDim2.new(1.1, 0, 0, 0) }, Enum.EasingStyle.Linear)
				tween(edge, 1.2, { Transparency = 0.35 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(1.2)
				tween(edge, 1.2, { Transparency = 0.85 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(1.2)
				count = count + 2
				seconds.Text = tostring(count) .. "s"
				up = not up
				sweep.Position = UDim2.new(-0.4, 0, 0, 0)
			end
		end)
		scrollToEnd()
	end

	-- ---------- chat history list ----------
	function ctrl.setHistory(list, selectedId)
		for _, child in ipairs(historyList:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		for i, chat in ipairs(list) do
			local item = make("Frame", { BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = i, ZIndex = 4 }, historyList)
			corner(item, 10)
			themed(item, "BackgroundColor3", chat.id == selectedId and "surface2" or "panel")
			local pick = make("TextButton", {
				Text = tostring(chat.title or "New chat"), Font = Themes.regular, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
				BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.new(1, -40, 1, 0),
				Position = UDim2.new(0, 10, 0, 0), ZIndex = 4,
			}, item)
			themed(pick, "TextColor3", "text")
			local del = iconButton("trash", 26, item, { Position = UDim2.new(1, -32, 0.5, -13), ZIndex = 4 })
			bind(pick.Activated, function()
				handlers.onSelect(chat.id)
			end)
			bind(del.Activated, function()
				handlers.onDelete(chat.id)
			end)
		end
	end

	function ctrl.clearMessages()
		for _, row in ipairs(rows) do
			row:Destroy()
		end
		rows = {}
		messageCount = 0
		emptyFrame.Visible = true
	end

	function ctrl.setTitle(title)
		titleText.Text = "ZenAI"
		drawerTitle.Text = "Chat history"
	end

	-- ---------- theme ----------
	function ctrl.applyTheme(mode)
		palette = Themes.get(mode)
		paintAll()
		local id = assetFor(assets.localPath(icons.path(mode == "light" and "moon" or "sun")))
		themeIcon.Image = id
		themeHot.Image = id
	end

	-- ---------- status and busy ----------
	function ctrl.setStatus(online, message)
		statusDot.BackgroundColor3 = online and palette.ok or palette.bad
		statusText.Text = message
	end

	function ctrl.setModel(name)
		modelBox.Text = tostring(name)
	end

	function ctrl.setBusy(value)
		sendBtn.BackgroundTransparency = value and 0.6 or 0
		input.TextEditable = not value
	end

	function ctrl.getMode()
		return state.mode
	end

	function ctrl.focusInput()
		input:CaptureFocus()
	end

	function ctrl.showModels(names, err)
		for _, child in ipairs(modelsHolder:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		if err then
			label(tostring(err), { TextSize = 12, Size = UDim2.new(1, 0, 0, 0), ZIndex = 6 }, modelsHolder, "bad")
			return
		end
		if #names == 0 then
			label("No models found. Run: ollama pull llama3.2", { TextSize = 12, ZIndex = 6 }, modelsHolder, "text2")
			return
		end
		for i, name in ipairs(names) do
			local b = make("TextButton", {
				Text = name, Font = Themes.regular, TextSize = 13, AutoButtonColor = false, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 32), LayoutOrder = i, ZIndex = 6,
			}, modelsHolder)
			themed(b, "BackgroundColor3", "surface")
			themed(b, "TextColor3", "text")
			corner(b, 8)
			bind(b.Activated, function()
				modelBox.Text = name
			end)
		end
	end

	function ctrl.setSettingsStatus(message)
		settingsStatus.Text = message
	end

	function ctrl.setPanels(drawerOpen)
		state.drawer = drawerOpen
		applyLayout()
	end

	-- ---------- buttons ----------
	local function openSettings()
		state.settings = true
		settings.Visible = true
	end
	local function closeSettings()
		state.settings = false
		settings.Visible = false
	end
	local function toggleDrawer()
		state.drawer = not state.drawer
		applyLayout()
	end

	bind(menuBtn.Activated, toggleDrawer)
	bind(dimmer.Activated, function()
		state.drawer = false
		applyLayout()
	end)
	bind(settingsBtn.Activated, function()
		if state.settings then closeSettings() else openSettings() end
	end)
	bind(backBtn.Activated, closeSettings)
	bind(newBtn.Activated, function()
		handlers.onNewChat()
	end)
	bind(themeBtn.Activated, function()
		local nextMode = palette == Themes.get("dark") and "light" or "dark"
		handlers.onTheme(nextMode)
	end)
	bind(modeBtn.Activated, function()
		state.mode = state.mode == "chat" and "image" or "chat"
		modeBtn.Text = state.mode == "chat" and "Chat" or "Image"
	end)

	local function submit()
		if input.Text == nil then
			return
		end
		local value = input.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if value == "" then
			return
		end
		input.Text = ""
		handlers.onSend(value, state.mode)
	end
	bind(input.FocusLost, function(enterPressed)
		if enterPressed then
			submit()
		end
	end)
	bind(sendBtn.Activated, submit)
	bind(closeBtn.Activated, function()
		ctrl.close()
	end)

	-- history selection is wired through setHistory; the header title stays "ZenAI"

	function ctrl.close()
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		connections = {}
		tween(win, 0.22, { BackgroundTransparency = 1 })
		task.delay(0.25, function()
			gui:Destroy()
		end)
		if handlers.onClose then
			handlers.onClose()
		end
	end

	-- Right Shift shows or hides the window (keyboard)
	bind(UserInputService.InputBegan, function(input2, processed)
		if not processed and input2.KeyCode == Enum.KeyCode.RightShift then
			gui.Enabled = not gui.Enabled
		end
	end)

	-- re-layout when the screen size changes
	local cam = workspace.CurrentCamera
	if cam and cam.GetPropertyChangedSignal then
		bind(cam:GetPropertyChangedSignal("ViewportSize"), applyLayout)
	end

	ctrl.gui = gui
	applyLayout()
	emptyFrame.Visible = true
	return ctrl
end

return M
