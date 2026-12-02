--[[
  BLOX FRUITS - AUTO FARM v2 (Sea 1 / 2 / 3)
  Level farm + Mastery farm + Nearest mob | GUI cho mobile | tu kiem tra (Self-check)

  Dung:  chay script -> bang "BF Farm v2" hien ra -> chinh tuy chon -> bam "FARM".
  Tat:   bam nut X tren bang, hoac chay  getgenv().BFFarm.Stop()
  Luu y: dung executor la vi pham dieu khoan Roblox, nen dung acc phu.
]]

local env = (getgenv and getgenv()) or _G
if env.BFFarmStop then pcall(env.BFFarmStop) end

----------------------------------------------------------------------
-- DU LIEU QUEST: {minLevel, tenMob, tenQuest, chiSoQuest, x, y, z}
-- (Vi tri NPC quest lay theo cac ban game truoc, neu game update thi sua o day.)
-- Bo qua Fishman Warrior/Commando (Underwater City) vi can vao bang cong rieng.
----------------------------------------------------------------------
local QUEST_RAW = {
  [1] = {
    {0,   "Bandit",             "BanditQuest1",   1, 1059.37, 15.45, 1550.42},
    {10,  "Monkey",             "JungleQuest",    1, -1598.09, 35.55, 153.38},
    {15,  "Gorilla",            "JungleQuest",    2, -1598.09, 35.55, 153.38},
    {30,  "Pirate",             "BuggyQuest1",    1, -1141.07, 4.10, 3831.55},
    {40,  "Brute",              "BuggyQuest1",    2, -1141.07, 4.10, 3831.55},
    {60,  "Desert Bandit",      "DesertQuest",    1, 894.49, 5.14, 4392.43},
    {75,  "Desert Officer",     "DesertQuest",    2, 894.49, 5.14, 4392.43},
    {90,  "Snow Bandit",        "SnowQuest",      1, 1389.74, 87.27, -1298.91},
    {100, "Snowman",            "SnowQuest",      2, 1389.74, 87.27, -1298.91},
    {120, "Chief Petty Officer","MarineQuest2",   1, -5039.59, 24.20, 4325.69},
    {150, "Sky Bandit",         "SkyQuest",       1, -4839.53, 716.37, -2619.44},
    {175, "Dark Master",        "SkyQuest",       2, -4839.53, 716.37, -2619.44},
    {190, "Prisoner",           "PrisonerQuest",  1, 5308.93, 1.66, 475.12},
    {210, "Dangerous Prisoner", "PrisonerQuest",  2, 5308.93, 1.66, 475.12},
    {250, "Toga Warrior",       "ColosseumQuest", 1, -1580.05, 6.35, -2986.48},
    {275, "Gladiator",          "ColosseumQuest", 2, -1580.05, 6.35, -2986.48},
    {300, "Military Soldier",   "MagmaQuest",     1, -5313.37, 10.95, 8515.29},
    {325, "Military Spy",       "MagmaQuest",     2, -5313.37, 10.95, 8515.29},
    {450, "God's Guard",        "SkyExp1Quest",   1, -4721.89, 843.87, -1949.97},
    {475, "Shanda",             "SkyExp1Quest",   2, -7859.10, 5544.19, -381.48},
    {525, "Royal Squad",        "SkyExp2Quest",   1, -7906.82, 5634.66, -1411.99},
    {550, "Royal Soldier",      "SkyExp2Quest",   2, -7906.82, 5634.66, -1411.99},
    {625, "Galley Pirate",      "FountainQuest",  1, 5259.82, 37.35, 4050.03},
    {650, "Galley Captain",     "FountainQuest",  2, 5259.82, 37.35, 4050.03},
  },
  [2] = {
    {700,  "Raider",            "Area1Quest",        1, -427.73, 73.00, 1835.94},
    {725,  "Mercenary",         "Area1Quest",        2, -427.73, 73.00, 1835.94},
    {775,  "Swan Pirate",       "Area2Quest",        1, 635.61, 73.11, 917.81},
    {800,  "Factory Staff",     "Area2Quest",        2, 635.61, 73.11, 917.81},
    {875,  "Marine Lieutenant", "MarineQuest3",      1, -2440.80, 71.71, -3216.07},
    {900,  "Marine Captain",    "MarineQuest3",      2, -2440.80, 71.71, -3216.07},
    {950,  "Zombie",            "ZombieQuest",       1, -5492.79, 48.52, -793.71},
    {975,  "Vampire",           "ZombieQuest",       2, -5492.79, 48.52, -793.71},
    {1000, "Snow Trooper",      "SnowMountainQuest", 1, 609.86, 400.12, -5372.25},
    {1050, "Winter Warrior",    "SnowMountainQuest", 2, 609.86, 400.12, -5372.25},
    {1100, "Lab Subordinate",   "IceSideQuest",      1, -6064.07, 15.24, -4902.98},
    {1125, "Horned Warrior",    "IceSideQuest",      2, -6064.07, 15.24, -4902.98},
    {1175, "Magma Ninja",       "FireSideQuest",     1, -5428.03, 15.95, -5299.43},
    {1200, "Lava Pirate",       "FireSideQuest",     2, -5428.03, 15.95, -5299.43},
    {1250, "Ship Deckhand",     "ShipQuest1",        1, 1037.80, 125.09, 32911.60},
    {1275, "Ship Engineer",     "ShipQuest1",        2, 1037.80, 125.09, 32911.60},
    {1300, "Ship Steward",      "ShipQuest2",        1, 968.80, 125.09, 33244.12},
    {1325, "Ship Officer",      "ShipQuest2",        2, 968.80, 125.09, 33244.12},
    {1350, "Arctic Warrior",    "FrostQuest",        1, 5668.97, 28.20, -6483.35},
    {1375, "Snow Lurker",       "FrostQuest",        2, 5668.97, 28.20, -6483.35},
    {1425, "Sea Soldier",       "ForgottenQuest",    1, -3054.58, 236.87, -10147.79},
    {1450, "Water Fighter",     "ForgottenQuest",    2, -3054.58, 236.87, -10147.79},
  },
  [3] = {
    {1500, "Pirate Millionaire",     "PiratePortQuest",     1, -289.62, 43.82, 5580.09},
    {1525, "Pistol Billionaire",     "PiratePortQuest",     2, -289.62, 43.82, 5580.09},
    {1575, "Dragon Crew Warrior",    "AmazonQuest",         1, 5833.11, 51.60, -1103.06},
    {1600, "Dragon Crew Archer",     "AmazonQuest",         2, 5833.11, 51.60, -1103.06},
    {1625, "Female Islander",        "AmazonQuest2",        1, 5448.86, 601.52, 751.13},
    {1650, "Giant Islander",         "AmazonQuest2",        2, 5448.86, 601.52, 751.13},
    {1700, "Marine Commodore",       "MarineTreeIsland",    1, 2179.98, 28.73, -6740.06},
    {1725, "Marine Rear Admiral",    "MarineTreeIsland",    2, 2179.98, 28.73, -6740.06},
    {1775, "Fishman Raider",         "DeepForestIsland3",   1, -10581.66, 330.87, -8761.19},
    {1800, "Fishman Captain",        "DeepForestIsland3",   2, -10581.66, 330.87, -8761.19},
    {1825, "Forest Pirate",          "DeepForestIsland",    1, -13232.68, 332.38, -7626.01},
    {1850, "Mythological Pirate",    "DeepForestIsland",    2, -13232.68, 332.38, -7626.01},
    {1900, "Jungle Pirate",          "DeepForestIsland2",   1, -12682.10, 390.89, -9902.12},
    {1925, "Musketeer Pirate",       "DeepForestIsland2",   2, -12682.10, 390.89, -9902.12},
    {1975, "Reborn Skeleton",        "HauntedQuest1",       1, -9479.22, 141.22, 5566.09},
    {2000, "Living Zombie",          "HauntedQuest1",       2, -9479.22, 141.22, 5566.09},
    {2025, "Demonic Soul",           "HauntedQuest2",       1, -9516.99, 172.02, 6078.47},
    {2050, "Posessed Mummy",         "HauntedQuest2",       2, -9516.99, 172.02, 6078.47},
    {2075, "Peanut Scout",           "NutsIslandQuest",     1, -2105.53, 37.25, -10195.50},
    {2100, "Peanut President",       "NutsIslandQuest",     2, -2105.53, 37.25, -10195.50},
    {2125, "Ice Cream Chef",         "IceCreamIslandQuest", 1, -819.38, 64.47, -10967.28},
    {2150, "Ice Cream Commander",    "IceCreamIslandQuest", 2, -819.38, 64.47, -10967.28},
    {2200, "Cookie Crafter",         "CakeQuest1",          1, -2022.29, 36.93, -12030.98},
    {2225, "Cake Guard",             "CakeQuest1",          2, -2022.29, 36.93, -12030.98},
    {2250, "Baking Staff",           "CakeQuest2",          1, -1927.92, 37.80, -12842.54},
    {2275, "Head Baker",             "CakeQuest2",          2, -1927.92, 37.80, -12842.54},
    {2300, "Cocoa Warrior",          "ChocQuest1",          1, 233.22, 29.88, -12201.23},
    {2325, "Chocolate Bar Battler",  "ChocQuest1",          2, 233.22, 29.88, -12201.23},
    {2350, "Sweet Thief",            "ChocQuest2",          1, 150.51, 30.69, -12774.62},
    {2375, "Candy Rebel",            "ChocQuest2",          2, 150.51, 30.69, -12774.62},
    {2400, "Candy Pirate",           "CandyQuest1",         1, -1150.04, 20.38, -14446.33},
    {2425, "Snow Demon",             "CandyQuest1",         2, -1150.04, 20.38, -14446.33},
    {2450, "Isle Outlaw",            "TikiQuest1",          1, -16547.75, 61.13, -173.41},
    {2475, "Island Boy",             "TikiQuest1",          2, -16547.75, 61.13, -173.41},
    {2525, "Sun-kissed Warrior",     "TikiQuest2",          1, -16538.00, 55.00, 1049.00},
    {2550, "Isle Champion",          "TikiQuest2",          2, -16538.00, 55.00, 1049.00},
  },
}

