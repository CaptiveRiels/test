-- RLibrary · UILibrary.luau · v0.14.2
-- Gradient renders on a dedicated child frame (CanvasGroup-safe) instead of the window itself.
-- Colon/dot call binding, tab:group(), debounced FX rebuild, zero-count layers.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Tween = game:GetService("TweenService")
local HS = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local M = {version = "0.14.2", name = "RLibrary", instances = {}}

local BASE = {
	colors = {bg="07100C", side="0C1A14", card="12241C", line="1E3A2C", text="FFFFFF", muted="B8D8C6",
		faint="8FB8A2", accent="00E58A", accent2="00B3FF", good="00E58A", warn="FFC53D", bad="FF3B4E", info="3DA5FF"},
	radius = 12, buttonRadius = 6, strokeWidth = 1, spacing = 8, padding = 14,
	sidebarWidth = 150, titleHeight = 50, navHeight = 34, tabBarHeight = 42,
	windowSize = {580, 400}, font = Enum.Font.Gotham, boldFont = Enum.Font.GothamBold,
	typography = {title = 14, subtitle = 10, body = 11, caption = 9, desc = 9},
}

local THEMES = {
	mint = {},
	violet = {colors = {bg="0B0714", side="130C22", card="1B1130", line="2E1C4E", text="FFFFFF", muted="D6C6F5", faint="B49CE8", accent="9D4BFF", accent2="FF3DCB"}},
	blue   = {colors = {bg="05090F", side="0A1220", card="0F1B2E", line="1B3050", text="FFFFFF", muted="C2DCF5", faint="93B8DC", accent="2E9BFF", accent2="00E0FF"}},
	honey  = {colors = {bg="120C04", side="1C1408", card="261C0C", line="40301A", text="FFFFFF", muted="EBD6B4", faint="C9AE83", accent="FFA300", accent2="FF5C00"}},
}

local STYLES = {
	default     = {window=0,    sidebar=0,    card=0,    stroke=0.3,  blur=0},
	transparent = {window=0.45, sidebar=0.30, card=0.16, stroke=0.45, blur=0},
	liquidglass = {window=0.7,  sidebar=0.5,  card=0.25, stroke=0.35, blur=0, frost=true, glassTag="LiquidGlass", glassWarp=2},
}

M.BASE, M.THEMES, M.STYLES = BASE, THEMES, STYLES

local REPLACE_KEYS = {windowSize=true, fx=true, layers=true, anchors=true, size=true, speed=true,
	spin=true, swaySpeed=true, width=true, height=true, controls=true, gradient=true}

local FX_GROUP_Z = {back=1, mid=2, front=3, rim=4}
local FX_GROUP_DEFAULT = {fall="mid", float="mid", twinkle="mid", blink="front", pumpkin="front",
	sweep="back", glow="rim", water="back", school="front", ripple="front", sway="front"}
local FX_GROUP_ORDER = {"back","mid","front","rim"}

local ELEMENT_NAMES = {"section","label","toggle","slider","button","dropdown","input","keybind",
	"divider","progress","stat","colorpicker","console"}

local function bindMethod(owner, fn)
	return function(first, ...)
		if first == owner then return fn(...) end
		return fn(first, ...)
	end
end

local function copy(v)
	if type(v) ~= "table" then return v end
	local o = {}
	for k, x in pairs(v) do o[k] = copy(x) end
	return o
end
local function merge(t, s)
	if type(s) ~= "table" then return t end
	for k, v in pairs(s) do
		if type(v) == "table" and type(t[k]) == "table" and not REPLACE_KEYS[k] then merge(t[k], v)
		else t[k] = copy(v) end
	end
	return t
end
local function toColor(v)
	if typeof(v) == "Color3" then return v end
	if type(v) == "table" and v.r then
		return Color3.fromRGB(math.clamp(math.floor(tonumber(v.r) or 0),0,255),
			math.clamp(math.floor(tonumber(v.g) or 0),0,255), math.clamp(math.floor(tonumber(v.b) or 0),0,255))
	end
	if v == nil then return nil end
	local ok, c = pcall(Color3.fromHex, (tostring(v):gsub("%s",""):gsub("^#","")))
	return ok and c or nil
end
local function hexOf(c)
	return string.format("%02X%02X%02X", math.floor(c.R*255+0.5), math.floor(c.G*255+0.5), math.floor(c.B*255+0.5))
end
local function luminance(c) return 0.2126*c.R + 0.7152*c.G + 0.0722*c.B end
local function lerpColor(a,b,t) return Color3.new(a.R+(b.R-a.R)*t, a.G+(b.G-a.G)*t, a.B+(b.B-a.B)*t) end
local function ensureLight(c, minLum)
	local h,s,v = c:ToHSV(); s = math.min(s,0.30)
	local col = Color3.fromHSV(h,s,v); local g=0
	while luminance(col) < minLum and g < 60 do
		if v < 1 then v = math.min(1, v+0.03) else s = math.max(0, s-0.04) end
		col = Color3.fromHSV(h,s,v); g += 1
	end
	return col
end
local function ensureDark(c, maxLum)
	local h,s,v = c:ToHSV(); s = math.min(s,0.45)
	local col = Color3.fromHSV(h,s,v); local g=0
	while luminance(col) > maxLum and g < 60 do
		v = math.max(0, v-0.03); col = Color3.fromHSV(h,s,v); g += 1
	end
	return col
end
local function applyContrast(theme)
	local c = theme.color3
	local dark = luminance(c.bg) < 0.45
	if dark then
		c.text = ensureLight(c.text,0.94); c.muted = ensureLight(c.muted,0.72); c.faint = ensureLight(c.faint,0.56)
	else
		c.text = ensureDark(c.text,0.09); c.muted = ensureDark(c.muted,0.32); c.faint = ensureDark(c.faint,0.46)
	end
	theme.isDark = dark
	return theme
end
local function buildColor3(theme)
	local c = {}
	for k,v in pairs(theme.colors) do c[k] = toColor(v) or Color3.new(1,1,1) end
	theme.color3 = c
	return theme
