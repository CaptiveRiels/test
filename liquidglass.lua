-- Clean-room liquid glass: 3D Glass panes positioned to match a GuiObject's screen rect.
-- Original implementation (no external assets/mesh ids). Activate once; tags opt-in via CollectionService "LiquidGlass".
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")

local TAG = "LiquidGlass"
local DEPTH = 2
local PADDING = 0.001
local MESH_TRANSPARENCY = 2
local HIGHLIGHT_FILL = 0.9

local M = {tag = TAG}
M._active = false

local parentFolder = Instance.new("Folder")
parentFolder.Name = "LiquidGlassObjects"
parentFolder.Parent = workspace

local rotationOffset = CFrame.Angles(0, math.rad(-90), 0)

local function makePane()
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.01, 1, 1)
	p.Transparency = MESH_TRANSPARENCY
	p.Material = Enum.Material.Glass
	p.Color = Color3.new(0, 0, 0)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

local function cornerRadius(gui)
	local size = gui.AbsoluteSize
	local corner = gui:FindFirstChildWhichIsA("UICorner")
	local r = corner and (corner.CornerRadius.Offset + corner.CornerRadius.Scale * math.min(size.X, size.Y)) or 0
	return math.clamp(r, 0, math.min(size.X, size.Y) / 2)
end

local function isVisible(gui)
	if not gui or not gui.Parent then return false end
	local cur = gui
	while cur do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return true
end

local function trueBounds(gui)
	local pos, size = gui.AbsolutePosition, gui.AbsoluteSize
	local minX, minY = pos.X, pos.Y
	local maxX, maxY = pos.X + size.X, pos.Y + size.Y
	if gui.AbsoluteRotation == 0 then
		local cur = gui.Parent
		while cur and cur:IsA("GuiObject") do
			if cur.AbsoluteRotation ~= 0 then break end
			if cur.ClipsDescendants then
				local cp, cs = cur.AbsolutePosition, cur.AbsoluteSize
				minX = math.max(minX, cp.X); minY = math.max(minY, cp.Y)
				maxX = math.min(maxX, cp.X + cs.X); maxY = math.min(maxY, cp.Y + cs.Y)
			end
			cur = cur.Parent
		end
	end
	return {Min = Vector2.new(minX, minY), Width = math.max(0, maxX - minX), Height = math.max(0, maxY - minY)}
end

local function absTransparency(gui)
	local cur, opacity = gui, 1
	while cur do
		if cur:IsA("CanvasGroup") then opacity = opacity * (1 - cur.GroupTransparency) end
		cur = cur.Parent
	end
	return math.round((1 - opacity) * 1000) / 1000
end