-- PlaceId -> Sea (gom ca ID cu va ID moi cua game)
local SEA_BY_PLACE = {
  [2753915549] = 1, [85211729168715] = 1,
  [4442272183] = 2, [79091703265657] = 2,
  [7449423635] = 3, [100117331123089] = 3,
}

----------------------------------------------------------------------
-- DICH VU
----------------------------------------------------------------------
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local lp = Players.LocalPlayer

if not game:IsLoaded() then game.Loaded:Wait() end
local Data = lp:WaitForChild("Data", 30)
local Remotes = RS:WaitForChild("Remotes", 15)
local CommF = Remotes and Remotes:WaitForChild("CommF_", 15)

local sethidden = sethiddenproperty or set_hidden_property
local Alive = true
local Conns = {}

----------------------------------------------------------------------
-- CAU HINH (tu luu vao file neu executor ho tro writefile)
----------------------------------------------------------------------
local WEAPON_TYPES = {"Melee", "Sword", "Gun", "Blox Fruit"}
local STAT_TYPES = {"Melee", "Defense", "Sword", "Gun", "Demon Fruit"}

local Cfg = {
  Enabled = false,
  Mode = "Level",            -- Level | Mastery | Nearest
  Sea = "Auto",              -- Auto | 1 | 2 | 3
  TakeQuest = true,
  TierOffset = 0,            -- 0 = quest hop level; -1 = ha 1 bac cho de/an toan
  CustomMob = "",            -- ten quai tuy chon (de trong = theo quest)
  MainWeapon = "Melee",      -- vu khi farm level
  MasteryWeapon = "Blox Fruit",
  DamageWeapon = "Melee",    -- vu khi danh mau xuong nguong khi farm mastery
  HpThreshold = 35,          -- % mau quai de bat dau xa skill
  MasteryLimit = 0,          -- 0 = khong gioi han; dat 600 thi dung o mastery 600
  SkZ = true, SkX = true, SkC = true, SkV = true, SkF = false,
  SkillHold = 0.15,          -- giu phim bao lau (giay)
  SkillDelay = 0.15,         -- nghi giua 2 skill
  AttackDelay = 0.12,        -- nhip danh thuong M1
  Speed = 250,               -- toc do bay (stud/giay)
  Height = 14,               -- do cao khi xa skill
  MeleeHeight = 6,           -- do cao khi danh thuong
  Noclip = true,
  BringMob = true,
  BringRange = 250,
  AimCamera = true,
  AutoHaki = true,
  AutoStats = false,
  StatTarget = "Melee",
  SafeMode = true,
  SafeHp = 30,
  AntiAfk = true,
  FpsBoost = false,
}

