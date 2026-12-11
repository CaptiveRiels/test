-- RLibrary · assets/Generate.luau · v1.2.0
-- Adds full-screen textures: water, caustics (tileable), rays, vignette.

local Generate = {}

local CRC = {}
for n = 0, 255 do
	local c = n
	for _ = 1, 8 do
		if bit32.band(c, 1) == 1 then c = bit32.bxor(0xEDB88320, bit32.rshift(c, 1))
		else c = bit32.rshift(c, 1) end
	end
	CRC[n] = c
end

local function clamp01(v)
	if type(v) ~= "number" or v ~= v then return 0 end
	if v <= 0 then return 0 end
	if v >= 1 then return 1 end
	return v
end
local function byte(v)
	if type(v) ~= "number" or v ~= v then return 0 end
	if v <= 0 then return 0 end
	if v >= 255 then return 255 end
	return math.floor(v)
end
local function pow01(b, e)
	if b <= 0 then return 0 end
	if b >= 1 then return 1 end
	return b ^ e
end
local function crc32(buf)
	local c = 0xFFFFFFFF
	for i = 1, #buf do c = bit32.bxor(CRC[bit32.band(bit32.bxor(c, buf[i]), 0xFF)], bit32.rshift(c, 8)) end
	return bit32.bxor(c, 0xFFFFFFFF)
end
local function adler32(buf)
	local a, b = 1, 0
	for i = 1, #buf do a = (a + buf[i]) % 65521; b = (b + a) % 65521 end
	return bit32.bor(bit32.lshift(b, 16), a)
