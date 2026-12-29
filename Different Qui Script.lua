-- QuiScript Universal v8 (Tailor-Made Edition) by D.Quirante
-- Standalone LocalScript (ALLOWED_GAME_ID = 0 -> Tailor-Made Adaptive Universal for any Roblox game)
-- Place in StarterPlayer > StarterPlayerScripts (Roblox Studio) or run as a client LocalScript.

-- 0 = Universal (works on any game). Set to a specific PlaceId/GameId to restrict.
local ALLOWED_GAME_ID = 0
if ALLOWED_GAME_ID ~= 0 and game.GameId ~= ALLOWED_GAME_ID and game.PlaceId ~= ALLOWED_GAME_ID then
    return
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local Teams = game:GetService("Teams")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[QuiScript] Must run as a client LocalScript (Players.LocalPlayer is nil on the server/Studio Command Bar).")
    return
end

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Clean up any previous instance
if type(_G.__QuiScriptCleanup) == "function" then
    pcall(_G.__QuiScriptCleanup)
end
local oldGui = PlayerGui:FindFirstChild("QuiScriptUI")
if oldGui then oldGui:Destroy() end
local oldHlFolder = workspace:FindFirstChild("QuiScriptHighlights")
if oldHlFolder then oldHlFolder:Destroy() end

-- Connection & instance tracking
local connections = {}
local unloaded = false
local function track(conn)
    if conn then table.insert(connections, conn) end
    return conn
end

-- Runtime state
local state = {
    -- Main / Player / Movement
    speedOn = false,
    speed = 100,
    jumpOn = false,
    jump = 50,
    infiniteJump = false,
    noclip = false,
    fly = false,
    flySpeed = 50,
    walkOnWall = false,
    wallSpeed = 26,
    wallClimbUp = true,
    wallStickForce = 16,
    invisible = false,
    walkOnWater = false,
    walkOnLava = false,
    lowGravity = false,
    gravityValue = 65,
    antiVoid = false,
    fullbright = false,
    showPerfHud = false,
    autoFastClick = false,
    fastClickCps = 25,

    -- Tailor-Made Dynamic Game Auto Functions
    tailorRange = 250,
    tailorDelay = 0.45,
    autoBuy = false,
    autoSell = false,
    autoBake = false,
    autoCook = false,
    autoLearnRecipes = false,
    autoFarm = false,
    autoGatherIngredients = false,
    autoServe = false,
    autoCraftUpgrade = false,
    autoTycoonCash = false,
    autoFish = false,
    autoFarmMobs = false,
    autoGrabObjectives = false,
    autoClaimRewards = false,
    autoDetectedRemotes = false,

    -- Direct Private Chat (Whisper / DM)
    chatTargetName = "",
    chatLog = {},

    -- ESP
    espMaster = false,
    espBox = true,
    espSkeleton = false,
    espHighlight = true,
    espName = true,
    espDistance = false,
    espRoles = true,

    -- World Loot & Auto-Farm
    lootEsp = false,
    lootHighlight = true,
    lootAutoTp = false,
    lootStrictExact = false,
    lootTargetsText = "Treasure, Chest, Box, Crate, Coin, Gem, Loot",
    lootTargets = { "treasure", "chest", "box", "crate", "coin", "gem", "loot" },
    autoLootAnything = false,
    autoLootRange = 500,
    autoLootAllPrompts = false,
    autoCoins = false,
    autoGems = false,
    autoLoot = false,
    autoMine = false,
    autoChop = false,

    -- Camera (FOV circle lock + Perspective Override)
    camLock = false,
    camClosest = true,
    camDistance = 100,
    camFovRadius = 75,
    camSmoothness = 1,
    showFovCircle = false,
    camTargetName = "None",
    forceThirdPerson = false,
    forceFirstPerson = false,

    -- Tools (Hitbox+Weapon Fusion, Fling, Anti-Fling, Player Troll, Click TP, Grab Lock, Dead Block Rider, Scanner Tool, Fake Tool Grab)
    antiFling = false,
    targetEnemiesOnly = false,
    hitboxOn = false,
    hitboxSize = 10,
    hitboxVisual = true,
    hitboxSelectedOnly = false,
    hitboxWeaponAssist = true,
    flingOn = false,
    flingTouch = false,
    flingBusy = false,
    selectedPlayer = nil,
    trollSitFront = false,
    trollSitSide = false,
    trollUnderFeet = false,
    trollStickBack = false,
    trollHeadSit = false,
    trollShoulder = false,
    trollHelicopter = false,
    trollElevator = false,
    trollUpsideDown = false,
    trollFaceBack = false,
    trollOrbit = false,
    trollAnkleOrbit = false,
    trollBeyblade = false,
    trollYoYo = false,
    trollPogo = false,
    trollStatue = false,
    trollTotem = false,
    trollFlicker = false,
    trollCrab = false,
    trollMimic = false,
    trollRagdoll = false,
    trollBuzz = false,
    trollRoadblock = false,
    trollPeekaboo = false,
    trollSatellite = false,
    trollTripwire = false,
    trollPingPong = false,
    trollMirror = false,
    trollFlyWith = false,
    selfScale = "Normal",
    clickTpTool = false,
    scannerTool = false,
    blockControlTool = false,
    grabLockRange = 300,
    grabLockOffset = 3.5,
    visualToolGrab = false,
    deadBlockRider = false,
    deadBlockRideOnTop = true,
    deadBlockHeight = 3.35,
    deadBlockRange = 38,
    deadBlockTarget = nil,
    blockOn = false,
    blockFollow = true,
    debrisShield = false,
}

-- Theme (Obsidian Pitch-Dark + Crimson Neon matching QuiScript design)
local CRIMSON = Color3.fromRGB(239, 26, 36)
local DEEP = Color3.fromRGB(9, 9, 11)
local PANEL = Color3.fromRGB(16, 16, 20)
local PANEL2 = Color3.fromRGB(23, 23, 28)
local BORDER = Color3.fromRGB(40, 40, 48)
local WHITE = Color3.fromRGB(246, 246, 250)
local MUTED = Color3.fromRGB(145, 145, 158)
local RED = Color3.fromRGB(239, 26, 36)

local ROLE_COLORS = {
    Murderer = Color3.fromRGB(255, 45, 85),
    Sheriff = Color3.fromRGB(55, 170, 255),
    Imposter = Color3.fromRGB(255, 145, 35),
    Anomaly = Color3.fromRGB(195, 65, 255),
    Teammate = Color3.fromRGB(55, 230, 135),
    Enemy = Color3.fromRGB(255, 70, 85),
}

local accent, logoColor, transparency = CRIMSON, CRIMSON, 0.03
local minimized, mainOpen = false, true

-- Grouped UI & gadget references to keep top-level local count low
local ui = {
    main = nil, gui = nil, content = nil, tabBar = nil, minimizeButton = nil,
    headerSubtitle = nil, modeBadge = nil, modeBadgeText = nil, sidebarFooterSub = nil,
    homeStatusTitle = nil, homeStatusSub = nil, homeTailorBar = nil, homeTailorList = nil,
    tailorSummary = nil, tailorListContainer = nil, tailorCountLabel = nil,
    chatTargetLabel = nil, chatLogLabel = nil, chatPlayerList = nil, chatInputBox = nil,
    tp = nil, espOverlay = nil, fovCircle = nil, fovStroke = nil,
    sectionFrames = {}, tabButtons = {}, tabIndicators = {}, pages = {},
    quickCards = {}, sliderCards = {},
    playerListFrame = nil, playerButtons = {},
    telekinesisPad = nil, scannerCard = nil, scannerGame = nil,
    scannerLive = nil, scannerHistory = nil, gameInfoLabel = nil,
    toastHolder = nil,
    refreshHomeQuick = nil, rebuildTailorPage = nil, refreshHeaderMode = nil,
    appendChatMessage = nil, refreshChatPlayers = nil,
}

local gadgets = {
    clickTpTool = nil,
    clickTpConn = nil,
    scannerTool = nil,
    scannerConns = {},
    scannerBeam = nil,
    scannerHolding = false,
    scannerSeen = {},
    deadBlockConn = nil,
    deadBlockPart = nil,
    deadBlockPickArmed = false,
    fastClickHolding = false,
    adaptiveKeywords = {},
    walkPlatforms = {},
    blockTool = nil,
    blockConns = {},
    grabbedBlocks = {},
    clones = {},
    fakeTools = {},
    invisOriginals = {},
    wallNormal = nil,
    wallHeading = nil,
    onWall = false,
    wallJumpCooldown = 0,
    chatRemote = nil,
    chatTargetPlayer = nil,
    chatConns = {},
    tailorFeatures = {},
    tailorToggles = {},
    tailorRemoteList = {},
    refreshTools = nil,
    restoreCameraPerspective = nil,
    perfHud = nil,
    perfHudLabel = nil,
    origLighting = nil,
    origCamPerspective = nil,
    origGravity = workspace.Gravity,
    lastSafePos = nil,
    lastDashTime = 0,
}

-- Workspace-parented folder so Highlight instances always render reliably in Roblox
local highlightFolder = Instance.new("Folder")
highlightFolder.Name = "QuiScriptHighlights"
highlightFolder.Parent = workspace

-- UI helper functions
local function make(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return make("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, parent)
end

local function stroke(parent, color, thickness, t)
    return make("UIStroke", {
        Color = color or accent,
        Thickness = thickness or 1.5,
        Transparency = t or 0,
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
        TextColor3 = color or WHITE,
        TextSize = textSize or 14,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end

local function button(parent, text, size, position, callback, active, textSize)
    local b = make("TextButton", {
        Size = size,
        Position = position,
        BackgroundColor3 = active and accent or PANEL2,
        BackgroundTransparency = active and 0 or 0.04,
        Text = text,
        TextColor3 = WHITE,
        TextSize = textSize or 13,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = true,
    }, parent)
    corner(b, 10)
    stroke(b, active and accent or BORDER, 1.2, active and 0.1 or 0.15)
    b.MouseButton1Click:Connect(function()
        if callback then callback(b) end
    end)
    return b
end

local function getCamera()
    return workspace.CurrentCamera
end

local function parseRGBColor(text)
    local r, g, b = text:match("^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$")
    if r then
        return Color3.fromRGB(
            math.min(tonumber(r), 255),
            math.min(tonumber(g), 255),
            math.min(tonumber(b), 255)
        )
    end
end

local stopAllTrolls

-- Adaptive Game Detection & Tailor-Made Engine + Team/Enemy Classifier
local GameProfile = {
    name = "Detecting...",
    placeId = game.PlaceId,
    genre = "Universal Mode",
    tailorMode = false,
    adaptations = {},
    teamsActive = false,
    scannedRemotes = {},
    detectedFeatureCount = 0,
}

local function hasActiveTeams()
    local nonNeutralTeams = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Team and not p.Neutral then
            nonNeutralTeams += 1
        end
    end
    if #Teams:GetTeams() >= 2 and nonNeutralTeams >= 2 then
        return true
    end
    return false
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
    -- Check hostile attributes even in non-Team games
    local attrTeam = player:GetAttribute("Team") or player:GetAttribute("Role")
    local myAttr = LocalPlayer:GetAttribute("Team") or LocalPlayer:GetAttribute("Role")
    if type(attrTeam) == "string" and type(myAttr) == "string" and attrTeam ~= "" and myAttr ~= "" then
        local lowA = attrTeam:lower()
        if lowA == "murderer" or lowA == "imposter" or lowA == "anomaly" or lowA == "monster" or lowA == "killer" or lowA == "beast" then
            return "Enemy"
        end
        if attrTeam == myAttr then
            return "Teammate"
        end
    end
    return "Enemy"
end

local function isEnemyPlayer(player)
    if not player or player == LocalPlayer then return false end
    if state.targetEnemiesOnly then
        return getTeamRelation(player) == "Enemy"
    end
    return true
end

local function detectGameAndAdapt()
    GameProfile.placeId = game.PlaceId
    GameProfile.teamsActive = hasActiveTeams()

    -- 1. Fetch Game Name safely via MarketplaceService
    local okInfo, info = pcall(function()
        return MarketplaceService:GetProductInfo(game.PlaceId)
    end)
    if okInfo and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
        GameProfile.name = info.Name
    else
        GameProfile.name = "Roblox Place #" .. tostring(game.PlaceId)
    end

    -- 2. Deep-Inspect Game Title, Workspace, ReplicatedStorage & Player Tools for Tailor-Made Capabilities
    local scores = {
        Cooking = 0,
        TycoonSim = 0,
        Farming = 0,
        Disaster = 0,
        Deduction = 0,
        Combat = 0,
        Shooter = 0,
        MagicRPG = 0,
        Horror = 0,
        Obby = 0,
    }
    local caps = {
        buy = 0,
        sell = 0,
        bake = 0,
        cook = 0,
        recipes = 0,
        farm = 0,
        ingredients = 0,
        serve = 0,
        craft = 0,
        tycoon = 0,
        mine = 0,
        chop = 0,
        fish = 0,
        combat = 0,
        objectives = 0,
        rewards = 0,
    }
    local adaptiveSet = {}
    local foundRemotes = {}
    local seenRemote = {}
    gadgets.chatRemote = nil

    local function inspectName(raw, inst)
        local low = raw:lower()
        -- Private DM / Whisper remote auto-detection
        if inst and inst:IsA("RemoteEvent") and not gadgets.chatRemote then
            if low:find("whisper") or low:find("privatemsg") or low:find("privatemessage")
                or low:find("directmessage") or low:find("senddm") or low:find("sendpm") or low == "pm" or low == "dm" then
                gadgets.chatRemote = inst
            end
        end

        -- Genre scoring
        if low:find("bake") or low:find("bakery") or low:find("oven") or low:find("dough") or low:find("bread") or low:find("cake") or low:find("pastry") or low:find("pizza") or low:find("cookie") then
            scores.Cooking += 3
            caps.bake += 2
        end
        if low:find("cook") or low:find("kitchen") or low:find("stove") or low:find("grill") or low:find("chef") or low:find("restaurant") or low:find("cafe") or low:find("food") or low:find("dish") or low:find("meal") then
            scores.Cooking += 3
            caps.cook += 2
        end
        if low:find("recipe") or low:find("cookbook") or low:find("unlockrecipe") or low:find("learnrecipe") then
            scores.Cooking += 2
            caps.recipes += 2
        end
        if low:find("serve") or low:find("customer") or low:find("order") or low:find("waiter") or low:find("tip") or low:find("counter") then
            scores.Cooking += 1
            caps.serve += 2
        end
        if low:find("buy") or low:find("shop") or low:find("store") or low:find("purchase") or low:find("merchant") or low:find("market") then
            scores.TycoonSim += 1
            caps.buy += 2
        end
        if low:find("sell") or low:find("sellpad") or low:find("sellring") or low:find("sellall") or low:find("cashier") then
            scores.TycoonSim += 1
            caps.sell += 2
        end
        if low:find("tycoon") or low:find("dropper") or low:find("collector") or low:find("cash") or low:find("simulator") or low:find("upgrade") or low:find("rebirth") or low:find("coin") or low:find("gem") then
            scores.TycoonSim += 2
            caps.tycoon += 1
            caps.craft += 1
            if #raw >= 3 and #raw <= 20 then adaptiveSet[low] = true end
        end
        if low:find("farm") or low:find("crop") or low:find("plant") or low:find("harvest") or low:find("seed") or low:find("soil") or low:find("tractor") then
            scores.Farming += 3
            caps.farm += 2
            caps.ingredients += 1
        end
        if low:find("ingredient") or low:find("flour") or low:find("milk") or low:find("egg") or low:find("sugar") or low:find("berry") or low:find("fruit") or low:find("apple") or low:find("wheat") then
            caps.ingredients += 2
            if #raw >= 3 and #raw <= 18 then adaptiveSet[low] = true end
        end
        if low:find("mine") or low:find("ore") or low:find("stone") or low:find("rock") or low:find("crystal") or low:find("pickaxe") then
            scores.Farming += 1
            caps.mine += 2
        end
        if low:find("tree") or low:find("wood") or low:find("log") or low:find("chop") or low:find("lumber") then
            scores.Farming += 1
            caps.chop += 2
        end
        if low:find("fish") or low:find("fishing") or low:find("rod") or low:find("bobber") then
            scores.Farming += 2
            caps.fish += 2
        end
        if low:find("craft") or low:find("forge") or low:find("anvil") or low:find("enchant") or low:find("brew") or low:find("potion") then
            caps.craft += 2
        end
        if low:find("reward") or low:find("daily") or low:find("gift") or low:find("spin") or low:find("claim") or low:find("chest") or low:find("crate") then
            caps.rewards += 2
        end
        if low:find("disaster") or low:find("tsunami") or low:find("meteor") or low:find("acid") or low:find("survival") then
            scores.Disaster += 2
            caps.objectives += 1
        end
        if low:find("murder") or low:find("sheriff") or low:find("imposter") or low:find("role") or low:find("knife") then
            scores.Deduction += 2
            caps.combat += 1
            caps.objectives += 1
        end
        if low:find("sword") or low:find("katana") or low:find("axe") or low:find("dagger") or low:find("combat") or low:find("arena") or low:find("battleground") or low:find("boss") or low:find("dungeon") or low:find("mob") then
            scores.Combat += 2
            caps.combat += 2
        end
        if low:find("gun") or low:find("rifle") or low:find("pistol") or low:find("shotgun") or low:find("sniper") or low:find("bullet") or low:find("ammo") then
            scores.Shooter += 2
            caps.combat += 2
        end
        if low:find("wand") or low:find("staff") or low:find("magic") or low:find("spell") or low:find("quest") or low:find("mana") or low:find("rpg") then
            scores.MagicRPG += 2
            caps.combat += 1
            caps.craft += 1
        end
        if low:find("anomaly") or low:find("entity") or low:find("monster") or low:find("generator") or low:find("flashlight") or low:find("horror") or low:find("key") or low:find("medkit") or low:find("escape") then
            scores.Horror += 2
            caps.objectives += 2
        end
        if low:find("checkpoint") or low:find("stage") or low:find("obby") or low:find("killbrick") then
            scores.Obby += 2
        end

        -- Collect safe game action RemoteEvents for Auto Detected Remotes
        if inst and inst:IsA("RemoteEvent") and not seenRemote[inst] then
            if low:find("buy") or low:find("sell") or low:find("bake") or low:find("cook")
                or low:find("recipe") or low:find("farm") or low:find("harvest") or low:find("plant")
                or low:find("craft") or low:find("upgrade") or low:find("collect") or low:find("claim")
                or low:find("serve") or low:find("fish") or low:find("mine") or low:find("chop")
                or low:find("reward") or low:find("spin") or low:find("rebirth") or low:find("shop") then
                seenRemote[inst] = true
                table.insert(foundRemotes, { remote = inst, name = raw })
            end
        end
    end

    inspectName(GameProfile.name, nil)

    -- Scan ReplicatedStorage
    local scannedCount = 0
    for _, inst in ipairs(ReplicatedStorage:GetDescendants()) do
        scannedCount += 1
        if scannedCount > 450 then break end
        if inst:IsA("RemoteEvent") or inst:IsA("Folder") or inst:IsA("Model") then
            inspectName(inst.Name, inst)
        end
    end

    -- Scan Workspace Prompts & Key Objects
    local wsCount = 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        wsCount += 1
        if wsCount > 550 then break end
        if inst:IsA("ProximityPrompt") then
            local pTxt = ((inst.ObjectText ~= "" and inst.ObjectText or inst.ActionText) ~= "" and (inst.ObjectText .. " " .. inst.ActionText) or inst.Parent.Name)
            inspectName(pTxt, nil)
        elseif inst:IsA("Model") or inst:IsA("Folder") then
            inspectName(inst.Name, nil)
        end
    end

    -- Scan LocalPlayer Tools & Active Player Tools
    local myChar = LocalPlayer.Character
    local myBp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if myBp then
        for _, t in ipairs(myBp:GetChildren()) do
            if t:IsA("Tool") then inspectName(t.Name, nil) end
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then
            local t = p.Character:FindFirstChildOfClass("Tool")
            if t then inspectName(t.Name, nil) end
        end
    end

    local bestScore, bestGenre = 0, "Universal Sandbox"
    local genreLabels = {
        Cooking = "Cooking / Bakery / Restaurant",
        TycoonSim = "Tycoon / Shop & Economy Sim",
        Farming = "Farming / Mining / Resource Sim",
        Disaster = "Disaster Survival",
        Deduction = "Social Deduction / MM2",
        Combat = "PvP Melee / Battlegrounds",
        Shooter = "Shooter / Guns & Projectiles",
        MagicRPG = "Fantasy / Wand & RPG",
        Horror = "Survival / Horror / Escape",
        Obby = "Obby / Platformer",
    }
    for k, v in pairs(scores) do
        if v > bestScore then
            bestScore = v
            bestGenre = genreLabels[k]
        end
    end
    GameProfile.genre = bestGenre
    GameProfile.tailorMode = (bestScore > 0 or #foundRemotes > 0)
    GameProfile.scannedRemotes = foundRemotes
    gadgets.tailorRemoteList = foundRemotes

    -- Build adaptive keyword table for Auto Loot Anything & Tailor-Made Auto Loops
    gadgets.adaptiveKeywords = gadgets.adaptiveKeywords or {}
    table.clear(gadgets.adaptiveKeywords)
    for kw in pairs(adaptiveSet) do
        if kw ~= "survival" and kw ~= "role" and kw ~= "stage" and kw ~= "arena" then
            table.insert(gadgets.adaptiveKeywords, kw)
        end
    end

    -- Dynamically build the Tailor-Made Function List for THIS detected game!
    local features = {}
    local function addFeat(key, stateKey, title, subtitle, icon, keywords, scoreVal)
        if scoreVal > 0 or bestGenre:lower():find(keywords.genreHint or "___never___") then
            table.insert(features, {
                key = key,
                stateKey = stateKey,
                title = title,
                subtitle = subtitle,
                icon = icon,
                keywords = keywords.list,
                remotePatterns = keywords.remotes or {},
            })
        end
    end

    addFeat("buy", "autoBuy", "Auto Buy", "Auto-trigger shop buys & store items.", "loot", {
        genreHint = "tycoon",
        list = { "buy", "shop", "store", "purchase", "merchant", "market", "upgrade" },
        remotes = { "buy", "purchase", "shop", "store", "upgrade" },
    }, caps.buy)
    addFeat("sell", "autoSell", "Auto Sell", "Auto-sell inventory at sell pads/NPCs.", "loot", {
        genreHint = "tycoon",
        list = { "sell", "sellpad", "sellring", "sellall", "cashier", "merchant" },
        remotes = { "sell" },
    }, caps.sell)
    addFeat("bake", "autoBake", "Auto Bake", "Auto-bake ovens, dough, cakes & bread.", "tailor", {
        genreHint = "bakery",
        list = { "bake", "oven", "bakery", "dough", "bread", "cake", "pizza", "cookie", "pastry" },
        remotes = { "bake", "oven", "dough", "cake", "pizza" },
    }, caps.bake)
    addFeat("cook", "autoCook", "Auto Cook", "Auto-cook dishes on stoves & grills.", "tailor", {
        genreHint = "cook",
        list = { "cook", "stove", "grill", "kitchen", "pot", "pan", "chef", "food", "dish" },
        remotes = { "cook", "stove", "grill", "kitchen", "prepare" },
    }, caps.cook)
    addFeat("recipes", "autoLearnRecipes", "Auto Learn New Recipes", "Auto-unlock & learn new game recipes.", "tailor", {
        genreHint = "cook",
        list = { "recipe", "cookbook", "learn", "unlock", "menu", "book" },
        remotes = { "recipe", "learn", "unlock" },
    }, caps.recipes)
    addFeat("serve", "autoServe", "Auto Serve / Collect Tips", "Auto-serve customer orders & tips.", "player", {
        genreHint = "restaurant",
        list = { "serve", "customer", "order", "table", "tip", "counter" },
        remotes = { "serve", "order", "tip" },
    }, caps.serve)
    addFeat("ingredients", "autoGatherIngredients", "Auto Gather Ingredients", "Auto-collect flour, crops, milk & items.", "loot", {
        genreHint = "cook",
        list = { "ingredient", "flour", "egg", "milk", "sugar", "berry", "fruit", "wheat", "apple" },
        remotes = { "gather", "collect", "ingredient" },
    }, caps.ingredients)
    addFeat("farm", "autoFarm", "Auto Farm (Plant & Harvest)", "Auto-plant, water & harvest crops.", "leaf", {
        genreHint = "farm",
        list = { "farm", "crop", "plant", "harvest", "seed", "soil", "plot", "water" },
        remotes = { "farm", "plant", "harvest", "water", "seed" },
    }, caps.farm)
    addFeat("craft", "autoCraftUpgrade", "Auto Craft / Upgrade", "Auto-craft items, upgrades & rebirths.", "settings", {
        genreHint = "rpg",
        list = { "craft", "upgrade", "forge", "anvil", "rebirth", "enchant", "brew" },
        remotes = { "craft", "upgrade", "rebirth", "forge", "enchant" },
    }, caps.craft)
    addFeat("tycoon", "autoTycoonCash", "Auto Collect Cash / Droppers", "Auto-collect tycoon cash & droppers.", "loot", {
        genreHint = "tycoon",
        list = { "cash", "dropper", "collector", "tycoon", "button", "money" },
        remotes = { "collect", "cash", "dropper" },
    }, caps.tycoon)
    addFeat("fish", "autoFish", "Auto Fish", "Auto-cast, bite & reel fishing spots.", "loot", {
        genreHint = "fish",
        list = { "fish", "fishing", "rod", "bobber", "pond", "reel" },
        remotes = { "fish", "cast", "reel" },
    }, caps.fish)
    addFeat("mine", "autoMine", "Auto Mine Ores", "Auto-mine stones, ores & crystals.", "combat", {
        genreHint = "mine",
        list = { "mine", "ore", "stone", "rock", "crystal", "gem" },
        remotes = { "mine", "dig" },
    }, caps.mine)
    addFeat("chop", "autoChop", "Auto Chop Trees", "Auto-chop wood & lumber nodes.", "combat", {
        genreHint = "wood",
        list = { "tree", "wood", "log", "chop", "lumber" },
        remotes = { "chop", "cut", "wood" },
    }, caps.chop)
    addFeat("combat", "autoFarmMobs", "Auto Farm NPCs / Bosses", "Auto-target mobs/bosses & swing gear.", "combat", {
        genreHint = "combat",
        list = { "boss", "mob", "enemy", "monster", "npc", "raid", "dungeon" },
        remotes = { "attack", "hit", "skill", "quest" },
    }, caps.combat)
    addFeat("objectives", "autoGrabObjectives", "Auto Grab Keys / Objectives", "Auto-grab keys, medkits & escape items.", "shield", {
        genreHint = "horror",
        list = { "key", "medkit", "generator", "fuse", "door", "escape", "exit" },
        remotes = { "escape", "objective", "interact" },
    }, caps.objectives)
    addFeat("rewards", "autoClaimRewards", "Auto Claim Rewards / Gifts", "Auto-claim daily rewards, spins & chests.", "loot", {
        genreHint = "simulator",
        list = { "reward", "daily", "gift", "spin", "claim", "chest", "crate", "present" },
        remotes = { "claim", "reward", "daily", "spin", "gift" },
    }, caps.rewards)

    -- Always include Auto Run Detected Game Remotes if safe action remotes were found in this game
    if #foundRemotes > 0 then
        table.insert(features, {
            key = "remotes",
            stateKey = "autoDetectedRemotes",
            title = "Auto Game Actions (" .. tostring(#foundRemotes) .. " Remotes)",
            subtitle = "Auto-trigger detected game action remotes.",
            icon = "bolt",
            keywords = {},
            remotePatterns = {},
        })
    end

    -- Fallback so every detected game always gets at least 3 useful starter Tailor-Made functions
    if #features == 0 then
        table.insert(features, {
            key = "buy", stateKey = "autoBuy", title = "Auto Buy / Interact",
            subtitle = "Auto-trigger shop & upgrade prompts in this game.", icon = "loot",
            keywords = { "buy", "shop", "upgrade", "store" }, remotePatterns = { "buy", "shop" },
        })
        table.insert(features, {
            key = "farm", stateKey = "autoFarm", title = "Auto Farm / Collect",
            subtitle = "Auto-collect coins, cash & farm pickups.", icon = "leaf",
            keywords = { "coin", "cash", "gem", "drop", "chest", "loot" }, remotePatterns = { "collect" },
        })
        table.insert(features, {
            key = "rewards", stateKey = "autoClaimRewards", title = "Auto Claim Rewards",
            subtitle = "Auto-claim chests, daily gifts & spins.", icon = "tailor",
            keywords = { "reward", "daily", "gift", "chest", "spin", "claim" }, remotePatterns = { "claim", "reward" },
        })
    end

    gadgets.tailorFeatures = features
    GameProfile.detectedFeatureCount = #features

    GameProfile.adaptations = {
        "Mode: Tailor-Made Universal (" .. tostring(#features) .. " tailored functions ready)",
        "Hitbox Weapon Fusion: " .. (
            bestGenre:find("Shooter") and "Guns/Bullets + Melee"
            or bestGenre:find("Fantasy") and "Wands/Bolts + Melee"
            or bestGenre:find("PvP") and "Swords/Knives/Axes + Projectiles"
            or "All Weapons (Gun/Wand/Knife/Axe/Sword)"
        ),
        "Auto Loot Anything: Adaptive Prompts + Dropped Gear + Coins/Gems",
        "Teams: " .. (GameProfile.teamsActive and "Active Teams Detected" or "Free-For-All / Role Mode"),
    }

    -- Trigger live UI transition from Universal -> Tailor-Made (while still Universal!)
    if ui.refreshHeaderMode then pcall(ui.refreshHeaderMode) end
    if ui.rebuildTailorPage then pcall(ui.rebuildTailorPage) end

    local summaryText = "Detected Game: " .. GameProfile.name .. " (ID: " .. tostring(GameProfile.placeId) .. ")\n"
        .. "Mode: Tailor-Made Universal\n"
        .. "Detected Genre: " .. GameProfile.genre .. "\n"
        .. "Tailored Functions: " .. tostring(#features) .. " ready in Tailor tab\n"
        .. "Team Mode: " .. (GameProfile.teamsActive and "Teams Active (Teammate/Enemy detection ON)" or "No Active Teams (Role/FFA detection)")
    if ui.gameInfoLabel and ui.gameInfoLabel.Parent then
        ui.gameInfoLabel.Text = summaryText
    end
    if ui.scannerGame and ui.scannerGame.Parent then
        ui.scannerGame.Text = "Game: " .. GameProfile.name .. "\nType: " .. GameProfile.genre
    end
end
task.spawn(detectGameAndAdapt)

-- Root ScreenGui (IgnoreGuiInset = true aligns 1:1 with WorldToViewportPoint)
ui.gui = make("ScreenGui", {
    Name = "QuiScriptUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

-- ESP Overlay layer (behind menus, unaffected by menu UIScale)
ui.espOverlay = make("Frame", {
    Name = "ESPOverlay",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 1,
}, ui.gui)

-- Camera FOV circle overlay
ui.fovCircle = make("Frame", {
    Name = "FOVCircle",
    Size = UDim2.fromOffset(state.camFovRadius * 2, state.camFovRadius * 2),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 2,
}, ui.gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.fovCircle)
ui.fovStroke = stroke(ui.fovCircle, accent, 1.5, 0.15)

-- Toast Notification Holder (top-right stacked notifications, clear of mobile jump button)
ui.toastHolder = make("Frame", {
    Name = "ToastHolder",
    Size = UDim2.fromOffset(280, 220),
    Position = UDim2.new(1, -296, 0, 14),
    BackgroundTransparency = 1,
    ZIndex = 25,
}, ui.gui)
make("UIListLayout", {
    Padding = UDim.new(0, 6),
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, ui.toastHolder)

local function showToast(title, message, duration)
    if not ui.toastHolder or not ui.toastHolder.Parent then return end
    local card = make("Frame", {
        Size = UDim2.fromOffset(270, 52),
        BackgroundColor3 = DEEP,
        BackgroundTransparency = 0.06,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 26,
    }, ui.toastHolder)
    corner(card, 12)
    local st = stroke(card, accent, 1.6, 0)
    label(card, title, UDim2.new(1, -16, 0, 20), UDim2.fromOffset(10, 5), 13, accent, true)
    local msg = label(card, message, UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 25), 12, WHITE, false)
    msg.TextWrapped = true
    task.spawn(function()
        task.wait(duration or 4)
        for step = 1, 10 do
            if not card.Parent then return end
            card.BackgroundTransparency = 0.06 + (step / 10) * 0.94
            st.Transparency = step / 10
            msg.TextTransparency = step / 10
            task.wait(0.03)
        end
        if card and card.Parent then card:Destroy() end
    end)
end

-- Outer Subtle Crimson Glow Frame + Obsidian Main Window (matches QuiScript design)
ui.windowGlow = make("Frame", {
    Name = "WindowGlow",
    Size = UDim2.fromOffset(698, 488),
    Position = UDim2.new(0.5, -349, 0.5, -244),
    BackgroundColor3 = accent,
    BackgroundTransparency = 0.88,
    BorderSizePixel = 0,
    ZIndex = 4,
}, ui.gui)
corner(ui.windowGlow, 20)
ui.glowStroke = stroke(ui.windowGlow, accent, 3, 0.6)

ui.main = make("Frame", {
    Name = "MainWindow",
    Size = UDim2.fromOffset(690, 480),
    Position = UDim2.new(0.5, -345, 0.5, -240),
    BackgroundColor3 = DEEP,
    BackgroundTransparency = transparency,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 5,
}, ui.gui)
corner(ui.main, 18)
ui.mainStroke = stroke(ui.main, accent, 2.2, 0)

-- Keep WindowGlow synced whenever MainWindow moves, resizes, or toggles visibility
ui.main:GetPropertyChangedSignal("Position"):Connect(function()
    if ui.windowGlow then ui.windowGlow.Position = UDim2.new(ui.main.Position.X.Scale, ui.main.Position.X.Offset - 4, ui.main.Position.Y.Scale, ui.main.Position.Y.Offset - 4) end
end)
ui.main:GetPropertyChangedSignal("Size"):Connect(function()
    if ui.windowGlow then ui.windowGlow.Size = UDim2.new(ui.main.Size.X.Scale, ui.main.Size.X.Offset + 8, ui.main.Size.Y.Scale, ui.main.Size.Y.Offset + 8) end
end)
ui.main:GetPropertyChangedSignal("Visible"):Connect(function()
    if ui.windowGlow then ui.windowGlow.Visible = ui.main.Visible end
end)

-- Responsive scale ONLY on MainWindow (scales glow cleanly too)
local glowScale = make("UIScale", { Scale = 1 }, ui.windowGlow)
local scale = make("UIScale", { Scale = 1 }, ui.main)
local function updateScale()
    local cam = getCamera()
    if not cam then return end
    local v = cam.ViewportSize
    if v.X > 0 and v.Y > 0 then
        local s = math.clamp(math.min(v.X / 820, v.Y / 590), 0.58, 1)
        scale.Scale = s
        glowScale.Scale = s
    end
end
updateScale()
local lastCamRef = getCamera()
track(RunService.Heartbeat:Connect(function()
    local cam = getCamera()
    if cam ~= lastCamRef then
        lastCamRef = cam
        updateScale()
    end
end))

-- Pure Luau Geometric Icon Renderer (razor-sharp vector-style icons with zero external asset dependencies)
local function drawIcon(parent, kind, color, size)
    local sz = size or 20
    local col = color or accent
    local holder = make("Frame", {
        Name = "Icon_" .. tostring(kind),
        Size = UDim2.fromOffset(sz, sz),
        BackgroundTransparency = 1,
    }, parent)
    local paint = {}

    if kind == "qlogo" then
        local ring = make("Frame", {
            Size = UDim2.fromOffset(sz - 6, sz - 6),
            Position = UDim2.fromOffset(2, 2),
            BackgroundTransparency = 1,
        }, holder)
        corner(ring, math.floor((sz - 6) * 0.34))
        local rs = make("UIStroke", { Color = col, Thickness = math.max(3, math.floor(sz * 0.14)), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
        local tail = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.42), math.max(3, math.floor(sz * 0.14))),
            Position = UDim2.fromOffset(math.floor(sz * 0.52), math.floor(sz * 0.68)),
            Rotation = 42,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(tail, 2)
        table.insert(paint, rs); table.insert(paint, tail)
    elseif kind == "home" then
        local roof = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.58), math.floor(sz * 0.58)),
            Position = UDim2.new(0.5, 0, 0.36, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = 45,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(roof, 2)
        local base = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.62), math.floor(sz * 0.44)),
            Position = UDim2.new(0.5, 0, 0.72, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(base, 2)
        local door = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.18), math.floor(sz * 0.24)),
            Position = UDim2.new(0.5, 0, 0.82, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = DEEP,
            BorderSizePixel = 0,
        }, holder)
        corner(door, 1)
        table.insert(paint, roof); table.insert(paint, base)
    elseif kind == "player" then
        local head = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.36), math.floor(sz * 0.36)),
            Position = UDim2.new(0.5, 0, 0.3, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(head, 99)
        local body = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.38)),
            Position = UDim2.new(0.5, 0, 0.78, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(body, 99)
        table.insert(paint, head); table.insert(paint, body)
    elseif kind == "movement" then
        local vBar = make("Frame", {
            Size = UDim2.fromOffset(3, math.floor(sz * 0.76)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(vBar, 2)
        local hBar = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.76), 3),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(hBar, 2)
        local dot = make("Frame", {
            Size = UDim2.fromOffset(6, 6),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(dot, 99)
        table.insert(paint, vBar); table.insert(paint, hBar); table.insert(paint, dot)
    elseif kind == "combat" then
        local b1 = make("Frame", {
            Size = UDim2.fromOffset(3, math.floor(sz * 0.82)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = 45,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(b1, 2)
        local b2 = make("Frame", {
            Size = UDim2.fromOffset(3, math.floor(sz * 0.82)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = -45,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(b2, 2)
        table.insert(paint, b1); table.insert(paint, b2)
    elseif kind == "visual" then
        local outer = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.82), math.floor(sz * 0.54)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
        }, holder)
        corner(outer, 99)
        local st = make("UIStroke", { Color = col, Thickness = 2.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, outer)
        local pupil = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.26), math.floor(sz * 0.26)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(pupil, 99)
        table.insert(paint, st); table.insert(paint, pupil)
    elseif kind == "tailor" then
        local d1 = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.54), math.floor(sz * 0.54)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = 45,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(d1, 3)
        local core = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.22), math.floor(sz * 0.22)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = DEEP,
            BorderSizePixel = 0,
        }, holder)
        corner(core, 99)
        table.insert(paint, d1)
    elseif kind == "chat" then
        local bubble = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.8), math.floor(sz * 0.6)),
            Position = UDim2.new(0.5, 0, 0.44, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
        }, holder)
        corner(bubble, 5)
        local st = make("UIStroke", { Color = col, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bubble)
        local tail = make("Frame", {
            Size = UDim2.fromOffset(6, 6),
            Position = UDim2.new(0.24, 0, 0.78, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = 45,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        table.insert(paint, st); table.insert(paint, tail)
    elseif kind == "settings" then
        for idx, yPos in ipairs({ 0.24, 0.5, 0.76 }) do
            local bar = make("Frame", {
                Size = UDim2.fromOffset(math.floor(sz * 0.8), 2),
                Position = UDim2.new(0.5, 0, yPos, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = col,
                BorderSizePixel = 0,
            }, holder)
            local knobX = (idx == 2) and 0.66 or ((idx == 1) and 0.34 or 0.52)
            local knob = make("Frame", {
                Size = UDim2.fromOffset(5, 5),
                Position = UDim2.fromScale(knobX, yPos),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = col,
                BorderSizePixel = 0,
            }, holder)
            corner(knob, 99)
            table.insert(paint, bar); table.insert(paint, knob)
        end
    elseif kind == "about" then
        local ring = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.8), math.floor(sz * 0.8)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
        }, holder)
        corner(ring, 99)
        local st = make("UIStroke", { Color = col, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
        local glyph = label(holder, "i", UDim2.fromScale(1, 1), UDim2.new(), math.floor(sz * 0.54), col, true)
        glyph.TextXAlignment = Enum.TextXAlignment.Center
        table.insert(paint, st); table.insert(paint, glyph)
    elseif kind == "crown" then
        local base = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.82), math.floor(sz * 0.24)),
            Position = UDim2.new(0.5, 0, 0.78, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(base, 2)
        local mid = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.26), math.floor(sz * 0.48)),
            Position = UDim2.new(0.5, 0, 0.44, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(mid, 2)
        local lPeak = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.22), math.floor(sz * 0.36)),
            Position = UDim2.new(0.24, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = -22,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(lPeak, 2)
        local rPeak = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.22), math.floor(sz * 0.36)),
            Position = UDim2.new(0.76, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = 22,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(rPeak, 2)
        table.insert(paint, base); table.insert(paint, mid); table.insert(paint, lPeak); table.insert(paint, rPeak)
    elseif kind == "check" then
        local bg = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.9), math.floor(sz * 0.9)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(bg, 99)
        local ck = label(holder, "✓", UDim2.fromScale(1, 1), UDim2.new(), math.floor(sz * 0.55), WHITE, true)
        ck.TextXAlignment = Enum.TextXAlignment.Center
        table.insert(paint, bg)
    elseif kind == "bolt" then
        local glyph = label(holder, "⚡", UDim2.fromScale(1, 1), UDim2.new(), math.floor(sz * 0.72), col, true)
        glyph.TextXAlignment = Enum.TextXAlignment.Center
        table.insert(paint, glyph)
    elseif kind == "arrowup" then
        local glyph = label(holder, "↑", UDim2.fromScale(1, 1), UDim2.new(), math.floor(sz * 0.88), col, true)
        glyph.TextXAlignment = Enum.TextXAlignment.Center
        table.insert(paint, glyph)
    elseif kind == "wing" then
        local glyph = label(holder, "➤", UDim2.fromScale(1, 1), UDim2.new(), math.floor(sz * 0.72), col, true)
        glyph.Rotation = -25
        glyph.TextXAlignment = Enum.TextXAlignment.Center
        table.insert(paint, glyph)
    elseif kind == "run" then
        local glyph = label(holder, "»", UDim2.fromScale(1, 1), UDim2.new(), math.floor(sz * 0.82), col, true)
        glyph.TextXAlignment = Enum.TextXAlignment.Center
        table.insert(paint, glyph)
    elseif kind == "wall" then
        local b1 = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.8), math.floor(sz * 0.24)),
            Position = UDim2.new(0.5, 0, 0.24, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(b1, 2)
        local b2 = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.8), math.floor(sz * 0.24)),
            Position = UDim2.new(0.5, 0, 0.54, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(b2, 2)
        local b3 = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.8), math.floor(sz * 0.22)),
            Position = UDim2.new(0.5, 0, 0.82, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(b3, 2)
        table.insert(paint, b1); table.insert(paint, b2); table.insert(paint, b3)
    elseif kind == "shield" then
        local sh = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.68), math.floor(sz * 0.76)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
        }, holder)
        corner(sh, 6)
        local st = make("UIStroke", { Color = col, Thickness = 2.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sh)
        table.insert(paint, st)
    elseif kind == "click" then
        local ring = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.72)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
        }, holder)
        corner(ring, 99)
        local st = make("UIStroke", { Color = col, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
        local dot = make("Frame", {
            Size = UDim2.fromOffset(4, 4),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(dot, 99)
        table.insert(paint, st); table.insert(paint, dot)
    else
        local d = make("Frame", {
            Size = UDim2.fromOffset(math.floor(sz * 0.58), math.floor(sz * 0.58)),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = 45,
            BackgroundColor3 = col,
            BorderSizePixel = 0,
        }, holder)
        corner(d, 3)
        table.insert(paint, d)
    end

    holder:SetAttribute("IconPaintable", true)
    return holder, paint
end

-- Header Bar (64px)
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 64),
    BackgroundColor3 = DEEP,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
}, ui.main)

local qEmblem = make("Frame", {
    Size = UDim2.fromOffset(42, 42),
    Position = UDim2.fromOffset(16, 11),
    BackgroundColor3 = PANEL,
    BackgroundTransparency = 0.2,
    BorderSizePixel = 0,
}, header)
corner(qEmblem, 11)
local qIcon = drawIcon(qEmblem, "qlogo", logoColor, 36)
qIcon.Position = UDim2.fromOffset(3, 3)

label(header, "QuiScript", UDim2.fromOffset(150, 32), UDim2.fromOffset(68, 8), 26, WHITE, true)

-- Dynamic Mode Badge (switches Universal -> Tailor-Made when game is detected!)
ui.modeBadge = make("Frame", {
    Name = "ModeBadge",
    Size = UDim2.fromOffset(96, 20),
    Position = UDim2.fromOffset(216, 14),
    BackgroundColor3 = accent,
    BackgroundTransparency = 0.82,
    BorderSizePixel = 0,
}, header)
corner(ui.modeBadge, 6)
ui.modeBadgeStroke = stroke(ui.modeBadge, accent, 1.2, 0.15)
ui.modeBadgeText = label(ui.modeBadge, "UNIVERSAL", UDim2.fromScale(1, 1), UDim2.new(), 10, accent, true)
ui.modeBadgeText.TextXAlignment = Enum.TextXAlignment.Center

ui.headerSubtitle = label(header, "Build. Execute. Dominate.", UDim2.fromOffset(360, 20), UDim2.fromOffset(69, 37), 13, MUTED, false)

local function setMinimized(value)
    minimized = value
    ui.main.Size = UDim2.fromOffset(690, value and 64 or 480)
    ui.content.Visible = not value
    ui.tabBar.Visible = not value
    if ui.sidebarFooter then ui.sidebarFooter.Visible = not value end
    if ui.sidebarDivider then ui.sidebarDivider.Visible = not value end
    ui.minimizeButton.Text = value and "+" or "—"
end

local function setOpen(value)
    mainOpen = value
    ui.main.Visible = value
end

ui.minimizeButton = button(header, "—", UDim2.fromOffset(34, 30), UDim2.new(1, -88, 0, 17), function()
    setMinimized(not minimized)
end, false, 16)
button(header, "×", UDim2.fromOffset(34, 30), UDim2.new(1, -46, 0, 17), function()
    setOpen(false)
end, false, 16)

-- Crisp Header Bottom Divider
make("Frame", {
    Size = UDim2.new(1, 0, 0, 1),
    Position = UDim2.fromOffset(0, 64),
    BackgroundColor3 = BORDER,
    BorderSizePixel = 0,
}, ui.main)

-- Dragging helper (supports optional movedChanged callback for click-vs-drag)
local function makeDraggable(handle, targetFrame, movedChanged)
    local dragging, dragStart, startPos, moved = false, nil, nil, false
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = targetFrame.Position
            if movedChanged then movedChanged(false) end
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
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
makeDraggable(header, ui.main)

-- Left Sidebar Navigation (matches QuiScript dark sidebar + glowing crimson active tab + Crown footer)
ui.tabBar = make("ScrollingFrame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 166, 1, -126),
    Position = UDim2.fromOffset(0, 65),
    BackgroundColor3 = DEEP,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = accent,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, ui.main)
make("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
}, ui.tabBar)
make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, ui.tabBar)