-- gioi han [min, max] cho cac thong so so
local LIMITS = {
  TierOffset = {-8, 3}, HpThreshold = {5, 90}, MasteryLimit = {0, 2000},
  SkillHold = {0.05, 1}, SkillDelay = {0.05, 1}, AttackDelay = {0.05, 0.6},
  Speed = {100, 450}, Height = {4, 40}, MeleeHeight = {2, 20},
  BringRange = {50, 600}, SafeHp = {10, 70},
}

local FILE = "BF_AutoFarm_v2.json"

local function saveCfg()
  if not writefile then return end
  pcall(function()
    local copy = {}
    for k, v in pairs(Cfg) do copy[k] = v end
    copy.Enabled = false
    writefile(FILE, HttpService:JSONEncode(copy))
  end)
end

local function loadCfg()
  if not (isfile and readfile) then return end
  pcall(function()
    if not isfile(FILE) then return end
    local d = HttpService:JSONDecode(readfile(FILE))
    for k, v in pairs(d) do
      if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then
        local lim = LIMITS[k]
        if lim then v = math.clamp(v, lim[1], lim[2]) end
        Cfg[k] = v
      end
    end
  end)
  Cfg.Enabled = false
end
loadCfg()

local State = {
  follow = nil,        -- Part de bam theo (quai)
  offset = Vector3.new(0, 0, 0),
  goalPos = nil,       -- diem den khi khong bam quai
  aimPart = nil,       -- Part de camera ngam khi xa skill
  note = "Sẵn sàng",
  questFails = 0,
  questBlockedUntil = 0,
  activeKey = nil,     -- quest dang lam theo script (quest#chiso)
}

local function setNote(s) State.note = s end

----------------------------------------------------------------------
-- QUEST (chuyen du lieu tho -> bang co ten truong)
----------------------------------------------------------------------
local QUESTS = {}
for sea, rows in pairs(QUEST_RAW) do
  QUESTS[sea] = {}
  for i, r in ipairs(rows) do
    QUESTS[sea][i] = {min = r[1], mob = r[2], quest = r[3], idx = r[4], pos = Vector3.new(r[5], r[6], r[7])}
  end
end

----------------------------------------------------------------------
-- HAM TIEN ICH
----------------------------------------------------------------------
local function getHum()
  local c = lp.Character
  return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
  local c = lp.Character
  return c and c:FindFirstChild("HumanoidRootPart")
end

local function getLevel()
  local ok, v = pcall(function() return Data.Level.Value end)
  return (ok and tonumber(v)) or 1
end

local function curSea()
  if Cfg.Sea ~= "Auto" then return tonumber(Cfg.Sea) end
  local s = SEA_BY_PLACE[game.PlaceId]
  if s then return s end
  local lv = getLevel()
  if lv < 700 then return 1 elseif lv < 1500 then return 2 else return 3 end
end

local function pickQuest()
  local list = QUESTS[curSea()]
  if not list then return nil end
  local lvl = getLevel()
  local idx = 1
  for i, q in ipairs(list) do
    if lvl >= q.min then idx = i else break end
  end
  idx = math.clamp(idx + Cfg.TierOffset, 1, #list)
  return list[idx], idx
end

local function enemiesFolder()
  return workspace:FindFirstChild("Enemies")
end

local function masteryOf(tool)
  if not tool then return 0 end
  local l = tool:FindFirstChild("Level")
  return (l and tonumber(l.Value)) or 0
end

-- tim Tool theo ToolTip (Melee / Sword / Gun / Blox Fruit)
local function getTool(tip)
  local c = lp.Character
  if c then
    for _, t in ipairs(c:GetChildren()) do
      if t:IsA("Tool") and t.ToolTip == tip then return t end
    end
  end
  for _, t in ipairs(lp.Backpack:GetChildren()) do
    if t:IsA("Tool") and t.ToolTip == tip then return t end
  end
  return nil
end

local function equip(tip)
  local c, h = lp.Character, getHum()
  if not c or not h then return nil end
  local cur = c:FindFirstChildOfClass("Tool")
  if cur and cur.ToolTip == tip then return cur end
  local t = getTool(tip)
  if t then
    h:EquipTool(t)
    task.wait(0.12)
    return t
  end
  return nil
end

local function lookCF(from, to)
  local d = to - from
  if d.Magnitude < 0.05 then return CFrame.new(from) end
  local up = Vector3.new(0, 1, 0)
  if math.abs(d.Unit.Y) > 0.98 then up = Vector3.new(0, 0, 1) end
  return CFrame.lookAt(from, to, up)
end

----------------------------------------------------------------------
-- DI CHUYEN MUOT: bay tung buoc (gioi han toc do), khong dich chuyen tuc thoi
----------------------------------------------------------------------
local bv = nil
local function ensureBV(root)
  if bv and bv.Parent == root then return end
  if bv then pcall(function() bv:Destroy() end) end
  bv = Instance.new("BodyVelocity")
  bv.Name = "BFFarmHold"
  bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
  bv.Velocity = Vector3.new(0, 0, 0)
  bv.Parent = root
end

local function dropBV()
  if bv then pcall(function() bv:Destroy() end) end
  bv = nil
end

local function stepMove(dt)
  local root = getRoot()
  if not root then return end
  ensureBV(root)
  root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
  root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
  local goal, face = nil, nil
  local f = State.follow
  if f and f.Parent then
    goal = f.Position + State.offset
    face = f.Position
  elseif State.goalPos then
    goal = State.goalPos
  end
  if not goal then return end
  local cur = root.Position
  local delta = goal - cur
  local dist = delta.Magnitude
  local step = Cfg.Speed * math.min(dt, 0.1)
  local np
  if dist <= step then np = goal else np = cur + delta.Unit * step end
  if face then
    root.CFrame = lookCF(np, face)
  else
    root.CFrame = CFrame.new(np) * root.CFrame.Rotation
  end
end

Conns[#Conns + 1] = RunService.Heartbeat:Connect(function(dt)
  if not (Alive and Cfg.Enabled) then
    if bv then dropBV() end
    return
  end
  pcall(stepMove, dt)
end)

Conns[#Conns + 1] = RunService.Stepped:Connect(function()
  if not (Alive and Cfg.Enabled and Cfg.Noclip) then return end
  local c = lp.Character
  if not c then return end
  for _, p in ipairs(c:GetDescendants()) do
    if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
  end
end)

-- camera ngam vao quai khi xa skill (de skill trung muc tieu)
pcall(function()
  RunService:BindToRenderStep("BFFarmAim", Enum.RenderPriority.Camera.Value + 1, function()
    if not (Alive and Cfg.Enabled and Cfg.AimCamera) then return end
    local ap = State.aimPart
    if not (ap and ap.Parent) then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local pos = cam.CFrame.Position
    if (ap.Position - pos).Magnitude > 1 then cam.CFrame = lookCF(pos, ap.Position) end
  end)
end)

Conns[#Conns + 1] = lp.CharacterAdded:Connect(function()
  State.follow = nil
  State.goalPos = nil
  State.aimPart = nil
  dropBV()
end)

-- bay toi diem pos, tra ve true neu toi noi
local function flyTo(pos, extraTime)
  State.follow = nil
  State.goalPos = pos
  local root = getRoot()
  if not root then return false end
  local t0 = tick()
  local limit = (root.Position - pos).Magnitude / math.max(Cfg.Speed, 50) + (extraTime or 4)
  while Alive and Cfg.Enabled and tick() - t0 < limit do
    root = getRoot()
    if not root then return false end
    if (root.Position - pos).Magnitude < 4 then return true end
    task.wait(0.05)
  end
  return false
end

----------------------------------------------------------------------
-- QUEST / TIM QUAI
----------------------------------------------------------------------
local function questInfo()
  local pg = lp:FindFirstChild("PlayerGui")
  local main = pg and pg:FindFirstChild("Main")
  local q = main and main:FindFirstChild("Quest")
  if not q then return false, "" end
  local title = ""
  pcall(function() title = q.Container.QuestTitle.Title.Text end)
  return q.Visible == true, title
end

-- tieu de quest dung so nhieu ("Military Spies", "Snowmen", "Posessed Mummies")
-- nen tach ten quai ra khoi "Defeat N <ten> (x/N)" roi so voi cac dang so nhieu
local function titleMatches(title, mob)
  local t, m = string.lower(title), string.lower(mob)
  local rest = string.match(t, "^%s*defeat%s+%d+%s+(.*)$")
  if rest then
    rest = string.match(rest, "^(.-)%s*%(") or rest
    rest = string.match(rest, "^%s*(.-)%s*$")
    local forms = {m, m .. "s", m .. "es"}
    if string.sub(m, -1) == "y" then forms[#forms + 1] = string.sub(m, 1, -2) .. "ies" end
    if string.sub(m, -3) == "man" then forms[#forms + 1] = string.sub(m, 1, -4) .. "men" end
    for _, f in ipairs(forms) do
      if rest == f then return true end
    end
    return false
  end
  -- dinh dang tieu de la: so khop long (bo 1-3 ky tu cuoi cua ten)
  local cut = math.max(5, #m - 3)
  if cut > #m then cut = #m end
  return string.find(t, string.sub(m, 1, cut), 1, true) ~= nil
end

local function ensureQuest(entry)
  local key = entry.quest .. "#" .. entry.idx
  local vis, title = questInfo()
  if vis and (State.activeKey == key or (State.activeKey == nil and titleMatches(title, entry.mob))) then
    State.activeKey = key
    return true
  end
  if tick() < State.questBlockedUntil then return false end
  if not CommF then return false end
  if vis then
    pcall(function() CommF:InvokeServer("AbandonQuest") end)
    State.activeKey = nil
    task.wait(0.4)
  end
  setNote("Đi nhận quest: " .. entry.quest)
  flyTo(entry.pos + Vector3.new(0, 3, 0), 3)
  if not (Alive and Cfg.Enabled) then return false end
  pcall(function() CommF:InvokeServer("StartQuest", entry.quest, entry.idx) end)
  task.wait(0.8)
  vis, title = questInfo()
  -- title == "" nghia la khong doc duoc GUI: coi nhu thanh cong neu quest dang hien
  if vis and (title == "" or titleMatches(title, entry.mob)) then
    State.questFails = 0
    State.activeKey = key
    return true
  end
  State.questFails = State.questFails + 1
  if State.questFails >= 3 then
    State.questFails = 0
    State.questBlockedUntil = tick() + 90
    setNote("Không nhận được quest, farm không quest 90s")
  end
  return false
end

local function findTarget(mobName)
  local folder = enemiesFolder()
  local root = getRoot()
  if not folder or not root then return nil end
  local best, bd = nil, math.huge
  for _, e in ipairs(folder:GetChildren()) do
    if (not mobName) or string.find(e.Name, mobName, 1, true) then
      local h = e:FindFirstChildOfClass("Humanoid")
      local r = e:FindFirstChild("HumanoidRootPart")
      if h and r and h.Health > 0 then
        local d = (r.Position - root.Position).Magnitude
        if d < bd then best, bd = e, d end
      end
    end
  end
  return best
end

local function findSpawn(mobName, entry)
  local root = getRoot()
  local origin = workspace:FindFirstChild("_WorldOrigin")
  local folder = origin and origin:FindFirstChild("EnemySpawns")
  if folder and mobName and root then
    local best, bd = nil, math.huge
    for _, s in ipairs(folder:GetChildren()) do
      if string.find(s.Name, mobName, 1, true) and s:IsA("PVInstance") then
        local p = s:GetPivot().Position
        local d = (p - root.Position).Magnitude
        if d < bd then best, bd = p, d end
      end
    end
    if best then return best end
  end
  if entry then return entry.pos end
  return nil
end

local function bringMobs(target)
  local folder = enemiesFolder()
  local tr = target:FindFirstChild("HumanoidRootPart")
  if not folder or not tr then return end
  local base = tr.CFrame
  for _, e in ipairs(folder:GetChildren()) do
    if e ~= target and e.Name == target.Name then
      local r = e:FindFirstChild("HumanoidRootPart")
      local h = e:FindFirstChildOfClass("Humanoid")
      if r and h and h.Health > 0 and (r.Position - base.Position).Magnitude <= Cfg.BringRange then
        r.CFrame = base
        r.CanCollide = false
        h.WalkSpeed = 0
      end
    end
  end
end

----------------------------------------------------------------------
-- CHIEN DAU
----------------------------------------------------------------------
local KEYMAP = {Z = Enum.KeyCode.Z, X = Enum.KeyCode.X, C = Enum.KeyCode.C, V = Enum.KeyCode.V, F = Enum.KeyCode.F}
local KEYORDER = {"Z", "X", "C", "V", "F"}

local function skillKeys()
  local t = {}
  for _, k in ipairs(KEYORDER) do
    if Cfg["Sk" .. k] then t[#t + 1] = KEYMAP[k] end
  end
  return t
end

local function pressKey(k)
  VIM:SendKeyEvent(true, k, false, game)
  task.wait(Cfg.SkillHold)
  VIM:SendKeyEvent(false, k, false, game)
end

local function m1(tool)
  pcall(function() tool:Activate() end)
  pcall(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton1(Vector2.new(900, 500))
  end)
end

-- tra ve: dungSkill (true/false), loaiVuKhi
local function decideWeapon(h)
  if Cfg.Mode == "Mastery" then
    local mt = getTool(Cfg.MasteryWeapon)
    local capped = Cfg.MasteryLimit > 0 and masteryOf(mt) >= Cfg.MasteryLimit
    if mt and not capped then
      local pct = 100
      if h.MaxHealth > 0 then pct = h.Health / h.MaxHealth * 100 end
      if Cfg.MasteryWeapon == Cfg.DamageWeapon or pct <= Cfg.HpThreshold then
        return true, Cfg.MasteryWeapon
      end
      return false, Cfg.DamageWeapon
    end
  end
  return false, Cfg.MainWeapon
end

local function engage(target)
  local h = target:FindFirstChildOfClass("Humanoid")
  local tr = target:FindFirstChild("HumanoidRootPart")
  if not h or not tr then return end
  local t0, lastBring = tick(), 0
  while Alive and Cfg.Enabled and h.Health > 0 and tr.Parent and target.Parent do
    if tick() - t0 > 45 then setNote("Quái kẹt, bỏ qua"); break end
    local me = getHum()
    if not me or me.Health <= 0 then break end
    if Cfg.SafeMode and me.Health / me.MaxHealth * 100 < Cfg.SafeHp then break end

    local useSkills, tip = decideWeapon(h)
    State.follow = tr
    State.offset = Vector3.new(0, useSkills and Cfg.Height or Cfg.MeleeHeight, 0)

    if Cfg.BringMob and tick() - lastBring > 0.3 then
      lastBring = tick()
      pcall(bringMobs, target)
    end

    local tool = equip(tip)
    if not tool then
      setNote("Không có vũ khí: " .. tip)
      task.wait(0.5)
    elseif useSkills then
      setNote("Xả skill " .. tip)
      State.aimPart = tr
      for _, k in ipairs(skillKeys()) do
        if not (Alive and Cfg.Enabled and h.Health > 0) then break end
        pressKey(k)
        task.wait(Cfg.SkillDelay)
      end
      if tip ~= "Blox Fruit" then m1(tool) end
    else
      State.aimPart = nil
      m1(tool)
      task.wait(Cfg.AttackDelay)
    end
  end
  State.aimPart = nil
  State.follow = nil
end

local function retreat()
  local root = getRoot()
  if not root then return end
  setNote("An toàn: bay lên hồi máu")
  State.follow = nil
  State.goalPos = root.Position + Vector3.new(0, 150, 0)
  local t0 = tick()
  while Alive and Cfg.Enabled and tick() - t0 < 45 do
    local h = getHum()
    if not h or h.Health <= 0 then return end
    if h.Health / h.MaxHealth * 100 >= 80 then return end
    task.wait(0.5)
  end
end

local function farmStep()
  local hum, root = getHum(), getRoot()
  if not hum or not root or hum.Health <= 0 then
    setNote("Chờ hồi sinh...")
    task.wait(1)
    return
  end
  if Cfg.SafeMode and hum.Health / hum.MaxHealth * 100 < Cfg.SafeHp then
    retreat()
    return
  end

  local entry, mobName = nil, nil
  if Cfg.CustomMob ~= "" then
    mobName = Cfg.CustomMob
  elseif Cfg.Mode ~= "Nearest" then
    entry = pickQuest()
    if not entry then
      setNote("Không có dữ liệu quest cho Sea này")
      task.wait(1)
      return
    end
    mobName = entry.mob
  end

  if entry and Cfg.TakeQuest then ensureQuest(entry) end
  if not (Alive and Cfg.Enabled) then return end

  local target = findTarget(mobName)
  if not target then
    local sp = findSpawn(mobName, entry)
    if sp then
      setNote("Đi tới chỗ quái: " .. tostring(mobName))
      flyTo(sp + Vector3.new(0, Cfg.Height, 0), 3)
    else
      setNote("Không tìm thấy quái: " .. tostring(mobName))
    end
    task.wait(0.5)
    return
  end
  setNote("Đánh: " .. target.Name)
  engage(target)
end

local function stopMotion()
  State.follow = nil
  State.goalPos = nil
  State.aimPart = nil
  dropBV()
end

-- vong lap farm chinh
task.spawn(function()
  while Alive do
    if Cfg.Enabled then
      local ok, err = pcall(farmStep)
      if not ok then
        setNote("Lỗi: " .. tostring(err))
        task.wait(1)
      end
    else
      setNote("Đang tắt")
    end
    task.wait(0.1)
  end
end)

-- vong lap phu: haki, cong diem, boost sim radius
local function boostSim()
  if sethidden then pcall(sethidden, lp, "SimulationRadius", math.huge) end
  pcall(function() lp.MaximumSimulationRadius = math.huge end)
end

task.spawn(function()
  local lastHaki, lastStat, lastSim = 0, 0, 0
  while Alive do
    local now = tick()
    if Cfg.Enabled and CommF then
      if Cfg.AutoHaki and now - lastHaki > 6 then
        lastHaki = now
        pcall(function()
          local c = lp.Character
          if c and not c:FindFirstChild("HasBuso") then CommF:InvokeServer("Buso") end
        end)
      end
      if Cfg.AutoStats and now - lastStat > 4 then
        lastStat = now
        pcall(function()
          local pts = Data.Points.Value
          if pts and pts > 0 then CommF:InvokeServer("AddPoint", Cfg.StatTarget, pts) end
        end)
      end
      if Cfg.BringMob and now - lastSim > 10 then
        lastSim = now
        boostSim()
      end
    end
    task.wait(1)
  end
end)

Conns[#Conns + 1] = lp.Idled:Connect(function()
  if not Cfg.AntiAfk then return end
  pcall(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new(0, 0))
  end)
end)

local function applyFps(on)
  if not on then return end
  pcall(function()
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 9e9
    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    workspace.Terrain.Decoration = false
  end)
end
if Cfg.FpsBoost then applyFps(true) end

----------------------------------------------------------------------
-- TU KIEM TRA (chay luc nap script va khi bam nut "Kiem tra")
----------------------------------------------------------------------
local function SelfCheck()
  local out, ok, bad = {}, 0, 0
  local function chk(cond, good, fail)
    if cond then
      ok = ok + 1
      out[#out + 1] = "[OK] " .. good
    else
      bad = bad + 1
      out[#out + 1] = "[!] " .. fail
    end
  end

  chk(Data ~= nil, "Dữ liệu người chơi (lp.Data)", "Không thấy lp.Data")
  chk(CommF ~= nil, "Remote CommF_", "Không thấy CommF_: quest/haki/cộng điểm sẽ không chạy")
  chk(Data and Data:FindFirstChild("Level") ~= nil, "Level = " .. getLevel(), "Không đọc được Data.Level")
  chk(Data and Data:FindFirstChild("Points") ~= nil, "Data.Points (tự cộng điểm)", "Không thấy Data.Points")

  local sea = curSea()
  chk(SEA_BY_PLACE[game.PlaceId] ~= nil, "Nhận diện Sea " .. sea .. " theo PlaceId",
      "PlaceId " .. tostring(game.PlaceId) .. " lạ → đang đoán Sea " .. sea .. " theo level, hãy chọn Sea thủ công")

  -- bang quest: dinh dang, level tang dan, khong trung
  local qerr = 0
  for s = 1, 3 do
    local list, prev, seen = QUESTS[s], -1, {}
    if not list or #list == 0 then qerr = qerr + 1 else
      for _, q in ipairs(list) do
        if q.min <= prev or seen[q.quest .. q.idx] or (q.idx ~= 1 and q.idx ~= 2) then qerr = qerr + 1 end
        prev = q.min
        seen[q.quest .. q.idx] = true
      end
    end
  end
  chk(qerr == 0, "Bảng quest Sea1/2/3 hợp lệ (" .. #QUESTS[1] .. "/" .. #QUESTS[2] .. "/" .. #QUESTS[3] .. " mốc)",
      "Bảng quest có " .. qerr .. " lỗi (level không tăng / trùng / thiếu)")

  local e, idx = pickQuest()
  chk(e ~= nil, "Quest hiện tại: " .. (e and (e.mob .. " [" .. e.quest .. " #" .. e.idx .. "]") or ""), "Không chọn được quest")
  local list = QUESTS[sea]
  chk(list and getLevel() >= list[1].min, "Level hợp với Sea " .. sea,
      "Level " .. getLevel() .. " thấp hơn mức đầu Sea " .. sea .. " (" .. (list and list[1].min or "?") .. ")")

  chk(enemiesFolder() ~= nil, "workspace.Enemies", "Không thấy workspace.Enemies")
  local origin = workspace:FindFirstChild("_WorldOrigin")
  chk(origin and origin:FindFirstChild("EnemySpawns") ~= nil, "EnemySpawns (tìm chỗ quái)",
      "Không thấy EnemySpawns: sẽ dùng tọa độ NPC quest để tìm quái")
  local pg = lp:FindFirstChild("PlayerGui")
  local main = pg and pg:FindFirstChild("Main")
  chk(main and main:FindFirstChild("Quest") ~= nil, "GUI Quest (kiểm tra nhận quest)", "Không thấy Main.Quest")

  chk(VIM ~= nil, "VirtualInputManager (bấm phím skill)", "Thiếu VirtualInputManager")
  chk(sethidden ~= nil, "sethiddenproperty (Bring Mob)", "Executor thiếu sethiddenproperty: Bring Mob có thể yếu")
  chk(writefile ~= nil and readfile ~= nil, "Lưu cấu hình (writefile)", "Không lưu được cấu hình")

  for _, tip in ipairs(WEAPON_TYPES) do
    local t = getTool(tip)
    chk(t ~= nil, tip .. ": " .. (t and t.Name or ""), "Chưa có vũ khí loại " .. tip)
  end

  local mt = getTool(Cfg.MasteryWeapon)
  chk(mt == nil or mt:FindFirstChild("Level") ~= nil,
      "Mastery " .. Cfg.MasteryWeapon .. " = " .. masteryOf(mt), "Vũ khí mastery không có giá trị Level")

  local lim = 0
  for k, r in pairs(LIMITS) do
    if type(Cfg[k]) ~= "number" or Cfg[k] < r[1] or Cfg[k] > r[2] then lim = lim + 1 end
  end
  chk(lim == 0, "Mọi thông số số nằm trong giới hạn", lim .. " thông số ngoài giới hạn")
  chk(#skillKeys() > 0, "Có ít nhất 1 phím skill được bật", "Đang tắt hết phím skill Z/X/C/V/F")

  local head = "Kết quả: " .. ok .. " OK, " .. bad .. " cảnh báo"
  return head .. "\n" .. table.concat(out, "\n")
end

----------------------------------------------------------------------
-- GIAO DIEN (mobile: nut lon, keo duoc, thu nho duoc)
----------------------------------------------------------------------
local C = {
  bg = Color3.fromRGB(24, 26, 33), bar = Color3.fromRGB(38, 41, 52), row = Color3.fromRGB(46, 50, 63),
  on = Color3.fromRGB(46, 160, 100), off = Color3.fromRGB(70, 74, 90), txt = Color3.fromRGB(235, 238, 245),
  sub = Color3.fromRGB(150, 156, 175), acc = Color3.fromRGB(80, 130, 230), red = Color3.fromRGB(200, 70, 70),
}
local FONT = Enum.Font.SourceSansSemibold

local function mk(class, props, parent)
  local o = Instance.new(class)
  for k, v in pairs(props) do o[k] = v end
  if parent then o.Parent = parent end
  return o
end
local function corner(o, r) mk("UICorner", {CornerRadius = UDim.new(0, r or 6)}, o) end

local gui = mk("ScreenGui", {Name = "BFFarmV2", ResetOnSpawn = false, DisplayOrder = 999})
local okp = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not okp or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

local win = mk("Frame", {Size = UDim2.fromOffset(280, 400), Position = UDim2.fromOffset(12, 70),
  BackgroundColor3 = C.bg, BorderSizePixel = 0, Active = true}, gui)
corner(win, 8)
local bar = mk("Frame", {Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.bar, BorderSizePixel = 0}, win)
corner(bar, 8)
mk("TextLabel", {Size = UDim2.new(1, -80, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
  Text = "BF Farm v2  (Sea 1-2-3)", TextColor3 = C.txt, Font = FONT, TextSize = 15,
  TextXAlignment = Enum.TextXAlignment.Left}, bar)
local btnMin = mk("TextButton", {Size = UDim2.fromOffset(30, 24), Position = UDim2.new(1, -68, 0, 4),
  BackgroundColor3 = C.off, Text = "–", TextColor3 = C.txt, Font = FONT, TextSize = 18}, bar)
local btnClose = mk("TextButton", {Size = UDim2.fromOffset(30, 24), Position = UDim2.new(1, -34, 0, 4),
  BackgroundColor3 = C.red, Text = "X", TextColor3 = C.txt, Font = FONT, TextSize = 14}, bar)
corner(btnMin, 5); corner(btnClose, 5)

local body = mk("ScrollingFrame", {Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -36),
  BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 0),
  AutomaticCanvasSize = Enum.AutomaticSize.Y}, win)
mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
  HorizontalAlignment = Enum.HorizontalAlignment.Center}, body)
mk("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8)}, body)

-- keo bang
local dragging, dragStart, startPos = false, nil, nil
bar.InputBegan:Connect(function(i)
  if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
    dragging, dragStart, startPos = true, i.Position, win.Position
    i.Changed:Connect(function()
      if i.UserInputState == Enum.UserInputState.End then dragging = false end
    end)
  end
end)
Conns[#Conns + 1] = UIS.InputChanged:Connect(function(i)
  if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
    local d = i.Position - dragStart
    win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
  end
end)

local minimized = false
btnMin.Activated:Connect(function()
  minimized = not minimized
  body.Visible = not minimized
  win.Size = minimized and UDim2.fromOffset(280, 34) or UDim2.fromOffset(280, 400)
end)

local order = 0
local function nextOrder() order = order + 1; return order end

local function section(text)
  mk("TextLabel", {Size = UDim2.new(1, -8, 0, 22), BackgroundTransparency = 1, Text = "— " .. text .. " —",
    TextColor3 = C.acc, Font = FONT, TextSize = 14, LayoutOrder = nextOrder()}, body)
end

local function button(text, color, fn)
  local b = mk("TextButton", {Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = color, Text = text,
    TextColor3 = C.txt, Font = FONT, TextSize = 14, LayoutOrder = nextOrder()}, body)
  corner(b)
  b.Activated:Connect(fn)
  return b
end

local function toggle(text, key, onChange)
  local b = mk("TextButton", {Size = UDim2.new(1, -8, 0, 28), TextColor3 = C.txt, Font = FONT, TextSize = 13,
    LayoutOrder = nextOrder()}, body)
  corner(b)
  local function refresh()
    b.Text = text .. ": " .. (Cfg[key] and "BẬT" or "TẮT")
    b.BackgroundColor3 = Cfg[key] and C.on or C.off
  end
  refresh()
  b.Activated:Connect(function()
    Cfg[key] = not Cfg[key]
    refresh()
    if onChange then onChange(Cfg[key]) end
    saveCfg()
  end)
end

local function cycle(text, key, options)
  local b = mk("TextButton", {Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = C.row, TextColor3 = C.txt,
    Font = FONT, TextSize = 13, LayoutOrder = nextOrder()}, body)
  corner(b)
  local function refresh() b.Text = text .. ": " .. tostring(Cfg[key]) .. "  ▸" end
  refresh()
  b.Activated:Connect(function()
    local at = 1
    for i, o in ipairs(options) do if o == Cfg[key] then at = i end end
    Cfg[key] = options[(at % #options) + 1]
    refresh()
    saveCfg()
  end)
end

local function stepper(text, key, step)
  local lim = LIMITS[key]
  local f = mk("Frame", {Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = C.row, BorderSizePixel = 0,
    LayoutOrder = nextOrder()}, body)
  corner(f)
  local lbl = mk("TextLabel", {Size = UDim2.new(1, -74, 1, 0), Position = UDim2.fromOffset(8, 0),
    BackgroundTransparency = 1, TextColor3 = C.txt, Font = FONT, TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left}, f)
  local function refresh() lbl.Text = text .. ": " .. tostring(Cfg[key]) end
  refresh()
  local function bump(sign)
    local v = Cfg[key] + sign * step
    v = math.floor(v * 100 + 0.5) / 100
    Cfg[key] = math.clamp(v, lim[1], lim[2])
    refresh()
    saveCfg()
  end
  local minus = mk("TextButton", {Size = UDim2.fromOffset(30, 24), Position = UDim2.new(1, -66, 0, 2),
    BackgroundColor3 = C.off, Text = "-", TextColor3 = C.txt, Font = FONT, TextSize = 18}, f)
  local plus = mk("TextButton", {Size = UDim2.fromOffset(30, 24), Position = UDim2.new(1, -34, 0, 2),
    BackgroundColor3 = C.off, Text = "+", TextColor3 = C.txt, Font = FONT, TextSize = 18}, f)
  corner(minus, 5); corner(plus, 5)
  minus.Activated:Connect(function() bump(-1) end)
  plus.Activated:Connect(function() bump(1) end)
end

local function input(placeholder, key)
  local box = mk("TextBox", {Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = C.row, TextColor3 = C.txt,
    PlaceholderText = placeholder, PlaceholderColor3 = C.sub, Text = Cfg[key], Font = FONT, TextSize = 13,
    ClearTextOnFocus = false, LayoutOrder = nextOrder()}, body)
  corner(box)
  box.FocusLost:Connect(function()
    Cfg[key] = box.Text
    saveCfg()
  end)
end

local function infoLabel(height)
  return mk("TextLabel", {Size = UDim2.new(1, -8, 0, height), BackgroundColor3 = C.row, TextColor3 = C.sub,
    Font = Enum.Font.SourceSans, TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = nextOrder()}, body)
end

-- ===== bo cuc =====
local statusLbl = infoLabel(62)
corner(statusLbl)
toggle("▶ FARM", "Enabled", function(on)
  if on then boostSim() else stopMotion() end
end)
cycle("Chế độ", "Mode", {"Level", "Mastery", "Nearest"})
cycle("Sea", "Sea", {"Auto", "1", "2", "3"})
toggle("Nhận quest", "TakeQuest")
stepper("Bậc quest (âm = dễ hơn)", "TierOffset", 1)
input("Tên quái tùy chọn (bỏ trống = theo quest)", "CustomMob")

section("VŨ KHÍ / MASTERY")
cycle("Vũ khí farm level", "MainWeapon", WEAPON_TYPES)
cycle("Vũ khí lên mastery", "MasteryWeapon", WEAPON_TYPES)
cycle("Vũ khí đánh mòn máu", "DamageWeapon", WEAPON_TYPES)
stepper("Xả skill khi máu quái ≤ %", "HpThreshold", 5)
stepper("Dừng ở mastery (0 = không)", "MasteryLimit", 50)
toggle("Skill Z", "SkZ"); toggle("Skill X", "SkX"); toggle("Skill C", "SkC")
toggle("Skill V", "SkV"); toggle("Skill F", "SkF")
stepper("Giữ phím skill (s)", "SkillHold", 0.05)
stepper("Nghỉ giữa skill (s)", "SkillDelay", 0.05)
stepper("Nhịp đánh thường (s)", "AttackDelay", 0.02)

section("DI CHUYỂN / ĐÁNH")
stepper("Tốc độ bay", "Speed", 25)
stepper("Độ cao khi xả skill", "Height", 1)
stepper("Độ cao khi đánh thường", "MeleeHeight", 1)
toggle("Xuyên vật thể (Noclip)", "Noclip")
toggle("Gom quái (Bring Mob)", "BringMob")
stepper("Tầm gom quái", "BringRange", 50)
toggle("Camera ngắm quái khi xả skill", "AimCamera")

section("TIỆN ÍCH")
toggle("Tự bật Haki vũ trang", "AutoHaki")
toggle("Tự cộng điểm", "AutoStats")
cycle("Cộng vào", "StatTarget", STAT_TYPES)
toggle("Chế độ an toàn (bay lên hồi máu)", "SafeMode")
stepper("Ngưỡng máu an toàn %", "SafeHp", 5)
toggle("Chống AFK", "AntiAfk")
toggle("Giảm đồ họa (FPS)", "FpsBoost", applyFps)

section("KIỂM TRA")
local reportLbl = infoLabel(40)
reportLbl.AutomaticSize = Enum.AutomaticSize.Y
reportLbl.Size = UDim2.new(1, -8, 0, 40)
corner(reportLbl)
local function runCheck()
  local ok, res = pcall(SelfCheck)
  if not ok then res = "Self-check lỗi: " .. tostring(res) end
  reportLbl.Text = res
  print("[BF Farm v2]\n" .. res)
end
button("Chạy kiểm tra lại", C.acc, runCheck)

-- cap nhat dong trang thai
task.spawn(function()
  while Alive do
    local mt = getTool(Cfg.MasteryWeapon)
    local e = pickQuest()
    statusLbl.Text = "Sea " .. tostring(curSea()) .. "  |  Lv " .. getLevel() .. "  |  " .. Cfg.Mode
      .. "\nQuái: " .. (Cfg.CustomMob ~= "" and Cfg.CustomMob or (e and e.mob or "-"))
      .. "  |  Mastery " .. Cfg.MasteryWeapon .. ": " .. masteryOf(mt)
      .. "\n" .. State.note
    task.wait(0.5)
  end
end)

----------------------------------------------------------------------
-- DUNG / XUAT API
----------------------------------------------------------------------
local function Stop()
  Alive = false
  Cfg.Enabled = false
  for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
  pcall(function() RunService:UnbindFromRenderStep("BFFarmAim") end)
  dropBV()
  pcall(function() gui:Destroy() end)
  env.BFFarmStop = nil
  env.BFFarm = nil
end
btnClose.Activated:Connect(Stop)

env.BFFarmStop = Stop
env.BFFarm = {Cfg = Cfg, State = State, Stop = Stop, SelfCheck = SelfCheck, Quests = QUESTS,
  PickQuest = pickQuest, CurSea = curSea, TitleMatches = titleMatches}

runCheck()
