--!strict
-- Every sound the game plays, by name. Roblox only ships a handful of built-in sounds, so each slot
-- starts as one of those (re-pitched to fit). To use proper music and effects, find audio on the
-- Creator Store (Toolbox > Audio) and paste its ID into `id`, e.g. id = "rbxassetid://1234567890".
-- A slot with an `id` uses it instead of the built-in fallback.
local SoundConfig = {}

local JUMP = "rbxasset://sounds/action_jump.mp3"
local LAND = "rbxasset://sounds/action_jump_land.mp3"
local BOOM = "rbxasset://sounds/impact_explosion_03.mp3"
local WATER = "rbxasset://sounds/impact_water.mp3"
local SLIDER = "rbxasset://sounds/volume_slider.ogg"
local GETUP = "rbxasset://sounds/action_get_up.mp3"
local SWIM = "rbxasset://sounds/action_swim.mp3"
local FALL = "rbxasset://sounds/action_falling.ogg"
local STEP = "rbxasset://sounds/action_footsteps_plastic.mp3"

export type Slot = { id: string?, fallback: string, volume: number, pitch: number, vary: number?, music: boolean? }

SoundConfig.SLOTS = {
	-- interface
	click = { fallback = SLIDER, volume = 0.5, pitch = 1.4 },
	open = { fallback = SLIDER, volume = 0.4, pitch = 0.9 },
	coin = { fallback = SLIDER, volume = 0.35, pitch = 2.2, vary = 0.1 },
	error = { fallback = SLIDER, volume = 0.5, pitch = 0.5 },
	-- battle
	place = { fallback = LAND, volume = 0.7, pitch = 0.9 },
	upgrade = { fallback = JUMP, volume = 0.6, pitch = 1.5 },
	sell = { fallback = SLIDER, volume = 0.5, pitch = 1.8 },
	shot = { fallback = STEP, volume = 0.25, pitch = 2.4, vary = 0.2 },
	beam = { fallback = SWIM, volume = 0.3, pitch = 2.0, vary = 0.1 },
	zap = { fallback = SLIDER, volume = 0.3, pitch = 3.0, vary = 0.2 },
	slam = { fallback = LAND, volume = 0.6, pitch = 0.6, vary = 0.1 },
	boom = { fallback = BOOM, volume = 0.35, pitch = 1.2, vary = 0.15 },
	bigboom = { fallback = BOOM, volume = 0.7, pitch = 0.8 },
	freeze = { fallback = WATER, volume = 0.4, pitch = 1.8 },
	hit = { fallback = STEP, volume = 0.2, pitch = 1.6, vary = 0.25 },
	die = { fallback = GETUP, volume = 0.25, pitch = 1.8, vary = 0.2 },
	leak = { fallback = BOOM, volume = 0.6, pitch = 0.6 },
	ult = { fallback = FALL, volume = 0.6, pitch = 1.6 },
	wave = { fallback = JUMP, volume = 0.6, pitch = 0.7 },
	boss = { fallback = BOOM, volume = 0.8, pitch = 0.45 },
	victory = { fallback = JUMP, volume = 0.8, pitch = 1.2 },
	defeat = { fallback = FALL, volume = 0.7, pitch = 0.6 },
	-- summoning
	summon = { fallback = SWIM, volume = 0.6, pitch = 0.8 },
	reveal = { fallback = BOOM, volume = 0.5, pitch = 1.6 },
	rare = { fallback = JUMP, volume = 0.7, pitch = 1.8 },
	-- music (no built-in music exists: add IDs to hear it)
	music_lobby = { fallback = "", volume = 0.35, pitch = 1, music = true },
	music_battle = { fallback = "", volume = 0.3, pitch = 1, music = true },
	music_boss = { fallback = "", volume = 0.4, pitch = 1, music = true },
} :: { [string]: Slot }

return SoundConfig