-- Vertical Sidebar Divider Line
make("Frame", {
    Size = UDim2.new(0, 1, 1, -64),
    Position = UDim2.fromOffset(166, 64),
    BackgroundColor3 = BORDER,
    BorderSizePixel = 0,
}, ui.main)

-- Bottom Sidebar Crown Footer
ui.sidebarFooter = make("Frame", {
    Name = "SidebarFooter",
    Size = UDim2.new(0, 166, 0, 61),
    Position = UDim2.new(0, 0, 1, -61),
    BackgroundColor3 = DEEP,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
}, ui.main)
make("Frame", {
    Size = UDim2.new(1, -16, 0, 1),
    Position = UDim2.fromOffset(8, 0),
    BackgroundColor3 = BORDER,
    BorderSizePixel = 0,
}, ui.sidebarFooter)
local crownWrap = make("Frame", {
    Size = UDim2.fromOffset(26, 26),
    Position = UDim2.fromOffset(14, 19),
    BackgroundTransparency = 1,
}, ui.sidebarFooter)
drawIcon(crownWrap, "crown", accent, 22)
label(ui.sidebarFooter, "QuiScript v8.0", UDim2.fromOffset(116, 18), UDim2.fromOffset(44, 13), 12, WHITE, true)
ui.sidebarFooterSub = label(ui.sidebarFooter, "Tailor-Made Universal", UDim2.fromOffset(116, 16), UDim2.fromOffset(44, 30), 10, MUTED, false)

-- Right Content Container
ui.content = make("Frame", {
    Name = "ContentArea",
    Size = UDim2.new(1, -178, 1, -76),
    Position = UDim2.fromOffset(172, 70),
    BackgroundTransparency = 1,
}, ui.main)

local tabDefs = {
    { name = "Home",     icon = "home" },
    { name = "Player",   icon = "player" },
    { name = "Movement", icon = "movement" },
    { name = "Combat",   icon = "combat" },
    { name = "Visual",   icon = "visual" },
    { name = "Tailor",   icon = "tailor" },
    { name = "Chat",     icon = "chat" },
    { name = "Settings", icon = "settings" },
    { name = "About",    icon = "about" },
}

local function showTab(name)
    for n, page in pairs(ui.pages) do
        page.Visible = (n == name)
    end
    for n, btn in pairs(ui.tabButtons) do
        local active = (n == name)
        btn.BackgroundColor3 = active and accent or DEEP
        btn.BackgroundTransparency = active and 0.84 or 1
        local grad = btn:FindFirstChildOfClass("UIGradient")
        if grad then grad.Enabled = active end
        local ind = ui.tabIndicators[n]
        if ind then ind.Visible = active end
        local txt = btn:FindFirstChildOfClass("TextLabel")
        if txt then
            txt.TextColor3 = active and WHITE or MUTED
            txt.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
        end
        local ic = btn:FindFirstChild("Icon_" .. (btn:GetAttribute("IconKind") or ""), true)
        if ic then
            for _, child in ipairs(ic:GetDescendants()) do
                if child:IsA("Frame") and child.Name ~= "IconBox" then
                    child.BackgroundColor3 = active and accent or MUTED
                elseif child:IsA("UIStroke") then
                    child.Color = active and accent or MUTED
                elseif child:IsA("TextLabel") then
                    child.TextColor3 = active and accent or MUTED
                end
            end
        end
    end
end
ui.showTab = showTab

