-- Brick Heroes TD: server start-up. Builds hero models and the map, then wires up
-- summoning, teams, battles and saving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
Players.CharacterAutoLoads = false

local Config = require(ReplicatedStorage.Shared.Config)
local Rig = require(ReplicatedStorage.Shared.Rig)
local World = require(script.Parent.World)
local Data = require(script.Parent.Data)
local Match = require(script.Parent.Match)

-- remotes
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, n in { "Notify", "Fx", "Hud", "Profile", "Result" } do
	local r = Instance.new("RemoteEvent")
	r.Name = n
	r.Parent = remotes
end
for _, n in { "GetProfile", "Summon", "SetTeam", "Place", "Upgrade", "Sell", "Info" } do
	local r = Instance.new("RemoteFunction")
	r.Name = n
	r.Parent = remotes
end

-- build every hero once: server copy for battles, client copy for the menus
local serverTpl = Instance.new("Folder")
serverTpl.Name = "HeroTemplates"
local clientTpl = Instance.new("Folder")
clientTpl.Name = "HeroModels"
for _, h in Config.Heroes do
	local ok, model = pcall(Rig.buildHero, h)
	if ok then
		model.Parent = serverTpl
		model:Clone().Parent = clientTpl
	else
		warn("[BrickHeroes] Could not build hero", h.id, model)
	end
end
serverTpl.Parent = ServerStorage
clientTpl.Parent = ReplicatedStorage

World.build(serverTpl)
Match.init(remotes)
remotes.Parent = ReplicatedStorage -- clients start once remotes exist

local function push(plr: Player)
	local p = Data.get(plr)
	if p then (remotes.Profile :: RemoteEvent):FireClient(plr, p) end
end

------------------------------------------------------------------ players
local function spawnChar(plr: Player)
	if not plr.Parent then return end
	plr:LoadCharacter()
end

local function setup(plr: Player)
	Data.load(plr)
	plr.CharacterAdded:Connect(function(ch)
		local hum = ch:WaitForChild("Humanoid") :: Humanoid
		task.defer(function()
			if Match.inMatch(plr) then
				ch:PivotTo(World.arenaSpawn)
			else
				ch:PivotTo(World.lobbySpawn)
			end
		end)
		hum.Died:Connect(function()
			task.delay(3, spawnChar, plr)
		end)
	end)
	spawnChar(plr)
	push(plr)
end
Players.PlayerAdded:Connect(setup)

Players.PlayerRemoving:Connect(function(plr)
	Match.removePlayer(plr)
	Data.release(plr)
end)

game:BindToClose(function()
	Data.saveAll()
end)

task.spawn(function()
	while true do
		task.wait(60)
		Data.saveDirty()
	end
end)

------------------------------------------------------------------ summoning
local byRarity: { [number]: { string } } = {}
for _, h in Config.Heroes do
	byRarity[h.rarity] = byRarity[h.rarity] or {}
	table.insert(byRarity[h.rarity], h.id)
end

local function rollRarity(pity: number): number
	if pity >= Config.PITY - 1 then
		return math.random() < 0.15 and 6 or 5
	end
	local total = 0
	for _, r in Config.Rarities do
		total += r.weight
	end
	local x = math.random() * total
	for i, r in Config.Rarities do
		x -= r.weight
		if x <= 0 then return i end
	end
	return 1
end

local function summonOne(p)
	local r = rollRarity(p.pity)
	while not byRarity[r] do
		r -= 1
	end
	p.pity = r >= 5 and 0 or p.pity + 1
	local pool = byRarity[r]
	local id = pool[math.random(1, #pool)]
	local dupe = (p.owned[id] or 0) > 0
	p.owned[id] = (p.owned[id] or 0) + 1
	p.summons = (p.summons or 0) + 1
	return { id = id, dupe = dupe, stars = math.min(p.owned[id], 5) }
end

(remotes.Summon :: RemoteFunction).OnServerInvoke = function(plr, count)
	local p = Data.get(plr)
	if not p then return { ok = false, msg = "Still loading…" } end
	count = count == 10 and 10 or 1
	local cost = Config.SUMMON_COST * count
	if p.gems < cost then return { ok = false, msg = ("You need 💎%d"):format(cost) } end
	p.gems -= cost
	local out = {}
	for _ = 1, count do
		table.insert(out, summonOne(p))
	end
	-- new heroes go straight onto the team if there is room
	for _, r in out do
		if #p.team < Config.TEAM_SIZE and not table.find(p.team, r.id) then table.insert(p.team, r.id) end
	end
	Data.mark(plr)
	push(plr)
	return { ok = true, results = out }
end

(remotes.SetTeam :: RemoteFunction).OnServerInvoke = function(plr, team)
	local p = Data.get(plr)
	if not p or type(team) ~= "table" then return false end
	if Match.inMatch(plr) then return false end
	local clean = {}
	for _, id in team do
		if type(id) == "string" and p.owned[id] and not table.find(clean, id) and #clean < Config.TEAM_SIZE then
			table.insert(clean, id)
		end
	end
	if #clean == 0 then return false end
	p.team = clean
	Data.mark(plr)
	push(plr)
	return true
end

(remotes.GetProfile :: RemoteFunction).OnServerInvoke = function(plr)
	return Data.get(plr)
end

------------------------------------------------------------------ battle actions
(remotes.Place :: RemoteFunction).OnServerInvoke = function(plr, id, pos)
	if type(id) ~= "string" or typeof(pos) ~= "Vector3" then return false, "Bad request" end
	return Match.place(plr, id, pos)
end
(remotes.Upgrade :: RemoteFunction).OnServerInvoke = function(plr, uid)
	if type(uid) ~= "number" then return false end
	return Match.upgrade(plr, uid)
end
(remotes.Sell :: RemoteFunction).OnServerInvoke = function(plr, uid)
	if type(uid) ~= "number" then return false end
	return Match.sell(plr, uid)
end
(remotes.Info :: RemoteFunction).OnServerInvoke = function(plr, uid)
	if type(uid) ~= "number" then return nil end
	return Match.info(plr, uid)
end

-- players who joined before the map finished
for _, plr in Players:GetPlayers() do
	if not Data.get(plr) then task.spawn(setup, plr) end
end
