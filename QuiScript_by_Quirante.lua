-- QuiScript by Quirante
-- Standalone Roblox Client LocalScript (Universal + Deep Game Detection & Services)
-- Place in StarterPlayer > StarterPlayerScripts (Roblox Studio) or execute as a client LocalScript.
-- All feature toggles start OFF by default.

-- 0 = Universal (works on any game). Set to a specific PlaceId/GameId to restrict.
local ALLOWED_GAME_ID = 0
if ALLOWED_GAME_ID ~= 0 and game.GameId ~= ALLOWED_GAME_ID and game.PlaceId ~= ALLOWED_GAME_ID then
    return
end

-- Services (grouped to keep top-level local count well below Luau's 200-local limit)
local Svc = {
    Players = game:GetService("Players"),
    UserInputService = game:GetService("UserInputService"),
    RunService = game:GetService("RunService"),
    ReplicatedStorage = game:GetService("ReplicatedStorage"),
    TeleportService = game:GetService("TeleportService"),
    MarketplaceService = game:GetService("MarketplaceService"),
    Teams = game:GetService("Teams"),
    CollectionService = game:GetService("CollectionService"),
    HttpService = game:GetService("HttpService"),
}

local LocalPlayer = Svc.Players.LocalPlayer
if not LocalPlayer then
    warn("[QuiScript by Quirante] Must run as a client LocalScript (Players.LocalPlayer is nil on server/Command Bar).")
    return
end

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Clean up any previous QuiScript instance
if type(_G.__QuiScriptCleanup) == "function" then
    pcall(_G.__QuiScriptCleanup)
end
local oldGui = PlayerGui:FindFirstChild("QuiScriptUI")
if oldGui then oldGui:Destroy() end
local oldHlFolder = workspace:FindFirstChild("QuiScriptHighlights")
if oldHlFolder then oldHlFolder:Destroy() end

-- Palette (Obsidian Dark + Crimson Neon)
local Col = {
    CRIMSON = Color3.fromRGB(239, 26, 36),
    DEEP = Color3.fromRGB(9, 9, 11),
    PANEL = Color3.fromRGB(16, 16, 20),
    PANEL2 = Color3.fromRGB(23, 23, 28),
    BORDER = Color3.fromRGB(40, 40, 48),
    WHITE = Color3.fromRGB(246, 246, 250),
    MUTED = Color3.fromRGB(148, 148, 162),
    GREEN = Color3.fromRGB(55, 230, 135),
    CYAN = Color3.fromRGB(55, 215, 255),
    GOLD = Color3.fromRGB(255, 210, 65),
    MAGENTA = Color3.fromRGB(255, 85, 220),
    ROLES = {
        Murderer = Color3.fromRGB(255, 45, 85),
        Sheriff = Color3.fromRGB(55, 170, 255),
        Imposter = Color3.fromRGB(255, 145, 35),
        ["Shape Shifter"] = Color3.fromRGB(255, 220, 50),
        Anomaly = Color3.fromRGB(195, 65, 255),
        Monster = Color3.fromRGB(255, 80, 65),
        NPC = Color3.fromRGB(90, 225, 255),
        Player = Color3.fromRGB(235, 235, 245),
        Fruit = Color3.fromRGB(255, 90, 220),
        Item = Color3.fromRGB(255, 215, 65),
        Teammate = Color3.fromRGB(55, 230, 135),
        Enemy = Color3.fromRGB(255, 70, 85),
    },
}

-- Connection, lifecycle & runtime containers
local Runtime = {
    connections = {},
    unloaded = false,
    accent = Col.CRIMSON,
    mainOpen = true,
    minimized = false,

    -- Character / Physics runtime
    savedTP = nil,
    noclipOriginals = {},
    antiFlingOriginals = {},
    hitboxOriginals = {},
    hitboxExtraParts = {},
    walkPads = {},
    cachedFireParts = {},
    lastFireScan = 0,
    voidAirY = nil,

    -- Free Cam runtime
    freeCamOrigType = nil,
    freeCamOrigAnchored = nil,
    freeCamOrigCF = nil,
    freeCamCF = CFrame.new(),
    freeCamYaw = 0,
    freeCamPitch = 0,
    freeCamDragging = false,
    freeCamLastInput = nil,

    -- Fling self-safe runtime
    flingActive = false,
    flingReturnCF = nil,
    flingOrigStates = nil,

    -- Lower-feet Fly-With + Jump Freeze runtime
    feetTargetLastPos = nil,
    feetTargetWasAir = false,
    feetFrozenPos = nil,
    feetOrigStates = nil,
    feetJumpSyncActive = false,

    -- Ride on Block runtime
    rideBlockPart = nil,
    rideBlockBox = nil,
    rideBlockPickArmed = false,

    -- Scanner runtime
    scannerFlashBox = nil,
    scannerHistory = {},

    -- ESP caches
    espPlayerObjects = {},
    espEntityObjects = {},
    espItemObjects = {},
    espFruitObjects = {},
    cachedItems = {},
    cachedFruits = {},
    cachedEntities = {},
    cachedLootDrops = {},
    lastWorldScan = 0,

    -- Deep Game Detection & Role Listeners
    roleListeners = {},
    detectedTools = {},
    detectedRemotes = {
        grab = {},
        pickup = {},
        heal = {},
        loot = {},
        farm = {},
        mine = {},
        chop = {},
        equipTool = {},
        role = {},
    },
    fakeTools = {},
    fakeToolConns = {},
    safeChatConns = {},
    autoShootLastFire = 0,
    autoActionLastTick = 0,
    fastClickHolding = false,
    uiClickBlockUntil = 0,
}

-- ALL feature toggles strictly start OFF (false)
local State = {
    -- Movement & Physics (Player tab)
    speedOn = false,
    speed = 60,
    jumpOn = false,
    jump = 60,
    infiniteJump = false,
    noclip = false,
    fly = false,
    flySpeed = 60,
    slowFall = false,
    slowFallSpeed = 10,
    freeCam = false,
    freeCamSpeed = 60,
    autoFastClick = false,
    fastClickCps = 25,

    -- Walk on surfaces
    walkOnWater = false,
    walkOnLava = false,
    walkOnFire = false,
    walkOnVoid = false,

    -- Ride on block
    rideOnBlock = false,
    rideBlockHeight = 3.35,
    rideBlockRange = 45,

    -- Combat, Hitbox, Fling & Trolls (Combat tab)
    antiFling = false,
    hitboxOn = false,
    hitboxSize = 10,
    hitboxVisual = false,
    hitboxEnemiesOnly = false,
    hitboxSelectedOnly = false,
    selectedPlayer = nil,
    flingBusy = false,

    -- Specific 5 Troll / Follow modes
    trollSitHead = false,
    trollFollowSide = false,
    trollSitBack = false,
    trollLayFeet = false,
    trollFeetFlyJump = false,
    trollJumpSync = false,

    -- Auto Shoot & Auto Game Player Mechanics
    autoShootMurderer = false,
    autoShootNonTeam = false,
    autoShootDelay = 0.35,
    autoShootRange = 300,
    autoGrabPlayer = false,
    autoPickupPlayer = false,
    autoHealSelf = false,
    autoHealOthers = false,
    autoHealThreshold = 80,
    autoHealTeammatesOnly = false,

    -- ESP (all styles & categories start OFF)
    espHighlight = false,
    espSkeleton = false,
    espNameDist = false,
    espPlayers = false,
    espItems = false,
    espFruits = false,
    espNpcsMonsters = false,
    espAnomalies = false,
    espMurderer = false,
    espSheriff = false,
    espImposter = false,
    espShapeShifter = false,
    espMonster = false,

    -- World Auto-Actions (World tab)
    autoLootAll = false,
    autoLootRange = 500,
    autoFarm = false,
    autoFarmRange = 400,
    autoMine = false,
    autoMineFilter = "Stone, Coal, Iron, Gold, Diamond, Ore, Crystal",
    autoMineAll = false,
    autoMineRange = 500,
    autoChop = false,
    autoChopFilter = "Tree, Wood, Log, Oak, Pine, Palm, Birch, Timber, Trunk",
    autoChopRange = 500,

    -- Teleport & Smart Item/Box Table (Teleport tab)
    clickTpTool = false,
    boxSearchText = "Treasure, Chest, Box, Crate, Coin, Gem, Loot",
    boxStrictExact = false,
    boxAutoTpTake = false,

    -- Tap Scanner (Scanner tab)
    tapScanner = false,

    -- Camera (Camera tab — all toggles start OFF)
    forceThirdPerson = false,
    forceFirstPerson = false,
    povFov = 70,
    camLock = false,
    camClosest = false,
    camClosestEnemiesOnly = false,
    camDistance = 150,
    camFovRadius = 80,
    camSmoothness = 0.35,
    showFovCircle = false,

    -- Safe Chat & Premium Fake Usable Tools (Chat & Tools tab)
    safeChat = false,
    fakePremiumTools = false,
}

-- UI references container
local UI = {
    gui = nil,
    espOverlay = nil,
    fovCircle = nil,
    fovStroke = nil,
    toastHolder = nil,
    windowGlow = nil,
    main = nil,
    content = nil,
    tabBar = nil,
    minimizeButton = nil,
    pages = {},
    tabButtons = {},
    tabIndicators = {},
    playerListFrames = {},
    playerButtons = {},
    flingStatusLabel = nil,
    trollStatusLabel = nil,
    trollControls = {},
    rideStatusLabel = nil,
    autoCombatStatusLabel = nil,
    worldStatusLabel = nil,
    tpStatusLabel = nil,
    gameInfoLabel = nil,
    boxTableScroll = nil,
    boxStatusLabel = nil,
    boxSearchBox = nil,
    scannerResultLabel = nil,
    scannerHistoryLabel = nil,
    safeChatLogScroll = nil,
    safeChatInput = nil,
    safeChatStatusLabel = nil,
    safeChatHistory = {},
    premiumStatusLabel = nil,
    premiumDetectedLabel = nil,
    premiumCmdBox = nil,
    premiumLogScroll = nil,
    premiumLogLines = {},
    refreshPlayerLists = nil,
    refreshBoxTable = nil,
    refreshGameBanner = nil,
    refreshPremiumDetected = nil,
    clickTpToolInst = nil,
    clickTpConn = nil,
    espControls = {},
    quickResetAll = nil,
}

local GameProfile = {
    name = "Scanning...",
    placeId = game.PlaceId,
    gameId = game.GameId,
    genre = "Universal",
    scanned = false,
    teamsActive = false,
}

-- Forward declarations
local cleanupScript

local function track(conn)
    if conn then
        table.insert(Runtime.connections, conn)
    end
    return conn
end

-- Workspace folder for ESP Highlights & SelectionBoxes
local highlightFolder = Instance.new("Folder")
highlightFolder.Name = "QuiScriptHighlights"
highlightFolder.Parent = workspace

-- ============================================================================
-- CORE HELPERS (Defined upfront so every system can safely call them)
-- ============================================================================
local function getCamera()
    return workspace.CurrentCamera
end

local function getCharacter()
    return LocalPlayer.Character
end

local function getHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getBackpack()
    return LocalPlayer:FindFirstChildOfClass("Backpack")
end

Runtime.origWalkSpeed = 16
Runtime.origJumpPower = 50
task.spawn(function()
    local hum = getHumanoid()
    if hum then
        Runtime.origWalkSpeed = hum.WalkSpeed
        Runtime.origJumpPower = hum.JumpPower
    end
end)

local function isPlayerCharacter(inst)
    if not inst then return false end
    if LocalPlayer.Character and inst:IsDescendantOf(LocalPlayer.Character) then
        return true
    end
    for _, p in ipairs(Svc.Players:GetPlayers()) do
        if p.Character and inst:IsDescendantOf(p.Character) then
            return true
        end
    end
    return false
end

local function isHelperInstance(inst)
    if not inst then return false end
    local nm = inst.Name
    return nm == "QuiSafetyBlock" or nm == "QuiWaterPad" or nm == "QuiLavaPad"
        or nm == "QuiFirePad" or nm == "QuiVoidPad" or nm == "QuiHitboxWeld"
        or nm == "TouchHitbox"
end

local function hasActiveTeams()
    local nonNeutral = 0
    for _, p in ipairs(Svc.Players:GetPlayers()) do
        if p.Team and not p.Neutral then
            nonNeutral += 1
        end
    end
    return (#Svc.Teams:GetTeams() >= 2 and nonNeutral >= 2)
end

local function getTeamRelation(player)
    if not player or player == LocalPlayer then return "Self" end
    if hasActiveTeams() then
        if player.Team and LocalPlayer.Team and player.Team == LocalPlayer.Team then
            return "Teammate"
        elseif player.Team and not player.Neutral then
            return "Enemy"
        end
        return "Neutral"
    end
    local attrTeam = player:GetAttribute("Team") or player:GetAttribute("Role")
    local myAttr = LocalPlayer:GetAttribute("Team") or LocalPlayer:GetAttribute("Role")
    if type(attrTeam) == "string" and type(myAttr) == "string" and attrTeam ~= "" and myAttr ~= "" then
        local lowA, lowM = attrTeam:lower(), myAttr:lower()
        if lowA == lowM then
            return "Teammate"
        end
        if lowA == "murderer" or lowA == "imposter" or lowA == "impostor"
            or lowA == "anomaly" or lowA == "monster" or lowA == "killer"
            or lowA == "beast" or lowA == "shapeshifter" then
            return "Enemy"
        end
        if lowM == "murderer" or lowM == "sheriff" or lowM == "innocent"
            or lowM == "crewmate" or lowM == "hunter" then
            return "Enemy"
        end
    end
    return "Neutral"
end

-- Classify role text into standardized role names
local function matchRoleFromText(raw)
    if type(raw) ~= "string" or raw == "" then return nil end
    local low = raw:lower()
    if low:find("murder") or low:find("killer") or low:find("slasher")
        or low:find("assassin") or low:find("knife") or low:find("dagger")
        or low:find("butcher") or low:find("stab") then
        return "Murderer"
    end
    if low:find("sheriff") or low:find("revolver") or low:find("deputy")
        or low:find("marshal") or low:find("lawman") or low:find("detective")
        or low:find("hero") or low:find("gun") or low:find("pistol") then
        return "Sheriff"
    end
    if low:find("shapeshift") or low:find("shape_shift") or low:find("shape shift")
        or low:find("shift") or low:find("morph") or low:find("mimic")
        or low:find("doppel") or low:find("disguis") or low:find("changeling")
        or low:find("skinwalker") or low:find("imitator") then
        return "Shape Shifter"
    end
    if low:find("imposter") or low:find("impostor") or low:find("traitor")
        or low:find("saboteur") or low:find("jester") or low:find("spy") then
        return "Imposter"
    end
    if low:find("anomaly") or low:find("anomal") or low:find("entity")
        or low:find("nextbot") or low:find("cryptid") or low:find("scp")
        or low:find("paranormal") or low:find("glitch") or low:find("stalker")
        or low:find("apparition") or low:find("specter") then
        return "Anomaly"
    end
    if low:find("monster") or low:find("beast") or low:find("creature")
        or low:find("boss") or low:find("zombie") or low:find("demon")
        or low:find("ogre") or low:find("goblin") or low:find("skeleton")
        or low:find("spider") or low:find("dragon") or low:find("golem")
        or low:find("wolf") or low:find("vampire") or low:find("werewolf")
        or low:find("ghoul") or low:find("infected") or low:find("mutant")
        or low:find("alien") or low:find("predator") or low:find("horror") then
        return "Monster"
    end
    return nil
end

-- Detect player role across Team, Attributes, Tools, Backpack, Character children, Overhead BillboardGuis, and Passive Remote Listeners
local function detectPlayerRole(player)
    if not player then return nil, nil end
    local char = player.Character

    -- 1. Cached passive RemoteEvent role hints
    if Runtime.roleListeners[player] then
        local r = Runtime.roleListeners[player]
        return r, Col.ROLES[r]
    end

    -- 2. Team name
    if player.Team then
        local r = matchRoleFromText(player.Team.Name)
        if r then return r, Col.ROLES[r] end
    end

    -- 3. Player & Character Attributes
    local function checkInstanceMetadata(inst)
        if not inst then return nil end
        local okAttrs, attrs = pcall(function() return inst:GetAttributes() end)
        if okAttrs and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                local ks = tostring(k):lower()
                local vs = tostring(v):lower()
                if type(v) == "boolean" and v then
                    local r = matchRoleFromText(ks)
                    if r then return r end
                elseif type(v) == "string" or type(v) == "number" then
                    if ks:find("role") or ks:find("team") or ks:find("type") or ks:find("class")
                        or ks:find("status") or ks:find("trait") or ks:find("morph") or ks:find("disguise") then
                        local r = matchRoleFromText(vs)
                        if r then return r end
                    end
                end
            end
        end
        for _, child in ipairs(inst:GetChildren()) do
            if child:IsA("StringValue") then
                local cn = child.Name:lower()
                if cn:find("role") or cn:find("team") or cn:find("type") or cn:find("class") or cn:find("status") then
                    local r = matchRoleFromText(child.Value)
                    if r then return r end
                end
            elseif child:IsA("BoolValue") and child.Value then
                local r = matchRoleFromText(child.Name)
                if r then return r end
            elseif child:IsA("Tool") then
                local r = matchRoleFromText(child.Name)
                if r then return r end
            elseif child:IsA("BillboardGui") then
                for _, d in ipairs(child:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Text ~= "" then
                        local r = matchRoleFromText(d.Text)
                        if r then return r end
                    end
                end
            end
        end
        -- CollectionService tags
        local okTags, tags = pcall(function() return Svc.CollectionService:GetTags(inst) end)
        if okTags and type(tags) == "table" then
            for _, tg in ipairs(tags) do
                local r = matchRoleFromText(tg)
                if r then return r end
            end
        end
        return nil
    end

    local rMeta = checkInstanceMetadata(player)
    if rMeta then return rMeta, Col.ROLES[rMeta] end
    if char then
        local rChar = checkInstanceMetadata(char)
        if rChar then return rChar, Col.ROLES[rChar] end
    end

    -- 4. Backpack Tools (e.g., Murderer knife / Sheriff gun)
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp then
        for _, item in ipairs(bp:GetChildren()) do
            if item:IsA("Tool") then
                local r = matchRoleFromText(item.Name)
                if r then return r, Col.ROLES[r] end
            end
        end
    end

    -- 5. Character Name fallback
    if char then
        local rName = matchRoleFromText(char.Name)
        if rName then return rName, Col.ROLES[rName] end
    end

    return nil, nil
end

-- Classify non-player workspace Model (Monster, Anomaly, Shape Shifter, Imposter, Murderer, Sheriff, or NPC)
local function classifyNonPlayerModel(model)
    if not model or not model:IsA("Model") then return nil, nil end
    if Svc.Players:GetPlayerFromCharacter(model) then return nil, nil end
    if isPlayerCharacter(model) then return nil, nil end

    local hum = model:FindFirstChildOfClass("Humanoid")
    local combined = model.Name

    local okAttrs, attrs = pcall(function() return model:GetAttributes() end)
    if okAttrs and type(attrs) == "table" then
        for k, v in pairs(attrs) do
            combined = combined .. " " .. tostring(k) .. " " .. tostring(v)
        end
    end
    local okTags, tags = pcall(function() return Svc.CollectionService:GetTags(model) end)
    if okTags and type(tags) == "table" then
        combined = combined .. " " .. table.concat(tags, " ")
    end
    for _, c in ipairs(model:GetChildren()) do
        if c:IsA("StringValue") then
            combined = combined .. " " .. c.Name .. " " .. c.Value
        elseif c:IsA("BillboardGui") then
            for _, d in ipairs(c:GetDescendants()) do
                if d:IsA("TextLabel") and d.Text ~= "" then
                    combined = combined .. " " .. d.Text
                end
            end
        end
    end

    local role = matchRoleFromText(combined)
    if role then
        return role, Col.ROLES[role]
    end
    if hum then
        return "NPC", Col.ROLES.NPC
    end
    return nil, nil
end

-- Fruit detector (for ESP Fruits: Name & Distance only)
local KNOWN_FRUIT_NAMES = {
    "fruit", "devil", "blox", "kilo", "spin", "chop", "spring", "bomb", "smoke", "spike",
    "flame", "falcon", "ice", "sand", "dark", "diamond", "rubber", "barrier", "ghost", "light",
    "magma", "quake", "buddha", "love", "spider", "sound", "phoenix", "portal", "rumble", "pain",
    "blizzard", "gravity", "mammoth", "trex", "t-rex", "dough", "shadow", "venom", "control",
    "spirit", "dragon", "leopard", "kitsune", "yeti", "gas", "mochi",
}

local function isFruitInstance(inst)
    if not inst or isPlayerCharacter(inst) or isHelperInstance(inst) then return false end
    if inst:IsA("Terrain") then return false end
    local target = inst:IsA("Model") and inst or (inst:IsA("Tool") and inst or (inst:IsA("BasePart") and inst:FindFirstAncestorOfClass("Model") or nil))
    local nameToCheck = (target and target ~= workspace) and target.Name or inst.Name
    local low = nameToCheck:lower()
    if low:find("fruit", 1, true) then
        return true
    end
    local parent = (target and target.Parent) or inst.Parent
    if parent and parent.Name:lower():find("fruit", 1, true) then
        return true
    end
    -- Check known fruit names if collectible Model/Tool/Part has Handle, ProximityPrompt, or TouchTransmitter
    if (target and target ~= workspace) or (inst:IsA("BasePart") and not inst.Anchored) then
        local node = target or inst
        local hasPickupHint = node:FindFirstChild("Handle")
            or node:FindFirstChildWhichIsA("ProximityPrompt", true)
            or node:FindFirstChildWhichIsA("TouchTransmitter", true)
        if hasPickupHint then
            for _, fn in ipairs(KNOWN_FRUIT_NAMES) do
                if #fn >= 4 and (low == fn or low:find(fn, 1, true)) then
                    return true
                end
            end
        end
    end
    return false
end

local function parseKeywords(rawText)
    local list = {}
    for token in tostring(rawText or ""):gmatch("[^,]+") do
        local trimmed = token:match("^%s*(.-)%s*$"):lower()
        if #trimmed > 0 then
            table.insert(list, trimmed)
        end
    end
    return list
end

local function matchesKeywordList(text, kwList, strictExact)
    if not kwList or #kwList == 0 then return false end
    local low = tostring(text or ""):lower()
    for _, kw in ipairs(kwList) do
        if strictExact then
            if low == kw then return true end
        else
            if low:find(kw, 1, true) then return true end
        end
    end
    return false
end

-- ============================================================================
-- DEEP GAME DETECTION & SERVICES ENGINE
-- ============================================================================
local function attachRoleRemotes()
    for _, remote in ipairs(Runtime.detectedRemotes.role) do
        if remote and remote.Parent and not remote:GetAttribute("__QuiRoleHooked") then
            remote:SetAttribute("__QuiRoleHooked", true)
            pcall(function()
                track(remote.OnClientEvent:Connect(function(arg1, arg2)
                    local roleName = matchRoleFromText(tostring(arg1)) or matchRoleFromText(tostring(arg2))
                    if not roleName then return end
                    for _, p in ipairs(Svc.Players:GetPlayers()) do
                        if p == arg1 or p == arg2 or p.Name == arg1 or p.Name == arg2 or p.UserId == arg1 or p.UserId == arg2 then
                            Runtime.roleListeners[p] = roleName
                        end
                    end
                end))
            end)
        end
    end
end

local function scanGameToolsDeep()
    local foundTools = {}
    local seen = {}

    local function recordTool(name, sourceLabel, instRef)
        local key = tostring(name):lower() .. "|" .. sourceLabel
        if seen[key] or #foundTools >= 80 then return end
        seen[key] = true
        table.insert(foundTools, {
            name = name,
            source = sourceLabel,
            inst = instRef,
        })
    end

    -- 1. Other players' equipped & Backpack tools (especially VIP/Premium/GamePass tools)
    for _, p in ipairs(Svc.Players:GetPlayers()) do
        if p ~= LocalPlayer then
            if p.Character then
                for _, t in ipairs(p.Character:GetChildren()) do
                    if t:IsA("Tool") then
                        recordTool(t.Name, p.Name .. " (Equipped)", t)
                    end
                end
            end
            local bp = p:FindFirstChildOfClass("Backpack")
            if bp then
                for _, t in ipairs(bp:GetChildren()) do
                    if t:IsA("Tool") then
                        recordTool(t.Name, p.Name .. " (Backpack)", t)
                    end
                end
            end
        end
    end

    -- 2. ReplicatedStorage Tools & Weapon/Premium/VIP Tool Templates
    local rsCount = 0
    for _, inst in ipairs(Svc.ReplicatedStorage:GetDescendants()) do
        rsCount += 1
        if rsCount > 700 then break end
        if inst:IsA("Tool") then
            recordTool(inst.Name, "ReplicatedStorage", inst)
        elseif (inst:IsA("Model") or inst:IsA("Folder")) and inst:FindFirstChildWhichIsA("Handle") then
            local low = inst.Name:lower()
            if low:find("vip") or low:find("premium") or low:find("pass") or low:find("sword")
                or low:find("blade") or low:find("gun") or low:find("fruit") or low:find("scythe")
                or low:find("weapon") or low:find("tool") then
                recordTool(inst.Name, "ReplicatedStorage Model", inst)
            end
        end
    end

    -- 3. StarterPack (if readable)
    pcall(function()
        local sp = game:GetService("StarterPack")
        for _, inst in ipairs(sp:GetChildren()) do
            if inst:IsA("Tool") then
                recordTool(inst.Name, "StarterPack", inst)
            end
        end
    end)

    Runtime.detectedTools = foundTools
    return foundTools
end

local function detectGameAndServices()
    GameProfile.placeId = game.PlaceId
    GameProfile.gameId = game.GameId
    GameProfile.teamsActive = hasActiveTeams()

    -- 1. Fetch Game Info via MarketplaceService
    local okInfo, info = pcall(function()
        return Svc.MarketplaceService:GetProductInfo(game.PlaceId)
    end)
    if okInfo and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
        GameProfile.name = info.Name
    else
        GameProfile.name = "Roblox Place #" .. tostring(game.PlaceId)
    end

    -- 2. Reset detected remotes
    for _, list in pairs(Runtime.detectedRemotes) do
        table.clear(list)
    end

    local genreScores = { PvpShooter = 0, Deduction = 0, MiningSim = 0, Farming = 0, Horror = 0 }
    local seenRemote = {}

    local function inspectRemote(inst)
        if not inst or not inst:IsA("RemoteEvent") or seenRemote[inst] then return end
        seenRemote[inst] = true
        local low = inst.Name:lower()

        if low:find("grab") or low:find("kidnap") or low:find("abduct") or low:find("capture") or low:find("carryplayer") or low:find("catch") then
            table.insert(Runtime.detectedRemotes.grab, inst)
        end
        if low:find("pickup") or low:find("pick_up") or low:find("rescue") or low:find("revive") or low:find("downed") or low:find("carry") then
            table.insert(Runtime.detectedRemotes.pickup, inst)
        end
        if low:find("heal") or low:find("medkit") or low:find("bandage") or low:find("potion") or low:find("regen") or low:find("revive") or low:find("hp") then
            table.insert(Runtime.detectedRemotes.heal, inst)
        end
        if low:find("loot") or low:find("collect") or low:find("claim") or low:find("pickup") or low:find("open") or low:find("chest") or low:find("take") or low:find("grabitem") then
            table.insert(Runtime.detectedRemotes.loot, inst)
        end
        if low:find("farm") or low:find("plant") or low:find("harvest") or low:find("water") or low:find("crop") or low:find("seed") then
            table.insert(Runtime.detectedRemotes.farm, inst)
            genreScores.Farming += 2
        end
        if low:find("mine") or low:find("dig") or low:find("ore") or low:find("rock") or low:find("stone") then
            table.insert(Runtime.detectedRemotes.mine, inst)
            genreScores.MiningSim += 2
        end
        if low:find("chop") or low:find("cuttree") or low:find("wood") or low:find("lumber") or low:find("axe") then
            table.insert(Runtime.detectedRemotes.chop, inst)
            genreScores.Farming += 1
        end
        if (low:find("tool") or low:find("equip") or low:find("weapon") or low:find("vip") or low:find("premium") or low:find("pass") or low:find("gear"))
            and not low:find("drop") and not low:find("delete") and not low:find("remove") then
            table.insert(Runtime.detectedRemotes.equipTool, inst)
        end
        if low:find("role") or low:find("murder") or low:find("sheriff") or low:find("imposter") or low:find("assign") then
            table.insert(Runtime.detectedRemotes.role, inst)
            genreScores.Deduction += 2
        end
        if low:find("shoot") or low:find("fire") or low:find("bullet") or low:find("gun") or low:find("sniper") then
            genreScores.PvpShooter += 2
        end
        if low:find("anomaly") or low:find("monster") or low:find("entity") or low:find("shift") then
            genreScores.Horror += 2
        end
    end

    local rsCount = 0
    for _, inst in ipairs(Svc.ReplicatedStorage:GetDescendants()) do
        rsCount += 1
        if rsCount > 650 then break end
        if inst:IsA("RemoteEvent") then
            inspectRemote(inst)
        end
    end

    local bestGenre, bestScore = "Universal Sandbox", 0
    local genreLabels = {
        PvpShooter = "PvP / Shooter / Combat",
        Deduction = "Social Deduction / Roles",
        MiningSim = "Mining / Resource Simulator",
        Farming = "Farming / Survival Sim",
        Horror = "Anomaly / Horror Survival",
    }
    for k, v in pairs(genreScores) do
        if v > bestScore then
            bestScore = v
            bestGenre = genreLabels[k]
        end
    end
    GameProfile.genre = bestGenre
    GameProfile.scanned = true

    attachRoleRemotes()
    scanGameToolsDeep()

    if UI.refreshGameBanner then pcall(UI.refreshGameBanner) end
    if UI.refreshPremiumDetected then pcall(UI.refreshPremiumDetected) end
    if UI.refreshPlayerLists then pcall(UI.refreshPlayerLists) end
end
task.spawn(detectGameAndServices)

-- ============================================================================
-- UI PRIMITIVES & ROOT WINDOW ("QuiScript by Quirante")
-- ============================================================================
local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local function corner(parent, radius)
    return make("UICorner", { CornerRadius = UDim.new(0, radius or 11) }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color or Runtime.accent,
        Thickness = thickness or 1.4,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function label(parent, text, size, position, textSize, color, bold)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = position,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        Text = text,
        TextColor3 = color or Col.WHITE,
        TextSize = textSize or 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end

local function button(parent, text, size, position, callback, active, textSize)
    local btn = make("TextButton", {
        Size = size,
        Position = position,
        BackgroundColor3 = active and Runtime.accent or Col.PANEL2,
        BackgroundTransparency = active and 0 or 0.04,
        Text = text,
        TextColor3 = Col.WHITE,
        TextSize = textSize or 12,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = true,
    }, parent)
    corner(btn, 9)
    stroke(btn, active and Runtime.accent or Col.BORDER, 1.2, active and 0.1 or 0.15)
    btn.MouseButton1Click:Connect(function()
        if callback then callback(btn) end
    end)
    return btn
end

local function pillToggle(parent, callback)
    -- Strictly initializes OFF (false)
    local isOn = false
    local ctrl = {}
    local trackBtn = make("TextButton", {
        Size = UDim2.fromOffset(46, 24),
        Position = UDim2.new(1, -54, 0.5, -12),
        BackgroundColor3 = Color3.fromRGB(43, 43, 51),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, parent)
    corner(trackBtn, 12)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Col.WHITE,
        BorderSizePixel = 0,
    }, trackBtn)
    corner(knob, 9)

    function ctrl.set(val, silent)
        isOn = (val == true)
        trackBtn.BackgroundColor3 = isOn and Runtime.accent or Color3.fromRGB(43, 43, 51)
        knob.Position = isOn and UDim2.new(1, -21, 0.5, -9) or UDim2.fromOffset(3, 3)
        if not silent and callback then
            callback(isOn)
        end
    end
    function ctrl.get()
        return isOn
    end
    trackBtn.MouseButton1Click:Connect(function()
        Runtime.uiClickBlockUntil = os.clock() + 0.15
        ctrl.set(not isOn, false)
    end)
    return ctrl
end

local function row(parent, title, height)
    local r = make("Frame", {
        Size = UDim2.new(1, 0, 0, height or 36),
        BackgroundColor3 = Col.PANEL2,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
    }, parent)
    corner(r, 9)
    stroke(r, Col.BORDER, 1, 0.25)
    label(r, title, UDim2.new(1, -70, 1, 0), UDim2.fromOffset(11, 0), 12, Col.WHITE, false)
    return r
end

local function toggleRow(parent, title, callback)
    return pillToggle(row(parent, title, 36), callback)
end

local function inputRow(parent, title, defaultVal, callback)
    local box = make("TextBox", {
        Size = UDim2.fromOffset(112, 26),
        Position = UDim2.new(1, -120, 0.5, -13),
        BackgroundColor3 = Col.DEEP,
        TextColor3 = Col.WHITE,
        Text = tostring(defaultVal),
        PlaceholderText = tostring(defaultVal),
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Center,
    }, row(parent, title, 36))
    corner(box, 7)
    stroke(box, Col.BORDER, 1.1, 0.08)
    box.FocusLost:Connect(function()
        if callback then callback(box.Text, box) end
    end)
    return box
end

local function wideBtn(parent, text, callback, active, height)
    return button(parent, text, UDim2.new(1, 0, 0, height or 33), UDim2.new(), callback, active, 12)
end

local function section(parent, title, subtitle)
    local frame = make("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Col.PANEL,
        BackgroundTransparency = 0.03,
        BorderSizePixel = 0,
    }, parent)
    corner(frame, 12)
    stroke(frame, Col.BORDER, 1.2, 0.05)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 11),
        PaddingRight = UDim.new(0, 11),
    }, frame)
    make("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, frame)

    local titleLbl = label(frame, title, UDim2.new(1, 0, 0, 19), UDim2.new(), 14, Col.WHITE, true)
    titleLbl.LayoutOrder = 0
    if subtitle and subtitle ~= "" then
        local subLbl = label(frame, subtitle, UDim2.new(1, 0, 0, 0), UDim2.new(), 11, Col.MUTED, false)
        subLbl.AutomaticSize = Enum.AutomaticSize.Y
        subLbl.TextWrapped = true
        subLbl.LayoutOrder = 1
    end

    local body = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 2,
    }, frame)
    make("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, body)
    return body
end

local function makeDraggable(handle, targetFrame, movedChanged)
    local dragging, dragStart, startPos, moved = false, nil, nil, false
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = targetFrame.Position
            Runtime.uiClickBlockUntil = os.clock() + 0.15
            if movedChanged then movedChanged(false) end
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    track(Svc.UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            if d.Magnitude > 6 and not moved then
                moved = true
                if movedChanged then movedChanged(true) end
            end
            targetFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end))