for index, def in ipairs(tabDefs) do
    local name = def.name
    local tabBtn = make("TextButton", {
        Name = "Tab_" .. name,
        Size = UDim2.new(1, 0, 0, 35),
        BackgroundColor3 = DEEP,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = index,
    }, ui.tabBar)
    corner(tabBtn, 9)
    tabBtn:SetAttribute("IconKind", def.icon)
    local grad = make("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, accent),
            ColorSequenceKeypoint.new(1, DEEP),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.25),
            NumberSequenceKeypoint.new(1, 0.92),
        }),
        Enabled = (name == "Home"),
    }, tabBtn)
    local ind = make("Frame", {
        Name = "Indicator",
        Size = UDim2.fromOffset(3, 22),
        Position = UDim2.fromOffset(0, 6),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        Visible = (name == "Home"),
    }, tabBtn)
    corner(ind, 2)
    ui.tabIndicators[name] = ind

    local icWrap = make("Frame", {
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.fromOffset(12, 8),
        BackgroundTransparency = 1,
    }, tabBtn)
    drawIcon(icWrap, def.icon, name == "Home" and accent or MUTED, 18)
    label(tabBtn, name, UDim2.new(1, -42, 1, 0), UDim2.fromOffset(40, 0), 13, name == "Home" and WHITE or MUTED, name == "Home")

    tabBtn.MouseButton1Click:Connect(function()
        showTab(name)
    end)
    ui.tabButtons[name] = tabBtn

    local page = make("ScrollingFrame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = (name == "Home"),
    }, ui.content)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 4),
        PaddingRight = UDim.new(0, 8),
    }, page)
    make("UIListLayout", {
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    ui.pages[name] = page
end
ui.pages.Main = ui.pages.Home

-- Live UI Mode Transition: Universal -> Tailor-Made (still 100% Universal!)
ui.refreshHeaderMode = function()
    local shortName = GameProfile.name
    if #shortName > 26 then shortName = shortName:sub(1, 25) .. "…" end
    if ui.modeBadgeText then
        ui.modeBadgeText.Text = GameProfile.tailorMode and "TAILOR-MADE" or "UNIVERSAL"
    end
    if ui.headerSubtitle then
        ui.headerSubtitle.Text = GameProfile.tailorMode
            and ("Tailor-Made: " .. shortName .. "  •  " .. GameProfile.genre)
            or ("Build. Execute. Dominate.  •  " .. shortName)
    end
    if ui.sidebarFooterSub then
        ui.sidebarFooterSub.Text = GameProfile.tailorMode and ("Tailor: " .. shortName) or "Tailor-Made Universal"
    end
    if ui.homeStatusTitle then
        ui.homeStatusTitle.Text = GameProfile.tailorMode and ("Tailor-Made Ready: " .. shortName) or "Ready to execute!"
    end
    if ui.homeStatusSub then
        ui.homeStatusSub.Text = GameProfile.tailorMode
            and (tostring(GameProfile.detectedFeatureCount) .. " tailored game functions active  •  Universal features unlocked.")
            or "Enjoy using QuiScript."
    end
end
ui.refreshHeaderMode()

-- Sleek Modern Crimson Pill Toggle Switch (matches mockup toggle!)
local function pillToggle(parent, initialState, callback)
    local isOn = initialState == true
    local control = {}
    local trackBtn = make("TextButton", {
        Size = UDim2.fromOffset(48, 24),
        Position = UDim2.new(1, -56, 0.5, -12),
        BackgroundColor3 = isOn and accent or Color3.fromRGB(43, 43, 51),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, parent)
    corner(trackBtn, 12)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(18, 18),
        Position = isOn and UDim2.new(1, -21, 0.5, -9) or UDim2.fromOffset(3, 3),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, trackBtn)
    corner(knob, 9)

    function control.set(val, silent)
        isOn = val == true
        trackBtn.BackgroundColor3 = isOn and accent or Color3.fromRGB(43, 43, 51)
        knob.Position = isOn and UDim2.new(1, -21, 0.5, -9) or UDim2.fromOffset(3, 3)
        if not silent and callback then callback(isOn) end
    end
    function control.get()
        return isOn
    end
    trackBtn.MouseButton1Click:Connect(function()
        control.set(not isOn, false)
    end)
    return control
end

-- Sleek Section Container with optional subtitle (matches mockup "Quick Features / Settings" headers)
local function section(parent, title, subtitle)
    local frame = make("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = PANEL,
        BackgroundTransparency = transparency,
        BorderSizePixel = 0,
    }, parent)
    table.insert(ui.sectionFrames, frame)
    corner(frame, 13)
    stroke(frame, BORDER, 1.2, 0.05)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, frame)
    make("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, frame)

    local titleLbl = label(frame, title, UDim2.new(1, 0, 0, 20), UDim2.new(), 15, WHITE, true)
    titleLbl.LayoutOrder = 0
    if subtitle and subtitle ~= "" then
        local subLbl = label(frame, subtitle, UDim2.new(1, 0, 0, 16), UDim2.new(), 11, MUTED, false)
        subLbl.LayoutOrder = 1
    end

    local body = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 2,
    }, frame)
    make("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, body)
    return body
end

-- 2-Column Card Grid Helper (exact mockup layout for Quick Features & Sliders!)
local function twoColGrid(parent, cellHeight)
    local gridWrap = make("Frame", {
        Size = UDim2.new(1, 0, 0, cellHeight or 58),
        BackgroundTransparency = 1,
        LayoutOrder = 2,
    }, parent)
    local grid = make("UIGridLayout", {
        CellSize = UDim2.new(0.5, -5, 0, cellHeight or 58),
        CellPadding = UDim2.fromOffset(10, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, gridWrap)
    return gridWrap, grid
end

-- Mockup-Exact Quick Feature Card (Icon Box + Title + Subtitle + Crimson Pill Toggle)
local function quickCard(parent, key, iconKind, title, subtitle, callback, initialState)
    local card = make("Frame", {
        BackgroundColor3 = PANEL2,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
    }, parent)
    corner(card, 11)
    stroke(card, BORDER, 1.2, 0.1)

    local iconBox = make("Frame", {
        Name = "IconBox",
        Size = UDim2.fromOffset(38, 38),
        Position = UDim2.fromOffset(10, 10),
        BackgroundColor3 = DEEP,
        BorderSizePixel = 0,
    }, card)
    corner(iconBox, 9)
    stroke(iconBox, BORDER, 1, 0.2)
    local ic = drawIcon(iconBox, iconKind, accent, 20)
    ic.Position = UDim2.fromOffset(9, 9)

    label(card, title, UDim2.new(1, -110, 0, 18), UDim2.fromOffset(58, 9), 13, WHITE, true)
    local sub = label(card, subtitle, UDim2.new(1, -110, 0, 22), UDim2.fromOffset(58, 27), 10, MUTED, false)
    sub.TextWrapped = true

    local ctrl = pillToggle(card, initialState, callback)
    ui.quickCards[key] = ctrl
    return ctrl
end

-- Mockup-Exact Slider + Numeric Box Card (Icon Box + Title + Crimson Slider + Value Input Box)
local function sliderCard(parent, key, iconKind, title, minVal, maxVal, defaultVal, onChange)
    local card = make("Frame", {
        BackgroundColor3 = PANEL2,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
    }, parent)
    corner(card, 11)
    stroke(card, BORDER, 1.2, 0.1)

    local iconBox = make("Frame", {
        Name = "IconBox",
        Size = UDim2.fromOffset(36, 36),
        Position = UDim2.fromOffset(10, 10),
        BackgroundColor3 = DEEP,
        BorderSizePixel = 0,
    }, card)
    corner(iconBox, 9)
    stroke(iconBox, BORDER, 1, 0.2)
    local ic = drawIcon(iconBox, iconKind, accent, 18)
    ic.Position = UDim2.fromOffset(9, 9)

    label(card, title, UDim2.new(1, -110, 0, 18), UDim2.fromOffset(56, 8), 12, WHITE, true)

    local valBox = make("TextBox", {
        Size = UDim2.fromOffset(44, 26),
        Position = UDim2.new(1, -52, 0.5, -13),
        BackgroundColor3 = DEEP,
        TextColor3 = WHITE,
        Text = tostring(defaultVal),
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Center,
    }, card)
    corner(valBox, 7)
    stroke(valBox, BORDER, 1, 0.1)

    local barArea = make("TextButton", {
        Size = UDim2.new(1, -116, 0, 20),
        Position = UDim2.fromOffset(56, 29),
        BackgroundTransparency = 1,
        Text = "",
    }, card)
    local trackBg = make("Frame", {
        Size = UDim2.new(1, 0, 0, 5),
        Position = UDim2.new(0, 0, 0.5, -2.5),
        BackgroundColor3 = Color3.fromRGB(42, 42, 48),
        BorderSizePixel = 0,
    }, barArea)
    corner(trackBg, 3)
    local fill = make("Frame", {
        Size = UDim2.fromScale(math.clamp((defaultVal - minVal) / math.max(1, maxVal - minVal), 0, 1), 1),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
    }, trackBg)
    corner(fill, 3)
    local thumb = make("Frame", {
        Size = UDim2.fromOffset(13, 13),
        Position = UDim2.fromScale(math.clamp((defaultVal - minVal) / math.max(1, maxVal - minVal), 0, 1), 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, trackBg)
    corner(thumb, 9)

    local curVal = defaultVal
    local control = {}
    local function setVal(v, silent)
        curVal = math.clamp(math.floor(v + 0.5), minVal, maxVal)
        local alpha = math.clamp((curVal - minVal) / math.max(1, maxVal - minVal), 0, 1)
        fill.Size = UDim2.fromScale(alpha, 1)
        thumb.Position = UDim2.fromScale(alpha, 0.5)
        valBox.Text = tostring(curVal)
        if not silent and onChange then onChange(curVal) end
    end
    function control.set(v, silent) setVal(v, silent) end
    function control.get() return curVal end

    local sliding = false
    local function updateFromX(px)
        local ap = thumb.AbsolutePosition.X
        local aw = math.max(1, trackBg.AbsoluteSize.X)
        local alpha = math.clamp((px - ap) / aw, 0, 1)
        setVal(minVal + alpha * (maxVal - minVal), false)
    end
    barArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            updateFromX(input.Position.X)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end))
    valBox.FocusLost:Connect(function()
        local n = tonumber(valBox.Text)
        if n then
            setVal(n, false)
        else
            valBox.Text = tostring(curVal)
        end
    end)

    ui.sliderCards[key] = control
    return control
end

local function row(parent, title, height)
    local r = make("Frame", {
        Size = UDim2.new(1, 0, 0, height or 38),
        BackgroundColor3 = PANEL2,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
    }, parent)
    corner(r, 9)
    stroke(r, BORDER, 1, 0.25)
    label(r, title, UDim2.new(0.66, -12, 1, 0), UDim2.fromOffset(12, 0), 13, WHITE, false)
    return r
end

local function toggleRow(parent, title, callback, initialState)
    return pillToggle(row(parent, title), initialState, callback)
end

local function inputRow(parent, title, default, callback)
    local box = make("TextBox", {
        Size = UDim2.fromOffset(96, 26),
        Position = UDim2.new(1, -104, 0.5, -13),
        BackgroundColor3 = DEEP,
        TextColor3 = WHITE,
        Text = tostring(default),
        PlaceholderText = tostring(default),
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Center,
    }, row(parent, title))
    corner(box, 7)
    stroke(box, BORDER, 1.2, 0.05)
    box.FocusLost:Connect(function()
        if callback then callback(box.Text, box) end
    end)
    return box
end

local function wide(parent, text, callback, active)
    return button(parent, text, UDim2.new(1, 0, 0, 34), UDim2.new(), callback, active, 13)
end

-- Character helpers
local function getCharacter() return LocalPlayer.Character end
local function getHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function syncAdminMove(kind, on, value)
    local remote = ReplicatedStorage:FindFirstChild("AdminMove")
    if remote and remote:IsA("RemoteEvent") then
        pcall(function() remote:FireServer(kind, on, value) end)
    end
end

local updatingSpeed, updatingJump = false, false
local noclipOriginal = {}

local function applyMovement()
    local hum = getHumanoid()
    if not hum then return end
    updatingSpeed = true
    local targetSpeed = state.speedOn and state.speed or 16
    if hum.WalkSpeed ~= targetSpeed then hum.WalkSpeed = targetSpeed end
    updatingSpeed = false

    updatingJump = true
    local targetJump = state.jumpOn and state.jump or 50
    hum.UseJumpPower = true
    if hum.JumpPower ~= targetJump then hum.JumpPower = targetJump end
    updatingJump = false
end

-- Infinite Jump + Walk on Wall Jump-Off Detach
track(UserInputService.JumpRequest:Connect(function()
    local hum = getHumanoid()
    local root = getRoot()
    if not hum or hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then return end
    if state.walkOnWall and gadgets.onWall and gadgets.wallNormal and root then
        local n = gadgets.wallNormal
        gadgets.onWall = false
        gadgets.wallNormal = nil
        gadgets.wallMoveVec = Vector3.zero
        gadgets.wallJumpCooldown = os.clock() + 0.35
        hum.AutoRotate = true
        root.AssemblyLinearVelocity = n * 36 + Vector3.new(0, math.max(30, state.jump * 0.72), 0)
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
        return
    end
    if not state.infiniteJump then return end
    hum:ChangeState(Enum.HumanoidStateType.Jumping)
end))

-- Noclip
local function restoreNoclip()
    for part, original in pairs(noclipOriginal) do
        if part and part.Parent then part.CanCollide = original end
    end
    table.clear(noclipOriginal)
end

-- Fly
local function stopFly()
    local hum = getHumanoid()
    local root = getRoot()
    if hum then hum.PlatformStand = false end
    if root then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
end

-- Anti-Fling + Noclip + Movable Fling + Zero-Dash Touch Fling + Debris Shield physics step
local flingActive = false
local touchFlingUntil = 0
local tfActiveThisTick = false
local tfAnchorPos = nil
local tfLastLook = nil
local tfNearbyRoots = {}

local function triggerTouchFlingPulse()
    if state.flingTouch then
        touchFlingUntil = os.clock() + 0.18
    end
end

local function isNamedWaterOrLava(inst, keywords)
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

local WATER_KEYWORDS = { "water", "ocean", "sea", "river", "lake", "pool", "pond", "swim", "puddle", "wave" }
local LAVA_KEYWORDS = { "lava", "magma", "acid", "fire", "burn", "toxic", "molten", "hell" }

local function ensureWalkPlatform(kind, color, transparency, material, sizeVec)
    local p = gadgets.walkPlatforms[kind]
    if not p or not p.Parent then
        p = make("Part", {
            Name = kind == "water" and "QuiWaterPad" or "QuiLavaPad",
            Size = sizeVec,
            Anchored = true,
            CanCollide = false,
            Material = material,
            Color = color,
            Transparency = transparency,
            Position = Vector3.new(0, -5000, 0),
        }, workspace)
        gadgets.walkPlatforms[kind] = p
    end
    return p
end

local function destroyWalkPlatforms()
    for k, p in pairs(gadgets.walkPlatforms) do
        if p and p.Parent then p:Destroy() end
        gadgets.walkPlatforms[k] = nil
    end
end

-- Walk on Wall (Side & Up) raycast probe helper
local function probeSolidWall(origin, dir, dist, char)
    local curOrigin = origin
    local rem = dist
    for _ = 1, 4 do
        if rem <= 0.05 then return nil end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ig = {}
        if char then table.insert(ig, char) end
        params.FilterDescendantsInstances = ig
        local res = workspace:Raycast(curOrigin, dir * rem, params)
        if not res or not res.Instance then return nil end
        local inst = res.Instance
        if inst:IsA("BasePart") and inst.CanCollide and not isPlayerCharacter(inst)
            and inst.Name ~= "QuiSafetyBlock" and inst.Name ~= "QuiWaterPad" and inst.Name ~= "QuiLavaPad"
            and inst.Name ~= "QuiScanBeam" and math.abs(res.Normal.Y) < 0.68 then
            return res
        end
        local step = res.Distance + 0.08
        curOrigin = curOrigin + dir * step
        rem = rem - step
    end
    return nil
end

track(RunService.Stepped:Connect(function()
    local char = getCharacter()
    local hum = getHumanoid()
    local root = getRoot()
    local cam = getCamera()
    local selfSpinFling = state.flingOn or state.flingBusy

    -- Walk on Wall (Side & Up): smooth surface sticking, climbing straight UP, walking SIDEWAYS & diagonal
    if state.walkOnWall and not state.fly and not selfSpinFling and root and hum and hum.Health > 0 and os.clock() >= gadgets.wallJumpCooldown then
        local bestHit, bestDist = nil, 4.4
        local probeOrigin = root.Position
        local lookVec = cam and cam.CFrame.LookVector or root.CFrame.LookVector
        local flatLook = Vector3.new(lookVec.X, 0, lookVec.Z)
        if flatLook.Magnitude < 0.05 then flatLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) end
        flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.new(0, 0, -1)
        local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X).Unit

        local probeDirs = { flatLook, flatRight, -flatRight, -flatLook }
        if gadgets.onWall and gadgets.wallNormal then
            table.insert(probeDirs, 1, -gadgets.wallNormal)
            probeOrigin = root.Position + Vector3.new(0, 0.6, 0)
        end
        for _, dir in ipairs(probeDirs) do
            local hit = probeSolidWall(probeOrigin, dir, bestDist, char)
            if hit and hit.Distance < bestDist then
                bestDist = hit.Distance
                bestHit = hit
            end
        end

        if bestHit then
            local newN = bestHit.Normal.Unit
            gadgets.wallNormal = gadgets.wallNormal and gadgets.wallNormal:Lerp(newN, 0.35).Unit or newN
            gadgets.onWall = true
            hum.AutoRotate = false

            local n = gadgets.wallNormal
            local wallUp = Vector3.new(0, 1, 0) - n * n.Y
            if wallUp.Magnitude < 0.05 then wallUp = root.CFrame.UpVector - n * root.CFrame.UpVector:Dot(n) end
            wallUp = wallUp.Magnitude > 0.01 and wallUp.Unit or Vector3.new(0, 1, 0)

            local camRightFlat = cam and Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z) or flatRight
            if camRightFlat.Magnitude < 0.05 then camRightFlat = flatRight end
            camRightFlat = camRightFlat.Unit
            local camFwdFlat = cam and Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) or flatLook
            if camFwdFlat.Magnitude < 0.05 then camFwdFlat = flatLook end
            camFwdFlat = camFwdFlat.Unit

            local moveInput = hum.MoveDirection
            local forwardAmt = moveInput:Dot(camFwdFlat)
            local sideAmt = moveInput:Dot(camRightFlat)

            local desiredMove = Vector3.zero
            if moveInput.Magnitude > 0.05 then
                -- Forward climbs UP the wall (when Wall Climb Up is enabled), Back walks DOWN, Left/Right walks SIDEWAYS!
                local vertPart = (state.wallClimbUp and forwardAmt > 0.15) and wallUp * forwardAmt
                    or (forwardAmt < -0.15 and -wallUp * math.abs(forwardAmt) or Vector3.zero)
                if not state.wallClimbUp and math.abs(forwardAmt) > 0.15 then
                    local camPitch = cam and cam.CFrame.LookVector or wallUp
                    local projFwd = camPitch - n * camPitch:Dot(n)
                    if projFwd.Magnitude > 0.1 then
                        vertPart = projFwd.Unit * forwardAmt
                    else
                        vertPart = wallUp * forwardAmt
                    end
                end
                local sideProj = camRightFlat - n * camRightFlat:Dot(n)
                if sideProj.Magnitude > 0.08 and math.abs(sideAmt) > 0.08 then
                    desiredMove = desiredMove + sideProj.Unit * sideAmt
                end
                desiredMove = desiredMove + vertPart
                if desiredMove.Magnitude > 0.05 then
                    desiredMove = desiredMove - n * desiredMove:Dot(n)
                end
                if desiredMove.Magnitude > 0.05 then
                    desiredMove = desiredMove.Unit
                else
                    desiredMove = Vector3.zero
                end
            end
            gadgets.wallMoveVec = desiredMove

            -- Orient character smoothly onto the wall plane facing travel direction (defaults to wallUp when idle)
            local faceTarget = (desiredMove.Magnitude > 0.05) and desiredMove or (gadgets.wallHeading or wallUp)
            faceTarget = faceTarget - n * faceTarget:Dot(n)
            if faceTarget.Magnitude > 0.05 then
                gadgets.wallHeading = gadgets.wallHeading and gadgets.wallHeading:Lerp(faceTarget.Unit, 0.25).Unit or faceTarget.Unit
            else
                gadgets.wallHeading = wallUp
            end
            gadgets.wallHeading = (gadgets.wallHeading - n * gadgets.wallHeading:Dot(n)).Unit

            local targetUp = n
            local targetBack = -gadgets.wallHeading
            local targetRight = targetUp:Cross(targetBack)
            if targetRight.Magnitude > 0.05 then
                targetRight = targetRight.Unit
                local targetCF = CFrame.fromMatrix(root.Position, targetRight, targetUp, targetBack)
                root.CFrame = root.CFrame:Lerp(targetCF, 0.28)
            end
        elseif gadgets.onWall then
            gadgets.onWall = false
            gadgets.wallNormal = nil
            gadgets.wallHeading = nil
            gadgets.wallMoveVec = Vector3.zero
            hum.AutoRotate = true
        end
    elseif gadgets.onWall then
        gadgets.onWall = false
        gadgets.wallNormal = nil
        gadgets.wallHeading = nil
        gadgets.wallMoveVec = Vector3.zero
        if hum then hum.AutoRotate = true end
    end

    -- Check if any enemy is right next to us for Zero-Dash Touch Fling
    table.clear(tfNearbyRoots)
    if state.flingTouch and root and hum and hum.Health > 0 then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local oRoot = p.Character:FindFirstChild("HumanoidRootPart")
                local oHum = p.Character:FindFirstChildOfClass("Humanoid")
                if oRoot and oHum and oHum.Health > 0 and (oRoot.Position - root.Position).Magnitude <= 4.8 then
                    table.insert(tfNearbyRoots, oRoot)
                end
            end
        end
    end

    local invisibleTouchFling = (not selfSpinFling) and state.flingTouch and root and hum and hum.Health > 0
        and (os.clock() < touchFlingUntil or #tfNearbyRoots > 0)
    local carpetActive = state.trollFlyWith and root and hum and hum.Health > 0

    -- Self Noclip (keeps HumanoidRootPart / flat torso collidable while actively flinging or acting as Flying Carpet)
    if state.noclip and char then
        local keepRootSolid = selfSpinFling or invisibleTouchFling or carpetActive
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("BasePart") then
                if noclipOriginal[obj] == nil then
                    noclipOriginal[obj] = obj.CanCollide
                end
                if carpetActive and (obj.Name == "HumanoidRootPart" or obj.Name == "UpperTorso" or obj.Name == "LowerTorso" or obj.Name == "Torso") then
                    obj.CanCollide = true
                elseif keepRootSolid and obj.Name == "HumanoidRootPart" then
                    obj.CanCollide = true
                elseif obj.CanCollide then
                    obj.CanCollide = false
                end
            end
        end
    elseif carpetActive and char then
        for _, partName in ipairs({ "HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso" }) do
            local p = char:FindFirstChild(partName)
            if p and p:IsA("BasePart") then p.CanCollide = true end
        end
    elseif root and (selfSpinFling or invisibleTouchFling) then
        root.CanCollide = true
    end

    -- Anti-Fling: make other players' colliders non-solid locally, EXCEPT nearby target during Touch Fling or Fly-With Carpet
    if state.antiFling then
        if not selfSpinFling and not flingActive then
            local nearbySet = {}
            if invisibleTouchFling then
                for _, r in ipairs(tfNearbyRoots) do nearbySet[r] = true end
            end
            if carpetActive and state.selectedPlayer and state.selectedPlayer.Character then
                nearbySet[state.selectedPlayer.Character] = true
            end
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local allowChar = nearbySet[p.Character]
                    for _, obj in ipairs(p.Character:GetDescendants()) do
                        if obj:IsA("BasePart") then
                            if allowChar and (obj.Name == "HumanoidRootPart" or obj.Name == "LeftFoot" or obj.Name == "RightFoot" or obj.Name == "Left Leg" or obj.Name == "Right Leg") then
                                obj.CanCollide = true
                            elseif obj.CanCollide then
                                obj.CanCollide = false
                            end
                        end
                    end
                end
            end
        end
        if hum and root and not state.fly and not flingActive then
            if hum.Sit and not state.trollSitFront and not state.trollHeadSit then
                hum.Sit = false
            end
            if hum.PlatformStand and not state.trollUnderFeet and not state.trollHelicopter and not state.trollUpsideDown then
                hum.PlatformStand = false
            end
            if root.AssemblyAngularVelocity.Magnitude > 40 then
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end

    -- Disaster Survival Debris Shield: deflect incoming unanchored loose parts
    if state.debrisShield and root and char then
        for _, obj in ipairs(workspace:GetChildren()) do
            if obj:IsA("BasePart") and not obj.Anchored and not obj:IsDescendantOf(char) then
                local dist = (obj.Position - root.Position).Magnitude
                if dist < 22 then
                    pcall(function()
                        obj.AssemblyLinearVelocity = Vector3.new(0, 60, 0)
                    end)
                end
            end
        end
    end

    -- Movable Spin-Fling physics injection (walk/run/jump freely while spinning!)
    if selfSpinFling and root and hum and hum.Health > 0 then
        flingActive = true
        tfActiveThisTick = false
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        root.AssemblyAngularVelocity = Vector3.new(0, 99999, 0)
    -- Zero-Dash Touch Fling: PURE rotational spin ONLY (zero self linear kick!) + Heartbeat anti-knockback lock
    elseif invisibleTouchFling then
        flingActive = true
        tfActiveThisTick = true
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        local look = root.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude > 0.01 then
            tfLastLook = flat.Unit
        end
        if not tfAnchorPos then
            tfAnchorPos = root.Position
        end
        -- Keep our own linear velocity strictly normal walking speed (NO dash!) while injecting pure rotational fling spin
        local normalVel = Vector3.new(
            hum.MoveDirection.X * hum.WalkSpeed,
            math.min(root.AssemblyLinearVelocity.Y, 0),
            hum.MoveDirection.Z * hum.WalkSpeed
        )
        root.AssemblyLinearVelocity = normalVel
        root.AssemblyAngularVelocity = Vector3.new(0, 150000, 0)
    elseif flingActive then
        flingActive = false
        tfActiveThisTick = false
        tfAnchorPos = nil
        tfLastLook = nil
        if root then
            root.AssemblyAngularVelocity = Vector3.zero
        end
        if hum then
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
        end
    end
end))

-- Safety Block state (Disaster Survival Block Control)
local safetyBlock = nil
local safetyBlockPos = nil

local function destroySafetyBlock()
    if safetyBlock then
        safetyBlock:Destroy()
        safetyBlock = nil
    end
    safetyBlockPos = nil
end

local function ensureSafetyBlock(offsetY)
    local root = getRoot()
    if not root then return end
    if not safetyBlock or not safetyBlock.Parent then
        safetyBlock = make("Part", {
            Name = "QuiSafetyBlock",
            Size = Vector3.new(8, 1.2, 8),
            Anchored = true,
            CanCollide = true,
            Material = Enum.Material.Neon,
            Color = accent,
            Position = root.Position - Vector3.new(0, 3.6, 0),
        }, workspace)
        safetyBlockPos = safetyBlock.Position
    end
    if offsetY then
        safetyBlockPos = (safetyBlockPos or safetyBlock.Position) + Vector3.new(0, offsetY, 0)
        safetyBlock.Position = safetyBlockPos
        root.CFrame = CFrame.new(safetyBlock.Position + Vector3.new(0, 3.2, 0))
        root.AssemblyLinearVelocity = Vector3.zero
    end
end

