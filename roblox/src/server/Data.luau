-- Player saves. Uses DataStores (works once the game is published and "Enable Studio Access
-- to API Services" is on); otherwise it keeps data in memory for the session so testing in
-- Studio still works.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Data = {}
local profiles: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {}
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("BrickHeroesTD_v1")
end)

local function fresh()
	local owned = {}
	for _, id in Config.STARTERS do
		owned[id] = 1
	end
	return {
		v = 2,
		gems = Config.START_GEMS,
		tickets = 0, -- 🎟️ Mythic Tickets
		dust = 0, -- ✨ Hero Dust
		shards = 3, -- 💠 Evo Shards
		web = Config.WEB_START, -- 🕸️ Web Tokens
		webPity = 0,
		pity = 0,
		owned = owned, -- hero id -> stars (1-5)
		evo = {}, -- hero id -> true once evolved
		team = table.clone(Config.STARTERS),
		us = {}, -- per-hero stats for evolution challenges: k kills, d damage, u ults, w wins
		pass = { xp = 0, cl = {} },
		login = { day = 0, last = "" },
		codes = {},
		dev = false,
		fwDay = "",
		wins = 0,
		bestWave = 0,
		endless = 0,
		summons = 0,
		kills = 0,
	}
end

local function clean(p)
	local f = fresh()
	for k, v in f do
		if p[k] == nil then p[k] = v end
	end
	if type(p.pass) ~= "table" then p.pass = { xp = 0, cl = {} } end
	p.pass.cl = p.pass.cl or {}
	for id, n in p.owned do
		if not Config.HeroById[id] or type(n) ~= "number" then
			p.owned[id] = nil
		else
			p.owned[id] = math.clamp(math.floor(n), 1, 5)
		end
	end
	for id in p.evo do
		if not p.owned[id] then p.evo[id] = nil end
	end
	local team = {}
	for _, id in p.team do
		if p.owned[id] and #team < Config.TEAM_SIZE and not table.find(team, id) then table.insert(team, id) end
	end
	if #team == 0 then
		for id in p.owned do
			table.insert(team, id)
			break
		end
	end
	p.team = team
	p.v = 2
	return p
end

function Data.load(plr: Player)
	local p = nil
	if store then
		local ok, res = pcall(function()
			return (store :: DataStore):GetAsync("p_" .. plr.UserId)
		end)
		if ok and type(res) == "table" then
			p = res
		elseif not ok then
			warn("[BrickHeroes] Could not load save (turn on Studio API access to test saving):", res)
		end
	end
	profiles[plr] = clean(p or fresh())
	return profiles[plr]
end

function Data.get(plr: Player)
	return profiles[plr]
end

function Data.save(plr: Player)
	local p = profiles[plr]
	if not (p and store) then return end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync("p_" .. plr.UserId, p)
	end)
	if ok then dirty[plr] = nil else warn("[BrickHeroes] Save failed:", err) end
end

function Data.mark(plr: Player)
	dirty[plr] = true
end

function Data.release(plr: Player)
	Data.save(plr)
	profiles[plr] = nil
	dirty[plr] = nil
end

function Data.saveDirty()
	for plr in dirty do
		task.spawn(Data.save, plr)
	end
end

function Data.saveAll()
	for plr in profiles do
		Data.save(plr)
	end
end

-- give a hero: new = 1★, duplicate = +1★ and dust, maxed = gems and double dust
function Data.grant(p, id: string): { id: string, new: boolean, text: string }
	local h = Config.HeroById[id]
	p.summons = (p.summons or 0) + 1
	local have = p.owned[id]
	if not have then
		p.owned[id] = 1
		if #p.team < Config.TEAM_SIZE then table.insert(p.team, id) end
		return { id = id, new = true, text = "NEW!" }
	end
	local dust = Config.DUST_GAIN[h.rarity] or 5
	if have < 5 then
		p.owned[id] = have + 1
		p.dust += dust
		return { id = id, new = false, text = ("+1★ (%d★) +%d✨"):format(have + 1, dust) }
	end
	p.gems += 40
	p.dust += dust * 2
	return { id = id, new = false, text = ("MAX ★ +40💎 +%d✨"):format(dust * 2) }
end

-- hand out a reward table like { gems = 100, dust = 40, tickets = 1 }
function Data.give(p, r: { [string]: any })
	p.gems += r.gems or 0
	p.dust += r.dust or 0
	p.shards += r.shards or 0
	p.tickets += r.tickets or 0
	p.web += r.web or 0
end

function Data.rewardText(r: { [string]: any }): string
	local parts = {}
	if r.gems then table.insert(parts, ("💎%s"):format(Config.fmt(r.gems))) end
	if r.dust then table.insert(parts, ("✨%d"):format(r.dust)) end
	if r.shards then table.insert(parts, ("💠%d"):format(r.shards)) end
	if r.tickets then table.insert(parts, ("🎟️%d"):format(r.tickets)) end
	if r.web then table.insert(parts, ("🕸️%d"):format(r.web)) end
	return table.concat(parts, "  ")
end

function Data.all(): { [Player]: any }
	return profiles
end

return Data
