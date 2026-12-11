-- RLibrary · settings/Settings.luau · v1.6.0
-- Theme-declared controls: per-theme params persisted, applied to fx layers or library setters.
-- gradient now passes through. Generic rows can be superseded by theme controls.

local HS = game:GetService("HttpService")
local M = {version = "1.6.0", name = "RLibrary.Settings"}

local DEFAULTS = {
	scheme = "dark", theme = "mint", style = "default", font = "Gotham",
	motion = true, blur = true, glassWarp = 2, uiAlpha = nil, textColor = nil,
	textScale = 100, textOutline = true,
	fxEnabled = true, fxIntensity = 70, fxSpeed = 100,
	fxBack = true, fxMid = true, fxFront = true, fxRim = true,
	radius = 12, btnRadius = 6, strokeW = 1, scale = 100,
	compact = "auto", toggleKey = "RightShift", persist = true, perfMode = false,
	_params = {},
}

local SPEC = {
	scheme = {kind="enum", options={"dark","light"}},
	theme = {kind="id"}, style = {kind="id"}, font = {kind="font"},
	accent = {kind="color?"}, strokeC = {kind="color?"}, textColor = {kind="color?"},
	uiAlpha = {kind="number?", min=0, max=90, round=true},
	textScale = {kind="number", min=80, max=130, round=true},
	textOutline = {kind="bool"}, motion = {kind="bool"}, blur = {kind="bool"},
	fxEnabled = {kind="bool"},
	fxIntensity = {kind="number", min=0, max=100, round=true},
	fxSpeed = {kind="number", min=25, max=200, round=true},
	fxBack = {kind="bool"}, fxMid = {kind="bool"}, fxFront = {kind="bool"}, fxRim = {kind="bool"},
	persist = {kind="bool"}, perfMode = {kind="bool"},
	glassWarp = {kind="number", min=0, max=10},
	radius = {kind="number", min=0, max=32, round=true},
	btnRadius = {kind="number", min=0, max=24, round=true},
	strokeW = {kind="number", min=0, max=5},
	scale = {kind="number", min=70, max=130, round=true},
	compact = {kind="enum", options={"auto","on","off"}},
	toggleKey = {kind="keycode"},
	_params = {kind="params"},
}

local FALLBACK_COLORS = {bg="07100C", side="0C1A14", card="12241C", line="1E3A2C", text="FFFFFF",
	muted="B8D8C6", faint="8FB8A2", accent="00E58A", accent2="00B3FF", good="00E58A", warn="FFC53D", bad="FF3B4E", info="3DA5FF"}

local LIGHT_MAP = {bg={v=0.98,sf=0.06}, side={v=0.945,sf=0.09}, card={v=1.0,sf=0.02}, line={v=0.865,sf=0.16},
	text={v=0.10,sf=0.80}, muted={v=0.32,sf=0.55}, faint={v=0.46,sf=0.42}, accent={v=0.80,sf=1.0}, accent2={v=0.78,sf=0.95},
	good={v=0.72,sf=1.0}, warn={v=0.76,sf=1.0}, bad={v=0.74,sf=1.0}, info={v=0.76,sf=1.0}}

local FONT_DEFS = {
	{name="Gotham", regular="Gotham", bold="GothamBold"},
	{name="GothamMedium", regular="GothamMedium", bold="GothamBold"},
	{name="SourceSans", regular="SourceSans", bold="SourceSansBold"},
	{name="Ubuntu", regular="Ubuntu", bold="UbuntuMedium"},
	{name="Montserrat", regular="Montserrat", bold="MontserratBold"},
	{name="BuilderSans", regular="BuilderSans", bold="BuilderSansBold"},
	{name="Code", regular="Code", bold="Code"},
}

local STYLE_ALPHA = {default = 0, transparent = 45, liquidglass = 70}
local LAYOUT_KEYS = {"radius","buttonRadius","strokeWidth","spacing","padding","sidebarWidth",
	"titleHeight","navHeight","tabBarHeight","windowSize","typography","fx","gradient","controls"}

local function copy(v) if type(v)~="table" then return v end local o={} for k,x in pairs(v) do o[k]=copy(x) end return o end
local function merge(t,s)
	if type(s)~="table" then return t end
	for k,v in pairs(s) do
		if type(v)=="table" and type(t[k])=="table" and k~="windowSize" and k~="fx" and k~="gradient" and k~="controls" then merge(t[k],v)
		else t[k]=copy(v) end
	end
	return t
