--[[
	NOVA CLIENT v1.0  -  "Minecraft-style client" cho Roblox (client-side, chỉ hình ảnh + tối ưu)
	Chạy bằng executor hoặc LocalScript. Người khác KHÔNG thấy hiệu ứng của bạn.

	GUI:
	  • Nút tròn "N"  : ẩn/hiện hub (kéo để di chuyển khi chưa khoá)
	  • Nút 🔓/🔒      : khoá/mở khoá di chuyển TẤT CẢ GUI (hub, nút N, HUD, keystrokes...)
	  • PC: RightShift ẩn/hiện hub, giữ C để zoom
	Tab: Visual | Effect | HUD | Tối ưu | Setting
	Config tự lưu (nếu executor có writefile/readfile).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local Debris = game:GetService("Debris")

local env = (getgenv and getgenv()) or _G
if env.__NOVA_UNLOAD then
	pcall(env.__NOVA_UNLOAD)
end

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled

---------------------------------------------------------------- Utils
local conns, objs, unloadFns = {}, {}, {}
local function bind(c) conns[#conns + 1] = c return c end
local function own(i) objs[#objs + 1] = i return i end
local function kill(i) if i then pcall(i.Destroy, i) end end
local function onUnload(fn) unloadFns[#unloadFns + 1] = fn end

local function new(class, props)
	local i = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else i[k] = v end
	end
	i.Parent = parent
	return i
end

local function corner(i, r) return new("UICorner", { CornerRadius = UDim.new(0, r), Parent = i }) end

local function hex(s, fb)
	local ok, c = pcall(Color3.fromHex, s)
	if ok and typeof(c) == "Color3" then return c end
	return fb or Color3.new(1, 1, 1)
end

---------------------------------------------------------------- Settings store
local S, DEFAULTS, LISTEN, RANGE, OPTS, UIREF = {}, {}, {}, {}, {}, {}
local CFG_FILE = "NovaClient_v1.json"
local canFile = (writefile and readfile and isfile) and true or false
local saveQueued = false
local booting = true

local function def(key, default, cb)
	DEFAULTS[key] = default
	S[key] = default
	LISTEN[key] = cb
end

local function save()
	if not canFile then return end
	local data = {}
	for k in pairs(DEFAULTS) do data[k] = S[k] end
	writefile(CFG_FILE, HttpService:JSONEncode(data))
end

local function queueSave()
	if saveQueued or not canFile then return end
	saveQueued = true
	task.delay(1.5, function()
		saveQueued = false
		pcall(save)
	end)
end

local function loadConfig()
	if not canFile then return end
	local ok, raw = pcall(function()
		if isfile(CFG_FILE) then return readfile(CFG_FILE) end
	end)
	if not ok or not raw then return end
	local ok2, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok2 or type(data) ~= "table" then return end
	for k, v in pairs(data) do
		local d = DEFAULTS[k]
		if d ~= nil then
			if k:sub(1, 4) == "pos_" then
				if type(v) == "table" and type(v[1]) == "number" and type(v[2]) == "number" then S[k] = v end
			elseif type(v) == type(d) then
				if type(v) == "number" and RANGE[k] then v = math.clamp(v, RANGE[k][1], RANGE[k][2]) end
				if type(v) == "string" and OPTS[k] and not table.find(OPTS[k], v) then continue end
				S[k] = v
			end
		end
	end
end

local function addRef(key, fn)
	UIREF[key] = UIREF[key] or {}
	table.insert(UIREF[key], fn)
end

local function set(key, value)
	S[key] = value
	if UIREF[key] then
		for _, fn in ipairs(UIREF[key]) do pcall(fn, value) end
	end
	local cb = LISTEN[key]
	if cb then
		local ok, err = pcall(cb, value)
		if not ok then warn("[Nova] " .. key .. ": " .. tostring(err)) end
	end
	queueSave()
end

---------------------------------------------------------------- Frame task system (1 kết nối RenderStepped)
local tasks, taskList, tasksDirty = {}, {}, true
local fpsSmooth = 60
local function setTask(name, fn)
	tasks[name] = fn
	tasksDirty = true
end

bind(RunService.RenderStepped:Connect(function(dt)
	if dt > 0 then fpsSmooth = fpsSmooth + (1 / dt - fpsSmooth) * 0.08 end
	if tasksDirty then
		taskList = {}
		for _, fn in pairs(tasks) do taskList[#taskList + 1] = fn end
		tasksDirty = false
	end
	for i = 1, #taskList do pcall(taskList[i], dt) end
end))

---------------------------------------------------------------- Runtime refs
local R = {
	orbitParts = {}, orbitCF = {}, orbitPhase = {},
	cubeParts = {}, cubeBoxes = {}, cubeCF = {}, cubeBase = {},
	weather = {},
}
local UI = { lines = {}, keyBoxes = {}, cpsQ = {} }

local folder = own(Instance.new("Folder"))
folder.Name = "CH_World"
folder.Parent = camera

bind(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if workspace.CurrentCamera then
		camera = workspace.CurrentCamera
		folder.Parent = camera
	end
end))

local function isOurs(i)
	return i.Name:sub(1, 3) == "CH_" or i:IsDescendantOf(folder)
end

---------------------------------------------------------------- Theme
local C = {
	bg = Color3.fromRGB(14, 18, 32),
	panel = Color3.fromRGB(24, 30, 52),
	text = Color3.fromRGB(235, 240, 255),
	mute = Color3.fromRGB(140, 152, 185),
	off = Color3.fromRGB(60, 68, 95),
}
local PAL = { "#3C8CFF", "#50FFE6", "#A855F7", "#FF4D8D", "#FF5A4D", "#FFB02E", "#5CFF7A", "#FFFFFF" }
local TINT = { "#FFFFFF", "#BFD9FF", "#FFD9B3", "#D9B3FF", "#B3FFD9", "#FFB3C6", "#9AB8FF", "#FFE680" }

local accentFns = {}
local function accent() return hex(S.accent, Color3.fromRGB(60, 140, 255)) end
local function onAccent(fn) accentFns[#accentFns + 1] = fn fn() end
local function refreshAccent() for _, fn in ipairs(accentFns) do pcall(fn) end end

---------------------------------------------------------------- Notify (khai báo sớm, UI tạo sau)
local toastTok = 0
local function notify(msg)
	if booting or not S.notify or not UI.hubGui then return end
	toastTok += 1
	local tok = toastTok
	kill(UI.toast)
	local t = new("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -40),
		BackgroundColor3 = C.bg,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Text = msg,
		Parent = UI.hubGui,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = t })
	corner(t, 8)
	local st = new("UIStroke", { Thickness = 1.5, Color = accent(), Parent = t })
	UI.toast = t
	TweenService:Create(t, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Position = UDim2.new(0.5, 0, 0, 12) }):Play()
	task.delay(2.3, function()
		if tok == toastTok and t.Parent then
			TweenService:Create(t, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, -40) }):Play()
			Debris:AddItem(t, 0.3)
		end
	end)
end

---------------------------------------------------------------- Màu hiệu ứng
local function fxColor()
	if S.rainbow then
		return Color3.fromHSV((os.clock() * 0.25 * S.rainbow_speed) % 1, 0.75, 1)
	end
	return hex(S.fx_color, Color3.fromRGB(60, 140, 255))
end

local function applyFxColor()
	local c = fxColor()
	for i = 1, #R.orbitParts do R.orbitParts[i].Color = c end
	for i = 1, #R.cubeBoxes do R.cubeBoxes[i].Color3 = c end
	if R.highlight then R.highlight.OutlineColor = c R.highlight.FillColor = c end
	if R.aura then R.aura.Color = ColorSequence.new(c) end
	if R.trail then R.trail.Color = ColorSequence.new(c) end
end

---------------------------------------------------------------- Effect: Orbit / Cubes / Weather
local fxTick
local function updateFxTask()
	local need = #R.orbitParts > 0 or #R.cubeParts > 0 or S.rainbow or R.nameGrad ~= nil or next(R.weather) ~= nil
	setTask("fx", need and fxTick or nil)
end

local function makeCoin()
	local p = new("Part", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.35, 2, 2),
		Material = Enum.Material.Neon,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Massless = true,
		Parent = folder,
	})
	for _, face in ipairs({ Enum.NormalId.Right, Enum.NormalId.Left }) do
		local sg = new("SurfaceGui", {
			Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(100, 100), LightInfluence = 0, Parent = p,
		})
		new("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = S.orbit_symbol,
			TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 225, 190), Parent = sg,
		})
	end
	return p
