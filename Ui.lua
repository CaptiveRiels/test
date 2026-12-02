-- UILibrary v0.6.1-layout — fast, clean, minimal UI kit.
-- Layout core: window, sidebar, tabs, styles, deep themes + core elements (toggle, slider, button).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local M = {version = "0.6.1-layout", name = "UILibrary"}

local BASE = {
	colors = {
		bg = "0F141A", side = "141B23", card = "1A222C",
		line = "28333F", text = "E9F0F4", muted = "8B9AA8",
		faint = "5F6E7C", accent = "45D6A6",
	},
	radius = 12,
	buttonRadius = 6,
	spacing = 8,
	padding = 14,
	sidebarWidth = 140,
	titleHeight = 48,
	navHeight = 32,
	windowSize = {560, 380},
	font = Enum.Font.Gotham,
	boldFont = Enum.Font.GothamBold,
	typography = {title = 14, subtitle = 10, body = 11, caption = 8},
}

local THEMES = {
	mint = {},
	violet = {colors = {bg="12111A",side="171522",card="1E1B2B",line="2F2A41",text="EFEBF7",muted="9C93B3",faint="6E6685",accent="A78BFA"}},
	blue = {colors = {bg="0D1219",side="111823",card="17202C",line="243040",text="E8F0F7",muted="8FA3B8",faint="61758A",accent="60A5FA"}},
	honey = {colors = {bg="17130F",side="201A15",card="2A221B",line="4A3A2C",text="FAF3E9",muted="B8A893",faint="7D6B58",accent="FFB547"}},
}

local STYLES = {
	default = {window=0, sidebar=0, card=0, stroke=0.3, blur=0},
	transparent = {window=0.16, sidebar=0.24, card=0.20, stroke=0.45, blur=0},
	liquidglass = {window=0.24, sidebar=0.34, card=0.28, stroke=0.52, blur=14},
}

local function copy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for k, v in pairs(value) do out[k] = copy(v) end
	return out
end

local function merge(target, source)
	if type(source) ~= "table" then return target end
	for k, v in pairs(source) do
		if type(v) == "table" and type(target[k]) == "table" and k ~= "windowSize" then
			merge(target[k], v)
		else
			target[k] = copy(v)
		end
	end
	return target
end

local function resolveTheme(value)
	local name = type(value) == "string" and value or "mint"
	if not THEMES[name] then name = "mint" end
	local theme = merge(copy(BASE), THEMES[name])
	if type(value) == "table" then
		local base = type(value.base) == "string" and THEMES[value.base] and value.base or name
		theme = merge(copy(BASE), THEMES[base])
		merge(theme, value)
		theme.base = nil
		if value.font and not value.boldFont then theme.boldFont = value.font end
	end
	local colors = {}
	for key, hex in pairs(theme.colors) do
		colors[key] = typeof(hex) == "Color3" and hex or Color3.fromHex(hex)
	end
	theme.color3 = colors
	return theme
end

local function resolveStyle(value)
	local name = type(value) == "string" and value or "default"
	if not STYLES[name] then name = "default" end
	local style = copy(STYLES[name])
	if type(value) == "table" then merge(style, value) end
	return style
end

local function defaultParent()
	if type(gethui) == "function" then
		local ok, result = pcall(gethui)
		if ok and result then return result end
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

