--!strict
-- Placing, upgrading, selling and aiming heroes; support auras. Every request is checked here:
-- the player must own the hero, have it in their team, afford it, and use a free, legal tile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Config)
local Stats = require(ReplicatedStorage.Modules.Stats)
local MapPath = require(ReplicatedStorage.Modules.MapPath)

local Units = {}

local PX = Config.PX

function Units.stats(_m: any, t: any): Stats.Computed
	return Stats.compute(t.u, {
		pa = t.pa,
		buff = t.buff,
		aspd = t.aspd,
		ramp = t.ramp,
		waves = t.waves,
		over = t.overT > 0,
		det = t.det,
	})
end

function Units.ultCooldown(t: any): number
	return Stats.ultCooldown(t.u, t.pa)
end

-- support auras, the "team" passive's neighbour count
function Units.auras(m: any)
	for _, t in m.units do
		t.buff, t.det, t.aspd, t.near = 0, false, 0, 0
	end
	for _, t in m.units do
		if t.u.p.k == "team" then
			for _, o in m.units do
				if o ~= t and (o.pos - t.pos).Magnitude <= 90 * PX then
					t.near += 1
				end
			end
		end
	end
	for _, s in m.units do
		if s.u.h.cls == "support" and s.stunT <= 0 then
			local ss = Units.stats(m, s)
			local P = s.u.p
			for _, t in m.units do
				if t ~= s and (t.pos - s.pos).Magnitude <= ss.range then
					t.buff = math.max(t.buff, ss.buff)
					if s.level >= 2 or P.k == "sight" then
						t.det = true
					end
					if P.k == "hymn" then
						t.aspd = math.max(t.aspd, P.v.p / 100)
					end
				end
			end
		end
	end
end

local function publish(m: any, t: any)
	local md = t.model
	md:SetAttribute("Pa", ("%d,%d,%d"):format(t.pa[1], t.pa[2], t.pa[3]))
	md:SetAttribute("Level", t.level)
	md:SetAttribute("Mode", t.mode)
	md:SetAttribute("Spent", t.spent)
	local st = Units.stats(m, t)
	md:SetAttribute("Range", st.range)
end

function Units.place(m: any, plr: Player, heroId: any, cx: any, cy: any): (boolean, string?)
	if type(heroId) ~= "string" or type(cx) ~= "number" or type(cy) ~= "number" then
		return false, "Bad request."
	end
	-- whole tile numbers only (this also rejects NaN and infinities)
	if cx ~= cx or cy ~= cy or cx % 1 ~= 0 or cy % 1 ~= 0 or math.abs(cx) > 1000 or math.abs(cy) > 1000 then
		return false, "Bad request."
	end
	local prof = m.profiles[plr]
	local h = Config.HeroById[heroId]
	if not (prof and h) then
		return false, "Unknown hero."
	end
	if not prof.owned[heroId] or not table.find(prof.team, heroId) then
		return false, "That hero isn't in your team."
	end
	if m.state ~= "play" then
		return false, "The battle is over."
	end
	if not m.path:canPlace(cx, cy) then
		return false, "You can't place a hero there."
	end
	local mine, same = 0, 0
	for _, o in m.units do
		if o.cx == cx and o.cy == cy then
			return false, "That spot is taken."
		end
		if o.owner == plr then
			mine += 1
			if o.u.h.id == heroId then
				same += 1
			end
		end
	end
	if mine >= Config.MAX_UNITS then
		return false, ("You can have %d heroes out at once."):format(Config.MAX_UNITS)
	end
	local cap = Config.CAP[h.r + 1]
	if same >= cap then
		return false, ("Only %d %s at a time (%s)."):format(cap, h.name, Config.rarity(h).name)
	end
	local u = Stats.unit(h, prof.owned[heroId], prof.evo[heroId] == true)
	if m.cash[plr] < u.cost then
		return false, "Not enough cash."
	end
	m.cash[plr] -= u.cost
	m.nextUid += 1
	local pos = MapPath.cellCenter(m.origin, cx, cy)
	local t = {
		uid = m.nextUid,
		owner = plr,
		u = u,
		pa = { 0, 0, 0 },
		level = 0,
		cx = cx,
		cy = cy,
		pos = pos,
		cd = 0.3,
		ultCd = 0,
		stunT = 0,
		mode = "First",
		spent = u.cost,
		kills = 0,
		dealt = 0,
		atkCount = 0,
		ramp = 0,
		waves = 0,
		overT = 0,
		buff = 0,
		aspd = 0,
		det = false,
		near = 0,
		barrage = 0,
		barT = 0,
	}
	-- the anchor every client hangs the hero's model on
	local md = Instance.new("Model")
	md.Name = "Unit" .. t.uid
	local a = Instance.new("Part")
	a.Name = "Anchor"
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = true
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(Config.CELL * 0.8, 0.4, Config.CELL * 0.8)
	a.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0))
	a.Parent = md
	md.PrimaryPart = a
	md:SetAttribute("Uid", t.uid)
	md:SetAttribute("Hero", heroId)
	md:SetAttribute("Owner", plr.UserId)
	md:SetAttribute("OwnerName", plr.DisplayName)
	md:SetAttribute("Stars", u.stars)
	md:SetAttribute("Evo", u.evo)
	md:SetAttribute("Match", m.id)
	md:SetAttribute("Cx", cx)
	md:SetAttribute("Cy", cy)
	md:SetAttribute("UltReadyAt", 0)
	t.model = md
	publish(m, t)
	md.Parent = m.unitFolder
	table.insert(m.units, t)
	m.unitByUid[t.uid] = t
	m:emit({ k = "place", u = t.uid })
	return true
