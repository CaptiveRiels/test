-- RLibrary · assets/Assets.luau · v1.0.0
-- Resolves asset:// ids into executor-usable image URLs.
-- PNG/JPG only. SVG must be rasterized first.

local Assets = {}

local PNG_SIG = "\137PNG\r\n\26\n"
local JPG_SIG = "\255\216\255"

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function b64decode(data)
	if type(data) ~= "string" then return nil end
	data = data:gsub("%s", "")
	local out, acc, bits = {}, 0, 0
	for i = 1, #data do
		local ch = data:sub(i, i)
		if ch ~= "=" then
			local pos = B64:find(ch, 1, true)
			if not pos then return nil end
			acc = acc * 64 + (pos - 1)
			bits += 6
			if bits >= 8 then
				bits -= 8
				out[#out + 1] = string.char(math.floor(acc / 2 ^ bits) % 256)
				acc = acc % 2 ^ bits
			end
		end
	end
	if #out == 0 then return nil end
	return table.concat(out)
end

local function isRaster(body)
	if type(body) ~= "string" or #body < 16 then return false end
	return body:sub(1, 8) == PNG_SIG or body:sub(1, 3) == JPG_SIG
end

local function hasFS()
	return type(writefile) == "function" and type(isfile) == "function"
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

local function customAsset(path)
	local fn = getcustomasset or getsynasset
	if type(fn) ~= "function" then return nil end
	local ok, url = pcall(fn, path)
	if ok and type(url) == "string" and url ~= "" then return url end
	return nil
end

local function httpRequest()
	return (syn and syn.request) or http_request or request or (http and http.request)
end

local function passthrough(value)
	if type(value) ~= "string" then return nil end
	if value:match("^rbxassetid://") or value:match("^rbxasset://") or value:match("^rbxthumb://") then
		return value
	end
	return nil
end

function Assets.new(config)
	config = config or {}
	local self = {
		base = config.base or "",
		dir = config.dir or "RLibrary/assets",
		registry = config.registry or {},
		request = config.request or httpRequest(),
		headers = config.headers or {},
		timeout = config.timeout or 15000,
		cache = {},
		report = {},
	}
	if self.base ~= "" and not self.base:match("/$") then self.base ..= "/" end
	if self.dir ~= "" and not self.dir:match("/$") then self.dir ..= "/" end

	local function log(id, status, detail)
		self.report[#self.report + 1] = {id = id, status = status, detail = detail}
	end

	local function store(path, body)
		if not hasFS() then return false end
		if not isRaster(body) then return false end
		ensureFolder(path)
		local ok = pcall(writefile, path, body)
		return ok
	end

	local function cached(path)
		if not hasFS() then return nil end
		local ok, exists = pcall(isfile, path)
		if not ok or not exists then return nil end
		local ok2, body = pcall(readfile, path)
		if not ok2 or not isRaster(body) then return nil end
		return customAsset(path)
	end

	local function download(rel)
		if not self.request then return nil, "no_request" end
		if self.base == "" then return nil, "no_base" end
		local url = self.base .. rel
		local ok, res = pcall(function()
			return self.request({
				Url = url, Method = "GET",
				Headers = self.headers,
				Timeout = self.timeout,
			})
		end)
		if not ok or type(res) ~= "table" then return nil, "request_failed" end
		local status = tonumber(res.StatusCode or res.Status) or 0
		if status < 200 or status >= 300 then return nil, "http_" .. status end
		local body = res.Body or res.body
		if not isRaster(body) then return nil, "not_raster" end
		return body
	end

	function self:resolve(value)
		local direct = passthrough(value)
		if direct then return direct end
		if type(value) ~= "string" then return nil end

		local id = value:match("^asset://([%w_%-]+)$")
		if not id then return nil end
		if self.cache[id] ~= nil then
			return self.cache[id] or nil
		end

		local entry = self.registry[id]
		if type(entry) ~= "table" then
			log(id, "unknown", "not in registry")
			self.cache[id] = false
			return nil
		end

		if entry.assetid then
			local url = "rbxassetid://" .. tostring(entry.assetid)
			self.cache[id] = url
			log(id, "assetid", url)
			return url
		end

		local file = entry.file or (id .. ".png")
		local path = self.dir .. file

		local hit = cached(path)
		if hit then
			self.cache[id] = hit
			log(id, "cache", path)
			return hit
		end

		local body
		if entry.data then
			body = b64decode(entry.data)
			if not isRaster(body) then
				log(id, "bad_base64", "decoded bytes are not PNG/JPG")
				self.cache[id] = false
				return nil
			end
		else
			local err
			body, err = download(file)
			if not body then
				log(id, "download_failed", err)
				self.cache[id] = false
				return nil
			end
		end

		if not store(path, body) then
			log(id, "no_filesystem", "writefile unavailable or write failed")
			self.cache[id] = false
			return nil
		end

		local url = customAsset(path)
		if not url then
			log(id, "no_customasset", "executor lacks getcustomasset/getsynasset")
			self.cache[id] = false
			return nil
		end

		self.cache[id] = url
		log(id, "ready", path)
		return url
	end

	-- Returns a copy of the theme registry with every fx image resolved.
	-- Unresolved images become nil, so UILibrary draws its procedural fallback.
	function self:resolveThemes(themes)
		local out = {}
		for id, def in pairs(themes or {}) do
			local copyDef = {}
			for k, v in pairs(def) do
				if type(v) == "table" then
					local sub = {}
					for k2, v2 in pairs(v) do sub[k2] = v2 end
					copyDef[k] = sub
				else
					copyDef[k] = v
				end
			end
			if type(copyDef.fx) == "table" and type(copyDef.fx.layers) == "table" then
				local layers = {}
				for i, spec in ipairs(copyDef.fx.layers) do
					local layer = {}
					for k, v in pairs(spec) do layer[k] = v end
					if layer.image then
						layer.image = self:resolve(layer.image)
					end
					layers[i] = layer
				end
				copyDef.fx = {layers = layers}
			end
			out[id] = copyDef
		end
		return out
	end

	function self:summary()
		local counts = {}
		for _, row in ipairs(self.report) do
			counts[row.status] = (counts[row.status] or 0) + 1
		end
		return counts
	end

	function self:clearCache()
		table.clear(self.cache)
		table.clear(self.report)
	end

	return self
end

Assets.b64decode = b64decode
Assets.isRaster = isRaster
Assets.customAsset = customAsset

return Assets