end

local function showToast(title, message, duration)
    if not UI.toastHolder or not UI.toastHolder.Parent then return end
    local card = make("Frame", {
        Size = UDim2.fromOffset(265, 50),
        BackgroundColor3 = Col.DEEP,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 26,
    }, UI.toastHolder)
    corner(card, 11)
    local st = stroke(card, Runtime.accent, 1.5, 0)
    label(card, title, UDim2.new(1, -14, 0, 18), UDim2.fromOffset(9, 5), 12, Runtime.accent, true)
    local msg = label(card, message, UDim2.new(1, -14, 0, 22), UDim2.fromOffset(9, 23), 11, Col.WHITE, false)
    msg.TextWrapped = true
    task.spawn(function()
        task.wait(duration or 3.2)
        for step = 1, 8 do
            if not card.Parent then return end
            local a = step / 8
            card.BackgroundTransparency = 0.05 + a * 0.95
            st.Transparency = a
            msg.TextTransparency = a
            task.wait(0.03)
        end
        if card and card.Parent then card:Destroy() end
    end)
end

-- Root ScreenGui
UI.gui = make("ScreenGui", {
    Name = "QuiScriptUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

UI.espOverlay = make("Frame", {
    Name = "ESPOverlay",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 1,
}, UI.gui)

UI.fovCircle = make("Frame", {
    Name = "FOVCircle",
    Size = UDim2.fromOffset(160, 160),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 2,
}, UI.gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, UI.fovCircle)
UI.fovStroke = stroke(UI.fovCircle, Runtime.accent, 1.6, 0.1)

UI.toastHolder = make("Frame", {
    Name = "ToastHolder",
    Size = UDim2.fromOffset(275, 220),
    Position = UDim2.new(1, -290, 0, 14),
    BackgroundTransparency = 1,
    ZIndex = 25,
}, UI.gui)
make("UIListLayout", {
    Padding = UDim.new(0, 6),
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UI.toastHolder)

-- Window Glow + Main Window
UI.windowGlow = make("Frame", {
    Name = "WindowGlow",
    Size = UDim2.fromOffset(706, 492),
    Position = UDim2.new(0.5, -353, 0.5, -246),
    BackgroundColor3 = Runtime.accent,
    BackgroundTransparency = 0.88,
    BorderSizePixel = 0,
    ZIndex = 4,
}, UI.gui)
corner(UI.windowGlow, 19)
stroke(UI.windowGlow, Runtime.accent, 2.8, 0.6)

UI.main = make("Frame", {
    Name = "MainWindow",
    Size = UDim2.fromOffset(698, 484),
    Position = UDim2.new(0.5, -349, 0.5, -242),
    BackgroundColor3 = Col.DEEP,
    BackgroundTransparency = 0.03,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 5,
}, UI.gui)
corner(UI.main, 17)
stroke(UI.main, Runtime.accent, 2.1, 0)

UI.main:GetPropertyChangedSignal("Position"):Connect(function()
    if UI.windowGlow then
        UI.windowGlow.Position = UDim2.new(
            UI.main.Position.X.Scale, UI.main.Position.X.Offset - 4,
            UI.main.Position.Y.Scale, UI.main.Position.Y.Offset - 4
        )
    end
end)
UI.main:GetPropertyChangedSignal("Size"):Connect(function()
    if UI.windowGlow then
        UI.windowGlow.Size = UDim2.new(
            UI.main.Size.X.Scale, UI.main.Size.X.Offset + 8,
            UI.main.Size.Y.Scale, UI.main.Size.Y.Offset + 8
        )
    end
end)
UI.main:GetPropertyChangedSignal("Visible"):Connect(function()
    if UI.windowGlow then UI.windowGlow.Visible = UI.main.Visible end
end)

local scaleObj = make("UIScale", { Scale = 1 }, UI.main)
local glowScaleObj = make("UIScale", { Scale = 1 }, UI.windowGlow)
local function updateWindowScale()
    local cam = getCamera()
    if not cam then return end
    local vp = cam.ViewportSize
    if vp.X > 0 and vp.Y > 0 then
        local s = math.clamp(math.min(vp.X / 810, vp.Y / 585), 0.56, 1)
        scaleObj.Scale = s
        glowScaleObj.Scale = s
    end
end
updateWindowScale()
local lastCam = getCamera()
track(Svc.RunService.Heartbeat:Connect(function()
    local cam = getCamera()
    if cam ~= lastCam then
        lastCam = cam
        updateWindowScale()
    end
end))

-- Header Bar
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 58),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
}, UI.main)

local logoBadge = make("Frame", {
    Size = UDim2.fromOffset(36, 36),
    Position = UDim2.fromOffset(14, 11),
    BackgroundColor3 = Col.PANEL,
    BorderSizePixel = 0,
}, header)
corner(logoBadge, 10)
stroke(logoBadge, Runtime.accent, 1.6, 0.1)
local qLetter = label(logoBadge, "Q", UDim2.fromScale(1, 1), UDim2.new(), 20, Runtime.accent, true)
qLetter.Font = Enum.Font.GothamBlack
qLetter.TextXAlignment = Enum.TextXAlignment.Center

label(header, "QuiScript by Quirante", UDim2.fromOffset(320, 24), UDim2.fromOffset(58, 8), 19, Col.WHITE, true)
label(header, "Universal Client Suite  •  All Toggles Start OFF", UDim2.fromOffset(330, 16), UDim2.fromOffset(59, 33), 11, Col.MUTED, false)

local function setMinimized(val)
    Runtime.minimized = val
    UI.main.Size = UDim2.fromOffset(698, val and 58 or 484)
    UI.content.Visible = not val
    UI.tabBar.Visible = not val
    UI.minimizeButton.Text = val and "+" or "—"
end

local function setOpen(val)
    Runtime.mainOpen = val
    UI.main.Visible = val
end

UI.minimizeButton = button(header, "—", UDim2.fromOffset(32, 28), UDim2.new(1, -78, 0, 15), function()
    setMinimized(not Runtime.minimized)
end, false, 15)
button(header, "×", UDim2.fromOffset(32, 28), UDim2.new(1, -40, 0, 15), function()
    setOpen(false)
end, false, 15)

make("Frame", {
    Size = UDim2.new(1, 0, 0, 1),
    Position = UDim2.fromOffset(0, 58),
    BackgroundColor3 = Col.BORDER,
    BorderSizePixel = 0,
}, UI.main)
makeDraggable(header, UI.main)

-- Sidebar Navigation (7 focused tabs)
UI.tabBar = make("ScrollingFrame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 148, 1, -60),
    Position = UDim2.fromOffset(0, 59),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Runtime.accent,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, UI.main)
make("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
}, UI.tabBar)
make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UI.tabBar)

make("Frame", {
    Size = UDim2.new(0, 1, 1, -58),
    Position = UDim2.fromOffset(148, 58),
    BackgroundColor3 = Col.BORDER,
    BorderSizePixel = 0,
}, UI.main)

UI.content = make("Frame", {
    Name = "ContentArea",
    Size = UDim2.new(1, -158, 1, -68),
    Position = UDim2.fromOffset(154, 64),
    BackgroundTransparency = 1,
}, UI.main)

local TAB_NAMES = { "Player", "Combat", "ESP", "World", "Teleport", "Camera", "Scanner", "Chat & Tools" }

local function showTab(name)
    for n, page in pairs(UI.pages) do
        page.Visible = (n == name)
    end
    for n, btn in pairs(UI.tabButtons) do
        local active = (n == name)
        btn.BackgroundColor3 = active and Runtime.accent or Col.DEEP
        btn.BackgroundTransparency = active and 0.82 or 1
        local ind = UI.tabIndicators[n]
        if ind then ind.Visible = active end
        local txt = btn:FindFirstChildOfClass("TextLabel")
        if txt then
            txt.TextColor3 = active and Col.WHITE or Col.MUTED
            txt.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
        end
    end
end

