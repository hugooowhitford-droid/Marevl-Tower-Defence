-- Dresses heroes and enemies in real Roblox catalog items (see Shared/HeroLooks).
-- Slots with catalog IDs are used straight away. Slots with search words are looked up
-- in the catalog once, then remembered in a DataStore so every server shows the same item.
local Players = game:GetService("Players")
local AvatarEditorService = game:GetService("AvatarEditorService")
local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.HeroLooks)
local Rig = require(ReplicatedStorage.Shared.Rig)

local Catalog = {}

type SlotInfo = { prop: string?, single: boolean?, asset: Enum.AvatarAssetType?, bundle: Enum.BundleType? }
local SLOTS: { [string]: SlotInfo } = {
	shirt = { prop = "Shirt", single = true, asset = Enum.AvatarAssetType.Shirt },
	pants = { prop = "Pants", single = true, asset = Enum.AvatarAssetType.Pants },
	tshirt = { prop = "GraphicTShirt", single = true, asset = Enum.AvatarAssetType.TShirt },
	face = { prop = "Face", single = true, asset = Enum.AvatarAssetType.Face },
	head = { prop = "Head", single = true, asset = Enum.AvatarAssetType.DynamicHead },
	hair = { prop = "HairAccessory", asset = Enum.AvatarAssetType.HairAccessory },
	hat = { prop = "HatAccessory", asset = Enum.AvatarAssetType.Hat },
	mask = { prop = "FaceAccessory", asset = Enum.AvatarAssetType.FaceAccessory },
	neck = { prop = "NeckAccessory", asset = Enum.AvatarAssetType.NeckAccessory },
	shoulder = { prop = "ShouldersAccessory", asset = Enum.AvatarAssetType.ShoulderAccessory },
	front = { prop = "FrontAccessory", asset = Enum.AvatarAssetType.FrontAccessory },
	back = { prop = "BackAccessory", asset = Enum.AvatarAssetType.BackAccessory },
	waist = { prop = "WaistAccessory", asset = Enum.AvatarAssetType.WaistAccessory },
	body = { bundle = Enum.BundleType.BodyParts },
	idle = { bundle = Enum.BundleType.Animations },
}
local SLOT_ORDER = { "shirt", "pants", "tshirt", "face", "head", "hair", "hat", "mask", "neck", "shoulder", "front", "back", "waist" }
local BODY_PARTS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
local ANIMS = { "IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation", "ClimbAnimation", "SwimAnimation" }
local ACCESSORY_PROPS = { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" }

-- "slot|search words" -> catalog id (0 = nothing found)
local found: { [string]: number } = {}
local newFinds: { string } = {}
local store: DataStore? = nil
local searchWorks = true

local function loadCache()
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("BrickHeroesLooks_v1")
	end)
	if not ok then return end
	store = ds
	local ok2, data = pcall(function()
		return ds:GetAsync("found")
	end)
	if ok2 and type(data) == "table" then
		for k, v in data do
			if type(k) == "string" and type(v) == "number" then found[k] = v end
		end
	end
end

local function saveCache()
	if not store or #newFinds == 0 then return end
	local ds = store :: DataStore
	pcall(function()
		ds:UpdateAsync("found", function(old)
			local t = type(old) == "table" and old or {}
			for k, v in found do
				if v > 0 then t[k] = v end
			end
			return t
		end)
	end)
end

-- one catalog search at a time, spaced out so Roblox does not throttle us
local searching = false
local function search(slot: string, words: string): number
	local key = slot .. "|" .. string.lower(words)
	if found[key] ~= nil then return found[key] end
	if not searchWorks then return 0 end
	while searching do task.wait(0.05) end
	if found[key] ~= nil then return found[key] end
	searching = true
	local info = SLOTS[slot]
	local id, name = 0, nil
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			local p = CatalogSearchParams.new()
			p.SearchKeyword = words
			if info.bundle then
				p.BundleTypes = { info.bundle }
			elseif info.asset then
				p.AssetTypes = { info.asset }
			end
			p.SortType = Enum.CatalogSortType.Relevance
			p.IncludeOffSale = true
			p.Limit = 10
			return AvatarEditorService:SearchCatalog(p):GetCurrentPage()
		end)
		if ok then
			for _, item in result do
				if type(item) == "table" and type(item.Id) == "number" then
					id, name = item.Id, item.Name
					break
				end
			end
			break
		else
			warn(("[Looks] catalog search failed (%s): %s"):format(words, tostring(result)))
			if attempt == 3 then searchWorks = false end
			task.wait(attempt * 1.5)
		end
	end
	task.wait(0.15)
	searching = false
	found[key] = id
	table.insert(newFinds, ("%s = %d -- %s (%s)"):format(slot, id, tostring(name or "nothing found"), words))
	return id