end

local function buildOrbit()
	for i = 1, #R.orbitParts do kill(R.orbitParts[i]) end
	R.orbitParts, R.orbitCF, R.orbitPhase = {}, {}, {}
	if S.orbit then
		local n = S.orbit_count
		for i = 1, n do
			R.orbitParts[i] = makeCoin()
			R.orbitCF[i] = CFrame.new()
			R.orbitPhase[i] = (i / n) * math.pi * 2
		end
		applyFxColor()
	end
	updateFxTask()
end

local function buildCubes()
	for i = 1, #R.cubeParts do kill(R.cubeParts[i]) end
	R.cubeParts, R.cubeBoxes, R.cubeCF, R.cubeBase = {}, {}, {}, {}
	if S.cubes then
		local range = S.cube_range
		for i = 1, S.cube_count do
			local s = 2 + math.random() * 3
			local p = new("Part", {
				Size = Vector3.new(s, s, s), Transparency = 1, Anchored = true,
				CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = folder,
			})
			R.cubeBoxes[i] = new("SelectionBox", { Adornee = p, LineThickness = 0.04, SurfaceTransparency = 1, Parent = p })
			R.cubeParts[i] = p
			R.cubeCF[i] = CFrame.new()
			R.cubeBase[i] = Vector3.new((math.random() - 0.5) * 2 * range, 3 + math.random() * range * 0.6, (math.random() - 0.5) * 2 * range)
		end
		applyFxColor()
	end
	updateFxTask()
end

local function buildWeather(kind)
	local w = R.weather[kind]
	if w then kill(w.part) R.weather[kind] = nil end
	if S["w_" .. kind] then
		local part = new("Part", {
			Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			CastShadow = false, Parent = folder,
		})
		local e = new("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/sparkles_main.dds", Name = "CH_" .. kind, Parent = part,
		})
		local offset
		if kind == "snow" then
			part.Size = Vector3.new(70, 1, 70)
			offset = Vector3.new(0, 30, 0)
			e.EmissionDirection = Enum.NormalId.Bottom
			e.SpreadAngle = Vector2.new(8, 8)
			e.Lifetime = NumberRange.new(5, 7)
			e.Speed = NumberRange.new(8, 12)
			e.Size = NumberSequence.new(0.3)
			e.Transparency = NumberSequence.new(0.1)
			e.LightEmission = 0.4
			e.Color = ColorSequence.new(Color3.new(1, 1, 1))
			e.RotSpeed = NumberRange.new(-40, 40)
			e.Rate = S.w_snow_rate
		else
			part.Size = Vector3.new(50, 20, 50)
			offset = Vector3.new(0, 4, 0)
			e.EmissionDirection = Enum.NormalId.Top
			e.SpreadAngle = Vector2.new(180, 180)
			e.Lifetime = NumberRange.new(6, 10)
			e.Speed = NumberRange.new(0.3, 1.5)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) })
			e.LightEmission = 1
			e.Color = ColorSequence.new(Color3.fromRGB(80, 255, 230))
			e.Rate = S.w_dust_rate
		end
		R.weather[kind] = { part = part, emitter = e, offset = offset }
	end
	updateFxTask()
end

local fxT, rbAcc, cubeCenter = 0, 0, nil
fxTick = function(dt)
	fxT += dt
	local root = R.root
	if root and root.Parent then
		local o = root.Position
		local no = #R.orbitParts
		if no > 0 then
			local rad, spd, h = S.orbit_radius, S.orbit_speed, S.orbit_height
			for i = 1, no do
				local a = fxT * spd + R.orbitPhase[i]
				R.orbitCF[i] = CFrame.new(o.X + math.cos(a) * rad, o.Y + h + math.sin(fxT * 1.5 + i) * 0.6, o.Z + math.sin(a) * rad)
					* CFrame.Angles(0, fxT * 3 + i, math.rad(15))
			end
			workspace:BulkMoveTo(R.orbitParts, R.orbitCF, Enum.BulkMoveMode.FireCFrameChanged)
		end
		local nc = #R.cubeParts
		if nc > 0 then
			cubeCenter = cubeCenter and cubeCenter:Lerp(o, math.min(1, dt * 3)) or o
			for k = 1, nc do
				local pos = cubeCenter + R.cubeBase[k] + Vector3.new(0, math.sin(fxT * 0.5 + k) * 1.5, 0)
				R.cubeCF[k] = CFrame.new(pos) * CFrame.Angles(fxT * 0.3 + k, fxT * 0.2, 0)
			end
			workspace:BulkMoveTo(R.cubeParts, R.cubeCF, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	if S.rainbow then
		rbAcc += dt
		if rbAcc >= 0.05 then rbAcc = 0 applyFxColor() end
	end
	if R.nameGrad then R.nameGrad.Rotation = (fxT * 60) % 360 end
	if next(R.weather) ~= nil then
		local cp = camera.CFrame.Position
		for _, w in pairs(R.weather) do w.part.CFrame = CFrame.new(cp + w.offset) end
	end
end

---------------------------------------------------------------- Effect: Nhân vật (outline, aura, trail, nametag, jump ring)
local function buildOutline()
	kill(R.highlight) R.highlight = nil
	if not (S.outline and R.char) then return end
	R.highlight = new("Highlight", {
		Name = "CH_HL", FillTransparency = 1 - S.outline_fill, OutlineTransparency = 0,
		DepthMode = Enum.HighlightDepthMode.Occluded, Adornee = R.char, Parent = folder,
	})
	applyFxColor()
end

local function buildAura()
	kill(R.aura) R.aura = nil
	if not (S.aura and R.root) then return end
	R.aura = new("ParticleEmitter", {
		Name = "CH_Aura", Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180),
		Rate = S.aura_rate, Parent = R.root,
	})
	applyFxColor()
end

local function buildTrail()
	kill(R.trail) kill(R.trailA0) kill(R.trailA1)
	R.trail, R.trailA0, R.trailA1 = nil, nil, nil
	if not (S.trail and R.root) then return end
	R.trailA0 = new("Attachment", { Name = "CH_A0", Position = Vector3.new(0, 1.5, 0), Parent = R.root })
	R.trailA1 = new("Attachment", { Name = "CH_A1", Position = Vector3.new(0, -1.5, 0), Parent = R.root })
	R.trail = new("Trail", {
		Name = "CH_Trail", Attachment0 = R.trailA0, Attachment1 = R.trailA1, Lifetime = 0.6, LightEmission = 1,
		MinLength = 0.1, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		Parent = R.root,
	})
	applyFxColor()
end

local function buildNametag()
	kill(R.nameGui) R.nameGui, R.nameGrad = nil, nil
	if R.hum then
		if S.nametag then
			R.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			R.nameHidden = true
		elseif R.nameHidden then
			R.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			R.nameHidden = false
		end
	end
	if S.nametag and R.head then
		R.nameGui = new("BillboardGui", {
			Name = "CH_Name", Adornee = R.head, Size = UDim2.fromOffset(200, 34),
			StudsOffset = Vector3.new(0, 2.6, 0), AlwaysOnTop = true, Parent = R.head,
		})
		local lbl = new("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = player.DisplayName,
			Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.4, Parent = R.nameGui,
		})
		R.nameGrad = new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, accent()), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 230)),
				ColorSequenceKeypoint.new(1, accent()),
			}), Parent = lbl,
		})
	end
	updateFxTask()
