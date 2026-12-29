if not game:IsLoaded() then
	game.Loaded:Wait()
end

local players = game:GetService("Players")
local startergui = game:GetService("StarterGui")
local input = game:GetService("UserInputService")
local tween = game:GetService("TweenService")

local player = players.LocalPlayer
local global = getgenv and getgenv() or _G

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
local page = 1
local turn = 0
local alive = true
local queued = false
local queue = queue_on_teleport or queueonteleport
local link = "https://raw.githubusercontent.com/yaetheris/sprojects_/refs/heads/main/reanim8.lua"

local httpservice = game:GetService("HttpService")
local configfile = "animations_library.json"
local config = {
	primary = {120, 80, 255},
	secondary = {20, 20, 24},
	opacity = 1,
	size = 1,
	menukey = "Comma",
	wheelkey = "Period",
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
		track.Looped = true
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

local function makedoll()
	world:ClearAllChildren()
	local character = player.Character
	character.Archivable = true
	doll = character:Clone()
	for _, object in doll:GetDescendants() do
		if object:IsA("LuaSourceContainer") or object:IsA("Animator") or object:IsA("Sound") or object:IsA("Sparkles") then
			object:Destroy()
		end
	end
	straighten(doll)
	doll.HumanoidRootPart.Anchored = true
	doll.Parent = world
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -10), Vector3.new(0, -0.3, 0))
	local idle = load(doll.Humanoid, idles[doll.Humanoid.RigType])
	if idle then
		idle.Priority = Enum.AnimationPriority.Idle
		idle:Play()
	end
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

	for _, data in emotes[player.Character.Humanoid.RigType] do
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
	if sparkles then
		sparkles:Destroy()
		sparkles = nil
	end
	if seated then
		seated.Sit = false
		seated = nil
	end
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
		local sound = sounds[id]:Clone()
		sound.Parent = player.Character.HumanoidRootPart
		table.insert(playing, sound)
		sound:Play()
		sound.TimePosition = position or 0
		return sound
	end

	local loopsound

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
				loopsound:Stop()
				loopsound:Destroy()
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
	local pages = emotes[player.Character:WaitForChild("Humanoid").RigType]
	page = (page - 1) % #pages + 1
	list = pages[page]
	local dots = {}
	for number = 1, #pages do
		dots[number] = number == page and "●" or "○"
	end
	pagetext.Text = "Q   " .. table.concat(dots, " ") .. "   E"
	local size = 45
	for index = 1, 8 do
		local data = list[index]
		local start = (index - 1) * size - 90 - size / 2
		local canvas = create("CanvasGroup", {Size = UDim2.fromScale(1, 1), Position = center, AnchorPoint = middle, BackgroundTransparency = 1, GroupTransparency = fade(0.45)}, ring)
		for degrees = start + 0.5, start + size - 0.5, 1 do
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
			Text = data and data.name or "",
		}, labels)
		slices[index] = {canvas = canvas, scale = create("UIScale", {}, canvas), label = label, x = x, y = y}
	end
end

menu = create("ScreenGui", {ResetOnSpawn = false, Enabled = false}, gui.Parent)
local panel = create("Frame", {Size = UDim2.fromOffset(320, 450), Position = center, AnchorPoint = middle, BorderSizePixel = 0}, menu)
local panelscale = create("UIScale", {}, panel)
create("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
local border = create("UIStroke", {Thickness = 2}, panel)

local function text(content, y, parent)
	return create("TextLabel", {Size = UDim2.new(1, -30, 0, 20), Position = UDim2.fromOffset(15, y), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Text = content}, parent)
end

local fills = {}
local swatches = {}
local dragging

function refresh()
	accent = color(config.primary)
	dark = color(config.secondary)
	gray = dark:Lerp(Color3.new(1, 1, 1), 0.15)
	view.BackgroundColor3 = dark
	view.BackgroundTransparency = fade(0.2)
	view.ImageTransparency = 1 - config.opacity
	pagetext.TextTransparency = 1 - config.opacity
	title.TextTransparency = 1 - config.opacity
	panel.BackgroundColor3 = dark
	panel.BackgroundTransparency = fade(0.1)
	panelscale.Scale = math.min(1, workspace.CurrentCamera.ViewportSize.Y / 500)
	border.Color = accent
	for _, item in fills do
		item.bar.BackgroundColor3 = accent
		item.bar.Size = UDim2.fromScale((item.get() - item.min) / (item.max - item.min), 1)
		item.label.Text = item.name .. ": " .. math.floor(item.get() * item.shown + 0.5)
	end
	for key, swatch in swatches do
		swatch.BackgroundColor3 = color(config[key])
	end
end

local function slider(name, y, min, max, shown, get, set)
	local label = text(name, y, panel)
	local back = create("TextButton", {Size = UDim2.new(1, -30, 0, 8), Position = UDim2.fromOffset(15, y + 23), BackgroundColor3 = Color3.fromRGB(90, 90, 100), BorderSizePixel = 0, Text = "", AutoButtonColor = false}, panel)
	local bar = create("Frame", {BorderSizePixel = 0}, back)
	local item = {name = name, label = label, back = back, bar = bar, min = min, max = max, shown = shown, get = get, set = set}
	table.insert(fills, item)
	back.InputBegan:Connect(function(key)
		if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
			dragging = item
		end
	end)
end

local function channels(name, key, y)
	text(name, y, panel)
	swatches[key] = create("Frame", {Size = UDim2.fromOffset(40, 16), Position = UDim2.new(1, -55, 0, y + 2)}, panel)
	for index, letter in {"R", "G", "B"} do
		slider(letter, y + 22 + (index - 1) * 36, 0, 255, 1, function()
			return config[key][index]
		end, function(value)
			config[key][index] = math.floor(value + 0.5)
		end)
	end
end

channels("Primary color", "primary", 10)
channels("Secondary color", "secondary", 140)

slider("Opacity %", 272, 0.3, 1, 100, function()
	return config.opacity
end, function(value)
	config.opacity = value
end)

slider("Wheel size %", 312, 0.5, 1.2, 100, function()
	return config.size
end, function(value)
	config.size = value
end)

local waiting

local function keybutton(name, key, y)
	local button = create("TextButton", {Size = UDim2.new(1, -30, 0, 34), Position = UDim2.fromOffset(15, y), BackgroundColor3 = Color3.fromRGB(70, 70, 80), BorderSizePixel = 0, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14, Text = name .. ": " .. config[key]}, panel)
	create("UICorner", {}, button)
	button.Activated:Connect(function()
		button.Text = name .. ": press a key..."
		waiting = {name = name, key = key, button = button}
	end)
end

keybutton("Menu key", "menukey", 362)
keybutton("Wheel key", "wheelkey", 404)

connect(input.InputChanged, function(key)
	if dragging and (key.UserInputType == Enum.UserInputType.MouseMovement or key.UserInputType == Enum.UserInputType.Touch) then
		local amount = math.clamp((key.Position.X - dragging.back.AbsolutePosition.X) / dragging.back.AbsoluteSize.X, 0, 1)
		dragging.set(dragging.min + (dragging.max - dragging.min) * amount)
		refresh()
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
		refresh()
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
	end
end)

connect(player.OnTeleport, function()
	if not queued and queue then
		queued = true
		queue('loadstring(game:HttpGet("' .. link .. '"))()')
	end
end)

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
