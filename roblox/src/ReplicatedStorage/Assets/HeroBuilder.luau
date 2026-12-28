--!strict
-- Builds a detailed hero model from Looks.luau.
--
-- Every model is an animated rig: invisible "bone" parts joined by Motor6Ds (the Animator moves them), with the
-- visible pieces welded to the bones. Bodies are built from rounded shapes (ellipsoids, capsules and balls) so
-- nothing looks like a plain block: modelled faces (eyes with iris, pupil and catch-light, brows, nose, mouth, ears),
-- hair styles, five-finger hands, layered costumes, armour plates, capes and hand-built weapons.
--
-- The model faces -Z. "R" parts are on the hero's right (+X).

local CharacterData = script.Parent.Parent.CharacterData
local Looks = require(CharacterData.Looks)
local Color = require(script.Parent.Parent.Modules.Color)

local HeroBuilder = {}

local M = Enum.Material
local SPHERE = Enum.MeshType.Sphere
local BALL, CYL, BLOCK = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block
local V3, CF = Vector3.new, CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

type Ctx = {
	model: Model,
	look: { [string]: any },
	col: { [string]: Color3 },
	P: { [string]: number },
	bones: { [string]: BasePart },
	joints: { [string]: Vector3 },
	s: number,
	q: number, -- quality 1 low, 2 medium, 3 high
	has: { [string]: boolean },
	rng: Random,
	count: number,
}

----------------------------------------------------------------------------------------------------
-- body proportions (studs, before scale)
----------------------------------------------------------------------------------------------------
local BODY: { [string]: { [string]: number } } = {
	hero = { thigh = 1.32, shin = 1.28, pelvis = 0.32, torso = 1.55, neck = 0.18, head = 1.3, upper = 1.0, fore = 0.9, sw = 0.95, hip = 0.33,
		chestW = 1.6, chestD = 0.95, waistW = 1.18, armR = 0.25, foreR = 0.21, thighR = 0.34, shinR = 0.26, hand = 1.0, foot = 1.0 },
	bulky = { thigh = 1.25, shin = 1.18, pelvis = 0.36, torso = 1.85, neck = 0.1, head = 1.2, upper = 1.1, fore = 1.05, sw = 1.38, hip = 0.44,
		chestW = 2.35, chestD = 1.38, waistW = 1.7, armR = 0.42, foreR = 0.37, thighR = 0.47, shinR = 0.38, hand = 1.5, foot = 1.3 },
	lean = { thigh = 1.36, shin = 1.32, pelvis = 0.3, torso = 1.5, neck = 0.2, head = 1.26, upper = 1.0, fore = 0.92, sw = 0.84, hip = 0.3,
		chestW = 1.36, chestD = 0.82, waistW = 1.0, armR = 0.21, foreR = 0.18, thighR = 0.3, shinR = 0.235, hand = 0.92, foot = 0.95 },
	small = { thigh = 0.82, shin = 0.76, pelvis = 0.26, torso = 1.12, neck = 0.08, head = 1.36, upper = 0.72, fore = 0.64, sw = 0.72, hip = 0.27,
		chestW = 1.3, chestD = 0.9, waistW = 1.05, armR = 0.21, foreR = 0.19, thighR = 0.27, shinR = 0.23, hand = 0.95, foot = 1.0 },
	baby = { thigh = 0.56, shin = 0.5, pelvis = 0.26, torso = 0.88, neck = 0.04, head = 1.45, upper = 0.52, fore = 0.46, sw = 0.6, hip = 0.24,
		chestW = 1.12, chestD = 0.86, waistW = 1.08, armR = 0.2, foreR = 0.18, thighR = 0.25, shinR = 0.21, hand = 0.85, foot = 0.85 },
	creature = { thigh = 0.68, shin = 0.62, pelvis = 0.28, torso = 1.05, neck = 0.06, head = 1.42, upper = 0.62, fore = 0.56, sw = 0.68, hip = 0.27,
		chestW = 1.25, chestD = 0.95, waistW = 1.12, armR = 0.2, foreR = 0.18, thighR = 0.27, shinR = 0.22, hand = 0.9, foot = 1.05 },
	robot = { thigh = 0.85, shin = 0.8, pelvis = 0.3, torso = 1.2, neck = 0.12, head = 1.2, upper = 0.78, fore = 0.7, sw = 0.82, hip = 0.32,
		chestW = 1.5, chestD = 1.05, waistW = 0.95, armR = 0.2, foreR = 0.19, thighR = 0.24, shinR = 0.22, hand = 1.0, foot = 1.1 },
	mech = { thigh = 1.15, shin = 1.1, pelvis = 0.4, torso = 1.6, neck = 0.0, head = 0.95, upper = 1.15, fore = 1.1, sw = 1.55, hip = 0.6,
		chestW = 2.5, chestD = 1.9, waistW = 1.4, armR = 0.34, foreR = 0.42, thighR = 0.36, shinR = 0.42, hand = 1.6, foot = 1.6 },
}

