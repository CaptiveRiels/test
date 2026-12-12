-- RLibrary · tools/bootstrap.luau · v1.0.0
-- Self-contained. Paste ini apa adanya; tidak perlu tahu URL repo.
-- Menemukan base yang valid, memuat semua modul, membangun window + Settings.
-- Override manual: getgenv().__RLIB_BASE = "https://raw.githubusercontent.com/OWNER/REPO/main/"

local HttpService = game:GetService("HttpService")
local req = (syn and syn.request) or http_request or request or (http and http.request)

local G = (getgenv and getgenv()) or _G

local OWNERS = G.__RLIB_OWNERS or {"CaptiveRiels"}
local REPOS  = G.__RLIB_REPOS  or {"test", "RLibrary", "rlibrary", "CubsHub", "cubshub"}
local BRANCH = G.__RLIB_BRANCHES or {"main", "master"}
local PROBE  = "UILibrary.luau"

local function hosts(owner, repo, branch)
	return {
		("https://raw.githubusercontent.com/%s/%s/%s/"):format(owner, repo, branch),
		("https://cdn.jsdelivr.net/gh/%s/%s@%s/"):format(owner, repo, branch),
	}
end

local function rawGet(url)
	if req then
		local ok, res = pcall(function()
			return req({Url = url, Method = "GET", Headers = {["User-Agent"] = "RLibrary"}})
		end)
		if ok and type(res) == "table" then
			return res.Body or res.body, tonumber(res.StatusCode or res.Status) or 0
		end
	end
	local ok, body = pcall(function() return game:HttpGet(url, true) end)
	if ok then return body, 200 end
	return nil, 0
end

local function looksLikeLua(src)
	if type(src) ~= "string" or #src < 200 then return false, "too short / not text" end
	local head = src:sub(1, 300):lower()
	if head:find("<!doctype", 1, true) or head:find("<html", 1, true) then return false, "html page" end
	if src:find("404: Not Found", 1, true) then return false, "404 body" end
	if not src:find("RLibrary", 1, true) then return false, "no RLibrary marker" end
	return true
end

local attempts = {}

