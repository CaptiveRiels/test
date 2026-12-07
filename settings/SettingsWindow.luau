-- RLibrary · settings/SettingsWindow.luau · v1.1.0
-- English settings window. Live apply, conditional rows, safe popups.

local M = {version = "1.1.0", name = "RLibrary.SettingsWindow"}

local function hexToRgb(hex)
	local ok, c = pcall(Color3.fromHex, (tostring(hex or "FFFFFF"):gsub("%s", ""):gsub("^#", "")))
	if not ok or typeof(c) ~= "Color3" then c = Color3.fromRGB(255, 255, 255) end
	return {r = math.floor(c.R * 255 + 0.5), g = math.floor(c.G * 255 + 0.5), b = math.floor(c.B * 255 + 0.5), a = 1}
end

local function rgbToHex(v)
	if type(v) ~= "table" then return nil end
	return string.format("%02X%02X%02X",
		math.clamp(math.floor(tonumber(v.r) or 0), 0, 255),
		math.clamp(math.floor(tonumber(v.g) or 0), 0, 255),
		math.clamp(math.floor(tonumber(v.b) or 0), 0, 255))
end

local STYLE_LABEL = {default = "Default", transparent = "Transparent", liquidglass = "Liquid Glass"}

function M.new(config)
	config = config or {}
	local UI = assert(config.library, "SettingsWindow: config.library required")
	local S = assert(config.settings, "SettingsWindow: config.settings required")

	local win = UI.new({
		title = config.title or "Settings",
		subtitle = config.subtitle or "appearance & behavior",
		guiName = config.guiName or "__rlibrary_settings",
		displayOrder = config.displayOrder or 110,
		save = false,
		showSettings = false,
		versionText = "settings " .. M.version,
	})
	win.onClose = function() win:hide() end
	S:attach(win)

	local controls, extras = {}, {}
	local syncing = false

	local function put(key, value)
		if syncing then return end
		S:set(key, value)
	end

	local function reg(key, handle, decode)
		controls[key] = {key = key, handle = handle, decode = decode}
		return handle
	end

	local function styleChoices()
		local list = S:styleList()
		local labels = {}
		for _, id in ipairs(list) do labels[#labels + 1] = STYLE_LABEL[id] or id end
		return labels, list
	end

	local function styleToLabel(id) return STYLE_LABEL[id] or id end
	local function labelToStyle(label)
		for id, l in pairs(STYLE_LABEL) do if l == label then return id end end
		return label
	end

	-- ═══════════ APPEARANCE ═══════════
	local A = win:tab("Appearance")

	A:section("Scheme & Theme")
	reg("scheme", A:dropdown("Color Scheme", {"dark", "light"}, S.state.scheme,
		function(v) put("scheme", v) end,
		"Base palette mode applied to every window."))

	reg("theme", A:dropdown("Theme", S:themeList(), S.state.theme,
		function(v) put("theme", v) end,
		"Preset palette. Switching it clears the accent override."))

	reg("accent", A:colorpicker("Accent Color", hexToRgb(S.resolved and S.resolved.accentHex),
		function(c) put("accent", rgbToHex(c)) end,
		"Overrides the theme accent across controls and highlights."),
		function(_, r) return hexToRgb(r.accentHex) end)

	local accentReset = A:button("Reset accent to theme", function()
		S:clearAccent()
		win:toast("Accent", "Override removed — theme accent restored")
	end)
	extras.accentReset = accentReset

	A:section("Surface")
	local labels, ids = styleChoices()
	reg("style", A:dropdown("Style", labels, styleToLabel(S.state.style),
		function(v) put("style", labelToStyle(v)) end,
		"Surface treatment for windows, sidebar and cards."),
		function(state) return styleToLabel(state.style) end)

	reg("uiAlpha", A:slider("UI Transparency", 0, 90, (S.resolved and S.resolved.uiAlpha) or 0,
		function(v) put("uiAlpha", v) end,
		"Frame opacity in percent. Resets when the style changes."),
		function(_, r) return r.uiAlpha end)

	reg("glassWarp", A:slider("Glass Distortion", 0, 10, S.state.glassWarp,
		function(v) put("glassWarp", v) end,
		"Raw glass part transparency. 2 shows visible refraction ripples."),
		function(state) return state.glassWarp end)

	reg("blur", A:toggle("Background Blur", S.state.blur,
		function(v) put("blur", v) end,
		"Blurs the world behind the window when the style supports it."))

	reg("motion", A:toggle("Animations", S.state.motion,
		function(v) put("motion", v) end,
		"Knob travel, toasts and number rolls."))

	A:section("Shape & Border")
	reg("radius", A:slider("Window Radius", 0, 24, S.state.radius,
		function(v) put("radius", v) end, "Corner rounding of the window frame."))
	reg("btnRadius", A:slider("Control Radius", 0, 16, S.state.btnRadius,
		function(v) put("btnRadius", v) end, "Corner rounding of cards, buttons and fields."))
	reg("strokeW", A:slider("Border Width", 0, 3, S.state.strokeW,
		function(v) put("strokeW", v) end, "Outline thickness around the window."))
	reg("strokeC", A:colorpicker("Border Color",
		hexToRgb(S.state.strokeC or (S.resolved and S.resolved.theme.colors.line)),
		function(c) put("strokeC", rgbToHex(c)) end,
		"Overrides the theme border color."),
		function(state, r) return hexToRgb(state.strokeC or r.theme.colors.line) end)

	local borderReset = A:button("Reset border to theme", function()
		S:clearStrokeColor()
		win:toast("Border", "Override removed — theme border restored")
	end)
	extras.borderReset = borderReset

	A:section("Typography")
	reg("font", A:dropdown("Font", S:fontList(), S.state.font,
		function(v) put("font", v) end,
		"Applies to every label, button and field."))

	-- ═══════════ GENERAL ═══════════
	local B = win:tab("General")

	B:section("Behavior")
	reg("toggleKey", B:keybind("Toggle Key", S.state.toggleKey,
		function(v) put("toggleKey", v) end,
		"Press to hide or show the main window. Esc cancels capture."))
	reg("scale", B:slider("UI Scale", 70, 130, S.state.scale,
		function(v) put("scale", v) end, "Overall size multiplier in percent."))
	reg("compact", B:dropdown("Compact Layout", {"auto", "on", "off"}, S.state.compact,
		function(v) put("compact", v) end,
		"Auto switches to a top tab bar on touch and narrow screens."))
	reg("perfMode", B:toggle("Performance Mode", S.state.perfMode,
		function(v) put("perfMode", v) end,
		"Forces blur and animation off, and downgrades Liquid Glass."))
	reg("persist", B:toggle("Save Settings", S.state.persist,
		function(v) put("persist", v) end,
		"Keep these values between sessions."))

	B:section("Window")
	B:button("Recenter all windows", function()
		if type(UI.applyToAll) == "function" then
			UI.applyToAll(function(inst) if inst.center then inst:center() end end)
		end
		win:toast("Position", "All windows recentered")
	end)
	B:button("Reset everything to defaults", function()
		S:reset()
		win:toast("Reset", "All settings restored to defaults")
	end)

	B:section("About")
	local execName = "unknown"
	pcall(function() execName = identifyexecutor() end)
	B:label(("RLibrary %s · Settings %s"):format(tostring(UI.version or "?"), M.version))
	B:label("Executor: " .. tostring(execName))
	B:button("Copy diagnostics", function()
		local payload = S:export()
		if type(setclipboard) == "function" then
			pcall(function() setclipboard(payload) end)
			win:toast("Diagnostics", "JSON copied to clipboard")
		else
			print(payload)
			win:toast("Diagnostics", "No clipboard — printed to console")
		end
	end)
	B:button("Close settings", function() win:hide() end)

	-- ═══════════ SYNC ═══════════
	local function sync(state, resolved, changedKey)
		if not resolved then return end
		syncing = true
		for _, rec in pairs(controls) do
			local value
			if rec.decode then value = rec.decode(state, resolved)
			else value = state[rec.key] end
			if value ~= nil and rec.handle and rec.handle.set then
				pcall(rec.handle.set, value, true)
			end
		end
		if controls.glassWarp then controls.glassWarp.handle.setVisible(resolved.showWarp) end
		if controls.uiAlpha then controls.uiAlpha.handle.setVisible(resolved.showAlpha) end
		extras.accentReset.Visible = state.accent ~= nil
		extras.borderReset.Visible = state.strokeC ~= nil
		if changedKey == "theme" or changedKey == "scheme" or changedKey == "style" or changedKey == "reset" then
			if win.closePopup then win:closePopup() end
		end
		syncing = false
	end

	local unsubscribe = S:subscribe(sync)
	sync(S.state, S.resolved, "init")
	win:hide()

	local api = {window = win, controls = controls}

	function api.wireAll()
		if type(UI.applyToAll) ~= "function" then return false end
		UI.applyToAll(function(inst)
			if inst == win then return end
			if type(inst.setSettingsHandler) == "function" then
				inst:setSettingsHandler(function() api.open() end)
			else
				inst.onSettings = function() api.open() end
			end
		end)
		return true
	end

	function api.refresh()
		local function choices(key, list)
			local rec = controls[key]
			if rec and rec.handle and rec.handle.setChoices then rec.handle.setChoices(list) end
		end
		choices("theme", S:themeList())
		choices("style", (styleChoices()))
		choices("font", S:fontList())
		sync(S.state, S.resolved, "refresh")
	end

	function api.open()
		local ok, err = pcall(api.refresh)
		if not ok then warn("[RLibrary.SettingsWindow] refresh: " .. tostring(err)) end
		win:show()
	end

	function api.close() win:hide() end

	function api.toggle()
		if win.win.Visible then api.close() else api.open() end
	end

	function api.destroy()
		if unsubscribe then unsubscribe() end
		win:destroy()
	end

	if config.autoWire ~= false then api.wireAll() end

	return api
end

return M
