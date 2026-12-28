--!strict
-- Brick Heroes TD: server entry point. Loads saves, builds the lobby, routes every client request
-- (with type checks and rate limits), and runs all battles on this server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")

-- In Studio, pass server script errors to the players' screens so they're easy to spot while testing
-- (the client shows them as red messages). Connected first, so even a failed require is reported.
if RunService:IsStudio() then
	ScriptContext.Error:Connect(function(message: string, trace: string)
		local line = string.match(trace or "", "[%w_]+:%d+") or ""
		ReplicatedStorage:SetAttribute("ServerError", string.sub(line .. " " .. tostring(message), 1, 300))
	end)
end

local Config = require(ReplicatedStorage.Modules.Config)
local Managers = script.Parent:WaitForChild("Managers")
local Data = require(Managers.DataManager)
local Economy = require(Managers.EconomyManager)
local Summon = require(Managers.SummonManager)
local Lobby = require(Managers.LobbyManager)
local Match = require(Managers.Match)
local LobbyBuilder = require(ReplicatedStorage.Assets.LobbyBuilder)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = Remotes:WaitForChild("Request") :: RemoteFunction
local ProfileRE = Remotes:WaitForChild("Profile") :: RemoteEvent
local MatchRE = Remotes:WaitForChild("Match") :: RemoteEvent
local NotifyRE = Remotes:WaitForChild("Notify") :: RemoteEvent

-- build the plaza. A failure here must never stop the server from answering players.
local lobbySpawn = Vector3.new(0, 3.2, 52)
do
	local ok, spawnOrErr = pcall(LobbyBuilder.build, workspace)
	if ok and typeof(spawnOrErr) == "Vector3" then
		lobbySpawn = spawnOrErr
	elseif not ok then
		warn("[BrickHeroesTD] building the plaza failed:", spawnOrErr)
	end
end

local matches: { [number]: any } = {}
local matchOf: { [Player]: any } = {}
local slotsUsed: { [number]: boolean } = {}

local function notify(plr: Player, msg: string, kind: string?)
	NotifyRE:FireClient(plr, msg, kind or "info")
end

----------------------------------------------------------------------------------------------------
-- profile pushes
----------------------------------------------------------------------------------------------------
local pushQueued: { [Player]: boolean } = {}
local function profileView(plr: Player): any?
	local p = Data.get(plr)
	if not p then
		return nil
	end
	local day, can = Economy.loginState(p)
	local quests = {}
	for i, q in Economy.quests(p) do
		local def = Config.QUESTS[q.i]
		quests[i] = { text = def.text, p = q.p, n = def.n, done = q.done, r = Economy.text(def.r) }
	end
	return {
		p = p,
		loginDay = day,
		loginReady = can,
		quests = quests,
		save = Data.state(plr),
		inMatch = matchOf[plr] ~= nil,
	}
end

local function push(plr: Player)
	if pushQueued[plr] then
		return
	end
	pushQueued[plr] = true
	task.defer(function()
		pushQueued[plr] = nil
		local ok, v = pcall(profileView, plr)
		if not ok then
			warn("[BrickHeroesTD] profile view failed:", v)
			return
		end
		if v and plr.Parent == Players then
			ProfileRE:FireClient(plr, v)
		end
	end)
end

Data.onState = function(plr: Player, st)
	if plr.Parent == Players then
		ProfileRE:FireClient(plr, { saveOnly = st })
	end
end

----------------------------------------------------------------------------------------------------
-- characters: free in the lobby, parked behind the city gate during a battle
----------------------------------------------------------------------------------------------------
local function park(plr: Player, cf: CFrame?)
	local ch = plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	if cf then
		root.Anchored = false
		ch:PivotTo(cf)
		root.Anchored = true
	else
		root.Anchored = false
		ch:PivotTo(CFrame.new(lobbySpawn + Vector3.new(math.random(-6, 6), 3, math.random(-6, 6))))
	end
end

----------------------------------------------------------------------------------------------------
-- battles
----------------------------------------------------------------------------------------------------
local function freeSlot(): number
	local i = 1
	while slotsUsed[i] do
		i += 1
	end
	slotsUsed[i] = true
	return i
