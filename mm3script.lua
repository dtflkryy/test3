local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local Config = {
    ESP = { Enabled = true, Players = true, Guns = true, Box = true, Skeleton = true, Tracer = true, TeamCheck = true, MaxDistance = 1000 },
    Aimbot = { Enabled = false, AutoEnableSheriff = true, FOV = 120, Smoothness = 1, TargetPart = "Head", WallCheck = true, Keybind = Enum.KeyCode.E },
    SafeTP = { Enabled = false, ThreatDistance = 5, Points = {} },
    Movement = { Noclip = false, InfJump = false },
    GUI = { ToggleKey = Enum.KeyCode.RightShift, Accent = Color3.fromRGB(255, 60, 60), Background = Color3.fromRGB(25, 25, 30) },
}

local Roles = {}
local MyRole = "Innocent"

local function getRoleFromTools(player)
    local function hasKnife(c)
        if not c then return false end
        for _, v in ipairs(c:GetChildren()) do
            if v:IsA("Tool") and v.Name:lower():find("knife") then return true end
        end
        return false
    end
    local function hasGun(c)
        if not c then return false end
        for _, v in ipairs(c:GetChildren()) do
            if v:IsA("Tool") and (v.Name:lower():find("gun") or v.Name:lower():find("sheriff")) then return true end
        end
        return false
    end
    local char = player.Character
    local bp = player:FindFirstChildOfClass("Backpack")
    if hasKnife(char) or hasKnife(bp) then return "Murderer" end
    if hasGun(char) or hasGun(bp) then return "Sheriff" end
    return "Innocent"
end

local function updateRoles()
    for _, p in ipairs(Players:GetPlayers()) do Roles[p] = getRoleFromTools(p) end
    if LocalPlayer then MyRole = Roles[LocalPlayer] or "Innocent" end
end

task.spawn(function()
    while true do updateRoles(); task.wait(1) end
end)

Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function() task.wait(0.5); updateRoles() end)
end)

local Drawing = Drawing or nil
local ESPObjects = {}

local function createDrawing(class, props)
    if not Drawing then return nil end
    local ok, obj = pcall(function()
        local d = Drawing.new(class)
        for k, v in pairs(props) do d[k] = v end
        return d
    end)
    return ok and obj or nil
end

local function clearESP(player)
    if ESPObjects[player] then
        for _, obj in ipairs(ESPObjects[player]) do pcall(function() obj:Remove() end) end
        ESPObjects[player] = nil
    end
end

local function drawBox(player, char)
    if not Drawing or not Config.ESP.Box then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    if not hrp or not head then return end
    local top = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1, 0))
    local bottom = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
    if top.Z <= 0 or bottom.Z <= 0 then return end
    local height = math.abs(top.Y - bottom.Y)
    local width = height * 0.6
    local color = Roles[player] == "Murderer" and Color3.fromRGB(255, 50, 50) or Roles[player] == "Sheriff" and Color3.fromRGB(50, 150, 255) or Color3.fromRGB(50, 255, 100)
    local box = ESPObjects[player] and ESPObjects[player].box
    if not box then
        box = createDrawing("Square", { Color = color, Thickness = 1, Filled = false, Visible = true })
        ESPObjects[player] = ESPObjects[player] or {}
        ESPObjects[player].box = box
    end
    if box then
        box.Color = color
        box.Size = Vector2.new(width, height)
        box.Position = Vector2.new(top.X - width/2, top.Y)
        box.Visible = true
    end
end

local function drawTracer(player, char)
    if not Drawing or not Config.ESP.Tracer then return end
    local head = char:FindFirstChild("Head")
    if not head then return end
    local s = Camera:WorldToViewportPoint(head.Position)
    if s.Z <= 0 then return end
    local color = Roles[player] == "Murderer" and Color3.fromRGB(255, 50, 50) or Roles[player] == "Sheriff" and Color3.fromRGB(50, 150, 255) or Color3.fromRGB(50, 255, 100)
    local line = ESPObjects[player] and ESPObjects[player].tracer
    if not line then
        line = createDrawing("Line", { Color = color, Thickness = 1, Visible = true })
        ESPObjects[player] = ESPObjects[player] or {}
        ESPObjects[player].tracer = line
    end
    if line then
        line.Color = color
        line.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
        line.To = Vector2.new(s.X, s.Y)
        line.Visible = true
    end
end

