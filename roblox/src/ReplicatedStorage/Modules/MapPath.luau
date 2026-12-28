--!strict
-- The enemy road of a chapter, from the web game's grid points, in world space.
-- A map is 25 x 16 tiles; tile (cx, cy) has its centre at origin + ((cx + .5 - 12.5) * CELL, 0, (cy + .5 - 8) * CELL).
local Config = require(script.Parent.Config)

local MapPath = {}
MapPath.__index = MapPath

export type Path = {
	origin: Vector3,
	points: { Vector3 },
	seg: { number }, -- distance at the start of each segment
	len: number,
	cells: { [string]: boolean }, -- tiles the road covers
	blocked: { [string]: boolean }, -- tiles with scenery on them
	chapter: any,
}

local CELL = Config.CELL

function MapPath.cellCenter(origin: Vector3, cx: number, cy: number): Vector3
	return origin + Vector3.new((cx + 0.5 - Config.COLS / 2) * CELL, 0, (cy + 0.5 - Config.ROWS / 2) * CELL)
end

function MapPath.cellAt(origin: Vector3, pos: Vector3): (number, number)
	local rel = pos - origin
	return math.floor(rel.X / CELL + Config.COLS / 2), math.floor(rel.Z / CELL + Config.ROWS / 2)
end

local function key(cx: number, cy: number): string
	return cx .. "," .. cy
end
MapPath.key = key

-- a few tiles near the road get rocks, trees or crates on them (the same every time for a chapter)
local function scenery(ch: any, cells: { [string]: boolean }): { [string]: boolean }
	local blocked = {}
	local seed = 0
	for i = 1, #ch.id do
		seed = (seed * 31 + string.byte(ch.id, i)) % 2147483647
	end
	local rng = Random.new(seed)
	local n = 0
	for _ = 1, 200 do
		if n >= 7 then
			break
		end
		local cx, cy = rng:NextInteger(1, Config.COLS - 2), rng:NextInteger(2, 12)
		local k = key(cx, cy)
		local near = cells[key(cx + 1, cy)] or cells[key(cx - 1, cy)] or cells[key(cx, cy + 1)] or cells[key(cx, cy - 1)]
		if not cells[k] and not blocked[k] and not near then
			blocked[k] = true
			n += 1
		end
	end
	return blocked
end

function MapPath.new(ch: any, origin: Vector3): Path
	local pts = {}
	local cells = {}
	local prev: { number }? = nil
	for _, g in ch.grid do
		table.insert(pts, MapPath.cellCenter(origin, g[1], g[2]))
		if prev then
			local x, y = prev[1], prev[2]
			local dx, dy = math.sign(g[1] - x), math.sign(g[2] - y)
			while x ~= g[1] or y ~= g[2] do
				cells[key(x, y)] = true
				x += dx
				y += dy
			end
			cells[key(x, y)] = true
		end
		prev = g
	end
	local seg = { 0 }
	local len = 0
	for i = 2, #pts do
		len += (pts[i] - pts[i - 1]).Magnitude
		seg[i] = len
	end
	local self = setmetatable({
		origin = origin,
		points = pts,
		seg = seg,
		len = len,
		cells = cells,
		blocked = scenery(ch, cells),
		chapter = ch,
	}, MapPath)
	return (self :: any) :: Path
end

-- position and facing at a distance along the road
function MapPath.at(self: Path, d: number): (Vector3, Vector3)
	local pts, seg = self.points, self.seg
	if d <= 0 then
		return pts[1], (pts[2] - pts[1]).Unit
	end
	for i = 2, #pts do
		if d <= seg[i] or i == #pts then
			local a, b = pts[i - 1], pts[i]
			local l = seg[i] - seg[i - 1]
			local t = l > 0 and math.clamp((d - seg[i - 1]) / l, 0, 1) or 0
			return a:Lerp(b, t), (b - a).Unit
		end
	end
	return pts[#pts], Vector3.new(1, 0, 0)
end

-- tiles inside the playable area that are not road and have no scenery (the web game's canPlace)
function MapPath.canPlace(self: Path, cx: number, cy: number): boolean
	-- written so NaN fails every comparison and is refused
	if not (cx >= 0 and cy >= 1 and cx < Config.COLS and cy < 14) then
		return false
	end
	local k = key(cx, cy)
	return not self.cells[k] and not self.blocked[k]
end

return MapPath
