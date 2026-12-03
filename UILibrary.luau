-- RLibrary · UILibrary.luau · v0.7.2
-- Universal UI kit: window, sidebar, tabs, themes, styles, elements, runtime setters.
-- Pakai: local UI = loadstring(src)() ; local win = UI.new{...}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Tween = game:GetService("TweenService")
local HS = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local M = {version = "0.7.2", name = "RLibrary", instances = {}}

-- ═══════════════════════════════════════════
-- BASE / THEMES / STYLES
-- ═══════════════════════════════════════════
local BASE = {
	colors = {
		bg = "0F141A", side = "141B23", card = "1A222C",
		line = "28333F", text = "E9F0F4", muted = "8B9AA8",
		faint = "5F6E7C", accent = "45D6A6",
	},
	radius = 12,
	buttonRadius = 6,
	strokeWidth = 1,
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
	violet = {colors = {bg="12111A", side="171522", card="1E1B2B", line="2F2A41", text="EFEBF7", muted="9C93B3", faint="6E6685", accent="A78BFA"}},
	blue   = {colors = {bg="0D1219", side="111823", card="17202C", line="243040", text="E8F0F7", muted="8FA3B8", faint="61758A", accent="60A5FA"}},
	honey  = {colors = {bg="17130F", side="201A15", card="2A221B", line="4A3A2C", text="FAF3E9", muted="B8A893", faint="7D6B58", accent="FFB547"}},
}

local STYLES = {
	default     = {window = 0,    sidebar = 0,    card = 0,    stroke = 0.3,  blur = 0},
	transparent = {window = 0.45, sidebar = 0.30, card = 0.16, stroke = 0.45, blur = 0},
	liquidglass = {window = 0.7,  sidebar = 0.5,  card = 0.25, stroke = 0.35, blur = 0, frost = true, glassTag = "LiquidGlass", glassLevel = 2},
}

M.BASE, M.THEMES, M.STYLES = BASE, THEMES, STYLES

-- ═══════════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════════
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

local function toColor(value)
	if typeof(value) == "Color3" then return value end
	if value == nil then return nil end
	local hex = tostring(value):gsub("%s", ""):gsub("^#", "")
	local ok, result = pcall(Color3.fromHex, hex)
	if ok then return result end
	return nil
end

local function buildColor3(theme)
	local colors = {}
	for key, value in pairs(theme.colors) do
		colors[key] = toColor(value) or Color3.new(1, 1, 1)
	end
	theme.color3 = colors
	return theme
end

local function resolveTheme(value, themes)
	themes = themes or THEMES
	local name = type(value) == "string" and value or "mint"
	if not themes[name] then name = "mint" end
	local theme = merge(copy(BASE), themes[name])
	if type(value) == "table" then
		local base = type(value.base) == "string" and themes[value.base] and value.base or name
		theme = merge(copy(BASE), themes[base])
		local def = themes[base]
		if value.scheme == "light" and type(def) == "table" and type(def.light) == "table" then
			merge(theme, def.light)
		end
		merge(theme, value)
		theme.base = nil
		if value.font and not value.boldFont then theme.boldFont = value.font end
	end
	return buildColor3(theme)
end

local function resolveStyle(value)
	local name = type(value) == "string" and value or "default"
	if not STYLES[name] then name = "default" end
	local style = copy(STYLES[name])
	if type(value) == "table" then merge(style, value) end
	return style
end

M.resolveTheme, M.resolveStyle = resolveTheme, resolveStyle

local function defaultParent()
	if type(gethui) == "function" then
		local ok, result = pcall(gethui)
		if ok and result then return result end
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- ═══════════════════════════════════════════
-- LIQUID GLASS · pane Transparency 0–10 (raw property)
-- ═══════════════════════════════════════════
local glassFolder = nil
local function ensureGlassFolder()
	if glassFolder and glassFolder.Parent then return glassFolder end
	glassFolder = Instance.new("Folder")
	glassFolder.Name = "G_" .. HS:GenerateGUID(false):sub(1, 8)
	glassFolder.Parent = workspace
	return glassFolder
end

local glassRotation = CFrame.Angles(0, math.rad(-90), 0)

local function glassCorner(gui)
	local size = gui.AbsoluteSize
	local c = gui:FindFirstChildWhichIsA("UICorner")
	local r = c and (c.CornerRadius.Offset + c.CornerRadius.Scale * math.min(size.X, size.Y)) or 0
	return math.clamp(r, 0, math.min(size.X, size.Y) / 2)
end

local function glassVisible(gui)
	local cur = gui
	while cur do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return true
end

local function glassBounds(gui)
	local pos, size = gui.AbsolutePosition, gui.AbsoluteSize
	local minX, minY, maxX, maxY = pos.X, pos.Y, pos.X + size.X, pos.Y + size.Y
	if gui.AbsoluteRotation == 0 then
		local cur = gui.Parent
		while cur and cur:IsA("GuiObject") do
			if cur.AbsoluteRotation ~= 0 then break end
			if cur.ClipsDescendants then
				local cp, cs = cur.AbsolutePosition, cur.AbsoluteSize
				minX = math.max(minX, cp.X); minY = math.max(minY, cp.Y)
				maxX = math.min(maxX, cp.X + cs.X); maxY = math.min(maxY, cp.Y + cs.Y)
			end
			cur = cur.Parent
		end
	end
	return {Min = Vector2.new(minX, minY), Width = math.max(0, maxX - minX), Height = math.max(0, maxY - minY)}
end

local function glassAbsT(gui)
	local cur, op = gui, 1
	while cur do
		if cur:IsA("CanvasGroup") then op = op * (1 - cur.GroupTransparency) end
		cur = cur.Parent
	end
	return math.round((1 - op) * 1000) / 1000
end