end
local function toColor(v)
	if typeof(v)=="Color3" then return v end
	if type(v)=="table" and v.r then
		return Color3.fromRGB(math.clamp(tonumber(v.r) or 0,0,255), math.clamp(tonumber(v.g) or 0,0,255), math.clamp(tonumber(v.b) or 0,0,255))
	end
	if v==nil then return nil end
	local ok,c = pcall(Color3.fromHex, (tostring(v):gsub("%s",""):gsub("^#","")))
	return ok and c or nil
end
local function hexOf(c) return string.format("%02X%02X%02X", math.floor(c.R*255+0.5), math.floor(c.G*255+0.5), math.floor(c.B*255+0.5)) end
local function enumFont(n) local ok,r = pcall(function() return Enum.Font[n] end); return (ok and typeof(r)=="EnumItem") and r or nil end
local function deriveLight(colors)
	local out = {}
	for k,v in pairs(colors) do
		local c = toColor(v)
		if c then
			local h,s,val = c:ToHSV(); local m = LIGHT_MAP[k]
			out[k] = m and hexOf(Color3.fromHSV(h, math.clamp(s*m.sf,0,1), m.v)) or hexOf(Color3.fromHSV(h,s,math.clamp(1-val,0,1)))
		else out[k]=v end
	end
	return out
end
local function normalizeThemeDef(def)
	if type(def)~="table" then return nil end
	local out = {name = def.name}
	local dark = def.colors or def.dark
	out.colors = type(dark)=="table" and copy(dark) or {}
	if type(def.light)=="table" then out.light = {colors = copy(def.light.colors or def.light)} end
	for _, k in ipairs(LAYOUT_KEYS) do if def[k] ~= nil then out[k] = copy(def[k]) end end
	return out
end
local function ensureFolder(path)
	if type(makefolder)~="function" or type(isfolder)~="function" then return end
	local dir = path:match("^(.*)/[^/]+$"); if not dir or dir=="" then return end
	local acc = ""
	for seg in dir:gmatch("[^/]+") do acc = (acc=="") and seg or (acc.."/"..seg); if not isfolder(acc) then pcall(makefolder, acc) end end
end
local function readState(file)
	local ok, raw = pcall(function()
		if type(readfile)~="function" then return nil end
		if type(isfile)=="function" and not isfile(file) then return nil end
		return readfile(file)
	end)
	if not ok or type(raw)~="string" then return nil end
	local ok2, data = pcall(function() return HS:JSONDecode(raw) end)
	return (ok2 and type(data)=="table") and data or nil
