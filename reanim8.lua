if not game:IsLoaded() then
	game.Loaded:Wait()
end

local players = game:GetService("Players")
local startergui = game:GetService("StarterGui")
local input = game:GetService("UserInputService")
local tween = game:GetService("TweenService")

local player = players.LocalPlayer
local global = getgenv and getgenv() or _G

local scriptversion = "1.11"
local reloaded = global.animations_exit ~= nil

if global.animations_exit then
	global.animations_exit()
end

local wave = {sound = 154147007}
local laugh = {sound = 102769336849011}
local cheer = {sound = 154157524, wait = 0.35}

local function emote(name, id, loop, extra)
	local data = {name = name, id = id, loop = loop}
	for key, value in extra or {} do
		data[key] = value
	end
	return data
end

local emotes = {
	[Enum.HumanoidRigType.R15] = {
		{},
		{
			emote("Wave", 507770239, false, wave), emote("Point", 507770453, false), emote("Cheer", 507770677, false, cheer), emote("Laugh", 507770818, false, laugh),
			emote("Dance 1", 507771019, true), emote("Dance 2", 507776043, true), emote("Dance 3", 507777268, true),
		},
	},
	[Enum.HumanoidRigType.R6] = {
		{
			emote("Wave", 128777973, false, wave), emote("Point", 128853357, false), emote("Cheer", 129423030, false, cheer), emote("Laugh", 129423131, false, laugh),
			emote("Dance 1", 182435998, true), emote("Dance 2", 182436842, true), emote("Dance 3", 182436935, true), emote("Dance 4", 161099825, true),
		},
		{
			emote("Dance Fever", 27789359, true, {sound = 27808972, soundloop = true}),
			emote("Monster Mash", 35654637, true, {sound = 35930009, soundloop = true}),
			emote("Dab", 248263260, true),
			emote("Disco Diva", 33796059, false, {sound = 45517873, position = 1.35}),
			emote("Boogie", 45834924, false, {sound = 45830511, sit = true}),
			emote("Moonwalk", 30196114, false, {sound = 30231584, soundloop = true, wait = 0.3, moonwalk = true}),
			emote("Goal", 28488254, false, {sound = 28490593}),
			emote("Flute Dance", 52155728, false, {sound = 52155103}),
		},
	},
}

local idles = {
	[Enum.HumanoidRigType.R15] = 507766388,
	[Enum.HumanoidRigType.R6] = 180435571,
}

local dark = Color3.fromRGB(20, 20, 24)
local gray = Color3.fromRGB(55, 55, 66)
local accent = Color3.fromRGB(120, 80, 255)
local middle = Vector2.new(0.5, 0.5)
local center = UDim2.fromScale(0.5, 0.5)
local connections = {}
local slices = {}
local doll, preview, current, hovered, running, seated, sparkles
local list = {}
local found = {}
local sounds = {}
local playing = {}
local effects = {}
local page = 1
local turn = 0
local alive = true
local queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
local link = "https://raw.githubusercontent.com/yaetheris/sprojects_/refs/heads/main/reanim8.lua"

local httpservice = game:GetService("HttpService")
local configfile = "animations_library.json"
local config = {
	primary = {220, 40, 50},
	secondary = {20, 20, 24},
	opacity = 1,
	size = 1,
	menukey = "Comma",
	wheelkey = "Period",
	custom = {R6 = {}, R15 = {}},
	sounds = true,
	muted = {},
	bundle = "",
	packs = {},
	fake = false,
	fakepack = {},
}

pcall(function()
	if isfile(configfile) then
		for key, value in httpservice:JSONDecode(readfile(configfile)) do
			if type(value) == type(config[key]) then
				config[key] = value
			end
		end
	end
end)

if table.concat(config.primary, ",") == "120,80,255" then
	config.primary = {220, 40, 50}
end
config.custom.R6 = config.custom.R6 or {}
config.custom.R15 = config.custom.R15 or {}

local catalog = {}
pcall(function()
	catalog = loadstring(game:HttpGet("https://raw.githubusercontent.com/yaetheris/sprojects_/refs/heads/main/storage/reanim8.lua"))()
end)

local specials = {}
for _, group in catalog.special or {} do
	for _, item in group do
		specials[item.id] = item
	end
end

local fakeids = {
	[507770239] = "rbxassetid://116146360657398",
	[507771019] = 89676212115777,
	[507776043] = 116571017721759,
	[507777268] = 78240649545370,
	[507770453] = 82179945186939,
	[507770818] = 113442867466734,
	["rbxassetid://86126483142563"] = "rbxassetid://138213251034021",
}

local function fakeitem(item)
	local id = fakeids[item.id]
	if not id then
		return item
	end
	local data = table.clone(item)
	data.id = id
	data.fake = true
	if item.id == 507770453 then
		data.loop = false
	end
	specials[id] = specials[item.id]
	return data
end

local function pagesfor(rig)
	local pages = table.clone(emotes[rig])
	local extra = {}
	for _, item in config.custom[rig.Name] do
		table.insert(extra, specials[item.id] or item)
	end
	for start = 1, #extra, 8 do
		table.insert(pages, {table.unpack(extra, start, math.min(start + 7, #extra))})
	end
	if config.fake and rig == Enum.HumanoidRigType.R15 then
		for number, items in pages do
			local converted = {}
			for index, item in items do
				converted[index] = fakeitem(item)
			end
			pages[number] = converted
		end
	end
	return pages
end

local function save()
	pcall(function()
		writefile(configfile, httpservice:JSONEncode(config))
	end)
end

local function color(value)
	return Color3.fromRGB(value[1], value[2], value[3])
end

local function fade(base)
	return 1 - (1 - base) * config.opacity
end

local function setwheel(enabled)
	pcall(function()
		startergui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, enabled)
	end)
end

local function create(class, properties, parent)
	local object = Instance.new(class)
	for name, value in properties do
		object[name] = value
	end
	object.Parent = parent
	return object
end

local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end

local gui = create("ScreenGui", {ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true}, gethui and gethui() or player.PlayerGui)
local wheel = create("Frame", {Size = UDim2.fromOffset(480, 480), Position = center, AnchorPoint = middle, BackgroundTransparency = 1}, gui)
local scale = create("UIScale", {}, wheel)
local ring = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, wheel)
local labels = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, wheel)

local view = create("ViewportFrame", {Size = UDim2.fromOffset(190, 190), Position = center, AnchorPoint = middle, BackgroundColor3 = dark, BackgroundTransparency = 0.2}, wheel)
create("UICorner", {CornerRadius = UDim.new(1, 0)}, view)
local camera = create("Camera", {FieldOfView = 40}, view)
view.CurrentCamera = camera
local world = create("WorldModel", {}, view)
local pagetext = create("TextLabel", {Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, -10), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, Font = Enum.Font.GothamBold, TextSize = 16}, wheel)
local title = create("TextLabel", {Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -12), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, Font = Enum.Font.GothamBold, TextSize = 20, Text = ""}, wheel)

