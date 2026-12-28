-- Player saves, using Roblox DataStores. They work in a published game, and in Studio once
-- "Enable Studio Access to API Services" is on. Without that, progress lasts for the session only
-- and the player's screen says that saving is off.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local RunService = game:GetService("RunService")

local Data = {}
local profiles: { [Player]: any } = {}
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("BrickHeroesTD_v1")
end)

-- how saving works:
--  * each player's save is one DataStore key; while a server has it open it writes a lock
--    into the save, so a second server can't load old data and overwrite newer progress
--  * a save happens ~15s after anything important (summon, trade, battle...), every 60s
--    if something changed, when you leave, and when the server shuts down
--  * if a save can't be loaded, that player's saving is switched off for the session, so a
--    broken load can never overwrite their real progress
--  * the player sees the save state in the corner of the screen (☁️ Saved / 💾 Saving...)
local JOB = game.JobId
local LOCK_TIMEOUT = 600 -- seconds before a lock from a crashed server counts as stale
local WRITE_GAP = 6.5 -- Roblox allows one write per key about every 6 seconds
local SAVE_DELAY = 15 -- seconds after a change before it is saved

type Session = {
	key: string,
	off: boolean,
	why: string?,
	ver: number, -- goes up on every change
	savedVer: number,
	saving: boolean,
	lastWrite: number,
	lastSave: number,
	timer: boolean,
	final: boolean,
}
local sess: { [Player]: Session } = {}

-- Main sets this to show the save state on the player's screen
Data.onState = function(_plr: Player, _st: { state: string, msg: string?, at: number? }) end

local function setState(plr: Player, state: string, msg: string?)
	local s = sess[plr]
	task.spawn(Data.onState, plr, { state = state, msg = msg, at = s and s.lastSave or nil })
end

function Data.state(plr: Player): { state: string, msg: string?, at: number? }
	local s = sess[plr]
	if not s then return { state = "loading" } end
	if s.off then return { state = "off", msg = s.why } end
	if s.saving then return { state = "saving", at = s.lastSave } end
	if s.ver ~= s.savedVer then return { state = "unsaved", at = s.lastSave } end
	return { state = "saved", at = s.lastSave }
end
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

local function offReason(err: any): string
	local e = tostring(err)
	if RunService:IsStudio() then
		return "Saving is off in Studio. Publish the game, then turn on Game Settings > Security > Enable Studio Access to API Services."
	end
	if e:find("403") or e:lower():find("api") then return "Saving is off: this game can't reach Roblox DataStores." end
	return "Roblox saving is down right now, so this session won't be saved. Rejoin later to keep your progress."
end

local function lockBusy(lock: any): boolean
	return type(lock) == "table" and lock.job ~= JOB and type(lock.t) == "number" and os.time() - lock.t < LOCK_TIMEOUT
end

-- open the save and lock it for this server. Returns the profile, or nil and why not.
local function openSave(key: string): (any, string?)
	if not store then return nil, offReason("no store") end
	local ds = store :: DataStore
	local tries, lockWaits = 0, 0
	while true do
		local result, busy = nil, false
		local ok, err = pcall(function()
			ds:UpdateAsync(key, function(old)
				if type(old) ~= "table" then old = nil end
				if old and lockBusy(old._lock) and lockWaits < 6 then
					busy = true
					return nil -- leave it alone, another server still has it open
				end
				local out = old or { new = true }
				out._lock = { job = JOB, t = os.time() }
				result = out
				return out
			end)
		end)
		if ok and busy then
			lockWaits += 1 -- the other server is probably still saving; wait for it, then take over
			task.wait(6)
		elseif ok then
			return result, nil
		else
			tries += 1
			warn("[BrickHeroes] load failed (" .. tries .. "):", err)
			if RunService:IsStudio() or tries >= 4 then return nil, offReason(err) end
			task.wait(tries * 2)
		end
	end
end

