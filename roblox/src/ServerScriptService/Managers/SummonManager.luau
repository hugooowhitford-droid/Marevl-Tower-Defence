--!strict
-- Summoning, Hero Dust crafting, evolution and team loadout. The server rolls every summon; the
-- client only plays the reveal for the result it is sent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Config)
local Data = require(script.Parent.DataManager)
local Economy = require(script.Parent.EconomyManager)

local Summon = {}
local rng = Random.new()

-- the hero banner's pool by web rarity (0 Common .. 5 ULTRA)
local POOL: { [number]: { string } } = {}
for _, h in Config.Heroes do
	if Config.inNormalPool(h) then
		POOL[h.r] = POOL[h.r] or {}
		table.insert(POOL[h.r], h.id)
	end
end
local EVENT_POOL: { [number]: { string } } = {}
for id, r in Config.EVENT_BASE do
	EVENT_POOL[r] = EVENT_POOL[r] or {}
	table.insert(EVENT_POOL[r], id)
end

local function pick(pool: { [number]: { string } }, r: number): string
	for k = r, 0, -1 do
		local l = pool[k]
		if l and #l > 0 then
			return l[rng:NextInteger(1, #l)]
		end
	end
	error("empty pool")
end

local function rollNormal(): number
	local x = rng:NextNumber() * 100
	for i = 1, 6 do
		x -= Config.RAR[i].weight
		if x < 0 then
			return i - 1
		end
	end
	return 0
end

local function rollEvent(): number
	local x = rng:NextNumber() * 100
	for r = 2, 5 do
		x -= Config.EVENT_WEIGHTS[r] or 0
		if x < 0 then
			return r
		end
	end
	return 2
end

-- new = 1 star; duplicate = +1 star and dust; maxed = gems and double dust
function Summon.grant(p: any, id: string): { id: string, new: boolean, text: string }
	local h = Config.HeroById[id]
	p.stats.summons += 1
	p.seen[id] = true
	local have = p.owned[id]
	if not have then
		p.owned[id] = 1
		if #p.team < Config.TEAM_SIZE then
			table.insert(p.team, id)
		end
		return { id = id, new = true, text = "NEW!" }
	end
	local dust = Config.DUST_GAIN[h.r + 1] or 5
	if have < 5 then
		p.owned[id] = have + 1
		p.dust += dust
		return { id = id, new = false, text = ("+1 star (%d) +%d dust"):format(have + 1, dust) }
	end
	p.gems += 40
	p.dust += dust * 2
	return { id = id, new = false, text = ("MAX stars +40 gems +%d dust"):format(dust * 2) }
end

-- banner: "hero" | "event" | "ticket"; count: 1 | 10
function Summon.summon(plr: Player, banner: any, count: any): (boolean, any)
	local p = Data.get(plr)
	if not p then
		return false, "Still loading."
	end
	if count ~= 1 and count ~= 10 then
		return false, "Bad request."
	end
	local out = {}
	if banner == "hero" then
		local cost = count == 10 and Config.SUMMON10_COST or Config.SUMMON_COST
		if not Economy.spend(p, "gems", cost) then
			return false, "Not enough gems."
		end
		local rs = {}
		for i = 1, count do
			p.pity += 1
			local r = rollNormal()
			if p.pity >= Config.PITY and r < 4 then
				r = 4
			end
			if r >= 4 then
				p.pity = 0
			end
			rs[i] = r
		end
		if count == 10 then
			local best = 0
			for _, r in rs do
				best = math.max(best, r)
			end
			if best < 1 then
				rs[10] = 1 -- a ×10 always has a Rare or better
			end
		end
		for _, r in rs do
			table.insert(out, Summon.grant(p, pick(POOL, r)))
		end
	elseif banner == "ticket" then
		if count ~= 1 or not Economy.spend(p, "tickets", 1) then
			return false, "You need a Mythic Ticket."
		end
		table.insert(out, Summon.grant(p, pick(POOL, 4)))
	elseif banner == "event" then
		local cost = count == 10 and Config.EVENT10_COST or Config.EVENT_COST
		if not Economy.spend(p, "tokens", cost) then
			return false, "Not enough Web Tokens. Play battles to earn them."
		end
		for _ = 1, count do
			p.eventPity += 1
			local r = rollEvent()
			if p.eventPity >= Config.EVENT_PITY then
				r = 4
			end
			if r >= 4 then
				p.eventPity = 0
			end
			table.insert(out, Summon.grant(p, pick(EVENT_POOL, r)))
		end
	else
		return false, "Bad request."
	end
	Economy.questProgress(p, "summons", count)
	Data.mark(plr)
	return true, out
end

-- spend dust to add a star to a hero you already own
function Summon.craft(plr: Player, id: any): (boolean, string)
	local p = Data.get(plr)
	if not p or type(id) ~= "string" then
		return false, "Bad request."
	end
	local h = Config.HeroById[id]
	if not h then
		return false, "Bad request."
	end
	local have = p.owned[id]
	if not have then
		return false, "You can only use Hero Dust on heroes you own."
	end
	if have >= 5 then
		return false, "Already at max stars."
	end
	local cost = Config.craftCost(h)
	if not Economy.spend(p, "dust", cost) then
		return false, ("You need %d Hero Dust."):format(cost)
	end
	p.owned[id] = have + 1
	Data.mark(plr)
	return true, ("%s is now %d stars!"):format(h.name, have + 1)
end

function Summon.questDone(p: any, h: any): (boolean, number, number)
	local q = h.evo and h.evo.quest
	if not q then
		return false, 0, 0
	end
	local u = p.us[h.id] or {}
	local have = u[q.k] or 0
	return have >= q.v, have, q.v
end

function Summon.evolve(plr: Player, id: any): (boolean, string)
	local p = Data.get(plr)
	if not p or type(id) ~= "string" then
		return false, "Bad request."
	end
	local h = Config.HeroById[id]
	if not h or not p.owned[id] then
		return false, "You don't own that hero."
	end
	if p.evo[id] then
		return false, "Already evolved."
	end
	if not Config.canEvolve(h) then
		return false, "This hero can't evolve."
	end
	local done = Summon.questDone(p, h)
	if not done then
		return false, "Finish the evolution challenge first."
	end
	local c = Config.evoCost(h)
	if p.shards < c.sh or p.gems < c.gems then
		return false, ("You need %d Evo Shards and %s gems."):format(c.sh, Config.fmt(c.gems))
	end
	p.shards -= c.sh
	p.gems -= c.gems
	p.evo[id] = true
	Data.mark(plr)
	return true, h.evo.name .. "!"
end

function Summon.setTeam(plr: Player, team: any): (boolean, string?)
	local p = Data.get(plr)
	if not p or type(team) ~= "table" then
		return false, "Bad request."
	end
	local out = {}
	for _, id in team do
		if type(id) == "string" and p.owned[id] and not table.find(out, id) and #out < Config.TEAM_SIZE then
			table.insert(out, id)
		end
	end
	if #out == 0 then
		return false, "Your team needs at least one hero."
	end
	p.team = out
	Data.mark(plr)
	return true
end

return Summon
