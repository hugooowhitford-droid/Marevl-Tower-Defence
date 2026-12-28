--!strict
-- Currencies and rewards. Only the server changes a player's gems, dust, shards and tickets;
-- every change goes through here and is marked for saving.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Config)
local Data = require(script.Parent.DataManager)

local Economy = {}

local CURRENCIES = { gems = true, dust = true, shards = true, tickets = true, tokens = true }

function Economy.give(p: any, r: { [string]: any })
	for k, v in r do
		if CURRENCIES[k] and type(v) == "number" then
			p[k] = (p[k] or 0) + math.floor(v)
		end
	end
end

function Economy.spend(p: any, kind: string, n: number): boolean
	if not CURRENCIES[kind] or n < 0 or (p[kind] or 0) < n then
		return false
	end
	p[kind] -= n
	return true
end

function Economy.text(r: { [string]: any }): string
	local out = {}
	local names = { gems = "Gems", dust = "Hero Dust", shards = "Evo Shards", tickets = "Mythic Tickets", tokens = "Web Tokens" }
	for _, k in { "gems", "dust", "shards", "tickets", "tokens" } do
		if r[k] and r[k] > 0 then
			table.insert(out, ("+%s %s"):format(Config.fmt(r[k]), names[k]))
		end
	end
	return table.concat(out, "  ")
end

local function today(): string
	return os.date("!%Y-%m-%d") :: string
end
local function yesterday(): string
	return os.date("!%Y-%m-%d", os.time() - 86400) :: string
end

----------------------------------------------------------------------------------------------------
-- daily login
----------------------------------------------------------------------------------------------------
-- which day of the 7-day loop is next, and whether it can be claimed now
function Economy.loginState(p: any): (number, boolean)
	local l = p.login
	local streak = (l.last == yesterday() or l.last == today()) and l.day or 0
	if l.last == today() then
		return streak, false
	end
	return streak % #Config.LOGIN + 1, true
end

function Economy.claimLogin(plr: Player): (boolean, string)
	local p = Data.get(plr)
	if not p then
		return false, "Still loading."
	end
	local day, can = Economy.loginState(p)
	if not can then
		return false, "Come back tomorrow for the next reward!"
	end
	local r = Config.LOGIN[day]
	Economy.give(p, r)
	p.login = { day = day, last = today() }
	Data.mark(plr)
	return true, ("Day %d: %s"):format(day, Economy.text(r))
end