local hoversound = create("Sound", {SoundId = "rbxassetid://88764973132065"}, gui)
local clicksound = create("Sound", {SoundId = "rbxassetid://133196982070163"}, gui)

local function play(sound)
	game:GetService("SoundService"):PlayLocalSound(sound)
end

local blur = create("BlurEffect", {Size = 0}, game:GetService("Lighting"))

local function setblur(size)
	tween:Create(blur, TweenInfo.new(0.2), {Size = size}):Play()
end

local function address(id)
	if type(id) == "number" then
		return "rbxassetid://" .. id
	end
	return id
end

local function animationid(id)
	if not found[id] then
		local success, objects = pcall(game.GetObjects, game, "rbxassetid://" .. id)
		if success and objects[1] and objects[1]:IsA("Animation") then
			found[id] = objects[1].AnimationId
		end
	end
	return found[id]
end

local function equipped()
	local humanoid = player.Character:WaitForChild("Humanoid")
	local page = {}
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local description
	for attempt = 1, 20 do
		local success, result = pcall(humanoid.GetAppliedDescription, humanoid)
		if success and next(result:GetEmotes()) then
			description = result
			break
		end
		task.wait(0.25)
	end
	if description then
		local owned = description:GetEmotes()
		for _, item in description:GetEquippedEmotes() do
			local ids = owned[item.Name]
			local id = ids and animationid(ids[1])
			if id then
				page[item.Slot] = emote(item.Name, id)
			end
		end
	end
	emotes[Enum.HumanoidRigType.R15][1] = page
end

local function load(humanoid, id)
	local animator = humanoid:FindFirstChildOfClass("Animator") or create("Animator", {}, humanoid)
	local animation = create("Animation", {AnimationId = address(id)})
	local success, track = pcall(animator.LoadAnimation, animator, animation)
	if success then
		return track
	end
end

local function straighten(model)
	local joints = {}
	for _, object in model:GetDescendants() do
		if object:IsA("Motor6D") or object:IsA("Weld") then
			table.insert(joints, {object, object.Part0, object.Part1, object.C0, object.C1})
		elseif object:IsA("AnimationConstraint") and object.Attachment0 and object.Attachment1 then
			local first, second = object.Attachment0, object.Attachment1
			table.insert(joints, {object, first.Parent, second.Parent, first.CFrame, second.CFrame})
		end
	end
	for _, joint in joints do
		joint[1].Enabled = false
	end
	local root = model.HumanoidRootPart
	root.CFrame = CFrame.new()
	local placed = {[root] = true}
	local changed = true
	while changed do
		changed = false
		for _, joint in joints do
			local _, first, second, offset, other = table.unpack(joint)
			if first and second then
				if placed[first] and not placed[second] then
					second.CFrame = first.CFrame * offset * other:Inverse()
					placed[second] = true
					changed = true
				elseif placed[second] and not placed[first] then
					first.CFrame = second.CFrame * other * offset:Inverse()
					placed[first] = true
					changed = true
				end
			end
		end
	end
	for _, joint in joints do
		joint[1].Enabled = true
	end
end

local function copy(parent, lens)
	local character = player.Character
	character.Archivable = true
	local model = character:Clone()
	for _, object in model:GetDescendants() do
		if object:IsA("LuaSourceContainer") or object:IsA("Animator") or object:IsA("Sound") or object:IsA("Sparkles") then
			object:Destroy()
		end
	end
	straighten(model)
	model.HumanoidRootPart.Anchored = true
	model.Parent = parent
	lens.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -10), Vector3.new(0, -0.3, 0))
	return model
end

local function makedoll()
	world:ClearAllChildren()
	doll = copy(world, camera)
	local idle = load(doll.Humanoid, idles[doll.Humanoid.RigType])
	if idle then
		idle.Looped = true
		idle.Priority = Enum.AnimationPriority.Idle
		idle:Play()
	end
end

local parts = {
	idle = {"idle", "Animation1"}, idle2 = {"idle", "Animation2"}, walk = {"walk", "WalkAnim"}, run = {"run", "RunAnim"}, jump = {"jump", "JumpAnim"},
	fall = {"fall", "FallAnim"}, climb = {"climb", "ClimbAnim"}, swim = {"swim", "Swim"}, swimidle = {"swimidle", "SwimIdle"},
}
local originals = setmetatable({}, {__mode = "k"})

local function applybundle()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local animate = character:WaitForChild("Animate", 5)
	if not animate then
		return
	end
	local chosenbundle = {}
	for _, source in {catalog.bundles or {}, config.packs} do
		for _, item in source do
			if item.name == config.bundle then
				chosenbundle = item
			end
		end
	end
	if config.fake then
		chosenbundle = config.fakepack
	end
	for key, path in parts do
		local folder = animate:FindFirstChild(path[1])
		local animation = folder and folder:FindFirstChild(path[2])
		if animation then
			originals[animation] = originals[animation] or animation.AnimationId
			local id = chosenbundle[key]
			animation.AnimationId = id and id ~= 0 and address(id) or originals[animation]
		end
	end
	animate.Disabled = true
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(0)
		end
	end
	animate.Disabled = false
end

local function preload()
	for _, sound in sounds do
		sound:Destroy()
	end
	table.clear(sounds)
	local assets = {hoversound, clicksound}

	local function addsound(id, looped)
		sounds[id] = create("Sound", {SoundId = "rbxassetid://" .. id, Volume = 1, Looped = looped or false}, gui)
		table.insert(assets, sounds[id])
	end

	for _, data in pagesfor(player.Character.Humanoid.RigType) do
		for _, item in data do
			table.insert(assets, create("Animation", {AnimationId = address(item.id)}))
			if item.sound then
				addsound(item.sound, item.soundloop)
			end
			if item.moonwalk then
				addsound(30231628)
			end
		end
	end

	task.spawn(function()
		game:GetService("ContentProvider"):PreloadAsync(assets)
	end)