end

local function ids(slot: string, v: any): { number }
	local out = {}
	local function one(x: any)
		if type(x) == "number" then
			if x > 0 then table.insert(out, x) end
		elseif type(x) == "string" and x ~= "" then
			local id = search(slot, x)
			if id > 0 then table.insert(out, id) end
		end
	end
	if type(v) == "table" then
		for _, x in v do one(x) end
	else
		one(v)
	end
	return out
end

-- a bundle's full outfit (body parts or animations)
local bundleDescs: { [number]: HumanoidDescription | false } = {}
local function fromBundle(id: number): HumanoidDescription?
	local cached = bundleDescs[id]
	if cached ~= nil then return cached or nil end
	local desc: HumanoidDescription? = nil
	local ok, details = pcall(function()
		return AssetService:GetBundleDetailsAsync(id)
	end)
	if ok and type(details) == "table" and type(details.Items) == "table" then
		for _, item in details.Items do
			if item.Type == "UserOutfit" then
				local ok2, d = pcall(function()
					return Players:GetHumanoidDescriptionFromOutfitId(item.Id)
				end)
				if ok2 then desc = d end
				break
			end
		end
	end
	bundleDescs[id] = desc or false
	return desc
end

local C3 = Color3.fromRGB
local function color(v: any, fallback: Color3): Color3
	return Rig.hex(v, fallback)
end

export type Spec = { look: { [string]: any }, colors: { [string]: any }?, scale: number?, width: number?, depth: number? }

function Catalog.describe(spec: Spec): HumanoidDescription
	local look = spec.look
	local col = spec.colors or {}
	local d = Instance.new("HumanoidDescription")
	local skin = color(col.head, C3(255, 219, 172))
	d.HeadColor = skin
	d.TorsoColor = color(col.torso, skin)
	d.LeftArmColor = color(col.arms, skin)
	d.RightArmColor = color(col.arms, skin)
	d.LeftLegColor = color(col.legs, C3(40, 40, 50))
	d.RightLegColor = color(col.legs, C3(40, 40, 50))
	local accs: { [string]: { number } } = {}
	-- body shape from a bundle
	if look.body then
		local b = ids("body", look.body)[1]
		local bd = b and fromBundle(b)
		if bd then
			for _, k in BODY_PARTS do
				local v = (bd :: any)[k]
				if v and v ~= 0 then (d :: any)[k] = v end
			end
			if bd.Face ~= 0 then d.Face = bd.Face end
			d.BodyTypeScale = bd.BodyTypeScale
			d.ProportionScale = bd.ProportionScale
		end
	end
	-- how they stand and move
	if look.idle then
		local a = ids("idle", look.idle)[1]
		local ad = a and fromBundle(a)
		if ad then
			for _, k in ANIMS do
				(d :: any)[k] = (ad :: any)[k]
			end
		end
	end
	for _, slot in SLOT_ORDER do
		local v = look[slot]
		if v ~= nil then
			local list = ids(slot, v)
			if #list > 0 then
				local info = SLOTS[slot]
				if info.single then
					(d :: any)[info.prop :: string] = list[1]
				else
					accs[info.prop :: string] = list
				end
			end
		end
	end
	for prop, list in accs do
		local s = {}
		for _, id in list do table.insert(s, tostring(id)) end
		(d :: any)[prop] = table.concat(s, ",")
	end
	local sc = spec.scale or 1
	d.HeightScale = sc
	d.WidthScale = sc * (spec.width or 1)
	d.DepthScale = sc * (spec.depth or 1)
	d.HeadScale = sc
	return d
end

-- build a model; if some catalog item will not load, try again with less
local function make(d: HumanoidDescription, name: string): Model?
	local function try(desc: HumanoidDescription): Model?
		local ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if ok then return m end
		warn("[Looks]", name, m)
		return nil
	end
	local m = try(d)
	if m then return m end
	local d2 = d:Clone()
	for _, p in ACCESSORY_PROPS do (d2 :: any)[p] = "" end
	m = try(d2)
	if m then return m end
	local d3 = Instance.new("HumanoidDescription")
	d3.HeadColor, d3.TorsoColor = d.HeadColor, d.TorsoColor
	d3.LeftArmColor, d3.RightArmColor = d.LeftArmColor, d.RightArmColor
	d3.LeftLegColor, d3.RightLegColor = d.LeftLegColor, d.RightLegColor
	d3.HeightScale, d3.WidthScale, d3.DepthScale, d3.HeadScale = d.HeightScale, d.WidthScale, d.DepthScale, d.HeadScale
	return try(d3)