function Data.load(plr: Player)
	local key = "p_" .. plr.UserId
	local s: Session = { key = key, off = false, ver = 0, savedVer = 0, saving = false, lastWrite = 0, lastSave = 0, timer = false, final = false }
	sess[plr] = s
	setState(plr, "loading")
	local raw, why = openSave(key)
	if not plr.Parent then
		-- left while loading: give the lock straight back
		if raw then
			s.lastSave = os.time()
			profiles[plr] = clean(raw.new and fresh() or raw)
			Data.release(plr)
		end
		sess[plr] = nil
		return nil
	end
	if raw then
		local isNew = raw.new == true
		raw._lock = nil
		raw.new = nil
		profiles[plr] = clean(isNew and fresh() or raw)
		s.lastSave = os.time()
		setState(plr, "saved")
	else
		s.off = true
		s.why = why
		profiles[plr] = clean(fresh())
		setState(plr, "off", why)
	end
	return profiles[plr]
end

function Data.get(plr: Player)
	return profiles[plr]
end

-- write the profile now (waits its turn). final = also unlock the save (player leaving).
function Data.save(plr: Player, final: boolean?): boolean
	local s, p = sess[plr], profiles[plr]
	if not (s and p and store) or s.off then return false end
	if final then s.final = true end
	if s.saving then
		while s.saving do task.wait(0.1) end
		if s.ver == s.savedVer and not (final and s.final) then return true end
	end
	s.saving = true
	setState(plr, "saving")
	local gap = WRITE_GAP - (os.clock() - s.lastWrite)
	if gap > 0 then task.wait(gap) end
	local ver = s.ver
	local unlock = s.final
	local out = table.clone(p)
	out.savedAt = os.time()
	out._lock = (not unlock) and { job = JOB, t = os.time() } or nil
	local stolen, ok, err = false, false, nil
	for attempt = 1, 3 do
		ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(s.key, function(old)
				if type(old) == "table" and lockBusy(old._lock) then
					stolen = true
					return nil
				end
				return out
			end)
		end)
		if ok then break end
		warn(("[BrickHeroes] save failed for %s (%d): %s"):format(plr.Name, attempt, tostring(err)))
		task.wait(attempt * 2)
	end
	s.lastWrite = os.clock()
	s.saving = false
	if stolen then
		s.off = true
		s.why = "Your heroes are open on another server, so this one stopped saving. Rejoin to keep playing safely."
		setState(plr, "off", s.why)
		return false
	end
	if ok then
		s.savedVer = math.max(s.savedVer, ver)
		s.lastSave = os.time()
	end
	local st = Data.state(plr)
	setState(plr, ok and st.state or "error", not ok and "Couldn't save, trying again soon." or nil)
	return ok
end

-- something changed: save it shortly (several changes close together become one save)
function Data.mark(plr: Player)
	local s = sess[plr]
	if not s then return end
	s.ver += 1
	if not s.saving and not s.off then setState(plr, "unsaved") end
	if s.timer or s.off then return end
	s.timer = true
	task.delay(SAVE_DELAY, function()
		s.timer = false
		if sess[plr] == s and s.ver ~= s.savedVer then Data.save(plr) end
	end)
end

-- the Save button on the player's screen
function Data.saveNow(plr: Player): (boolean, string)
	local s = sess[plr]
	if not s then return false, "Still loading your save..." end
	if s.off then return false, s.why or "Saving is off." end
	if s.saving then return true, "💾 Saving..." end
	if s.ver == s.savedVer and os.time() - s.lastSave < 30 then return true, "☁️ Already saved!" end
	s.ver += 1
	task.spawn(Data.save, plr)
	return true, "💾 Saving..."
end

function Data.release(plr: Player)
	if profiles[plr] then Data.save(plr, true) end
	profiles[plr] = nil
	sess[plr] = nil
end

-- autosave: anything changed, and refresh the lock now and then
function Data.saveDirty()
	for plr, s in sess do
		if not s.off and not s.saving and profiles[plr] and (s.ver ~= s.savedVer or os.time() - s.lastSave > 240) then task.spawn(Data.save, plr) end
	end
end

-- the server is closing: save everyone at once and wait (Roblox gives us about 30 seconds)
function Data.saveAll()
	local left = 0
	for plr in profiles do
		left += 1
		task.spawn(function()
			Data.save(plr, true)
			left -= 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 25 do task.wait(0.2) end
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