for idx, tabName in ipairs(TAB_NAMES) do
    local btn = make("TextButton", {
        Name = "Tab_" .. tabName,
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = idx == 1 and Runtime.accent or Col.DEEP,
        BackgroundTransparency = idx == 1 and 0.82 or 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = idx,
    }, UI.tabBar)
    corner(btn, 9)
    local ind = make("Frame", {
        Size = UDim2.fromOffset(3, 22),
        Position = UDim2.fromOffset(0, 7),
        BackgroundColor3 = Runtime.accent,
        BorderSizePixel = 0,
        Visible = (idx == 1),
    }, btn)
    corner(ind, 2)
    UI.tabIndicators[tabName] = ind
    label(btn, tabName, UDim2.new(1, -18, 1, 0), UDim2.fromOffset(14, 0), 13, idx == 1 and Col.WHITE or Col.MUTED, idx == 1)
    btn.MouseButton1Click:Connect(function()
        showTab(tabName)
    end)
    UI.tabButtons[tabName] = btn

    local page = make("ScrollingFrame", {
        Name = tabName .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Runtime.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = (idx == 1),
    }, UI.content)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 12),
        PaddingLeft = UDim.new(0, 3),
        PaddingRight = UDim.new(0, 7),
    }, page)
    make("UIListLayout", {
        Padding = UDim.new(0, 9),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    UI.pages[tabName] = page
end

-- Floating Q Launcher (44x44)
local launcher = make("Frame", {
    Name = "QLauncher",
    Size = UDim2.fromOffset(44, 44),
    Position = UDim2.new(0, 16, 0.48, -22),
    BackgroundColor3 = Col.DEEP,
    BorderSizePixel = 0,
    ZIndex = 20,
}, UI.gui)
corner(launcher, 22)
stroke(launcher, Runtime.accent, 2)
local qBtn = make("TextButton", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "Q",
    TextColor3 = Runtime.accent,
    TextSize = 22,
    Font = Enum.Font.GothamBlack,
}, launcher)
local qDragged = false
makeDraggable(qBtn, launcher, function(moved) qDragged = moved end)
qBtn.MouseButton1Click:Connect(function()
    if qDragged then
        qDragged = false
        return
    end
    setOpen(not Runtime.mainOpen)
    if Runtime.mainOpen then setMinimized(false) end
end)

-- ============================================================================
-- MOVEMENT, PHYSICS, NOCLIP, FLY, SLOW FALL, FREE CAM, AUTO FAST CLICK,
-- WALK ON WATER / LAVA / FIRE / VOID, RIDE ON BLOCK
-- ============================================================================
local updatingSpeed = false
local updatingJump = false

local function enforceMovementStats()
    local hum = getHumanoid()
    if not hum then return end
    if State.speedOn then
        updatingSpeed = true
        if hum.WalkSpeed ~= State.speed then hum.WalkSpeed = State.speed end
        updatingSpeed = false
    end
    if State.jumpOn then
        updatingJump = true
        hum.UseJumpPower = true
        if hum.JumpPower ~= State.jump then hum.JumpPower = State.jump end
        updatingJump = false
    end
end

-- Infinite Jump
track(Svc.UserInputService.JumpRequest:Connect(function()
    local hum = getHumanoid()
    if not hum or hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then return end
    if State.infiniteJump then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

-- Noclip restore
local function restoreNoclip()
    for part, orig in pairs(Runtime.noclipOriginals) do
        if part and part.Parent then
            part.CanCollide = orig
        end
    end
    table.clear(Runtime.noclipOriginals)
end

-- Fly stop
local function stopFly()
    local hum = getHumanoid()
    local root = getRoot()
    if hum then hum.PlatformStand = false end
    if root then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
end

-- Free Cam stop / start
local function stopFreeCam()
    State.freeCam = false
    Runtime.freeCamDragging = false
    Runtime.freeCamLastInput = nil
    local root = getRoot()
    if root and Runtime.freeCamOrigAnchored ~= nil then
        root.Anchored = Runtime.freeCamOrigAnchored
    end
    Runtime.freeCamOrigAnchored = nil
    local cam = getCamera()
    if cam and Runtime.freeCamOrigType then
        cam.CameraType = Runtime.freeCamOrigType
        if Runtime.freeCamOrigCF then
            cam.CFrame = Runtime.freeCamOrigCF
        end
    end
    Runtime.freeCamOrigType = nil
    Runtime.freeCamOrigCF = nil
end

local function startFreeCam()
    local cam = getCamera()
    local root = getRoot()
    if not cam then
        State.freeCam = false
        return
    end
    Runtime.freeCamOrigType = cam.CameraType
    Runtime.freeCamOrigCF = cam.CFrame
    Runtime.freeCamCF = cam.CFrame
    local look = cam.CFrame.LookVector
    Runtime.freeCamYaw = math.atan2(-look.X, -look.Z)
    Runtime.freeCamPitch = math.asin(math.clamp(look.Y, -0.99, 0.99))
    if root then
        Runtime.freeCamOrigAnchored = root.Anchored
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.Anchored = true
    end
    cam.CameraType = Enum.CameraType.Scriptable
end

-- Walk Surface Pads (Water, Lava, Fire, Void/Air)
local WATER_KEYWORDS = { "water", "ocean", "sea", "river", "lake", "pool", "pond", "swim", "puddle", "wave" }
local LAVA_KEYWORDS = { "lava", "magma", "molten", "volcano", "acid", "toxic", "hell", "burn_magma" }
local FIRE_KEYWORDS = { "fire", "flame", "burn", "inferno", "ember", "campfire", "hellfire", "blaze" }

local function isNamedWithKeywords(inst, keywords)
    local cur = inst
    for _ = 1, 3 do
        if not cur or cur == workspace then break end
        local low = cur.Name:lower()
        for _, kw in ipairs(keywords) do
            if low:find(kw, 1, true) then return true end
        end
        cur = cur.Parent
    end
    return false
end

local function ensureWalkPad(kind, color, transparency, material, sizeVec)
    local pad = Runtime.walkPads[kind]
    if not pad or not pad.Parent then
        pad = make("Part", {
            Name = "Qui" .. kind .. "Pad",
            Size = sizeVec,
            Anchored = true,
            CanCollide = false,
            CanQuery = false,
            Material = material,
            Color = color,
            Transparency = transparency,
            Position = Vector3.new(0, -5000, 0),
        }, workspace)
        Runtime.walkPads[kind] = pad
    end
    return pad
end

local function hideWalkPad(kind)
    local pad = Runtime.walkPads[kind]
    if pad and pad.Parent then
        pad.CanCollide = false
        pad.CFrame = CFrame.new(0, -5000, 0)
    end
end

local function destroyWalkPads()
    for k, pad in pairs(Runtime.walkPads) do
        if pad and pad.Parent then pad:Destroy() end
        Runtime.walkPads[k] = nil
    end
end

-- Ride on Block helpers
local function clearRideBlock()
    Runtime.rideBlockPart = nil
    Runtime.rideBlockPickArmed = false
    if Runtime.rideBlockBox and Runtime.rideBlockBox.Parent then
        Runtime.rideBlockBox:Destroy()
    end
    Runtime.rideBlockBox = nil
    if UI.rideStatusLabel then UI.rideStatusLabel.Text = "Ride on Block: Off" end
end

local function selectRideBlock(part)
    clearRideBlock()
    if not part or not part:IsA("BasePart") or part:IsA("Terrain") or isHelperInstance(part) or isPlayerCharacter(part) then
        if UI.rideStatusLabel then UI.rideStatusLabel.Text = "Invalid block selected" end
        return false
    end
    if part.Size.X > 45 or part.Size.Y > 45 or part.Size.Z > 45 then
        if UI.rideStatusLabel then UI.rideStatusLabel.Text = "Block too large (max 45 studs)" end
        return false
    end
    Runtime.rideBlockPart = part
    Runtime.rideBlockBox = make("SelectionBox", {
        Adornee = part,
        Color3 = Col.GOLD,
        LineThickness = 0.09,
    }, highlightFolder)
    if UI.rideStatusLabel then
        UI.rideStatusLabel.Text = "Riding Block: " .. part.Name .. " (Height: " .. string.format("%.1f", State.rideBlockHeight) .. ")"
    end
    return true
end

local function findNearestRideBlock()
    local root = getRoot()
    if not root then return nil end
    local best, bestDist = nil, State.rideBlockRange
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Transparency < 1
            and not isHelperInstance(inst) and not isPlayerCharacter(inst) then
            local s = inst.Size
            if s.X <= 45 and s.Y <= 45 and s.Z <= 45 and s.X >= 0.8 and s.Y >= 0.4 and s.Z >= 0.8 then
                local d = (inst.Position - root.Position).Magnitude
                if d > 1.2 and d < bestDist then
                    bestDist = d
                    best = inst
                end
            end
        end
    end
    return best
end

-- Anti-Fling restore
local function restoreAntiFling()
    for part, orig in pairs(Runtime.antiFlingOriginals) do
        if part and part.Parent then
            part.CanCollide = orig
        end
    end
    table.clear(Runtime.antiFlingOriginals)
end

-- Collect fly input vector (shared by Fly & Lower-Feet Fly-With)
local function computeFlyDirection(cam, hum)
    if not cam or not hum then return Vector3.zero end
    local camCF = cam.CFrame
    local kbF = (Svc.UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
        - (Svc.UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
    local kbR = (Svc.UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
        - (Svc.UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
    local kbUp = (Svc.UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
        - ((Svc.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or Svc.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) and 1 or 0)

    local fb, lr = kbF, kbR
    local moveDir = hum.MoveDirection
    if fb == 0 and lr == 0 and moveDir.Magnitude > 0.05 then
        local flatLook = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
        if flatLook.Magnitude > 0.001 then flatLook = flatLook.Unit else flatLook = Vector3.new(0, 0, -1) end
        local flatRight = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)
        if flatRight.Magnitude > 0.001 then flatRight = flatRight.Unit else flatRight = Vector3.new(1, 0, 0) end
        fb = moveDir:Dot(flatLook)
        lr = moveDir:Dot(flatRight)
    end
    local up = kbUp
    if up == 0 and hum.Jump then up = 1 end
    local vec = (camCF.LookVector * fb) + (camCF.RightVector * lr) + (Vector3.yAxis * up)
    if vec.Magnitude > 1 then vec = vec.Unit end
    return vec
end

-- Physics Stepped loop (Noclip, Anti-Fling, Self-Safe Fling angular torque)
track(Svc.RunService.Stepped:Connect(function()
    local char = getCharacter()
    local hum = getHumanoid()
    local root = getRoot()
    local keepSolidForFling = Runtime.flingActive or State.trollFeetFlyJump

    -- Self Noclip (keeps HRP/torso solid only when flinging or carrying lower-feet troll)
    if State.noclip and char then
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("BasePart") then
                if Runtime.noclipOriginals[obj] == nil then
                    Runtime.noclipOriginals[obj] = obj.CanCollide
                end
                if keepSolidForFling and (obj.Name == "HumanoidRootPart" or obj.Name == "UpperTorso" or obj.Name == "LowerTorso" or obj.Name == "Torso") then
                    obj.CanCollide = true
                elseif obj.CanCollide then
                    obj.CanCollide = false
                end
            end
        end
    elseif keepSolidForFling and char then
        for _, partName in ipairs({ "HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso" }) do
            local p = char:FindFirstChild(partName)
            if p and p:IsA("BasePart") then p.CanCollide = true end
        end
    end

    -- Self-Safe Fling: pure spin torque on HRP with zero linear velocity on ourselves
    if Runtime.flingActive and root and hum and hum.Health > 0 then
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.new(0, 220000, 0)
    end

    -- Anti-Fling (non-collidable other players except active fling or lower-feet carry target)
    if State.antiFling then
        if not Runtime.flingActive then
            for _, p in ipairs(Svc.Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local allowTarget = State.trollFeetFlyJump and (p == State.selectedPlayer)
                    for _, obj in ipairs(p.Character:GetDescendants()) do
                        if obj:IsA("BasePart") then
                            if Runtime.antiFlingOriginals[obj] == nil then
                                Runtime.antiFlingOriginals[obj] = obj.CanCollide
                            end
                            if allowTarget and (obj.Name == "HumanoidRootPart" or obj.Name == "LeftFoot" or obj.Name == "RightFoot" or obj.Name == "Left Leg" or obj.Name == "Right Leg") then
                                obj.CanCollide = true
                            elseif obj.CanCollide then
                                obj.CanCollide = false
                            end
                        end
                    end
                end
            end
        end
        if hum and root and not State.fly and not Runtime.flingActive and not State.trollFeetFlyJump then
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            if hum.Sit and not State.trollSitHead and not State.trollFollowSide and not State.trollSitBack then
                hum.Sit = false
            end
            if hum.PlatformStand then hum.PlatformStand = false end
            if root.AssemblyAngularVelocity.Magnitude > 35 then
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
end))

-- Physics Heartbeat loop (Speed/Jump guard, Fly, Slow Fall, Free Cam, Walk on Water/Lava/Fire/Void, Ride on Block, Fling anti-knockback, Trolls)
track(Svc.RunService.Heartbeat:Connect(function(dt)
    local char = getCharacter()
    local hum = getHumanoid()
    local root = getRoot()
    local cam = getCamera()
    if not hum or not root or hum.Health <= 0 then return end

    -- 1. Speed & Jump enforcement
    enforceMovementStats()

    -- 2. Self-Safe Fling anti-knockback lock
    if Runtime.flingActive then
        root.AssemblyLinearVelocity = Vector3.zero
        local retLook = Runtime.flingReturnCF and Vector3.new(Runtime.flingReturnCF.LookVector.X, 0, Runtime.flingReturnCF.LookVector.Z) or Vector3.new(0, 0, -1)
        if retLook.Magnitude < 0.01 then retLook = Vector3.new(0, 0, -1) end
        root.CFrame = CFrame.lookAt(root.Position, root.Position + retLook.Unit)
        return
    end

    -- 3. Troll Modes (Sit on Head, Follow on Side, Sit on Back, Lay on Feet, Lower-Feet Fly-With + Jump Freeze & Sync)
    local target = State.selectedPlayer
    local tChar = target and target.Character
    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    local targetValid = (target ~= nil and tChar ~= nil and tRoot ~= nil and tHum ~= nil and tHum.Health > 0)

    if State.trollFeetFlyJump and targetValid and not State.freeCam then
        hum.Sit = false
        hum.PlatformStand = true
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        end)
        local carryOffset = Vector3.new(0, -2.85, 0)
        local targetAir = (tHum.FloorMaterial == Enum.Material.Air)
            or (tHum:GetState() == Enum.HumanoidStateType.Jumping)
            or (tRoot.AssemblyLinearVelocity.Y > 6)
        local targetMoveFlat = Vector3.new(tHum.MoveDirection.X, 0, tHum.MoveDirection.Z)
        local targetMoving = targetMoveFlat.Magnitude > 0.12
        local targetJumpedNow = (targetAir and not Runtime.feetTargetWasAir)
            or (Runtime.feetTargetLastPos and (tRoot.Position.Y - Runtime.feetTargetLastPos.Y > 0.6))

        -- My Fly + Jump Sync controls (PC WASD + Space/Shift, Mobile Thumbstick + Jump)
        local myFlyVec = computeFlyDirection(cam, hum)
        if State.trollJumpSync and hum.Jump then
            myFlyVec = myFlyVec + Vector3.new(0, 0.85, 0)
            if myFlyVec.Magnitude > 1 then myFlyVec = myFlyVec.Unit end
        end
        local iAmFlying = myFlyVec.Magnitude > 0.05

        if targetAir then
            -- Each time target jumps -> freeze my character mid-air; if they move or jump further, move smoothly with them!
            if not Runtime.feetFrozenPos then
                Runtime.feetFrozenPos = root.Position
            elseif Runtime.feetTargetLastPos then
                local targetDelta = tRoot.Position - Runtime.feetTargetLastPos
                if targetMoving or targetJumpedNow or targetDelta.Magnitude > 0.15 then
                    Runtime.feetFrozenPos = Runtime.feetFrozenPos + targetDelta
                end
            end
            if State.trollJumpSync and iAmFlying and not targetMoving then
                Runtime.feetFrozenPos = Runtime.feetFrozenPos + myFlyVec * State.flySpeed * dt
            end
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            root.CFrame = CFrame.new(Runtime.feetFrozenPos)
        else
            Runtime.feetFrozenPos = nil
            if not targetMoving then
                -- Target is stationary -> YOU can fly anywhere and they fly with you!
                local flyDelta = myFlyVec * State.flySpeed * dt
                local nextPos = root.Position + flyDelta
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                root.CFrame = CFrame.new(nextPos)
                -- Keep target riding smoothly right above our torso while stationary
                pcall(function()
                    tRoot.AssemblyLinearVelocity = Vector3.zero
                    tRoot.CFrame = CFrame.new(nextPos - carryOffset)
                end)
            else
                -- Target is walking/running -> stick tightly to their lower feet
                local feetPos = tRoot.Position + carryOffset
                root.AssemblyLinearVelocity = Vector3.new(tRoot.AssemblyLinearVelocity.X, 0, tRoot.AssemblyLinearVelocity.Z)
                root.AssemblyAngularVelocity = Vector3.zero
                root.CFrame = CFrame.new(feetPos)
            end
        end

        Runtime.feetTargetWasAir = targetAir
        Runtime.feetTargetLastPos = tRoot.Position
        return
    elseif State.trollSitHead or State.trollFollowSide or State.trollSitBack or State.trollLayFeet then
        if targetValid and not State.freeCam then
            hum.Sit = false
            hum.PlatformStand = false
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            if State.trollSitHead then
                local head = tChar:FindFirstChild("Head") or tRoot
                root.CFrame = head.CFrame * CFrame.new(0, 1.65, 0)
                hum.Sit = true
            elseif State.trollFollowSide then
                root.CFrame = tRoot.CFrame * CFrame.new(2.05, 0.25, 0) * CFrame.Angles(0, -math.pi / 2, 0)
                hum.Sit = true
            elseif State.trollSitBack then
                root.CFrame = tRoot.CFrame * CFrame.new(0, 0.35, 1.35)
                hum.Sit = true
            elseif State.trollLayFeet then
                hum.PlatformStand = true
                root.CFrame = tRoot.CFrame * CFrame.new(0, -2.75, 0) * CFrame.Angles(math.rad(90), 0, 0)
            end
            return
        end
    end

    -- 4. Free Cam
    if State.freeCam and cam then
        local dtSafe = math.max(dt, 0.016)
        local rotCF = CFrame.Angles(0, Runtime.freeCamYaw, 0) * CFrame.Angles(Runtime.freeCamPitch, 0, 0)
        local kbF = (Svc.UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
            - (Svc.UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
        local kbR = (Svc.UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
            - (Svc.UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
        local kbU = (Svc.UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
            - ((Svc.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or Svc.UserInputService:IsKeyDown(Enum.KeyCode.Q)) and 1 or 0)

        local fb, lr, ud = kbF, kbR, kbU
        if fb == 0 and lr == 0 and hum.MoveDirection.Magnitude > 0.05 then
            fb = hum.MoveDirection:Dot(rotCF.LookVector)
            lr = hum.MoveDirection:Dot(rotCF.RightVector)
        end
        if ud == 0 and hum.Jump then ud = 1 end
        local move = (rotCF.LookVector * fb + rotCF.RightVector * lr + Vector3.yAxis * ud)
        if move.Magnitude > 1 then move = move.Unit end
        Runtime.freeCamCF = Runtime.freeCamCF + move * State.freeCamSpeed * dtSafe
        cam.CFrame = CFrame.new(Runtime.freeCamCF.Position) * rotCF
    end

    -- 5. Universal Fly (when not in Free Cam)
    if State.fly and not State.freeCam and cam then
        if hum.Sit then hum.Sit = false end
        if not hum.PlatformStand then hum.PlatformStand = true end
        local flyVec = computeFlyDirection(cam, hum)
        root.AssemblyLinearVelocity = flyVec * State.flySpeed
        root.AssemblyAngularVelocity = Vector3.zero
        root.CFrame = CFrame.lookAt(root.Position, root.Position + cam.CFrame.LookVector)
    elseif not State.trollLayFeet and hum.PlatformStand and not State.freeCam then
        hum.PlatformStand = false
    end

    -- 6. Slow Fall (limits downward velocity while airborne)
    if State.slowFall and not State.fly and not State.freeCam then
        local vel = root.AssemblyLinearVelocity
        if hum.FloorMaterial == Enum.Material.Air and vel.Y < -State.slowFallSpeed then
            root.AssemblyLinearVelocity = Vector3.new(vel.X, -State.slowFallSpeed, vel.Z)
        end
    end

    -- 7. Walk on Water, Lava, Fire, and Void / Air
    if State.walkOnWater or State.walkOnLava or State.walkOnFire or State.walkOnVoid then
        local pos = root.Position
        local vel = root.AssemblyLinearVelocity

        -- Walk on Water
        if State.walkOnWater then
            local pad = ensureWalkPad("Water", Color3.fromRGB(55, 195, 255), 0.72, Enum.Material.SmoothPlastic, Vector3.new(8, 0.65, 8))
            local surfaceY = nil
            local terrain = workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                local ok, region = pcall(function()
                    return Region3.new(pos - Vector3.new(2.5, 6, 2.5), pos + Vector3.new(2.5, 1.5, 2.5)):ExpandToGrid(4)
                end)
                if ok and region then
                    local okV, mats = pcall(function() return terrain:ReadVoxels(region, 4) end)
                    if okV and mats then
                        for x = 1, #mats do
                            for y = 1, #mats[x] do
                                for z = 1, #mats[x][y] do
                                    if mats[x][y][z] == Enum.Material.Water then
                                        local cellY = (region.CFrame.Position.Y - region.Size.Y * 0.5) + (y - 1) * 4 + 2
                                        if cellY <= pos.Y + 1.3 then
                                            surfaceY = surfaceY and math.max(surfaceY, cellY) or cellY
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            if not surfaceY then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                local ig = { pad }
                if char then table.insert(ig, char) end
                params.FilterDescendantsInstances = ig
                local res = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -9, 0), params)
                if res and res.Instance and isNamedWithKeywords(res.Instance, WATER_KEYWORDS) then
                    surfaceY = res.Position.Y
                end
            end
            if surfaceY and vel.Y <= 12 then
                pad.CFrame = CFrame.new(pos.X, surfaceY - 0.35, pos.Z)
                pad.CanCollide = true
                if pos.Y < surfaceY + 2.0 then
                    root.CFrame = CFrame.new(pos.X, surfaceY + 3.1, pos.Z)
                    root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, 0), vel.Z)
                end
            else
                pad.CanCollide = false
                pad.CFrame = CFrame.new(0, -5000, 0)
            end
        else
            hideWalkPad("Water")
        end

        -- Walk on Lava
        if State.walkOnLava then
            local pad = ensureWalkPad("Lava", Color3.fromRGB(255, 110, 25), 0.55, Enum.Material.Neon, Vector3.new(8.5, 0.7, 8.5))
            local surfaceY = nil
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ig = { pad }
            if char then table.insert(ig, char) end
            params.FilterDescendantsInstances = ig
            for _, probe in ipairs({
                Vector3.new(0, 1.5, 0), Vector3.new(2.2, 1, 0), Vector3.new(-2.2, 1, 0),
                Vector3.new(0, 1, 2.2), Vector3.new(0, 1, -2.2),
            }) do
                local res = workspace:Raycast(pos + probe, Vector3.new(0, -9, 0), params)
                if res and res.Instance then
                    local inst = res.Instance
                    local c = inst.Color
                    local looksLikeLava = (inst.Material == Enum.Material.Neon and c.R > 0.65 and c.G < 0.45 and c.B < 0.25)
                    if looksLikeLava or isNamedWithKeywords(inst, LAVA_KEYWORDS) then
                        surfaceY = surfaceY and math.max(surfaceY, res.Position.Y) or res.Position.Y
                    end
                end
            end
            if surfaceY and vel.Y <= 14 then
                pad.CFrame = CFrame.new(pos.X, surfaceY + 0.45, pos.Z)
                pad.CanCollide = true
                if pos.Y < surfaceY + 2.9 then
                    root.CFrame = CFrame.new(pos.X, surfaceY + 3.8, pos.Z)
                    root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, 0), vel.Z)
                end
            else
                pad.CanCollide = false
                pad.CFrame = CFrame.new(0, -5000, 0)
            end
        else
            hideWalkPad("Lava")
        end

        -- Walk on Fire
        if State.walkOnFire then
            local pad = ensureWalkPad("Fire", Color3.fromRGB(255, 165, 45), 0.65, Enum.Material.SmoothPlastic, Vector3.new(8.5, 0.7, 8.5))
            local now = os.clock()
            if (now - Runtime.lastFireScan) > 0.45 then
                Runtime.lastFireScan = now
                table.clear(Runtime.cachedFireParts)
                local seenFire = {}
                local count = 0
                for _, d in ipairs(workspace:GetDescendants()) do
                    count += 1
                    if count > 900 then break end
                    if d:IsA("Fire") and d.Enabled then
                        local host = d.Parent
                        if host and host:IsA("BasePart") and not seenFire[host] then
                            seenFire[host] = true
                            table.insert(Runtime.cachedFireParts, host)
                        elseif host and host:IsA("Attachment") and host.Parent and host.Parent:IsA("BasePart") and not seenFire[host.Parent] then
                            seenFire[host.Parent] = true
                            table.insert(Runtime.cachedFireParts, host.Parent)
                        elseif host and host:IsA("Model") then
                            local bp = host:FindFirstChildWhichIsA("BasePart")
                            if bp and not seenFire[bp] then
                                seenFire[bp] = true
                                table.insert(Runtime.cachedFireParts, bp)
                            end
                        end
                    elseif d:IsA("BasePart") and not seenFire[d] and isNamedWithKeywords(d, FIRE_KEYWORDS) then
                        seenFire[d] = true
                        table.insert(Runtime.cachedFireParts, d)
                    end
                end
            end
            local bestFireY = nil
            for _, fp in ipairs(Runtime.cachedFireParts) do
                if fp and fp.Parent then
                    local dx = math.abs(fp.Position.X - pos.X)
                    local dz = math.abs(fp.Position.Z - pos.Z)
                    if dx <= (fp.Size.X * 0.5 + 4.5) and dz <= (fp.Size.Z * 0.5 + 4.5) and fp.Position.Y <= pos.Y + 2 then
                        local topY = fp.Position.Y + fp.Size.Y * 0.5
                        bestFireY = bestFireY and math.max(bestFireY, topY) or topY
                    end
                end
            end
            if bestFireY and vel.Y <= 14 then
                pad.CFrame = CFrame.new(pos.X, bestFireY + 0.55, pos.Z)
                pad.CanCollide = true
                if pos.Y < bestFireY + 3.0 then
                    root.CFrame = CFrame.new(pos.X, bestFireY + 3.9, pos.Z)
                    root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, 0), vel.Z)
                end
            else
                pad.CanCollide = false
                pad.CFrame = CFrame.new(0, -5000, 0)
            end
        else
            hideWalkPad("Fire")
        end

        -- Walk on Void / Air
        if State.walkOnVoid then
            local pad = ensureWalkPad("Void", Color3.fromRGB(160, 210, 255), 0.72, Enum.Material.ForceField, Vector3.new(10, 0.75, 10))
            if not Runtime.voidAirY or hum.FloorMaterial ~= Enum.Material.Air then
                Runtime.voidAirY = pos.Y - 3.35
            elseif vel.Y > 2 then
                -- Allow jumping upward smoothly on air/void
                Runtime.voidAirY = math.max(Runtime.voidAirY, pos.Y - 3.35)
            end
            pad.CFrame = CFrame.new(pos.X, Runtime.voidAirY, pos.Z)
            pad.CanCollide = true
            if pos.Y <= Runtime.voidAirY + 3.35 and vel.Y <= 2 then
                root.CFrame = CFrame.new(pos.X, Runtime.voidAirY + 3.35, pos.Z)
                root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, 0), vel.Z)
            end
        else
            Runtime.voidAirY = nil
            hideWalkPad("Void")
        end
    else
        Runtime.voidAirY = nil
        hideWalkPad("Water")
        hideWalkPad("Lava")
        hideWalkPad("Fire")
        hideWalkPad("Void")
    end

    -- 8. Ride on Block
    if State.rideOnBlock and Runtime.rideBlockPart and not State.freeCam then
        local blk = Runtime.rideBlockPart
        if not blk.Parent or blk:IsDescendantOf(char) then
            clearRideBlock()
        else
            local targetBlkPos = root.Position - Vector3.new(0, State.rideBlockHeight, 0)
            local curLook = Vector3.new(blk.CFrame.LookVector.X, 0, blk.CFrame.LookVector.Z)
            if curLook.Magnitude < 0.01 then curLook = Vector3.new(0, 0, -1) else curLook = curLook.Unit end
            local flatCF = CFrame.lookAt(blk.Position, blk.Position + curLook)
            if blk.Anchored then
                blk.CFrame = blk.CFrame:Lerp(flatCF, math.min(1, dt * 12))
            else
                blk.AssemblyLinearVelocity = (targetBlkPos - blk.Position) * 14
                blk.AssemblyAngularVelocity = blk.AssemblyAngularVelocity * 0.75
                blk.CFrame = blk.CFrame:Lerp(flatCF, math.min(1, dt * 8))
            end
            local desiredRootY = blk.Position.Y + State.rideBlockHeight
            if root.Position.Y < desiredRootY - 0.15 then
                root.CFrame = CFrame.new(root.Position.X, desiredRootY, root.Position.Z)
                root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, math.max(0, root.AssemblyLinearVelocity.Y), root.AssemblyLinearVelocity.Z)
            end
        end
    end
end))

-- Free Cam look drag & Ride on Block tap-picker input
track(Svc.UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if State.freeCam then
        if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.Touch then
            Runtime.freeCamDragging = true
            Runtime.freeCamLastInput = input.Position
        end
    end
    if Runtime.rideBlockPickArmed then
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            Runtime.rideBlockPickArmed = false
            local cam = getCamera()
            if cam then
                local rx, ry
                if input.UserInputType == Enum.UserInputType.Touch then
                    rx, ry = input.Position.X, input.Position.Y
                else
                    local mp = Svc.UserInputService:GetMouseLocation()
                    rx, ry = mp.X, mp.Y
                end
                local ray = cam:ViewportPointToRay(rx, ry)
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                local ig = {}
                if getCharacter() then table.insert(ig, getCharacter()) end
                params.FilterDescendantsInstances = ig
                local res = workspace:Raycast(ray.Origin, ray.Direction * State.rideBlockRange, params)
                if res and res.Instance and selectRideBlock(res.Instance) then
                    State.rideOnBlock = true
                elseif UI.rideStatusLabel then
                    UI.rideStatusLabel.Text = "No valid block tapped within " .. tostring(State.rideBlockRange) .. " studs"
                end
            end
        end
    end
end))

track(Svc.UserInputService.InputChanged:Connect(function(input)
    if State.freeCam and Runtime.freeCamDragging then
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local prev = Runtime.freeCamLastInput
            Runtime.freeCamLastInput = input.Position
            if prev then
                local delta = input.Position - prev
                Runtime.freeCamYaw -= delta.X * 0.005
                Runtime.freeCamPitch = math.clamp(Runtime.freeCamPitch - delta.Y * 0.005, -1.48, 1.48)
            end
        end
    end
end))

track(Svc.UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.Touch then
        Runtime.freeCamDragging = false
        Runtime.freeCamLastInput = nil
    end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        Runtime.fastClickHolding = false
    end
end))

-- ============================================================================
-- AUTO FAST CLICK ENGINE (Adjustable CPS)
-- ============================================================================
track(Svc.UserInputService.InputBegan:Connect(function(input, gp)
    if gp or os.clock() < Runtime.uiClickBlockUntil then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        Runtime.fastClickHolding = true
    end
end))

track(task.spawn(function()
    while not Runtime.unloaded do
        if State.autoFastClick then
            local char = getCharacter()
            local hum = getHumanoid()
            local heldTool = char and char:FindFirstChildOfClass("Tool")
            if (heldTool ~= nil or Runtime.fastClickHolding) and hum and hum.Health > 0 then
                if heldTool then
                    pcall(function() heldTool:Activate() end)
                end
                if Runtime.fastClickHolding then
                    if type(mouse1click) == "function" then
                        pcall(mouse1click)
                    else
                        pcall(function()
                            local vim = game:GetService("VirtualInputManager")
                            local pos = Svc.UserInputService:GetMouseLocation()
                            vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
                            vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
                        end)
                    end
                end
            end
            task.wait(1 / math.clamp(State.fastClickCps, 5, 60))
        else
            task.wait(0.12)
        end
    end
end))