end
local function colorSequence(list)
	local keys = {}
	for i, hex in ipairs(list) do
		keys[#keys+1] = ColorSequenceKeypoint.new((i-1)/math.max(1,#list-1), toColor(hex) or Color3.new(1,1,1))
	end
	return ColorSequence.new(keys)
end
local function transparencySequence(stops)
	local keys = {}
	for i, t in ipairs(stops) do
		keys[#keys+1] = NumberSequenceKeypoint.new((i-1)/math.max(1,#stops-1), math.clamp(tonumber(t) or 0,0,1))
	end
	return NumberSequence.new(keys)
end
local function normalizeThemeDef(def)
	if type(def) ~= "table" then return nil end
	local out = copy(def)
	local dark = def.colors or def.dark
	out.colors = type(dark) == "table" and copy(dark) or {}
	if type(def.light) == "table" then out.light = {colors = copy(def.light.colors or def.light)} end
	out.dark = nil
	return out
end
local function themeDef(themes, name)
	local def = themes and themes[name]
	if type(def) == "table" and def.dark ~= nil and def.colors == nil then return normalizeThemeDef(def) end
	return def
end
local function resolveTheme(value, themes)
	themes = themes or THEMES
	local theme
	if type(value) == "table" then
		local base = type(value.base) == "string" and themes[value.base] and value.base or nil
		theme = copy(BASE)
		local def = base and themeDef(themes, base)
		if def then merge(theme, def) end
		if value.scheme == "light" and type(def) == "table" and type(def.light) == "table" then merge(theme, def.light) end
		merge(theme, value)
		theme.base = nil
		if value.font and not value.boldFont then theme.boldFont = value.font end
	else
		local name = type(value) == "string" and value or "mint"
		if not themes[name] then name = "mint" end
		theme = merge(copy(BASE), themeDef(themes, name) or {})
	end
	return applyContrast(buildColor3(theme))
end
local function resolveStyle(value)
	local name = type(value) == "string" and value or "default"
	if not STYLES[name] then name = "default" end
	local style = copy(STYLES[name])
	if type(value) == "table" then merge(style, value) end
	return style
end
local function serialize(v, indent)
	indent = indent or "\t"
	local t = type(v)
	if t == "string" then return string.format("%q", v) end
	if t == "number" or t == "boolean" then return tostring(v) end
	if typeof(v) == "EnumItem" then return tostring(v) end
	if t ~= "table" then return "nil" end
	if #v > 0 then
		local p = {}
		for i=1,#v do p[#p+1] = serialize(v[i], indent.."\t") end
		return "{ "..table.concat(p, ", ").." }"
	end
	local keys = {}
	for k in pairs(v) do if type(k)=="string" then keys[#keys+1]=k end end
	table.sort(keys)
	if #keys == 0 then return "{}" end
	local p = {}
	for _, k in ipairs(keys) do p[#p+1] = indent.."\t"..k.." = "..serialize(v[k], indent.."\t").."," end
	return "{\n"..table.concat(p,"\n").."\n"..indent.."}"
end

local PALETTE_MAP = {
	bg={v=0.980,sf=0.06,dv=0.055}, side={v=0.945,sf=0.09,dv=0.095}, card={v=1.0,sf=0.02,dv=0.135},
	line={v=0.865,sf=0.16,dv=0.235}, text={v=0.10,sf=0.80,dv=1.0}, muted={v=0.32,sf=0.55,dv=0.86},
	faint={v=0.46,sf=0.42,dv=0.70}, accent={v=0.80,sf=1.0,dv=0.95}, accent2={v=0.78,sf=0.95,dv=0.92},
	good={v=0.72,sf=1.0,dv=0.88}, warn={v=0.76,sf=1.0,dv=0.92}, bad={v=0.74,sf=1.0,dv=0.90}, info={v=0.76,sf=1.0,dv=0.90},
}
local function derivePalette(colors, toLight)
	local out = {}
	for k, hex in pairs(colors) do
		local c = toColor(hex)
		if c then
			local h,s,v = c:ToHSV(); local m = PALETTE_MAP[k]
			if m then out[k] = toLight and hexOf(Color3.fromHSV(h, math.clamp(s*m.sf,0,1), m.v)) or hexOf(Color3.fromHSV(h, s, m.dv))
			else out[k] = toLight and hexOf(Color3.fromHSV(h, s, math.clamp(1-v,0,1))) or hex end
		else out[k] = hex end
	end
	return out
end
local function normalizePalette(p)
	local tmp = applyContrast(buildColor3({colors = copy(p)}))
	local out = {}
	for k,c in pairs(tmp.color3) do out[k] = hexOf(c) end
	return out
end

M.resolveTheme, M.resolveStyle, M.serialize = resolveTheme, resolveStyle, serialize
M.derivePalette, M.normalizePalette = derivePalette, normalizePalette
M.normalizeThemeDef = normalizeThemeDef

local function defaultParent()
	if type(gethui) == "function" then
		local ok, r = pcall(gethui)
		if ok and r then return r end
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end
local function viewportSize()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280,720)
end
local function safeInset()
	local ok, i = pcall(function() return GuiService:GetGuiInset() end)
	return ok and i or Vector2.zero
end
local function touchDevice() return UIS.TouchEnabled and not UIS.KeyboardEnabled end
local function rand(a,b) return a + math.random()*(b-a) end
local function range(v, fb)
	if type(v)=="table" then return tonumber(v[1]) or fb, tonumber(v[2]) or tonumber(v[1]) or fb end
	if type(v)=="number" then return v, v end
	return fb, fb
end
local function isAssetURL(s)
	return type(s) == "string" and (s:match("^rbxassetid://") or s:match("^rbxasset://") or s:match("^rbxthumb://")) ~= nil
end

-- ═══════════ GLASS ═══════════
local GLASS_MARK = "__RLibGlassFolder"
local glassAttached = {}
local function globalEnv() return (getgenv and getgenv()) or _G end
local function sweepGlass()
	local G = globalEnv()
	for _, ch in ipairs(workspace:GetChildren()) do
		if ch:IsA("Folder") and ch:GetAttribute(GLASS_MARK) and #ch:GetChildren()==0 then pcall(function() ch:Destroy() end) end
	end
	local f = G.__RLibGlassFolder
	if typeof(f) ~= "Instance" or not f.Parent then G.__RLibGlassFolder = nil end
end
sweepGlass()
local function glassRoot()
	local G = globalEnv()
	local f = G.__RLibGlassFolder
	if typeof(f)=="Instance" and f.Parent then return f end
	f = Instance.new("Folder"); f.Name = "RL_"..HS:GenerateGUID(false):sub(1,8)
	f:SetAttribute(GLASS_MARK, true); f.Parent = workspace; G.__RLibGlassFolder = f
	return f
end
local function collectGlass()
	local G = globalEnv(); local f = G.__RLibGlassFolder
	if typeof(f)=="Instance" and f.Parent and #f:GetChildren()==0 then pcall(function() f:Destroy() end); G.__RLibGlassFolder = nil end
end
local function detachGlass(gui)
	if not gui then return end
	local rec = glassAttached[gui]
	if rec then
		glassAttached[gui] = nil
		pcall(function() RunService:UnbindFromRenderStep(rec.name) end)
		if rec.container then pcall(function() rec.container:Destroy() end) end
	end
	pcall(function() gui:SetAttribute("__glass", nil) end)
	collectGlass()
end
local glassRotation = CFrame.Angles(0, math.rad(-90), 0)
local function glassCorner(gui)
	local size = gui.AbsoluteSize
	local c = gui:FindFirstChildWhichIsA("UICorner")
	local r = c and (c.CornerRadius.Offset + c.CornerRadius.Scale*math.min(size.X,size.Y)) or 0
	return math.clamp(r, 0, math.min(size.X,size.Y)/2)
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
local function glassAbsT(gui)
	local cur, op = gui, 1
	while cur do
		if cur:IsA("CanvasGroup") then op = op * (1 - cur.GroupTransparency) end
		cur = cur.Parent
	end
	return math.round((1-op)*1000)/1000
end
local function attachGlass(gui, warpFn)
	if glassAttached[gui] then return end
	gui:SetAttribute("__glass", true)
	local name = "Glass_"..HS:GenerateGUID(false)
	local container = Instance.new("Model"); container.Name = name; container.Parent = glassRoot()
	local hl = Instance.new("Highlight")
	hl.FillColor, hl.OutlineTransparency, hl.FillTransparency = Color3.new(0,0,0), 1, 0.9
	hl.Parent = container
	local panes, lastSize, lastRadius, mode = {}, Vector2.zero, -1, "None"
	local function pane()
		local p = Instance.new("Part")
		p.Size, p.Transparency, p.Material = Vector3.new(0.01,1,1), 2, Enum.Material.Glass
		p.Color, p.Anchored, p.CanCollide = Color3.new(0,0,0), true, false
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
		if fresh then for _, d in pairs(panes) do d.Part:Destroy() end; table.clear(panes); mode = target end
		local idx = 1
		local function add(rx,ry,rw,rh,rot,swap)
			if fresh then panes[idx] = {Part = pane()} end
			local d = panes[idx]; if not d then return end
			d.RelX, d.RelY, d.RelW, d.RelH = rx,ry,rw,rh
			d.Rot, d.Swap = rot or CFrame.new(), swap == true
			idx += 1
		end
		if radius <= 0 then add(0,0,1,1)
		else
			local rx, ry = radius/size.X, radius/size.Y
			local iw, ih = (size.X-2*radius)/size.X, (size.Y-2*radius)/size.Y
			add(0,0,iw,ih); add(0,-0.5+ry/2,iw,ry,CFrame.new()); add(0,0.5-ry/2,iw,ry,CFrame.Angles(0,0,math.rad(180)))
			add(-0.5+rx/2,0,rx,ih,CFrame.Angles(0,0,math.rad(90)),true); add(0.5-rx/2,0,rx,ih,CFrame.Angles(0,0,math.rad(-90)),true)
			local hx, hy = rx/2, ry/2
			add(-0.5+hx,-0.5+hy,rx,ry,CFrame.Angles(0,0,math.rad(90)),true); add(0.5-hx,-0.5+hy,rx,ry,CFrame.new())
			add(-0.5+hx,0.5-hy,rx,ry,CFrame.Angles(0,0,math.rad(180))); add(0.5-hx,0.5-hy,rx,ry,CFrame.Angles(0,0,math.rad(-90)),true)
		end
	end
	rebuild()
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if not camera then return end
		if not gui.Parent then detachGlass(gui); return end
		if gui.AbsoluteSize ~= lastSize or glassCorner(gui) ~= lastRadius then rebuild() end
		if not glassVisible(gui) then container.Parent = nil; return end
		local pos, size = gui.AbsolutePosition, gui.AbsoluteSize
		local vs = Vector2.new(size.X, size.Y)
		if vs.X <= 0 or vs.Y <= 0 then container.Parent = nil; return end
		container.Parent = glassRoot()
		local inset = safeInset()
		local csp = pos + vs/2 + inset
		local renderCF = camera:GetRenderCFrame()
		local function plane(px,py)
			local ray = camera:ViewportPointToRay(px,py)
			local dist = 2 / ray.Direction:Dot(renderCF.LookVector)
			return ray.Origin + ray.Direction*dist
		end
		local cwp = plane(csp.X, csp.Y)
		local rgt, lft = plane(csp.X+vs.X/2, csp.Y), plane(csp.X-vs.X/2, csp.Y)
		local top, bot = plane(csp.X, csp.Y-vs.Y/2), plane(csp.X, csp.Y+vs.Y/2)
		local ww, wh = (rgt-lft).Magnitude, (top-bot).Magnitude
		local guiRot = CFrame.Angles(0,0,math.rad(-gui.AbsoluteRotation))
		local at = glassAbsT(gui)
		local warp = math.clamp((warpFn and warpFn() or 2), 0, 10)
		local paneT = math.max(0, warp - at)
		hl.FillTransparency = math.clamp(0.9 + 0.1*at, 0, 1)
		for _, d in ipairs(panes) do
			local off = Vector3.new(d.RelX*ww, -d.RelY*wh, 0)
			local ro = guiRot * off
			local wo = (renderCF.RightVector*ro.X) + (renderCF.UpVector*ro.Y)
			if d.Swap then d.Part.Size = Vector3.new(0.01, d.RelW*ww+0.001, d.RelH*wh+0.001)
			else d.Part.Size = Vector3.new(0.01, d.RelH*wh+0.001, d.RelW*ww+0.001) end
			d.Part.Transparency = paneT
			d.Part.CFrame = CFrame.new(cwp+wo) * renderCF.Rotation * guiRot * d.Rot * glassRotation
		end
	end)
	glassAttached[gui] = {name = name, container = container}
	gui.AncestryChanged:Connect(function(_, parent) if not parent then detachGlass(gui) end end)
end
function M.cleanupGlass() for gui in pairs(glassAttached) do detachGlass(gui) end; sweepGlass() end
function M.applyToAll(fn)
	for i = #M.instances, 1, -1 do
		local inst = M.instances[i]
		if not inst.alive then table.remove(M.instances, i)
		else local ok, err = pcall(fn, inst); if not ok then warn("[RLibrary] applyToAll: "..tostring(err)) end end
	end
end
function M.flushAll() M.applyToAll(function(inst) if inst.flush then inst:flush() end end) end

-- ═══════════ WINDOW ═══════════
function M.new(config)
	config = config or {}
	local self = {
		tabs = {}, tabMap = {}, connections = {},
		labels = {}, tints = {}, corners = {}, icons = {},
		handles = {}, flags = {}, alive = true,
		blurEnabled = config.blur ~= false,
		motion = config.motion ~= false,
		openAnim = config.openAnimation ~= false,
		glassWarp = math.clamp(tonumber(config.glassWarp) or 2, 0, 10),
		textScale = math.clamp(tonumber(config.textScale) or 1, 0.8, 1.3),
		textOutline = config.textOutline ~= false,
		fxEnabled = config.fx ~= false,
		fxIntensity = math.clamp(tonumber(config.fxIntensity) or 0.7, 0, 1),
		fxSpeed = math.clamp(tonumber(config.fxSpeed) or 1, 0.25, 2),
		fxGroups = {back=true, mid=true, front=true, rim=true},
		compactMode = config.compact,
		resolveAsset = config.resolveAsset,
		gradientOverride = nil,
		save = config.save == true,
		file = config.file or "rlibrary-state.json",
		themes = {},
		overrides = type(config.overrides) == "table" and copy(config.overrides) or {},
		styleOverrides = {},
		userScale = math.clamp(tonumber(config.scale) or 1, 0.3, 2),
		toggleKey = config.toggleKey or "RightShift",
		onSettings = config.onSettings,
	}

	self.styleSource = config.style or "default"
	local function resolveStyleNow()
		local s = resolveStyle(self.styleSource)
		if next(self.styleOverrides) ~= nil then merge(s, self.styleOverrides) end
		return s
	end
	self.style = resolveStyleNow()
	if tonumber(self.style.glassWarp) and config.glassWarp == nil then
		self.glassWarp = math.clamp(tonumber(self.style.glassWarp), 0, 10)
	end

	for name, def in pairs(THEMES) do self.themes[name] = normalizeThemeDef(def) end
	if type(config.themes) == "table" then
		for name, def in pairs(config.themes) do
			local norm = normalizeThemeDef(def)
			if norm then self.themes[name] = norm end
		end
	end

	self.themeSource = config.theme or "mint"
	local function resolve()
		local t = resolveTheme(self.themeSource, self.themes)
		if next(self.overrides) ~= nil then
			local customText = self.overrides.colors and self.overrides.colors.text
			merge(t, self.overrides); buildColor3(t)
			if customText then
				local base = t.color3.text
				t.color3.muted = lerpColor(base, t.color3.bg, 0.30)
				t.color3.faint = lerpColor(base, t.color3.bg, 0.50)
			end
			applyContrast(t)
		end
		return t
	end
	self.theme = resolve()
	local theme, style = self.theme, self.style

	self._pending = nil
	if self.save then
		local ok, data = pcall(function() return HS:JSONDecode(readfile(self.file)) end)
		if ok and type(data) == "table" then self._pending = data end
	end

	local minimized, normalSize = false, nil
	local layout, keepInside, applyVisuals, scheduleApply, refreshFx, fxActive
	local compact = false

	local function gap() return math.max(4, math.floor((theme.padding or 14) * 0.45)) end
	local function connect(signal, fn) self.connections[#self.connections+1] = signal:Connect(fn) end

	local activeDrags = {}
	local function drag(input, move, finish) activeDrags[#activeDrags+1] = {input=input, move=move, finish=finish} end
	connect(UIS.InputChanged, function(input)
		for i = #activeDrags, 1, -1 do
			local d = activeDrags[i]
			if d.input == input or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then d.move(input) end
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
		for k,v in pairs(props or {}) do item[k] = v end
		item.Parent = parent
		return item
	end
	local function corner(parent, radius, kind, delta)
		local item = make("UICorner", {CornerRadius = UDim.new(0, math.max(0, radius))}, parent)
		if kind then self.corners[#self.corners+1] = {item=item, kind=kind, delta=delta or 0, base=radius} end
		return item
	end
	local function label(parent, text, size, position, textSize, colorKey, bold)
		local item = make("TextLabel", {
			BackgroundTransparency = 1, Text = tostring(text), TextSize = textSize,
			Font = bold and theme.boldFont or theme.font,
			TextColor3 = theme.color3[colorKey or "text"],
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd, TextStrokeTransparency = 1,
			Size = size, Position = position,
		}, parent)
		self.labels[#self.labels+1] = {item=item, color=colorKey or "text", bold=bold==true, size=textSize}
		return item
	end
	local function tint(item, prop, colorKey, styleKey)
		item[prop] = theme.color3[colorKey]
		if styleKey then item[prop=="BackgroundColor3" and "BackgroundTransparency" or "Transparency"] = style[styleKey] end
		self.tints[#self.tints+1] = {item=item, prop=prop, color=colorKey, styleKey=styleKey}
		return item
	end
	local function icon(source, size, colorKey, parent, track)
		if not source then return nil end
		local img = source
		if type(self.resolveAsset) == "function" then
			local ok, r = pcall(self.resolveAsset, source)
			if ok and type(r)=="string" and r ~= "" then img = r else return nil end
		end
		if not isAssetURL(img) then return nil end
		local item = make("ImageLabel", {
			BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(size, size), ImageColor3 = theme.color3[colorKey or "muted"],
		}, parent)
		if track then self.icons[#self.icons+1] = {item=item, color=colorKey or "muted"} end
		return item
	end
	local function run(fn, ...)
		if type(fn) ~= "function" then return end
		local ok, err = pcall(fn, ...)
		if not ok then warn("[RLibrary] "..tostring(err)) end
	end
	local function tween(item, info, props)
		if not self.motion then
			for k,v in pairs(props) do pcall(function() item[k]=v end) end
			return nil
		end
		local t = Tween:Create(item, info, props); t:Play(); return t
	end
	local function animTween(item, info, props, onDone)
		if not self.motion or not self.alive then
			for k,v in pairs(props) do pcall(function() item[k]=v end) end
			if onDone then onDone() end
			return nil
		end
		local t = Tween:Create(item, info, props)
		if onDone then
			local conn
			conn = t.Completed:Connect(function() conn:Disconnect(); if self.alive then onDone() end end)
		end
		t:Play(); return t
	end
	local function save()
		if not self.save or self.saving then return end
		self.saving = true
		task.delay(0.25, function()
			if self.alive and self.save then pcall(function() writefile(self.file, HS:JSONEncode(self.flags)) end) end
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
				value = {r=math.clamp(math.floor(tonumber(value.r) or 0),0,255), g=math.clamp(math.floor(tonumber(value.g) or 0),0,255),
					b=math.clamp(math.floor(tonumber(value.b) or 0),0,255), a=math.clamp(tonumber(value.a) or 1,0,1)}
			elseif type(value) ~= type(handle.value) then return true end
			if value == handle.value and not quiet then return true end
			handle.value = value
			if handle.apply then handle.apply(value) end
			self.flags[handle.flag] = value
			if not quiet then run(handle.callback, value); save() end
			return true
		end
		handle.setVisible = function(v)
			handle.visible = v ~= false
			if handle.root then handle.root.Visible = handle.visible end
			if handle.page then task.defer(function() self:_clampPage(handle.page) end) end
			return handle.visible
		end
		self.handles[handle.flag] = handle
		self.handles[handle.label] = handle
		self.flags[handle.flag] = handle.value
		local pending = self._pending and self._pending[handle.flag]
		if pending ~= nil then handle.set(pending, true) else handle.set(handle.value, true) end
		return handle
	end
	function self:_clampPage(page)
		if not page or not page.Parent then return end
		local maxY = math.max(0, page.AbsoluteCanvasSize.Y - page.AbsoluteWindowSize.Y)
		local p = page.CanvasPosition
		if p.Y > maxY then page.CanvasPosition = Vector2.new(p.X, maxY) end
	end
	function self:set(flag, value) local h = self.handles[flag]; return h ~= nil and h.set(value) or false end
	function self:get(flag) local h = self.handles[flag]; return h and h.value or nil end

	-- GUI
	local parent = config.parent or defaultParent()
	local guiName = config.guiName or "__rlibrary"
	if config.replace ~= false then
		local prev = parent:FindFirstChild(guiName)
		if prev then prev:Destroy() end
	end
	self.gui = make("ScreenGui", {Name=guiName, ResetOnSpawn=false, IgnoreGuiInset=true,
		DisplayOrder=config.displayOrder or 100, ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, parent)
	self.win = make("CanvasGroup", {Name="Window", Size=UDim2.fromOffset(theme.windowSize[1], theme.windowSize[2]),
		Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
		BackgroundColor3=theme.color3.bg, BackgroundTransparency=style.window, GroupTransparency=0,
		BorderSizePixel=0, Active=true, ClipsDescendants=true, ZIndex=2}, self.gui)
	corner(self.win, theme.radius, "win")
	self.stroke = make("UIStroke", {Color=theme.color3.line, Thickness=theme.strokeWidth or 1,
		Transparency=style.stroke, ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, self.win)
	self.scale = make("UIScale", {Scale=1}, self.win)

	-- gradient lives on its own frame so CanvasGroup compositing cannot darken it
	self.gradFrame = make("Frame", {Name="Gradient", Size=UDim2.fromScale(1,1),
		BackgroundColor3=Color3.new(1,1,1), BackgroundTransparency=style.window,
		BorderSizePixel=0, Visible=false, ZIndex=1}, self.win)
	corner(self.gradFrame, theme.radius, "win")

	local g = gap()
	self.bar = make("Frame", {Name="TitleBar", Position=UDim2.fromOffset(g,g), Size=UDim2.new(1,-2*g,0,theme.titleHeight),
		BackgroundColor3=theme.color3.side, BackgroundTransparency=style.sidebar, BorderSizePixel=0, Active=true, ZIndex=4}, self.win)
	corner(self.bar, theme.radius, "bar")
	self.title = label(self.bar, config.title or config.name or M.name, UDim2.new(1,-170,0,22), UDim2.fromOffset(16,6), theme.typography.title, "text", true)
	self.subtitle = label(self.bar, config.subtitle or "universal · minimal · fast", UDim2.new(1,-170,0,16), UDim2.fromOffset(16,27), theme.typography.subtitle, "faint")
	if config.titleIcon then
		local tic = icon(config.titleIcon, 20, "accent", self.bar, true)
		if tic then tic.AnchorPoint = Vector2.new(1,0.5); tic.Position = UDim2.new(0,40,0.5,0) end
	end
	local function barButton(text, offset)
		local b = make("TextButton", {Size=UDim2.fromOffset(30,30), Position=UDim2.new(1,offset,0,10),
			BackgroundColor3=theme.color3.card, BackgroundTransparency=style.card, BorderSizePixel=0,
			Text=text, TextSize=16, Font=theme.font, TextColor3=theme.color3.text, AutoButtonColor=true, ZIndex=5}, self.bar)
		corner(b, theme.buttonRadius, "btn")
		return b
	end
	self.settingsButton = nil
	if config.showSettings ~= false then self.settingsButton = barButton(config.settingsGlyph or "⚙", -114) end
	self.minimizeButton = barButton("−", -78)
	self.closeButton = barButton("×", -42)

	self.body = make("Frame", {Name="Body", Position=UDim2.fromOffset(0, theme.titleHeight + g*2),
		Size=UDim2.new(1,0,1,-(theme.titleHeight + g*2)), BackgroundTransparency=1, ZIndex=3}, self.win)
	self.side = make("Frame", {Name="Sidebar", Position=UDim2.fromOffset(g,0), Size=UDim2.new(0,theme.sidebarWidth,1,-g),
		BackgroundColor3=theme.color3.side, BackgroundTransparency=style.sidebar, BorderSizePixel=0, ZIndex=2}, self.body)
	corner(self.side, theme.radius, "side")
	self.nav = make("ScrollingFrame", {Name="Nav", Size=UDim2.new(1,-16,1,-42), Position=UDim2.fromOffset(8,12),
		BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageTransparency=0.5,
		AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new(), ZIndex=3}, self.side)
	make("UIListLayout", {Padding=UDim.new(0,4), SortOrder=Enum.SortOrder.LayoutOrder}, self.nav)
	self.version = label(self.side, config.versionText or (M.version.." · "..M.name), UDim2.new(1,-16,0,16), UDim2.new(0,8,1,-24), theme.typography.caption, "faint")
	self.tabBar = make("ScrollingFrame", {Name="TabBar", Position=UDim2.fromOffset(g,0), Size=UDim2.new(1,-2*g,0,theme.tabBarHeight),
		BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=0, ScrollingDirection=Enum.ScrollingDirection.X,
		AutomaticCanvasSize=Enum.AutomaticSize.X, CanvasSize=UDim2.new(), Visible=false, ZIndex=3}, self.body)
	make("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,6),
		SortOrder=Enum.SortOrder.LayoutOrder, VerticalAlignment=Enum.VerticalAlignment.Center}, self.tabBar)
	self.content = make("Frame", {Name="Content", Position=UDim2.fromOffset(theme.sidebarWidth + g*2, 0),
		Size=UDim2.new(1, -(theme.sidebarWidth + g*3), 1, -g), BackgroundTransparency=1, ZIndex=3}, self.body)
	self.grip = make("TextButton", {Name="Grip", Size=UDim2.new(1,0,0,16), Position=UDim2.new(0,0,1,-16),
		BackgroundTransparency=1, Text="", AutoButtonColor=false, ZIndex=10}, self.win)
	self.gripPill = make("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,1),
		Size=UDim2.fromOffset(48,3), BackgroundColor3=theme.color3.faint, BackgroundTransparency=0.3, BorderSizePixel=0, ZIndex=11}, self.grip)
	corner(self.gripPill, 2)
	self.pill = make("TextButton", {Name="Pill", Size=UDim2.fromOffset(50,50), AnchorPoint=Vector2.new(1,1),
		Position=UDim2.new(1,-14,1,-14), BackgroundColor3=theme.color3.card, BackgroundTransparency=0.04,
		Text=config.pillGlyph or "☰", TextSize=20, Font=theme.boldFont, TextColor3=theme.color3.accent,
		BorderSizePixel=0, Visible=false, AutoButtonColor=true, ZIndex=20}, self.gui)
	corner(self.pill, 25)
	make("UIStroke", {Color=theme.color3.accent, Thickness=1, Transparency=0.45}, self.pill)

	local function updateBlur()
		if self.blur then self.blur:Destroy(); self.blur = nil end
		if self.style.glassTag then attachGlass(self.win, function() return self.glassWarp or 2 end); return end
		detachGlass(self.win)
		if self.blurEnabled and (self.style.blur or 0) > 0 then
			self.blur = make("BlurEffect", {Name="__RBlur", Size=self.style.blur, Enabled=self.win.Visible}, Lighting)
		end
	end
	local function updateSheen()
		if self.sheen then self.sheen:Destroy(); self.sheen = nil end
		if self.style.frost then
			self.sheen = make("Frame", {Name="__RSheen", Size=UDim2.fromScale(1,1), BackgroundColor3=Color3.new(0,0,0),
				BackgroundTransparency=0.86, BorderSizePixel=0, ZIndex=9}, self.win)
			corner(self.sheen, theme.radius, "win")
		elseif self.style.sheen then
			local s = make("Frame", {Name="__RSheen", Size=UDim2.fromScale(1,1), BackgroundColor3=Color3.new(1,1,1),
				BackgroundTransparency=0, BorderSizePixel=0, ZIndex=9}, self.win)
			corner(s, theme.radius, "win")
			make("UIGradient", {Rotation=90, Transparency=NumberSequence.new({
				NumberSequenceKeypoint.new(0,0.5), NumberSequenceKeypoint.new(0.45,0.82), NumberSequenceKeypoint.new(1,0.95)})}, s)
			self.sheen = s
		end
	end
	local function styleSig()
		local s = self.style
		return table.concat({tostring(s.window),tostring(s.sidebar),tostring(s.card),tostring(s.stroke),
			tostring(s.blur),tostring(s.frost),tostring(s.glassTag),tostring(s.sheen),tostring(self.blurEnabled)}, "|")
	end
	updateBlur(); updateSheen()
	self._styleSig = styleSig()

	-- ═══════════ THEME FX ═══════════
	local pointer = {x=0.5, y=0.5, active=false}
	local function fxColor(spec) return toColor(spec and spec.color) or self.theme.color3.accent end
	local function setAlpha(obj, alpha)
		if obj:IsA("ImageLabel") then obj.ImageTransparency = 1 - alpha
		elseif obj:IsA("TextLabel") then obj.TextTransparency = 1 - alpha
		else obj.BackgroundTransparency = 1 - alpha end
	end
	local function spriteFor(cont, img, w, h, col, z)
		if isAssetURL(img) then
			return make("ImageLabel", {BackgroundTransparency=1, Image=img, ImageColor3=col, ImageTransparency=1,
				ScaleType=Enum.ScaleType.Fit, AnchorPoint=Vector2.new(0.5,0.5),
				Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(w,h), ZIndex=z or 1}, cont)
		end
		local f = make("Frame", {BackgroundColor3=col, BackgroundTransparency=1, BorderSizePixel=0,
			AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5),
			Size=UDim2.fromOffset(w,h), ZIndex=z or 1}, cont)
		make("UICorner", {CornerRadius=UDim.new(0.5,0)}, f)
		return f
	end
	local function spawnRipple(cont, x, y, col, maxR, op)
		if not cont or not cont.Parent then return end
		local ring = make("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(x,y),
			Size=UDim2.fromOffset(10,10), BackgroundTransparency=1, BorderSizePixel=0, ZIndex=2}, cont)
		make("UICorner", {CornerRadius=UDim.new(1,0)}, ring)
		local st = make("UIStroke", {Color=col, Thickness=2, Transparency=1-op}, ring)
		local info = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local t1 = Tween:Create(ring, info, {Size=UDim2.fromOffset(maxR,maxR)})
		local t2 = Tween:Create(st, info, {Transparency=1})
		t1.Completed:Connect(function() ring:Destroy() end)
		t1:Play(); t2:Play()
	end
	local function makePumpkin(parentLayer, size, bodyCol, glowCol)
		local holder = make("Frame", {BackgroundTransparency=1, AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromOffset(size,size), ZIndex=2}, parentLayer)
		make("Frame", {BackgroundColor3=Color3.fromRGB(58,132,58), BorderSizePixel=0, Size=UDim2.new(0.13,0,0.22,0), Position=UDim2.new(0.435,0,0.02,0), ZIndex=2}, holder)
		local body = make("Frame", {BackgroundColor3=bodyCol, BorderSizePixel=0, Size=UDim2.new(0.94,0,0.76,0), Position=UDim2.new(0.03,0,0.22,0), ZIndex=3}, holder)
		make("UICorner", {CornerRadius=UDim.new(0.5,0)}, body)
		local glow = {}
		for _, sx in ipairs({0.25, 0.6}) do
			glow[#glow+1] = make("Frame", {BackgroundColor3=glowCol, BorderSizePixel=0, Rotation=45, Size=UDim2.new(0.17,0,0.17,0), Position=UDim2.new(sx,0,0.42,0), ZIndex=4}, holder)
		end
		local mouth = make("Frame", {BackgroundColor3=glowCol, BorderSizePixel=0, Size=UDim2.new(0.44,0,0.11,0), Position=UDim2.new(0.28,0,0.7,0), ZIndex=4}, holder)
		make("UICorner", {CornerRadius=UDim.new(0,2)}, mouth)
		glow[#glow+1] = mouth
		return holder, glow, body
	end

	local function destroyFx()
		if self._fxConn then self._fxConn:Disconnect(); self._fxConn = nil end
		if self._fxPointerConn then self._fxPointerConn:Disconnect(); self._fxPointerConn = nil end
		if self.fxLayer then self.fxLayer:Destroy(); self.fxLayer = nil end
		self._fx = nil
	end

	local function buildFx()
		destroyFx()
		local fx = self.theme.fx
		if type(fx) ~= "table" or type(fx.layers) ~= "table" or #fx.layers == 0 then return end
		local wrapper = make("Frame", {Name="__RFx", Size=UDim2.fromScale(1,1), BackgroundTransparency=1,
			ClipsDescendants=true, Active=false, ZIndex=5}, self.win)
		corner(wrapper, self.theme.radius, "win")
		self.fxLayer = wrapper
		local containers, items = {}, {}
		local function containerFor(group)
			local c = containers[group]
			if not c then
				c = make("Frame", {Name="g_"..group, Size=UDim2.fromScale(1,1), BackgroundTransparency=1,
					Active=false, ZIndex=FX_GROUP_Z[group]}, wrapper)
				containers[group] = c
			end
			return c
		end
		local rippleCont, interactive = nil, false

		for _, spec in ipairs(fx.layers) do
			local group = FX_GROUP_Z[spec.group] and spec.group or (FX_GROUP_DEFAULT[spec.kind] or "mid")
			if self.fxGroups[group] ~= false then
				local cont = containerFor(group)
				local kind = spec.kind
				local sMin, sMax = range(spec.size, 5)
				local o = math.clamp(tonumber(spec.opacity) or 0.5, 0, 1)
				local col = fxColor(spec)
				local img = spec.image
				if img and not isAssetURL(img) and type(self.resolveAsset) == "function" then
					local ok, r = pcall(self.resolveAsset, img)
					img = (ok and isAssetURL(r)) and r or nil
				elseif img and not isAssetURL(img) then img = nil end

				if kind == "fall" or kind == "float" then
					local n = math.clamp(math.floor(tonumber(spec.count) or 16), 0, 90)
					local vMin, vMax = range(spec.speed, 0.08)
					local vSMin, vSMax = range(spec.swaySpeed, 0.9)
					local rMin, rMax = range(spec.spin, 30)
					for _ = 1, n do
						local size = rand(sMin, sMax)
						local obj = spriteFor(cont, img, size, size, col, 1)
						items[#items+1] = {kind=kind, group=group, obj=obj, x=math.random(), y=math.random()*1.2-0.1,
							vy=rand(vMin,vMax), sway=tonumber(spec.sway) or 0.02, swaySpeed=rand(vSMin,vSMax),
							phase=math.random()*6.28, spin=rand(rMin,rMax), rot=math.random()*360, base=o, follow=spec.color==nil}
					end

				elseif kind == "twinkle" then
					local n = math.clamp(math.floor(tonumber(spec.count) or 20), 0, 120)
					local pMin, pMax = range(spec.speed, 1.6)
					for _ = 1, n do
						local size = rand(sMin, sMax)
						local obj = spriteFor(cont, img, size, size, col, 1)
						obj.Position = UDim2.fromScale(math.random(), math.random())
						items[#items+1] = {kind="twinkle", group=group, obj=obj, speed=rand(pMin,pMax),
							phase=math.random()*6.28, base=o, follow=spec.color==nil}
					end

				elseif kind == "blink" then
					for _, a in ipairs(spec.anchors or {{0.12,0.86},{0.88,0.88}}) do
						local size = rand(sMin, sMax)
						local obj = spriteFor(cont, img, size, size, col, 2)
						obj.Position = UDim2.fromScale(a[1], a[2])
						items[#items+1] = {kind="blink", group=group, obj=obj, speed=tonumber(spec.pulse) or 1.5,
							phase=math.random()*6.28, base=o, follow=spec.color==nil}
					end

				elseif kind == "pumpkin" then
					local glowCol = toColor(spec.glow) or self.theme.color3.warn
					for _, a in ipairs(spec.anchors or {{0.12,0.88},{0.88,0.9}}) do
						local size = rand(sMin, sMax)
						local holder, glow, body = makePumpkin(cont, size, col, glowCol)
						holder.Position = UDim2.fromScale(a[1], a[2])
						items[#items+1] = {kind="pumpkin", group=group, obj=holder, glow=glow, body=body, ax=a[1], ay=a[2],
							speed=tonumber(spec.pulse) or 1.4, phase=math.random()*6.28, base=o, follow=spec.color==nil}
					end

				elseif kind == "sweep" then
					local w = math.clamp(tonumber(spec.width) or 0.4, 0.1, 1)
					local obj = make("Frame", {BackgroundColor3=col, BackgroundTransparency=1, BorderSizePixel=0,
						Size=UDim2.fromScale(w,1), Position=UDim2.fromScale(-w,0), ZIndex=1}, cont)
					make("UIGradient", {Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0), NumberSequenceKeypoint.new(1,1)})}, obj)
					items[#items+1] = {kind="sweep", group=group, obj=obj, w=w, x=-w, speed=tonumber(spec.speed) or 0.15, base=o, follow=spec.color==nil}

				elseif kind == "glow" then
					local obj = make("Frame", {Size=UDim2.fromScale(1,1), BackgroundTransparency=1, BorderSizePixel=0, ZIndex=1}, cont)
					corner(obj, self.theme.radius, "win")
					local st = make("UIStroke", {Color=col, Thickness=tonumber(spec.thickness) or 2, Transparency=1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, obj)
					items[#items+1] = {kind="glow", group=group, obj=obj, stroke=st, speed=tonumber(spec.pulse) or 0.7, phase=math.random()*6.28, base=o, follow=spec.color==nil}

				elseif kind == "water" then
					local bands = math.clamp(math.floor(tonumber(spec.bands) or 5), 1, 14)
					local amp = tonumber(spec.amplitude) or 0.02
					local spd = tonumber(spec.speed) or 0.25
					for i = 1, bands do
						local obj = make("Frame", {BackgroundColor3=col, BackgroundTransparency=1, BorderSizePixel=0,
							AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromScale(1.5, (1/bands)*1.7),
							Position=UDim2.fromScale(0.5, (i-0.5)/bands), ZIndex=1}, cont)
						make("UIGradient", {Rotation=90, Transparency=NumberSequence.new({
							NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0), NumberSequenceKeypoint.new(1,1)})}, obj)
						items[#items+1] = {kind="water", group=group, obj=obj, baseY=(i-0.5)/bands, amp=amp,
							speed=spd, phase=math.random()*6.28, base=o, follow=spec.color==nil}
					end
					local shafts = math.clamp(math.floor(tonumber(spec.shafts) or 0), 0, 12)
					local so = math.clamp(tonumber(spec.shaftOpacity) or 0.07, 0, 1)
					for i = 1, shafts do
						local obj = make("Frame", {BackgroundColor3=toColor(spec.shaftColor) or col, BackgroundTransparency=1,
							BorderSizePixel=0, AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromScale(rand(0.04,0.10), 1.8),
							Rotation=rand(-22,-8), Position=UDim2.fromScale((i-0.5)/shafts, 0.4), ZIndex=2}, cont)
						make("UIGradient", {Rotation=0, Transparency=NumberSequence.new({
							NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0), NumberSequenceKeypoint.new(1,1)})}, obj)
						items[#items+1] = {kind="shaft", group=group, obj=obj, baseX=(i-0.5)/shafts,
							speed=spd*0.6, phase=math.random()*6.28, base=so, follow=spec.color==nil}
					end

				elseif kind == "ripple" then
					rippleCont = cont
					items[#items+1] = {kind="rippleSrc", group=group, obj=cont, timer=rand(0,1),
						rate=math.max(0.02, tonumber(spec.rate) or 0.6), rMin=sMin, rMax=sMax,
						base=o, col=col, follow=spec.color==nil}

				elseif kind == "sway" then
					local wMin, wMax = range(spec.width, 34)
					local hMin, hMax = range(spec.height, 110)
					for _, a in ipairs(spec.anchors or {{0.08,1},{0.92,1}}) do
						local w, h = rand(wMin,wMax), rand(hMin,hMax)
						local obj
						if isAssetURL(img) then
							obj = make("ImageLabel", {BackgroundTransparency=1, Image=img, ImageColor3=col, ImageTransparency=1,
								ScaleType=Enum.ScaleType.Stretch, AnchorPoint=Vector2.new(0.5,1),
								Size=UDim2.fromOffset(w,h), Position=UDim2.fromScale(a[1], a[2]), ZIndex=4}, cont)
						else
							obj = make("Frame", {BackgroundColor3=col, BackgroundTransparency=1, BorderSizePixel=0,
								AnchorPoint=Vector2.new(0.5,1), Size=UDim2.fromOffset(w,h),
								Position=UDim2.fromScale(a[1], a[2]), ZIndex=4}, cont)
							make("UICorner", {CornerRadius=UDim.new(0, math.floor(w/2))}, obj)
						end
						items[#items+1] = {kind="sway", group=group, obj=obj, angle=tonumber(spec.angle) or 6,
							speed=tonumber(spec.speed) or 0.5, phase=math.random()*6.28, base=o, follow=spec.color==nil}
					end

				elseif kind == "school" then
					local n = math.clamp(math.floor(tonumber(spec.count) or 6), 0, 30)
					if n > 0 then interactive = true end
					local vMin, vMax = range(spec.speed, 0.08)
					for _ = 1, n do
						local len = rand(sMin, sMax)
						local hit = make("TextButton", {Text="", AutoButtonColor=false, BackgroundTransparency=1,
							BorderSizePixel=0, Active=true, AnchorPoint=Vector2.new(0.5,0.5),
							Size=UDim2.fromOffset(len*1.5, len*0.95), Position=UDim2.fromScale(math.random(), rand(0.15,0.85)),
							ZIndex=3}, cont)
						local sprite = spriteFor(hit, img, len, len*0.62, col, 1)
						items[#items+1] = {kind="school", group=group, obj=hit, sprite=sprite,
							x=math.random(), y=rand(0.15,0.85), heading=rand(0,6.28), speed=rand(vMin,vMax),
							wanderSpeed=rand(0.5,1.4), turnRate=tonumber(spec.turnRate) or 0.9,
							phase=math.random()*6.28, base=o, follow=spec.color==nil,
							flee=0, fleeTime=tonumber(spec.fleeTime) or 0.9, fleeBoost=tonumber(spec.fleeBoost) or 3.4,
							fleeRadius=tonumber(spec.fleeRadius) or 0.22, avoidRadius=tonumber(spec.avoidRadius) or 0.14,
							skittish=spec.skittish ~= false, col=col, rippleMax=len*3}
					end
				end
			end
		end

		self._fx = {items = items, t = 0, containers = containers, rippleCont = rippleCont}

		if interactive then
			self._fxPointerConn = UIS.InputChanged:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
				local layer = self.fxLayer
				if not layer or not layer.Parent then return end
				local ap, as = layer.AbsolutePosition, layer.AbsoluteSize
				if as.X < 1 or as.Y < 1 then return end
				pointer.x = (input.Position.X - ap.X)/as.X
				pointer.y = (input.Position.Y - ap.Y)/as.Y
				pointer.active = pointer.x > -0.25 and pointer.x < 1.25 and pointer.y > -0.25 and pointer.y < 1.25
			end)
			for _, it in ipairs(items) do
				if it.kind == "school" then
					connect(it.obj.InputBegan, function(input)
						if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
						if not self._fx or not fxActive() then return end
						local dx, dy = it.x - pointer.x, it.y - pointer.y
						local d = math.sqrt(dx*dx + dy*dy)
						if d < 0.001 then dx, dy, d = 1, 0, 1 end
						it.heading = math.atan2(dy/d, dx/d)
						it.flee = it.fleeTime
						local rc = (self._fx and self._fx.rippleCont) or it.obj.Parent
						spawnRipple(rc, it.x, it.y, it.col, it.rippleMax, 0.55 * self.fxIntensity)
						for _, other in ipairs(self._fx.items) do
							if other.kind == "school" and other ~= it then
								local ox, oy = other.x - it.x, other.y - it.y
								local od = math.sqrt(ox*ox + oy*oy)
								if od < it.fleeRadius and od > 0.0001 then
									other.heading = math.atan2(oy/od, ox/od)
									other.flee = math.max(other.flee, other.fleeTime * 0.7)
								end
							end
						end
					end)
				end
			end
		end
	end

	local function stepFx(dt)
		local fx = self._fx
		local layer = self.fxLayer
		if not fx or not layer or not layer.Parent then return end
		if layer.AbsoluteSize.X < 2 or layer.AbsoluteSize.Y < 2 then return end
		local rate = self.fxSpeed
		fx.t += dt * rate
		local inten = self.fxIntensity
		for _, it in ipairs(fx.items) do
			local obj = it.obj
			if it.kind == "fall" or it.kind == "float" then
				it.y += it.vy * dt * rate * (it.kind=="fall" and 1 or -1)
				it.rot += it.spin * dt * rate
				if it.kind=="fall" and it.y > 1.14 then it.y = -0.14; it.x = math.random() end
				if it.kind=="float" and it.y < -0.14 then it.y = 1.14; it.x = math.random() end
				local sway = math.sin(fx.t * it.swaySpeed + it.phase) * it.sway
				obj.Position = UDim2.fromScale(it.x + sway, it.y)
				obj.Rotation = it.rot
				setAlpha(obj, it.base * inten)
			elseif it.kind == "twinkle" then
				setAlpha(obj, it.base * inten * (0.25 + 0.75*math.abs(math.sin(fx.t*it.speed + it.phase))))
			elseif it.kind == "blink" then
				setAlpha(obj, it.base * inten * (0.3 + 0.7*math.abs(math.sin(fx.t*it.speed + it.phase))))
			elseif it.kind == "pumpkin" then
				local pulse = 0.35 + 0.65*math.abs(math.sin(fx.t*it.speed + it.phase))
				for _, gp in ipairs(it.glow) do gp.BackgroundTransparency = 1 - math.clamp(pulse*inten, 0, 1) end
				obj.Position = UDim2.fromScale(it.ax, it.ay + math.sin(fx.t*0.8 + it.phase)*0.008)
				obj.Rotation = math.sin(fx.t*0.6 + it.phase)*4
			elseif it.kind == "sweep" then
				it.x += it.speed * dt * rate
				if it.x > 1.05 then it.x = -it.w end
				obj.Position = UDim2.fromScale(it.x, 0)
				obj.BackgroundTransparency = 1 - it.base * inten
			elseif it.kind == "glow" then
				local a = 0.35 + 0.65*math.abs(math.sin(fx.t*it.speed + it.phase))
				it.stroke.Transparency = 1 - math.clamp(it.base*inten*a, 0, 1)
			elseif it.kind == "water" then
				local y = it.baseY + math.sin(fx.t*it.speed + it.phase) * it.amp
				local x = 0.5 + math.sin(fx.t*it.speed*0.7 + it.phase) * 0.05
				obj.Position = UDim2.fromScale(x, y)
				obj.Rotation = math.sin(fx.t*it.speed*0.5 + it.phase) * 2
				obj.BackgroundTransparency = 1 - it.base*inten*(0.6 + 0.4*math.abs(math.sin(fx.t*it.speed + it.phase)))
			elseif it.kind == "shaft" then
				local x = it.baseX + math.sin(fx.t*it.speed + it.phase) * 0.06
				obj.Position = UDim2.fromScale(x, 0.4)
				obj.BackgroundTransparency = 1 - it.base*inten*(0.45 + 0.55*math.abs(math.sin(fx.t*it.speed*1.3 + it.phase)))
			elseif it.kind == "sway" then
				obj.Rotation = math.sin(fx.t*it.speed + it.phase) * it.angle
				setAlpha(obj, it.base * inten)
			elseif it.kind == "rippleSrc" then
				it.timer -= dt * rate
				if it.timer <= 0 then
					it.timer = 1 / it.rate
					spawnRipple(obj, rand(0.1,0.9), rand(0.15,0.9), it.col, rand(it.rMin, it.rMax), it.base*inten)
				end
			elseif it.kind == "school" then
				it.heading += math.sin(fx.t * it.wanderSpeed + it.phase) * it.turnRate * dt
				if it.skittish and pointer.active then
					local dx, dy = it.x - pointer.x, it.y - pointer.y
					local d = math.sqrt(dx*dx + dy*dy)
					if d < it.avoidRadius and d > 0.0001 then
						local away = math.atan2(dy/d, dx/d)
						local diff = (away - it.heading + math.pi) % (2*math.pi) - math.pi
						it.heading += diff * math.min(1, dt * 2.5)
					end
				end
				if it.flee > 0 then it.flee = math.max(0, it.flee - dt) end
				local sp = it.speed * (1 + (it.flee / math.max(0.01, it.fleeTime)) * it.fleeBoost)
				it.x += math.cos(it.heading) * sp * dt * rate
				it.y += math.sin(it.heading) * sp * 0.55 * dt * rate
				if it.x < 0.05 then it.x = 0.05; it.heading = math.pi - it.heading end
				if it.x > 0.95 then it.x = 0.95; it.heading = math.pi - it.heading end
				if it.y < 0.08 then it.y = 0.08; it.heading = -it.heading end
				if it.y > 0.92 then it.y = 0.92; it.heading = -it.heading end
				obj.Position = UDim2.fromScale(it.x, it.y)
				local right = math.cos(it.heading) > 0
				local tilt = math.clamp(math.sin(it.heading) * 14, -14, 14)
				it.sprite.Rotation = (right and 180 or 0) + (right and -tilt or tilt)
				setAlpha(it.sprite, it.base * inten)
			end
		end
	end

	fxActive = function()
		return self.fxEnabled and self.fxIntensity > 0 and self._fx ~= nil and #self._fx.items > 0
	end
	local function syncFx()
		if not self.fxLayer then return end
		local on = fxActive()
		self.fxLayer.Visible = on
		if on and not self._fxConn then
			self._fxConn = RunService.Heartbeat:Connect(function(dt) stepFx(math.min(dt, 0.05)) end)
		elseif not on and self._fxConn then
			self._fxConn:Disconnect(); self._fxConn = nil
		end
	end
	local function recolorFx()
		if not self._fx then return end
		local accent = self.theme.color3.accent
		for _, it in ipairs(self._fx.items) do
			if it.follow then
				if it.kind == "pumpkin" then if it.body then it.body.BackgroundColor3 = accent end
				elseif it.kind == "school" then
					it.col = accent
					if it.sprite:IsA("ImageLabel") then it.sprite.ImageColor3 = accent else it.sprite.BackgroundColor3 = accent end
				elseif it.kind == "rippleSrc" then it.col = accent
				elseif it.obj:IsA("ImageLabel") then it.obj.ImageColor3 = accent
				elseif it.obj:IsA("Frame") then it.obj.BackgroundColor3 = accent end
				if it.stroke then it.stroke.Color = accent end
			end
		end
	end
	local function groupSig()
		local s = ""
		for _, gn in ipairs(FX_GROUP_ORDER) do s = s .. (self.fxGroups[gn] ~= false and "1" or "0") end
		return s
	end
	refreshFx = function()
		local ok, sig = pcall(function() return HS:JSONEncode(self.theme.fx or {}) end)
		sig = (ok and sig or "none") .. "|" .. groupSig()
		if sig ~= self._fxSig then
			self._fxSig = sig
			if self._fx == nil then
				buildFx()
			else
				self._fxDirty = true
				if not self._fxQueued then
					self._fxQueued = true
					task.delay(0.09, function()
						self._fxQueued = false
						if self.alive and self._fxDirty then
							self._fxDirty = false
							buildFx(); recolorFx(); syncFx()
						end
					end)
				end
			end
		end
		recolorFx(); syncFx()
	end

	-- popups
	local function closePopup()
		if self.popup then self.popup:Destroy(); self.popup = nil end
		if self.popupScrim then self.popupScrim:Destroy(); self.popupScrim = nil end
		self.popupOwner = nil
	end
	self.closePopup = closePopup
	local function popupAnchor(anchorItem, width, height, owner)
		closePopup()
		local s = self.scale.Scale
		local winW = self.win.AbsoluteSize.X / s
		local winH = self.win.AbsoluteSize.Y / s
		local px = (anchorItem.AbsolutePosition.X - self.win.AbsolutePosition.X)/s
		local py = (anchorItem.AbsolutePosition.Y - self.win.AbsolutePosition.Y + anchorItem.AbsoluteSize.Y)/s + 4
		px = math.clamp(px, 8, math.max(8, winW - width - 8))
		py = math.clamp(py, 8, math.max(8, winH - height - 8))
		self.popupScrim = make("TextButton", {Name="PopupScrim", Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Text="", AutoButtonColor=false, ZIndex=18}, self.win)
		self.popupScrim.Activated:Connect(closePopup)
		self.popupOwner = owner
		return px, py
	end
	connect(UIS.InputBegan, function(input) if input.KeyCode == Enum.KeyCode.Escape and self.popup then closePopup() end end)

	-- ═══════════ ELEMENT BUILDERS ═══════════
	local function makeElements(parentObj, clampPage, counter)
		local E = {_handles = {}}
		local function ord()
			counter.n += 1
			return counter.n
		end
		local function track(h) E._handles[#E._handles+1] = h; return h end
		function E._reset() counter.n = 0 end

		local function row(height)
			local card = make("Frame", {Size=UDim2.new(1,0,0,height), BorderSizePixel=0, LayoutOrder=ord()}, parentObj)
			corner(card, theme.buttonRadius+2, "btn", 2); tint(card, "BackgroundColor3", "card", "card")
			return card
		end
		local function head(card, text, desc, rightPad)
			label(card, text, UDim2.new(1,-(rightPad or 24),0,18), UDim2.fromOffset(12, desc and 9 or 13), theme.typography.body, "text")
			if desc then label(card, desc, UDim2.new(1,-(rightPad or 24),0,15), UDim2.fromOffset(12,29), theme.typography.desc, "faint") end
		end

		function E.section(text, sopts)
			sopts = type(sopts) == "table" and sopts or {}
			local wrap = make("Frame", {Size=UDim2.new(1,0,0,24), BackgroundTransparency=1, LayoutOrder=ord()}, parentObj)
			local sIcon = sopts.icon and icon(sopts.icon, 16, "accent", wrap, true) or nil
			if sIcon then sIcon.AnchorPoint = Vector2.new(0,0.5); sIcon.Position = UDim2.new(0,0,0.5,0) end
			label(wrap, text, UDim2.new(1, sIcon and -22 or 0, 0, 24), UDim2.fromOffset(sIcon and 22 or 0, 0), 13, "text", true)
			return wrap
		end
		function E.label(text)
			local l = label(parentObj, text, UDim2.new(1,0,0,18), UDim2.new(), theme.typography.body, "muted")
			l.LayoutOrder = ord()
			return l
		end
		function E.toggle(text, value, callback, desc)
			local card = row(desc and 56 or 44); head(card, text, desc, 72)
			local track_ = make("TextButton", {Size=UDim2.fromOffset(40,22), Position=UDim2.new(1,-52,0,desc and 17 or 11), BorderSizePixel=0, Text="", AutoButtonColor=false}, card)
			corner(track_, 11)
			local knob = make("Frame", {Size=UDim2.fromOffset(16,16), Position=UDim2.fromOffset(3,3), BorderSizePixel=0}, track_)
			corner(knob, 8)
			local handle = {label=text, kind="toggle", value=value==true, callback=callback, root=card, page=clampPage}
			handle.apply = function(on)
				track_.BackgroundColor3 = on and theme.color3.accent or theme.color3.line
				track_.BackgroundTransparency = math.min(style.card, 0.12)
				knob.BackgroundColor3 = on and theme.color3.bg or theme.color3.text
				local target = UDim2.fromOffset(on and 21 or 3, 3)
				if self.motion then tween(knob, TweenInfo.new(0.12), {Position=target}) else knob.Position = target end
			end
			register(handle); track(handle)
			connect(track_.Activated, function() handle.set(not handle.value) end)
			return handle
		end
		function E.slider(text, min, max, value, callback, desc)
			min, max = tonumber(min) or 0, tonumber(max) or 100
			if max <= min then max = min + 1 end
			local card = row(desc and 70 or 54)
			label(card, text, UDim2.new(1,-74,0,18), UDim2.fromOffset(12,8), theme.typography.body, "text")
			local display = label(card, "", UDim2.fromOffset(60,18), UDim2.new(1,-72,0,8), theme.typography.body, "accent", true)
			display.TextXAlignment = Enum.TextXAlignment.Right
			if desc then label(card, desc, UDim2.new(1,-24,0,15), UDim2.fromOffset(12,28), theme.typography.desc, "faint") end
			local trackY = desc and 50 or 34
			local tr = make("Frame", {Size=UDim2.new(1,-24,0,6), Position=UDim2.fromOffset(12,trackY), BorderSizePixel=0}, card)
			corner(tr,3); tint(tr,"BackgroundColor3","line","card")
			local fill = make("Frame", {Size=UDim2.fromScale(0,1), BorderSizePixel=0}, tr)
			corner(fill,3); tint(fill,"BackgroundColor3","accent")
			local hit = make("TextButton", {Size=UDim2.new(1,-12,0,28), Position=UDim2.fromOffset(6,trackY-11), BackgroundTransparency=1, Text="", AutoButtonColor=false}, card)
			local handle = {label=text, kind="slider", min=min, max=max, value=math.clamp(tonumber(value) or min, min, max), callback=callback, root=card, page=clampPage}
			handle.apply = function(v)
				display.Text = tostring(math.floor(v*100+0.5)/100)
				fill.Size = UDim2.fromScale((v-min)/(max-min), 1)
			end
			register(handle); track(handle)
			local function update(x)
				local p = math.clamp((x - tr.AbsolutePosition.X)/math.max(1, tr.AbsoluteSize.X), 0, 1)
				handle.set(min + (max-min)*p)
			end
			connect(hit.InputBegan, function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					update(input.Position.X); drag(input, function(i) update(i.Position.X) end)
				end
			end)
			return handle
		end
		function E.button(text, callback, bopts)
			bopts = type(bopts) == "table" and bopts or {}
			local b = make("TextButton", {Size=UDim2.new(1,0,0,38), Text=tostring(text), TextSize=theme.typography.body,
				Font=theme.font, BorderSizePixel=0, AutoButtonColor=true, LayoutOrder=ord()}, parentObj)
			corner(b, theme.buttonRadius+2, "btn", 2); tint(b,"BackgroundColor3","card","card")
			self.labels[#self.labels+1] = {item=b, color="text", bold=false, size=theme.typography.body}
			if bopts.icon then
				local bic = icon(bopts.icon, 16, "text", b, true)
				if bic then bic.AnchorPoint = Vector2.new(0,0.5); bic.Position = UDim2.new(0,12,0.5,0) end
			end
			connect(b.Activated, function() run(callback) end)
			return b
		end
		function E.dropdown(text, choices, value, callback, desc)
			if type(choices) ~= "table" or #choices == 0 then error("Dropdown needs a non-empty array", 2) end
			local card = row(desc and 58 or 54)
			local handle = {label=text, kind="dropdown", choices=choices, value=value or choices[1], callback=callback, root=card, page=clampPage}
			if not table.find(handle.choices, handle.value) then handle.value = handle.choices[1] end
			local pick
			if desc then
				head(card, text, desc, 180)
				pick = make("TextButton", {Size=UDim2.fromOffset(154,32), Position=UDim2.new(1,-166,0,13), BorderSizePixel=0,
					Text=tostring(handle.value), TextSize=theme.typography.body, Font=theme.font, TextColor3=theme.color3.text,
					TextTruncate=Enum.TextTruncate.AtEnd, AutoButtonColor=true}, card)
			else
				label(card, text, UDim2.new(1,-60,0,18), UDim2.fromOffset(12,6), theme.typography.body, "text")
				pick = make("TextButton", {Size=UDim2.new(1,-24,0,26), Position=UDim2.fromOffset(12,26), BorderSizePixel=0,
					Text=tostring(handle.value), TextSize=theme.typography.body, Font=theme.font, TextColor3=theme.color3.text,
					TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, AutoButtonColor=true}, card)
				make("UIPadding", {PaddingLeft=UDim.new(0,8)}, pick)
			end
			corner(pick, theme.buttonRadius, "btn"); tint(pick,"BackgroundColor3","side","sidebar")
			self.labels[#self.labels+1] = {item=pick, color="text", bold=false, size=theme.typography.body}
			local function openPopup()
				if self.popupOwner == pick then closePopup(); return end
				local list = handle.choices
				local rowH = compact and 32 or 28
				local width = math.max(154, pick.AbsoluteSize.X / self.scale.Scale)
				local height = math.min(rowH*#list + 10, 196)
				local px, py = popupAnchor(pick, width, height, pick)
				local popup = make("ScrollingFrame", {Name="Popup", Position=UDim2.fromOffset(px,py), Size=UDim2.fromOffset(width,height),
					BackgroundColor3=theme.color3.card, BackgroundTransparency=0.02, BorderSizePixel=0, ScrollBarThickness=4,
					ScrollBarImageColor3=theme.color3.accent, ZIndex=19, AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new()}, self.win)
				self.popup = popup
				corner(popup, theme.buttonRadius, "btn")
				make("UIStroke", {Color=theme.color3.line, Thickness=1, Transparency=0.2}, popup)
				make("UIPadding", {PaddingTop=UDim.new(0,5), PaddingBottom=UDim.new(0,5), PaddingLeft=UDim.new(0,4), PaddingRight=UDim.new(0,4)}, popup)
				make("UIListLayout", {Padding=UDim.new(0,2), SortOrder=Enum.SortOrder.LayoutOrder}, popup)
				for index, choice in ipairs(list) do
					local option = make("TextButton", {Size=UDim2.new(1,-4,0,rowH), LayoutOrder=index, Text=tostring(choice),
						TextSize=theme.typography.body, Font=theme.font,
						TextColor3=choice==handle.value and theme.color3.accent or theme.color3.text,
						BackgroundTransparency=1, BorderSizePixel=0, AutoButtonColor=true,
						TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd}, popup)
					make("UIPadding", {PaddingLeft=UDim.new(0,10)}, option)
					corner(option, math.max(0, theme.buttonRadius-2), "btn", -2)
					self.labels[#self.labels+1] = {item=option, color=choice==handle.value and "accent" or "text", bold=false, size=theme.typography.body}
					connect(option.Activated, function() handle.set(choice); closePopup() end)
				end
			end
			handle.apply = function(v) pick.Text = tostring(v) end
			handle.setChoices = function(nc)
				if type(nc) ~= "table" or #nc == 0 then return false end
				handle.choices = nc
				if not table.find(nc, handle.value) then handle.set(nc[1]) end
				return true
			end
			register(handle); track(handle)
			connect(pick.Activated, openPopup)
			return handle
		end
		function E.input(text, placeholder, callback, desc)
			local card = row(desc and 70 or 52)
			label(card, text, UDim2.new(1,-60,0,18), UDim2.fromOffset(12,6), theme.typography.body, "text")
			if desc then label(card, desc, UDim2.new(1,-24,0,15), UDim2.fromOffset(12,26), theme.typography.desc, "faint") end
			local field = make("TextBox", {Size=UDim2.new(1,-24,0,28), Position=UDim2.fromOffset(12, desc and 44 or 26),
				PlaceholderText=placeholder or "", Text="", TextSize=theme.typography.body, Font=theme.font,
				TextColor3=theme.color3.text, PlaceholderColor3=theme.color3.faint, ClearTextOnFocus=false,
				BorderSizePixel=0, TextXAlignment=Enum.TextXAlignment.Left}, card)
			corner(field, theme.buttonRadius, "btn"); tint(field,"BackgroundColor3","side","sidebar")
			make("UIPadding", {PaddingLeft=UDim.new(0,8)}, field)
			self.labels[#self.labels+1] = {item=field, color="text", bold=false, size=theme.typography.body}
			local handle = {label=text, kind="input", value="", callback=callback, root=card, page=clampPage}
			handle.apply = function(v) field.Text = tostring(v) end
			register(handle); track(handle)
			connect(field.FocusLost, function() handle.set(field.Text) end)
			return handle
		end
		function E.keybind(text, value, callback, desc)
			local card = row(desc and 56 or 44); head(card, text, desc, 116)
			local capture = false
			local box = make("TextButton", {Size=UDim2.fromOffset(98,28), Position=UDim2.new(1,-110,0,desc and 14 or 8),
				BorderSizePixel=0, Text="...", TextSize=10, Font=theme.font, TextColor3=theme.color3.muted, AutoButtonColor=true}, card)
			corner(box, theme.buttonRadius, "btn"); tint(box,"BackgroundColor3","side","sidebar")
			self.labels[#self.labels+1] = {item=box, color="muted", bold=false, size=10}
			local handle = {label=text, kind="keybind", value=type(value)=="string" and value or "None", callback=callback, root=card, page=clampPage}
			handle.apply = function(v) if not capture then box.Text = tostring(v) end end
			register(handle); track(handle)
			connect(box.Activated, function() capture = true; box.Text = "press a key…" end)
			connect(UIS.InputBegan, function(input, processed)
				if not capture then return end
				if input.KeyCode == Enum.KeyCode.Escape then capture = false; box.Text = tostring(handle.value); return end
				if processed then return end
				if input.UserInputType == Enum.UserInputType.Keyboard then
					local n = input.KeyCode.Name
					if n ~= "Unknown" then capture = false; handle.set(n) end
				elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
					capture = false; handle.set("MouseButton1")
				end
			end)
			return handle
		end
		function E.divider()
			local line = make("Frame", {Size=UDim2.new(1,0,0,1), BorderSizePixel=0, LayoutOrder=ord()}, parentObj)
			tint(line, "BackgroundColor3", "line")
			return line
		end
		function E.progress(text, value)
			local card = row(44)
			label(card, text, UDim2.new(1,-56,0,18), UDim2.fromOffset(12,4), theme.typography.body, "text")
			local pct = label(card, "0%", UDim2.fromOffset(44,18), UDim2.new(1,-56,0,4), theme.typography.body, "accent", true)
			pct.TextXAlignment = Enum.TextXAlignment.Right
			local tr = make("Frame", {Size=UDim2.new(1,-24,0,6), Position=UDim2.fromOffset(12,28), BorderSizePixel=0}, card)
			corner(tr,3); tint(tr,"BackgroundColor3","line")
			local fill = make("Frame", {Size=UDim2.fromScale(0,1), BorderSizePixel=0}, tr)
			corner(fill,3); tint(fill,"BackgroundColor3","accent")
			local handle = {label=text, kind="progress", min=0, max=1, value=math.clamp(tonumber(value) or 0,0,1), root=card, page=clampPage}
			handle.apply = function(v) fill.Size = UDim2.fromScale(v,1); pct.Text = tostring(math.floor(v*100+0.5)).."%" end
			register(handle); track(handle)
			return handle
		end
		function E.stat(text, value)
			local card = row(38)
			label(card, text, UDim2.new(1,-96,0,18), UDim2.fromOffset(12,10), theme.typography.body, "muted")
			local val = label(card, "", UDim2.fromOffset(88,20), UDim2.new(1,-100,0,9), 15, "accent", true)
			val.TextXAlignment = Enum.TextXAlignment.Right
			local handle = {label=text, kind="stat", value=tonumber(value) or 0, root=card, page=clampPage}
			local function roll(from, to, t0)
				if not self.motion then val.Text = tostring(math.floor(to*100+0.5)/100); return end
				local a = math.clamp((os.clock()-t0)/0.25, 0, 1)
				val.Text = tostring(math.floor((from+(to-from)*a)*100+0.5)/100)
				if a < 1 and val.Parent then task.defer(roll, from, to, t0) end
			end
			handle.apply = function(v) roll(tonumber(val.Text) or v, v, os.clock()) end
			register(handle); track(handle)
			return handle
		end
		function E.colorpicker(text, value, callback, desc)
			local def = type(value)=="table" and value or {r=255,g=122,b=26,a=1}
			local card = row(desc and 56 or 44); head(card, text, desc, 72)
			local sw = make("TextButton", {Size=UDim2.fromOffset(40,26), Position=UDim2.new(1,-52,0,desc and 15 or 9), BorderSizePixel=0, Text="", AutoButtonColor=true}, card)
			corner(sw, theme.buttonRadius, "btn")
			make("UIStroke", {Color=theme.color3.line, Thickness=1, Transparency=0.25}, sw)
			local handle = {label=text, kind="colorpicker", value=def, callback=callback, root=card, page=clampPage}
			local function paint(v) sw.BackgroundColor3 = Color3.fromRGB(v.r,v.g,v.b); sw.BackgroundTransparency = 1-(v.a or 1) end
			handle.apply = function(v)
				paint(v)
				if handle._refresh and self.popupOwner == sw and self.popup and self.popup.Parent then handle._refresh(v) end
			end
			register(handle); track(handle)
			local function open()
				if self.popupOwner == sw then closePopup(); return end
				local px, py = popupAnchor(sw, 244, 196, sw)
				local popup = make("Frame", {Name="Popup", Position=UDim2.fromOffset(px,py), Size=UDim2.fromOffset(244,196),
					BackgroundColor3=theme.color3.card, BackgroundTransparency=0.02, BorderSizePixel=0, ZIndex=19}, self.win)
				self.popup = popup
				corner(popup, theme.buttonRadius, "btn")
				make("UIStroke", {Color=theme.color3.line, Thickness=1, Transparency=0.2}, popup)
				make("UIPadding", {PaddingTop=UDim.new(0,10), PaddingLeft=UDim.new(0,12), PaddingRight=UDim.new(0,12)}, popup)
				make("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, popup)
				local channels = {}; local hexBox
				local function current() return {r=handle.value.r, g=handle.value.g, b=handle.value.b, a=handle.value.a} end
				local function chan(key, order)
					local rf = make("Frame", {Size=UDim2.new(1,0,0,30), BackgroundTransparency=1, LayoutOrder=order}, popup)
					label(rf, key:upper(), UDim2.fromOffset(16,18), UDim2.fromOffset(0,6), 10, "muted", true)
					local tr = make("Frame", {Position=UDim2.fromOffset(22,12), Size=UDim2.new(1,-80,0,6), BorderSizePixel=0}, rf)
					corner(tr,3); tint(tr,"BackgroundColor3","line")
					local fl = make("Frame", {Size=UDim2.fromScale((handle.value[key] or 0)/255,1), BorderSizePixel=0}, tr)
					corner(fl,3); tint(fl,"BackgroundColor3","accent")
					local hit = make("TextButton", {Position=UDim2.fromOffset(18,0), Size=UDim2.new(1,-76,0,30), BackgroundTransparency=1, Text="", AutoButtonColor=false}, rf)
					local box = make("TextBox", {Size=UDim2.fromOffset(48,24), Position=UDim2.new(1,-48,0,3), Text=tostring(handle.value[key] or 0),
						TextSize=10, Font=theme.font, TextColor3=theme.color3.text, BackgroundColor3=theme.color3.side,
						BackgroundTransparency=math.min(style.sidebar,0.2), BorderSizePixel=0, ClearTextOnFocus=false, TextXAlignment=Enum.TextXAlignment.Center}, rf)
					corner(box, theme.buttonRadius, "btn")
					self.labels[#self.labels+1] = {item=box, color="text", bold=false, size=10}
					channels[key] = function(v)
						fl.Size = UDim2.fromScale((v[key] or 0)/255, 1)
						if not box:IsFocused() then box.Text = tostring(v[key] or 0) end
					end
					local function fromSlider(x)
						local q = math.clamp((x - tr.AbsolutePosition.X)/math.max(1, tr.AbsoluteSize.X), 0, 1)
						local v = current(); v[key] = math.floor(q*255+0.5); handle.set(v)
					end
					connect(hit.InputBegan, function(i)
						if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
							fromSlider(i.Position.X); drag(i, function(m) fromSlider(m.Position.X) end)
						end
					end)
					connect(box.FocusLost, function()
						local n = tonumber(box.Text); local v = current()
						v[key] = n and math.clamp(math.floor(n+0.5),0,255) or v[key]
						box.Text = tostring(v[key]); handle.set(v)
					end)
				end
				chan("r",1); chan("g",2); chan("b",3)
				local hexRow = make("Frame", {Size=UDim2.new(1,0,0,26), BackgroundTransparency=1, LayoutOrder=4}, popup)
				label(hexRow, "HEX", UDim2.fromOffset(32,18), UDim2.fromOffset(0,4), 10, "muted", true)
				hexBox = make("TextBox", {Size=UDim2.new(1,-40,0,24), Position=UDim2.fromOffset(38,1),
					Text="#"..hexOf(Color3.fromRGB(handle.value.r, handle.value.g, handle.value.b)), TextSize=10, Font=theme.font,
					TextColor3=theme.color3.text, BackgroundColor3=theme.color3.side, BackgroundTransparency=math.min(style.sidebar,0.2),
					BorderSizePixel=0, ClearTextOnFocus=false, TextXAlignment=Enum.TextXAlignment.Center}, hexRow)
				corner(hexBox, theme.buttonRadius, "btn")
				self.labels[#self.labels+1] = {item=hexBox, color="text", bold=false, size=10}
				handle._refresh = function(v)
					for _, fn in pairs(channels) do fn(v) end
					if hexBox and not hexBox:IsFocused() then hexBox.Text = "#"..hexOf(Color3.fromRGB(v.r,v.g,v.b)) end
				end
				connect(hexBox.FocusLost, function()
					local c = toColor(hexBox.Text)
					if c then
						local v = current()
						v.r, v.g, v.b = math.floor(c.R*255+0.5), math.floor(c.G*255+0.5), math.floor(c.B*255+0.5)
						handle.set(v)
					end
					hexBox.Text = "#"..hexOf(Color3.fromRGB(handle.value.r, handle.value.g, handle.value.b))
				end)
				local done = make("TextButton", {Size=UDim2.new(1,0,0,32), LayoutOrder=5, Text="Done", TextSize=theme.typography.body,
					Font=theme.boldFont, TextColor3=theme.color3.bg, BackgroundColor3=theme.color3.accent, BorderSizePixel=0, AutoButtonColor=true}, popup)
				corner(done, theme.buttonRadius, "btn")
				connect(done.Activated, closePopup)
			end
			connect(sw.Activated, open)
			return handle
		end
		function E.console(title)
			local box = make("Frame", {Size=UDim2.new(1,0,0,150), BorderSizePixel=0, LayoutOrder=ord()}, parentObj)
			corner(box, theme.buttonRadius+2, "btn", 2); tint(box,"BackgroundColor3","bg")
			if title then label(box, title, UDim2.new(1,-20,0,16), UDim2.fromOffset(10,6), 10, "muted") end
			local out = make("ScrollingFrame", {Position=UDim2.fromOffset(0, title and 26 or 8), Size=UDim2.new(1,-16,1, title and -34 or -16),
				BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=4, AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new()}, box)
			make("UIListLayout", {Padding=UDim.new(0,2), SortOrder=Enum.SortOrder.LayoutOrder}, out)
			local api = {box=box}
			function api:log(msg)
				if not out.Parent then return end
				label(out, tostring(msg), UDim2.new(1,0,0,15), UDim2.new(), 10, "muted")
				out.CanvasPosition = Vector2.new(0, out.AbsoluteCanvasSize.Y)
			end
			function api:clear() for _, c in ipairs(out:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end end
			return api
		end
		return E
	end

	-- tabs
	function self:tab(name, opts)
		assert(type(name)=="string" and name ~= "", "Tab name must be a non-empty string")
		assert(not self.tabMap[name], "Duplicate tab: "..name)
		opts = type(opts) == "table" and opts or {}
		local page = make("ScrollingFrame", {Name=name, Size=UDim2.fromScale(1,1), Visible=false, BackgroundTransparency=1,
			BorderSizePixel=0, ScrollBarThickness=5, ScrollBarImageColor3=theme.color3.accent, ScrollBarImageTransparency=0.25,
			AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new()}, self.content)
		local pad = make("UIPadding", {PaddingTop=UDim.new(0,theme.padding), PaddingBottom=UDim.new(0,theme.padding+14),
			PaddingLeft=UDim.new(0,theme.padding), PaddingRight=UDim.new(0,theme.padding)}, page)
		local lay = make("UIListLayout", {Padding=UDim.new(0,theme.spacing), SortOrder=Enum.SortOrder.LayoutOrder}, page)
		local hasIcon = opts.icon ~= nil
		local navBtn = make("TextButton", {Name=name, Size=UDim2.new(1,0,0,theme.navHeight), BackgroundColor3=theme.color3.side,
			BackgroundTransparency=style.sidebar, BorderSizePixel=0, Text=name, TextSize=theme.typography.body, Font=theme.font,
			TextColor3=theme.color3.muted, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd,
			AutoButtonColor=true, LayoutOrder=#self.tabs+1}, self.nav)
		make("UIPadding", {PaddingLeft=UDim.new(0, hasIcon and 36 or 10)}, navBtn)
		corner(navBtn, theme.buttonRadius, "btn")
		local iconNav = nil
		if hasIcon then
			iconNav = icon(opts.icon, 18, "muted", navBtn, false)
			if iconNav then iconNav.AnchorPoint = Vector2.new(0,0.5); iconNav.Position = UDim2.new(0,10,0.5,0) end
		end
		local tabBtn = make("TextButton", {Name=name, Size=UDim2.fromOffset(0,32), AutomaticSize=Enum.AutomaticSize.X,
			BackgroundColor3=theme.color3.side, BackgroundTransparency=style.sidebar, BorderSizePixel=0, Text=name,
			TextSize=theme.typography.body, Font=theme.font, TextColor3=theme.color3.muted, AutoButtonColor=true, LayoutOrder=#self.tabs+1}, self.tabBar)
		make("UIPadding", {PaddingLeft=UDim.new(0, hasIcon and 34 or 14), PaddingRight=UDim.new(0,14)}, tabBtn)
		corner(tabBtn, theme.buttonRadius, "btn")
		local iconBar = nil
		if hasIcon and iconNav then
			iconBar = icon(opts.icon, 16, "muted", tabBtn, false)
			if iconBar then iconBar.AnchorPoint = Vector2.new(0,0.5); iconBar.Position = UDim2.new(0,12,0.5,0) end
		end

		local counter = {n = 0}
		local E = makeElements(page, page, counter)
		local tab = {name=name, page=page, nav=navBtn, tabBtn=tabBtn, pad=pad, layout=lay, iconNav=iconNav, iconBar=iconBar}
		for _, k in ipairs(ELEMENT_NAMES) do tab[k] = bindMethod(tab, E[k]) end

		local function makeGroup(title)
			counter.n += 1
			local frame = make("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
				BackgroundTransparency=1, LayoutOrder=counter.n}, page)
			make("UIListLayout", {Padding=UDim.new(0,theme.spacing), SortOrder=Enum.SortOrder.LayoutOrder}, frame)
			local gCounter = {n = 0}
			local GE = makeElements(frame, page, gCounter)
			local grp = {frame = frame}
			for _, k in ipairs(ELEMENT_NAMES) do grp[k] = bindMethod(grp, GE[k]) end
			function grp.clear()
				for _, h in ipairs(GE._handles) do
					if self.handles[h.flag] == h then self.handles[h.flag] = nil end
					if self.handles[h.label] == h then self.handles[h.label] = nil end
					self.flags[h.flag] = nil
				end
				table.clear(GE._handles)
				for _, c in ipairs(frame:GetChildren()) do
					if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
				end
				gCounter.n = 0
			end
			function grp.setVisible(v) frame.Visible = v ~= false end
			if title then grp.section(title) end
			return grp
		end
		tab.group = bindMethod(tab, makeGroup)

		connect(navBtn.Activated, function() self:select(tab) end)
		connect(tabBtn.Activated, function() self:select(tab) end)
		self.tabs[#self.tabs+1] = tab
		self.tabMap[name] = tab
		if #self.tabs == 1 then self:select(tab) end
		return tab
	end

	function self:select(target, keepScroll)
		target = type(target)=="table" and target or self.tabMap[target]
		if not target then return false end
		for _, tab in ipairs(self.tabs) do
			local on = tab == target
			tab.page.Visible = on
			tab.nav.BackgroundColor3 = on and self.theme.color3.card or self.theme.color3.side
			tab.nav.TextColor3 = on and self.theme.color3.accent or self.theme.color3.muted
			tab.tabBtn.BackgroundColor3 = on and self.theme.color3.card or self.theme.color3.side
			tab.tabBtn.TextColor3 = on and self.theme.color3.accent or self.theme.color3.muted
			local ic = on and self.theme.color3.accent or self.theme.color3.muted
			if tab.iconNav then tab.iconNav.ImageColor3 = ic end
			if tab.iconBar then tab.iconBar.ImageColor3 = ic end
		end
		self.selected = target
		if not keepScroll then target.page.CanvasPosition = Vector2.zero end
		return true
	end

	function self:toast(title, message)
		local w = math.min(280, viewportSize().X - 24)
		local box = make("Frame", {Position=UDim2.new(1,-w-12,1,-100), Size=UDim2.fromOffset(w,76),
			BackgroundColor3=theme.color3.card, BackgroundTransparency=0.03, BorderSizePixel=0, ZIndex=30}, self.gui)
		corner(box, theme.buttonRadius+2, "btn", 2)
		make("UIStroke", {Color=theme.color3.line, Thickness=1, Transparency=0.25}, box)
		label(box, tostring(title), UDim2.new(1,-24,0,18), UDim2.fromOffset(12,9), 12, "text", true)
		label(box, tostring(message or ""), UDim2.new(1,-24,0,16), UDim2.fromOffset(12,32), 10, "muted")
		tween(box, TweenInfo.new(0.16), {Position=UDim2.new(1,-w-12,1,-88)})
		task.delay(3.5, function() if box.Parent then box:Destroy() end end)
		return box
	end

	-- apply
	local function prune(list)
		for i = #list, 1, -1 do
			local item = list[i].item
			if not item or not item.Parent then table.remove(list, i) end
		end
	end
	local function compactActive()
		if self.compactMode ~= nil then return self.compactMode == true end
		return touchDevice() or viewportSize().X < 680
	end
	local function setSizePreserveTop(newSize)
		local vp = viewportSize()
		local pos = self.win.Position
		local cx = pos.X.Scale*vp.X + pos.X.Offset
		local cy = pos.Y.Scale*vp.Y + pos.Y.Offset
		local top = cy - self.win.AbsoluteSize.Y/2
		self.win.Size = newSize
		local newH = newSize.Y.Offset * self.scale.Scale
		self.win.Position = UDim2.fromOffset(cx, top + newH/2)
		if keepInside then keepInside() end
	end

	applyVisuals = function()
		theme, style = self.theme, self.style
		compact = compactActive()
		local ts = self.textScale
		local g = gap()
		local scrollMemo = {}
		for _, tab in ipairs(self.tabs) do scrollMemo[tab.name] = tab.page.CanvasPosition end
		local navMemo = self.nav.CanvasPosition
		prune(self.labels); prune(self.tints); prune(self.corners); prune(self.icons)

		local grad = (self.gradientOverride == false) and nil or (self.gradientOverride or theme.gradient)
		if grad and type(grad.colors)=="table" and #grad.colors >= 2 then
			if not self.winGradient then self.winGradient = make("UIGradient", {}, self.gradFrame) end
			self.winGradient.Rotation = tonumber(grad.rotation) or 90
			self.winGradient.Color = colorSequence(grad.colors)
			self.winGradient.Transparency = (type(grad.transparency)=="table" and #grad.transparency>=2)
				and transparencySequence(grad.transparency) or NumberSequence.new(0)
			self.gradFrame.BackgroundTransparency = style.window
			self.gradFrame.Visible = true
			self.win.BackgroundColor3 = theme.color3.bg
			self.win.BackgroundTransparency = 1
		else
			if self.winGradient then self.winGradient:Destroy(); self.winGradient = nil end
			self.gradFrame.Visible = false
			self.win.BackgroundColor3 = theme.color3.bg
			self.win.BackgroundTransparency = style.window
		end

		if not minimized then
			local want = UDim2.fromOffset(theme.windowSize[1], theme.windowSize[2])
			if self.win.Size ~= want then setSizePreserveTop(want); normalSize = want end
		end
		self.stroke.Thickness = theme.strokeWidth or 1
		self.stroke.Color = toColor(theme.strokeColor) or theme.color3.line
		self.stroke.Transparency = style.stroke
		self.bar.Position = UDim2.fromOffset(g,g); self.bar.Size = UDim2.new(1,-2*g,0,theme.titleHeight)
		self.body.Position = UDim2.fromOffset(0, theme.titleHeight + g*2); self.body.Size = UDim2.new(1,0,1,-(theme.titleHeight + g*2))
		self.side.Visible = not compact
		self.tabBar.Visible = compact
		self.tabBar.Position = UDim2.fromOffset(g,0); self.tabBar.Size = UDim2.new(1,-2*g,0,theme.tabBarHeight)
		if compact then
			self.content.Position = UDim2.fromOffset(g, theme.tabBarHeight + g)
			self.content.Size = UDim2.new(1,-2*g,1,-(theme.tabBarHeight + g*2))
		else
			self.side.Position = UDim2.fromOffset(g,0); self.side.Size = UDim2.new(0,theme.sidebarWidth,1,-g)
			self.content.Position = UDim2.fromOffset(theme.sidebarWidth + g*2, 0)
			self.content.Size = UDim2.new(1,-(theme.sidebarWidth + g*3),1,-g)
		end
		for _, item in ipairs({self.bar, self.side}) do
			item.BackgroundColor3 = theme.color3.side; item.BackgroundTransparency = style.sidebar
		end
		for _, c in ipairs(self.corners) do
			local r = c.base
			if c.kind == "win" then r = theme.radius + c.delta
			elseif c.kind == "bar" then r = math.min(theme.radius + c.delta, theme.titleHeight/2)
			elseif c.kind == "side" then r = math.min(theme.radius + c.delta, theme.sidebarWidth/2)
			elseif c.kind == "btn" then r = theme.buttonRadius + c.delta end
			c.item.CornerRadius = UDim.new(0, math.max(0, r))
		end
		self.title.Size = UDim2.new(1,-(compact and 152 or 170),0,22); self.subtitle.Size = self.title.Size
		self.version.TextSize = math.floor(theme.typography.caption * ts + 0.5)
		local strokeT = 1
		if self.textOutline and (style.window or 0) >= 0.3 then strokeT = theme.isDark and 0.72 or 0.86 end
		for _, rec in ipairs(self.labels) do
			rec.item.Font = rec.bold and theme.boldFont or theme.font
			rec.item.TextColor3 = theme.color3[rec.color] or theme.color3.text
			rec.item.TextSize = math.max(8, math.floor((rec.size or 11) * ts + 0.5))
			rec.item.TextStrokeTransparency = strokeT
			rec.item.TextStrokeColor3 = theme.isDark and Color3.new(0,0,0) or Color3.new(1,1,1)
		end
		for _, rec in ipairs(self.icons) do rec.item.ImageColor3 = theme.color3[rec.color] or theme.color3.muted end
		self.title.TextSize = math.floor(theme.typography.title * ts + 0.5)
		self.subtitle.TextSize = math.floor(theme.typography.subtitle * ts + 0.5)
		local barSize = compact and 34 or 30
		local buttons = {self.minimizeButton, self.closeButton}
		if self.settingsButton then buttons[#buttons+1] = self.settingsButton end
		for _, b in ipairs(buttons) do
			b.Size = UDim2.fromOffset(barSize,barSize); b.BackgroundColor3 = theme.color3.card
			b.BackgroundTransparency = math.min(style.card,0.1); b.TextColor3 = theme.color3.text; b.Font = theme.font
		end
		self.gripPill.BackgroundColor3 = theme.color3.faint
		self.pill.BackgroundColor3 = theme.color3.card; self.pill.TextColor3 = theme.color3.accent
		for _, tab in ipairs(self.tabs) do
			tab.nav.Size = UDim2.new(1,0,0, compact and 38 or theme.navHeight); tab.nav.BackgroundTransparency = style.sidebar
			tab.tabBtn.Size = UDim2.fromOffset(0, compact and 34 or 32); tab.tabBtn.BackgroundTransparency = style.sidebar
			tab.page.ScrollBarImageColor3 = theme.color3.accent
			tab.pad.PaddingTop = UDim.new(0,theme.padding); tab.pad.PaddingBottom = UDim.new(0,theme.padding+14)
			tab.pad.PaddingLeft = UDim.new(0,theme.padding); tab.pad.PaddingRight = UDim.new(0,theme.padding)
			tab.layout.Padding = UDim.new(0,theme.spacing)
		end
		for _, t in ipairs(self.tints) do
			t.item[t.prop] = theme.color3[t.color] or theme.color3.text
			if t.styleKey then
				local v = style[t.styleKey]
				if t.styleKey == "card" then v = math.min(v, 0.42) end
				t.item[t.prop=="BackgroundColor3" and "BackgroundTransparency" or "Transparency"] = v
			end
		end
		for _, handle in pairs(self.handles) do if handle.apply then handle.apply(handle.value) end end
		if self.selected then self:select(self.selected, true) end
		local sig = styleSig()
		if sig ~= self._styleSig then self._styleSig = sig; updateBlur(); updateSheen() end
		if self.blur then self.blur.Enabled = self.win.Visible end
		refreshFx()
		if layout then layout() end
		for _, tab in ipairs(self.tabs) do
			local memo = scrollMemo[tab.name]
			if memo then tab.page.CanvasPosition = memo end
			self:_clampPage(tab.page)
		end
		self.nav.CanvasPosition = navMemo
	end

	scheduleApply = function()
		if not self.alive then return end
		theme, style = self.theme, self.style
		refreshFx()
		if self._applyQueued then return end
		self._applyQueued = true
		task.defer(function() self._applyQueued = false; if self.alive then applyVisuals() end end)
	end

	-- setters
	function self:registerTheme(name, def)
		assert(type(name)=="string" and name ~= "", "Theme name required")
		assert(type(def)=="table", "Theme definition required")
		self.themes[name] = normalizeThemeDef(def)
		return self.themes
	end
	function self:themeList() local l = {} for n in pairs(self.themes) do l[#l+1]=n end table.sort(l) return l end
	function self:setTheme(value, keepOverrides)
		self.themeSource = value
		if keepOverrides == false then self.overrides = {} end
		self.theme = resolve(); scheduleApply(); return self.theme
	end
	function self:setStyle(value, keepOverrides)
		self.styleSource = value
		if keepOverrides == false then self.styleOverrides = {} end
		self.style = resolveStyleNow()
		if tonumber(self.style.glassWarp) then self.glassWarp = math.clamp(tonumber(self.style.glassWarp),0,10) end
		scheduleApply(); return self.style
	end
	function self:setGradient(colors, rotation)
		if colors == nil or colors == false then self.gradientOverride = (colors == false) and false or nil
		else self.gradientOverride = {colors = colors, rotation = rotation or 90} end
		scheduleApply(); return self.gradientOverride
	end
	function self:setUiAlpha(percent)
		local p = tonumber(percent); if not p then return false end
		p = math.clamp(p,0,90)/100
		self.styleOverrides.window = p
		self.styleOverrides.sidebar = math.clamp(p*0.7,0,0.9)
		self.styleOverrides.card = math.clamp(p*0.36,0,0.6)
		self.style = resolveStyleNow(); scheduleApply(); return p*100
	end
	function self:clearUiAlpha()
		self.styleOverrides.window = nil; self.styleOverrides.sidebar = nil; self.styleOverrides.card = nil
		self.style = resolveStyleNow(); scheduleApply()
	end
	function self:patchOverrides(patch, replace)
		if replace then self.overrides = {} end
		if type(patch)=="table" then merge(self.overrides, patch) end
		self.theme = resolve(); scheduleApply(); return self.theme
	end
	function self:clearOverrides() self.overrides = {}; self.theme = resolve(); scheduleApply(); return self.theme end
	function self:setAccent(value)
		local c = toColor(value); if not c then return false end
		self.overrides.colors = self.overrides.colors or {}
		self.overrides.colors.accent = hexOf(c)
		self.theme = resolve(); scheduleApply(); return c
	end
	function self:setTextColor(value)
		self.overrides.colors = self.overrides.colors or {}
		if value == nil then self.overrides.colors.text = nil
		else local c = toColor(value); if not c then return false end; self.overrides.colors.text = hexOf(c) end
		self.theme = resolve(); scheduleApply(); return true
	end
	function self:getTextColor() return hexOf(self.theme.color3.text) end
	function self:setTextScale(percent)
		local p = tonumber(percent); if not p then return false end
		self.textScale = math.clamp(p,80,130)/100; scheduleApply(); return self.textScale*100
	end
	function self:setTextOutline(enabled) self.textOutline = enabled == true; scheduleApply(); return self.textOutline end
	function self:setFxEnabled(enabled) self.fxEnabled = enabled == true; syncFx(); return self.fxEnabled end
	function self:setFxIntensity(percent)
		local p = tonumber(percent); if not p then return false end
		self.fxIntensity = math.clamp(p,0,100)/100; syncFx(); return self.fxIntensity*100
	end
	function self:setFxSpeed(percent)
		local p = tonumber(percent); if not p then return false end
		self.fxSpeed = math.clamp(p,25,200)/100; return self.fxSpeed*100
	end
	function self:setFxGroups(tbl)
		if type(tbl) ~= "table" then return false end
		for _, gn in ipairs(FX_GROUP_ORDER) do if tbl[gn] ~= nil then self.fxGroups[gn] = tbl[gn] ~= false end end
		refreshFx(); return self.fxGroups
	end
	function self:setFxGroupEnabled(name, enabled)
		if not FX_GROUP_Z[name] then return false end
		self.fxGroups[name] = enabled ~= false
		refreshFx(); return true
	end
	function self:hasFx()
		local fx = self.theme.fx
		return type(fx)=="table" and type(fx.layers)=="table" and #fx.layers > 0
	end
	function self:fxStats()
		local fx = self.theme.fx
		local perGroup, kinds = {}, {}
		if self._fx then
			for _, it in ipairs(self._fx.items) do
				perGroup[it.group] = (perGroup[it.group] or 0) + 1
				kinds[it.kind] = (kinds[it.kind] or 0) + 1
			end
		end
		return {
			declared = (type(fx)=="table" and type(fx.layers)=="table") and #fx.layers or 0,
			items = self._fx and #self._fx.items or 0,
			layer = self.fxLayer ~= nil, active = fxActive(), enabled = self.fxEnabled,
			groups = copy(self.fxGroups), perGroup = perGroup, kinds = kinds,
			interactive = self._fxPointerConn ~= nil,
			intensity = math.floor(self.fxIntensity*100+0.5), speed = math.floor(self.fxSpeed*100+0.5),
		}
	end
	function self:setFont(fontEnum, boldEnum)
		if typeof(fontEnum) ~= "EnumItem" then return false end
		self.overrides.font = fontEnum; self.overrides.boldFont = boldEnum or fontEnum
		self.theme = resolve(); scheduleApply(); return true
	end
	function self:setRadius(w, c)
		if tonumber(w) then self.overrides.radius = math.clamp(math.floor(w),0,32) end
		if tonumber(c) then self.overrides.buttonRadius = math.clamp(math.floor(c),0,24) end
		self.theme = resolve(); scheduleApply(); return true
	end
	function self:setStroke(width, color)
		if tonumber(width) then self.overrides.strokeWidth = math.clamp(tonumber(width),0,5) end
		if color ~= nil then local c = toColor(color); if c then self.overrides.strokeColor = hexOf(c) end end
		self.theme = resolve(); scheduleApply(); return true
	end
	function self:setMotion(v) self.motion = v == true; return self.motion end
	function self:setOpenAnimation(enabled) self.openAnim = enabled == true; return self.openAnim end
	function self:setBlur(v) self.blurEnabled = v == true; scheduleApply(); return self.blurEnabled end
	function self:setScale(value) self.userScale = math.clamp(tonumber(value) or 1,0.3,2); if layout then layout() end; return self.userScale end
	function self:setToggleKey(keyName)
		if type(keyName)=="string" then
			local ok, item = pcall(function() return Enum.KeyCode[keyName] end)
			if ok and typeof(item)=="EnumItem" then self.toggleKey = keyName; return true end
		end
		return false
	end
	function self:setGlassWarp(value) local n = tonumber(value); if not n then return false end; self.glassWarp = math.clamp(n,0,10); return self.glassWarp end
	function self:getGlassWarp() return self.glassWarp or 2 end
	function self:setCompact(mode) self.compactMode = mode; scheduleApply(); return self.compactMode end
	function self:setSettingsHandler(fn) self.onSettings = type(fn)=="function" and fn or nil; return self end
	function self:openSettings()
		if type(self.onSettings)=="function" then run(self.onSettings) else self:toast("Settings","No handler installed") end
		return self
	end
	function self:flush()
		if not self.alive then return self end
		if self._fxDirty then self._fxDirty = false; buildFx(); recolorFx(); syncFx() end
		if self._applyQueued then self._applyQueued = false; applyVisuals() end
		return self
	end
	function self:exportTheme(displayName)
		local t = self.theme
		local palette = {}
		for k,c in pairs(t.color3) do palette[k] = hexOf(c) end
		local out = {name = displayName or t.name or "Custom", radius = t.radius, buttonRadius = t.buttonRadius, strokeWidth = t.strokeWidth}
		local grad = (self.gradientOverride == false) and nil or (self.gradientOverride or t.gradient)
		if grad then out.gradient = copy(grad) end
		local def = type(t.id)=="string" and self.themes[t.id] or nil
		local authored = nil
		if type(def)=="table" then
			if t.isDark then
				local src = def.light
				if type(src)=="table" then authored = src.colors or src end
			else
				local src = def.dark
				if type(src)=="table" then authored = src.colors or src
				elseif type(def.colors)=="table" then authored = def.colors end
			end
		end
		local derived = derivePalette(palette, t.isDark)
		local opposite = {}
		if type(authored)=="table" and next(authored) ~= nil then
			for k,v in pairs(authored) do local c = toColor(v); opposite[k] = c and hexOf(c) or v end
			for k,v in pairs(derived) do if opposite[k] == nil then opposite[k] = v end end
		else opposite = derived end
		opposite = normalizePalette(opposite)
		if t.isDark then out.dark = palette; out.light = opposite else out.light = palette; out.dark = opposite end
		if type(t.fx)=="table" then out.fx = copy(t.fx) end
		return "-- RLibrary theme · exported from Settings\nreturn "..serialize(out, "").."\n"
	end

	local function updatePill() self.pill.Visible = (not self.win.Visible) and (compact or touchDevice()) end

	local animGen = 0
	local animTweens = {}
	local function stopAnimTweens()
		for _, t in ipairs(animTweens) do pcall(function() t:Cancel() end) end
		table.clear(animTweens)
	end
	local function trackTween(t) if t then animTweens[#animTweens+1] = t end; return t end

	function self:show()
		if not self.alive then return self end
		if self.win.Visible and not self._hiding then return self end
		animGen += 1; local gen = animGen
		stopAnimTweens()
		self._hiding = nil
		self.win.Visible = true
		if self.blur then self.blur.Enabled = true end
		updatePill()
		if keepInside then keepInside() end
		if self.motion and self.openAnim then
			self._animating = true
			self.win.GroupTransparency = 1
			self.scale.Scale = (self._baseScale or 1) * 0.92
			trackTween(animTween(self.win, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {GroupTransparency = 0}))
			trackTween(animTween(self.scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = self._baseScale or 1},
				function() if gen == animGen then self._animating = false end end))
		else
			self.win.GroupTransparency = 0
			self._animating = false
		end
		return self
	end

	function self:hide()
		if not self.alive then return self end
		if not self.win.Visible then return self end
		closePopup()
		if self.motion and self.openAnim then
			animGen += 1; local gen = animGen
			stopAnimTweens()
			self._hiding = true; self._animating = true
			trackTween(animTween(self.scale, TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {Scale = (self._baseScale or 1)*0.94}))
			trackTween(animTween(self.win, TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {GroupTransparency = 1}, function()
				if gen ~= animGen then return end
				self._animating = false; self._hiding = nil
				self.win.Visible = false; self.win.GroupTransparency = 0
				if self.blur then self.blur.Enabled = false end
				updatePill()
			end))
		else
			animGen += 1; stopAnimTweens()
			self._hiding = nil; self._animating = false
			self.win.Visible = false; self.win.GroupTransparency = 0
			if self.blur then self.blur.Enabled = false end
			updatePill()
		end
		return self
	end

	function self:destroy()
		if not self.alive then return end
		self.alive = false
		animGen += 1; stopAnimTweens()
		destroyFx(); detachGlass(self.win)
		for _, c in ipairs(self.connections) do pcall(function() c:Disconnect() end) end
		if self.blur then self.blur:Destroy() end
		closePopup(); self.gui:Destroy()
		for i = #M.instances, 1, -1 do if M.instances[i] == self then table.remove(M.instances, i) end end
	end

	-- behaviour
	local heightTween, heightConn, heightNV = nil, nil, nil
	local function windowTop()
		local vp = viewportSize(); local pos = self.win.Position
		return (pos.Y.Scale*vp.Y + pos.Y.Offset) - self.win.AbsoluteSize.Y/2
	end
	local function windowCenterX()
		local vp = viewportSize(); local pos = self.win.Position
		return pos.X.Scale*vp.X + pos.X.Offset
	end
	local function stopHeightTween()
		if heightTween then pcall(function() heightTween:Cancel() end); heightTween = nil end
		if heightConn then pcall(function() heightConn:Disconnect() end); heightConn = nil end
		if heightNV then pcall(function() heightNV:Destroy() end); heightNV = nil end
	end
	local function applyHeight(offsetH)
		local top = windowTop(); local cx = windowCenterX()
		self.win.Size = UDim2.fromOffset(self.theme.windowSize[1], offsetH)
		self.win.Position = UDim2.fromOffset(cx, top + (offsetH * self.scale.Scale)/2)
	end
	local function animateHeight(offsetH, onDone)
		stopHeightTween()
		local fromAbs = self.win.AbsoluteSize.Y
		local toAbs = offsetH * self.scale.Scale
		if not self.motion or not self.openAnim or math.abs(toAbs - fromAbs) < 1 then
			applyHeight(offsetH); self._animating = false
			if onDone then onDone() end
			return
		end
		local top = windowTop(); local cx = windowCenterX()
		self._animating = true
		heightNV = Instance.new("NumberValue"); heightNV.Value = fromAbs
		heightConn = heightNV:GetPropertyChangedSignal("Value"):Connect(function()
			if not heightNV then return end
			local absH = heightNV.Value
			local offH = absH / math.max(0.0001, self.scale.Scale)
			self.win.Size = UDim2.fromOffset(self.theme.windowSize[1], offH)
			self.win.Position = UDim2.fromOffset(cx, top + absH/2)
		end)
		heightTween = Tween:Create(heightNV, TweenInfo.new(0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Value = toAbs})
		local doneConn
		doneConn = heightTween.Completed:Connect(function()
			doneConn:Disconnect(); stopHeightTween(); applyHeight(offsetH)
			self._animating = false
			if onDone then onDone() end
		end)
		heightTween:Play()
	end
	local function setMinimizedAnimated(want)
		want = want == true
		if want == minimized then return self end
		local titleH = self.theme.titleHeight + gap()*2
		if want then
			normalSize = self.win.Size; minimized = true
			animateHeight(titleH, function() self.body.Visible = false; if keepInside then keepInside() end end)
		else
			minimized = false; self.body.Visible = true
			local fullH = (normalSize and normalSize.Y.Offset) or self.theme.windowSize[2]
			animateHeight(fullH, function() if keepInside then keepInside() end end)
		end
		return self
	end
	connect(self.minimizeButton.Activated, function() setMinimizedAnimated(not minimized) end)
	function self:setMinimized(state) return setMinimizedAnimated(state == true) end
	function self:isMinimized() return minimized == true end

	connect(self.closeButton.Activated, function()
		if type(self.onClose)=="function" then run(self.onClose) else self:destroy() end
	end)
	if self.settingsButton then connect(self.settingsButton.Activated, function() self:openSettings() end) end
	connect(self.pill.Activated, function() self:show() end)
	connect(UIS.InputBegan, function(input, processed)
		if processed then return end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == self.toggleKey then
			if self.win.Visible then self:hide() else self:show() end
		end
	end)

	keepInside = function()
		local vp = viewportSize()
		if vp.X <= 0 or vp.Y <= 0 then return end
		local inset = safeInset()
		local size = self.win.AbsoluteSize; local half = size/2
		local pos = self.win.Position
		local cx = pos.X.Scale*vp.X + pos.X.Offset
		local cy = pos.Y.Scale*vp.Y + pos.Y.Offset
		local topLimit = inset.Y + 4; local bottomLimit = vp.Y - 4
		local minCy = topLimit + half.Y; local maxCy = bottomLimit - half.Y
		cy = (maxCy < minCy) and minCy or math.clamp(cy, minCy, maxCy)
		local keepX = math.min(110, size.X)
		local minCx = keepX - half.X; local maxCx = vp.X - keepX + half.X
		if size.X + 8 <= vp.X then minCx = math.max(minCx, half.X+4); maxCx = math.min(maxCx, vp.X-half.X-4) end
		cx = math.clamp(cx, minCx, math.max(minCx, maxCx))
		self.win.Position = UDim2.fromOffset(cx, cy)
	end
	self.center = function()
		local vp = viewportSize(); local inset = safeInset()
		self.win.Position = UDim2.fromOffset(vp.X/2, (vp.Y+inset.Y)/2)
		keepInside()
	end

	local dragInput, dragStart, startPosition
	local function beginDrag(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragInput, dragStart, startPosition = input, input.Position, self.win.Position
		end
	end
	connect(self.bar.InputBegan, beginDrag)
	local lastGripTap = 0
	connect(self.grip.InputBegan, function(input)
		beginDrag(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local now = os.clock()
			if now - lastGripTap < 0.35 then self:center(); lastGripTap = 0 else lastGripTap = now end
		end
	end)
	local pillDrag, pillStart, pillPos = nil, nil, nil
	connect(self.pill.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pillDrag, pillStart, pillPos = input, input.Position, self.pill.Position
		end
	end)
	connect(UIS.InputChanged, function(input)
		local moving = input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
		if dragInput and (input == dragInput or moving) then
			local d = input.Position - dragStart
			self.win.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + d.X, startPosition.Y.Scale, startPosition.Y.Offset + d.Y)
			keepInside()
		end
		if pillDrag and (input == pillDrag or moving) then
			local d = input.Position - pillStart
			self.pill.Position = UDim2.new(pillPos.X.Scale, pillPos.X.Offset + d.X, pillPos.Y.Scale, pillPos.Y.Offset + d.Y)
		end
	end)
	connect(UIS.InputEnded, function(input)
		if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragInput = nil end
		if input == pillDrag then
			pillDrag = nil
			local vp = viewportSize(); local p = self.pill.Position
			self.pill.Position = UDim2.fromOffset(math.clamp(p.X.Scale*vp.X + p.X.Offset, 56, vp.X-8), math.clamp(p.Y.Scale*vp.Y + p.Y.Offset, 62, vp.Y-8))
		end
	end)

	layout = function()
		local vp = viewportSize()
		if not minimized then
			local w, h = self.theme.windowSize[1], self.theme.windowSize[2]
			local inset = safeInset()
			local fit = math.max(0.4, math.min(1, (vp.X-20)/w, (vp.Y-inset.Y-28)/h))
			self._baseScale = math.clamp(fit * self.userScale, 0.3, 2)
			if not self._animating then self.scale.Scale = self._baseScale end
		end
		keepInside(); updatePill()
	end

	applyVisuals(); layout()

	if self.motion and self.openAnim and config.intro ~= false then
		self.win.GroupTransparency = 1
		self.scale.Scale = (self._baseScale or 1) * 0.92
		self._animating = true
		local gen = animGen
		trackTween(animTween(self.win, TweenInfo.new(0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {GroupTransparency = 0}))
		trackTween(animTween(self.scale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = self._baseScale or 1},
			function() if gen == animGen then self._animating = false end end))
	end

	local camera = workspace.CurrentCamera
	if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), function() scheduleApply(); layout() end) end
	connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		scheduleApply(); layout()
		camera = workspace.CurrentCamera
		if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), function() scheduleApply(); layout() end) end
	end)

	M.instances[#M.instances+1] = self
	return self
end

return M