end

local function stop()
	turn += 1
	if current then
		current:Stop()
		current = nil
	end
	for _, sound in playing do
		sound.Volume = 0
		sound:Stop()
		sound:Destroy()
	end
	table.clear(playing)
	for _, effect in effects do
		effect:Destroy()
	end
	table.clear(effects)
	if sparkles then
		sparkles:Destroy()
		sparkles = nil
	end
	if seated then
		seated.Sit = false
		seated = nil
	end
end

local function effect(class, properties, parent)
	properties.Archivable = false
	local object = create(class, properties, parent)
	table.insert(effects, object)
	return object
end

local function addtrails(character)
	for _, name in {"LeftFoot", "RightFoot", "Left Leg", "Right Leg"} do
		local foot = character:FindFirstChild(name)
		if foot then
			local low = -foot.Size.Y / 2
			local first = effect("Attachment", {Position = Vector3.new(-0.4, low, 0)}, foot)
			local second = effect("Attachment", {Position = Vector3.new(0.4, low, 0)}, foot)
			effect("Trail", {Attachment0 = first, Attachment1 = second, Color = ColorSequence.new(Color3.new(1, 1, 1)), LightEmission = 1, LightInfluence = 0, Lifetime = 0.5, FaceCamera = true, Transparency = NumberSequence.new(0, 1)}, foot)
		end
	end
end

local function addstars(root, mine, texture)
	task.spawn(function()
		while turn == mine and root.Parent do
			local offset = Vector3.new(math.random(-30, 30) / 10, math.random(-25, 30) / 10, math.random(-30, 30) / 10)
			local board = effect("BillboardGui", {Size = UDim2.fromScale(0.8, 0.8), StudsOffsetWorldSpace = offset, LightInfluence = 0, Adornee = root}, root)
			local star = create("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = texture and "rbxthumb://type=Asset&id=" .. texture .. "&w=150&h=150" or "rbxasset://textures/particles/sparkles_main.dds"}, board)
			tween:Create(board, TweenInfo.new(1.2), {StudsOffsetWorldSpace = offset + Vector3.new(0, 0.8, 0)}):Play()
			tween:Create(star, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {ImageTransparency = 1}):Play()
			task.delay(1.2, board.Destroy, board)
			task.wait(0.12)
		end
	end)
end

local function dance(data)
	stop()
	local mine = turn
	local humanoid = player.Character.Humanoid
	local track = load(humanoid, data.id)
	if not track then
		return
	end
	current = track
	if data.loop ~= nil then
		track.Looped = data.loop
	end
	track.Priority = Enum.AnimationPriority.Action
	track:Play()

	local function later(seconds, callback)
		task.delay(seconds, function()
			if turn == mine then
				callback()
			end
		end)
	end

	local function start(id, position)
		if not config.sounds or config.muted[data.name] then
			return
		end
		local sound = sounds[id]:Clone()
		sound.Parent = player.Character.HumanoidRootPart
		table.insert(playing, sound)
		sound:Play()
		sound.TimePosition = position or 0
		return sound
	end

	local loopsound

	if data.stars then
		addtrails(player.Character)
		addstars(player.Character.HumanoidRootPart, mine, data.stars)
	end

	if data.sound then
		later(data.wait or 0, function()
			loopsound = start(data.sound, data.position)
		end)
	end

	if data.moonwalk then
		local effect = create("Sparkles", {SparkleColor = Color3.new(0, 0.5, 0)}, player.Character.HumanoidRootPart)
		sparkles = effect
		track.Stopped:Once(function()
			effect:Destroy()
		end)
		later(0.3 + 6.9, function()
			start(30231628)
			later(1, function()
				if loopsound then
					loopsound:Stop()
					loopsound:Destroy()
				end
			end)
		end)
	end

	if data.sit then
		later(4.2, function()
			seated = humanoid
			humanoid.Sit = true
			later(1.3, function()
				seated = nil
				humanoid.Sit = false
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			end)
		end)
	end
end

local function highlight(index, active)
	local slice = slices[index]
	local size = active and 1.08 or 1
	local info = TweenInfo.new(0.15, Enum.EasingStyle.Quad)
	for _, bar in slice.canvas:GetChildren() do
		if bar.Name == "bar" then
			bar.BackgroundColor3 = active and accent or gray
		elseif bar.Name == "rim" then
			bar.BackgroundTransparency = active and 0 or 1
		end
	end
	tween:Create(slice.scale, info, {Scale = size}):Play()
	tween:Create(slice.label, info, {TextSize = active and 19 or 15, Position = UDim2.new(0.5, slice.x * size, 0.5, slice.y * size)}):Play()
	tween:Create(slice.canvas, info, {GroupTransparency = fade(active and 0.15 or 0.45)}):Play()
end

local function select(index)
	if index == hovered then
		return
	end
	if hovered then
		highlight(hovered, false)
	end
	hovered = index
	if preview then
		preview:Stop()
		preview = nil
	end
	title.Text = ""
	if index then
		highlight(index, true)
		play(hoversound)
		title.Text = list[index].name
		preview = load(doll.Humanoid, list[index].id)
		if preview then
			preview.Looped = true
			preview.Priority = Enum.AnimationPriority.Action
			preview:Play()
		end
	end
end

local menu, refresh, toggle

local function draw()
	ring:ClearAllChildren()
	labels:ClearAllChildren()
	table.clear(slices)
	local pages = pagesfor(player.Character:WaitForChild("Humanoid").RigType)
	page = (page - 1) % #pages + 1
	list = pages[page]
	local dots = {}
	for number = 1, #pages do
		dots[number] = number == page and "●" or "○"
	end
	pagetext.Text = table.concat(dots, " ")
	local size = 45
	for index = 1, 8 do
		local data = list[index]
		local start = (index - 1) * size - 90 - size / 2
		local canvas = create("CanvasGroup", {Size = UDim2.fromScale(1, 1), Position = center, AnchorPoint = middle, BackgroundTransparency = 1, GroupTransparency = fade(0.45)}, ring)
		for degrees = start + 2, start + size - 2, 1 do
			local angle = math.rad(degrees)
			create("Frame", {
				Name = "rim",
				Size = UDim2.fromOffset(5, 6),
				Position = UDim2.new(0.5, math.cos(angle) * 218, 0.5, math.sin(angle) * 218),
				AnchorPoint = middle,
				Rotation = degrees,
				BorderSizePixel = 0,
				BackgroundColor3 = accent:Lerp(Color3.new(1, 1, 1), 0.35),
				BackgroundTransparency = 1,
			}, canvas)
			create("Frame", {
				Name = "bar",
				Size = UDim2.fromOffset(105, 5),
				Position = UDim2.new(0.5, math.cos(angle) * 162, 0.5, math.sin(angle) * 162),
				AnchorPoint = middle,
				Rotation = degrees,
				BorderSizePixel = 0,
				BackgroundColor3 = gray,
			}, canvas)
		end
		local angle = math.rad(start + size / 2)
		local x, y = math.cos(angle) * 162, math.sin(angle) * 162
		local label = create("TextLabel", {
			Position = UDim2.new(0.5, x, 0.5, y),
			AnchorPoint = middle,
			Size = UDim2.fromOffset(90, 40),
			TextWrapped = true,
			BackgroundTransparency = 1,
			TextColor3 = Color3.new(1, 1, 1),
			TextTransparency = 1 - config.opacity,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			Text = data and data.name .. (config.muted[data.name] and " 🔇" or "") .. (data.fake and "\n(fakeR6)" or "") or "",
		}, labels)
		slices[index] = {canvas = canvas, scale = create("UIScale", {}, canvas), label = label, x = x, y = y}
	end
end

local function arrow(symbol, side, step)
	local object = create("TextButton", {Size = UDim2.fromOffset(40, 32), Position = UDim2.new(0.5, side * 100, 0, -2), AnchorPoint = middle, BackgroundColor3 = Color3.fromRGB(40, 40, 48), BorderSizePixel = 0, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 24, Text = symbol}, wheel)
	create("UICorner", {CornerRadius = UDim.new(0, 6)}, object)
	object.Activated:Connect(function()
		select(nil)
		page += step
		play(clicksound)
		draw()
	end)
end

arrow("<", -1, -1)
arrow(">", 1, 1)

local function sparkle(index, texture)
	local slice = slices[index]
	local size = math.random(14, 24)
	local x, y = slice.x + math.random(-40, 40), slice.y + math.random(-25, 25)
	local particle = create("ImageLabel", {Size = UDim2.fromOffset(size, size), Position = UDim2.new(0.5, x, 0.5, y), AnchorPoint = middle, BackgroundTransparency = 1, Image = "rbxthumb://type=Asset&id=" .. (texture or 112882057182762) .. "&w=150&h=150", Rotation = math.random(0, 360), ZIndex = 5}, wheel)
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad)
	tween:Create(particle, info, {Position = UDim2.new(0.5, x + math.random(-20, 20), 0.5, y - math.random(20, 45)), ImageTransparency = 1, Rotation = particle.Rotation + 90}):Play()
	task.delay(0.8, particle.Destroy, particle)