end
local function push32(o, v)
	o[#o+1] = bit32.band(bit32.rshift(v,24),0xFF)
	o[#o+1] = bit32.band(bit32.rshift(v,16),0xFF)
	o[#o+1] = bit32.band(bit32.rshift(v,8),0xFF)
	o[#o+1] = bit32.band(v,0xFF)
end
local function chunk(o, kind, data)
	push32(o, #data)
	local body = {string.byte(kind, 1, 4)}
	for i = 1, #data do body[#body+1] = data[i] end
	for i = 1, #body do o[#o+1] = body[i] end
	push32(o, crc32(body))
end
local function zlibStore(raw)
	local o = {0x78, 0x01}
	local n, i = #raw, 1
	while i <= n do
		local len = math.min(65535, n - i + 1)
		o[#o+1] = (i + len - 1 >= n) and 1 or 0
		o[#o+1] = bit32.band(len, 0xFF)
		o[#o+1] = bit32.band(bit32.rshift(len,8), 0xFF)
		local nl = bit32.bxor(len, 0xFFFF)
		o[#o+1] = bit32.band(nl, 0xFF)
		o[#o+1] = bit32.band(bit32.rshift(nl,8), 0xFF)
		for j = 0, len-1 do o[#o+1] = raw[i+j] end
		i += len
	end
	push32(o, adler32(raw))
	return o
end
local function bytesToString(buf)
	local parts, batch = {}, {}
	for i = 1, #buf do
		batch[#batch+1] = byte(buf[i])
		if #batch >= 4096 then
			parts[#parts+1] = string.char(table.unpack(batch))
			table.clear(batch)
		end
	end
	if #batch > 0 then parts[#parts+1] = string.char(table.unpack(batch)) end
	return table.concat(parts)
end
local function encodePNG(w, h, alphaAt)
	local raw = {}
	for y = 0, h - 1 do
		raw[#raw+1] = 0
		local ny = (y / math.max(1, h - 1)) * 2 - 1
		for x = 0, w - 1 do
			local nx = (x / math.max(1, w - 1)) * 2 - 1
			local ok, v = pcall(alphaAt, nx, ny)
			raw[#raw+1] = 255; raw[#raw+1] = 255; raw[#raw+1] = 255
			raw[#raw+1] = math.floor((ok and clamp01(v) or 0) * 255 + 0.5)
		end
	end
	local o = {137,80,78,71,13,10,26,10}
	local ih = {}
	push32(ih, w); push32(ih, h)
	ih[#ih+1]=8; ih[#ih+1]=6; ih[#ih+1]=0; ih[#ih+1]=0; ih[#ih+1]=0
	chunk(o, "IHDR", ih); chunk(o, "IDAT", zlibStore(raw)); chunk(o, "IEND", {})
	return bytesToString(o)
end
local function segDist(px,py,ax,ay,bx,by)
	local dx,dy = bx-ax, by-ay
	local l2 = dx*dx+dy*dy
	local t = 0
	if l2 > 0 then t = math.clamp(((px-ax)*dx+(py-ay)*dy)/l2, 0, 1) end
	local cx,cy = ax+t*dx, ay+t*dy
	return math.sqrt((px-cx)^2+(py-cy)^2)
end

local SHAPES = {
	snowflake = {size=64, alpha=function(nx,ny)
		local reach, thick, a = 0.92, 0.048, 0
		for k=0,5 do
			local ang=k*math.pi/3
			local ux,uy=math.cos(ang),math.sin(ang)
			a=math.max(a, 1-segDist(nx,ny,0,0,ux*reach,uy*reach)/thick)
			for _,pos in ipairs({0.44,0.70}) do
				local bx,by=ux*pos*reach,uy*pos*reach
				local bl=0.24*(1-pos*0.45)
				for _,s in ipairs({-1,1}) do
					local ba=ang+s*math.pi/3.4
					a=math.max(a, 1-segDist(nx,ny,bx,by,bx+math.cos(ba)*bl,by+math.sin(ba)*bl)/(thick*0.78))
				end
			end
		end
		return clamp01(math.max(a, 1-math.sqrt(nx*nx+ny*ny)/(thick*1.7)))
	end},
	snowdot = {size=32, alpha=function(nx,ny) return pow01(1-math.sqrt(nx*nx+ny*ny), 2.2) end},
	bokeh = {size=96, alpha=function(nx,ny)
		local r=math.sqrt(nx*nx+ny*ny)
		if r>1 then return 0 end
		return clamp01(math.exp(-((r-0.86)/0.10)^2)*0.50 + (1-r*r)*0.22)
	end},
	ember = {size=24, alpha=function(nx,ny)
		local r=math.sqrt(nx*nx+ny*ny)
		return clamp01(pow01(1-r,1.6)*0.85 + math.max(0,1-r*4)^2*0.6)
	end},
	star = {size=32, alpha=function(nx,ny)
		local r=math.sqrt(nx*nx+ny*ny)
		local core=math.max(0,1-r*3.2)^2
		local h=math.max(0,1-math.abs(ny)*11)*pow01(1-math.abs(nx),2.2)
		local v=math.max(0,1-math.abs(nx)*11)*pow01(1-math.abs(ny),2.2)
		return clamp01(core+h*0.95+v*0.95)
	end},
	bulb = {size=32, alpha=function(nx,ny)
		local d=math.sqrt(nx*nx+(ny-0.14)^2)
		local body=math.clamp((0.62-d)/0.10,0,1)*0.55
		local core=math.clamp((0.26-d)/0.16,0,1)
		local cap=(math.abs(nx)<0.21 and ny>-0.96 and ny<-0.50) and 0.85 or 0
		return clamp01(math.max(body,core,cap))
	end},
	petal = {size=48, alpha=function(nx,ny)
		local qx,qy=nx*1.15,(ny+0.10)*0.86
		local r=math.sqrt(qx*qx+qy*qy)
		local notch=math.max(0,1-math.abs(nx)*5)*math.max(0,(ny+0.55)*2.2)
		return clamp01(pow01(1-r,1.3)-notch*0.9)
	end},
	leaf = {size=48, alpha=function(nx,ny)
		local rx,ry=nx*0.80+ny*0.30, ny*1.35-nx*0.18
		local r=math.sqrt(rx*rx+ry*ry)
		return clamp01(pow01(1-r,1.1)+math.max(0,1-math.abs(rx)*14)*0.35)
	end},
	fish = {w=64,h=40, alpha=function(nx,ny)
		local bx,by=(nx+0.18)/0.60, ny/0.52
		local a=(bx*bx+by*by)<=1 and 1 or 0
		if nx>0.34 and nx<0.99 then
			local t=(nx-0.34)/0.65
			if math.abs(ny)<=0.12+t*0.62 then a=1 end
		end
		if nx>-0.42 and nx<0.10 then
			local t=1-math.abs((nx+0.16)/0.26)
			if t>0 then
				local m=math.abs(ny)
				if m>0.46 and m<0.52+0.40*t then a=1 end
			end
		end
		local ex,ey=nx+0.60, ny
		if (ex*ex+ey*ey*2.2)<0.012 then a=0 end
		return a
	end},
	bubble = {size=48, alpha=function(nx,ny)
		local r=math.sqrt(nx*nx+ny*ny)
		if r>1 then return 0 end
		local rim=math.exp(-((r-0.86)/0.11)^2)*0.95
		local sheen=math.max(0,1-math.sqrt((nx+0.34)^2+(ny+0.34)^2)*3.2)*0.85
		return clamp01(rim+sheen+(1-r)*0.05)
	end},
	kelp = {w=32,h=128, alpha=function(nx,ny)
		local t=(ny+1)/2
		local center=math.sin(t*5.0)*0.35*(1-t)
		local half=0.30*(0.35+0.65*t)
		local d=math.abs(nx-center)
		if d>half then return 0 end
		return clamp01(1-(d/half)^2*0.35)
	end},

	-- ═══ full-screen textures ═══
	water = {w=64,h=256, alpha=function(nx,ny)
		local t=(ny+1)/2
		local surface=pow01(1-t,1.5)*0.9
		local band=math.sin(t*math.pi*7)*0.05
		local grain=math.sin(nx*41.0+t*17.0)*0.02
		return clamp01(surface+band+grain)
	end},
	caustics = {w=128,h=128, alpha=function(nx,ny)
		local x,y = nx*math.pi*4, ny*math.pi*4
		local v = math.sin(x + 1.2*math.sin(y)) + math.sin(y + 1.2*math.sin(x)) + math.sin(x+y)
		v = v/3
		local ridge = math.max(0, 1 - math.abs(v)*3.0)
		return clamp01(ridge^1.7)
	end},
	rays = {w=128,h=256, alpha=function(nx,ny)
		local u = nx*0.85 + ny*0.38
		local sum = 0
		for _,f in ipairs({3,5,8}) do
			sum += math.max(0, math.sin(u*math.pi*f))^5
		end
		local fade = clamp01(1 - ((ny+1)/2)*1.15)
		return clamp01(sum*0.42*fade)
	end},
	vignette = {size=128, alpha=function(nx,ny)
		local r = math.max(math.abs(nx), math.abs(ny))
		return clamp01(pow01((r-0.55)/0.45, 1.8))
	end},
}

local function ensureFolder(path)
	if type(makefolder)~="function" or type(isfolder)~="function" then return end
	local dir=path:match("^(.*)/[^/]+$")
	if not dir or dir=="" then return end
	local acc=""
	for seg in dir:gmatch("[^/]+") do
		acc=(acc=="") and seg or (acc.."/"..seg)
		if not isfolder(acc) then pcall(makefolder,acc) end
	end
end

function Generate.new(config)
	config = config or {}
	local self = {
		dir = config.dir or "RLibrary/assets",
		prefix = config.prefix or "gen_",
		shapes = config.shapes or SHAPES,
		scale = config.scale or 1,
		report = {},
	}
	if self.dir ~= "" and not self.dir:match("/$") then self.dir ..= "/" end
	local function log(id,status,detail) self.report[#self.report+1]={id=id,status=status,detail=detail} end

	function self:has(b) return self.shapes[tostring(b):match("^([^%.]+)")] ~= nil end
	function self:pathFor(b) return self.dir..self.prefix..tostring(b) end

	function self:ensure(basename)
		local id = tostring(basename):match("^([^%.]+)")
		local shape = self.shapes[id]
		if not shape then log(id,"no_shape",basename); return nil end
		if type(writefile)~="function" or type(isfile)~="function" then
			log(id,"no_filesystem","writefile/isfile unavailable"); return nil
		end
		local path = self:pathFor(basename)
		local ok, exists = pcall(isfile, path)
		if ok and exists then
			local okR, body = pcall(readfile, path)
			if okR and type(body)=="string" and body:sub(1,8)=="\137PNG\r\n\26\n" then
				log(id,"generated_cache",path); return path
			end
			pcall(function() if type(delfile)=="function" then delfile(path) end end)
		end
		local w = math.max(8, math.floor((shape.w or shape.size or 32)*self.scale+0.5))
		local h = math.max(8, math.floor((shape.h or shape.size or 32)*self.scale+0.5))
		local okE, body = pcall(encodePNG, w, h, shape.alpha)
		if not okE or type(body)~="string" or #body<32 then log(id,"encode_failed",tostring(body)); return nil end
		ensureFolder(path)
		if not pcall(writefile, path, body) then log(id,"write_failed",path); return nil end
		log(id,"generated",path.." ("..w.."x"..h..", "..#body.."B)")
		return path
	end

	function self:invalidate()
		if type(delfile)~="function" or type(isfile)~="function" then return 0 end
		local n=0
		for name in pairs(self.shapes) do
			local p=self:pathFor(name..".png")
			local ok,ex=pcall(isfile,p)
			if ok and ex and pcall(delfile,p) then n+=1 end
		end
		table.clear(self.report)
		return n
	end

	return self
end

Generate.SHAPES = SHAPES
Generate.encodePNG = encodePNG
return Generate