-- Heartbeat loop: Walk on Wall (Side & Up), Zero-Dash Touch Fling anti-knockback, Walk on Water, Walk on Lava, Dead Block Rider, Safety Block, Fly, Ragdoll
track(RunService.Heartbeat:Connect(function(dt)
    local hum = getHumanoid()
    local root = getRoot()
    local cam = getCamera()

    -- Walk on Wall (Side & Up): anti-gravity wall sticking + smooth climbing/side-stepping velocity
    if state.walkOnWall and gadgets.onWall and gadgets.wallNormal and root and hum and hum.Health > 0 and not state.fly then
        local stick = -(gadgets.wallNormal * state.wallStickForce)
        local moveVel = (gadgets.wallMoveVec or Vector3.zero) * state.wallSpeed
        root.AssemblyLinearVelocity = moveVel + stick + Vector3.new(0, workspace.Gravity * dt, 0)
        root.AssemblyAngularVelocity = Vector3.zero
    end

    -- Movable Self Fling: stay upright around Y axis while moving freely anywhere!
    if (state.flingOn or state.flingBusy) and root and hum and hum.Health > 0 and not state.fly then
        local pos = root.Position
        local look = root.CFrame.LookVector
        local flatLook = Vector3.new(look.X, 0, look.Z)
        if flatLook.Magnitude > 0.01 then
            root.CFrame = CFrame.lookAt(pos, pos + flatLook.Unit)
        end
    -- Zero-Dash Touch Fling: immediately cancel visible rotation & clamp ANY collision knockback so YOU stay rock-steady!
    elseif tfActiveThisTick and root and hum and hum.Health > 0 then
        tfActiveThisTick = false
        root.AssemblyAngularVelocity = Vector3.zero
        local pos = root.Position
        local lookDir = tfLastLook or Vector3.new(0, 0, -1)
        local intendedHoriz = Vector3.new(hum.MoveDirection.X * hum.WalkSpeed, 0, hum.MoveDirection.Z * hum.WalkSpeed)
        if tfAnchorPos then
            local horizDrift = Vector3.new(pos.X - tfAnchorPos.X, 0, pos.Z - tfAnchorPos.Z)
            local maxNaturalStep = hum.WalkSpeed * math.max(dt, 0.016) + 0.85
            if horizDrift.Magnitude > maxNaturalStep then
                local safePos = Vector3.new(
                    tfAnchorPos.X + intendedHoriz.X * dt,
                    pos.Y,
                    tfAnchorPos.Z + intendedHoriz.Z * dt
                )
                root.CFrame = CFrame.lookAt(safePos, safePos + lookDir)
                tfAnchorPos = safePos
            else
                root.CFrame = CFrame.lookAt(pos, pos + lookDir)
                tfAnchorPos = pos
            end
        else
            root.CFrame = CFrame.lookAt(pos, pos + lookDir)
            tfAnchorPos = pos
        end
        -- Clamp any residual collision velocity kickback on your own root
        local v = root.AssemblyLinearVelocity
        local maxH = hum.WalkSpeed + 4
        root.AssemblyLinearVelocity = Vector3.new(
            math.clamp(v.X, -maxH, maxH),
            math.clamp(v.Y, -60, 16),
            math.clamp(v.Z, -maxH, maxH)
        )
        if not state.flingOn and not state.flingBusy then
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
        end
    elseif root then
        tfAnchorPos = root.Position
    end

    -- Walk on Water & Walk on Lava (automatic thin stepping surface right under your feet)
    if (state.walkOnWater or state.walkOnLava) and root and hum and hum.Health > 0 then
        local pos = root.Position
        local vel = root.AssemblyLinearVelocity

        -- 1. Walk on Water (Terrain Water voxels + Workspace water parts)
        if state.walkOnWater then
            local waterPad = ensureWalkPlatform("water", Color3.fromRGB(55, 195, 255), 0.68, Enum.Material.SmoothPlastic, Vector3.new(7.5, 0.65, 7.5))
            local waterSurfaceY = nil

            -- Check Roblox Terrain Water right around/beneath feet
            local terrain = workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                local ok, region = pcall(function()
                    return Region3.new(pos - Vector3.new(2.2, 5.5, 2.2), pos + Vector3.new(2.2, 1.5, 2.2)):ExpandToGrid(4)
                end)
                if ok and region then
                    local okVox, mats = pcall(function()
                        return terrain:ReadVoxels(region, 4)
                    end)
                    if okVox and mats then
                        for x = 1, #mats do
                            for y = 1, #mats[x] do
                                for z = 1, #mats[x][y] do
                                    if mats[x][y][z] == Enum.Material.Water then
                                        local cellY = (region.CFrame.Position.Y - region.Size.Y * 0.5) + (y - 1) * 4 + 2
                                        if cellY <= pos.Y + 1.2 then
                                            waterSurfaceY = waterSurfaceY and math.max(waterSurfaceY, cellY) or cellY
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end

            -- Check Workspace water parts directly beneath feet
            if not waterSurfaceY then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                local ignore = { waterPad }
                if getCharacter() then table.insert(ignore, getCharacter()) end
                params.FilterDescendantsInstances = ignore
                local res = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -8, 0), params)
                if res and res.Instance and isNamedWaterOrLava(res.Instance, WATER_KEYWORDS) then
                    waterSurfaceY = res.Position.Y
                end
            end

            if waterSurfaceY and vel.Y <= 10 then
                waterPad.CFrame = CFrame.new(pos.X, waterSurfaceY - 0.35, pos.Z)
                waterPad.CanCollide = true
                if pos.Y < waterSurfaceY + 1.8 then
                    root.CFrame = CFrame.new(pos.X, waterSurfaceY + 3.1, pos.Z)
                    root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, 0), vel.Z)
                end
            else
                waterPad.CanCollide = false
                waterPad.CFrame = CFrame.new(0, -5000, 0)
            end
        elseif gadgets.walkPlatforms.water then
            gadgets.walkPlatforms.water.CanCollide = false
            gadgets.walkPlatforms.water.CFrame = CFrame.new(0, -5000, 0)
        end

        -- 2. Walk on Lava (Workspace lava/magma/acid/fire parts)
        if state.walkOnLava then
            local lavaPad = ensureWalkPlatform("lava", Color3.fromRGB(255, 110, 25), 0.42, Enum.Material.Neon, Vector3.new(8.2, 0.75, 8.2))
            local lavaSurfaceY = nil
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ignoreLava = { lavaPad }
            if getCharacter() then table.insert(ignoreLava, getCharacter()) end
            params.FilterDescendantsInstances = ignoreLava
            for _, probe in ipairs({
                Vector3.new(0, 1.5, 0),
                Vector3.new(2.2, 1.0, 0),
                Vector3.new(-2.2, 1.0, 0),
                Vector3.new(0, 1.0, 2.2),
                Vector3.new(0, 1.0, -2.2),
            }) do
                local res = workspace:Raycast(pos + probe, Vector3.new(0, -8.5, 0), params)
                if res and res.Instance and isNamedWaterOrLava(res.Instance, LAVA_KEYWORDS) then
                    lavaSurfaceY = lavaSurfaceY and math.max(lavaSurfaceY, res.Position.Y) or res.Position.Y
                end
            end

            if lavaSurfaceY and vel.Y <= 12 then
                lavaPad.CFrame = CFrame.new(pos.X, lavaSurfaceY + 0.5, pos.Z)
                lavaPad.CanCollide = true
                if pos.Y < lavaSurfaceY + 2.8 then
                    root.CFrame = CFrame.new(pos.X, lavaSurfaceY + 3.8, pos.Z)
                    root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, 0), vel.Z)
                end
            else
                lavaPad.CanCollide = false
                lavaPad.CFrame = CFrame.new(0, -5000, 0)
            end
        elseif gadgets.walkPlatforms.lava then
            gadgets.walkPlatforms.lava.CanCollide = false
            gadgets.walkPlatforms.lava.CFrame = CFrame.new(0, -5000, 0)
        end
    elseif gadgets.walkPlatforms.water or gadgets.walkPlatforms.lava then
        if gadgets.walkPlatforms.water then
            gadgets.walkPlatforms.water.CanCollide = false
            gadgets.walkPlatforms.water.CFrame = CFrame.new(0, -5000, 0)
        end
        if gadgets.walkPlatforms.lava then
            gadgets.walkPlatforms.lava.CanCollide = false
            gadgets.walkPlatforms.lava.CFrame = CFrame.new(0, -5000, 0)
        end
    end

    -- Dead Block Rider (Single dead/loose/static block — Ride On Top OR Telekinetic Follow!)
    if state.deadBlockRider and gadgets.deadBlockPart and root and hum and hum.Health > 0 then
        local blk = gadgets.deadBlockPart
        if not blk.Parent or blk:IsDescendantOf(getCharacter()) then
            gadgets.deadBlockPart = nil
            state.deadBlockTarget = nil
        else
            local targetPos
            if state.deadBlockRideOnTop then
                targetPos = root.Position - Vector3.new(0, state.deadBlockHeight, 0)
            else
                local flatLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
                if flatLook.Magnitude < 0.01 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end
                targetPos = root.Position + flatLook * 6.5 + Vector3.new(0, 1.8 + (state.deadBlockHeight - 3.35), 0)
            end
            local curLook = Vector3.new(blk.CFrame.LookVector.X, 0, blk.CFrame.LookVector.Z)
            if curLook.Magnitude < 0.01 then curLook = Vector3.new(0, 0, -1) else curLook = curLook.Unit end
            local flatCF = CFrame.lookAt(blk.Position, blk.Position + curLook)

            if blk.Anchored then
                blk.CFrame = blk.CFrame:Lerp(flatCF, math.min(1, dt * 12))
            else
                blk.AssemblyLinearVelocity = (targetPos - blk.Position) * 14
                blk.AssemblyAngularVelocity = blk.AssemblyAngularVelocity * 0.72
                blk.CFrame = blk.CFrame:Lerp(flatCF, math.min(1, dt * 8))
            end

            if state.deadBlockRideOnTop then
                local desiredRootY = blk.Position.Y + state.deadBlockHeight
                if root.Position.Y < desiredRootY - 0.15 then
                    root.CFrame = CFrame.new(root.Position.X, desiredRootY, root.Position.Z)
                    root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, math.max(0, root.AssemblyLinearVelocity.Y), root.AssemblyLinearVelocity.Z)
                end
            end
        end
    end

    -- Anti-Void Save: remember last grounded position and rescue instantly if falling into void
    if state.antiVoid and root and hum and hum.Health > 0 then
        local pos = root.Position
        local vel = root.AssemblyLinearVelocity
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignoreVoid = {}
        if getCharacter() then table.insert(ignoreVoid, getCharacter()) end
        params.FilterDescendantsInstances = ignoreVoid
        local groundHit = workspace:Raycast(pos, Vector3.new(0, -6.5, 0), params)
        if groundHit and vel.Y > -14 then
            gadgets.lastSafePos = pos + Vector3.new(0, 3.2, 0)
        end
        local voidFloor = math.max((gadgets.lastSafePos and (gadgets.lastSafePos.Y - 115)) or -250, workspace.FallenPartsDestroyHeight + 60)
        if pos.Y < voidFloor and gadgets.lastSafePos then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            root.CFrame = CFrame.new(gadgets.lastSafePos)
            showToast("Anti-Void Rescue", "Caught void fall and returned to last safe ground!", 3)
        end
    end

    -- Safety Block follow
    if state.blockOn and state.blockFollow and safetyBlock and safetyBlock.Parent and root then
        safetyBlock.Position = Vector3.new(root.Position.X, safetyBlock.Position.Y, root.Position.Z)
    end

    -- Ragdoll Worm Troll (tumbles forward along the ground in your movement/camera direction)
    if state.trollRagdoll and root and hum and hum.Health > 0 and not state.fly then
        hum.PlatformStand = true
        local moveDir = hum.MoveDirection
        local dir = moveDir.Magnitude > 0.05 and moveDir.Unit or Vector3.zero
        if dir.Magnitude > 0.05 then
            root.AssemblyLinearVelocity = Vector3.new(dir.X * 36, root.AssemblyLinearVelocity.Y + 8, dir.Z * 36)
        end
        root.AssemblyAngularVelocity = Vector3.new(16, 10, 14)
    end

    -- Universal Fly (Mobile thumbstick + Jump button & PC WASD + Space/Shift)
    if state.fly and hum and root and cam and hum.Health > 0 then
        if hum.Sit then hum.Sit = false end
        if not hum.PlatformStand then hum.PlatformStand = true end

        local camCF = cam.CFrame
        local flatLook = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
        flatLook = flatLook.Magnitude > 0.001 and flatLook.Unit or Vector3.new(0, 0, -1)
        local flatRight = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)
        flatRight = flatRight.Magnitude > 0.001 and flatRight.Unit or Vector3.new(1, 0, 0)

        local kbF = (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
            - (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
        local kbR = (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
            - (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
        local kbUp = (UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
            - ((UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) and 1 or 0)

        local moveDir = hum.MoveDirection
        local fb, lr = kbF, kbR
        if fb == 0 and lr == 0 and moveDir.Magnitude > 0.05 then
            fb = moveDir:Dot(flatLook)
            lr = moveDir:Dot(flatRight)
        end
        local up = kbUp
        if up == 0 and hum.Jump then up = 1 end

        local flyVec = (camCF.LookVector * fb) + (camCF.RightVector * lr) + (Vector3.yAxis * up)
        if flyVec.Magnitude > 1 then flyVec = flyVec.Unit end

        root.AssemblyLinearVelocity = flyVec * state.flySpeed
        root.AssemblyAngularVelocity = Vector3.zero
        root.CFrame = CFrame.lookAt(root.Position, root.Position + camCF.LookVector)
    end
end))

-- Fused Hitbox Expander + Hitbox Hit (Swords, Knives, Axes, Guns/Bullets, Wands) tracking & clean restore
local hitboxOriginals = {}
local hitboxExtraParts = {} -- { [part] = { canQuery = bool, canTouch = bool } }

local function restoreHitboxes()
    for root, orig in pairs(hitboxOriginals) do
        if root and root.Parent then
            root.Size = orig.size
            root.Transparency = orig.transparency
            root.Color = orig.color
            root.CanCollide = orig.canCollide
            root.CanQuery = orig.canQuery
            root.CanTouch = orig.canTouch
            root.Massless = orig.massless
        end
    end
    table.clear(hitboxOriginals)
    for part, orig in pairs(hitboxExtraParts) do
        if part and part.Parent then
            part.CanQuery = orig.canQuery
            part.CanTouch = orig.canTouch
        end
    end
    table.clear(hitboxExtraParts)
    for _, p in ipairs(Players:GetPlayers()) do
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
    if not state.hitboxOn then
        restoreHitboxes()
        return
    end
    local s = state.hitboxSize
    local targetSet = {}
    if state.hitboxSelectedOnly then
        if state.selectedPlayer and isEnemyPlayer(state.selectedPlayer) then
            targetSet[state.selectedPlayer] = true
        end
    else
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and isEnemyPlayer(p) then
                targetSet[p] = true
            end
        end
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local char = p.Character
            local root = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if targetSet[p] and root and hum and hum.Health > 0 then
                if not hitboxOriginals[root] then
                    hitboxOriginals[root] = {
                        size = root.Size,
                        transparency = root.Transparency,
                        color = root.Color,
                        canCollide = root.CanCollide,
                        canQuery = root.CanQuery,
                        canTouch = root.CanTouch,
                        massless = root.Massless,
                    }
                end
                root.Size = Vector3.new(s, s, s)
                root.CanCollide = false
                root.CanQuery = true
                root.CanTouch = true
                root.Massless = true
                root.Transparency = state.hitboxVisual and 0.72 or 1
                if state.hitboxVisual then
                    root.Color = accent
                end

                -- Ensure Head/Torso remain raycast/touch enabled for Guns, Bullets, Knives, Wands, Swords & Axes
                for _, bpName in ipairs({ "Head", "UpperTorso", "LowerTorso", "Torso" }) do
                    local bp = char:FindFirstChild(bpName)
                    if bp and bp:IsA("BasePart") and not hitboxExtraParts[bp] then
                        hitboxExtraParts[bp] = { canQuery = bp.CanQuery, canTouch = bp.CanTouch }
                        bp.CanQuery = true
                        bp.CanTouch = true
                    end
                end

                -- Fused Hitbox Hit: welded TouchHitbox inside Character Model for .Touched + Raycast weapons
                local touchBox = char:FindFirstChild("TouchHitbox")
                if not touchBox or not touchBox:IsA("BasePart") then
                    touchBox = make("Part", {
                        Name = "TouchHitbox",
                        Size = Vector3.new(s, s, s),
                        CFrame = root.CFrame,
                        Anchored = false,
                        CanCollide = false,
                        CanQuery = true,
                        CanTouch = true,
                        Massless = true,
                        Material = Enum.Material.Neon,
                        Color = accent,
                        Transparency = state.hitboxVisual and 0.80 or 1,
                    }, char)
                    local weld = make("WeldConstraint", {
                        Name = "QuiHitboxWeld",
                        Part0 = root,
                        Part1 = touchBox,
                    }, root)
                    touchBox.CFrame = root.CFrame
                    weld.Enabled = true
                else
                    touchBox.Size = Vector3.new(s, s, s)
                    touchBox.Transparency = state.hitboxVisual and 0.80 or 1
                    touchBox.Color = accent
                    touchBox.CanTouch = true
                    touchBox.CanQuery = true
                end
            else
                if root and hitboxOriginals[root] then
                    local orig = hitboxOriginals[root]
                    hitboxOriginals[root] = nil
                    root.Size = orig.size
                    root.Transparency = orig.transparency
                    root.Color = orig.color
                    root.CanCollide = orig.canCollide
                    root.CanQuery = orig.canQuery
                    root.CanTouch = orig.canTouch
                    root.Massless = orig.massless
                end
                local oldBox = char:FindFirstChild("TouchHitbox")
                if oldBox then oldBox:Destroy() end
            end
        end
    end
end

-- Weapon Projectile Assist (fuses Guns/Bullets & Wand Bolts into the expanded Hitbox zone)
track(workspace.ChildAdded:Connect(function(child)
    if not (state.hitboxOn and state.hitboxWeaponAssist) then return end
    if not child:IsA("BasePart") or child.Anchored then return end
    local nm = child.Name:lower()
    if not (nm:find("bullet") or nm:find("proj") or nm:find("bolt") or nm:find("orb") or nm:find("arrow") or nm:find("magic") or nm:find("spell") or nm:find("beam") or nm:find("shot") or nm:find("dart") or nm:find("pellet") or child.AssemblyLinearVelocity.Magnitude > 45) then
        return
    end
    local myChar = getCharacter()
    if myChar and child:IsDescendantOf(myChar) then return end
    local myRoot = getRoot()
    if not myRoot or (child.Position - myRoot.Position).Magnitude > 60 then return end

    task.spawn(function()
        local startT = os.clock()
        while not unloaded and state.hitboxOn and state.hitboxWeaponAssist and child and child.Parent and (os.clock() - startT) < 0.75 do
            local vel = child.AssemblyLinearVelocity
            if vel.Magnitude < 15 then break end
            local bestRoot, bestDist = nil, state.hitboxSize * 1.55
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and isEnemyPlayer(p) then
                    local tr = p.Character:FindFirstChild("HumanoidRootPart")
                    local th = p.Character:FindFirstChildOfClass("Humanoid")
                    if tr and th and th.Health > 0 then
                        local d = (tr.Position - child.Position).Magnitude
                        if d < bestDist and vel.Unit:Dot((tr.Position - child.Position).Unit) > 0.55 then
                            bestDist = d
                            bestRoot = tr
                        end
                    end
                end
            end
            if bestRoot then
                child.AssemblyLinearVelocity = (bestRoot.Position - child.Position).Unit * vel.Magnitude
            end
            task.wait()
        end
    end)
end))

-- Auto Fast Click Engine (clean On/Off rapid clicker for Tools & held input outside QuiScript UI)
track(UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        gadgets.fastClickHolding = true
    end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        gadgets.fastClickHolding = false
    end
end))
track(task.spawn(function()
    while not unloaded do
        if state.autoFastClick then
            local char = getCharacter()
            local hum = getHumanoid()
            local heldTool = char and char:FindFirstChildOfClass("Tool")
            local shouldFire = (heldTool ~= nil) or gadgets.fastClickHolding
            if shouldFire and hum and hum.Health > 0 then
                if heldTool then
                    pcall(function() heldTool:Activate() end)
                end
                if gadgets.fastClickHolding then
                    if type(mouse1click) == "function" then
                        pcall(mouse1click)
                    else
                        pcall(function()
                            local vim = game:GetService("VirtualInputManager")
                            local pos = UserInputService:GetMouseLocation()
                            vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
                            vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
                        end)
                    end
                end
            end
            local delaySec = 1 / math.clamp(state.fastClickCps, 5, 60)
            task.wait(delaySec)
        else
            task.wait(0.12)
        end
    end
end))

-- Quick Dash Boost helper (clean forward burst + neon ring visual, 1.0s cooldown)
local function triggerDash()
    local now = os.clock()
    if (now - gadgets.lastDashTime) < 1.0 then return end
    local root = getRoot()
    local hum = getHumanoid()
    local cam = getCamera()
    if not root or not hum or hum.Health <= 0 then return end
    gadgets.lastDashTime = now
    local dir = hum.MoveDirection
    if dir.Magnitude < 0.05 and cam then
        dir = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
    end
    if dir.Magnitude < 0.01 then dir = root.CFrame.LookVector end
    dir = dir.Unit
    local dashWave = make("Part", {
        Name = "QuiDashWave",
        Shape = Enum.PartType.Ball,
        Size = Vector3.new(2, 2, 2),
        CFrame = CFrame.new(root.Position),
        Anchored = true,
        CanCollide = false,
        Material = Enum.Material.Neon,
        Color = accent,
        Transparency = 0.35,
    }, workspace)
    root.AssemblyLinearVelocity = Vector3.new(dir.X * 68, math.max(root.AssemblyLinearVelocity.Y, 6), dir.Z * 68)
    task.spawn(function()
        for step = 1, 7 do
            if not dashWave or not dashWave.Parent then return end
            local sz = 2 + step * 0.65
            dashWave.Size = Vector3.new(sz, sz, sz)
            dashWave.Transparency = 0.35 + (step / 7) * 0.65
            task.wait(0.025)
        end
        if dashWave and dashWave.Parent then dashWave:Destroy() end
    end)
end

track(UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.X then
        triggerDash()
    end
end))

local applyInvisible

-- Home Tab (Exact QuiScript Quick Features + Settings Sliders + Tailor Bar + Ready Status Footer)
do
    local quickBody = section(ui.pages.Home, "Quick Features", "Toggle and use the main features.")
    local quickGridWrap = twoColGrid(quickBody, 58)
    quickGridWrap.LayoutOrder = 2

    -- 1. Speed Boost
    quickCard(quickGridWrap, "speedOn", "bolt", "Speed Boost", "Walk faster than ever.", function(on)
        state.speedOn = on
        applyMovement()
        syncAdminMove("Speed", state.speedOn, state.speed)
    end, state.speedOn)

    -- 2. Infinite Jump
    quickCard(quickGridWrap, "infiniteJump", "arrowup", "Infinite Jump", "Jump forever.", function(on)
        state.infiniteJump = on
    end, state.infiniteJump)

    -- 3. Fly
    quickCard(quickGridWrap, "fly", "wing", "Fly", "Take to the skies.", function(on)
        state.fly = on
        if on then
            local hum = getHumanoid()
            if hum then hum.PlatformStand = true end
        else
            stopFly()
        end
    end, state.fly)

    -- 4. ESP
    quickCard(quickGridWrap, "espMaster", "visual", "ESP", "See players & items.", function(on)
        state.espMaster = on
        if ui.quickCards.espMaster then ui.quickCards.espMaster.set(on, true) end
    end, state.espMaster)

    -- 5. Walk on Wall (Side & Up!)
    quickCard(quickGridWrap, "walkOnWall", "wall", "Walk on Wall", "Walk up & sideways on walls.", function(on)
        state.walkOnWall = on
        if not on then
            gadgets.onWall = false
            gadgets.wallNormal = nil
            gadgets.wallMoveVec = Vector3.zero
            local hum = getHumanoid()
            if hum then hum.AutoRotate = true end
        end
    end, state.walkOnWall)

    -- 6. Auto Fast Click
    quickCard(quickGridWrap, "autoFastClick", "click", "Auto Fast Click", "Rapid click equipped gear.", function(on)
        state.autoFastClick = on
    end, state.autoFastClick)

    -- 7. Anti-Fling
    quickCard(quickGridWrap, "antiFling", "shield", "Anti-Fling", "Block push & ragdoll spin.", function(on)
        state.antiFling = on
    end, state.antiFling)

    -- 8. Auto Loot Anything
    quickCard(quickGridWrap, "autoLootAnything", "loot", "Auto Loot Anything", "Adaptive auto-collect loot.", function(on)
        state.autoLootAnything = on
    end, state.autoLootAnything)

    -- Settings Sliders (2-Column Crimson Slider Cards matching the mockup!)
    local slidersBody = section(ui.pages.Home, "Settings", "Customize your experience.")
    local sliderGridWrap = twoColGrid(slidersBody, 54)
    sliderGridWrap.LayoutOrder = 2

    sliderCard(sliderGridWrap, "speed", "run", "Walk Speed", 16, 250, state.speed, function(val)
        state.speed = val
        state.speedOn = true
        if ui.quickCards.speedOn then ui.quickCards.speedOn.set(true, true) end
        applyMovement()
        syncAdminMove("Speed", true, state.speed)
    end)

    sliderCard(sliderGridWrap, "jump", "arrowup", "Jump Power", 20, 250, state.jump, function(val)
        state.jump = val
        state.jumpOn = true
        applyMovement()
        syncAdminMove("Jump", true, state.jump)
    end)

    sliderCard(sliderGridWrap, "flySpeed", "wing", "Fly Speed", 20, 250, state.flySpeed, function(val)
        state.flySpeed = val
    end)

    sliderCard(sliderGridWrap, "gravity", "movement", "Gravity", 10, 196, state.gravityValue, function(val)
        state.gravityValue = val
        state.lowGravity = true
        workspace.Gravity = val
    end)

    -- Detected Game Tailor-Made Quick Bar (auto-shows on Home as soon as game is detected!)
    local tailorQuickSec = section(ui.pages.Home, "Tailor-Made Game Functions", "Auto-detected features for the current game.")
    ui.homeTailorBar = tailorQuickSec
    ui.homeTailorSummary = label(tailorQuickSec, "Scanning game for tailor-made functions...", UDim2.new(1, 0, 0, 18), UDim2.new(), 12, MUTED, false)
    ui.homeTailorSummary.TextWrapped = true
    wide(tailorQuickSec, "Open Full Tailor-Made Game Suite", function()
        showTab("Tailor")
    end, true)

    ui.rebuildHomeTailorBar = function()
        if not ui.homeTailorBar then return end
        local list = gadgets.tailorFeatures or {}
        if ui.homeTailorSummary then
            ui.homeTailorSummary.Text = "Detected: " .. GameProfile.name .. " (" .. GameProfile.genre .. ") — " .. tostring(#list) .. " tailored auto functions unlocked!"
        end
    end

    -- Bottom Status Banner Card (matches mockup "Ready to execute!" card!)
    local statusCard = make("Frame", {
        Size = UDim2.new(1, 0, 0, 50),
        BackgroundColor3 = PANEL,
        BackgroundTransparency = transparency,
        BorderSizePixel = 0,
        LayoutOrder = 99,
    }, ui.pages.Home)
    table.insert(ui.sectionFrames, statusCard)
    corner(statusCard, 12)
    stroke(statusCard, BORDER, 1.2, 0.08)

    local ckWrap = make("Frame", {
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.fromOffset(12, 10),
        BackgroundTransparency = 1,
    }, statusCard)
    drawIcon(ckWrap, "check", accent, 28)
    ui.homeStatusTitle = label(statusCard, "Ready to execute!", UDim2.new(1, -56, 0, 20), UDim2.fromOffset(50, 7), 14, accent, true)
    ui.homeStatusSub = label(statusCard, "Enjoy using QuiScript.", UDim2.new(1, -56, 0, 16), UDim2.fromOffset(50, 26), 11, MUTED, false)
    ui.refreshHeaderMode()
end

-- Player Tab (Walk on Wall Side & Up + Character Movement + Stealth & Survival)
do
    -- Walk on Wall (Side & Up) Dedicated Controls
    local wallBody = section(ui.pages.Player, "Walk on Wall (Side & Up)", "Walk straight up, sideways, or diagonally on any wall.")
    toggleRow(wallBody, "Walk on Wall (Side & Up)", function(on)
        state.walkOnWall = on
        if ui.quickCards.walkOnWall then ui.quickCards.walkOnWall.set(on, true) end
        if not on then
            gadgets.onWall = false
            gadgets.wallNormal = nil
            gadgets.wallMoveVec = Vector3.zero
            local hum = getHumanoid()
            if hum then hum.AutoRotate = true end
        end
    end, state.walkOnWall)
    toggleRow(wallBody, "Auto Climb Up When Walking Forward", function(on)
        state.wallClimbUp = on
    end, true)
    inputRow(wallBody, "Wall Walk Speed (12 - 80)", tostring(state.wallSpeed), function(txt, box)
        local n = tonumber(txt)
        state.wallSpeed = n and math.clamp(n, 12, 80) or 26
        if type(box) == "table" then box.Text = tostring(state.wallSpeed) end
    end)
    inputRow(wallBody, "Wall Stick Force (6 - 36)", tostring(state.wallStickForce), function(txt, box)
        local n = tonumber(txt)
        state.wallStickForce = n and math.clamp(n, 6, 36) or 16
        if type(box) == "table" then box.Text = tostring(state.wallStickForce) end
    end)
    wide(wallBody, "Reset Character Upright", function()
        gadgets.onWall = false
        gadgets.wallNormal = nil
        gadgets.wallHeading = nil
        gadgets.wallMoveVec = Vector3.zero
        gadgets.wallJumpCooldown = os.clock() + 0.5
        local hum = getHumanoid()
        local root = getRoot()
        if hum then hum.AutoRotate = true end
        if root then
            root.CFrame = CFrame.new(root.Position)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end, false)

    local body = section(ui.pages.Player, "Movement Controls")
    local speedBox, jumpBox, flySpeedBox

    local function readSpeed()
        local n = tonumber(speedBox.Text)
        state.speed = n and math.clamp(n, 0, 500) or 100
        return state.speed
    end
    local function readJump()
        local n = tonumber(jumpBox.Text)
        state.jump = n and math.clamp(n, 0, 500) or 50
        return state.jump
    end
    local function readFlySpeed()
        local n = tonumber(flySpeedBox.Text)
        state.flySpeed = n and math.clamp(n, 1, 500) or 50
        return state.flySpeed
    end

    toggleRow(body, "Speed Toggle", function(on)
        state.speedOn = on
        if ui.quickCards.speedOn then ui.quickCards.speedOn.set(on, true) end
        if on then readSpeed() end
        applyMovement()
        syncAdminMove("Speed", state.speedOn, state.speed)
    end)
    speedBox = inputRow(body, "Speed Value", tostring(state.speed), function(_, box)
        readSpeed()
        if type(box) == "table" then box.Text = tostring(state.speed) end
        if ui.sliderCards.speed then ui.sliderCards.speed.set(state.speed, true) end
        if state.speedOn then
            applyMovement()
            syncAdminMove("Speed", true, state.speed)
        end
    end)

    toggleRow(body, "Jump Power Toggle", function(on)
        state.jumpOn = on
        if on then readJump() end
        applyMovement()
        syncAdminMove("Jump", state.jumpOn, state.jump)
    end)
    jumpBox = inputRow(body, "Jump Power Value", tostring(state.jump), function(_, box)
        readJump()
        if type(box) == "table" then box.Text = tostring(state.jump) end
        if ui.sliderCards.jump then ui.sliderCards.jump.set(state.jump, true) end
        if state.jumpOn then
            applyMovement()
            syncAdminMove("Jump", true, state.jump)
        end
    end)

    toggleRow(body, "Infinite Jump", function(on)
        state.infiniteJump = on
        if ui.quickCards.infiniteJump then ui.quickCards.infiniteJump.set(on, true) end
    end)
    toggleRow(body, "Noclip", function(on)
        state.noclip = on
        if not on then restoreNoclip() end
    end)
    toggleRow(body, "Fly (PC & Mobile)", function(on)
        state.fly = on
        if ui.quickCards.fly then ui.quickCards.fly.set(on, true) end
        if on then readFlySpeed() else stopFly() end
    end)
    flySpeedBox = inputRow(body, "Fly Speed", tostring(state.flySpeed), function(_, box)
        readFlySpeed()
        if type(box) == "table" then box.Text = tostring(state.flySpeed) end
        if ui.sliderCards.flySpeed then ui.sliderCards.flySpeed.set(state.flySpeed, true) end
    end)

    wide(body, "Dash Forward (PC: X Key)", function()
        triggerDash()
    end, true)

    local gravBox
    toggleRow(body, "Low Gravity (Moon Jump)", function(on)
        state.lowGravity = on
        workspace.Gravity = on and state.gravityValue or (gadgets.origGravity or 196.2)
    end)
    gravBox = inputRow(body, "Gravity Value (10 - 196)", tostring(state.gravityValue), function(txt, box)
        local n = tonumber(txt)
        state.gravityValue = n and math.clamp(n, 10, 196) or 65
        if type(box) == "table" then box.Text = tostring(state.gravityValue) end
        if ui.sliderCards.gravity then ui.sliderCards.gravity.set(state.gravityValue, true) end
        if state.lowGravity then workspace.Gravity = state.gravityValue end
    end)

    local fcBox
    toggleRow(body, "Auto Fast Click (Tools / Hold)", function(on)
        state.autoFastClick = on
        if ui.quickCards.autoFastClick then ui.quickCards.autoFastClick.set(on, true) end
    end)
    fcBox = inputRow(body, "Fast Click Speed (10 - 60/s)", tostring(state.fastClickCps), function(txt, box)
        local n = tonumber(txt)
        state.fastClickCps = n and math.clamp(n, 10, 60) or 25
        if type(box) == "table" then box.Text = tostring(state.fastClickCps) end
    end)

    local stealthBody = section(ui.pages.Player, "Stealth & Survival")

    applyInvisible = function(on)
        state.invisible = on
        local char = getCharacter()
        if not char then return end
        if on then
            for _, obj in ipairs(char:GetDescendants()) do
                if obj:IsA("BasePart") then
                    if gadgets.invisOriginals[obj] == nil then
                        gadgets.invisOriginals[obj] = obj.Transparency
                    end
                    obj.Transparency = 1
                elseif obj:IsA("Decal") then
                    if gadgets.invisOriginals[obj] == nil then
                        gadgets.invisOriginals[obj] = obj.Transparency
                    end
                    obj.Transparency = 1
                end
            end
        else
            for obj, orig in pairs(gadgets.invisOriginals) do
                if obj and obj.Parent then
                    obj.Transparency = orig
                end
            end
            table.clear(gadgets.invisOriginals)
        end
    end

    toggleRow(stealthBody, "Invisible Mode (Local Visual)", function(on)
        applyInvisible(on)
        showToast("Invisible Mode", on and "Local avatar hidden (client visual)" or "Avatar visible", 3)
    end)
    toggleRow(stealthBody, "Walk on Water", function(on)
        state.walkOnWater = on
        if not on and gadgets.walkPlatforms.water then
            gadgets.walkPlatforms.water.CanCollide = false
            gadgets.walkPlatforms.water.CFrame = CFrame.new(0, -5000, 0)
        end
    end)
    toggleRow(stealthBody, "Walk on Lava", function(on)
        state.walkOnLava = on
        if not on and gadgets.walkPlatforms.lava then
            gadgets.walkPlatforms.lava.CanCollide = false
            gadgets.walkPlatforms.lava.CFrame = CFrame.new(0, -5000, 0)
        end
    end)
    toggleRow(stealthBody, "Anti-Void Save (Auto Rescue)", function(on)
        state.antiVoid = on
        if on then
            local root = getRoot()
            if root then gadgets.lastSafePos = root.Position end
        else
            gadgets.lastSafePos = nil
        end
    end)

    wide(section(ui.pages.Player, "Teleport"), "Open TP Panel", function()
        ui.tp.Visible = true
    end, true)
end

-- ESP System (Player ESP + Role Detection + Anomaly Detection + Fixed Top/Bottom Connector Line)
local espControls = {}
local espObjects = {}
local anomalyEspObjects = {}
local lootEspObjects = {}
local cachedLootItems = {}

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

local function hideEspEntry(entry)
    if entry.highlight then entry.highlight.Enabled = false end
    if entry.boxFrame then entry.boxFrame.Visible = false end
    if entry.infoLabel then entry.infoLabel.Visible = false end
    if entry.skeletonLines then
        for _, seg in ipairs(entry.skeletonLines) do seg.Visible = false end
    end
end

local function makeRoleHighlight()
    return make("Highlight", {
        Adornee = nil,
        Enabled = false,
        FillColor = accent,
        FillTransparency = 0.62,
        OutlineColor = WHITE,
        OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, highlightFolder)
end

local function createEspForPlayer(player)
    if player == LocalPlayer or espObjects[player] then return end
    local boxFrame = make("Frame", { BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, ui.espOverlay)
    corner(boxFrame, 2)
    local boxStroke = stroke(boxFrame, accent, 1.5, 0)

    local infoLabel = make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(260, 22),
        AnchorPoint = Vector2.new(0.5, 1),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = WHITE,
        TextSize = 13,
        TextStrokeTransparency = 0.15,
        TextStrokeColor3 = Color3.new(0, 0, 0),
        Visible = false,
        ZIndex = 3,
    }, ui.espOverlay)

    local skeletonLines = {}
    for _ = 1, #R15_BONES do
        table.insert(skeletonLines, make("Frame", {
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Visible = false,
            ZIndex = 2,
        }, ui.espOverlay))
    end

    espObjects[player] = {
        highlight = makeRoleHighlight(),
        boxFrame = boxFrame,
        boxStroke = boxStroke,
        infoLabel = infoLabel,
        skeletonLines = skeletonLines,
        role = nil,
    }
end

local function removeEspForPlayer(player)
    local entry = espObjects[player]
    if not entry then return end
    if entry.highlight then entry.highlight:Destroy() end
    if entry.boxFrame then entry.boxFrame:Destroy() end
    if entry.infoLabel then entry.infoLabel:Destroy() end
    for _, seg in ipairs(entry.skeletonLines) do seg:Destroy() end
    espObjects[player] = nil
end

-- Detect Murderer / Sheriff / Imposter / Anomaly roles universally
local function detectPlayerRole(player)
    if not state.espRoles then return nil end
    local char = player.Character
    local haystacks = {}

    local function addText(s)
        if type(s) == "string" and #s > 0 then
            table.insert(haystacks, s:lower())
        end
    end

    addText(player.Name)
    addText(player.DisplayName)
    if player.Team then addText(player.Team.Name) end
    if char then
        addText(char.Name)
        for _, attr in ipairs({ "Role", "Team", "Type", "Class", "Status" }) do
            local v = player:GetAttribute(attr) or char:GetAttribute(attr)
            if v ~= nil then addText(tostring(v)) end
        end
        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Tool") then addText(child.Name) end
            if child:IsA("StringValue") then
                addText(child.Name)
                addText(child.Value)
            end
        end
    end
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp then
        for _, child in ipairs(bp:GetChildren()) do
            if child:IsA("Tool") then addText(child.Name) end
        end
    end

    local joined = table.concat(haystacks, " | ")
    if joined:find("murder") or joined:find("killer") or joined:find("slasher") or joined:find("knife") or joined:find("dagger") then
        return "Murderer", ROLE_COLORS.Murderer
    elseif joined:find("sheriff") or joined:find("revolver") or joined:find("pistol") or joined:find("detective") or joined:find("gun") then
        return "Sheriff", ROLE_COLORS.Sheriff
    elseif joined:find("imposter") or joined:find("impostor") or joined:find("traitor") or joined:find("saboteur") then
        return "Imposter", ROLE_COLORS.Imposter
    elseif joined:find("anomaly") or joined:find("entity") or joined:find("monster") or joined:find("creature") or joined:find("beast") or joined:find("infected") then
        return "Anomaly", ROLE_COLORS.Anomaly
    end
    local rel = getTeamRelation(player)
    if rel == "Teammate" then
        return "Teammate", ROLE_COLORS.Teammate
    elseif rel == "Enemy" and hasActiveTeams() then
        return "Enemy", ROLE_COLORS.Enemy
    end
    return nil
end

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
    frame.Rotation = math.deg(math.atan(delta.Y, delta.X))
end

local function projectBox2D(cam, cf, size)
    local half = size * 0.5
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local anyInFront = false
    for sx = -1, 1, 2 do
        for sy = -1, 1, 2 do
            for sz = -1, 1, 2 do
                local cornerPos = (cf * CFrame.new(sx * half.X, sy * half.Y, sz * half.Z)).Position
                local sp = cam:WorldToViewportPoint(cornerPos)
                if sp.Z > 0 then
                    anyInFront = true
                    if sp.X < minX then minX = sp.X end
                    if sp.X > maxX then maxX = sp.X end
                    if sp.Y < minY then minY = sp.Y end
                    if sp.Y > maxY then maxY = sp.Y end
                end
            end
        end
    end
    return anyInFront, minX, minY, maxX, maxY
end

local function updateLootTargetList(rawText)
    state.lootTargetsText = rawText
    local list = {}
    for token in rawText:gmatch("[^,]+") do
        local trimmed = token:match("^%s*(.-)%s*$"):lower()
        if #trimmed > 0 then
            table.insert(list, trimmed)
        end
    end
    state.lootTargets = list
end

local function matchesDictatedName(inst)
    if #state.lootTargets == 0 then return false end
    local lower = inst.Name:lower()
    for _, target in ipairs(state.lootTargets) do
        if state.lootStrictExact then
            if lower == target then return true end
        else
            if lower:find(target, 1, true) ~= nil then return true end
        end
    end
    return false
end

local function isPlayerCharacter(inst)
    if LocalPlayer.Character and inst:IsDescendantOf(LocalPlayer.Character) then return true end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and inst:IsDescendantOf(p.Character) then return true end
    end
    return false
end

-- Visual Tab: Dictated Item / Loot ESP & Auto-Farm
do
    local body = section(ui.pages.Visual, "Dictated Item / Box / Treasure")
    local targetBox = make("TextBox", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = DEEP,
        TextColor3 = WHITE,
        Text = state.lootTargetsText,
        PlaceholderText = "Comma-separated names: Treasure, Box, Chest",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 13,
    }, body)
    corner(targetBox, 8)
    stroke(targetBox, accent, 1, 0.35)
    targetBox.FocusLost:Connect(function()
        updateLootTargetList(targetBox.Text)
    end)

    toggleRow(body, "Strict exact name match", function(on)
        state.lootStrictExact = on
    end)

    toggleRow(body, "Item / Box / Treasure ESP", function(on)
        state.lootEsp = on
    end)

    toggleRow(body, "Loot Highlight", function(on)
        state.lootHighlight = on
    end, true)

    toggleRow(body, "Auto TP to Dictated Item", function(on)
        updateLootTargetList(targetBox.Text)
        state.lootAutoTp = on
    end)

    local lootStatus = label(body, "Matched items: 0", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)

    local function getBestLootItem()
        local myRoot = getRoot()
        if not myRoot or #cachedLootItems == 0 then return nil, 0 end
        local nearest, bestDist = nil, math.huge
        for _, part in ipairs(cachedLootItems) do
            if part and part.Parent then
                local d = (part.Position - myRoot.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    nearest = part
                end
            end
        end
        return nearest, bestDist
    end

    wide(body, "TP to Nearest Matched Item Now", function()
        updateLootTargetList(targetBox.Text)
        local item = getBestLootItem()
        local root = getRoot()
        if item and root then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = item.CFrame + Vector3.new(0, 3.2, 0)
            lootStatus.Text = "Teleported to: " .. item.Name
        else
            lootStatus.Text = "No dictated item/box/treasure found nearby"
        end
    end, true)

    -- Periodic workspace scanner for Loot ESP, Auto-TP & Non-player Anomalies
    local lootAutoTpCooldown = 0
    track(task.spawn(function()
        while not unloaded do
            local myRoot = getRoot()
            local now = os.clock()

            -- 1. Scan dictated loot items when Loot ESP or Auto TP is ON
            if state.lootEsp or state.lootAutoTp then
                local foundParts = {}
                local seenModels = {}
                for _, inst in ipairs(workspace:GetDescendants()) do
                    if inst:IsA("BasePart") and inst.Parent and not isPlayerCharacter(inst) then
                        local model = inst:FindFirstAncestorOfClass("Model")
                        local rootMatch = inst:IsA("BasePart") and not inst:IsA("Terrain") and matchesDictatedName(inst)
                        local modelMatch = model and model ~= workspace and not Players:GetPlayerFromCharacter(model) and matchesDictatedName(model)
                        if rootMatch or modelMatch then
                            local key = (modelMatch and model) or inst
                            if not seenModels[key] and inst.Transparency < 1 then
                                seenModels[key] = true
                                table.insert(foundParts, inst)
                            end
                        end
                    end
                end
                cachedLootItems = foundParts
                lootStatus.Text = "Matched items: " .. tostring(#cachedLootItems)

                if state.lootAutoTp and myRoot and (now - lootAutoTpCooldown) >= 0.65 then
                    local nearest = getBestLootItem()
                    if nearest and nearest.Parent then
                        lootAutoTpCooldown = now
                        myRoot.AssemblyLinearVelocity = Vector3.zero
                        myRoot.CFrame = nearest.CFrame + Vector3.new(0, 3.2, 0)
                    end
                end
            else
                cachedLootItems = {}
            end

            -- 2. Update Player Roles
            for player, entry in pairs(espObjects) do
                local roleName, roleColor = detectPlayerRole(player)
                entry.role = roleName
                entry.roleColor = roleColor
            end

            -- 3. Sync Loot ESP visual objects (labels + highlights)
            local activeSet = {}
            if state.lootEsp then
                for _, part in ipairs(cachedLootItems) do
                    activeSet[part] = true
                    if not lootEspObjects[part] then
                        local hl = makeRoleHighlight()
                        hl.FillColor = Color3.fromRGB(255, 215, 65)
                        hl.FillTransparency = 0.55
                        local lbl = make("TextLabel", {
                            BackgroundTransparency = 1,
                            Size = UDim2.fromOffset(220, 20),
                            AnchorPoint = Vector2.new(0.5, 1),
                            Font = Enum.Font.GothamBold,
                            Text = part.Name,
                            TextColor3 = Color3.fromRGB(255, 225, 95),
                            TextSize = 12,
                            TextStrokeTransparency = 0.15,
                            TextStrokeColor3 = Color3.new(0, 0, 0),
                            Visible = false,
                            ZIndex = 3,
                        }, ui.espOverlay)
                        lootEspObjects[part] = { highlight = hl, label = lbl }
                    end
                end
            end
            for part, obj in pairs(lootEspObjects) do
                if not activeSet[part] or not part.Parent then
                    if obj.highlight then obj.highlight:Destroy() end
                    if obj.label then obj.label:Destroy() end
                    lootEspObjects[part] = nil
                end
            end

            -- 4. Scan non-player Anomaly models in workspace
            local activeAnoms = {}
            if state.espMaster and state.espRoles then
                for _, inst in ipairs(workspace:GetChildren()) do
                    if inst:IsA("Model") and not Players:GetPlayerFromCharacter(inst) and not isPlayerCharacter(inst) then
                        local lower = inst.Name:lower()
                        if lower:find("anomaly") or lower:find("entity") or lower:find("monster") or lower:find("creature") then
                            local anchor = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
                            if anchor then
                                activeAnoms[inst] = anchor
                                if not anomalyEspObjects[inst] then
                                    local hl = makeRoleHighlight()
                                    hl.FillColor = ROLE_COLORS.Anomaly
                                    local lbl = make("TextLabel", {
                                        BackgroundTransparency = 1,
                                        Size = UDim2.fromOffset(220, 20),
                                        AnchorPoint = Vector2.new(0.5, 1),
                                        Font = Enum.Font.GothamBold,
                                        Text = "[ANOMALY] " .. inst.Name,
                                        TextColor3 = ROLE_COLORS.Anomaly,
                                        TextSize = 13,
                                        TextStrokeTransparency = 0.15,
                                        TextStrokeColor3 = Color3.new(0, 0, 0),
                                        Visible = false,
                                        ZIndex = 3,
                                    }, ui.espOverlay)
                                    anomalyEspObjects[inst] = { highlight = hl, label = lbl, part = anchor }
                                else
                                    anomalyEspObjects[inst].part = anchor
                                end
                            end
                        end
                    end
                end
            end
            for model, obj in pairs(anomalyEspObjects) do
                if not activeAnoms[model] or not model.Parent then
                    if obj.highlight then obj.highlight:Destroy() end
                    if obj.label then obj.label:Destroy() end
                    anomalyEspObjects[model] = nil
                end
            end

            task.wait(0.5)
        end
    end))

    -- Auto Collect & Auto Farm Section (Coins, Gems, Auto Loot, Auto Mine Stones, Auto Chop Trees)
    local farmBody = section(ui.pages.Visual, "Auto Collect & Auto Farm")
    local farmStatus = label(farmBody, "Auto-Farm: Idle", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)

    local FARM_KEYWORDS = {
        coins = { "coin", "cash", "money", "dollar", "gold", "token", "buck", "credit", "doubloon", "currency" },
        gems = { "gem", "diamond", "ruby", "emerald", "sapphire", "crystal", "jewel", "shard", "pearl", "amethyst" },
        loot = { "loot", "drop", "chest", "treasure", "bag", "crate", "present", "orb", "reward", "pickup", "gift" },
        mine = { "stone", "rock", "ore", "mine", "coal", "iron", "copper", "boulder", "node", "mineral" },
        chop = { "tree", "wood", "log", "oak", "pine", "palm", "birch", "timber", "trunk" },
    }
    local MINE_TOOL_KEYS = { "pick", "pickaxe", "drill", "hammer", "mine", "mattock" }
    local CHOP_TOOL_KEYS = { "axe", "hatchet", "chainsaw", "saw", "lumber", "sword", "blade" }

    local function matchesKeywords(name, list)
        local low = name:lower()
        for _, kw in ipairs(list) do
            if low:find(kw, 1, true) then return true end
        end
        return false
    end

    local function equipMatchingTool(toolKeywords)
        local char = getCharacter()
        local hum = getHumanoid()
        if not char or not hum then return nil end
        local equipped = char:FindFirstChildOfClass("Tool")
        if equipped and matchesKeywords(equipped.Name, toolKeywords) then
            return equipped
        end
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") and matchesKeywords(t.Name, toolKeywords) then
                    pcall(function() hum:EquipTool(t) end)
                    return t
                end
            end
        end
        return equipped
    end

    local function triggerPromptsNear(part)
        local container = part.Parent
        local triggered = false
        local function firePromptsIn(parentObj)
            if not parentObj then return end
            for _, d in ipairs(parentObj:GetDescendants()) do
                if d:IsA("ProximityPrompt") and d.Enabled then
                    pcall(function()
                        d:InputHoldBegin()
                        task.delay(math.max(0.05, d.HoldDuration or 0.1), function()
                            pcall(function() d:InputHoldEnd() end)
                        end)
                    end)
                    triggered = true
                end
            end
        end
        firePromptsIn(part)
        if container and container:IsA("Model") then
            firePromptsIn(container)
        end
        return triggered
    end

    local function findNearestMatchingTarget(categoryKey)
        local myRoot = getRoot()
        if not myRoot then return nil, math.huge end
        local list = FARM_KEYWORDS[categoryKey]
        local bestPart, bestDist = nil, math.huge
        for _, inst in ipairs(workspace:GetDescendants()) do
            if inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Parent and not isPlayerCharacter(inst) and inst.Name ~= "QuiSafetyBlock" then
                if inst.Transparency < 1 and matchesKeywords(inst.Name, list) then
                    local d = (inst.Position - myRoot.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = inst
                    end
                end
            end
        end
        return bestPart, bestDist
    end

    toggleRow(farmBody, "Auto Collect Coins", function(on) state.autoCoins = on end)
    toggleRow(farmBody, "Auto Collect Gems", function(on) state.autoGems = on end)
    toggleRow(farmBody, "Auto Loot (Drops / Chests)", function(on) state.autoLoot = on end)
    toggleRow(farmBody, "Auto Mine Stones / Ores", function(on) state.autoMine = on end)
    toggleRow(farmBody, "Auto Chop Trees / Wood", function(on) state.autoChop = on end)

    -- Auto-Farm execution loop
    track(task.spawn(function()
        while not unloaded do
            local myRoot = getRoot()
            local myHum = getHumanoid()
            if myRoot and myHum and myHum.Health > 0 then
                local didWork = false
                local pickupCategories = {}
                if state.autoCoins then table.insert(pickupCategories, { key = "coins", label = "Coin" }) end
                if state.autoGems then table.insert(pickupCategories, { key = "gems", label = "Gem" }) end
                if state.autoLoot then table.insert(pickupCategories, { key = "loot", label = "Loot" }) end

                for _, cat in ipairs(pickupCategories) do
                    local target, dist = findNearestMatchingTarget(cat.key)
                    if target and target.Parent and dist < 1200 then
                        didWork = true
                        farmStatus.Text = "Auto Collecting " .. cat.label .. ": " .. target.Name
                        myRoot.AssemblyLinearVelocity = Vector3.zero
                        myRoot.CFrame = target.CFrame + Vector3.new(0, 1.5, 0)
                        triggerPromptsNear(target)
                        break
                    end
                end

                if not didWork and (state.autoMine or state.autoChop) then
                    local farmTasks = {}
                    if state.autoMine then table.insert(farmTasks, { key = "mine", label = "Mining", tools = MINE_TOOL_KEYS }) end
                    if state.autoChop then table.insert(farmTasks, { key = "chop", label = "Chopping", tools = CHOP_TOOL_KEYS }) end
                    for _, taskDef in ipairs(farmTasks) do
                        local target, dist = findNearestMatchingTarget(taskDef.key)
                        if target and target.Parent and dist < 2000 then
                            didWork = true
                            farmStatus.Text = "Auto " .. taskDef.label .. ": " .. target.Name
                            equipMatchingTool(taskDef.tools)
                            local pos = target.Position + Vector3.new(3.5, 2, 3.5)
                            myRoot.AssemblyLinearVelocity = Vector3.zero
                            myRoot.CFrame = CFrame.lookAt(pos, target.Position)
                            triggerPromptsNear(target)
                            local held = getCharacter() and getCharacter():FindFirstChildOfClass("Tool")
                            if held then
                                pcall(function() held:Activate() end)
                            end
                            break
                        end
                    end
                end

                -- Auto Loot Anything (works across RPGs, Simulators, Dungeons, Survival, Dropped Tools & Prompt Loot)
                if not didWork and state.autoLootAnything then
                    local range = state.autoLootRange
                    local myPos = myRoot.Position
                    local bestPos, bestLabel, bestDist = nil, nil, range

                    -- Layer 1: Dropped Tools & unanchored pickup parts in workspace
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        if not isPlayerCharacter(inst) and inst.Parent and inst.Name ~= "QuiSafetyBlock" and inst.Name ~= "QuiWaterPad" and inst.Name ~= "QuiLavaPad" then
                            if inst:IsA("Tool") then
                                local h = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart")
                                if h and not h:IsDescendantOf(getCharacter() or workspace) then
                                    local d = (h.Position - myPos).Magnitude
                                    if d < bestDist then
                                        bestDist = d
                                        bestPos = h.CFrame
                                        bestLabel = "Tool: " .. inst.Name
                                    end
                                end
                            elseif inst:IsA("ProximityPrompt") and inst.Enabled and inst.Parent and inst.Parent:IsA("BasePart") then
                                local pPart = inst.Parent
                                local actionText = ((inst.ObjectText ~= "" and inst.ObjectText) or inst.ActionText or pPart.Name):lower()
                                local allowPrompt = state.autoLootAllPrompts
                                    or actionText:find("loot") or actionText:find("pick") or actionText:find("grab")
                                    or actionText:find("collect") or actionText:find("open") or actionText:find("take")
                                    or actionText:find("claim") or actionText:find("harvest") or actionText:find("chest")
                                    or actionText:find("item") or actionText:find("coin") or actionText:find("gem")
                                    or actionText:find("drop") or actionText:find("treasure") or matchesKeywords(pPart.Name, gadgets.adaptiveKeywords)
                                if allowPrompt then
                                    local d = (pPart.Position - myPos).Magnitude
                                    if d < bestDist then
                                        bestDist = d
                                        bestPos = pPart.CFrame
                                        bestLabel = (inst.ObjectText ~= "" and inst.ObjectText or pPart.Name) .. " [Prompt]"
                                    end
                                end
                            elseif inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Transparency < 1 and inst.Size.Magnitude <= 14 then
                                local hasTouch = inst:FindFirstChildOfClass("TouchTransmitter") ~= nil
                                local nameMatch = matchesKeywords(inst.Name, FARM_KEYWORDS.loot)
                                    or matchesKeywords(inst.Name, FARM_KEYWORDS.coins)
                                    or matchesKeywords(inst.Name, FARM_KEYWORDS.gems)
                                    or matchesKeywords(inst.Name, gadgets.adaptiveKeywords)
                                if hasTouch or nameMatch then
                                    local d = (inst.Position - myPos).Magnitude
                                    if d < bestDist then
                                        bestDist = d
                                        bestPos = inst.CFrame
                                        bestLabel = inst.Name
                                    end
                                end
                            end
                        end
                    end

                    if bestPos and bestLabel then
                        didWork = true
                        farmStatus.Text = "Auto Looting: " .. bestLabel .. " [" .. tostring(math.floor(bestDist)) .. "m]"
                        myRoot.AssemblyLinearVelocity = Vector3.zero
                        myRoot.CFrame = bestPos + Vector3.new(0, 1.5, 0)
                        task.wait(0.06)
                        local nearParams = RaycastParams.new()
                        nearParams.FilterType = Enum.RaycastFilterType.Exclude
                        local ig = {}
                        if getCharacter() then table.insert(ig, getCharacter()) end
                        nearParams.FilterDescendantsInstances = ig
                        local hitNear = workspace:Raycast(myRoot.Position, Vector3.new(0, -5, 0), nearParams)
                        if hitNear and hitNear.Instance then
                            triggerPromptsNear(hitNear.Instance)
                        end
                    end
                end

                if not didWork then
                    farmStatus.Text = (state.autoLootAnything or state.autoCoins or state.autoGems or state.autoLoot or state.autoMine or state.autoChop)
                        and ("Adaptive (" .. GameProfile.genre .. "): Scanning...")
                        or "Auto-Farm: Idle"
                end
            end
            task.wait(0.55)
        end
    end))

    local lootAnyBody = section(ui.pages.Visual, "Auto Loot Anything (Adaptive)")
    local lootRangeBox
    toggleRow(lootAnyBody, "Auto Loot Anything (Items / Drops / Prompts)", function(on)
        state.autoLootAnything = on
        if ui.quickCards.autoLootAnything then ui.quickCards.autoLootAnything.set(on, true) end
    end)
    lootRangeBox = inputRow(lootAnyBody, "Auto Loot Range (studs)", tostring(state.autoLootRange), function(txt)
        local n = tonumber(txt)
        state.autoLootRange = n and math.clamp(n, 20, 3000) or 500
        lootRangeBox.Text = tostring(state.autoLootRange)
    end)
    toggleRow(lootAnyBody, "Loot Any ProximityPrompt (All)", function(on)
        state.autoLootAllPrompts = on
    end)
end

-- Visual Tab: ESP Display Options
do
    local body = section(ui.pages.Visual, "ESP Display Options")
    local syncMaster = function()
        if espControls.master then espControls.master.set(state.espMaster, true) end
        if ui.quickCards.espMaster then ui.quickCards.espMaster.set(state.espMaster, true) end
    end

    espControls.master = toggleRow(body, "ESP Master Toggle", function(on)
        state.espMaster = on
        if ui.quickCards.espMaster then ui.quickCards.espMaster.set(on, true) end
        if not on then
            for _, entry in pairs(espObjects) do hideEspEntry(entry) end
        end
    end)

    local items = {
        { "Box", "espBox" },
        { "Skeleton", "espSkeleton" },
        { "Full Highlight", "espHighlight" },
        { "Name", "espName" },
        { "Distance", "espDistance" },
        { "Role ESP (Murder/Sheriff/Imposter/Anomaly)", "espRoles" },
    }
    for _, item in ipairs(items) do
        local text, key = item[1], item[2]
        espControls[key] = toggleRow(body, text, function(on)
            state[key] = on
            if on and key ~= "espRoles" and not state.espMaster then
                state.espMaster = true
                syncMaster()
            end
        end, state[key])
    end
end

-- Combat Tab: Hitbox Expander + Weapon Assist, Anti-Fling, Fling, Select Player
do
    -- 1. Fused Hitbox Expander + Hitbox Hit (Guns/Bullets, Wands, Knives, Axes, Swords)
    local hbBody = section(ui.pages.Combat, "Hitbox Expander + Weapon Hit Fusion")
    local hbSizeBox
    toggleRow(hbBody, "Hitbox Expander + Weapon Hit (All)", function(on)
        state.hitboxOn = on
        applyHitboxes()
    end)
    hbSizeBox = inputRow(hbBody, "Hitbox Size (2–40)", tostring(state.hitboxSize), function(text)
        local n = tonumber(text)
        state.hitboxSize = n and math.clamp(n, 2, 40) or 10
        hbSizeBox.Text = tostring(state.hitboxSize)
        if state.hitboxOn then applyHitboxes() end
    end)
    toggleRow(hbBody, "Gun / Bullet / Wand Projectile Assist", function(on)
        state.hitboxWeaponAssist = on
    end, true)
    toggleRow(hbBody, "Show Visual Hitbox", function(on)
        state.hitboxVisual = on
        if state.hitboxOn then applyHitboxes() end
    end, true)
    toggleRow(hbBody, "Enemies Only (Skip Teammates)", function(on)
        state.targetEnemiesOnly = on
        if state.hitboxOn then applyHitboxes() end
    end)
    toggleRow(hbBody, "Selected Player Only (Off = All)", function(on)
        state.hitboxSelectedOnly = on
        if state.hitboxOn then applyHitboxes() end
    end)

    -- 2. Fling & Player Select TP / Fling
    local flingBody = section(ui.pages.Combat, "Fling & Player Teleport")
    toggleRow(flingBody, "Anti-Fling", function(on)
        state.antiFling = on
        if ui.quickCards.antiFling then ui.quickCards.antiFling.set(on, true) end
    end)
    toggleRow(flingBody, "Fling (Self Spin)", function(on)
        state.flingOn = on
    end)
    toggleRow(flingBody, "Fling Touch", function(on)
        state.flingTouch = on
    end)

    local flingStatus = label(flingBody, "Selected player: None", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)

    -- Selectable Player List
    local listHolder = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 108),
        BackgroundColor3 = DEEP,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, flingBody)
    corner(listHolder, 8)
    stroke(listHolder, accent, 1, 0.35)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
        PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    }, listHolder)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, listHolder)
    ui.playerListFrame = listHolder

    local function refreshPlayerList()
        for _, child in ipairs(ui.playerListFrame:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        ui.playerButtons = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local isSel = (state.selectedPlayer == p)
                local rel = getTeamRelation(p)
                local tag = (rel == "Teammate" and "[TEAM] " or (rel == "Enemy" and hasActiveTeams() and "[ENEMY] " or ""))
                local btn = button(
                    ui.playerListFrame,
                    tag .. p.DisplayName .. " (@" .. p.Name .. ")",
                    UDim2.new(1, 0, 0, 28),
                    UDim2.new(),
                    function()
                        state.selectedPlayer = p
                        flingStatus.Text = "Selected: " .. p.DisplayName
                        for pl, b in pairs(ui.playerButtons) do
                            if pl and pl.Parent then
                                b.BackgroundColor3 = (pl == p) and accent or PANEL2
                            end
                        end
                    end,
                    isSel,
                    12
                )
                ui.playerButtons[p] = btn
            end
        end
        if state.selectedPlayer then
            flingStatus.Text = "Selected: " .. state.selectedPlayer.DisplayName
        else
            flingStatus.Text = "Tap a player below to select"
        end
    end
    refreshPlayerList()
    track(Players.PlayerAdded:Connect(function() task.defer(refreshPlayerList) end))
    track(Players.PlayerRemoving:Connect(function(p)
        if state.selectedPlayer == p then state.selectedPlayer = nil end
        task.defer(refreshPlayerList)
    end))

    local btnRow = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, flingBody)
    button(btnRow, "TP to Player", UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        local target = state.selectedPlayer
        local myRoot = getRoot()
        local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if target and myRoot and tRoot then
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3)
            flingStatus.Text = "Teleported to " .. target.DisplayName
        else
            flingStatus.Text = "Select an alive player first"
        end
    end, true, 13)

    button(btnRow, "TP & Fling Player", UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function()
        if state.flingBusy then return end
        local target = state.selectedPlayer
        local myRoot = getRoot()
        local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if not target or not myRoot or not tRoot then
            flingStatus.Text = "Select an alive player first"
            return
        end
        state.flingBusy = true
        local returnCF = myRoot.CFrame
        flingStatus.Text = "Flinging " .. target.DisplayName .. "..."
        task.spawn(function()
            local startT = os.clock()
            while not unloaded and state.flingBusy and (os.clock() - startT) < 1.8 do
                local mr = getRoot()
                local tr = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                if not mr or not tr then break end
                mr.CFrame = tr.CFrame
                task.wait()
            end
            local mr = getRoot()
            if mr and returnCF then
                mr.AssemblyLinearVelocity = Vector3.zero
                mr.AssemblyAngularVelocity = Vector3.zero
                mr.CFrame = returnCF
            end
            state.flingBusy = false
            flingStatus.Text = "Done — returned to original spot"
        end)
    end, false, 13)

    -- 2b. Player Troll Controls (22 Clean Crazy Modes in a scrollable panel + Clone Swarm + Self Size)
    local trollControls = {}
    local trollStatus = label(flingBody, "Troll mode: Off", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)

    local trollScroll = make("ScrollingFrame", {
        Name = "TrollList",
        Size = UDim2.new(1, 0, 0, 178),
        BackgroundColor3 = PANEL2,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        ScrollBarThickness = 5,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, flingBody)
    corner(trollScroll, 10)
    stroke(trollScroll, BORDER, 1, 0.35)
    make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, trollScroll)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
        PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10),
    }, trollScroll)

    local ALL_TROLL_KEYS = {
        "trollFlyWith", "trollBuzz", "trollRoadblock", "trollPeekaboo", "trollSatellite",
        "trollTripwire", "trollPingPong", "trollMirror",
        "trollSitSide", "trollShoulder", "trollSitFront", "trollUnderFeet",
        "trollStickBack", "trollHeadSit", "trollTotem", "trollHelicopter",
        "trollElevator", "trollBeyblade", "trollAnkleOrbit", "trollYoYo",
        "trollPogo", "trollStatue", "trollFlicker",
        "trollCrab", "trollUpsideDown", "trollFaceBack", "trollOrbit",
        "trollMimic", "trollRagdoll",
    }

    stopAllTrolls = function(exceptKey)
        for _, k in ipairs(ALL_TROLL_KEYS) do
            if k ~= exceptKey then
                state[k] = false
                if trollControls[k] then
                    trollControls[k].set(false, true)
                end
            end
        end
        if not exceptKey then
            local h = getHumanoid()
            local r = getRoot()
            if h then
                h.Sit = false
                h.PlatformStand = false
            end
            if r then
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end
            trollStatus.Text = "Troll mode: Off"
        end
    end

    local function enableTrollMode(stateKey, labelName, on)
        if not on then
            state[stateKey] = false
            local h = getHumanoid()
            local r = getRoot()
            if h then
                h.Sit = false
                h.PlatformStand = false
            end
            if r then
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end
            trollStatus.Text = "Troll mode: Off"
            return
        end
        if state.fly then stopFly() end
        stopAllTrolls(stateKey)
        if stateKey == "trollRagdoll" then
            state.trollRagdoll = true
            trollStatus.Text = "Troll mode: Ragdoll Worm (move to tumble!)"
            return
        end
        local target = state.selectedPlayer
        local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if not target or not tRoot then
            state[stateKey] = false
            if trollControls[stateKey] then trollControls[stateKey].set(false, true) end
            trollStatus.Text = "Select an alive player first"
            return
        end
        state[stateKey] = true
        if stateKey == "trollFlyWith" then
            pcall(function()
                tRoot.CFrame = tRoot.CFrame + Vector3.new(0, 2.6, 0)
                tRoot.AssemblyLinearVelocity = Vector3.zero
            end)
        end
        trollStatus.Text = "Troll: " .. labelName .. " -> " .. target.DisplayName
    end

    local TROLL_DEFS = {
        { "Annoying: Fly With Player (Carpet)", "trollFlyWith", "Fly With Player" },
        { "Annoying: Microwave Buzz (Face)", "trollBuzz", "Microwave Buzz" },
        { "Annoying: Roadblock Freeze (Front)", "trollRoadblock", "Roadblock Freeze" },
        { "Annoying: Peek-a-Boo Pop", "trollPeekaboo", "Peek-a-Boo Pop" },
        { "Annoying: Ping-Pong Front/Back", "trollPingPong", "Ping-Pong" },
        { "Annoying: Ankle Tripwire", "trollTripwire", "Ankle Tripwire" },
        { "Annoying: Satellite Dive Orbit", "trollSatellite", "Satellite Dive" },
        { "Annoying: Upside-Down Mirror", "trollMirror", "Upside-Down Mirror" },
        { "Sit on Side (Shoulder/Side)", "trollSitSide", "Sit on Side" },
        { "Shoulder Parrot (Left Shoulder)", "trollShoulder", "Shoulder Parrot" },
        { "Sit in Front", "trollSitFront", "Sit in Front" },
        { "Lay Below Feet", "trollUnderFeet", "Lay Below Feet" },
        { "Stick to Player (Back)", "trollStickBack", "Stick to Back" },
        { "Head Sit", "trollHeadSit", "Head Sit" },
        { "Totem Pole Stack (On Head)", "trollTotem", "Totem Pole" },
        { "Spin-Copter Above Head", "trollHelicopter", "Spin-Copter" },
        { "Helicopter Elevator (Up/Down)", "trollElevator", "Elevator Spin" },
        { "Beyblade Whirlwind Orbit", "trollBeyblade", "Beyblade" },
        { "Ankle Biter Orbit", "trollAnkleOrbit", "Ankle Orbit" },
        { "Yo-Yo Boomerang", "trollYoYo", "Yo-Yo" },
        { "Pogo Stick Bounce", "trollPogo", "Pogo Bounce" },
        { "Floating Statue (Frozen)", "trollStatue", "Floating Statue" },
        { "Chaos Corner Flicker", "trollFlicker", "Corner Flicker" },
        { "Backwards Crab Slide", "trollCrab", "Crab Slide" },
        { "Upside-Down Hang", "trollUpsideDown", "Upside-Down" },
        { "Reverse Shadow (Stare)", "trollFaceBack", "Reverse Shadow" },
        { "Orbit Player", "trollOrbit", "Orbit Player" },
        { "Mimic Movement", "trollMimic", "Mimic Player" },
        { "Ragdoll Worm", "trollRagdoll", "Ragdoll Worm" },
    }
    for _, td in ipairs(TROLL_DEFS) do
        trollControls[td[2]] = toggleRow(trollScroll, "Troll: " .. td[1], function(on)
            enableTrollMode(td[2], td[3], on)
        end)
    end

    -- Clone Swarm & Self Scale Trolls
    local clearClones
    local cloneRow = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, flingBody)
    button(cloneRow, "Spawn Clone Swarm", UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        local char = getCharacter()
        if not char then
            trollStatus.Text = "Character not available for clones"
            return
        end
        if clearClones then clearClones() end
        local baseCF = char:GetPivot()
        for i = 1, 5 do
            local ok, clone = pcall(function() return char:Clone() end)
            if ok and clone then
                for _, d in ipairs(clone:GetDescendants()) do
                    if d:IsA("BasePart") then
                        d.CanCollide = false
                        d.Anchored = true
                        d.Massless = true
                    elseif d:IsA("Script") or d:IsA("LocalScript") then
                        d:Destroy()
                    end
                end
                clone.Name = "QuiClone_" .. tostring(i)
                clone:PivotTo(baseCF * CFrame.new(math.cos(i) * 4, 0, math.sin(i) * 4))
                clone.Parent = workspace
                table.insert(gadgets.clones, { model = clone, idx = i })
            end
        end
        trollStatus.Text = "Spawned " .. tostring(#gadgets.clones) .. " orbiting clones!"
    end, true, 12)
    button(cloneRow, "Clear Clones", UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function()
        if clearClones then clearClones() end
        trollStatus.Text = "Clones cleared"
    end, false, 12)

    clearClones = function()
        for _, entry in ipairs(gadgets.clones) do
            if entry.model and entry.model.Parent then
                entry.model:Destroy()
            end
        end
        table.clear(gadgets.clones)
    end

    -- Self Scale (Tiny / Normal / Giant local R15 scale troll)
    local function applySelfScale(mode)
        state.selfScale = mode
        local hum = getHumanoid()
        if not hum then
            trollStatus.Text = "Character not available"
            return
        end
        local val = (mode == "Tiny" and 0.45) or (mode == "Giant" and 2.1) or 1
        local applied = false
        for _, scaleName in ipairs({ "BodyDepthScale", "BodyHeightScale", "BodyWidthScale", "BodyHeadScale" }) do
            local ns = hum:FindFirstChild(scaleName)
            if ns and ns:IsA("NumberValue") then
                ns.Value = val
                applied = true
            end
        end
        trollStatus.Text = applied
            and ("Self size set to: " .. mode)
            or "Self Size requires an R15 avatar"
    end

    local sizeRow = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, flingBody)
    button(sizeRow, "Tiny", UDim2.new(0.333, -3, 1, 0), UDim2.fromOffset(0, 0), function() applySelfScale("Tiny") end, false, 12)
    button(sizeRow, "Normal", UDim2.new(0.334, 0, 1, 0), UDim2.new(0.333, 0, 0, 0), function() applySelfScale("Normal") end, true, 12)
    button(sizeRow, "Giant", UDim2.new(0.333, -3, 1, 0), UDim2.new(0.667, 3, 0, 0), function() applySelfScale("Giant") end, false, 12)

    wide(flingBody, "Stop All Trolls", function()
        stopAllTrolls(nil)
    end, false)

    -- Continuous Heartbeat loop for all 21 Target Trolls & Clone Swarm animation
    track(RunService.Heartbeat:Connect(function()
        -- Animate Fake Clone Swarm (orbits target if selected, otherwise orbits you!)
        if #gadgets.clones > 0 then
            local anchorRoot = (state.selectedPlayer and state.selectedPlayer.Character and state.selectedPlayer.Character:FindFirstChild("HumanoidRootPart"))
                or getRoot()
            if anchorRoot then
                local t = os.clock() * 3.8
                for _, entry in ipairs(gadgets.clones) do
                    if entry.model and entry.model.Parent then
                        local a = t + (entry.idx * (math.pi * 2 / #gadgets.clones))
                        local r = 4.5 + math.sin(t * 1.5 + entry.idx) * 1.2
                        local pos = anchorRoot.Position + Vector3.new(math.cos(a) * r, 0.5 + math.abs(math.sin(t * 4 + entry.idx)) * 1.5, math.sin(a) * r)
                        entry.model:PivotTo(CFrame.lookAt(pos, anchorRoot.Position))
                    end
                end
            end
        end

        local anyTargetTroll = false
        for _, k in ipairs(ALL_TROLL_KEYS) do
            if k ~= "trollRagdoll" and state[k] then
                anyTargetTroll = true
                break
            end
        end
        if not anyTargetTroll then return end

        local target = state.selectedPlayer
        local myRoot = getRoot()
        local myHum = getHumanoid()
        local tChar = target and target.Character
        local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")

        if not target or not tChar or not tRoot or not tHum or tHum.Health <= 0 or not myRoot or not myHum or myHum.Health <= 0 then
            stopAllTrolls(nil)
            trollStatus.Text = "Target unavailable — troll stopped"
            return
        end

        local now = os.clock()
        myRoot.AssemblyLinearVelocity = Vector3.zero
        myRoot.AssemblyAngularVelocity = Vector3.zero

        if state.trollFlyWith then
            myHum.Sit = false
            myHum.PlatformStand = true
            pcall(function()
                myHum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                myHum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            end)
            local tPos = tRoot.Position
            local carpetPos = Vector3.new(tPos.X, tPos.Y - 2.65, tPos.Z)
            myRoot.CFrame = CFrame.new(carpetPos) * CFrame.Angles(math.rad(90), 0, 0)
            myRoot.AssemblyLinearVelocity = Vector3.new(tRoot.AssemblyLinearVelocity.X, 0, tRoot.AssemblyLinearVelocity.Z)
            myRoot.AssemblyAngularVelocity = Vector3.zero
        elseif state.trollBuzz then
            myHum.Sit = false
            myHum.PlatformStand = false
            local head = tChar:FindFirstChild("Head") or tRoot
            local buzzPos = head.Position + Vector3.new(math.sin(now * 18) * 1.15, math.cos(now * 24) * 0.45, math.cos(now * 15) * 1.15)
            myRoot.CFrame = CFrame.lookAt(buzzPos, head.Position)
        elseif state.trollRoadblock then
            myHum.Sit = false
            myHum.PlatformStand = false
            local moveDir = tHum.MoveDirection
            local frontDir = moveDir.Magnitude > 0.05 and moveDir.Unit or (tRoot.CFrame.LookVector * Vector3.new(1, 0, 1))
            if frontDir.Magnitude < 0.01 then frontDir = Vector3.new(0, 0, -1) end
            local blockPos = tRoot.Position + frontDir.Unit * 1.75
            myRoot.CFrame = CFrame.lookAt(blockPos, Vector3.new(tRoot.Position.X, blockPos.Y, tRoot.Position.Z))
        elseif state.trollPeekaboo then
            myHum.Sit = false
            myHum.PlatformStand = false
            local frontDir = Vector3.new(tRoot.CFrame.LookVector.X, 0, tRoot.CFrame.LookVector.Z)
            if frontDir.Magnitude < 0.01 then frontDir = Vector3.new(0, 0, -1) end
            local showFront = (now % 1.05) < 0.42
            local pPos = tRoot.Position + frontDir.Unit * (showFront and 2.1 or -3.4) + Vector3.new(0, showFront and 0.6 or 0, 0)
            myRoot.CFrame = CFrame.lookAt(pPos, Vector3.new(tRoot.Position.X, pPos.Y, tRoot.Position.Z))
        elseif state.trollPingPong then
            myHum.Sit = false
            myHum.PlatformStand = false
            local frontDir = Vector3.new(tRoot.CFrame.LookVector.X, 0, tRoot.CFrame.LookVector.Z)
            if frontDir.Magnitude < 0.01 then frontDir = Vector3.new(0, 0, -1) end
            local isFront = (math.floor(now * 3.5) % 2) == 0
            local pPos = tRoot.Position + frontDir.Unit * (isFront and 2.2 or -2.4)
            myRoot.CFrame = CFrame.lookAt(pPos, Vector3.new(tRoot.Position.X, pPos.Y, tRoot.Position.Z))
        elseif state.trollTripwire then
            myHum.Sit = false
            myHum.PlatformStand = true
            local moveDir = tHum.MoveDirection
            local frontDir = moveDir.Magnitude > 0.05 and moveDir.Unit or (tRoot.CFrame.LookVector * Vector3.new(1, 0, 1))
            if frontDir.Magnitude < 0.01 then frontDir = Vector3.new(0, 0, -1) end
            local tripPos = tRoot.Position + frontDir.Unit * 1.75 - Vector3.new(0, 2.55, 0)
            myRoot.CFrame = CFrame.lookAt(tripPos, tripPos + frontDir.Unit) * CFrame.Angles(0, 0, math.rad(90))
        elseif state.trollSatellite then
            myHum.Sit = false
            myHum.PlatformStand = true
            local a = now * 4.4
            local r = 4.0
            local pos = tRoot.Position + Vector3.new(math.cos(a) * r, math.sin(a) * r + 1.2, math.sin(a) * (r * 0.45))
            myRoot.CFrame = CFrame.lookAt(pos, tRoot.Position)
        elseif state.trollMirror then
            myHum.Sit = false
            myHum.PlatformStand = true
            local frontDir = Vector3.new(tRoot.CFrame.LookVector.X, 0, tRoot.CFrame.LookVector.Z)
            if frontDir.Magnitude < 0.01 then frontDir = Vector3.new(0, 0, -1) end
            local mPos = tRoot.Position + frontDir.Unit * 2.6 + Vector3.new(0, 2.6, 0)
            myRoot.CFrame = CFrame.lookAt(mPos, tRoot.Position + Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.pi)
        elseif state.trollSitSide then
            myHum.PlatformStand = false
            myRoot.CFrame = tRoot.CFrame * CFrame.new(1.85, 0.35, 0) * CFrame.Angles(0, -math.pi / 2, 0)
            if not myHum.Sit then myHum.Sit = true end
        elseif state.trollShoulder then
            myHum.Sit = false
            myHum.PlatformStand = false
            myRoot.CFrame = tRoot.CFrame * CFrame.new(-1.55, 1.8, 0) * CFrame.Angles(0, -math.pi / 4, 0)
        elseif state.trollSitFront then
            myHum.PlatformStand = false
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0.35, -2.15) * CFrame.Angles(0, math.pi, 0)
            if not myHum.Sit then myHum.Sit = true end
        elseif state.trollUnderFeet then
            myHum.Sit = false
            myHum.PlatformStand = true
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, -2.85, 0) * CFrame.Angles(math.rad(90), 0, 0)
        elseif state.trollStickBack then
            myHum.Sit = false
            myHum.PlatformStand = false
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 1.35)
        elseif state.trollHeadSit then
            local head = tChar:FindFirstChild("Head") or tRoot
            myHum.PlatformStand = false
            myRoot.CFrame = head.CFrame * CFrame.new(0, 1.65, 0)
            if not myHum.Sit then myHum.Sit = true end
        elseif state.trollTotem then
            local head = tChar:FindFirstChild("Head") or tRoot
            myHum.Sit = false
            myHum.PlatformStand = false
            myRoot.CFrame = CFrame.lookAt(head.Position + Vector3.new(0, 3.6, 0), head.Position + head.CFrame.LookVector * 5 + Vector3.new(0, 3.6, 0))
        elseif state.trollHelicopter then
            myHum.Sit = false
            myHum.PlatformStand = true
            myRoot.CFrame = CFrame.new(tRoot.Position + Vector3.new(0, 4.3, 0)) * CFrame.Angles(math.rad(90), now * 14, 0)
        elseif state.trollElevator then
            myHum.Sit = false
            myHum.PlatformStand = true
            local hOff = 2.8 + (math.sin(now * 2.4) + 1) * 4.5
            myRoot.CFrame = CFrame.new(tRoot.Position + Vector3.new(0, hOff, 0)) * CFrame.Angles(math.rad(90), now * 11, 0)
        elseif state.trollBeyblade then
            myHum.Sit = false
            myHum.PlatformStand = true
            local a = now * 9
            local pos = tRoot.Position + Vector3.new(math.cos(a) * 3.2, -0.5, math.sin(a) * 3.2)
            myRoot.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(90), now * 26, 0)
        elseif state.trollAnkleOrbit then
            myHum.Sit = false
            myHum.PlatformStand = true
            local a = now * 5.2
            local pos = tRoot.Position + Vector3.new(math.cos(a) * 2.4, -2.5, math.sin(a) * 2.4)
            myRoot.CFrame = CFrame.lookAt(pos, tRoot.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(math.rad(90), 0, 0)
        elseif state.trollYoYo then
            myHum.Sit = false
            myHum.PlatformStand = false
            local dist = 2.0 + math.abs(math.sin(now * 3.6)) * 7.5
            local pos = tRoot.Position + tRoot.CFrame.LookVector * dist + Vector3.new(0, 0.8, 0)
            myRoot.CFrame = CFrame.lookAt(pos, tRoot.Position)
        elseif state.trollPogo then
            myHum.Sit = false
            myHum.PlatformStand = false
            local bounce = math.abs(math.sin(now * 6.5)) * 4.2
            myRoot.CFrame = CFrame.lookAt(tRoot.Position + Vector3.new(2.3, bounce, 0), tRoot.Position)
        elseif state.trollStatue then
            myHum.Sit = false
            myHum.PlatformStand = true
            local pos = tRoot.Position + tRoot.CFrame.LookVector * 3.4 + Vector3.new(0, 1.8, 0)
            myRoot.CFrame = CFrame.lookAt(pos, tRoot.Position + Vector3.new(0, 1.8, 0))
        elseif state.trollFlicker then
            myHum.Sit = false
            myHum.PlatformStand = false
            local corners = {
                Vector3.new(0, 0.4, -2.5),
                Vector3.new(2.5, 0.4, 0),
                Vector3.new(0, 0.4, 2.5),
                Vector3.new(-2.5, 0.4, 0),
            }
            local idx = (math.floor(now * 3.0) % 4) + 1
            myRoot.CFrame = tRoot.CFrame * CFrame.new(corners[idx])
        elseif state.trollCrab then
            myHum.PlatformStand = false
            local slide = math.sin(now * 7.5) * 2.6
            myRoot.CFrame = tRoot.CFrame * CFrame.new(slide, 0.35, -2.4) * CFrame.Angles(0, math.pi / 2, 0)
            if not myHum.Sit then myHum.Sit = true end
        elseif state.trollUpsideDown then
            myHum.Sit = false
            myHum.PlatformStand = true
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 4.2, 0) * CFrame.Angles(0, 0, math.pi)
        elseif state.trollFaceBack then
            myHum.Sit = false
            myHum.PlatformStand = false
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, -2.6) * CFrame.Angles(0, math.pi, 0)
        elseif state.trollOrbit then
            myHum.Sit = false
            myHum.PlatformStand = false
            local angle = now * 3.2
            local orbitPos = tRoot.Position + Vector3.new(math.cos(angle) * 4.2, 0.85, math.sin(angle) * 4.2)
            myRoot.CFrame = CFrame.lookAt(orbitPos, tRoot.Position)
        elseif state.trollMimic then
            local dir = tHum.MoveDirection
            if dir.Magnitude > 0.05 then
                myRoot.AssemblyLinearVelocity = Vector3.new(dir.X * tHum.WalkSpeed, myRoot.AssemblyLinearVelocity.Y, dir.Z * tHum.WalkSpeed)
            end
            if tHum:GetState() == Enum.HumanoidStateType.Jumping and myHum:GetState() ~= Enum.HumanoidStateType.Jumping then
                myHum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
            if tHum.Sit ~= myHum.Sit then
                myHum.Sit = tHum.Sit
            end
        end
    end))

    -- 3. Movement Tab: Disaster Survival Safety Block Control
    local blkBody = section(ui.pages.Movement, "Survival Safety Block & Debris")
    local blockToggleCtrl = toggleRow(blkBody, "Safety Ride Block", function(on)
        state.blockOn = on
        if on then
            ensureSafetyBlock(0)
        else
            destroySafetyBlock()
        end
    end)
    toggleRow(blkBody, "Block Follows Feet", function(on)
        state.blockFollow = on
    end, true)
    toggleRow(blkBody, "Debris Shield (Anti-Debris)", function(on)
        state.debrisShield = on
    end)

    local blkRow = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, blkBody)
    button(blkRow, "Raise Block (+15)", UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        state.blockOn = true
        blockToggleCtrl.set(true, true)
        ensureSafetyBlock(15)
    end, true, 12)
    button(blkRow, "Lower Block (-15)", UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function()
        if state.blockOn then ensureSafetyBlock(-15) end
    end, false, 12)

    -- 4. Movement Tab: Dead Block Rider (Separate from Grab Lock: Single dead/static/loose block — Ride On Top OR Hover Follow!)
    local deadBody = section(ui.pages.Movement, "Dead Block Rider (Single Block)")
    local deadStatus = label(deadBody, "Dead Block Rider: Off", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)
    local deadSelBox = nil

    local function clearDeadBlockSelection()
        gadgets.deadBlockPart = nil
        state.deadBlockTarget = nil
        if deadSelBox and deadSelBox.Parent then
            deadSelBox:Destroy()
            deadSelBox = nil
        end
    end

    local function selectDeadBlock(part)
        clearDeadBlockSelection()
        if not part or not part:IsA("BasePart") or part:IsA("Terrain") or part.Name == "QuiSafetyBlock" or part.Name == "QuiWaterPad" or part.Name == "QuiLavaPad" or isPlayerCharacter(part) then
            deadStatus.Text = "Invalid dead block"
            return false
        end
        local s = part.Size
        if s.X > 45 or s.Y > 45 or s.Z > 45 then
            deadStatus.Text = "Block too large (max 45 studs)"
            return false
        end
        gadgets.deadBlockPart = part
        state.deadBlockTarget = part
        deadSelBox = make("SelectionBox", {
            Adornee = part,
            Color3 = Color3.fromRGB(255, 190, 55),
            LineThickness = 0.09,
        }, highlightFolder)
        deadStatus.Text = "Locked: " .. part.Name .. (state.deadBlockRideOnTop and " (Riding On Top)" or " (Hover Follow)")
        return true
    end

    local function findNearestDeadBlock()
        local root = getRoot()
        if not root then return nil end
        local best, bestDist = nil, state.deadBlockRange
        for _, inst in ipairs(workspace:GetDescendants()) do
            if inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Transparency < 1
                and inst.Name ~= "QuiSafetyBlock" and inst.Name ~= "QuiWaterPad" and inst.Name ~= "QuiLavaPad"
                and not isPlayerCharacter(inst) and not inst:IsDescendantOf(getCharacter() or workspace) then
                local s = inst.Size
                if s.X <= 45 and s.Y <= 45 and s.Z <= 45 and s.X >= 0.8 and s.Y >= 0.4 and s.Z >= 0.8 then
                    -- Prefer loose/unanchored dead blocks first, or any small single block nearby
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

    local function pickDeadBlockByTap()
        local cam = getCamera()
        if not cam then return nil end
        local mp = UserInputService:GetMouseLocation()
        local ray = cam:ViewportPointToRay(mp.X, mp.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ig = {}
        if getCharacter() then table.insert(ig, getCharacter()) end
        params.FilterDescendantsInstances = ig
        local res = workspace:Raycast(ray.Origin, ray.Direction * state.deadBlockRange, params)
        if res and res.Instance and res.Instance:IsA("BasePart") then
            return res.Instance
        end
        return nil
    end

    -- Mouse/Tap block picker when Dead Block Rider tap mode is armed
    gadgets.deadBlockPickArmed = false
    track(UserInputService.InputBegan:Connect(function(input, gp)
        if gp or not gadgets.deadBlockPickArmed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            gadgets.deadBlockPickArmed = false
            local hit = pickDeadBlockByTap()
            if hit then
                selectDeadBlock(hit)
                if not state.deadBlockRider then
                    state.deadBlockRider = true
                end
            else
                deadStatus.Text = "No single block tapped within " .. tostring(state.deadBlockRange) .. " studs"
            end
        end
    end))

    toggleRow(deadBody, "Dead Block Rider (Single Block)", function(on)
        state.deadBlockRider = on
        if on then
            if not gadgets.deadBlockPart or not gadgets.deadBlockPart.Parent then
                local nearest = findNearestDeadBlock()
                if nearest then
                    selectDeadBlock(nearest)
                else
                    deadStatus.Text = "Active — tap 'Tap to Pick Block' to choose one"
                end
            end
        else
            clearDeadBlockSelection()
            deadStatus.Text = "Dead Block Rider: Off"
        end
    end)
    toggleRow(deadBody, "Ride On Top (Off = Hover Follow)", function(on)
        state.deadBlockRideOnTop = on
        if gadgets.deadBlockPart then
            deadStatus.Text = "Locked: " .. gadgets.deadBlockPart.Name .. (on and " (Riding On Top)" or " (Hover Follow)")
        end
    end, true)
    local deadRow1 = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, deadBody)
    button(deadRow1, "▲ Up", UDim2.new(0.32, -3, 1, 0), UDim2.fromOffset(0, 0), function()
        state.deadBlockHeight = math.min(28, state.deadBlockHeight + 1.5)
    end, true, 12)
    button(deadRow1, "▼ Down", UDim2.new(0.32, -3, 1, 0), UDim2.new(0.32, 2, 0, 0), function()
        state.deadBlockHeight = math.max(2.2, state.deadBlockHeight - 1.5)
    end, true, 12)
    button(deadRow1, "Tap to Pick Block", UDim2.new(0.36, -2, 1, 0), UDim2.new(0.64, 2, 0, 0), function()
        gadgets.deadBlockPickArmed = true
        deadStatus.Text = "Tap any single dead block in view..."
    end, false, 11)

    -- 5. Movement Tab: Equippable Utility Tools (Click TP, Grab Lock Up/Down/Drop All, Scanner Tool Hold-to-Identify, Fake Tool Grab)
    local toolsSec = section(ui.pages.Movement, "Equippable Tools (Backpack)")
    local toolStatus = label(toolsSec, "Equip a tool from your Backpack/Hotbar", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)

    local function getBackpack()
        return LocalPlayer:FindFirstChildOfClass("Backpack")
    end

    local function removeClickTpTool()
        if gadgets.clickTpConn then
            pcall(function() gadgets.clickTpConn:Disconnect() end)
            gadgets.clickTpConn = nil
        end
        if gadgets.clickTpTool then
            gadgets.clickTpTool:Destroy()
            gadgets.clickTpTool = nil
        end
        local bp = getBackpack()
        if bp then
            local t = bp:FindFirstChild("Click TP Tool")
            if t then t:Destroy() end
        end
        local ch = getCharacter()
        if ch then
            local t = ch:FindFirstChild("Click TP Tool")
            if t then t:Destroy() end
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
            Size = Vector3.new(0.3, 0.9, 0.3),
            Material = Enum.Material.Neon,
            Color = accent,
            CanCollide = false,
            Massless = true,
        }, tool)
        gadgets.clickTpTool = tool
        gadgets.clickTpConn = tool.Activated:Connect(function()
            local root = getRoot()
            local cam = getCamera()
            if not root or not cam then return end
            local mousePos = UserInputService:GetMouseLocation()
            local unitRay = cam:ViewportPointToRay(mousePos.X, mousePos.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ig = {}
            if getCharacter() then table.insert(ig, getCharacter()) end
            params.FilterDescendantsInstances = ig
            local res = workspace:Raycast(unitRay.Origin, unitRay.Direction * 2000, params)
            local targetPos = res and res.Position or (unitRay.Origin + unitRay.Direction * 60)
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3.2, 0))
        end)
    end

    -- Block Grab Lock Tool (Clean Grab Lock with ONLY Up, Down, and Drop All!)
    local function releaseAllBlocks()
        for _, entry in ipairs(gadgets.grabbedBlocks) do
            if entry.box and entry.box.Parent then entry.box:Destroy() end
        end
        table.clear(gadgets.grabbedBlocks)
    end

    local function removeBlockControlTool()
        releaseAllBlocks()
        for _, c in ipairs(gadgets.blockConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(gadgets.blockConns)
        if gadgets.blockTool then
            gadgets.blockTool:Destroy()
            gadgets.blockTool = nil
        end
        local bp = getBackpack()
        if bp then
            local t = bp:FindFirstChild("Block Grab Lock")
            if t then t:Destroy() end
        end
        local ch = getCharacter()
        if ch then
            local t = ch:FindFirstChild("Block Grab Lock")
            if t then t:Destroy() end
        end
        if ui.telekinesisPad then ui.telekinesisPad.Visible = false end
    end

    local function isManipulableBlock(inst)
        if not inst or not inst:IsA("BasePart") or inst:IsA("Terrain") then return false end
        if inst.Name == "QuiSafetyBlock" or inst.Name == "QuiWaterPad" or inst.Name == "QuiLavaPad" or isPlayerCharacter(inst) then return false end
        if inst.Anchored then return false end
        if inst:IsA("Seat") or inst:IsA("VehicleSeat") then return false end
        local s = inst.Size
        if s.X > 40 or s.Y > 40 or s.Z > 40 then return false end
        return true
    end

    local function isAlreadyGrabbed(part)
        for i, entry in ipairs(gadgets.grabbedBlocks) do
            if entry.part == part then return i end
        end
        return nil
    end

    local function addGrabbedBlock(part)
        if #gadgets.grabbedBlocks >= 12 then return false end
        local box = make("SelectionBox", {
            Adornee = part,
            Color3 = Color3.fromRGB(55, 220, 255),
            LineThickness = 0.08,
        }, highlightFolder)
        table.insert(gadgets.grabbedBlocks, {
            part = part,
            box = box,
            lockedPos = part.Position + Vector3.new(0, state.grabLockOffset, 0),
        })
        return true
    end

    local function shiftAllGrabbedHeight(deltaY)
        for _, entry in ipairs(gadgets.grabbedBlocks) do
            if entry.lockedPos then
                entry.lockedPos = entry.lockedPos + Vector3.new(0, deltaY, 0)
            end
        end
    end

    -- Clean Grab Lock Floating Pad (ONLY Up, Down, and Drop All!)
    if not ui.telekinesisPad then
        ui.telekinesisPad = make("Frame", {
            Name = "TelekinesisPad",
            Size = UDim2.fromOffset(216, 98),
            Position = UDim2.new(1, -232, 1, -124),
            BackgroundColor3 = DEEP,
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 16,
        }, ui.gui)
        corner(ui.telekinesisPad, 12)
        stroke(ui.telekinesisPad, accent, 1.6)
        local tkHeader = make("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 }, ui.telekinesisPad)
        makeDraggable(tkHeader, ui.telekinesisPad)
        label(tkHeader, "◆  Block Grab Lock", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 12, WHITE, true)

        local tkRow1 = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1 }, ui.telekinesisPad)
        button(tkRow1, "▲ Up", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function()
            shiftAllGrabbedHeight(4)
        end, true, 12)
        button(tkRow1, "▼ Down", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function()
            shiftAllGrabbedHeight(-4)
        end, true, 12)

        local tkRow2 = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 60), BackgroundTransparency = 1 }, ui.telekinesisPad)
        button(tkRow2, "Drop All", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), function()
            releaseAllBlocks()
            toolStatus.Text = "Dropped all locked blocks"
        end, false, 12)
    end

    local function giveBlockControlTool()
        removeBlockControlTool()
        local bp = getBackpack()
        if not bp then return end
        local tool = make("Tool", {
            Name = "Block Grab Lock",
            RequiresHandle = false,
            ToolTip = "Tap loose blocks to Grab Lock; use Up, Down, or Drop All",
        }, bp)
        make("Part", {
            Name = "Handle",
            Size = Vector3.new(0.45, 0.45, 0.45),
            Material = Enum.Material.Neon,
            Color = Color3.fromRGB(55, 220, 255),
            CanCollide = false,
            Massless = true,
        }, tool)
        gadgets.blockTool = tool

        table.insert(gadgets.blockConns, tool.Equipped:Connect(function()
            if ui.telekinesisPad then ui.telekinesisPad.Visible = true end
            toolStatus.Text = "Block Grab Lock equipped (Range: " .. tostring(state.grabLockRange) .. " studs)"
        end))
        table.insert(gadgets.blockConns, tool.Unequipped:Connect(function()
            if ui.telekinesisPad then ui.telekinesisPad.Visible = false end
        end))
        table.insert(gadgets.blockConns, tool.Activated:Connect(function()
            local cam = getCamera()
            if not cam then return end
            local maxRange = state.grabLockRange
            local mp = UserInputService:GetMouseLocation()
            local ray = cam:ViewportPointToRay(mp.X, mp.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ig = {}
            if getCharacter() then table.insert(ig, getCharacter()) end
            params.FilterDescendantsInstances = ig
            local res = workspace:Raycast(ray.Origin, ray.Direction * maxRange, params)

            local hit = res and res.Instance or nil
            if not hit or not isManipulableBlock(hit) then
                local bestPart, bestScore = nil, math.huge
                for _, inst in ipairs(workspace:GetDescendants()) do
                    if isManipulableBlock(inst) and inst.Transparency < 1 then
                        local toPart = inst.Position - ray.Origin
                        local dist = toPart.Magnitude
                        if dist > 0.5 and dist <= maxRange then
                            local dot = ray.Direction.Unit:Dot(toPart.Unit)
                            if dot > 0.88 then
                                local score = (1 - dot) * 120 + dist * 0.25
                                if score < bestScore then
                                    bestScore = score
                                    bestPart = inst
                                end
                            end
                        end
                    end
                end
                if bestPart then hit = bestPart end
            end

            if not hit then
                toolStatus.Text = "No loose block within " .. tostring(maxRange) .. " studs"
                return
            end
            local existingIdx = isAlreadyGrabbed(hit)
            if existingIdx then
                local removed = table.remove(gadgets.grabbedBlocks, existingIdx)
                if removed and removed.box and removed.box.Parent then removed.box:Destroy() end
                toolStatus.Text = "Unlocked " .. hit.Name .. " (" .. tostring(#gadgets.grabbedBlocks) .. " locked)"
                return
            end
            if not isManipulableBlock(hit) then
                toolStatus.Text = "Only loose/unanchored blocks can be Grab Locked!"
                return
            end
            if addGrabbedBlock(hit) then
                toolStatus.Text = "Grab Locked: " .. hit.Name .. " (" .. tostring(#gadgets.grabbedBlocks) .. " total)"
            end
        end))
    end

    -- Keyboard shortcuts for Grab Lock (E = Up, Q = Down, G = Drop All)
    track(UserInputService.InputBegan:Connect(function(input, gp)
        if gp or not gadgets.blockTool or #gadgets.grabbedBlocks == 0 then return end
        if input.KeyCode == Enum.KeyCode.E then
            shiftAllGrabbedHeight(4)
        elseif input.KeyCode == Enum.KeyCode.Q then
            shiftAllGrabbedHeight(-4)
        elseif input.KeyCode == Enum.KeyCode.G then
            releaseAllBlocks()
        end
    end))

    -- Smooth Grab Lock hover physics loop
    track(RunService.Heartbeat:Connect(function()
        if #gadgets.grabbedBlocks == 0 then return end
        for i = #gadgets.grabbedBlocks, 1, -1 do
            local entry = gadgets.grabbedBlocks[i]
            local blk = entry.part
            if not blk or not blk.Parent or blk.Anchored or not entry.lockedPos then
                if entry.box and entry.box.Parent then entry.box:Destroy() end
                table.remove(gadgets.grabbedBlocks, i)
            else
                blk.AssemblyLinearVelocity = (entry.lockedPos - blk.Position) * 11
                blk.AssemblyAngularVelocity = blk.AssemblyAngularVelocity * 0.8
            end
        end
    end))

    inputRow(toolsSec, "Grab Lock Range (25 - 1500)", tostring(state.grabLockRange), function(txt, box)
        local n = tonumber(txt)
        state.grabLockRange = n and math.clamp(n, 25, 1500) or 300
        box.Text = tostring(state.grabLockRange)
        toolStatus.Text = "Grab Lock range set to " .. tostring(state.grabLockRange) .. " studs"
    end)

    -- Universal Scanner Tool (Hold-Only Identification for Players, NPCs, Items + Game Detection!)
    local function removeScannerBeam()
        if gadgets.scannerBeam and gadgets.scannerBeam.Parent then
            gadgets.scannerBeam:Destroy()
        end
        gadgets.scannerBeam = nil
    end

    local function removeScannerTool()
        gadgets.scannerHolding = false
        removeScannerBeam()
        for _, c in ipairs(gadgets.scannerConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(gadgets.scannerConns)
        if gadgets.scannerTool then
            gadgets.scannerTool:Destroy()
            gadgets.scannerTool = nil
        end
        local bp = getBackpack()
        if bp then
            local t = bp:FindFirstChild("Scanner Tool")
            if t then t:Destroy() end
        end
        local ch = getCharacter()
        if ch then
            local t = ch:FindFirstChild("Scanner Tool")
            if t then t:Destroy() end
        end
        if ui.scannerCard then ui.scannerCard.Visible = false end
    end

    local function renderScannerHistory()
        if not ui.scannerHistory or not ui.scannerHistory.Parent then return end
        if #gadgets.scannerSeen == 0 then
            ui.scannerHistory.Text = "Scanned list: (none yet)"
        else
            ui.scannerHistory.Text = "Recent Scans:\n• " .. table.concat(gadgets.scannerSeen, "\n• ")
        end
    end

    local function identifyTargetFromPart(hitPart)
        if not hitPart or hitPart:IsA("Terrain") then
            return "TERRAIN", "Ground / Terrain (" .. tostring(hitPart and hitPart.Name or "World") .. ")", nil
        end
        local root = getRoot()
        local distStr = root and (" [" .. tostring(math.floor((hitPart.Position - root.Position).Magnitude)) .. "m]") or ""

        -- 1. Check Player Character
        local model = hitPart:FindFirstAncestorOfClass("Model")
        local plr = model and Players:GetPlayerFromCharacter(model)
        if plr then
            local rel = getTeamRelation(plr)
            local roleName = detectPlayerRole(plr)
            local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
            local tool = plr.Character and plr.Character:FindFirstChildOfClass("Tool")
            local hpStr = hum and (tostring(math.floor(hum.Health)) .. "/" .. tostring(math.floor(hum.MaxHealth)) .. " HP") or "N/A"
            local teamName = (plr.Team and plr.Team.Name) or "None"
            local info = "TYPE: PLAYER\nName: " .. plr.DisplayName .. " (@" .. plr.Name .. ")"
                .. "\nRelation: " .. rel .. (roleName and (" | Role: " .. roleName) or "")
                .. "\nTeam: " .. teamName .. " | " .. hpStr
                .. "\nHolding: " .. (tool and tool.Name or "None") .. distStr
            return "PLAYER", info, plr.Character
        end

        -- 2. Check NPC / Mob / Boss / Anomaly (Model with Humanoid not owned by a Player)
        if model then
            local npcHum = model:FindFirstChildOfClass("Humanoid")
            if npcHum then
                local nmLow = model.Name:lower()
                local hostile = (nmLow:find("boss") or nmLow:find("monster") or nmLow:find("anomaly") or nmLow:find("enemy") or nmLow:find("mob") or nmLow:find("zombie") or nmLow:find("guard"))
                local info = "TYPE: NPC" .. (hostile and " (HOSTILE)" or "")
                    .. "\nName: " .. model.Name
                    .. "\nHealth: " .. tostring(math.floor(npcHum.Health)) .. "/" .. tostring(math.floor(npcHum.MaxHealth))
                    .. "\nParent: " .. (model.Parent and model.Parent.Name or "workspace") .. distStr
                return "NPC", info, model
            end
        end

        -- 3. Check Item / Chest / Tool / Block / Resource
        local container = model or hitPart
        local prompt = container:FindFirstChildOfClass("ProximityPrompt") or hitPart:FindFirstChildOfClass("ProximityPrompt")
        local tag = hitPart.Anchored and "Static/Anchored Block" or "Loose/Movable Item"
        if prompt then
            tag = "Interactable Item (" .. (prompt.ObjectText ~= "" and prompt.ObjectText or prompt.ActionText) .. ")"
        elseif container:IsA("Tool") then
            tag = "Dropped Tool / Weapon"
        elseif model then
            tag = "World Model / Object (" .. tostring(#model:GetDescendants()) .. " parts)"
        end
        local info = "TYPE: ITEM / OBJECT\nName: " .. container.Name
            .. "\nClass: " .. tag
            .. "\nPart: " .. hitPart.Name .. " (Parent: " .. (container.Parent and container.Parent.Name or "workspace") .. ")"
            .. distStr
        return "ITEM", info, container
    end

    local function giveScannerTool()
        removeScannerTool()
        local bp = getBackpack()
        if not bp then return end
        local tool = make("Tool", {
            Name = "Scanner Tool",
            RequiresHandle = false,
            ToolTip = "Hold click/touch on any Player, NPC, or Item to identify it",
        }, bp)
        local handle = make("Part", {
            Name = "Handle",
            Size = Vector3.new(0.35, 0.75, 0.35),
            Material = Enum.Material.Neon,
            Color = Color3.fromRGB(55, 220, 255),
            CanCollide = false,
            Massless = true,
        }, tool)
        gadgets.scannerTool = tool

        -- Build Floating Scanner Readout Card (shows Game Detection + Live Hold Scan + Recent Scans List)
        if not ui.scannerCard then
            ui.scannerCard = make("Frame", {
                Name = "ScannerCard",
                Size = UDim2.fromOffset(280, 198),
                Position = UDim2.new(0, 16, 1, -214),
                BackgroundColor3 = DEEP,
                BackgroundTransparency = 0.08,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 20,
            }, ui.gui)
            corner(ui.scannerCard, 12)
            stroke(ui.scannerCard, Color3.fromRGB(55, 220, 255), 1.6)
            local scHead = make("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 }, ui.scannerCard)
            makeDraggable(scHead, ui.scannerCard)
            label(scHead, "◆  Universal Scanner (Hold)", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 12, Color3.fromRGB(55, 220, 255), true)

            ui.scannerGame = label(ui.scannerCard, "Game: " .. GameProfile.name .. "\nType: " .. GameProfile.genre, UDim2.new(1, -16, 0, 30), UDim2.fromOffset(8, 25), 11, accent, true)
            ui.scannerGame.TextWrapped = true
            ui.scannerLive = label(ui.scannerCard, "Hold click/touch on Player, NPC, or Item...", UDim2.new(1, -16, 0, 68), UDim2.fromOffset(8, 58), 11, WHITE, false)
            ui.scannerLive.TextWrapped = true
            ui.scannerLive.TextYAlignment = Enum.TextYAlignment.Top
            ui.scannerHistory = label(ui.scannerCard, "Scanned list: (none yet)", UDim2.new(1, -16, 0, 62), UDim2.fromOffset(8, 130), 10, MUTED, false)
            ui.scannerHistory.TextWrapped = true
            ui.scannerHistory.TextYAlignment = Enum.TextYAlignment.Top
        else
            ui.scannerGame.Text = "Game: " .. GameProfile.name .. "\nType: " .. GameProfile.genre
        end

        local activeHoldInput = nil
        table.insert(gadgets.scannerConns, tool.Equipped:Connect(function()
            if ui.scannerCard then ui.scannerCard.Visible = true end
            toolStatus.Text = "Scanner Tool equipped — HOLD on Player, NPC, or Item to scan!"
        end))
        table.insert(gadgets.scannerConns, tool.Unequipped:Connect(function()
            gadgets.scannerHolding = false
            activeHoldInput = nil
            removeScannerBeam()
            if ui.scannerCard then ui.scannerCard.Visible = false end
        end))
        table.insert(gadgets.scannerConns, tool.Activated:Connect(function()
            gadgets.scannerHolding = true
        end))
        table.insert(gadgets.scannerConns, tool.Deactivated:Connect(function()
            gadgets.scannerHolding = false
            activeHoldInput = nil
            removeScannerBeam()
            if ui.scannerLive then
                ui.scannerLive.Text = "Released — Hold again to scan target."
            end
        end))

        -- Track continuous Hold state for both Mobile Touch & PC Mouse
        table.insert(gadgets.scannerConns, UserInputService.InputBegan:Connect(function(input, gp)
            local ch = getCharacter()
            if gp or not gadgets.scannerTool or not ch or ch:FindFirstChildOfClass("Tool") ~= gadgets.scannerTool then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                activeHoldInput = input.UserInputType
                gadgets.scannerHolding = true
            end
        end))
        table.insert(gadgets.scannerConns, UserInputService.InputEnded:Connect(function(input)
            if activeHoldInput and input.UserInputType == activeHoldInput then
                activeHoldInput = nil
                gadgets.scannerHolding = false
                removeScannerBeam()
                if ui.scannerLive and gadgets.scannerTool and getCharacter() and getCharacter():FindFirstChildOfClass("Tool") == gadgets.scannerTool then
                    ui.scannerLive.Text = "Released — Hold click/touch on target to scan."
                end
            end
        end))

        -- Live Hold Scan Loop (runs ONLY while holding!)
        table.insert(gadgets.scannerConns, RunService.RenderStepped:Connect(function()
            if not gadgets.scannerHolding or not gadgets.scannerTool or not gadgets.scannerTool.Parent then return end
            local cam = getCamera()
            if not cam then return end
            local mp = UserInputService:GetMouseLocation()
            local ray = cam:ViewportPointToRay(mp.X, mp.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ig = {}
            if getCharacter() then table.insert(ig, getCharacter()) end
            params.FilterDescendantsInstances = ig
            local res = workspace:Raycast(ray.Origin, ray.Direction * 350, params)

            removeScannerBeam()
            local hitPos = res and res.Position or (ray.Origin + ray.Direction * 60)
            local originPos = handle.Position
            local dist = (hitPos - originPos).Magnitude
            if dist > 0.25 then
                gadgets.scannerBeam = make("Part", {
                    Name = "QuiScanBeam",
                    Size = Vector3.new(0.14, 0.14, dist),
                    CFrame = CFrame.lookAt(originPos, hitPos) * CFrame.new(0, 0, -dist * 0.5),
                    Anchored = true,
                    CanCollide = false,
                    Material = Enum.Material.Neon,
                    Color = Color3.fromRGB(55, 220, 255),
                    Transparency = 0.25,
                }, workspace)
            end

            if res and res.Instance then
                local kind, summary = identifyTargetFromPart(res.Instance)
                if ui.scannerLive then ui.scannerLive.Text = summary end
                local shortEntry = "[" .. kind .. "] " .. res.Instance.Name .. " (" .. tostring(math.floor(res.Distance)) .. "m)"
                if not gadgets.scannerSeen[1] or gadgets.scannerSeen[1] ~= shortEntry then
                    local exists = false
                    for _, v in ipairs(gadgets.scannerSeen) do
                        if v == shortEntry then exists = true break end
                    end
                    if not exists then
                        table.insert(gadgets.scannerSeen, 1, shortEntry)
                        if #gadgets.scannerSeen > 4 then table.remove(gadgets.scannerSeen) end
                        renderScannerHistory()
                    end
                end
            else
                if ui.scannerLive then ui.scannerLive.Text = "Scanning open space... Aim at a Player, NPC, or Item." end
            end
        end))
    end

    toggleRow(toolsSec, "Give Click TP Tool", function(on)
        state.clickTpTool = on
        if on then
            giveClickTpTool()
            toolStatus.Text = "Click TP Tool added to Backpack!"
        else
            removeClickTpTool()
            toolStatus.Text = "Click TP Tool removed"
        end
    end)

    toggleRow(toolsSec, "Give Block Grab Lock (Up/Down/Drop All)", function(on)
        state.blockControlTool = on
        if on then
            giveBlockControlTool()
            toolStatus.Text = "Block Grab Lock added to Backpack!"
        else
            removeBlockControlTool()
            toolStatus.Text = "Block Grab Lock removed"
        end
    end)

    toggleRow(toolsSec, "Give Scanner Tool (Hold to Identify)", function(on)
        state.scannerTool = on
        if on then
            giveScannerTool()
            toolStatus.Text = "Scanner Tool added to Backpack! Hold on target to scan"
        else
            removeScannerTool()
            toolStatus.Text = "Scanner Tool removed"
        end
    end)

    -- Visual Fake Tool Grabber (clones selected player's tool visually, strips all scripts, lets you hold/swing it locally)
    local function clearFakeTools()
        for _, t in ipairs(gadgets.fakeTools) do
            if t and t.Parent then t:Destroy() end
        end
        table.clear(gadgets.fakeTools)
    end

    local function grabVisualFakeTool()
        local target = state.selectedPlayer
        if not target or not target.Character then
            toolStatus.Text = "Select a player with a tool first"
            return
        end
        local bp = getBackpack()
        local hum = getHumanoid()
        if not bp or not hum then
            toolStatus.Text = "Backpack not ready"
            return
        end
        local sourceTool = target.Character:FindFirstChildOfClass("Tool")
        local fromWhere = "equipped hand"
        if not sourceTool then
            local tBp = target:FindFirstChildOfClass("Backpack")
            if tBp then
                sourceTool = tBp:FindFirstChildOfClass("Tool")
                fromWhere = "backpack"
            end
        end
        if not sourceTool then
            toolStatus.Text = target.DisplayName .. " has no visible Tool right now"
            return
        end
        local ok, fake = pcall(function() return sourceTool:Clone() end)
        if not ok or not fake then
            toolStatus.Text = "Could not clone tool visually"
            return
        end
        -- Strip every Script/LocalScript so it is purely a safe visual/animation copy
        for _, d in ipairs(fake:GetDescendants()) do
            if d:IsA("Script") or d:IsA("LocalScript") then
                d:Destroy()
            elseif d:IsA("BasePart") then
                d.Massless = true
            end
        end
        fake.Name = sourceTool.Name .. " (Fake Visual)"
        fake.Parent = bp
        table.insert(gadgets.fakeTools, fake)
        pcall(function() hum:EquipTool(fake) end)
        toolStatus.Text = "Grabbed visual fake: " .. sourceTool.Name .. " (" .. fromWhere .. ")"
        showToast("Fake Tool Grabbed", "Equipped visual copy of " .. target.DisplayName .. "'s " .. sourceTool.Name, 3.5)
    end

    toggleRow(toolsSec, "Visual Fake Tool Grab Mode", function(on)
        state.visualToolGrab = on
        if on then
            toolStatus.Text = "Visual Fake Tool Grab ON — tap Grab below"
        else
            clearFakeTools()
            toolStatus.Text = "Cleared fake visual tools"
        end
    end)

    local fakeRow = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, toolsSec)
    button(fakeRow, "Grab Player Tool (Visual)", UDim2.new(0.62, -4, 1, 0), UDim2.fromOffset(0, 0), function()
        grabVisualFakeTool()
    end, true, 12)
    button(fakeRow, "Clear Fakes", UDim2.new(0.38, -4, 1, 0), UDim2.new(0.62, 4, 0, 0), function()
        clearFakeTools()
        toolStatus.Text = "Cleared fake visual tools"
    end, false, 12)

    gadgets.refreshTools = function()
        if state.clickTpTool then giveClickTpTool() end
        if state.scannerTool then giveScannerTool() end
        if state.blockControlTool then giveBlockControlTool() end
        if state.visualToolGrab then
            clearFakeTools()
        end
    end
end

-- Periodic Hitbox updater
track(task.spawn(function()
    while not unloaded do
        if state.hitboxOn then applyHitboxes() end
        task.wait(0.25)
    end
end))

-- About Tab (Game Detection Profile + Session Info + Session Actions)
do
    -- Live Game Detection & Adaptive Profile Section
    local gameSec = section(ui.pages.About, "Game Detection & Tailor-Made Engine")
    ui.gameInfoLabel = label(gameSec, "", UDim2.new(1, 0, 0, 0), UDim2.new(), 12, WHITE)
    ui.gameInfoLabel.AutomaticSize = Enum.AutomaticSize.Y
    ui.gameInfoLabel.TextWrapped = true

    local function refreshGameInfo()
        if not ui.gameInfoLabel then return end
        local teamInfo = "No active Teams"
        if hasActiveTeams() then
            local myTeamName = LocalPlayer.Team and LocalPlayer.Team.Name or "Unassigned"
            local mates, enemies = 0, 0
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then
                    if getTeamRelation(p) == "Teammate" then
                        mates = mates + 1
                    else
                        enemies = enemies + 1
                    end
                end
            end
            teamInfo = "Your Team: " .. myTeamName .. " | Teammates: " .. tostring(mates) .. " | Enemies: " .. tostring(enemies)
        end
        ui.gameInfoLabel.Text = "Detected Game: " .. GameProfile.name
            .. "\nPlace ID: " .. tostring(GameProfile.placeId)
            .. "\nMode: " .. (GameProfile.tailorMode and "Tailor-Made Universal" or "Universal")
            .. "\nGenre / Type: " .. GameProfile.genre
            .. "\nTailored Functions: " .. tostring(GameProfile.detectedFeatureCount) .. " unlocked in Tailor tab"
            .. "\nTeams & Enemies: " .. teamInfo
            .. "\nAdaptive Loot Tags: " .. table.concat(gadgets.adaptiveKeywords or {}, ", ")
            .. "\nWeapon Projectile Assist: Ready (Guns, Wands, Bullets, Projectiles)"
    end
    refreshGameInfo()
    wide(gameSec, "Re-Scan Game & Refresh Tailor Functions", function()
        detectGameAndAdapt()
        refreshGameInfo()
        showToast("Tailor-Made Profile Updated", GameProfile.name .. " (" .. tostring(GameProfile.detectedFeatureCount) .. " functions)", 3.5)
    end, true)

    local body = section(ui.pages.About, "Session Information")
    local list = label(body, "", UDim2.new(1, 0, 0, 0), UDim2.new(), 13)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.TextWrapped = true

    local function refresh(leaving)
        local lines = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= leaving then
                local tag = ""
                if p ~= LocalPlayer and hasActiveTeams() then
                    tag = "  [" .. string.upper(getTeamRelation(p)) .. "]"
                end
                table.insert(lines, p.DisplayName .. "  (@" .. p.Name .. ")" .. tag)
            end
        end
        list.Text = "Players in this server: " .. #lines .. "\n" .. table.concat(lines, "\n")
        refreshGameInfo()
    end
    refresh()
    track(Players.PlayerAdded:Connect(function() task.defer(refresh) end))
    track(Players.PlayerRemoving:Connect(function(p) refresh(p) end))

    local actions = section(ui.pages.About, "Session Actions")
    local actionStatus = label(actions, "", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)

    wide(actions, "Respawn", function()
        local hum = getHumanoid()
        if hum and hum.Health > 0 then
            hum.Health = 0
            actionStatus.Text = "Respawning character..."
        else
            pcall(function() LocalPlayer:LoadCharacter() end)
            actionStatus.Text = "Requested character reload."
        end
    end)

    wide(actions, "Rejoin Server", function()
        actionStatus.Text = "Rejoining server..."
        task.spawn(function()
            local ok, err = pcall(function()
                if #game.JobId > 0 then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                else
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                end
            end)
            if not ok then actionStatus.Text = "Rejoin unavailable: " .. tostring(err) end
        end)
    end)

    wide(actions, "Server Hop", function()
        actionStatus.Text = "Searching for another server..."
        task.spawn(function()
            local ok, err = pcall(function()
                if type(game.HttpGet) ~= "function" then error("HttpGet unavailable") end
                local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
                local data = game:GetService("HttpService"):JSONDecode(game:HttpGet(url))
                if not data or type(data.data) ~= "table" then error("No server list returned") end
                for _, srv in ipairs(data.data) do
                    if srv.id and srv.id ~= game.JobId and type(srv.playing) == "number" and type(srv.maxPlayers) == "number" and srv.playing < srv.maxPlayers then
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
                        return
                    end
                end
                error("No open alternative server found")
            end)
            if not ok then actionStatus.Text = "Server Hop: " .. tostring(err) end
        end)
    end)

    local aboutCard = section(ui.pages.About, "QuiScript v8.0  •  Tailor-Made Universal")
    local credits = label(aboutCard, "Build. Execute. Dominate.\nUniversal core features + live Tailor-Made game detection, Walk on Wall (Side & Up), Direct Private Whispers, Dead Block Rider, Grab Lock, Hold-Only Scanner Tool, and Fused Weapon Hitbox.", UDim2.new(1, 0, 0, 0), UDim2.new(), 12, MUTED, false)
    credits.AutomaticSize = Enum.AutomaticSize.Y
    credits.TextWrapped = true
end

-- Visual Tab: POV Field of View
do
    local body = section(ui.pages.Visual, "Camera Field of View (POV)")
    local initialFov = getCamera() and getCamera().FieldOfView or 70
    local current = label(body, "Current local FOV: " .. tostring(initialFov), UDim2.new(1, 0, 0, 25), UDim2.new(), 14, WHITE, true)
    local box = make("TextBox", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = DEEP,
        TextColor3 = WHITE,
        Text = tostring(math.floor(initialFov + 0.5)),
        PlaceholderText = "Enter FOV (40–120)",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 14,
    }, body)
    corner(box, 8)
    stroke(box, BORDER, 1.2, 0.1)

    local function setFov(n)
        local cam = getCamera()
        if not cam then return end
        cam.FieldOfView = math.clamp(n, 40, 120)
        current.Text = "Current local FOV: " .. tostring(math.floor(cam.FieldOfView + 0.5))
    end
    wide(body, "Apply FOV", function()
        local n = tonumber(box.Text)
        if n then
            setFov(n)
            box.Text = tostring(math.floor(math.clamp(n, 40, 120) + 0.5))
        end
    end, true)
    wide(body, "Return to Normal (70)", function()
        box.Text = "70"
        setFov(70)
    end)
end

-- Visual Tab: Camera Perspective Override + Strictly FOV-circle bounded Camera Lock
do
    local perspectiveBody = section(ui.pages.Visual, "Camera Perspective Override")
    local perspStatus = label(perspectiveBody, "Perspective: Default (Game Controlled)", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)
    local force3rdCtrl, force1stCtrl

    local function applyCameraPerspective(mode)
        if not gadgets.origCamPerspective then
            gadgets.origCamPerspective = {
                mode = LocalPlayer.CameraMode,
                minZoom = LocalPlayer.CameraMinZoomDistance,
                maxZoom = LocalPlayer.CameraMaxZoomDistance,
            }
        end
        state.forceThirdPerson = (mode == "Third")
        state.forceFirstPerson = (mode == "First")
        if mode == "Third" then
            LocalPlayer.CameraMode = Enum.CameraMode.Classic
            LocalPlayer.CameraMinZoomDistance = 10
            LocalPlayer.CameraMaxZoomDistance = math.max(24, gadgets.origCamPerspective.maxZoom)
            perspStatus.Text = "Perspective: Forced Third Person"
            if force1stCtrl then force1stCtrl.set(false, true) end
        elseif mode == "First" then
            LocalPlayer.CameraMinZoomDistance = 0.5
            LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
            perspStatus.Text = "Perspective: Forced First Person"
            if force3rdCtrl then force3rdCtrl.set(false, true) end
        else
            LocalPlayer.CameraMode = gadgets.origCamPerspective.mode
            LocalPlayer.CameraMinZoomDistance = gadgets.origCamPerspective.minZoom
            LocalPlayer.CameraMaxZoomDistance = gadgets.origCamPerspective.maxZoom
            perspStatus.Text = "Perspective: Default (Game Controlled)"
        end
    end
    gadgets.restoreCameraPerspective = function()
        if gadgets.origCamPerspective then
            pcall(function()
                LocalPlayer.CameraMode = gadgets.origCamPerspective.mode
                LocalPlayer.CameraMinZoomDistance = gadgets.origCamPerspective.minZoom
                LocalPlayer.CameraMaxZoomDistance = gadgets.origCamPerspective.maxZoom
            end)
        end
    end

    force3rdCtrl = toggleRow(perspectiveBody, "Force Third Person (From First Person)", function(on)
        if on then
            applyCameraPerspective("Third")
        elseif not state.forceFirstPerson then
            applyCameraPerspective("Default")
        end
    end)
    force1stCtrl = toggleRow(perspectiveBody, "Force First Person (From Third Person)", function(on)
        if on then
            applyCameraPerspective("First")
        elseif not state.forceThirdPerson then
            applyCameraPerspective("Default")
        end
    end)

    local body = section(ui.pages.Visual, "Camera FOV Lock")
    local targetLabel = label(body, "Target: None", UDim2.new(1, 0, 0, 22), UDim2.new(), 13, MUTED)

    toggleRow(body, "Camera Lock (FOV Circle)", function(on)
        state.camLock = on
        if not on then
            state.camTargetName = "None"
            targetLabel.Text = "Target: None"
        end
    end)
    toggleRow(body, "Closest Player selector", function(on)
        state.camClosest = on
    end, state.camClosest)

    local distBox, fovSizeBox, smoothBox
    distBox = inputRow(body, "Distance (studs)", tostring(state.camDistance), function(text)
        local n = tonumber(text)
        state.camDistance = n and math.max(0, n) or 100
        distBox.Text = tostring(state.camDistance)
    end)
    fovSizeBox = inputRow(body, "FOV circle size", tostring(state.camFovRadius), function(text)
        local n = tonumber(text)
        state.camFovRadius = n and math.clamp(n, 10, 600) or 75
        fovSizeBox.Text = tostring(state.camFovRadius)
        ui.fovCircle.Size = UDim2.fromOffset(state.camFovRadius * 2, state.camFovRadius * 2)
    end)
    smoothBox = inputRow(body, "Smoothness (0.05–1)", tostring(state.camSmoothness), function(text)
        local n = tonumber(text)
        state.camSmoothness = n and math.max(0.01, n) or 1
        smoothBox.Text = tostring(state.camSmoothness)
    end)
    toggleRow(body, "Show FOV circle", function(on)
        state.showFovCircle = on
        ui.fovCircle.Visible = on
    end)

    local lightingSvc = game:GetService("Lighting")
    local function applyFullbright(on)
        state.fullbright = on
        if on then
            if not gadgets.origLighting then
                gadgets.origLighting = {
                    brightness = lightingSvc.Brightness,
                    ambient = lightingSvc.Ambient,
                    outdoorAmbient = lightingSvc.OutdoorAmbient,
                    globalShadows = lightingSvc.GlobalShadows,
                    clockTime = lightingSvc.ClockTime,
                }
            end
            lightingSvc.Brightness = 2.5
            lightingSvc.Ambient = Color3.fromRGB(175, 175, 175)
            lightingSvc.OutdoorAmbient = Color3.fromRGB(175, 175, 175)
            lightingSvc.GlobalShadows = false
            lightingSvc.ClockTime = 14
        elseif gadgets.origLighting then
            lightingSvc.Brightness = gadgets.origLighting.brightness
            lightingSvc.Ambient = gadgets.origLighting.ambient
            lightingSvc.OutdoorAmbient = gadgets.origLighting.outdoorAmbient
            lightingSvc.GlobalShadows = gadgets.origLighting.globalShadows
            lightingSvc.ClockTime = gadgets.origLighting.clockTime
        end
    end
    toggleRow(body, "Fullbright (Night Vision)", function(on)
        applyFullbright(on)
    end)

    track(RunService.RenderStepped:Connect(function(dt)
        if not state.camLock then return end
        local cam = getCamera()
        if not cam then return end
        local vp = cam.ViewportSize
        local refPoint = state.camClosest and Vector2.new(vp.X * 0.5, vp.Y * 0.5) or UserInputService:GetMouseLocation()

        local bestPos, bestDistPx, bestName = nil, math.huge, "None"
        local myRoot = getRoot()
        local myPos = myRoot and myRoot.Position or cam.CFrame.Position

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and (not state.targetEnemiesOnly or isEnemyPlayer(p)) then
                local targetPart = p.Character:FindFirstChild("Head")
                    or p.Character:FindFirstChild("UpperTorso")
                    or p.Character:FindFirstChild("Torso")
                    or p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if targetPart and hum and hum.Health > 0 then
                    local studs = (targetPart.Position - myPos).Magnitude
                    if state.camDistance == 0 or studs <= state.camDistance then
                        local sp = cam:WorldToViewportPoint(targetPart.Position)
                        if sp.Z > 0 then
                            local screenDist = (Vector2.new(sp.X, sp.Y) - refPoint).Magnitude
                            if screenDist <= state.camFovRadius and screenDist < bestDistPx then
                                bestDistPx = screenDist
                                bestPos = targetPart.Position
                                bestName = p.DisplayName
                            end
                        end
                    end
                end
            end
        end

        state.camTargetName = bestName
        targetLabel.Text = "Target: " .. bestName
        if bestPos and (bestPos - cam.CFrame.Position).Magnitude > 0.01 then
            local desiredCF = CFrame.lookAt(cam.CFrame.Position, bestPos)
            local alpha = state.camSmoothness
            if alpha > 1 then alpha = 1 / alpha end
            alpha = math.clamp(alpha * (dt * 60), 0.05, 1)
            cam.CFrame = cam.CFrame:Lerp(desiredCF, alpha)
        end
    end))
end

-- Tailor Tab (Dynamic Game-Detected Tailor-Made Function Suite + Live Auto-Runner!)
do
    local infoSec = section(ui.pages.Tailor, "Tailor-Made Game Engine", "Detects the current game and unlocks tailored auto functions while keeping Universal tools active.")
    ui.tailorSummary = label(infoSec, "Scanning current game...", UDim2.new(1, 0, 0, 0), UDim2.new(), 12, WHITE, false)
    ui.tailorSummary.AutomaticSize = Enum.AutomaticSize.Y
    ui.tailorSummary.TextWrapped = true

    local tailorStatus = label(infoSec, "Tailor-Made: Idle", UDim2.new(1, 0, 0, 18), UDim2.new(), 12, accent, true)

    wide(infoSec, "Re-Scan Game & Refresh Tailor-Made List", function()
        detectGameAndAdapt()
        showToast("Tailor-Made Refreshed", GameProfile.name .. " — " .. tostring(GameProfile.detectedFeatureCount) .. " functions ready!", 3.5)
    end, true)

    local rangeBox, delayBox
    rangeBox = inputRow(infoSec, "Tailor Action Range (studs)", tostring(state.tailorRange), function(txt)
        local n = tonumber(txt)
        state.tailorRange = n and math.clamp(n, 25, 2500) or 250
        rangeBox.Text = tostring(state.tailorRange)
    end)
    delayBox = inputRow(infoSec, "Auto Loop Delay (0.15 - 2.0s)", tostring(state.tailorDelay), function(txt)
        local n = tonumber(txt)
        state.tailorDelay = n and math.clamp(n, 0.15, 2.0) or 0.45
        delayBox.Text = string.format("%.2f", state.tailorDelay)
    end)

    -- Dynamic Detected Game Functions Section
    local featSec = section(ui.pages.Tailor, "Detected Tailor-Made Functions", "Auto-generated functions matched to this game (Auto Buy, Sell, Bake, Cook, Learn Recipes, Farm & more).")
    ui.tailorCountLabel = label(featSec, "Waiting for game detection...", UDim2.new(1, 0, 0, 18), UDim2.new(), 12, MUTED, false)
    ui.tailorListContainer = make("Frame", {
        Name = "TailorList",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
    }, featSec)
    make("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, ui.tailorListContainer)

    -- Build 2-column QuickCard tiles dynamically for whatever functions were detected!
    ui.rebuildTailorPage = function()
        if not ui.tailorListContainer or not ui.tailorListContainer.Parent then return end
        for _, child in ipairs(ui.tailorListContainer:GetChildren()) do
            if not child:IsA("UIListLayout") then child:Destroy() end
        end
        table.clear(gadgets.tailorToggles)

        local list = gadgets.tailorFeatures or {}
        if ui.tailorSummary then
            ui.tailorSummary.Text = "Game: " .. GameProfile.name .. " (ID: " .. tostring(GameProfile.placeId) .. ")"
                .. "\nMode: Tailor-Made Universal  •  Type: " .. GameProfile.genre
        end
        if ui.tailorCountLabel then
            ui.tailorCountLabel.Text = "Unlocked " .. tostring(#list) .. " tailor-made function(s) for " .. GameProfile.name .. ":"
        end
        if ui.rebuildHomeTailorBar then pcall(ui.rebuildHomeTailorBar) end

        if #list == 0 then
            local waitLbl = label(ui.tailorListContainer, "Scanning game workspace & remotes...", UDim2.new(1, 0, 0, 24), UDim2.new(), 12, MUTED, false)
            waitLbl.LayoutOrder = 1
            return
        end

        local rowsCount = math.ceil(#list / 2)
        local gridWrap, gridLayout = twoColGrid(ui.tailorListContainer, 58)
        gridWrap.LayoutOrder = 2
        gridLayout.CellSize = UDim2.new(0.5, -5, 0, 58)
        -- Compute exact height so AutomaticCanvasSize never clips multi-row Tailor cards!
        gridWrap.AutomaticSize = Enum.AutomaticSize.None
        gridWrap.Size = UDim2.new(1, 0, 0, rowsCount * 66 - 8)

        for _, feat in ipairs(list) do
            local ctrl = quickCard(gridWrap, "tailor_" .. feat.key, feat.icon or "tailor", feat.title, feat.subtitle, function(on)
                state[feat.stateKey] = on
                tailorStatus.Text = feat.title .. (on and ": RUNNING" or ": Stopped")
            end, state[feat.stateKey] == true)
            gadgets.tailorToggles[feat.key] = ctrl
        end

        wide(ui.tailorListContainer, "Stop All Tailor-Made Auto Functions", function()
            for _, feat in ipairs(list) do
                state[feat.stateKey] = false
                if gadgets.tailorToggles[feat.key] then
                    gadgets.tailorToggles[feat.key].set(false, true)
                end
            end
            tailorStatus.Text = "Tailor-Made: All Stopped"
        end, false).LayoutOrder = 3
    end
    ui.rebuildTailorPage()

    -- Live Tailor-Made Automation Engine (executes detected game prompts, remotes, tools & mobs!)
    local function tailorFirePrompt(prompt)
        if not prompt or not prompt.Parent or not prompt.Enabled then return false end
        local ok = false
        if type(fireproximityprompt) == "function" then
            ok = pcall(fireproximityprompt, prompt)
        end
        if not ok then
            ok = pcall(function()
                prompt:InputHoldBegin()
                task.delay(math.min(prompt.HoldDuration + 0.05, 0.4), function()
                    if prompt and prompt.Parent then prompt:InputHoldEnd() end
                end)
            end)
        end
        return ok
    end

    local function tailorInvokeRemote(remote)
        if not remote or not remote.Parent then return false end
        return pcall(function()
            remote:FireServer()
        end)
    end

    local function tailorMatchesAny(text, kwList)
        if not kwList or #kwList == 0 then return false end
        local low = text:lower()
        for _, kw in ipairs(kwList) do
            if low:find(kw, 1, true) then return true end
        end
        return false
    end

    track(task.spawn(function()
        while not unloaded do
            local anyActive = false
            for _, feat in ipairs(gadgets.tailorFeatures or {}) do
                if state[feat.stateKey] then anyActive = true break end
            end

            if anyActive then
                local myRoot = getRoot()
                local myHum = getHumanoid()
                local char = getCharacter()
                if myRoot and myHum and myHum.Health > 0 then
                    local range = state.tailorRange
                    local didAction = false

                    -- 1. Trigger matching ProximityPrompts in workspace
                    for _, feat in ipairs(gadgets.tailorFeatures or {}) do
                        if state[feat.stateKey] and #feat.keywords > 0 then
                            for _, inst in ipairs(workspace:GetDescendants()) do
                                if inst:IsA("ProximityPrompt") and inst.Enabled and inst.Parent then
                                    local holder = inst.Parent
                                    local promptText = (inst.ObjectText or "") .. " " .. (inst.ActionText or "") .. " " .. holder.Name
                                    local dist = holder:IsA("BasePart") and (holder.Position - myRoot.Position).Magnitude or 0
                                    if (dist == 0 or dist <= range) and tailorMatchesAny(promptText, feat.keywords) then
                                        tailorStatus.Text = feat.title .. " -> " .. (inst.ObjectText ~= "" and inst.ObjectText or holder.Name)
                                        -- Brief proximity assist if target is outside immediate prompt distance, then snap back safely
                                        local prevCF = myRoot.CFrame
                                        if holder:IsA("BasePart") and dist > math.max(inst.MaxActivationDistance - 2, 8) and dist <= range then
                                            myRoot.CFrame = holder.CFrame + Vector3.new(0, 2.5, 2.5)
                                            tailorFirePrompt(inst)
                                            task.wait(0.06)
                                            myRoot.CFrame = prevCF
                                        else
                                            tailorFirePrompt(inst)
                                        end
                                        didAction = true
                                        break
                                    end
                                end
                            end
                            if didAction then break end
                        end
                    end

                    -- 2. Trigger matching safe RemoteEvents discovered in ReplicatedStorage
                    if not didAction then
                        for _, feat in ipairs(gadgets.tailorFeatures or {}) do
                            if state[feat.stateKey] and #feat.remotePatterns > 0 then
                                for _, rEntry in ipairs(gadgets.tailorRemoteList or {}) do
                                    if tailorMatchesAny(rEntry.name, feat.remotePatterns) then
                                        tailorStatus.Text = feat.title .. " -> Remote: " .. rEntry.name
                                        tailorInvokeRemote(rEntry.remote)
                                        didAction = true
                                        break
                                    end
                                end
                                if didAction then break end
                            end
                        end
                    end

                    -- 3. Auto Farm Mobs / Bosses (targets nearest hostile NPC Humanoid)
                    if not didAction and state.autoFarmMobs then
                        local bestNpc, bestNpcRoot, bestD = nil, nil, range
                        for _, inst in ipairs(workspace:GetDescendants()) do
                            if inst:IsA("Humanoid") and inst.Health > 0 and inst.Parent and inst.Parent:IsA("Model") and not Players:GetPlayerFromCharacter(inst.Parent) then
                                local mLow = inst.Parent.Name:lower()
                                if not mLow:find("dummy") and not mLow:find("villager") and not mLow:find("shop") then
                                    local nr = inst.Parent:FindFirstChild("HumanoidRootPart") or inst.Parent:FindFirstChildWhichIsA("BasePart")
                                    if nr then
                                        local d = (nr.Position - myRoot.Position).Magnitude
                                        if d < bestD then
                                            bestD = d
                                            bestNpc = inst.Parent
                                            bestNpcRoot = nr
                                        end
                                    end
                                end
                            end
                        end
                        if bestNpc and bestNpcRoot then
                            tailorStatus.Text = "Auto Farm Mobs -> " .. bestNpc.Name .. " (" .. tostring(math.floor(bestD)) .. "m)"
                            myRoot.CFrame = CFrame.lookAt(bestNpcRoot.Position + Vector3.new(0, 0, 3.2), bestNpcRoot.Position)
                            local held = char and char:FindFirstChildOfClass("Tool")
                            if held then pcall(function() held:Activate() end) end
                            didAction = true
                        end
                    end

                    -- 4. Auto Detected Game Remotes fallback
                    if not didAction and state.autoDetectedRemotes and #(gadgets.tailorRemoteList or {}) > 0 then
                        local pickIdx = (gadgets.tailorRemoteCursor or 0) % #gadgets.tailorRemoteList + 1
                        gadgets.tailorRemoteCursor = pickIdx
                        local rEntry = gadgets.tailorRemoteList[pickIdx]
                        if rEntry and rEntry.remote and rEntry.remote.Parent then
                            tailorStatus.Text = "Auto Game Remote -> " .. rEntry.name
                            tailorInvokeRemote(rEntry.remote)
                        end
                    end
                end
                task.wait(math.clamp(state.tailorDelay, 0.15, 2.0))
            else
                task.wait(0.35)
            end
        end
    end))
end

-- Chat Tab: Direct Private Chat (Whisper / DM Anyone Privately — 100% ToS-Safe Roblox Filtered!)
do
    local targetSec = section(ui.pages.Chat, "Direct Private Chat (Whisper / DM)", "Talk directly & privately to any player using game DM remotes or Roblox's filtered /w whisper.")
    ui.chatTargetLabel = label(targetSec, "Private Target: None (select a player below or type username)", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, accent, true)

    local manualBox = inputRow(targetSec, "Recipient Username", "", function(txt, box)
        local clean = ((txt or ""):gsub("^@", "")):match("^%s*(.-)%s*$") or ""
        state.chatTargetName = clean
        gadgets.chatTargetPlayer = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and (p.Name:lower() == clean:lower() or p.DisplayName:lower():find(clean:lower(), 1, true)) then
                gadgets.chatTargetPlayer = p
                state.chatTargetName = p.Name
                break
            end
        end
        if gadgets.chatTargetPlayer then
            ui.chatTargetLabel.Text = "Private Target: " .. gadgets.chatTargetPlayer.DisplayName .. " (@" .. gadgets.chatTargetPlayer.Name .. ")"
        elseif clean ~= "" then
            ui.chatTargetLabel.Text = "Private Target: @" .. clean .. " (manual)"
        else
            ui.chatTargetLabel.Text = "Private Target: None"
        end
        if type(box) == "table" then box.Text = state.chatTargetName end
    end)

    -- Clickable Live Player Picker for Private DM
    local pickerFrame = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 96),
        BackgroundColor3 = DEEP,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, targetSec)
    corner(pickerFrame, 9)
    stroke(pickerFrame, BORDER, 1.2, 0.1)
    make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, pickerFrame)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, pickerFrame)
    ui.chatPlayerList = pickerFrame

    local function setChatTarget(plr)
        gadgets.chatTargetPlayer = plr
        state.chatTargetName = plr and plr.Name or ""
        if manualBox then manualBox.Text = state.chatTargetName end
        if ui.chatTargetLabel then
            ui.chatTargetLabel.Text = plr and ("Private Target: " .. plr.DisplayName .. " (@" .. plr.Name .. ")") or "Private Target: None"
        end
        if ui.refreshChatPlayers then ui.refreshChatPlayers() end
    end

    ui.refreshChatPlayers = function(leaving)
        if not ui.chatPlayerList or not ui.chatPlayerList.Parent then return end
        for _, c in ipairs(ui.chatPlayerList:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= leaving then
                local isSel = (gadgets.chatTargetPlayer == p)
                local rowBtn = button(
                    ui.chatPlayerList,
                    p.DisplayName .. "  (@" .. p.Name .. ")" .. (isSel and "  ✓" or ""),
                    UDim2.new(1, 0, 0, 28),
                    UDim2.new(),
                    function() setChatTarget(p) end,
                    isSel,
                    12
                )
                rowBtn.TextXAlignment = Enum.TextXAlignment.Left
            end
        end
    end
    ui.refreshChatPlayers()
    table.insert(gadgets.chatConns, Players.PlayerAdded:Connect(function() task.defer(ui.refreshChatPlayers) end))
    table.insert(gadgets.chatConns, Players.PlayerRemoving:Connect(function(p)
        if gadgets.chatTargetPlayer == p then setChatTarget(nil) end
        ui.refreshChatPlayers(p)
    end))

    -- Private Conversation Log & Message Composer
    local msgSec = section(ui.pages.Chat, "Private Conversation")
    local logScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 132),
        BackgroundColor3 = DEEP,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, msgSec)
    corner(logScroll, 9)
    stroke(logScroll, BORDER, 1.2, 0.1)
    make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, logScroll)
    make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, logScroll)

    local function renderChatLog()
        if not logScroll or not logScroll.Parent then return end
        for _, c in ipairs(logScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        if #state.chatLog == 0 then
            local empty = label(logScroll, "No private messages yet. Pick a player above and send a private message.", UDim2.new(1, 0, 0, 22), UDim2.new(), 11, MUTED, false)
            empty.TextWrapped = true
        else
            for i, entry in ipairs(state.chatLog) do
                local col = entry.kind == "sent" and accent or (entry.kind == "recv" and Color3.fromRGB(70, 225, 145) or MUTED)
                local lbl = label(logScroll, entry.text, UDim2.new(1, 0, 0, 0), UDim2.new(), 12, col, entry.kind ~= "sys")
                lbl.AutomaticSize = Enum.AutomaticSize.Y
                lbl.TextWrapped = true
                lbl.LayoutOrder = i
            end
        end
        task.defer(function()
            if logScroll and logScroll.Parent then
                logScroll.CanvasPosition = Vector2.new(0, math.max(0, logScroll.AbsoluteCanvasSize.Y))
            end
        end)
    end

    ui.appendChatMessage = function(kind, text)
        table.insert(state.chatLog, { kind = kind, text = text })
        if #state.chatLog > 30 then table.remove(state.chatLog, 1) end
        renderChatLog()
    end
    renderChatLog()

    local inputBar = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, msgSec)
    ui.chatInputBox = make("TextBox", {
        Size = UDim2.new(1, -106, 1, 0),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = DEEP,
        TextColor3 = WHITE,
        PlaceholderText = "Type a private message...",
        Text = "",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 13,
    }, inputBar)
    corner(ui.chatInputBox, 8)
    stroke(ui.chatInputBox, BORDER, 1.2, 0.1)

    local function sendDirectPrivate(rawMsg)
        local msg = (rawMsg or ""):match("^%s*(.-)%s*$") or ""
        if msg == "" then return end
        local target = gadgets.chatTargetPlayer
        local targetName = target and target.Name or (state.chatTargetName ~= "" and state.chatTargetName or nil)
        if not targetName then
            ui.appendChatMessage("sys", "Select a player or type their username first!")
            return
        end

        local sentVia = nil
        -- 1. Try Game-Native Private DM Remote (if detected in this game)
        if gadgets.chatRemote and gadgets.chatRemote.Parent and target then
            local okGame = pcall(function()
                gadgets.chatRemote:FireServer(target, msg)
                sentVia = "Game DM"
            end)
            if not okGame then sentVia = nil end
        end

        -- 2. Roblox Native Filtered Private Whisper via TextChatService (/w username msg)
        if not sentVia then
            pcall(function()
                local tcs = game:GetService("TextChatService")
                local channels = tcs:FindFirstChild("TextChannels")
                if channels then
                    local whisperCh = channels:FindFirstChild("RBXWhisper")
                    if whisperCh then
                        whisperCh:SendAsync("/w @" .. targetName .. " " .. msg)
                        sentVia = "RBXWhisper"
                        return
                    end
                    local genCh = channels:FindFirstChild("RBXGeneral")
                    if genCh then
                        genCh:SendAsync("/w @" .. targetName .. " " .. msg)
                        sentVia = "Roblox /w"
                    end
                end
            end)
        end

        -- 3. Legacy Roblox Filtered Whisper fallback (SayMessageRequest /w)
        if not sentVia then
            pcall(function()
                local ev = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
                local say = ev and ev:FindFirstChild("SayMessageRequest")
                if say then
                    say:FireServer("/w " .. targetName .. " " .. msg, "All")
                    sentVia = "Roblox /w"
                end
            end)
        end

        if sentVia then
            ui.appendChatMessage("sent", "[Private -> @" .. targetName .. "]: " .. msg)
        else
            ui.appendChatMessage("sys", "Private chat unavailable in this game (Roblox chat may be restricted).")
        end
    end

    button(inputBar, "Send Private", UDim2.fromOffset(98, 34), UDim2.new(1, -98, 0, 0), function()
        sendDirectPrivate(ui.chatInputBox.Text)
        ui.chatInputBox.Text = ""
    end, true, 12)
    ui.chatInputBox.FocusLost:Connect(function(enterPressed)
        if enterPressed and ui.chatInputBox.Text ~= "" then
            sendDirectPrivate(ui.chatInputBox.Text)
            ui.chatInputBox.Text = ""
        end
    end)

    -- Clean Private Quick Starters
    local starterRow = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, msgSec)
    local starters = { "Hey!", "Wanna team up?", "Trade?", "Nice!" }
    for i, txt in ipairs(starters) do
        local w = 0.25
        button(starterRow, txt, UDim2.new(w, -4, 1, 0), UDim2.new((i - 1) * w, 2, 0, 0), function()
            sendDirectPrivate(txt)
        end, false, 11)
    end

    -- Listen for Incoming Replies from Selected Target (TextChatService)
    local okTcs, tcsSvc = pcall(function() return game:GetService("TextChatService") end)
    if okTcs and tcsSvc then
        table.insert(gadgets.chatConns, tcsSvc.MessageReceived:Connect(function(incomingMsg)
            local src = incomingMsg.TextSource
            if not src or src.UserId == LocalPlayer.UserId then return end
            local senderPlr = Players:GetPlayerByUserId(src.UserId)
            if not senderPlr then return end
            if gadgets.chatTargetPlayer and senderPlr == gadgets.chatTargetPlayer then
                ui.appendChatMessage("recv", "[@" .. senderPlr.Name .. " -> You]: " .. tostring(incomingMsg.Text))
            elseif incomingMsg.TextChannel and incomingMsg.TextChannel.Name:lower():find("whisper") then
                ui.appendChatMessage("recv", "[Whisper @" .. senderPlr.Name .. "]: " .. tostring(incomingMsg.Text))
            end
        end))
    end
end

-- Settings Tab (Crimson Red Default + Theme Presets + Performance HUD + Window Controls)
local cleanupScript
do
    local body = section(ui.pages.Settings, "Appearance & Theme")

    -- Quick Accent Presets matching the Crimson QuiScript design
    local presetRow = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, body)
    local presets = {
        { "Crimson", Color3.fromRGB(239, 26, 36) },
        { "Purple",  Color3.fromRGB(138, 43, 226) },
        { "Cyan",    Color3.fromRGB(20, 195, 240) },
        { "Emerald", Color3.fromRGB(35, 205, 115) },
        { "Gold",    Color3.fromRGB(245, 175, 35) },
    }
    local function applyThemeColor(col)
        local oldAccent = accent
        accent = col
        logoColor = col
        for _, obj in ipairs(ui.gui:GetDescendants()) do
            if obj:IsA("UIStroke") and obj.Color == oldAccent then obj.Color = accent
            elseif obj:IsA("ScrollingFrame") then obj.ScrollBarImageColor3 = accent
            elseif obj:IsA("Frame") and obj.BackgroundColor3 == oldAccent then obj.BackgroundColor3 = accent
            elseif obj:IsA("TextButton") and obj.BackgroundColor3 == oldAccent then obj.BackgroundColor3 = accent
            elseif obj:IsA("TextLabel") and obj.TextColor3 == oldAccent then obj.TextColor3 = accent
            elseif obj:IsA("UIGradient") and obj.Parent and obj.Parent:IsA("TextButton") then
                obj.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, accent),
                    ColorSequenceKeypoint.new(1, DEEP),
                })
            end
        end
        if ui.glowStroke then ui.glowStroke.Color = accent end
        if ui.mainStroke then ui.mainStroke.Color = accent end
        if ui.windowGlow then ui.windowGlow.BackgroundColor3 = accent end
        if safetyBlock and safetyBlock.Parent then safetyBlock.Color = accent end
        for _, entry in pairs(espObjects) do
            if entry.boxStroke then entry.boxStroke.Color = accent end
            if entry.highlight and not entry.roleColor then entry.highlight.FillColor = accent end
            for _, seg in ipairs(entry.skeletonLines) do seg.BackgroundColor3 = accent end
        end
    end
    for i, pr in ipairs(presets) do
        local w = 0.2
        button(presetRow, pr[1], UDim2.new(w, -4, 1, 0), UDim2.new((i - 1) * w, 2, 0, 0), function()
            applyThemeColor(pr[2])
            showToast("Theme Updated", "Accent switched to " .. pr[1], 2.2)
        end, i == 1, 11)
    end

    inputRow(body, "Transparency (0–80%)", "3", function(value)
        local n = tonumber(value)
        if not n then return end
        transparency = math.clamp(n, 0, 80) / 100
        ui.main.BackgroundTransparency = transparency
        if ui.tp then ui.tp.BackgroundTransparency = transparency end
        for _, sf in ipairs(ui.sectionFrames) do sf.BackgroundTransparency = transparency end
    end)

    inputRow(body, "Accent RGB (R,G,B)", "239,26,36", function(value)
        local col = parseRGBColor(value)
        if col then applyThemeColor(col) end
    end)

    local perfSec = section(ui.pages.Settings, "Performance HUD")
    local fpsFrames = 0
    local fpsLast = os.clock()
    local currentFps = 60
    track(RunService.RenderStepped:Connect(function()
        fpsFrames += 1
        local now = os.clock()
        if (now - fpsLast) >= 0.5 then
            currentFps = math.floor(fpsFrames / (now - fpsLast) + 0.5)
            fpsFrames = 0
            fpsLast = now
            if gadgets.perfHudLabel and gadgets.perfHudLabel.Parent then
                local pingMs = 0
                pcall(function()
                    pingMs = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5)
                end)
                gadgets.perfHudLabel.Text = "FPS: " .. tostring(currentFps) .. "  |  PING: " .. tostring(pingMs) .. "ms"
            end
        end
    end))
    toggleRow(perfSec, "Show FPS & Ping HUD", function(on)
        state.showPerfHud = on
        if on then
            if not gadgets.perfHud or not gadgets.perfHud.Parent then
                local hud = make("Frame", {
                    Name = "QuiPerfHud",
                    Size = UDim2.fromOffset(176, 30),
                    Position = UDim2.new(0, 16, 0, 14),
                    BackgroundColor3 = DEEP,
                    BackgroundTransparency = 0.06,
                    BorderSizePixel = 0,
                    ZIndex = 22,
                }, ui.gui)
                corner(hud, 10)
                stroke(hud, accent, 1.4, 0.15)
                makeDraggable(hud, hud)
                gadgets.perfHudLabel = label(hud, "FPS: 60  |  PING: 0ms", UDim2.new(1, -14, 1, 0), UDim2.fromOffset(7, 0), 12, WHITE, true)
                gadgets.perfHudLabel.TextXAlignment = Enum.TextXAlignment.Center
                gadgets.perfHud = hud
            end
            gadgets.perfHud.Visible = true
        elseif gadgets.perfHud then
            gadgets.perfHud.Visible = false
        end
    end)

    local window = section(ui.pages.Settings, "Window")
    wide(window, "Minimize GUI", function() setMinimized(not minimized) end)
    wide(window, "Close GUI (Q button reopens)", function() setOpen(false) end)
    wide(window, "Unload QuiScript", function() if cleanupScript then cleanupScript() end end)