-- ============================================================================
-- FUSED HITBOX EXPANDER + HIT FUSION (Bullets, Fist, Knife, Swords, Sniper, Guns & Any Damage Items)
-- ============================================================================
local function restoreHitboxes()
    for rootPart, orig in pairs(Runtime.hitboxOriginals) do
        if rootPart and rootPart.Parent then
            rootPart.Size = orig.size
            rootPart.Transparency = orig.transparency
            rootPart.Color = orig.color
            rootPart.CanCollide = orig.canCollide
            rootPart.CanQuery = orig.canQuery
            rootPart.CanTouch = orig.canTouch
            rootPart.Massless = orig.massless
        end
    end
    table.clear(Runtime.hitboxOriginals)

    for part, orig in pairs(Runtime.hitboxExtraParts) do
        if part and part.Parent then
            part.CanQuery = orig.canQuery
            part.CanTouch = orig.canTouch
        end
    end
    table.clear(Runtime.hitboxExtraParts)

    for _, p in ipairs(Svc.Players:GetPlayers()) do
        if p.Character then
            for _, d in ipairs(p.Character:GetChildren()) do
                if d.Name == "TouchHitbox" or d.Name == "QuiHitboxWeld" then
                    d:Destroy()
                end
            end
        end
    end
end

local function applyHitboxes()
    if not State.hitboxOn then
        restoreHitboxes()
        return
    end
    local sz = State.hitboxSize
    for _, p in ipairs(Svc.Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local char = p.Character
            local rootPart = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            local skip = false
            if State.hitboxSelectedOnly and State.selectedPlayer ~= p then
                skip = true
            elseif State.hitboxEnemiesOnly and getTeamRelation(p) == "Teammate" then
                skip = true
            end

            if not skip and rootPart and hum and hum.Health > 0 then
                if not Runtime.hitboxOriginals[rootPart] then
                    Runtime.hitboxOriginals[rootPart] = {
                        size = rootPart.Size,
                        transparency = rootPart.Transparency,
                        color = rootPart.Color,
                        canCollide = rootPart.CanCollide,
                        canQuery = rootPart.CanQuery,
                        canTouch = rootPart.CanTouch,
                        massless = rootPart.Massless,
                    }
                end
                rootPart.Size = Vector3.new(sz, sz, sz)
                rootPart.CanCollide = false
                rootPart.CanQuery = true
                rootPart.CanTouch = true
                rootPart.Massless = true
                rootPart.Transparency = State.hitboxVisual and 0.72 or 1
                if State.hitboxVisual then
                    rootPart.Color = Runtime.accent
                end

                -- Keep Head/Torso queryable & touchable for Sniper/Gun raycasts, Knives, Swords, Fists
                for _, bpName in ipairs({ "Head", "UpperTorso", "LowerTorso", "Torso" }) do
                    local bp = char:FindFirstChild(bpName)
                    if bp and bp:IsA("BasePart") and not Runtime.hitboxExtraParts[bp] then
                        Runtime.hitboxExtraParts[bp] = { canQuery = bp.CanQuery, canTouch = bp.CanTouch }
                        bp.CanQuery = true
                        bp.CanTouch = true
                    end
                end

                -- Welded TouchHitbox part inside character model for .Touched (Fist/Knife/Sword) + Raycasts (Gun/Sniper)
                local touchBox = char:FindFirstChild("TouchHitbox")
                if not touchBox or not touchBox:IsA("BasePart") then
                    touchBox = make("Part", {
                        Name = "TouchHitbox",
                        Size = Vector3.new(sz, sz, sz),
                        CFrame = rootPart.CFrame,
                        Anchored = false,
                        CanCollide = false,
                        CanQuery = true,
                        CanTouch = true,
                        Massless = true,
                        Material = Enum.Material.Neon,
                        Color = Runtime.accent,
                        Transparency = State.hitboxVisual and 0.78 or 1,
                    }, char)
                    make("WeldConstraint", {
                        Name = "QuiHitboxWeld",
                        Part0 = rootPart,
                        Part1 = touchBox,
                    }, rootPart)
                    touchBox.CFrame = rootPart.CFrame
                else
                    touchBox.Size = Vector3.new(sz, sz, sz)
                    touchBox.Transparency = State.hitboxVisual and 0.78 or 1
                    touchBox.Color = Runtime.accent
                    touchBox.CanTouch = true
                    touchBox.CanQuery = true
                end
            else
                if rootPart and Runtime.hitboxOriginals[rootPart] then
                    local orig = Runtime.hitboxOriginals[rootPart]
                    Runtime.hitboxOriginals[rootPart] = nil
                    rootPart.Size = orig.size
                    rootPart.Transparency = orig.transparency
                    rootPart.Color = orig.color
                    rootPart.CanCollide = orig.canCollide
                    rootPart.CanQuery = orig.canQuery
                    rootPart.CanTouch = orig.canTouch
                    rootPart.Massless = orig.massless
                end
                local oldBox = char:FindFirstChild("TouchHitbox")
                if oldBox then oldBox:Destroy() end
            end
        end
    end
end

-- Projectile / Bullet / Fast-Damage Part Redirector (works on Bullets, Sniper rounds, Arrows, Knives, Magic, Any Damage Projectile — even inside subfolders)
track(workspace.DescendantAdded:Connect(function(child)
    if not State.hitboxOn then return end
    if not child:IsA("BasePart") or child.Anchored then return end
    local nm = child.Name:lower()
    local isProj = nm:find("bullet") or nm:find("proj") or nm:find("sniper") or nm:find("shot")
        or nm:find("ray") or nm:find("beam") or nm:find("arrow") or nm:find("bolt") or nm:find("orb")
        or nm:find("knife") or nm:find("kunai") or nm:find("dart") or nm:find("pellet")
        or nm:find("slash") or nm:find("hit") or nm:find("damage") or nm:find("shell")
        or nm:find("rocket") or nm:find("missile") or nm:find("magic") or nm:find("ammo")
        or child.AssemblyLinearVelocity.Magnitude > 35
    if not isProj then return end
    local myChar = getCharacter()
    if myChar and child:IsDescendantOf(myChar) then return end
    local myRoot = getRoot()
    if not myRoot or (child.Position - myRoot.Position).Magnitude > 95 then return end

    task.spawn(function()
        local startT = os.clock()
        while not Runtime.unloaded and State.hitboxOn and child and child.Parent and (os.clock() - startT) < 0.85 do
            local vel = child.AssemblyLinearVelocity
            if vel.Magnitude < 12 then break end
            local bestTargetRoot, bestDist = nil, State.hitboxSize * 1.8
            for _, p in ipairs(Svc.Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local skip = (State.hitboxSelectedOnly and State.selectedPlayer ~= p)
                        or (State.hitboxEnemiesOnly and getTeamRelation(p) == "Teammate")
                    if not skip then
                        local tr = p.Character:FindFirstChild("HumanoidRootPart")
                        local th = p.Character:FindFirstChildOfClass("Humanoid")
                        if tr and th and th.Health > 0 then
                            local toT = tr.Position - child.Position
                            local d = toT.Magnitude
                            if d > 0.1 and d < bestDist and vel.Unit:Dot(toT.Unit) > 0.45 then
                                bestDist = d
                                bestTargetRoot = tr
                            end
                        end
                    end
                end
            end
            if bestTargetRoot then
                child.AssemblyLinearVelocity = (bestTargetRoot.Position - child.Position).Unit * vel.Magnitude
            end
            task.wait()
        end
    end)
end))

-- Periodic Hitbox updater
track(task.spawn(function()
    while not Runtime.unloaded do
        if State.hitboxOn then applyHitboxes() end
        task.wait(0.28)
    end
end))

-- ============================================================================
-- SELF-SAFE FLING PLAYER (Launches target without affecting myself)
-- ============================================================================
local function flingSelectedPlayer(target)
    if State.flingBusy then return end
    local myRoot = getRoot()
    local myHum = getHumanoid()
    local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    local tHum = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    if not target or not myRoot or not myHum or not tRoot or not tHum or tHum.Health <= 0 then
        if UI.flingStatusLabel then UI.flingStatusLabel.Text = "Select an alive player first" end
        return
    end

    State.flingBusy = true
    Runtime.flingActive = true
    Runtime.flingReturnCF = myRoot.CFrame
    Runtime.flingOrigStates = {
        falling = myHum:GetStateEnabled(Enum.HumanoidStateType.FallingDown),
        ragdoll = myHum:GetStateEnabled(Enum.HumanoidStateType.Ragdoll),
    }
    if UI.flingStatusLabel then UI.flingStatusLabel.Text = "Flinging " .. target.DisplayName .. " (self-safe)..." end

    task.spawn(function()
        local startT = os.clock()
        local char = getCharacter()
        local limbs = {}
        if char then
            for _, obj in ipairs(char:GetDescendants()) do
                if obj:IsA("BasePart") and obj ~= myRoot then
                    limbs[obj] = obj.CanCollide
                    obj.CanCollide = false
                end
            end
        end
        myRoot.CanCollide = true

        while not Runtime.unloaded and State.flingBusy and Runtime.flingActive and (os.clock() - startT) < 1.45 do
            local mr = getRoot()
            local tr = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            local th = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
            if not mr or not tr or not th or th.Health <= 0 then break end
            local jitter = Vector3.new(math.sin(os.clock() * 65) * 0.45, 0, math.cos(os.clock() * 65) * 0.45)
            mr.CFrame = CFrame.new(tr.Position + jitter)
            task.wait()
        end

        -- Clean recovery: zero ALL velocity & angular spin, restore original CFrame and states
        Runtime.flingActive = false
        local mr = getRoot()
        local mh = getHumanoid()
        if mr then
            mr.AssemblyLinearVelocity = Vector3.zero
            mr.AssemblyAngularVelocity = Vector3.zero
            if Runtime.flingReturnCF then
                mr.CFrame = Runtime.flingReturnCF
            end
        end
        for limb, origCollide in pairs(limbs) do
            if limb and limb.Parent then limb.CanCollide = origCollide end
        end
        if mh and Runtime.flingOrigStates then
            pcall(function()
                mh:SetStateEnabled(Enum.HumanoidStateType.FallingDown, Runtime.flingOrigStates.falling)
                mh:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, Runtime.flingOrigStates.ragdoll)
            end)
        end
        State.flingBusy = false
        if UI.flingStatusLabel then UI.flingStatusLabel.Text = "Fling finished — you are unaffected" end
    end)
end

-- ============================================================================
-- EQUIPPABLE CLICK TP TOOL
-- ============================================================================
local function removeClickTpTool()
    if UI.clickTpConn then
        pcall(function() UI.clickTpConn:Disconnect() end)
        UI.clickTpConn = nil
    end
    if UI.clickTpToolInst and UI.clickTpToolInst.Parent then
        UI.clickTpToolInst:Destroy()
    end
    UI.clickTpToolInst = nil
    for _, container in ipairs({ getBackpack(), getCharacter() }) do
        if container then
            local t = container:FindFirstChild("Click TP Tool")
            if t then t:Destroy() end
        end
    end
end

local function giveClickTpTool()
    removeClickTpTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", {
        Name = "Click TP Tool",
        RequiresHandle = false,
        ToolTip = "Click or tap anywhere to teleport",
    }, bp)
    make("Part", {
        Name = "Handle",
        Size = Vector3.new(0.3, 0.85, 0.3),
        Material = Enum.Material.Neon,
        Color = Runtime.accent,
        CanCollide = false,
        Massless = true,
    }, tool)
    UI.clickTpToolInst = tool
    UI.clickTpConn = tool.Activated:Connect(function()
        local root = getRoot()
        local cam = getCamera()
        if not root or not cam then return end
        local mp = Svc.UserInputService:GetMouseLocation()
        local unitRay = cam:ViewportPointToRay(mp.X, mp.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ig = { Runtime.walkPads.Water, Runtime.walkPads.Lava, Runtime.walkPads.Fire, Runtime.walkPads.Void }
        if getCharacter() then table.insert(ig, getCharacter()) end
        params.FilterDescendantsInstances = ig
        local res = workspace:Raycast(unitRay.Origin, unitRay.Direction * 2500, params)
        local targetPos = res and res.Position or (unitRay.Origin + unitRay.Direction * 65)
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3.2, 0))
    end)
end

-- ============================================================================
-- AUTO SHOOT (Murderer & Non-Team Detected), AUTO GRAB, AUTO PICK UP, AUTO HEAL
-- ============================================================================
local GUN_KEYWORDS = { "gun", "revolver", "pistol", "sheriff", "sniper", "rifle", "shotgun", "blaster", "bow", "crossbow", "laser", "carbine", "smg", "ak", "m4", "deagle", "handgun" }
local HEAL_KEYWORDS = { "medkit", "med", "heal", "bandage", "potion", "health", "syringe", "apple", "berry", "food", "bread", "water", "regen", "elixir", "aid" }
local GRAB_TOOL_KEYWORDS = { "grab", "carry", "capture", "kidnap", "catch", "net", "rope", "handcuff", "cuff" }

local function findAndEquipToolByKeywords(keywords)
    local char = getCharacter()
    local hum = getHumanoid()
    if not char or not hum then return nil end
    local held = char:FindFirstChildOfClass("Tool")
    if held then
        local low = held.Name:lower()
        for _, kw in ipairs(keywords) do
            if low:find(kw, 1, true) then return held end
        end
    end
    local bp = getBackpack()
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                local low = t.Name:lower()
                for _, kw in ipairs(keywords) do
                    if low:find(kw, 1, true) then
                        pcall(function() hum:EquipTool(t) end)
                        return t
                    end
                end
            end
        end
    end
    return held
end

local function fireWeaponAtTarget(targetPlayer)
    local tChar = targetPlayer and targetPlayer.Character
    local tRoot = tChar and (tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Head"))
    if not tRoot then return false end
    local gun = findAndEquipToolByKeywords(GUN_KEYWORDS)
    if not gun then return false end

    local cam = getCamera()
    local aimPos = tRoot.Position + (tRoot.AssemblyLinearVelocity * 0.08)

    -- Aim camera smoothly toward target for camera-raycast weapons
    if cam then
        pcall(function()
            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, aimPos)
        end)
    end

    pcall(function() gun:Activate() end)

    -- Trigger mouse-aimed + VirtualInputManager click directly at target screen coordinates
    if cam then
        local sp = cam:WorldToViewportPoint(aimPos)
        if sp.Z > 0 then
            if type(mousemoverel) == "function" then
                local mp = Svc.UserInputService:GetMouseLocation()
                local dx, dy = sp.X - mp.X, sp.Y - mp.Y
                if math.abs(dx) > 1 or math.abs(dy) > 1 then
                    pcall(mousemoverel, dx, dy)
                end
            end
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendMouseButtonEvent(sp.X, sp.Y, 0, true, game, 0)
                vim:SendMouseButtonEvent(sp.X, sp.Y, 0, false, game, 0)
            end)
        end
    end
    return true
end