local function attachGlass(gui, levelFn)
	if gui:GetAttribute("__glass") then return end
	gui:SetAttribute("__glass", true)

	local name = "Glass_" .. HS:GenerateGUID(false)
	local container = Instance.new("Model")
	container.Name = name
	container.Parent = ensureGlassFolder()

	local hl = Instance.new("Highlight")
	hl.FillColor, hl.OutlineTransparency, hl.FillTransparency = Color3.new(0, 0, 0), 1, 0.9
	hl.Parent = container

	local panes, lastSize, lastRadius, mode = {}, Vector2.zero, -1, "None"

	local function pane()
		local p = Instance.new("Part")
		p.Size, p.Transparency, p.Material = Vector3.new(0.01, 1, 1), 2, Enum.Material.Glass
		p.Color, p.Anchored, p.CanCollide = Color3.new(0, 0, 0), true, false
		p.CanTouch, p.CanQuery, p.CastShadow = false, false, false
		p.Parent = container
		return p
	end

	local function rebuild()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then return end
		local radius = glassCorner(gui)
		if size == lastSize and radius == lastRadius then return end
		lastSize, lastRadius = size, radius
		local target = radius <= 0 and "Flat" or "Rounded"
		local fresh = target ~= mode
		if fresh then
			for _, d in pairs(panes) do d.Part:Destroy() end
			table.clear(panes); mode = target
		end
		local idx = 1
		local function add(rx, ry, rw, rh, rot, swap)
			if fresh then panes[idx] = {Part = pane()} end
			local d = panes[idx]
			d.RelX, d.RelY, d.RelW, d.RelH = rx, ry, rw, rh
			d.Rot, d.Swap = rot or CFrame.new(), swap == true
			idx = idx + 1
		end
		if radius <= 0 then
			add(0, 0, 1, 1)
		else
			local rx, ry = radius / size.X, radius / size.Y
			local iw, ih = (size.X - 2 * radius) / size.X, (size.Y - 2 * radius) / size.Y
			add(0, 0, iw, ih)
			add(0, -0.5 + ry / 2, iw, ry, CFrame.new())
			add(0, 0.5 - ry / 2, iw, ry, CFrame.Angles(0, 0, math.rad(180)))
			add(-0.5 + rx / 2, 0, rx, ih, CFrame.Angles(0, 0, math.rad(90)), true)
			add(0.5 - rx / 2, 0, rx, ih, CFrame.Angles(0, 0, math.rad(-90)), true)
			local hx, hy = rx / 2, ry / 2
			add(-0.5 + hx, -0.5 + hy, rx, ry, CFrame.Angles(0, 0, math.rad(90)), true)
			add(0.5 - hx, -0.5 + hy, rx, ry, CFrame.new())
			add(-0.5 + hx, 0.5 - hy, rx, ry, CFrame.Angles(0, 0, math.rad(180)))
			add(0.5 - hx, 0.5 - hy, rx, ry, CFrame.Angles(0, 0, math.rad(-90)), true)
		end
	end

	rebuild()

	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if not camera then return end
		if gui:GetAttribute("__glassOff") then container.Parent = nil; return end
		if gui.AbsoluteSize ~= lastSize or glassCorner(gui) ~= lastRadius then rebuild() end
		if not glassVisible(gui) then container.Parent = nil; return end
		local rect = glassBounds(gui)
		local vs = Vector2.new(rect.Width, rect.Height)
		if vs.X <= 0 or vs.Y <= 0 then container.Parent = nil; return end
		container.Parent = ensureGlassFolder()

		local inset = GuiService:GetGuiInset()
		local csp = rect.Min + vs / 2 + inset
		local renderCF = camera:GetRenderCFrame()
		local function plane(px, py)
			local ray = camera:ViewportPointToRay(px, py)
			local dist = 2 / ray.Direction:Dot(renderCF.LookVector)
			return ray.Origin + ray.Direction * dist
		end
		local cwp = plane(csp.X, csp.Y)
		local rgt, lft = plane(csp.X + vs.X / 2, csp.Y), plane(csp.X - vs.X / 2, csp.Y)
		local top, bot = plane(csp.X, csp.Y - vs.Y / 2), plane(csp.X, csp.Y + vs.Y / 2)
		local ww, wh = (rgt - lft).Magnitude, (top - bot).Magnitude
		local guiRot = CFrame.Angles(0, 0, math.rad(-gui.AbsoluteRotation))
		local at = glassAbsT(gui)

		-- raw property 0–10 · 2 = refraksi bergelombang terlihat
		local level = math.clamp((levelFn and levelFn() or 2), 0, 10)
		local paneT = math.max(0, level - at)
		hl.FillTransparency = math.clamp(0.9 + 0.1 * at, 0, 1)

		for _, d in ipairs(panes) do
			local off = Vector3.new(d.RelX * ww, -d.RelY * wh, 0)
			local ro = guiRot * off
			local wo = (renderCF.RightVector * ro.X) + (renderCF.UpVector * ro.Y)
			if d.Swap then
				d.Part.Size = Vector3.new(0.01, d.RelW * ww + 0.001, d.RelH * wh + 0.001)
			else
				d.Part.Size = Vector3.new(0.01, d.RelH * wh + 0.001, d.RelW * ww + 0.001)
			end
			d.Part.Transparency = paneT
			d.Part.CFrame = CFrame.new(cwp + wo) * renderCF.Rotation * guiRot * d.Rot * glassRotation
		end
	end)

	gui.AncestryChanged:Connect(function(_, parent)
		if not parent then
			container:Destroy()
			RunService:UnbindFromRenderStep(name)
		end
	end)
end

-- ═══════════════════════════════════════════
-- INSTANCE REGISTRY
-- ═══════════════════════════════════════════
function M.applyToAll(fn)
	for i = #M.instances, 1, -1 do
		local inst = M.instances[i]
		if not inst.alive then
			table.remove(M.instances, i)
		else
			local ok, err = pcall(fn, inst)
			if not ok then warn("[RLibrary] applyToAll: " .. tostring(err)) end
		end
	end
end

