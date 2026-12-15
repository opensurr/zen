-- The ZenAI window: title bar (drag, minimize, close), messages, composer, settings.
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local C = ENV.ZenAI_import("theme")
local assets = ENV.ZenAI_import("assets")
local icons = ENV.ZenAI_import("icons")

local M = {}

local WIN_W, WIN_H = 540, 660
local TITLE_H, COMPOSER_H = 54, 96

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

local function stroke(parent)
	return make("UIStroke", { Color = C.border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function padding(parent, px)
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px),
		PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px),
	}, parent)
end

local function text(value, props, parent)
	local p = {
		Text = value, TextColor3 = C.text, Font = C.regular, TextSize = 14,
		BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, RichText = false,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}
	for key, val in pairs(props or {}) do
		p[key] = val
	end
	return make("TextLabel", p, parent)
end

local function iconImage(name, size, color, parent, extra)
	local path = icons.path(name)
	local p = {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, size, 0, size),
		Image = path and assets.image(path) or "",
		ImageColor3 = color or C.text2,
		ScaleType = Enum.ScaleType.Fit,
	}
	for key, val in pairs(extra or {}) do
		p[key] = val
	end
	return make("ImageLabel", p, parent)
end

local function iconButton(name, size, parent, props)
	local btn = make("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0,
		BackgroundColor3 = C.surface, BackgroundTransparency = 1,
		Size = UDim2.new(0, size, 0, size), ClipsDescendants = true,
	}, parent)
	corner(btn, 10)
	local iconSize = math.floor(size * 0.5)
	local img = iconImage(name, iconSize, C.text2, btn, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	})
	-- Infill: a bright copy of the icon rises from the bottom like liquid; unfill drains it.
	local clip = make("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true,
	}, btn)
	local path = icons.path(name)
	make("ImageLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -math.floor((size - iconSize) / 2)),
		Size = UDim2.new(0, iconSize, 0, iconSize), ScaleType = Enum.ScaleType.Fit,
		Image = path and assets.image(path) or "", ImageColor3 = C.text,
	}, clip)
	btn.MouseEnter:Connect(function()
		tween(clip, 0.45, { Size = UDim2.new(1, 0, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		tween(img, 0.2, { ImageColor3 = C.text })
	end)
	btn.MouseLeave:Connect(function()
		tween(clip, 0.35, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		tween(img, 0.25, { ImageColor3 = C.text2 })
	end)
	for key, val in pairs(props or {}) do
		btn[key] = val
	end
	return btn, img
end

-- A check mark that draws itself (two strokes that grow one after the other).
local function drawCheck(button)
	local holder = make("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = (button.ZIndex or 1) + 2,
	}, button)
	local a = make("Frame", {
		BackgroundColor3 = C.text, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.42, 0, 0.56, 0), Size = UDim2.new(0, 0, 0, 2.5), Rotation = 45,
	}, holder)
	local b = make("Frame", {
		BackgroundColor3 = C.text, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.52, 0, 0.5, 0), Size = UDim2.new(0, 0, 0, 2.5), Rotation = -45,
	}, holder)
	corner(a, 2)
	corner(b, 2)
	tween(a, 0.22, { Size = UDim2.new(0, 7, 0, 2.5) })
	task.spawn(function()
		task.wait(0.22)
		tween(b, 0.26, { Size = UDim2.new(0, 13, 0, 2.5) })
		task.wait(1.4)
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

local function sortedKeys(tbl)
	local keys = {}
	for k in pairs(tbl or {}) do
		table.insert(keys, k)
	end
	table.sort(keys)
	return keys
end

-- cfg: the loaded config.json table. handlers: onSend(text), onSave(values), onListModels(), onNewChat(), onClose()
function M.create(cfg, handlers)
	local connections = {}
	local function bind(signal, fn)
		table.insert(connections, signal:Connect(fn))
	end

	local gui = make("ScreenGui", {
		Name = "ZenAI", ResetOnSpawn = false, IgnoreGuiInset = true,
		DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	gui.Parent = safeParent()

	local win = make("Frame", {
		Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, WIN_W * 0.92, 0, WIN_H * 0.92), BackgroundColor3 = C.bg,
		BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
	}, gui)
	corner(win, 18)
	stroke(win)
	tween(win, 0.45, { Size = UDim2.new(0, WIN_W, 0, WIN_H), BackgroundTransparency = 0 }, Enum.EasingStyle.Back)

	-- Title bar (drag from here)
	local title = make("Frame", { Name = "TitleBar", Size = UDim2.new(1, 0, 0, TITLE_H), BackgroundColor3 = C.panel, BorderSizePixel = 0 }, win)
	make("ImageLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0, 14, 0.5, -15),
		Image = assets.image("logo.png"), ScaleType = Enum.ScaleType.Fit,
	}, title)
	text("ZenAI", {
		Font = C.bold, TextSize = 16, Size = UDim2.new(0, 70, 1, 0), Position = UDim2.new(0, 52, 0, 0),
		AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center,
	}, title)
	local statusDot = make("Frame", { BackgroundColor3 = C.muted, BorderSizePixel = 0, Size = UDim2.new(0, 8, 0, 8), Position = UDim2.new(0, 124, 0.5, -4) }, title)
	corner(statusDot, 4)
	local statusText = text("Checking…", {
		TextSize = 12, TextColor3 = C.text2, Size = UDim2.new(0, 230, 1, 0), Position = UDim2.new(0, 138, 0, 0),
		AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, title)

	local newBtn = iconButton("new", 32, title, { Position = UDim2.new(1, -152, 0.5, -16) })
	local settingsBtn = iconButton("settings", 32, title, { Position = UDim2.new(1, -116, 0.5, -16) })
	local minBtn = iconButton("minimize", 32, title, { Position = UDim2.new(1, -80, 0.5, -16) })
	local closeBtn = iconButton("close", 32, title, { Position = UDim2.new(1, -44, 0.5, -16) })

	-- drag the window by its title bar
	local dragging, dragStart, startPos = false, nil, nil
	bind(title.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = win.Position
			bind(input.Changed, function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	bind(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)

	-- Messages
	local bodyH = WIN_H - TITLE_H - COMPOSER_H
	local scroll = make("ScrollingFrame", {
		Name = "Messages", BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, TITLE_H), Size = UDim2.new(1, 0, 0, bodyH),
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.muted,
	}, win)
	padding(scroll, 18)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }, scroll)

	local empty = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, TITLE_H), Size = UDim2.new(1, 0, 0, bodyH) }, win)
	text("How may I help you today?", {
		Font = C.bold, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.new(0, 20, 0.5, -60),
		Size = UDim2.new(1, -40, 0, 70), AutomaticSize = Enum.AutomaticSize.None,
	}, empty)
	text("Ask anything. Answers come from your own model server.", {
		TextSize = 14, TextColor3 = C.text2, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 20, 0.5, 20), Size = UDim2.new(1, -40, 0, 22), AutomaticSize = Enum.AutomaticSize.None,
	}, empty)

	local messageCount = 0
	local rows = {}
	local typingRow = nil
	local typingDots = {}
	local typingOn = false

	local function scrollToEnd()
		task.defer(function()
			local maxY = math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y)
			scroll.CanvasPosition = Vector2.new(0, maxY)
		end)
	end

	-- role: "user", "assistant" or "error"
	local function addMessage(role, body, animate)
		messageCount = messageCount + 1
		empty.Visible = false
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = messageCount }, scroll)
		make("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = role == "user" and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left,
		}, row)
		local isUser = role == "user"
		local bubble = make("Frame", {
			BackgroundColor3 = C.user, BackgroundTransparency = (isUser and 0 or 1), BorderSizePixel = 0,
			Size = isUser and UDim2.new(0.82, 0, 0, 0) or UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}, row)
		if isUser then
			corner(bubble, 16)
			padding(bubble, 12)
		end
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, bubble)
		local line = text(body, {
			TextSize = 15,
			TextColor3 = role == "error" and C.bad or C.text,
			TextTransparency = animate and 1 or 0,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, bubble)
		if animate then
			tween(line, 0.35, { TextTransparency = 0 })
			if isUser then
				bubble.BackgroundTransparency = 1
				tween(bubble, 0.35, { BackgroundTransparency = 0 })
			end
		end
		if role == "assistant" then
			local actions = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30) }, row)
			local copyBtn = iconButton("copy", 28, actions, { Position = UDim2.new(0, 0, 0, 0) })
			copyBtn.Activated:Connect(function()
				if type(setclipboard) == "function" then
					pcall(setclipboard, body)
				end
				drawCheck(copyBtn)
			end)
		end
		table.insert(rows, row)
		scrollToEnd()
		return row
	end

	local function clearMessages()
		for _, row in ipairs(rows) do
			row:Destroy()
		end
		rows = {}
		messageCount = 0
		empty.Visible = true
	end

	local function setTyping(on)
		typingOn = on
		if not on then
			if typingRow then
				typingRow:Destroy()
				typingRow = nil
			end
			return
		end
		if typingRow then
			return
		end
		messageCount = messageCount + 1
		empty.Visible = false
		local card = make("Frame", {
			BackgroundColor3 = C.panel, BorderSizePixel = 0, ClipsDescendants = true,
			Size = UDim2.new(0.9, 0, 0, 96), LayoutOrder = messageCount + 100000,
		}, scroll)
		corner(card, 18)
		local edge = make("UIStroke", { Color = C.text, Thickness = 1, Transparency = 0.85, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		local liquid = make("Frame", {
			BackgroundColor3 = C.surface, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 0),
		}, card)
		local sweep = make("Frame", {
			BackgroundColor3 = C.text, BackgroundTransparency = 0.93, BorderSizePixel = 0,
			Size = UDim2.new(0.35, 0, 1, 0), Position = UDim2.new(-0.4, 0, 0, 0),
		}, card)
		local heading = text("Generating…", {
			Font = C.bold, TextSize = 14, TextColor3 = C.text, Position = UDim2.new(0, 18, 0, 16),
			Size = UDim2.new(1, -60, 0, 20), AutomaticSize = Enum.AutomaticSize.None,
		}, card)
		local elapsed = text("0s", {
			TextSize = 12, TextColor3 = C.text2, Position = UDim2.new(0, 18, 0, 40),
			Size = UDim2.new(1, -60, 0, 18), AutomaticSize = Enum.AutomaticSize.None,
		}, card)
		iconImage("sparkle", 20, C.text2, card, { Position = UDim2.new(1, -40, 0, 16) })
		typingRow = card
		local mine = card
		task.spawn(function()
			local seconds = 0
			local up = true
			while typingOn and typingRow == mine do
				tween(liquid, 2.4, { Size = UDim2.new(1, 0, up and 0.9 or 0.08, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				tween(sweep, 1.8, { Position = UDim2.new(1.1, 0, 0, 0) }, Enum.EasingStyle.Linear)
				tween(edge, 1.2, { Transparency = 0.35 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(1.2)
				tween(edge, 1.2, { Transparency = 0.85 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(1.2)
				seconds = seconds + 2
				elapsed.Text = tostring(seconds) .. "s"
				up = not up
				if typingOn and typingRow == mine then
					sweep.Position = UDim2.new(-0.4, 0, 0, 0)
				end
			end
		end)
		scrollToEnd()
	end

	-- Composer
	local composer = make("Frame", {
		Name = "Composer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(1, -40, 0, 74), BackgroundColor3 = C.panel, BorderSizePixel = 0,
	}, win)
	corner(composer, 22)
	stroke(composer)
	local input = make("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 18, 0, 12), Size = UDim2.new(1, -86, 0, 26),
		ClearTextOnFocus = false, Text = "", PlaceholderText = "Ask me something",
		PlaceholderColor3 = C.muted, TextColor3 = C.text, Font = C.regular, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, MultiLine = false,
	}, composer)
	local modelBtn = make("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = C.surface,
		Position = UDim2.new(0, 14, 1, -34), Size = UDim2.new(0, 170, 0, 22),
	}, composer)
	corner(modelBtn, 11)
	local modelLabel = text(tostring(cfg.model), {
		TextSize = 12, Font = C.bold, TextColor3 = C.text2, Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 10, 0, 0), AutomaticSize = Enum.AutomaticSize.None,
		TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
	}, modelBtn)
	local sendBtn = make("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = C.accent,
		Position = UDim2.new(1, -50, 1, -46), Size = UDim2.new(0, 36, 0, 36),
	}, composer)
	corner(sendBtn, 18)
	iconImage("send", 18, C.accentText, sendBtn, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0) })

	local busy = false
	local function submit()
		if busy then
			return
		end
		local value = (input.Text:gsub("^%s+", ""):gsub("%s+$", ""))
		if value == "" then
			return
		end
		input.Text = ""
		handlers.onSend(value)
	end
	bind(input.FocusLost, function(enterPressed)
		if enterPressed then
			submit()
		end
	end)
	bind(sendBtn.Activated, submit)
	bind(modelBtn.Activated, function()
		M.openSettings()
	end)

	-- Settings panel (covers the messages)
	local panel = make("Frame", {
		Name = "Settings", Visible = false, BackgroundColor3 = C.bg, BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, TITLE_H), Size = UDim2.new(1, 0, 1, -TITLE_H), ZIndex = 5,
	}, win)
	local form = make("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.muted, ZIndex = 5,
	}, panel)
	padding(form, 22)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, form)

	local order = 0
	local function nextOrder()
		order = order + 1
		return order
	end

	text("Settings", { Font = C.bold, TextSize = 20, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = nextOrder(), ZIndex = 5 }, form)

	local function field(caption, value, placeholder)
		local holder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = nextOrder(), ZIndex = 5 }, form)
		text(caption, { TextSize = 12, TextColor3 = C.text2, Size = UDim2.new(1, 0, 0, 16), ZIndex = 5 }, holder)
		local box = make("TextBox", {
			BackgroundColor3 = C.panel, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 22),
			Size = UDim2.new(1, 0, 0, 34), ClearTextOnFocus = false, Text = tostring(value or ""),
			PlaceholderText = placeholder or "", PlaceholderColor3 = C.muted, TextColor3 = C.text,
			Font = C.regular, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
		}, holder)
		corner(box, 10)
		padding(box, 10)
		return box
	end

	local ipBox = field("Server IP (127.0.0.1 if Ollama runs on this PC)", cfg.server.ip, "127.0.0.1")
	local portBox = field("Port (Ollama default is 11434)", cfg.server.port, "11434")
	local modelBox = field("Model name (as shown by ollama list)", cfg.model, "llama3.2")

	local httpsOn = cfg.server.https == true
	local httpsBtn = make("TextButton", {
		Text = httpsOn and "HTTPS: on" or "HTTPS: off", Font = C.bold, TextSize = 13, TextColor3 = C.text,
		BackgroundColor3 = C.surface, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = nextOrder(), AutoButtonColor = false, ZIndex = 5,
	}, form)
	corner(httpsBtn, 10)
	bind(httpsBtn.Activated, function()
		httpsOn = not httpsOn
		httpsBtn.Text = httpsOn and "HTTPS: on" or "HTTPS: off"
	end)

	local personaKeys = sortedKeys(cfg.personas)
	local personaIndex = 1
	for i, key in ipairs(personaKeys) do
		if key == cfg.persona then
			personaIndex = i
		end
	end
	local personaBtn = make("TextButton", {
		Text = "", Font = C.bold, TextSize = 13, TextColor3 = C.text, BackgroundColor3 = C.surface,
		BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = nextOrder(), AutoButtonColor = false, ZIndex = 5,
	}, form)
	corner(personaBtn, 10)
	local personaPrompt = text("", { TextSize = 12, TextColor3 = C.text2, LayoutOrder = nextOrder(), ZIndex = 5 }, form)
	local function showPersona()
		local key = personaKeys[personaIndex]
		local p = cfg.personas[key] or {}
		personaBtn.Text = "Persona: " .. tostring(p.name or key) .. "   (tap to change)"
		personaPrompt.Text = tostring(p.prompt or "")
	end
	showPersona()
	bind(personaBtn.Activated, function()
		personaIndex = personaIndex % #personaKeys + 1
		showPersona()
	end)

	local listBtn = make("TextButton", {
		Text = "Load models from the server", Font = C.bold, TextSize = 13, TextColor3 = C.text,
		BackgroundColor3 = C.surface, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = nextOrder(), AutoButtonColor = false, ZIndex = 5,
	}, form)
	corner(listBtn, 10)
	local modelsHolder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 5 }, form)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, modelsHolder)
	bind(listBtn.Activated, function()
		handlers.onListModels()
	end)

	local saveBtn = make("TextButton", {
		Text = "Save and test", Font = C.bold, TextSize = 14, TextColor3 = C.accentText,
		BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 40),
		LayoutOrder = nextOrder(), AutoButtonColor = false, ZIndex = 5,
	}, form)
	corner(saveBtn, 12)
	local settingsStatus = text("", { TextSize = 12, TextColor3 = C.text2, LayoutOrder = nextOrder(), ZIndex = 5 }, form)
	local backBtn = make("TextButton", {
		Text = "Back to chat", Font = C.bold, TextSize = 13, TextColor3 = C.text2,
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 30),
		LayoutOrder = nextOrder(), AutoButtonColor = false, ZIndex = 5,
	}, form)

	bind(saveBtn.Activated, function()
		handlers.onSave({
			ip = ipBox.Text,
			port = portBox.Text,
			model = modelBox.Text,
			https = httpsOn,
			persona = personaKeys[personaIndex],
		})
	end)
	bind(backBtn.Activated, function()
		panel.Visible = false
	end)

	-- Public functions
	function M.openSettings()
		panel.Visible = true
	end

	local ctrl = {}

	function ctrl.showModels(names, err)
		for _, child in ipairs(modelsHolder:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		if err then
			text(tostring(err), { TextSize = 12, TextColor3 = C.bad, ZIndex = 5 }, modelsHolder)
			return
		end
		if #names == 0 then
			text("No models found. Run: ollama pull llama3.2", { TextSize = 12, TextColor3 = C.text2, ZIndex = 5 }, modelsHolder)
			return
		end
		for i, name in ipairs(names) do
			local b = make("TextButton", {
				Text = name, Font = C.regular, TextSize = 13, TextColor3 = C.text, BackgroundColor3 = C.surface,
				BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i, AutoButtonColor = false, ZIndex = 5,
			}, modelsHolder)
			corner(b, 8)
			bind(b.Activated, function()
				modelBox.Text = name
			end)
		end
	end

	function ctrl.readSettingsModel()
		return modelBox.Text
	end

	function ctrl.setSettingsStatus(message)
		settingsStatus.Text = message
	end

	function ctrl.setStatus(online, message)
		statusDot.BackgroundColor3 = online and C.ok or C.bad
		statusText.Text = message
		modelLabel.Text = tostring(cfg.model)
	end

	function ctrl.setModel(name)
		modelLabel.Text = tostring(name)
	end

	function ctrl.setBusy(value)
		busy = value
		sendBtn.BackgroundTransparency = value and 0.6 or 0
		input.TextEditable = not value
	end

	function ctrl.focusInput()
		input:CaptureFocus()
	end

	function ctrl.addMessage(role, body, animate)
		return addMessage(role, body, animate)
	end

	function ctrl.clearMessages()
		clearMessages()
	end

	function ctrl.setTyping(on)
		setTyping(on)
	end

	-- buttons on the title bar
	local minimized = false
	bind(minBtn.Activated, function()
		minimized = not minimized
		if minimized then
			tween(win, 0.3, { Size = UDim2.new(0, WIN_W, 0, TITLE_H) })
		else
			tween(win, 0.35, { Size = UDim2.new(0, WIN_W, 0, WIN_H) }, Enum.EasingStyle.Back)
		end
		scroll.Visible = not minimized
		composer.Visible = not minimized
		panel.Visible = false
		empty.Visible = (not minimized) and messageCount == 0
	end)
	bind(settingsBtn.Activated, function()
		panel.Visible = not panel.Visible
	end)
	bind(newBtn.Activated, function()
		if handlers.onNewChat then
			handlers.onNewChat()
		end
	end)

	local function close()
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		connections = {}
		tween(win, 0.25, { Size = UDim2.new(0, WIN_W * 0.92, 0, WIN_H * 0.92), BackgroundTransparency = 1 })
		task.delay(0.28, function()
			gui:Destroy()
		end)
		if handlers.onClose then
			handlers.onClose()
		end
	end
	ctrl.close = close
	bind(closeBtn.Activated, close)

	-- Right Shift shows or hides the window
	bind(UserInputService.InputBegan, function(input2, processed)
		if not processed and input2.KeyCode == Enum.KeyCode.RightShift then
			gui.Enabled = not gui.Enabled
		end
	end)

	ctrl.gui = gui
	return ctrl
end

return M
