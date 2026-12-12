-- RLibrary · tools/testmatrix.luau · v1.0.0
-- Step 7: mobile/compact, clamp, minimize→drag→unminimize, glass cleanup,
-- persist, textScale extremes, semua tema, destroy. Jalankan setelah bootstrap.

local HS = game:GetService("HttpService")
local G = (getgenv and getgenv()) or _G
local R = assert(G.RLib, "jalankan tools/bootstrap.luau dulu")

local UI, S, SW, main = R.UI, R.S, R.SW, R.main
local pass, fail = 0, 0
local function check(name, ok, detail)
	if ok then pass += 1; print(("  PASS  %s"):format(name))
	else fail += 1; warn(("  FAIL  %s  %s"):format(name, tostring(detail or ""))) end
end
local function vp() return workspace.CurrentCamera.ViewportSize end
local function glassFolders()
	local n = 0
	for _, c in ipairs(workspace:GetChildren()) do
		if c:GetAttribute("__RLibGlassFolder") then n += 1 end
	end
	return n
end

print("=== RLibrary test matrix · UI " .. tostring(UI.version) .. " ===")

-- 1 compact
main:setCompact(true); main:flush()
check("compact: sidebar hidden", main.side.Visible == false)
check("compact: tab bar shown", main.tabBar.Visible == true)
check("compact: content full width",
	math.abs(main.content.AbsoluteSize.X - main.body.AbsoluteSize.X) < 24,
	main.content.AbsoluteSize.X)

-- 2 pill
main:hide(); task.wait(0.35)
check("pill visible when hidden + compact", main.pill.Visible == true)
main:show(); task.wait(0.35)
check("pill hidden when window shown", main.pill.Visible == false)
main:setCompact(false); main:flush()

-- 3 clamp: lempar window jauh ke luar layar
main.win.Position = UDim2.fromOffset(-6000, -6000)
main:setScale(1)
task.wait(0.05)
local ap = main.win.AbsolutePosition
check("clamp: window pulled back on screen", ap.X > -main.win.AbsoluteSize.X and ap.Y >= 0,
	("x=%d y=%d"):format(ap.X, ap.Y))
main:center()

-- 4 minimize → drag ke atas → unminimize
main:setMinimized(true); task.wait(0.32)
check("minimize: collapsed", main:isMinimized() and main.body.Visible == false)
main.win.Position = UDim2.fromOffset(vp().X / 2, 24)
main:setScale(1); task.wait(0.05)
main:setMinimized(false); task.wait(0.35)
local top = main.win.AbsolutePosition.Y
check("min→drag→unmin: titlebar reachable", top >= 0 and top < vp().Y - 40, ("top=%d"):format(top))
check("unminimize: body restored", main.body.Visible == true and not main:isMinimized())
main:center()

-- 5 grip double tap → center
main.win.Position = UDim2.fromOffset(80, 80)
main:center()
task.wait(0.05)
local c = main.win.AbsolutePosition + main.win.AbsoluteSize / 2
check("center: near viewport middle", math.abs(c.X - vp().X / 2) < 40, ("cx=%d"):format(c.X))

-- 6 glass lifecycle
main:setStyle("liquidglass"); main:flush()
check("glass: folder created", glassFolders() >= 1, glassFolders())
main:setStyle("default"); main:flush()
check("glass: folder removed", glassFolders() == 0, glassFolders())
main:setStyle("transparent"); main:flush()

-- 7 persist
local okSet = main:set("Auto Farm", true)
task.wait(0.45)
local okRead, data = pcall(function() return HS:JSONDecode(readfile("RLibrary/ui-state.json")) end)
check("persist: flag written to disk", okSet and okRead and type(data) == "table" and data["Auto Farm"] == true,
	okRead and "read ok" or "no readfile")
main:set("Auto Farm", false)

-- 8 textScale extremes
main:setTextScale(80); main:flush()
local w80 = main.tabs[1].tabBtn.AbsoluteSize.X
main:setTextScale(130); main:flush()
local w130 = main.tabs[1].tabBtn.AbsoluteSize.X
check("textScale: bar width grows", w130 > w80, ("%d → %d"):format(w80, w130))
main:setTextScale(100); main:flush()

-- 9 semua tema
local bad = {}
for _, id in ipairs(S:themeList()) do
	local ok, err = pcall(function() S:set("theme", id); main:flush() end)
	if not ok then bad[#bad + 1] = id .. ": " .. tostring(err) end
end
check("all themes apply without error", #bad == 0, table.concat(bad, " | "))

-- 10 skema light/dark bolak-balik
local okScheme = pcall(function()
	for _ = 1, 3 do
		S:set("scheme", "light"); main:flush()
		S:set("scheme", "dark"); main:flush()
	end
end)
check("scheme toggle stable", okScheme)

-- 11 fx on/off independen dari motion
S:set("theme", "aquarium"); main:flush()
main:setMotion(false); main:flush()
check("motion off, theme FX still active", main:fxStats().active == true)
main:setMotion(true)
main:setFxEnabled(false); main:flush()
check("FX off, window still animates", main:fxStats().active == false)
main:setFxEnabled(true); main:flush()

-- 12 destroy window sementara
local before = #UI.instances
local tmp = UI.new({guiName = "__rlib_tmp", save = false, showSettings = false})
tmp:tab("X"):label("y")
tmp:flush()
tmp:destroy()
check("destroy: instance removed", #UI.instances == before, ("%d → %d"):format(before, #UI.instances))
check("destroy: not alive", tmp.alive == false)

-- restore
S:set("theme", "aquarium"); S:set("scheme", "dark")
main:setStyle("transparent"); main:setCompact(false); main:setMinimized(false)
main:center(); main:flush()

print(("=== %d PASS · %d FAIL ==="):format(pass, fail))