local function render(gui)
	if not gui:IsDescendantOf(Players.LocalPlayer) then return end
	local name = "LiquidGlass_" .. HttpService:GenerateGUID(false)
	local container = Instance.new("Model")
	container.Name = name
	container.Parent = parentFolder
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.new(0, 0, 0)
	highlight.OutlineTransparency = 1
	highlight.FillTransparency = HIGHLIGHT_FILL
	highlight.Parent = container

	local panes = {}
	local lastSize, lastRadius = Vector2.zero, -1
	local mode = "None"

	local function rebuild()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then return end
		local radius = cornerRadius(gui)
		if size == lastSize and radius == lastRadius then return end
		lastSize, lastRadius = size, radius
		local target = radius <= 0 and "Flat" or "Rounded"
		local fresh = target ~= mode
		if fresh then
			for _, d in pairs(panes) do d.Part:Destroy() end
			table.clear(panes)
			mode = target
		end
		local idx = 1
		local function add(relX, relY, relW, relH, rot, swap)
			if fresh then
				local p = makePane()
				p.Name = "Pane" .. idx
				p.Parent = container
				panes[idx] = {Part = p}
			end
			local d = panes[idx]
			d.RelX = relX; d.RelY = relY; d.RelW = relW; d.RelH = relH
			d.Rot = rot or CFrame.new(); d.Swap = swap == true
			idx = idx + 1
		end
		if radius <= 0 then
			add(0, 0, 1, 1)
		else
			local rx, ry = radius / size.X, radius / size.Y
			local iw, ih = (size.X - 2 * radius) / size.X, (size.Y - 2 * radius) / size.Y
			add(0, 0, iw, ih)
			add(0, -0.5 + ry / 2, iw, ry, CFrame.Angles(0, 0, 0))
			add(0, 0.5 - ry / 2, iw, ry, CFrame.Angles(0, 0, math.rad(180)))
			add(-0.5 + rx / 2, 0, rx, ih, CFrame.Angles(0, 0, math.rad(90)), true)
			add(0.5 - rx / 2, 0, rx, ih, CFrame.Angles(0, 0, math.rad(-90)), true)
			local hx, hy = rx / 2, ry / 2
			add(-0.5 + hx, -0.5 + hy, rx, ry, CFrame.Angles(0, 0, math.rad(90)), true)
			add(0.5 - hx, -0.5 + hy, rx, ry, CFrame.Angles(0, 0, 0))
			add(-0.5 + hx, 0.5 - hy, rx, ry, CFrame.Angles(0, 0, math.rad(180)))
			add(0.5 - hx, 0.5 - hy, rx, ry, CFrame.Angles(0, 0, math.rad(-90)), true)
		end
	end
	rebuild()

	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if not camera then return end
		if gui.AbsoluteSize ~= lastSize then rebuild() end
		if not isVisible(gui) then container.Parent = nil; return end
		local rect = trueBounds(gui)
		local vs = Vector2.new(rect.Width, rect.Height)
		if vs.X <= 0 or vs.Y <= 0 then container.Parent = nil; return end
		container.Parent = parentFolder
		local inset = GuiService:GetGuiInset()
		local csp = rect.Min + vs / 2 + inset
		local function plane(px, py)
			local ray = camera:ViewportPointToRay(px, py)
			local dist = DEPTH / ray.Direction:Dot(camera:GetRenderCFrame().LookVector)
			return ray.Origin + ray.Direction * dist
		end
		local cwp = plane(csp.X, csp.Y)
		local rgt = plane(csp.X + vs.X / 2, csp.Y)
		local lft = plane(csp.X - vs.X / 2, csp.Y)
		local top = plane(csp.X, csp.Y - vs.Y / 2)
		local bot = plane(csp.X, csp.Y + vs.Y / 2)
		local ww, wh = (rgt - lft).Magnitude, (top - bot).Magnitude
		local camCF = camera:GetRenderCFrame()
		local guiRot = CFrame.Angles(0, 0, math.rad(-gui.AbsoluteRotation))
		local at = absTransparency(gui)
		highlight.FillTransparency = HIGHLIGHT_FILL + (1 - HIGHLIGHT_FILL) * at
		for _, d in ipairs(panes) do
			local off = Vector3.new(d.RelX * ww, -d.RelY * wh, 0)
			local ro = guiRot * off
			local wo = (camCF.RightVector * ro.X) + (camCF.UpVector * ro.Y)
			if d.Swap then
				d.Part.Size = Vector3.new(0.01, d.RelW * ww + PADDING, d.RelH * wh + PADDING)
			else
				d.Part.Size = Vector3.new(0.01, d.RelH * wh + PADDING, d.RelW * ww + PADDING)
			end
			d.Part.Transparency = MESH_TRANSPARENCY + (1 - MESH_TRANSPARENCY) * at
			d.Part.CFrame = CFrame.new(cwp + wo) * camCF.Rotation * guiRot * d.Rot * rotationOffset
		end
	end)

	gui.AncestryChanged:Connect(function(_, n)
		if not n then
			container:Destroy()
			RunService:UnbindFromRenderStep(name)
		end
	end)
end

function M.activate()
	if M._active then return M end
	M._active = true
	CollectionService:GetInstanceAddedSignal(TAG):Connect(render)
	for _, v in ipairs(CollectionService:GetTagged(TAG)) do render(v) end
	return M
end

return M