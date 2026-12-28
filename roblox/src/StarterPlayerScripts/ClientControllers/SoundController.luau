--!strict
-- Plays the named sounds from SoundConfig, with volume settings and a limit on how many of the
-- same sound can overlap (so a big wave doesn't turn into noise).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local SoundConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("SoundConfig"))

local Sound = {}
Sound.sfx = 0.8
Sound.music = 0.6

local group = Instance.new("SoundGroup")
group.Name = "SFX"
group.Parent = SoundService
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "Music"
musicGroup.Parent = SoundService

local playing: { [string]: number } = {}
local MAX_SAME = 4
local rng = Random.new()

function Sound.play(name: string, at: Vector3?)
	local slot = SoundConfig.SLOTS[name]
	if not slot or slot.music then
		return
	end
	local id = slot.id or slot.fallback
	if id == "" or Sound.sfx <= 0 then
		return
	end
	if (playing[name] or 0) >= MAX_SAME then
		return
	end
	playing[name] = (playing[name] or 0) + 1
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = slot.volume
	s.PlaybackSpeed = slot.pitch * (1 + (slot.vary and rng:NextNumber(-slot.vary, slot.vary) or 0))
	s.SoundGroup = group
	local holder: Instance = SoundService
	if at then
		local a = Instance.new("Attachment")
		a.WorldPosition = at
		a.Parent = workspace.Terrain
		holder = a
		s.RollOffMaxDistance = 400
		s.RollOffMinDistance = 40
	end
	s.Parent = holder
	s:Play()
	s.Ended:Connect(function()
		playing[name] -= 1
		if holder ~= SoundService then
			holder:Destroy()
		else
			s:Destroy()
		end
	end)
	task.delay(6, function()
		if s.Parent then
			playing[name] = math.max(0, (playing[name] or 1) - 1)
			if holder ~= SoundService then
				holder:Destroy()
			else
				s:Destroy()
			end
		end
	end)
end

local current: Sound? = nil
local currentName = ""
function Sound.musicTrack(name: string)
	if name == currentName then
		return
	end
	currentName = name
	if current then
		current:Destroy()
		current = nil
	end
	local slot = SoundConfig.SLOTS[name]
	local id = slot and (slot.id or slot.fallback) or ""
	if id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = true
	s.Volume = (slot :: any).volume
	s.SoundGroup = musicGroup
	s.Parent = SoundService
	s:Play()
	current = s
end

function Sound.setVolumes(sfx: number, music: number)
	Sound.sfx = sfx
	Sound.music = music
	group.Volume = sfx
	musicGroup.Volume = music
end

return Sound