-- ═══════════════════════════════════════════
-- WINDOW
-- ═══════════════════════════════════════════
function M.new(config)
	config = config or {}

	local self = {
		tabs = {}, tabMap = {}, connections = {},
		labels = {}, tints = {}, corners = {},
		handles = {}, flags = {}, alive = true,
		blurEnabled = config.blur ~= false,
		motion = config.motion ~= false,
		glassLevel = math.clamp(tonumber(config.glassLevel) or 2, 0, 10),
		save = config.save == true,
		file = config.file or "rlibrary-state.json",
		themes = {},
		overrides = type(config.overrides) == "table" and copy(config.overrides) or {},
		userScale = math.clamp(tonumber(config.scale) or 1, 0.3, 2),
		toggleKey = config.toggleKey or "RightShift",
		onSettings = config.onSettings,
	}

	self.style = resolveStyle(config.style)
	if tonumber(self.style.glassLevel) and config.glassLevel == nil then
		self.glassLevel = math.clamp(tonumber(self.style.glassLevel), 0, 10)
	end

	for name, def in pairs(THEMES) do self.themes[name] = copy(def) end
	if type(config.themes) == "table" then
		for name, def in pairs(config.themes) do self.themes[name] = copy(def) end
	end

	self.themeSource = config.theme or "mint"
	local function resolve()
		local t = resolveTheme(self.themeSource, self.themes)
		if next(self.overrides) ~= nil then merge(t, self.overrides) end
		return buildColor3(t)
	end
	self.theme = resolve()
	local theme, style = self.theme, self.style

	self._pending = nil
	if self.save then
		local ok, data = pcall(function() return HS:JSONDecode(readfile(self.file)) end)
		if ok and type(data) == "table" then self._pending = data end
	end

	local minimized, normalSize = false, nil
	local layout

	local function connect(signal, fn)
		self.connections[#self.connections + 1] = signal:Connect(fn)
	end

	local activeDrags = {}
	local function drag(input, move, finish)
		activeDrags[#activeDrags + 1] = {input = input, move = move, finish = finish}
	end
	connect(UIS.InputChanged, function(input)
		for i = #activeDrags, 1, -1 do
			local d = activeDrags[i]
			if d.input == input or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				d.move(input)
			end
		end
	end)
	connect(UIS.InputEnded, function(input)
		for i = #activeDrags, 1, -1 do
			local d = activeDrags[i]
			if d.input == input or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if d.finish then d.finish(input) end
				table.remove(activeDrags, i)
			end
		end
	end)

	local function make(class, props, parent)
		local item = Instance.new(class)
		for key, value in pairs(props or {}) do item[key] = value end
		item.Parent = parent
		return item
	end

	local function corner(parent, radius, kind, delta)
		local item = make("UICorner", {CornerRadius = UDim.new(0, math.max(0, radius))}, parent)
		if kind then
			self.corners[#self.corners + 1] = {item = item, kind = kind, delta = delta or 0, base = radius}
		end
		return item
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
		if not ok then warn("[RLibrary] " .. tostring(err)) end
	end

	local function tween(item, info, props)
		if not self.motion then
			for k, v in pairs(props) do pcall(function() item[k] = v end) end
			return nil
		end
		local t = Tween:Create(item, info, props)
		t:Play()
		return t
	end

	local function save()
		if not self.save or self.saving then return end
		self.saving = true
		task.delay(0.25, function()
			if self.alive and self.save then
				pcall(function() writefile(self.file, HS:JSONEncode(self.flags)) end)
			end
			self.saving = false
		end)
	end

	local function register(handle)
		handle.flag = handle.flag or handle.label
		handle.set = function(value, quiet)
			if handle.kind == "slider" or handle.kind == "progress" then
				if type(value) ~= "number" then return true end
				value = math.clamp(value, handle.min or 0, handle.max or 1)
			elseif handle.kind == "colorpicker" then
				if type(value) ~= "table" then return true end
				value = {
					r = math.clamp(math.floor(tonumber(value.r) or 0), 0, 255),
					g = math.clamp(math.floor(tonumber(value.g) or 0), 0, 255),
					b = math.clamp(math.floor(tonumber(value.b) or 0), 0, 255),
					a = math.clamp(tonumber(value.a) or 1, 0, 1),
				}
			elseif type(value) ~= type(handle.value) then
				return true
			end
			if value == handle.value and not quiet then return true end
			handle.value = value
			if handle.apply then handle.apply(value) end
			self.flags[handle.flag] = value
			if not quiet then run(handle.callback, value); save() end
			return true
		end
		self.handles[handle.flag] = handle
		self.handles[handle.label] = handle
		self.flags[handle.flag] = handle.value
		local pending = self._pending and self._pending[handle.flag]
		if pending ~= nil then handle.set(pending, true) else handle.set(handle.value, true) end
		return handle
	end

	function self:set(flag, value)
		local handle = self.handles[flag]
		return handle ~= nil and handle.set(value) or false
	end

	function self:get(flag)
		local handle = self.handles[flag]
		return handle and handle.value or nil
	end

	function self:toast(title, message)
		local camera = workspace.CurrentCamera
		local w = math.min(280, (camera and camera.ViewportSize.X or 600) - 24)
		local box = make("Frame", {
			Position = UDim2.new(1, -w - 12, 1, -100), Size = UDim2.fromOffset(w, 74),
			BackgroundColor3 = theme.color3.card, BorderSizePixel = 0, ZIndex = 30,
		}, self.gui)
		corner(box, theme.buttonRadius + 2, "btn", 2)
		tint(box, "BackgroundColor3", "card", "card")
		label(box, tostring(title), UDim2.new(1, -24, 0, 16), UDim2.fromOffset(12, 9), 12, "text", true)
		label(box, tostring(message or ""), UDim2.new(1, -24, 0, 14), UDim2.fromOffset(12, 32), 10, "muted")
		tween(box, TweenInfo.new(0.16), {Position = UDim2.new(1, -w - 12, 1, -88)})
		task.delay(3.5, function() if box.Parent then box:Destroy() end end)
		return box
	end

	-- ═══════════════ GUI ═══════════════
	local parent = config.parent or defaultParent()
	local guiName = config.guiName or "__rlibrary"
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
	self.winCorner = corner(self.win, theme.radius, "win")
	self.stroke = make("UIStroke", {
		Color = theme.color3.line, Thickness = theme.strokeWidth or 1, Transparency = style.stroke,
	}, self.win)
	self.scale = make("UIScale", {Scale = 1}, self.win)

	self.bar = make("Frame", {
		Name = "TitleBar", Size = UDim2.new(1, 0, 0, theme.titleHeight),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar,
		BorderSizePixel = 0, Active = true,
	}, self.win)
	self.barCorner = corner(self.bar, theme.radius, "win")
	self.barMask = make("Frame", {
		Size = UDim2.new(1, 0, 0, theme.radius), Position = UDim2.new(0, 0, 1, -theme.radius),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar, BorderSizePixel = 0,
	}, self.bar)

	self.title = label(self.bar, config.title or config.name or M.name,
		UDim2.new(1, -160, 0, 20), UDim2.fromOffset(16, 8), theme.typography.title, "text", true)
	self.subtitle = label(self.bar, config.subtitle or "universal · minimal · fast",
		UDim2.new(1, -160, 0, 14), UDim2.fromOffset(16, 27), theme.typography.subtitle, "faint")

	local function barButton(text, offset)
		local button = make("TextButton", {
			Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, offset, 0, 10),
			BackgroundColor3 = theme.color3.card, BackgroundTransparency = style.card,
			BorderSizePixel = 0, Text = text, TextSize = 16, Font = theme.font,
			TextColor3 = theme.color3.muted, AutoButtonColor = true,
		}, self.bar)
		corner(button, theme.buttonRadius, "btn")
		return button
	end

	self.settingsButton = nil
	if config.showSettings ~= false then
		self.settingsButton = barButton(config.settingsGlyph or "⚙", -110)
	end
	self.minimizeButton = barButton("−", -76)
	self.closeButton = barButton("×", -42)

	self.body = make("Frame", {
		Name = "Body", Size = UDim2.new(1, 0, 1, -theme.titleHeight),
		Position = UDim2.fromOffset(0, theme.titleHeight), BackgroundTransparency = 1,
	}, self.win)

	self.side = make("Frame", {
		Name = "Sidebar", Size = UDim2.new(0, theme.sidebarWidth, 1, 0),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar, BorderSizePixel = 0,
	}, self.body)
	self.sideMask = make("Frame", {
		Size = UDim2.new(1, 0, 0, theme.radius), Position = UDim2.new(0, 0, 1, -theme.radius),
		BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar, BorderSizePixel = 0,
	}, self.side)

	self.nav = make("ScrollingFrame", {
		Name = "Nav", Size = UDim2.new(1, -16, 1, -40), Position = UDim2.fromOffset(8, 12),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	}, self.side)
	self.navLayout = make("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, self.nav)

	self.version = label(self.side, config.versionText or (M.version .. " · " .. M.name),
		UDim2.new(1, -16, 0, 14), UDim2.new(0, 8, 1, -22), theme.typography.caption, "faint")

	self.content = make("Frame", {
		Name = "Content", Size = UDim2.new(1, -theme.sidebarWidth, 1, 0),
		Position = UDim2.fromOffset(theme.sidebarWidth, 0), BackgroundTransparency = 1,
	}, self.body)

	local function updateBlur()
		if self.blur then self.blur:Destroy(); self.blur = nil end
		if self.style.glassTag then
			self.win:SetAttribute("__glassOff", false)
			attachGlass(self.win, function() return self.glassLevel or 2 end)
			return
		end
		self.win:SetAttribute("__glassOff", true)
		if self.blurEnabled and (self.style.blur or 0) > 0 then
			self.blur = make("BlurEffect", {
				Name = "__RBlur", Size = self.style.blur, Enabled = self.win.Visible,
			}, Lighting)
		end
	end

	local function updateSheen()
		if self.sheen then self.sheen:Destroy(); self.sheen = nil end
		if self.style.sheen or self.style.frost then
			local s = make("Frame", {
				Name = "__RSheen", Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = self.style.frost and Color3.new(0, 0, 0) or Color3.new(1, 1, 1),
				BackgroundTransparency = self.style.frost and 0.88 or 0,
				BorderSizePixel = 0, ZIndex = 50,
			}, self.win)
			corner(s, theme.radius, "win")
			if not self.style.frost then
				make("UIGradient", {
					Rotation = 90,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.5),
						NumberSequenceKeypoint.new(0.45, 0.82),
						NumberSequenceKeypoint.new(1, 0.95),
					}),
				}, s)
			end
			self.sheen = s
		end
	end

	local function styleSig()
		local s = self.style
		return table.concat({
			tostring(s.window), tostring(s.sidebar), tostring(s.card), tostring(s.stroke),
			tostring(s.blur), tostring(s.frost), tostring(s.glassTag), tostring(s.sheen), tostring(self.blurEnabled),
		}, "|")
	end

	updateBlur()
	updateSheen()
	self._styleSig = styleSig()

	-- ═══════════════ TAB + ELEMENTS ═══════════════
	function self:tab(name)
		assert(type(name) == "string" and name ~= "", "Tab name must be a non-empty string")
		assert(not self.tabMap[name], "Duplicate tab: " .. name)

		local page = make("ScrollingFrame", {
			Name = name, Size = UDim2.fromScale(1, 1), Visible = false,
			BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, ScrollBarImageColor3 = theme.color3.accent,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		}, self.content)
		local pad = make("UIPadding", {
			PaddingTop = UDim.new(0, theme.padding), PaddingBottom = UDim.new(0, theme.padding),
			PaddingLeft = UDim.new(0, theme.padding), PaddingRight = UDim.new(0, theme.padding),
		}, page)
		local lay = make("UIListLayout", {Padding = UDim.new(0, theme.spacing), SortOrder = Enum.SortOrder.LayoutOrder}, page)

		local button = make("TextButton", {
			Name = name, Size = UDim2.new(1, 0, 0, theme.navHeight),
			BackgroundColor3 = theme.color3.side, BackgroundTransparency = style.sidebar,
			BorderSizePixel = 0, Text = name, TextSize = theme.typography.body,
			Font = theme.font, TextColor3 = theme.color3.muted,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			AutoButtonColor = true, LayoutOrder = #self.tabs + 1,
		}, self.nav)
		make("UIPadding", {PaddingLeft = UDim.new(0, 10)}, button)
		corner(button, theme.buttonRadius, "btn")

		local tab = {name = name, page = page, nav = button, pad = pad, layout = lay}

		tab.section = function(_, text)
			return label(page, text, UDim2.new(1, 0, 0, 20), UDim2.new(), 13, "text", true)
		end
		tab.label = function(_, text)
			return label(page, text, UDim2.new(1, 0, 0, 18), UDim2.new(), theme.typography.body, "muted")
		end

		local function row(height)
			local card = make("Frame", {Size = UDim2.new(1, 0, 0, height), BorderSizePixel = 0}, page)
			corner(card, theme.buttonRadius + 2, "btn", 2)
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
				if self.motion then
					tween(knob, TweenInfo.new(0.12), {Position = UDim2.fromOffset(on and 17 or 3, 2)})
				else
					knob.Position = UDim2.fromOffset(on and 17 or 3, 2)
				end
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
			local function update(x)
				local p = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
				handle.set(min + (max - min) * p)
			end
			connect(track.InputBegan, function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					update(input.Position.X)
					drag(input, function(i) update(i.Position.X) end)
				end
			end)
			return handle
		end

		tab.button = function(_, text, callback)
			local button = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 34), Text = text, TextSize = theme.typography.body,
				Font = theme.font, BorderSizePixel = 0, AutoButtonColor = true,
			}, page)
			corner(button, theme.buttonRadius + 2, "btn", 2)
			tint(button, "BackgroundColor3", "card", "card")
			self.labels[#self.labels + 1] = {item = button, color = "text", bold = false}
			connect(button.Activated, function() run(callback) end)
			return button
		end

		tab.dropdown = function(_, text, choices, value, callback)
			if type(choices) ~= "table" or #choices == 0 then error("Dropdown needs a non-empty array", 2) end
			local card = row(50)
			label(card, text, UDim2.new(1, -60, 0, 16), UDim2.fromOffset(12, 6), theme.typography.body, "text")
			local handle = {label = text, kind = "dropdown", choices = choices, value = value or choices[1], callback = callback}
			if not table.find(handle.choices, handle.value) then handle.value = handle.choices[1] end

			local pick = make("TextButton", {
				Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 24),
				BorderSizePixel = 0, Text = tostring(handle.value), TextSize = theme.typography.body,
				Font = theme.font, TextColor3 = theme.color3.text, TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = true,
			}, card)
			corner(pick, theme.buttonRadius, "btn")
			tint(pick, "BackgroundColor3", "side", "sidebar")
			make("UIPadding", {PaddingLeft = UDim.new(0, 8)}, pick)
			self.labels[#self.labels + 1] = {item = pick, color = "text", bold = false}

			local function closePopup()
				if self.popup then self.popup:Destroy(); self.popup = nil end
			end

			local function openPopup()
				closePopup()
				local s = self.scale.Scale
				local px = (pick.AbsolutePosition.X - self.win.AbsolutePosition.X) / s
				local py = (pick.AbsolutePosition.Y - self.win.AbsolutePosition.Y + pick.AbsoluteSize.Y) / s + 4
				local list = handle.choices
				local popup = make("ScrollingFrame", {
					Position = UDim2.fromOffset(px, py),
					Size = UDim2.fromOffset(pick.AbsoluteSize.X / s, math.min(26 * #list + 6, 168)),
					BackgroundColor3 = theme.color3.card, BackgroundTransparency = style.card,
					BorderSizePixel = 0, ScrollBarThickness = 2, ZIndex = 20,
					AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
				}, self.win)
				corner(popup, theme.buttonRadius, "btn")
				tint(popup, "BackgroundColor3", "card", "card")
				make("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, popup)
				for index, choice in ipairs(list) do
					local option = make("TextButton", {
						Size = UDim2.new(1, -4, 0, 24), LayoutOrder = index, ZIndex = 21,
						Text = tostring(choice), TextSize = theme.typography.body, Font = theme.font,
						TextColor3 = choice == handle.value and theme.color3.accent or theme.color3.muted,
						BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = true,
						TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
					}, popup)
					make("UIPadding", {PaddingLeft = UDim.new(0, 8)}, option)
					corner(option, math.max(0, theme.buttonRadius - 2), "btn", -2)
					connect(option.Activated, function() handle.set(choice); closePopup() end)
				end
				self.popup = popup
			end

			handle.apply = function(v) pick.Text = tostring(v) end
			handle.setChoices = function(newChoices)
				if type(newChoices) ~= "table" or #newChoices == 0 then return false end
				handle.choices = newChoices
				if not table.find(newChoices, handle.value) then handle.set(newChoices[1]) end
				return true
			end
			register(handle)
			connect(pick.Activated, openPopup)
			return handle
		end

		tab.input = function(_, text, placeholder, callback)
			local card = row(48)
			label(card, text, UDim2.new(1, -60, 0, 16), UDim2.fromOffset(12, 6), theme.typography.body, "text")
			local field = make("TextBox", {
				Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 24),
				PlaceholderText = placeholder or "", Text = "", TextSize = theme.typography.body,
				Font = theme.font, TextColor3 = theme.color3.text, PlaceholderColor3 = theme.color3.faint,
				ClearTextOnFocus = false, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left,
			}, card)
			corner(field, theme.buttonRadius, "btn")
			tint(field, "BackgroundColor3", "side", "sidebar")
			make("UIPadding", {PaddingLeft = UDim.new(0, 8)}, field)
			self.labels[#self.labels + 1] = {item = field, color = "text", bold = false}
			local handle = {label = text, kind = "input", value = "", callback = callback}
			handle.apply = function(v) field.Text = tostring(v) end
			register(handle)
			connect(field.FocusLost, function() handle.set(field.Text) end)
			return handle
		end

		tab.keybind = function(_, text, value, callback)
			local card = row(40)
			label(card, text, UDim2.new(1, -92, 0, 16), UDim2.fromOffset(12, 12), theme.typography.body, "text")
			local capture = false
			local box = make("TextButton", {
				Size = UDim2.fromOffset(86, 22), Position = UDim2.new(1, -98, 0, 9),
				BorderSizePixel = 0, Text = "...", TextSize = 9, Font = theme.font,
				TextColor3 = theme.color3.muted, AutoButtonColor = true,
			}, card)
			corner(box, theme.buttonRadius, "btn")
			tint(box, "BackgroundColor3", "side", "sidebar")
			self.labels[#self.labels + 1] = {item = box, color = "muted", bold = false}
			local handle = {label = text, kind = "keybind", value = type(value) == "string" and value or "None", callback = callback}
			handle.apply = function(v) if not capture then box.Text = tostring(v) end end
			register(handle)
			connect(box.Activated, function() capture = true; box.Text = "..." end)
			connect(UIS.InputBegan, function(input, processed)
				if not capture then return end
				if input.KeyCode == Enum.KeyCode.Escape then
					capture = false; box.Text = tostring(handle.value); return
				end
				if processed then return end
				if input.UserInputType == Enum.UserInputType.Keyboard then
					local name = input.KeyCode.Name
					if name ~= "Unknown" then capture = false; handle.set(name) end
				elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
					capture = false; handle.set("MouseButton1")
				end
			end)
			return handle
		end

		tab.divider = function(_)
			local line = make("Frame", {Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0}, page)
			tint(line, "BackgroundColor3", "line")
			return line
		end

		tab.progress = function(_, text, value)
			local card = row(40)
			label(card, text, UDim2.new(1, -52, 0, 16), UDim2.fromOffset(12, 4), theme.typography.body, "text")
			local pct = label(card, "0%", UDim2.fromOffset(40, 16), UDim2.new(1, -52, 0, 4), theme.typography.body, "accent", true)
			pct.TextXAlignment = Enum.TextXAlignment.Right
			local track = make("Frame", {
				Size = UDim2.new(1, -24, 0, 6), Position = UDim2.fromOffset(12, 26), BorderSizePixel = 0,
			}, card)
			corner(track, 3)
			tint(track, "BackgroundColor3", "line")
			local fill = make("Frame", {Size = UDim2.fromScale(0, 1), BorderSizePixel = 0}, track)
			corner(fill, 3)
			tint(fill, "BackgroundColor3", "accent")
			local handle = {label = text, kind = "progress", min = 0, max = 1, value = math.clamp(tonumber(value) or 0, 0, 1)}
			handle.apply = function(v)
				fill.Size = UDim2.fromScale(v, 1)
				pct.Text = tostring(math.floor(v * 100 + 0.5)) .. "%"
			end
			register(handle)
			return handle
		end

		tab.stat = function(_, text, value)
			local card = row(34)
			label(card, text, UDim2.new(1, -90, 0, 16), UDim2.fromOffset(12, 9), theme.typography.body, "muted")
			local val = label(card, "", UDim2.fromOffset(84, 18), UDim2.new(1, -96, 0, 8), theme.typography.body, "accent", true)
			val.TextXAlignment = Enum.TextXAlignment.Right
			val.TextSize = 15
			local handle = {label = text, kind = "stat", value = tonumber(value) or 0}
			local function roll(from, to, t0)
				if not self.motion then
					val.Text = tostring(math.floor(to * 100 + 0.5) / 100)
					return
				end
				local a = math.clamp((os.clock() - t0) / 0.25, 0, 1)
				val.Text = tostring(math.floor((from + (to - from) * a) * 100 + 0.5) / 100)
				if a < 1 and val.Parent then task.defer(roll, from, to, t0) end
			end
			handle.apply = function(v)
				local shown = tonumber(val.Text) or v
				roll(shown, v, os.clock())
			end
			register(handle)
			return handle
		end

		tab.colorpicker = function(_, text, value, callback)
			local def = type(value) == "table" and value or {r = 255, g = 122, b = 26, a = 1}
			local card = row(40)
			label(card, text, UDim2.new(1, -56, 0, 16), UDim2.fromOffset(12, 12), theme.typography.body, "text")
			local sw = make("TextButton", {
				Size = UDim2.fromOffset(34, 22), Position = UDim2.new(1, -46, 0, 9),
				BorderSizePixel = 0, Text = "", AutoButtonColor = true,
			}, card)
			corner(sw, theme.buttonRadius, "btn")
			local handle = {label = text, kind = "colorpicker", value = def, callback = callback}
			local function paint(v)
				sw.BackgroundColor3 = Color3.fromRGB(v.r, v.g, v.b)
				sw.BackgroundTransparency = 1 - (v.a or 1)
			end
			handle.apply = paint
			register(handle)

			local function closePopup()
				if self.popup then self.popup:Destroy(); self.popup = nil end
			end

			local function open()
				closePopup()
				local s = self.scale.Scale
				local px = (sw.AbsolutePosition.X - self.win.AbsolutePosition.X) / s
				local py = (sw.AbsolutePosition.Y - self.win.AbsolutePosition.Y + sw.AbsoluteSize.Y) / s + 4
				local popup = make("Frame", {
					Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(200, 150),
					BackgroundColor3 = theme.color3.card, BackgroundTransparency = style.card,
					BorderSizePixel = 0, ZIndex = 20,
				}, self.win)
				corner(popup, theme.buttonRadius, "btn")
				tint(popup, "BackgroundColor3", "card", "card")
				make("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, popup)
				make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, popup)

				local function chan(key, maxv)
					local r = make("Frame", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1}, popup)
					label(r, key, UDim2.fromOffset(14, 16), UDim2.fromOffset(0, 4), 9, "muted")
					local tr = make("Frame", {
						Position = UDim2.fromOffset(20, 9), Size = UDim2.new(1, -20, 0, 6), BorderSizePixel = 0,
					}, r)
					corner(tr, 3)
					tint(tr, "BackgroundColor3", "line")
					local fl = make("Frame", {Size = UDim2.fromScale((handle.value[key] or 0) / maxv, 1), BorderSizePixel = 0}, tr)
					corner(fl, 3)
					tint(fl, "BackgroundColor3", "accent")
					local function upd(x)
						local q = math.clamp((x - tr.AbsolutePosition.X) / math.max(1, tr.AbsoluteSize.X), 0, 1)
						local v = {r = handle.value.r, g = handle.value.g, b = handle.value.b, a = handle.value.a}
						v[key] = math.floor(q * maxv + 0.5)
						fl.Size = UDim2.fromScale(q, 1)
						handle.set(v)
					end
					connect(tr.InputBegan, function(i)
						if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
							upd(i.Position.X)
							drag(i, function(m) upd(m.Position.X) end)
						end
					end)
				end
				chan("r", 255); chan("g", 255); chan("b", 255)
				self.popup = popup
			end

			connect(sw.Activated, open)
			return handle
		end

		tab.console = function(_, title)
			local box = make("Frame", {Size = UDim2.new(1, 0, 0, 150), BorderSizePixel = 0}, page)
			corner(box, theme.buttonRadius + 2, "btn", 2)
			tint(box, "BackgroundColor3", "bg")
			if title then label(box, title, UDim2.new(1, -20, 0, 14), UDim2.fromOffset(10, 6), 10, "muted") end
			local out = make("ScrollingFrame", {
				Position = UDim2.fromOffset(0, title and 24 or 8),
				Size = UDim2.new(1, -16, 1, title and -32 or -16),
				BackgroundTransparency = 1, BorderSizePixel = 0,
				ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
			}, box)
			make("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, out)
			local api = {box = box}
			function api:log(msg)
				if not out.Parent then return end
				label(out, tostring(msg), UDim2.new(1, 0, 0, 14), UDim2.new(), 10, "muted")
				out.CanvasPosition = Vector2.new(0, out.AbsoluteCanvasSize.Y)
			end
			function api:clear()
				for _, c in ipairs(out:GetChildren()) do
					if c:IsA("TextLabel") then c:Destroy() end
				end
			end
			return api
		end

		connect(button.Activated, function() self:select(tab) end)
		self.tabs[#self.tabs + 1] = tab
		self.tabMap[name] = tab
		if #self.tabs == 1 then self:select(tab) end
		return tab
	end

	-- keepScroll = true → jangan reset posisi scroll (dipakai saat refresh visual)
	function self:select(target, keepScroll)
		target = type(target) == "table" and target or self.tabMap[target]
		if not target then return false end
		for _, tab in ipairs(self.tabs) do
			local selected = tab == target
			tab.page.Visible = selected
			tab.nav.BackgroundColor3 = selected and self.theme.color3.card or self.theme.color3.side
			tab.nav.TextColor3 = selected and self.theme.color3.accent or self.theme.color3.muted
		end
		self.selected = target
		if not keepScroll then
			target.page.CanvasPosition = Vector2.zero
		end
		return true
	end

	-- ═══════════════ APPLY VISUALS ═══════════════
	local function prune(list)
		for i = #list, 1, -1 do
			local item = list[i].item
			if not item or not item.Parent then table.remove(list, i) end
		end
	end

	local function applyVisuals()
		theme, style = self.theme, self.style

		-- simpan posisi scroll semua page + nav sebelum refresh
		local scrollMemo = {}
		for _, tab in ipairs(self.tabs) do scrollMemo[tab.name] = tab.page.CanvasPosition end
		local navMemo = self.nav.CanvasPosition

		prune(self.labels); prune(self.tints); prune(self.corners)

		self.win.BackgroundColor3 = theme.color3.bg
		self.win.BackgroundTransparency = style.window
		if not minimized then
			self.win.Size = UDim2.fromOffset(theme.windowSize[1], theme.windowSize[2])
			normalSize = self.win.Size
		end

		self.stroke.Thickness = theme.strokeWidth or 1
		self.stroke.Color = style.sheen and Color3.new(1, 1, 1) or (toColor(theme.strokeColor) or theme.color3.line)
		self.stroke.Transparency = style.sheen and 0.35 or style.stroke

		self.bar.Size = UDim2.new(1, 0, 0, theme.titleHeight)
		self.body.Position = UDim2.fromOffset(0, theme.titleHeight)
		self.body.Size = UDim2.new(1, 0, 1, -theme.titleHeight)
		self.side.Size = UDim2.new(0, theme.sidebarWidth, 1, 0)
		self.content.Size = UDim2.new(1, -theme.sidebarWidth, 1, 0)
		self.content.Position = UDim2.fromOffset(theme.sidebarWidth, 0)
		self.barMask.Size = UDim2.new(1, 0, 0, theme.radius)
		self.barMask.Position = UDim2.new(0, 0, 1, -theme.radius)
		self.sideMask.Size = UDim2.new(1, 0, 0, theme.radius)
		self.sideMask.Position = UDim2.new(0, 0, 1, -theme.radius)

		for _, item in ipairs({self.bar, self.barMask, self.side, self.sideMask}) do
			item.BackgroundColor3 = theme.color3.side
			item.BackgroundTransparency = style.sidebar
		end

		for _, c in ipairs(self.corners) do
			local r = c.base
			if c.kind == "win" then r = theme.radius + c.delta
			elseif c.kind == "btn" then r = theme.buttonRadius + c.delta end
			c.item.CornerRadius = UDim.new(0, math.max(0, r))
		end

		self.title.Font = theme.boldFont
		self.title.TextColor3 = theme.color3.text
		self.title.TextSize = theme.typography.title
		self.subtitle.Font = theme.font
		self.subtitle.TextColor3 = theme.color3.faint
		self.subtitle.TextSize = theme.typography.subtitle
		self.version.Font = theme.font
		self.version.TextColor3 = theme.color3.faint
		self.version.TextSize = theme.typography.caption

		for _, record in ipairs(self.labels) do
			record.item.Font = record.bold and theme.boldFont or theme.font
			record.item.TextColor3 = theme.color3[record.color] or theme.color3.text
		end

		local barButtons = {self.minimizeButton, self.closeButton}
		if self.settingsButton then barButtons[#barButtons + 1] = self.settingsButton end
		for _, button in ipairs(barButtons) do
			button.BackgroundColor3 = theme.color3.card
			button.BackgroundTransparency = style.card
			button.TextColor3 = theme.color3.muted
			button.Font = theme.font
		end

		for _, tab in ipairs(self.tabs) do
			tab.nav.Font = theme.font
			tab.nav.TextSize = theme.typography.body
			tab.nav.Size = UDim2.new(1, 0, 0, theme.navHeight)
			tab.nav.BackgroundTransparency = style.sidebar
			tab.page.ScrollBarImageColor3 = theme.color3.accent
			tab.pad.PaddingTop = UDim.new(0, theme.padding)
			tab.pad.PaddingBottom = UDim.new(0, theme.padding)
			tab.pad.PaddingLeft = UDim.new(0, theme.padding)
			tab.pad.PaddingRight = UDim.new(0, theme.padding)
			tab.layout.Padding = UDim.new(0, theme.spacing)
		end

		for _, t in ipairs(self.tints) do
			t.item[t.prop] = theme.color3[t.color] or theme.color3.text
			if t.styleKey then
				t.item[t.prop == "BackgroundColor3" and "BackgroundTransparency" or "Transparency"] = style[t.styleKey]
			end
		end

		for _, handle in pairs(self.handles) do
			if handle.apply then handle.apply(handle.value) end
		end

		if self.selected then self:select(self.selected, true) end

		local sig = styleSig()
		if sig ~= self._styleSig then
			self._styleSig = sig
			updateBlur()
			updateSheen()
		end
		if self.blur then self.blur.Enabled = self.win.Visible end

		if layout then layout() end

		-- pulihkan posisi scroll (tidak lompat ke atas saat ganti setting)
		for _, tab in ipairs(self.tabs) do
			local memo = scrollMemo[tab.name]
			if memo then tab.page.CanvasPosition = memo end
		end
		self.nav.CanvasPosition = navMemo
	end

	local function scheduleApply()
		if self._applyQueued or not self.alive then return end
		self._applyQueued = true
		task.defer(function()
			self._applyQueued = false
			if self.alive then applyVisuals() end
		end)
	end

	-- ═══════════════ RUNTIME SETTERS ═══════════════
	function self:registerTheme(name, def)
		assert(type(name) == "string" and name ~= "", "Theme name must be a non-empty string")
		assert(type(def) == "table", "Theme definition must be a table")
		self.themes[name] = copy(def)
		return self.themes
	end

	function self:themeList()
		local list = {}
		for name in pairs(self.themes) do list[#list + 1] = name end
		table.sort(list)
		return list
	end

	function self:setTheme(value, keepOverrides)
		self.themeSource = value
		if keepOverrides == false then self.overrides = {} end
		self.theme = resolve()
		scheduleApply()
		return self.theme
	end

	function self:setStyle(value)
		self.style = resolveStyle(value)
		if tonumber(self.style.glassLevel) then
			self.glassLevel = math.clamp(tonumber(self.style.glassLevel), 0, 10)
		end
		scheduleApply()
		return self.style
	end

	function self:patchOverrides(patch, replace)
		if replace then self.overrides = {} end
		if type(patch) == "table" then merge(self.overrides, patch) end
		self.theme = resolve()
		scheduleApply()
		return self.theme
	end

	function self:clearOverrides()
		self.overrides = {}
		self.theme = resolve()
		scheduleApply()
		return self.theme
	end

	local function hexOf(c)
		return string.format("%02X%02X%02X",
			math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end

	function self:setAccent(value)
		local c = toColor(value)
		if not c then return false end
		self.overrides.colors = self.overrides.colors or {}
		self.overrides.colors.accent = hexOf(c)
		self.theme = resolve()
		scheduleApply()
		return c
	end

	function self:setFont(fontEnum, boldEnum)
		if typeof(fontEnum) ~= "EnumItem" then return false end
		self.overrides.font = fontEnum
		self.overrides.boldFont = boldEnum or fontEnum
		self.theme = resolve()
		scheduleApply()
		return true
	end

	function self:setRadius(windowRadius, buttonRadius)
		if tonumber(windowRadius) then self.overrides.radius = math.clamp(math.floor(windowRadius), 0, 32) end
		if tonumber(buttonRadius) then self.overrides.buttonRadius = math.clamp(math.floor(buttonRadius), 0, 24) end
		self.theme = resolve()
		scheduleApply()
		return true
	end

	function self:setStroke(width, color)
		if tonumber(width) then self.overrides.strokeWidth = math.clamp(tonumber(width), 0, 5) end
		if color ~= nil then
			local c = toColor(color)
			if c then self.overrides.strokeColor = hexOf(c) end
		end
		self.theme = resolve()
		scheduleApply()
		return true
	end

	function self:setMotion(enabled)
		self.motion = enabled == true
		return self.motion
	end

	function self:setBlur(enabled)
		self.blurEnabled = enabled == true
		scheduleApply()
		return self.blurEnabled
	end

	function self:setScale(value)
		self.userScale = math.clamp(tonumber(value) or 1, 0.3, 2)
		if layout then layout() end
		return self.userScale
	end

	function self:setToggleKey(keyName)
		if type(keyName) == "string" then
			local ok, item = pcall(function() return Enum.KeyCode[keyName] end)
			if ok and typeof(item) == "EnumItem" then
				self.toggleKey = keyName
				return true
			end
		end
		return false
	end

	-- glassLevel = nilai Transparency mentah part glass (0–10). 2 = gelombang terlihat.
	function self:setGlassLevel(value)
		local n = tonumber(value)
		if not n then return false end
		self.glassLevel = math.clamp(n, 0, 10)
		return self.glassLevel
	end

	function self:getGlassLevel()
		return self.glassLevel or 2
	end

	function self:setSettingsHandler(fn)
		self.onSettings = type(fn) == "function" and fn or nil
		return self
	end

	function self:openSettings()
		if type(self.onSettings) == "function" then
			run(self.onSettings)
		else
			self:toast("Settings", "Handler belum dipasang")
		end
		return self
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
		for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end
		if self.blur then self.blur:Destroy() end
		if self.popup then self.popup:Destroy() end
		self.gui:Destroy()
		for i = #M.instances, 1, -1 do
			if M.instances[i] == self then table.remove(M.instances, i) end
		end
	end

	-- ═══════════════ WINDOW BEHAVIOUR ═══════════════
	connect(self.minimizeButton.Activated, function()
		minimized = not minimized
		if minimized then normalSize = self.win.Size end
		self.body.Visible = not minimized
		self.barMask.Visible = not minimized
		self.win.Size = minimized and UDim2.fromOffset(self.theme.windowSize[1], self.theme.titleHeight) or normalSize
	end)

	connect(self.closeButton.Activated, function()
		if type(self.onClose) == "function" then run(self.onClose) else self:destroy() end
	end)

	if self.settingsButton then
		connect(self.settingsButton.Activated, function() self:openSettings() end)
	end

	connect(UIS.InputBegan, function(input, processed)
		if processed then return end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == self.toggleKey then
			if self.win.Visible then self:hide() else self:show() end
		end
	end)

	local function keepInside()
		local camera = workspace.CurrentCamera
		if not camera then return end
		local viewport = camera.ViewportSize
		if viewport.X <= 0 or viewport.Y <= 0 then return end
		local half = self.win.AbsoluteSize / 2
		local center = self.win.Position
		local cx = center.X.Scale * viewport.X + center.X.Offset
		local cy = center.Y.Scale * viewport.Y + center.Y.Offset
		cx = math.clamp(cx, half.X + 4, math.max(half.X + 4, viewport.X - half.X - 4))
		cy = math.clamp(cy, half.Y + 4, math.max(half.Y + 4, viewport.Y - half.Y - 4))
		self.win.Position = UDim2.fromOffset(cx, cy)
	end
	self.center = function()
		self.win.Position = UDim2.fromScale(0.5, 0.5)
		keepInside()
	end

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
			keepInside()
		end
	end)
	connect(UIS.InputEnded, function(input)
		if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = nil
		end
	end)

	layout = function()
		local camera = workspace.CurrentCamera
		if not camera or minimized then return end
		local viewport = camera.ViewportSize
		local width, height = self.theme.windowSize[1], self.theme.windowSize[2]
		local fit = math.max(0.4, math.min(1, (viewport.X - 24) / width, (viewport.Y - 36) / height))
		self.scale.Scale = math.clamp(fit * self.userScale, 0.3, 2)
		keepInside()
	end

	layout()
	local camera = workspace.CurrentCamera
	if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), layout) end
	connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		layout()
		camera = workspace.CurrentCamera
		if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), layout) end
	end)

	M.instances[#M.instances + 1] = self
	return self
end

return M