local function triggerPromptsOn(instOrModel)
    if not instOrModel then return false end
    local fired = false
    for _, d in ipairs(instOrModel:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled then
            if type(fireproximityprompt) == "function" then
                local ok = pcall(fireproximityprompt, d)
                if ok then
                    fired = true
                end
            end
            if not fired then
                pcall(function()
                    d:InputHoldBegin()
                    task.delay(math.min((d.HoldDuration or 0.05) + 0.04, 0.35), function()
                        if d and d.Parent then pcall(function() d:InputHoldEnd() end) end
                    end)
                end)
                fired = true
            end
        elseif d:IsA("ClickDetector") and type(fireclickdetector) == "function" then
            local ok = pcall(fireclickdetector, d)
            if ok then fired = true end
        end
    end
    return fired
end

local function safeFireRemote(remote, ...)
    if not remote or not remote.Parent then return false end
    return pcall(function()
        remote:FireServer(...)
    end)
end

-- Main Smart Combat & Player Auto-Actions Loop
track(task.spawn(function()
    while not Runtime.unloaded do
        local anyOn = State.autoShootMurderer or State.autoShootNonTeam
            or State.autoGrabPlayer or State.autoPickupPlayer
            or State.autoHealSelf or State.autoHealOthers
        if anyOn then
            local myRoot = getRoot()
            local myHum = getHumanoid()
            local char = getCharacter()
            local now = os.clock()
            local statusMsg = "Active: "
            local didStatus = false

            if myRoot and myHum and myHum.Health > 0 then
                -- 1. Auto Shoot Murderer
                if State.autoShootMurderer and (now - Runtime.autoShootLastFire) >= math.clamp(State.autoShootDelay, 0.12, 2.0) then
                    local murderTarget = nil
                    local bestD = State.autoShootRange
                    for _, p in ipairs(Svc.Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character then
                            local role = detectPlayerRole(p)
                            local hum = p.Character:FindFirstChildOfClass("Humanoid")
                            local tr = p.Character:FindFirstChild("HumanoidRootPart")
                            if role == "Murderer" and hum and hum.Health > 0 and tr then
                                local d = (tr.Position - myRoot.Position).Magnitude
                                if d < bestD then
                                    bestD = d
                                    murderTarget = p
                                end
                            end
                        end
                    end
                    if murderTarget and fireWeaponAtTarget(murderTarget) then
                        Runtime.autoShootLastFire = now
                        statusMsg = statusMsg .. "Shot Murderer (" .. murderTarget.DisplayName .. ")  "
                        didStatus = true
                    end
                end

                -- 2. Auto Shoot Non-Team Detected
                if State.autoShootNonTeam and (now - Runtime.autoShootLastFire) >= math.clamp(State.autoShootDelay, 0.12, 2.0) then
                    local enemyTarget = nil
                    local bestD = State.autoShootRange
                    for _, p in ipairs(Svc.Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character and getTeamRelation(p) ~= "Teammate" then
                            local rel = getTeamRelation(p)
                            local hum = p.Character:FindFirstChildOfClass("Humanoid")
                            local tr = p.Character:FindFirstChild("HumanoidRootPart")
                            local isEnemy = (rel == "Enemy")
                                or (hasActiveTeams() and p.Team ~= LocalPlayer.Team and not p.Neutral)
                            if isEnemy and hum and hum.Health > 0 and tr then
                                local d = (tr.Position - myRoot.Position).Magnitude
                                if d < bestD then
                                    bestD = d
                                    enemyTarget = p
                                end
                            end
                        end
                    end
                    if enemyTarget and fireWeaponAtTarget(enemyTarget) then
                        Runtime.autoShootLastFire = now
                        statusMsg = statusMsg .. "Shot Enemy (" .. enemyTarget.DisplayName .. ")  "
                        didStatus = true
                    end
                end

                -- 3. Auto Grab Player (if game has auto grab)
                if State.autoGrabPlayer and (now - Runtime.autoActionLastTick) >= 0.45 then
                    local tgt = State.selectedPlayer
                    if not tgt then
                        local bestD = 180
                        for _, p in ipairs(Svc.Players:GetPlayers()) do
                            if p ~= LocalPlayer and p.Character and getTeamRelation(p) ~= "Teammate" then
                                local tr = p.Character:FindFirstChild("HumanoidRootPart")
                                if tr then
                                    local d = (tr.Position - myRoot.Position).Magnitude
                                    if d < bestD then bestD = d; tgt = p end
                                end
                            end
                        end
                    end
                    if tgt and tgt.Character and tgt.Character:FindFirstChild("HumanoidRootPart") then
                        local tr = tgt.Character.HumanoidRootPart
                        local d = (tr.Position - myRoot.Position).Magnitude
                        findAndEquipToolByKeywords(GRAB_TOOL_KEYWORDS)
                        local firedAny = false
                        for _, rem in ipairs(Runtime.detectedRemotes.grab) do
                            if safeFireRemote(rem, tgt, tgt.Character) then firedAny = true end
                        end
                        if d <= 16 then
                            firedAny = triggerPromptsOn(tgt.Character) or firedAny
                        elseif d <= 120 then
                            myRoot.CFrame = CFrame.lookAt(tr.Position + Vector3.new(0, 0, 3.2), tr.Position)
                            firedAny = triggerPromptsOn(tgt.Character) or firedAny
                        end
                        if firedAny then
                            Runtime.autoActionLastTick = now
                            statusMsg = statusMsg .. "Grab -> " .. tgt.DisplayName .. "  "
                            didStatus = true
                        end
                    end
                end

                -- 4. Auto Pick Up Player (if game has auto pick up player)
                if State.autoPickupPlayer and (now - Runtime.autoActionLastTick) >= 0.45 then
                    local targetChar, targetName = nil, nil
                    if State.selectedPlayer and State.selectedPlayer.Character then
                        targetChar = State.selectedPlayer.Character
                        targetName = State.selectedPlayer.DisplayName
                    else
                        local bestD = 220
                        for _, p in ipairs(Svc.Players:GetPlayers()) do
                            if p ~= LocalPlayer and p.Character then
                                local tr = p.Character:FindFirstChild("HumanoidRootPart")
                                if tr then
                                    local d = (tr.Position - myRoot.Position).Magnitude
                                    if d < bestD then bestD = d; targetChar = p.Character; targetName = p.DisplayName end
                                end
                            end
                        end
                    end
                    if targetChar then
                        local fired = triggerPromptsOn(targetChar)
                        for _, rem in ipairs(Runtime.detectedRemotes.pickup) do
                            if safeFireRemote(rem, targetChar) then fired = true end
                        end
                        if fired then
                            Runtime.autoActionLastTick = now
                            statusMsg = statusMsg .. "Pick Up -> " .. tostring(targetName) .. "  "
                            didStatus = true
                        end
                    end
                end

                -- 5. Auto Heal Self & Auto Heal Other Players (if game has auto heal)
                local threshRatio = math.clamp(State.autoHealThreshold, 10, 99) / 100
                if State.autoHealSelf and (myHum.Health / math.max(1, myHum.MaxHealth)) <= threshRatio and (now - Runtime.autoActionLastTick) >= 0.5 then
                    local healTool = findAndEquipToolByKeywords(HEAL_KEYWORDS)
                    local healed = false
                    if healTool then
                        pcall(function() healTool:Activate() end)
                        healed = true
                    end
                    for _, rem in ipairs(Runtime.detectedRemotes.heal) do
                        if safeFireRemote(rem) or safeFireRemote(rem, LocalPlayer) then
                            healed = true
                        end
                    end
                    if healed then
                        Runtime.autoActionLastTick = now
                        statusMsg = statusMsg .. "Auto Heal Self  "
                        didStatus = true
                    end
                end

                if State.autoHealOthers and (now - Runtime.autoActionLastTick) >= 0.5 then
                    local injured = nil
                    local bestRatio = threshRatio
                    for _, p in ipairs(Svc.Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character then
                            local allowed = true
                            if State.autoHealTeammatesOnly and getTeamRelation(p) ~= "Teammate" then
                                allowed = false
                            elseif not State.autoHealTeammatesOnly and hasActiveTeams() and getTeamRelation(p) ~= "Teammate" then
                                allowed = false
                            end
                            if allowed then
                                local th = p.Character:FindFirstChildOfClass("Humanoid")
                                local tr = p.Character:FindFirstChild("HumanoidRootPart")
                                if th and tr and th.Health > 0 then
                                    local r = th.Health / math.max(1, th.MaxHealth)
                                    if r <= bestRatio then
                                        bestRatio = r
                                        injured = p
                                    end
                                end
                            end
                        end
                    end
                    if injured and injured.Character then
                        local healTool = findAndEquipToolByKeywords(HEAL_KEYWORDS)
                        local healed = false
                        for _, rem in ipairs(Runtime.detectedRemotes.heal) do
                            if safeFireRemote(rem, injured, injured.Character) then healed = true end
                        end
                        local tr = injured.Character:FindFirstChild("HumanoidRootPart")
                        if tr and (tr.Position - myRoot.Position).Magnitude > 12 and (tr.Position - myRoot.Position).Magnitude <= 90 then
                            myRoot.CFrame = CFrame.lookAt(tr.Position + Vector3.new(2.5, 0, 2.5), tr.Position)
                        end
                        if healTool then
                            pcall(function() healTool:Activate() end)
                            healed = true
                        end
                        if triggerPromptsOn(injured.Character) then healed = true end
                        if healed then
                            Runtime.autoActionLastTick = now
                            statusMsg = statusMsg .. "Healed " .. injured.DisplayName .. "  "
                            didStatus = true
                        end
                    end
                end
            end

            if UI.autoCombatStatusLabel then
                UI.autoCombatStatusLabel.Text = didStatus and statusMsg or "Auto Combat/Player Actions: Scanning (Idle)"
            end
            task.wait(0.2)
        else
            if UI.autoCombatStatusLabel then
                UI.autoCombatStatusLabel.Text = "Auto Combat/Player Actions: Off"
            end
            task.wait(0.35)
        end
    end
end))

-- ============================================================================
-- WORLD SCANNER (Items, Fruits, NPCs, Monsters, Anomalies, Drops)
-- + AUTO LOOT, AUTO FARM, AUTO MINE (with resource filter), AUTO CHOP TREES
-- ============================================================================
local COIN_GEM_LOOT_KW = {
    "coin", "cash", "money", "gold", "token", "gem", "diamond", "ruby", "emerald",
    "loot", "drop", "chest", "treasure", "crate", "box", "bag", "orb", "reward", "pickup", "gift", "item",
}
local FARM_NODE_KW = { "crop", "plant", "seed", "harvest", "berry", "fruit", "wheat", "corn", "carrot", "flower", "soil", "plot", "pumpkin", "tomato" }
local MINE_TOOL_KW = { "pickaxe", "pick", "drill", "mattock", "mine", "hammer", "jackhammer", "chisel", "excavator" }
local CHOP_TOOL_KW = { "axe", "hatchet", "chainsaw", "saw", "lumber", "logger", "machete", "wood", "scythe" }

local function refreshWorldCache()
    local items, fruits, entities, drops = {}, {}, {}, {}
    local seenItems, seenFruits, seenEntities = {}, {}, {}
    local boxKw = parseKeywords(State.boxSearchText)

    local count = 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        count += 1
        if count > 1800 then break end
        if not inst.Parent or isPlayerCharacter(inst) or isHelperInstance(inst) or inst:IsA("Terrain") then
            continue
        end

        -- 1. Fruits (Models, Tools, or standalone BaseParts)
        if (inst:IsA("Model") or inst:IsA("Tool")) and isFruitInstance(inst) and not seenFruits[inst] then
            seenFruits[inst] = true
            table.insert(fruits, inst)
        elseif inst:IsA("BasePart") and inst.Transparency < 1 and isFruitInstance(inst) then
            local parentModel = inst:FindFirstAncestorOfClass("Model")
            local parentTool = inst:FindFirstAncestorOfClass("Tool")
            local fNode = parentTool or parentModel or inst
            if fNode ~= workspace and not seenFruits[fNode] then
                seenFruits[fNode] = true
                table.insert(fruits, fNode)
            end
        end

        -- 2. Non-Player Entities (NPCs, Monsters, Anomalies, Shape Shifters, Roles)
        if inst:IsA("Model") and not Svc.Players:GetPlayerFromCharacter(inst) and not seenEntities[inst] then
            local role, color = classifyNonPlayerModel(inst)
            if role then
                local anchor = inst.PrimaryPart or inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Head") or inst:FindFirstChildWhichIsA("BasePart")
                if anchor then
                    seenEntities[inst] = true
                    table.insert(entities, { model = inst, part = anchor, role = role, color = color })
                end
            end
        end

        -- 3. Dropped Tools
        if inst:IsA("Tool") then
            local handle = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart")
            if handle and not handle:IsDescendantOf(getCharacter() or workspace) then
                table.insert(drops, { part = handle, label = inst.Name, inst = inst })
            end
        end

        -- 4. Items / Boxes / Treasures / Coins / Gems / Lootables
        if inst:IsA("BasePart") and inst.Transparency < 1 and not seenItems[inst] then
            local model = inst:FindFirstAncestorOfClass("Model")
            local isDictated = matchesKeywordList(inst.Name, boxKw, State.boxStrictExact)
                or (model and model ~= workspace and not Svc.Players:GetPlayerFromCharacter(model) and matchesKeywordList(model.Name, boxKw, State.boxStrictExact))
            local isSmallDrop = (not inst.Anchored or inst:FindFirstChildOfClass("TouchTransmitter") ~= nil)
                and inst.Size.Magnitude <= 14
                and (matchesKeywordList(inst.Name, COIN_GEM_LOOT_KW, false) or inst:FindFirstChildOfClass("TouchTransmitter") ~= nil)
            local prompt = inst:FindFirstChildOfClass("ProximityPrompt")
            local clickDet = inst:FindFirstChildOfClass("ClickDetector")

            if isDictated or isSmallDrop or prompt or clickDet then
                if isDictated then
                    seenItems[inst] = true
                    local displayLabel = (model and model ~= workspace and matchesKeywordList(model.Name, boxKw, State.boxStrictExact)) and model.Name or inst.Name
                    table.insert(items, { part = inst, label = displayLabel })
                end
                if prompt or clickDet or isSmallDrop then
                    table.insert(drops, { part = inst, label = inst.Name, inst = inst, prompt = prompt, click = clickDet })
                end
            end
        end
    end

    Runtime.cachedItems = items
    Runtime.cachedFruits = fruits
    Runtime.cachedEntities = entities
    Runtime.cachedLootDrops = drops
    Runtime.lastWorldScan = os.clock()
end

track(task.spawn(function()
    while not Runtime.unloaded do
        refreshWorldCache()
        if UI.refreshBoxTable then pcall(UI.refreshBoxTable) end
        task.wait(0.8)
    end
end))

-- World Auto Loot / Auto Farm / Auto Mine / Auto Chop Execution Loop
track(task.spawn(function()
    while not Runtime.unloaded do
        local anyOn = State.autoLootAll or State.autoFarm or State.autoMine or State.autoChop
        if anyOn then
            local myRoot = getRoot()
            local myHum = getHumanoid()
            local char = getCharacter()
            if myRoot and myHum and myHum.Health > 0 then
                local status = nil

                -- 1. Auto Loot Everything that drops and is lootable
                if State.autoLootAll then
                    local bestDrop, bestDist = nil, State.autoLootRange
                    for _, entry in ipairs(Runtime.cachedLootDrops) do
                        if entry.part and entry.part.Parent then
                            local d = (entry.part.Position - myRoot.Position).Magnitude
                            if d < bestDist then
                                bestDist = d
                                bestDrop = entry
                            end
                        end
                    end
                    if bestDrop and bestDrop.part and bestDrop.part.Parent then
                        status = "Auto Loot: " .. bestDrop.label .. " [" .. tostring(math.floor(bestDist)) .. "m]"
                        myRoot.AssemblyLinearVelocity = Vector3.zero
                        myRoot.CFrame = bestDrop.part.CFrame + Vector3.new(0, 1.8, 0)
                        task.wait(0.06)
                        triggerPromptsOn(bestDrop.part)
                        if bestDrop.part.Parent:IsA("Model") then
                            triggerPromptsOn(bestDrop.part.Parent)
                        end
                        if type(firetouchinterest) == "function" then
                            pcall(firetouchinterest, myRoot, bestDrop.part, 0)
                            pcall(firetouchinterest, myRoot, bestDrop.part, 1)
                        end
                        for _, rem in ipairs(Runtime.detectedRemotes.loot) do
                            safeFireRemote(rem, bestDrop.part)
                        end
                    end
                end

                -- 2. Auto Farm (Crops, Plants, Harvestables & Game Farm Remotes)
                if not status and State.autoFarm then
                    local farmTarget, bestDist = nil, State.autoFarmRange
                    local count = 0
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        count += 1
                        if count > 1400 then break end
                        if inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Transparency < 1 and not isPlayerCharacter(inst) and not isHelperInstance(inst) then
                            local low = inst.Name:lower()
                            if matchesKeywordList(low, FARM_NODE_KW, false) or low:find("coin") or low:find("cash") or low:find("drop") or low:find("crop") then
                                local d = (inst.Position - myRoot.Position).Magnitude
                                if d < bestDist then
                                    bestDist = d
                                    farmTarget = inst
                                end
                            end
                        end
                    end
                    if farmTarget then
                        status = "Auto Farm: " .. farmTarget.Name .. " [" .. tostring(math.floor(bestDist)) .. "m]"
                        myRoot.AssemblyLinearVelocity = Vector3.zero
                        myRoot.CFrame = CFrame.lookAt(farmTarget.Position + Vector3.new(2.5, 2, 2.5), farmTarget.Position)
                        task.wait(0.06)
                        triggerPromptsOn(farmTarget)
                        if farmTarget.Parent then triggerPromptsOn(farmTarget.Parent) end
                        local held = char and char:FindFirstChildOfClass("Tool")
                        if held then pcall(function() held:Activate() end) end
                        for _, rem in ipairs(Runtime.detectedRemotes.farm) do
                            safeFireRemote(rem, farmTarget)
                        end
                    end
                end

                -- 3. Auto Mine (Equips Mining Tool + Resource Filter: Stone, Coal, Iron, Gold, Diamond, Ore, etc.)
                if not status and State.autoMine then
                    local mineKw = parseKeywords(State.autoMineFilter)
                    if #mineKw == 0 then mineKw = { "stone", "coal", "iron", "gold", "diamond", "ore", "rock", "crystal" } end
                    local mineTarget, bestDist = nil, State.autoMineRange
                    local count = 0
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        count += 1
                        if count > 1400 then break end
                        if inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Transparency < 1 and not isPlayerCharacter(inst) and not isHelperInstance(inst) then
                            local model = inst:FindFirstAncestorOfClass("Model")
                            local mName = (model and model ~= workspace and not Svc.Players:GetPlayerFromCharacter(model)) and model.Name or inst.Name
                            if State.autoMineAll or matchesKeywordList(mName, mineKw, false) or matchesKeywordList(inst.Name, mineKw, false) then
                                local d = (inst.Position - myRoot.Position).Magnitude
                                if d > 2 and d < bestDist then
                                    bestDist = d
                                    mineTarget = inst
                                end
                            end
                        end
                    end
                    if mineTarget then
                        status = "Auto Mining: " .. mineTarget.Name .. " [" .. tostring(math.floor(bestDist)) .. "m]"
                        findAndEquipToolByKeywords(MINE_TOOL_KW)
                        local pos = mineTarget.Position + Vector3.new(3.2, 1.8, 3.2)
                        myRoot.AssemblyLinearVelocity = Vector3.zero
                        myRoot.CFrame = CFrame.lookAt(pos, mineTarget.Position)
                        triggerPromptsOn(mineTarget)
                        if mineTarget.Parent and mineTarget.Parent:IsA("Model") then triggerPromptsOn(mineTarget.Parent) end
                        local held = char and char:FindFirstChildOfClass("Tool")
                        if held then
                            for _ = 1, 3 do
                                if not State.autoMine then break end
                                pcall(function() held:Activate() end)
                                task.wait(0.14)
                            end
                        end
                        for _, rem in ipairs(Runtime.detectedRemotes.mine) do
                            safeFireRemote(rem, mineTarget)
                        end
                    end
                end

                -- 4. Auto Chop Trees (Equips Axe / Chopping Tools)
                if not status and State.autoChop then
                    local chopKw = parseKeywords(State.autoChopFilter)
                    if #chopKw == 0 then chopKw = { "tree", "wood", "log", "oak", "pine", "palm", "birch", "timber", "trunk" } end
                    local chopTarget, bestDist = nil, State.autoChopRange
                    local count = 0
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        count += 1
                        if count > 1400 then break end
                        if inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Transparency < 1 and not isPlayerCharacter(inst) and not isHelperInstance(inst) then
                            local model = inst:FindFirstAncestorOfClass("Model")
                            local mName = (model and model ~= workspace and not Svc.Players:GetPlayerFromCharacter(model)) and model.Name or inst.Name
                            if matchesKeywordList(mName, chopKw, false) or matchesKeywordList(inst.Name, chopKw, false) then
                                local d = (inst.Position - myRoot.Position).Magnitude
                                if d > 2 and d < bestDist then
                                    bestDist = d
                                    chopTarget = inst
                                end
                            end
                        end
                    end
                    if chopTarget then
                        status = "Auto Chopping: " .. chopTarget.Name .. " [" .. tostring(math.floor(bestDist)) .. "m]"
                        findAndEquipToolByKeywords(CHOP_TOOL_KW)
                        local pos = chopTarget.Position + Vector3.new(3.4, 1.5, 3.4)
                        myRoot.AssemblyLinearVelocity = Vector3.zero
                        myRoot.CFrame = CFrame.lookAt(pos, chopTarget.Position)
                        triggerPromptsOn(chopTarget)
                        if chopTarget.Parent and chopTarget.Parent:IsA("Model") then triggerPromptsOn(chopTarget.Parent) end
                        local held = char and char:FindFirstChildOfClass("Tool")
                        if held then
                            for _ = 1, 3 do
                                if not State.autoChop then break end
                                pcall(function() held:Activate() end)
                                task.wait(0.14)
                            end
                        end
                        for _, rem in ipairs(Runtime.detectedRemotes.chop) do
                            safeFireRemote(rem, chopTarget)
                        end
                    end
                end

                if UI.worldStatusLabel then
                    UI.worldStatusLabel.Text = status or "World Automation: Scanning for targets..."
                end
            end
            task.wait(0.25)
        else
            if UI.worldStatusLabel then
                UI.worldStatusLabel.Text = "World Automation: Off"
            end
            task.wait(0.35)
        end
    end
end))

-- ============================================================================
-- ESP RENDER SYSTEM (Highlights, Skeleton, Name & Distance only — NO Box ESP)
-- Supports: Players, Items, Fruits (Name & Dist only), NPCs, Monsters,
--           Anomalies, Murderer, Sheriff, Imposter, Shape Shifter
-- ============================================================================
local R15_BONES = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
    { "Head", CFrame.new(0, 0, 0), "Torso", CFrame.new(0, 1, 0) },
    { "Torso", CFrame.new(0, 1, 0), "Torso", CFrame.new(0, -1, 0) },
    { "Torso", CFrame.new(-1, 0.8, 0), "Left Arm", CFrame.new(0, 0.8, 0) },
    { "Left Arm", CFrame.new(0, 0.8, 0), "Left Arm", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(1, 0.8, 0), "Right Arm", CFrame.new(0, 0.8, 0) },
    { "Right Arm", CFrame.new(0, 0.8, 0), "Right Arm", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(-0.5, -1, 0), "Left Leg", CFrame.new(0, 0.8, 0) },
    { "Left Leg", CFrame.new(0, 0.8, 0), "Left Leg", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(0.5, -1, 0), "Right Leg", CFrame.new(0, 0.8, 0) },
    { "Right Leg", CFrame.new(0, 0.8, 0), "Right Leg", CFrame.new(0, -0.8, 0) },
}

local function drawLine2D(frame, p1, p2, thickness)
    local delta = p2 - p1
    local len = delta.Magnitude
    if len < 1 then
        frame.Visible = false
        return
    end
    local mid = (p1 + p2) * 0.5
    frame.Visible = true
    frame.Size = UDim2.fromOffset(len, thickness or 2)
    frame.Position = UDim2.fromOffset(mid.X, mid.Y)
    frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
end

local function makeEspHighlight(color)
    return make("Highlight", {
        Adornee = nil,
        Enabled = false,
        FillColor = color or Runtime.accent,
        FillTransparency = 0.62,
        OutlineColor = Col.WHITE,
        OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, highlightFolder)
end

local function makeEspLabel(color, textSize)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(260, 20),
        AnchorPoint = Vector2.new(0.5, 1),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = color or Col.WHITE,
        TextSize = textSize or 13,
        TextStrokeTransparency = 0.15,
        TextStrokeColor3 = Color3.new(0, 0, 0),
        Visible = false,
        ZIndex = 3,
    }, UI.espOverlay)
end

local function createPlayerEsp(player)
    if player == LocalPlayer or Runtime.espPlayerObjects[player] then return end
    local skel = {}
    for _ = 1, #R15_BONES do
        table.insert(skel, make("Frame", {
            BackgroundColor3 = Runtime.accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Visible = false,
            ZIndex = 2,
        }, UI.espOverlay))
    end
    Runtime.espPlayerObjects[player] = {
        highlight = makeEspHighlight(Runtime.accent),
        label = makeEspLabel(Col.WHITE, 13),
        skeleton = skel,
    }
end

local function removePlayerEsp(player)
    local entry = Runtime.espPlayerObjects[player]
    if not entry then return end
    if entry.highlight then entry.highlight:Destroy() end
    if entry.label then entry.label:Destroy() end
    for _, seg in ipairs(entry.skeleton) do seg:Destroy() end
    Runtime.espPlayerObjects[player] = nil
end

for _, p in ipairs(Svc.Players:GetPlayers()) do createPlayerEsp(p) end
track(Svc.Players.PlayerAdded:Connect(createPlayerEsp))
track(Svc.Players.PlayerRemoving:Connect(removePlayerEsp))

local function anyEspEnabled()
    return State.espPlayers or State.espItems or State.espFruits or State.espNpcsMonsters
        or State.espAnomalies or State.espMurderer or State.espSheriff
        or State.espImposter or State.espShapeShifter or State.espMonster
end

track(Svc.RunService.RenderStepped:Connect(function()
    local cam = getCamera()
    if not cam then return end
    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or cam.CFrame.Position

    if not anyEspEnabled() then
        for _, entry in pairs(Runtime.espPlayerObjects) do
            entry.highlight.Enabled = false
            entry.label.Visible = false
            for _, seg in ipairs(entry.skeleton) do seg.Visible = false end
        end
        for _, obj in pairs(Runtime.espEntityObjects) do
            if obj.highlight then obj.highlight:Destroy() end
            if obj.label then obj.label:Destroy() end
            for _, seg in ipairs(obj.skeleton) do seg:Destroy() end
        end
        table.clear(Runtime.espEntityObjects)
        for _, obj in pairs(Runtime.espItemObjects) do
            if obj.highlight then obj.highlight:Destroy() end
            if obj.label then obj.label:Destroy() end
        end
        table.clear(Runtime.espItemObjects)
        for _, obj in pairs(Runtime.espFruitObjects) do
            if obj.label then obj.label:Destroy() end
        end
        table.clear(Runtime.espFruitObjects)
        return
    end

    local anyRoleCatOn = State.espMurderer or State.espSheriff or State.espImposter
        or State.espShapeShifter or State.espAnomalies or State.espMonster
    local roleWanted = {
        Murderer = State.espMurderer,
        Sheriff = State.espSheriff,
        Imposter = State.espImposter,
        ["Shape Shifter"] = State.espShapeShifter,
        Anomaly = State.espAnomalies,
        Monster = State.espMonster or State.espNpcsMonsters,
        NPC = State.espNpcsMonsters,
        Player = State.espPlayers,
    }

    -- 1. Player ESP (deduplicated per player, priority role tag + Highlight / Skeleton / Name & Distance)
    for player, entry in pairs(Runtime.espPlayerObjects) do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local role, roleColor = detectPlayerRole(player)
        local effectiveRole = role or "Player"
        local shouldShow = (roleWanted[effectiveRole] == true) or (State.espPlayers and (role == nil or not anyRoleCatOn))

        if not shouldShow or not char or not root or not hum or hum.Health <= 0 then
            entry.highlight.Enabled = false
            entry.label.Visible = false
            for _, seg in ipairs(entry.skeleton) do seg.Visible = false end
            continue
        end

        local color = roleColor or Col.ROLES.Player
        if State.espHighlight then
            if entry.highlight.Adornee ~= char then entry.highlight.Adornee = char end
            entry.highlight.FillColor = color
            entry.highlight.Enabled = true
        else
            entry.highlight.Enabled = false
        end

        local rootSp = cam:WorldToViewportPoint(root.Position)
        local studs = math.floor((myPos - root.Position).Magnitude + 0.5)

        if State.espNameDist and rootSp.Z > 0 then
            local head = char:FindFirstChild("Head") or root
            local topSp = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 2.2, 0))
            local tag = (effectiveRole ~= "Player") and ("[" .. effectiveRole:upper() .. "] ") or ""
            entry.label.Visible = true
            entry.label.Text = tag .. player.DisplayName .. " [" .. tostring(studs) .. "m]"
            entry.label.TextColor3 = color
            entry.label.Position = UDim2.fromOffset(topSp.X, topSp.Y)
        else
            entry.label.Visible = false
        end

        if State.espSkeleton and rootSp.Z > 0 then
            local isR15 = char:FindFirstChild("UpperTorso") ~= nil
            local lines = entry.skeleton
            if isR15 then
                for i, pair in ipairs(R15_BONES) do
                    local seg = lines[i]
                    local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
                    if seg and a and b then
                        seg.BackgroundColor3 = color
                        local spA, spB = cam:WorldToViewportPoint(a.Position), cam:WorldToViewportPoint(b.Position)
                        if spA.Z > 0 and spB.Z > 0 then
                            drawLine2D(seg, Vector2.new(spA.X, spA.Y), Vector2.new(spB.X, spB.Y), 2)
                        else
                            seg.Visible = false
                        end
                    elseif seg then
                        seg.Visible = false
                    end
                end
            else
                for i, bone in ipairs(R6_BONES) do
                    local seg = lines[i]
                    local partA, partB = char:FindFirstChild(bone[1]), char:FindFirstChild(bone[3])
                    if seg and partA and partB then
                        seg.BackgroundColor3 = color
                        local spA = cam:WorldToViewportPoint((partA.CFrame * bone[2]).Position)
                        local spB = cam:WorldToViewportPoint((partB.CFrame * bone[4]).Position)
                        if spA.Z > 0 and spB.Z > 0 then
                            drawLine2D(seg, Vector2.new(spA.X, spA.Y), Vector2.new(spB.X, spB.Y), 2)
                        else
                            seg.Visible = false
                        end
                    elseif seg then
                        seg.Visible = false
                    end
                end
                for i = #R6_BONES + 1, #lines do lines[i].Visible = false end
            end
        else
            for _, seg in ipairs(entry.skeleton) do seg.Visible = false end
        end
    end

    -- 2. Non-Player Entity ESP (NPCs, Monsters, Anomalies, Shape Shifters, Imposters, Murderers, Sheriffs)
    local activeEntities = {}
    if anyRoleCatOn or State.espNpcsMonsters then
        for _, ent in ipairs(Runtime.cachedEntities) do
            if ent.model and ent.model.Parent and ent.part and ent.part.Parent and roleWanted[ent.role] then
                activeEntities[ent.model] = ent
                local obj = Runtime.espEntityObjects[ent.model]
                if not obj then
                    local skel = {}
                    for _ = 1, #R15_BONES do
                        table.insert(skel, make("Frame", {
                            BackgroundColor3 = ent.color,
                            BorderSizePixel = 0,
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Visible = false,
                            ZIndex = 2,
                        }, UI.espOverlay))
                    end
                    obj = {
                        highlight = makeEspHighlight(ent.color),
                        label = makeEspLabel(ent.color, 12),
                        skeleton = skel,
                    }
                    Runtime.espEntityObjects[ent.model] = obj
                end
                if State.espHighlight then
                    if obj.highlight.Adornee ~= ent.model then obj.highlight.Adornee = ent.model end
                    obj.highlight.FillColor = ent.color
                    obj.highlight.Enabled = true
                else
                    obj.highlight.Enabled = false
                end
                local sp = cam:WorldToViewportPoint(ent.part.Position + Vector3.new(0, 2.2, 0))
                if State.espNameDist and sp.Z > 0 then
                    local dist = math.floor((ent.part.Position - myPos).Magnitude + 0.5)
                    obj.label.Visible = true
                    obj.label.Text = "[" .. ent.role:upper() .. "] " .. ent.model.Name .. " [" .. tostring(dist) .. "m]"
                    obj.label.TextColor3 = ent.color
                    obj.label.Position = UDim2.fromOffset(sp.X, sp.Y)
                else
                    obj.label.Visible = false
                end
                -- Skeleton if entity has Humanoid
                if State.espSkeleton and sp.Z > 0 and ent.model:FindFirstChildOfClass("Humanoid") then
                    local isR15 = ent.model:FindFirstChild("UpperTorso") ~= nil
                    for i, pair in ipairs(isR15 and R15_BONES or {}) do
                        local seg = obj.skeleton[i]
                        local a, b = ent.model:FindFirstChild(pair[1]), ent.model:FindFirstChild(pair[2])
                        if seg and a and b then
                            seg.BackgroundColor3 = ent.color
                            local spA, spB = cam:WorldToViewportPoint(a.Position), cam:WorldToViewportPoint(b.Position)
                            if spA.Z > 0 and spB.Z > 0 then
                                drawLine2D(seg, Vector2.new(spA.X, spA.Y), Vector2.new(spB.X, spB.Y), 2)
                            else
                                seg.Visible = false
                            end
                        elseif seg then
                            seg.Visible = false
                        end
                    end
                    if not isR15 then
                        for _, seg in ipairs(obj.skeleton) do seg.Visible = false end
                    end
                else
                    for _, seg in ipairs(obj.skeleton) do seg.Visible = false end
                end
            end
        end
    end
    for model, obj in pairs(Runtime.espEntityObjects) do
        if not activeEntities[model] or not model.Parent then
            if obj.highlight then obj.highlight:Destroy() end
            if obj.label then obj.label:Destroy() end
            for _, seg in ipairs(obj.skeleton) do seg:Destroy() end
            Runtime.espEntityObjects[model] = nil
        end
    end

    -- 3. Item / Loot ESP
    local activeItems = {}
    if State.espItems then
        for _, item in ipairs(Runtime.cachedItems) do
            if item.part and item.part.Parent then
                activeItems[item.part] = item
                local obj = Runtime.espItemObjects[item.part]
                if not obj then
                    obj = {
                        highlight = makeEspHighlight(Col.ROLES.Item),
                        label = makeEspLabel(Col.ROLES.Item, 12),
                    }
                    Runtime.espItemObjects[item.part] = obj
                end
                if State.espHighlight then
                    local adornee = (item.part.Parent and item.part.Parent:IsA("Model") and item.part.Parent ~= workspace) and item.part.Parent or item.part
                    if obj.highlight.Adornee ~= adornee then obj.highlight.Adornee = adornee end
                    obj.highlight.Enabled = true
                else
                    obj.highlight.Enabled = false
                end
                local sp = cam:WorldToViewportPoint(item.part.Position + Vector3.new(0, 1.5, 0))
                if State.espNameDist and sp.Z > 0 then
                    local dist = math.floor((item.part.Position - myPos).Magnitude + 0.5)
                    obj.label.Visible = true
                    obj.label.Text = item.label .. " [" .. tostring(dist) .. "m]"
                    obj.label.Position = UDim2.fromOffset(sp.X, sp.Y)
                else
                    obj.label.Visible = false
                end
            end
        end
    end
    for part, obj in pairs(Runtime.espItemObjects) do
        if not activeItems[part] or not part.Parent then
            if obj.highlight then obj.highlight:Destroy() end
            if obj.label then obj.label:Destroy() end
            Runtime.espItemObjects[part] = nil
        end
    end

    -- 4. Fruits ESP (STRICTLY Name and Distance Only — NO Highlight!)
    local activeFruits = {}
    if State.espFruits then
        for _, fruit in ipairs(Runtime.cachedFruits) do
            if fruit and fruit.Parent then
                local anchor = fruit:IsA("BasePart") and fruit or (fruit:FindFirstChild("Handle") or fruit:FindFirstChildWhichIsA("BasePart"))
                if anchor then
                    activeFruits[fruit] = true
                    local obj = Runtime.espFruitObjects[fruit]
                    if not obj then
                        obj = { label = makeEspLabel(Col.ROLES.Fruit, 13) }
                        Runtime.espFruitObjects[fruit] = obj
                    end
                    local sp = cam:WorldToViewportPoint(anchor.Position + Vector3.new(0, 1.8, 0))
                    if sp.Z > 0 then
                        local dist = math.floor((anchor.Position - myPos).Magnitude + 0.5)
                        obj.label.Visible = true
                        obj.label.Text = "[FRUIT] " .. fruit.Name .. " [" .. tostring(dist) .. "m]"
                        obj.label.Position = UDim2.fromOffset(sp.X, sp.Y)
                    else
                        obj.label.Visible = false
                    end
                end
            end
        end
    end
    for fruit, obj in pairs(Runtime.espFruitObjects) do
        if not activeFruits[fruit] or not fruit.Parent then
            if obj.label then obj.label:Destroy() end
            Runtime.espFruitObjects[fruit] = nil
        end
    end
end))