end

-- the animations a model should play, read from its Animate script
local function animIds(model: Model, d: HumanoidDescription)
	local animate = model:FindFirstChild("Animate")
	local function first(folder: string): string?
		local f = animate and animate:FindFirstChild(folder)
		if not f then return nil end
		for _, a in f:GetChildren() do
			if a:IsA("Animation") and a.AnimationId ~= "" then return a.AnimationId end
		end
		return nil
	end
	local idle, walk = first("idle"), first("walk")
	-- no Animate script: open the animation package itself
	local function fromAsset(assetId: number): string?
		if assetId == 0 then return nil end
		local ok, m = pcall(function()
			return InsertService:LoadAsset(assetId)
		end)
		if not ok then return nil end
		local anim = m:FindFirstChildWhichIsA("Animation", true)
		local id = anim and anim.AnimationId
		m:Destroy()
		return id
	end
	idle = idle or fromAsset(d.IdleAnimation)
	walk = walk or fromAsset(d.WalkAnimation)
	model:SetAttribute("IdleAnim", idle or Rig.DEFAULT_IDLE)
	model:SetAttribute("WalkAnim", walk or Rig.DEFAULT_WALK)
	if animate then animate:Destroy() end
end

-- the big guys stand taller than everyone else
local BIG = { tyrant = 1.4, monstor = 1.25, stoneback = 1.3, shardrock = 1.25, red_warden = 1.2, bloomroot = 1.4, nebulos = 1.35 }

local function heroSpec(hero: any): Spec
	local look = Looks.Heroes[hero.id] or {}
	local d = hero.look or {}
	local build = d.hd_build or d.body or "hero"
	local colors = look.colors or {
		head = d.skin,
		torso = d.shirt,
		arms = d.sleeve or d.shirt,
		legs = d.pants,
	}
	return {
		look = look,
		colors = colors,
		scale = BIG[hero.id] or (d.size or 1) * (build == "small" and 0.9 or 1),
		width = build == "bulky" and 1.12 or 1,
		depth = build == "bulky" and 1.1 or 1,
	}
end

function Catalog.heroModel(hero: any): Model?
	local d = Catalog.describe(heroSpec(hero))
	local m = make(d, hero.name)
	if not m then return nil end
	m.Name = hero.id
	animIds(m, d)
	Rig.finishHero(m, hero)
	return m
end

function Catalog.enemyModel(kind: string, e: any): Model?
	local look = Looks.Enemies[kind] or {}
	local d = Catalog.describe({ look = look, colors = look.colors or { head = e.color, torso = e.color, arms = e.color, legs = e.color }, scale = e.size })
	local m = make(d, kind)
	if not m then return nil end
	m.Name = kind
	animIds(m, d)
	Rig.finishEnemy(m, kind, e)
	return m
end

-- build everything, a few at a time. onHero(model) is called as each hero finishes.
function Catalog.buildAll(heroes: { any }, enemies: { [string]: any }, onHero: (any, Model) -> (), onEnemy: (string, Model) -> ())
	loadCache()
	for kind, e in enemies do
		local m = Catalog.enemyModel(kind, e)
		if m then onEnemy(kind, m) end
	end
	local queue = table.clone(heroes)
	local running = 0
	local done = 0
	local function worker()
		running += 1
		while #queue > 0 do
			local h = table.remove(queue, 1)
			local ok, m = pcall(Catalog.heroModel, h)
			if ok and m then
				onHero(h, m)
			else
				warn("[Looks] could not build", h.name, m)
			end
			done += 1
		end
		running -= 1
	end
	for _ = 1, 6 do task.spawn(worker) end
	while running > 0 do task.wait(0.2) end
	saveCache()
	if #newFinds > 0 then
		print(("[Looks] Found %d catalog items by searching. To lock them in, copy the IDs into HeroLooks:"):format(#newFinds))
		print(table.concat(newFinds, "\n"))
	end
	print(("[Looks] %d heroes dressed"):format(done))
end

return Catalog
