-- RLibrary · settings/Settings.luau · v1.0.1
-- State + precedence resolver + persist + apply-to-all. Tanpa UI.
-- Pakai: local Settings = loadstring(src)() ; local S = Settings.new{ library = UI, themes = registry, styles = styleRegistry }

local HS = game:GetService("HttpService")

local M = {version = "1.0.1", name = "RLibrary.Settings"}

-- ═══════════════════════════════════════════
-- DEFAULTS & SPEC
-- ═══════════════════════════════════════════
local DEFAULTS = {
	scheme = "dark",
	theme = "mint",
	style = "default",
	font = "Gotham",
	motion = true,
	blur = true,
	glassLevel = 5,
	radius = 12,
	btnRadius = 6,
	strokeW = 1,
	scale = 1,
	toggleKey = "RightShift",
	persist = true,
	perfMode = false,
	-- accent = nil, strokeC = nil  (override opsional)
}

local SPEC = {
	scheme = {kind = "enum", options = {"dark", "light"}},
	theme = {kind = "id"},
	style = {kind = "id"},
	font = {kind = "font"},
	accent = {kind = "color?"},
	strokeC = {kind = "color?"},
	motion = {kind = "bool"},
	blur = {kind = "bool"},
	persist = {kind = "bool"},
	perfMode = {kind = "bool"},
	glassLevel = {kind = "number", min = 0, max = 10},
	radius = {kind = "number", min = 0, max = 32, round = true},
	btnRadius = {kind = "number", min = 0, max = 24, round = true},
	strokeW = {kind = "number", min = 0, max = 5},
	scale = {kind = "number", min = 0.5, max = 2},
	toggleKey = {kind = "keycode"},
}

local FALLBACK_COLORS = {
	bg = "0F141A", side = "141B23", card = "1A222C", line = "28333F",
	text = "E9F0F4", muted = "8B9AA8", faint = "5F6E7C", accent = "45D6A6",
}

-- target lightness + faktor saturasi untuk auto-derive skema light
local LIGHT_MAP = {
	bg = {v = 0.97, sf = 0.35},
	side = {v = 0.93, sf = 0.40},
	card = {v = 1.00, sf = 0.25},
	line = {v = 0.84, sf = 0.45},
	text = {v = 0.14, sf = 0.80},
	muted = {v = 0.44, sf = 0.60},
	faint = {v = 0.63, sf = 0.45},
	accent = {v = 0.66, sf = 1.00},
}

local FONT_DEFS = {
	{name = "Gotham", regular = "Gotham", bold = "GothamBold"},
	{name = "GothamMedium", regular = "GothamMedium", bold = "GothamBold"},
	{name = "SourceSans", regular = "SourceSans", bold = "SourceSansBold"},
	{name = "Ubuntu", regular = "Ubuntu", bold = "UbuntuMedium"},
	{name = "Montserrat", regular = "Montserrat", bold = "MontserratBold"},
	{name = "BuilderSans", regular = "BuilderSans", bold = "BuilderSansBold"},
	{name = "Code", regular = "Code", bold = "Code"},
}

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
	if type(value) == "table" and value.r then
		return Color3.fromRGB(
			math.clamp(tonumber(value.r) or 0, 0, 255),
			math.clamp(tonumber(value.g) or 0, 0, 255),
			math.clamp(tonumber(value.b) or 0, 0, 255)
		)
	end
	if value == nil then return nil end
	local hex = tostring(value):gsub("%s", ""):gsub("^#", "")
	local ok, result = pcall(Color3.fromHex, hex)
	if ok then return result end
	return nil
end