end

local lastsparkle = 0

local function sparkles_update()
	if os.clock() - lastsparkle < 0.18 then
		return
	end
	lastsparkle = os.clock()
	for index, item in list do
		if specials[item.id] and slices[index] then
			sparkle(index, specials[item.id].particle)
		end
	end
end

menu = create("ScreenGui", {ResetOnSpawn = false, Enabled = false}, gui.Parent)
local white = Color3.new(1, 1, 1)
local panel = create("Frame", {Size = UDim2.fromOffset(340, 500), Position = UDim2.new(0.5, 0, 0.5, -250), AnchorPoint = Vector2.new(0.5, 0), BorderSizePixel = 0, Active = true}, menu)
create("UICorner", {CornerRadius = UDim.new(0, 6)}, panel)
create("UIStroke", {Thickness = 2, Color = white}, panel)
local panelscale = create("UIScale", {}, panel)
local bar = create("TextButton", {Size = UDim2.new(1, 0, 0, 30), BorderSizePixel = 0, Text = "  Animations Library", TextColor3 = white, Font = Enum.Font.SourceSansBold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.3, AutoButtonColor = false}, panel)
local dragging, waiting, tab

local function shine(object)
	create("UICorner", {CornerRadius = UDim.new(0, 4)}, object)
	local shade = Color3.fromRGB(185, 185, 185)
	local colors = ColorSequence.new({
		ColorSequenceKeypoint.new(0, white), ColorSequenceKeypoint.new(0.5, white),
		ColorSequenceKeypoint.new(0.501, shade), ColorSequenceKeypoint.new(1, shade),
	})
	create("UIGradient", {Color = colors, Rotation = 90}, object)
end

shine(bar)

local function button(content, x, y, width, height, parent)
	local object = create("TextButton", {Size = UDim2.fromOffset(width, height), Position = UDim2.fromOffset(x, y), BackgroundColor3 = Color3.fromRGB(90, 90, 90), BorderSizePixel = 2, BorderColor3 = Color3.fromRGB(30, 30, 30), TextColor3 = white, Font = Enum.Font.SourceSansBold, TextSize = 16, Text = content, TextWrapped = true, TextStrokeTransparency = 0.6}, parent)
	shine(object)
	create("UIStroke", {Color = Color3.fromRGB(20, 20, 20), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, object)
	return object
end

local function text(content, x, y, parent)
	return create("TextLabel", {Size = UDim2.fromOffset(300, 18), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, TextColor3 = white, Font = Enum.Font.SourceSansBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = content}, parent)
end

local function pressed(object, callback)
	object.InputBegan:Connect(function(key)
		if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
			callback(key.Position)
		end
	end)
end

local close = button("X", 308, 3, 26, 22, bar)
close.BackgroundColor3 = Color3.fromRGB(200, 50, 50)

local settings = create("Frame", {Size = UDim2.fromOffset(320, 395), Position = UDim2.fromOffset(10, 68), BackgroundTransparency = 1}, panel)
local library = create("Frame", {Size = settings.Size, Position = settings.Position, BackgroundTransparency = 1, Visible = false}, panel)
local packs = create("Frame", {Size = settings.Size, Position = settings.Position, BackgroundTransparency = 1, Visible = false}, panel)
local settingstab = button("Settings", 10, 36, 157, 24, panel)
local emotestab = button("Emotes", 173, 36, 157, 24, panel)
local bundlestab = button("Bundles", 228, 36, 102, 24, panel)

local target = "primary"
local hue, sat, value = 0, 0, 0
local primarybutton = button("Primary", 0, 0, 157, 24, settings)
local secondarybutton = button("Secondary", 163, 0, 157, 24, settings)

local square = create("TextButton", {Size = UDim2.fromOffset(320, 110), Position = UDim2.fromOffset(0, 32), BorderSizePixel = 0, Text = "", AutoButtonColor = false}, settings)
local whiteness = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = white, BorderSizePixel = 0}, square)
create("UIGradient", {Transparency = NumberSequence.new(0, 1)}, whiteness)
local blackness = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0}, square)
create("UIGradient", {Transparency = NumberSequence.new(1, 0), Rotation = 90}, blackness)