end

local lastRing = 0
local function spawnRing(small)
	if not (R.root and S.jumpring) then return end
	local now = os.clock()
	if now - lastRing < 0.25 then return end
	lastRing = now
	local hip = R.hum and R.hum.HipHeight or 2
	local pos = R.root.Position
	local y = pos.Y - (R.root.Size.Y / 2 + hip) + 0.2
	local p = new("Part", {
		Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2, 2), Material = Enum.Material.Neon, Color = fxColor(),
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 0.2,
		CFrame = CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, 0, math.pi / 2), Parent = folder,
	})
	local d = small and 8 or 12
	TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.2, d, d), Transparency = 1 }):Play()
	Debris:AddItem(p, 0.6)
end

local function buildJump()
	if R.jumpConn then R.jumpConn:Disconnect() R.jumpConn = nil end
	if not (S.jumpring and R.hum) then return end
	R.jumpConn = R.hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then spawnRing(false)
		elseif new == Enum.HumanoidStateType.Landed then spawnRing(true) end
	end)
end
onUnload(function() if R.jumpConn then R.jumpConn:Disconnect() end end)

local function bindChar(c)
	R.char = c
	R.root = c:WaitForChild("HumanoidRootPart", 10)
	R.hum = c:WaitForChild("Humanoid", 10)
	R.head = c:WaitForChild("Head", 10)
	if R.char ~= c or not R.root then return end
	buildOutline() buildAura() buildTrail() buildNametag() buildJump()
end
onUnload(function()
	if R.hum and R.nameHidden then pcall(function() R.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer end) end
end)

---------------------------------------------------------------- Visual: Lighting / Sky / Post
local origLight, origAtmo = {}, nil
local lightAcc = 0
local lightTick

local function applyLighting()
	local want = {}
	if S.night then
		want.ClockTime = 0
		want.Ambient = Color3.fromRGB(25, 45, 110)
		want.OutdoorAmbient = Color3.fromRGB(25, 45, 110)
	end
	if S.time_on then want.ClockTime = S.clock end
	if S.fullbright then
		want.Brightness = 2.5
		want.Ambient = Color3.fromRGB(190, 190, 190)
		want.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
	end
	if S.exposure ~= 0 then
		want.ExposureCompensation = (origLight.ExposureCompensation or Lighting.ExposureCompensation) + S.exposure
	end
	if S.noshadow then want.GlobalShadows = false end
	if S.nofog then want.FogEnd = 1e6 end

	for p, v in pairs(want) do
		if origLight[p] == nil then origLight[p] = Lighting[p] end
		if Lighting[p] ~= v then Lighting[p] = v end
	end
	for p, o in pairs(origLight) do
		if want[p] == nil then
			Lighting[p] = o
			origLight[p] = nil
		end
	end

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if S.nofog and atmo then
		if not origAtmo then origAtmo = { atmo, atmo.Density, atmo.Haze } end
		atmo.Density = 0
		atmo.Haze = 0
	elseif not S.nofog and origAtmo then
		local a = origAtmo[1]
		if a and a.Parent then a.Density = origAtmo[2] a.Haze = origAtmo[3] end
		origAtmo = nil
	end
	setTask("light", (next(origLight) ~= nil or origAtmo) and lightTick or nil)
end
lightTick = function(dt)
	lightAcc += dt
	if lightAcc > 0.3 then lightAcc = 0 applyLighting() end
end
onUnload(function()
	for p, o in pairs(origLight) do pcall(function() Lighting[p] = o end) end
	if origAtmo and origAtmo[1] and origAtmo[1].Parent then
		origAtmo[1].Density = origAtmo[2] origAtmo[1].Haze = origAtmo[3]
	end
end)

