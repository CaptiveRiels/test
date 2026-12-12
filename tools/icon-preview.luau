-- RLibrary · tools/icon-preview.luau
-- Renders every registered icon in a grid so you can see which PNGs exist,
-- which fell back to Generate, and which are missing. Run standalone.

local BASE = "https://raw.githubusercontent.com/CaptiveRiels/test/main"

local function fetchModule(path)
	local src = game:HttpGet(BASE .. "/" .. path, true)
	assert(type(src) == "string" and #src > 20, "fetch failed: " .. path)
	return assert(loadstring(src, "=" .. path))()
end

local UI        = fetchModule("UILibrary.luau")
local Assets    = fetchModule("assets/Assets.luau")
local Generate  = fetchModule("assets/Generate.luau")
local registry  = fetchModule("assets/index.luau")
local themes    = fetchModule("themes/index.luau")

local gen = Generate.new({dir = "RLibrary/assets"})
local A = Assets.new({
	base = BASE, dir = "RLibrary/assets", registry = registry,
	generator = gen, request = (syn and syn.request) or http_request or request,
})

local ids = {}
for id in pairs(registry) do ids[#ids + 1] = id end
table.sort(ids)

local win = UI.new({
	title = "Icon Preview", subtitle = #ids .. " registered",
	themes = themes, theme = "mono", style = "default",
	windowSize = {760, 560},
	resolveAsset = function(s) return A:resolve(s) end,
	save = false, showSettings = false,
})

local tab = win:tab("Icons")
tab:section("Registered assets")

local grid = make or nil
local holder = Instance.new("Frame")
holder.Size = UDim2.new(1, 0, 0, 0)
holder.AutomaticSize = Enum.AutomaticSize.Y
holder.BackgroundTransparency = 1
holder.Parent = tab.page
Instance.new("UIGridLayout", holder).CellSize = UDim2.fromOffset(112, 84)
holder:FindFirstChildWhichIsA("UIGridLayout").CellPadding = UDim2.fromOffset(8, 8)

local ok, missing = 0, {}
for _, id in ipairs(ids) do
	local url = A:resolve("asset://" .. id)
	local cell = Instance.new("Frame")
	cell.BackgroundColor3 = Color3.fromHex("1C1C1F")
	cell.BorderSizePixel = 0
	cell.Parent = holder
	Instance.new("UICorner", cell).CornerRadius = UDim.new(0, 6)

	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0)
	img.Position = UDim2.new(0.5, 0, 0, 10)
	img.Size = UDim2.fromOffset(28, 28)
	img.ScaleType = Enum.ScaleType.Fit
	img.ImageColor3 = Color3.fromHex("00E58A")
	img.Image = url or ""
	img.Parent = cell

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.new(0, 4, 1, -30)
	lbl.Size = UDim2.new(1, -8, 0, 26)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 9
	lbl.TextWrapped = true
	lbl.TextColor3 = Color3.fromHex(url and "D4D4D8" or "FF3B4E")
	lbl.Text = id
	lbl.Parent = cell

	if url then ok += 1 else missing[#missing + 1] = id end
end

print(("icons resolved %d / %d"):format(ok, #ids))
if #missing > 0 then
	print("MISSING (upload these PNGs):")
	for _, id in ipairs(missing) do print("  - " .. registry[id].file) end
end
for _, row in ipairs(gen.report) do
	print(("%-14s %-18s %s"):format(row.id, row.status, tostring(row.detail)))
end