end

local function endMatch(m: any, win: boolean)
	for _, plr in m.players do
		local res = Economy.matchRewards(plr, m, win)
		MatchRE:FireClient(plr, "end", res)
		push(plr)
	end
	-- give everyone time to see the results, then tidy up
	task.delay(25, function()
		if matches[m.id] then
			for _, plr in table.clone(m.players) do
				if matchOf[plr] == m then
					matchOf[plr] = nil
					MatchRE:FireClient(plr, "leave")
					park(plr, nil)
					push(plr)
				end
			end
			matches[m.id] = nil
			slotsUsed[m.slot] = nil
			m:destroy()
		end
	end)
end

local function leaveMatch(plr: Player)
	local m = matchOf[plr]
	if not m then
		return
	end
	matchOf[plr] = nil
	-- an Endless run has no finish line: leaving banks the waves you survived
	if m.mode == "endless" and m.state == "play" and m.wave > 1 then
		local res = Economy.matchRewards(plr, m, false)
		if plr.Parent == Players and res.text and res.text ~= "" then
			notify(plr, ("Endless run banked (wave %d): %s"):format(m.wave, res.text), "good")
		end
	end
	m:removePlayer(plr)
	if plr.Parent == Players then
		MatchRE:FireClient(plr, "leave")
		park(plr, nil)
		push(plr)
	end
	if #m.players == 0 and matches[m.id] then
		matches[m.id] = nil
		slotsUsed[m.slot] = nil
		m:destroy()
	end
end

Lobby.busy = function(plr: Player): boolean
	return matchOf[plr] ~= nil
end

Lobby.startMatch = function(pt): (boolean, string?)
	local list = {}
	local profiles = {}
	for _, plr in pt.members do
		local p = Data.get(plr)
		if plr.Parent == Players and p and not matchOf[plr] then
			table.insert(list, plr)
			profiles[plr] = p
		end
	end
	if #list == 0 then
		return false, "Nobody is ready."
	end
	local ch = Config.ChapterById[pt.chapter]
	local m = Match.new({
		players = list,
		profiles = profiles,
		chapter = ch,
		mode = pt.mode,
		slot = freeSlot(),
		onFinish = endMatch,
	})
	matches[m.id] = m
	for i, plr in list do
		matchOf[plr] = m
		park(plr, m:standPoint(i))
		local mates = {}
		for _, o in list do
			table.insert(mates, { id = o.UserId, name = o.DisplayName })
		end
		MatchRE:FireClient(plr, "start", {
			id = m.id,
			chapter = ch.id,
			mode = pt.mode,
			origin = m.origin,
			total = m.total == math.huge and 0 or m.total,
			team = profiles[plr].team,
			players = mates,
			folder = m.unitFolder,
		})
		push(plr)
	end
	return true
end

RunService.Heartbeat:Connect(function(dt)
	for _, m in matches do
		local ok, err = pcall(m.step, m, dt)
		if not ok then
			warn("[BrickHeroesTD] match error:", err)
		end
	end
end)

----------------------------------------------------------------------------------------------------
-- requests: one RemoteFunction, a token bucket per player, every argument type-checked downstream
----------------------------------------------------------------------------------------------------
local bucket: { [Player]: { n: number, t: number } } = {}
local function allow(plr: Player): boolean
	local b = bucket[plr]
	local now = os.clock()
	if not b then
		b = { n = 20, t = now }
		bucket[plr] = b
	end
	b.n = math.min(20, b.n + (now - b.t) * 12)
	b.t = now
	if b.n < 1 then
		return false
	end
	b.n -= 1
	return true
end

local MATCH_ACTIONS = { place = true, upgrade = true, sell = true, target = true, ult = true, skip = true, speed = true }

