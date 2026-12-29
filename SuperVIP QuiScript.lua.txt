-- QuiScript Universal v2 by D.Quirante
-- Standalone LocalScript (ALLOWED_GAME_ID = 0 -> works on any Roblox game)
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
    -- Main
    speedOn = false,
    speed = 16,
    jumpOn = false,
    jump = 50,
    infiniteJump = false,
    noclip = false,
    fly = false,
    flySpeed = 50,
    invisible = false,
    godMode = false,
    walkOnWater = false,
    walkOnLava = false,
    noFallDamage = false,
    lowGravity = false,
    gravityValue = 65,
    antiVoid = false,
    fullbright = false,
    showPerfHud = false,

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
    autoCoins = false,
    autoGems = false,
    autoLoot = false,
    autoMine = false,
    autoChop = false,

    -- Camera (FOV circle lock)
    camLock = false,
    camClosest = true,
    camDistance = 100,
    camFovRadius = 75,
    camSmoothness = 1,
    showFovCircle = false,
    camTargetName = "None",

    -- Tools (Hitbox, Fling, Anti-Fling, Player Troll, Disaster Predictor, Click TP, Multi-Block Control, Fake Tool Grab)
    antiFling = false,
    hitboxOn = false,
    hitboxSize = 10,
    hitboxVisual = true,
    hitboxSelectedOnly = false,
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
    trollGhostOrbit = false,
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
    predictDisaster = false,
    clickTpTool = false,
    pushTool = false,
    pushPower = 75,
    pushBusy = false,
    blockControlTool = false,
    grabRange = 300,
    grabFollowCam = false,
    grabDist = 14,
    grabOrient = "Free", -- "Free", "Spin", "Lay Flat", "Stand Upright"
    visualToolGrab = false,
    blockOn = false,
    blockFollow = true,
    debrisShield = false,
}

-- Theme
local PURPLE = Color3.fromRGB(138, 43, 226)
local DEEP = Color3.fromRGB(15, 7, 28)
local PANEL = Color3.fromRGB(29, 13, 49)
local PANEL2 = Color3.fromRGB(39, 18, 65)
local WHITE = Color3.fromRGB(245, 235, 255)
local MUTED = Color3.fromRGB(190, 165, 215)
local RED = Color3.fromRGB(255, 45, 100)

local ROLE_COLORS = {
    Murderer = Color3.fromRGB(255, 45, 85),
    Sheriff = Color3.fromRGB(55, 170, 255),
    Imposter = Color3.fromRGB(255, 145, 35),
    Anomaly = Color3.fromRGB(195, 65, 255),
}

local accent, logoColor, transparency = PURPLE, RED, 0.08
local minimized, mainOpen = false, true

-- Grouped UI & gadget references to keep top-level local count low
local ui = {
    main = nil, gui = nil, content = nil, tabBar = nil, minimizeButton = nil,
    tp = nil, espOverlay = nil, fovCircle = nil, fovStroke = nil,
    sectionFrames = {}, tabButtons = {}, pages = {},
    playerListFrame = nil, playerButtons = {},
    telekinesisPad = nil, disasterBanner = nil, disasterBannerText = nil,
    toastHolder = nil,
}

local gadgets = {
    clickTpTool = nil,
    clickTpConn = nil,
    pushTool = nil,
    pushConns = {},
    walkPlatforms = {},
    blockTool = nil,
    blockConns = {},
    grabbedBlocks = {},
    clones = {},
    fakeTools = {},
    invisOriginals = {},
    healthGuardConn = nil,
    disasterConns = {},
    refreshTools = nil,
    perfHud = nil,
    perfHudLabel = nil,
    origLighting = nil,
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
        BackgroundTransparency = 0.02,
        Text = text,
        TextColor3 = WHITE,
        TextSize = textSize or 14,
        Font = Enum.Font.GothamSemibold,
    }, parent)
    corner(b, 10)
    stroke(b, accent, 1.2, 0.25)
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

-- Main window
ui.main = make("Frame", {
    Name = "MainWindow",
    Size = UDim2.fromOffset(700, 500),
    Position = UDim2.new(0.5, -350, 0.5, -250),
    BackgroundColor3 = DEEP,
    BackgroundTransparency = transparency,
    BorderSizePixel = 0,
    ZIndex = 5,
}, ui.gui)
corner(ui.main, 18)
stroke(ui.main, accent, 2)

-- Responsive scale ONLY on MainWindow
local scale = make("UIScale", { Scale = 1 }, ui.main)
local function updateScale()
    local cam = getCamera()
    if not cam then return end
    local v = cam.ViewportSize
    if v.X > 0 and v.Y > 0 then
        scale.Scale = math.clamp(math.min(v.X / 1000, v.Y / 700), 0.62, 1)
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

local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 100),
    BackgroundColor3 = PANEL,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
}, ui.main)
corner(header, 17)
label(header, "Q", UDim2.fromOffset(78, 78), UDim2.fromOffset(18, 8), 58, logoColor, true)
label(header, "QuiScript", UDim2.fromOffset(260, 48), UDim2.fromOffset(105, 14), 34, WHITE, true)
label(header, "by D.Quirante  •  Universal", UDim2.fromOffset(260, 22), UDim2.fromOffset(190, 57), 14, MUTED)

local function setMinimized(value)
    minimized = value
    ui.main.Size = UDim2.fromOffset(700, value and 100 or 500)
    ui.content.Visible = not value
    ui.tabBar.Visible = not value
    ui.minimizeButton.Text = value and "+" or "—"
end

local function setOpen(value)
    mainOpen = value
    ui.main.Visible = value
end

ui.minimizeButton = button(header, "—", UDim2.fromOffset(38, 34), UDim2.new(1, -92, 0, 18), function()
    setMinimized(not minimized)
end)
button(header, "×", UDim2.fromOffset(38, 34), UDim2.new(1, -48, 0, 18), function()
    setOpen(false)
end)

-- Dragging helper (supports optional movedChanged callback for click-vs-drag)
local function makeDraggable(handle, targetFrame, movedChanged)
    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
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

-- Tabs
ui.tabBar = make("Frame", {
    Size = UDim2.new(1, -28, 0, 46),
    Position = UDim2.fromOffset(14, 106),
    BackgroundColor3 = PANEL2,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
}, ui.main)
corner(ui.tabBar, 10)

ui.content = make("Frame", {
    Size = UDim2.new(1, -28, 1, -168),
    Position = UDim2.fromOffset(14, 158),
    BackgroundTransparency = 1,
}, ui.main)

local tabNames = { "Main", "ESP", "World", "Tools", "Info", "POV", "Camera", "Settings" }
local function showTab(name)
    for n, page in pairs(ui.pages) do
        page.Visible = (n == name)
    end
    for n, b in pairs(ui.tabButtons) do
        b.BackgroundColor3 = (n == name) and accent or PANEL2
    end
end