end

function Units.find(m: any, plr: Player, uid: any): any?
	if type(uid) ~= "number" then
		return nil
	end
	local t = m.unitByUid[uid]
	if t and t.owner == plr and not t.removed then
		return t
	end
	return nil
end

function Units.upgrade(m: any, plr: Player, uid: any, path: any): (boolean, string?)
	local t = Units.find(m, plr, uid)
	if not t or type(path) ~= "number" or path < 1 or path > 3 or path % 1 ~= 0 then
		return false, "Bad request."
	end
	local info = Stats.pathInfo(t.u, t.pa, path)
	if info.max then
		return false, "That path is maxed."
	end
	if info.lock then
		return false, info.lock
	end
	local cost = info.cost :: number
	if m.cash[plr] < cost then
		return false, "Not enough cash."
	end
	m.cash[plr] -= cost
	t.spent += cost
	t.pa[path] += 1
	t.level = Stats.level(t.pa)
	publish(m, t)
	m:track("upgrades", 1, plr)
	m:emit({ k = "up", u = t.uid, p = path, tier = t.pa[path], ult = t.level == Config.ULT_LEVEL or nil })
	return true
end

function Units.sell(m: any, plr: Player, uid: any): (boolean, string?)
	local t = Units.find(m, plr, uid)
	if not t then
		return false, "Bad request."
	end
	local back = math.floor(t.spent * Config.SELL_REFUND)
	m.cash[plr] += back
	t.removed = true
	m.unitByUid[t.uid] = nil
	local i = table.find(m.units, t)
	if i then
		table.remove(m.units, i)
	end
	m:emit({ k = "sell", u = t.uid, v = back })
	t.model:Destroy()
	return true
end

function Units.target(m: any, plr: Player, uid: any, mode: any): (boolean, string?)
	local t = Units.find(m, plr, uid)
	if not t or type(mode) ~= "string" or not table.find(Config.TARGET_MODES, mode) then
		return false, "Bad request."
	end
	t.mode = mode
	publish(m, t)
	return true
end

function Units.removeOwner(m: any, plr: Player)
	for i = #m.units, 1, -1 do
		local t = m.units[i]
		if t.owner == plr then
			t.removed = true
			m.unitByUid[t.uid] = nil
			table.remove(m.units, i)
			t.model:Destroy()
		end
	end
end

return Units