end

-- Smaller, Draggable Floating Q Launcher (46x46)
local launcher = make("Frame", {
    Name = "QLauncher",
    Size = UDim2.fromOffset(46, 46),
    Position = UDim2.new(0, 18, 0.48, -23),
    BackgroundColor3 = DEEP,
    BorderSizePixel = 0,
    ZIndex = 20,
}, ui.gui)
corner(launcher, 23)
stroke(launcher, accent, 2)

local qBtn = make("TextButton", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "Q",
    TextColor3 = logoColor,
    TextSize = 24,
    Font = Enum.Font.GothamBlack,
}, launcher)

local qWasDragged = false
makeDraggable(qBtn, launcher, function(moved)
    qWasDragged = moved
end)
qBtn.MouseButton1Click:Connect(function()
    if qWasDragged then
        qWasDragged = false
        return
    end
    setOpen(not mainOpen)
    if mainOpen then setMinimized(false) end
end)

-- Compact, Draggable TP Mini-Panel (184x90)
ui.tp = make("Frame", {
    Name = "TPPanel",
    Size = UDim2.fromOffset(184, 90),
    Position = UDim2.new(1, -200, 0, 18),
    BackgroundColor3 = DEEP,
    BackgroundTransparency = transparency,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 15,
}, ui.gui)
corner(ui.tp, 12)
stroke(ui.tp, accent, 1.6)