local skyInst, removedSkies = nil, {}
local function applySky()
	if S.night then
		if not skyInst then
			for _, v in ipairs(Lighting:GetChildren()) do
				if v:IsA("Sky") then removedSkies[#removedSkies + 1] = v v.Parent = nil end
			end
			skyInst = Instance.new("Sky")
			skyInst.Name = "CH_Sky"
			for _, f in ipairs({ "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }) do skyInst[f] = "" end
			skyInst.CelestialBodiesShown = false
			skyInst.Parent = Lighting
		end
		skyInst.StarCount = S.stars
	elseif skyInst then
		kill(skyInst) skyInst = nil
		for _, s in ipairs(removedSkies) do s.Parent = Lighting end
		removedSkies = {}
	end
	applyLighting()
end
onUnload(function()
	kill(skyInst)
	for _, s in ipairs(removedSkies) do pcall(function() s.Parent = Lighting end) end
end)

local ccFx = own(new("ColorCorrectionEffect", { Name = "CH_CC", Enabled = false, Parent = Lighting }))
local bloomFx = own(new("BloomEffect", { Name = "CH_Bloom", Enabled = false, Parent = Lighting }))
local raysFx = own(new("SunRaysEffect", { Name = "CH_Rays", Enabled = false, Parent = Lighting }))

local function applyPost()
	ccFx.Brightness = S.cc_brightness
	ccFx.Contrast = S.cc_contrast
	ccFx.Saturation = S.cc_saturation
	ccFx.TintColor = hex(S.tint)
	ccFx.Enabled = S.cc_brightness ~= 0 or S.cc_contrast ~= 0 or S.cc_saturation ~= 0 or S.tint ~= TINT[1]
	bloomFx.Enabled = S.bloom_on
	bloomFx.Intensity = S.bloom_int
	bloomFx.Size = S.bloom_size
	bloomFx.Threshold = 1
	raysFx.Enabled = S.rays_on
	raysFx.Intensity = S.rays_int
	raysFx.Spread = 1
end

---------------------------------------------------------------- Visual: FOV / Zoom
local fovBase, fovCur
local zoomHeld, zoomToggled = false, false
local function zoomActive() return zoomHeld or zoomToggled end

local function fovTick(dt)
	local target
	if zoomActive() then target = S.zoom_fov elseif S.fov_on then target = S.fov else target = fovBase end
	fovCur = fovCur + (target - fovCur) * math.min(1, dt * 12)
	camera.FieldOfView = fovCur
	if not zoomActive() and not S.fov_on and math.abs(fovCur - fovBase) < 0.05 then
		camera.FieldOfView = fovBase
		setTask("fov", nil)
	end
end
local function updateFov()
	if S.fov_on or zoomActive() then
		if not tasks.fov then
			fovBase = camera.FieldOfView
			fovCur = fovBase
		end
		setTask("fov", fovTick)
	end
end
onUnload(function() if fovBase and camera then camera.FieldOfView = fovBase end end)

---------------------------------------------------------------- Tối ưu: sweepers (chia nhỏ, không lag)
local function makeSweeper(rootInst, applyFn, restoreFn)
	local backup = setmetatable({}, { __mode = "k" })
	local token, conn = 0, nil
	local function one(i)
		if backup[i] then return end
		local b = applyFn(i)
		if b then backup[i] = b end
	end
	local function setter(on)
		token += 1
		local tok = token
		if conn then conn:Disconnect() conn = nil end
		if on then
			conn = rootInst.DescendantAdded:Connect(function(i)
				task.defer(function() if tok == token then pcall(one, i) end end)
			end)
			task.spawn(function()
				local list = rootInst:GetDescendants()
				for idx = 1, #list do
					if tok ~= token then return end
					pcall(one, list[idx])
					if idx % 300 == 0 then task.wait() end
				end
			end)
		else
			task.spawn(function()
				local n = 0
				for inst, b in pairs(backup) do
					if tok ~= token then return end
					if inst.Parent then pcall(restoreFn, inst, b) end
					backup[inst] = nil
					n += 1
					if n % 300 == 0 then task.wait() end
				end
			end)
		end
	end
	local function cleanup()
		token += 1
		if conn then conn:Disconnect() conn = nil end
		for inst, b in pairs(backup) do
			if inst.Parent then pcall(restoreFn, inst, b) end
		end
	end
	return setter, cleanup
end

local FXSET = { ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true }

local setPotato, cleanPotato = makeSweeper(workspace, function(i)
	if i:IsA("BasePart") then
		if i:IsA("Terrain") or i.Material == Enum.Material.Neon or isOurs(i) then return end
		if player.Character and i:IsDescendantOf(player.Character) then return end
		local b = { Material = i.Material, Reflectance = i.Reflectance, CastShadow = i.CastShadow }
		i.Material = Enum.Material.SmoothPlastic
		i.Reflectance = 0
		i.CastShadow = false
		return b
	elseif i:IsA("Decal") or i:IsA("Texture") then
		if isOurs(i) then return end
		local b = { Transparency = i.Transparency }
		i.Transparency = 1
		return b
	end
end, function(i, b) for k, v in pairs(b) do i[k] = v end end)

local setParticles, cleanParticles = makeSweeper(workspace, function(i)
	if FXSET[i.ClassName] and not isOurs(i) then
		local b = { Enabled = i.Enabled }
		i.Enabled = false
		return b
	end
end, function(i, b) i.Enabled = b.Enabled end)

local setPostSweep, cleanPostSweep = makeSweeper(Lighting, function(i)
	if i:IsA("PostEffect") and not isOurs(i) then
		local b = { Enabled = i.Enabled }
		i.Enabled = false
		return b
	end
end, function(i, b) i.Enabled = b.Enabled end)

onUnload(cleanPotato) onUnload(cleanParticles) onUnload(cleanPostSweep)

-- Terrain nhẹ
local terrainBackup
local function getDeco(t)
	if gethiddenproperty then
		local ok, v = pcall(gethiddenproperty, t, "Decoration")
		if ok and v ~= nil then return v end
	end
	local ok, v = pcall(function() return t.Decoration end)
	if ok then return v end
end
local function setDeco(t, v)
	if sethiddenproperty and pcall(sethiddenproperty, t, "Decoration", v) then return end
	pcall(function() t.Decoration = v end)
end
local function setTerrain(on)
	local t = workspace:FindFirstChildOfClass("Terrain")
	if not t then return end
	if on then
		if not terrainBackup then
			terrainBackup = { WaterWaveSize = t.WaterWaveSize, WaterWaveSpeed = t.WaterWaveSpeed, WaterReflectance = t.WaterReflectance, Decoration = getDeco(t) }
		end
		t.WaterWaveSize = 0 t.WaterWaveSpeed = 0 t.WaterReflectance = 0
		setDeco(t, false)
	elseif terrainBackup then
		t.WaterWaveSize = terrainBackup.WaterWaveSize
		t.WaterWaveSpeed = terrainBackup.WaterWaveSpeed
		t.WaterReflectance = terrainBackup.WaterReflectance
		if terrainBackup.Decoration ~= nil then setDeco(t, terrainBackup.Decoration) end
		terrainBackup = nil
	end
end
onUnload(function() setTerrain(false) end)

-- Quality level
local origQuality
local function qualityEnum(n)
	for _, e in ipairs(Enum.QualityLevel:GetEnumItems()) do
		if e.Value == n then return e end
	end
end
local function applyQuality()
	pcall(function()
		local r = settings().Rendering
		if S.quality_on then
			if origQuality == nil then origQuality = r.QualityLevel end
			local e = qualityEnum(S.quality)
			if e then r.QualityLevel = e end
		elseif origQuality ~= nil then
			r.QualityLevel = origQuality
			origQuality = nil
		end
	end)
end
onUnload(function()
	if origQuality ~= nil then pcall(function() settings().Rendering.QualityLevel = origQuality end) end
end)

-- FPS cap
local capChanged = false
local function applyFpsCap(v)
	if not setfpscap then
		if v ~= "Off" then notify("Executor không hỗ trợ setfpscap") end
		return
	end
	if v == "Off" then
		if capChanged then pcall(setfpscap, 60) capChanged = false end
		return
	end
	capChanged = true
	pcall(setfpscap, v == "Max" and 0 or tonumber(v))
end
onUnload(function() if capChanged and setfpscap then pcall(setfpscap, 60) end end)

-- Auto boost
local lowFor, boosted, warm = 0, false, 0
setTask("auto", function(dt)
	warm += dt
	if warm < 12 or not S.autoboost or boosted then lowFor = 0 return end
	if fpsSmooth < S.autoboost_fps then lowFor += dt else lowFor = math.max(0, lowFor - dt) end
	if lowFor > 4 then
		boosted = true
		set("noparticles", true) set("noshadow", true) set("nopost", true)
		notify("Auto-boost: đã giảm hiệu ứng (FPS thấp)")
	end
end)

---------------------------------------------------------------- GUI helpers
local function guiParent()
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	local ok = pcall(function()
		local f = Instance.new("Folder")
		f.Parent = game:GetService("CoreGui")
		f:Destroy()
	end)
	if ok then return game:GetService("CoreGui") end
	return player:WaitForChild("PlayerGui")
end

local function makeGui(name, order)
	local g = own(Instance.new("ScreenGui"))
	g.Name = name
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = order
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = guiParent()
	return g
end

local function posOf(key, dx, dy)
	local p = S[key]
	if type(p) == "table" then return UDim2.fromOffset(p[1], p[2]) end
	return UDim2.fromOffset(dx, dy)
end

-- Kéo thả (tôn trọng nút khoá). onTap: gọi khi chạm/nhấn mà không kéo.
local function makeDraggable(frame, handle, posKey, onTap)
	local dragging, moved, startIn, startPos = false, false, nil, nil
	local function scale()
		local u = frame:FindFirstChildOfClass("UIScale")
		return u and u.Scale or 1
	end
	bind(handle.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
		dragging, moved = true, false
		startIn, startPos = input.Position, frame.Position
		local ch
		ch = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				ch:Disconnect()
				if dragging then
					dragging = false
					if moved then
						if posKey then
							S[posKey] = { frame.Position.X.Offset, frame.Position.Y.Offset }
							queueSave()
						end
					elseif onTap then
						onTap()
					end
				end
			end
		end)
	end))
	bind(UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
		local d = input.Position - startIn
		if not moved and d.Magnitude < 6 then return end
		if S.lock then return end
		moved = true
		local sc = scale()
		local vp = camera.ViewportSize
		local ab = frame.AbsoluteSize
		local x = math.clamp(startPos.X.Offset + d.X / sc, 0, math.max(0, (vp.X - ab.X) / sc))
		local y = math.clamp(startPos.Y.Offset + d.Y / sc, 0, math.max(0, (vp.Y - ab.Y) / sc))
		frame.Position = UDim2.fromOffset(x, y)
	end))
end

---------------------------------------------------------------- HUD (overlay)
local STAT_ORDER = { "fps", "ping", "cps", "coords", "speed", "time", "ram" }

local function getPing()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and v then return math.floor(v + 0.5) end
	return math.floor(player:GetNetworkPing() * 1000 + 0.5)
end

