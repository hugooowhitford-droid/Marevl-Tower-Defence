--!strict
-- Colour helpers shared by the builders and the UI.
local Color = {}

local cache: { [string]: Color3 } = {}

function Color.hex(h: string | Color3 | nil, fallback: Color3?): Color3
	if typeof(h) == "Color3" then
		return h
	end
	if type(h) ~= "string" then
		return fallback or Color3.new(1, 0, 1)
	end
	local c = cache[h]
	if c then
		return c
	end
	local s = h:gsub("#", "")
	if #s ~= 6 then
		return fallback or Color3.new(1, 0, 1)
	end
	local r, g, b = tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)
	c = Color3.fromRGB(r or 0, g or 0, b or 0)
	cache[h] = c
	return c
end

-- amount > 0 lightens towards white, < 0 darkens towards black
function Color.shade(c: Color3, amount: number): Color3
	if amount >= 0 then
		return c:Lerp(Color3.new(1, 1, 1), amount)
	end
	return c:Lerp(Color3.new(0, 0, 0), -amount)
end

function Color.mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, t)
end

function Color.lum(c: Color3): number
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

-- a readable text colour for a background
function Color.ink(c: Color3): Color3
	return if Color.lum(c) > 0.6 then Color3.fromRGB(25, 25, 35) else Color3.new(1, 1, 1)
end

function Color.seq(a: Color3, b: Color3?): ColorSequence
	return ColorSequence.new(a, b or a)
end

return Color