local tpHeader = make("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, ui.tp)
makeDraggable(tpHeader, ui.tp)
label(tpHeader, "◆  TP", UDim2.new(1, -34, 0, 24), UDim2.fromOffset(10, 2), 13, WHITE, true)
button(tpHeader, "×", UDim2.fromOffset(22, 20), UDim2.new(1, -28, 0, 3), function() ui.tp.Visible = false end, false, 12)

local tpStatus = label(ui.tp, "Position not set", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 27), 10, MUTED)
local savedTP

button(ui.tp, "Set TP", UDim2.new(0.5, -8, 0, 34), UDim2.fromOffset(6, 48), function()
    local root = getRoot()
    if root then
        savedTP = root.CFrame
        tpStatus.Text = "Position saved"
    else
        tpStatus.Text = "No character"
    end
end, true, 12)

button(ui.tp, "TP", UDim2.new(0.5, -8, 0, 34), UDim2.new(0.5, 2, 0, 48), function()
    local root = getRoot()
    if root and savedTP then
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = savedTP
        tpStatus.Text = "Returned to TP"
    else
        tpStatus.Text = "Set TP first"
    end
end, true, 12)

-- ESP Render Loop (Player Box, Highlight, Role Badges, Skeleton, Top/Bottom Line, Loot & Anomaly)
for _, p in ipairs(Players:GetPlayers()) do createEspForPlayer(p) end
track(Players.PlayerAdded:Connect(createEspForPlayer))
track(Players.PlayerRemoving:Connect(removeEspForPlayer))