local hudAcc = 0
local function hudTick(dt)
	hudAcc += dt
	if hudAcc < 0.25 then return end
	hudAcc = 0
	local L = UI.lines
	if S.hud_fps then
		local f = math.floor(fpsSmooth + 0.5)
		L.fps.Text = "FPS: " .. f
		L.fps.TextColor3 = f >= 50 and Color3.fromRGB(120, 255, 140) or (f >= 30 and Color3.fromRGB(255, 220, 100) or Color3.fromRGB(255, 100, 100))
	end
	if S.hud_ping then L.ping.Text = "Ping: " .. getPing() .. " ms" end
	if S.hud_cps then
		local now, q = os.clock(), UI.cpsQ
		while q[1] and now - q[1] > 1 do table.remove(q, 1) end
		L.cps.Text = "CPS: " .. #q
	end
	local root = R.root
	if S.hud_coords then
		if root and root.Parent then
			local p = root.Position
			L.coords.Text = string.format("XYZ: %d, %d, %d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(p.Z + 0.5))
		end
	end
	if S.hud_speed then
		if root and root.Parent then
			local v = root.AssemblyLinearVelocity
			L.speed.Text = string.format("Speed: %.1f", Vector3.new(v.X, 0, v.Z).Magnitude)
		end
	end
	if S.hud_time then L.time.Text = os.date("%H:%M:%S") end
	if S.hud_ram then
		local ok, mb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
		L.ram.Text = "RAM: " .. (ok and math.floor(mb + 0.5) or "?") .. " MB"
	end
end

local function keysTick()
	local down = { W = false, A = false, S = false, D = false, SP = false }
	local hum = R.hum
	if hum and hum.Parent then
		local md = hum.MoveDirection
		if md.Magnitude > 0.1 then
			local cf = camera.CFrame
			local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
			if look.Magnitude > 0.01 then look = look.Unit end
			if right.Magnitude > 0.01 then right = right.Unit end
			local f, r = md:Dot(look), md:Dot(right)
			down.W, down.S = f > 0.35, f < -0.35
			down.D, down.A = r > 0.35, r < -0.35
		end
		local st = hum:GetState()
		down.SP = st == Enum.HumanoidStateType.Jumping or st == Enum.HumanoidStateType.Freefall
	end
	for k, box in pairs(UI.keyBoxes) do
		local d = down[k]
		if box.on ~= d then
			box.on = d
			box.frame.BackgroundColor3 = d and accent() or Color3.new(0, 0, 0)
			box.frame.BackgroundTransparency = d and 0.1 or 0.45
		end
	end
end

local function applyHud()
	if not UI.stats then return end
	local any = false
	for _, k in ipairs(STAT_ORDER) do
		local on = S["hud_" .. k]
		UI.lines[k].Visible = on
		any = any or on
	end
	UI.stats.Visible = any
	UI.stats.BackgroundTransparency = S.hud_alpha
	UI.statsScale.Scale = S.hud_scale
	UI.keys.Visible = S.keys
	UI.keysScale.Scale = S.hud_scale
	setTask("hud", any and hudTick or nil)
	setTask("keys", S.keys and keysTick or nil)
end

local function applyVignette()
	if not UI.vigRoot then return end
	UI.vigRoot.Visible = S.vignette
	local seq = NumberSequence.new(1 - S.vig_int, 1)
	for name, v in pairs(UI.vig) do
		v.grad.Transparency = seq
		if name == "top" or name == "bottom" then
			v.frame.Size = UDim2.new(1, 0, S.vig_size, 0)
		else
			v.frame.Size = UDim2.new(S.vig_size, 0, 1, 0)
		end
	end
end

local function applyCrosshair()
	if not UI.cross then return end
	for _, c in ipairs(UI.cross:GetChildren()) do c:Destroy() end
	UI.cross.Visible = S.cross
	if not S.cross then return end
	local col = hex(S.cross_color)
	local sz, gap, th, style = S.cross_size, S.cross_gap, 2, S.cross_style
	local function bar(w, h, x, y)
		local b = new("Frame", {
			Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, x, 0.5, y), BackgroundColor3 = col, BorderSizePixel = 0, Parent = UI.cross,
		})
		new("UIStroke", { Thickness = 1, Parent = b })
		return b
	end
	if style == "Plus" or style == "Plus+Dot" then
		bar(th, sz, 0, -(gap + sz / 2)) bar(th, sz, 0, gap + sz / 2)
		bar(sz, th, -(gap + sz / 2), 0) bar(sz, th, gap + sz / 2, 0)
	end
	if style == "Dot" or style == "Plus+Dot" then corner(bar(4, 4, 0, 0), 2) end
	if style == "Circle" then
		local c = new("Frame", {
			Size = UDim2.fromOffset(sz * 2, sz * 2), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = UI.cross,
		})
		corner(c, sz)
		new("UIStroke", { Thickness = 2, Color = col, Parent = c })
	end
end

local function applyZoomBtn()
	if UI.zoomBtn then UI.zoomBtn.Visible = S.zoom_btn end
	if not S.zoom_btn then zoomToggled = false updateFov() end
end

local function buildOverlay()
	local g = makeGui("NovaClientOverlay", 5)
	UI.overlay = g
	local vp = camera.ViewportSize

	-- Vignette
	UI.vigRoot = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = g })
	UI.vig = {}
	local sides = {
		top = { rot = 90, anchor = Vector2.new(0, 0), pos = UDim2.new(0, 0, 0, 0) },
		bottom = { rot = 270, anchor = Vector2.new(0, 1), pos = UDim2.new(0, 0, 1, 0) },
		left = { rot = 0, anchor = Vector2.new(0, 0), pos = UDim2.new(0, 0, 0, 0) },
		right = { rot = 180, anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 0) },
	}
	for name, s in pairs(sides) do
		local f = new("Frame", {
			Size = UDim2.fromScale(1, 0.25), AnchorPoint = s.anchor, Position = s.pos,
			BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = UI.vigRoot,
		})
		UI.vig[name] = { frame = f, grad = new("UIGradient", { Rotation = s.rot, Parent = f }) }
	end

	-- Crosshair
	UI.cross = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = g })

	-- Stats panel
	local sp = new("Frame", {
		Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, Position = posOf("pos_stats", 86, 8),
		BackgroundColor3 = Color3.new(0, 0, 0), Active = true, Parent = g,
	})
	corner(sp, 6)
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sp })
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), Parent = sp,
	})
	UI.statsScale = new("UIScale", { Parent = sp })
	for i, k in ipairs(STAT_ORDER) do
		UI.lines[k] = new("TextLabel", {
			LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1,
			Text = k, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium, TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5, Visible = false, Parent = sp,
		})
	end
	UI.stats = sp
	makeDraggable(sp, sp, "pos_stats")

	-- Keystrokes
	local kf = new("Frame", {
		Size = UDim2.fromOffset(122, 110), Position = posOf("pos_keys", 10, math.floor(vp.Y * 0.35)),
		BackgroundTransparency = 1, Active = true, Parent = g,
	})
	UI.keysScale = new("UIScale", { Parent = kf })
	local function keyBox(id, text, x, y, w, h)
		local f = new("Frame", {
			Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = kf,
		})
		corner(f, 6)
		new("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold, TextSize = 14, Parent = f,
		})
		UI.keyBoxes[id] = { frame = f }
	end
	keyBox("W", "W", 42, 0, 38, 38)
	keyBox("A", "A", 0, 42, 38, 38)
	keyBox("S", "S", 42, 42, 38, 38)
	keyBox("D", "D", 84, 42, 38, 38)
	keyBox("SP", "JUMP", 0, 84, 122, 26)
	UI.keys = kf
	makeDraggable(kf, kf, "pos_keys")
	onAccent(function() for _, b in pairs(UI.keyBoxes) do b.on = nil end end)

	-- Nút zoom trên màn hình
	local zb = new("TextButton", {
		Size = UDim2.fromOffset(44, 44), Position = posOf("pos_zoom", math.floor(vp.X - 70), math.floor(vp.Y * 0.45)),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Text = "🔍", TextSize = 22,
		AutoButtonColor = false, Visible = false, Parent = g,
	})
	corner(zb, 22)
	UI.zoomStroke = new("UIStroke", { Thickness = 2, Color = C.off, Parent = zb })
	new("UIScale", { Parent = zb })
	UI.zoomBtn = zb
	makeDraggable(zb, zb, "pos_zoom", function()
		zoomToggled = not zoomToggled
		UI.zoomStroke.Color = zoomToggled and accent() or C.off
		updateFov()
	end)
