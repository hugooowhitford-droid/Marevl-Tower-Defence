--!strict
-- Parties: a host picks a chapter and mode, friends join (up to 4), the host starts the battle.
-- A solo battle is just a party of one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Config)
local Data = require(script.Parent.DataManager)

local Lobby = {}

local LobbyRE = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Lobby") :: RemoteEvent

export type Party = {
	id: number,
	host: Player,
	members: { Player },
	chapter: string,
	mode: string,
	open: boolean,
	starting: boolean,
}

local parties: { [number]: Party } = {}
local partyOf: { [Player]: Party } = {}
local nextId = 0

-- set by GameManager
Lobby.startMatch = function(_p: Party): (boolean, string?)
	return false, "not ready"
end
Lobby.busy = function(_plr: Player): boolean
	return false
end

function Lobby.unlocked(p: any, chId: string, mode: string): (boolean, string?)
	local ch = Config.ChapterById[chId]
	if not ch then
		return false, "Unknown chapter."
	end
	if not Config.MODES[mode] then
		return false, "Unknown mode."
	end
	if ch.index > 1 then
		local prev = Config.Chapters[ch.index - 1]
		if not (p.cleared[prev.id] and p.cleared[prev.id].story) then
			return false, ("Beat %s first."):format(prev.name)
		end
	end
	if mode ~= "story" and not (p.cleared[chId] and p.cleared[chId].story) then
		return false, ("Beat %s on Story first."):format(ch.name)
	end
	return true
end

local function view(pt: Party)
	local names = {}
	for _, m in pt.members do
		table.insert(names, { id = m.UserId, name = m.DisplayName })
	end
	return { id = pt.id, host = pt.host.UserId, hostName = pt.host.DisplayName, members = names, chapter = pt.chapter, mode = pt.mode, open = pt.open }
end

function Lobby.list(): { any }
	local out = {}
	for _, pt in parties do
		if not pt.starting then
			table.insert(out, view(pt))
		end
	end
	return out
end

function Lobby.broadcast()
	local l = Lobby.list()
	for _, plr in Players:GetPlayers() do
		local mine = partyOf[plr]
		LobbyRE:FireClient(plr, l, mine and mine.id or nil)
	end
end

function Lobby.partyOf(plr: Player): Party?
	return partyOf[plr]
end

function Lobby.create(plr: Player, chId: any, mode: any, open: any): (boolean, string?)
	local p = Data.get(plr)
	if not p or type(chId) ~= "string" or type(mode) ~= "string" then
		return false, "Bad request."
	end
	if Lobby.busy(plr) then
		return false, "You're already in a battle."
	end
	local ok, why = Lobby.unlocked(p, chId, mode)
	if not ok then
		return false, why
	end
	Lobby.leave(plr)
	nextId += 1
	local pt: Party = { id = nextId, host = plr, members = { plr }, chapter = chId, mode = mode, open = open ~= false, starting = false }
	parties[pt.id] = pt
	partyOf[plr] = pt
	Lobby.broadcast()
	return true
end

function Lobby.options(plr: Player, chId: any, mode: any, open: any): (boolean, string?)
	local pt = partyOf[plr]
	local p = Data.get(plr)
	if not pt or pt.host ~= plr or not p or type(chId) ~= "string" or type(mode) ~= "string" then
		return false, "Only the host can change this."
	end
	local ok, why = Lobby.unlocked(p, chId, mode)
	if not ok then
		return false, why
	end
	pt.chapter, pt.mode, pt.open = chId, mode, open ~= false
	Lobby.broadcast()
	return true
end

function Lobby.join(plr: Player, id: any): (boolean, string?)
	local pt = type(id) == "number" and parties[id] or nil
	if not pt or pt.starting then
		return false, "That party is gone."
	end
	if not pt.open then
		return false, "That party is private."
	end
	if #pt.members >= Config.MAX_PARTY then
		return false, "That party is full."
	end
	if Lobby.busy(plr) then
		return false, "You're already in a battle."
	end
	Lobby.leave(plr)
	table.insert(pt.members, plr)
	partyOf[plr] = pt
	Lobby.broadcast()
	return true
end

function Lobby.leave(plr: Player)
	local pt = partyOf[plr]
	if not pt then
		return
	end
	partyOf[plr] = nil
	local i = table.find(pt.members, plr)
	if i then
		table.remove(pt.members, i)
	end
	if #pt.members == 0 then
		parties[pt.id] = nil
	elseif pt.host == plr then
		pt.host = pt.members[1]
	end
	Lobby.broadcast()
end

function Lobby.start(plr: Player): (boolean, string?)
	local pt = partyOf[plr]
	if not pt or pt.host ~= plr then
		return false, "Only the host can start."
	end
	if pt.starting then
		return false, "Starting..."
	end
	pt.starting = true
	local ok, why = Lobby.startMatch(pt)
	if not ok then
		pt.starting = false
		return false, why
	end
	parties[pt.id] = nil
	for _, m in pt.members do
		partyOf[m] = nil
	end
	Lobby.broadcast()
	return true
end

return Lobby