track(RunService.RenderStepped:Connect(function()
    local cam = getCamera()
    if not cam then return end

    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or cam.CFrame.Position

    -- Render Loot ESP labels & highlights
    if state.lootEsp then
        for part, obj in pairs(lootEspObjects) do
            if part and part.Parent then
                if state.lootHighlight then
                    if obj.highlight.Adornee ~= part then obj.highlight.Adornee = part end
                    obj.highlight.Enabled = true
                else
                    obj.highlight.Enabled = false
                end
                local sp = cam:WorldToViewportPoint(part.Position)
                if sp.Z > 0 then
                    local dist = math.floor((part.Position - myPos).Magnitude + 0.5)
                    obj.label.Visible = true
                    obj.label.Text = part.Name .. " [" .. tostring(dist) .. "m]"
                    obj.label.Position = UDim2.fromOffset(sp.X, sp.Y - 12)
                else
                    obj.label.Visible = false
                end
            end
        end
    else
        for _, obj in pairs(lootEspObjects) do
            if obj.highlight then obj.highlight.Enabled = false end
            if obj.label then obj.label.Visible = false end
        end
    end

    -- Render Non-Player Anomaly highlights & labels
    for model, obj in pairs(anomalyEspObjects) do
        if state.espMaster and state.espRoles and obj.part and obj.part.Parent then
            if obj.highlight.Adornee ~= model then obj.highlight.Adornee = model end
            obj.highlight.Enabled = true
            local sp = cam:WorldToViewportPoint(obj.part.Position)
            if sp.Z > 0 then
                local dist = math.floor((obj.part.Position - myPos).Magnitude + 0.5)
                obj.label.Visible = true
                obj.label.Text = "[ANOMALY] " .. model.Name .. " [" .. tostring(dist) .. "m]"
                obj.label.Position = UDim2.fromOffset(sp.X, sp.Y - 16)
            else
                obj.label.Visible = false
            end
        else
            obj.highlight.Enabled = false
            obj.label.Visible = false
        end
    end

    -- Render Player ESP
    local showAny = state.espMaster and (
        state.espBox or state.espSkeleton or state.espHighlight
        or state.espName or state.espDistance
    )
    if not showAny then
        for _, entry in pairs(espObjects) do hideEspEntry(entry) end
        return
    end

    for player, entry in pairs(espObjects) do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not root or not hum or hum.Health <= 0 then
            hideEspEntry(entry)
            continue
        end

        local rootSp = cam:WorldToViewportPoint(root.Position)
        local inFront = rootSp.Z > 0
        local studs = math.floor((myPos - root.Position).Magnitude + 0.5)

        -- Full Highlight (parented to workspace for reliable rendering)
        if state.espHighlight then
            if entry.highlight.Adornee ~= char then entry.highlight.Adornee = char end
            entry.highlight.FillColor = entry.roleColor or accent
            entry.highlight.Enabled = true
        else
            entry.highlight.Enabled = false
        end

        if inFront then
            local cf, size = char:GetBoundingBox()
            local okBox, bx1, by1, bx2, by2 = projectBox2D(cam, cf, size)
            local minX, minY, maxX, maxY = bx1, by1, bx2, by2
            if not okBox then
                minX, minY, maxX, maxY = rootSp.X - 24, rootSp.Y - 40, rootSp.X + 24, rootSp.Y + 40
            end

            -- Box
            if state.espBox and okBox then
                entry.boxFrame.Visible = true
                entry.boxFrame.Position = UDim2.fromOffset(minX, minY)
                entry.boxFrame.Size = UDim2.fromOffset(math.max(4, maxX - minX), math.max(4, maxY - minY))
                entry.boxStroke.Color = entry.roleColor or accent
            else
                entry.boxFrame.Visible = false
            end

            -- Name + Role Badge + Distance
            if state.espName or state.espDistance then
                local prefix = (state.espRoles and entry.role) and ("[" .. entry.role:upper() .. "] ") or ""
                local text = ""
                if state.espName and state.espDistance then
                    text = prefix .. player.DisplayName .. " [" .. tostring(studs) .. "m]"
                elseif state.espName then
                    text = prefix .. player.DisplayName
                else
                    text = prefix .. "[" .. tostring(studs) .. "m]"
                end
                entry.infoLabel.Visible = true
                entry.infoLabel.Text = text
                entry.infoLabel.TextColor3 = entry.roleColor or WHITE
                entry.infoLabel.Position = UDim2.fromOffset((minX + maxX) * 0.5, minY - 4)
            else
                entry.infoLabel.Visible = false
            end
        else
            entry.boxFrame.Visible = false
            entry.infoLabel.Visible = false
        end

        -- Skeleton (R15 & R6)
        if state.espSkeleton and inFront then
            local isR15 = char:FindFirstChild("UpperTorso") ~= nil
            local lines = entry.skeletonLines
            if isR15 then
                for i, pair in ipairs(R15_BONES) do
                    local seg = lines[i]
                    local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
                    if seg and a and b then
                        seg.BackgroundColor3 = entry.roleColor or accent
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
                        seg.BackgroundColor3 = entry.roleColor or accent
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
            for _, seg in ipairs(entry.skeletonLines) do seg.Visible = false end
        end
    end
end))