end

---------------------------------------------------------------- Khai báo tính năng (tab / item)
local Tabs = {}
local function tab(name) local t = { name = name, items = {} } Tabs[#Tabs + 1] = t return t end
local function add(t, it) t.items[#t.items + 1] = it end
local function header(t, text) add(t, { type = "header", text = text }) end
local function toggle(t, key, label, default, cb)
	def(key, default, cb) add(t, { type = "toggle", key = key, label = label })
end
local function slider(t, key, label, min, max, default, step, cb, suffix)
	def(key, default, cb) RANGE[key] = { min, max }
	add(t, { type = "slider", key = key, label = label, min = min, max = max, step = step, suffix = suffix or "" })
end
local function choice(t, key, label, opts, default, cb)
	def(key, default, cb) OPTS[key] = opts
	add(t, { type = "choice", key = key, label = label, opts = opts })
end
local function palette(t, key, label, colors, default, cb)
	def(key, default, cb) OPTS[key] = colors
	add(t, { type = "palette", key = key, label = label, colors = colors })
end
local function button(t, label, cb) add(t, { type = "button", label = label, cb = cb }) end

-- Hệ thống
def("accent", PAL[1], function() refreshAccent() end)
def("pos_hub", false) def("pos_fab", false) def("pos_stats", false) def("pos_keys", false) def("pos_zoom", false)

--=== TAB VISUAL
local tV = tab("Visual")
header(tV, "ÁNH SÁNG")
toggle(tV, "fullbright", "Fullbright (sáng tối đa)", false, applyLighting)
slider(tV, "exposure", "Phơi sáng", -3, 3, 0, 0.1, applyLighting)
slider(tV, "cc_brightness", "Độ sáng (màn hình)", -0.5, 0.5, 0, 0.02, applyPost)
slider(tV, "cc_contrast", "Tương phản", -0.5, 0.5, 0, 0.02, applyPost)
slider(tV, "cc_saturation", "Độ bão hoà màu", -1, 1, 0, 0.05, applyPost)
palette(tV, "tint", "Màu phủ (tint)", TINT, TINT[1], applyPost)
header(tV, "BẦU TRỜI & THỜI GIAN")
toggle(tV, "night", "Đêm sao (night sky)", false, applySky)
slider(tV, "stars", "Số lượng sao", 0, 5000, 2500, 100, applySky)
toggle(tV, "time_on", "Đổi giờ trong ngày", false, applyLighting)
slider(tV, "clock", "Giờ", 0, 24, 14, 0.25, applyLighting)
toggle(tV, "nofog", "Xoá sương mù", false, applyLighting)
header(tV, "HẬU KỲ")
toggle(tV, "bloom_on", "Bloom (phát sáng)", false, applyPost)
slider(tV, "bloom_int", "Bloom - cường độ", 0, 3, 0.8, 0.1, applyPost)
slider(tV, "bloom_size", "Bloom - kích thước", 0, 56, 24, 1, applyPost)
toggle(tV, "rays_on", "Tia nắng (sun rays)", false, applyPost)
slider(tV, "rays_int", "Tia nắng - cường độ", 0, 1, 0.25, 0.05, applyPost)
toggle(tV, "vignette", "Vignette (tối viền)", false, applyVignette)
slider(tV, "vig_int", "Vignette - độ đậm", 0.1, 1, 0.6, 0.05, applyVignette)
slider(tV, "vig_size", "Vignette - độ rộng", 0.1, 0.5, 0.25, 0.01, applyVignette)
header(tV, "CAMERA")
toggle(tV, "fov_on", "FOV tuỳ chỉnh", false, updateFov)
slider(tV, "fov", "FOV", 30, 120, 70, 1, updateFov)
slider(tV, "zoom_fov", "Zoom FOV (nhỏ = zoom sâu)", 10, 60, 25, 1, updateFov)
toggle(tV, "zoom_btn", "Nút Zoom trên màn hình (PC: giữ C)", false, applyZoomBtn)

--=== TAB EFFECT
local tE = tab("Effect")
palette(tE, "fx_color", "Màu hiệu ứng", PAL, PAL[1], applyFxColor)
toggle(tE, "rainbow", "Rainbow (đổi màu liên tục)", false, function() applyFxColor() updateFxTask() end)
slider(tE, "rainbow_speed", "Tốc độ rainbow", 0.2, 4, 1, 0.1)
header(tE, "VẬT PHẨM QUAY QUANH")
toggle(tE, "orbit", "Bật coin quay quanh người", false, buildOrbit)
slider(tE, "orbit_count", "Số lượng", 1, 12, 5, 1, buildOrbit)
choice(tE, "orbit_symbol", "Biểu tượng", { "Ξ", "★", "♥", "$", "◆", "☻" }, "Ξ", buildOrbit)
slider(tE, "orbit_radius", "Bán kính", 3, 15, 6, 0.5)
slider(tE, "orbit_speed", "Tốc độ quay", -4, 4, 0.9, 0.1)
slider(tE, "orbit_height", "Độ cao", -2, 5, 0.5, 0.25)
header(tE, "NHÂN VẬT")
toggle(tE, "outline", "Viền neon (outline)", false, buildOutline)
slider(tE, "outline_fill", "Tô màu thân", 0, 1, 0, 0.05, function() if R.highlight then R.highlight.FillTransparency = 1 - S.outline_fill end end)
toggle(tE, "aura", "Aura hạt sáng", false, buildAura)
slider(tE, "aura_rate", "Aura - mật độ", 1, 80, 20, 1, function(v) if R.aura then R.aura.Rate = v end end)
toggle(tE, "trail", "Vệt đuôi (trail)", false, buildTrail)
toggle(tE, "jumpring", "Sóng khi nhảy / tiếp đất", false, buildJump)
toggle(tE, "nametag", "Name tag gradient (ẩn tên mặc định)", false, buildNametag)
header(tE, "KHÔNG GIAN")
toggle(tE, "cubes", "Khối wireframe lơ lửng", false, buildCubes)
slider(tE, "cube_count", "Số khối", 1, 20, 6, 1, buildCubes)
slider(tE, "cube_range", "Phạm vi", 15, 80, 35, 1, buildCubes)
toggle(tE, "w_snow", "Tuyết rơi", false, function() buildWeather("snow") end)
slider(tE, "w_snow_rate", "Tuyết - mật độ", 10, 200, 60, 5, function(v) local w = R.weather.snow if w then w.emitter.Rate = v end end)
toggle(tE, "w_dust", "Hạt sáng bay (fireflies)", false, function() buildWeather("dust") end)
slider(tE, "w_dust_rate", "Hạt sáng - mật độ", 5, 80, 25, 1, function(v) local w = R.weather.dust if w then w.emitter.Rate = v end end)

--=== TAB HUD
local tH = tab("HUD")
header(tH, "THÔNG SỐ")
toggle(tH, "hud_fps", "FPS", true, applyHud)
toggle(tH, "hud_ping", "Ping", true, applyHud)
toggle(tH, "hud_cps", "CPS (số lần chạm/giây)", false, applyHud)
toggle(tH, "hud_coords", "Toạ độ XYZ", false, applyHud)
toggle(tH, "hud_speed", "Tốc độ di chuyển", false, applyHud)
toggle(tH, "hud_time", "Giờ thực", false, applyHud)
toggle(tH, "hud_ram", "RAM sử dụng", false, applyHud)
toggle(tH, "keys", "Keystrokes (WASD + Jump)", false, applyHud)
slider(tH, "hud_scale", "Kích thước HUD", 0.6, 1.8, 1, 0.05, applyHud)
slider(tH, "hud_alpha", "Độ trong nền HUD", 0, 1, 0.5, 0.05, applyHud)
header(tH, "TÂM NGẮM")
toggle(tH, "cross", "Crosshair", false, applyCrosshair)
choice(tH, "cross_style", "Kiểu", { "Plus", "Dot", "Plus+Dot", "Circle" }, "Plus", applyCrosshair)
slider(tH, "cross_size", "Kích thước", 4, 30, 10, 1, applyCrosshair)
slider(tH, "cross_gap", "Khoảng hở", 0, 12, 4, 1, applyCrosshair)
palette(tH, "cross_color", "Màu tâm", PAL, PAL[7], applyCrosshair)

--=== TAB TỐI ƯU
local tP = tab("Tối ưu")
header(tP, "GIẢM TẢI ĐỒ HOẠ")
toggle(tP, "potato", "Potato mode (vật liệu thấp, ẩn decal)", false, setPotato)
toggle(tP, "noparticles", "Tắt particle/trail/beam của map", false, setParticles)
toggle(tP, "nopost", "Tắt hiệu ứng hậu kỳ của game", false, setPostSweep)
toggle(tP, "noshadow", "Tắt bóng đổ", false, applyLighting)
toggle(tP, "lowterrain", "Terrain nhẹ (nước, cỏ)", false, setTerrain)
header(tP, "CHẤT LƯỢNG & FPS")
toggle(tP, "quality_on", "Ép mức đồ hoạ", false, applyQuality)
slider(tP, "quality", "Mức đồ hoạ (1 = thấp nhất)", 1, 21, 5, 1, applyQuality)
choice(tP, "fpscap", "Giới hạn FPS", { "Off", "30", "60", "90", "120", "240", "Max" }, "Off", applyFpsCap)
header(tP, "TỰ ĐỘNG")
toggle(tP, "autoboost", "Auto-boost khi FPS thấp", false, function() boosted = false lowFor = 0 end)
slider(tP, "autoboost_fps", "Ngưỡng FPS kích hoạt", 10, 60, 24, 1)
button(tP, "Dọn RAM (garbage collect)", function()
	local before = collectgarbage("count") / 1024
	collectgarbage("collect")
	notify(string.format("Đã dọn: %.1f → %.1f MB", before, collectgarbage("count") / 1024))
end)

--=== TAB SETTING
local tS = tab("Setting")
header(tS, "GIAO DIỆN")
palette(tS, "accent_pick", "Màu chủ đạo", PAL, PAL[1], function(v) set("accent", v) end)
slider(tS, "gui_scale", "Kích thước GUI", 0.6, 1.4, isMobile and 0.85 or 1, 0.05, function() if UI.winScale then UI.winScale.Scale = S.gui_scale UI.fabScale.Scale = S.gui_scale end end)
slider(tS, "gui_alpha", "Độ trong của hub", 0, 0.6, 0.05, 0.01, function() if UI.win then UI.win.BackgroundTransparency = S.gui_alpha end end)
toggle(tS, "lock", "Khoá di chuyển GUI", false, function(v) notify(v and "GUI đã khoá vị trí" or "Đã mở khoá - kéo để di chuyển") end)
toggle(tS, "notify", "Thông báo", true)
header(tS, "CẤU HÌNH")
button(tS, "Lưu cấu hình ngay", function()
	if canFile then pcall(save) notify("Đã lưu cấu hình") else notify("Executor không hỗ trợ lưu file") end
end)
button(tS, "Reset mặc định", function()
	for k, d in pairs(DEFAULTS) do
		if k:sub(1, 4) ~= "pos_" then set(k, d) end
	end
	notify("Đã reset về mặc định")
end)
button(tS, "Gỡ client (Unload)", function()
	task.defer(function() if env.__NOVA_UNLOAD then env.__NOVA_UNLOAD() end end)
end)
header(tS, "PC: RightShift = ẩn/hiện hub • giữ C = zoom")

---------------------------------------------------------------- Dựng hub
local WIN_W, WIN_H = 350, 285
local palettesAccentKey = { accent_pick = "accent" }

local function buildHub()
	local g = makeGui("NovaClientHub", 20)
	UI.hubGui = g
	local vp = camera.ViewportSize
	local sc = S.gui_scale

	-- Window
	local win = new("Frame", {
		Name = "Window", Size = UDim2.fromOffset(WIN_W, WIN_H),
		Position = posOf("pos_hub", math.max(4, math.floor((vp.X / sc - WIN_W) / 2)), math.max(4, math.floor((vp.Y / sc - WIN_H) / 2))),
		BackgroundColor3 = C.bg, BackgroundTransparency = S.gui_alpha, BorderSizePixel = 0, Active = true, Parent = g,
	})
	corner(win, 10)
	UI.win = win
	UI.winScale = new("UIScale", { Scale = sc, Parent = win })
	local stroke = new("UIStroke", { Thickness = 1.5, Transparency = 0.3, Parent = win })
	onAccent(function() stroke.Color = accent() end)

	-- Title bar
	local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.panel, BorderSizePixel = 0, Parent = win })
	corner(bar, 10)
	local title = new("TextLabel", {
		Size = UDim2.new(1, -80, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
		Text = "NOVA CLIENT", Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Parent = bar,
	})
	onAccent(function() title.TextColor3 = accent() end)
	new("TextLabel", {
		Size = UDim2.new(0, 40, 1, 0), Position = UDim2.fromOffset(112, 0), BackgroundTransparency = 1, Text = "v1.0",
		Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.mute, TextXAlignment = Enum.TextXAlignment.Left, Parent = bar,
	})
	local lockBtn = new("TextButton", {
		Size = UDim2.fromOffset(28, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -38, 0.5, 0),
		BackgroundColor3 = C.bg, Text = "🔓", TextSize = 14, AutoButtonColor = false, Parent = bar,
	})
	corner(lockBtn, 6)
	local closeBtn = new("TextButton", {
		Size = UDim2.fromOffset(28, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
		BackgroundColor3 = C.bg, Text = "✕", TextSize = 14, TextColor3 = C.text, Font = Enum.Font.GothamBold,
		AutoButtonColor = false, Parent = bar,
	})
	corner(closeBtn, 6)
	makeDraggable(win, bar, "pos_hub")

	-- Tab bar
	local tabBar = new("ScrollingFrame", {
		Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 36), BackgroundTransparency = 1,
		ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.X, BorderSizePixel = 0, Parent = win,
	})
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = tabBar })

	local pages = new("Frame", {
		Size = UDim2.new(1, -12, 1, -70), Position = UDim2.fromOffset(6, 66), BackgroundTransparency = 1,
		ClipsDescendants = true, Parent = win,
	})

	-- Row builders
	local function rowLabel(row, text, w)
		return new("TextLabel", {
			Size = UDim2.new(w or 1, -16, 0, 20), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, Text = text,
			Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Parent = row,
		})
	end

	local builders = {}
	builders.header = function(page, it)
		new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = it.text, Font = Enum.Font.GothamBold,
			TextSize = 11, TextColor3 = C.mute, TextXAlignment = Enum.TextXAlignment.Left, Parent = page,
		})
	end

	builders.toggle = function(page, it)
		local row = new("TextButton", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.panel, AutoButtonColor = false, Text = "", Parent = page })
		corner(row, 6)
		local lb = rowLabel(row, it.label, 1)
		lb.Size = UDim2.new(1, -64, 1, 0)
		local sw = new("Frame", { Size = UDim2.fromOffset(38, 18), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Parent = row })
		corner(sw, 9)
		local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw })
		corner(knob, 7)
		local function refresh(v)
			sw.BackgroundColor3 = v and accent() or C.off
			TweenService:Create(knob, TweenInfo.new(0.12), { Position = v and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) }):Play()
		end
		addRef(it.key, refresh)
		onAccent(function() refresh(S[it.key]) end)
		row.Activated:Connect(function() set(it.key, not S[it.key]) end)
	end

	builders.slider = function(page, it)
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.panel, Parent = page })
		corner(row, 6)
		local lb = rowLabel(row, it.label, 0.7)
		local val = new("TextLabel", {
			Size = UDim2.new(0.3, -8, 0, 20), Position = UDim2.new(0.7, 0, 0, 0), BackgroundTransparency = 1, Text = "",
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.mute, TextXAlignment = Enum.TextXAlignment.Right, Parent = row,
		})
		local hit = new("TextButton", { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 20), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = row })
		local barF = new("Frame", { Size = UDim2.new(1, 0, 0, 6), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = C.off, BorderSizePixel = 0, Parent = hit })
		corner(barF, 3)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = barF })
		corner(fill, 3)
		local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barF })
		corner(knob, 7)
		onAccent(function() fill.BackgroundColor3 = accent() end)

		local function refresh(v)
			local rel = math.clamp((v - it.min) / (it.max - it.min), 0, 1)
			fill.Size = UDim2.fromScale(rel, 1)
			knob.Position = UDim2.fromScale(rel, 0.5)
			local txt = it.step >= 1 and tostring(math.floor(v + 0.5)) or string.format("%.2f", v)
			val.Text = txt .. it.suffix
		end
		addRef(it.key, refresh)

		local dragging = false
		local function fromX(x)
			local rel = math.clamp((x - barF.AbsolutePosition.X) / math.max(1, barF.AbsoluteSize.X), 0, 1)
			local v = it.min + rel * (it.max - it.min)
			v = math.floor(v / it.step + 0.5) * it.step
			v = tonumber(string.format("%.4f", math.clamp(v, it.min, it.max)))
			if v ~= S[it.key] then set(it.key, v) end
		end
		hit.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				dragging = true
				page.ScrollingEnabled = false
				fromX(input.Position.X)
			end
		end)
		bind(UIS.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				fromX(input.Position.X)
			end
		end))
		bind(UIS.InputEnded:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				page.ScrollingEnabled = true
			end
		end))
	end

	builders.choice = function(page, it)
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.panel, Parent = page })
		corner(row, 6)
		local lb = rowLabel(row, it.label, 1)
		lb.Size = UDim2.new(1, -110, 1, 0)
		local btn = new("TextButton", {
			Size = UDim2.fromOffset(92, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Text = "", Parent = row,
		})
		corner(btn, 6)
		onAccent(function() btn.BackgroundColor3 = accent() end)
		addRef(it.key, function(v) btn.Text = v end)
		btn.Activated:Connect(function()
			local idx = table.find(it.opts, S[it.key]) or 0
			set(it.key, it.opts[idx % #it.opts + 1])
		end)
	end

	builders.palette = function(page, it)
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = C.panel, Parent = page })
		corner(row, 6)
		rowLabel(row, it.label, 1)
		local holder = new("Frame", { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 26), BackgroundTransparency = 1, Parent = row })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = holder })
		local sw = {}
		for i, col in ipairs(it.colors) do
			local b = new("TextButton", { Size = UDim2.fromOffset(24, 24), BackgroundColor3 = hex(col), Text = "", AutoButtonColor = false, Parent = holder })
			corner(b, 12)
			local st = new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Enabled = false, Parent = b })
			sw[i] = st
			b.Activated:Connect(function() set(it.key, col) end)
		end
		addRef(it.key, function(v)
			for i, col in ipairs(it.colors) do sw[i].Enabled = (col == v) end
		end)
	end

	builders.button = function(page, it)
		local b = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 32), Text = it.label, Font = Enum.Font.GothamBold, TextSize = 13,
			TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true, Parent = page,
		})
		corner(b, 6)
		onAccent(function() b.BackgroundColor3 = accent() end)
		b.Activated:Connect(function() pcall(it.cb) end)
	end

	-- Tạo trang + nút tab
	UI.cur = 1
	for i, t in ipairs(Tabs) do
		local page = new("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
			Visible = false, Parent = pages,
		})
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
		new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8), Parent = page })
		t.page = page
		for _, it in ipairs(t.items) do builders[it.type](page, it) end

		t.btn = new("TextButton", {
			AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), Text = t.name, Font = Enum.Font.GothamBold,
			TextSize = 12, AutoButtonColor = false, Parent = tabBar,
		})
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = t.btn })
		corner(t.btn, 6)
		t.btn.Activated:Connect(function() UI.cur = i for j, tt in ipairs(Tabs) do tt.page.Visible = (j == i) end UI.styleTabs() end)
	end
	UI.styleTabs = function()
		for i, t in ipairs(Tabs) do
			local on = i == UI.cur
			t.btn.BackgroundColor3 = on and accent() or C.panel
			t.btn.TextColor3 = on and Color3.new(1, 1, 1) or C.mute
			t.page.Visible = on
		end
	end
	onAccent(UI.styleTabs)

	-- Nút nổi "N" + khoá
	local fab = new("Frame", { Size = UDim2.fromOffset(66, 38), Position = posOf("pos_fab", 8, 90), BackgroundTransparency = 1, Parent = g })
	UI.fabScale = new("UIScale", { Scale = sc, Parent = fab })
	local mainBtn = new("TextButton", {
		Size = UDim2.fromOffset(38, 38), Text = "N", Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false, Parent = fab,
	})
	corner(mainBtn, 19)
	new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Transparency = 0.6, Parent = mainBtn })
	onAccent(function() mainBtn.BackgroundColor3 = accent() end)
	local fabLock = new("TextButton", {
		Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 42, 0.5, 0),
		BackgroundColor3 = C.bg, BackgroundTransparency = 0.15, Text = "🔓", TextSize = 13, AutoButtonColor = false, Parent = fab,
	})
	corner(fabLock, 12)

	local function toggleHub() win.Visible = not win.Visible end
	makeDraggable(fab, mainBtn, "pos_fab", toggleHub)
	closeBtn.Activated:Connect(function() win.Visible = false end)

	local function lockRefresh(v)
		lockBtn.Text = v and "🔒" or "🔓"
		fabLock.Text = v and "🔒" or "🔓"
	end
	addRef("lock", lockRefresh)
	lockBtn.Activated:Connect(function() set("lock", not S.lock) end)
	fabLock.Activated:Connect(function() set("lock", not S.lock) end)

	-- Giá trị ban đầu cho UI
	for k, refs in pairs(UIREF) do
		for _, fn in ipairs(refs) do pcall(fn, S[k]) end
	end

	-- Phím tắt PC
	bind(UIS.InputBegan:Connect(function(input, gp)
		if input.KeyCode == Enum.KeyCode.RightShift and not gp then toggleHub() end
	end))