local function drawSkeleton(player, char)
    if not Drawing or not Config.ESP.Skeleton then return end
    local bones = {{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
    for i, pair in ipairs(bones) do
        local a = char:FindFirstChild(pair[1])
        local b = char:FindFirstChild(pair[2])
        if a and b then
            local sa = Camera:WorldToViewportPoint(a.Position)
            local sb = Camera:WorldToViewportPoint(b.Position)
            if sa.Z > 0 and sb.Z > 0 then
                local key = "bone_"..i
                local line = ESPObjects[player] and ESPObjects[player][key]
                if not line then
                    line = createDrawing("Line", { Color = Color3.fromRGB(255,255,255), Thickness = 1, Visible = true })
                    ESPObjects[player] = ESPObjects[player] or {}
                    ESPObjects[player][key] = line
                end
                if line then
                    line.From = Vector2.new(sa.X, sa.Y)
                    line.To = Vector2.new(sb.X, sb.Y)
                    line.Visible = true
                end
            end
        end
    end
endlocal function drawGunESP()
    if not Drawing or not Config.ESP.Guns then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
            local handle = obj:FindFirstChild("Handle")
            if handle then
                local s = Camera:WorldToViewportPoint(handle.Position)
                if s.Z > 0 then
                    local key = "gun_"..obj:GetDebugId()
                    if not ESPObjects[key] then
                        local sq = createDrawing("Square", { Color = Color3.fromRGB(255,200,50), Thickness = 1, Filled = false, Size = Vector2.new(20,20), Visible = true })
                        local ln = createDrawing("Line", { Color = Color3.fromRGB(255,200,50), Thickness = 1, Visible = true })
                        ESPObjects[key] = { square = sq, line = ln }
                    end
                    local o = ESPObjects[key]
                    if o.square then o.square.Position = Vector2.new(s.X-10, s.Y-10); o.square.Visible = true end
                    if o.line then o.line.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y); o.line.To = Vector2.new(s.X, s.Y); o.line.Visible = true end
                end
            end
        end
    end
end

RunService.RenderStepped:Connect(function()
    if not Config.ESP.Enabled then
        for _, objs in pairs(ESPObjects) do
            for _, obj in pairs(objs) do
                if obj and obj.Visible ~= nil then pcall(function() obj.Visible = false end) end
            end
        end
        return
    end
    if Config.ESP.Players then
        for _, player in ipairs(Players:GetPlayers()) do
            if player == LocalPlayer then continue end
            if Config.ESP.TeamCheck and Roles[player] == MyRole then continue end
            local char = player.Character
            if not char then clearESP(player); continue end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChild("Humanoid")
            if not hrp or not hum or hum.Health <= 0 then clearESP(player); continue end
            if (hrp.Position - Camera.CFrame.Position).Magnitude > Config.ESP.MaxDistance then clearESP(player); continue end
            drawBox(player, char); drawTracer(player, char); drawSkeleton(player, char)
        end
    end
    if Config.ESP.Guns then drawGunESP() end
end)

local function isVisible(targetPart, char)
    if not Config.Aimbot.WallCheck then return true end
    local origin = Camera.CFrame.Position
    local direction = targetPart.Position - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character, char }
    local result = Workspace:Raycast(origin, direction, params)
    if result then
        local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
        if hitModel ~= char then return false end
    end
    return true
end

local function getClosestTarget()
    local closest, closestDist = nil, math.huge
    local sc = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if Roles[player] ~= "Murderer" then continue end
        local char = player.Character
        if not char then continue end
        local part = char:FindFirstChild(Config.Aimbot.TargetPart) or char:FindFirstChild("Head")
        local hum = char:FindFirstChild("Humanoid")
        if not part or not hum or hum.Health <= 0 then continue end
        local s = Camera:WorldToViewportPoint(part.Position)
        if s.Z <= 0 then continue end
        local dist = (Vector2.new(s.X, s.Y) - sc).Magnitude
        if dist > Config.Aimbot.FOV then continue end
        if not isVisible(part, char) then continue end
        if dist < closestDist then closestDist = dist; closest = { player = player, part = part, char = char } end
    end
    return closest
end

local function aimAt(target)
    if not target or not target.part then return end
    local currentCF = Camera.CFrame
    local newCF = CFrame.new(currentCF.Position, target.part.Position)
    Camera.CFrame = currentCF:Lerp(newCF, Config.Aimbot.Smoothness)
end

task.spawn(function()
    while true do
        if Config.Aimbot.AutoEnableSheriff then Config.Aimbot.Enabled = (MyRole == "Sheriff") end
        task.wait(0.5)
    end
end)

RunService.RenderStepped:Connect(function()
    if not Config.Aimbot.Enabled then return end
    local target = getClosestTarget()
    if target then aimAt(target) end
end)

local function getMurderer()
    for _, p in ipairs(Players:GetPlayers()) do
        if Roles[p] == "Murderer" and p.Character then return p end
    end
    return nil
end

local function teleportTo(pos)
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char.HumanoidRootPart.CFrame = CFrame.new(pos)
    end
end

local function safeTP()
    if not Config.SafeTP.Enabled then return end
    local murderer = getMurderer()
    if not murderer or not murderer.Character then return end
    local mHRP = murderer.Character:FindFirstChild("HumanoidRootPart")
    local lHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not mHRP or not lHRP then return end
    if (mHRP.Position - lHRP.Position).Magnitude <= Config.SafeTP.ThreatDistance then
        local bestPoint, bestDist = nil, 0
        for _, pt in pairs(Config.SafeTP.Points) do
            local d = (pt - mHRP.Position).Magnitude
            if d > bestDist then bestDist = d; bestPoint = pt end
        end
        if bestPoint then teleportTo(bestPoint) end
    end