function M.new(config)
	config = config or {}
	local self = {
		theme = resolveTheme(config.theme),
		style = resolveStyle(config.style),
		tabs = {}, tabMap = {}, connections = {}, labels = {}, tints = {},
		handles = {}, flags = {}, alive = true,
		blurEnabled = config.blur ~= false,
	}
	local theme, style = self.theme, self.style

	local function connect(signal, fn)
		self.connections[#self.connections + 1] = signal:Connect(fn)
	end
	local function make(class, props, parent)
		local item = Instance.new(class)
		for key, value in pairs(props or {}) do item[key] = value end
		item.Parent = parent
		return item
	end
	local function corner(parent, radius)
		return make("UICorner", {CornerRadius = UDim.new(0, radius)}, parent)
	end
	local function label(parent, text, size, position, textSize, colorKey, bold)
		local item = make("TextLabel", {
			BackgroundTransparency = 1, Text = text, TextSize = textSize,
			Font = bold and theme.boldFont or theme.font,
			TextColor3 = theme.color3[colorKey or "text"],
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = size, Position = position,
		}, parent)
		self.labels[#self.labels + 1] = {item = item, color = colorKey or "text", bold = bold == true}
		return item
	end

	local function tint(item, prop, colorKey, styleKey)
		item[prop] = theme.color3[colorKey]
		if styleKey then
			item[prop == "BackgroundColor3" and "BackgroundTransparency" or "Transparency"] = style[styleKey]
		end
		self.tints[#self.tints + 1] = {item = item, prop = prop, color = colorKey, styleKey = styleKey}
		return item
	end
	local function run(fn, ...)
		if type(fn) ~= "function" then return end
		local ok, err = pcall(fn, ...)
		if not ok then warn("[UILibrary] " .. tostring(err)) end
	end
	local function register(handle)
		handle.flag = handle.flag or handle.label
		handle.set = function(value, quiet)
			if handle.kind == "slider" then
				if type(value) ~= "number" then return true end
				value = math.clamp(value, handle.min, handle.max)
			elseif type(value) ~= type(handle.value) then
				return true
			end
			if value == handle.value and not quiet then return true end
			handle.value = value
			if handle.apply then handle.apply(value) end
			self.flags[handle.flag] = value
			if not quiet then run(handle.callback, value) end
			return true
		end
		self.handles[handle.label] = handle
		self.flags[handle.flag] = handle.value
		handle.set(handle.value, true)
		return handle
	end
	function self:set(flag, value)
		local handle = self.handles[flag]
		return handle ~= nil and handle.set(value) or false
	end

	local parent = config.parent or defaultParent()
	local guiName = config.guiName or "__uilibrary"
	if config.replace ~= false then
		local previous = parent:FindFirstChild(guiName)
		if previous then previous:Destroy() end
	end
	self.gui = make("ScreenGui", {
		Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
		DisplayOrder = config.displayOrder or 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)

	self.win = make("Frame", {
		Name = "Window", Size = UDim2.fromOffset(theme.windowSize[1], theme.windowSize[2]),
		Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = theme.color3.bg, BackgroundTransparency = style.window,
		BorderSizePixel = 0, Active = true,
	}, self.gui)
	self.winCorner = corner(self.win, theme.radius)
	self.stroke = make("UIStroke", {
		Color = theme.color3.line, Thickness = 1, Transparency = style.stroke,
	}, self.win)
	self.scale = make("UIScale", {Scale = 1}, self.win)

	self.bar = make("Frame", {
		Name = "TitleBar", Size = UDim2.new(1, 0, 0, theme.titleHeight),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar,
		BorderSizePixel = 0, Active = true,
	}, self.win)
	self.barCorner = corner(self.bar, theme.radius)
	self.barMask = make("Frame", {
		Size = UDim2.new(1, 0, 0, theme.radius), Position = UDim2.new(0, 0, 1, -theme.radius),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar,
		BorderSizePixel = 0,
	}, self.bar)
	self.title = label(self.bar, config.title or config.name or M.name,
		UDim2.new(1, -120, 0, 20), UDim2.fromOffset(16, 8), theme.typography.title, "text", true)
	self.subtitle = label(self.bar, config.subtitle or "clean · minimal · fast",
		UDim2.new(1, -120, 0, 14), UDim2.fromOffset(16, 27), theme.typography.subtitle, "faint")

	local function barButton(text, offset)
		local button = make("TextButton", {
			Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, offset, 0, 10),
			BackgroundColor3 = theme.color3.card, BackgroundTransparency = style.card,
			BorderSizePixel = 0, Text = text, TextSize = 16, Font = theme.font,
			TextColor3 = theme.color3.muted, AutoButtonColor = true,
		}, self.bar)
		corner(button, theme.buttonRadius)
		return button
	end
	self.minimizeButton = barButton("−", -76)
	self.closeButton = barButton("×", -42)

	self.body = make("Frame", {
		Name = "Body", Size = UDim2.new(1, 0, 1, -theme.titleHeight),
		Position = UDim2.fromOffset(0, theme.titleHeight), BackgroundTransparency = 1,
	}, self.win)
	self.side = make("Frame", {
		Name = "Sidebar", Size = UDim2.new(0, theme.sidebarWidth, 1, 0),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar,
		BorderSizePixel = 0,
	}, self.body)
	self.sideMask = make("Frame", {
		Size = UDim2.new(1, 0, 0, theme.radius), Position = UDim2.new(0, 0, 1, -theme.radius),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar,
		BorderSizePixel = 0,
	}, self.side)
	self.nav = make("ScrollingFrame", {
		Name = "Nav", Size = UDim2.new(1, -16, 1, -40), Position = UDim2.fromOffset(8, 12),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	}, self.side)
	self.navLayout = make("UIListLayout", {
		Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
	}, self.nav)
	self.version = label(self.side, config.versionText or M.version .. " · " .. M.name,
		UDim2.new(1, -16, 0, 14), UDim2.new(0, 8, 1, -22), theme.typography.caption, "faint")

	self.content = make("Frame", {
		Name = "Content", Size = UDim2.new(1, -theme.sidebarWidth, 1, 0),
		Position = UDim2.fromOffset(theme.sidebarWidth, 0), BackgroundTransparency = 1,
	}, self.body)

	local function updateBlur()
		if self.blur then self.blur:Destroy(); self.blur = nil end
		if self.blurEnabled and self.style.blur > 0 then
			self.blur = make("BlurEffect", {
				Name = "__UILibraryBlur", Size = self.style.blur, Enabled = self.win.Visible,
			}, Lighting)
		end
	end
	updateBlur()

	function self:tab(name)
		assert(type(name) == "string" and name ~= "", "Tab name must be a non-empty string")
		assert(not self.tabMap[name], "Duplicate tab: " .. name)
		local page = make("ScrollingFrame", {
			Name = name, Size = UDim2.fromScale(1, 1), Visible = false,
			BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, ScrollBarImageColor3 = self.theme.color3.accent,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		}, self.content)
		make("UIPadding", {
			PaddingTop = UDim.new(0, self.theme.padding), PaddingBottom = UDim.new(0, self.theme.padding),
			PaddingLeft = UDim.new(0, self.theme.padding), PaddingRight = UDim.new(0, self.theme.padding),
		}, page)
		make("UIListLayout", {Padding = UDim.new(0, self.theme.spacing), SortOrder = Enum.SortOrder.LayoutOrder}, page)
		local button = make("TextButton", {
			Name = name, Size = UDim2.new(1, 0, 0, self.theme.navHeight),
			BackgroundColor3 = self.theme.color3.side, BackgroundTransparency = self.style.sidebar,
			BorderSizePixel = 0, Text = name, TextSize = self.theme.typography.body,
			Font = self.theme.font, TextColor3 = self.theme.color3.muted,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			AutoButtonColor = true, LayoutOrder = #self.tabs + 1,
		}, self.nav)
		make("UIPadding", {PaddingLeft = UDim.new(0, 10)}, button)
		corner(button, self.theme.buttonRadius)
		local tab = {name = name, page = page, nav = button}
		tab.section = function(_, text)
			return label(page, text, UDim2.new(1, 0, 0, 20), UDim2.new(), 13, "text", true)
		end
		tab.label = function(_, text)
			return label(page, text, UDim2.new(1, 0, 0, 18), UDim2.new(), self.theme.typography.body, "muted")
		end
		local function row(height)
			local card = make("Frame", {
				Size = UDim2.new(1, 0, 0, height), BorderSizePixel = 0,
			}, page)
			corner(card, theme.buttonRadius + 2)
			tint(card, "BackgroundColor3", "card", "card")
			return card
		end
		tab.toggle = function(_, text, value, callback)
			local card = row(40)
			label(card, text, UDim2.new(1, -56, 0, 16), UDim2.fromOffset(12, 12), theme.typography.body, "text")
			local track = make("TextButton", {
				Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -46, 0, 11),
				BorderSizePixel = 0, Text = "", AutoButtonColor = false,
			}, card)
			corner(track, 9)
			local knob = make("Frame", {
				Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 2), BorderSizePixel = 0,
			}, track)
			corner(knob, 7)
			local handle = {label = text, kind = "toggle", value = value == true, callback = callback}
			handle.apply = function(on)
				track.BackgroundColor3 = on and theme.color3.accent or theme.color3.line
				track.BackgroundTransparency = style.card
				knob.BackgroundColor3 = on and theme.color3.bg or theme.color3.muted
				knob.Position = UDim2.fromOffset(on and 17 or 3, 2)
			end
			register(handle)
			connect(track.Activated, function() handle.set(not handle.value) end)
			return handle
		end
		tab.slider = function(_, text, min, max, value, callback)
			min, max = tonumber(min) or 0, tonumber(max) or 100
			if max <= min then max = min + 1 end
			local card = row(50)
			label(card, text, UDim2.new(1, -60, 0, 16), UDim2.fromOffset(12, 8), theme.typography.body, "text")
			local display = label(card, "", UDim2.fromOffset(48, 16), UDim2.new(1, -60, 0, 8), theme.typography.body, "accent", true)
			display.TextXAlignment = Enum.TextXAlignment.Right
			local track = make("TextButton", {
				Size = UDim2.new(1, -24, 0, 5), Position = UDim2.fromOffset(12, 32),
				BorderSizePixel = 0, Text = "", AutoButtonColor = false,
			}, card)
			corner(track, 3)
			tint(track, "BackgroundColor3", "line", "card")
			local fill = make("Frame", {Size = UDim2.fromScale(0, 1), BorderSizePixel = 0}, track)
			corner(fill, 3)
			tint(fill, "BackgroundColor3", "accent")
			local handle = {label = text, kind = "slider", min = min, max = max,
				value = math.clamp(tonumber(value) or min, min, max), callback = callback}
			handle.apply = function(v)
				display.Text = tostring(math.floor(v * 100 + 0.5) / 100)
				fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
			end
			register(handle)
			local dragging = false
			local function update(x)
				local p = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
				handle.set(min + (max - min) * p)
			end
			connect(track.InputBegan, function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					update(input.Position.X)
				end
			end)
			connect(UIS.InputChanged, function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					update(input.Position.X)
				end
			end)
			connect(UIS.InputEnded, function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					dragging = false
				end
			end)
			return handle
		end
		tab.button = function(_, text, callback)
			local button = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 34), Text = text, TextSize = theme.typography.body,
				Font = theme.font, BorderSizePixel = 0, AutoButtonColor = true,
			}, page)
			corner(button, theme.buttonRadius + 2)
			tint(button, "BackgroundColor3", "card", "card")
			self.labels[#self.labels + 1] = {item = button, color = "text", bold = false}
			connect(button.Activated, function() run(callback) end)
			return button
		end
		connect(button.Activated, function() self:select(tab) end)
		self.tabs[#self.tabs + 1] = tab
		self.tabMap[name] = tab
		if #self.tabs == 1 then self:select(tab) end
		return tab
	end

	function self:select(target)
		target = type(target) == "table" and target or self.tabMap[target]
		if not target then return false end
		for _, tab in ipairs(self.tabs) do
			local selected = tab == target
			tab.page.Visible = selected
			tab.nav.BackgroundColor3 = selected and self.theme.color3.card or self.theme.color3.side
			tab.nav.TextColor3 = selected and self.theme.color3.accent or self.theme.color3.muted
		end
		self.selected = target
		target.page.CanvasPosition = Vector2.zero
		return true
	end

	local function applyVisuals()
		theme, style = self.theme, self.style
		self.win.BackgroundColor3 = theme.color3.bg
		self.win.BackgroundTransparency = style.window
		self.winCorner.CornerRadius = UDim.new(0, theme.radius)
		self.stroke.Color = theme.color3.line
		self.stroke.Transparency = style.stroke
		for _, item in ipairs({self.bar, self.barMask, self.side, self.sideMask}) do
			item.BackgroundColor3 = theme.color3.side
			item.BackgroundTransparency = style.sidebar
		end
		self.barCorner.CornerRadius = UDim.new(0, theme.radius)
		self.title.Font = theme.boldFont
		self.title.TextColor3 = theme.color3.text
		self.subtitle.Font = theme.font
		self.subtitle.TextColor3 = theme.color3.faint
		self.version.Font = theme.font
		self.version.TextColor3 = theme.color3.faint
		self.title.TextSize = theme.typography.title
		self.subtitle.TextSize = theme.typography.subtitle
		self.version.TextSize = theme.typography.caption
		for _, record in ipairs(self.labels) do
			if record.item.Parent then
				record.item.Font = record.bold and theme.boldFont or theme.font
				record.item.TextColor3 = theme.color3[record.color] or theme.color3.text
			end
		end
		for _, button in ipairs({self.minimizeButton, self.closeButton}) do
			button.BackgroundColor3 = theme.color3.card
			button.BackgroundTransparency = style.card
			button.TextColor3 = theme.color3.muted
			button.Font = theme.font
		end
		for _, tab in ipairs(self.tabs) do
			tab.nav.Font = theme.font
			tab.nav.TextSize = theme.typography.body
			tab.nav.BackgroundTransparency = style.sidebar
			tab.page.ScrollBarImageColor3 = theme.color3.accent
		end
		for _, t in ipairs(self.tints) do
			if t.item.Parent then
				t.item[t.prop] = theme.color3[t.color] or theme.color3.text
				if t.styleKey then
					t.item[t.prop == "BackgroundColor3" and "BackgroundTransparency" or "Transparency"] = style[t.styleKey]
				end
			end
		end
		for _, handle in pairs(self.handles) do
			if handle.apply then handle.apply(handle.value) end
		end
		if self.selected then self:select(self.selected) end
		updateBlur()
	end

	function self:setTheme(value)
		self.theme = resolveTheme(value)
		applyVisuals()
		return self.theme
	end
	function self:setStyle(value)
		self.style = resolveStyle(value)
		applyVisuals()
		return self.style
	end
	function self:show()
		self.win.Visible = true
		if self.blur then self.blur.Enabled = true end
	end
	function self:hide()
		self.win.Visible = false
		if self.blur then self.blur.Enabled = false end
	end
	function self:destroy()
		if not self.alive then return end
		self.alive = false
		for _, connection in ipairs(self.connections) do connection:Disconnect() end
		if self.blur then self.blur:Destroy() end
		self.gui:Destroy()
	end

	local minimized = false
	local normalSize = self.win.Size
	connect(self.minimizeButton.Activated, function()
		minimized = not minimized
		if minimized then normalSize = self.win.Size end
		self.body.Visible = not minimized
		self.win.Size = minimized and UDim2.new(1, 0, 0, self.theme.titleHeight) or normalSize
	end)
	connect(self.closeButton.Activated, function() self:destroy() end)
	connect(UIS.InputBegan, function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.RightShift then
			if self.win.Visible then self:hide() else self:show() end
		end
	end)

	local dragInput, dragStart, startPosition
	connect(self.bar.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragInput, dragStart, startPosition = input, input.Position, self.win.Position
		end
	end)
	connect(UIS.InputChanged, function(input)
		if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			self.win.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
				startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
		end
	end)
	connect(UIS.InputEnded, function(input)
		if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = nil
		end
	end)

	local function layout()
		local camera = workspace.CurrentCamera
		if not camera or minimized then return end
		local viewport = camera.ViewportSize
		local width, height = self.theme.windowSize[1], self.theme.windowSize[2]
		self.scale.Scale = math.max(0.5, math.min(1, (viewport.X - 24) / width, (viewport.Y - 36) / height))
	end
	layout()
	local camera = workspace.CurrentCamera
	if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), layout) end
	connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		layout()
		camera = workspace.CurrentCamera
		if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), layout) end
	end)
	return self
end

return M
