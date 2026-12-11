-- RLibrary · settings/SettingsWindow.luau · v1.7.0
-- Theme-specific tuning section appears only for themes that declare controls.
-- Generic Effect Density / Speed rows hide when a theme control supersedes them.

local M = {version = "1.7.0", name = "RLibrary.SettingsWindow"}

local function hexToRgb(hex)
	local ok, c = pcall(Color3.fromHex, (tostring(hex or "FFFFFF"):gsub("%s",""):gsub("^#","")))
	if not ok or typeof(c)~="Color3" then c = Color3.fromRGB(255,255,255) end
	return {r=math.floor(c.R*255+0.5), g=math.floor(c.G*255+0.5), b=math.floor(c.B*255+0.5), a=1}
end
local function rgbToHex(v)
	if type(v)~="table" then return nil end
	return string.format("%02X%02X%02X", math.clamp(math.floor(tonumber(v.r) or 0),0,255),
		math.clamp(math.floor(tonumber(v.g) or 0),0,255), math.clamp(math.floor(tonumber(v.b) or 0),0,255))
end

function M.new(config)
	config = config or {}
	local UI = assert(config.library, "SettingsWindow: config.library required")
	local S = assert(config.settings, "SettingsWindow: config.settings required")

	local win = UI.new({
		title = config.title or "Settings", subtitle = config.subtitle or "appearance & behavior",
		guiName = config.guiName or "__rlibrary_settings", displayOrder = config.displayOrder or 110,
		save = false, showSettings = false, versionText = "settings "..M.version,
	})
	win.onClose = function() win:hide() end
	S:attach(win)

	local controls, extras = {}, {}
	local syncing = false
	local function put(key, value) if syncing then return end; S:set(key, value) end
	local function reg(key, handle, decode) controls[key] = {key=key, handle=handle, decode=decode}; return handle end

	local function displayName(pool, id)
		local def = pool and pool[id]
		if type(def)=="table" and type(def.name)=="string" and def.name ~= "" then return def.name end
		return id
	end
	local function themeLabel(id) return displayName(S.themes, id) end
	local function styleLabel(id) return displayName(S.styles, id) end
	local function labelsFor(list, fn) local o={} for _, id in ipairs(list) do o[#o+1]=fn(id) end; return o end
	local function idForLabel(list, fn, label) for _, id in ipairs(list) do if fn(id)==label then return id end end; return label end

	local A = win:tab("Appearance")

	A:section("Scheme & Theme")
	reg("scheme", A:dropdown("Color Scheme", {"dark","light"}, S.state.scheme, function(v) put("scheme", v) end,
		"Dark keeps text white; light flips it to near-black."))
	reg("theme", A:dropdown("Theme", labelsFor(S:themeList(), themeLabel), themeLabel(S.state.theme),
		function(v) put("theme", idForLabel(S:themeList(), themeLabel, v)) end,
		"Preset palette plus its own animated effects."),
		function(state) return themeLabel(state.theme) end)
	reg("accent", A:colorpicker("Accent Color", hexToRgb(S.resolved and S.resolved.accentHex),
		function(c) put("accent", rgbToHex(c)) end, "Highlights, fills, active states and effect particles."),
		function(_, r) return hexToRgb(r.accentHex) end)
	extras.accentReset = A:button("Reset accent to theme", function() S:clearAccent(); win:toast("Accent","Theme accent restored") end)

	-- dynamic, theme-specific tuning
	local tuning = A:group()
	tuning.setVisible(false)
	local tuningTheme = nil
	local tuningHandles = {}

	A:section("Theme Effects")
	reg("fxEnabled", A:toggle("Theme Effects", S.state.fxEnabled, function(v) put("fxEnabled", v) end,
		"Snow, embers, fish, kelp and glow declared by the theme."))
	reg("fxIntensity", A:slider("Effect Density", 0, 100, S.state.fxIntensity, function(v) put("fxIntensity", v) end,
		"Opacity and presence of every effect layer."), function(_, r) return r.fxIntensity end)
	reg("fxSpeed", A:slider("Effect Speed", 25, 200, S.state.fxSpeed, function(v) put("fxSpeed", v) end,
		"Playback rate in percent."), function(_, r) return r.fxSpeed end)
	reg("fxBack", A:toggle("Layer · Background", S.state.fxBack, function(v) put("fxBack", v) end,
		"Water bands, sweeps and ambient passes."))
	reg("fxMid", A:toggle("Layer · Mid", S.state.fxMid, function(v) put("fxMid", v) end,
		"Falling and floating particles, bubbles, twinkles."))
	reg("fxFront", A:toggle("Layer · Foreground", S.state.fxFront, function(v) put("fxFront", v) end,
		"Interactive schools, blinking lights, kelp, ripples."))
	reg("fxRim", A:toggle("Layer · Rim Glow", S.state.fxRim, function(v) put("fxRim", v) end,
		"Breathing border glow around the window."))
	extras.fxNote = A:label("This theme has no animated effects.")

	A:section("UI Animation & Surface")
	reg("motion", A:toggle("UI Animations", S.state.motion, function(v) put("motion", v) end,
		"Window open/close, minimize, knobs, toasts. Independent of theme effects."))
	reg("style", A:dropdown("Style", labelsFor(S:styleList(), styleLabel), styleLabel(S.state.style),
		function(v) put("style", idForLabel(S:styleList(), styleLabel, v)) end,
		"Surface treatment for windows, sidebar and cards."),
		function(state) return styleLabel(state.style) end)
	reg("uiAlpha", A:slider("UI Transparency", 0, 90, (S.resolved and S.resolved.uiAlpha) or 0,
		function(v) put("uiAlpha", v) end, "Frame opacity in percent. Resets when the style changes."),
		function(_, r) return r.uiAlpha end)
	reg("glassWarp", A:slider("Glass Distortion", 0, 10, S.state.glassWarp, function(v) put("glassWarp", v) end,
		"Raw glass part transparency. 2 shows visible refraction ripples."),
		function(state) return state.glassWarp end)
	reg("blur", A:toggle("Background Blur", S.state.blur, function(v) put("blur", v) end,
		"Blurs the world behind the window when the style supports it."))

	A:section("Shape & Border")
	reg("radius", A:slider("Window Radius", 0, 24, S.state.radius, function(v) put("radius", v) end,
		"Title bar and sidebar follow this curve."))
	reg("btnRadius", A:slider("Control Radius", 0, 16, S.state.btnRadius, function(v) put("btnRadius", v) end,
		"Cards, buttons, fields and popups."))
	reg("strokeW", A:slider("Border Width", 0, 3, S.state.strokeW, function(v) put("strokeW", v) end,
		"Outline thickness around the window."))
	reg("strokeC", A:colorpicker("Border Color", hexToRgb(S.state.strokeC or (S.resolved and S.resolved.theme.colors.line)),
		function(c) put("strokeC", rgbToHex(c)) end, "Overrides the theme border color."),
		function(state, r) return hexToRgb(state.strokeC or r.theme.colors.line) end)
	extras.borderReset = A:button("Reset border to theme", function() S:clearStrokeColor(); win:toast("Border","Theme border restored") end)

	A:section("Typography")
	reg("font", A:dropdown("Font", S:fontList(), S.state.font, function(v) put("font", v) end,
		"Applies to every label, button and field."))
	reg("textColor", A:colorpicker("Text Color", hexToRgb(S.state.textColor or (S.state.scheme=="light" and "101418" or "FFFFFF")),
		function(c) put("textColor", rgbToHex(c)) end, "Leave on auto for white-on-dark and black-on-light."),
		function(state) return hexToRgb(state.textColor or (state.scheme=="light" and "101418" or "FFFFFF")) end)
	extras.textReset = A:button("Reset text color to auto", function() S:clearTextColor(); win:toast("Text","Automatic contrast restored") end)
	reg("textScale", A:slider("Text Size", 80, 130, S.state.textScale, function(v) put("textScale", v) end,
		"Scales every label in percent."), function(state) return state.textScale end)
	reg("textOutline", A:toggle("Text Outline", S.state.textOutline, function(v) put("textOutline", v) end,
		"Adds a thin halo so text stays readable over glass."))

	local B = win:tab("General")
	B:section("Behavior")
	reg("toggleKey", B:keybind("Toggle Key", S.state.toggleKey, function(v) put("toggleKey", v) end,
		"Hides or shows the main window. Esc cancels capture."))
	reg("scale", B:slider("UI Scale", 70, 130, S.state.scale, function(v) put("scale", v) end, "Overall window size in percent."))
	reg("compact", B:dropdown("Compact Layout", {"auto","on","off"}, S.state.compact, function(v) put("compact", v) end,
		"Auto uses a top tab bar on touch and narrow screens."))
	reg("perfMode", B:toggle("Performance Mode", S.state.perfMode, function(v) put("perfMode", v) end,
		"Forces UI animation, theme effects and blur off; downgrades Liquid Glass."))
	reg("persist", B:toggle("Save Settings", S.state.persist, function(v) put("persist", v) end, "Keep these values between sessions."))

	B:section("Theme Authoring")
	B:button("Export current theme to clipboard", function()
		local src = win:exportTheme(themeLabel(S.state.theme).." Custom")
		if type(setclipboard)=="function" then pcall(function() setclipboard(src) end); win:toast("Theme exported","Paste into themes/yourname.luau")
		else print(src); win:toast("Theme exported","Printed to console") end
	end)
	B:button("Save theme file to workspace", function()
		local src = win:exportTheme(themeLabel(S.state.theme).." Custom")
		local ok = pcall(function()
			if type(writefile)~="function" then error("no filesystem") end
			if type(makefolder)=="function" and type(isfolder)=="function" and not isfolder("RLibrary") then makefolder("RLibrary") end
			writefile("RLibrary/theme-export.luau", src)
		end)
		win:toast(ok and "Saved" or "Unavailable", ok and "RLibrary/theme-export.luau" or "Executor has no writefile")
	end)

	B:section("Window")
	B:button("Recenter all windows", function()
		if type(UI.applyToAll)=="function" then UI.applyToAll(function(inst) if inst.center then inst:center() end end) end
		win:toast("Position","All windows recentered")
	end)
	B:button("Reset everything to defaults", function() S:reset(); win:toast("Reset","All settings restored") end)

	B:section("About")
	local execName = "unknown"
	pcall(function() execName = identifyexecutor() end)
	B:label(("RLibrary %s · Settings %s"):format(tostring(UI.version or "?"), M.version))
	B:label("Executor: "..tostring(execName))
	B:button("Copy diagnostics", function()
		local payload = S:export()
		if type(setclipboard)=="function" then pcall(function() setclipboard(payload) end); win:toast("Diagnostics","JSON copied to clipboard")
		else print(payload); win:toast("Diagnostics","Printed to console") end
	end)
	B:button("Close settings", function() win:hide() end)

	local function rebuildTuning(resolved)
		local list = resolved.themeControls or {}
		tuning.clear()
		tuningHandles = {}
		if #list == 0 then
			tuning.setVisible(false)
			tuningTheme = resolved.themeId
			return
		end
		tuning.setVisible(true)
		tuning.section(themeLabel(resolved.themeId) .. " Tuning")
		for _, c in ipairs(list) do
			local value = resolved.themeValues[c.key]
			local h
			if c.kind == "toggle" then
				h = tuning.toggle(c.label or c.key, value == true, function(v)
					if syncing then return end
					S:setParam(c.key, v)
				end, c.desc)
			else
				h = tuning.slider(c.label or c.key, tonumber(c.min) or 0, tonumber(c.max) or 100,
					value, function(v)
						if syncing then return end
						S:setParam(c.key, v)
					end, c.desc)
			end
			tuningHandles[c.key] = h
		end
		tuning.button("Reset " .. themeLabel(resolved.themeId) .. " tuning", function()
			S:resetParams(resolved.themeId)
			win:toast("Tuning", themeLabel(resolved.themeId) .. " restored to defaults")
		end)
		tuningTheme = resolved.themeId
	end

	local function sync(state, resolved, changedKey)
		if not resolved then return end
		syncing = true

		if tuningTheme ~= resolved.themeId then
			rebuildTuning(resolved)
		else
			for key, h in pairs(tuningHandles) do
				local v = resolved.themeValues[key]
				if v ~= nil and h and h.set then pcall(h.set, v, true) end
			end
		end

		for _, rec in pairs(controls) do
			local value
			if rec.decode then value = rec.decode(state, resolved) else value = state[rec.key] end
			if value ~= nil and rec.handle and rec.handle.set then pcall(rec.handle.set, value, true) end
		end

		local hasFx = resolved.hasFx
		local sup = resolved.superseded or {}
		for _, key in ipairs({"fxEnabled","fxBack","fxMid","fxFront","fxRim"}) do
			if controls[key] then controls[key].handle.setVisible(hasFx) end
		end
		if controls.fxIntensity then controls.fxIntensity.handle.setVisible(hasFx and not sup.fxIntensity) end
		if controls.fxSpeed then controls.fxSpeed.handle.setVisible(hasFx and not sup.fxSpeed) end
		extras.fxNote.Visible = not hasFx
		if controls.glassWarp then controls.glassWarp.handle.setVisible(resolved.showWarp) end
		if controls.uiAlpha then controls.uiAlpha.handle.setVisible(resolved.showAlpha) end
		extras.accentReset.Visible = state.accent ~= nil
		extras.borderReset.Visible = state.strokeC ~= nil
		extras.textReset.Visible = state.textColor ~= nil
		if changedKey=="theme" or changedKey=="scheme" or changedKey=="style" or changedKey=="reset" then
			if win.closePopup then win:closePopup() end
		end
		syncing = false
	end

	local unsubscribe = S:subscribe(sync)
	sync(S.state, S.resolved, "init")
	win:hide()

	local api = {window = win, controls = controls, tuning = tuning}
	function api.wireAll()
		if type(UI.applyToAll)~="function" then return false end
		UI.applyToAll(function(inst)
			if inst == win then return end
			if type(inst.setSettingsHandler)=="function" then inst:setSettingsHandler(function() api.open() end)
			else inst.onSettings = function() api.open() end end
		end)
		return true
	end
	function api.refresh()
		local function choices(key, list)
			local rec = controls[key]
			if rec and rec.handle and rec.handle.setChoices then rec.handle.setChoices(list) end
		end
		choices("theme", labelsFor(S:themeList(), themeLabel))
		choices("style", labelsFor(S:styleList(), styleLabel))
		choices("font", S:fontList())
		tuningTheme = nil
		sync(S.state, S.resolved, "refresh")
	end
	function api.open()
		local ok, err = pcall(api.refresh)
		if not ok then warn("[RLibrary.SettingsWindow] refresh: "..tostring(err)) end
		win:show()
	end
	function api.close() win:hide() end
	function api.toggle() if win.win.Visible then api.close() else api.open() end end
	function api.destroy() if unsubscribe then unsubscribe() end; win:destroy() end

	if config.autoWire ~= false then api.wireAll() end
	return api
end

return M
