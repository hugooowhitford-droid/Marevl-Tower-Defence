-- Player saves: gems, owned heroes, team. Uses DataStores (works once the game is
-- published and "Enable Studio Access to API Services" is on); otherwise it keeps
-- data in memory for the session so testing in Studio still works.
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
	return { gems = Config.START_GEMS, owned = owned, team = table.clone(Config.STARTERS), pity = 0, wins = 0, bestWave = 0, summons = 0 }
end

local function clean(p)
	local f = fresh()
	for k, v in f do
		if p[k] == nil then p[k] = v end
	end
	-- forget heroes that no longer exist
	for id in p.owned do
		if not Config.HeroById[id] then p.owned[id] = nil end
	end
	local team = {}
	for _, id in p.team do
		if p.owned[id] and #team < Config.TEAM_SIZE and not table.find(team, id) then table.insert(team, id) end
	end
	p.team = team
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

return Data
