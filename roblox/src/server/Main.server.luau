-- Brick Heroes TD: server start-up. Builds the map, dresses every hero in Roblox catalog
-- items, then wires up the menus (Meta), battles (Match) and saving (Data).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
Players.CharacterAutoLoads = false

local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(script.Parent.Catalog)
local World = require(script.Parent.World)
local Data = require(script.Parent.Data)
local Match = require(script.Parent.Match)
local Meta = require(script.Parent.Meta)

-- remotes
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, n in { "Notify", "Fx", "Hud", "Profile", "Result", "Trade", "Save" } do
	local r = Instance.new("RemoteEvent")
	r.Name = n
	r.Parent = remotes
end
for _, n in {
	"GetProfile", "Summon", "SetTeam", "Craft", "Evolve", "ClaimPass", "ClaimLogin", "Redeem", "Leaderboard",
	"TradeRequest", "TradeAnswer", "TradeOffer", "TradeReady", "TradeCancel",
	"Place", "Upgrade", "Sell", "Info", "Ult", "Target", "Speed", "Skip", "SaveNow",
} do
	local r = Instance.new("RemoteFunction")
	r.Name = n
	r.Parent = remotes
end

-- hero and enemy models: real Roblox avatars dressed from the catalog (Catalog.luau).
-- They load in the background; the server copy is for battles, the client copy for menus.
local serverTpl = Instance.new("Folder")
serverTpl.Name = "HeroTemplates"
serverTpl.Parent = ServerStorage
local enemyTpl = Instance.new("Folder")
enemyTpl.Name = "EnemyTemplates"
enemyTpl.Parent = ServerStorage
local clientTpl = Instance.new("Folder")
clientTpl.Name = "HeroModels"
clientTpl.Parent = ReplicatedStorage
local clientEnemies = Instance.new("Folder")
clientEnemies.Name = "EnemyModels"
clientEnemies.Parent = ReplicatedStorage

-- the profile the client sees (with a couple of worked-out values added)
local function view(plr: Player, p)
	local v = table.clone(p)
	v.loginDay, v.loginReady = Meta.loginState(p)
	v.save = Data.state(plr)
	return v
end
local function push(plr: Player)
	local p = Data.get(plr)
	if p then (remotes.Profile :: RemoteEvent):FireClient(plr, view(plr, p)) end
end
-- the ☁️ save badge on the player's screen
Data.onState = function(plr, st)
	if plr.Parent then (remotes.Save :: RemoteEvent):FireClient(plr, st) end
end

World.build()
Meta.init(remotes, push, Match.inMatch)
Match.init(remotes, function(plr)
	push(plr)
	Meta.postScores(plr)
end)

task.spawn(function()
	-- starters and the heroes already on players' teams first, so people can play straight away
	local order, seen = {}, {}
	local function add(id: string)
		local h = Config.HeroById[id]
		if h and not seen[id] then
			seen[id] = true
			table.insert(order, h)
		end
	end
	for _, id in Config.STARTERS do
		add(id)
	end
	for _, plr in Players:GetPlayers() do
		local p = Data.get(plr)
		if p then
			for _, id in p.team do
				add(id)
			end
		end
	end
	for _, h in Config.Heroes do
		add(h.id)
	end
	Catalog.buildAll(order, Config.Enemies, function(h, model)
		model.Parent = serverTpl
		local c = model:Clone()
		c.Parent = clientTpl
		World.showHero(h, model)
	end, function(_kind, model)
		model.Parent = enemyTpl
		model:Clone().Parent = clientEnemies
	end)
end)
remotes.Parent = ReplicatedStorage -- clients start once remotes exist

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
	Meta.postScores(plr)
end
Players.PlayerAdded:Connect(setup)

Players.PlayerRemoving:Connect(function(plr)
	Match.removePlayer(plr)
	Meta.playerLeft(plr)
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

-- leaderboards in the lobby
task.spawn(function()
	task.wait(5)
	while true do
		local ok, lb = pcall(Meta.leaderboard)
		if ok then
			World.setBoard("wins", lb.wins, "wins")
			World.setBoard("endless", lb.endless, "waves")
			World.setBoard("devs", lb.devs, "wins")
		end
		task.wait(90)
	end
end);

(remotes.GetProfile :: RemoteFunction).OnServerInvoke = function(plr)
	local p = Data.get(plr)
	return p and view(plr, p)
end

------------------------------------------------------------------ battle actions
(remotes.Place :: RemoteFunction).OnServerInvoke = function(plr, id, pos)
	if type(id) ~= "string" or typeof(pos) ~= "Vector3" then return false, "Bad request" end
	return Match.place(plr, id, pos)
end
(remotes.Upgrade :: RemoteFunction).OnServerInvoke = function(plr, uid, path)
	return Match.upgrade(plr, uid, path)
end
(remotes.Sell :: RemoteFunction).OnServerInvoke = function(plr, uid)
	return Match.sell(plr, uid)
end
(remotes.Info :: RemoteFunction).OnServerInvoke = function(plr, uid)
	return Match.info(plr, uid)
end
(remotes.Ult :: RemoteFunction).OnServerInvoke = function(plr, uid)
	return Match.ult(plr, uid)
end
(remotes.Target :: RemoteFunction).OnServerInvoke = function(plr, uid)
	return Match.target(plr, uid)
end
(remotes.Speed :: RemoteFunction).OnServerInvoke = function(plr)
	return Match.setSpeed(plr)
end
(remotes.SaveNow :: RemoteFunction).OnServerInvoke = function(plr)
	return Data.saveNow(plr)
end
(remotes.Skip :: RemoteFunction).OnServerInvoke = function(plr)
	return Match.skip(plr)
end

-- players who joined before the map finished
for _, plr in Players:GetPlayers() do
	if not Data.get(plr) then task.spawn(setup, plr) end
end
