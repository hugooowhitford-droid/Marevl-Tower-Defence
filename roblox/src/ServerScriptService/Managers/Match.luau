--!strict
-- One battle: a party of 1-4 players on a chapter map. Several matches can run at once on one
-- server; each gets its own slot far away from the lobby. The server simulates everything and
-- sends clients compact snapshots (enemies) plus a batch of events (attacks, kills, effects).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Config)
local MapPath = require(ReplicatedStorage.Modules.MapPath)
local Wave = require(script.Parent.WaveManager)
local Combat = require(script.Parent.CombatManager)
local Units = require(script.Parent.UnitManager)

local Match = {}
Match.__index = Match

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MatchRE = Remotes:WaitForChild("Match") :: RemoteEvent
local TickRE = Remotes:WaitForChild("Tick") :: any

local SLOT_GAP = 600
local SEND_EVERY = 0.1
local nextId = 0

export type Opts = {
	players: { Player },
	profiles: { [Player]: any },
	chapter: any,
	mode: string,
	slot: number,
	onFinish: (m: any, win: boolean) -> (),
}

function Match.origin(slot: number): Vector3
	return Vector3.new(SLOT_GAP * slot, 0, 0)
end

function Match.new(o: Opts)
	nextId += 1
	local self = setmetatable({}, Match) :: any
	self.id = nextId
	self.players = table.clone(o.players)
	self.profiles = o.profiles
	self.chapter = o.chapter
	self.mode = o.mode
	self.slot = o.slot
	self.origin = Match.origin(o.slot)
	self.path = MapPath.new(o.chapter, self.origin)
	self.rng = Random.new()
	self.Wave, self.Combat, self.Units = Wave, Combat, Units
	self.onFinish = o.onFinish
	self.modeHp = Config.MODES[o.mode].hp
	self.diff = o.chapter.diff * self.modeHp
	self.partyHp = 1 + 0.6 * (#o.players - 1)
	self.mods = {}
	self.total = o.mode == "endless" and math.huge or o.chapter.waves
	self.wave = 0
	self.queue = {}
	self.spawnT = 0
	self.timer = 12 -- time to place heroes before wave 1
	self.foes = {}
	self.foeById = {}
	self.nextId = 0
	self.units = {}
	self.unitByUid = {}
	self.nextUid = 0
	self.pend = {}
	self.zones = {}
	self.hp = Config.BASE_HP
	self.maxHp = Config.BASE_HP
	self.cash = {}
	self.stats = {}
	for _, plr in o.players do
		self.cash[plr] = Config.START_CASH
		self.stats[plr] = { kills = 0, waves = 0, ults = 0, upgrades = 0, bosses = 0, dealt = 0 }
	end
	self.state = "play"
	self.t = 0
	self.speed = 1
	self.speedVotes = {}
	self.skipVotes = {}
	self.events = {}
	self.private = {}
	self.dn = {}
	self.sendT = 0
	self.lastHud = {}
	-- server-side folders: hero anchors and the floor players stand on (clients build the scenery)
	local folder = Instance.new("Folder")
	folder.Name = "Match" .. self.id
	folder.Parent = workspace:WaitForChild("PlacedUnits")
	self.unitFolder = folder
	local stand = Instance.new("Part")
	stand.Name = "Match" .. self.id .. "Floor"
	stand.Anchored = true
	stand.Transparency = 1
	stand.Size = Vector3.new(Config.COLS * Config.CELL + 80, 2, Config.ROWS * Config.CELL + 80)
	stand.CFrame = CFrame.new(self.origin - Vector3.new(0, 1.05, 0))
	stand.Parent = workspace:WaitForChild("Maps")
	self.floor = stand
	return self
end

-- where players stand: behind the city gate at the end of the road
function Match:standPoint(i: number): CFrame
	local last = self.path.points[#self.path.points]
	local prev = self.path.points[#self.path.points - 1]
	local dir = (last - prev).Unit
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local p = last - dir * 10 + side * ((i - 1) - (#self.players - 1) / 2) * 4 + Vector3.new(0, 3, 0)
	return CFrame.lookAt(p, p - dir)
end

----------------------------------------------------------------------------------------------------
-- events and stats
----------------------------------------------------------------------------------------------------
function Match:emit(ev: { [string]: any }, plr: Player?)
	if plr then
		local l = self.private[plr]
		if not l then
			l = {}
			self.private[plr] = l
		end
		table.insert(l, ev)
	else
		table.insert(self.events, ev)
	end
end

-- damage numbers are added up per enemy and sent with the next batch
function Match:hit(f: any, dmg: number, crit: boolean)
	local e = self.dn[f.id]
	if e then
		e[1] += dmg
		e[2] = e[2] or crit
	else
		self.dn[f.id] = { dmg, crit }
	end
end

function Match:track(key: string, n: number, plr: Player?)
	if plr then
		local s = self.stats[plr]
		if s then
			s[key] = (s[key] or 0) + n
		end
		return
	end
	for _, s in self.stats do
		s[key] = (s[key] or 0) + n
	end
end

function Match:trackHero(t: any, key: string, n: number)
	local p = self.profiles[t.owner]
	if not p then
		return
	end
	local id = t.u.h.id
	local u = p.us[id]
	if not u then
		u = {}
		p.us[id] = u
	end
	u[key] = (u[key] or 0) + n
	if key == "d" then
		self.stats[t.owner].dealt += n
	end
end

----------------------------------------------------------------------------------------------------
-- networking
----------------------------------------------------------------------------------------------------
-- enemies: id u32, distance u16 (0.1 stud), hp u8, flags u8
local FLAG_STUN, FLAG_SLOW, FLAG_SHIELD, FLAG_HIDDEN, FLAG_BURN, FLAG_POISON = 1, 2, 4, 8, 16, 32

-- Unreliable remote events drop anything over 900 bytes, so big waves go out in chunks of 96 enemies
-- (768 bytes each). The client updates whichever enemies a chunk contains.
local CHUNK = 96
function Match:snapshot(): { buffer }
	local chunks = {}
	local n = #self.foes
	local b = buffer.create(math.min(n, CHUNK) * 8)
	for i, f in self.foes do
		local k = (i - 1) % CHUNK
		if k == 0 and i > 1 then
			table.insert(chunks, b)
			b = buffer.create(math.min(n - i + 1, CHUNK) * 8)
		end
		local o = k * 8
		buffer.writeu32(b, o, f.id)
		buffer.writeu16(b, o + 4, math.clamp(math.floor(f.d * 10), 0, 65535))
		buffer.writeu8(b, o + 6, math.clamp(math.ceil(f.hp / f.maxHp * 255), 0, 255))
		local fl = 0
		if f.stunT > 0 then
			fl += FLAG_STUN
		end
		if f.slowF < 1 then
			fl += FLAG_SLOW
		end
		if f.shieldT > 0 then
			fl += FLAG_SHIELD
		end
		if f.hidden then
			fl += FLAG_HIDDEN
		end
		if f.burnT > 0 then
			fl += FLAG_BURN
		end
		if f.poisonT > 0 then
			fl += FLAG_POISON
		end
		buffer.writeu8(b, o + 7, fl)
	end
	table.insert(chunks, b)
	return chunks
end

function Match:hud(plr: Player): { [string]: any }
	local votes = 0
	for _ in self.skipVotes do
		votes += 1
	end
	return {
		cash = math.floor(self.cash[plr] or 0),
		hp = math.max(0, math.floor(self.hp)),
		maxHp = self.maxHp,
		wave = self.wave,
		total = self.total == math.huge and 0 or self.total,
		timer = (#self.queue == 0 and self.wave < self.total) and math.ceil(self.timer) or 0,
		speed = self.speed,
		skip = votes,
		need = #self.players,
	}
end

function Match:send()
	local dn = {}
	for id, e in self.dn do
		table.insert(dn, { id, math.floor(e[1] + 0.5), e[2] or nil })
	end
	self.dn = {}
	local shared = self.events
	self.events = {}
	local snap = self:snapshot()
	local t = self.t
	for _, plr in self.players do
		if plr.Parent ~= Players then
			continue
		end
		local priv = self.private[plr]
		self.private[plr] = nil
		local hud = self:hud(plr)
		for _, chunk in snap do
			TickRE:FireClient(plr, self.id, t, chunk)
		end
		MatchRE:FireClient(plr, "batch", { ev = shared, pv = priv, dn = dn, hud = hud })
	end
end

----------------------------------------------------------------------------------------------------
-- the loop
----------------------------------------------------------------------------------------------------
function Match:step(realDt: number)
	if self.state ~= "play" then
		return
	end
	local dt = math.min(realDt, 0.1) * self.speed
	self.t += dt
	Units.auras(self)
	if Wave.step(self, dt) then
		Combat.step(self, dt)
	end
	self.sendT += realDt
	if self.sendT >= SEND_EVERY then
		self.sendT = 0
		self:send()
	end
end

----------------------------------------------------------------------------------------------------
-- player requests during the battle
----------------------------------------------------------------------------------------------------
function Match:request(plr: Player, action: string, a: any, b: any, c: any): (boolean, string?)
	if self.state ~= "play" then
		return false, "The battle is over."
	end
	if action == "place" then
		return Units.place(self, plr, a, b, c)
	elseif action == "upgrade" then
		return Units.upgrade(self, plr, a, b)
	elseif action == "sell" then
		return Units.sell(self, plr, a)
	elseif action == "target" then
		return Units.target(self, plr, a, b)
	elseif action == "ult" then
		local t = Units.find(self, plr, a)
		if not t then
			return false, "Bad request."
		end
		return Combat.ult(self, t)
	elseif action == "skip" then
		if #self.queue > 0 or self.wave >= self.total then
			return false, "Wait for the wave to finish spawning."
		end
		self.skipVotes[plr] = true
		local n = 0
		for _ in self.skipVotes do
			n += 1
		end
		if n >= #self.players then
			self.timer = 0
		end
		return true
	elseif action == "speed" then
		self.speedVotes[plr] = not self.speedVotes[plr]
		local n = 0
		for _, v in self.speedVotes do
			if v then
				n += 1
			end
		end
		self.speed = (n >= #self.players) and 2 or 1
		return true
	end
	return false, "Unknown action."
end

----------------------------------------------------------------------------------------------------
-- the end
----------------------------------------------------------------------------------------------------
function Match:finish(win: boolean)
	if self.state ~= "play" then
		return
	end
	self.state = "over"
	self:send()
	self.onFinish(self, win)
end

function Match:removePlayer(plr: Player)
	local i = table.find(self.players, plr)
	if i then
		table.remove(self.players, i)
	end
	Units.removeOwner(self, plr)
	self.cash[plr] = nil
	self.skipVotes[plr] = nil
	self.speedVotes[plr] = nil
end

function Match:destroy()
	self.state = "over"
	self.unitFolder:Destroy()
	self.floor:Destroy()
end

return Match