for index, name in ipairs(tabNames) do
    local w = 1 / #tabNames
    ui.tabButtons[name] = button(
        ui.tabBar,
        name,
        UDim2.new(w, -4, 1, -8),
        UDim2.new((index - 1) * w, 2, 0, 4),
        function() showTab(name) end,
        name == "Main",
        12
    )
    local page = make("ScrollingFrame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = (name == "Main"),
    }, ui.content)
    make("UIListLayout", {
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    ui.pages[name] = page
end

local function section(parent, title)
    local frame = make("Frame", {
        Size = UDim2.new(1, -8, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = PANEL2,
        BackgroundTransparency = transparency,
        BorderSizePixel = 0,
    }, parent)
    table.insert(ui.sectionFrames, frame)
    corner(frame)
    stroke(frame, accent, 1.4, 0.12)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, frame)
    make("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, frame)

    local titleLbl = label(frame, title, UDim2.new(1, 0, 0, 26), UDim2.new(), 15, WHITE, true)
    titleLbl.LayoutOrder = 0

    local body = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
    }, frame)
    make("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, body)
    return body
end

local function row(parent, title, height)
    local r = make("Frame", {
        Size = UDim2.new(1, 0, 0, height or 40),
        BackgroundColor3 = PANEL,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
    }, parent)
    corner(r, 8)
    label(r, title, UDim2.new(0.62, -10, 1, 0), UDim2.fromOffset(10, 0))
    return r
end

local function toggleRow(parent, title, callback, initialState)
    local isOn = initialState == true
    local b
    local control = {}
    function control.set(val, silent)
        isOn = val == true
        if b then
            b.Text = isOn and "ON" or "OFF"
            b.BackgroundColor3 = isOn and accent or PANEL2
        end
        if not silent and callback then callback(isOn) end
    end
    b = button(row(parent, title), isOn and "ON" or "OFF", UDim2.fromOffset(64, 28), UDim2.new(1, -74, 0.5, -14), function()
        control.set(not isOn, false)
    end, isOn, 13)
    return control
end

local function inputRow(parent, title, default, callback)
    local box = make("TextBox", {
        Size = UDim2.fromOffset(90, 28),
        Position = UDim2.new(1, -100, 0.5, -14),
        BackgroundColor3 = DEEP,
        TextColor3 = WHITE,
        Text = tostring(default),
        PlaceholderText = tostring(default),
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 13,
    }, row(parent, title))
    corner(box, 7)
    stroke(box, accent, 1, 0.35)
    box.FocusLost:Connect(function()
        if callback then callback(box.Text) end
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

-- Infinite Jump
track(UserInputService.JumpRequest:Connect(function()
    if not state.infiniteJump then return end
    local hum = getHumanoid()
    if hum and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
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

track(RunService.Stepped:Connect(function()
    local char = getCharacter()
    local hum = getHumanoid()
    local root = getRoot()
    local selfSpinFling = state.flingOn or state.flingBusy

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
        if hum and not state.noFallDamage then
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

-- Heartbeat loop: Zero-Dash Touch Fling anti-knockback, Walk on Water, Walk on Lava, No Fall Damage, Safety Block, Fly, Ragdoll
track(RunService.Heartbeat:Connect(function(dt)
    local hum = getHumanoid()
    local root = getRoot()
    local cam = getCamera()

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
        if not state.flingOn and not state.flingBusy and not state.noFallDamage then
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

    -- No Fall Damage: disable FallingDown & cushion lethal downward impact velocity right before touchdown
    if state.noFallDamage and root and hum and hum.Health > 0 then
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
        local vel = root.AssemblyLinearVelocity
        if vel.Y < -28 then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ignoreFall = {}
            if getCharacter() then table.insert(ignoreFall, getCharacter()) end
            params.FilterDescendantsInstances = ignoreFall
            local hit = workspace:Raycast(root.Position, Vector3.new(0, -11, 0), params)
            if hit and hit.Distance <= 9.5 then
                root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, -12), vel.Z)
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

-- Fused Hitbox Expander + Hitbox Hit tracking & clean restore
local hitboxOriginals = {}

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
        if state.selectedPlayer then targetSet[state.selectedPlayer] = true end
    else
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then targetSet[p] = true end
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

                -- Fused Hitbox Hit: welded TouchHitbox directly inside Character Model so .Touched & Raycast weapons hit anywhere inside the expanded box!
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
                -- Restore any previously expanded target that is no longer selected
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
local applyGodMode

-- Main Tab
do
    local body = section(ui.pages.Main, "Movement controls")
    local speedBox, jumpBox, flySpeedBox

    local function readSpeed()
        local n = tonumber(speedBox.Text)
        state.speed = n and math.clamp(n, 0, 500) or 16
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

    toggleRow(body, "Speed toggle", function(on)
        state.speedOn = on
        if on then readSpeed() end
        applyMovement()
        syncAdminMove("Speed", state.speedOn, state.speed)
    end)
    speedBox = inputRow(body, "Speed value", "16", function()
        readSpeed()
        speedBox.Text = tostring(state.speed)
        if state.speedOn then
            applyMovement()
            syncAdminMove("Speed", true, state.speed)
        end
    end)

    toggleRow(body, "Jump Power toggle", function(on)
        state.jumpOn = on
        if on then readJump() end
        applyMovement()
        syncAdminMove("Jump", state.jumpOn, state.jump)
    end)
    jumpBox = inputRow(body, "Jump Power value", "50", function()
        readJump()
        jumpBox.Text = tostring(state.jump)
        if state.jumpOn then
            applyMovement()
            syncAdminMove("Jump", true, state.jump)
        end
    end)

    toggleRow(body, "Infinite Jump", function(on) state.infiniteJump = on end)
    toggleRow(body, "Noclip", function(on)
        state.noclip = on
        if not on then restoreNoclip() end
    end)
    toggleRow(body, "Mobile Fly", function(on)
        state.fly = on
        if on then readFlySpeed() else stopFly() end
    end)
    flySpeedBox = inputRow(body, "Fly Speed", "50", function()
        readFlySpeed()
        flySpeedBox.Text = tostring(state.flySpeed)
    end)

    wide(body, "Dash Forward (PC: X Key)", function()
        triggerDash()
    end, true)

    local gravBox
    toggleRow(body, "Low Gravity (Moon Jump)", function(on)
        state.lowGravity = on
        workspace.Gravity = on and state.gravityValue or (gadgets.origGravity or 196.2)
    end)
    gravBox = inputRow(body, "Gravity Value (10 - 196)", tostring(state.gravityValue), function(txt)
        local n = tonumber(txt)
        state.gravityValue = n and math.clamp(n, 10, 196) or 65
        gravBox.Text = tostring(state.gravityValue)
        if state.lowGravity then workspace.Gravity = state.gravityValue end
    end)

    local stealthBody = section(ui.pages.Main, "Stealth & Survival")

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

    applyGodMode = function(on)
        state.godMode = on
        if gadgets.healthGuardConn then
            pcall(function() gadgets.healthGuardConn:Disconnect() end)
            gadgets.healthGuardConn = nil
        end
        local hum = getHumanoid()
        if not hum then return end
        if on then
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
            hum.MaxHealth = 1e9
            hum.Health = 1e9
            gadgets.healthGuardConn = hum:GetPropertyChangedSignal("Health"):Connect(function()
                if state.godMode and hum and hum.Parent and hum.Health < hum.MaxHealth then
                    hum.Health = hum.MaxHealth
                end
            end)
        else
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
            hum.MaxHealth = 100
            hum.Health = math.min(hum.Health, 100)
        end
    end

    toggleRow(stealthBody, "Invisible Mode (Local Visual)", function(on)
        applyInvisible(on)
        showToast("Invisible Mode", on and "Local avatar hidden (client visual)" or "Avatar visible", 3)
    end)
    toggleRow(stealthBody, "God Mode (Health Nullify)", function(on)
        applyGodMode(on)
        showToast("God Mode", on and "Health nullifier active (client-side)" or "God Mode off", 3)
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
    toggleRow(stealthBody, "No Fall Damage", function(on)
        state.noFallDamage = on
        local hum = getHumanoid()
        if hum then
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not on) end)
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

    wide(section(ui.pages.Main, "Teleport"), "Open TP Panel", function()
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

-- World Tab (Dictated Loot ESP + Auto TP)
do
    local body = section(ui.pages.World, "Dictated Item / Box / Treasure")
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
    local farmBody = section(ui.pages.World, "Auto Collect & Auto Farm")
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

                if not didWork then
                    farmStatus.Text = "Auto-Farm: Scanning workspace..."
                end
            end
            task.wait(0.55)
        end
    end))
end

-- ESP Tab
do
    local body = section(ui.pages.ESP, "ESP display options")
    local syncMaster = function()
        if espControls.master then espControls.master.set(state.espMaster, true) end
    end

    espControls.master = toggleRow(body, "ESP master toggle", function(on)
        state.espMaster = on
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

-- Tools Tab (Anti-Fling, Hitbox Expander, Fling / Fling Touch, Select Player TP & Fling, Disaster Block Control)
do
    -- 1. Fused Hitbox Expander + Hitbox Hit
    local hbBody = section(ui.pages.Tools, "Hitbox Expander + Hitbox Hit (Fused)")
    local hbSizeBox
    toggleRow(hbBody, "Hitbox Expander + Touch Hit", function(on)
        state.hitboxOn = on
        applyHitboxes()
    end)
    hbSizeBox = inputRow(hbBody, "Hitbox Size (2–40)", tostring(state.hitboxSize), function(text)
        local n = tonumber(text)
        state.hitboxSize = n and math.clamp(n, 2, 40) or 10
        hbSizeBox.Text = tostring(state.hitboxSize)
        if state.hitboxOn then applyHitboxes() end
    end)
    toggleRow(hbBody, "Show Visual Hitbox", function(on)
        state.hitboxVisual = on
        if state.hitboxOn then applyHitboxes() end
    end, true)
    toggleRow(hbBody, "Selected Player Only (Off = All)", function(on)
        state.hitboxSelectedOnly = on
        if state.hitboxOn then applyHitboxes() end
    end)

    -- 2. Fling & Player Select TP / Fling
    local flingBody = section(ui.pages.Tools, "Fling & Player Teleport")
    toggleRow(flingBody, "Anti-Fling", function(on)
        state.antiFling = on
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
                local btn = button(
                    ui.playerListFrame,
                    p.DisplayName .. " (@" .. p.Name .. ")",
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
        "trollGhostOrbit", "trollPogo", "trollStatue", "trollFlicker",
        "trollCrab", "trollUpsideDown", "trollFaceBack", "trollOrbit",
        "trollMimic", "trollRagdoll",
    }

    stopAllTrolls = function(exceptKey)
        local wasGhost = state.trollGhostOrbit
        for _, k in ipairs(ALL_TROLL_KEYS) do
            if k ~= exceptKey then
                state[k] = false
                if trollControls[k] then
                    trollControls[k].set(false, true)
                end
            end
        end
        if wasGhost and exceptKey ~= "trollGhostOrbit" and not state.invisible and applyInvisible then
            applyInvisible(false)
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
        local prevGhost = state.trollGhostOrbit
        if not on then
            state[stateKey] = false
            if stateKey == "trollGhostOrbit" and prevGhost and not state.invisible and applyInvisible then
                applyInvisible(false)
            end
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
        if stateKey == "trollGhostOrbit" and applyInvisible then
            applyInvisible(true)
        elseif prevGhost and not state.invisible and applyInvisible then
            applyInvisible(false)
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
        { "Ghost Orbit (Invisible)", "trollGhostOrbit", "Ghost Orbit" },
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
        elseif state.trollGhostOrbit then
            myHum.Sit = false
            myHum.PlatformStand = false
            local a = now * 2.6
            local pos = tRoot.Position + Vector3.new(math.cos(a) * 5.2, 1.4 + math.sin(now * 4) * 0.8, math.sin(a) * 5.2)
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

    -- 3. Disaster Survival Predictor & Block Control
    local blkBody = section(ui.pages.Tools, "Disaster Survival & Block Control")
    local disasterLabel = label(blkBody, "Disaster Predictor: Off", UDim2.new(1, 0, 0, 20), UDim2.new(), 12, MUTED)

    -- Top-screen alert banner (visible only when Disaster Predictor detects/predicts an event)
    ui.disasterBanner = make("Frame", {
        Name = "DisasterBanner",
        Size = UDim2.fromOffset(340, 36),
        Position = UDim2.new(0.5, -170, 0, 14),
        BackgroundColor3 = DEEP,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 18,
    }, ui.gui)
    corner(ui.disasterBanner, 12)
    stroke(ui.disasterBanner, RED, 1.8, 0)
    ui.disasterBannerText = label(ui.disasterBanner, "", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), 13, WHITE, true)
    ui.disasterBannerText.TextXAlignment = Enum.TextXAlignment.Center

    local function stopDisasterPredictor()
        state.predictDisaster = false
        for _, c in ipairs(gadgets.disasterConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(gadgets.disasterConns)
        if ui.disasterBanner then ui.disasterBanner.Visible = false end
        disasterLabel.Text = "Disaster Predictor: Off"
    end

    local DISASTER_POOL = {
        { name = "Acid Rain", keys = { "acid", "green" } },
        { name = "Tsunami / Flash Flood", keys = { "tsunami", "flood", "wave", "water" } },
        { name = "Meteor Shower", keys = { "meteor", "asteroid", "meteorite" } },
        { name = "Earthquake", keys = { "earthquake", "quake", "tremor", "shake" } },
        { name = "Volcano / Lava", keys = { "volcano", "lava", "magma", "eruption" } },
        { name = "Tornado", keys = { "tornado", "twister", "funnel", "cyclone" } },
        { name = "Fire", keys = { "fire", "flame", "inferno", "wildfire" } },
        { name = "Blizzard", keys = { "blizzard", "snow", "freeze", "ice" } },
        { name = "Sandstorm", keys = { "sandstorm", "dust", "desert" } },
        { name = "Thunderstorm", keys = { "thunder", "lightning", "storm" } },
    }
    local discoveredPool = {}
    local activeDisaster = nil
    local previousDisaster = nil
    local lastPredictedNext = nil
    local predictionCursor = 1

    local function announcePrediction(text, toastMsg)
        disasterLabel.Text = text
        if ui.disasterBanner and ui.disasterBannerText then
            ui.disasterBannerText.Text = text
            ui.disasterBanner.Visible = state.predictDisaster
        end
        if toastMsg then
            showToast("Next Disaster Prediction", toastMsg, 5)
        end
    end

    local function learnGameDisasters()
        local found = {}
        for _, inst in ipairs(ReplicatedStorage:GetDescendants()) do
            local nm = inst.Name:lower()
            if nm:find("disaster") or nm:find("event") or nm:find("round") then
                if inst:IsA("Folder") or inst:IsA("Model") then
                    for _, child in ipairs(inst:GetChildren()) do
                        if #child.Name >= 3 and #child.Name <= 28 then
                            found[child.Name] = true
                        end
                    end
                end
            end
        end
        discoveredPool = {}
        for name in pairs(found) do table.insert(discoveredPool, name) end
    end

    local function pickNextPrediction(excludeA, excludeB)
        local pool = (#discoveredPool > 0) and discoveredPool or nil
        if pool and #pool > 0 then
            for step = 0, #pool - 1 do
                local idx = ((predictionCursor + step - 1) % #pool) + 1
                local cand = pool[idx]
                if cand ~= excludeA and cand ~= excludeB then
                    predictionCursor = idx + 1
                    return cand, "Game disaster pool"
                end
            end
        end
        for step = 0, #DISASTER_POOL - 1 do
            local idx = ((predictionCursor + step - 1) % #DISASTER_POOL) + 1
            local cand = DISASTER_POOL[idx].name
            if cand ~= excludeA and cand ~= excludeB then
                predictionCursor = idx + 1
                return cand, "Pattern forecast"
            end
        end
        return "Meteor Shower", "Fallback forecast"
    end

    local function scanDisasterCues()
        if not state.predictDisaster then return end

        -- 1. Check PlayerGui visible text for active disaster cues
        local uiHit = nil
        for _, obj in ipairs(PlayerGui:GetDescendants()) do
            if obj:IsA("TextLabel") and obj.Visible and obj.Text ~= "" and not obj:IsDescendantOf(ui.gui) then
                local low = obj.Text:lower()
                for _, d in ipairs(DISASTER_POOL) do
                    for _, kw in ipairs(d.keys) do
                        if low:find(kw, 1, true) then
                            uiHit = d.name
                            break
                        end
                    end
                    if uiHit then break end
                end
                if uiHit then break end
            end
        end

        -- 2. Check Workspace & Lighting cues
        local envHit = nil
        local lighting = game:GetService("Lighting")
        local fog = lighting.FogColor
        if fog.G > fog.R + 0.12 and fog.G > fog.B + 0.08 then
            envHit = "Acid Rain"
        elseif fog.R > 0.65 and fog.G < 0.45 and fog.B < 0.35 then
            envHit = "Volcano / Lava"
        elseif fog.R > 0.8 and fog.G > 0.72 and fog.B < 0.55 and lighting.FogEnd < 450 then
            envHit = "Sandstorm"
        elseif fog.R > 0.75 and fog.G > 0.82 and fog.B > 0.88 and lighting.FogEnd < 450 then
            envHit = "Blizzard"
        end

        if not envHit then
            for _, inst in ipairs(workspace:GetChildren()) do
                local nm = inst.Name:lower()
                for _, d in ipairs(DISASTER_POOL) do
                    for _, kw in ipairs(d.keys) do
                        if nm:find(kw, 1, true) then
                            envHit = d.name
                            break
                        end
                    end
                    if envHit then break end
                end
                if envHit then break end
            end
        end

        local currentActive = uiHit or envHit
        if currentActive then
            if activeDisaster ~= currentActive then
                previousDisaster = activeDisaster
                activeDisaster = currentActive
                local nextName, reason = pickNextPrediction(activeDisaster, previousDisaster)
                lastPredictedNext = nextName
                announcePrediction(
                    "Active: " .. activeDisaster .. "  |  NEXT: " .. nextName,
                    "Active: " .. activeDisaster .. " — Predicted NEXT disaster: " .. nextName .. " (" .. reason .. ")"
                )
            end
        else
            -- Round intermission: lock in & toast the NEXT predicted disaster
            activeDisaster = nil
            local nextName, reason = pickNextPrediction(previousDisaster, lastPredictedNext)
            if lastPredictedNext ~= nextName then
                lastPredictedNext = nextName
                announcePrediction(
                    "NEXT Survival Disaster: " .. nextName,
                    "Incoming Next Disaster: " .. nextName .. " (" .. reason .. ")"
                )
            else
                announcePrediction("NEXT Survival Disaster: " .. nextName .. " (" .. reason .. ")", nil)
            end
        end
    end

    toggleRow(blkBody, "Predict Next Disaster (Toast Alert)", function(on)
        if on then
            state.predictDisaster = true
            activeDisaster = nil
            lastPredictedNext = nil
            learnGameDisasters()
            table.insert(gadgets.disasterConns, workspace.ChildAdded:Connect(function()
                if state.predictDisaster then task.defer(scanDisasterCues) end
            end))
            task.spawn(function()
                while not unloaded and state.predictDisaster do
                    scanDisasterCues()
                    task.wait(0.75)
                end
            end)
        else
            stopDisasterPredictor()
        end
    end)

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

    -- 4. Equipable Utility Tools: Click TP, Upgraded Multi-Block Control (Mobile + PC), and Visual Fake Tool Grabber
    local toolsSec = section(ui.pages.Tools, "Equippable Tools (Backpack)")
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
            params.FilterDescendantsInstances = { getCharacter() }
            local res = workspace:Raycast(unitRay.Origin, unitRay.Direction * 2000, params)
            local targetPos = res and res.Position or (unitRay.Origin + unitRay.Direction * 60)
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3.2, 0))
        end)
    end

    -- Push Tool (Like Click TP, but pushes & flings a tapped player a controlled short distance)
    local function removePushTool()
        for _, c in ipairs(gadgets.pushConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(gadgets.pushConns)
        if gadgets.pushTool then
            gadgets.pushTool:Destroy()
            gadgets.pushTool = nil
        end
        local bp = getBackpack()
        if bp then
            local t = bp:FindFirstChild("Push Tool")
            if t then t:Destroy() end
        end
        local ch = getCharacter()
        if ch then
            local t = ch:FindFirstChild("Push Tool")
            if t then t:Destroy() end
        end
    end

    local function spawnPushWave(pos, pushDir)
        local wave = make("Part", {
            Name = "QuiPushWave",
            Shape = Enum.PartType.Ball,
            Size = Vector3.new(1.5, 1.5, 1.5),
            CFrame = CFrame.new(pos + pushDir * 1.2),
            Anchored = true,
            CanCollide = false,
            Material = Enum.Material.Neon,
            Color = Color3.fromRGB(255, 70, 195),
            Transparency = 0.25,
        }, workspace)
        task.spawn(function()
            for step = 1, 8 do
                if not wave or not wave.Parent then return end
                local s = 1.5 + step * 0.75
                wave.Size = Vector3.new(s, s, s)
                wave.Transparency = 0.25 + (step / 8) * 0.75
                wave.CFrame = wave.CFrame + pushDir * 0.45
                task.wait(0.025)
            end
            if wave and wave.Parent then wave:Destroy() end
        end)
    end

    local function applyShortPush(targetPlayer)
        if state.pushBusy then return end
        local myRoot = getRoot()
        local cam = getCamera()
        local tChar = targetPlayer and targetPlayer.Character
        local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
        if not myRoot or not cam or not tRoot or not tHum or tHum.Health <= 0 then
            toolStatus.Text = "Target unavailable for Push"
            return
        end
        local pushDir = tRoot.Position - myRoot.Position
        pushDir = Vector3.new(pushDir.X, 0, pushDir.Z)
        if pushDir.Magnitude < 0.05 then
            local look = cam.CFrame.LookVector
            pushDir = Vector3.new(look.X, 0, look.Z)
        end
        pushDir = pushDir.Magnitude > 0.01 and pushDir.Unit or Vector3.new(0, 0, -1)

        local power = state.pushPower
        local pushVel = pushDir * power + Vector3.new(0, math.clamp(power * 0.32, 10, 52), 0)
        spawnPushWave(tRoot.Position, pushDir)

        state.pushBusy = true
        local dist = (tRoot.Position - myRoot.Position).Magnitude
        local returnCF = myRoot.CFrame
        task.spawn(function()
            if dist > 18 then
                -- Briefly move right next to target so Roblox grants local network ownership for a clean short push, then snap back!
                local startPos = tRoot.Position - pushDir * 1.4
                local t0 = os.clock()
                while not unloaded and (os.clock() - t0) < 0.22 do
                    local mr = getRoot()
                    if not mr or not tRoot.Parent then break end
                    mr.AssemblyLinearVelocity = Vector3.zero
                    mr.AssemblyAngularVelocity = Vector3.zero
                    mr.CFrame = CFrame.lookAt(tRoot.Position - pushDir * 1.2, tRoot.Position)
                    pcall(function()
                        tRoot.AssemblyLinearVelocity = pushVel
                        tRoot.AssemblyAngularVelocity = Vector3.new(0, 12, 0)
                    end)
                    task.wait()
                end
                local mr = getRoot()
                if mr and returnCF then
                    mr.AssemblyLinearVelocity = Vector3.zero
                    mr.AssemblyAngularVelocity = Vector3.zero
                    mr.CFrame = returnCF
                end
            else
                -- Already close: apply controlled short-distance velocity + brief LinearVelocity burst
                pcall(function()
                    tRoot.AssemblyLinearVelocity = pushVel
                    tRoot.AssemblyAngularVelocity = Vector3.new(0, 12, 0)
                    local att = Instance.new("Attachment")
                    att.Name = "QuiPushAtt"
                    att.Parent = tRoot
                    local lv = Instance.new("LinearVelocity")
                    lv.Name = "QuiPushLV"
                    lv.Attachment0 = att
                    lv.MaxForce = 1e5
                    lv.VectorVelocity = pushVel
                    lv.Parent = tRoot
                    task.delay(0.14, function()
                        if lv and lv.Parent then lv:Destroy() end
                        if att and att.Parent then att:Destroy() end
                    end)
                end)
            end
            state.pushBusy = false
        end)
        toolStatus.Text = "Pushed " .. targetPlayer.DisplayName .. " (Power: " .. tostring(power) .. ")"
    end

    local function givePushTool()
        removePushTool()
        local bp = getBackpack()
        if not bp then return end
        local tool = make("Tool", {
            Name = "Push Tool",
            RequiresHandle = false,
            ToolTip = "Tap or click a player to push & fling them a short distance",
        }, bp)
        make("Part", {
            Name = "Handle",
            Size = Vector3.new(0.35, 0.95, 0.35),
            Material = Enum.Material.Neon,
            Color = Color3.fromRGB(255, 70, 195),
            CanCollide = false,
            Massless = true,
        }, tool)
        gadgets.pushTool = tool

        table.insert(gadgets.pushConns, tool.Activated:Connect(function()
            local cam = getCamera()
            if not cam then return end
            local mp = UserInputService:GetMouseLocation()
            local ray = cam:ViewportPointToRay(mp.X, mp.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ignore = {}
            if getCharacter() then table.insert(ignore, getCharacter()) end
            params.FilterDescendantsInstances = ignore
            local res = workspace:Raycast(ray.Origin, ray.Direction * 95, params)

            local hitPlayer = nil
            if res and res.Instance then
                local m = res.Instance:FindFirstAncestorOfClass("Model")
                if m then hitPlayer = Players:GetPlayerFromCharacter(m) end
            end
            -- Forgiving cone fallback so tapping moving players on mobile always connects
            if not hitPlayer then
                local bestPlayer, bestScore = nil, math.huge
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then
                        local tr = p.Character:FindFirstChild("HumanoidRootPart")
                        local th = p.Character:FindFirstChildOfClass("Humanoid")
                        if tr and th and th.Health > 0 then
                            local toP = tr.Position - ray.Origin
                            local dist = toP.Magnitude
                            if dist > 0.5 and dist <= 95 then
                                local dot = ray.Direction.Unit:Dot(toP.Unit)
                                if dot > 0.92 then
                                    local score = (1 - dot) * 100 + dist * 0.2
                                    if score < bestScore then
                                        bestScore = score
                                        bestPlayer = p
                                    end
                                end
                            end
                        end
                    end
                end
                hitPlayer = bestPlayer
            end

            if hitPlayer then
                applyShortPush(hitPlayer)
            else
                toolStatus.Text = "Push Tool: Aim & tap a player (within 95 studs)"
            end
        end))
    end

    -- Multi-Block Control Telekinesis helpers (ONLY works on unanchored / freely moving / destroyed blocks)
    local ORIENT_MODES = { "Free", "Spin", "Lay Flat", "Stand Upright" }
    local orientBtn = nil
    local camFollowBtn = nil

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
            local t = bp:FindFirstChild("Block Control Tool")
            if t then t:Destroy() end
        end
        local ch = getCharacter()
        if ch then
            local t = ch:FindFirstChild("Block Control Tool")
            if t then t:Destroy() end
        end
        if ui.telekinesisPad then ui.telekinesisPad.Visible = false end
    end

    local function isManipulableBlock(inst)
        if not inst or not inst:IsA("BasePart") or inst:IsA("Terrain") then return false end
        if inst.Name == "QuiSafetyBlock" or isPlayerCharacter(inst) then return false end
        -- Strictly ONLY unanchored / freely-moving / broken-off blocks (never anchored map buildings or baseplates)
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
        table.insert(gadgets.grabbedBlocks, { part = part, box = box, yaw = 0 })
        return true
    end

    -- Compact floating Telekinesis Control Pad (Mobile + PC friendly)
    if not ui.telekinesisPad then
        ui.telekinesisPad = make("Frame", {
            Name = "TelekinesisPad",
            Size = UDim2.fromOffset(248, 150),
            Position = UDim2.new(1, -264, 1, -176),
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
        label(tkHeader, "◆  Multi-Block Control", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 12, WHITE, true)

        local tkRow1 = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1 }, ui.telekinesisPad)
        button(tkRow1, "▲ Up", UDim2.new(0.32, -2, 1, 0), UDim2.fromOffset(0, 0), function()
            state.grabHeightOffset = math.min(80, state.grabHeightOffset + 4)
        end, true, 11)
        button(tkRow1, "▼ Down", UDim2.new(0.32, -2, 1, 0), UDim2.new(0.32, 2, 0, 0), function()
            state.grabHeightOffset = math.max(-60, state.grabHeightOffset - 4)
        end, true, 11)
        camFollowBtn = button(tkRow1, "Cam: OFF", UDim2.new(0.36, -4, 1, 0), UDim2.new(0.64, 4, 0, 0), function(b)
            state.grabFollowCam = not state.grabFollowCam
            b.Text = state.grabFollowCam and "Cam: ON" or "Cam: OFF"
            b.BackgroundColor3 = state.grabFollowCam and accent or PANEL2
        end, false, 11)

        local tkRow2 = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 58), BackgroundTransparency = 1 }, ui.telekinesisPad)
        orientBtn = button(tkRow2, "Orient: Free (Tap to Rotate/Steady)", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), function(b)
            local nextIdx = 1
            for i, m in ipairs(ORIENT_MODES) do
                if m == state.grabOrient then
                    nextIdx = (i % #ORIENT_MODES) + 1
                    break
                end
            end
            state.grabOrient = ORIENT_MODES[nextIdx]
            b.Text = "Orient: " .. state.grabOrient .. " (Tap to cycle)"
        end, true, 11)

        local tkRow3 = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 90), BackgroundTransparency = 1 }, ui.telekinesisPad)
        button(tkRow3, "Pull All", UDim2.new(0.33, -2, 1, 0), UDim2.fromOffset(0, 0), function()
            state.grabDist = 12
            state.grabHeightOffset = 0
            if camFollowBtn then
                state.grabFollowCam = true
                camFollowBtn.Text = "Cam: ON"
                camFollowBtn.BackgroundColor3 = accent
            end
        end, false, 11)
        button(tkRow3, "Throw All", UDim2.new(0.34, 0, 1, 0), UDim2.new(0.33, 0, 0, 0), function()
            local cam = getCamera()
            if cam and #gadgets.grabbedBlocks > 0 then
                for _, entry in ipairs(gadgets.grabbedBlocks) do
                    if entry.box and entry.box.Parent then entry.box:Destroy() end
                    if entry.part and entry.part.Parent then
                        entry.part.AssemblyLinearVelocity = cam.CFrame.LookVector * 145 + Vector3.new(0, 18, 0)
                    end
                end
                table.clear(gadgets.grabbedBlocks)
                toolStatus.Text = "Launched all grabbed blocks!"
            end
        end, true, 11)
        button(tkRow3, "Drop All", UDim2.new(0.33, -2, 1, 0), UDim2.new(0.67, 2, 0, 0), function()
            releaseAllBlocks()
            toolStatus.Text = "Dropped all blocks"
        end, false, 11)

        label(ui.telekinesisPad, "Tap multiple loose blocks • Mobile: Cam ON follows view", UDim2.new(1, -12, 0, 22), UDim2.fromOffset(6, 122), 9, MUTED)
    end

    local function giveBlockControlTool()
        removeBlockControlTool()
        local bp = getBackpack()
        if not bp then return end
        local tool = make("Tool", {
            Name = "Block Control Tool",
            RequiresHandle = false,
            ToolTip = "Tap multiple loose/broken blocks up to Grab Range; Cam mode follows camera",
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
            toolStatus.Text = "Block Control equipped (Range: " .. tostring(state.grabRange) .. " studs, Multi-block)"
        end))
        table.insert(gadgets.blockConns, tool.Unequipped:Connect(function()
            if ui.telekinesisPad then ui.telekinesisPad.Visible = false end
        end))
        table.insert(gadgets.blockConns, tool.Activated:Connect(function()
            local cam = getCamera()
            local root = getRoot()
            if not cam then return end
            local maxRange = state.grabRange
            local mp = UserInputService:GetMouseLocation()
            local ray = cam:ViewportPointToRay(mp.X, mp.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { getCharacter() }
            local res = workspace:Raycast(ray.Origin, ray.Direction * maxRange, params)

            local hit = res and res.Instance or nil
            -- Mobile/long-range assist: if ray hit an anchored wall or missed a small distant loose block, find closest loose block along tap cone!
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
                toolStatus.Text = "Released " .. hit.Name .. " (" .. tostring(#gadgets.grabbedBlocks) .. " held)"
                return
            end
            if not isManipulableBlock(hit) then
                toolStatus.Text = "Only loose/moving/destroyed blocks work (not anchored!)"
                return
            end
            if addGrabbedBlock(hit) then
                if root and not state.grabFollowCam then
                    -- Keep grabbed block elevated slightly on initial grab
                    hit.AssemblyLinearVelocity = Vector3.new(0, 12, 0)
                end
                toolStatus.Text = "Holding " .. tostring(#gadgets.grabbedBlocks) .. " block(s) — Range " .. tostring(maxRange)
            end
        end))
    end

    -- Keyboard & Scroll Wheel shortcuts when Block Control Tool is equipped
    track(UserInputService.InputBegan:Connect(function(input, gp)
        if gp or not gadgets.blockTool or #gadgets.grabbedBlocks == 0 then return end
        if input.KeyCode == Enum.KeyCode.E then
            state.grabHeightOffset = math.min(80, state.grabHeightOffset + 4)
        elseif input.KeyCode == Enum.KeyCode.Q then
            state.grabHeightOffset = math.max(-60, state.grabHeightOffset - 4)
        elseif input.KeyCode == Enum.KeyCode.C then
            state.grabFollowCam = not state.grabFollowCam
            if camFollowBtn then
                camFollowBtn.Text = state.grabFollowCam and "Cam: ON" or "Cam: OFF"
                camFollowBtn.BackgroundColor3 = state.grabFollowCam and accent or PANEL2
            end
        elseif input.KeyCode == Enum.KeyCode.R then
            local cam = getCamera()
            if cam then
                for _, entry in ipairs(gadgets.grabbedBlocks) do
                    if entry.box and entry.box.Parent then entry.box:Destroy() end
                    if entry.part and entry.part.Parent then
                        entry.part.AssemblyLinearVelocity = cam.CFrame.LookVector * 145 + Vector3.new(0, 18, 0)
                    end
                end
                table.clear(gadgets.grabbedBlocks)
            end
        elseif input.UserInputType == Enum.UserInputType.MouseWheel then
            if input.Position.Z > 0 then
                state.grabDist = math.max(5, state.grabDist - 2)
            elseif input.Position.Z < 0 then
                state.grabDist = math.min(80, state.grabDist + 2)
            end
        end
    end))

    -- Smooth multi-block telekinetic physics + camera-follow + orientation steady/spin loop
    track(RunService.Heartbeat:Connect(function(dt)
        if #gadgets.grabbedBlocks == 0 then return end
        local cam = getCamera()
        local myRoot = getRoot()
        local count = #gadgets.grabbedBlocks

        for i = #gadgets.grabbedBlocks, 1, -1 do
            local entry = gadgets.grabbedBlocks[i]
            local blk = entry.part
            if not blk or not blk.Parent or blk.Anchored then
                if entry.box and entry.box.Parent then entry.box:Destroy() end
                table.remove(gadgets.grabbedBlocks, i)
            else
                local targetPos
                if state.grabFollowCam and cam then
                    local spread = 0
                    if count > 1 then
                        local ang = (i - 1) * (math.pi * 2 / count)
                        local r = math.min(6, 2.2 + count * 0.4)
                        spread = cam.CFrame.RightVector * (math.cos(ang) * r) + cam.CFrame.UpVector * (math.sin(ang) * r * 0.5)
                    end
                    targetPos = cam.CFrame.Position + cam.CFrame.LookVector * state.grabDist + Vector3.new(0, state.grabHeightOffset * 0.4, 0) + spread
                elseif myRoot then
                    targetPos = myRoot.Position + myRoot.CFrame.LookVector * state.grabDist + Vector3.new(0, 3 + state.grabHeightOffset, 0)
                    if count > 1 then
                        local ang = (i - 1) * (math.pi * 2 / count)
                        targetPos = targetPos + Vector3.new(math.cos(ang) * 2.2, 0, math.sin(ang) * 2.2)
                    end
                end

                if targetPos then
                    local delta = targetPos - blk.Position
                    blk.AssemblyLinearVelocity = delta * 11
                end

                if state.grabOrient == "Free" then
                    blk.AssemblyAngularVelocity = blk.AssemblyAngularVelocity * 0.82
                elseif state.grabOrient == "Spin" then
                    entry.yaw = (entry.yaw or 0) + dt * 2.8
                    blk.AssemblyAngularVelocity = Vector3.new(0, 6.5, 0)
                elseif state.grabOrient == "Lay Flat" then
                    local yaw = math.atan2(blk.CFrame.LookVector.X, blk.CFrame.LookVector.Z)
                    local flatCF = CFrame.new(blk.Position) * CFrame.Angles(0, yaw, 0)
                    blk.CFrame = blk.CFrame:Lerp(flatCF, math.min(1, dt * 8))
                    blk.AssemblyAngularVelocity = Vector3.zero
                elseif state.grabOrient == "Stand Upright" then
                    local yaw = math.atan2(blk.CFrame.LookVector.X, blk.CFrame.LookVector.Z)
                    local upCF = CFrame.new(blk.Position) * CFrame.Angles(0, yaw, math.rad(90))
                    blk.CFrame = blk.CFrame:Lerp(upCF, math.min(1, dt * 8))
                    blk.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end
    end))

    -- Range & Camera Hold Distance inputs for Multi-Block Control
    inputRow(toolsSec, "Block Grab Range (25 - 1500)", tostring(state.grabRange), function(txt, box)
        local n = tonumber(txt)
        state.grabRange = n and math.clamp(n, 25, 1500) or 300
        box.Text = tostring(state.grabRange)
        toolStatus.Text = "Grab range set to " .. tostring(state.grabRange) .. " studs"
    end)
    inputRow(toolsSec, "Block Hold Distance (5 - 80)", tostring(state.grabDist), function(txt, box)
        local n = tonumber(txt)
        state.grabDist = n and math.clamp(n, 5, 80) or 14
        box.Text = tostring(state.grabDist)
    end)

    inputRow(toolsSec, "Push Tool Power (20 - 250)", tostring(state.pushPower), function(txt, box)
        local n = tonumber(txt)
        state.pushPower = n and math.clamp(n, 20, 250) or 75
        box.Text = tostring(state.pushPower)
        toolStatus.Text = "Push Tool power set to " .. tostring(state.pushPower)
    end)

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

    toggleRow(toolsSec, "Give Push Tool (Small Fling)", function(on)
        state.pushTool = on
        if on then
            givePushTool()
            toolStatus.Text = "Push Tool added to Backpack! Equip & tap a player"
        else
            removePushTool()
            toolStatus.Text = "Push Tool removed"
        end
    end)

    toggleRow(toolsSec, "Give Block Control Tool (Multi + Cam)", function(on)
        state.blockControlTool = on
        if on then
            giveBlockControlTool()
            toolStatus.Text = "Block Control Tool added to Backpack!"
        else
            removeBlockControlTool()
            toolStatus.Text = "Block Control Tool removed"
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
        if state.pushTool then givePushTool() end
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

-- Info Tab
do
    local body = section(ui.pages.Info, "Session information")
    local list = label(body, "", UDim2.new(1, 0, 0, 0), UDim2.new(), 13)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.TextWrapped = true

    local function refresh(leaving)
        local lines = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= leaving then
                table.insert(lines, p.DisplayName .. "  (@" .. p.Name .. ")")
            end
        end
        list.Text = "Players in this server: " .. #lines .. "\n" .. table.concat(lines, "\n")
    end
    refresh()
    track(Players.PlayerAdded:Connect(function() task.defer(refresh) end))
    track(Players.PlayerRemoving:Connect(function(p) refresh(p) end))

    local actions = section(ui.pages.Info, "Session actions")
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

    -- Quick Chat Presets (100% clean, uses Roblox's standard filtered chat API)
    local chatSec = section(ui.pages.Info, "Quick Chat Presets")
    local function sendQuickChat(msg)
        local sent = false
        local ok1 = pcall(function()
            local tcs = game:GetService("TextChatService")
            local ch = tcs:FindFirstChild("TextChannels") and tcs.TextChannels:FindFirstChild("RBXGeneral")
            if ch then
                ch:SendAsync(msg)
                sent = true
            end
        end)
        if not (ok1 and sent) then
            pcall(function()
                local ev = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
                local say = ev and ev:FindFirstChild("SayMessageRequest")
                if say then
                    say:FireServer(msg, "All")
                    sent = true
                end
            end)
        end
        actionStatus.Text = sent and ("Sent: " .. msg) or "Chat unavailable in this game"
    end

    local chatPresets = {
        { "Behind you!", "Disaster incoming!" },
        { "Catch me if you can!", "Nice try!" },
    }
    for _, pair in ipairs(chatPresets) do
        local row = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, chatSec)
        button(row, pair[1], UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(0, 0), function() sendQuickChat(pair[1]) end, false, 12)
        button(row, pair[2], UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function() sendQuickChat(pair[2]) end, false, 12)
    end
end

-- POV Tab
do
    local body = section(ui.pages.POV, "Camera field of view")
    local initialFov = getCamera() and getCamera().FieldOfView or 70
    local current = label(body, "Current local FOV: " .. tostring(initialFov), UDim2.new(1, 0, 0, 25), UDim2.new(), 14, WHITE, true)
    local box = make("TextBox", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = DEEP,
        TextColor3 = WHITE,
        Text = tostring(math.floor(initialFov + 0.5)),
        PlaceholderText = "Enter FOV (40–120)",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 14,
    }, body)
    corner(box, 8)
    stroke(box, accent, 1, 0.35)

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

-- Camera Tab (Strictly FOV-circle bounded Camera Lock)
do
    local body = section(ui.pages.Camera, "Camera FOV Lock")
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
            if p ~= LocalPlayer and p.Character then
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

-- Settings Tab
local cleanupScript
do
    local body = section(ui.pages.Settings, "Appearance")

    inputRow(body, "Transparency (0–80%)", "8", function(value)
        local n = tonumber(value)
        if not n then return end
        transparency = math.clamp(n, 0, 80) / 100
        ui.main.BackgroundTransparency = transparency
        if ui.tp then ui.tp.BackgroundTransparency = transparency end
        for _, sf in ipairs(ui.sectionFrames) do sf.BackgroundTransparency = transparency end
    end)

    inputRow(body, "Accent RGB (R,G,B)", "138,43,226", function(value)
        local col = parseRGBColor(value)
        if not col then return end
        local oldAccent = accent
        accent = col
        for _, obj in ipairs(ui.gui:GetDescendants()) do
            if obj:IsA("UIStroke") then obj.Color = accent
            elseif obj:IsA("ScrollingFrame") then obj.ScrollBarImageColor3 = accent
            elseif obj:IsA("TextButton") and obj.BackgroundColor3 == oldAccent then obj.BackgroundColor3 = accent end
        end
        if safetyBlock and safetyBlock.Parent then safetyBlock.Color = accent end
        for _, entry in pairs(espObjects) do
            if entry.boxStroke then entry.boxStroke.Color = accent end
            if entry.highlight and not entry.roleColor then entry.highlight.FillColor = accent end
            for _, seg in ipairs(entry.skeletonLines) do seg.BackgroundColor3 = accent end
        end
    end)

    inputRow(body, "Q Logo RGB (R,G,B)", "255,45,100", function(value)
        local col = parseRGBColor(value)
        if not col then return end
        logoColor = col
        for _, obj in ipairs(ui.gui:GetDescendants()) do
            if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and obj.Text == "Q" then
                obj.TextColor3 = logoColor
            end
        end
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
                    BackgroundTransparency = 0.1,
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
    if state.godMode and applyGodMode then applyGodMode(true) end
    if state.noFallDamage then
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
    end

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

-- Startup Welcome Toast Notification
task.delay(0.35, function()
    if not unloaded then
        showToast("Welcome to Quirante Script", "QuiScript Universal loaded! Tap the Q icon anytime to open/close.", 5)
    end
end)

-- Clean unload function
cleanupScript = function()
    if unloaded then return end
    unloaded = true

    state.speedOn = false
    state.jumpOn = false
    state.noclip = false
    state.fly = false
    state.invisible = false
    state.godMode = false
    state.walkOnWater = false
    state.walkOnLava = false
    state.noFallDamage = false
    state.lowGravity = false
    state.antiVoid = false
    state.fullbright = false
    state.showPerfHud = false
    state.autoCoins = false
    state.autoGems = false
    state.autoLoot = false
    state.autoMine = false
    state.autoChop = false
    state.camLock = false
    state.showFovCircle = false
    state.antiFling = false
    state.hitboxOn = false
    state.hitboxSelectedOnly = false
    state.flingOn = false
    state.flingTouch = false
    state.flingBusy = false
    state.pushBusy = false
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
    state.trollGhostOrbit = false
    state.trollPogo = false
    state.trollStatue = false
    state.trollFlicker = false
    state.trollCrab = false
    state.trollUpsideDown = false
    state.trollFaceBack = false
    state.trollOrbit = false
    state.trollMimic = false
    state.trollRagdoll = false
    state.predictDisaster = false
    state.clickTpTool = false
    state.pushTool = false
    state.blockControlTool = false
    state.visualToolGrab = false
    state.blockOn = false
    state.debrisShield = false

    -- Clear clones & fake tools
    for _, entry in ipairs(gadgets.clones) do
        if entry.model and entry.model.Parent then entry.model:Destroy() end
    end
    table.clear(gadgets.clones)
    for _, t in ipairs(gadgets.fakeTools) do
        if t and t.Parent then t:Destroy() end
    end
    table.clear(gadgets.fakeTools)

    -- Remove tools, waves, walk platforms, perf HUD & release all grabbed blocks
    if gadgets.clickTpConn then pcall(function() gadgets.clickTpConn:Disconnect() end) end
    if gadgets.clickTpTool then gadgets.clickTpTool:Destroy() end
    if gadgets.pushTool then gadgets.pushTool:Destroy() end
    if gadgets.blockTool then gadgets.blockTool:Destroy() end
    for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), getCharacter() }) do
        if container then
            for _, name in ipairs({ "Click TP Tool", "Push Tool", "Block Control Tool" }) do
                local t = container:FindFirstChild(name)
                if t then t:Destroy() end
            end
        end
    end
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj.Name == "QuiPushWave" or obj.Name == "QuiDashWave" then obj:Destroy() end
    end
    for _, entry in ipairs(gadgets.grabbedBlocks) do
        if entry.box and entry.box.Parent then entry.box:Destroy() end
    end
    table.clear(gadgets.grabbedBlocks)

    if ui.telekinesisPad then ui.telekinesisPad.Visible = false end
    if ui.disasterBanner then ui.disasterBanner.Visible = false end
    if gadgets.perfHud and gadgets.perfHud.Parent then gadgets.perfHud:Destroy() end
    for _, c in ipairs(gadgets.disasterConns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(gadgets.blockConns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(gadgets.pushConns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(touchFlingConns) do pcall(function() c:Disconnect() end) end

    -- Restore Lighting (Fullbright) & Workspace Gravity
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

    -- Restore invisibility & God Mode health guard
    if applyInvisible then pcall(applyInvisible, false) end
    if gadgets.healthGuardConn then
        pcall(function() gadgets.healthGuardConn:Disconnect() end)
        gadgets.healthGuardConn = nil
    end

    -- Restore R15 scale, Dead/FallingDown states, and PlatformStand if modified
    local hum = getHumanoid()
    if hum then
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
        pcall(function() hum.PlatformStand = false end)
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
print("QuiScript Universal v6 loaded (ALLOWED_GAME_ID = 0).")