end

RunService.Heartbeat:Connect(safeTP)

local function setTPPoint(index)
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        Config.SafeTP.Points[index] = char.HumanoidRootPart.Position
        print("Đã lưu điểm "..index)
    end
end

local function goTPPoint(index)
    local pt = Config.SafeTP.Points[index]
    if pt then teleportTo(pt) end
endlocal noclipConn
local function setNoclip(state)
    Config.Movement.Noclip = state
    if state then
        if not noclipConn then
            noclipConn = RunService.Stepped:Connect(function()
                if not Config.Movement.Noclip then return end
                local char = LocalPlayer.Character
                if char then
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") then part.CanCollide = false end
                    end
                end
            end)
        end
    else
        if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.CanCollide = true end
            end
        end
    end
end

local infJumpConn
local function setInfJump(state)
    Config.Movement.InfJump = state
    if state then
        if not infJumpConn then
            infJumpConn = UserInputService.JumpRequest:Connect(function()
                if not Config.Movement.InfJump then return end
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Jump = true end
            end)
        end
    else
        if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
    end
end

local gui = Instance.new("ScreenGui")
gui.Name = "MM2Hub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ok, _ = pcall(function() gui.Parent = CoreGui end)
if not ok then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 280, 0, 460)
main.Position = UDim2.new(0.5, -140, 0.5, -230)
main.BackgroundColor3 = Config.GUI.Background
main.BackgroundTransparency = 0.1
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundColor3 = Config.GUI.Accent
title.Text = "MM2 HUB"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -30, 0, 0)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Parent = main
closeBtn.MouseButton1Click:Connect(function() gui.Enabled = false end)

local function makeToggle(parent, text, y, callback, default)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -20, 0, 30)
    frame.Position = UDim2.new(0, 10, 0, y)
    frame.BackgroundTransparency = 1
    frame.Parent = parent
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -60, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.Gotham
    label.TextSize = 13
    label.Parent = frame
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 50, 0, 24)
    btn.Position = UDim2.new(1, -50, 0, 3)
    btn.BackgroundColor3 = default and Config.GUI.Accent or Color3.fromRGB(80, 80, 80)
    btn.Text = default and "ON" or "OFF"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.TextSize = 11
    btn.Parent = frame
    local state = default
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = state and "ON" or "OFF"
        btn.BackgroundColor3 = state and Config.GUI.Accent or Color3.fromRGB(80, 80, 80)
        callback(state)
    end)
    return btn
end

local y = 40
makeToggle(main, "ESP Players", y, function(v) Config.ESP.Players = v end, true) y = y + 35
makeToggle(main, "ESP Guns", y, function(v) Config.ESP.Guns = v end, true) y = y + 35
makeToggle(main, "ESP Box", y, function(v) Config.ESP.Box = v end, true) y = y + 35
makeToggle(main, "ESP Skeleton", y, function(v) Config.ESP.Skeleton = v end, true) y = y + 35
makeToggle(main, "ESP Tracer", y, function(v) Config.ESP.Tracer = v end, true) y = y + 35
makeToggle(main, "Team Check", y, function(v) Config.ESP.TeamCheck = v end, true) y = y + 35
makeToggle(main, "Aimbot Murder", y, function(v) Config.Aimbot.Enabled = v end, false) y = y + 35
makeToggle(main, "Auto Sheriff", y, function(v) Config.Aimbot.AutoEnableSheriff = v end, true) y = y + 35

local function makeButton(parent, text, y, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 28)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    btn.Text = text
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.TextSize = 12
    btn.Parent = parent
    btn.MouseButton1Click:Connect(callback)
    return btn
end

makeButton(main, "Lưu điểm 1", y, function() setTPPoint(1) end) y = y + 32
makeButton(main, "Lưu điểm 2", y, function() setTPPoint(2) end) y = y + 32
makeButton(main, "Lưu điểm 3", y, function() setTPPoint(3) end) y = y + 32
makeButton(main, "Tele đến điểm 1", y, function() goTPPoint(1) end) y = y + 32
makeButton(main, "Tele đến điểm 2", y, function() goTPPoint(2) end) y = y + 32
makeButton(main, "Tele đến điểm 3", y, function() goTPPoint(3) end) y = y + 32

makeToggle(main, "Auto Safe TP", y, function(v) Config.SafeTP.Enabled = v end, false) y = y + 35
makeToggle(main, "Noclip", y, function(v) setNoclip(v) end, false) y = y + 35
makeToggle(main, "Inf Jump", y, function(v) setInfJump(v) end, false) y = y + 35

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Config.GUI.ToggleKey then gui.Enabled = not gui.Enabled
    elseif input.KeyCode == Config.Aimbot.Keybind then Config.Aimbot.Enabled = not Config.Aimbot.Enabled end
end)

print("[MM2 Hub] Đã tải thành công. Nhấn RightShift để bật/tắt GUI.")