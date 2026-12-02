-- ═══════════════════════════════════════════
-- Cubs Loader (entry point loadstring)
-- ═══════════════════════════════════════════
if getgenv and getgenv().CubsLoader then return end
if getgenv then getgenv().CubsLoader = true end

-- SATU-SATUNYA tempat ganti URL repo saat rebrand nanti
local RAW = "https://raw.githubusercontent.com/CaptiveRiels/CubsHub/main/"

local function fetchMany(paths)
    local results = {}
    local remaining = #paths
    for _, path in ipairs(paths) do
        task.spawn(function()
            local ok, src = pcall(function() return game:HttpGet(RAW .. path, true) end)
            results[path] = { ok = ok, src = src }
            remaining = remaining - 1
        end)
    end
    while remaining > 0 do task.wait() end
    return results
end

local function compileModule(path, fetched)
    if not fetched.ok or not fetched.src or #fetched.src < 2 then
        error("[Cubs] Gagal fetch module: " .. path)
    end
    local fn, err = loadstring(fetched.src, "=" .. path)
    if not fn then error("[Cubs] Compile error " .. path .. ": " .. tostring(err)) end
    return fn
end

-- Module boleh return table langsung (config) ATAU factory function(CTX, UI).
-- Helper ini menangani keduanya supaya tidak salah panggil.
local function loadModule(path, fetched, ...)
    local chunk = compileModule(path, fetched)
    local result = chunk()
    if type(result) == "function" then
        return result(...)
    end
    return result
end

local okMain, errMain = pcall(function()
    local CTX = {
        Raw = RAW,
        Services = {
            Players = game:GetService("Players"),
            TeleportService = game:GetService("TeleportService"),
            TweenService = game:GetService("TweenService"),
            Http = game:GetService("HttpService"),
        },
    }

    local shell = fetchMany({
        "src/core/config.lua",
        "src/core/liquidglass.lua",
        "src/core/ui/kit.lua",
        "src/core/ui/page_loading.lua",
    })
    CTX.Config = loadModule("src/core/config.lua", shell["src/core/config.lua"])
    local okLG, LG = pcall(loadModule, "src/core/liquidglass.lua", shell["src/core/liquidglass.lua"])
    if okLG and type(LG) == "table" and type(LG.activate) == "function" then pcall(LG.activate) end
    local UI = loadModule("src/core/ui/kit.lua", shell["src/core/ui/kit.lua"], CTX)
    CTX.UI = UI
    local PageLoad = loadModule("src/core/ui/page_loading.lua", shell["src/core/ui/page_loading.lua"], CTX, UI)
    UI.Show("Loading")

    local modules = fetchMany({
        "src/core/keysystem.lua",
        "src/core/router.lua",
        "src/core/functioncheck.lua",
        "src/core/ui/page_key.lua",
        "src/core/ui/page_games.lua",
        "src/games/index.lua",
    })

    local PageKey, PageGames
    local okModules, errModules = pcall(function()
        CTX.Key = loadModule("src/core/keysystem.lua", modules["src/core/keysystem.lua"], CTX)
        CTX.Router = loadModule("src/core/router.lua", modules["src/core/router.lua"], CTX)
        CTX.FuncCheck = loadModule("src/core/functioncheck.lua", modules["src/core/functioncheck.lua"], CTX)
        PageKey = loadModule("src/core/ui/page_key.lua", modules["src/core/ui/page_key.lua"], CTX, UI)
        PageGames = loadModule("src/core/ui/page_games.lua", modules["src/core/ui/page_games.lua"], CTX, UI)
        compileModule("src/games/index.lua", modules["src/games/index.lua"])
    end)
    if not okModules then
        PageLoad.SetStatus("Gagal memuat modul: " .. tostring(errModules), "bad")
        return
    end

    local function runScriptBody(body)
        local fn, err = loadstring(body, "=CubsScript")
        if not fn then
            UI.Show("Loading")
            PageLoad.SetStatus("Compile error script: " .. tostring(err), "bad")
            return
        end
        task.spawn(function()
            local result = fn()
            if type(result) == "table" and type(result.Load) == "function" then
                result.Load()
            end
        end)
        task.delay(0.4, function() pcall(function() UI.Destroy() end) end)
    end

    local function askKey(scriptPath)
        local validating = false
        UI.Show("Key")
        PageKey.SetOnSubmit(function(keyText)
            if validating then return end
            validating = true
            PageKey.SetStatus("Memvalidasi key...", "dim")
            task.spawn(function()
                local ok, data = CTX.Key.validate(keyText, scriptPath)
                if ok then
                    CTX.Key.save(keyText)
                    PageKey.SetStatus("✓ Key valid! Menjalankan script...", "ok")
                    task.wait(0.3)
                    runScriptBody(data.body)
                else
                    PageKey.SetBusy(false)
                    PageKey.SetStatus("✕ " .. tostring(data), "bad")
                end
                validating = false
            end)
        end)
    end

    task.spawn(function()
        local criticalOk = CTX.FuncCheck.scan(PageLoad)
        if not criticalOk then
            PageLoad.SetStatus("Executor tidak didukung (critical function hilang)", "bad")
            return
        end

        PageLoad.SetStatus("Mengecek game...", "dim")
        local index = CTX.Router.loadIndex(modules["src/games/index.lua"].src)
        if not index then
            PageLoad.SetStatus("Gagal memuat daftar game", "bad")
            return
        end

        local gameMeta, mode = CTX.Router.findGame(index)
        if not gameMeta then
            UI.Show("Games")
            for _, g in pairs(index) do
                if type(g) == "table" and g.Name then
                    PageGames.AddGame(g)
                end
            end
            return
        end

        local scriptPath = gameMeta.Scripts and gameMeta.Scripts[mode]
        if not scriptPath then
            PageLoad.SetStatus("Script mode '" .. tostring(mode) .. "' tidak ditemukan", "bad")
            return
        end

        PageLoad.SetStatus("Didukung: " .. gameMeta.Name .. " (" .. mode .. ")", "ok")

        -- coba key tersimpan dulu (skip halaman key kalau masih valid)
        local saved = CTX.Key.loadSaved()
        if saved then
            local ok, data = CTX.Key.validate(saved, scriptPath)
            if ok then
                runScriptBody(data.body)
                return
            end
            if data == "expired" or data == "invalid_key" or data == "revoked_shared" then
                CTX.Key.clear()
            end
        end

        askKey(scriptPath)
    end)
end)

if not okMain then
    if getgenv then getgenv().CubsLoader = nil end
    warn("[Cubs] Loader error: " .. tostring(errMain))
end