-- ============================================================================
-- TAP-ONLY SMART SCANNER
-- Rules:
--   Regular Player -> "Player: <Name>"
--   Monster -> "Monster: <Name>"
--   Imposter / Sheriff / Murderer / Shape Shifter / Anomaly -> "<Role>: <Name>"
--   Regular NPC -> "NPC: <Name>"
--   Item -> "<Name>" (name only)
-- ============================================================================
local function classifyTapTarget(hitPart)
    if not hitPart or hitPart:IsA("Terrain") then return nil, nil end

    local model = hitPart:FindFirstAncestorOfClass("Model")
    local plr = model and Svc.Players:GetPlayerFromCharacter(model)

    -- 1. Player Character
    if plr then
        local role = detectPlayerRole(plr)
        if role then
            return role .. ": " .. plr.DisplayName, Col.ROLES[role] or Col.WHITE
        end
        return "Player: " .. plr.DisplayName, Col.WHITE
    end

    -- 2. NPC / Monster / Anomaly / Shape Shifter / Imposter / Murderer / Sheriff
    if model and model ~= workspace then
        local role, color = classifyNonPlayerModel(model)
        if role then
            return role .. ": " .. model.Name, color
        end
    end

    -- 3. Item (shows ONLY the item name)
    local container = (model and model ~= workspace) and model or hitPart
    return container.Name, Col.GOLD
end

local function flashScannerBox(targetInst)
    if Runtime.scannerFlashBox and Runtime.scannerFlashBox.Parent then
        Runtime.scannerFlashBox:Destroy()
    end
    local adornee = targetInst:IsA("Model") and targetInst or targetInst
    Runtime.scannerFlashBox = make("SelectionBox", {
        Adornee = adornee,
        Color3 = Col.CYAN,
        LineThickness = 0.08,
    }, highlightFolder)
    task.delay(0.85, function()
        if Runtime.scannerFlashBox and Runtime.scannerFlashBox.Parent then
            Runtime.scannerFlashBox:Destroy()
        end
        Runtime.scannerFlashBox = nil
    end)
end

track(Svc.UserInputService.InputBegan:Connect(function(input, gp)
    if gp or not State.tapScanner or os.clock() < Runtime.uiClickBlockUntil then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end
    local cam = getCamera()
    if not cam then return end
    local rx, ry
    if input.UserInputType == Enum.UserInputType.Touch then
        rx, ry = input.Position.X, input.Position.Y
    else
        local mp = Svc.UserInputService:GetMouseLocation()
        rx, ry = mp.X, mp.Y
    end
    local ray = cam:ViewportPointToRay(rx, ry)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ig = { Runtime.walkPads.Water, Runtime.walkPads.Lava, Runtime.walkPads.Fire, Runtime.walkPads.Void }
    if getCharacter() then table.insert(ig, getCharacter()) end
    params.FilterDescendantsInstances = ig

    local res = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
    if res and res.Instance and not isHelperInstance(res.Instance) then
        local displayText, col = classifyTapTarget(res.Instance)
        if displayText then
            flashScannerBox(res.Instance)
            table.insert(Runtime.scannerHistory, 1, displayText)
            if #Runtime.scannerHistory > 6 then table.remove(Runtime.scannerHistory) end
            if UI.scannerResultLabel then
                UI.scannerResultLabel.Text = displayText
                UI.scannerResultLabel.TextColor3 = col or Col.WHITE
            end
            if UI.scannerHistoryLabel then
                UI.scannerHistoryLabel.Text = "Recent Taps:\n• " .. table.concat(Runtime.scannerHistory, "\n• ")
            end
        end
    end
end))

-- ============================================================================
-- CAMERA PERSPECTIVE OVERRIDE & FOV CIRCLE CAMERA LOCK
-- ============================================================================
local origCameraPerspective = nil
local function applyCameraPerspective(mode, thirdCtrl, firstCtrl)
    if not origCameraPerspective then
        origCameraPerspective = {
            mode = LocalPlayer.CameraMode,
            minZoom = LocalPlayer.CameraMinZoomDistance,
            maxZoom = LocalPlayer.CameraMaxZoomDistance,
        }
    end
    State.forceThirdPerson = (mode == "Third")
    State.forceFirstPerson = (mode == "First")
    if mode == "Third" then
        LocalPlayer.CameraMode = Enum.CameraMode.Classic
        LocalPlayer.CameraMinZoomDistance = 10
        LocalPlayer.CameraMaxZoomDistance = math.max(24, origCameraPerspective.maxZoom)
        if firstCtrl then firstCtrl.set(false, true) end
    elseif mode == "First" then
        LocalPlayer.CameraMinZoomDistance = 0.5
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
        if thirdCtrl then thirdCtrl.set(false, true) end
    else
        LocalPlayer.CameraMode = origCameraPerspective.mode
        LocalPlayer.CameraMinZoomDistance = origCameraPerspective.minZoom
        LocalPlayer.CameraMaxZoomDistance = origCameraPerspective.maxZoom
    end
end

local function restoreCameraPerspective()
    if origCameraPerspective then
        pcall(function()
            LocalPlayer.CameraMode = origCameraPerspective.mode
            LocalPlayer.CameraMinZoomDistance = origCameraPerspective.minZoom
            LocalPlayer.CameraMaxZoomDistance = origCameraPerspective.maxZoom
        end)
        origCameraPerspective = nil
    end
end