end

---------------------------------------------------------------- Input toàn cục (CPS + zoom C)
bind(UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
		UI.cpsQ[#UI.cpsQ + 1] = os.clock()
		if #UI.cpsQ > 60 then table.remove(UI.cpsQ, 1) end
	elseif input.KeyCode == Enum.KeyCode.C then
		zoomHeld = true
		updateFov()
	end
end))
bind(UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.C then zoomHeld = false end
end))

---------------------------------------------------------------- Khởi động
loadConfig()
-- accent_pick đồng bộ với accent đã lưu
S.accent_pick = S.accent
buildOverlay()
buildHub()

-- áp dụng toàn bộ cấu hình
for k, cb in pairs(LISTEN) do pcall(cb, S[k]) end
applyHud() applyVignette() applyCrosshair() applyZoomBtn() applyPost() applySky()

bind(player.CharacterAdded:Connect(function(c) task.spawn(bindChar, c) end))
if player.Character then task.spawn(bindChar, player.Character) end

env.__NOVA_UNLOAD = function()
	for _, fn in ipairs(unloadFns) do pcall(fn) end
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for _, o in ipairs(objs) do kill(o) end
	env.__NOVA_UNLOAD = nil
end

booting = false
notify("Nova Client sẵn sàng • nút N để ẩn/hiện hub")