----------------------------------------------------------------------------------------------------
-- daily quests (3 a day, the same for everyone that day)
----------------------------------------------------------------------------------------------------
function Economy.quests(p: any): { any }
	local d = today()
	if p.quests.day ~= d then
		local seed = 0
		for i = 1, #d do
			seed = (seed * 33 + string.byte(d, i)) % 2147483647
		end
		local rng = Random.new(seed)
		local picks = {}
		while #picks < 3 do
			local i = rng:NextInteger(1, #Config.QUESTS)
			if not table.find(picks, i) then
				table.insert(picks, i)
			end
		end
		local list = {}
		for _, i in picks do
			table.insert(list, { i = i, p = 0, done = false })
		end
		p.quests = { day = d, list = list }
	end
	return p.quests.list
end

function Economy.questProgress(p: any, key: string, n: number)
	for _, q in Economy.quests(p) do
		local def = Config.QUESTS[q.i]
		if def.k == key and not q.done then
			q.p = math.min(def.n, q.p + n)
		end
	end
end

function Economy.claimQuest(plr: Player, idx: any): (boolean, string)
	local p = Data.get(plr)
	if not p or type(idx) ~= "number" then
		return false, "Bad request."
	end
	local q = Economy.quests(p)[idx]
	if not q then
		return false, "Bad request."
	end
	local def = Config.QUESTS[q.i]
	if q.done then
		return false, "Already claimed."
	end
	if q.p < def.n then
		return false, "Not finished yet."
	end
	q.done = true
	Economy.give(p, def.r)
	Data.mark(plr)
	return true, "Quest complete! " .. Economy.text(def.r)
end

----------------------------------------------------------------------------------------------------
-- achievements (tiers from the web game; each tier pays gems)
----------------------------------------------------------------------------------------------------
function Economy.claimAchievement(plr: Player, idx: any): (boolean, string)
	local p = Data.get(plr)
	if not p or type(idx) ~= "number" then
		return false, "Bad request."
	end
	local a = Config.ACHIEVEMENTS[idx]
	if not a then
		return false, "Bad request."
	end
	local got = p.ach[a.k] or 0
	local need = a.tiers[got + 1]
	if not need then
		return false, "All tiers done!"
	end
	if (p.stats[a.k] or 0) < need then
		return false, "Not there yet."
	end
	p.ach[a.k] = got + 1
	local r = { gems = 100 * (got + 1) + 50 }
	if got + 1 >= 4 then
		r.shards = 1
	end
	Economy.give(p, r)
	Data.mark(plr)
	return true, ("%s %s tier %d! %s"):format(a.i, a.n, got + 1, Economy.text(r))
end

----------------------------------------------------------------------------------------------------
-- codes
----------------------------------------------------------------------------------------------------
local tries: { [Player]: { number } } = {}
function Economy.redeem(plr: Player, code: any): (boolean, string)
	local p = Data.get(plr)
	if not p or type(code) ~= "string" or #code > 40 then
		return false, "Bad code."
	end
	-- slow down guessing: 5 tries a minute
	local now = os.clock()
	local list = tries[plr] or {}
	local keep = {}
	for _, t in list do
		if now - t < 60 then
			table.insert(keep, t)
		end
	end
	if #keep >= 5 then
		return false, "Too many tries. Wait a minute."
	end
	table.insert(keep, now)
	tries[plr] = keep
	local key = code:upper():gsub("%s", "")
	local c = Config.CODES[key]
	if not c then
		return false, "That code doesn't exist."
	end
	if p.codes[key] then
		return false, "You already used this code."
	end
	p.codes[key] = true
	Economy.give(p, c)
	Data.mark(plr)
	return true, c.msg
end

function Economy.forget(plr: Player)
	tries[plr] = nil
end

----------------------------------------------------------------------------------------------------
-- after a battle
----------------------------------------------------------------------------------------------------
-- everything a player earns from a match; returns the summary shown on the results screen
function Economy.matchRewards(plr: Player, m: any, win: boolean): { [string]: any }
	local p = Data.get(plr)
	if not p then
		return {}
	end
	local s = m.stats[plr] or {}
	local waves = math.max(0, win and m.wave or m.wave - 1)
	local r = { gems = 15 * waves, tokens = 4 * waves }
	local ch = m.chapter
	local first = false
	local cl = p.cleared[ch.id] or {}
	if win then
		first = not cl[m.mode]
		r.gems += Config.winGems(ch, m.mode, first)
		r.dust = 10 + ch.index * 4
		if first then
			r.shards = m.mode == "nightmare" and 3 or 1
		end
		cl[m.mode] = true
		p.cleared[ch.id] = cl
		p.stats.wins += 1
		if m.mode == "story" and first then
			p.stats.story += 1
		end
	end
	if m.mode == "endless" then
		p.best[ch.id] = math.max(p.best[ch.id] or 0, waves)
	end
	Economy.give(p, r)
	p.stats.games += 1
	p.stats.kills += s.kills or 0
	p.stats.waves += waves
	p.stats.bosses += s.bosses or 0
	p.stats.ults += s.ults or 0
	p.stats.upgrades += s.upgrades or 0
	Economy.questProgress(p, "kills", s.kills or 0)
	Economy.questProgress(p, "waves", waves)
	Economy.questProgress(p, "ults", s.ults or 0)
	Economy.questProgress(p, "upgrades", s.upgrades or 0)
	Economy.questProgress(p, "bosses", s.bosses or 0)
	if win then
		Economy.questProgress(p, "wins", 1)
		if #m.players > 1 then
			Economy.questProgress(p, "party", 1)
		end
	end
	-- evolution challenges that count battles
	for _, id in p.team do
		local u = p.us[id] or {}
		p.us[id] = u
		if win then
			u.sc = (u.sc or 0) + 1
			if m.mode == "nightmare" then
				u.cw = (u.cw or 0) + 1
			end
		end
		if m.mode == "endless" then
			u.tf = math.max(u.tf or 0, math.floor(waves / 3))
		end
	end
	Data.mark(plr)
	return { win = win, waves = waves, wave = m.wave, chapter = ch.name, mode = m.mode, first = first, r = r, text = Economy.text(r), kills = s.kills or 0, dealt = math.floor(s.dealt or 0) }
end

return Economy
