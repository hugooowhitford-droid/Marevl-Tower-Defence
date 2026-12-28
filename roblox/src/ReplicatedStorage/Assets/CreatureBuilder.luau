--!strict
-- Builds the Gloom enemies and the chapter bosses from the web game as animated 3D creatures.
-- Same rig as the heroes (bones joined by Motor6Ds, visible parts welded on), so the Animator drives them too.

local Color = require(script.Parent.Parent.Modules.Color)

local CreatureBuilder = {}

local M = Enum.Material
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad

type B = {
	model: Model,
	bones: { [string]: BasePart },
	s: number,
	q: number,
	count: number,
}

----------------------------------------------------------------------------------------------------
-- primitives
----------------------------------------------------------------------------------------------------
local function setup(p: BasePart)
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

local function attach(b: B, bone: string, p: BasePart)
	p.Parent = b.model
	local w = Instance.new("WeldConstraint")
	w.Part0 = b.bones[bone]
	w.Part1 = p
	w.Parent = p
	b.count += 1
end

local function part(b: B, bone: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	setup(p)
	p.Size = V3(math.max(size.X, 0.03), math.max(size.Y, 0.03), math.max(size.Z, 0.03))
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.CastShadow = size.X * size.Y * size.Z > 0.3
	if shape then
		p.Shape = shape
	end
	attach(b, bone, p)
	return p
end

local function ell(b: B, bone: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?): Part
	local p = part(b, bone, cf, size, color, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function ball(b: B, bone: string, pos: Vector3, d: number, color: Color3, mat: Enum.Material?): Part
	return part(b, bone, CF(pos), V3(d, d, d), color, mat, Enum.PartType.Ball)
end

local function cyl(b: B, bone: string, a: Vector3, c: Vector3, d: number, color: Color3, mat: Enum.Material?): Part
	local cf = CFrame.lookAt((a + c) / 2, c + V3(1e-4, 0, 1e-4)) * ANG(0, math.pi / 2, 0)
	return part(b, bone, cf, V3((c - a).Magnitude, d, d), color, mat, Enum.PartType.Cylinder)
end

local function wedge(b: B, bone: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?): WedgePart
	local p = Instance.new("WedgePart")
	setup(p)
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.CastShadow = false
	attach(b, bone, p)
	return p
end

local function glow(p: BasePart, c: Color3): BasePart
	p.Material = M.Neon
	p.Color = c
	p.CastShadow = false
	return p
end

local function capsule(b: B, bone: string, a: Vector3, c: Vector3, d: number, color: Color3, mat: Enum.Material?)
	cyl(b, bone, a, c, d, color, mat)
	ball(b, bone, a, d, color, mat)
	ball(b, bone, c, d, color, mat)
end

local function bone(b: B, name: string, pos: Vector3, parent: string?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = V3(0.2, 0.2, 0.2)
	p.CFrame = CF(pos)
	p.Transparency = 1
	setup(p)
	p.Parent = b.model
	b.bones[name] = p
	if parent then
		local pb = b.bones[parent]
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = pb
		m.Part1 = p
		m.C0 = pb.CFrame:ToObjectSpace(CF(pos))
		m.Parent = p
	end
end

local function light(b: B, at: string, c: Color3, range: number)
	if b.q < 2 then
		return
	end
	local l = Instance.new("PointLight")
	l.Color = c
	l.Range = range
	l.Brightness = 1.5
	l.Shadows = false
	l.Parent = b.bones[at]
end

----------------------------------------------------------------------------------------------------
-- a generic biped skeleton for creatures
----------------------------------------------------------------------------------------------------
type Rig = { hip: number, waist: number, shoulder: number, neck: number, sw: number, hx: number, knee: number, ankle: number, elbow: number, wrist: number }

local function biped(b: B, legLen: number, torso: number, sw: number, hx: number, armLen: number): Rig
	local s = b.s
	local ankle = 0.25 * s
	local knee = ankle + legLen * 0.5 * s
	local hip = knee + legLen * 0.5 * s
	local waist = hip + 0.15 * s
	local shoulder = waist + torso * s
	local neck = shoulder + 0.05 * s
	local elbow = shoulder - armLen * 0.5 * s
	local wrist = elbow - armLen * 0.5 * s
	local r: Rig = { hip = hip, waist = waist, shoulder = shoulder, neck = neck, sw = sw * s, hx = hx * s, knee = knee, ankle = ankle, elbow = elbow, wrist = wrist }
	bone(b, "Pelvis", V3(0, hip, 0), "Root")
	bone(b, "Chest", V3(0, waist, 0), "Pelvis")
	bone(b, "Head", V3(0, neck, 0), "Chest")
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		bone(b, "UpperArm" .. n, V3(side * r.sw, shoulder - 0.05 * s, 0), "Chest")
		bone(b, "Forearm" .. n, V3(side * (r.sw + 0.05 * s), elbow, 0), "UpperArm" .. n)
		bone(b, "Hand" .. n, V3(side * (r.sw + 0.08 * s), wrist, 0), "Forearm" .. n)
		bone(b, "Thigh" .. n, V3(side * r.hx, hip, 0), "Pelvis")
		bone(b, "Shin" .. n, V3(side * r.hx, knee, 0), "Thigh" .. n)
		bone(b, "Foot" .. n, V3(side * r.hx, ankle, 0), "Shin" .. n)
	end
	return r
end

local function limbs(b: B, r: Rig, armD: number, legD: number, c: Color3, mat: Enum.Material?, claws: Color3?)
	local s = b.s
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		local sh = V3(side * r.sw, r.shoulder - 0.05 * s, 0)
		local el = V3(side * (r.sw + 0.05 * s), r.elbow, 0)
		local wr = V3(side * (r.sw + 0.08 * s), r.wrist, 0)
		capsule(b, "UpperArm" .. n, sh, el, armD * s, c, mat)
		capsule(b, "Forearm" .. n, el, wr, armD * 0.9 * s, c, mat)
		ell(b, "Hand" .. n, CF(wr + V3(0, -0.12 * s, -0.04 * s)), V3(armD * 1.3, armD * 1.4, armD * 1.4) * s, Color.shade(c, -0.08), mat)
		if claws then
			for i = -1, 1 do
				cyl(b, "Hand" .. n, wr + V3(0, -0.25 * s, -0.05 * s + i * 0.08 * s), wr + V3(0, -0.45 * s, -0.18 * s + i * 0.1 * s), 0.06 * s, claws)
			end
		end
		local hp = V3(side * r.hx, r.hip, 0)
		local kn = V3(side * r.hx, r.knee, 0)
		local an = V3(side * r.hx, r.ankle, 0)
		capsule(b, "Thigh" .. n, hp, kn, legD * s, c, mat)
		capsule(b, "Shin" .. n, kn, an, legD * 0.85 * s, c, mat)
		ell(b, "Foot" .. n, CF(an + V3(0, -0.1 * s, -0.18 * s)), V3(legD * 1.3, legD * 0.8, legD * 2.0) * s, Color.shade(c, -0.15), mat)
	end
end

local function eyesOn(b: B, bn: string, center: Vector3, spread: number, d: number, c: Color3, n: number?)
	local count = n or 2
	for i = 1, count do
		local x = (count == 1) and 0 or ((i - 1) / (count - 1) - 0.5) * 2 * spread
		local e = ball(b, bn, center + V3(x, (count > 2 and (i % 2) * d * 0.6 or 0), 0), d, c)
		glow(e, c)
		if b.q >= 2 then
			ball(b, bn, center + V3(x, (count > 2 and (i % 2) * d * 0.6 or 0), -d * 0.35), d * 0.4, Color3.fromRGB(20, 10, 25))
		end
	end
end

----------------------------------------------------------------------------------------------------
-- the Gloom
----------------------------------------------------------------------------------------------------
local BUILD: { [string]: (b: B, c: Color3, o: { [string]: any }) -> (number, string) } = {}

-- Gloomling: a little imp with a big head, horns and glowing eyes
BUILD.normal = function(b, c)
	local s = b.s
	local r = biped(b, 1.1, 0.9, 0.45, 0.25, 0.9)
	ell(b, "Pelvis", CF(0, r.hip + 0.05 * s, 0), V3(0.95, 0.7, 0.8) * s, Color.shade(c, -0.15))
	ell(b, "Chest", CF(0, r.waist + 0.45 * s, 0), V3(1.15, 1.05, 0.95) * s, c)
	ell(b, "Chest", CF(0, r.waist + 0.4 * s, -0.25 * s), V3(0.7, 0.7, 0.5) * s, Color.shade(c, 0.25))
	local hc = V3(0, r.neck + 0.65 * s, -0.05 * s)
	ell(b, "Head", CF(hc), V3(1.35, 1.2, 1.2) * s, c)
	eyesOn(b, "Head", hc + V3(0, 0.08 * s, -0.55 * s), 0.25 * s, 0.32 * s, Color3.fromRGB(255, 230, 80))
	ell(b, "Head", CF(hc + V3(0, -0.3 * s, -0.5 * s)), V3(0.5, 0.12, 0.1) * s, Color3.fromRGB(40, 20, 30))
	for _, side in { -1, 1 } do
		wedge(b, "Head", CF(hc + V3(side * 0.42 * s, 0.6 * s, 0)) * ANG(0, 0, side * rad(-20)) * ANG(0, math.pi / 2, 0), V3(0.14, 0.5, 0.25) * s, Color.shade(c, -0.45))
		wedge(b, "Head", CF(hc + V3(side * 0.66 * s, 0.05 * s, 0.05 * s)) * ANG(0, 0, side * rad(-70)) * ANG(0, math.pi / 2, 0), V3(0.1, 0.4, 0.3) * s, c)
	end
	limbs(b, r, 0.28, 0.32, c, nil, Color.shade(c, -0.5))
	bone(b, "Tail", V3(0, r.hip, 0.3 * s), "Pelvis")
	capsule(b, "Tail", V3(0, r.hip, 0.3 * s), V3(0, r.hip - 0.2 * s, 0.9 * s), 0.14 * s, c)
	wedge(b, "Tail", CF(0, r.hip - 0.2 * s, 1.0 * s) * ANG(rad(-90), 0, 0), V3(0.1, 0.3, 0.3) * s, Color.shade(c, -0.4))
	return r.neck + 1.3 * s, "walk"
end

-- Zipper: a long-legged sprinter that leans into its run
BUILD.speedy = function(b, c)
	local s = b.s
	local r = biped(b, 1.7, 0.85, 0.4, 0.22, 0.85)
	ell(b, "Chest", CF(0, r.waist + 0.4 * s, 0), V3(0.85, 1.1, 0.75) * s, c)
	ell(b, "Pelvis", CF(0, r.hip, 0), V3(0.7, 0.5, 0.6) * s, Color.shade(c, -0.2))
	local hc = V3(0, r.neck + 0.5 * s, -0.25 * s)
	ell(b, "Head", CF(hc) * ANG(rad(15), 0, 0), V3(0.8, 0.75, 1.15) * s, c)
	eyesOn(b, "Head", hc + V3(0, 0.08 * s, -0.5 * s), 0.18 * s, 0.22 * s, Color3.fromRGB(255, 80, 60))
	for _, side in { -1, 1 } do
		-- swept-back lightning ears
		wedge(b, "Head", CF(hc + V3(side * 0.25 * s, 0.4 * s, 0.35 * s)) * ANG(rad(-60), 0, side * rad(-15)), V3(0.12, 0.9, 0.3) * s, Color.shade(c, 0.2))
	end
	limbs(b, r, 0.2, 0.24, c)
	bone(b, "Tail", V3(0, r.hip, 0.3 * s), "Pelvis")
	for i = 0, 2 do
		local f = glow(wedge(b, "Tail", CF(0, r.hip + 0.1 * s, (0.5 + i * 0.4) * s) * ANG(rad(-80), 0, 0), V3(0.08, 0.5 - i * 0.1, 0.3) * s, c), Color.shade(c, 0.3))
		f.Transparency = 0.2 + i * 0.2
	end
	return r.neck + 1.0 * s, "run"
end

-- Lumber: a walking tree stump with moss and branch arms
BUILD.slow = function(b, c)
	local s = b.s
	local r = biped(b, 0.9, 1.4, 0.75, 0.38, 1.3)
	local wood = c
	cyl(b, "Chest", V3(0, r.waist - 0.1 * s, 0), V3(0, r.shoulder + 0.35 * s, 0), 1.65 * s, wood, M.Wood).CFrame = CF(0, (r.waist + r.shoulder) / 2 + 0.12 * s, 0) * ANG(0, 0, math.pi / 2)
	ell(b, "Pelvis", CF(0, r.hip, 0), V3(1.4, 0.7, 1.3) * s, Color.shade(wood, -0.15), M.Wood)
	-- bark ridges
	if b.q >= 2 then
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			part(b, "Chest", CF(math.cos(a) * 0.8 * s, (r.waist + r.shoulder) / 2, math.sin(a) * 0.8 * s) * ANG(0, -a, 0), V3(0.12, 1.5, 0.2) * s, Color.shade(wood, -0.25), M.Wood)
		end
	end
	-- mossy cap and a glowing face carved in the bark
	ell(b, "Chest", CF(0, r.shoulder + 0.4 * s, 0), V3(1.8, 0.45, 1.8) * s, Color3.fromRGB(80, 130, 60), M.Grass)
	bone(b, "Head", V3(0, r.shoulder, 0), "Chest")
	eyesOn(b, "Chest", V3(0, r.shoulder - 0.1 * s, -0.82 * s), 0.28 * s, 0.26 * s, Color3.fromRGB(255, 200, 60))
	ell(b, "Chest", CF(0, r.waist + 0.45 * s, -0.8 * s), V3(0.6, 0.2, 0.1) * s, Color3.fromRGB(30, 20, 10))
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		local sh = V3(side * r.sw, r.shoulder - 0.05 * s, 0)
		local el = V3(side * (r.sw + 0.1 * s), r.elbow, 0)
		local wr = V3(side * (r.sw + 0.15 * s), r.wrist, -0.1 * s)
		capsule(b, "UpperArm" .. n, sh, el, 0.4 * s, wood, M.Wood)
		capsule(b, "Forearm" .. n, el, wr, 0.34 * s, wood, M.Wood)
		for i = -1, 1 do
			cyl(b, "Hand" .. n, wr, wr + V3(side * 0.1 * s, -0.4 * s, -0.15 * s + i * 0.2 * s), 0.14 * s, Color.shade(wood, -0.1), M.Wood)
		end
		ell(b, "UpperArm" .. n, CF(sh + V3(side * 0.1 * s, 0.2 * s, 0)), V3(0.6, 0.3, 0.6) * s, Color3.fromRGB(90, 140, 60), M.Grass)
		local hp = V3(side * r.hx, r.hip, 0)
		capsule(b, "Thigh" .. n, hp, V3(side * r.hx, r.knee, 0), 0.6 * s, Color.shade(wood, -0.1), M.Wood)
		capsule(b, "Shin" .. n, V3(side * r.hx, r.knee, 0), V3(side * r.hx, r.ankle, 0), 0.55 * s, Color.shade(wood, -0.1), M.Wood)
		ell(b, "Foot" .. n, CF(side * r.hx, r.ankle - 0.05 * s, -0.15 * s), V3(0.7, 0.35, 0.9) * s, Color.shade(wood, -0.25), M.Wood)
	end
	return r.shoulder + 0.7 * s, "stomp"
end

-- Plated: an armoured beetle-knight
BUILD.armored = function(b, c)
	local s = b.s
	local r = biped(b, 1.0, 1.0, 0.6, 0.3, 1.0)
	local metal = c
	ell(b, "Chest", CF(0, r.waist + 0.5 * s, 0), V3(1.4, 1.25, 1.2) * s, Color3.fromRGB(45, 40, 55))
	ell(b, "Chest", CF(0, r.waist + 0.55 * s, 0.12 * s), V3(1.55, 1.35, 1.2) * s, metal, M.Metal)
	if b.q >= 2 then
		for i = 0, 2 do
			ell(b, "Chest", CF(0, r.waist + (0.2 + i * 0.32) * s, -0.45 * s), V3(1.05 - i * 0.1, 0.22, 0.4) * s, Color.shade(metal, 0.12 - i * 0.05), M.Metal)
		end
	end
	ell(b, "Pelvis", CF(0, r.hip, 0), V3(1.1, 0.6, 0.95) * s, Color3.fromRGB(45, 40, 55))
	local hc = V3(0, r.neck + 0.45 * s, -0.1 * s)
	ell(b, "Head", CF(hc), V3(0.95, 0.95, 1.0) * s, metal, M.Metal)
	part(b, "Head", CF(hc + V3(0, 0.02 * s, -0.47 * s)), V3(0.7, 0.1, 0.05) * s, Color3.fromRGB(15, 10, 20))
	glow(part(b, "Head", CF(hc + V3(0, 0.02 * s, -0.49 * s)), V3(0.5, 0.05, 0.03) * s, Color3.fromRGB(255, 90, 60)), Color3.fromRGB(255, 90, 60))
	part(b, "Head", CF(hc + V3(0, 0.45 * s, 0)), V3(0.12, 0.35, 0.9) * s, Color.shade(metal, -0.2), M.Metal)
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		ell(b, "UpperArm" .. n, CF(side * (r.sw + 0.1 * s), r.shoulder + 0.05 * s, 0), V3(0.75, 0.5, 0.75) * s, metal, M.Metal)
	end
	limbs(b, r, 0.3, 0.36, Color3.fromRGB(60, 55, 70), M.Metal)
	return r.neck + 1.0 * s, "walk"
end

-- Sneak: a hooded wisp that floats along, hard to see
BUILD.hidden = function(b, c)
	local s = b.s
	local r = biped(b, 0.4, 1.2, 0.5, 0.2, 1.0)
	local cloak = c
	for i = 0, 2 do
		local p = ell(b, "Pelvis", CF(0, r.hip - (0.1 + i * 0.4) * s, 0), V3(1.1 - i * 0.25, 0.8, 1.0 - i * 0.25) * s, Color.shade(cloak, -0.1 * i), M.Fabric)
		p.Transparency = 0.25 + i * 0.2
	end
	local body = ell(b, "Chest", CF(0, r.waist + 0.4 * s, 0), V3(1.15, 1.6, 1.0) * s, cloak, M.Fabric)
	body.Transparency = 0.25
	local hc = V3(0, r.neck + 0.45 * s, 0)
	local hood = ell(b, "Head", CF(hc), V3(1.15, 1.2, 1.15) * s, cloak, M.Fabric)
	hood.Transparency = 0.2
	ell(b, "Head", CF(hc + V3(0, -0.05 * s, -0.25 * s)), V3(0.75, 0.8, 0.7) * s, Color3.fromRGB(15, 10, 25))
	eyesOn(b, "Head", hc + V3(0, 0, -0.55 * s), 0.18 * s, 0.18 * s, Color3.fromRGB(220, 200, 255))
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		local sh = V3(side * r.sw, r.shoulder - 0.05 * s, 0)
		local p = wedge(b, "UpperArm" .. n, CF(sh + V3(side * 0.1 * s, -0.5 * s, 0)) * ANG(0, math.pi / 2, math.pi), V3(0.1, 1.1, 0.6) * s, cloak, M.Fabric)
		p.Transparency = 0.25
		ball(b, "Hand" .. n, V3(side * (r.sw + 0.08 * s), r.wrist, 0), 0.22 * s, Color3.fromRGB(200, 190, 230))
	end
	return r.neck + 1.1 * s, "hover"
end

-- Splitter: a wobbling jelly with a seam down the middle
BUILD.splitter = function(b, c)
	local s = b.s
	bone(b, "Pelvis", V3(0, 0.9 * s, 0), "Root")
	bone(b, "Chest", V3(0, 1.0 * s, 0), "Pelvis")
	bone(b, "Head", V3(0, 1.6 * s, 0), "Chest")
	for _, side in { -1, 1 } do
		local half = ell(b, "Chest", CF(side * 0.38 * s, 1.0 * s, 0), V3(1.05, 1.75, 1.4) * s, c)
		half.Transparency = 0.12
		eyesOn(b, "Chest", V3(side * 0.42 * s, 1.35 * s, -0.66 * s), 0.12 * s, 0.22 * s, Color3.fromRGB(255, 255, 255))
		ball(b, "Chest", V3(side * 0.42 * s, 0.85 * s, -0.4 * s), 0.35 * s, Color.shade(c, -0.25))
	end
	part(b, "Chest", CF(0, 1.0 * s, -0.1 * s), V3(0.06, 1.4, 1.2) * s, Color.shade(c, -0.45))
	for i = 1, 4 do
		ball(b, "Chest", V3(math.cos(i) * 0.4 * s, 0.6 * s + i * 0.2 * s, math.sin(i) * 0.3 * s), 0.22 * s, Color.shade(c, 0.3))
	end
	return 2.0 * s, "hop"
end

-- Glider: a manta-like flyer
BUILD.flyer = function(b, c)
	local s = b.s
	local y = 3.2 * s
	bone(b, "Pelvis", V3(0, y, 0), "Root")
	bone(b, "Chest", V3(0, y, 0), "Pelvis")
	bone(b, "Head", V3(0, y, -0.6 * s), "Chest")
	ell(b, "Chest", CF(0, y, 0), V3(1.1, 0.55, 2.1) * s, c)
	ell(b, "Chest", CF(0, y - 0.12 * s, 0), V3(0.9, 0.3, 1.8) * s, Color.shade(c, 0.4))
	eyesOn(b, "Head", V3(0, y + 0.12 * s, -1.0 * s), 0.25 * s, 0.2 * s, Color3.fromRGB(255, 255, 160))
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		bone(b, "Wing" .. n, V3(side * 0.45 * s, y, 0), "Chest")
		local w = wedge(b, "Wing" .. n, CF(side * 1.35 * s, y, 0.1 * s) * ANG(0, side > 0 and 0 or math.pi, math.pi / 2) * ANG(0, 0, 0), V3(0.12, 1.9, 1.7) * s, c)
		w.Name = "Wing"
		local tip = wedge(b, "Wing" .. n, CF(side * 2.4 * s, y, 0.3 * s) * ANG(0, side > 0 and 0 or math.pi, math.pi / 2), V3(0.08, 0.7, 1.0) * s, Color.shade(c, 0.3))
		tip.Name = "Wing"
	end
	bone(b, "Tail", V3(0, y, 1.0 * s), "Chest")
	cyl(b, "Tail", V3(0, y, 1.0 * s), V3(0, y - 0.1 * s, 2.4 * s), 0.12 * s, Color.shade(c, -0.2))
	glow(ball(b, "Tail", V3(0, y - 0.1 * s, 2.45 * s), 0.25 * s, Color3.fromRGB(255, 255, 160)), Color3.fromRGB(255, 255, 160))
	return y + 0.6 * s, "fly"
end

-- Shieldbearer: carries a big round shield in front
BUILD.guard = function(b, c)
	local s = b.s
	local h, g = BUILD.normal(b, Color3.fromRGB(110, 120, 140), {})
	local hand = b.bones.HandL.Position
	local cf = CF(hand + V3(0.35 * s, 0.4 * s, -0.55 * s))
	local d = part(b, "ForearmL", cf * ANG(0, math.pi / 2, 0), V3(0.22, 1.9, 1.9) * s, c, M.Metal, Enum.PartType.Cylinder)
	d.Name = "Shield"
	part(b, "ForearmL", cf * CF(0, 0, -0.12 * s) * ANG(0, math.pi / 2, 0), V3(0.06, 1.3, 1.3) * s, Color.shade(c, -0.25), M.Metal, Enum.PartType.Cylinder)
	ball(b, "ForearmL", cf.Position + V3(0, 0, -0.2 * s), 0.4 * s, Color.shade(c, 0.3), M.Metal)
	return h, g
end

-- Mender: a robed healer with a glowing crystal staff
BUILD.mender = function(b, c)
	local s = b.s
	local h, g = BUILD.normal(b, c, {})
	local hand = b.bones.HandR.Position
	cyl(b, "HandR", hand + V3(0, -0.9 * s, 0), hand + V3(0, 1.2 * s, -0.1 * s), 0.12 * s, Color3.fromRGB(110, 80, 50), M.Wood)
	local cr = glow(part(b, "HandR", CF(hand + V3(0, 1.45 * s, -0.1 * s)) * ANG(0, rad(45), rad(45)), V3(0.35, 0.35, 0.35) * s, c), Color3.fromRGB(160, 255, 180))
	cr.Name = "Crystal"
	light(b, "HandR", Color3.fromRGB(160, 255, 180), 8)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		wedge(b, "Pelvis", CF(math.cos(a) * 0.5 * s, b.bones.Pelvis.Position.Y - 0.3 * s, math.sin(a) * 0.5 * s) * ANG(0, -a + math.pi / 2, math.pi), V3(0.08, 0.7, 0.45) * s, Color3.fromRGB(240, 245, 235), M.Fabric)
	end
	return h, g
end

-- Gloom Brute: a big horned ogre with a spiked club
BUILD.brute = function(b, c)
	local s = b.s
	local r = biped(b, 1.2, 1.6, 1.05, 0.45, 1.6)
	ell(b, "Pelvis", CF(0, r.hip, 0), V3(1.6, 0.9, 1.3) * s, Color3.fromRGB(50, 35, 30), M.Leather)
	ell(b, "Chest", CF(0, r.waist + 0.55 * s, 0.1 * s), V3(1.9, 1.4, 1.5) * s, c)
	ell(b, "Chest", CF(0, r.waist + 1.15 * s, 0.05 * s), V3(2.3, 1.2, 1.6) * s, c)
	ell(b, "Chest", CF(0, r.waist + 0.6 * s, -0.55 * s), V3(1.2, 1.0, 0.5) * s, Color.shade(c, 0.2))
	-- spiked shoulder armour
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		local p = V3(side * r.sw, r.shoulder + 0.15 * s, 0)
		ell(b, "UpperArm" .. n, CF(p), V3(1.0, 0.6, 1.0) * s, Color3.fromRGB(70, 70, 80), M.Metal)
		for i = 0, 2 do
			wedge(b, "UpperArm" .. n, CF(p + V3(0, 0.35 * s, (i - 1) * 0.3 * s)), V3(0.1, 0.4, 0.25) * s, Color3.fromRGB(200, 200, 210), M.Metal)
		end
	end
	local hc = V3(0, r.neck + 0.5 * s, -0.35 * s)
	ell(b, "Head", CF(hc), V3(1.1, 1.0, 1.05) * s, c)
	ell(b, "Head", CF(hc + V3(0, -0.3 * s, -0.25 * s)), V3(0.95, 0.5, 0.7) * s, Color.shade(c, -0.1))
	eyesOn(b, "Head", hc + V3(0, 0.12 * s, -0.48 * s), 0.22 * s, 0.2 * s, Color3.fromRGB(255, 70, 70))
	for _, side in { -1, 1 } do
		wedge(b, "Head", CF(hc + V3(side * 0.2 * s, -0.45 * s, -0.6 * s)) * ANG(0, math.pi / 2, 0), V3(0.08, 0.28, 0.12) * s, Color3.fromRGB(240, 235, 220))
		cyl(b, "Head", hc + V3(side * 0.45 * s, 0.35 * s, 0), hc + V3(side * 0.85 * s, 0.85 * s, 0.2 * s), 0.22 * s, Color3.fromRGB(230, 220, 200))
	end
	limbs(b, r, 0.55, 0.6, c, nil, Color3.fromRGB(230, 220, 200))
	local hand = b.bones.HandR.Position
	cyl(b, "HandR", hand + V3(0, -0.2 * s, 0.4 * s), hand + V3(0, -0.2 * s, -2.2 * s), 0.35 * s, Color3.fromRGB(90, 60, 40), M.Wood)
	ell(b, "HandR", CF(hand + V3(0, -0.2 * s, -2.3 * s)), V3(0.9, 0.9, 1.2) * s, Color3.fromRGB(90, 60, 40), M.Wood)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		wedge(b, "HandR", CF(hand + V3(math.cos(a) * 0.45 * s, -0.2 * s + math.sin(a) * 0.45 * s, -2.3 * s)) * ANG(0, 0, a - math.pi / 2), V3(0.12, 0.35, 0.15) * s, Color3.fromRGB(200, 200, 210), M.Metal)
	end
	return r.neck + 1.4 * s, "stomp"
end

----------------------------------------------------------------------------------------------------
-- bosses
----------------------------------------------------------------------------------------------------
-- a four-legged beast (Mudmaw, Scorchjaw)
local function beast(b: B, c: Color3, o: { [string]: any }): (number, string)
	local s = b.s
	local legLen = 1.6
	local hipY = (0.3 + legLen) * s
	bone(b, "Pelvis", V3(0, hipY, 0.9 * s), "Root")
	bone(b, "Chest", V3(0, hipY, 0.2 * s), "Pelvis")
	local bodyC = V3(0, hipY + 0.5 * s, 0)
	ell(b, "Chest", CF(bodyC), V3(3.2, 2.4, 4.0) * s, c, o.mat)
	ell(b, "Chest", CF(bodyC + V3(0, -0.6 * s, -0.2 * s)), V3(2.6, 1.4, 3.4) * s, Color.shade(c, o.belly or 0.25), o.mat)
	-- legs (front legs use the arm bones so the walk cycle drives them)
	for _, side in { -1, 1 } do
		for _, front in { true, false } do
			local n = side > 0 and "R" or "L"
			local z = front and -1.2 * s or 1.2 * s
			local top = V3(side * 1.2 * s, hipY, z)
			local knee = V3(side * 1.35 * s, hipY - legLen * 0.55 * s, z)
			local foot = V3(side * 1.35 * s, 0.3 * s, z - 0.1 * s)
			local a, k, f = front and "UpperArm" .. n or "Thigh" .. n, front and "Forearm" .. n or "Shin" .. n, front and "Hand" .. n or "Foot" .. n
			bone(b, a, top, front and "Chest" or "Pelvis")
			bone(b, k, knee, a)
			bone(b, f, foot, k)
			capsule(b, a, top, knee, 0.95 * s, c, o.mat)
			capsule(b, k, knee, foot, 0.8 * s, Color.shade(c, -0.1), o.mat)
			ell(b, f, CF(foot + V3(0, -0.1 * s, -0.25 * s)), V3(1.0, 0.5, 1.3) * s, Color.shade(c, -0.25), o.mat)
			for i = -1, 1 do
				wedge(b, f, CF(foot + V3(i * 0.28 * s, -0.15 * s, -0.85 * s)) * ANG(0, math.pi, 0), V3(0.15, 0.25, 0.35) * s, Color3.fromRGB(235, 225, 205))
			end
		end
	end
	-- head with a big jaw
	local hc = bodyC + V3(0, 0.4 * s, -2.4 * s)
	bone(b, "Head", bodyC + V3(0, 0.2 * s, -1.6 * s), "Chest")
	ell(b, "Head", CF(hc), V3(2.0, 1.4, 1.8) * s, c, o.mat)
	eyesOn(b, "Head", hc + V3(0, 0.45 * s, -0.75 * s), 0.55 * s, 0.32 * s, o.eye or Color3.fromRGB(255, 220, 60))
	bone(b, "Jaw", hc + V3(0, -0.3 * s, 0.4 * s), "Head")
	ell(b, "Jaw", CF(hc + V3(0, -0.6 * s, -0.25 * s)), V3(1.8, 0.6, 1.6) * s, Color.shade(c, -0.1), o.mat)
	ell(b, "Head", CF(hc + V3(0, -0.25 * s, -0.55 * s)), V3(1.5, 0.35, 0.8) * s, Color3.fromRGB(70, 20, 30))
	for i = -3, 3 do
		wedge(b, "Head", CF(hc + V3(i * 0.2 * s, -0.15 * s, -0.85 * s)) * ANG(math.pi, 0, 0), V3(0.1, 0.25, 0.1) * s, Color3.fromRGB(245, 240, 225))
		wedge(b, "Jaw", CF(hc + V3(i * 0.2 * s, -0.45 * s, -0.8 * s)), V3(0.1, 0.22, 0.1) * s, Color3.fromRGB(245, 240, 225))
	end
	-- tail
	bone(b, "Tail", bodyC + V3(0, 0, 2.0 * s), "Pelvis")
	local prev = bodyC + V3(0, 0, 2.0 * s)
	for i = 1, 4 do
		local nx = prev + V3(0, -0.15 * s, 0.7 * s)
		capsule(b, "Tail", prev, nx, (0.9 - i * 0.15) * s, c, o.mat)
		prev = nx
	end
	-- shell or mud lumps on the back
	if o.shell then
		local sh = ell(b, "Chest", CF(bodyC + V3(0, 0.75 * s, 0.1 * s)), V3(3.4, 1.9, 4.0) * s, o.shell, M.Slate)
		sh.Name = "Shell"
		for i = 0, 8 do
			local a = i / 9 * math.pi * 2
			local sp = glow(wedge(b, "Chest", CF(bodyC + V3(math.cos(a) * 0.9 * s, 1.75 * s, math.sin(a) * 1.2 * s)) * ANG(0, -a, 0), V3(0.3, 0.9, 0.45) * s, o.glow), o.glow)
			sp.Transparency = 0.15
		end
		light(b, "Chest", o.glow, 16)
	end
	if o.mud and b.q >= 2 then
		for _ = 1, 10 do
			local a = math.random() * math.pi * 2
			ell(b, "Chest", CF(bodyC + V3(math.cos(a) * 1.3 * s, math.random() * 0.9 * s, math.sin(a) * 1.7 * s)), V3(0.8, 0.5, 0.8) * s, Color.shade(c, math.random() * 0.2 - 0.15), M.Mud)
		end
	end
	return hipY + 2.2 * s, "stomp"
end

-- a tall robed figure that glides (Queen Rimeveil, the Hollow Monarch, the Nightmare Weaver)
local function sovereign(b: B, c: Color3, o: { [string]: any }): (number, string)
	local s = b.s
	local r = biped(b, 1.6, 2.0, 0.85, 0.3, 1.9)
	-- a flowing gown: stacked bells that flare towards the ground, with a trimmed hem
	for i = 0, 3 do
		local w = (1.3 + i * 0.45) * s
		local g = ell(b, "Pelvis", CF(0, r.hip - (0.1 + i * 0.55) * s, 0.05 * s * i), V3(w, 1.0 * s, w * 0.92), i % 2 == 0 and c or Color.shade(c, -0.12), M.Fabric)
		g.Name = "Gown"
	end
	ell(b, "Pelvis", CF(0, r.hip - 1.85 * s, 0.15 * s), V3(2.95, 0.3, 2.75) * s, o.trim or Color.shade(c, 0.4), M.Metal)
	ell(b, "Chest", CF(0, r.waist + 0.9 * s, 0), V3(1.6, 2.1, 1.1) * s, Color.shade(c, 0.1), o.mat)
	ell(b, "Chest", CF(0, r.waist + 1.6 * s, 0), V3(2.0, 0.8, 1.2) * s, o.trim or Color.shade(c, 0.4), M.Metal)
	-- cape
	part(b, "Chest", CF(0, r.waist + 0.1 * s, 0.7 * s) * ANG(rad(10), 0, 0), V3(2.3, 3.8, 0.12) * s, o.cape or Color.shade(c, -0.35), M.Fabric)
	-- face and crown
	local hc = V3(0, r.neck + 0.55 * s, 0)
	ell(b, "Head", CF(hc), V3(0.95, 1.1, 0.95) * s, o.face or Color.shade(c, 0.5))
	if o.voidFace then
		ell(b, "Head", CF(hc + V3(0, 0, -0.1 * s)), V3(0.9, 1.0, 0.85) * s, Color3.fromRGB(12, 6, 22))
		eyesOn(b, "Head", hc + V3(0, 0.05 * s, -0.45 * s), 0.28 * s, 0.16 * s, o.eye, 5)
	else
		eyesOn(b, "Head", hc + V3(0, 0.08 * s, -0.45 * s), 0.18 * s, 0.17 * s, o.eye)
	end
	for i = 0, 6 do
		local a = (i - 3) * 0.32
		local sp = wedge(b, "Head", CF(hc + V3(math.sin(a) * 0.45 * s, 0.75 * s + (3 - math.abs(i - 3)) * 0.12 * s, -math.cos(a) * 0.2 * s)) * ANG(0, a, 0), V3(0.12, 0.6 + (3 - math.abs(i - 3)) * 0.25, 0.2) * s, o.crown, o.crownMat or M.Glass)
		if o.crownGlow then
			glow(sp, o.crown)
		end
	end
	limbs(b, r, 0.3, 0.32, Color.shade(c, 0.05), o.mat)
	-- staff
	local hand = b.bones.HandR.Position
	cyl(b, "HandR", hand + V3(0, -1.6 * s, 0), hand + V3(0, 2.2 * s, -0.1 * s), 0.16 * s, o.trim or c, M.Metal)
	local orb = glow(ball(b, "HandR", hand + V3(0, 2.5 * s, -0.1 * s), 0.6 * s, o.eye), o.eye)
	orb.Name = "Orb"
	light(b, "HandR", o.eye, 18)
	if o.shards and b.q >= 2 then
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local sh = wedge(b, "Chest", CF(math.cos(a) * 2.0 * s, r.shoulder + 0.5 * s, math.sin(a) * 2.0 * s) * ANG(0, -a, rad(20)), V3(0.2, 1.0, 0.4) * s, o.crown, M.Glass)
			sh.Transparency = 0.2
			sh.Name = "Shard"
		end
	end
	if o.wings then
		for _, side in { -1, 1 } do
			local n = side > 0 and "R" or "L"
			bone(b, "Wing" .. n, V3(side * 0.4 * s, r.shoulder - 0.2 * s, 0.5 * s), "Chest")
			for i = 0, 2 do
				local w = wedge(b, "Wing" .. n, CF(side * (1.2 + i * 0.8) * s, r.shoulder - (0.2 + i * 0.5) * s, 0.6 * s) * ANG(0, side > 0 and 0 or math.pi, math.pi / 2), V3(0.08, 1.8 - i * 0.3, 2.4 - i * 0.4) * s, i % 2 == 0 and o.wings or Color.shade(o.wings, 0.25))
				w.Transparency = 0.15
			end
		end
	end
	return r.neck + 1.6 * s, "hover"
end

-- a giant machine (Overclock Prime, the Geargrind Colossus)
local function colossus(b: B, c: Color3, o: { [string]: any }): (number, string)
	local s = b.s
	local r = biped(b, 2.0, 2.0, 1.5, 0.75, 2.1)
	local dark = Color3.fromRGB(45, 48, 58)
	part(b, "Pelvis", CF(0, r.hip, 0), V3(2.0, 0.9, 1.4) * s, dark, M.Metal)
	part(b, "Chest", CF(0, r.waist + 1.0 * s, 0), V3(2.9, 2.0, 1.9) * s, c, M.Metal)
	part(b, "Chest", CF(0, r.waist + 0.3 * s, 0), V3(2.2, 0.7, 1.6) * s, dark, M.DiamondPlate)
	local core = glow(ball(b, "Chest", V3(0, r.waist + 1.1 * s, -0.95 * s), 0.9 * s, o.glow), o.glow)
	core.Name = "Core"
	light(b, "Chest", o.glow, 18)
	if o.gears and b.q >= 2 then
		for i = 0, 3 do
			local p = V3((i % 2 == 0 and -1 or 1) * 0.9 * s, r.waist + (0.6 + (i // 2) * 0.9) * s, -0.98 * s)
			local g = part(b, "Chest", CF(p) * ANG(0, math.pi / 2, 0), V3(0.15, 0.8, 0.8) * s, Color3.fromRGB(190, 150, 70), M.Metal, Enum.PartType.Cylinder)
			g.Name = "Gear"
			for k = 0, 5 do
				part(b, "Chest", CF(p) * ANG(0, 0, k * math.pi / 3) * CF(0, 0.45 * s, 0), V3(0.18, 0.18, 0.14) * s, Color3.fromRGB(190, 150, 70), M.Metal)
			end
		end
	end
	local hc = V3(0, r.neck + 0.5 * s, -0.2 * s)
	part(b, "Head", CF(hc), V3(1.2, 0.9, 1.1) * s, c, M.Metal)
	glow(part(b, "Head", CF(hc + V3(0, 0.05 * s, -0.56 * s)), V3(0.9, 0.2, 0.05) * s, o.glow), o.glow)
	part(b, "Head", CF(hc + V3(0, 0.55 * s, 0)), V3(0.15, 0.4, 0.9) * s, Color.shade(c, 0.2), M.Metal)
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		local sh = V3(side * r.sw, r.shoulder, 0)
		part(b, "UpperArm" .. n, CF(sh + V3(side * 0.2 * s, 0.25 * s, 0)), V3(1.3, 0.8, 1.3) * s, c, M.Metal)
		if o.cannons then
			local base = sh + V3(side * 0.2 * s, 0.85 * s, 0)
			part(b, "UpperArm" .. n, CF(base), V3(0.7, 0.5, 0.9) * s, dark, M.Metal)
			cyl(b, "UpperArm" .. n, base + V3(0, 0.05 * s, 0.2 * s), base + V3(0, 0.15 * s, -1.4 * s), 0.38 * s, dark, M.Metal)
			glow(cyl(b, "UpperArm" .. n, base + V3(0, 0.15 * s, -1.38 * s), base + V3(0, 0.15 * s, -1.45 * s), 0.3 * s, o.glow), o.glow)
		end
	end
	limbs(b, r, 0.6, 0.7, dark, M.Metal)
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		part(b, "Forearm" .. n, CF(V3(side * (r.sw + 0.05 * s), (r.elbow + r.wrist) / 2, 0)), V3(0.85, 1.0, 0.85) * s, c, M.Metal)
		part(b, "Shin" .. n, CF(V3(side * r.hx, (r.knee + r.ankle) / 2 + 0.2 * s, -0.1 * s)), V3(0.9, 1.0, 0.8) * s, c, M.Metal)
	end
	return r.neck + 1.3 * s, "stomp"
end

-- a storm beast with great wings (Galeclaw Tyrant, Emberwing Drake)
local function stormbeast(b: B, c: Color3, o: { [string]: any }): (number, string)
	local s = b.s
	local y = 4.2 * s
	bone(b, "Pelvis", V3(0, y, 0.6 * s), "Root")
	bone(b, "Chest", V3(0, y, 0), "Pelvis")
	ell(b, "Chest", CF(0, y, 0), V3(2.0, 2.0, 3.4) * s, c)
	ell(b, "Chest", CF(0, y - 0.4 * s, -0.3 * s), V3(1.6, 1.4, 2.4) * s, Color.shade(c, 0.45))
	local hc = V3(0, y + 0.9 * s, -2.0 * s)
	bone(b, "Head", V3(0, y + 0.5 * s, -1.4 * s), "Chest")
	ell(b, "Head", CF(hc), V3(1.3, 1.2, 1.5) * s, c)
	wedge(b, "Head", CF(hc + V3(0, -0.15 * s, -0.95 * s)) * ANG(0, math.pi, 0), V3(0.5, 0.6, 0.8) * s, o.beak or Color3.fromRGB(240, 200, 80))
	eyesOn(b, "Head", hc + V3(0, 0.2 * s, -0.6 * s), 0.38 * s, 0.24 * s, o.eye)
	for _, side in { -1, 1 } do
		wedge(b, "Head", CF(hc + V3(side * 0.4 * s, 0.6 * s, 0.4 * s)) * ANG(rad(-50), 0, 0), V3(0.15, 1.0, 0.4) * s, Color.shade(c, 0.3))
	end
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		bone(b, "Wing" .. n, V3(side * 0.8 * s, y + 0.6 * s, -0.2 * s), "Chest")
		for i = 0, 3 do
			local w = wedge(b, "Wing" .. n, CF(side * (1.8 + i * 1.1) * s, y + 0.7 * s - i * 0.25 * s, -0.2 * s + i * 0.35 * s) * ANG(0, side > 0 and 0 or math.pi, math.pi / 2), V3(0.12, 2.6 - i * 0.35, 2.4 - i * 0.3) * s, i % 2 == 0 and o.wing or Color.shade(o.wing, 0.2))
			w.Name = "Wing"
		end
		local th = V3(side * 0.7 * s, y - 0.8 * s, 0.5 * s)
		bone(b, "Thigh" .. n, th, "Pelvis")
		capsule(b, "Thigh" .. n, th, th + V3(0, -1.4 * s, -0.2 * s), 0.6 * s, c)
		for k = -1, 1 do
			cyl(b, "Thigh" .. n, th + V3(0, -1.4 * s, -0.2 * s), th + V3(k * 0.25 * s, -1.9 * s, -0.6 * s), 0.14 * s, Color3.fromRGB(60, 60, 70))
		end
	end
	bone(b, "Tail", V3(0, y, 1.6 * s), "Pelvis")
	for i = 0, 4 do
		local f = wedge(b, "Tail", CF((i - 2) * 0.3 * s, y, 2.4 * s) * ANG(rad(-80), (i - 2) * 0.25, 0), V3(0.12, 1.8, 0.5) * s, o.wing)
		f.Name = "Tail"
	end
	if o.storm then
		light(b, "Chest", o.eye, 20)
	end
	return y + 1.8 * s, "fly"
end

-- a sea serpent (Tidefang Leviathan)
local function serpent(b: B, c: Color3, o: { [string]: any }): (number, string)
	local s = b.s
	local y = 1.3 * s
	bone(b, "Pelvis", V3(0, y, 1.5 * s), "Root")
	bone(b, "Chest", V3(0, y + 0.4 * s, -0.5 * s), "Pelvis")
	bone(b, "Tail", V3(0, y, 3.0 * s), "Pelvis")
	for i = 0, 5 do
		local z = -0.5 * s + i * 0.95 * s
		local d = (1.9 - i * 0.18) * s
		local bn = (i < 2) and "Chest" or (i < 4) and "Pelvis" or "Tail"
		ball(b, bn, V3(0, y + (i < 2 and 0.4 * s or 0), z), d, i % 2 == 0 and c or Color.shade(c, -0.1))
		wedge(b, bn, CF(0, y + d * 0.55 + (i < 2 and 0.4 * s or 0), z), V3(0.12, 0.6, 0.6) * s, o.fin)
	end
	local hc = V3(0, y + 1.6 * s, -1.7 * s)
	bone(b, "Head", V3(0, y + 1.0 * s, -1.2 * s), "Chest")
	capsule(b, "Head", V3(0, y + 0.5 * s, -0.8 * s), hc, 1.3 * s, c)
	ell(b, "Head", CF(hc + V3(0, 0, -0.5 * s)), V3(1.5, 1.1, 2.0) * s, c)
	eyesOn(b, "Head", hc + V3(0, 0.35 * s, -1.2 * s), 0.42 * s, 0.25 * s, o.eye)
	for _, side in { -1, 1 } do
		wedge(b, "Head", CF(hc + V3(side * 0.7 * s, 0.1 * s, 0)) * ANG(0, 0, side * rad(-60)), V3(0.1, 1.2, 0.8) * s, o.fin)
		wedge(b, "Head", CF(hc + V3(side * 0.25 * s, -0.4 * s, -1.4 * s)) * ANG(math.pi, 0, 0), V3(0.1, 0.4, 0.15) * s, Color3.fromRGB(245, 240, 230))
	end
	return y + 2.4 * s, "slither"
end

local BOSSES: { [string]: { [string]: any } } = {
	-- chapter bosses, by the chapter's boss name
	["MUDMAW THE HUNGRY"] = { fn = beast, size = 1.5, mud = true, belly = 0.15, mat = M.Mud, eye = Color3.fromRGB(255, 220, 60) },
	["QUEEN RIMEVEIL"] = { fn = sovereign, size = 1.6, crown = Color3.fromRGB(200, 240, 255), eye = Color3.fromRGB(170, 230, 255), trim = Color3.fromRGB(230, 245, 255), shards = true, mat = M.Ice, face = Color3.fromRGB(220, 235, 250), cape = Color3.fromRGB(120, 170, 220) },
	["SCORCHJAW"] = { fn = beast, size = 1.6, shell = Color3.fromRGB(70, 40, 30), glow = Color3.fromRGB(255, 140, 40), eye = Color3.fromRGB(255, 120, 40), belly = 0.3 },
	["OVERCLOCK PRIME"] = { fn = colossus, size = 1.5, glow = Color3.fromRGB(0, 220, 255), cannons = true },
	["THE HOLLOW MONARCH"] = { fn = sovereign, size = 1.8, crown = Color3.fromRGB(190, 120, 255), crownGlow = true, eye = Color3.fromRGB(220, 150, 255), voidFace = true, shards = true, trim = Color3.fromRGB(60, 30, 90), cape = Color3.fromRGB(20, 10, 35) },
	["GALECLAW TYRANT"] = { fn = stormbeast, size = 1.5, wing = Color3.fromRGB(180, 210, 235), eye = Color3.fromRGB(120, 230, 255), storm = true },
	["TIDEFANG LEVIATHAN"] = { fn = serpent, size = 1.6, fin = Color3.fromRGB(40, 200, 190), eye = Color3.fromRGB(255, 240, 120) },
	["GEARGRIND COLOSSUS"] = { fn = colossus, size = 1.7, glow = Color3.fromRGB(255, 170, 60), gears = true },
	["THE NIGHTMARE WEAVER"] = { fn = sovereign, size = 1.7, crown = Color3.fromRGB(255, 120, 220), crownGlow = true, eye = Color3.fromRGB(255, 120, 220), voidFace = true, wings = Color3.fromRGB(120, 80, 200), cape = Color3.fromRGB(40, 20, 70), trim = Color3.fromRGB(200, 160, 255) },
	-- event bosses
	["GRUMBLESNOW"] = { fn = colossus, size = 1.4, glow = Color3.fromRGB(170, 230, 255) },
	["THORNMOTHER"] = { fn = sovereign, size = 1.6, crown = Color3.fromRGB(255, 143, 171), eye = Color3.fromRGB(150, 255, 150), mat = M.Grass, trim = Color3.fromRGB(82, 183, 136), cape = Color3.fromRGB(45, 106, 79) },
	["THE GOURDLORD"] = { fn = sovereign, size = 1.6, crown = Color3.fromRGB(80, 140, 60), eye = Color3.fromRGB(255, 160, 40), face = Color3.fromRGB(247, 127, 0), cape = Color3.fromRGB(43, 45, 66) },
	["TIDEMAW"] = { fn = serpent, size = 1.4, fin = Color3.fromRGB(0, 180, 216), eye = Color3.fromRGB(255, 220, 100) },
	["EMBERWING DRAKE"] = { fn = stormbeast, size = 1.5, wing = Color3.fromRGB(255, 120, 40), eye = Color3.fromRGB(255, 220, 80), beak = Color3.fromRGB(60, 30, 20) },
	["DJ STATIC"] = { fn = colossus, size = 1.3, glow = Color3.fromRGB(247, 37, 133), cannons = true },
}

----------------------------------------------------------------------------------------------------
-- public API
----------------------------------------------------------------------------------------------------
-- kind: an enemy type ("normal", "speedy", ...) or "boss". opts: { color = "#hex", size = number, boss = name, quality = 1-3 }
function CreatureBuilder.build(kind: string, opts: { [string]: any }?): Model
	local o = opts or {}
	local model = Instance.new("Model")
	model.Name = kind
	local b: B = { model = model, bones = {}, s = 1, q = o.quality or 3, count = 0 }
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V3(1, 0.2, 1)
	root.CFrame = CF(0, 0.1, 0)
	root.Transparency = 1
	setup(root)
	root.Anchored = true
	root.Parent = model
	b.bones.Root = root
	model.PrimaryPart = root
	local c = Color.hex(o.color, Color3.fromRGB(120, 200, 80))
	local height, gait
	if kind == "boss" then
		local def = BOSSES[o.boss or ""] or BOSSES["MUDMAW THE HUNGRY"]
		b.s = (def.size or 1.5) * (o.size or 1)
		height, gait = def.fn(b, c, def)
	else
		b.s = (o.size or 1) * 1.15
		local f = BUILD[kind] or BUILD.normal
		height, gait = f(b, c, o)
	end
	local hb = Instance.new("Part")
	hb.Name = "Hitbox"
	hb.Size = V3(2 * b.s, height, 2 * b.s)
	hb.CFrame = CF(0, height / 2, 0)
	hb.Transparency = 1
	setup(hb)
	hb.CanQuery = true
	hb.Parent = model
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = hb
	w.Parent = hb
	model:SetAttribute("Height", height)
	model:SetAttribute("Style", "creature")
	model:SetAttribute("Gait", gait)
	model:SetAttribute("Parts", b.count)
	return model
end

return CreatureBuilder
