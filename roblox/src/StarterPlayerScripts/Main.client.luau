--!strict
-- Brick Heroes TD: client entry point. Starts every controller, shows the title screen, links the
-- plaza's prompts to the menus and applies the player's settings.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")

local Controllers = script.Parent:WaitForChild("ClientControllers")
local UI = require(Controllers:WaitForChild("UIKit"))
local Sound = require(Controllers:WaitForChild("SoundController"))
local Match = require(Controllers:WaitForChild("MatchController"))
local HUD = require(Controllers:WaitForChild("MatchHUD"))
local Menus = require(Controllers:WaitForChild("Menus"))
local _Heroes = require(Controllers:WaitForChild("HeroesUI"))
local _Summon = require(Controllers:WaitForChild("SummonUI"))

local new, C = UI.new, UI.C
local me = Players.LocalPlayer

-- In Studio, show script errors (ours and the server's) as red messages, once each, so problems are
-- visible without opening the Output window
if RunService:IsStudio() then
	local shown: { [string]: boolean } = {}
	local box: Frame? = nil
	local count = 0
	local function showError(where: string, message: string)
		local key = where .. message
		if shown[key] or count >= 6 then
			return
		end
		shown[key] = true
		count += 1
		if not box then
			local g = new("ScreenGui", { Name = "StudioErrors", ResetOnSpawn = false, DisplayOrder = 60, IgnoreGuiInset = true }, UI.pg)
			local f = new("Frame", {
				BackgroundColor3 = C(40, 0, 0),
				BackgroundTransparency = 0.15,
				Size = UDim2.new(0.5, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 10, 1, -10),
			}, g)
			UI.round(f, 8)
			UI.pad(f, 8)
			UI.list(f, 4)
			UI.text(f, { Text = "Script errors (only shown in Studio). Send me a screenshot of this box:", TextColor3 = C(255, 200, 200), Size = UDim2.new(1, 0, 0, 18), MaxText = 16, LayoutOrder = 0 })
			box = f
		end
		new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.Code,
			TextSize = 14,
			TextColor3 = C(255, 110, 110),
			Text = where .. ": " .. string.sub(message, 1, 300),
			LayoutOrder = count,
		}, box)
	end
	game:GetService("ScriptContext").Error:Connect(function(message: string, trace: string)
		local line = string.match(trace or "", "[%w_]+:%d+") or ""
		showError("Client", line .. " " .. tostring(message))
	end)
	local RS = game:GetService("ReplicatedStorage")
	local function serverError()
		local e = RS:GetAttribute("ServerError")
		if type(e) == "string" then
			showError("Server", e)
		end
	end
	RS:GetAttributeChangedSignal("ServerError"):Connect(serverError)
	serverError()
end

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

UI.click = function()
	Sound.play("click")
end

HUD.init(Match)
Menus.init()

-- settings take effect at once (the server stores them)
local function applySettings(s: any)
	if type(s) ~= "table" then
		return
	end
	UI.quality = s.quality or 3
	Sound.setVolumes(s.sfx or 0.8, s.music or 0.6)
end
Menus.applySettings = applySettings
UI.onProfile(function(p: any)
	applySettings(p.settings)
end)

-- hide the lobby menus during a battle
Match.onState = function(active: boolean)
	Menus.setLobbyVisible(not active)
end

-- the plaza's prompts open menus
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, plr: Player)
	if plr ~= me or Match.active then
		return
	end
	local opens = prompt:GetAttribute("Opens")
	if type(opens) == "string" then
		Sound.play("open")
		UI.open(opens)
	end
end)

----------------------------------------------------------------------------------------------------
-- title screen
----------------------------------------------------------------------------------------------------
local function titleScreen()
	local g = new("ScreenGui", { Name = "Title", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, UI.pg)
	local bg = new("Frame", { BackgroundColor3 = C(14, 16, 40), Size = UDim2.fromScale(1, 1) }, g)
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(70, 40, 150)), ColorSequenceKeypoint.new(0.6, C(20, 24, 60)), ColorSequenceKeypoint.new(1, C(10, 10, 24)) }), Rotation = 90 }, bg)
	-- a line-up of heroes
	local lineup = { "magma_man", "captain_freedom", "thunder_lord", "mrs_tide", "iron_guardian" }
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.55, 0), Position = UDim2.fromScale(0, 0.3) }, bg)
	for i, id in lineup do
		local slot = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.22, 1), Position = UDim2.fromScale(0.03 + (i - 1) * 0.19, (i == 3) and -0.04 or 0.04) }, row)
		local vf = UI.heroView(slot, id, { animate = true, quality = 2, fov = 30, turn = (i - 3) * -0.25 })
		task.delay(0.4 + i * 0.25, function()
			UI.animateView(vf, "place")
		end)
	end
	local title = UI.text(bg, { Text = "BRICK HEROES", TextColor3 = UI.GOLD, Size = UDim2.new(0.8, 0, 0, 96), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.06, 0), MaxText = 96 })
	local st = title:FindFirstChildOfClass("UIStroke")
	if st then
		st.Thickness = 5
		st.Color = C(120, 40, 20)
		st.Transparency = 0
	end
	UI.text(bg, { Text = "TOWER DEFENCE", Size = UDim2.new(0.6, 0, 0, 44), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.06, 98), MaxText = 44 })
	UI.pop(title, 0.4)
	local play = UI.button(bg, "PLAY", UI.GREEN, { Size = UDim2.fromOffset(260, 70), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40) })
	local tip = UI.text(bg, { Text = "Loading your heroes…", TextColor3 = C(200, 205, 240), Size = UDim2.new(0.6, 0, 0, 24), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -118), MaxText = 20 })
	UI.setEnabled(play, false)
	task.spawn(function()
		local waited = 0
		while not UI.profile do
			task.wait(0.25)
			waited += 0.25
			if waited == 15 then
				tip.Text = "Still loading your heroes…"
			elseif waited == 30 then
				tip.Text = RunService:IsStudio() and "The server isn't answering. Check View > Output for a red error."
					or "The server isn't answering. Try rejoining."
			end
		end
		tip.Text = "The Gloom is coming. Assemble your team!"
		UI.setEnabled(play, true)
		UI.pop(play, 0.6)
	end)
	play.MouseButton1Click:Connect(function()
		if not UI.profile then
			return
		end
		UI.tween(bg, 0.4, { BackgroundTransparency = 1 })
		for _, d in bg:GetDescendants() do
			if d:IsA("GuiObject") then
				UI.tween(d, 0.35, { BackgroundTransparency = 1 })
				if d:IsA("TextLabel") or d:IsA("TextButton") then
					UI.tween(d, 0.35, { TextTransparency = 1 })
				end
			elseif d:IsA("UIStroke") then
				UI.tween(d, 0.35, { Transparency = 1 })
			end
		end
		task.wait(0.4)
		g:Destroy()
		-- first visit: point new players at the daily reward
		if UI.view and UI.view.loginReady then
			UI.open("Daily")
		end
	end)
end

-- ask for the profile too (the server also pushes it once the save has loaded); keep asking
-- every few seconds until it arrives, one request at a time
task.spawn(function()
	while not UI.profile do
		local ok, v = UI.call("profile")
		if ok and type(v) == "table" and not UI.profile then
			UI.applyView(v)
		end
		if UI.profile then
			break
		end
		task.wait(3)
	end
end)

titleScreen()
Sound.musicTrack("music_lobby")