local rainbow = create("TextButton", {Size = UDim2.fromOffset(320, 14), Position = UDim2.fromOffset(0, 152), BackgroundColor3 = white, BorderSizePixel = 0, Text = "", AutoButtonColor = false}, settings)
local keys = {}
for index = 0, 6 do
	table.insert(keys, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6 % 1, 1, 1)))
end
create("UIGradient", {Color = ColorSequence.new(keys)}, rainbow)

local function ball(parent)
	local object = create("Frame", {Size = UDim2.fromOffset(14, 14), AnchorPoint = middle, ZIndex = 3}, parent)
	create("UICorner", {CornerRadius = UDim.new(1, 0)}, object)
	create("UIStroke", {Thickness = 2, Color = white}, object)
	return object
end

local dot, huedot = ball(square), ball(rainbow)
local sliders = {}
local fakebutton

function refresh()
	accent = color(config.primary)
	dark = color(config.secondary)
	gray = dark:Lerp(white, 0.15)
	view.BackgroundColor3 = dark
	view.BackgroundTransparency = fade(0.2)
	view.ImageTransparency = 1 - config.opacity
	pagetext.TextTransparency = 1 - config.opacity
	title.TextTransparency = 1 - config.opacity
	panel.BackgroundColor3 = dark
	panel.BackgroundTransparency = fade(0.3)
	panelscale.Scale = math.min(1, workspace.CurrentCamera.ViewportSize.Y / 545)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local modern = humanoid ~= nil and humanoid.RigType == Enum.HumanoidRigType.R15
	local width = modern and 102 or 157
	bundlestab.Visible = modern
	if fakebutton then
		fakebutton.Visible = modern
	end
	settingstab.Size = UDim2.fromOffset(width, 24)
	emotestab.Size = UDim2.fromOffset(width, 24)
	emotestab.Position = UDim2.fromOffset(modern and 119 or 173, 36)
	bundlestab.BackgroundColor3 = tab == "bundles" and accent or Color3.fromRGB(90, 90, 90)
	bar.BackgroundColor3 = accent
	settingstab.BackgroundColor3 = (tab == nil or tab == "settings") and accent or Color3.fromRGB(90, 90, 90)
	emotestab.BackgroundColor3 = tab == "emotes" and accent or Color3.fromRGB(90, 90, 90)
	primarybutton.UIStroke.Color = target == "primary" and white or Color3.fromRGB(30, 30, 30)
	secondarybutton.UIStroke.Color = target == "secondary" and white or Color3.fromRGB(30, 30, 30)
	square.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
	dot.Position = UDim2.fromScale(sat, 1 - value)
	dot.BackgroundColor3 = color(config[target])
	huedot.Position = UDim2.fromScale(hue, 0.5)
	huedot.BackgroundColor3 = square.BackgroundColor3
	for _, item in sliders do
		item.fill.BackgroundColor3 = accent
		item.fill.Size = UDim2.fromScale((config[item.key] - item.min) / (item.max - item.min), 1)
		item.label.Text = item.name .. ": " .. math.floor(config[item.key] * 100 + 0.5) .. "%"
	end
end

local function pick(name)
	target = name
	hue, sat, value = color(config[name]):ToHSV()
	refresh()
end

local function paint()
	local result = Color3.fromHSV(hue, sat, value)
	config[target] = {math.floor(result.R * 255 + 0.5), math.floor(result.G * 255 + 0.5), math.floor(result.B * 255 + 0.5)}
	refresh()
end

local function drag(object, callback)
	pressed(object, function(position)
		dragging = function(point)
			local offset = point - Vector3.new(object.AbsolutePosition.X, object.AbsolutePosition.Y, 0)
			callback(math.clamp(offset.X / object.AbsoluteSize.X, 0, 1), math.clamp(offset.Y / object.AbsoluteSize.Y, 0, 1))
		end
		dragging(position)
	end)
end

drag(square, function(x, y)
	sat, value = x, 1 - y
	paint()
end)

drag(rainbow, function(x)
	hue = math.min(x, 0.999)
	paint()
end)

local function slider(name, key, y, min, max)
	local label = text(name, 0, y, settings)
	local back = create("TextButton", {Size = UDim2.fromOffset(320, 10), Position = UDim2.fromOffset(0, y + 22), BackgroundColor3 = Color3.fromRGB(90, 90, 90), BorderSizePixel = 0, Text = "", AutoButtonColor = false}, settings)
	local fill = create("Frame", {BorderSizePixel = 0}, back)
	table.insert(sliders, {name = name, key = key, min = min, max = max, label = label, fill = fill})
	drag(back, function(x)
		config[key] = min + (max - min) * x
		refresh()
	end)
end

slider("Opacity", "opacity", 176, 0.3, 1)
slider("Wheel size", "size", 216, 0.5, 1.2)

local function keybutton(name, key, y)
	local object = button(name .. ": " .. config[key], 0, y, 320, 28, settings)
	object.Activated:Connect(function()
		object.Text = name .. ": press a key..."
		waiting = {name = name, key = key, button = object}
	end)
end

keybutton("Menu key", "menukey", 260)
keybutton("Wheel key", "wheelkey", 296)

