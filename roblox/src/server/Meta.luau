-- Everything outside battles: summoning, team, crafting, evolving, Hero Pass, daily login,
-- codes, leaderboards and trading.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)

local Meta = {}
local R: Folder
local push: (Player) -> ()
local inMatch: (Player) -> boolean = function(_plr: Player)
	return false
end

local function notify(plr: Player, msg: string)
	(R.Notify :: RemoteEvent):FireClient(plr, msg)
end

local function today(): string
	return os.date("!%Y-%m-%d") :: string
end
local function yesterday(): string
	return os.date("!%Y-%m-%d", os.time() - 86400) :: string
end

------------------------------------------------------------------ summoning
local normalPool: { [number]: { string } } = {}
local webPool: { [number]: { string } } = {}
for _, h in Config.Heroes do
	if Config.inNormalPool(h) then
		normalPool[h.rarity] = normalPool[h.rarity] or {}
		table.insert(normalPool[h.rarity], h.id)
	end
	local base = Config.LIMITED_BASE[h.id]
	if base then
		webPool[base] = webPool[base] or {}
		table.insert(webPool[base], h.id)
	end
end

local function pick(pool: { [number]: { string } }, r: number): string
	while r > 1 and not pool[r] do
		r -= 1
	end
	local list = pool[r] or pool[2] or pool[1]
	return list[math.random(1, #list)]
end

local function rollNormal(): number
	local total = 0
	for i = 1, 6 do
		total += Config.Rarities[i].weight
	end
	local x = math.random() * total
	for i = 1, 6 do
		x -= Config.Rarities[i].weight
		if x <= 0 then return i end
	end
	return 1
end

local function rollWeb(): number
	local total = 0
	for _, w in Config.WEB_WEIGHTS do
		total += w
	end
	local x = math.random() * total
	for r = 2, 5 do
		x -= Config.WEB_WEIGHTS[r]
		if x <= 0 then return r end
	end
	return 2
end

function Meta.summon(plr: Player, banner: any, count: any)
	local p = Data.get(plr)
	if not p then return { ok = false, msg = "Still loading…" } end
	local n = count == 10 and 10 or 1
	local ids = {}
	if banner == "web" then
		local cost = n == 10 and Config.WEB10_COST or Config.WEB_COST
		if p.web < cost then return { ok = false, msg = ("You need 🕸️%d Web Tokens. Earn them in every battle!"):format(cost) } end
		p.web -= cost
		for _ = 1, n do
			p.webPity += 1
			local r = rollWeb()
			if p.webPity >= Config.WEB_PITY then r = 5 end
			if r == 5 then p.webPity = 0 end
			table.insert(ids, pick(webPool, r))
		end
	elseif banner == "ticket" then
		if p.tickets < 1 then return { ok = false, msg = "You have no 🎟️ Mythic Tickets" } end
		p.tickets -= 1
		n = 1
		table.insert(ids, pick(normalPool, 5))
	else
		local cost = n == 10 and Config.SUMMON10_COST or Config.SUMMON_COST
		if p.gems < cost then return { ok = false, msg = ("You need 💎%d"):format(cost) } end
		p.gems -= cost
		local rs = {}
		for i = 1, n do
			local r
			if p.pity >= Config.PITY - 1 then
				r = math.random() < 0.15 and 6 or 5
			else
				r = rollNormal()
			end
			p.pity = r >= 5 and 0 or p.pity + 1
			rs[i] = r
		end
		-- a 10-pull always has at least one Rare
		if n == 10 and math.max(table.unpack(rs)) < 2 then rs[10] = 2 end
		for _, r in rs do
			table.insert(ids, pick(normalPool, r))
		end
	end
	local results, best = {}, nil
	for _, id in ids do
		local res = Data.grant(p, id)
		table.insert(results, res)
		local h = Config.HeroById[id]
		local rank = Config.LIMITED_BASE[id] or h.rarity
		if not best or rank > best.rank then best = { id = id, rank = rank } end
	end
	Data.mark(plr)
	push(plr)
	return { ok = true, results = results, best = best and best.id, rank = best and best.rank }
end

------------------------------------------------------------------ team, crafting, evolving
function Meta.setTeam(plr: Player, team: any)
	local p = Data.get(plr)
	if not p or type(team) ~= "table" then return false end
	if inMatch(plr) then return false, "You can't change your team during a battle" end
	local clean = {}
	for _, id in team do
		if type(id) == "string" and p.owned[id] and not table.find(clean, id) and #clean < Config.TEAM_SIZE then table.insert(clean, id) end
	end
	if #clean == 0 then return false, "Your team needs at least one hero" end
	p.team = clean
	Data.mark(plr)
	push(plr)
	return true
end

function Meta.craft(plr: Player, id: any)
	local p = Data.get(plr)
	local h = type(id) == "string" and Config.HeroById[id]
	if not (p and h) then return { ok = false } end
	if not p.owned[id] then return { ok = false, msg = "You can only use Hero Dust on heroes you own" } end
	if Config.isLimited(h) or h.rarity == Config.EXCLUSIVE then return { ok = false, msg = "This hero can't be crafted" } end
	if p.owned[id] >= 5 then return { ok = false, msg = "Already 5★" } end
	local cost = Config.craftCost(h.rarity)
	if p.dust < cost then return { ok = false, msg = ("You need ✨%d Hero Dust"):format(cost) } end
	p.dust -= cost
	p.owned[id] += 1
	Data.mark(plr)
	push(plr)
	return { ok = true, msg = ("%s is now %d★!"):format(h.name, p.owned[id]) }
end

function Meta.evolve(plr: Player, id: any)
	local p = Data.get(plr)
	local h = type(id) == "string" and Config.HeroById[id]
	if not (p and h and p.owned[id]) then return { ok = false, msg = "You don't own this hero" } end
	if p.evo[id] then return { ok = false, msg = "Already evolved" } end
	if not Config.canEvolve(h.rarity) then return { ok = false, msg = "Common and Rare heroes can't evolve" } end
	local q = Config.evoQuest(id)
	local have = (p.us[id] and p.us[id][q.k]) or 0
	if have < q.need[h.rarity] then return { ok = false, msg = "Finish this hero's evolution challenge first" } end
	local sh, gems = Config.EVO_SHARDS[h.rarity], Config.EVO_GEMS[h.rarity]
	if p.shards < sh then return { ok = false, msg = ("You need 💠%d Evo Shards"):format(sh) } end
	if p.gems < gems then return { ok = false, msg = ("You need 💎%d"):format(gems) } end
	p.shards -= sh
	p.gems -= gems
	p.evo[id] = true
	Data.mark(plr)
	push(plr)
	return { ok = true, msg = ("%s EVOLVED into %s!"):format(h.name, h.evo and h.evo.name or h.name) }
end

------------------------------------------------------------------ pass, login, codes
function Meta.claimPass(plr: Player, tier: any)
	local p = Data.get(plr)
	if not p or type(tier) ~= "number" then return { ok = false } end
	tier = math.floor(tier)
	local have = math.min(Config.PASS_MAX, math.floor(p.pass.xp / Config.PASS_XP))
	if tier < 1 or tier > have then return { ok = false, msg = "Tier not reached yet" } end
	local key = tostring(tier)
	if p.pass.cl[key] then return { ok = false, msg = "Already claimed" } end
	p.pass.cl[key] = true
	local r = Config.passReward(tier)
	Data.give(p, r)
	local msg = "Tier " .. tier .. ": " .. Data.rewardText(r)
	local hero = nil
	if r.hero then
		if p.owned[r.hero] then
			p.tickets += 1
			msg ..= "  (you already have " .. Config.HeroById[r.hero].name .. ", so you got a 🎟️ Mythic Ticket)"
		else
			Data.grant(p, r.hero)
			p.summons -= 1
			hero = r.hero
			msg ..= "  + " .. Config.HeroById[r.hero].name .. "!"
		end
	end
	Data.mark(plr)
	push(plr)
	return { ok = true, msg = msg, hero = hero }
end

function Meta.loginState(p): (number, boolean)
	local t = today()
	if p.login.last == t then return p.login.day, false end
	local nextDay = p.login.last == yesterday() and (p.login.day % 7) + 1 or 1
	return nextDay, true
end

function Meta.claimLogin(plr: Player)
	local p = Data.get(plr)
	if not p then return { ok = false } end
	local day, ready = Meta.loginState(p)
	if not ready then return { ok = false, msg = "Come back tomorrow!" } end
	local r = Config.LOGIN[day]
	Data.give(p, r)
	p.login = { day = day, last = today() }
	Data.mark(plr)
	push(plr)
	return { ok = true, msg = ("Day %d reward: %s"):format(day, Data.rewardText(r)) }
end

function Meta.redeem(plr: Player, code: any)
	local p = Data.get(plr)
	if not p or type(code) ~= "string" then return { ok = false } end
	local c = string.lower((string.gsub(code, "%s+", "")))
	if c == Config.DEV_CODE then
		p.dev = true
		Data.mark(plr)
		push(plr)
		return { ok = true, msg = "🛠️ You now have the DEV title. You show on the dev board, not the main leaderboards." }
	end
	local r = Config.CODES[c]
	if not r then return { ok = false, msg = "That code does not work" } end
	if p.codes[c] then return { ok = false, msg = "You already claimed " .. string.upper(c) } end
	p.codes[c] = true
	Data.give(p, r)
	Data.mark(plr)
	push(plr)
	return { ok = true, msg = r.msg }
end

------------------------------------------------------------------ leaderboards
-- devs are kept off the main boards and shown in their own section
local boards: { [string]: OrderedDataStore? } = {}
pcall(function()
	boards.wins = DataStoreService:GetOrderedDataStore("BH_Wins")
	boards.endless = DataStoreService:GetOrderedDataStore("BH_Endless")
	boards.devs = DataStoreService:GetOrderedDataStore("BH_Devs")
end)
local cached = { wins = {}, endless = {}, devs = {}, at = 0 }
local names: { [number]: string } = {}

local function nameOf(uid: number): string
	if names[uid] then return names[uid] end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(uid)
	end)
	names[uid] = ok and n or ("Player " .. uid)
	return names[uid]
end

function Meta.postScores(plr: Player)
	local p = Data.get(plr)
	if not p then return end
	local key = "u_" .. plr.UserId
	task.spawn(function()
		pcall(function()
			if p.dev then
				if boards.devs then (boards.devs :: OrderedDataStore):SetAsync(key, p.wins) end
				if boards.wins then (boards.wins :: OrderedDataStore):RemoveAsync(key) end
				if boards.endless then (boards.endless :: OrderedDataStore):RemoveAsync(key) end
			else
				if boards.wins then (boards.wins :: OrderedDataStore):SetAsync(key, p.wins) end
				if boards.endless then (boards.endless :: OrderedDataStore):SetAsync(key, p.endless) end
			end
		end)
	end)
end

local function fetch(which: string)
	local ds = boards[which]
	local list = {}
	if ds then
		local ok, page = pcall(function()
			return (ds :: OrderedDataStore):GetSortedAsync(false, 20):GetCurrentPage()
		end)
		if ok then
			for _, e in page do
				local uid = tonumber(string.sub(e.key, 3))
				if uid then table.insert(list, { name = nameOf(uid), value = e.value, uid = uid }) end
			end
		end
	end
	-- players in this server always show, even when DataStores are off (Studio)
	if #list == 0 then
		for plr, p in Data.all() do
			local isDev = p.dev == true
			if (which == "devs") == isDev then
				table.insert(list, { name = plr.Name, value = which == "endless" and p.endless or p.wins, uid = plr.UserId })
			end
		end
		table.sort(list, function(a, b)
			return a.value > b.value
		end)
	end
	return list
end

function Meta.leaderboard()
	if os.clock() - cached.at > 60 or cached.at == 0 then
		cached.at = os.clock()
		cached.wins = fetch("wins")
		cached.endless = fetch("endless")
		cached.devs = fetch("devs")
	end
	return { wins = cached.wins, endless = cached.endless, devs = cached.devs }
end

------------------------------------------------------------------ trading (request, offer, ready, confirm)
type Trade = { a: Player, b: Player, offer: { [Player]: { string } }, ready: { [Player]: boolean }, confirm: { [Player]: boolean }, stage: string }
local trades: { [Player]: Trade } = {}
local requests: { [Player]: { [Player]: number } } = {} -- target -> { from -> time }
local MAX_OFFER = 6

local function tradeEvent(plr: Player, kind: string, payload: any)
	(R.Trade :: RemoteEvent):FireClient(plr, kind, payload)
end

local function other(t: Trade, plr: Player): Player
	return t.a == plr and t.b or t.a
end

local function tradeState(t: Trade, plr: Player)
	local o = other(t, plr)
	local op = Data.get(o)
	local function list(who: Player)
		local out = {}
		local prof = Data.get(who)
		for _, id in t.offer[who] do
			table.insert(out, { id = id, stars = prof and prof.owned[id] or 1, evo = prof and prof.evo[id] or false })
		end
		return out
	end
	return {
		with = o.Name,
		withId = o.UserId,
		mine = list(plr),
		theirs = list(o),
		myReady = t.ready[plr] or false,
		theirReady = t.ready[o] or false,
		myConfirm = t.confirm[plr] or false,
		theirConfirm = t.confirm[o] or false,
		stage = t.stage,
		theirOwnedCount = op and #op.team or 0,
	}
end

local function sync(t: Trade)
	tradeEvent(t.a, "state", tradeState(t, t.a))
	tradeEvent(t.b, "state", tradeState(t, t.b))
end

local function closeTrade(t: Trade, why: string)
	trades[t.a] = nil
	trades[t.b] = nil
	tradeEvent(t.a, "closed", why)
	tradeEvent(t.b, "closed", why)
end

local function countOwned(p): number
	local n = 0
	for _ in p.owned do
		n += 1
	end
	return n
end

local function doSwap(t: Trade): (boolean, string?)
	local pa, pb = Data.get(t.a), Data.get(t.b)
	if not (pa and pb) then return false, "Someone left" end
	-- check everything is still owned
	for _, who in { t.a, t.b } do
		local prof = Data.get(who)
		for _, id in t.offer[who] do
			if not prof.owned[id] then return false, who.Name .. " no longer has that hero" end
		end
	end
	if countOwned(pa) - #t.offer[t.a] + #t.offer[t.b] < 1 or countOwned(pb) - #t.offer[t.b] + #t.offer[t.a] < 1 then
		return false, "Everyone needs to keep at least one hero"
	end
	local moves = {}
	for _, from in { t.a, t.b } do
		local to = other(t, from)
		local fp, tp = Data.get(from), Data.get(to)
		for _, id in t.offer[from] do
			table.insert(moves, { fp = fp, tp = tp, id = id, stars = fp.owned[id], evo = fp.evo[id] })
		end
	end
	for _, m in moves do
		m.fp.owned[m.id] = nil
		m.fp.evo[m.id] = nil
		local i = table.find(m.fp.team, m.id)
		if i then table.remove(m.fp.team, i) end
	end
	for _, m in moves do
		local have = m.tp.owned[m.id]
		if have then
			local total = have + m.stars
			if total > 5 then m.tp.dust += (total - 5) * (Config.DUST_GAIN[Config.HeroById[m.id].rarity] or 5) end
			m.tp.owned[m.id] = math.min(5, total)
		else
			m.tp.owned[m.id] = m.stars
		end
		if m.evo then m.tp.evo[m.id] = true end
	end
	for _, prof in { pa, pb } do
		if #prof.team == 0 then
			for id in prof.owned do
				table.insert(prof.team, id)
				break
			end
		end
	end
	return true, nil
end

function Meta.tradeRequest(plr: Player, target: any)
	if typeof(target) ~= "Instance" or not target:IsA("Player") or target == plr or target.Parent ~= Players then return { ok = false } end
	local tgt = target :: Player
	if trades[plr] then return { ok = false, msg = "Finish your current trade first" } end
	if trades[tgt] then return { ok = false, msg = tgt.Name .. " is already trading" } end
	if inMatch(plr) or inMatch(tgt) then return { ok = false, msg = "You can't trade during a battle" } end
	requests[tgt] = requests[tgt] or {}
	requests[tgt][plr] = os.clock()
	tradeEvent(tgt, "request", { from = plr, name = plr.Name })
	return { ok = true, msg = "Trade request sent to " .. tgt.Name }
end

function Meta.tradeAnswer(plr: Player, from: any, accept: any)
	if typeof(from) ~= "Instance" or not from:IsA("Player") then return { ok = false } end
	local src = from :: Player
	local reqs = requests[plr]
	local at = reqs and reqs[src]
	if reqs then reqs[src] = nil end
	if not at or os.clock() - at > 60 then return { ok = false, msg = "That request has expired" } end
	if not accept then
		notify(src, plr.Name .. " declined your trade")
		return { ok = true }
	end
	if trades[plr] or trades[src] or src.Parent ~= Players then return { ok = false, msg = "They're busy right now" } end
	local t: Trade = { a = src, b = plr, offer = { [src] = {}, [plr] = {} }, ready = {}, confirm = {}, stage = "offer" }
	trades[src] = t
	trades[plr] = t
	sync(t)
	return { ok = true }
end

function Meta.tradeOffer(plr: Player, ids: any)
	local t = trades[plr]
	local p = Data.get(plr)
	if not (t and p) or type(ids) ~= "table" then return false end
	local clean = {}
	for _, id in ids do
		local h = type(id) == "string" and Config.HeroById[id]
		if h and p.owned[id] and Config.tradeable(h) and not table.find(clean, id) and #clean < MAX_OFFER then table.insert(clean, id) end
	end
	t.offer[plr] = clean
	t.ready = {}
	t.confirm = {}
	t.stage = "offer"
	sync(t)
	return true
end

function Meta.tradeReady(plr: Player, on: any)
	local t = trades[plr]
	if not t then return false end
	if t.stage == "offer" then
		t.ready[plr] = on == true
		if t.ready[t.a] and t.ready[t.b] then
			if #t.offer[t.a] + #t.offer[t.b] == 0 then
				t.ready = {}
				notify(plr, "Add at least one hero first")
			else
				t.stage = "confirm"
			end
		end
	elseif t.stage == "confirm" then
		t.confirm[plr] = on == true
		if t.confirm[t.a] and t.confirm[t.b] then
			local ok, why = doSwap(t)
			if ok then
				-- save both sides straight away so a trade is never half-saved
				Data.mark(t.a)
				Data.mark(t.b)
				task.spawn(Data.save, t.a)
				task.spawn(Data.save, t.b)
				push(t.a)
				push(t.b)
				closeTrade(t, "✅ Trade complete!")
			else
				closeTrade(t, "❌ Trade cancelled: " .. tostring(why))
			end
			return true
		end
	end
	sync(t)
	return true
end

function Meta.tradeCancel(plr: Player)
	local t = trades[plr]
	if t then closeTrade(t, plr.Name .. " cancelled the trade") end
	return true
end

function Meta.playerLeft(plr: Player)
	Meta.tradeCancel(plr)
	requests[plr] = nil
	for _, reqs in requests do
		reqs[plr] = nil
	end
end

------------------------------------------------------------------ wiring
function Meta.init(remotes: Folder, pushFn: (Player) -> (), inMatchFn: (Player) -> boolean)
	R = remotes
	push = pushFn
	inMatch = inMatchFn
	local function fn(name: string, f: (...any) -> ...any)
		(R:FindFirstChild(name) :: RemoteFunction).OnServerInvoke = f
	end
	fn("Summon", Meta.summon)
	fn("SetTeam", Meta.setTeam)
	fn("Craft", Meta.craft)
	fn("Evolve", Meta.evolve)
	fn("ClaimPass", Meta.claimPass)
	fn("ClaimLogin", Meta.claimLogin)
	fn("Redeem", Meta.redeem)
	fn("Leaderboard", function()
		return Meta.leaderboard()
	end)
	fn("TradeRequest", Meta.tradeRequest)
	fn("TradeAnswer", Meta.tradeAnswer)
	fn("TradeOffer", Meta.tradeOffer)
	fn("TradeReady", Meta.tradeReady)
	fn("TradeCancel", Meta.tradeCancel)
end

return Meta