-- Character lifecycle, Touch-Fling trigger & anti-reset enforcement
local speedGuardConn, jumpGuardConn
local touchFlingConns = {}

local function setupCharacter(char)
    if not char then return end
    table.clear(noclipOriginal)
    for _, c in ipairs(touchFlingConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(touchFlingConns)

    local hum = char:WaitForChild("Humanoid", 5)
    local root = char:WaitForChild("HumanoidRootPart", 5)
    if not hum or unloaded then return end
    if speedGuardConn then speedGuardConn:Disconnect() end
    if jumpGuardConn then jumpGuardConn:Disconnect() end

    applyMovement()

    speedGuardConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if state.speedOn and not updatingSpeed and hum.WalkSpeed ~= state.speed then applyMovement() end
    end)
    jumpGuardConn = hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
        if state.jumpOn and not updatingJump and hum.JumpPower ~= state.jump then applyMovement() end
    end)
    if state.fly then hum.PlatformStand = true end
    if state.invisible and applyInvisible then applyInvisible(true) end
    gadgets.deadBlockPart = nil
    state.deadBlockTarget = nil

    -- Instant Touched hooks for Invisible Touch Fling
    local touchParts = {}
    if root then table.insert(touchParts, root) end
    for _, partName in ipairs({ "LeftFoot", "RightFoot", "Left Leg", "Right Leg", "LeftLowerLeg", "RightLowerLeg" }) do
        local p = char:FindFirstChild(partName)
        if p and p:IsA("BasePart") then table.insert(touchParts, p) end
    end
    for _, tp in ipairs(touchParts) do
        table.insert(touchFlingConns, tp.Touched:Connect(function(hit)
            if not state.flingTouch then return end
            local hitModel = hit and hit:FindFirstAncestorOfClass("Model")
            if hitModel and Players:GetPlayerFromCharacter(hitModel) and hitModel ~= char then
                triggerTouchFlingPulse()
            end
        end))
    end

    -- Re-give equipped utility tools cleanly on respawn
    LocalPlayer:WaitForChild("Backpack", 5)
    if not unloaded and gadgets.refreshTools then
        task.defer(gadgets.refreshTools)
    end
end

if LocalPlayer.Character then task.spawn(setupCharacter, LocalPlayer.Character) end
track(LocalPlayer.CharacterAdded:Connect(setupCharacter))

-- Clean unload function
cleanupScript = function()
    if unloaded then return end
    unloaded = true

    state.speedOn = false
    state.jumpOn = false
    state.noclip = false
    state.fly = false
    state.walkOnWall = false
    state.invisible = false
    state.autoFastClick = false
    state.walkOnWater = false
    state.walkOnLava = false
    state.lowGravity = false
    state.antiVoid = false
    state.fullbright = false
    state.showPerfHud = false
    state.autoCoins = false
    state.autoGems = false
    state.autoLoot = false
    state.autoLootAnything = false
    state.autoLootAllPrompts = false
    state.autoMine = false
    state.autoChop = false
    state.autoBuy = false
    state.autoSell = false
    state.autoBake = false
    state.autoCook = false
    state.autoLearnRecipes = false
    state.autoFarm = false
    state.autoGatherIngredients = false
    state.autoServe = false
    state.autoCraftUpgrade = false
    state.autoTycoonCash = false
    state.autoFish = false
    state.autoFarmMobs = false
    state.autoGrabObjectives = false
    state.autoClaimRewards = false
    state.autoDetectedRemotes = false
    state.forceThirdPerson = false
    state.forceFirstPerson = false
    state.camLock = false
    state.showFovCircle = false
    state.antiFling = false
    state.hitboxOn = false
    state.hitboxSelectedOnly = false
    state.hitboxWeaponAssist = false
    state.targetEnemiesOnly = false
    state.flingOn = false
    state.flingTouch = false
    state.flingBusy = false
    state.deadBlockRider = false
    state.deadBlockTarget = nil
    state.trollFlyWith = false
    state.trollBuzz = false
    state.trollRoadblock = false
    state.trollPeekaboo = false
    state.trollSatellite = false
    state.trollTripwire = false
    state.trollPingPong = false
    state.trollMirror = false
    state.trollSitSide = false
    state.trollShoulder = false
    state.trollSitFront = false
    state.trollUnderFeet = false
    state.trollStickBack = false
    state.trollHeadSit = false
    state.trollTotem = false
    state.trollHelicopter = false
    state.trollElevator = false
    state.trollBeyblade = false
    state.trollAnkleOrbit = false
    state.trollYoYo = false
    state.trollPogo = false
    state.trollStatue = false
    state.trollFlicker = false
    state.trollCrab = false
    state.trollUpsideDown = false
    state.trollFaceBack = false
    state.trollOrbit = false
    state.trollMimic = false
    state.trollRagdoll = false
    state.clickTpTool = false
    state.blockControlTool = false
    state.scannerTool = false
    state.visualToolGrab = false
    state.blockOn = false
    state.debrisShield = false

    gadgets.fastClickHolding = false
    gadgets.deadBlockPart = nil
    gadgets.deadBlockPickArmed = false
    gadgets.scannerHolding = false
    gadgets.onWall = false
    gadgets.wallNormal = nil
    gadgets.wallHeading = nil
    gadgets.wallMoveVec = Vector3.zero

    -- Clear clones & fake tools
    for _, entry in ipairs(gadgets.clones) do
        if entry.model and entry.model.Parent then entry.model:Destroy() end
    end
    table.clear(gadgets.clones)
    for _, t in ipairs(gadgets.fakeTools) do
        if t and t.Parent then t:Destroy() end
    end
    table.clear(gadgets.fakeTools)

    -- Remove tools, beams, waves, walk platforms, perf HUD & release all grabbed blocks
    if gadgets.clickTpConn then pcall(function() gadgets.clickTpConn:Disconnect() end) end
    if gadgets.clickTpTool then gadgets.clickTpTool:Destroy() end
    if gadgets.blockTool then gadgets.blockTool:Destroy() end
    if gadgets.scannerTool then gadgets.scannerTool:Destroy() end
    if gadgets.scannerBeam and gadgets.scannerBeam.Parent then gadgets.scannerBeam:Destroy() end
    for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), getCharacter() }) do
        if container then
            for _, name in ipairs({ "Click TP Tool", "Block Grab Lock", "Block Control Tool", "Scanner Tool" }) do
                local t = container:FindFirstChild(name)
                if t then t:Destroy() end
            end
        end
    end
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj.Name == "QuiDashWave" or obj.Name == "QuiScanBeam" then obj:Destroy() end
    end
    for _, entry in ipairs(gadgets.grabbedBlocks) do
        if entry.box and entry.box.Parent then entry.box:Destroy() end
    end
    table.clear(gadgets.grabbedBlocks)

    if ui.telekinesisPad then ui.telekinesisPad.Visible = false end
    if ui.scannerCard then ui.scannerCard.Visible = false end
    if gadgets.perfHud and gadgets.perfHud.Parent then gadgets.perfHud:Destroy() end
    for _, c in ipairs(gadgets.blockConns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(gadgets.scannerConns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(gadgets.chatConns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(touchFlingConns) do pcall(function() c:Disconnect() end) end

    -- Restore Camera Perspective, Lighting (Fullbright) & Workspace Gravity
    if gadgets.restoreCameraPerspective then gadgets.restoreCameraPerspective() end
    if gadgets.origLighting then
        local ls = game:GetService("Lighting")
        pcall(function()
            ls.Brightness = gadgets.origLighting.brightness
            ls.Ambient = gadgets.origLighting.ambient
            ls.OutdoorAmbient = gadgets.origLighting.outdoorAmbient
            ls.GlobalShadows = gadgets.origLighting.globalShadows
            ls.ClockTime = gadgets.origLighting.clockTime
        end)
    end
    workspace.Gravity = gadgets.origGravity or 196.2

    -- Restore invisibility & Walk on Wall auto-rotate
    if applyInvisible then pcall(applyInvisible, false) end

    -- Restore R15 scale, AutoRotate, and PlatformStand if modified
    local hum = getHumanoid()
    if hum then
        pcall(function() hum.PlatformStand = false end)
        pcall(function() hum.AutoRotate = true end)
        for _, scaleName in ipairs({ "BodyDepthScale", "BodyHeightScale", "BodyWidthScale", "BodyHeadScale" }) do
            local ns = hum:FindFirstChild(scaleName)
            if ns and ns:IsA("NumberValue") then ns.Value = 1 end
        end
    end

    if stopAllTrolls then stopAllTrolls(nil) end
    restoreNoclip()
    restoreHitboxes()
    stopFly()
    destroySafetyBlock()
    destroyWalkPlatforms()
    applyMovement()

    if speedGuardConn then speedGuardConn:Disconnect() end
    if jumpGuardConn then jumpGuardConn:Disconnect() end
    for _, conn in ipairs(connections) do
        pcall(function()
            if type(conn) == "thread" then
                task.cancel(conn)
            elseif conn and conn.Disconnect then
                conn:Disconnect()
            end
        end)
    end
    table.clear(connections)

    _G.__QuiScriptCleanup = nil
    if highlightFolder and highlightFolder.Parent then highlightFolder:Destroy() end
    if ui.gui and ui.gui.Parent then ui.gui:Destroy() end
end

_G.__QuiScriptCleanup = cleanupScript
print("QuiScript Universal v8 (Tailor-Made Edition) loaded (ALLOWED_GAME_ID = 0).")