-- Camera Lock RenderStepped
track(Svc.RunService.RenderStepped:Connect(function(dt)
    if not State.camLock then return end
    local cam = getCamera()
    if not cam then return end
    local vp = cam.ViewportSize
    local centerPt = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or cam.CFrame.Position

    local bestPos, bestDistPx = nil, math.huge
    for _, p in ipairs(Svc.Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local skip = State.camClosestEnemiesOnly and getTeamRelation(p) == "Teammate"
            if not skip then
                local part = p.Character:FindFirstChild("Head")
                    or p.Character:FindFirstChild("UpperTorso")
                    or p.Character:FindFirstChild("Torso")
                    or p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if part and hum and hum.Health > 0 then
                    local studs = (part.Position - myPos).Magnitude
                    if State.camDistance == 0 or studs <= State.camDistance then
                        local sp = cam:WorldToViewportPoint(part.Position)
                        if sp.Z > 0 then
                            local screenDist = (Vector2.new(sp.X, sp.Y) - centerPt).Magnitude
                            if screenDist <= State.camFovRadius and screenDist < bestDistPx then
                                bestDistPx = screenDist
                                bestPos = part.Position
                            end
                        end
                    end
                end
            end
        end
    end

    if bestPos and (bestPos - cam.CFrame.Position).Magnitude > 0.01 then
        local desiredCF = CFrame.lookAt(cam.CFrame.Position, bestPos)
        local alpha = State.camSmoothness
        if alpha > 1 then alpha = 1 / alpha end
        alpha = math.clamp(alpha * (dt * 60), 0.05, 1)
        cam.CFrame = cam.CFrame:Lerp(desiredCF, alpha)
    end
end))

-- ============================================================================
-- SAFE CHAT (Avoids Hashtags / Anti-Kick) & GRAB PREMIUM TOOLS (Menu Chatbox)
-- ============================================================================
local SAFE_REPLACEMENTS = {
    { "%f[%a]kill%f[%A]", "defeat" },
    { "%f[%a]killing%f[%A]", "defeating" },
    { "%f[%a]murder%f[%A]", "tag" },
    { "%f[%a]hack%f[%A]", "trick" },
    { "%f[%a]hacker%f[%A]", "pro" },
    { "%f[%a]exploit%f[%A]", "tech" },
    { "%f[%a]cheat%f[%A]", "shortcut" },
    { "%f[%a]scam%f[%A]", "trade" },
    { "%f[%a]free robux%f[%A]", "rewards" },
    { "%f[%a]discord%f[%A]", "group" },
    { "%f[%a]whatsapp%f[%A]", "chat" },
    { "%f[%a]password%f[%A]", "code" },
    { "%f[%a]robux%f[%A]", "coins" },
    { "%f[%a]stupid%f[%A]", "silly" },
    { "%f[%a]idiot%f[%A]", "silly" },
    { "%f[%a]shut up%f[%A]", "hold on" },
    { "%f[%a]trash%f[%A]", "weak" },
    { "%f[%a]noob%f[%A]", "new player" },
    { "%f[%a]die%f[%A]", "reset" },
    { "%f[%a]shoot%f[%A]", "tag" },
    { "%f[%a]attack%f[%A]", "challenge" },
}

local function sanitizeSafeChat(rawText)
    local text = tostring(rawText or ""):match("^%s*(.-)%s*$") or ""
    if text == "" then return "", false end
    local modified = false

    -- 1. Remove URLs, domains, emails, @handles, and long phone/ID digit sequences
    local cleaned = text
    local stripped
    cleaned, stripped = cleaned:gsub("https?://%S+", "")
    if stripped > 0 then modified = true end
    cleaned, stripped = cleaned:gsub("[%w%._%-]+@[%w%._%-]+%.[%a]+", "")
    if stripped > 0 then modified = true end
    cleaned, stripped = cleaned:gsub("[%w%-]+%.(com|gg|net|org|io|xyz|tv|me)%f[%A]", "")
    if stripped > 0 then modified = true end
    cleaned, stripped = cleaned:gsub("@[%w_]+", "")
    if stripped > 0 then modified = true end
    cleaned, stripped = cleaned:gsub("%d%d%d%d+", "num")
    if stripped > 0 then modified = true end

    -- 2. Collapse spammy repeated characters (e.g. heyyyoooo -> heyyoo) & strip weird symbols
    cleaned, stripped = cleaned:gsub("(.)%1%1+", "%1%1")
    if stripped > 0 then modified = true end
    cleaned, stripped = cleaned:gsub("[^%w%s%p]", "")
    if stripped > 0 then modified = true end

    -- 3. Replace risky words that commonly trigger hashtags or anti-chat kicks
    local low = cleaned:lower()
    for _, pair in ipairs(SAFE_REPLACEMENTS) do
        local newLow, count = low:gsub(pair[1], pair[2])
        if count > 0 then
            low = newLow
            modified = true
        end
    end
    cleaned = low:gsub("%s+", " "):match("^%s*(.-)%s*$") or ""
    if #cleaned > 180 then
        cleaned = cleaned:sub(1, 180)
        modified = true
    end
    return cleaned, modified
end

local function setSafeChatHook(on)
    State.safeChat = (on == true)
    for _, c in ipairs(Runtime.safeChatConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Runtime.safeChatConns)
    if State.safeChat then
        local okTcs, tcs = pcall(function() return game:GetService("TextChatService") end)
        if okTcs and tcs then
            local channels = tcs:FindFirstChild("TextChannels")
            if channels then
                for _, ch in ipairs(channels:GetChildren()) do
                    if ch:IsA("TextChannel") then
                        pcall(function()
                            local conn = ch.SendingMessage:Connect(function(msg)
                                if not State.safeChat or not msg then return end
                                local orig = msg.Text or ""
                                local safe, changed = sanitizeSafeChat(orig)
                                if safe == "" then
                                    msg.Text = "Hello!"
                                    if UI.safeChatStatusLabel then
                                        UI.safeChatStatusLabel.Text = "Safe Chat blocked empty/risky text -> sent safe fallback."
                                    end
                                elseif changed then
                                    msg.Text = safe
                                    if UI.safeChatStatusLabel then
                                        UI.safeChatStatusLabel.Text = "Safe Chat cleaned outgoing message to avoid hashtags."
                                    end
                                end
                            end)
                            table.insert(Runtime.safeChatConns, conn)
                        end)
                    end
                end
            end
        end
    end
end

local function appendSafeChatLog(kind, text)
    table.insert(UI.safeChatHistory, { kind = kind, text = text })
    if #UI.safeChatHistory > 25 then table.remove(UI.safeChatHistory, 1) end
    if not UI.safeChatLogScroll or not UI.safeChatLogScroll.Parent then return end
    for _, c in ipairs(UI.safeChatLogScroll:GetChildren()) do
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
    end
    for i, entry in ipairs(UI.safeChatHistory) do
        local col = entry.kind == "sent" and Runtime.accent or (entry.kind == "sys" and Col.CYAN or Col.GREEN)
        local lbl = label(UI.safeChatLogScroll, entry.text, UDim2.new(1, 0, 0, 0), UDim2.new(), 11, col, entry.kind ~= "sys")
        lbl.AutomaticSize = Enum.AutomaticSize.Y
        lbl.TextWrapped = true
        lbl.LayoutOrder = i
    end
    task.defer(function()
        if UI.safeChatLogScroll and UI.safeChatLogScroll.Parent then
            UI.safeChatLogScroll.CanvasPosition = Vector2.new(0, math.max(0, UI.safeChatLogScroll.AbsoluteCanvasSize.Y))
        end
    end)
end

-- Listen for incoming chat messages so Safe Chat displays live conversation cleanly
do
    local okTcs, tcs = pcall(function() return game:GetService("TextChatService") end)
    if okTcs and tcs then
        track(tcs.MessageReceived:Connect(function(incoming)
            local src = incoming.TextSource
            if not src or src.UserId == LocalPlayer.UserId then return end
            local senderPlr = Svc.Players:GetPlayerByUserId(src.UserId)
            if not senderPlr then return end
            appendSafeChatLog("recv", "[" .. senderPlr.DisplayName .. "]: " .. tostring(incoming.Text))
        end))
    end
end

local function sendSafeChatMessage(rawText)
    local safeText, changed = sanitizeSafeChat(rawText)
    if safeText == "" then
        appendSafeChatLog("sys", "Enter a clean message to send.")
        return
    end
    local sent = false
    local okTcs, tcs = pcall(function() return game:GetService("TextChatService") end)
    if okTcs and tcs then
        local channels = tcs:FindFirstChild("TextChannels")
        local gen = channels and channels:FindFirstChild("RBXGeneral")
        if gen then
            local ok = pcall(function() gen:SendAsync(safeText) end)
            if ok then sent = true end
        end
    end
    if not sent then
        pcall(function()
            local ev = Svc.ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
            local say = ev and ev:FindFirstChild("SayMessageRequest")
            if say then
                say:FireServer(safeText, "All")
                sent = true
            end
        end)
    end
    if sent then
        appendSafeChatLog("sent", (State.safeChat and changed and "[Sanitized] " or "[Sent] ") .. safeText)
    else
        appendSafeChatLog("sys", "Roblox TextChatService unavailable in this game.")
    end
end

-- Grab Premium Tools (Fake but Usable, Menu Chatbox Driven after Deep Game Detection)
local function clearFakePremiumTools()
    for _, c in ipairs(Runtime.fakeToolConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Runtime.fakeToolConns)
    for _, t in ipairs(Runtime.fakeTools) do
        if t and t.Parent then t:Destroy() end
    end
    table.clear(Runtime.fakeTools)
    for _, container in ipairs({ getBackpack(), getCharacter() }) do
        if container then
            for _, d in ipairs(container:GetChildren()) do
                if d:IsA("Tool") and d:GetAttribute("__QuiFakePremium") then
                    d:Destroy()
                end
            end
        end
    end
end

local function appendPremiumLog(msg)
    table.insert(UI.premiumLogLines, msg)
    if #UI.premiumLogLines > 14 then table.remove(UI.premiumLogLines, 1) end
    if not UI.premiumLogScroll or not UI.premiumLogScroll.Parent then return end
    for _, c in ipairs(UI.premiumLogScroll:GetChildren()) do
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
    end
    for i, line in ipairs(UI.premiumLogLines) do
        local lbl = label(UI.premiumLogScroll, line, UDim2.new(1, 0, 0, 0), UDim2.new(), 11, Col.WHITE, false)
        lbl.AutomaticSize = Enum.AutomaticSize.Y
        lbl.TextWrapped = true
        lbl.LayoutOrder = i
    end
    task.defer(function()
        if UI.premiumLogScroll and UI.premiumLogScroll.Parent then
            UI.premiumLogScroll.CanvasPosition = Vector2.new(0, math.max(0, UI.premiumLogScroll.AbsoluteCanvasSize.Y))
        end
    end)
end

local function buildUsableFakeTool(entry)
    local bp = getBackpack()
    local hum = getHumanoid()
    if not bp or not entry or not entry.inst then return nil end
    local ok, clone = pcall(function() return entry.inst:Clone() end)
    if not ok or not clone then return nil end

    if not clone:IsA("Tool") then
        local wrapper = make("Tool", {
            Name = entry.name,
            RequiresHandle = false,
            ToolTip = "QuiScript Fake Usable Tool (" .. entry.source .. ")",
        })
        clone.Parent = wrapper
        if not wrapper:FindFirstChild("Handle") and clone:IsA("BasePart") then
            clone.Name = "Handle"
        end
        clone = wrapper
    end

    clone:SetAttribute("__QuiFakePremium", true)
    -- Strip unsafe scripts while preserving visual meshes, handle, animations & sounds
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("Script") or d:IsA("LocalScript") then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.Massless = true
            d.CanCollide = false
        end
    end
    if not clone:FindFirstChild("Handle") then
        make("Part", {
            Name = "Handle",
            Size = Vector3.new(0.4, 1.4, 0.4),
            Material = Enum.Material.Neon,
            Color = Col.GOLD,
            CanCollide = false,
            Massless = true,
        }, clone)
    end

    clone.Name = "[Fake] " .. entry.name
    clone.Parent = bp
    table.insert(Runtime.fakeTools, clone)

    -- Make it usable: activating plays animations & triggers detected game tool/ability remotes
    table.insert(Runtime.fakeToolConns, clone.Activated:Connect(function()
        for _, rem in ipairs(Runtime.detectedRemotes.equipTool) do
            if rem and rem.Parent then
                safeFireRemote(rem, entry.name, clone)
            end
        end
    end))

    if hum then
        pcall(function() hum:EquipTool(clone) end)
    end
    return clone
end

local function handlePremiumToolChatboxCommand(rawCmd)
    local cmd = tostring(rawCmd or ""):match("^%s*(.-)%s*$") or ""
    if cmd == "" then return end
    local low = cmd:lower()

    if low == "clear" or low == "drop" or low == "remove" then
        clearFakePremiumTools()
        appendPremiumLog("[System] Cleared all fake premium tools.")
        return
    end
    if low == "scan" or low == "rescan" or low == "list" then
        local list = scanGameToolsDeep()
        if UI.refreshPremiumDetected then UI.refreshPremiumDetected() end
        appendPremiumLog("[Deep Scan] Found " .. tostring(#list) .. " tool(s) in " .. GameProfile.name .. ".")
        if low == "list" and #list > 0 then
            local shown = {}
            for i = 1, math.min(#list, 15) do
                table.insert(shown, list[i].name .. " (" .. list[i].source .. ")")
            end
            appendPremiumLog("Tools: " .. table.concat(shown, " | "))
        end
        return
    end

    -- Strip optional "grab " / "get " / "equip " / "use " prefix
    local query = low:gsub("^grab%s+", ""):gsub("^get%s+", ""):gsub("^equip%s+", ""):gsub("^use%s+", ""):match("^%s*(.-)%s*$")
    if query == "" then query = "premium" end

    State.fakePremiumTools = true
    local tools = scanGameToolsDeep()
    if UI.refreshPremiumDetected then UI.refreshPremiumDetected() end

    local matches = {}
    for _, entry in ipairs(tools) do
        local nmLow = entry.name:lower()
        local srcLow = entry.source:lower()
        local isPremiumTagged = nmLow:find("vip") or nmLow:find("premium") or nmLow:find("pass") or nmLow:find("gamepass") or nmLow:find("perm")
        if query == "all" then
            table.insert(matches, entry)
        elseif query == "premium" or query == "vip" then
            if isPremiumTagged or srcLow:find("equipped") or srcLow:find("backpack") then
                table.insert(matches, entry)
            end
        elseif nmLow:find(query, 1, true) then
            table.insert(matches, entry)
        end
    end

    if #matches == 0 then
        appendPremiumLog("[No Match] No detected tool matched '" .. cmd .. "'. Type 'scan' or 'all' to see available tools.")
        return
    end

    local cap = math.min(#matches, query == "all" and 5 or 3)
    local grabbedNames = {}
    for i = 1, cap do
        local entry = matches[i]
        local fake = buildUsableFakeTool(entry)
        if fake then
            table.insert(grabbedNames, entry.name)
            -- Attempt player-visible server equip/trial request if game exposes a safe remote
            local serverAttempted = false
            for _, rem in ipairs(Runtime.detectedRemotes.equipTool) do
                if safeFireRemote(rem, entry.name) then
                    serverAttempted = true
                    break
                end
            end
            local visNote = serverAttempted and " (server remote pinged)" or " (local usable copy; server-owned pass tools stay client-only unless server grants)"
            appendPremiumLog("[Grabbed] " .. entry.name .. " [" .. entry.source .. "]" .. visNote)
        end
    end

    if #grabbedNames > 0 then
        showToast("Fake Premium Tool Ready", "Equipped: " .. table.concat(grabbedNames, ", "), 3)
    end
end

-- ============================================================================
-- BUILD UI TABS (ONLY THE REQUESTED FUNCTIONS — ALL TOGGLES OFF BY DEFAULT)
-- ============================================================================

-- 1. PLAYER TAB (Speed, Jump, Infinite Jump, Noclip, Fly, Slow Fall, Free Cam, Auto Fast Click, Walk on Water/Lava/Fire/Void, Ride on Block)
do
    local moveBody = section(UI.pages.Player, "Movement & Flight", "Speed, Jump, Infinite Jump, Noclip, Fly, Slow Fall, Free Cam, and Auto Fast Click.")

    toggleRow(moveBody, "Speed", function(on)
        State.speedOn = on
        if on then enforceMovementStats() end
        local hum = getHumanoid()
        if not on and hum then hum.WalkSpeed = Runtime.origWalkSpeed or 16 end
    end)
    inputRow(moveBody, "Speed Value (16–300)", tostring(State.speed), function(txt, box)
        local n = tonumber(txt)
        State.speed = n and math.clamp(n, 16, 300) or 60
        box.Text = tostring(State.speed)
        if State.speedOn then enforceMovementStats() end
    end)

    toggleRow(moveBody, "Jump", function(on)
        State.jumpOn = on
        if on then enforceMovementStats() end
        local hum = getHumanoid()
        if not on and hum then hum.JumpPower = Runtime.origJumpPower or 50 end
    end)
    inputRow(moveBody, "Jump Power (20–300)", tostring(State.jump), function(txt, box)
        local n = tonumber(txt)
        State.jump = n and math.clamp(n, 20, 300) or 60
        box.Text = tostring(State.jump)
        if State.jumpOn then enforceMovementStats() end
    end)

    toggleRow(moveBody, "Infinite Jump", function(on)
        State.infiniteJump = on
    end)

    toggleRow(moveBody, "Noclip", function(on)
        State.noclip = on
        if not on then restoreNoclip() end
    end)

    toggleRow(moveBody, "Fly (PC & Mobile)", function(on)
        State.fly = on
        if not on then stopFly() end
    end)
    inputRow(moveBody, "Fly Speed (10–300)", tostring(State.flySpeed), function(txt, box)
        local n = tonumber(txt)
        State.flySpeed = n and math.clamp(n, 10, 300) or 60
        box.Text = tostring(State.flySpeed)
    end)

    toggleRow(moveBody, "Slow Fall", function(on)
        State.slowFall = on
    end)
    inputRow(moveBody, "Slow Fall Speed (2–40)", tostring(State.slowFallSpeed), function(txt, box)
        local n = tonumber(txt)
        State.slowFallSpeed = n and math.clamp(n, 2, 40) or 10
        box.Text = tostring(State.slowFallSpeed)
    end)

    toggleRow(moveBody, "Free Cam", function(on)
        if on then
            startFreeCam()
            showToast("Free Cam ON", "WASD / Thumbstick + Space/Shift. Right-click or touch drag to look.", 3.5)
        else
            stopFreeCam()
        end
    end)
    inputRow(moveBody, "Free Cam Speed (10–200)", tostring(State.freeCamSpeed), function(txt, box)
        local n = tonumber(txt)
        State.freeCamSpeed = n and math.clamp(n, 10, 200) or 60
        box.Text = tostring(State.freeCamSpeed)
    end)

    toggleRow(moveBody, "Auto Fast Click", function(on)
        State.autoFastClick = on
    end)
    inputRow(moveBody, "Click Speed (5–60 CPS)", tostring(State.fastClickCps), function(txt, box)
        local n = tonumber(txt)
        State.fastClickCps = n and math.clamp(n, 5, 60) or 25
        box.Text = tostring(State.fastClickCps)
    end)

    -- Walk on Surfaces
    local surfBody = section(UI.pages.Player, "Walk on Surfaces", "Walk safely over Water, Lava, Fire, and Void / Air.")
    toggleRow(surfBody, "Walk on Water", function(on)
        State.walkOnWater = on
        if not on then hideWalkPad("Water") end
    end)
    toggleRow(surfBody, "Walk on Lava", function(on)
        State.walkOnLava = on
        if not on then hideWalkPad("Lava") end
    end)
    toggleRow(surfBody, "Walk on Fire", function(on)
        State.walkOnFire = on
        if not on then hideWalkPad("Fire") end
    end)
    toggleRow(surfBody, "Walk on Void / Air", function(on)
        State.walkOnVoid = on
        if not on then
            Runtime.voidAirY = nil
            hideWalkPad("Void")
        end
    end)

    -- Ride on Block
    local rideBody = section(UI.pages.Player, "Ride on Block", "Ride any single nearby or tapped block smoothly.")
    UI.rideStatusLabel = label(rideBody, "Ride on Block: Off", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)
    toggleRow(rideBody, "Ride on Block", function(on)
        State.rideOnBlock = on
        if on then
            if not Runtime.rideBlockPart or not Runtime.rideBlockPart.Parent then
                local nearest = findNearestRideBlock()
                if nearest then
                    selectRideBlock(nearest)
                elseif UI.rideStatusLabel then
                    UI.rideStatusLabel.Text = "Active — tap 'Tap to Pick Block' to choose one"
                end
            end
        else
            clearRideBlock()
        end
    end)
    local rideBtns = make("Frame", { Size = UDim2.new(1, 0, 0, 31), BackgroundTransparency = 1 }, rideBody)
    button(rideBtns, "▲ Up", UDim2.new(0.32, -3, 1, 0), UDim2.fromOffset(0, 0), function()
        State.rideBlockHeight = math.min(28, State.rideBlockHeight + 1.5)
        if UI.rideStatusLabel and Runtime.rideBlockPart then
            UI.rideStatusLabel.Text = "Riding: " .. Runtime.rideBlockPart.Name .. " (H: " .. string.format("%.1f", State.rideBlockHeight) .. ")"
        end
    end, false, 11)
    button(rideBtns, "▼ Down", UDim2.new(0.32, -3, 1, 0), UDim2.new(0.32, 2, 0, 0), function()
        State.rideBlockHeight = math.max(2.0, State.rideBlockHeight - 1.5)
        if UI.rideStatusLabel and Runtime.rideBlockPart then
            UI.rideStatusLabel.Text = "Riding: " .. Runtime.rideBlockPart.Name .. " (H: " .. string.format("%.1f", State.rideBlockHeight) .. ")"
        end
    end, false, 11)
    button(rideBtns, "Tap to Pick Block", UDim2.new(0.36, -2, 1, 0), UDim2.new(0.64, 2, 0, 0), function()
        Runtime.rideBlockPickArmed = true
        if UI.rideStatusLabel then UI.rideStatusLabel.Text = "Tap any single block in view..." end
    end, false, 11)
    wideBtn(rideBody, "Release Block", function()
        State.rideOnBlock = false
        clearRideBlock()
    end, false, 30)
end

-- 2. COMBAT TAB (Anti-Fling, Fused Hitbox+Hit Expander, Auto Shoot Murderer/Non-Team, Auto Grab/PickUp/Heal, TP/Fling Player, 5 Specific Trolls)
do
    -- Anti-Fling
    local defBody = section(UI.pages.Combat, "Protection", "Block push, spin fling, and ragdoll knockback.")
    toggleRow(defBody, "Anti-Fling", function(on)
        State.antiFling = on
        if not on then
            restoreAntiFling()
            local hum = getHumanoid()
            if hum then
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                end)
            end
        end
    end)

    -- Hitbox Fused + Hit Expander
    local hbBody = section(UI.pages.Combat, "Hitbox + Hit Expander Fusion", "Works on bullets, fist, knife, swords, sniper, guns & any damage items.")
    toggleRow(hbBody, "Hitbox Expander + Hit Fusion", function(on)
        State.hitboxOn = on
        applyHitboxes()
    end)
    inputRow(hbBody, "Hitbox Size (2–40)", tostring(State.hitboxSize), function(txt, box)
        local n = tonumber(txt)
        State.hitboxSize = n and math.clamp(n, 2, 40) or 10
        box.Text = tostring(State.hitboxSize)
        if State.hitboxOn then applyHitboxes() end
    end)
    toggleRow(hbBody, "Show Visual Hitbox", function(on)
        State.hitboxVisual = on
        if State.hitboxOn then applyHitboxes() end
    end)
    toggleRow(hbBody, "Non-Team / Enemies Only", function(on)
        State.hitboxEnemiesOnly = on
        if State.hitboxOn then applyHitboxes() end
    end)
    toggleRow(hbBody, "Selected Player Only", function(on)
        State.hitboxSelectedOnly = on
        if State.hitboxOn then applyHitboxes() end
    end)

    -- Auto Shoot, Auto Grab, Auto Pick Up, Auto Heal
    local autoBody = section(UI.pages.Combat, "Auto Shoot & Auto Player Actions", "Auto-shoot Murderer/non-team enemies + auto grab, pick up & heal if supported by game.")
    UI.autoCombatStatusLabel = label(autoBody, "Auto Combat/Player Actions: Off", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    toggleRow(autoBody, "Auto Shoot Murderer", function(on)
        State.autoShootMurderer = on
    end)
    toggleRow(autoBody, "Auto Shoot Non-Team (Detected)", function(on)
        State.autoShootNonTeam = on
    end)
    inputRow(autoBody, "Fire Delay (0.15–2.0s)", tostring(State.autoShootDelay), function(txt, box)
        local n = tonumber(txt)
        State.autoShootDelay = n and math.clamp(n, 0.15, 2.0) or 0.35
        box.Text = string.format("%.2f", State.autoShootDelay)
    end)
    inputRow(autoBody, "Shoot Range (50–600)", tostring(State.autoShootRange), function(txt, box)
        local n = tonumber(txt)
        State.autoShootRange = n and math.clamp(n, 50, 600) or 300
        box.Text = tostring(State.autoShootRange)
    end)
    toggleRow(autoBody, "Auto Grab Player (If Game Has Grab)", function(on)
        State.autoGrabPlayer = on
    end)
    toggleRow(autoBody, "Auto Pick Up Player (If Game Has Pick Up)", function(on)
        State.autoPickupPlayer = on
    end)
    toggleRow(autoBody, "Auto Heal Self (If Game Has Heal)", function(on)
        State.autoHealSelf = on
    end)
    toggleRow(autoBody, "Auto Heal Other Players", function(on)
        State.autoHealOthers = on
    end)
    toggleRow(autoBody, "Auto Heal Teammates Only", function(on)
        State.autoHealTeammatesOnly = on
    end)
    inputRow(autoBody, "Heal Below HP % (10–99)", tostring(State.autoHealThreshold), function(txt, box)
        local n = tonumber(txt)
        State.autoHealThreshold = n and math.clamp(n, 10, 99) or 80
        box.Text = tostring(State.autoHealThreshold)
    end)

    -- Player Selector, TP to Player & Self-Safe Fling Player
    local plrBody = section(UI.pages.Combat, "Target Player: TP & Self-Safe Fling", "Select a player for TP, Self-Safe Fling, or Troll modes.")
    UI.flingStatusLabel = label(plrBody, "Selected player: None", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    local listHolder = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 104),
        BackgroundColor3 = Col.DEEP,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Runtime.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, plrBody)
    corner(listHolder, 8)
    stroke(listHolder, Col.BORDER, 1.1, 0.15)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, listHolder)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, listHolder)
    table.insert(UI.playerListFrames, listHolder)

    local btnRow = make("Frame", { Size = UDim2.new(1, 0, 0, 33), BackgroundTransparency = 1 }, plrBody)
    button(btnRow, "TP to Player", UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        local target = State.selectedPlayer
        local myRoot = getRoot()
        local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if target and myRoot and tRoot then
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3)
            if UI.flingStatusLabel then UI.flingStatusLabel.Text = "Teleported to " .. target.DisplayName end
            if UI.tpStatusLabel then UI.tpStatusLabel.Text = "Teleported to " .. target.DisplayName end
        else
            if UI.flingStatusLabel then UI.flingStatusLabel.Text = "Select an alive player first" end
        end
    end, false, 12)
    button(btnRow, "Fling Player (Self-Safe)", UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function()
        flingSelectedPlayer(State.selectedPlayer)
    end, false, 12)

    -- 5 Requested Troll Modes
    local trollBody = section(UI.pages.Combat, "Player Troll / Follow Modes", "Sit on head, follow on side, sit on back, lay on feet, and Lower-Feet Fly-With + Jump Freeze.")
    UI.trollStatusLabel = label(trollBody, "Troll mode: Off", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    local TROLL_DEFS = {
        { "Sit on Head", "trollSitHead" },
        { "Follow on Side", "trollFollowSide" },
        { "Sit on Back", "trollSitBack" },
        { "Lay on Feet", "trollLayFeet" },
        { "Stick Lower Feet (Fly-With + Jump Freeze)", "trollFeetFlyJump" },
    }

    local function disableOtherTrolls(exceptKey)
        for _, td in ipairs(TROLL_DEFS) do
            if td[2] ~= exceptKey then
                State[td[2]] = false
                if UI.trollControls[td[2]] then
                    UI.trollControls[td[2]].set(false, true)
                end
            end
        end
        if not exceptKey then
            Runtime.feetFrozenPos = nil
            Runtime.feetTargetLastPos = nil
            Runtime.feetTargetWasAir = false
            local hum = getHumanoid()
            local root = getRoot()
            if hum then
                hum.Sit = false
                hum.PlatformStand = false
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                end)
            end
            if root then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
            if UI.trollStatusLabel then UI.trollStatusLabel.Text = "Troll mode: Off" end
        end
    end

    for _, td in ipairs(TROLL_DEFS) do
        local stKey, labelTxt = td[2], td[1]
        UI.trollControls[stKey] = toggleRow(trollBody, labelTxt, function(on)
            if not on then
                State[stKey] = false
                disableOtherTrolls(nil)
                return
            end
            local target = State.selectedPlayer
            local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            if not target or not tRoot then
                State[stKey] = false
                UI.trollControls[stKey].set(false, true)
                if UI.trollStatusLabel then UI.trollStatusLabel.Text = "Select an alive player first" end
                return
            end
            disableOtherTrolls(stKey)
            if State.fly then stopFly() end
            State[stKey] = true
            Runtime.feetFrozenPos = nil
            Runtime.feetTargetLastPos = tRoot.Position
            Runtime.feetTargetWasAir = false
            if UI.trollStatusLabel then UI.trollStatusLabel.Text = "Active: " .. labelTxt .. " -> " .. target.DisplayName end
        end)
    end

    toggleRow(trollBody, "Enable Jump Sync Option (for Lower Feet)", function(on)
        State.trollJumpSync = on
    end)
    wideBtn(trollBody, "Stop All Troll Modes", function()
        disableOtherTrolls(nil)
    end, false, 32)
end

-- Player List Refresher (shared between Combat & Teleport tabs)
UI.refreshPlayerLists = function()
    for _, frame in ipairs(UI.playerListFrames) do
        if frame and frame.Parent then
            for _, c in ipairs(frame:GetChildren()) do
                if c:IsA("TextButton") then c:Destroy() end
            end
            UI.playerButtons = {}
            for _, p in ipairs(Svc.Players:GetPlayers()) do
                if p ~= LocalPlayer then
                    local isSel = (State.selectedPlayer == p)
                    local rel = getTeamRelation(p)
                    local role = detectPlayerRole(p)
                    local prefix = role and ("[" .. role:upper() .. "] ") or ((rel == "Teammate") and "[TEAM] " or ((rel == "Enemy" and hasActiveTeams()) and "[ENEMY] " or ""))
                    local btn = button(frame, prefix .. p.DisplayName .. " (@" .. p.Name .. ")", UDim2.new(1, 0, 0, 27), UDim2.new(), function()
                        State.selectedPlayer = p
                        if UI.flingStatusLabel then UI.flingStatusLabel.Text = "Selected: " .. p.DisplayName end
                        if UI.tpStatusLabel then UI.tpStatusLabel.Text = "Selected player: " .. p.DisplayName end
                        for pl, b in pairs(UI.playerButtons) do
                            if pl and pl.Parent then
                                b.BackgroundColor3 = (pl == p) and Runtime.accent or Col.PANEL2
                            end
                        end
                    end, isSel, 11)
                    UI.playerButtons[p] = btn
                end
            end
        end
    end
end
UI.refreshPlayerLists()
track(Svc.Players.PlayerAdded:Connect(function() task.defer(UI.refreshPlayerLists) end))
track(Svc.Players.PlayerRemoving:Connect(function(p)
    if State.selectedPlayer == p then State.selectedPlayer = nil end
    task.defer(UI.refreshPlayerLists)
end))

-- 3. ESP TAB (Highlights, Skeleton, Name & Distance ONLY + Item ESP, Fruits Name & Distance Only, NPCs, Monsters, Anomalies, Murderer, Sheriff, Imposter, Shape Shifter)
do
    local styleBody = section(UI.pages.ESP, "ESP Display Style", "Highlights, Skeleton & Name/Distance only (no Box ESP). All toggles start OFF.")
    UI.espControls.highlight = toggleRow(styleBody, "Highlights", function(on) State.espHighlight = on end)
    UI.espControls.skeleton = toggleRow(styleBody, "Skeleton (R15 & R6)", function(on) State.espSkeleton = on end)
    UI.espControls.nameDist = toggleRow(styleBody, "Name & Distance", function(on) State.espNameDist = on end)

    local catBody = section(UI.pages.ESP, "ESP Target Categories", "Turn on any category below (combine with Highlights / Skeleton / Name & Distance above).")
    UI.espControls.players = toggleRow(catBody, "Players ESP", function(on) State.espPlayers = on end)
    UI.espControls.items = toggleRow(catBody, "Item / Loot ESP", function(on) State.espItems = on end)
    UI.espControls.fruits = toggleRow(catBody, "Fruits ESP (Name & Distance Only)", function(on) State.espFruits = on end)
    UI.espControls.npcs = toggleRow(catBody, "NPC & Monster ESP", function(on) State.espNpcsMonsters = on end)
    UI.espControls.anomalies = toggleRow(catBody, "Anomalies ESP", function(on) State.espAnomalies = on end)
    UI.espControls.murderer = toggleRow(catBody, "Murderer ESP", function(on) State.espMurderer = on end)
    UI.espControls.sheriff = toggleRow(catBody, "Sheriff ESP", function(on) State.espSheriff = on end)
    UI.espControls.imposter = toggleRow(catBody, "Imposter ESP", function(on) State.espImposter = on end)
    UI.espControls.shapeShifter = toggleRow(catBody, "Shape Shifter ESP", function(on) State.espShapeShifter = on end)
    UI.espControls.monster = toggleRow(catBody, "Monster ESP", function(on) State.espMonster = on end)

    wideBtn(catBody, "Turn All ESP Off", function()
        for k, ctrl in pairs(UI.espControls) do
            ctrl.set(false, true)
        end
        State.espHighlight = false
        State.espSkeleton = false
        State.espNameDist = false
        State.espPlayers = false
        State.espItems = false
        State.espFruits = false
        State.espNpcsMonsters = false
        State.espAnomalies = false
        State.espMurderer = false
        State.espSheriff = false
        State.espImposter = false
        State.espShapeShifter = false
        State.espMonster = false
    end, false, 31)
end

-- 4. WORLD TAB (Auto Loot Everything, Auto Farm, Auto Mine w/ Resource Options, Auto Chop Trees)
do
    local lootBody = section(UI.pages.World, "Auto Loot & Auto Farm", "Loot everything that drops & is lootable, plus Auto Farm crops/collectibles.")
    UI.worldStatusLabel = label(lootBody, "World Automation: Off", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    toggleRow(lootBody, "Auto Loot Everything (Drops & Lootables)", function(on) State.autoLootAll = on end)
    inputRow(lootBody, "Auto Loot Range (studs)", tostring(State.autoLootRange), function(txt, box)
        local n = tonumber(txt)
        State.autoLootRange = n and math.clamp(n, 25, 3000) or 500
        box.Text = tostring(State.autoLootRange)
    end)
    toggleRow(lootBody, "Auto Farm (Crops / Collect / Remotes)", function(on) State.autoFarm = on end)
    inputRow(lootBody, "Auto Farm Range (studs)", tostring(State.autoFarmRange), function(txt, box)
        local n = tonumber(txt)
        State.autoFarmRange = n and math.clamp(n, 25, 3000) or 400
        box.Text = tostring(State.autoFarmRange)
    end)

    -- Auto Mine
    local mineBody = section(UI.pages.World, "Auto Mine (Mining Tools & Resource Options)", "Auto-equips pickaxe/drill/mining tool and mines your chosen stones, coal, ores, or crystals.")
    toggleRow(mineBody, "Auto Mine", function(on) State.autoMine = on end)
    toggleRow(mineBody, "Mine All Mineable Nodes (Ignore Filter)", function(on) State.autoMineAll = on end)
    local mineFilterBox = make("TextBox", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Col.DEEP,
        TextColor3 = Col.WHITE,
        Text = State.autoMineFilter,
        PlaceholderText = "Comma-separated: Stone, Coal, Iron, Gold, Diamond",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 12,
    }, mineBody)
    corner(mineFilterBox, 8)
    stroke(mineFilterBox, Col.BORDER, 1.1, 0.1)
    mineFilterBox.FocusLost:Connect(function()
        State.autoMineFilter = mineFilterBox.Text
    end)

    local minePresets = {
        { "All", "" },
        { "Stone", "Stone, Rock, Boulder" },
        { "Coal", "Coal" },
        { "Iron/Gold", "Iron, Gold, Copper" },
        { "Gems/Ore", "Diamond, Crystal, Gem, Ore" },
    }
    local presetRow = make("Frame", { Size = UDim2.new(1, 0, 0, 29), BackgroundTransparency = 1 }, mineBody)
    local w = 1 / #minePresets
    for i, pr in ipairs(minePresets) do
        button(presetRow, pr[1], UDim2.new(w, -3, 1, 0), UDim2.new((i - 1) * w, 1, 0, 0), function()
            if pr[2] == "" then
                State.autoMineAll = true
                mineFilterBox.Text = "All Mineables"
            else
                State.autoMineAll = false
                State.autoMineFilter = pr[2]
                mineFilterBox.Text = pr[2]
            end
        end, false, 10)
    end

    inputRow(mineBody, "Mine Range (studs)", tostring(State.autoMineRange), function(txt, box)
        local n = tonumber(txt)
        State.autoMineRange = n and math.clamp(n, 25, 2500) or 500
        box.Text = tostring(State.autoMineRange)
    end)

    -- Auto Chop Trees
    local chopBody = section(UI.pages.World, "Auto Chop Trees (Axe / Chopping Tools)", "Auto-equips axe/hatchet/chainsaw and chops matching trees & wood.")
    toggleRow(chopBody, "Auto Chop Trees", function(on) State.autoChop = on end)
    local chopFilterBox = make("TextBox", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Col.DEEP,
        TextColor3 = Col.WHITE,
        Text = State.autoChopFilter,
        PlaceholderText = "Comma-separated: Tree, Wood, Log, Oak, Pine",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 12,
    }, chopBody)
    corner(chopFilterBox, 8)
    stroke(chopFilterBox, Col.BORDER, 1.1, 0.1)
    chopFilterBox.FocusLost:Connect(function()
        State.autoChopFilter = chopFilterBox.Text
    end)
    inputRow(chopBody, "Chop Range (studs)", tostring(State.autoChopRange), function(txt, box)
        local n = tonumber(txt)
        State.autoChopRange = n and math.clamp(n, 25, 2500) or 500
        box.Text = tostring(State.autoChopRange)
    end)
end