local function tryBase(base)
	local url = base .. PROBE
	local src, status = rawGet(url)
	local okShape, why = looksLikeLua(src)
	local row = {base = base, status = status, bytes = type(src) == "string" and #src or 0, ok = false, why = why}
	if okShape then
		local fn, err = loadstring(src, "=UILibrary.luau")
		if fn then
			local okRun, mod = pcall(fn)
			if okRun and type(mod) == "table" and type(mod.new) == "function" then
				row.ok = true
				row.why = "valid"
				row.module = mod
			else
				row.why = "ran but not a RLibrary module"
			end
		else
			row.why = "compile: " .. tostring(err):sub(1, 90)
		end
	end
	attempts[#attempts + 1] = row
	return row
end

local resolvedBase, UIModule

if type(G.__RLIB_BASE) == "string" and G.__RLIB_BASE ~= "" then
	local base = G.__RLIB_BASE
	if not base:match("/$") then base ..= "/" end
	local row = tryBase(base)
	if row.ok then resolvedBase, UIModule = base, row.module end
end

if not resolvedBase then
	for _, owner in ipairs(OWNERS) do
		for _, repo in ipairs(REPOS) do
			for _, branch in ipairs(BRANCH) do
				for _, base in ipairs(hosts(owner, repo, branch)) do
					local row = tryBase(base)
					if row.ok then
						resolvedBase, UIModule = base, row.module
						break
					end
				end
				if resolvedBase then break end
			end
			if resolvedBase then break end
		end
		if resolvedBase then break end
	end
end

if not resolvedBase then
	warn("[RLibrary] tidak menemukan base yang valid. Percobaan:")
	for _, r in ipairs(attempts) do
		warn(("  %-72s status=%s bytes=%d  %s"):format(r.base, tostring(r.status), r.bytes, tostring(r.why)))
	end
	error("RLibrary bootstrap gagal — set getgenv().__RLIB_BASE manual, atau perbaiki nama repo/branch.")
end

G.__RLIB_BASE = resolvedBase
print("[RLibrary] base:", resolvedBase)

local cache = {}
local function fetchText(path)
	if cache[path] then return cache[path] end
	local src, status = rawGet(resolvedBase .. path)
	local okShape, why = looksLikeLua(src)
	if not okShape then
		error(("fetch failed: %s (status=%s, %s)"):format(path, tostring(status), tostring(why)))
	end
	cache[path] = src
	return src
end

local function fetchModule(path)
	local src = fetchText(path)
	local fn, err = loadstring(src, "=" .. path)
	assert(fn, "compile failed: " .. path .. " — " .. tostring(err))
	local ok, mod = pcall(fn)
	assert(ok, "run failed: " .. path .. " — " .. tostring(mod))
	return mod
end

local UI             = UIModule
local Settings       = fetchModule("settings/Settings.luau")
local SettingsWindow = fetchModule("settings/SettingsWindow.luau")
local Assets         = fetchModule("assets/Assets.luau")
local Generate       = fetchModule("assets/Generate.luau")
local assetRegistry  = fetchModule("assets/index.luau")
local themes         = fetchModule("themes/index.luau")
local styles         = fetchModule("styles/index.luau")

-- tema standalone opsional: kalau ada, timpa entri index
for _, extra in ipairs({"aquarium", "nebula", "christmas"}) do
	local ok, def = pcall(fetchModule, "themes/" .. extra .. ".luau")
	if ok and type(def) == "table" then themes[extra] = def end
end

local gen = Generate.new({dir = "RLibrary/assets"})
local A = Assets.new({
	base = resolvedBase, dir = "RLibrary/assets", registry = assetRegistry,
	generator = gen, request = req,
})
themes = A:resolveThemes(themes)

local main = UI.new({
	title = "CubsHub", subtitle = "public test",
	themes = themes, theme = "aquarium", style = "transparent",
	resolveAsset = function(s) return A:resolve(s) end,
	save = true, file = "RLibrary/ui-state.json",
})

local t = main:tab("Main", {icon = "asset://gamepad"})
t:section("Farm", {icon = "asset://zap"})
t:toggle("Auto Farm", false, function(v) print("farm", v) end, "Runs the farming loop.")
t:slider("Speed", 0, 100, 30, nil, "Movement multiplier.")
t:dropdown("Mode", {"Safe", "Fast"}, "Safe", nil, "Select a preset.")
t:button("Teleport", function() print("tp") end, {icon = "asset://rocket"})

local u = main:tab("Visuals", {icon = "asset://eye"})
u:section("ESP", {icon = "asset://target"})
u:toggle("Players", false, nil, "Highlight players.")
u:colorpicker("Color", {r = 0, g = 213, b = 255}, nil, "Pick a highlight color.")

local k = main:tab("Keys", {icon = "asset://key"})
k:section("Access", {icon = "asset://shield"})
k:input("Key", "paste key here", nil, "24h, HWID locked.")
k:button("Validate", function() print("validate") end, {icon = "asset://check"})

local S  = Settings.new({library = UI, themes = themes, styles = styles})
local SW = SettingsWindow.new({library = UI, settings = S})
S:attach(main)

if S:get("perfMode") then S:set("perfMode", false) end
if not S:get("fxEnabled") then S:set("fxEnabled", true) end

G.RLib = {
	UI = UI, S = S, SW = SW, main = main, A = A, gen = gen,
	base = resolvedBase, fetchModule = fetchModule, fetchText = fetchText,
	themes = themes, styles = styles, attempts = attempts,
}

print(("[RLibrary] UI %s · Settings %s · SW %s"):format(
	tostring(UI.version), tostring(Settings.version), tostring(SettingsWindow.version)))
print("[RLibrary] themes:", table.concat(S:themeList(), ", "))
main:openSettings()