local function hexOf(c)
	return string.format("%02X%02X%02X",
		math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function enumFont(name)
	local ok, result = pcall(function() return Enum.Font[name] end)
	if ok and typeof(result) == "EnumItem" then return result end
	return nil
end

local function deriveLight(colors)
	local out = {}
	for key, value in pairs(colors) do
		local c = toColor(value)
		if c then
			local h, s, v = c:ToHSV()
			local map = LIGHT_MAP[key]
			if map then
				out[key] = hexOf(Color3.fromHSV(h, math.clamp(s * map.sf, 0, 1), map.v))
			else
				out[key] = hexOf(Color3.fromHSV(h, s, math.clamp(1 - v, 0, 1)))
			end
		else
			out[key] = value
		end
	end
	return out
end

local function normalizeThemeDef(def)
	if type(def) ~= "table" then return nil end
	local out = {name = def.name}
	local dark = def.colors or def.dark
	out.colors = type(dark) == "table" and copy(dark) or {}
	if type(def.light) == "table" then
		out.light = {colors = copy(def.light.colors or def.light)}
	end
	for _, key in ipairs({"radius", "buttonRadius", "strokeWidth", "spacing", "padding",
		"sidebarWidth", "titleHeight", "navHeight", "windowSize", "typography"}) do
		if def[key] ~= nil then out[key] = copy(def[key]) end
	end
	return out
end

local function ensureFolder(path)
	if type(makefolder) ~= "function" or type(isfolder) ~= "function" then return end
	local dir = path:match("^(.*)/[^/]+$")
	if not dir or dir == "" then return end
	local acc = ""
	for seg in dir:gmatch("[^/]+") do
		acc = (acc == "") and seg or (acc .. "/" .. seg)
		if not isfolder(acc) then pcall(makefolder, acc) end
	end
end

local function readState(file)
	local ok, raw = pcall(function()
		if type(readfile) ~= "function" then return nil end
		if type(isfile) == "function" and not isfile(file) then return nil end
		return readfile(file)
	end)
	if not ok or type(raw) ~= "string" then return nil end
	local ok2, data = pcall(function() return HS:JSONDecode(raw) end)
	if ok2 and type(data) == "table" then return data end
	return nil
end

local function sortedKeys(tbl)
	local list = {}
	for k in pairs(tbl) do list[#list + 1] = k end
	table.sort(list)
	return list
end

M.DEFAULTS = DEFAULTS

-- ═══════════════════════════════════════════
-- CONSTRUCTOR
-- ═══════════════════════════════════════════
function M.new(config)
	config = config or {}

	local self = {
		library = config.library,
		file = config.file or "RLibrary/settings.json",
		persistEnabled = config.persist ~= false,
		defaults = merge(copy(DEFAULTS), type(config.defaults) == "table" and config.defaults or {}),
		themes = {},
		styles = {},
		fonts = {},
		fontNames = {},
		subscribers = {},
		_destroyed = false,
	}

	-- registry tema
	local themeSource = config.themes
	if type(themeSource) ~= "table" then
		themeSource = (self.library and self.library.THEMES) or {mint = {colors = copy(FALLBACK_COLORS)}}
	end
	for id, def in pairs(themeSource) do
		local norm = normalizeThemeDef(def)
		if norm then self.themes[id] = norm end
	end
	if not next(self.themes) then self.themes.mint = {colors = copy(FALLBACK_COLORS)} end

	-- registry style
	local styleSource = config.styles
	if type(styleSource) ~= "table" then
		styleSource = (self.library and self.library.STYLES)
			or {default = {window = 0, sidebar = 0, card = 0, stroke = 0.3, blur = 0}}
	end
	for id, def in pairs(styleSource) do
		if type(def) == "table" then self.styles[id] = copy(def) end
	end
	if not next(self.styles) then
		self.styles.default = {window = 0, sidebar = 0, card = 0, stroke = 0.3, blur = 0}
	end

	-- font tersedia
	for _, def in ipairs(FONT_DEFS) do
		local regular = enumFont(def.regular)
		if regular then
			self.fonts[def.name] = {regular = regular, bold = enumFont(def.bold) or regular}
			self.fontNames[#self.fontNames + 1] = def.name
		end
	end
	table.sort(self.fontNames)
	if not self.fonts[self.defaults.font] then
		self.defaults.font = self.fonts.Gotham and "Gotham" or self.fontNames[1]
	end

	-- state awal: defaults ← file ← config.state
	self.state = copy(self.defaults)
	if self.persistEnabled then
		local saved = readState(self.file)
		if saved then
			for key, value in pairs(saved) do
				if SPEC[key] then self.state[key] = value end
			end
		end
	end
	if type(config.state) == "table" then
		for key, value in pairs(config.state) do
			if SPEC[key] then self.state[key] = value end
		end
	end

	self.baseColors = copy((self.library and self.library.BASE and self.library.BASE.colors) or FALLBACK_COLORS)

	-- ═══════════════ VALIDASI ═══════════════
	local function normalize(key, value)
		local spec = SPEC[key]
		if not spec then return false, "unknown_key" end

		if spec.kind == "bool" then
			return true, value == true

		elseif spec.kind == "number" then
			local n = tonumber(value)
			if not n then return false, "not_number" end
			n = math.clamp(n, spec.min, spec.max)
			if spec.round then n = math.floor(n + 0.5) end
			return true, n

		elseif spec.kind == "enum" then
			if table.find(spec.options, value) then return true, value end
			return false, "not_allowed"

		elseif spec.kind == "id" then
			local pool = key == "theme" and self.themes or self.styles
			if type(value) == "string" and pool[value] then return true, value end
			return false, "unknown_id"

		elseif spec.kind == "font" then
			if type(value) == "string" and self.fonts[value] then return true, value end
			if typeof(value) == "EnumItem" then
				for name, pair in pairs(self.fonts) do
					if pair.regular == value then return true, name end
				end
			end
			return false, "unknown_font"

		elseif spec.kind == "color?" then
			if value == nil or value == "" then return true, nil end
			local c = toColor(value)
			if c then return true, hexOf(c) end
			return false, "bad_color"

		elseif spec.kind == "keycode" then
			if type(value) == "string" then
				local ok, item = pcall(function() return Enum.KeyCode[value] end)
				if ok and typeof(item) == "EnumItem" then return true, value end
			end
			return false, "bad_keycode"
		end
		return false, "unhandled"
	end

	-- sanitasi state hasil load (file bisa rusak / versi lama)
	for key in pairs(SPEC) do
		local ok, norm = normalize(key, self.state[key])
		if ok then
			self.state[key] = norm
		elseif key ~= "accent" and key ~= "strokeC" then
			self.state[key] = copy(self.defaults[key])
		else
			self.state[key] = nil
		end
	end
	if not self.themes[self.state.theme] then self.state.theme = sortedKeys(self.themes)[1] end
	if not self.styles[self.state.style] then self.state.style = sortedKeys(self.styles)[1] end
	if not self.fonts[self.state.font] then self.state.font = self.defaults.font end

	-- ═══════════════ RESOLVER (precedence) ═══════════════
	-- BASE → THEME → SCHEME → USER OVERRIDE
	function self:resolve()
		local st = self.state
		local themeId = self.themes[st.theme] and st.theme or sortedKeys(self.themes)[1]
		local def = self.themes[themeId]

		-- 1) BASE → 2) THEME
		local colors = merge(copy(self.baseColors), copy(def.colors or {}))

		-- 3) SCHEME
		if st.scheme == "light" then
			if def.light and type(def.light.colors) == "table" and next(def.light.colors) then
				colors = merge(colors, copy(def.light.colors))
			else
				colors = deriveLight(colors)
			end
		end

		-- 4) USER OVERRIDE
		if st.accent then colors.accent = st.accent end

		local fontPair = self.fonts[st.font] or self.fonts[self.defaults.font]
		local regular = (fontPair and fontPair.regular) or Enum.Font.Gotham
		local bold = (fontPair and fontPair.bold) or regular

		local theme = {
			colors = colors,
			radius = st.radius,
			buttonRadius = st.btnRadius,
			strokeWidth = st.strokeW,
			font = regular,
			boldFont = bold,
		}
		if st.strokeC then theme.strokeColor = st.strokeC end
		for _, key in ipairs({"spacing", "padding", "sidebarWidth", "titleHeight", "navHeight", "windowSize", "typography"}) do
			if def[key] ~= nil then theme[key] = copy(def[key]) end
		end

		-- perfMode: turunkan efek tanpa mengubah state asli
		local styleId = st.style
		local blur, motion = st.blur, st.motion
		if st.perfMode then
			blur, motion = false, false
			if styleId == "liquidglass" then
				styleId = self.styles.transparent and "transparent" or styleId
			end
		end

		local styleTable = copy(self.styles[styleId] or self.styles[sortedKeys(self.styles)[1]])
		styleTable.glassLevel = st.glassLevel

		return {
			theme = theme,
			style = styleTable,
			styleId = styleId,
			glassLevel = st.glassLevel,
			blur = blur,
			motion = motion,
			scale = st.scale,
			toggleKey = st.toggleKey,
			scheme = st.scheme,
			themeId = themeId,
			accentHex = colors.accent,
		}
	end

	-- ═══════════════ APPLY ═══════════════
	local function push(lib, resolved)
		if type(lib) ~= "table" or lib.alive == false then return end
		if lib.setTheme then lib:setTheme(resolved.theme, false) end -- false = clear override layer lib
		if lib.setStyle then lib:setStyle(resolved.style) end
		if lib.setMotion then lib:setMotion(resolved.motion) end
		if lib.setBlur then lib:setBlur(resolved.blur) end
		if lib.setScale then lib:setScale(resolved.scale) end
		if lib.setToggleKey then lib:setToggleKey(resolved.toggleKey) end
		if lib.setGlassLevel then lib:setGlassLevel(resolved.glassLevel) end -- paling akhir
	end

	local function notify(changedKey)
		for i = #self.subscribers, 1, -1 do
			local fn = self.subscribers[i]
			local ok, err = pcall(fn, self.state, self.resolved, changedKey)
			if not ok then
				warn("[RLibrary.Settings] subscriber: " .. tostring(err))
				table.remove(self.subscribers, i)
			end
		end
	end

	function self:apply(changedKey)
		self.resolved = self:resolve()
		local resolved = self.resolved
		local lib = self.library
		if lib and type(lib.applyToAll) == "function" then
			lib.applyToAll(function(instance) push(instance, resolved) end)
		elseif lib and type(lib.instances) == "table" then
			for _, instance in ipairs(lib.instances) do pcall(push, instance, resolved) end
		end
		notify(changedKey)
		return resolved
	end

	function self:_persist()
		if not self.persistEnabled or not self.state.persist or self._saving then return end
		self._saving = true
		task.delay(0.3, function()
			self._saving = false
			if self._destroyed or not self.state.persist then return end
			pcall(function()
				ensureFolder(self.file)
				writefile(self.file, HS:JSONEncode(self.state))
			end)
		end)
	end

	-- ═══════════════ PUBLIC API ═══════════════
	function self:get(key) return self.state[key] end
	function self:snapshot() return copy(self.state) end
	function self:themeList() return sortedKeys(self.themes) end
	function self:styleList() return sortedKeys(self.styles) end
	function self:fontList() return copy(self.fontNames) end

	function self:set(key, value)
		local ok, norm = normalize(key, value)
		if not ok then return false, norm end
		if self.state[key] == norm then return true end
		self.state[key] = norm
		if key == "theme" then self.state.accent = nil end -- precedence: theme menang
		self:apply(key)
		self:_persist()
		return true
	end

	function self:setMany(patch)
		if type(patch) ~= "table" then return false end
		local changed = nil
		for key, value in pairs(patch) do
			local ok, norm = normalize(key, value)
			if ok and self.state[key] ~= norm then
				self.state[key] = norm
				changed = changed or key
			end
		end
		if not changed then return false end
		if patch.theme ~= nil then self.state.accent = nil end
		self:apply(changed)
		self:_persist()
		return true
	end

	function self:clearAccent() return self:set("accent", nil) end
	function self:clearStrokeColor() return self:set("strokeC", nil) end

	function self:reset()
		self.state = copy(self.defaults)
		if not self.themes[self.state.theme] then self.state.theme = sortedKeys(self.themes)[1] end
		if not self.styles[self.state.style] then self.state.style = sortedKeys(self.styles)[1] end
		if not self.fonts[self.state.font] then self.state.font = self.defaults.font end
		self:apply("reset")
		self:_persist()
		return true
	end

	function self:registerTheme(id, def)
		local norm = normalizeThemeDef(def)
		if type(id) ~= "string" or id == "" or not norm then return false end
		self.themes[id] = norm
		local lib = self.library
		if lib and type(lib.applyToAll) == "function" then
			lib.applyToAll(function(instance)
				if type(instance.registerTheme) == "function" then instance:registerTheme(id, norm) end
			end)
		end
		if self.state.theme == id then self:apply("theme") end
		return true
	end

	function self:registerStyle(id, def)
		if type(id) ~= "string" or id == "" or type(def) ~= "table" then return false end
		self.styles[id] = copy(def)
		if self.state.style == id then self:apply("style") end
		return true
	end

	-- window baru: daftarkan tema + langsung pakai settings sekarang
	function self:attach(lib)
		if type(lib) ~= "table" then return false end
		if type(lib.registerTheme) == "function" then
			for id, def in pairs(self.themes) do pcall(function() lib:registerTheme(id, def) end) end
		end
		self.resolved = self.resolved or self:resolve()
		pcall(push, lib, self.resolved)
		return true
	end
	self.bind = self.attach

	function self:subscribe(fn)
		if type(fn) ~= "function" then return function() end end
		self.subscribers[#self.subscribers + 1] = fn
		return function()
			local index = table.find(self.subscribers, fn)
			if index then table.remove(self.subscribers, index) end
		end
	end

	function self:export()
		return HS:JSONEncode({
			module = M.name, version = M.version,
			state = self.state,
			resolved = {
				themeId = self.resolved and self.resolved.themeId,
				styleId = self.resolved and self.resolved.styleId,
				glassLevel = self.resolved and self.resolved.glassLevel,
			},
		})
	end

	function self:import(payload)
		local data = payload
		if type(payload) == "string" then
			local ok, decoded = pcall(function() return HS:JSONDecode(payload) end)
			if not ok then return false, "bad_json" end
			data = decoded
		end
		if type(data) ~= "table" then return false, "bad_payload" end
		return self:setMany(type(data.state) == "table" and data.state or data)
	end

	function self:destroy()
		self._destroyed = true
		table.clear(self.subscribers)
	end

	self:apply("init")
	return self
end

return M
