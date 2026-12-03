-- RLibrary · settings/SettingsWindow.luau · v1.0.1
-- GUI Settings 2 tab. Real-time via Settings.luau. Tanpa logic state sendiri.
-- Pakai: local SW = SettingsWindow.new{ library = UI, settings = S }

local M = {version = "1.0.1", name = "RLibrary.SettingsWindow"}

local function hexToRgb(hex)
	local ok, c = pcall(Color3.fromHex, tostring(hex or "FFFFFF"):gsub("%s", ""):gsub("^#", ""))
	if not ok or typeof(c) ~= "Color3" then c = Color3.fromRGB(255, 255, 255) end
	return {
		r = math.floor(c.R * 255 + 0.5),
		g = math.floor(c.G * 255 + 0.5),
		b = math.floor(c.B * 255 + 0.5),
		a = 1,
	}
end

local function rgbToHex(v)
	if type(v) ~= "table" then return nil end
	return string.format("%02X%02X%02X",
		math.clamp(math.floor(tonumber(v.r) or 0), 0, 255),
		math.clamp(math.floor(tonumber(v.g) or 0), 0, 255),
		math.clamp(math.floor(tonumber(v.b) or 0), 0, 255))
end

function M.new(config)
	config = config or {}
	local UI = assert(config.library, "SettingsWindow: config.library wajib")
	local S = assert(config.settings, "SettingsWindow: config.settings wajib")

	local win = UI.new({
		title = config.title or "Settings",
		subtitle = config.subtitle or "tampilan & perilaku",
		guiName = config.guiName or "__rlibrary_settings",
		displayOrder = config.displayOrder or 110,
		save = false,
		showSettings = false,
		versionText = config.versionText or ("settings " .. M.version),
	})
	win.onClose = function() win:hide() end
	S:attach(win)

	local controls = {}
	local syncing = false

	local function put(key, value)
		if syncing then return end
		S:set(key, value)
	end

	local function reg(key, handle, decode)
		controls[key] = {handle = handle, decode = decode}
		return handle
	end

	-- ═══════════════ TAB A · TAMPILAN ═══════════════
	local A = win:tab("Tampilan")

	A:section("Skema & Tema")
	reg("scheme", A:dropdown("Skema Warna", {"dark", "light"}, S.state.scheme,
		function(v) put("scheme", v) end))

	reg("theme", A:dropdown("Theme", S:themeList(), S.state.theme,
		function(v) put("theme", v) end))

	reg("accent", A:colorpicker("Warna Aksen", hexToRgb(S.resolved and S.resolved.accentHex),
		function(c) put("accent", rgbToHex(c)) end),
		function(_, resolved) return hexToRgb(resolved.accentHex) end)

	A:button("↺ Aksen dari theme", function()
		S:clearAccent()
		win:toast("Aksen", "Override dihapus, warna theme dipakai")
	end)

	A:section("Gaya")
	reg("style", A:dropdown("Style", S:styleList(), S.state.style,
		function(v) put("style", v) end))

	reg("glassLevel", A:slider("Transparansi Glass", 0, 10, S.state.glassLevel or 5,
		function(v) put("glassLevel", v) end))
	local glassNote = A:label("Glass hanya aktif saat Style = liquidglass.")
	glassNote.Visible = false

	reg("blur", A:toggle("Blur latar", S.state.blur, function(v) put("blur", v) end))
	reg("motion", A:toggle("Animasi", S.state.motion, function(v) put("motion", v) end))
	local perfNote = A:label("Mode performa aktif: blur & animasi mati, liquidglass → transparent.")
	perfNote.Visible = false

	A:section("Bentuk & Garis")
	reg("radius", A:slider("Radius jendela", 0, 24, S.state.radius, function(v) put("radius", v) end))
	reg("btnRadius", A:slider("Radius tombol", 0, 16, S.state.btnRadius, function(v) put("btnRadius", v) end))
	reg("strokeW", A:slider("Tebal garis", 0, 3, S.state.strokeW, function(v) put("strokeW", v) end))
	reg("strokeC", A:colorpicker("Warna garis",
		hexToRgb(S.state.strokeC or (S.resolved and S.resolved.theme.colors.line)),
		function(c) put("strokeC", rgbToHex(c)) end),
		function(state, resolved) return hexToRgb(state.strokeC or resolved.theme.colors.line) end)

	A:button("↺ Warna garis dari theme", function()
		S:clearStrokeColor()
		win:toast("Garis", "Override dihapus")
	end)

	A:section("Teks")
	reg("font", A:dropdown("Font", S:fontList(), S.state.font, function(v) put("font", v) end))

	-- ═══════════════ TAB B · LAINNYA ═══════════════
	local B = win:tab("Lainnya")

	B:section("Perilaku")
	reg("toggleKey", B:keybind("Toggle UI", S.state.toggleKey, function(v) put("toggleKey", v) end))
	reg("scale", B:slider("Skala UI", 0.7, 1.3, S.state.scale, function(v) put("scale", v) end))
	reg("perfMode", B:toggle("Mode performa", S.state.perfMode, function(v) put("perfMode", v) end))
	reg("persist", B:toggle("Simpan pengaturan", S.state.persist, function(v) put("persist", v) end))

	B:section("Jendela")
	B:button("Reset posisi semua window", function()
		if type(UI.applyToAll) == "function" then
			UI.applyToAll(function(inst) if inst.center then inst:center() end end)
		end
		win:toast("Posisi", "Semua window di-center")
	end)
	B:button("Reset semua ke default", function()
		S:reset()
		win:toast("Reset", "Pengaturan kembali ke default")
	end)

	B:section("Info")
	local execName = "unknown"
	pcall(function() execName = identifyexecutor() end)
	B:label(("RLibrary %s · SettingsWindow %s"):format(tostring(UI.version or "?"), M.version))
	B:label("Executor: " .. tostring(execName))
	B:button("Salin diagnostics", function()
		local payload = S:export()
		if type(setclipboard) == "function" then
			pcall(function() setclipboard(payload) end)
			win:toast("Diagnostics", "JSON tersalin ke clipboard")
		else
			print(payload)
			win:toast("Diagnostics", "Clipboard tidak ada — lihat console")
		end
	end)
	B:button("Tutup Settings", function() win:hide() end)

	-- ═══════════════ SYNC BALIK (quiet, anti-loop) ═══════════════
	local function sync(state, resolved, changedKey)
		if not resolved then return end
		syncing = true
		for _, record in pairs(controls) do
			local value
			if record.decode then
				value = record.decode(state, resolved)
			else
				value = state[record.key]
			end
			if value ~= nil and record.handle and record.handle.set then
				pcall(record.handle.set, value, true)
			end
		end
		perfNote.Visible = state.perfMode == true
		glassNote.Visible = (resolved.styleId ~= "liquidglass")
		if changedKey == "theme" or changedKey == "scheme" or changedKey == "reset" then
			if win.popup then win.popup:Destroy(); win.popup = nil end
		end
		syncing = false
	end

	-- simpan key di record supaya sync tidak butuh closure pairs key
	for key, record in pairs(controls) do record.key = key end

	local unsubscribe = S:subscribe(sync)
	sync(S.state, S.resolved, "init")
	win:hide()

	-- ═══════════════ PUBLIC API ═══════════════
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
			local record = controls[key]
			if record and record.handle and record.handle.setChoices then
				record.handle.setChoices(list)
			end
		end
		choices("theme", S:themeList())
		choices("style", S:styleList())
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