----------------------------------------------------------------------------------------------------
-- primitives
----------------------------------------------------------------------------------------------------
local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function base(B: Ctx, bone: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Size = V3(math.max(size.X, 0.02), math.max(size.Y, 0.02), math.max(size.Z, 0.02))
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = size.X * size.Y * size.Z > 0.08
	if mat == M.Metal then
		p.Reflectance = 0.08
	end
	p.Parent = B.model
	weld(B.bones[bone], p)
	B.count += 1
	return p
end

-- ellipsoid
local function ell(B: Ctx, bone: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?): Part
	local p = base(B, bone, size, cf, color, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = SPHERE
	m.Parent = p
	return p
end

local function block(B: Ctx, bone: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?): Part
	return base(B, bone, size, cf, color, mat)
end

local function ball(B: Ctx, bone: string, pos: Vector3, d: number, color: Color3, mat: Enum.Material?): Part
	local p = base(B, bone, V3(d, d, d), CF(pos), color, mat)
	p.Shape = BALL
	return p
end

-- cylinder from a to b
local function cyl(B: Ctx, bone: string, a: Vector3, b: Vector3, d: number, color: Color3, mat: Enum.Material?): Part
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b + V3(1e-4, 0, 1e-4)) * ANG(0, math.pi / 2, 0)
	local p = base(B, bone, V3(len, d, d), cf, color, mat)
	p.Shape = CYL
	return p
end

-- cylinder lying along an explicit frame's X axis
local function cylAt(B: Ctx, bone: string, cf: CFrame, len: number, d: number, color: Color3, mat: Enum.Material?): Part
	local p = base(B, bone, V3(len, d, d), cf, color, mat)
	p.Shape = CYL
	return p
end

local function wedge(B: Ctx, bone: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?): WedgePart
	local p = Instance.new("WedgePart")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = B.model
	weld(B.bones[bone], p)
	B.count += 1
	return p
end

-- capsule: cylinder with ball ends
local function capsule(B: Ctx, bone: string, a: Vector3, b: Vector3, d: number, color: Color3, mat: Enum.Material?)
	cyl(B, bone, a, b, d, color, mat)
	ball(B, bone, a, d, color, mat)
	ball(B, bone, b, d, color, mat)
end

local function glow(p: BasePart, color: Color3)
	p.Material = M.Neon
	p.Color = color
	p.CastShadow = false
end

local function light(B: Ctx, bone: string, color: Color3, range: number, brightness: number?)
	if B.q < 2 then
		return
	end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1.2
	l.Shadows = false
	l.Parent = B.bones[bone]
end

----------------------------------------------------------------------------------------------------
-- skeleton
----------------------------------------------------------------------------------------------------
local function makeBone(B: Ctx, name: string, pos: Vector3, parent: string?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = V3(0.2, 0.2, 0.2)
	p.CFrame = CF(pos)
	p.Transparency = 1
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = B.model
	B.bones[name] = p
	B.joints[name] = pos
	if parent then
		local pb = B.bones[parent]
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = pb
		m.Part1 = p
		m.C0 = pb.CFrame:ToObjectSpace(CF(pos))
		m.C1 = CFrame.identity
		m.Parent = p
	end
end

local function skeleton(B: Ctx)
	local P, s = B.P, B.s
	local ankle = 0.38 * s * P.foot
	local knee = ankle + P.shin * s
	local hip = knee + P.thigh * s
	local waist = hip + P.pelvis * s
	local shoulder = waist + P.torso * s
	local neck = shoulder + 0.06 * s
	local headC = neck + (P.neck + P.head * 0.5) * s
	local sw, hx = P.sw * s, P.hip * s
	local elbow = shoulder - P.upper * s
	local wrist = elbow - P.fore * s
	local splay = 0.06 * s
	P.ankleY, P.kneeY, P.hipY, P.waistY, P.shoulderY, P.neckY, P.headY = ankle, knee, hip, waist, shoulder, neck, headC
	P.top = headC + P.head * 0.55 * s
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V3(1, 0.2, 1)
	root.CFrame = CF(0, 0.1, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = B.model
	B.bones.Root = root
	B.model.PrimaryPart = root
	makeBone(B, "Pelvis", V3(0, hip + 0.1 * s, 0), "Root")
	makeBone(B, "Chest", V3(0, waist, 0), "Pelvis")
	makeBone(B, "Head", V3(0, neck, 0), "Chest")
	for _, side in { -1, 1 } do
		local n = side > 0 and "R" or "L"
		makeBone(B, "UpperArm" .. n, V3(side * sw, shoulder - 0.12 * s, 0), "Chest")
		makeBone(B, "Forearm" .. n, V3(side * (sw + splay), elbow, 0), "UpperArm" .. n)
		makeBone(B, "Hand" .. n, V3(side * (sw + splay * 1.6), wrist, 0), "Forearm" .. n)
		makeBone(B, "Thigh" .. n, V3(side * hx, hip, 0), "Pelvis")
		makeBone(B, "Shin" .. n, V3(side * (hx + 0.02 * s), knee, -0.02 * s), "Thigh" .. n)
		makeBone(B, "Foot" .. n, V3(side * (hx + 0.03 * s), ankle, 0), "Shin" .. n)
	end
end

----------------------------------------------------------------------------------------------------
-- colours and look resolution
----------------------------------------------------------------------------------------------------
local function resolveColours(look: { [string]: any }): { [string]: Color3 }
	local c = look.c or {}
	local h = function(k: string, fb: Color3): Color3
		return Color.hex(c[k], fb)
	end
	local col: { [string]: Color3 } = {}
	col.skin = h("skin", Color3.fromRGB(241, 201, 165))
	col.shirt = h("shirt", Color3.fromRGB(80, 90, 120))
	col.sleeve = h("sleeve", col.shirt)
	col.accent = h("accent", Color3.fromRGB(233, 196, 106))
	col.pants = h("pants", Color.shade(col.shirt, -0.3))
	col.boot = h("boot", Color.shade(col.pants, -0.3))
	col.glove = h("glove", col.boot)
	col.belt = h("belt", col.accent)
	col.coat = h("coat", Color.shade(col.shirt, -0.25))
	col.cape = h("cape", col.accent)
	col.helm = h("helm", col.shirt)
	col.eye = h("eye", Color3.fromRGB(70, 50, 35))
	col.energy = h("energy", col.accent)
	col.trim = h("trim", Color.shade(col.accent, 0.25))
	local hair = look.hair or {}
	col.hair = Color.hex(hair[1], Color3.fromRGB(40, 30, 25))
	col.lip = Color.shade(col.skin:Lerp(Color3.fromRGB(170, 70, 70), 0.35), -0.15)
	col.skinDark = Color.shade(col.skin, -0.14)
	return col
end

----------------------------------------------------------------------------------------------------
-- hands
----------------------------------------------------------------------------------------------------
-- pose: open | fist | grip | cast
local function hand(B: Ctx, side: number, pose: string)
	local n = side > 0 and "R" or "L"
	local bone = "Hand" .. n
	local w = B.joints[bone]
	local s = B.s * B.P.hand
	local c = B.col.glove
	local bare = B.has.bareHands
	if bare then
		c = B.col.skin
	end
	local mat = (B.look.outfit == "armor" or B.has.gauntletHands) and M.Metal or M.SmoothPlastic
	-- palm and back of the hand
	local palmC = w + V3(side * 0.02 * s, -0.2 * s, 0)
	ell(B, bone, CF(palmC), V3(0.24 * s, 0.38 * s, 0.34 * s), c, mat)
	ball(B, bone, w + V3(0, -0.03 * s, 0), 0.26 * s, c, mat)
	-- knuckle ridge
	ell(B, bone, CF(palmC + V3(side * 0.02 * s, -0.13 * s, 0)), V3(0.22 * s, 0.13 * s, 0.35 * s), Color.shade(c, -0.05), mat)
	if B.q < 2 then
		return
	end
	local fd = 0.088 * s
	local zs = { -0.105, -0.035, 0.035, 0.105 }
	local lens = { 0.21, 0.24, 0.23, 0.18 }
	for i = 1, 4 do
		local z = zs[i] * s
		local len = lens[i] * s
		local root = palmC + V3(side * 0.01 * s, -0.17 * s, z)
		if pose == "fist" or pose == "grip" then
			-- curled fingers: a short segment forward, then down and back toward the palm
			local mid = root + V3(side * -0.02 * s, -0.06 * s, -0.08 * s)
			local tip = mid + V3(side * -0.06 * s, 0.03 * s, 0.02 * s)
			if pose == "grip" then
				mid = root + V3(side * -0.08 * s, -0.04 * s, 0)
				tip = mid + V3(side * -0.06 * s, 0.07 * s, 0)
			end
			capsule(B, bone, root, mid, fd, c, mat)
			capsule(B, bone, mid, tip, fd * 0.92, c, mat)
		else
			local spread = (pose == "cast") and (i - 2.5) * 0.05 or (i - 2.5) * 0.02
			local curl = (pose == "cast") and 0.02 or 0.05
			local mid = root + V3(side * -curl * s, -len * 0.55, spread * s)
			local tip = mid + V3(side * -curl * 1.4 * s, -len * 0.45, spread * 0.6 * s)
			capsule(B, bone, root, mid, fd, c, mat)
			capsule(B, bone, mid, tip, fd * 0.9, c, mat)
		end
	end
	-- thumb, angled forward and in
	local tr = palmC + V3(side * -0.06 * s, -0.02 * s, -0.13 * s)
	local tm = tr + V3(side * -0.05 * s, -0.08 * s, -0.06 * s)
	local tt = tm + V3(side * -0.02 * s, -0.08 * s, pose == "fist" and 0.04 * s or -0.02 * s)
	capsule(B, bone, tr, tm, fd * 1.1, c, mat)
	capsule(B, bone, tm, tt, fd, c, mat)
end

----------------------------------------------------------------------------------------------------
-- arms and legs
----------------------------------------------------------------------------------------------------
local function arm(B: Ctx, side: number)
	local n = side > 0 and "R" or "L"
	local P, s, col, look = B.P, B.s, B.col, B.look
	local sh, el, wr = B.joints["UpperArm" .. n], B.joints["Forearm" .. n], B.joints["Hand" .. n]
	local bare = look.outfit == "bare"
	local sleeveC = bare and col.skin or (look.outfit == "jacket" or look.outfit == "trench" or look.outfit == "labcoat" or look.outfit == "hoodie") and col.coat or col.sleeve
	local robot = look.body == "robot" or look.body == "mech"
	local cyber = side > 0 and B.has.cyberarm
	local mat = robot and M.Metal or M.SmoothPlastic
	if cyber then
		sleeveC = Color3.fromRGB(150, 160, 175)
		mat = M.Metal
	end
	local ar, fr = P.armR * s, P.foreR * s
	-- deltoid, a smooth upper arm and the biceps
	ell(B, "UpperArm" .. n, CF(sh + V3(side * 0.03 * s, 0.0, 0)), V3(ar * 2.35, ar * 2.3, ar * 2.3), sleeveC, mat)
	capsule(B, "UpperArm" .. n, sh + V3(0, -ar * 0.4, 0), el, ar * 1.7, sleeveC, mat)
	ell(B, "UpperArm" .. n, CF(sh:Lerp(el, 0.5) + V3(0, 0, -ar * 0.12)), V3(ar * 1.95, (sh - el).Magnitude * 0.72, ar * 2.0), sleeveC, mat)
	-- forearm (thicker near the elbow)
	local foreC = (bare and not cyber) and col.skin or sleeveC
	if look.outfit == "robe" then
		foreC = col.sleeve
	end
	capsule(B, "Forearm" .. n, el, wr, fr * 1.6, foreC, mat)
	ell(B, "Forearm" .. n, CF(el:Lerp(wr, 0.3)), V3(fr * 2.1, (el - wr).Magnitude * 0.62, fr * 2.1), foreC, mat)
	if robot then
		cyl(B, "Forearm" .. n, el:Lerp(wr, 0.3), el:Lerp(wr, 0.32), fr * 2.4, col.accent, M.Metal)
	end
	if cyber then
		for i = 1, 3 do
			local y = el:Lerp(wr, i * 0.25)
			cyl(B, "Forearm" .. n, y + V3(0, 0.02 * s, 0), y - V3(0, 0.02 * s, 0), fr * 2.25, Color3.fromRGB(80, 88, 100), M.Metal)
		end
		local g = ell(B, "UpperArm" .. n, CF((sh + el) / 2 + V3(side * ar * 0.9, 0, 0)), V3(0.06 * s, (sh - el).Magnitude * 0.7, 0.08 * s), col.energy)
		glow(g, col.energy)
	end
	-- gloves and cuffs
	local gloveLong = not bare and (look.outfit == "suit" or look.outfit == "armor" or B.has.longGlove)
	if look.outfit == "armor" or B.has.gauntletHands then
		-- vambrace
		ell(B, "Forearm" .. n, CF(el:Lerp(wr, 0.6)), V3(fr * 2.5, (el - wr).Magnitude * 0.7, fr * 2.5), Color.shade(col.glove, 0.06), M.Metal)
		cyl(B, "Forearm" .. n, el:Lerp(wr, 0.28), el:Lerp(wr, 0.31), fr * 2.55, col.accent, M.Metal)
	elseif gloveLong then
		local cuffTop = el:Lerp(wr, 0.55)
		cyl(B, "Forearm" .. n, cuffTop, wr, fr * 2.18, col.glove)
		cyl(B, "Forearm" .. n, cuffTop, cuffTop + V3(0, -0.06 * s, 0), fr * 2.4, Color.shade(col.glove, 0.12))
	end
	if look.outfit == "robe" then
		-- wide bell sleeve
		ell(B, "Forearm" .. n, CF(el:Lerp(wr, 0.72) + V3(0, -0.05 * s, 0)), V3(fr * 3.4, (el - wr).Magnitude * 0.62, fr * 3.4), col.sleeve, M.Fabric)
		cyl(B, "Forearm" .. n, el:Lerp(wr, 1.0), el:Lerp(wr, 1.04), fr * 3.3, col.accent, M.Fabric)
	end
	if B.has.glowlines and B.q >= 2 then
		local g = ell(B, "Forearm" .. n, CF(el:Lerp(wr, 0.5) + V3(side * fr * 0.95, 0, 0)), V3(0.05 * s, (el - wr).Magnitude * 0.7, 0.06 * s), col.energy)
		glow(g, col.energy)
	end
end

local function leg(B: Ctx, side: number)
	local n = side > 0 and "R" or "L"
	local P, s, col, look = B.P, B.s, B.col, B.look
	local hp, kn, an = B.joints["Thigh" .. n], B.joints["Shin" .. n], B.joints["Foot" .. n]
	local tr, sr = P.thighR * s, P.shinR * s
	local robot = look.body == "robot" or look.body == "mech"
	local mat = robot and M.Metal or M.SmoothPlastic
	local pc = col.pants
	-- thigh
	capsule(B, "Thigh" .. n, hp, kn, sr * 2.0, pc, mat)
	ell(B, "Thigh" .. n, CF(hp:Lerp(kn, 0.4)), V3(tr * 2.05, (hp - kn).Magnitude * 0.95, tr * 2.1), pc, mat)
	-- shin with calf
	capsule(B, "Shin" .. n, kn, an, sr * 1.65, pc, mat)
	if not robot then
		ell(B, "Shin" .. n, CF(kn:Lerp(an, 0.3) + V3(0, 0, sr * 0.35)), V3(sr * 1.8, (kn - an).Magnitude * 0.55, sr * 1.7), pc)
	end
	-- boots: shaft, cuff, foot, sole and toe cap
	local bootTop = kn:Lerp(an, (look.outfit == "bare" or B.has.shortBoot) and 0.78 or 0.42)
	local bc = col.boot
	local bmat = (look.outfit == "armor" or robot) and M.Metal or M.Leather
	if B.has.sneakers then
		bmat = M.SmoothPlastic
		bootTop = kn:Lerp(an, 0.85)
	end
	cyl(B, "Shin" .. n, bootTop, an + V3(0, -0.05 * s, 0), sr * 2.22, bc, bmat)
	cyl(B, "Shin" .. n, bootTop, bootTop + V3(0, -0.07 * s, 0), sr * 2.42, Color.shade(bc, 0.14), bmat)
	local f = P.foot * s
	local footC = an + V3(0, -0.2 * s, -0.17 * f)
	ell(B, "Foot" .. n, CF(footC), V3(0.5 * f, 0.38 * s, 0.98 * f), bc, bmat)
	ell(B, "Foot" .. n, CF(footC + V3(0, -0.02 * s, -0.24 * f)), V3(0.46 * f, 0.3 * s, 0.55 * f), Color.shade(bc, 0.05), bmat)
	block(B, "Foot" .. n, CF(an.X, 0.04 * s, footC.Z), V3(0.5 * f, 0.08 * s, 0.98 * f), Color3.fromRGB(28, 28, 32), M.Rubber)
	if B.has.sneakers then
		block(B, "Foot" .. n, CF(an.X, 0.1 * s, footC.Z), V3(0.52 * f, 0.06 * s, 1.0 * f), Color3.new(1, 1, 1))
	end
	if look.outfit == "armor" then
		-- knee guard and greave ridge
		ell(B, "Shin" .. n, CF(kn + V3(0, -0.02 * s, -sr * 0.75)), V3(sr * 1.7, sr * 1.7, sr * 1.0), col.accent, M.Metal)
		ell(B, "Shin" .. n, CF(kn:Lerp(an, 0.62) + V3(0, 0, -sr * 0.55)), V3(sr * 1.2, (kn - an).Magnitude * 0.45, sr * 0.9), Color.shade(bc, 0.08), M.Metal)
	end
	if B.has.kneepads then
		ell(B, "Shin" .. n, CF(kn + V3(0, -0.02 * s, -sr * 0.8)), V3(sr * 1.8, sr * 1.6, sr * 0.9), Color.shade(col.boot, 0.15), M.Rubber)
	end
	if look.outfit == "suit" and B.q >= 2 and not robot then
		-- side seam piping
		local g = ell(B, "Thigh" .. n, CF(hp:Lerp(kn, 0.5) + V3(side * tr * 0.98, 0, 0)), V3(0.05 * s, (hp - kn).Magnitude * 0.9, 0.07 * s), col.accent)
		if B.has.glowlines then
			glow(g, col.energy)
		end
	end
	if B.has.jetboots then
		local j = cyl(B, "Foot" .. n, an + V3(0, -0.05 * s, 0.25 * s), an + V3(0, -0.3 * s, 0.25 * s), 0.18 * s, col.accent, M.Metal)
		j.Name = "Thruster"
	end
end

----------------------------------------------------------------------------------------------------
-- emblems (all simple geometric marks)
----------------------------------------------------------------------------------------------------
local function emblem(B: Ctx, kind: string, at: CFrame, size: number, color: Color3, glowIt: boolean?)
	if kind == "none" or B.q < 2 then
		return
	end
	local s = size
	local parts: { BasePart } = {}
	local function add(p: BasePart)
		table.insert(parts, p)
	end
	local disc = function(cf: CFrame, d: number, c: Color3)
		local p = cylAt(B, "Chest", cf * ANG(0, math.pi / 2, 0), 0.04, d, c)
		add(p)
	end
	if kind == "sun" then
		disc(at, s * 0.5, color)
		for i = 0, 7 do
			local a = i * math.pi / 4
			add(block(B, "Chest", at * ANG(0, 0, a) * CF(0, s * 0.38, 0), V3(s * 0.08, s * 0.2, 0.04), color))
		end
	elseif kind == "bolt" then
		add(block(B, "Chest", at * CF(s * 0.06, s * 0.15, 0) * ANG(0, 0, rad(-25)), V3(s * 0.14, s * 0.42, 0.04), color))
		add(block(B, "Chest", at * CF(0, 0, 0) * ANG(0, 0, rad(60)), V3(s * 0.12, s * 0.3, 0.04), color))
		add(block(B, "Chest", at * CF(-s * 0.06, -s * 0.17, 0) * ANG(0, 0, rad(-25)), V3(s * 0.14, s * 0.42, 0.04), color))
	elseif kind == "flame" then
		add(ell(B, "Chest", at * CF(0, -s * 0.05, 0), V3(s * 0.4, s * 0.5, 0.05), color))
		add(ell(B, "Chest", at * CF(-s * 0.09, s * 0.2, 0) * ANG(0, 0, rad(15)), V3(s * 0.16, s * 0.34, 0.05), color))
		add(ell(B, "Chest", at * CF(s * 0.1, s * 0.15, 0) * ANG(0, 0, rad(-20)), V3(s * 0.14, s * 0.28, 0.05), color))
	elseif kind == "flake" then
		for i = 0, 2 do
			add(block(B, "Chest", at * ANG(0, 0, i * math.pi / 3), V3(s * 0.09, s * 0.6, 0.04), color))
		end
	elseif kind == "leaf" then
		add(ell(B, "Chest", at * ANG(0, 0, rad(35)), V3(s * 0.3, s * 0.6, 0.05), color))
		add(block(B, "Chest", at * ANG(0, 0, rad(35)) * CF(0, 0, -0.01), V3(s * 0.03, s * 0.5, 0.04), Color.shade(color, -0.3)))
	elseif kind == "moon" then
		add(ell(B, "Chest", at, V3(s * 0.55, s * 0.55, 0.04), color))
		add(ell(B, "Chest", at * CF(s * 0.14, s * 0.06, -0.012), V3(s * 0.46, s * 0.46, 0.04), B.col.shirt))
	elseif kind == "hex" then
		for i = 0, 2 do
			add(block(B, "Chest", at * ANG(0, 0, i * math.pi / 3), V3(s * 0.46, s * 0.27, 0.04), color))
		end
		add(cylAt(B, "Chest", at * CF(0, 0, -0.015) * ANG(0, math.pi / 2, 0), 0.04, s * 0.22, Color.shade(color, 0.35)))
	elseif kind == "chevron" then
		add(block(B, "Chest", at * CF(-s * 0.12, 0, 0) * ANG(0, 0, rad(-40)), V3(s * 0.12, s * 0.42, 0.04), color))
		add(block(B, "Chest", at * CF(s * 0.12, 0, 0) * ANG(0, 0, rad(40)), V3(s * 0.12, s * 0.42, 0.04), color))
		add(block(B, "Chest", at * CF(0, -s * 0.2, 0), V3(s * 0.1, s * 0.12, 0.04), color))
	elseif kind == "star4" then
		add(block(B, "Chest", at * ANG(0, 0, rad(45)), V3(s * 0.26, s * 0.26, 0.04), color))
		add(block(B, "Chest", at, V3(s * 0.08, s * 0.55, 0.04), color))
		add(block(B, "Chest", at, V3(s * 0.55, s * 0.08, 0.04), color))
	elseif kind == "eye" then
		add(ell(B, "Chest", at, V3(s * 0.56, s * 0.3, 0.04), color))
		add(ell(B, "Chest", at * CF(0, 0, -0.012), V3(s * 0.2, s * 0.2, 0.04), B.col.shirt))
	elseif kind == "gear" then
		disc(at, s * 0.4, color)
		for i = 0, 5 do
			add(block(B, "Chest", at * ANG(0, 0, i * math.pi / 3) * CF(0, s * 0.24, 0), V3(s * 0.12, s * 0.12, 0.04), color))
		end
		disc(at * CF(0, 0, -0.012), s * 0.16, B.col.shirt)
	elseif kind == "wave" then
		for i = -1, 1 do
			add(ell(B, "Chest", at * CF(i * s * 0.17, (i % 2 == 0) and s * 0.04 or -s * 0.04, 0), V3(s * 0.2, s * 0.12, 0.04), color))
		end
	elseif kind == "crest" then
		add(wedge(B, "Chest", at * CF(0, -s * 0.06, 0) * ANG(0, 0, math.pi) * ANG(0, math.pi / 2, 0), V3(0.04, s * 0.45, s * 0.36), color))
		add(block(B, "Chest", at * CF(0, s * 0.18, 0), V3(s * 0.36, s * 0.1, 0.04), color))
	end
	if glowIt then
		for _, p in parts do
			glow(p, color)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- torso and outfits
----------------------------------------------------------------------------------------------------
local function torso(B: Ctx)
	local P, s, col, look = B.P, B.s, B.col, B.look
	local hipY, waistY, shY = P.hipY, P.waistY, P.shoulderY
	local cw, cd, ww = P.chestW * s, P.chestD * s, P.waistW * s
	local outfit = look.outfit
	local bare = outfit == "bare"
	local robot = look.body == "robot" or look.body == "mech"
	local shirt = bare and col.skin or col.shirt
	local tmat = robot and M.Metal or M.SmoothPlastic
	local torsoH = shY - waistY
	-- pelvis / shorts
	ell(B, "Pelvis", CF(0, hipY + 0.06 * s, 0.02 * s), V3(ww * 1.02, 0.78 * s, cd * 0.9), col.pants, tmat)
	-- abdomen
	ell(B, "Chest", CF(0, waistY + torsoH * 0.22, 0), V3(ww * 0.98, torsoH * 0.62, cd * 0.86), shirt, tmat)
	-- ribcage and chest
	ell(B, "Chest", CF(0, waistY + torsoH * 0.62, 0), V3(cw, torsoH * 0.72, cd), shirt, tmat)
	-- trapezius
	ell(B, "Chest", CF(0, shY - 0.02 * s, 0.06 * s), V3(cw * 0.72, 0.42 * s, cd * 0.62), shirt, tmat)
	-- neck
	if look.head ~= "helmet" and look.head ~= "visor" then
		cyl(B, "Head", V3(0, shY - 0.1 * s, 0), V3(0, P.neckY + P.neck * s + 0.12 * s, 0), 0.42 * s * math.min(P.head, 1.15), (look.head == "cowl") and col.helm or col.skin)
	end
	if bare and not robot then
		-- muscle definition: pecs and abs
		for _, side in { -1, 1 } do
			ell(B, "Chest", CF(side * cw * 0.2, waistY + torsoH * 0.7, -cd * 0.3), V3(cw * 0.42, torsoH * 0.3, cd * 0.42), Color.shade(col.skin, -0.04))
		end
		if B.q >= 2 then
			for r = 0, 2 do
				for _, side in { -1, 1 } do
					ell(B, "Chest", CF(side * ww * 0.12, waistY + torsoH * (0.1 + r * 0.14), -cd * 0.36), V3(ww * 0.2, torsoH * 0.12, cd * 0.2), Color.shade(col.skin, -0.06))
				end
			end
		end
		-- rope belt / waistband
		cyl(B, "Pelvis", V3(0, hipY + 0.36 * s, 0), V3(0, hipY + 0.26 * s, 0), ww * 1.06, col.belt, M.Fabric).Size = V3(0.1 * s, ww * 1.04, cd * 0.92)
	end
	-- belt
	if not bare and outfit ~= "robe" and not B.has.noBelt then
		local belt = ell(B, "Pelvis", CF(0, hipY + 0.33 * s, 0.01 * s), V3(ww * 1.06, 0.2 * s, cd * 0.94), col.belt, M.Leather)
		belt.Name = "Belt"
		block(B, "Pelvis", CF(0, hipY + 0.33 * s, -cd * 0.46), V3(0.24 * s, 0.2 * s, 0.06 * s), Color.shade(col.accent, 0.15), M.Metal)
	end
	-- outfit layers
	if outfit == "armor" then
		local plate = Color.shade(col.shirt, 0.05)
		ell(B, "Chest", CF(0, waistY + torsoH * 0.64, -0.04 * s), V3(cw * 1.04, torsoH * 0.66, cd * 1.02), plate, M.Metal)
		-- plate trim ridges and abdominal bands
		ell(B, "Chest", CF(0, waistY + torsoH * 0.34, -cd * 0.06), V3(cw * 0.86, 0.12 * s, cd * 0.95), col.accent, M.Metal)
		if B.q >= 2 then
			for r = 0, 2 do
				ell(B, "Chest", CF(0, waistY + torsoH * (0.06 + r * 0.1), -cd * 0.08), V3(ww * (0.92 - r * 0.02), 0.1 * s, cd * 0.86), Color.shade(col.shirt, -0.1 + r * 0.04), M.Metal)
			end
			-- tassets
			for _, side in { -1, 1 } do
				wedge(B, "Pelvis", CF(side * ww * 0.32, hipY - 0.12 * s, -cd * 0.3) * ANG(rad(-8), 0, 0), V3(ww * 0.34, 0.5 * s, 0.1 * s), col.accent, M.Metal)
			end
		end
	elseif outfit == "tactical" then
		local vest = Color.shade(col.shirt, 0.08)
		ell(B, "Chest", CF(0, waistY + torsoH * 0.55, -0.02 * s), V3(cw * 1.04, torsoH * 0.8, cd * 1.06), vest, M.Fabric)
		if B.q >= 2 then
			for i = -1, 1 do
				block(B, "Chest", CF(i * cw * 0.2, waistY + torsoH * 0.3, -cd * 0.52), V3(cw * 0.16, torsoH * 0.18, 0.12 * s), Color.shade(vest, -0.12), M.Fabric)
			end
			for _, side in { -1, 1 } do
				block(B, "Chest", CF(side * cw * 0.22, waistY + torsoH * 0.8, -cd * 0.02) * ANG(0, 0, side * rad(8)), V3(0.12 * s, torsoH * 0.5, cd * 1.08), Color.shade(vest, -0.2), M.Fabric)
			end
			-- holster on the right thigh
			block(B, "ThighR", CF(P.hip * s + P.thighR * s * 1.05, hipY - 0.45 * s, 0) , V3(0.12 * s, 0.4 * s, 0.3 * s), Color.shade(col.boot, 0.05), M.Leather)
		end
	elseif outfit == "jacket" or outfit == "trench" or outfit == "labcoat" or outfit == "hoodie" then
		local cc = col.coat
		local mat = (outfit == "jacket") and M.Leather or M.Fabric
		-- back and sides of the coat, open at the front
		ell(B, "Chest", CF(0, waistY + torsoH * 0.6, 0.08 * s), V3(cw * 1.08, torsoH * 0.78, cd * 0.98), cc, mat)
		for _, side in { -1, 1 } do
			ell(B, "Chest", CF(side * cw * 0.33, waistY + torsoH * 0.45, -cd * 0.12), V3(cw * 0.42, torsoH * 1.0, cd * 0.84), cc, mat)
			if outfit ~= "hoodie" then
				-- lapels
				wedge(B, "Chest", CF(side * cw * 0.17, shY - torsoH * 0.24, -cd * 0.47) * ANG(0, 0, side * rad(18)), V3(0.06 * s, torsoH * 0.36, cw * 0.14), Color.shade(cc, 0.12), mat)
			end
		end
		if outfit == "hoodie" then
			ell(B, "Chest", CF(0, waistY + torsoH * 0.5, -0.03 * s), V3(cw * 1.06, torsoH * 0.95, cd * 1.04), cc, M.Fabric)
			block(B, "Chest", CF(0, waistY + torsoH * 0.18, -cd * 0.53), V3(cw * 0.5, torsoH * 0.2, 0.08 * s), Color.shade(cc, -0.08), M.Fabric)
			if look.head ~= "hood" then
				ell(B, "Chest", CF(0, shY + 0.02 * s, cd * 0.42), V3(cw * 0.62, 0.36 * s, 0.42 * s), Color.shade(cc, -0.05), M.Fabric)
			end
			if B.q >= 2 then
				for _, side in { -1, 1 } do
					cyl(B, "Chest", V3(side * 0.1 * s, shY - 0.1 * s, -cd * 0.52), V3(side * 0.1 * s, shY - torsoH * 0.38, -cd * 0.53), 0.04 * s, col.accent)
				end
			end
		end
		-- collar
		if outfit ~= "hoodie" then
			ell(B, "Chest", CF(0, shY + 0.04 * s, 0.1 * s), V3(cw * 0.7, 0.3 * s, cd * 0.7), Color.shade(cc, 0.06), mat)
		end
		-- coat skirt
		local long = outfit == "trench" or outfit == "labcoat" or B.has.coatTails
		if outfit ~= "hoodie" then
			local skirtH = long and (P.hipY - P.kneeY + 0.25 * s) or 0.55 * s
			for _, side in { -1, 1 } do
				block(B, "Pelvis", CF(side * ww * 0.3, hipY - skirtH * 0.5 + 0.3 * s, 0.12 * s) * ANG(rad(6), 0, side * rad(4)), V3(ww * 0.5, skirtH, cd * 0.12), cc, mat)
				block(B, "Pelvis", CF(side * ww * 0.53, hipY - skirtH * 0.5 + 0.3 * s, -cd * 0.15) * ANG(0, 0, side * rad(6)), V3(0.08 * s, skirtH, cd * 0.7), cc, mat)
			end
		end
		if outfit == "labcoat" and B.q >= 2 then
			for _, side in { -1, 1 } do
				block(B, "Pelvis", CF(side * ww * 0.42, hipY - 0.15 * s, -cd * 0.5), V3(0.34 * s, 0.3 * s, 0.05 * s), Color.shade(cc, -0.06), M.Fabric)
			end
		end
		if B.has.tie then
			wedge(B, "Chest", CF(0, waistY + torsoH * 0.55, -cd * 0.5) * ANG(0, math.pi / 2, math.pi), V3(0.04 * s, torsoH * 0.6, 0.16 * s), Color3.fromRGB(25, 25, 30))
		end
		if B.has.studs and B.q >= 2 then
			for i = 0, 5 do
				ball(B, "Chest", V3(-cw * 0.4 + (i % 3) * 0.08 * s, shY - 0.15 * s - math.floor(i / 3) * 0.12 * s, -cd * 0.35), 0.07 * s, Color3.fromRGB(200, 205, 215), M.Metal)
			end
		end
	elseif outfit == "robe" then
		-- long robe skirt made of overlapping panels down to the ankles
		local skirtH = hipY - P.ankleY * 0.6
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			local r = ww * 0.52
			local cf = CF(math.sin(a) * r, hipY - skirtH * 0.5 + 0.25 * s, -math.cos(a) * r * 0.9) * ANG(0, -a, 0) * ANG(rad(-7), 0, 0)
			local c = (i == 0) and col.accent or col.shirt
			block(B, "Pelvis", cf, V3(ww * 0.36, skirtH, 0.08 * s), c, M.Fabric)
		end
		-- tabard and sash
		block(B, "Chest", CF(0, waistY + torsoH * 0.35, -cd * 0.49), V3(cw * 0.34, torsoH * 0.9, 0.06 * s), col.accent, M.Fabric)
		ell(B, "Pelvis", CF(0, hipY + 0.3 * s, 0), V3(ww * 1.12, 0.24 * s, cd * 1.0), col.belt, M.Fabric)
		ell(B, "Chest", CF(0, shY + 0.02 * s, 0.08 * s), V3(cw * 0.86, 0.34 * s, cd * 0.86), Color.shade(col.shirt, 0.08), M.Fabric)
	elseif outfit == "overalls" then
		block(B, "Chest", CF(0, waistY + torsoH * 0.3, -cd * 0.4), V3(cw * 0.56, torsoH * 0.55, 0.1 * s), col.pants, M.Fabric)
		for _, side in { -1, 1 } do
			block(B, "Chest", CF(side * cw * 0.22, waistY + torsoH * 0.72, -cd * 0.12) * ANG(rad(-10), 0, 0), V3(0.1 * s, torsoH * 0.6, cd * 1.02), col.pants, M.Fabric)
			ball(B, "Chest", V3(side * cw * 0.22, waistY + torsoH * 0.55, -cd * 0.47), 0.1 * s, col.belt, M.Metal)
		end
	elseif outfit == "suit" and not robot and B.q >= 2 then
		-- contrasting shoulder yoke and a slim collar
		ell(B, "Chest", CF(0, waistY + torsoH * 0.84, -0.01 * s), V3(cw * 1.0, torsoH * 0.3, cd * 1.03), col.accent)
		ell(B, "Chest", CF(0, waistY + torsoH * 0.77, -0.02 * s), V3(cw * 0.95, torsoH * 0.26, cd * 1.04), col.shirt)
		ell(B, "Chest", CF(0, shY + 0.02 * s, 0), V3(0.62 * s, 0.16 * s, 0.56 * s), col.accent)
		if B.has.glowlines then
			for _, side in { -1, 1 } do
				glow(ell(B, "Chest", CF(side * cw * 0.2, waistY + torsoH * 0.35, -cd * 0.42) * ANG(0, 0, side * rad(-12)), V3(0.05 * s, torsoH * 0.5, 0.05 * s), col.energy), col.energy)
			end
		end
	end
	if B.has.glowlines and outfit ~= "suit" and B.q >= 2 then
		local g = ell(B, "Chest", CF(0, waistY + torsoH * 0.5, -cd * 0.5), V3(0.06 * s, torsoH * 0.7, 0.05 * s), col.energy)
		glow(g, col.energy)
	end
	-- emblem on the chest
	local em = look.emblem or "none"
	if outfit == "jacket" or outfit == "trench" or outfit == "labcoat" or outfit == "hoodie" or outfit == "overalls" then
		if em ~= "none" then
			emblem(B, em, CF(0, waistY + torsoH * 0.62, -cd * 0.55), 0.42 * s, col.accent)
		end
	elseif outfit == "robe" then
		emblem(B, em, CF(0, waistY + torsoH * 0.6, -cd * 0.53), 0.36 * s, col.shirt)
	else
		local glowIt = B.has.glowlines or robot or look.head == "android"
		emblem(B, em, CF(0, waistY + torsoH * 0.66, -cd * 0.52), 0.56 * s, glowIt and col.energy or col.accent, glowIt)
		if glowIt then
			light(B, "Chest", col.energy, 6, 0.8)
		end
	end
	-- pauldrons and collars
	if B.has.pauldrons then
		for _, side in { -1, 1 } do
			local n = side > 0 and "R" or "L"
			local sh = B.joints["UpperArm" .. n]
			local ar = P.armR * s
			local pd = ell(B, "UpperArm" .. n, CF(sh + V3(side * ar * 0.25, ar * 0.45, 0)) * ANG(0, 0, side * rad(-18)), V3(ar * 2.9, ar * 1.7, ar * 2.75), Color.shade(col.shirt, 0.18), M.Metal)
			pd.Name = "Pauldron"
			ell(B, "UpperArm" .. n, CF(sh + V3(side * ar * 0.4, ar * 0.05, 0)) * ANG(0, 0, side * rad(-18)), V3(ar * 2.7, ar * 0.32, ar * 2.6), col.accent, M.Metal)
		end
	end
	if B.has.collar then
		ell(B, "Chest", CF(0, shY + 0.1 * s, 0.18 * s) * ANG(rad(-20), 0, 0), V3(cw * 0.8, 0.5 * s, 0.14 * s), Color.shade(col.cape, -0.1), M.Fabric)
	end
	if B.has.sash then
		block(B, "Chest", CF(0, waistY + torsoH * 0.5, -0.02 * s) * ANG(0, 0, rad(38)), V3(0.22 * s, torsoH * 1.3, cd * 1.04), col.accent, M.Fabric)
	end
	if B.has.scarf then
		ell(B, "Chest", CF(0, shY + 0.06 * s, 0), V3(cw * 0.6, 0.3 * s, cd * 0.82), col.accent, M.Fabric)
		block(B, "Chest", CF(-0.2 * s, shY - 0.3 * s, cd * 0.45) * ANG(rad(15), 0, rad(8)), V3(0.24 * s, 0.7 * s, 0.06 * s), col.accent, M.Fabric)
	end
	if B.has.bandana then
		ell(B, "Chest", CF(0, shY + 0.04 * s, -0.04 * s), V3(cw * 0.66, 0.26 * s, cd * 0.86), col.accent, M.Fabric)
		wedge(B, "Chest", CF(0, shY - 0.14 * s, -cd * 0.42) * ANG(0, math.pi / 2, math.pi), V3(0.05 * s, 0.32 * s, 0.4 * s), col.accent, M.Fabric)
	end
	if B.has.bandolier then
		block(B, "Chest", CF(0, waistY + torsoH * 0.55, 0) * ANG(0, 0, rad(-35)), V3(0.16 * s, torsoH * 1.25, cd * 1.08), Color.shade(col.belt, -0.2), M.Leather)
		if B.q >= 2 then
			for i = -1, 1 do
				ball(B, "Chest", V3(i * 0.26 * s, waistY + torsoH * (0.55 - i * 0.2), -cd * 0.56), 0.18 * s, Color3.fromRGB(45, 45, 52), M.Metal)
			end
		end
	end
	if B.has.badge then
		ell(B, "Chest", CF(-cw * 0.22, waistY + torsoH * 0.72, -cd * 0.5), V3(0.2 * s, 0.24 * s, 0.05 * s), Color3.fromRGB(230, 190, 80), M.Metal)
	end
	if B.has.spots and B.q >= 2 then
		for _ = 1, 10 do
			local a = B.rng:NextNumber(-1, 1)
			ell(B, "Chest", CF(a * cw * 0.36, waistY + B.rng:NextNumber(0.2, 0.9) * torsoH, -cd * 0.47), V3(0.14 * s, 0.1 * s, 0.04 * s), col.trim)
		end
	end
	if B.has.seams and B.q >= 2 then
		for _, x in { -0.2, 0.2 } do
			block(B, "Chest", CF(x * cw, waistY + torsoH * 0.5, -cd * 0.49), V3(0.025 * s, torsoH * 0.8, 0.03 * s), Color.shade(col.shirt, -0.3))
		end
	end
end

----------------------------------------------------------------------------------------------------
-- heads, faces and hair
----------------------------------------------------------------------------------------------------
local function eyes(B: Ctx, hc: Vector3, hs: number, opts: { [string]: any }?)
	local o = opts or {}
	local col = B.col
	local front = -hs * 0.43
	for _, side in { -1, 1 } do
		local ex = side * hs * 0.19
		local ey = hc.Y + hs * 0.04
		if o.glow then
			local g = ell(B, "Head", CF(ex, ey, hc.Z + front) * ANG(0, 0, side * rad(o.slant or 10)), V3(hs * 0.2, hs * 0.08, hs * 0.06), o.color or col.eye)
			glow(g, o.color or col.eye)
		else
			ell(B, "Head", CF(ex, ey, hc.Z + front + hs * 0.02), V3(hs * 0.2, hs * (o.big and 0.22 or 0.14), hs * 0.06), Color3.fromRGB(250, 250, 250))
			local ir = o.big and 0.15 or 0.1
			local iris = o.color or col.eye
			if not o.big and Color.lum(iris) > 0.62 then
				iris = Color.shade(iris, -0.5)
			end
			ball(B, "Head", V3(ex + side * -hs * 0.01, ey - hs * 0.005, hc.Z + front - hs * 0.004), hs * ir, iris)
			ball(B, "Head", V3(ex + side * -hs * 0.01, ey - hs * 0.005, hc.Z + front - hs * 0.012), hs * ir * 0.5, Color3.fromRGB(12, 12, 16))
			local hl = ball(B, "Head", V3(ex + side * -hs * 0.03, ey + hs * 0.025, hc.Z + front - hs * 0.03), hs * 0.03, Color3.new(1, 1, 1))
			hl.Material = M.Neon
			-- upper lid line
			if B.q >= 2 and not o.big then
				ell(B, "Head", CF(ex, ey + hs * 0.065, hc.Z + front + hs * 0.012), V3(hs * 0.19, hs * 0.022, hs * 0.06), Color.shade(col.skin, -0.5))
			end
		end
	end
end

local function brows(B: Ctx, hc: Vector3, hs: number, angry: boolean?)
	if B.q < 2 then
		return
	end
	for _, side in { -1, 1 } do
		local tilt = angry and side * rad(22) or side * rad(-6)
		ell(B, "Head", CF(side * hs * 0.2, hc.Y + hs * 0.155, hc.Z - hs * 0.415) * ANG(0, 0, tilt), V3(hs * 0.22, hs * 0.045, hs * 0.07), Color.shade(B.col.hair, -0.1))
	end
end

local function faceFeatures(B: Ctx, hc: Vector3, hs: number)
	local col = B.col
	-- nose
	ell(B, "Head", CF(0, hc.Y - hs * 0.06, hc.Z - hs * 0.47) * ANG(rad(-12), 0, 0), V3(hs * 0.1, hs * 0.18, hs * 0.13), col.skinDark)
	-- mouth
	local angry = B.has.angry
	ell(B, "Head", CF(0, hc.Y - hs * 0.24, hc.Z - hs * 0.42), V3(hs * (angry and 0.24 or 0.2), hs * 0.04, hs * 0.05), col.lip)
	if not angry and B.q >= 2 then
		for _, side in { -1, 1 } do
			ell(B, "Head", CF(side * hs * 0.1, hc.Y - hs * 0.22, hc.Z - hs * 0.41) * ANG(0, 0, side * rad(30)), V3(hs * 0.07, hs * 0.03, hs * 0.04), col.lip)
		end
	end
	-- ears
	for _, side in { -1, 1 } do
		ell(B, "Head", CF(side * hs * 0.47, hc.Y - hs * 0.02, hc.Z + hs * 0.02), V3(hs * 0.1, hs * 0.24, hs * 0.16), col.skin)
	end
end

local function hair(B: Ctx, hc: Vector3, hs: number)
	local style = (B.look.hair or {})[2] or "short"
	local c = B.col.hair
	local mat = M.SmoothPlastic
	if style == "bald" then
		return
	end
	if style == "flame" then
		for i = 0, 6 do
			local a = (i - 3) * 0.32
			local f = ell(B, "Head", CF(hc + V3(math.sin(a) * hs * 0.3, hs * 0.42, math.cos(a) * hs * 0.1 + hs * 0.1)) * ANG(rad(-20), 0, -a * 0.6), V3(hs * 0.26, hs * (0.5 + (i % 2) * 0.2), hs * 0.26), c)
			glow(f, i % 2 == 0 and B.col.energy or c)
		end
		return
	end
	-- the cap of hair every style starts from
	ell(B, "Head", CF(hc + V3(0, hs * 0.16, hs * 0.05)), V3(hs * 0.97, hs * 0.8, hs * 0.98), c, mat)
	if style == "short" or style == "messy" or style == "spiky" or style == "curly" then
		local n = (style == "curly") and 14 or (style == "spiky") and 9 or 7
		for i = 1, n do
			local a = (i / n) * math.pi * 2
			local r = hs * (style == "curly" and 0.42 or 0.36)
			local p = hc + V3(math.cos(a) * r * 0.9, hs * (0.42 + B.rng:NextNumber(-0.04, 0.08)), math.sin(a) * r + hs * 0.06)
			if style == "spiky" then
				wedge(B, "Head", CF(p) * ANG(0, -a, 0) * ANG(rad(-25), 0, 0), V3(hs * 0.18, hs * 0.36, hs * 0.22), c)
			else
				ell(B, "Head", CF(p) * ANG(B.rng:NextNumber(-0.4, 0.4), 0, B.rng:NextNumber(-0.4, 0.4)), V3(hs * 0.32, hs * 0.26, hs * 0.32) * (style == "curly" and 0.9 or 1), c)
			end
		end
		-- front fringe
		ell(B, "Head", CF(hc + V3(hs * 0.1, hs * 0.33, -hs * 0.38)) * ANG(0, 0, rad(-15)), V3(hs * 0.5, hs * 0.2, hs * 0.2), c)
	elseif style == "swept" then
		ell(B, "Head", CF(hc + V3(hs * 0.12, hs * 0.4, -hs * 0.18)) * ANG(rad(-10), 0, rad(-18)), V3(hs * 0.8, hs * 0.34, hs * 0.66), c)
		ell(B, "Head", CF(hc + V3(-hs * 0.3, hs * 0.3, -hs * 0.3)) * ANG(0, 0, rad(25)), V3(hs * 0.36, hs * 0.22, hs * 0.3), c)
	elseif style == "long" or style == "ponytail" or style == "braid" or style == "bun" then
		-- a centre parting with the fringe swept to both sides
		for _, side in { -1, 1 } do
			ell(B, "Head", CF(hc + V3(side * hs * 0.2, hs * 0.3, -hs * 0.3)) * ANG(rad(-20), 0, side * rad(-28)), V3(hs * 0.42, hs * 0.2, hs * 0.36), c)
		end
		if style == "long" then
			ell(B, "Head", CF(hc + V3(0, -hs * 0.2, hs * 0.3)), V3(hs * 0.98, hs * 1.15, hs * 0.5), c)
			for _, side in { -1, 1 } do
				ell(B, "Head", CF(hc + V3(side * hs * 0.44, -hs * 0.1, -hs * 0.05)), V3(hs * 0.18, hs * 0.85, hs * 0.38), c)
			end
		elseif style == "ponytail" then
			ell(B, "Head", CF(hc + V3(0, hs * 0.1, hs * 0.55)) * ANG(rad(30), 0, 0), V3(hs * 0.28, hs * 0.7, hs * 0.28), c)
		elseif style == "braid" then
			for i = 0, 4 do
				ball(B, "Head", hc + V3(0, hs * (0.05 - i * 0.2), hs * (0.5 + i * 0.03)), hs * (0.26 - i * 0.02), c)
			end
		else
			ball(B, "Head", hc + V3(0, hs * 0.5, hs * 0.32), hs * 0.42, c)
		end
	elseif style == "mohawk" then
		for i = 0, 5 do
			wedge(B, "Head", CF(hc + V3(0, hs * (0.48 + (i % 2) * 0.04), -hs * 0.3 + i * hs * 0.13)) * ANG(rad(-30 + i * 10), 0, 0), V3(hs * 0.12, hs * 0.5, hs * 0.2), c)
		end
	end
end

local function head(B: Ctx)
	local P, s, col, look = B.P, B.s, B.col, B.look
	local hs = P.head * s
	local hc = V3(0, P.headY, -0.02 * s)
	local kind = look.head or "face"
	local skin = col.skin
	if kind == "alien" then
		ell(B, "Head", CF(hc + V3(0, hs * 0.08, hs * 0.06)), V3(hs * 0.86, hs * 1.22, hs * 1.08), skin)
		block(B, "Head", CF(hc + V3(0, hs * 0.55, hs * 0.1)), V3(hs * 0.1, hs * 0.2, hs * 0.9), Color.shade(skin, -0.2))
		for _, side in { -1, 1 } do
			local e = ell(B, "Head", CF(hc + V3(side * hs * 0.2, hs * 0.02, -hs * 0.42)) * ANG(0, 0, side * rad(-20)), V3(hs * 0.26, hs * 0.16, hs * 0.08), Color3.fromRGB(15, 10, 25), M.Glass)
			e.Reflectance = 0.3
			local g = ball(B, "Head", hc + V3(side * hs * 0.21, hs * 0.03, -hs * 0.46), hs * 0.05, col.energy)
			glow(g, col.energy)
		end
		ell(B, "Head", CF(hc + V3(0, -hs * 0.3, -hs * 0.4)), V3(hs * 0.2, hs * 0.04, hs * 0.05), Color.shade(skin, -0.4))
		return hs, hc
	end
	if kind == "android" then
		ell(B, "Head", CF(hc), V3(hs * 0.88, hs * 1.04, hs * 0.94), skin, M.SmoothPlastic).Reflectance = 0.12
		ell(B, "Head", CF(hc + V3(0, -hs * 0.24, -hs * 0.12)), V3(hs * 0.66, hs * 0.48, hs * 0.72), skin)
		eyes(B, hc, hs, { glow = true, color = col.eye, slant = 0 })
		if B.q >= 2 then
			local l = block(B, "Head", CF(hc + V3(0, hs * 0.3, -hs * 0.42)), V3(hs * 0.04, hs * 0.22, hs * 0.04), col.energy)
			glow(l, col.energy)
			block(B, "Head", CF(hc + V3(0, -hs * 0.06, -hs * 0.47)), V3(hs * 0.03, hs * 0.16, hs * 0.03), Color.shade(skin, -0.3))
			for _, side in { -1, 1 } do
				cylAt(B, "Head", CF(hc + V3(side * hs * 0.45, 0, 0)), hs * 0.06, hs * 0.3, col.accent, M.Metal)
			end
		end
		if B.has.antenna then
			cyl(B, "Head", hc + V3(hs * 0.2, hs * 0.45, 0), hc + V3(hs * 0.3, hs * 0.85, 0), hs * 0.05, col.accent, M.Metal)
			glow(ball(B, "Head", hc + V3(hs * 0.3, hs * 0.88, 0), hs * 0.12, col.energy), col.energy)
		end
		return hs, hc
	end
	if kind == "animal" then
		-- a round critter head with snout, big eyes and cheek tufts
		ell(B, "Head", CF(hc), V3(hs * 1.0, hs * 0.92, hs * 0.94), skin)
		ell(B, "Head", CF(hc + V3(0, -hs * 0.12, -hs * 0.36)), V3(hs * 0.5, hs * 0.36, hs * 0.4), B.has.snout and Color.shade(skin, 0.1) or Color.shade(skin, 0.45))
		if B.has.snout then
			ell(B, "Head", CF(hc + V3(0, -hs * 0.1, -hs * 0.56)), V3(hs * 0.34, hs * 0.24, hs * 0.12), Color.shade(skin, -0.1))
			for _, side in { -1, 1 } do
				ell(B, "Head", CF(hc + V3(side * hs * 0.07, -hs * 0.1, -hs * 0.62)), V3(hs * 0.06, hs * 0.09, hs * 0.03), Color.shade(skin, -0.45))
			end
		else
			ball(B, "Head", hc + V3(0, -hs * 0.04, -hs * 0.55), hs * 0.12, Color3.fromRGB(30, 25, 25))
			for _, side in { -1, 1 } do
				ell(B, "Head", CF(hc + V3(side * hs * 0.4, -hs * 0.14, -hs * 0.12)) * ANG(0, 0, side * rad(30)), V3(hs * 0.3, hs * 0.2, hs * 0.3), Color.shade(skin, 0.45))
			end
		end
		eyes(B, hc + V3(0, hs * 0.06, hs * 0.02), hs, { big = true, color = col.eye })
		ell(B, "Head", CF(hc + V3(0, -hs * 0.28, -hs * 0.44)), V3(hs * 0.14, hs * 0.04, hs * 0.04), Color.shade(skin, -0.5))
		return hs, hc
	end
	if kind == "crystal" then
		local h = ell(B, "Head", CF(hc), V3(hs * 0.9, hs * 1.0, hs * 0.92), skin, M.Glass)
		h.Transparency = 0.1
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			wedge(B, "Head", CF(hc + V3(math.cos(a) * hs * 0.28, hs * 0.38, math.sin(a) * hs * 0.28)) * ANG(0, -a, 0) * ANG(rad(-15), 0, 0), V3(hs * 0.16, hs * 0.34, hs * 0.2), Color.shade(skin, 0.3), M.Glass)
		end
		ell(B, "Head", CF(hc + V3(0, -hs * 0.24, -hs * 0.12)), V3(hs * 0.7, hs * 0.5, hs * 0.74), Color.shade(skin, -0.08), M.Glass)
		eyes(B, hc, hs, { glow = true, color = col.eye, slant = 6 })
		brows(B, hc, hs, true)
		return hs, hc
	end
	if kind == "bark" then
		ell(B, "Head", CF(hc), V3(hs * 0.84, hs * 1.08, hs * 0.86), skin, M.Wood)
		ell(B, "Head", CF(hc + V3(0, -hs * 0.26, -hs * 0.08)), V3(hs * 0.64, hs * 0.5, hs * 0.72), Color.shade(skin, -0.08), M.Wood)
		for i = 0, 3 do
			block(B, "Head", CF(hc + V3((i - 1.5) * hs * 0.18, 0, -hs * 0.43)), V3(hs * 0.04, hs * 0.8, hs * 0.04), Color.shade(skin, -0.3), M.Wood)
		end
		eyes(B, hc, hs, { glow = true, color = col.eye, slant = 0 })
		ell(B, "Head", CF(hc + V3(0, -hs * 0.26, -hs * 0.4)), V3(hs * 0.24, hs * 0.07, hs * 0.05), Color.shade(skin, -0.5))
		return hs, hc
	end
	-- human heads: skull, jaw, cheeks
	ell(B, "Head", CF(hc), V3(hs * 0.9, hs * 1.0, hs * 0.94), skin)
	ell(B, "Head", CF(hc + V3(0, -hs * 0.2, -hs * 0.06)), V3(hs * 0.7, hs * 0.52, hs * 0.66), skin)
	if kind == "helmet" or kind == "visor" then
		local hc2 = col.helm
		local shell = ell(B, "Head", CF(hc + V3(0, hs * 0.03, 0)), V3(hs * 0.98, hs * 1.08, hs * 1.02), hc2, M.Metal)
		shell.Name = "Helmet"
		ell(B, "Head", CF(hc + V3(0, -hs * 0.2, -hs * 0.12)), V3(hs * 0.8, hs * 0.58, hs * 0.84), Color.shade(hc2, -0.06), M.Metal)
		if kind == "visor" then
			local v = ell(B, "Head", CF(hc + V3(0, hs * 0.04, -hs * 0.36)), V3(hs * 0.84, hs * 0.24, hs * 0.36), col.eye, M.Glass)
			v.Transparency = 0.05
			v.Reflectance = 0.25
			local g = ell(B, "Head", CF(hc + V3(0, hs * 0.04, -hs * 0.4)), V3(hs * 0.74, hs * 0.06, hs * 0.3), col.eye)
			glow(g, col.eye)
		else
			eyes(B, hc + V3(0, 0, -hs * 0.06), hs, { glow = true, color = col.eye, slant = 14 })
			-- crest and ear discs
			if B.q >= 2 then
				block(B, "Head", CF(hc + V3(0, hs * 0.5, -hs * 0.05)), V3(hs * 0.1, hs * 0.16, hs * 0.86), col.accent, M.Metal)
				block(B, "Head", CF(hc + V3(0, -hs * 0.26, -hs * 0.5)), V3(hs * 0.26, hs * 0.05, hs * 0.05), Color.shade(hc2, -0.35))
			end
		end
		for _, side in { -1, 1 } do
			cylAt(B, "Head", CF(hc + V3(side * hs * 0.49, 0, 0)), hs * 0.08, hs * 0.32, col.accent, M.Metal)
		end
		if B.has.visorband then
			local g = block(B, "Head", CF(hc + V3(0, hs * 0.04, -hs * 0.48)), V3(hs * 0.72, hs * 0.07, hs * 0.04), col.energy)
			glow(g, col.energy)
		end
		return hs, hc
	end
	-- face
	local glowEyes = kind == "hood" and (B.has.phasing or col.eye ~= Color3.fromRGB(70, 50, 35))
	if kind == "cowl" then
		ell(B, "Head", CF(hc + V3(0, hs * 0.08, hs * 0.02)), V3(hs * 0.96, hs * 0.9, hs * 1.0), col.helm)
		eyes(B, hc, hs, { glow = true, color = col.eye, slant = 12 })
		faceFeatures(B, hc + V3(0, 0, -hs * 0.02), hs)
	elseif kind == "hood" and glowEyes then
		ell(B, "Head", CF(hc + V3(0, 0, -hs * 0.02)), V3(hs * 0.84, hs * 0.94, hs * 0.9), Color.shade(skin, -0.55))
		eyes(B, hc, hs, { glow = true, color = col.eye, slant = 8 })
	else
		eyes(B, hc, hs, { color = col.eye })
		brows(B, hc, hs, B.has.angry)
		faceFeatures(B, hc, hs)
		if B.has.cybereye then
			local g = ball(B, "Head", hc + V3(hs * 0.19, hs * 0.04, -hs * 0.45), hs * 0.2, Color3.fromRGB(60, 60, 70))
			g.Material = M.Metal
			glow(ball(B, "Head", hc + V3(hs * 0.19, hs * 0.04, -hs * 0.53), hs * 0.11, col.energy), col.energy)
		end
	end
	if kind == "domino" then
		ell(B, "Head", CF(hc + V3(0, hs * 0.05, -hs * 0.4)), V3(hs * 0.74, hs * 0.2, hs * 0.2), col.accent)
	end
	if kind == "goggles" or B.has.goggles then
		local gy = (kind == "goggles") and 0.04 or 0.36
		for _, side in { -1, 1 } do
			local lz = (kind == "goggles") and -hs * 0.48 or -hs * 0.32
			cylAt(B, "Head", CF(hc + V3(side * hs * 0.19, hs * gy, lz)) * ANG(0, math.pi / 2, 0), hs * 0.1, hs * 0.26, Color3.fromRGB(60, 50, 45), M.Metal)
			local l = cylAt(B, "Head", CF(hc + V3(side * hs * 0.19, hs * gy, lz - hs * 0.05)) * ANG(0, math.pi / 2, 0), hs * 0.02, hs * 0.2, col.energy, M.Glass)
			l.Reflectance = 0.3
		end
		ell(B, "Head", CF(hc + V3(0, hs * gy, 0)), V3(hs * 0.98, hs * 0.1, hs * 1.0), Color3.fromRGB(50, 40, 35), M.Leather)
	end
	if B.has.shades then
		local g = ell(B, "Head", CF(hc + V3(0, hs * 0.05, -hs * 0.44)), V3(hs * 0.66, hs * 0.13, hs * 0.08), Color3.fromRGB(15, 15, 20), M.Glass)
		g.Reflectance = 0.4
	end
	if kind ~= "cowl" and kind ~= "hood" then
		hair(B, hc, hs)
	end
	if kind == "hood" then
		local hcol = col.coat
		ell(B, "Head", CF(hc + V3(0, hs * 0.08, hs * 0.08)), V3(hs * 1.12, hs * 1.14, hs * 1.12), hcol, M.Fabric)
		ell(B, "Head", CF(hc + V3(0, hs * 0.38, -hs * 0.3)) * ANG(rad(-30), 0, 0), V3(hs * 0.9, hs * 0.2, hs * 0.5), Color.shade(hcol, -0.08), M.Fabric)
	end
	-- facial hair
	if B.has.beard then
		ell(B, "Head", CF(hc + V3(0, -hs * 0.34, -hs * 0.18)), V3(hs * 0.74, hs * 0.48, hs * 0.66), col.hair)
		ell(B, "Head", CF(hc + V3(0, -hs * 0.16, -hs * 0.45)), V3(hs * 0.34, hs * 0.08, hs * 0.1), col.hair)
	elseif B.has.goatee then
		ell(B, "Head", CF(hc + V3(0, -hs * 0.38, -hs * 0.36)), V3(hs * 0.2, hs * 0.22, hs * 0.16), col.hair)
		ell(B, "Head", CF(hc + V3(0, -hs * 0.16, -hs * 0.45)), V3(hs * 0.3, hs * 0.06, hs * 0.08), col.hair)
	elseif B.has.stubble and B.q >= 2 then
		local st = ell(B, "Head", CF(hc + V3(0, -hs * 0.24, -hs * 0.1)), V3(hs * 0.74, hs * 0.5, hs * 0.78), Color.shade(col.hair, -0.1))
		st.Transparency = 0.6
	end
	return hs, hc
end

----------------------------------------------------------------------------------------------------
-- head and back extras
----------------------------------------------------------------------------------------------------
local function extras(B: Ctx, hs: number, hc: Vector3)
	local P, s, col = B.P, B.s, B.col
	local shY = P.shoulderY
	local cd = P.chestD * s
	if B.has.cape then
		-- three hanging panels that flare out towards the bottom
		local top = shY + 0.05 * s
		local len = shY - P.kneeY * 0.6
		local wTop = P.chestW * s * 0.9
		for i = -1, 1 do
			local cf = CF(i * wTop * 0.33, top - len * 0.5, cd * 0.56 + math.abs(i) * 0.04 * s) * ANG(rad(8), i * rad(-10), i * rad(3))
			local p = block(B, "Chest", cf, V3(wTop * 0.38, len, 0.07 * s), col.cape, M.Fabric)
			p.Name = "Cape"
		end
		block(B, "Chest", CF(0, top - len * 0.5, cd * 0.52) * ANG(rad(8), 0, 0), V3(wTop * 0.74, len * 0.98, 0.05 * s), Color.shade(col.cape, -0.2), M.Fabric)
		for _, side in { -1, 1 } do
			ball(B, "Chest", V3(side * wTop * 0.4, top, -cd * 0.15), 0.22 * s, col.accent, M.Metal)
		end
	end
	if B.has.mechwings then
		for _, side in { -1, 1 } do
			for i = 0, 2 do
				local cf = CF(side * (0.6 + i * 0.35) * s, shY - 0.1 * s - i * 0.18 * s, cd * 0.6) * ANG(0, side * rad(-15), side * rad(-55 + i * 18))
				block(B, "Chest", cf, V3(0.22 * s, 1.5 * s - i * 0.25 * s, 0.08 * s), Color.shade(col.shirt, 0.15 - i * 0.05), M.Metal)
				local g = block(B, "Chest", cf * CF(0, 0, -0.05 * s), V3(0.05 * s, 1.3 * s - i * 0.25 * s, 0.04 * s), col.energy)
				glow(g, col.energy)
			end
		end
		cyl(B, "Chest", V3(0, shY - 0.3 * s, cd * 0.5), V3(0, shY - 0.3 * s, cd * 0.72), 0.7 * s, Color.shade(col.shirt, -0.1), M.Metal)
	end
	if B.has.firewings then
		for _, side in { -1, 1 } do
			for i = 0, 4 do
				local cf = CF(side * (0.5 + i * 0.32) * s, shY - 0.15 * s + i * 0.08 * s, cd * 0.62) * ANG(0, side * rad(-20), side * rad(-70 + i * 22))
				local f = ell(B, "Chest", cf, V3(0.3 * s, (1.6 - i * 0.18) * s, 0.06 * s), i % 2 == 0 and col.energy or col.accent)
				glow(f, i % 2 == 0 and col.energy or col.accent)
				f.Transparency = 0.15
			end
		end
		light(B, "Chest", col.energy, 10, 1.5)
	end
	if B.has.jetpack or B.has.backpack then
		block(B, "Chest", CF(0, shY - 0.55 * s, cd * 0.62), V3(P.chestW * s * 0.6, 0.9 * s, 0.4 * s), B.has.backpack and Color.shade(col.pants, -0.1) or Color3.fromRGB(110, 118, 130), B.has.backpack and M.Fabric or M.Metal)
		if B.has.jetpack then
			for _, side in { -1, 1 } do
				local t = cyl(B, "Chest", V3(side * 0.25 * s, shY - 0.4 * s, cd * 0.85), V3(side * 0.25 * s, shY - 1.1 * s, cd * 0.85), 0.28 * s, Color3.fromRGB(80, 88, 100), M.Metal)
				t.Name = "Thruster"
			end
		else
			cyl(B, "Chest", V3(-0.3 * s, shY - 0.1 * s, cd * 0.7), V3(-0.3 * s, shY + 0.5 * s, cd * 0.7), 0.06 * s, Color3.fromRGB(150, 150, 160), M.Metal)
		end
	end
	if B.has.quiver then
		cyl(B, "Chest", V3(0.3 * s, shY - 1.0 * s, cd * 0.6), V3(-0.25 * s, shY + 0.2 * s, cd * 0.6), 0.32 * s, Color3.fromRGB(110, 70, 40), M.Leather)
		for i = 0, 2 do
			cyl(B, "Chest", V3(-0.2 * s + i * 0.07 * s, shY + 0.15 * s, cd * 0.6), V3(-0.3 * s + i * 0.07 * s, shY + 0.5 * s, cd * 0.62), 0.04 * s, Color3.fromRGB(230, 220, 200))
		end
	end
	if B.has.tail then
		local c = col.skin
		local t0 = V3(0, P.hipY + 0.05 * s, cd * 0.42)
		local pts = { t0, t0 + V3(0.1 * s, -0.25 * s, 0.35 * s), t0 + V3(0.2 * s, -0.2 * s, 0.75 * s), t0 + V3(0.15 * s, 0.15 * s, 1.0 * s) }
		for i = 1, #pts - 1 do
			capsule(B, "Pelvis", pts[i], pts[i + 1], (0.24 - i * 0.03) * s, i == #pts - 1 and Color.shade(c, 0.4) or c)
		end
	end
	if B.has.ears then
		for _, side in { -1, 1 } do
			local e = wedge(B, "Head", CF(hc + V3(side * hs * 0.32, hs * 0.5, hs * 0.05)) * ANG(0, 0, side * rad(-18)) * ANG(0, math.pi / 2, 0), V3(hs * 0.1, hs * 0.34, hs * 0.3), (B.look.head == "cowl") and col.helm or col.skin)
			e.Name = "Ear"
			wedge(B, "Head", CF(hc + V3(side * hs * 0.32, hs * 0.48, hs * 0.02)) * ANG(0, 0, side * rad(-18)) * ANG(0, math.pi / 2, 0), V3(hs * 0.04, hs * 0.22, hs * 0.18), Color.shade(col.skin, 0.4))
		end
	end
	if B.has.cap or B.has.policecap then
		local cc = B.has.policecap and col.shirt or col.accent
		ell(B, "Head", CF(hc + V3(0, hs * 0.4, 0)), V3(hs * 1.02, hs * 0.5, hs * 1.04), cc, M.Fabric)
		block(B, "Head", CF(hc + V3(0, hs * 0.3, -hs * 0.56)) * ANG(rad(-12), 0, 0), V3(hs * 0.8, hs * 0.05, hs * 0.36), Color3.fromRGB(20, 20, 25), M.Leather)
		if B.has.policecap then
			ell(B, "Head", CF(hc + V3(0, hs * 0.44, -hs * 0.5)), V3(hs * 0.18, hs * 0.18, hs * 0.04), Color3.fromRGB(230, 190, 80), M.Metal)
		end
	end
	if B.has.fedora then
		cylAt(B, "Head", CF(hc + V3(0, hs * 0.34, 0)) * ANG(0, 0, math.pi / 2), hs * 0.05, hs * 1.6, Color3.fromRGB(35, 35, 38), M.Fabric)
		ell(B, "Head", CF(hc + V3(0, hs * 0.56, 0)), V3(hs * 0.86, hs * 0.5, hs * 0.9), Color3.fromRGB(35, 35, 38), M.Fabric)
		cylAt(B, "Head", CF(hc + V3(0, hs * 0.42, 0)) * ANG(0, 0, math.pi / 2), hs * 0.1, hs * 0.9, Color3.fromRGB(80, 30, 30), M.Fabric)
	end
	if B.has.headphones then
		ell(B, "Head", CF(hc + V3(0, hs * 0.5, 0)), V3(hs * 1.06, hs * 0.14, hs * 0.2), Color3.fromRGB(30, 30, 35))
		for _, side in { -1, 1 } do
			cylAt(B, "Head", CF(hc + V3(side * hs * 0.5, 0, 0)), hs * 0.14, hs * 0.38, Color3.fromRGB(30, 30, 35))
		end
	end
	if B.has.crown or B.has.shardcrown then
		local n = B.has.shardcrown and 7 or 5
		for i = 0, n - 1 do
			local a = (i / n) * math.pi * 2
			local cf = CF(hc + V3(math.sin(a) * hs * 0.4, hs * 0.62, -math.cos(a) * hs * 0.4)) * ANG(0, -a, 0)
			if B.has.shardcrown then
				local sh = wedge(B, "Head", cf * CF(0, hs * 0.12, 0) * ANG(rad(-10), 0, 0), V3(hs * 0.1, hs * (0.45 + (i % 2) * 0.2), hs * 0.12), col.energy, M.Glass)
				sh.Transparency = 0.2
				glow(sh, col.energy)
			else
				wedge(B, "Head", cf * CF(0, hs * 0.08, 0), V3(hs * 0.12, hs * 0.3, hs * 0.08), col.accent, M.Metal)
			end
		end
		if not B.has.shardcrown then
			cylAt(B, "Head", CF(hc + V3(0, hs * 0.52, 0)) * ANG(0, 0, math.pi / 2), hs * 0.12, hs * 0.92, col.accent, M.Metal)
			glow(ball(B, "Head", hc + V3(0, hs * 0.55, -hs * 0.46), hs * 0.12, col.energy), col.energy)
		end
	end
	if B.has.halo then
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local p = block(B, "Head", CF(hc + V3(math.cos(a) * hs * 0.55, hs * 0.9, math.sin(a) * hs * 0.55)) * ANG(0, -a, 0), V3(hs * 0.08, hs * 0.06, hs * 0.3), col.energy)
			glow(p, col.energy)
		end
	end
	if B.has.leafcrown or B.has.flowers then
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local p = hc + V3(math.cos(a) * hs * 0.36, hs * 0.5, math.sin(a) * hs * 0.36)
			ell(B, "Head", CF(p) * ANG(rad(40) * math.cos(a), -a, rad(40) * math.sin(a)), V3(hs * 0.34, hs * 0.08, hs * 0.18), Color3.fromRGB(80, 150, 60), M.Grass)
			if B.has.flowers and i % 2 == 0 then
				ball(B, "Head", p + V3(0, hs * 0.1, 0), hs * 0.14, col.accent)
				ball(B, "Head", p + V3(0, hs * 0.14, 0), hs * 0.07, Color3.fromRGB(255, 220, 90))
			end
		end
	end
	if B.has.moss and B.q >= 2 then
		for _ = 1, 8 do
			local y = B.rng:NextNumber(P.waistY, P.shoulderY)
			local a = B.rng:NextNumber(0, math.pi * 2)
			ell(B, "Chest", CF(math.cos(a) * P.chestW * s * 0.45, y, math.sin(a) * cd * 0.45), V3(0.35 * s, 0.18 * s, 0.35 * s), Color3.fromRGB(90, 140, 60), M.Grass)
		end
	end
	if B.has.mushrooms and B.q >= 2 then
		for i = 0, 2 do
			local p = V3(P.chestW * s * 0.42, P.shoulderY - 0.2 * s - i * 0.3 * s, cd * 0.2)
			cyl(B, "Chest", p, p + V3(0.15 * s, 0.05 * s, 0), 0.08 * s, Color3.fromRGB(240, 230, 210))
			ell(B, "Chest", CF(p + V3(0.18 * s, 0.06 * s, 0)), V3(0.12 * s, 0.24 * s, 0.24 * s), Color3.fromRGB(220, 80, 70))
		end
	end
	if B.has.rocky and B.q >= 2 then
		for _ = 1, 14 do
			local y = B.rng:NextNumber(P.waistY, P.shoulderY + 0.1 * s)
			local a = B.rng:NextNumber(-math.pi * 0.9, math.pi * 0.9)
			local r = V3(B.rng:NextNumber(0.25, 0.42), B.rng:NextNumber(0.18, 0.32), B.rng:NextNumber(0.25, 0.4)) * s
			ell(B, "Chest", CF(math.sin(a) * P.chestW * s * 0.47, y, -math.cos(a) * cd * 0.48) * ANG(B.rng:NextNumber(0, 3), B.rng:NextNumber(0, 3), 0), r, Color.shade(col.skin, B.rng:NextNumber(-0.15, 0.1)), M.Slate)
		end
	end
	if B.has.shards then
		for i = 0, 5 do
			local side = (i % 2 == 0) and -1 or 1
			local cf = CF(side * (0.3 + (i // 2) * 0.3) * s, P.shoulderY + 0.1 * s - (i // 2) * 0.25 * s, cd * 0.35) * ANG(rad(-25), 0, side * rad(-25))
			local sh = wedge(B, "Chest", cf, V3(0.22 * s, (0.9 - (i // 2) * 0.15) * s, 0.3 * s), Color.shade(col.skin, 0.25), M.Glass)
			sh.Transparency = 0.15
		end
	end
	if B.has.cracks and B.q >= 2 then
		for _ = 1, 10 do
			local y = B.rng:NextNumber(P.waistY, P.shoulderY)
			local a = B.rng:NextNumber(-1.2, 1.2)
			local c = block(B, "Chest", CF(math.sin(a) * P.chestW * s * 0.46, y, -math.cos(a) * cd * 0.47) * ANG(0, -a, B.rng:NextNumber(-1, 1)), V3(0.05 * s, B.rng:NextNumber(0.2, 0.5) * s, 0.03 * s), col.energy)
			glow(c, col.energy)
		end
		light(B, "Chest", col.energy, 10, 1.4)
	end
	if B.has.runes and B.q >= 2 then
		local ring = Instance.new("Part")
		ring.Name = "RuneRing"
		ring.Shape = CYL
		ring.Size = V3(0.05 * s, P.chestW * s * 2.2, P.chestW * s * 2.2)
		ring.CFrame = CF(0, 0.2, 0) * ANG(0, 0, math.pi / 2)
		ring.Transparency = 0.55
		ring.Material = M.Neon
		ring.Color = col.energy
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.Massless = true
		ring.Parent = B.model
		weld(B.bones.Root, ring)
	end
	if B.has.earrings and B.q >= 2 then
		for _, side in { -1, 1 } do
			glow(ball(B, "Head", hc + V3(side * hs * 0.48, -hs * 0.18, 0), hs * 0.08, col.accent), col.accent)
		end
	end
	if B.has.mirrors and B.q >= 2 then
		for i = 0, 3 do
			local a = i / 4 * math.pi * 2 + 0.4
			local m = block(B, "Chest", CF(math.cos(a) * 1.4 * s, P.shoulderY + 0.4 * s, math.sin(a) * 1.4 * s) * ANG(0, -a, rad(15)), V3(0.05 * s, 0.6 * s, 0.4 * s), col.energy, M.Glass)
			m.Reflectance = 0.5
			m.Transparency = 0.2
			m.Name = "Mirror"
		end
	end
	if B.has.ribbons and B.q >= 2 then
		for _, side in { -1, 1 } do
			for i = 0, 2 do
				local r = block(B, "Forearm" .. (side > 0 and "R" or "L"), CF(B.joints["Hand" .. (side > 0 and "R" or "L")] + V3(side * (0.15 + i * 0.25) * s, -0.15 * s - i * 0.18 * s, 0.1 * s)) * ANG(0, 0, side * rad(30 + i * 15)), V3(0.08 * s, 0.4 * s, 0.03 * s), col.energy)
				glow(r, col.energy)
				r.Transparency = 0.2
			end
		end
	end
	if B.has.phasing then
		for _, d in B.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 and d.Material ~= M.Neon then
				d.Transparency = 0.22
			end
		end
	end
end

----------------------------------------------------------------------------------------------------
-- weapons
----------------------------------------------------------------------------------------------------
local GUNMETAL = Color3.fromRGB(58, 62, 72)

local function weapon(B: Ctx)
	local w = B.look.weapon or "none"
	local s, col = B.s, B.col
	local hR, hL = B.joints.HandR, B.joints.HandL
	local gripR = hR + V3(0, -0.28 * s * B.P.hand, -0.02 * s)
	local gripL = hL + V3(0, -0.28 * s * B.P.hand, -0.02 * s)
	local en = col.energy
	local muzzle: Vector3? = nil
	local function att(name: string, bone: string, pos: Vector3)
		local a = Instance.new("Attachment")
		a.Name = name
		a.WorldPosition = pos
		a.Parent = B.bones[bone]
		-- the mock and the real engine both accept a local position when the bone is unrotated
		a.Position = pos - B.bones[bone].Position
	end
	if w == "shield" or w == "towershield" or w == "crescentshield" or w == "hexshield" then
		local fore = B.joints.ForearmL:Lerp(hL, 0.55)
		local at = CF(fore + V3(-0.2 * s, 0.1 * s, -0.38 * s)) * ANG(0, rad(28), 0)
		if w == "towershield" then
			local sc = col.shirt
			block(B, "ForearmL", at, V3(1.7 * s, 2.5 * s, 0.16 * s), sc, M.Metal)
			ell(B, "ForearmL", at * CF(0, 1.25 * s, 0), V3(1.7 * s, 0.7 * s, 0.16 * s), sc, M.Metal)
			block(B, "ForearmL", at * CF(0, 0, -0.1 * s), V3(1.5 * s, 2.3 * s, 0.04 * s), Color.shade(sc, 0.1), M.Metal)
			-- golden eagle chevron and rim
			block(B, "ForearmL", at * CF(-0.32 * s, 0.25 * s, -0.13 * s) * ANG(0, 0, rad(-30)), V3(0.22 * s, 1.0 * s, 0.04 * s), col.accent, M.Metal)
			block(B, "ForearmL", at * CF(0.32 * s, 0.25 * s, -0.13 * s) * ANG(0, 0, rad(30)), V3(0.22 * s, 1.0 * s, 0.04 * s), col.accent, M.Metal)
			wedge(B, "ForearmL", at * CF(0, 0.85 * s, -0.13 * s) * ANG(0, math.pi / 2, 0), V3(0.04 * s, 0.4 * s, 0.4 * s), col.accent, M.Metal)
			for _, x in { -0.82, 0.82 } do
				block(B, "ForearmL", at * CF(x * s, 0, -0.05 * s), V3(0.08 * s, 2.5 * s, 0.2 * s), col.accent, M.Metal)
			end
			block(B, "ForearmL", at * CF(0, -1.25 * s, -0.05 * s), V3(1.7 * s, 0.08 * s, 0.2 * s), col.accent, M.Metal)
		else
			local d = (w == "hexshield") and 1.9 or 1.7
			local disc = cylAt(B, "ForearmL", at * ANG(0, math.pi / 2, 0), 0.14 * s, d * s, w == "hexshield" and en or col.accent, M.Metal)
			if w == "hexshield" then
				disc.Material = M.ForceField
				disc.Transparency = 0.25
				for i = 0, 5 do
					block(B, "ForearmL", at * ANG(0, 0, i * math.pi / 3) * CF(0, d * 0.46 * s, -0.04 * s), V3(d * 0.55 * s, 0.08 * s, 0.1 * s), col.accent, M.Metal)
				end
			else
				cylAt(B, "ForearmL", at * CF(0, 0, -0.06 * s) * ANG(0, math.pi / 2, 0), 0.06 * s, d * 0.82 * s, col.shirt, M.Metal)
				if w == "crescentshield" then
					ell(B, "ForearmL", at * CF(0, 0, -0.11 * s), V3(0.9 * s, 0.9 * s, 0.04 * s), col.energy)
					ell(B, "ForearmL", at * CF(0.22 * s, 0.1 * s, -0.12 * s), V3(0.76 * s, 0.76 * s, 0.04 * s), col.shirt)
				else
					cylAt(B, "ForearmL", at * CF(0, 0, -0.1 * s) * ANG(0, math.pi / 2, 0), 0.04 * s, 0.5 * s, col.accent, M.Metal)
				end
			end
		end
		if B.look.cls ~= "slow" then
			muzzle = gripR
		end
	elseif w == "hammer" then
		local top = gripR + V3(0.05 * s, 1.35 * s, -0.25 * s)
		local bot = gripR + V3(-0.02 * s, -0.75 * s, 0.1 * s)
		cyl(B, "HandR", bot, top, 0.16 * s, Color3.fromRGB(90, 60, 40), M.Wood)
		for i = 0, 3 do
			local p = bot:Lerp(top, 0.1 + i * 0.06)
			cyl(B, "HandR", p, p + (top - bot).Unit * 0.05 * s, 0.2 * s, Color3.fromRGB(70, 45, 30), M.Leather)
		end
		local headCf = CFrame.lookAt(top, top + (top - bot).Unit) * ANG(0, math.pi / 2, 0)
		local hc = B.look.weapon == "hammer" and Color3.fromRGB(196, 204, 214) or GUNMETAL
		cylAt(B, "HandR", headCf * ANG(math.pi / 2, 0, 0) * ANG(0, 0, math.pi / 2), 0.95 * s, 0.6 * s, hc, M.Metal)
		cylAt(B, "HandR", headCf * ANG(math.pi / 2, 0, 0) * ANG(0, 0, math.pi / 2), 0.14 * s, 0.7 * s, col.accent, M.Metal)
		if B.q >= 2 then
			for _, z in { -0.5, 0.5 } do
				local rim = cylAt(B, "HandR", headCf * CF(0, 0, 0) * ANG(math.pi / 2, 0, 0) * ANG(0, 0, math.pi / 2) * CF(z * s, 0, 0), 0.06 * s, 0.8 * s, en)
				glow(rim, en)
			end
		end
		muzzle = top
	elseif w == "spear" or w == "glaive" or w == "staff" or w == "kingstaff" then
		local top = gripR + V3(0.02 * s, 1.9 * s, -0.12 * s)
		local bot = gripR + V3(-0.02 * s, -1.4 * s, 0.08 * s)
		local shaftC = (w == "staff") and Color3.fromRGB(110, 75, 45) or (w == "kingstaff") and col.accent or Color.shade(col.accent, -0.2)
		cyl(B, "HandR", bot, top, 0.12 * s, shaftC, (w == "staff") and M.Wood or M.Metal)
		local dir = (top - bot).Unit
		if w == "spear" then
			local tip = top + dir * 0.55 * s
			ell(B, "HandR", CFrame.lookAt(top + dir * 0.25 * s, tip), V3(0.22 * s, 0.08 * s, 0.7 * s), Color3.fromRGB(230, 225, 210), M.Metal)
			cyl(B, "HandR", top - dir * 0.05 * s, top + dir * 0.05 * s, 0.2 * s, col.accent, M.Metal)
			muzzle = tip
		elseif w == "glaive" then
			for _, e in { { top, dir }, { bot, -dir } } do
				local p, d = e[1], e[2]
				local bl = ell(B, "HandR", CFrame.lookAt(p + d * 0.35 * s, p + d * 2) * ANG(0, 0, 0), V3(0.36 * s, 0.06 * s, 0.9 * s), en)
				glow(bl, en)
			end
			muzzle = top
		else
			local orbP = top + dir * 0.25 * s
			if w == "kingstaff" then
				for i = 0, 3 do
					local a = i / 4 * math.pi * 2
					wedge(B, "HandR", CF(orbP + V3(math.cos(a) * 0.22 * s, -0.1 * s, math.sin(a) * 0.22 * s)) * ANG(0, -a, 0), V3(0.08 * s, 0.5 * s, 0.12 * s), col.accent, M.Metal)
				end
			else
				for i = 0, 2 do
					local a = i / 3 * math.pi * 2
					cyl(B, "HandR", top, orbP + V3(math.cos(a) * 0.25 * s, 0.15 * s, math.sin(a) * 0.25 * s), 0.07 * s, shaftC, M.Wood)
				end
			end
			local o = ball(B, "HandR", orbP, 0.38 * s, en)
			glow(o, en)
			o.Name = "Orb"
			light(B, "HandR", en, 8, 1.6)
			muzzle = orbP
		end
	elseif w == "blaster" or w == "plasmarifle" or w == "rifle" or w == "twinblasters" or w == "grapple" or w == "slingshot" or w == "guitar" then
		local function gun(side: number, kind: string)
			local hand = side > 0 and "HandR" or "HandL"
			local g = side > 0 and gripR or gripL
			local fwd = V3(0, 0, -1)
			local len = (kind == "rifle") and 2.3 or (kind == "plasmarifle") and 1.7 or 0.95
			local body = g + V3(0, 0.12 * s, -len * 0.35 * s)
			local cf = CFrame.lookAt(body, body + fwd)
			local bc = (kind == "plasmarifle") and Color.shade(col.shirt, 0.1) or GUNMETAL
			block(B, hand, cf, V3(0.2 * s, 0.3 * s, len * s), bc, M.Metal)
			block(B, hand, CF(g + V3(0, -0.05 * s, 0.02 * s)) * ANG(rad(-15), 0, 0), V3(0.14 * s, 0.4 * s, 0.2 * s), Color3.fromRGB(40, 40, 45), M.Rubber)
			local tip = body + fwd * (len * 0.5 + 0.15) * s
			cyl(B, hand, body + fwd * len * 0.3 * s, tip, 0.12 * s, Color3.fromRGB(35, 35, 40), M.Metal)
			local g2 = cyl(B, hand, body + fwd * len * 0.1 * s + V3(0, 0.16 * s, 0), body + fwd * len * 0.4 * s + V3(0, 0.16 * s, 0), 0.07 * s, en)
			glow(g2, en)
			if kind == "rifle" then
				cyl(B, hand, body + V3(0, 0.25 * s, 0.1 * s), body + V3(0, 0.25 * s, -0.5 * s), 0.16 * s, Color3.fromRGB(25, 25, 30), M.Metal)
				block(B, hand, cf * CF(0, -0.02 * s, len * 0.62 * s), V3(0.18 * s, 0.34 * s, 0.6 * s), Color3.fromRGB(70, 50, 35), M.Wood)
			end
			if kind == "plasmarifle" then
				for i = 0, 2 do
					local r = cyl(B, hand, body + fwd * (i * 0.25 - 0.2) * s, body + fwd * (i * 0.25 - 0.15) * s, 0.36 * s, en)
					glow(r, en)
				end
			end
			return tip
		end
		if w == "twinblasters" then
			muzzle = gun(1, "blaster")
			gun(-1, "blaster")
		elseif w == "grapple" then
			local f = B.joints.ForearmR:Lerp(hR, 0.6)
			block(B, "ForearmR", CF(f + V3(0, 0, -0.2 * s)), V3(0.3 * s, 0.4 * s, 0.25 * s), GUNMETAL, M.Metal)
			local h = cyl(B, "ForearmR", f + V3(0, -0.1 * s, -0.3 * s), f + V3(0, -0.4 * s, -0.4 * s), 0.1 * s, en)
			glow(h, en)
			muzzle = f + V3(0, -0.45 * s, -0.45 * s)
		elseif w == "slingshot" then
			local b0 = gripR + V3(0, 0.1 * s, -0.1 * s)
			cyl(B, "HandR", b0, b0 + V3(0, 0.4 * s, 0), 0.1 * s, Color3.fromRGB(120, 80, 45), M.Wood)
			for _, x in { -0.15, 0.15 } do
				cyl(B, "HandR", b0 + V3(0, 0.4 * s, 0), b0 + V3(x * s, 0.7 * s, 0), 0.08 * s, Color3.fromRGB(120, 80, 45), M.Wood)
			end
			muzzle = b0 + V3(0, 0.7 * s, 0)
		elseif w == "guitar" then
			local bodyP = (B.joints.HandL + B.joints.HandR) / 2 + V3(0, 0.3 * s, -0.55 * s)
			local gcf = CF(bodyP) * ANG(0, 0, rad(-35))
			ell(B, "Chest", gcf, V3(1.0 * s, 0.75 * s, 0.18 * s), col.accent)
			ell(B, "Chest", gcf * CF(-0.15 * s, 0.25 * s, 0), V3(0.7 * s, 0.6 * s, 0.18 * s), col.accent)
			block(B, "Chest", gcf * CF(0.95 * s, 0, 0), V3(1.4 * s, 0.14 * s, 0.1 * s), Color3.fromRGB(60, 40, 30), M.Wood)
			glow(block(B, "Chest", gcf * CF(0.3 * s, 0, -0.1 * s), V3(0.6 * s, 0.03 * s, 0.03 * s), en), en)
			muzzle = bodyP
		else
			muzzle = gun(1, w)
		end
	elseif w == "bow" then
		local c = hL + V3(0, -0.25 * s, -0.15 * s)
		for i = -3, 3 do
			local a = i * 0.22
			local p = c + V3(0, math.sin(a) * 1.1 * s, -math.cos(a) * 0.35 * s + 0.35 * s)
			local q = c + V3(0, math.sin(a + 0.22) * 1.1 * s, -math.cos(a + 0.22) * 0.35 * s + 0.35 * s)
			if i < 3 then
				cyl(B, "HandL", p, q, 0.1 * s, Color3.fromRGB(110, 75, 45), M.Wood)
			end
		end
		cyl(B, "HandL", c + V3(0, 1.0 * s, 0.07 * s), c + V3(0, -1.0 * s, 0.07 * s), 0.02 * s, Color3.fromRGB(240, 240, 240))
		muzzle = c + V3(0, 0, -0.4 * s)
	elseif w == "bomb" then
		local b = gripR + V3(0, 0.05 * s, -0.15 * s)
		ball(B, "HandR", b, 0.55 * s, Color3.fromRGB(35, 35, 42), M.Metal)
		cyl(B, "HandR", b + V3(0, 0.25 * s, 0), b + V3(0.05 * s, 0.42 * s, 0), 0.06 * s, Color3.fromRGB(200, 180, 140))
		glow(ball(B, "HandR", b + V3(0.06 * s, 0.45 * s, 0), 0.1 * s, Color3.fromRGB(255, 170, 60)), Color3.fromRGB(255, 170, 60))
		muzzle = b
	elseif w == "cards" then
		for i = -2, 2 do
			local cf = CF(gripR + V3(0, 0.15 * s, -0.1 * s)) * ANG(0, 0, rad(i * 14)) * CF(0, 0.25 * s, 0)
			local c = block(B, "HandR", cf, V3(0.3 * s, 0.44 * s, 0.02 * s), i == 0 and en or Color3.fromRGB(245, 245, 250))
			if i == 0 then
				glow(c, en)
			end
		end
		muzzle = gripR + V3(0, 0.4 * s, -0.1 * s)
	elseif w == "swords" or w == "daggers" then
		for _, side in { 1, -1 } do
			local g = side > 0 and gripR or gripL
			local hand = side > 0 and "HandR" or "HandL"
			local len = (w == "swords") and 1.6 or 0.8
			local tip = g + V3(0, 0.05 * s, -len * s)
			cyl(B, hand, g + V3(0, 0, 0.12 * s), g + V3(0, 0, -0.12 * s), 0.12 * s, Color3.fromRGB(30, 30, 35), M.Leather)
			block(B, hand, CF(g + V3(0, 0, -0.15 * s)), V3(0.36 * s, 0.08 * s, 0.06 * s), col.accent, M.Metal)
			local bl = block(B, hand, CFrame.lookAt((g + tip) / 2 + V3(0, 0, -0.1 * s), tip), V3(0.06 * s, 0.16 * s, len * s), Color3.fromRGB(215, 220, 230), M.Metal)
			bl.Reflectance = 0.2
			if B.q >= 2 then
				glow(block(B, hand, CFrame.lookAt((g + tip) / 2 + V3(0, 0.06 * s, -0.1 * s), tip), V3(0.02 * s, 0.03 * s, len * 0.9 * s), en), en)
			end
		end
		muzzle = gripR + V3(0, 0, -1 * s)
	elseif w == "claws" then
		for _, side in { 1, -1 } do
			local hand = side > 0 and "HandR" or "HandL"
			local hp = side > 0 and hR or hL
			for i = -1, 1 do
				local r = hp + V3(side * 0.02 * s, -0.32 * s * B.P.hand, i * 0.09 * s)
				local tip = r + V3(side * 0.05 * s, -0.4 * s, -0.25 * s + i * 0.02 * s)
				local c = cyl(B, hand, r, tip, 0.05 * s, en)
				glow(c, en)
			end
		end
		muzzle = hR + V3(0, -0.6 * s, -0.3 * s)
	elseif w == "batons" or w == "wrench" then
		for _, side in (w == "wrench") and { 1 } or { 1, -1 } do
			local g = side > 0 and gripR or gripL
			local hand = side > 0 and "HandR" or "HandL"
			local top = g + V3(0, 0.15 * s, -0.95 * s)
			cyl(B, hand, g + V3(0, 0, 0.2 * s), top, (w == "wrench") and 0.18 * s or 0.12 * s, (w == "wrench") and Color3.fromRGB(170, 175, 185) or Color3.fromRGB(30, 30, 35), M.Metal)
			if w == "wrench" then
				for _, x in { -0.14, 0.14 } do
					block(B, hand, CF(top + V3(x * s, 0, -0.12 * s)), V3(0.1 * s, 0.18 * s, 0.3 * s), Color3.fromRGB(170, 175, 185), M.Metal)
				end
			else
				glow(cyl(B, hand, top, top + V3(0, 0.02 * s, -0.12 * s), 0.14 * s, en), en)
			end
		end
		muzzle = gripR + V3(0, 0.1 * s, -0.9 * s)
	elseif w == "gauntlet" or w == "rocketfist" then
		for _, side in (w == "gauntlet") and { 1 } or { 1, -1 } do
			local n = side > 0 and "R" or "L"
			local hp = B.joints["Hand" .. n]
			ell(B, "Hand" .. n, CF(hp + V3(side * 0.02 * s, -0.2 * s * B.P.hand, 0)), V3(0.42 * s * B.P.hand, 0.5 * s * B.P.hand, 0.48 * s * B.P.hand), Color3.fromRGB(28, 28, 40), M.Metal)
			local core = ball(B, "Hand" .. n, hp + V3(side * 0.04 * s, -0.18 * s * B.P.hand, -0.22 * s * B.P.hand), 0.18 * s * B.P.hand, en)
			glow(core, en)
			cyl(B, "Forearm" .. n, B.joints["Forearm" .. n]:Lerp(hp, 0.35), hp, B.P.foreR * s * 2.6, Color3.fromRGB(28, 28, 40), M.Metal)
		end
		light(B, "HandR", en, 7, 1.2)
		muzzle = hR + V3(0, -0.3 * s, -0.3 * s)
	elseif w == "orb" or w == "eyebeam" or w == "vine" or w == "none" or w == "fists" then
		if w == "orb" then
			for _, n in { "R", "L" } do
				local hp = B.joints["Hand" .. n]
				local o = ball(B, "Hand" .. n, hp + V3(0, -0.5 * s, -0.35 * s), 0.34 * s, en)
				glow(o, en)
				o.Transparency = 0.1
				o.Name = "Orb"
			end
			light(B, "HandR", en, 7, 1.3)
			muzzle = hR + V3(0, -0.5 * s, -0.35 * s)
		elseif w == "vine" then
			local p = gripR
			for i = 1, 6 do
				local q = p + V3(math.sin(i) * 0.15 * s, -0.22 * s, -0.12 * s)
				capsule(B, "HandR", p, q, 0.08 * s, Color3.fromRGB(70, 130, 50))
				p = q
			end
			muzzle = gripR + V3(0, -0.2 * s, -0.5 * s)
		elseif w == "eyebeam" then
			muzzle = V3(0, B.P.headY + 0.05 * s, -0.6 * s)
		else
			muzzle = hR + V3(0, -0.35 * s, -0.25 * s)
		end
	end
	att("Muzzle", "HandR", muzzle or hR + V3(0, -0.3 * s, -0.3 * s))
	att("Eyes", "Head", V3(0, B.P.headY + 0.05 * s, -0.55 * B.P.head * s))
	att("Chest", "Chest", V3(0, (B.P.waistY + B.P.shoulderY) / 2, 0))
	att("Above", "Head", V3(0, B.P.top + 0.6 * s, 0))
end

----------------------------------------------------------------------------------------------------
-- the mech suit (Kiko & SP-4RK) and the robot
----------------------------------------------------------------------------------------------------
local function mechBody(B: Ctx)
	local P, s, col = B.P, B.s, B.col
	local cw, cd = P.chestW * s, P.chestD * s
	local y = P.waistY + P.torso * s * 0.5
	-- round cockpit body
	ell(B, "Chest", CF(0, y, 0), V3(cw, P.torso * s * 1.1, cd), col.shirt, M.Metal)
	ell(B, "Chest", CF(0, y - P.torso * s * 0.3, 0), V3(cw * 0.86, P.torso * s * 0.5, cd * 0.9), col.pants, M.Metal)
	local dome = ell(B, "Chest", CF(0, y + P.torso * s * 0.34, -cd * 0.05), V3(cw * 0.62, P.torso * s * 0.62, cd * 0.62), Color3.fromRGB(170, 230, 255), M.Glass)
	dome.Transparency = 0.55
	dome.Reflectance = 0.2
	for _, side in { -1, 1 } do
		glow(ball(B, "Chest", V3(side * cw * 0.3, y, -cd * 0.48), 0.3 * s, col.energy), col.energy)
		cylAt(B, "Chest", CF(side * cw * 0.5, y + 0.3 * s, 0), 0.4 * s, 0.9 * s, col.accent, M.Metal)
	end
	-- the pilot sits inside the dome
	local hs = 0.85 * s
	local hc = V3(0, y + P.torso * s * 0.36, -cd * 0.05)
	ell(B, "Chest", CF(hc), V3(hs * 0.9, hs, hs * 0.92), col.skin)
	for _, side in { -1, 1 } do
		ell(B, "Chest", CF(hc + V3(side * hs * 0.19, hs * 0.04, -hs * 0.42)), V3(hs * 0.18, hs * 0.14, hs * 0.05), Color3.new(1, 1, 1))
		ball(B, "Chest", hc + V3(side * hs * 0.18, hs * 0.04, -hs * 0.45), hs * 0.09, Color3.fromRGB(60, 40, 30))
	end
	ell(B, "Chest", CF(hc + V3(0, hs * 0.18, hs * 0.05)), V3(hs * 0.98, hs * 0.76, hs * 1.0), col.hair)
	ball(B, "Chest", hc + V3(0, hs * 0.55, hs * 0.25), hs * 0.4, col.hair)
	ell(B, "Chest", CF(hc + V3(0, -hs * 0.24, -hs * 0.4)), V3(hs * 0.16, hs * 0.04, hs * 0.05), col.lip)
	-- antenna ears
	for _, side in { -1, 1 } do
		cyl(B, "Chest", V3(side * cw * 0.32, y + P.torso * s * 0.5, 0), V3(side * cw * 0.45, y + P.torso * s * 0.9, 0.1 * s), 0.1 * s, col.boot, M.Metal)
		glow(ball(B, "Chest", V3(side * cw * 0.45, y + P.torso * s * 0.92, 0.1 * s), 0.2 * s, col.energy), col.energy)
	end
	light(B, "Chest", col.energy, 10, 1.2)
end

----------------------------------------------------------------------------------------------------
-- farms: small buildings
----------------------------------------------------------------------------------------------------
local function building(B: Ctx)
	local col, s = B.col, B.s
	local kind = B.look.building
	local main, acc, trim = col.shirt, col.accent, col.trim
	local root = "Pelvis"
	local function bk(cf: CFrame, size: Vector3, c: Color3, m: Enum.Material?)
		return block(B, root, cf, size * s, c, m)
	end
	bk(CF(0, 0.15 * s, 0), V3(4.2, 0.3, 4.2), Color3.fromRGB(120, 120, 128), M.Concrete)
	if kind == "newsstand" then
		bk(CF(0, 1.4 * s, 0), V3(3.2, 2.2, 2.4), main, M.WoodPlanks)
		wedge(B, root, CF(0, 2.8 * s, -0.6 * s) * ANG(0, math.pi, 0), V3(3.6, 0.6, 1.4) * s, acc, M.Fabric)
		wedge(B, root, CF(0, 2.8 * s, 0.6 * s), V3(3.6, 0.6, 1.4) * s, acc, M.Fabric)
		for i = -1, 1 do
			bk(CF(i * 0.9 * s, 1.0 * s, -1.25 * s), V3(0.7, 0.9, 0.05), Color3.fromRGB(240, 238, 230))
		end
		bk(CF(0, 3.3 * s, 0), V3(2.2, 0.5, 0.1), trim)
		local horn = cyl(B, root, V3(1.2, 3.1, -0.5) * s, V3(1.8, 3.4, -1.1) * s, 0.4 * s, Color3.fromRGB(220, 180, 70), M.Metal)
		horn.Name = "Muzzle"
	elseif kind == "outpost" then
		bk(CF(0, 1.1 * s, 0), V3(3.4, 1.8, 3.0), main, M.Metal)
		bk(CF(0, 2.15 * s, 0), V3(3.6, 0.3, 3.2), trim, M.Metal)
		cyl(B, root, V3(1.2, 2.3, 1.0) * s, V3(1.2, 4.0, 1.0) * s, 0.15 * s, trim, M.Metal)
		local dish = ell(B, root, CF(1.2 * s, 4.1 * s, 1.0 * s) * ANG(rad(-40), 0, 0), V3(1.2, 0.3, 1.2) * s, Color3.fromRGB(220, 225, 232), M.Metal)
		dish.Name = "Dish"
		for i = -1, 1 do
			glow(bk(CF(i * 0.9 * s, 1.3 * s, -1.51 * s), V3(0.6, 0.4, 0.04), acc), acc)
		end
	elseif kind == "shrine" then
		bk(CF(0, 0.55 * s, 0), V3(3.4, 0.5, 3.4), Color3.fromRGB(110, 110, 120), M.Slate)
		for _, x in { -1.2, 1.2 } do
			for _, z in { -1.2, 1.2 } do
				cyl(B, root, V3(x, 0.8, z) * s, V3(x, 3.2, z) * s, 0.35 * s, Color3.fromRGB(200, 195, 185), M.Marble)
			end
		end
		bk(CF(0, 3.35 * s, 0), V3(3.4, 0.3, 3.4), trim, M.Marble)
		wedge(B, root, CF(0, 3.9 * s, -0.85 * s) * ANG(0, math.pi, 0), V3(3.4, 0.8, 1.7) * s, main, M.Slate)
		wedge(B, root, CF(0, 3.9 * s, 0.85 * s), V3(3.4, 0.8, 1.7) * s, main, M.Slate)
		local o = ball(B, root, V3(0, 1.9, 0) * s, 0.9 * s, acc)
		glow(o, acc)
		o.Name = "Orb"
		light(B, root, acc, 12, 2)
	elseif kind == "tower" then
		cyl(B, root, V3(0, 0.3, 0) * s, V3(0, 4.5, 0) * s, 1.6 * s, main, M.Metal)
		for i = 0, 3 do
			local r = cyl(B, root, V3(0, 1 + i, 0) * s, V3(0, 1.12 + i, 0) * s, 1.75 * s, acc)
			glow(r, acc)
		end
		local o = ball(B, root, V3(0, 5.0, 0) * s, 1.1 * s, trim)
		glow(o, trim)
		o.Name = "Orb"
		light(B, root, trim, 12, 2)
	else
		bk(CF(0, 1.3 * s, 0.2 * s), V3(3.6, 2.3, 2.8), main, M.Brick)
		for i = 0, 2 do
			wedge(B, root, CF((i - 1) * 1.2 * s, 2.75 * s, 0.2 * s), V3(1.2, 0.6, 2.8) * s, trim, M.Metal)
		end
		cyl(B, root, V3(1.2, 2.4, 1.2) * s, V3(1.2, 4.6, 1.2) * s, 0.6 * s, Color3.fromRGB(90, 90, 96), M.Metal)
		bk(CF(0, 0.9 * s, -1.22 * s), V3(1.3, 1.3, 0.05), Color3.fromRGB(60, 60, 66), M.DiamondPlate)
		glow(bk(CF(-1.1 * s, 1.6 * s, -1.22 * s), V3(0.6, 0.4, 0.05), acc), acc)
	end
	B.P.top = 4.5 * s
	B.P.headY = 3 * s
end

----------------------------------------------------------------------------------------------------
-- public API
----------------------------------------------------------------------------------------------------
HeroBuilder.BODY = BODY

-- what the Animator needs to know about a hero's stance
function HeroBuilder.style(look: { [string]: any }): string
	local w = look.weapon or "none"
	if look.body == "building" then
		return "building"
	end
	if w == "shield" or w == "towershield" or w == "crescentshield" or w == "hexshield" then
		return "guard"
	elseif w == "fists" or w == "gauntlet" or w == "rocketfist" or w == "claws" or w == "batons" or w == "daggers" then
		return "brawl"
	elseif w == "blaster" or w == "plasmarifle" or w == "rifle" or w == "twinblasters" or w == "bow" or w == "slingshot" or w == "grapple" then
		return "shoot"
	elseif w == "hammer" or w == "glaive" or w == "spear" or w == "swords" or w == "wrench" then
		return "heavy"
	end
	return "cast"
end

function HeroBuilder.look(heroId: string): { [string]: any }
	return Looks[heroId] or Looks.city_patrol
end

-- Build a hero. opts.quality: 1 low, 2 medium, 3 high (default 3). opts.cls: the hero's class (for muzzle placement)
function HeroBuilder.build(heroId: string, opts: { [string]: any }?): Model
	local o = opts or {}
	local look = table.clone(HeroBuilder.look(heroId))
	look.cls = o.cls
	local model = Instance.new("Model")
	model.Name = heroId
	local has: { [string]: boolean } = {}
	for _, e in look.extra or {} do
		has[e] = true
	end
	if look.outfit == "bare" then
		has.bareHands = true
		has.noBelt = true
	end
	if look.weapon == "gauntlet" or look.weapon == "rocketfist" then
		has.gauntletHands = true
	end
	local bodyKey = look.body or "hero"
	local P = table.clone(BODY[bodyKey] or BODY.hero)
	local B: Ctx = {
		model = model,
		look = look,
		col = resolveColours(look),
		P = P,
		bones = {},
		joints = {},
		s = (look.scale or 1) * (o.scale or 1),
		q = o.quality or 3,
		has = has,
		rng = Random.new(#heroId * 7919 + string.byte(heroId, 1)),
		count = 0,
	}
	if bodyKey == "building" then
		B.P = { foot = 1, shin = 1, thigh = 1, pelvis = 1, torso = 1, neck = 0, head = 1, upper = 1, fore = 1, sw = 1, hip = 1, hand = 1 }
		local root = Instance.new("Part")
		root.Name = "Root"
		root.Size = V3(1, 0.2, 1)
		root.CFrame = CF(0, 0.1, 0)
		root.Transparency = 1
		root.Anchored = true
		root.CanCollide = false
		root.CanQuery = false
		root.Parent = model
		B.bones.Root = root
		model.PrimaryPart = root
		makeBone(B, "Pelvis", V3(0, 0.1, 0), "Root")
		building(B)
		local muzzle = Instance.new("Attachment")
		muzzle.Name = "Muzzle"
		muzzle.Position = V3(0, 3 * B.s, 0)
		muzzle.Parent = B.bones.Pelvis
		local above = Instance.new("Attachment")
		above.Name = "Above"
		above.Position = V3(0, 5.2 * B.s, 0)
		above.Parent = B.bones.Pelvis
	else
		skeleton(B)
		if bodyKey == "mech" then
			mechBody(B)
		else
			torso(B)
		end
		local hs, hc = 0, Vector3.zero
		if bodyKey ~= "mech" then
			hs, hc = head(B)
		end
		local style = HeroBuilder.style(look)
		for _, side in { -1, 1 } do
			arm(B, side)
			leg(B, side)
			local pose = "open"
			if style == "brawl" then
				pose = "fist"
			elseif style == "shoot" or style == "heavy" then
				pose = (side > 0 or look.weapon == "twinblasters" or look.weapon == "swords" or look.weapon == "daggers" or look.weapon == "batons") and "grip" or "open"
			elseif style == "guard" then
				pose = side > 0 and "fist" or "grip"
			elseif style == "cast" then
				pose = "cast"
			end
			if look.weapon == "claws" then
				pose = "fist"
			end
			hand(B, side, pose)
		end
		if bodyKey ~= "mech" then
			extras(B, hs, hc)
		end
		weapon(B)
	end
	-- a single click target for the whole hero
	local hb = Instance.new("Part")
	hb.Name = "Hitbox"
	hb.Size = V3(2.6 * math.max(B.s, 0.8), B.P.top or 6, 2.6 * math.max(B.s, 0.8))
	hb.CFrame = CF(0, (B.P.top or 6) / 2, 0)
	hb.Transparency = 1
	hb.CanCollide = false
	hb.CanTouch = false
	hb.CanQuery = true
	hb.Massless = true
	hb.Parent = model
	weld(B.bones.Root, hb)
	model:SetAttribute("Height", B.P.top or 6)
	model:SetAttribute("Style", HeroBuilder.style(look))
	model:SetAttribute("Parts", B.count)
	model:SetAttribute("Body", bodyKey)
	return model
end

return HeroBuilder