local handlers: { [string]: (Player, any, any, any, any) -> (boolean, any) } = {
	profile = function(plr)
		return true, profileView(plr)
	end,
	ping = function()
		return true, "pong"
	end,
	summon = function(plr, banner, count)
		if matchOf[plr] then
			return false, "Finish your battle first."
		end
		return Summon.summon(plr, banner, count)
	end,
	craft = function(plr, id)
		return Summon.craft(plr, id)
	end,
	evolve = function(plr, id)
		return Summon.evolve(plr, id)
	end,
	team = function(plr, team)
		if matchOf[plr] then
			return false, "You can't change your team during a battle."
		end
		return Summon.setTeam(plr, team)
	end,
	login = function(plr)
		return Economy.claimLogin(plr)
	end,
	quest = function(plr, i)
		return Economy.claimQuest(plr, i)
	end,
	ach = function(plr, i)
		return Economy.claimAchievement(plr, i)
	end,
	redeem = function(plr, code)
		return Economy.redeem(plr, code)
	end,
	settings = function(plr, s)
		local p = Data.get(plr)
		if not p or type(s) ~= "table" then
			return false, "Bad request."
		end
		local q = s.quality
		if type(q) == "number" and (q == 1 or q == 2 or q == 3) then
			p.settings.quality = q
		end
		for _, k in { "music", "sfx" } do
			local v = s[k]
			if type(v) == "number" and v == v then
				p.settings[k] = math.clamp(v, 0, 1)
			end
		end
		for _, k in { "numbers", "shake" } do
			if type(s[k]) == "boolean" then
				p.settings[k] = s[k]
			end
		end
		Data.mark(plr)
		return true
	end,
	save = function(plr)
		return Data.saveNow(plr)
	end,
	parties = function()
		return true, Lobby.list()
	end,
	party_create = function(plr, ch, mode, open)
		return Lobby.create(plr, ch, mode, open)
	end,
	party_options = function(plr, ch, mode, open)
		return Lobby.options(plr, ch, mode, open)
	end,
	party_join = function(plr, id)
		return Lobby.join(plr, id)
	end,
	party_leave = function(plr)
		Lobby.leave(plr)
		return true
	end,
	party_start = function(plr)
		return Lobby.start(plr)
	end,
	leave = function(plr)
		leaveMatch(plr)
		return true
	end,
}

Request.OnServerInvoke = function(plr: Player, action: any, a: any, b: any, c: any)
	if type(action) ~= "string" or not allow(plr) then
		return false, "Slow down!"
	end
	if MATCH_ACTIONS[action] then
		local m = matchOf[plr]
		if not m then
			return false, "You're not in a battle."
		end
		return m:request(plr, action, a, b, c)
	end
	local h = handlers[action]
	if not h then
		return false, "Unknown action."
	end
	local ok, r1, r2 = pcall(h, plr, a, b, c)
	if not ok then
		warn("[BrickHeroesTD] request", action, "failed:", r1)
		return false, "Something went wrong."
	end
	if r1 then
		push(plr)
	end
	return r1, r2
end

----------------------------------------------------------------------------------------------------
-- players
----------------------------------------------------------------------------------------------------
local function onJoin(plr: Player)
	plr.CharacterAdded:Connect(function(ch)
		task.defer(function()
			local m = matchOf[plr]
			if m then
				local i = table.find(m.players, plr) or 1
				park(plr, m:standPoint(i))
			elseif ch.Parent then
				park(plr, nil)
			end
		end)
	end)
	local ok, p = pcall(Data.load, plr)
	if not ok then
		warn("[BrickHeroesTD] loading", plr.Name, "failed:", p)
		p = Data.offline(plr, "Your save couldn't be loaded, so this session won't be saved. Rejoin to try again.")
	end
	if not p or plr.Parent ~= Players then
		return
	end
	push(plr)
	Lobby.broadcast()
end

Players.PlayerAdded:Connect(onJoin)
for _, plr in Players:GetPlayers() do
	task.spawn(onJoin, plr)
end

Players.PlayerRemoving:Connect(function(plr)
	Lobby.leave(plr)
	leaveMatch(plr)
	bucket[plr] = nil
	Economy.forget(plr)
	Data.release(plr)
end)

game:BindToClose(function()
	Data.saveAll()
end)

-- autosave
task.spawn(function()
	while true do
		task.wait(60)
		Data.saveDirty()
	end
end)

_G.BrickHeroesTD = { matches = matches, matchOf = matchOf, notify = notify } -- for tests in Studio