local soundbutton = button("", 0, 330, 320, 28, settings)

local function soundtext()
	soundbutton.Text = "Emote sounds: " .. (config.sounds and "ON" or "OFF")
end

soundtext()
soundbutton.Activated:Connect(function()
	config.sounds = not config.sounds
	if not config.sounds then
		for _, sound in playing do
			sound:Destroy()
		end
		table.clear(playing)
	end
	soundtext()
	save()
end)

text("Right click an emote to mute it", 0, 366, settings)

local editor = game:GetService("AvatarEditorService")

local function search(query, property, kind)
	local success, result = pcall(function()
		local params = CatalogSearchParams.new()
		params.SearchKeyword = query
		params[property] = {kind}
		local found, pages = pcall(function()
			return editor:SearchCatalogAsync(params)
		end)
		return found and pages or editor:SearchCatalog(params)
	end)
	return success and result or nil
end

local function distance(first, second)
	local previousrow = {}
	for column = 0, #second do
		previousrow[column] = column
	end
	for row = 1, #first do
		local nextrow = {[0] = row}
		for column = 1, #second do
			local cost = first:sub(row, row) == second:sub(column, column) and 0 or 1
			nextrow[column] = math.min(previousrow[column] + 1, nextrow[column - 1] + 1, previousrow[column - 1] + cost)
		end
		previousrow = nextrow
	end
	return previousrow[#second]
end

local function similar(name, query)
	name, query = name:lower(), query:lower()
	if name:find(query, 1, true) then
		return true
	end
	for word in name:gmatch("%S+") do
		if distance(word, query) <= math.floor(#query / 3) then
			return true
		end
	end
	return false
end

local function searchbox(hint, parent)
	local box = create("TextBox", {Size = UDim2.fromOffset(240, 26), BackgroundColor3 = Color3.fromRGB(40, 40, 40), BorderSizePixel = 2, BorderColor3 = white, TextColor3 = white, Font = Enum.Font.SourceSans, TextSize = 16, Text = "", PlaceholderText = hint, ClearTextOnFocus = false}, parent)
	return box, button("Search", 248, 0, 72, 26, parent)
end

local bundlebox, bundlebutton = searchbox("bundle name", packs)
local scroll = create("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -36), Position = UDim2.fromOffset(0, 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()}, packs)
local bundleresults = {}
local bundlequery = ""

local function bundledata(item)
	if not item.bundle or item.ready then
		return item
	end
	local success, details = pcall(function()
		return game:GetService("AssetService"):GetBundleDetailsAsync(item.bundle)
	end)
	if not success then
		return
	end
	local data = {name = item.name, bundle = item.bundle}
	for _, asset in details.Items do
		if asset.Type == "Asset" then
			local loaded, objects = pcall(game.GetObjects, game, "rbxassetid://" .. asset.Id)
			for _, object in loaded and objects or {} do
				for _, animation in object:GetDescendants() do
					for key, path in parts do
						if animation:IsA("Animation") and animation.Parent.Name == path[1] and animation.Name == path[2] then
							data[key] = animation.AnimationId
							data.ready = true
						end
					end
				end
			end
		end
	end
	return data.ready and data or nil
end

local function faketext()
	fakebutton.Text = "Fake R6: " .. (config.fake and "ON" or "OFF")
end

local function ask(message, yes)
	local box = create("Frame", {Size = UDim2.fromOffset(300, 110), Position = center, AnchorPoint = middle, BackgroundColor3 = Color3.fromRGB(30, 30, 30), BorderSizePixel = 2, BorderColor3 = white, ZIndex = 10, Active = true}, panel)
	local label = text(message, 10, 10, box)
	label.Size = UDim2.fromOffset(280, 45)
	label.TextWrapped = true
	button("Yes", 20, 68, 120, 30, box).Activated:Connect(function()
		box:Destroy()
		yes()
	end)
	button("No", 160, 68, 120, 30, box).Activated:Connect(function()
		box:Destroy()
	end)
end

local function showbundles()
	scroll:ClearAllChildren()
	local items = {}
	local seen = {}
	for _, source in {config.packs, catalog.bundles or {}, bundleresults} do
		for _, item in source do
			if not seen[item.name] and (bundlequery == "" or source == bundleresults or similar(item.name, bundlequery)) then
				seen[item.name] = true
				table.insert(items, item)
			end
		end
	end
	for index, item in items do
		if item.name == config.bundle then
			table.insert(items, 1, table.remove(items, index))
			break
		end
	end
	if #items == 0 then
		text("No bundles found", 0, 0, scroll)
	end
	for index, item in items do
		local active = config.bundle == item.name
		local object = button(item.name .. (active and "  [ON]" or ""), 2, (index - 1) * 40 + 2, 310, 34, scroll)
		object.BackgroundColor3 = active and accent or Color3.fromRGB(90, 90, 90)
		local function use()
			if active then
				config.bundle = ""
			else
				object.Text = "Loading..."
				local data = bundledata(item)
				if not data then
					object.Text = "Could not load this bundle"
					return
				end
				for position = #config.packs, 1, -1 do
					if config.packs[position].name == data.name then
						table.remove(config.packs, position)
					end
				end
				table.insert(config.packs, 1, data)
				config.bundle = data.name
			end
			save()
			showbundles()
			applybundle()
		end
		object.Activated:Connect(function()
			if config.fake then
				ask("This bundle turns Fake R6 off. Continue?", function()
					config.fake = false
					active = false
					faketext()
					preload()
					use()
				end)
			else
				use()
			end
		end)
	end
end

local function notify(message)
	pcall(startergui.SetCore, startergui, "SendNotification", {Title = "Animations Library", Text = message, Duration = 6})
end

fakebutton = button("", 0, 392, 320, 28, settings)
faketext()
fakebutton.Activated:Connect(function()
	config.fake = not config.fake
	faketext()
	if config.fake then
		config.bundle = ""
		notify("Not every emote has a Fake R6 version")
		if not config.fakepack.ready then
			local data = bundledata({name = "Fake R6", bundle = 77437443726256})
			if data then
				config.fakepack = data
			else
				notify("Could not load the R6 animation pack")
			end
		end
	end
	save()
	preload()
	applybundle()
end)



local function findbundles()
	bundlequery = bundlebox.Text
	bundleresults = {}
	if bundlequery ~= "" then
		local pages = search(bundlequery, "BundleTypes", Enum.BundleType.Animations)
		for _, item in pages and pages:GetCurrentPage() or {} do
			table.insert(bundleresults, {name = item.Name, bundle = item.Id})
		end
	end
	showbundles()
end

bundlebutton.Activated:Connect(findbundles)
bundlebox.FocusLost:Connect(function(enter)
	if enter then
		findbundles()
	end
end)

local idbox, addbutton = searchbox("emote name or id", library)
local grid = create("Frame", {Size = UDim2.fromOffset(320, 250), Position = UDim2.fromOffset(0, 36), BackgroundTransparency = 1}, library)
local previous = button("<", 0, 296, 60, 26, library)
local following = button(">", 260, 296, 60, 26, library)
local pagelabel = text("", 0, 300, library)
pagelabel.Size = UDim2.fromOffset(320, 18)
pagelabel.TextXAlignment = Enum.TextXAlignment.Center
pagelabel.ZIndex = 0
local shelf = 1
local query = ""
local results = {}
local resultpages

local function chosen(rig, item)
	for index, saved in config.custom[rig] do
		if (item.emote and saved.emote == item.emote) or (item.id and saved.id == item.id) then
			return index
		end
	end
end

local function resolve(item)
	item.id = item.id or animationid(item.emote)
	return item.id
end

local function showcards()
	grid:ClearAllChildren()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not (menu.Enabled and tab == "emotes" and humanoid) then
		return
	end
	local rig = humanoid.RigType.Name
	local items = {}
	if query ~= "" and rig == "R15" then
		items = results
	else
		local seen = {}
		for _, source in {catalog.special and catalog.special[rig] or {}, config.custom[rig], catalog[rig] or {}} do
			for _, item in source do
				if not seen[item.id] and (query == "" or similar(item.name, query)) then
					seen[item.id] = true
					table.insert(items, item)
				end
			end
		end
	end
	local total = math.max(1, math.ceil(#items / 6))
	shelf = math.clamp(shelf, 1, total)
	pagelabel.Text = #items == 0 and "No emotes found" or shelf .. " / " .. total
	for slot = 1, 6 do
		local item = items[(shelf - 1) * 6 + slot]
		if not item then
			break
		end
		local card = button("", (slot - 1) % 3 * 108, math.floor((slot - 1) / 3) * 126, 102, 120, grid)
		local picture = create("ImageLabel", {Size = UDim2.fromOffset(86, 86), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, Image = item.emote and "rbxthumb://type=Asset&id=" .. item.emote .. "&w=150&h=150" or ""}, card)
		create("TextLabel", {Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 86), BackgroundTransparency = 1, TextColor3 = white, Font = Enum.Font.SourceSansBold, TextSize = 14, TextWrapped = true, Text = item.name}, card)
		local function mark()
			if specials[item.id] then
				card.BackgroundColor3 = chosen(rig, item) and Color3.fromRGB(255, 190, 0) or Color3.fromRGB(170, 140, 30)
				card.UIStroke.Color = chosen(rig, item) and white or Color3.fromRGB(255, 220, 60)
			else
				card.BackgroundColor3 = chosen(rig, item) and accent or Color3.fromRGB(60, 60, 60)
			end
		end
		mark()
		local window
		local inside = false
		local function showdoll()
			if not resolve(item) or window or not card.Parent then
				return
			end
			window = create("ViewportFrame", {Size = UDim2.new(1, 0, 0, 86), BackgroundTransparency = 1}, card)
			local lens = create("Camera", {FieldOfView = 40}, window)
			window.CurrentCamera = lens
			local model = copy(create("WorldModel", {}, window), lens)
			local track = load(model.Humanoid, config.fake and rig == "R15" and fakeids[item.id] or item.id)
			if track then
				track.Looped = true
				track.Priority = Enum.AnimationPriority.Action
				track:Play()
			end
			picture.Visible = false
		end
		if not item.emote then
			task.spawn(showdoll)
		end
		card.MouseEnter:Connect(function()
			inside = true
			if resolve(item) and inside then
				showdoll()
			end
		end)
		card.MouseLeave:Connect(function()
			inside = false
			if window and item.emote then
				picture.Visible = true
				window:Destroy()
				window = nil
			end
		end)
		card.Activated:Connect(function()
			local index = chosen(rig, item)
			if index then
				table.remove(config.custom[rig], index)
			elseif resolve(item) then
				table.insert(config.custom[rig], {name = item.name, id = item.id, emote = item.emote})
			end
			save()
			preload()
			mark()
		end)
	end
end

local function collect()
	for _, item in resultpages and resultpages:GetCurrentPage() or {} do
		table.insert(results, {name = item.Name, emote = item.Id})
	end
end

local function show(name)
	tab = name
	settings.Visible = name == "settings"
	library.Visible = name == "emotes"
	packs.Visible = name == "bundles"
	panel.Size = UDim2.fromOffset(340, name == "settings" and 500 or 400)
	local height = UDim2.fromOffset(320, name == "settings" and 422 or 322)
	settings.Size, library.Size, packs.Size = height, height, height
	if name == "bundles" then
		showbundles()
	end
	refresh()
	showcards()
end

local function findemotes()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local rig = humanoid.RigType.Name
	local id = tonumber(idbox.Text)
	if id then
		local success, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(id)
		end)
		local real = animationid(id) or "rbxassetid://" .. id
		if not chosen(rig, {id = real}) then
			table.insert(config.custom[rig], {name = success and info.Name or "Emote " .. id, id = real})
			save()
			preload()
		end
		idbox.Text = ""
	end
	query = idbox.Text
	shelf = 1
	results = {}
	resultpages = nil
	if query ~= "" and rig == "R15" then
		pagelabel.Text = "Searching..."
		resultpages = search(query, "AssetTypes", Enum.AvatarAssetType.EmoteAnimation)
		collect()
	end
	showcards()
end

addbutton.Activated:Connect(findemotes)
idbox.FocusLost:Connect(function(enter)
	if enter then
		findemotes()
	end
end)

previous.Activated:Connect(function()
	shelf -= 1
	showcards()
end)

following.Activated:Connect(function()
	if resultpages and query ~= "" and shelf * 6 >= #results and not resultpages.IsFinished then
		if pcall(resultpages.AdvanceToNextPageAsync, resultpages) then
			collect()
		end
	end
	shelf += 1
	showcards()
end)

bundlestab.Activated:Connect(function()
	show("bundles")
end)

settingstab.Activated:Connect(function()
	show("settings")
end)

emotestab.Activated:Connect(function()
	show("emotes")
end)

primarybutton.Activated:Connect(function()
	pick("primary")
end)

secondarybutton.Activated:Connect(function()
	pick("secondary")
end)

close.Activated:Connect(function()
	menu.Enabled = false
	grid:ClearAllChildren()
end)

pressed(bar, function(position)
	local origin = panel.Position
	dragging = function(point)
		local moved = point - position
		panel.Position = origin + UDim2.fromOffset(moved.X, moved.Y)
	end
end)

connect(input.InputChanged, function(key)
	if dragging and (key.UserInputType == Enum.UserInputType.MouseMovement or key.UserInputType == Enum.UserInputType.Touch) then
		dragging(key.Position)
	end
end)

connect(input.InputEnded, function(key)
	if dragging and (key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch) then
		dragging = nil
		save()
	end
end)

local function bind(key)
	local name = key.KeyCode.Name
	local other = waiting.key == "menukey" and config.wheelkey or config.menukey
	if name ~= "Escape" and name ~= "Q" and name ~= "E" and name ~= other then
		config[waiting.key] = name
		save()
		setwheel(config.wheelkey ~= "Period")
	end
	waiting.button.Text = waiting.name .. ": " .. config[waiting.key]
	waiting = nil
end

local function togglemenu()
	menu.Enabled = not menu.Enabled
	if menu.Enabled then
		if gui.Enabled then
			toggle()
		end
		pick(target)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if tab == "bundles" and humanoid and humanoid.RigType ~= Enum.HumanoidRigType.R15 then
			show("settings")
		end
		showcards()
	else
		grid:ClearAllChildren()
	end
end

function toggle()
	select(nil)
	gui.Enabled = not gui.Enabled
	setblur(gui.Enabled and 12 or 0)
	if gui.Enabled then
		menu.Enabled = false
		refresh()
		draw()
		makedoll()
		scale.Scale = 0.7 * config.size
		tween:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Scale = config.size}):Play()
	end
end

local function build()
	page = 1
	equipped()
	draw()
	preload()
	if config.bundle ~= "" or config.fake then
		task.spawn(applybundle)
	end
	local humanoid = player.Character.Humanoid
	if running then
		running:Disconnect()
	end
	running = connect(humanoid.Running, function(speed)
		if speed > 1 then
			stop()
		end
	end)
end

local function pointed()
	local offset = input:GetMouseLocation() - workspace.CurrentCamera.ViewportSize / 2
	if offset.Magnitude < 110 * config.size or offset.Magnitude > 215 * config.size then
		return nil
	end
	local size = 45
	local degrees = (math.deg(math.atan2(offset.Y, offset.X)) + 90 + size / 2) % 360
	local index = math.floor(degrees / size) + 1
	return list[index] and index
end

connect(game:GetService("RunService").RenderStepped, function()
	if config.wheelkey == "Period" then
		setwheel(false)
		local guiservice = game:GetService("GuiService")
		local success, opened = pcall(guiservice.GetEmotesMenuOpen, guiservice)
		if success and opened then
			pcall(guiservice.SetEmotesMenuOpen, guiservice, false)
		end
	end
	if gui.Enabled then
		select(pointed())
		sparkles_update()
	end
end)

if queue and not global.animations_queued then
	global.animations_queued = true
	queue('loadstring(game:HttpGet("' .. link .. '"))()')
end

connect(input.InputBegan, function(key, typing)
	if waiting then
		if key.UserInputType == Enum.UserInputType.Keyboard then
			bind(key)
		end
		return
	end
	if typing then
		return
	end
	if key.KeyCode.Name == config.wheelkey then
		toggle()
	elseif key.KeyCode.Name == config.menukey then
		togglemenu()
	elseif gui.Enabled and (key.KeyCode == Enum.KeyCode.Q or key.KeyCode == Enum.KeyCode.E) then
		select(nil)
		page += key.KeyCode == Enum.KeyCode.E and 1 or -1
		play(clicksound)
		draw()
	elseif gui.Enabled and key.UserInputType == Enum.UserInputType.MouseButton2 then
		local index = pointed()
		if index then
			local name = list[index].name
			config.muted[name] = not config.muted[name] or nil
			save()
			play(clicksound)
			select(nil)
			draw()
		end
	elseif gui.Enabled and key.UserInputType == Enum.UserInputType.MouseButton1 then
		local index = pointed()
		if index then
			play(clicksound)
			dance(list[index])
			toggle()
		end
	end
end)

global.animations_exit = function()
	alive = false
	stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	gui:Destroy()
	menu:Destroy()
	blur:Destroy()
	setwheel(true)
	global.animations_exit = nil
end

local function appearance(humanoid)
	local parts = {humanoid.RigType.Name}
	local success, description = pcall(humanoid.GetAppliedDescription, humanoid)
	if success then
		for _, item in description:GetEquippedEmotes() do
			table.insert(parts, item.Slot .. item.Name)
		end
		table.sort(parts)
	end
	return table.concat(parts, "|")
end

refresh()
setwheel(config.wheelkey ~= "Period")

task.spawn(function()
	for attempt = 1, 20 do
		local success = pcall(startergui.SetCore, startergui, "SendNotification", {
			Title = "Animations Library",
			Text = (reloaded and "Reloaded" or "Loaded") .. " - v" .. scriptversion .. (queue and "" or " (no auto execute)"),
			Duration = 6,
		})
		if success then
			break
		end
		task.wait(0.5)
	end
end)

task.spawn(function()
	local lastcharacter, lastlook
	while alive do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and character:FindFirstChild("HumanoidRootPart") then
			local look = appearance(humanoid)
			if character ~= lastcharacter or look ~= lastlook then
				lastcharacter, lastlook = character, look
				stop()
				if gui.Enabled then
					toggle()
				end
				hovered = nil
				build()
			end
		end
		task.wait(0.5)
	end
end)