end
local function sortedKeys(t) local l={} for k in pairs(t) do l[#l+1]=k end table.sort(l) return l end

local function controlDefault(c)
	if c.kind == "toggle" then return c.default == true end
	return tonumber(c.default) or tonumber(c.min) or 0
end

local function applyControls(fx, controls, values)
	if type(fx) ~= "table" or type(fx.layers) ~= "table" then return fx end
	for _, c in ipairs(controls) do
		local t = c.target
		local v = values[c.key]
		if type(t) == "table" and v ~= nil then
			if t.op == "param" then
				for _, layer in ipairs(fx.layers) do
					if layer.kind == t.kind then
						local val = v
						if c.kind == "toggle" then val = (v == true) and t.on or t.off
						elseif t.scale then val = v * t.scale end
						layer[t.param] = val
					end
				end
			elseif t.op == "count" then
				local matching, sum = {}, 0
				for _, layer in ipairs(fx.layers) do
					if layer.kind == t.kind then
						matching[#matching+1] = layer
						sum += (tonumber(layer.count) or 0)
					end
				end
				if sum > 0 and #matching > 0 then
					local total, assigned = math.max(0, math.floor(v)), 0
					for i, layer in ipairs(matching) do
						local n
						if i == #matching then n = math.max(0, total - assigned)
						else
							n = math.floor(total * (tonumber(layer.count) or 0)/sum + 0.5)
							assigned += n
						end
						layer.count = n
					end
				end
			end
		end
	end
	return fx
end

M.DEFAULTS = DEFAULTS

function M.new(config)
	config = config or {}
	local self = {
		library = config.library,
		file = config.file or "RLibrary/settings.json",
		persistEnabled = config.persist ~= false,
		defaults = merge(copy(DEFAULTS), type(config.defaults)=="table" and config.defaults or {}),
		themes = {}, styles = {}, fonts = {}, fontNames = {},
		subscribers = {}, _destroyed = false,
	}

	local themeSource = config.themes
	if type(themeSource)~="table" then
		themeSource = (self.library and self.library.THEMES) or {mint = {colors = copy(FALLBACK_COLORS)}}
	end
	for id, def in pairs(themeSource) do local n = normalizeThemeDef(def); if n then self.themes[id] = n end end
	if not next(self.themes) then self.themes.mint = {colors = copy(FALLBACK_COLORS)} end

	local styleSource = config.styles
	if type(styleSource)~="table" then
		styleSource = (self.library and self.library.STYLES) or {default = {window=0,sidebar=0,card=0,stroke=0.3,blur=0}}
	end
	for id, def in pairs(styleSource) do if type(def)=="table" then self.styles[id] = copy(def) end end
	if not next(self.styles) then self.styles.default = {window=0,sidebar=0,card=0,stroke=0.3,blur=0} end

	for _, def in ipairs(FONT_DEFS) do
		local r = enumFont(def.regular)
		if r then self.fonts[def.name] = {regular=r, bold=enumFont(def.bold) or r}; self.fontNames[#self.fontNames+1] = def.name end
	end
	table.sort(self.fontNames)
	if not self.fonts[self.defaults.font] then self.defaults.font = self.fonts.Gotham and "Gotham" or self.fontNames[1] end

	self.state = copy(self.defaults)
	if self.persistEnabled then
		local saved = readState(self.file)
		if saved then
			if saved.glassLevel ~= nil and saved.glassWarp == nil then saved.glassWarp = saved.glassLevel end
			if type(saved.scale)=="number" and saved.scale <= 2 then saved.scale = saved.scale * 100 end
			for k,v in pairs(saved) do if SPEC[k] then self.state[k] = v end end
		end
	end
	if type(config.state)=="table" then for k,v in pairs(config.state) do if SPEC[k] then self.state[k]=v end end end

	self.baseColors = copy((self.library and self.library.BASE and self.library.BASE.colors) or FALLBACK_COLORS)

	local function normalize(key, value)
		local spec = SPEC[key]
		if not spec then return false, "unknown_key" end
		if spec.kind == "bool" then return true, value == true
		elseif spec.kind == "number" then
			local n = tonumber(value); if not n then return false, "not_number" end
			n = math.clamp(n, spec.min, spec.max); if spec.round then n = math.floor(n+0.5) end
			return true, n
		elseif spec.kind == "number?" then
			if value == nil then return true, nil end
			local n = tonumber(value); if not n then return false, "not_number" end
			n = math.clamp(n, spec.min, spec.max); if spec.round then n = math.floor(n+0.5) end
			return true, n
		elseif spec.kind == "enum" then
			if table.find(spec.options, value) then return true, value end
			return false, "not_allowed"
		elseif spec.kind == "id" then
			local pool = key == "theme" and self.themes or self.styles
			if type(value)=="string" and pool[value] then return true, value end
			return false, "unknown_id"
		elseif spec.kind == "font" then
			if type(value)=="string" and self.fonts[value] then return true, value end
			if typeof(value)=="EnumItem" then
				for n,p in pairs(self.fonts) do if p.regular == value then return true, n end end
			end
			return false, "unknown_font"
		elseif spec.kind == "color?" then
			if value == nil or value == "" then return true, nil end
			local c = toColor(value); if c then return true, hexOf(c) end
			return false, "bad_color"
		elseif spec.kind == "keycode" then
			if type(value)=="string" then
				local ok, item = pcall(function() return Enum.KeyCode[value] end)
				if ok and typeof(item)=="EnumItem" then return true, value end
			end
			return false, "bad_keycode"
		elseif spec.kind == "params" then
			local out = {}
			if type(value) == "table" then
				for tid, kv in pairs(value) do
					if type(tid)=="string" and type(kv)=="table" then
						local o = {}
						for k, v in pairs(kv) do
							if type(k)=="string" and (type(v)=="number" or type(v)=="boolean") then o[k]=v end
						end
						out[tid]=o
					end
				end
			end
			return true, out
		end
		return false, "unhandled"
	end

	for key in pairs(SPEC) do
		local ok, n = normalize(key, self.state[key])
		if ok then self.state[key] = n
		elseif key=="accent" or key=="strokeC" or key=="uiAlpha" or key=="textColor" then self.state[key] = nil
		else self.state[key] = copy(self.defaults[key]) end
	end
	if not self.themes[self.state.theme] then self.state.theme = sortedKeys(self.themes)[1] end
	if not self.styles[self.state.style] then self.state.style = sortedKeys(self.styles)[1] end
	if not self.fonts[self.state.font] then self.state.font = self.defaults.font end

	function self:presetAlpha(styleId)
		local preset = STYLE_ALPHA[styleId]
		if preset then return preset end
		local def = self.styles[styleId]
		return math.floor(((def and def.window) or 0) * 100 + 0.5)
	end

	function self:controlsFor(themeId)
		local def = self.themes[themeId]
		local list = (def and type(def.controls)=="table") and def.controls or {}
		local stored = (self.state._params and self.state._params[themeId]) or {}
		local values = {}
		for _, c in ipairs(list) do
			local v = stored[c.key]
			if v == nil then v = controlDefault(c) end
			if c.kind == "toggle" then v = v == true
			else
				v = tonumber(v) or controlDefault(c)
				v = math.clamp(v, tonumber(c.min) or 0, tonumber(c.max) or 100)
				if c.round ~= false then v = math.floor(v + 0.5) end
			end
			values[c.key] = v
		end
		return list, values
	end

	function self:setParam(key, value)
		local themeId = self.state.theme
		local list = self:controlsFor(themeId)
		local spec
		for _, c in ipairs(list) do if c.key == key then spec = c break end end
		if not spec then return false, "unknown_param" end
		local v
		if spec.kind == "toggle" then v = value == true
		else
			v = tonumber(value); if not v then return false, "not_number" end
			v = math.clamp(v, tonumber(spec.min) or 0, tonumber(spec.max) or 100)
			if spec.round ~= false then v = math.floor(v + 0.5) end
		end
		self.state._params = self.state._params or {}
		self.state._params[themeId] = self.state._params[themeId] or {}
		if self.state._params[themeId][key] == v then return true end
		self.state._params[themeId][key] = v
		self:apply("param:"..key)
		self:_persist()
		return true
	end

	function self:resetParams(themeId)
		themeId = themeId or self.state.theme
		if self.state._params then self.state._params[themeId] = nil end
		self:apply("paramsReset")
		self:_persist()
		return true
	end

	function self:resolve()
		local st = self.state
		local themeId = self.themes[st.theme] and st.theme or sortedKeys(self.themes)[1]
		local def = self.themes[themeId]
		local colors = merge(copy(self.baseColors), copy(def.colors or {}))
		if st.scheme == "light" then
			if def.light and type(def.light.colors)=="table" and next(def.light.colors) then
				colors = merge(colors, copy(def.light.colors))
			else colors = deriveLight(colors) end
		end
		if st.accent then colors.accent = st.accent end
		if st.textColor then colors.text = st.textColor end

		local fp = self.fonts[st.font] or self.fonts[self.defaults.font]
		local theme = {
			id = themeId, scheme = st.scheme, colors = colors,
			radius = st.radius, buttonRadius = st.btnRadius, strokeWidth = st.strokeW,
			font = (fp and fp.regular) or Enum.Font.Gotham,
			boldFont = (fp and fp.bold) or Enum.Font.Gotham,
		}
		if st.strokeC then theme.strokeColor = st.strokeC end
		for _, k in ipairs(LAYOUT_KEYS) do
			if k~="radius" and k~="buttonRadius" and k~="strokeWidth" and k~="controls" and def[k] ~= nil then
				theme[k] = copy(def[k])
			end
		end

		local controls, values = self:controlsFor(themeId)
		local setters, superseded = {}, {}
		if #controls > 0 then
			theme.fx = applyControls(copy(theme.fx), controls, values)
			for _, c in ipairs(controls) do
				local t = c.target
				if type(t)=="table" and t.op == "setter" and type(t.name)=="string" then
					setters[t.name] = values[c.key]
					superseded[t.name] = true
				end
			end
		end

		local styleId = st.style
		local blur, motion = st.blur, st.motion
		local fxOn, fxIntensity, fxSpeed = st.fxEnabled, st.fxIntensity, st.fxSpeed
		if st.perfMode then
			blur, motion, fxOn = false, false, false
			if styleId == "liquidglass" then styleId = self.styles.transparent and "transparent" or styleId end
		end
		if setters.fxIntensity ~= nil then fxIntensity = setters.fxIntensity end
		if setters.fxSpeed ~= nil then fxSpeed = setters.fxSpeed end

		local alpha = st.uiAlpha
		if alpha == nil then alpha = self:presetAlpha(styleId) end
		local styleTable = copy(self.styles[styleId] or self.styles[sortedKeys(self.styles)[1]])
		local a = math.clamp(alpha, 0, 90)/100
		styleTable.window = a
		styleTable.sidebar = math.clamp(a*0.7, 0, 0.9)
		styleTable.card = math.clamp(a*0.36, 0, 0.6)
		styleTable.glassWarp = st.glassWarp

		local hasFx = type(theme.fx)=="table" and type(theme.fx.layers)=="table" and #theme.fx.layers > 0

		return {
			theme = theme, style = styleTable, styleId = styleId,
			glassWarp = st.glassWarp, uiAlpha = alpha,
			textScale = st.textScale, textOutline = st.textOutline, textColor = st.textColor,
			fxEnabled = fxOn, fxIntensity = fxIntensity, fxSpeed = fxSpeed, hasFx = hasFx,
			fxGroups = {back = st.fxBack ~= false, mid = st.fxMid ~= false, front = st.fxFront ~= false, rim = st.fxRim ~= false},
			themeControls = controls, themeValues = values, themeSetters = setters, superseded = superseded,
			blur = blur, motion = motion,
			scale = st.scale/100, toggleKey = st.toggleKey,
			compact = st.compact, scheme = st.scheme, themeId = themeId,
			accentHex = colors.accent,
			showWarp = styleId == "liquidglass", showAlpha = styleId ~= "default",
		}
	end

	local function push(lib, r)
		if type(lib)~="table" or lib.alive == false then return end
		if lib.setTheme then lib:setTheme(r.theme, false) end
		if lib.setStyle then lib:setStyle(r.style, false) end
		if lib.setMotion then lib:setMotion(r.motion) end
		if lib.setBlur then lib:setBlur(r.blur) end
		if lib.setScale then lib:setScale(r.scale) end
		if lib.setToggleKey then lib:setToggleKey(r.toggleKey) end
		if lib.setCompact then lib:setCompact(r.compact == "auto" and nil or (r.compact == "on")) end
		if lib.setTextScale then lib:setTextScale(r.textScale) end
		if lib.setTextOutline then lib:setTextOutline(r.textOutline) end
		if lib.setTextColor then lib:setTextColor(r.textColor) end
		if lib.setGlassWarp then lib:setGlassWarp(r.glassWarp) end
		if lib.setFxEnabled then lib:setFxEnabled(r.fxEnabled) end
		if lib.setFxIntensity then lib:setFxIntensity(r.fxIntensity) end
		if lib.setFxSpeed then lib:setFxSpeed(r.fxSpeed) end
		if lib.setFxGroups then lib:setFxGroups(r.fxGroups) end
	end

	local function notify(changedKey)
		for i = #self.subscribers, 1, -1 do
			local ok, err = pcall(self.subscribers[i], self.state, self.resolved, changedKey)
			if not ok then warn("[RLibrary.Settings] subscriber: "..tostring(err)); table.remove(self.subscribers, i) end
		end
	end

	function self:apply(changedKey)
		self.resolved = self:resolve()
		local r = self.resolved
		local lib = self.library
		if lib and type(lib.applyToAll)=="function" then
			lib.applyToAll(function(inst) push(inst, r) end)
		elseif lib and type(lib.instances)=="table" then
			for _, inst in ipairs(lib.instances) do pcall(push, inst, r) end
		end
		notify(changedKey)
		return r
	end

	function self:_persist()
		if not self.persistEnabled or not self.state.persist or self._saving then return end
		self._saving = true
		task.delay(0.3, function()
			self._saving = false
			if self._destroyed or not self.state.persist then return end
			pcall(function() ensureFolder(self.file); writefile(self.file, HS:JSONEncode(self.state)) end)
		end)
	end

	function self:get(k) return self.state[k] end
	function self:snapshot() return copy(self.state) end
	function self:themeList() return sortedKeys(self.themes) end
	function self:styleList() return sortedKeys(self.styles) end
	function self:fontList() return copy(self.fontNames) end

	function self:set(key, value)
		local ok, n = normalize(key, value)
		if not ok then return false, n end
		if self.state[key] == n then return true end
		self.state[key] = n
		if key == "theme" then self.state.accent = nil; self.state.textColor = nil end
		if key == "style" then self.state.uiAlpha = nil end
		self:apply(key); self:_persist()
		return true
	end

	function self:setMany(patch)
		if type(patch)~="table" then return false end
		local changed
		for k,v in pairs(patch) do
			local ok, n = normalize(k, v)
			if ok and self.state[k] ~= n then self.state[k] = n; changed = changed or k end
		end
		if not changed then return false end
		if patch.theme ~= nil then self.state.accent = nil; self.state.textColor = nil end
		if patch.style ~= nil then self.state.uiAlpha = nil end
		self:apply(changed); self:_persist()
		return true
	end

	function self:clearAccent() return self:set("accent", nil) end
	function self:clearStrokeColor() return self:set("strokeC", nil) end
	function self:clearTextColor() return self:set("textColor", nil) end
	function self:clearUiAlpha() return self:set("uiAlpha", nil) end

	function self:reset()
		self.state = copy(self.defaults)
		if not self.themes[self.state.theme] then self.state.theme = sortedKeys(self.themes)[1] end
		if not self.styles[self.state.style] then self.state.style = sortedKeys(self.styles)[1] end
		if not self.fonts[self.state.font] then self.state.font = self.defaults.font end
		self:apply("reset"); self:_persist()
		return true
	end

	function self:registerTheme(id, def)
		local n = normalizeThemeDef(def)
		if type(id)~="string" or id=="" or not n then return false end
		self.themes[id] = n
		local lib = self.library
		if lib and type(lib.applyToAll)=="function" then
			lib.applyToAll(function(inst) if type(inst.registerTheme)=="function" then inst:registerTheme(id, n) end end)
		end
		if self.state.theme == id then self:apply("theme") end
		return true
	end

	function self:registerStyle(id, def)
		if type(id)~="string" or id=="" or type(def)~="table" then return false end
		self.styles[id] = copy(def)
		if self.state.style == id then self:apply("style") end
		return true
	end

	function self:attach(lib)
		if type(lib)~="table" then return false end
		if type(lib.registerTheme)=="function" then
			for id, def in pairs(self.themes) do pcall(function() lib:registerTheme(id, def) end) end
		end
		self.resolved = self.resolved or self:resolve()
		pcall(push, lib, self.resolved)
		return true
	end
	self.bind = self.attach

	function self:subscribe(fn)
		if type(fn)~="function" then return function() end end
		self.subscribers[#self.subscribers+1] = fn
		return function()
			local i = table.find(self.subscribers, fn)
			if i then table.remove(self.subscribers, i) end
		end
	end

	function self:export()
		return HS:JSONEncode({module = M.name, version = M.version, state = self.state,
			resolved = self.resolved and {themeId = self.resolved.themeId, styleId = self.resolved.styleId,
				glassWarp = self.resolved.glassWarp, uiAlpha = self.resolved.uiAlpha, hasFx = self.resolved.hasFx,
				controls = #self.resolved.themeControls}})
	end

	function self:import(payload)
		local data = payload
		if type(payload)=="string" then
			local ok, d = pcall(function() return HS:JSONDecode(payload) end)
			if not ok then return false, "bad_json" end
			data = d
		end
		if type(data)~="table" then return false, "bad_payload" end
		return self:setMany(type(data.state)=="table" and data.state or data)
	end

	function self:destroy() self._destroyed = true; table.clear(self.subscribers) end

	self:apply("init")
	return self
end

return M