-- 5. TELEPORT TAB (Set TP & TP, Click TP Tool, TP to Player, Smart Box/Treasure/Item Chat Table Fused with Game Detection ID & Services)
do
    local tpBody = section(UI.pages.Teleport, "Position TP & Tools", "Save & return to positions, Click TP Tool, or TP to a selected player.")
    UI.tpStatusLabel = label(tpBody, "Saved position: Not set", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    local setRow = make("Frame", { Size = UDim2.new(1, 0, 0, 33), BackgroundTransparency = 1 }, tpBody)
    button(setRow, "Set TP", UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        local root = getRoot()
        if root then
            Runtime.savedTP = root.CFrame
            if UI.tpStatusLabel then
                UI.tpStatusLabel.Text = string.format("Saved: (%.0f, %.0f, %.0f)", root.Position.X, root.Position.Y, root.Position.Z)
            end
        else
            if UI.tpStatusLabel then UI.tpStatusLabel.Text = "Character not ready" end
        end
    end, false, 12)
    button(setRow, "TP", UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function()
        local root = getRoot()
        if root and Runtime.savedTP then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = Runtime.savedTP
            if UI.tpStatusLabel then UI.tpStatusLabel.Text = "Teleported to saved position!" end
        else
            if UI.tpStatusLabel then UI.tpStatusLabel.Text = "Click 'Set TP' first" end
        end
    end, false, 12)

    toggleRow(tpBody, "Click TP Tool (Backpack)", function(on)
        State.clickTpTool = on
        if on then
            giveClickTpTool()
            showToast("Click TP Tool Added", "Equip from Backpack and click/tap anywhere to teleport.", 3)
        else
            removeClickTpTool()
        end
    end)

    -- Quick TP to Selected Player right inside Teleport tab
    local quickPlrScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 74),
        BackgroundColor3 = Col.DEEP,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Runtime.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, tpBody)
    corner(quickPlrScroll, 8)
    stroke(quickPlrScroll, Col.BORDER, 1.1, 0.15)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, quickPlrScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, quickPlrScroll)
    table.insert(UI.playerListFrames, quickPlrScroll)

    wideBtn(tpBody, "TP to Selected Player", function()
        local target = State.selectedPlayer
        local myRoot = getRoot()
        local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if target and myRoot and tRoot then
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3)
            if UI.tpStatusLabel then UI.tpStatusLabel.Text = "Teleported to " .. target.DisplayName end
        elseif UI.tpStatusLabel then
            UI.tpStatusLabel.Text = "Select a player in the list above first"
        end
    end, false, 31)

    -- Smart Box / Treasure / Item Chat Table Fused with Game Detection ID & Services
    local boxBody = section(UI.pages.Teleport, "Boxes, Treasures & Items TP + Take Table", "Fused with Game Detection ID & Services. Write the box/treasure/item name below and TP & take it.")
    UI.gameInfoLabel = label(boxBody, "Detecting game ID & services...", UDim2.new(1, 0, 0, 0), UDim2.new(), 11, Col.CYAN, true)
    UI.gameInfoLabel.AutomaticSize = Enum.AutomaticSize.Y
    UI.gameInfoLabel.TextWrapped = true

    UI.boxSearchBox = make("TextBox", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Col.DEEP,
        TextColor3 = Col.WHITE,
        Text = State.boxSearchText,
        PlaceholderText = "Write box, treasure, chest, or item name(s)...",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 12,
    }, boxBody)
    corner(UI.boxSearchBox, 8)
    stroke(UI.boxSearchBox, Runtime.accent, 1.2, 0.2)
    UI.boxSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        State.boxSearchText = UI.boxSearchBox.Text
    end)

    toggleRow(boxBody, "Strict Exact Name Match", function(on) State.boxStrictExact = on end)
    toggleRow(boxBody, "Auto TP & Take Matches", function(on) State.boxAutoTpTake = on end)

    local function tpAndTakeItem(item)
        local myRoot = getRoot()
        if not myRoot or not item or not item.part or not item.part.Parent then
            if UI.boxStatusLabel then UI.boxStatusLabel.Text = "Item no longer exists — rescanning..." end
            return
        end
        local prevCF = myRoot.CFrame
        myRoot.AssemblyLinearVelocity = Vector3.zero
        myRoot.CFrame = item.part.CFrame + Vector3.new(0, 2.2, 0)
        task.wait(0.08)
        local took = triggerPromptsOn(item.part)
        if item.part.Parent and item.part.Parent:IsA("Model") then
            took = triggerPromptsOn(item.part.Parent) or took
        end
        if type(firetouchinterest) == "function" then
            pcall(firetouchinterest, myRoot, item.part, 0)
            pcall(firetouchinterest, myRoot, item.part, 1)
            took = true
        end
        for _, rem in ipairs(Runtime.detectedRemotes.loot) do
            if safeFireRemote(rem, item.part) then took = true end
        end
        if not State.boxAutoTpTake then
            task.wait(0.06)
            myRoot.CFrame = prevCF
        end
        if UI.boxStatusLabel then
            UI.boxStatusLabel.Text = (took and "TP & Took: " or "Teleported to: ") .. item.label
        end
    end

    local boxBtnRow = make("Frame", { Size = UDim2.new(1, 0, 0, 31), BackgroundTransparency = 1 }, boxBody)
    button(boxBtnRow, "TP & Take Nearest", UDim2.new(0.55, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        refreshWorldCache()
        local myRoot = getRoot()
        if not myRoot then return end
        local nearest, bestD = nil, math.huge
        for _, item in ipairs(Runtime.cachedItems) do
            if item.part and item.part.Parent then
                local d = (item.part.Position - myRoot.Position).Magnitude
                if d < bestD then bestD = d; nearest = item end
            end
        end
        if nearest then
            task.spawn(tpAndTakeItem, nearest)
        elseif UI.boxStatusLabel then
            UI.boxStatusLabel.Text = "No matching box/treasure/item found in workspace"
        end
    end, false, 11)
    button(boxBtnRow, "Refresh Game & Table", UDim2.new(0.45, -4, 1, 0), UDim2.new(0.55, 4, 0, 0), function()
        State.boxSearchText = UI.boxSearchBox.Text
        detectGameAndServices()
        refreshWorldCache()
        if UI.refreshBoxTable then UI.refreshBoxTable() end
    end, false, 11)

    UI.boxStatusLabel = label(boxBody, "Matched items: 0", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    UI.boxTableScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 145),
        BackgroundColor3 = Col.DEEP,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Runtime.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, boxBody)
    corner(UI.boxTableScroll, 8)
    stroke(UI.boxTableScroll, Col.BORDER, 1.1, 0.15)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, UI.boxTableScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, UI.boxTableScroll)

    UI.refreshGameBanner = function()
        if not UI.gameInfoLabel then return end
        local lootRemCount = #Runtime.detectedRemotes.loot + #Runtime.detectedRemotes.pickup
        UI.gameInfoLabel.Text = "Game: " .. GameProfile.name .. "  |  PlaceId: " .. tostring(GameProfile.placeId)
            .. "  |  GameId: " .. tostring(GameProfile.gameId)
            .. "\nGenre: " .. GameProfile.genre .. "  |  Loot/Pickup Remotes: " .. tostring(lootRemCount)
    end
    UI.refreshGameBanner()

    UI.refreshBoxTable = function()
        if not UI.boxTableScroll or not UI.boxTableScroll.Parent then return end
        for _, c in ipairs(UI.boxTableScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local myRoot = getRoot()
        local myPos = myRoot and myRoot.Position or Vector3.zero
        if #Runtime.cachedItems == 0 then
            local empty = label(UI.boxTableScroll, "No matching boxes, treasures, or items found yet.", UDim2.new(1, 0, 0, 22), UDim2.new(), 11, Col.MUTED, false)
            empty.TextWrapped = true
            if UI.boxStatusLabel then UI.boxStatusLabel.Text = "Matched items: 0" end
            return
        end
        table.sort(Runtime.cachedItems, function(a, b)
            local da = (a.part and a.part.Parent) and (a.part.Position - myPos).Magnitude or math.huge
            local db = (b.part and b.part.Parent) and (b.part.Position - myPos).Magnitude or math.huge
            return da < db
        end)
        if UI.boxStatusLabel then UI.boxStatusLabel.Text = "Matched items: " .. tostring(#Runtime.cachedItems) end
        local limit = math.min(#Runtime.cachedItems, 30)
        for i = 1, limit do
            local item = Runtime.cachedItems[i]
            if item.part and item.part.Parent then
                local dist = math.floor((item.part.Position - myPos).Magnitude + 0.5)
                local rFrame = make("Frame", {
                    Size = UDim2.new(1, 0, 0, 28),
                    BackgroundColor3 = Col.PANEL2,
                    BorderSizePixel = 0,
                    LayoutOrder = i,
                }, UI.boxTableScroll)
                corner(rFrame, 7)
                label(rFrame, item.label .. "  [" .. tostring(dist) .. "m]", UDim2.new(1, -96, 1, 0), UDim2.fromOffset(8, 0), 11, Col.WHITE, false)
                button(rFrame, "TP & Take", UDim2.fromOffset(86, 22), UDim2.new(1, -90, 0.5, -11), function()
                    task.spawn(tpAndTakeItem, item)
                end, false, 10)
            end
        end
    end

    -- Auto TP & Take loop (only runs when user explicitly enables State.boxAutoTpTake)
    track(task.spawn(function()
        while not Runtime.unloaded do
            if State.boxAutoTpTake and #Runtime.cachedItems > 0 then
                local myRoot = getRoot()
                if myRoot then
                    local nearest, bestD = nil, math.huge
                    for _, item in ipairs(Runtime.cachedItems) do
                        if item.part and item.part.Parent then
                            local d = (item.part.Position - myRoot.Position).Magnitude
                            if d < bestD then bestD = d; nearest = item end
                        end
                    end
                    if nearest then
                        tpAndTakeItem(nearest)
                    end
                end
                task.wait(0.8)
            else
                task.wait(0.35)
            end
        end
    end))
end
-- Re-populate Teleport player list now that its frame is registered
UI.refreshPlayerLists()

-- 6. CAMERA TAB (Force Third Person, Force First Person, Adjustable POV Changer, Camera Lock, Closest Player, FOV Circle, Smoothness)
do
    local perspBody = section(UI.pages.Camera, "Perspective & POV Changer", "Force Third/First Person and adjust Camera Field of View (POV).")

    local force3rdCtrl, force1stCtrl
    force3rdCtrl = toggleRow(perspBody, "Force Third Person", function(on)
        if on then
            applyCameraPerspective("Third", force3rdCtrl, force1stCtrl)
        elseif not State.forceFirstPerson then
            applyCameraPerspective("Default", force3rdCtrl, force1stCtrl)
        end
    end)
    force1stCtrl = toggleRow(perspBody, "Force First Person", function(on)
        if on then
            applyCameraPerspective("First", force3rdCtrl, force1stCtrl)
        elseif not State.forceThirdPerson then
            applyCameraPerspective("Default", force3rdCtrl, force1stCtrl)
        end
    end)

    local initFov = (getCamera() and getCamera().FieldOfView) or 70
    local fovStatus = label(perspBody, "Current POV (FOV): " .. tostring(math.floor(initFov + 0.5)), UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)
    local fovRow = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, perspBody)
    local fovBox = make("TextBox", {
        Size = UDim2.new(1, -166, 1, 0),
        BackgroundColor3 = Col.DEEP,
        TextColor3 = Col.WHITE,
        Text = tostring(math.floor(initFov + 0.5)),
        PlaceholderText = "FOV (40–120)",
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Center,
    }, fovRow)
    corner(fovBox, 8)
    stroke(fovBox, Col.BORDER, 1.1, 0.1)

    local function setPovFov(val)
        local cam = getCamera()
        local clamped = math.clamp(val, 40, 120)
        State.povFov = clamped
        if cam then cam.FieldOfView = clamped end
        fovBox.Text = tostring(math.floor(clamped + 0.5))
        fovStatus.Text = "Current POV (FOV): " .. tostring(math.floor(clamped + 0.5))
    end
    button(fovRow, "Apply POV", UDim2.fromOffset(78, 32), UDim2.new(1, -160, 0, 0), function()
        local n = tonumber(fovBox.Text)
        if n then setPovFov(n) end
    end, false, 11)
    button(fovRow, "Reset (70)", UDim2.fromOffset(78, 32), UDim2.new(1, -78, 0, 0), function()
        setPovFov(70)
    end, false, 11)

    -- Camera Lock + Closest Player + FOV Circle + Smoothness
    local lockBody = section(UI.pages.Camera, "Camera Lock (FOV Circle)", "Smooth FOV-circle bounded target lock onto closest player.")
    local lockTargetLbl = label(lockBody, "Lock target: None", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    toggleRow(lockBody, "Camera Lock", function(on)
        State.camLock = on
        if not on then
            lockTargetLbl.Text = "Lock target: None"
        end
    end)
    toggleRow(lockBody, "Closest Player Selector", function(on)
        State.camClosest = on
    end)
    toggleRow(lockBody, "Non-Team / Enemies Only", function(on)
        State.camClosestEnemiesOnly = on
    end)
    toggleRow(lockBody, "Show FOV Circle", function(on)
        State.showFovCircle = on
        if UI.fovCircle then UI.fovCircle.Visible = on end
    end)
    inputRow(lockBody, "Lock Distance (0 = Inf)", tostring(State.camDistance), function(txt, box)
        local n = tonumber(txt)
        State.camDistance = n and math.max(0, n) or 150
        box.Text = tostring(State.camDistance)
    end)
    inputRow(lockBody, "FOV Circle Radius (10–500)", tostring(State.camFovRadius), function(txt, box)
        local n = tonumber(txt)
        State.camFovRadius = n and math.clamp(n, 10, 500) or 80
        box.Text = tostring(State.camFovRadius)
        if UI.fovCircle then
            UI.fovCircle.Size = UDim2.fromOffset(State.camFovRadius * 2, State.camFovRadius * 2)
        end
    end)
    inputRow(lockBody, "Smoothness (0.05–1.0)", tostring(State.camSmoothness), function(txt, box)
        local n = tonumber(txt)
        State.camSmoothness = n and math.clamp(n, 0.05, 1.0) or 0.35
        box.Text = string.format("%.2f", State.camSmoothness)
    end)

    -- Live target readout update inside Camera Lock RenderStepped
    track(Svc.RunService.RenderStepped:Connect(function()
        if not State.camLock or not lockTargetLbl or not lockTargetLbl.Parent then return end
        local cam = getCamera()
        if not cam then return end
        local vp = cam.ViewportSize
        local centerPt = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
        local myRoot = getRoot()
        local myPos = myRoot and myRoot.Position or cam.CFrame.Position
        local bestName, bestDistPx = "None", math.huge
        for _, p in ipairs(Svc.Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and (not State.camClosestEnemiesOnly or getTeamRelation(p) ~= "Teammate") then
                local part = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if part and hum and hum.Health > 0 then
                    local studs = (part.Position - myPos).Magnitude
                    if State.camDistance == 0 or studs <= State.camDistance then
                        local sp = cam:WorldToViewportPoint(part.Position)
                        if sp.Z > 0 then
                            local sd = (Vector2.new(sp.X, sp.Y) - centerPt).Magnitude
                            if sd <= State.camFovRadius and sd < bestDistPx then
                                bestDistPx = sd
                                bestName = p.DisplayName
                            end
                        end
                    end
                end
            end
        end
        lockTargetLbl.Text = "Lock target: " .. bestName
    end))
end

-- 7. SCANNER TAB (Tap-Only Smart Identification)
do
    local scanBody = section(UI.pages.Scanner, "Tap Scanner", "Simply tap any Player, NPC, Monster, Anomaly, Role, or Item on screen.")
    toggleRow(scanBody, "Tap Scanner", function(on)
        State.tapScanner = on
        if on then
            showToast("Tap Scanner ON", "Tap any player, NPC, monster, anomaly, or item to identify it.", 3)
        end
    end)

    local rulesLbl = label(
        scanBody,
        "Output Rules:\n• Regular Player → Player: <Name>\n• Murderer / Sheriff / Imposter / Shape Shifter / Anomaly / Monster → <Role>: <Name>\n• NPC → NPC: <Name>\n• Item → <Name> only",
        UDim2.new(1, 0, 0, 0),
        UDim2.new(),
        11,
        Col.MUTED,
        false
    )
    rulesLbl.AutomaticSize = Enum.AutomaticSize.Y
    rulesLbl.TextWrapped = true

    local outBody = section(UI.pages.Scanner, "Scan Readout")
    UI.scannerResultLabel = label(outBody, "Turn Tap Scanner ON and tap any target...", UDim2.new(1, 0, 0, 24), UDim2.new(), 15, Col.CYAN, true)
    UI.scannerHistoryLabel = label(outBody, "Recent Taps: (none yet)", UDim2.new(1, 0, 0, 0), UDim2.new(), 11, Col.WHITE, false)
    UI.scannerHistoryLabel.AutomaticSize = Enum.AutomaticSize.Y
    UI.scannerHistoryLabel.TextWrapped = true

    wideBtn(outBody, "Clear Scan History", function()
        table.clear(Runtime.scannerHistory)
        if UI.scannerResultLabel then
            UI.scannerResultLabel.Text = "Cleared — tap any target..."
            UI.scannerResultLabel.TextColor3 = Col.CYAN
        end
        if UI.scannerHistoryLabel then UI.scannerHistoryLabel.Text = "Recent Taps: (none yet)" end
    end, false, 30)
end

-- 8. CHAT & TOOLS TAB (Safe Chat Anti-Hashtag, Grab Premium Tools via Menu Chatbox, Session Actions: Respawn, Rejoin, Serverhop, Unload)
do
    -- Safe Chat Section
    local safeBody = section(UI.pages["Chat & Tools"], "Safe Chat (Avoid Hashtags / Kick)", "Sanitizes links, numbers, spam & trigger words before sending via Roblox TextChatService.")
    UI.safeChatStatusLabel = label(safeBody, "Safe Chat: Off", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)
    toggleRow(safeBody, "Safe Chat Mode (Anti-Hashtag)", function(on)
        setSafeChatHook(on)
        if UI.safeChatStatusLabel then
            UI.safeChatStatusLabel.Text = on and "Safe Chat: Active (protecting outgoing messages)" or "Safe Chat: Off"
        end
    end)

    UI.safeChatLogScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 100),
        BackgroundColor3 = Col.DEEP,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Runtime.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, safeBody)
    corner(UI.safeChatLogScroll, 8)
    stroke(UI.safeChatLogScroll, Col.BORDER, 1.1, 0.15)
    make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, UI.safeChatLogScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, UI.safeChatLogScroll)

    local chatRow = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, safeBody)
    UI.safeChatInput = make("TextBox", {
        Size = UDim2.new(1, -88, 1, 0),
        BackgroundColor3 = Col.DEEP,
        TextColor3 = Col.WHITE,
        PlaceholderText = "Type safe message...",
        Text = "",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 12,
    }, chatRow)
    corner(UI.safeChatInput, 8)
    stroke(UI.safeChatInput, Col.BORDER, 1.1, 0.1)
    button(chatRow, "Send", UDim2.fromOffset(82, 32), UDim2.new(1, -82, 0, 0), function()
        sendSafeChatMessage(UI.safeChatInput.Text)
        UI.safeChatInput.Text = ""
    end, false, 12)

    local phraseRow = make("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, safeBody)
    local phrases = { "Hello!", "Team up?", "Nice play!", "Help please!" }
    local pw = 1 / #phrases
    for i, ph in ipairs(phrases) do
        button(phraseRow, ph, UDim2.new(pw, -3, 1, 0), UDim2.new((i - 1) * pw, 1, 0, 0), function()
            sendSafeChatMessage(ph)
        end, false, 10)
    end

    -- Grab Premium Tools (Fake Usable, Menu Chatbox Driven after Deep Game Detection)
    local premBody = section(UI.pages["Chat & Tools"], "Grab Premium Tools (Fake & Usable)", "After deep game detection, write a tool name (or 'premium', 'all', 'scan', 'clear') in the menu chatbox below.")
    UI.premiumStatusLabel = label(premBody, "Write a detected tool name in the chatbox to grab & equip a usable copy.", UDim2.new(1, 0, 0, 0), UDim2.new(), 11, Col.GOLD, false)
    UI.premiumStatusLabel.AutomaticSize = Enum.AutomaticSize.Y
    UI.premiumStatusLabel.TextWrapped = true

    UI.premiumDetectedLabel = label(premBody, "Scanning game tools...", UDim2.new(1, 0, 0, 0), UDim2.new(), 11, Col.MUTED, false)
    UI.premiumDetectedLabel.AutomaticSize = Enum.AutomaticSize.Y
    UI.premiumDetectedLabel.TextWrapped = true

    local premLog = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 96),
        BackgroundColor3 = Col.DEEP,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Runtime.accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, premBody)
    corner(premLog, 8)
    stroke(premLog, Col.BORDER, 1.1, 0.15)
    make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, premLog)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, premLog)
    UI.premiumLogScroll = premLog

    local premRow = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, premBody)
    UI.premiumCmdBox = make("TextBox", {
        Size = UDim2.new(1, -88, 1, 0),
        BackgroundColor3 = Col.DEEP,
        TextColor3 = Col.WHITE,
        PlaceholderText = "e.g. premium, all, list, scan, or tool name...",
        Text = "",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 12,
    }, premRow)
    corner(UI.premiumCmdBox, 8)
    stroke(UI.premiumCmdBox, Col.BORDER, 1.1, 0.1)
    button(premRow, "Run", UDim2.fromOffset(82, 32), UDim2.new(1, -82, 0, 0), function()
        handlePremiumToolChatboxCommand(UI.premiumCmdBox.Text)
        UI.premiumCmdBox.Text = ""
    end, false, 12)
    UI.premiumCmdBox.FocusLost:Connect(function(enterPressed)
        if enterPressed and UI.premiumCmdBox.Text ~= "" then
            handlePremiumToolChatboxCommand(UI.premiumCmdBox.Text)
            UI.premiumCmdBox.Text = ""
        end
    end)

    local premBtns = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, premBody)
    button(premBtns, "Deep Scan Tools", UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        local list = scanGameToolsDeep()
        if UI.refreshPremiumDetected then UI.refreshPremiumDetected() end
        appendPremiumLog("[Deep Scan] Found " .. tostring(#list) .. " tool(s).")
    end, false, 11)
    button(premBtns, "Clear Fake Tools", UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function()
        clearFakePremiumTools()
        appendPremiumLog("[System] Cleared all fake tools.")
    end, false, 11)

    UI.refreshPremiumDetected = function()
        if not UI.premiumDetectedLabel then return end
        local names = {}
        for i = 1, math.min(#Runtime.detectedTools, 12) do
            table.insert(names, Runtime.detectedTools[i].name)
        end
        if #names == 0 then
            UI.premiumDetectedLabel.Text = "Detected Game: " .. GameProfile.name .. " — 0 tools found yet (click Deep Scan Tools)."
        else
            UI.premiumDetectedLabel.Text = "Detected (" .. tostring(#Runtime.detectedTools) .. "): " .. table.concat(names, ", ")
                .. (#Runtime.detectedTools > 12 and " ..." or "")
        end
    end
    UI.refreshPremiumDetected()

    -- Session Actions (Respawn, Rejoin, Serverhop, Unload)
    local sessBody = section(UI.pages["Chat & Tools"], "Session Actions", "Respawn, Rejoin, Server Hop, or Unload QuiScript.")
    local sessStatus = label(sessBody, "", UDim2.new(1, 0, 0, 18), UDim2.new(), 11, Col.MUTED)

    wideBtn(sessBody, "Respawn", function()
        local hum = getHumanoid()
        if hum and hum.Health > 0 then
            hum.Health = 0
            sessStatus.Text = "Respawning character..."
        else
            pcall(function() LocalPlayer:LoadCharacter() end)
            sessStatus.Text = "Requested character reload."
        end
    end, false, 32)

    wideBtn(sessBody, "Rejoin Server", function()
        sessStatus.Text = "Rejoining server..."
        task.spawn(function()
            local ok, err = pcall(function()
                if #game.JobId > 0 then
                    Svc.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                else
                    Svc.TeleportService:Teleport(game.PlaceId, LocalPlayer)
                end
            end)
            if not ok then sessStatus.Text = "Rejoin failed: " .. tostring(err) end
        end)
    end, false, 32)

    wideBtn(sessBody, "Server Hop", function()
        sessStatus.Text = "Finding another server..."
        task.spawn(function()
            local ok, err = pcall(function()
                if type(game.HttpGet) ~= "function" then error("HttpGet unavailable") end
                local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
                local data = Svc.HttpService:JSONDecode(game:HttpGet(url))
                if not data or type(data.data) ~= "table" then error("No server list returned") end
                local candidates = {}
                for _, srv in ipairs(data.data) do
                    if srv.id and srv.id ~= game.JobId and type(srv.playing) == "number" and type(srv.maxPlayers) == "number" and srv.playing < srv.maxPlayers then
                        table.insert(candidates, srv)
                    end
                end
                table.sort(candidates, function(a, b) return b.playing < a.playing end)
                if #candidates == 0 then error("No open alternative server found") end
                Svc.TeleportService:TeleportToPlaceInstance(game.PlaceId, candidates[1].id, LocalPlayer)
            end)
            if not ok then sessStatus.Text = "Server Hop: " .. tostring(err) end
        end)
    end, false, 32)

    wideBtn(sessBody, "Unload QuiScript", function()
        if cleanupScript then cleanupScript() end
    end, false, 32)
end

-- ============================================================================
-- CHARACTER LIFECYCLE & CLEANUP
-- ============================================================================
local speedGuardConn, jumpGuardConn

local function setupCharacter(char)
    if not char then return end
    table.clear(Runtime.noclipOriginals)
    local hum = char:WaitForChild("Humanoid", 5)
    local root = char:WaitForChild("HumanoidRootPart", 5)
    if not hum or Runtime.unloaded then return end

    if speedGuardConn then speedGuardConn:Disconnect() end
    if jumpGuardConn then jumpGuardConn:Disconnect() end

    speedGuardConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if State.speedOn and not updatingSpeed and hum.WalkSpeed ~= State.speed then enforceMovementStats() end
    end)
    jumpGuardConn = hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
        if State.jumpOn and not updatingJump and hum.JumpPower ~= State.jump then enforceMovementStats() end
    end)

    enforceMovementStats()
    if State.fly then hum.PlatformStand = true end
    Runtime.rideBlockPart = nil
    if State.clickTpTool then
        task.defer(giveClickTpTool)
    end
    if root and Runtime.freeCamOrigAnchored ~= nil then
        Runtime.freeCamOrigAnchored = root.Anchored
    end
end

if LocalPlayer.Character then
    task.spawn(setupCharacter, LocalPlayer.Character)
end
track(LocalPlayer.CharacterAdded:Connect(setupCharacter))

cleanupScript = function()
    if Runtime.unloaded then return end
    Runtime.unloaded = true

    -- Turn off every state
    for k, v in pairs(State) do
        if type(v) == "boolean" then
            State[k] = false
        end
    end

    if Runtime.flingActive and Runtime.flingReturnCF then
        local mr = getRoot()
        if mr then
            mr.AssemblyLinearVelocity = Vector3.zero
            mr.AssemblyAngularVelocity = Vector3.zero
            mr.CFrame = Runtime.flingReturnCF
        end
    end
    Runtime.flingActive = false
    stopFreeCam()
    restoreNoclip()
    restoreAntiFling()
    restoreHitboxes()
    stopFly()
    destroyWalkPads()
    clearRideBlock()
    removeClickTpTool()
    clearFakePremiumTools()
    restoreCameraPerspective()
    setSafeChatHook(false)

    local hum = getHumanoid()
    if hum then
        pcall(function()
            hum.PlatformStand = false
            hum.Sit = false
            hum.AutoRotate = true
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
            hum.WalkSpeed = Runtime.origWalkSpeed or 16
            hum.JumpPower = Runtime.origJumpPower or 50
        end)
    end

    if speedGuardConn then speedGuardConn:Disconnect() end
    if jumpGuardConn then jumpGuardConn:Disconnect() end
    for _, c in ipairs(Runtime.connections) do
        pcall(function()
            if type(c) == "thread" then
                task.cancel(c)
            elseif c and c.Disconnect then
                c:Disconnect()
            end
        end)
    end
    table.clear(Runtime.connections)

    for _, entry in pairs(Runtime.espPlayerObjects) do
        if entry.highlight then entry.highlight:Destroy() end
        if entry.label then entry.label:Destroy() end
        for _, seg in ipairs(entry.skeleton) do seg:Destroy() end
    end
    table.clear(Runtime.espPlayerObjects)

    for _, obj in pairs(Runtime.espEntityObjects) do
        if obj.highlight then obj.highlight:Destroy() end
        if obj.label then obj.label:Destroy() end
        for _, seg in ipairs(obj.skeleton) do seg:Destroy() end
    end
    table.clear(Runtime.espEntityObjects)

    for _, obj in pairs(Runtime.espItemObjects) do
        if obj.highlight then obj.highlight:Destroy() end
        if obj.label then obj.label:Destroy() end
    end
    table.clear(Runtime.espItemObjects)

    for _, obj in pairs(Runtime.espFruitObjects) do
        if obj.label then obj.label:Destroy() end
    end
    table.clear(Runtime.espFruitObjects)

    if highlightFolder and highlightFolder.Parent then highlightFolder:Destroy() end
    if UI.gui and UI.gui.Parent then UI.gui:Destroy() end
    _G.__QuiScriptCleanup = nil
end

_G.__QuiScriptCleanup = cleanupScript
print("QuiScript by Quirante loaded successfully (All toggles OFF by default).")
