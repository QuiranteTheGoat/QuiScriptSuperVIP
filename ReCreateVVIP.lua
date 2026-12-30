-- ============================================================================
--  ReCreate by Quirante  (ReCreateVVIP.lua)
--  Standalone Client LocalScript — Compact Landscape Purple & White Edition
--  Set ALLOWED_GAME_ID = 0 for Universal (works in every Roblox game),
--  or replace 0 with your specific PlaceId / GameId to restrict.
-- ============================================================================

local ALLOWED_GAME_ID = 0 -- <-- Change 0 to your Game ID / Place ID here!
if ALLOWED_GAME_ID ~= 0 and game.GameId ~= ALLOWED_GAME_ID and game.PlaceId ~= ALLOWED_GAME_ID then
    return
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[ReCreate] Must run as a client LocalScript.")
    return
end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Clean up any prior instance on re-execute
if type(_G.__ReCreateCleanup) == "function" then
    pcall(_G.__ReCreateCleanup)
end
local oldGui = PlayerGui:FindFirstChild("ReCreateUI")
if oldGui then oldGui:Destroy() end
local oldHl = workspace:FindFirstChild("ReCreateHighlights")
if oldHl then oldHl:Destroy() end

-- Connection & lifecycle tracking
local connections = {}
local unloaded = false
local function track(conn)
    if conn then table.insert(connections, conn) end
    return conn
end

-- Theme Defaults (live editable in the Settings tab!)
local theme = {
    bgDark     = Color3.fromRGB(9, 7, 15),
    bgCell     = Color3.fromRGB(18, 14, 28),
    bgInput    = Color3.fromRGB(13, 10, 22),
    accent     = Color3.fromRGB(155, 48, 255),
    accentHi   = Color3.fromRGB(186, 108, 255),
    border     = Color3.fromRGB(115, 50, 195),
    white      = Color3.fromRGB(252, 250, 255),
    muted      = Color3.fromRGB(185, 172, 212),
    green      = Color3.fromRGB(45, 230, 110),
    red        = Color3.fromRGB(255, 68, 92),
    yellow     = Color3.fromRGB(255, 220, 50),
    gold       = Color3.fromRGB(255, 200, 45),
    panelTrans = 0.04, -- Main + mini-GUI panel transparency (0.00 - 0.85)
    ghostTrans = 0.00, -- Ghost side icon & corner badge transparency (0.00 - 0.90)
    ghostColor = Color3.fromRGB(155, 48, 255),
}

-- Runtime State (ALL toggles start OFF by default!)
local state = {
    -- Main Movement & Abilities
    infiniteJump = false,
    speedOn = false,
    speed = 25, -- Default speed = 25
    slowMove = false,
    fly = false,
    noclip = false,
    noclipToolActive = false,
    noclipJumpscareActive = false,
    wallTool = false,
    wallToolActive = false,
    slowFall = false,
    swim = false,
    float = false,
    freeCam = false,
    night = false,
    day = false,
    forceThirdPerson = false,
    forceFirstPerson = false,
    antiFling = false,
    flingOn = false,
    autoClick = false,
    autoClickCps = 20,
    clickTpTool = false,
    tpFlingTool = false,
    noclipTool = false,
    detectTool = false,
    walkBlock = false,
    walkBlockFollow = true,
    walkBlockSize = 6,
    walkBlockY = nil,
    autoFarmCoins = false,
    autoLoot = false,
    inventoryMenu = false,
    emoteMenu = false,
    cleanChat = false,

    -- Mini-GUI visibility & ESP
    espMenu = false,
    espHighlights = false,
    espSkeleton = false,
    espName = false,
    espDistance = false,
    espBox = false,
    mapOn = false,
    mapListOpen = false,
    gotoMenu = false,
    tpMenu = false,

    -- Camera Lock
    camLock = false,
    camClosest = true,
    camRandom = false,
    showFov = true,
    fovRadius = 75,
    camSmoothness = 0.25,
    camMaxDist = 150,
    camTargetName = "None",
    camTargetPlayer = nil,

    -- Teleport Waypoint
    savedTpCFrame = nil,

    -- Troll
    selectedTrollPlayer = nil,
    activeTrollMode = nil,
    trollRunning = false,
    trollJumpscareCycle = 0,
}

-- Grouped UI & Runtime Tables (keeps top-level local count well below 200!)
local ui = {
    gui = nil, main = nil, content = nil, header = nil, ghostBadge = nil, ghostBadgeIcon = nil,
    sideGhost = nil, sideGhostIcon = nil,
    tabButtons = {}, tabIndicators = {}, pages = {},
    mainToggles = {}, trollButtons = {},
    themedPanels = {}, themedStrokes = {}, themedActiveBtns = {}, themedAccents = {},
    espPanel = nil, tpPanel = nil, gotoPanel = nil, gotoList = nil,
    walkBlockPanel = nil, walkBlockFollowPill = nil,
    invPanel = nil, invScroll = nil, emotePanel = nil,
    detectPanel = nil, detectLabels = {}, detectDistBar = nil, detectDistLabel = nil,
    mapWrap = nil, mapCircle = nil, mapFooter = nil, mapArrowBtn = nil,
    mapListPanel = nil, mapListScroll = nil,
    fovCircle = nil,
    trollPlayerScroll = nil, trollCountLabel = nil, trollActionBtn = nil,
    lockTargetLabel = nil, infoStatsLabel = nil, speedBox = nil, autoClickBox = nil,
    panelTransBox = nil, ghostTransBox = nil, panelRgbBox = nil, ghostRgbBox = nil,
}

local gadgets = {
    clickTpTool = nil, clickTpConn = nil,
    tpFlingTool = nil, tpFlingConns = {},
    tpFlingTarget = nil, tpFlingReturnCF = nil, tpFlingEndTime = 0,
    noclipTool = nil, noclipConns = {},
    wallTool = nil, wallConns = {},
    wallNormal = nil, wallJumpCooldown = 0,
    detectTool = nil, detectConns = {},
    walkBlockPart = nil,
    origLighting = nil,
    origCamPerspective = nil,
    freeCamPos = nil, freeCamYaw = 0, freeCamPitch = 0, freeCamTouchId = nil, freeCamTouchLast = nil,
    trollLastCF = nil, trollStartClock = 0, trollUpdate = nil,
    mapDots = {},
    espPlayers = {},
    espBoxes = {},
    applySpeed = nil,
    stopFreeCam = nil,
    refreshPlayerLists = nil,
    refreshInventory = nil,
    applyPanelTheme = nil,
    applyGhostTheme = nil,
    ensureWalkBlock = nil,
    removeWalkBlock = nil,
    stopEmote = nil,
    playEmote = nil,
    syncNoclipNow = nil,
}

local highlightFolder = Instance.new("Folder")
highlightFolder.Name = "ReCreateHighlights"
highlightFolder.Parent = workspace

-- ============================================================================
--  Core Helper Functions
-- ============================================================================
local function make(className, props, parent)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do inst[k] = v end
    inst.Parent = parent
    return inst
end

local function corner(parent, r)
    return make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end

local function stroke(parent, color, thick, trans, trackAccent)
    local st = make("UIStroke", {
        Color = color or theme.accent,
        Thickness = thick or 1.4,
        Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
    if trackAccent then table.insert(ui.themedStrokes, st) end
    return st
end

local function label(parent, text, size, pos, textSize, color, bold)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = pos,
        Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
        Text = text,
        TextColor3 = color or theme.white,
        TextSize = textSize or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end

local function getCamera() return workspace.CurrentCamera end
local function getChar() return LocalPlayer.Character end
local function getHum()
    local c = LocalPlayer.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getBackpack() return LocalPlayer:FindFirstChildOfClass("Backpack") end
local function isPlayerChar(inst)
    if not inst then return false end
    local m = inst:FindFirstAncestorOfClass("Model")
    return m ~= nil and Players:GetPlayerFromCharacter(m) ~= nil
end

-- Pure Luau Vector Ghost Icon (live color & transparency updates!)
local function drawGhost(parent, size)
    local sz = size or 22
    local box = make("Frame", {
        Name = "GhostIcon",
        Size = UDim2.fromOffset(sz, sz),
        BackgroundTransparency = 1,
    }, parent)
    local body = make("Frame", {
        Name = "Body",
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.72)),
        Position = UDim2.new(0.5, 0, 0.44, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    corner(body, math.floor(sz * 0.36))
    make("Frame", {
        Name = "Skirt",
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.24)),
        Position = UDim2.new(0.5, 0, 0.70, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    for i, xOff in ipairs({ 0.24, 0.50, 0.76 }) do
        make("Frame", {
            Name = "Foot" .. i,
            Size = UDim2.fromOffset(math.floor(sz * 0.22), math.floor(sz * 0.22)),
            Position = UDim2.fromScale(xOff, 0.80),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = theme.white,
            BorderSizePixel = 0,
        }, box)
    end
    for idx, ex in ipairs({ 0.37, 0.63 }) do
        local eye = make("Frame", {
            Name = "Eye" .. idx,
            Size = UDim2.fromOffset(math.max(2, math.floor(sz * 0.12)), math.max(2, math.floor(sz * 0.15))),
            Position = UDim2.fromScale(ex, 0.42),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = theme.bgDark,
            BorderSizePixel = 0,
        }, box)
        corner(eye, 99)
    end
    return box
end

local function drawUserGlyph(parent, size)
    local sz = size or 16
    local box = make("Frame", { Size = UDim2.fromOffset(sz, sz), BackgroundTransparency = 1 }, parent)
    local head = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.38), math.floor(sz * 0.38)),
        Position = UDim2.new(0.5, 0, 0.30, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    corner(head, 99)
    local torso = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.36)),
        Position = UDim2.new(0.5, 0, 0.78, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    corner(torso, 99)
    return box
end

-- Click-vs-Drag helper (PC & Mobile)
local function makeDraggable(handle, targetFrame, onMoved)
    local dragging, dragStart, startPos, moved = false, nil, nil, false
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            if d.Magnitude > 6 and not moved then
                moved = true
                if onMoved then onMoved(true) end
            end
            targetFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end))
end

-- Tile Button (NO ON/OFF text — tap turns glowing accent ON, tap again turns dark OFF!)
local function makeTileBtn(parent, text, size, pos, callback, textSize)
    local active = false
    local btn = make("TextButton", {
        Size = size,
        Position = pos,
        BackgroundColor3 = theme.bgCell,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = theme.white,
        TextSize = textSize or 10,
        Font = Enum.Font.GothamSemibold,
        TextWrapped = true,
        AutoButtonColor = false,
    }, parent)
    corner(btn, 7)
    local st = stroke(btn, theme.border, 1.2, 0.12, true)

    local ctrl = {}
    function ctrl.set(val, silent)
        active = val == true
        btn.BackgroundColor3 = active and theme.accent or theme.bgCell
        st.Color = active and theme.accentHi or theme.border
        st.Thickness = active and 1.6 or 1.2
        if active then ui.themedActiveBtns[btn] = true else ui.themedActiveBtns[btn] = nil end
        if not silent and callback then callback(active) end
    end
    function ctrl.get() return active end
    function ctrl.toggle(silent) ctrl.set(not active, silent) end

    btn.MouseButton1Click:Connect(function() ctrl.toggle(false) end)
    return btn, ctrl
end

-- Compact Pill Toggle (NO ON/OFF text!)
local function makeMiniPill(parent, callback, initial)
    local isOn = initial == true
    local btn = make("TextButton", {
        Size = UDim2.fromOffset(34, 17),
        Position = UDim2.new(1, -38, 0.5, -8.5),
        BackgroundColor3 = isOn and theme.accent or Color3.fromRGB(46, 36, 68),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, parent)
    corner(btn, 9)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(13, 13),
        Position = isOn and UDim2.new(1, -15, 0.5, -6.5) or UDim2.fromOffset(2, 2),
        BackgroundColor3 = isOn and theme.accentHi or Color3.fromRGB(140, 118, 175),
        BorderSizePixel = 0,
    }, btn)
    corner(knob, 99)

    local ctrl = {}
    function ctrl.set(val, silent)
        isOn = val == true
        btn.BackgroundColor3 = isOn and theme.accent or Color3.fromRGB(46, 36, 68)
        knob.BackgroundColor3 = isOn and theme.accentHi or Color3.fromRGB(140, 118, 175)
        knob.Position = isOn and UDim2.new(1, -15, 0.5, -6.5) or UDim2.fromOffset(2, 2)
        if isOn then ui.themedActiveBtns[btn] = true else ui.themedActiveBtns[btn] = nil end
        if not silent and callback then callback(isOn) end
    end
    function ctrl.get() return isOn end
    btn.MouseButton1Click:Connect(function() ctrl.set(not isOn, false) end)
    return ctrl
end

-- Draggable Mini-GUI Factory (automatically tracks Theme & Transparency!)
local function createMiniPanel(name, titleText, width, height, pos, parent)
    local panel = make("Frame", {
        Name = name,
        Size = UDim2.fromOffset(width, height),
        Position = pos,
        BackgroundColor3 = theme.bgDark,
        BackgroundTransparency = theme.panelTrans,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 12,
    }, parent)
    corner(panel, 11)
    stroke(panel, theme.accent, 1.8, 0, true)
    table.insert(ui.themedPanels, panel)

    local head = make("Frame", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        ZIndex = 13,
    }, panel)
    makeDraggable(head, panel)
    label(head, titleText, UDim2.new(1, -48, 1, 0), UDim2.fromOffset(8, 0), 12, theme.white, true).ZIndex = 14

    local closeBtn = make("TextButton", {
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(1, -23, 0, 2),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = theme.white,
        TextSize = 15,
        Font = Enum.Font.GothamBold,
        ZIndex = 14,
    }, head)
    return panel, head, closeBtn
end

-- ============================================================================
--  ScreenGui Root & FOV Circle Overlay
-- ============================================================================
ui.gui = make("ScreenGui", {
    Name = "ReCreateUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

ui.fovCircle = make("Frame", {
    Name = "FovCircle",
    Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 3,
}, ui.gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.fovCircle)
stroke(ui.fovCircle, theme.accentHi, 1.5, 0.12, true)

-- ============================================================================
--  Movement, Walk Block (Frozen Vertically Unless Jumping/Flying!),
--  Spider-Man Walk on Wall Tool, Superhero Fly, Slow Move, Slow Fall, Swim, Float,
--  Free Cam (NO Character Freeze — Move with Joystick & Equip Tools Freely!)
-- ============================================================================
local updatingSpeed = false
gadgets.applySpeed = function()
    local hum = getHum()
    if not hum then return end
    updatingSpeed = true
    local target = 16
    if state.slowMove then
        target = 6
    elseif state.speedOn then
        target = math.clamp(state.speed, 1, 500)
    end
    if hum.WalkSpeed ~= target then hum.WalkSpeed = target end
    updatingSpeed = false
end

local function isNoclipEffective()
    return state.noclip or state.noclipToolActive or state.noclipJumpscareActive
end

gadgets.syncNoclipNow = function()
    if isNoclipEffective() then return end
    local char = getChar()
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
            obj.CanCollide = true
        end
    end
end

-- Walk Block: Frozen below feet! Only moves horizontally & rises when jumping or flying (NEVER drifts up on its own!)
gadgets.ensureWalkBlock = function()
    if gadgets.walkBlockPart and gadgets.walkBlockPart.Parent then return gadgets.walkBlockPart end
    local root, hum = getRoot(), getHum()
    local footOffset = (hum and hum.HipHeight or 2.0) + 0.55
    if root then state.walkBlockY = root.Position.Y - footOffset end
    local p = make("Part", {
        Name = "ReCreateWalkBlock",
        Size = Vector3.new(state.walkBlockSize, 1, state.walkBlockSize),
        Color = theme.accent,
        Material = Enum.Material.Neon,
        Transparency = 0.22,
        Anchored = true,
        CanCollide = true,
        CastShadow = false,
    }, workspace)
    if root then
        p.CFrame = CFrame.new(root.Position.X, state.walkBlockY or (root.Position.Y - footOffset), root.Position.Z)
    end
    stroke(p, theme.white, 0.05, 0.4)
    gadgets.walkBlockPart = p
    return p
end

gadgets.removeWalkBlock = function()
    if gadgets.walkBlockPart and gadgets.walkBlockPart.Parent then
        gadgets.walkBlockPart:Destroy()
    end
    gadgets.walkBlockPart = nil
    state.walkBlockY = nil
end

-- Infinite Jump + Spider-Man Wall Jump-Off
track(UserInputService.JumpRequest:Connect(function()
    if state.wallToolActive and gadgets.wallNormal and os.clock() > gadgets.wallJumpCooldown then
        local root, hum = getRoot(), getHum()
        if root and hum then
            gadgets.wallJumpCooldown = os.clock() + 0.38
            local wn = gadgets.wallNormal
            gadgets.wallNormal = nil
            hum.AutoRotate = true
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
            root.AssemblyLinearVelocity = wn * 46 + Vector3.new(0, 32, 0)
            return
        end
    end
    if not state.infiniteJump then return end
    local hum = getHum()
    if hum and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

-- Spider-Man Walk on Wall Raycast Helper
local function probeSpiderWall(root)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ig = { highlightFolder }
    if getChar() then table.insert(ig, getChar()) end
    if gadgets.walkBlockPart then table.insert(ig, gadgets.walkBlockPart) end
    params.FilterDescendantsInstances = ig

    local look = root.CFrame.LookVector
    local right = root.CFrame.RightVector
    local pos = root.Position
    local rays = {
        { dir = look, dist = 3.6 },
        { dir = (look + Vector3.new(0, -0.35, 0)).Unit, dist = 4.0 },
        { dir = Vector3.new(look.X, 0, look.Z).Unit, dist = 3.8 },
        { dir = (look + right * 0.45).Unit, dist = 3.4 },
        { dir = (look - right * 0.45).Unit, dist = 3.4 },
    }
    for _, r in ipairs(rays) do
        if r.dir.Magnitude > 0.01 then
            local hit = workspace:Raycast(pos, r.dir * r.dist, params)
            if hit and hit.Normal and math.abs(hit.Normal.Y) < 0.72 then
                return hit
            end
        end
    end
    return nil
end

-- Stepped Loop: Troll CFrame Lock, Noclip, Walk Block, Spider-Man Wall Stick, Anti-Fling
track(RunService.Stepped:Connect(function()
    local char = getChar()
    local hum = getHum()
    local root = getRoot()

    -- Re-apply Troll CFrame right before physics step so Roblox never slips off target
    if state.trollRunning and gadgets.trollUpdate then
        gadgets.trollUpdate()
    end

    -- Noclip
    if isNoclipEffective() and char then
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" and obj.CanCollide then
                obj.CanCollide = false
            end
        end
    end

    -- Walk Block: Frozen vertically unless you jump or fly upward; stays frozen completely if Feet Follow is OFF!
    if state.walkBlock and state.walkBlockFollow and gadgets.walkBlockPart and gadgets.walkBlockPart.Parent and root and hum then
        local footOffset = (hum.HipHeight or 2.0) + 0.55
        local targetFeetY = root.Position.Y - footOffset
        if not state.walkBlockY then
            state.walkBlockY = targetFeetY
        elseif state.fly or targetFeetY > state.walkBlockY + 0.25 then
            -- Only rises when jumping or flying upward; NEVER drifts up randomly when standing/walking!
            state.walkBlockY = targetFeetY
        end
        gadgets.walkBlockPart.CFrame = CFrame.new(root.Position.X, state.walkBlockY, root.Position.Z)
    end

    -- Spider-Man Walk on Wall Physics (ONLY while Walk on Wall Tool is equipped!)
    if state.wallToolActive and root and hum and not state.fly and not state.trollRunning and os.clock() > gadgets.wallJumpCooldown then
        local hit = probeSpiderWall(root)
        if hit then
            local n = hit.Normal.Unit
            gadgets.wallNormal = n
            hum.AutoRotate = false
            hum.PlatformStand = false
            -- Snap/stick feet flush onto the wall surface cleanly!
            local footDist = (hum.HipHeight or 2.0) + 0.55
            local stickPos = hit.Position + n * footDist
            local curLook = root.CFrame.LookVector
            local tangentFwd = (curLook - n * curLook:Dot(n))
            if tangentFwd.Magnitude < 0.05 then tangentFwd = Vector3.new(0, 1, 0) - n * n.Y end
            if tangentFwd.Magnitude < 0.05 then tangentFwd = Vector3.new(1, 0, 0) end
            tangentFwd = tangentFwd.Unit
            local rightVec = tangentFwd:Cross(n).Unit
            root.CFrame = CFrame.fromMatrix(stickPos, rightVec, n)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        else
            if gadgets.wallNormal then
                gadgets.wallNormal = nil
                hum.AutoRotate = true
            end
        end
    elseif gadgets.wallNormal and not state.wallToolActive then
        gadgets.wallNormal = nil
        if hum then hum.AutoRotate = true end
    end

    -- Anti-Fling
    if state.antiFling and not state.flingOn and not gadgets.tpFlingTarget then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                for _, obj in ipairs(p.Character:GetDescendants()) do
                    if obj:IsA("BasePart") and obj.CanCollide then obj.CanCollide = false end
                end
            end
        end
        if hum and root and not state.fly and not state.trollRunning and not gadgets.wallNormal then
            if hum.Sit then hum.Sit = false end
            if hum.PlatformStand then hum.PlatformStand = false end
            if root.AssemblyAngularVelocity.Magnitude > 35 then
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
end))

-- Heartbeat Loop: 4-Second TP Fling + Auto Return, Spider-Man Wall Movement, Superhero Fly, Float, Swim, Slow Fall, Fling
track(RunService.Heartbeat:Connect(function(dt)
    local hum = getHum()
    local root = getRoot()
    local cam = getCamera()
    if not hum or not root or hum.Health <= 0 then return end

    -- Fused 4-Second High-Speed TP Fling Tool + Automatic Return to Starting Spot!
    if gadgets.tpFlingTarget then
        if os.clock() >= gadgets.tpFlingEndTime then
            -- 4 seconds done -> TP cleanly back to original saved spot!
            local ret = gadgets.tpFlingReturnCF
            gadgets.tpFlingTarget = nil
            gadgets.tpFlingReturnCF = nil
            root.AssemblyAngularVelocity = Vector3.zero
            root.AssemblyLinearVelocity = Vector3.zero
            if ret then root.CFrame = ret end
            hum.AutoRotate = true
            hum.PlatformStand = false
            return
        end
        local tChar = gadgets.tpFlingTarget.Character
        local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
        if tRoot and tHum and tHum.Health > 0 then
            hum.PlatformStand = false
            hum.AutoRotate = false
            local spinOffset = CFrame.Angles(0, os.clock() * 30, 0).LookVector * 1.45
            root.CFrame = CFrame.new(tRoot.Position + spinOffset + Vector3.new(0, 0.35, 0))
            root.AssemblyLinearVelocity = (tRoot.Position - root.Position) * 24
            root.AssemblyAngularVelocity = Vector3.new(0, 140000, 0)
            return
        else
            -- Target left/died early -> return cleanly!
            local ret = gadgets.tpFlingReturnCF
            gadgets.tpFlingTarget = nil
            gadgets.tpFlingReturnCF = nil
            root.AssemblyAngularVelocity = Vector3.zero
            root.AssemblyLinearVelocity = Vector3.zero
            if ret then root.CFrame = ret end
            hum.AutoRotate = true
            return
        end
    end

    -- Spider-Man Walk on Wall Free Movement along wall tangent plane (UP, SIDEWAYS, DIAGONAL, DOWN!)
    if state.wallToolActive and gadgets.wallNormal and not state.fly and not state.trollRunning then
        local n = gadgets.wallNormal
        local camCF = cam and cam.CFrame or root.CFrame
        local camLook = camCF.LookVector
        local camRight = camCF.RightVector
        local moveF = UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or (UserInputService:IsKeyDown(Enum.KeyCode.S) and -1 or 0)
        local moveS = UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or (UserInputService:IsKeyDown(Enum.KeyCode.A) and -1 or 0)
        if hum.MoveDirection.Magnitude > 0.05 then
            moveF = hum.MoveDirection:Dot(Vector3.new(camLook.X, 0, camLook.Z).Unit)
            moveS = hum.MoveDirection:Dot(Vector3.new(camRight.X, 0, camRight.Z).Unit)
        end
        local rawWish = Vector3.new(camLook.X, 0, camLook.Z) * moveF + Vector3.new(camRight.X, 0, camRight.Z) * moveS
        local tangentWish = rawWish - n * rawWish:Dot(n)
        if tangentWish.Magnitude < 0.05 and moveF > 0 then
            -- Walking straight into a wall climbs straight UP like Spider-Man!
            tangentWish = Vector3.new(0, 1, 0) - n * n.Y
        end
        local spd = math.clamp(state.speed, 20, 120) * 1.15
        if tangentWish.Magnitude > 0.05 then
            root.AssemblyLinearVelocity = tangentWish.Unit * spd
            local rightVec = tangentWish.Unit:Cross(n).Unit
            root.CFrame = root.CFrame:Lerp(CFrame.fromMatrix(root.Position, rightVec, n), math.min(1, dt * 12))
        else
            -- Stick solidly to the wall without sliding down!
            root.AssemblyLinearVelocity = Vector3.new(0, workspace.Gravity * dt, 0)
        end
        root.AssemblyAngularVelocity = Vector3.zero
        return
    end

    -- Fling with FULL FREE MOVEMENT
    if state.flingOn then
        local pos = root.Position
        local look = root.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude > 0.01 then root.CFrame = CFrame.lookAt(pos, pos + flat.Unit) end
        root.AssemblyLinearVelocity = Vector3.new(hum.MoveDirection.X * hum.WalkSpeed, root.AssemblyLinearVelocity.Y, hum.MoveDirection.Z * hum.WalkSpeed)
        root.AssemblyAngularVelocity = Vector3.new(0, 99999, 0)
    end

    -- Superhero Fly: Joystick/WASD drives smooth laying superhero flight, zero freeze!
    if state.fly and cam and not state.trollRunning then
        hum.PlatformStand = false
        hum.AutoRotate = false
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local dir = Vector3.zero

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += look end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= look end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += right end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= right end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then dir += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then dir -= Vector3.new(0, 1, 0) end

        if hum.MoveDirection.Magnitude > 0.04 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
            if flatRight.Magnitude > 0.01 then flatRight = flatRight.Unit end
            dir += (look * hum.MoveDirection:Dot(flatLook)) + (right * hum.MoveDirection:Dot(flatRight))
        end

        local spd = math.clamp(state.speed, 25, 500) * 1.25
        if dir.Magnitude > 0.05 then
            local flyDir = dir.Unit
            root.AssemblyLinearVelocity = flyDir * spd
            local heroCF = CFrame.lookAt(root.Position, root.Position + flyDir) * CFrame.Angles(math.rad(-78), 0, 0)
            root.CFrame = root.CFrame:Lerp(heroCF, math.min(1, dt * 11))
        else
            local bob = math.sin(os.clock() * 2.8) * 0.4
            root.AssemblyLinearVelocity = Vector3.new(0, bob + workspace.Gravity * dt, 0)
            local flatLook = Vector3.new(look.X, 0, look.Z)
            if flatLook.Magnitude > 0.01 then
                root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + flatLook.Unit), math.min(1, dt * 8))
            end
        end
        root.AssemblyAngularVelocity = Vector3.zero
        return
    elseif not state.trollRunning and not gadgets.tpFlingTarget and not gadgets.wallNormal then
        if not hum.AutoRotate then hum.AutoRotate = true end
    end

    -- Float (Move freely in midair — NOT frozen!)
    if state.float and not state.trollRunning then
        hum.PlatformStand = false
        local targetHoverY = root.Position.Y + 4.5
        local vy = math.clamp((targetHoverY - root.Position.Y) * 4, -12, 18)
        local move = hum.MoveDirection * math.max(state.speed, hum.WalkSpeed)
        root.AssemblyLinearVelocity = Vector3.new(move.X, vy + workspace.Gravity * dt, move.Z)
    -- Swim (3D air swim)
    elseif state.swim and cam and not state.trollRunning then
        hum.PlatformStand = false
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local swimDir = Vector3.zero
        if hum.MoveDirection.Magnitude > 0.04 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
            if flatRight.Magnitude > 0.01 then flatRight = flatRight.Unit end
            swimDir += look * hum.MoveDirection:Dot(flatLook) + right * hum.MoveDirection:Dot(flatRight)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then swimDir += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then swimDir -= Vector3.new(0, 1, 0) end
        if swimDir.Magnitude > 0.05 then
            root.AssemblyLinearVelocity = swimDir.Unit * math.max(state.speed, 28)
            root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + swimDir.Unit) * CFrame.Angles(math.rad(-40), 0, 0), math.min(1, dt * 8))
        else
            root.AssemblyLinearVelocity = Vector3.new(0, workspace.Gravity * dt, 0)
        end
    -- Slow Fall
    elseif state.slowFall and not state.fly and not state.trollRunning then
        local vel = root.AssemblyLinearVelocity
        if vel.Y < -10 then root.AssemblyLinearVelocity = Vector3.new(vel.X, -10, vel.Z) end
    end
end))

-- Auto Click Faster Loop
task.spawn(function()
    while not unloaded do
        if state.autoClick then
            local delaySec = 1 / math.clamp(state.autoClickCps, 1, 60)
            local char = getChar()
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                local cam = getCamera()
                local vp = cam and cam.ViewportSize or Vector2.new(500, 400)
                vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 0)
                vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 0)
            end)
            task.wait(delaySec)
        else
            task.wait(0.12)
        end
    end
end)

-- ============================================================================
--  Auto Farm Coins & Auto Loot Engine (ProximityPrompts + Touch Drops + Coins!)
-- ============================================================================
local COIN_KEYS = { "coin", "cash", "money", "gem", "gold", "token", "dollar", "credit", "candy", "star", "orb", "buck", "yen", "reward" }
local LOOT_KEYS = { "chest", "box", "crate", "treasure", "safe", "loot", "drop", "pickup", "item", "gift", "present", "coin", "gem", "bag", "supply", "orb" }

local function matchesKeywords(name, list)
    local low = name:lower()
    for _, kw in ipairs(list) do
        if low:find(kw, 1, true) then return true end
    end
    return false
end

local function safeFirePrompt(prompt)
    pcall(function()
        if type(fireproximityprompt) == "function" then
            fireproximityprompt(prompt)
        else
            prompt:InputHoldBegin()
            task.delay(0.05, function() pcall(function() prompt:InputHoldEnd() end) end)
        end
    end)
end

local function safeTouchPart(part, root)
    pcall(function()
        if type(firetouchinterest) == "function" then
            firetouchinterest(root, part, 0)
            firetouchinterest(root, part, 1)
        else
            local oldCF = root.CFrame
            root.CFrame = part.CFrame
            task.wait(0.06)
            root.CFrame = oldCF
        end
    end)
end

task.spawn(function()
    while not unloaded do
        if state.autoFarmCoins or state.autoLoot then
            local root = getRoot()
            if root then
                local collected = 0
                -- 1. ProximityPrompt Lootables (Chests / Drops / Coins / Items)
                if state.autoLoot then
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        if inst:IsA("ProximityPrompt") and inst.Enabled then
                            local parentObj = inst.Parent
                            local pName = (parentObj and parentObj.Name) or ""
                            local aName = inst.ActionText or ""
                            local oName = inst.ObjectText or ""
                            if matchesKeywords(pName .. " " .. aName .. " " .. oName, LOOT_KEYS) or (aName == "" and oName == "") then
                                local pos = parentObj and parentObj:IsA("BasePart") and parentObj.Position or (parentObj and parentObj:IsA("Model") and parentObj:GetPivot().Position)
                                if pos and (pos - root.Position).Magnitude <= math.max(inst.MaxActivationDistance + 6, 38) then
                                    safeFirePrompt(inst)
                                    collected += 1
                                    if collected >= 5 then break end
                                end
                            end
                        end
                    end
                end

                -- 2. Coins & Touchable Loot Drops in Workspace
                local scanCount = 0
                for _, inst in ipairs(workspace:GetDescendants()) do
                    scanCount += 1
                    if scanCount > 900 then break end
                    if inst:IsA("BasePart") and not inst:IsA("Terrain") and not isPlayerChar(inst) and inst.Name ~= "ReCreateWalkBlock" and inst.Transparency < 1 then
                        local d = (inst.Position - root.Position).Magnitude
                        if d > 0.5 and d <= 260 then
                            local isCoin = state.autoFarmCoins and (matchesKeywords(inst.Name, COIN_KEYS) or (inst.Parent and matchesKeywords(inst.Parent.Name, COIN_KEYS))) and inst.Size.Magnitude < 12
                            local hasTouch = state.autoLoot and (inst:FindFirstChildOfClass("TouchTransmitter") ~= nil) and matchesKeywords(inst.Name, LOOT_KEYS) and inst.Size.Magnitude < 14
                            if isCoin or hasTouch then
                                if d <= 28 then
                                    safeTouchPart(inst, root)
                                else
                                    root.AssemblyLinearVelocity = Vector3.zero
                                    root.CFrame = CFrame.new(inst.Position + Vector3.new(0, 1.5, 0))
                                    task.wait(0.08)
                                end
                                collected += 1
                                if collected >= 6 then break end
                            end
                        end
                    end
                end
            end
            task.wait(0.28)
        else
            task.wait(0.25)
        end
    end
end)

-- ============================================================================
--  Lighting & Camera Perspective & FIXED Free Cam (Zero Character Freeze!)
-- ============================================================================
local function saveOrigLighting()
    if not gadgets.origLighting then
        gadgets.origLighting = {
            clockTime = Lighting.ClockTime, brightness = Lighting.Brightness,
            ambient = Lighting.Ambient, outdoorAmbient = Lighting.OutdoorAmbient,
        }
    end
end

local function applyTimeOfDay(mode)
    saveOrigLighting()
    if mode == "Night" then
        Lighting.ClockTime = 0; Lighting.Brightness = 1.2
        Lighting.Ambient = Color3.fromRGB(35, 32, 58); Lighting.OutdoorAmbient = Color3.fromRGB(30, 28, 52)
    elseif mode == "Day" then
        Lighting.ClockTime = 13.5; Lighting.Brightness = 2.6
        Lighting.Ambient = Color3.fromRGB(165, 165, 175); Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 185)
    elseif gadgets.origLighting then
        Lighting.ClockTime = gadgets.origLighting.clockTime
        Lighting.Brightness = gadgets.origLighting.brightness
        Lighting.Ambient = gadgets.origLighting.ambient
        Lighting.OutdoorAmbient = gadgets.origLighting.outdoorAmbient
    end
end

local function applyPerspective(mode)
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
    elseif mode == "First" then
        LocalPlayer.CameraMinZoomDistance = 0.5
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
    elseif gadgets.origCamPerspective then
        LocalPlayer.CameraMode = gadgets.origCamPerspective.mode
        LocalPlayer.CameraMinZoomDistance = gadgets.origCamPerspective.minZoom
        LocalPlayer.CameraMaxZoomDistance = gadgets.origCamPerspective.maxZoom
    end
end

-- Free Cam: Character stays at location & CAN walk with joystick AND equip any tool freely,
-- while camera flies anywhere & looks anywhere with full noclip!
gadgets.stopFreeCam = function()
    state.freeCam = false
    gadgets.freeCamPos = nil
    gadgets.freeCamTouchId = nil
    local cam = getCamera()
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        local hum = getHum()
        if hum then cam.CameraSubject = hum end
    end
    gadgets.applySpeed()
end

track(UserInputService.InputBegan:Connect(function(input, gpe)
    if not state.freeCam or gpe then return end
    if input.UserInputType == Enum.UserInputType.Touch and not gadgets.freeCamTouchId then
        local cam = getCamera()
        if cam and input.Position.X > cam.ViewportSize.X * 0.35 then
            gadgets.freeCamTouchId = input
            gadgets.freeCamTouchLast = input.Position
        end
    end
end))
track(UserInputService.InputChanged:Connect(function(input)
    if not state.freeCam then return end
    if input == gadgets.freeCamTouchId and gadgets.freeCamTouchLast then
        local d = input.Position - gadgets.freeCamTouchLast
        gadgets.freeCamTouchLast = input.Position
        gadgets.freeCamYaw -= d.X * 0.0055
        gadgets.freeCamPitch = math.clamp(gadgets.freeCamPitch - d.Y * 0.0055, -1.48, 1.48)
    end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if input == gadgets.freeCamTouchId then
        gadgets.freeCamTouchId = nil
        gadgets.freeCamTouchLast = nil
    end
end))

track(RunService.RenderStepped:Connect(function(dt)
    if not state.freeCam then return end
    local cam = getCamera()
    if not cam then return end
    if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
    if not gadgets.freeCamPos then
        gadgets.freeCamPos = cam.CFrame.Position
        local rx, ry = cam.CFrame:ToEulerAnglesYXZ()
        gadgets.freeCamPitch = rx; gadgets.freeCamYaw = ry
    end

    -- Look freely with Right-Click drag OR I/J/K/L look keys OR Touch drag!
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local delta = UserInputService:GetMouseDelta()
        gadgets.freeCamYaw -= delta.X * 0.0045
        gadgets.freeCamPitch = math.clamp(gadgets.freeCamPitch - delta.Y * 0.0045, -1.48, 1.48)
    end
    local lookSpd = 1.9 * dt
    if UserInputService:IsKeyDown(Enum.KeyCode.J) then gadgets.freeCamYaw -= lookSpd end
    if UserInputService:IsKeyDown(Enum.KeyCode.L) then gadgets.freeCamYaw += lookSpd end
    if UserInputService:IsKeyDown(Enum.KeyCode.I) then gadgets.freeCamPitch = math.min(1.48, gadgets.freeCamPitch + lookSpd) end
    if UserInputService:IsKeyDown(Enum.KeyCode.K) then gadgets.freeCamPitch = math.max(-1.48, gadgets.freeCamPitch - lookSpd) end

    -- Fly camera anywhere through walls with Arrow keys (or Right-Click + WASD / E / Q)!
    local rotCF = CFrame.Angles(gadgets.freeCamPitch, gadgets.freeCamYaw, 0)
    local move = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.Up) then move += rotCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Down) then move -= rotCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Right) then move += rotCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Left) then move -= rotCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += rotCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= rotCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += rotCF.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= rotCF.RightVector end
    end

    if move.Magnitude > 0.01 then
        gadgets.freeCamPos += move.Unit * (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 120 or 58) * dt
    end
    cam.CFrame = CFrame.new(gadgets.freeCamPos) * rotCF
end))

-- ============================================================================
--  Clean Chat Helper (ToS-Safe — keeps chat friendly without filter/ban evasion)
-- ============================================================================
local cleanToastLabel = nil
local function showCleanNotice(msgText)
    if not ui.gui then return end
    if not cleanToastLabel then
        cleanToastLabel = make("TextLabel", {
            Size = UDim2.fromOffset(280, 26),
            Position = UDim2.new(0.5, -140, 0, 14),
            BackgroundColor3 = theme.bgDark,
            BackgroundTransparency = 0.08,
            Font = Enum.Font.GothamBold,
            TextColor3 = theme.white,
            TextSize = 11,
            Visible = false,
            ZIndex = 25,
        }, ui.gui)
        corner(cleanToastLabel, 8)
        stroke(cleanToastLabel, theme.accent, 1.4, 0, true)
    end
    cleanToastLabel.Text = msgText
    cleanToastLabel.Visible = true
    task.delay(2.2, function() if cleanToastLabel then cleanToastLabel.Visible = false end end)
end
track(LocalPlayer.Chatted:Connect(function(msg)
    if not state.cleanChat or not msg or msg == "" then return end
    if msg == msg:upper() and #msg > 10 and msg:find("%a") then
        showCleanNotice("Clean Chat: Tip — lower caps helps avoid spam warnings.")
    end
end))

-- ============================================================================
--  Common Roblox Entity Detection Engine (Players, NPCs [Safe/Unsafe], Anomalies, Roles)
-- ============================================================================
local ROLE_WEAPONS = {
    Murderer = { "knife", "murderer", "blade", "dagger", "machete", "scythe" },
    Sheriff  = { "gun", "revolver", "pistol", "sheriff", "deagle", "magnum" },
    Imposter = { "imposter", "impostor", "sabotage", "killer", "traitor" },
}
local UNSAFE_NPC_KEYS = {
    "anomaly", "monster", "entity", "killer", "boss", "zombie", "enemy", "hostile",
    "chaser", "stalker", "demon", "beast", "hunter", "mimic", "seek", "figure",
    "rush", "ambush", "screech", "nextbot", "slender", "wendigo", "skinwalker",
    "ghost", "shadow", "creepy", "scary", "murder", "imposter", "creature", "mutant",
}
local ANOMALY_KEYS = {
    "anomaly", "monster", "entity", "creature", "beast", "demon", "stalker",
    "mimic", "nextbot", "seek", "figure", "rush", "ambush", "wendigo", "skinwalker", "slender",
}

local function hasMatchingTool(player, keywords)
    local function scan(container)
        if not container then return false end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") then
                local nm = item.Name:lower()
                for _, kw in ipairs(keywords) do
                    if nm:find(kw, 1, true) then return true end
                end
            end
        end
        return false
    end
    if player.Character and scan(player.Character) then return true end
    return scan(player:FindFirstChildOfClass("Backpack"))
end

local function getPlayerRole(player)
    local attrRole = player:GetAttribute("Role") or player:GetAttribute("TeamRole") or player:GetAttribute("Class")
    if type(attrRole) == "string" and attrRole ~= "" then
        local low = attrRole:lower()
        if low:find("murder") then return "Murderer" end
        if low:find("sheriff") then return "Sheriff" end
        if low:find("impost") or low:find("killer") or low:find("traitor") then return "Imposter" end
    end
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        for _, child in ipairs(ls:GetChildren()) do
            if child:IsA("StringValue") then
                local low = child.Value:lower()
                if low:find("murder") then return "Murderer" end
                if low:find("sheriff") then return "Sheriff" end
                if low:find("impost") then return "Imposter" end
            end
        end
    end
    if player.Team then
        local tn = player.Team.Name:lower()
        if tn:find("murder") then return "Murderer" end
        if tn:find("sheriff") then return "Sheriff" end
        if tn:find("impost") then return "Imposter" end
    end
    if hasMatchingTool(player, ROLE_WEAPONS.Murderer) then return "Murderer" end
    if hasMatchingTool(player, ROLE_WEAPONS.Sheriff) then return "Sheriff" end
    if hasMatchingTool(player, ROLE_WEAPONS.Imposter) then return "Imposter" end
    return nil
end

local function isUnsafeNameOrAttr(inst)
    if inst:GetAttribute("Hostile") == true or inst:GetAttribute("Unsafe") == true or inst:GetAttribute("Safe") == false then return true end
    if inst:GetAttribute("Safe") == true or inst:GetAttribute("Friendly") == true then return false end
    return matchesKeywords(inst.Name, UNSAFE_NPC_KEYS)
end

local function isAnomalyModel(inst)
    for _, tag in ipairs({ "Anomaly", "Monster", "Entity", "Nextbot" }) do
        if CollectionService:HasTag(inst, tag) then return true end
    end
    return matchesKeywords(inst.Name, ANOMALY_KEYS)
end

local function scanGameEntities()
    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or Vector3.zero
    local result = {
        players = {}, npcs = {}, anomalies = {},
        counts = { Player = 0, NPC = 0, Anomaly = 0, Imposter = 0, Murderer = 0, Sheriff = 0 },
        nearestDist = nil,
    }
    local function noteDist(d)
        if not result.nearestDist or d < result.nearestDist then result.nearestDist = d end
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local pr = p.Character:FindFirstChild("HumanoidRootPart")
            local ph = p.Character:FindFirstChildOfClass("Humanoid")
            if pr and ph and ph.Health > 0 then
                local d = (pr.Position - myPos).Magnitude
                local role = getPlayerRole(p)
                table.insert(result.players, { player = p, name = p.DisplayName, pos = pr.Position, dist = d, role = role })
                result.counts.Player += 1
                if role and result.counts[role] ~= nil then result.counts[role] += 1 end
                noteDist(d)
            end
        end
    end

    local seenModels = {}
    local scanned = 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        scanned += 1
        if scanned > 900 then break end
        if inst:IsA("Model") and not seenModels[inst] and not isPlayerChar(inst) and inst ~= getChar() then
            local hum = inst:FindFirstChildOfClass("Humanoid")
            local hrp = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChild("Head")
            if isAnomalyModel(inst) and hrp then
                seenModels[inst] = true
                local d = (hrp.Position - myPos).Magnitude
                table.insert(result.anomalies, { model = inst, name = inst.Name, pos = hrp.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.Anomaly += 1
                noteDist(d)
            elseif hum and hum.Health > 0 and hrp then
                seenModels[inst] = true
                local d = (hrp.Position - myPos).Magnitude
                table.insert(result.npcs, { model = inst, name = inst.Name, pos = hrp.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.NPC += 1
                noteDist(d)
            end
        elseif inst:IsA("BasePart") and not seenModels[inst] and not isPlayerChar(inst) and inst.Parent and inst.Parent ~= workspace then
            if isAnomalyModel(inst) and not inst:IsA("Terrain") and inst.Size.Magnitude > 2 then
                seenModels[inst] = true
                local d = (inst.Position - myPos).Magnitude
                table.insert(result.anomalies, { model = inst, name = inst.Name, pos = inst.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.Anomaly += 1
                noteDist(d)
            end
        end
    end
    return result
end

local function formatDist1mTo1km(studs)
    if not studs then return "--" end
    local meters = math.clamp(math.floor(studs * 0.28 + 0.5), 1, 1000)
    if meters >= 1000 then return "1km"
    elseif meters >= 100 then return string.format("%.2fkm", meters / 1000) end
    return tostring(meters) .. "m"
end

-- ============================================================================
--  Tools: Click TP, 4-Second TP Fling + Auto Return, Noclip Tool,
--  Spider-Man Walk on Wall Tool, Detect Tool
-- ============================================================================

-- 1. Click TP Tool
local function removeClickTpTool()
    if gadgets.clickTpConn then pcall(function() gadgets.clickTpConn:Disconnect() end) gadgets.clickTpConn = nil end
    if gadgets.clickTpTool then gadgets.clickTpTool:Destroy() gadgets.clickTpTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Click TP Tool") then c:FindFirstChild("Click TP Tool"):Destroy() end
    end
end

local function giveClickTpTool()
    removeClickTpTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Click TP Tool", RequiresHandle = false, ToolTip = "Tap/click anywhere to teleport" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.3, 0.9, 0.3), Material = Enum.Material.Neon, Color = theme.accent, CanCollide = false, Massless = true }, tool)
    gadgets.clickTpTool = tool
    gadgets.clickTpConn = tool.Activated:Connect(function()
        local root, cam = getRoot(), getCamera()
        if not root or not cam then return end
        local mp = UserInputService:GetMouseLocation()
        local ray = cam:ViewportPointToRay(mp.X, mp.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        if getChar() then params.FilterDescendantsInstances = { getChar() } end
        local res = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
        local targetPos = res and res.Position or (ray.Origin + ray.Direction * 60)
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3.2, 0))
    end)
end

-- 2. Fused 4-Second High-Speed TP Fling Tool + Auto Return (Fused SET TP + Return!)
local function stopTpFlingAndReturn()
    local ret = gadgets.tpFlingReturnCF
    gadgets.tpFlingTarget = nil
    gadgets.tpFlingReturnCF = nil
    gadgets.tpFlingEndTime = 0
    local root, hum = getRoot(), getHum()
    if root then
        root.AssemblyAngularVelocity = Vector3.zero
        root.AssemblyLinearVelocity = Vector3.zero
        if ret then root.CFrame = ret end
    end
    if hum then
        hum.AutoRotate = true
        hum.PlatformStand = false
    end
end

local function removeTpFlingTool()
    stopTpFlingAndReturn()
    for _, c in ipairs(gadgets.tpFlingConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.tpFlingConns)
    if gadgets.tpFlingTool then gadgets.tpFlingTool:Destroy() gadgets.tpFlingTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("TP Fling Tool") then c:FindFirstChild("TP Fling Tool"):Destroy() end
    end
end

local function pickPlayerOnTapOrAim()
    local root, cam = getRoot(), getCamera()
    if not root or not cam then return nil end
    local mp = UserInputService:GetMouseLocation()
    local ray = cam:ViewportPointToRay(mp.X, mp.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    if getChar() then params.FilterDescendantsInstances = { getChar() } end
    local res = workspace:Raycast(ray.Origin, ray.Direction * 160, params)
    if res and res.Instance then
        local m = res.Instance:FindFirstAncestorOfClass("Model")
        local p = m and Players:GetPlayerFromCharacter(m)
        if p and p ~= LocalPlayer then return p end
    end
    local best, bestDist = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local tRoot = p.Character:FindFirstChild("HumanoidRootPart")
            local tHum = p.Character:FindFirstChildOfClass("Humanoid")
            if tRoot and tHum and tHum.Health > 0 then
                local d = (tRoot.Position - root.Position).Magnitude
                local dot = ray.Direction.Unit:Dot((tRoot.Position - ray.Origin).Unit)
                if dot > 0.72 and d < bestDist then bestDist = d best = p end
            end
        end
    end
    return best
end

local function giveTpFlingTool()
    removeTpFlingTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "TP Fling Tool", RequiresHandle = false, ToolTip = "Tap player: 4s high-speed fling then TP back!" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.8, 0.35), Material = Enum.Material.Neon, Color = theme.accentHi, CanCollide = false, Massless = true }, tool)
    gadgets.tpFlingTool = tool
    table.insert(gadgets.tpFlingConns, tool.Activated:Connect(function()
        if gadgets.tpFlingTarget then return end -- already in active 4s fling
        local root = getRoot()
        local p = pickPlayerOnTapOrAim()
        if root and p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            -- Save exact starting position (fused SET TP + Return after 4s!)
            gadgets.tpFlingReturnCF = root.CFrame
            gadgets.tpFlingTarget = p
            gadgets.tpFlingEndTime = os.clock() + 4.0
            root.CFrame = p.Character.HumanoidRootPart.CFrame + Vector3.new(0, 0.5, 0)
        end
    end))
    table.insert(gadgets.tpFlingConns, tool.Unequipped:Connect(function()
        stopTpFlingAndReturn()
    end))
end

-- 3. Noclip Tool (Equip = Noclip ON, Unequip = Noclip OFF!)
local function removeNoclipTool()
    state.noclipToolActive = false
    for _, c in ipairs(gadgets.noclipConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.noclipConns)
    if gadgets.noclipTool then gadgets.noclipTool:Destroy() gadgets.noclipTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Noclip Tool") then c:FindFirstChild("Noclip Tool"):Destroy() end
    end
    gadgets.syncNoclipNow()
end

local function giveNoclipTool()
    removeNoclipTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Noclip Tool", RequiresHandle = false, ToolTip = "Equip for Noclip — unequip turns Noclip OFF" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.75, 0.35), Material = Enum.Material.Neon, Color = theme.accent, CanCollide = false, Massless = true }, tool)
    gadgets.noclipTool = tool
    table.insert(gadgets.noclipConns, tool.Equipped:Connect(function() state.noclipToolActive = true end))
    table.insert(gadgets.noclipConns, tool.Unequipped:Connect(function() state.noclipToolActive = false gadgets.syncNoclipNow() end))
end

-- 4. Spider-Man Walk on Wall Tool (ONLY works while equipped!)
local function removeWallTool()
    state.wallToolActive = false
    gadgets.wallNormal = nil
    for _, c in ipairs(gadgets.wallConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.wallConns)
    if gadgets.wallTool then gadgets.wallTool:Destroy() gadgets.wallTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Walk on Wall Tool") then c:FindFirstChild("Walk on Wall Tool"):Destroy() end
    end
    local hum = getHum()
    if hum then hum.AutoRotate = true hum.PlatformStand = false end
end

local function giveWallTool()
    removeWallTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Walk on Wall Tool", RequiresHandle = false, ToolTip = "Spider-Man Wall Walk — active only while equipped" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.75, 0.35), Material = Enum.Material.Neon, Color = theme.accentHi, CanCollide = false, Massless = true }, tool)
    gadgets.wallTool = tool
    table.insert(gadgets.wallConns, tool.Equipped:Connect(function()
        state.wallToolActive = true
        gadgets.wallJumpCooldown = 0
    end))
    table.insert(gadgets.wallConns, tool.Unequipped:Connect(function()
        state.wallToolActive = false
        gadgets.wallNormal = nil
        local hum = getHum()
        if hum then hum.AutoRotate = true hum.PlatformStand = false end
    end))
end

-- 5. Detect Tool (opens Detection panel while held!)
local function removeDetectTool()
    for _, c in ipairs(gadgets.detectConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.detectConns)
    if gadgets.detectTool then gadgets.detectTool:Destroy() gadgets.detectTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Detect Tool") then c:FindFirstChild("Detect Tool"):Destroy() end
    end
    if ui.detectPanel then ui.detectPanel.Visible = false end
end

local function refreshDetectionPanel()
    if not ui.detectPanel or not ui.detectPanel.Visible then return end
    local scan = scanGameEntities()
    local c = scan.counts
    if ui.detectLabels.Player then ui.detectLabels.Player.Text = "Player: " .. tostring(c.Player) end
    if ui.detectLabels.NPC then
        ui.detectLabels.NPC.Text = "NPC: " .. tostring(c.NPC)
        ui.detectLabels.NPC.TextColor3 = c.NPC > 0 and theme.white or theme.muted
    end
    if ui.detectLabels.NPCBadge then
        if c.NPC > 0 then
            local anyUnsafe = false
            for _, n in ipairs(scan.npcs) do if not n.safe then anyUnsafe = true break end end
            ui.detectLabels.NPCBadge.Text = anyUnsafe and "Unsafe" or "Safe"
            ui.detectLabels.NPCBadge.TextColor3 = anyUnsafe and theme.red or theme.green
        else ui.detectLabels.NPCBadge.Text = "" end
    end
    if ui.detectLabels.Anomaly then
        ui.detectLabels.Anomaly.Text = "Anomaly: " .. tostring(c.Anomaly)
        ui.detectLabels.Anomaly.TextColor3 = c.Anomaly > 0 and theme.red or theme.muted
    end
    if ui.detectLabels.AnomalyBadge then
        if c.Anomaly > 0 then
            local anySafe = false
            for _, a in ipairs(scan.anomalies) do if a.safe then anySafe = true break end end
            ui.detectLabels.AnomalyBadge.Text = anySafe and "Safe" or "Unsafe"
            ui.detectLabels.AnomalyBadge.TextColor3 = anySafe and theme.green or theme.red
        else ui.detectLabels.AnomalyBadge.Text = "" end
    end
    if ui.detectLabels.Imposter then ui.detectLabels.Imposter.Text = "Imposter: " .. tostring(c.Imposter) end
    if ui.detectLabels.Murderer then ui.detectLabels.Murderer.Text = "Murderer: " .. tostring(c.Murderer) end
    if ui.detectLabels.Sheriff  then ui.detectLabels.Sheriff.Text  = "Sheriff: " .. tostring(c.Sheriff) end
    if ui.detectDistLabel and ui.detectDistBar then
        ui.detectDistLabel.Text = "Dist: " .. formatDist1mTo1km(scan.nearestDist)
        local ratio = scan.nearestDist and math.clamp(1 - (scan.nearestDist / 1200), 0.08, 1) or 0
        ui.detectDistBar.Size = UDim2.new(ratio, 0, 1, 0)
    end
end

local function giveDetectTool()
    removeDetectTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Detect Tool", RequiresHandle = false, ToolTip = "Hold to open Detection panel" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.7, 0.35), Material = Enum.Material.Neon, Color = theme.accentHi, CanCollide = false, Massless = true }, tool)
    gadgets.detectTool = tool
    table.insert(gadgets.detectConns, tool.Equipped:Connect(function()
        if ui.detectPanel then ui.detectPanel.Visible = true refreshDetectionPanel() end
    end))
    table.insert(gadgets.detectConns, tool.Unequipped:Connect(function()
        if ui.detectPanel then ui.detectPanel.Visible = false end
    end))
    table.insert(gadgets.detectConns, task.spawn(function()
        while not unloaded and gadgets.detectTool and gadgets.detectTool.Parent do
            refreshDetectionPanel()
            task.wait(0.35)
        end
    end))
end

-- ============================================================================
--  ESP System (Highlights, Skeleton, Name, Distance, + Box/Treasure ESP!)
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

local function makeLine2D(parent, col, thick)
    return make("Frame", {
        Size = UDim2.fromOffset(0, thick), BackgroundColor3 = col or theme.accentHi,
        BorderSizePixel = 0, Visible = false, ZIndex = 4,
    }, parent)
end

local function posLine2D(frame, p1, p2, thick)
    local d = (p2 - p1).Magnitude
    frame.Size = UDim2.fromOffset(d, thick or 1.5)
    frame.Position = UDim2.fromOffset(p1.X, p1.Y)
    frame.Rotation = math.deg(math.atan2(p2.Y - p1.Y, p2.X - p1.X))
    frame.Visible = true
end

local function getOrCreateEsp(plr)
    local e = gadgets.espPlayers[plr]
    if e then return e end
    local hl = make("Highlight", {
        Adornee = nil, Enabled = false,
        FillColor = theme.accent, FillTransparency = 0.6,
        OutlineColor = theme.white, OutlineTransparency = 0.1,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, highlightFolder)
    local lbl = make("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.fromOffset(200, 20), AnchorPoint = Vector2.new(0.5, 1),
        Font = Enum.Font.GothamBold, Text = "", TextColor3 = theme.white, TextSize = 12,
        TextStrokeTransparency = 0.15, TextStrokeColor3 = theme.bgDark, Visible = false, ZIndex = 5,
    }, ui.gui)
    e = { highlight = hl, label = lbl, bones = {} }
    gadgets.espPlayers[plr] = e
    return e
end

local function removeEsp(plr)
    local e = gadgets.espPlayers[plr]
    if not e then return end
    if e.highlight then e.highlight:Destroy() end
    if e.label then e.label:Destroy() end
    for _, b in ipairs(e.bones) do if b and b.Parent then b:Destroy() end end
    gadgets.espPlayers[plr] = nil
end

local TREASURE_KEYS = { "box", "chest", "treasure", "crate", "safe", "gift", "present", "loot", "vault", "case", "cache", "coffer" }

local function clearBoxEsp()
    for adornee, data in pairs(gadgets.espBoxes) do
        if data.hl then data.hl:Destroy() end
        if data.lbl then data.lbl:Destroy() end
        gadgets.espBoxes[adornee] = nil
    end
end

local boxScanTimer = 0
track(RunService.RenderStepped:Connect(function(dt)
    local cam, myRoot = getCamera(), getRoot()
    if not cam then return end

    -- Player ESP
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local e = getOrCreateEsp(plr)
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hrp and hum and hum.Health > 0 then
                if state.espHighlights then
                    e.highlight.Adornee = char
                    e.highlight.Enabled = true
                    e.highlight.FillColor = theme.accent
                else e.highlight.Enabled = false end
                if state.espName or state.espDistance then
                    local head = char:FindFirstChild("Head") or hrp
                    local sp = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 2.4, 0))
                    if sp.Z > 0 then
                        local txt = state.espName and plr.DisplayName or ""
                        if state.espDistance then
                            local d = myRoot and math.floor((hrp.Position - myRoot.Position).Magnitude) or 0
                            txt = (txt ~= "" and (txt .. " ") or "") .. "[" .. tostring(d) .. "m]"
                        end
                        e.label.Text = txt; e.label.Position = UDim2.fromOffset(sp.X, sp.Y); e.label.Visible = true
                    else e.label.Visible = false end
                else e.label.Visible = false end
                if state.espSkeleton then
                    local isR15 = char:FindFirstChild("UpperTorso") ~= nil
                    local bones = isR15 and R15_BONES or R6_BONES
                    while #e.bones < #bones do table.insert(e.bones, makeLine2D(ui.gui, theme.accentHi, 1.8)) end
                    for idx, bone in ipairs(bones) do
                        local seg = e.bones[idx]
                        local spA, spB
                        if isR15 then
                            local pA, pB = char:FindFirstChild(bone[1]), char:FindFirstChild(bone[2])
                            if pA and pB then spA = cam:WorldToViewportPoint(pA.Position) spB = cam:WorldToViewportPoint(pB.Position) end
                        else
                            local pA, pB = char:FindFirstChild(bone[1]), char:FindFirstChild(bone[3])
                            if pA and pB then spA = cam:WorldToViewportPoint((pA.CFrame * bone[2]).Position) spB = cam:WorldToViewportPoint((pB.CFrame * bone[4]).Position) end
                        end
                        if spA and spB and spA.Z > 0 and spB.Z > 0 then
                            seg.BackgroundColor3 = theme.accentHi
                            posLine2D(seg, Vector2.new(spA.X, spA.Y), Vector2.new(spB.X, spB.Y), 1.8)
                        else seg.Visible = false end
                    end
                    for idx = #bones + 1, #e.bones do e.bones[idx].Visible = false end
                else
                    for _, seg in ipairs(e.bones) do seg.Visible = false end
                end
            else
                e.highlight.Enabled = false; e.label.Visible = false
                for _, seg in ipairs(e.bones) do seg.Visible = false end
            end
        end
    end

    -- Box / Treasure ESP
    if not state.espBox then
        if next(gadgets.espBoxes) ~= nil then clearBoxEsp() end
    else
        boxScanTimer -= dt
        if boxScanTimer <= 0 then
            boxScanTimer = 0.75
            local activeSet = {}
            local scanned = 0
            for _, inst in ipairs(workspace:GetDescendants()) do
                scanned += 1
                if scanned > 900 then break end
                if inst:IsA("BasePart") and not inst:IsA("Terrain") and not isPlayerChar(inst) and inst.Name ~= "ReCreateWalkBlock" then
                    local target = inst
                    if inst.Parent and inst.Parent:IsA("Model") and matchesKeywords(inst.Parent.Name, TREASURE_KEYS) then
                        target = inst.Parent
                    elseif not matchesKeywords(inst.Name, TREASURE_KEYS) then
                        target = nil
                    end
                    if target and not activeSet[target] then
                        activeSet[target] = true
                        if not gadgets.espBoxes[target] then
                            local hl = make("Highlight", {
                                Adornee = target, Enabled = true,
                                FillColor = theme.gold, FillTransparency = 0.55,
                                OutlineColor = theme.white, OutlineTransparency = 0.05,
                                DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                            }, highlightFolder)
                            local lbl = make("TextLabel", {
                                BackgroundTransparency = 1, Size = UDim2.fromOffset(180, 18), AnchorPoint = Vector2.new(0.5, 1),
                                Font = Enum.Font.GothamBold, Text = target.Name, TextColor3 = theme.gold, TextSize = 11,
                                TextStrokeTransparency = 0.15, TextStrokeColor3 = theme.bgDark, Visible = false, ZIndex = 5,
                            }, ui.gui)
                            gadgets.espBoxes[target] = { hl = hl, lbl = lbl }
                        end
                    end
                end
            end
            for adornee, data in pairs(gadgets.espBoxes) do
                if not activeSet[adornee] or not adornee.Parent then
                    if data.hl then data.hl:Destroy() end
                    if data.lbl then data.lbl:Destroy() end
                    gadgets.espBoxes[adornee] = nil
                end
            end
        end
        for adornee, data in pairs(gadgets.espBoxes) do
            if adornee and adornee.Parent then
                local pos = adornee:IsA("BasePart") and adornee.Position or adornee:GetPivot().Position
                local sp = cam:WorldToViewportPoint(pos + Vector3.new(0, 2.2, 0))
                if sp.Z > 0 then
                    local d = myRoot and math.floor((pos - myRoot.Position).Magnitude) or 0
                    data.lbl.Text = "[Treasure] " .. adornee.Name .. " [" .. tostring(d) .. "m]"
                    data.lbl.Position = UDim2.fromOffset(sp.X, sp.Y)
                    data.lbl.Visible = true
                else data.lbl.Visible = false end
            end
        end
    end
end))

track(Players.PlayerRemoving:Connect(removeEsp))

-- ============================================================================
--  Camera FOV Lock (FOV Circle + Smoothness + Closest Distance / Random)
-- ============================================================================
local randomLockChoice = nil
local randomLockTimer = 0

track(RunService.RenderStepped:Connect(function(dt)
    if not (state.camLock and state.showFov) then
        if ui.fovCircle then ui.fovCircle.Visible = false end
    else ui.fovCircle.Visible = true end
    if not state.camLock then return end
    local cam = getCamera()
    if not cam then return end

    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    ui.fovCircle.Position = UDim2.fromOffset(center.X, center.Y)
    ui.fovCircle.Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2)

    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or cam.CFrame.Position
    local chosenPlayer, chosenPos, chosenName = nil, nil, "None"

    if state.camRandom then
        randomLockTimer -= dt
        if randomLockTimer <= 0 or not randomLockChoice or not randomLockChoice.Parent then
            local pool = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if hrp and hum and hum.Health > 0 and (hrp.Position - myPos).Magnitude <= state.camMaxDist then
                        table.insert(pool, p)
                    end
                end
            end
            randomLockChoice = (#pool > 0) and pool[math.random(1, #pool)] or nil
            randomLockTimer = 2.5
        end
        if randomLockChoice and randomLockChoice.Character then
            local hrp = randomLockChoice.Character:FindFirstChild("HumanoidRootPart")
            if hrp then chosenPlayer = randomLockChoice chosenPos = hrp.Position chosenName = randomLockChoice.DisplayName end
        end
    else
        local bestDist = math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local part = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if part and hum and hum.Health > 0 then
                    local studs = (part.Position - myPos).Magnitude
                    if studs <= state.camMaxDist then
                        local sp = cam:WorldToViewportPoint(part.Position)
                        if sp.Z > 0 then
                            local px = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if px <= state.fovRadius and studs < bestDist then
                                bestDist = studs; chosenPlayer = p; chosenPos = part.Position
                                chosenName = p.DisplayName .. " (" .. tostring(math.floor(studs)) .. "m)"
                            end
                        end
                    end
                end
            end
        end
    end

    state.camTargetPlayer = chosenPlayer
    state.camTargetName = chosenName
    if ui.lockTargetLabel then ui.lockTargetLabel.Text = "Target: " .. chosenName end

    if chosenPos and (chosenPos - cam.CFrame.Position).Magnitude > 0.05 then
        local desired = CFrame.lookAt(cam.CFrame.Position, chosenPos)
        cam.CFrame = cam.CFrame:Lerp(desired, math.clamp(state.camSmoothness * (dt * 60), 0.04, 1))
    end
end))

-- ============================================================================
--  FIXED TROLL ENGINE (Real Roblox Sitting Pose on Head/Back/Chair +
--  Clean Surface Clearance on Arrow/Face/Back/Side/Tree/Under — Zero Penetration!)
-- ============================================================================
local function applyTrollCFrame(myRoot, myHum, targetCF, modeKind)
    if not myRoot or not targetCF then return end
    if modeKind == "Sit" then
        -- Literal Roblox sitting pose (bent legs just like the Roblox "I'm sitting" emote!)
        if myHum then
            myHum.PlatformStand = false
            myHum.AutoRotate = false
            if myHum:GetState() ~= Enum.HumanoidStateType.Seated then
                myHum.Sit = true
            end
        end
    elseif modeKind == "Walk" then
        if myHum then
            myHum.Sit = false
            myHum.PlatformStand = false
            myHum.AutoRotate = false
            if myHum:GetState() == Enum.HumanoidStateType.Physics then
                pcall(function() myHum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            end
        end
    else
        if myHum then
            myHum.Sit = false
            myHum.PlatformStand = false
            myHum.AutoRotate = false
            if myHum:GetState() ~= Enum.HumanoidStateType.Physics then
                pcall(function() myHum:ChangeState(Enum.HumanoidStateType.Physics) end)
            end
        end
    end
    myRoot.CFrame = targetCF
    myRoot.AssemblyLinearVelocity = Vector3.zero
    myRoot.AssemblyAngularVelocity = Vector3.zero
    gadgets.trollLastCF = targetCF
end

gadgets.trollUpdate = function()
    if not state.trollRunning or not state.activeTrollMode then return end
    local target = state.selectedTrollPlayer
    local myRoot, myHum = getRoot(), getHum()
    local tChar = target and target.Character
    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    if not myRoot or not myHum or myHum.Health <= 0 then return end
    if not tRoot or not tHum or tHum.Health <= 0 then return end

    local elapsed = math.max(0, os.clock() - gadgets.trollStartClock)
    local mode = state.activeTrollMode
    local tCF = tRoot.CFrame
    local tPos = tRoot.Position
    local look = tCF.LookVector
    local right = tCF.RightVector
    local tHead = tChar:FindFirstChild("Head")

    -- Exact surface clearance radii so feet/body NEVER fully penetrate the target!
    local myHalfY = myRoot.Size.Y * 0.5
    local myHalfZ = myRoot.Size.Z * 0.5
    local tHalfZ  = tRoot.Size.Z * 0.5
    local tHalfX  = tRoot.Size.X * 0.5
    local bodyClearBack  = tHalfZ + myHalfZ + 0.35
    local bodyClearSide  = tHalfX + myHalfZ + 0.35
    local headTopY       = (tHead and (tHead.Position.Y - tPos.Y + (tHead.Size.Y * 0.5)) or 1.8) + 0.75

    local modeKind = "Physics"
    local targetCF = nil

    if mode == "Sit Head" then
        modeKind = "Sit"
        local topPos = (tHead and tHead.Position or tPos + Vector3.new(0, 1.5, 0)) + Vector3.new(0, headTopY - (tHead and tHead.Position.Y - tPos.Y or 1.5), 0)
        targetCF = CFrame.lookAt(topPos, topPos + look)
    elseif mode == "Sit Back" then
        -- Literal Roblox sitting pose on their back facing backward like a backpack!
        modeKind = "Sit"
        local backPos = tPos - look * (tHalfZ + 0.95) + Vector3.new(0, 0.45, 0)
        targetCF = CFrame.lookAt(backPos, backPos - look)
    elseif mode == "Chair" then
        modeKind = "Sit"
        local sidePos = tPos + right * (tHalfX + 1.8) + Vector3.new(0, -0.4, 0)
        targetCF = CFrame.lookAt(sidePos, tPos)
    elseif mode == "Stick Side" then
        targetCF = CFrame.new(tPos + right * bodyClearSide, tPos + right * bodyClearSide + look) * CFrame.Angles(0, 0, math.rad(90))
    elseif mode == "Stick Back" then
        targetCF = CFrame.lookAt(tPos - look * bodyClearBack, tPos + look * 4)
    elseif mode == "Stick Face" then
        -- Horizontal stick cleanly on the front of their face (no penetration!)
        local facePos = (tHead and tHead.Position or (tPos + Vector3.new(0, 1.2, 0))) + look * (0.85 + myHalfZ + 0.25)
        targetCF = CFrame.lookAt(facePos, facePos + look * 5) * CFrame.Angles(math.rad(-90), 0, 0)
    elseif mode == "Stick Tree" then
        -- Perpendicular outward cleanly from their front/back surface without clipping inside!
        local outPos = tPos + look * (tHalfZ + myHalfY + 0.35) + Vector3.new(0, 0.5, 0)
        targetCF = CFrame.lookAt(outPos, outPos + look * 5) * CFrame.Angles(math.rad(90), 0, 0)
    elseif mode == "Stick Arrow" then
        -- Lodged cleanly against their back like an arrow without penetrating through their body!
        local arrowPos = tPos - look * (tHalfZ + myHalfY + 0.35) + Vector3.new(0, 0.35, 0)
        targetCF = CFrame.lookAt(arrowPos, arrowPos + look * 5) * CFrame.Angles(math.rad(90), 0, 0)
    elseif mode == "Stick Under" then
        targetCF = CFrame.lookAt(tPos - Vector3.new(0, myHalfY + tHalfZ + 0.8, 0), tPos - Vector3.new(0, myHalfY + tHalfZ + 0.8, 0) + look)
    elseif mode == "Bounce" then
        local bounceY = math.abs(math.sin(elapsed * 7.5)) * 5.0
        targetCF = CFrame.lookAt(tPos + Vector3.new(0, headTopY + 0.5 + bounceY, 0), tPos + Vector3.new(0, headTopY + 0.5 + bounceY, 0) + look)
    elseif mode == "Bounce Back" then
        local bounceY = math.abs(math.sin(elapsed * 8.0)) * 4.2
        targetCF = CFrame.lookAt(tPos - look * bodyClearBack + Vector3.new(0, 0.6 + bounceY, 0), tPos - look * 6 + Vector3.new(0, 0.6 + bounceY, 0))
    elseif mode == "Creepy Walk" then
        modeKind = "Walk"
        local ang = elapsed * 2.2
        local pos = tPos + Vector3.new(math.cos(ang) * 4.2, 0, math.sin(ang) * 4.2)
        targetCF = CFrame.lookAt(pos, tPos + Vector3.new(0, 1.1, 0))
    elseif mode == "Tilt Head" then
        modeKind = "Sit"
        local topPos = (tHead and tHead.Position or tPos + Vector3.new(0, 1.5, 0)) + Vector3.new(0, headTopY - (tHead and tHead.Position.Y - tPos.Y or 1.5), 0)
        targetCF = CFrame.lookAt(topPos, topPos + right) * CFrame.Angles(0, 0, math.rad(26))
    elseif mode == "Spin" then
        local ang = elapsed * 8.5
        local pos = tPos + Vector3.new(math.cos(ang) * 3.2, 0.6, math.sin(ang) * 3.2)
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Backwards" then
        modeKind = "Walk"
        local pos = tPos + look * 3.5
        targetCF = CFrame.lookAt(pos, pos + look)
    elseif mode == "Orbit" then
        local ang = elapsed * 4.8
        local pos = tPos + Vector3.new(math.cos(ang) * 5.0, 1.2, math.sin(ang) * 5.0)
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Follow" then
        modeKind = "Walk"
        local pos = tPos - look * 4.2
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Helicopter" then
        targetCF = CFrame.new(tPos + Vector3.new(0, 5.2, 0)) * CFrame.Angles(math.rad(82), elapsed * 14, 0)
    elseif mode == "Elevator" then
        local h = 1.5 + (math.sin(elapsed * 2.5) + 1) * 3.8
        local pos = tPos + right * 3.4 + Vector3.new(0, h, 0)
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Crash Back" or mode == "Crash Front" or mode == "Crash Side" or mode == "Crash Left" then
        local period = 1.1
        local phase = (elapsed % period) / period
        local dirVec = look
        if mode == "Crash Back" then dirVec = -look
        elseif mode == "Crash Front" then dirVec = look
        elseif mode == "Crash Side" then dirVec = right
        elseif mode == "Crash Left" then dirVec = -right end
        local clearD = (dirVec == look or dirVec == -look) and (tHalfZ + myHalfY + 0.35) or (tHalfX + myHalfY + 0.35)
        local dist
        if phase < 0.42 then
            local a = phase / 0.42
            dist = 14 * (1 - a) + clearD * a
        elseif phase < 0.62 then
            dist = clearD + math.abs(math.sin(elapsed * 50)) * 0.25
        else
            local b = (phase - 0.62) / 0.38
            dist = clearD + 14 * b
        end
        local hitPoint = tPos + dirVec * dist + Vector3.new(0, 0.4, 0)
        targetCF = CFrame.lookAt(hitPoint, tPos - dirVec * 8 + Vector3.new(0, 0.4, 0)) * CFrame.Angles(math.rad(-88), 0, 0)
    elseif mode == "Jumpscare" then
        if not state.noclipJumpscareActive then state.noclipJumpscareActive = true end
        local cycle = math.floor(elapsed / 11) + 1
        state.trollJumpscareCycle = cycle
        local rem = elapsed % 11
        if rem < 10 then
            targetCF = CFrame.new(tPos - Vector3.new(0, 120, 0))
            if ui.trollActionBtn then ui.trollActionBtn.Text = "Scare (" .. tostring(math.ceil(10 - rem)) .. "s)" end
        else
            if (cycle % 2) == 1 then
                targetCF = CFrame.lookAt(tPos + look * (tHalfZ + myHalfZ + 0.45) + Vector3.new(0, 1.15, 0), tPos + Vector3.new(0, 1.15, 0))
            else
                targetCF = CFrame.lookAt(tPos - Vector3.new(0, 3.1, 0), tPos + Vector3.new(0, 2.0, 0))
            end
            if ui.trollActionBtn then ui.trollActionBtn.Text = "BOO! (1s)" end
        end
    end

    if targetCF then
        applyTrollCFrame(myRoot, myHum, targetCF, modeKind)
    end
end

track(RunService.RenderStepped:Connect(function()
    if state.trollRunning and gadgets.trollUpdate then gadgets.trollUpdate() end
end))

-- ============================================================================
--  Circular Radar Map Renderer (Green=Players, Yellow=NPCs, Red=Anomalies)
-- ============================================================================
track(RunService.Heartbeat:Connect(function()
    if not state.mapOn or not ui.mapCircle or not ui.mapCircle.Visible then return end
    local myRoot = getRoot()
    if not myRoot then return end
    local scan = scanGameEntities()

    for _, d in ipairs(gadgets.mapDots) do if d and d.Parent then d:Destroy() end end
    table.clear(gadgets.mapDots)

    local radiusPx, rangeStuds = 52, 180
    local origin = myRoot.Position
    local yaw = math.atan2(myRoot.CFrame.LookVector.X, myRoot.CFrame.LookVector.Z)
    local cosY, sinY = math.cos(yaw), math.sin(yaw)

    local function addBlip(worldPos, color, sizePx)
        local rel = worldPos - origin
        local rx = rel.X * cosY - rel.Z * sinY
        local rz = rel.X * sinY + rel.Z * cosY
        local nx = math.clamp(rx / rangeStuds, -1, 1)
        local nz = math.clamp(-rz / rangeStuds, -1, 1)
        local mag = math.sqrt(nx * nx + nz * nz)
        if mag > 0.92 then nx = (nx / mag) * 0.92 nz = (nz / mag) * 0.92 end
        local dot = make("Frame", {
            Size = UDim2.fromOffset(sizePx, sizePx),
            Position = UDim2.new(0.5, nx * radiusPx - sizePx * 0.5, 0.5, nz * radiusPx - sizePx * 0.5),
            BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 16,
        }, ui.mapCircle)
        corner(dot, 99)
        table.insert(gadgets.mapDots, dot)
    end

    local selfDot = make("Frame", {
        Size = UDim2.fromOffset(6, 6), Position = UDim2.new(0.5, -3, 0.5, -3),
        BackgroundColor3 = theme.white, BorderSizePixel = 0, ZIndex = 17,
    }, ui.mapCircle)
    corner(selfDot, 99)
    table.insert(gadgets.mapDots, selfDot)

    for _, p in ipairs(scan.players) do addBlip(p.pos, theme.green, 5) end
    for _, n in ipairs(scan.npcs) do addBlip(n.pos, theme.yellow, 5) end
    for _, a in ipairs(scan.anomalies) do addBlip(a.pos, theme.red, 5) end

    if ui.mapFooter then
        ui.mapFooter.Text = "P:" .. scan.counts.Player .. " N:" .. scan.counts.NPC .. " A:" .. scan.counts.Anomaly
    end
end))

-- ============================================================================
--  MAIN LANDSCAPE WINDOW (488 x 278 — Compact Purple & White Design!)
-- ============================================================================
ui.main = make("Frame", {
    Name = "MainWindow",
    Size = UDim2.fromOffset(488, 278),
    Position = UDim2.new(0.5, -244, 0.5, -139),
    BackgroundColor3 = theme.bgDark,
    BackgroundTransparency = theme.panelTrans,
    BorderSizePixel = 0,
    Visible = false, -- Starts closed until tapping the xxsmall Ghost icon!
    ZIndex = 8,
}, ui.gui)
corner(ui.main, 13)
stroke(ui.main, theme.accent, 2.2, 0, true)
table.insert(ui.themedPanels, ui.main)

local uiScale = make("UIScale", { Scale = 1 }, ui.main)
local function updateMenuScale()
    local cam = getCamera()
    if not cam then return end
    local v = cam.ViewportSize
    if v.X > 0 and v.Y > 0 then
        uiScale.Scale = math.clamp(math.min(v.X / 600, v.Y / 395), 0.65, 1)
    end
end
updateMenuScale()
local lastCam = getCamera()
track(RunService.Heartbeat:Connect(function()
    local cam = getCamera()
    if cam ~= lastCam then lastCam = cam updateMenuScale() end
end))

-- Header Bar (36px)
ui.header = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ZIndex = 9 }, ui.main)
makeDraggable(ui.header, ui.main)
local headerLine = make("Frame", {
    Size = UDim2.new(1, -10, 0, 1), Position = UDim2.fromOffset(5, 36),
    BackgroundColor3 = theme.border, BorderSizePixel = 0, ZIndex = 9,
}, ui.main)
table.insert(ui.themedAccents, headerLine)

-- Perched Top-Left Ghost Badge (live color & transparency!)
ui.ghostBadge = make("Frame", {
    Name = "GhostBadge",
    Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(-10, -8),
    BackgroundColor3 = theme.bgDark, BackgroundTransparency = theme.ghostTrans,
    BorderSizePixel = 0, ZIndex = 10,
}, ui.main)
corner(ui.ghostBadge, 8)
stroke(ui.ghostBadge, theme.ghostColor, 2, 0)
ui.ghostBadgeIcon = drawGhost(ui.ghostBadge, 24)
ui.ghostBadgeIcon.Position = UDim2.fromOffset(4, 4)

label(ui.header, "ReCreate", UDim2.fromOffset(88, 34), UDim2.fromOffset(26, 1), 16, theme.white, true)

local closeMainBtn = make("TextButton", {
    Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -30, 0, 4),
    BackgroundTransparency = 1, Text = "×", TextColor3 = theme.white, TextSize = 20, Font = Enum.Font.GothamBold, ZIndex = 10,
}, ui.header)

ui.content = make("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -14, 1, -42),
    Position = UDim2.fromOffset(7, 39),
    BackgroundTransparency = 1,
    ZIndex = 9,
}, ui.main)

-- 5 Compact Tabs inside Header: Main | Info | Lock | Troll | Set
local tabList = { "Main", "Info", "Lock", "Troll", "Set" }
local function showTab(name)
    for tName, page in pairs(ui.pages) do page.Visible = (tName == name) end
    for tName, btn in pairs(ui.tabButtons) do
        local active = (tName == name)
        btn.TextColor3 = active and theme.white or theme.muted
        btn.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
        if ui.tabIndicators[tName] then ui.tabIndicators[tName].Visible = active end
    end
end

for idx, tName in ipairs(tabList) do
    local tx = 114 + (idx - 1) * 65
    local tb = make("TextButton", {
        Size = UDim2.fromOffset(58, 34), Position = UDim2.fromOffset(tx, 1),
        BackgroundTransparency = 1, Text = tName, TextColor3 = theme.muted, TextSize = 12,
        Font = Enum.Font.GothamMedium, ZIndex = 10,
    }, ui.header)
    local ind = make("Frame", {
        Size = UDim2.fromOffset(42, 3), Position = UDim2.new(0.5, -21, 1, -4),
        BackgroundColor3 = theme.accentHi, BorderSizePixel = 0, Visible = false, ZIndex = 11,
    }, tb)
    corner(ind, 2)
    table.insert(ui.themedAccents, ind)
    ui.tabButtons[tName] = tb
    ui.tabIndicators[tName] = ind

    local page = make("Frame", {
        Name = tName .. "Page", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Visible = false, ZIndex = 9,
    }, ui.content)
    ui.pages[tName] = page
    tb.MouseButton1Click:Connect(function() showTab(tName) end)
end

-- ============================================================================
--  TAB 1: MAIN (Compact 4x8 Grid — ALL Off by Default, NO ON/OFF Text!)
-- ============================================================================
do
    local page = ui.pages.Main
    local cols, rows, pad = 4, 8, 3.5
    local cellW = (474 - pad * (cols - 1)) / cols
    local cellH = (234 - pad * (rows - 1)) / rows
    local function cellPos(col, row)
        return UDim2.fromOffset((col - 1) * (cellW + pad), (row - 1) * (cellH + pad))
    end
    local function addMainToggle(key, title, col, row, cb)
        local _, ctrl = makeTileBtn(page, title, UDim2.fromOffset(cellW, cellH), cellPos(col, row), cb, 9.5)
        ui.mainToggles[key] = ctrl
        return ctrl
    end

    -- Row 1: Infinite Jump | Speed [25] | Fly | Noclip
    addMainToggle("infiniteJump", "Infinite Jump", 1, 1, function(on) state.infiniteJump = on end)

    local spdCell = make("Frame", {
        Size = UDim2.fromOffset(cellW, cellH), Position = cellPos(2, 1),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(spdCell, 6); local spdStroke = stroke(spdCell, theme.border, 1.2, 0.12, true)
    local spdBtn = make("TextButton", {
        Size = UDim2.new(0.55, 0, 1, 0), BackgroundTransparency = 1,
        Text = "Speed", TextColor3 = theme.white, TextSize = 9.5, Font = Enum.Font.GothamSemibold, ZIndex = 11,
    }, spdCell)
    ui.speedBox = make("TextBox", {
        Size = UDim2.new(0.42, -2, 0, cellH - 6), Position = UDim2.new(0.56, 0, 0, 3),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "25",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 9.5, ZIndex = 11,
    }, spdCell)
    corner(ui.speedBox, 4); stroke(ui.speedBox, theme.border, 1, 0.1, true)
    ui.themedAccents[#ui.themedAccents + 1] = ui.speedBox
    local spdOn = false
    local function setSpeedToggle(val)
        spdOn = val == true; state.speedOn = spdOn
        spdCell.BackgroundColor3 = spdOn and theme.accent or theme.bgCell
        spdStroke.Color = spdOn and theme.accentHi or theme.border
        if spdOn then ui.themedActiveBtns[spdCell] = true else ui.themedActiveBtns[spdCell] = nil end
        gadgets.applySpeed()
    end
    ui.mainToggles.speedOn = { set = setSpeedToggle, get = function() return spdOn end }
    spdBtn.MouseButton1Click:Connect(function() setSpeedToggle(not spdOn) end)
    ui.speedBox.FocusLost:Connect(function()
        local n = tonumber(ui.speedBox.Text)
        state.speed = n and math.clamp(n, 1, 500) or 25
        ui.speedBox.Text = tostring(state.speed)
        gadgets.applySpeed()
    end)

    local function setFly(val)
        state.fly = val == true
        if ui.mainToggles.fly then ui.mainToggles.fly.set(state.fly, true) end
        if ui.mainToggles.walkBlockFly then ui.mainToggles.walkBlockFly.set(state.fly, true) end
    end
    addMainToggle("fly", "Fly", 3, 1, function(on) setFly(on) end)
    addMainToggle("noclip", "Noclip", 4, 1, function(on)
        state.noclip = on; if not on then gadgets.syncNoclipNow() end
    end)

    -- Row 2: Slow Move | Slow Fall | Swim | Float
    addMainToggle("slowMove", "Slow Move", 1, 2, function(on)
        state.slowMove = on
        gadgets.applySpeed()
    end)
    addMainToggle("slowFall", "Slow Fall", 2, 2, function(on) state.slowFall = on end)
    addMainToggle("swim", "Swim", 3, 2, function(on) state.swim = on end)
    addMainToggle("float", "Float", 4, 2, function(on) state.float = on end)

    -- Row 3: Free Cam | Night | Day | Force 3rd
    addMainToggle("freeCam", "Free Cam", 1, 3, function(on)
        if on then
            state.freeCam = true; gadgets.freeCamPos = nil
            -- Character NEVER freezes and stays free to walk with joystick & equip tools!
        else
            gadgets.stopFreeCam()
        end
    end)
    addMainToggle("night", "Night", 2, 3, function(on)
        if on then
            if ui.mainToggles.day then ui.mainToggles.day.set(false, true) state.day = false end
            applyTimeOfDay("Night")
        else applyTimeOfDay(nil) end
    end)
    addMainToggle("day", "Day", 3, 3, function(on)
        if on then
            if ui.mainToggles.night then ui.mainToggles.night.set(false, true) state.night = false end
            applyTimeOfDay("Day")
        else applyTimeOfDay(nil) end
    end)
    addMainToggle("force3rd", "Force 3rd", 4, 3, function(on)
        if on then
            if ui.mainToggles.force1st then ui.mainToggles.force1st.set(false, true) state.forceFirstPerson = false end
            applyPerspective("Third")
        elseif not state.forceFirstPerson then applyPerspective("Default") end
    end)

    -- Row 4: Force 1st | Anti Fling | Fling | AutoClick [20]
    addMainToggle("force1st", "Force 1st", 1, 4, function(on)
        if on then
            if ui.mainToggles.force3rd then ui.mainToggles.force3rd.set(false, true) state.forceThirdPerson = false end
            applyPerspective("First")
        elseif not state.forceThirdPerson then applyPerspective("Default") end
    end)
    addMainToggle("antiFling", "Anti Fling", 2, 4, function(on) state.antiFling = on end)
    addMainToggle("flingOn", "Fling", 3, 4, function(on) state.flingOn = on end)

    local acCell = make("Frame", {
        Size = UDim2.fromOffset(cellW, cellH), Position = cellPos(4, 4),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(acCell, 6); local acStroke = stroke(acCell, theme.border, 1.2, 0.12, true)
    local acBtn = make("TextButton", {
        Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1,
        Text = "AutoClick", TextColor3 = theme.white, TextSize = 9, Font = Enum.Font.GothamSemibold, ZIndex = 11,
    }, acCell)
    ui.autoClickBox = make("TextBox", {
        Size = UDim2.new(0.39, -2, 0, cellH - 6), Position = UDim2.new(0.59, 0, 0, 3),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "20",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 11,
    }, acCell)
    corner(ui.autoClickBox, 4); stroke(ui.autoClickBox, theme.border, 1, 0.1, true)
    ui.themedAccents[#ui.themedAccents + 1] = ui.autoClickBox
    local acOn = false
    local function setAc(val)
        acOn = val == true; state.autoClick = acOn
        acCell.BackgroundColor3 = acOn and theme.accent or theme.bgCell
        acStroke.Color = acOn and theme.accentHi or theme.border
        if acOn then ui.themedActiveBtns[acCell] = true else ui.themedActiveBtns[acCell] = nil end
    end
    ui.mainToggles.autoClick = { set = setAc, get = function() return acOn end }
    acBtn.MouseButton1Click:Connect(function() setAc(not acOn) end)
    ui.autoClickBox.FocusLost:Connect(function()
        local n = tonumber(ui.autoClickBox.Text)
        state.autoClickCps = n and math.clamp(n, 1, 60) or 20
        ui.autoClickBox.Text = tostring(state.autoClickCps)
    end)

    -- Row 5: Click TP | TP Fling (4s+Return) | Noclip Tool | Wall Tool
    addMainToggle("clickTpTool", "Click TP", 1, 5, function(on)
        state.clickTpTool = on; if on then giveClickTpTool() else removeClickTpTool() end
    end)
    addMainToggle("tpFlingTool", "TP Fling", 2, 5, function(on)
        state.tpFlingTool = on; if on then giveTpFlingTool() else removeTpFlingTool() end
    end)
    addMainToggle("noclipTool", "Noclip Tool", 3, 5, function(on)
        state.noclipTool = on; if on then giveNoclipTool() else removeNoclipTool() end
    end)
    addMainToggle("wallTool", "Wall Tool", 4, 5, function(on)
        state.wallTool = on; if on then giveWallTool() else removeWallTool() end
    end)

    -- Row 6: Detect Tool | Walk Block | Inventory | Clean Chat
    addMainToggle("detectTool", "Detect Tool", 1, 6, function(on)
        state.detectTool = on; if on then giveDetectTool() else removeDetectTool() end
    end)
    addMainToggle("walkBlock", "Walk Block", 2, 6, function(on)
        state.walkBlock = on
        if ui.walkBlockPanel then ui.walkBlockPanel.Visible = on end
        if on then gadgets.ensureWalkBlock() else gadgets.removeWalkBlock() end
    end)
    addMainToggle("inventoryMenu", "Inventory", 3, 6, function(on)
        state.inventoryMenu = on
        if ui.invPanel then ui.invPanel.Visible = on end
        if on and gadgets.refreshInventory then gadgets.refreshInventory() end
        if not on then state.emoteMenu = false if ui.emotePanel then ui.emotePanel.Visible = false end end
    end)
    addMainToggle("cleanChat", "Clean Chat", 4, 6, function(on) state.cleanChat = on end)

    -- Row 7: Auto Coins | Auto Loot | ESP | Map
    addMainToggle("autoFarmCoins", "Auto Coins", 1, 7, function(on) state.autoFarmCoins = on end)
    addMainToggle("autoLoot", "Auto Loot", 2, 7, function(on) state.autoLoot = on end)
    addMainToggle("espMenu", "ESP", 3, 7, function(on)
        state.espMenu = on; if ui.espPanel then ui.espPanel.Visible = on end
    end)
    addMainToggle("mapOn", "Map", 4, 7, function(on)
        state.mapOn = on
        if ui.mapWrap then ui.mapWrap.Visible = on end
        if not on then
            state.mapListOpen = false
            if ui.mapListPanel then ui.mapListPanel.Visible = false end
            if ui.mapArrowBtn then ui.mapArrowBtn.Text = "▼" end
        end
    end)

    -- Row 8: Go To | TP | Rejoin | Server Hop
    addMainToggle("gotoMenu", "Go To", 1, 8, function(on)
        state.gotoMenu = on
        if ui.gotoPanel then ui.gotoPanel.Visible = on end
        if on and gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end
    end)
    addMainToggle("tpMenu", "TP", 2, 8, function(on)
        state.tpMenu = on; if ui.tpPanel then ui.tpPanel.Visible = on end
    end)
    makeTileBtn(page, "Rejoin", UDim2.fromOffset(cellW, cellH), cellPos(3, 8), function()
        pcall(function()
            if #game.JobId > 0 then TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
            else TeleportService:Teleport(game.PlaceId, LocalPlayer) end
        end)
    end, 9.5)
    makeTileBtn(page, "Server Hop", UDim2.fromOffset(cellW, cellH), cellPos(4, 8), function()
        task.spawn(function()
            pcall(function()
                local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
                local data = game:GetService("HttpService"):JSONDecode(game:HttpGet(url))
                if data and type(data.data) == "table" then
                    for _, srv in ipairs(data.data) do
                        if srv.id and srv.id ~= game.JobId and type(srv.playing) == "number" and type(srv.maxPlayers) == "number" and srv.playing < srv.maxPlayers then
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
                            return
                        end
                    end
                end
            end)
        end)
    end, 9.5)
end

-- ============================================================================
--  TAB 2: INFO (ReCreate by Quirante + Universal Game ID)
-- ============================================================================
do
    local page = ui.pages.Info
    local card = make("Frame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(card, 10); stroke(card, theme.border, 1.3, 0.1, true)
    label(card, "ReCreate by Quirante", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(12, 8), 18, theme.accentHi, true).ZIndex = 11
    ui.infoStatsLabel = label(card, "", UDim2.new(1, -24, 0, 134), UDim2.fromOffset(12, 38), 12, theme.white, false)
    ui.infoStatsLabel.TextWrapped = true; ui.infoStatsLabel.TextYAlignment = Enum.TextYAlignment.Top; ui.infoStatsLabel.ZIndex = 11

    local function refreshInfo()
        if not ui.infoStatsLabel then return end
        local lockMode = ALLOWED_GAME_ID == 0 and "Universal (Game ID = 0)" or ("Locked to Game ID: " .. tostring(ALLOWED_GAME_ID))
        ui.infoStatsLabel.Text = "Script: ReCreate by Quirante (ReCreateVVIP.lua)\n"
            .. "Access: " .. lockMode .. "\n"
            .. "Place ID: " .. tostring(game.PlaceId) .. "\n"
            .. "Players in Server: " .. tostring(#Players:GetPlayers()) .. "\n"
            .. "Default Speed: 25  |  Auto Click: 20 CPS\n"
            .. "Tools: Click TP, TP Fling (4s+Return), Noclip, Spider-Man Wall, Detect\n"
            .. "Tip: Drag Ghost icon to move • Tap Ghost to toggle menu."
    end
    refreshInfo()
    track(Players.PlayerAdded:Connect(refreshInfo))
    track(Players.PlayerRemoving:Connect(refreshInfo))
end

-- ============================================================================
--  TAB 3: LOCK (Camera Lock + FOV Circle + Smoothness + Closest Distance / Random)
-- ============================================================================
do
    local page = ui.pages.Lock
    local bw = 114
    local _, cLock = makeTileBtn(page, "Camera Lock", UDim2.fromOffset(bw, 30), UDim2.fromOffset(0, 0), function(on) state.camLock = on end, 11)
    local _, cClosest = makeTileBtn(page, "Closest Dist", UDim2.fromOffset(bw, 30), UDim2.fromOffset(120, 0), function(on)
        state.camClosest = on; if on then state.camRandom = false end
    end, 11)
    cClosest.set(true, true)
    makeTileBtn(page, "Random Lock", UDim2.fromOffset(bw, 30), UDim2.fromOffset(240, 0), function(on)
        state.camRandom = on; if on then state.camClosest = false cClosest.set(false, true) end
    end, 11)
    local _, cFovShow = makeTileBtn(page, "FOV Circle", UDim2.fromOffset(bw, 30), UDim2.fromOffset(360, 0), function(on) state.showFov = on end, 11)
    cFovShow.set(true, true)
    ui.mainToggles.camLock = cLock

    local function addLockInput(lblText, defaultStr, y, cb)
        local r = make("Frame", {
            Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, y),
            BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
        }, page)
        corner(r, 8); stroke(r, theme.border, 1.2, 0.12, true)
        label(r, lblText, UDim2.new(0.62, 0, 1, 0), UDim2.fromOffset(12, 0), 12, theme.white, true).ZIndex = 11
        local box = make("TextBox", {
            Size = UDim2.fromOffset(96, 24), Position = UDim2.new(1, -104, 0.5, -12),
            BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = defaultStr,
            ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 11,
        }, r)
        corner(box, 6); stroke(box, theme.border, 1, 0.1, true)
        box.FocusLost:Connect(function() cb(box) end)
        return box
    end

    addLockInput("FOV Circle Size (15 - 500)", tostring(state.fovRadius), 38, function(box)
        local n = tonumber(box.Text); state.fovRadius = n and math.clamp(n, 15, 500) or 75
        box.Text = tostring(state.fovRadius); ui.fovCircle.Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2)
    end)
    addLockInput("Camera Smoothness (0.05 - 1)", tostring(state.camSmoothness), 76, function(box)
        local n = tonumber(box.Text); state.camSmoothness = n and math.clamp(n, 0.05, 1) or 0.25
        box.Text = tostring(state.camSmoothness)
    end)
    addLockInput("Closest Distance (10 - 2000)", tostring(state.camMaxDist), 114, function(box)
        local n = tonumber(box.Text); state.camMaxDist = n and math.clamp(n, 10, 2000) or 150
        box.Text = tostring(state.camMaxDist)
    end)

    local stBar = make("Frame", {
        Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 154),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(stBar, 8); stroke(stBar, theme.accent, 1.3, 0.1, true)
    ui.lockTargetLabel = label(stBar, "Target: None", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), 12, theme.accentHi, true)
    ui.lockTargetLabel.ZIndex = 11
end

-- ============================================================================
--  TAB 4: TROLL (24 Fixed Modes — Left Grid | Right Scrollable Player List)
-- ============================================================================
do
    local page = ui.pages.Troll
    local leftFrame = make("Frame", { Size = UDim2.fromOffset(282, 234), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 10 }, page)

    local trollModes = {
        "Sit Head",    "Sit Back",     "Stick Side",
        "Stick Back",  "Stick Face",   "Stick Tree",
        "Stick Arrow", "Stick Under",  "Bounce",
        "Bounce Back", "Creepy Walk",  "Tilt Head",
        "Spin",        "Backwards",    "Chair",
        "Orbit",       "Follow",       "Helicopter",
        "Elevator",    "Crash Back",   "Crash Front",
        "Crash Side",  "Crash Left",   "Jumpscare",
    }
    local cols, pad = 3, 3
    local cw = (282 - pad * (cols - 1)) / cols
    local ch = 26.2

    local function stopActiveTroll()
        state.trollRunning = false
        state.activeTrollMode = nil
        gadgets.trollLastCF = nil
        if state.noclipJumpscareActive then
            state.noclipJumpscareActive = false
            gadgets.syncNoclipNow()
        end
        local hum = getHum()
        if hum then
            hum.AutoRotate = true
            hum.PlatformStand = false
            hum.Sit = false
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
        for _, c in pairs(ui.trollButtons) do c.set(false, true) end
        if ui.trollActionBtn then
            ui.trollActionBtn.BackgroundColor3 = theme.accent
            ui.trollActionBtn.Text = "Troll Player"
        end
    end

    local function selectTrollMode(modeName)
        if not state.selectedTrollPlayer then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then state.selectedTrollPlayer = p break end
            end
        end
        if not state.selectedTrollPlayer then
            if ui.trollActionBtn then
                ui.trollActionBtn.Text = "No Player!"
                task.delay(1, function() if ui.trollActionBtn and not state.trollRunning then ui.trollActionBtn.Text = "Troll Player" end end)
            end
            return
        end
        if state.activeTrollMode == modeName then stopActiveTroll() return end
        if state.noclipJumpscareActive and modeName ~= "Jumpscare" then
            state.noclipJumpscareActive = false; gadgets.syncNoclipNow()
        end
        state.activeTrollMode = modeName
        state.trollRunning = true
        state.trollJumpscareCycle = 0
        gadgets.trollStartClock = os.clock()
        for nm, c in pairs(ui.trollButtons) do c.set(nm == state.activeTrollMode, true) end
        if ui.trollActionBtn then
            ui.trollActionBtn.BackgroundColor3 = theme.accentHi
            ui.trollActionBtn.Text = "Stop: " .. modeName
        end
        if gadgets.trollUpdate then gadgets.trollUpdate() end
    end

    for idx, modeName in ipairs(trollModes) do
        local c = ((idx - 1) % cols) + 1
        local r = math.floor((idx - 1) / cols) + 1
        local _, ctrl = makeTileBtn(
            leftFrame, modeName,
            UDim2.fromOffset(cw, ch),
            UDim2.fromOffset((c - 1) * (cw + pad), (r - 1) * (ch + 3.5)),
            function() selectTrollMode(modeName) end,
            9.5
        )
        ui.trollButtons[modeName] = ctrl
    end

    local rightFrame = make("Frame", {
        Size = UDim2.fromOffset(184, 234), Position = UDim2.fromOffset(290, 0),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(rightFrame, 9); stroke(rightFrame, theme.border, 1.3, 0.1, true)

    ui.trollCountLabel = label(rightFrame, "Players (1/" .. tostring(#Players:GetPlayers()) .. ")", UDim2.fromOffset(134, 22), UDim2.fromOffset(8, 4), 11, theme.white, true)
    ui.trollCountLabel.ZIndex = 11

    local refreshBtn = make("TextButton", {
        Size = UDim2.fromOffset(26, 20), Position = UDim2.new(1, -30, 0, 4),
        BackgroundColor3 = theme.bgDark, Text = ">", TextColor3 = theme.white, TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 11,
    }, rightFrame)
    corner(refreshBtn, 6); stroke(refreshBtn, theme.border, 1, 0.1, true)

    ui.trollPlayerScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -68), Position = UDim2.fromOffset(6, 28),
        BackgroundColor3 = theme.bgDark, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 11,
    }, rightFrame)
    corner(ui.trollPlayerScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.trollPlayerScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.trollPlayerScroll)

    ui.trollActionBtn = make("TextButton", {
        Size = UDim2.new(1, -12, 0, 30), Position = UDim2.new(0, 6, 1, -34),
        BackgroundColor3 = theme.accent, Text = "Troll Player", TextColor3 = theme.white,
        TextSize = 11, Font = Enum.Font.GothamBold, ZIndex = 11,
    }, rightFrame)
    corner(ui.trollActionBtn, 8); stroke(ui.trollActionBtn, theme.accentHi, 1.4, 0, true)
    ui.trollActionBtn.MouseButton1Click:Connect(function()
        if state.trollRunning then stopActiveTroll() else selectTrollMode("Bounce") end
    end)
    refreshBtn.MouseButton1Click:Connect(function() if gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end end)
end

-- ============================================================================
--  TAB 5: SET (Panel Transparency & Color + Ghost Logo Transparency & Color!)
-- ============================================================================
do
    local page = ui.pages.Set
    local presets = {
        { "Purple",  Color3.fromRGB(155, 48, 255) },
        { "Crimson", Color3.fromRGB(239, 26, 36) },
        { "Cyan",    Color3.fromRGB(34, 211, 238) },
        { "Emerald", Color3.fromRGB(16, 185, 129) },
        { "Gold",    Color3.fromRGB(245, 158, 11) },
        { "Pink",    Color3.fromRGB(236, 72, 153) },
    }
    local ghostPresets = {
        { "White",   Color3.fromRGB(252, 250, 255) },
        { "Purple",  Color3.fromRGB(155, 48, 255) },
        { "Crimson", Color3.fromRGB(239, 26, 36) },
        { "Cyan",    Color3.fromRGB(34, 211, 238) },
        { "Emerald", Color3.fromRGB(16, 185, 129) },
        { "Gold",    Color3.fromRGB(245, 158, 11) },
    }

    local pCard = make("Frame", {
        Size = UDim2.fromOffset(232, 234), Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(pCard, 9); stroke(pCard, theme.border, 1.3, 0.1, true)
    label(pCard, "Panel Style", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 4), 12, theme.accentHi, true).ZIndex = 11
    label(pCard, "Transparency (0 - 0.85)", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 28), 10, theme.muted, true).ZIndex = 11

    ui.panelTransBox = make("TextBox", {
        Size = UDim2.fromOffset(64, 24), Position = UDim2.fromOffset(84, 46),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.white, Text = string.format("%.2f", theme.panelTrans),
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, pCard)
    corner(ui.panelTransBox, 5); stroke(ui.panelTransBox, theme.border, 1, 0.1, true)

    local function setPanelTrans(val)
        theme.panelTrans = math.clamp(math.floor(val * 100 + 0.5) / 100, 0, 0.85)
        if ui.panelTransBox then ui.panelTransBox.Text = string.format("%.2f", theme.panelTrans) end
        if gadgets.applyPanelTheme then gadgets.applyPanelTheme(theme.accent) end
    end
    makeTileBtn(pCard, "-", UDim2.fromOffset(56, 24), UDim2.fromOffset(10, 46), function(_, c) setPanelTrans(theme.panelTrans - 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    makeTileBtn(pCard, "+", UDim2.fromOffset(56, 24), UDim2.fromOffset(166, 46), function(_, c) setPanelTrans(theme.panelTrans + 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    ui.panelTransBox.FocusLost:Connect(function() setPanelTrans(tonumber(ui.panelTransBox.Text) or 0.04) end)

    label(pCard, "Panel Color", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 76), 10, theme.muted, true).ZIndex = 11
    for idx, pr in ipairs(presets) do
        local col = ((idx - 1) % 3); local row = math.floor((idx - 1) / 3)
        local sw = make("TextButton", {
            Size = UDim2.fromOffset(68, 26), Position = UDim2.fromOffset(10 + col * 72, 96 + row * 30),
            BackgroundColor3 = pr[2], Text = pr[1], TextColor3 = theme.white, TextSize = 10, Font = Enum.Font.GothamBold, ZIndex = 11,
        }, pCard)
        corner(sw, 6)
        sw.MouseButton1Click:Connect(function() if gadgets.applyPanelTheme then gadgets.applyPanelTheme(pr[2]) end end)
    end

    ui.panelRgbBox = make("TextBox", {
        Size = UDim2.fromOffset(146, 26), Position = UDim2.fromOffset(10, 162),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "155, 48, 255",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, pCard)
    corner(ui.panelRgbBox, 6); stroke(ui.panelRgbBox, theme.border, 1, 0.1, true)
    makeTileBtn(pCard, "Set RGB", UDim2.fromOffset(64, 26), UDim2.fromOffset(160, 162), function(_, c)
        local r, g, b = ui.panelRgbBox.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
        if r and g and b and gadgets.applyPanelTheme then
            gadgets.applyPanelTheme(Color3.fromRGB(math.clamp(tonumber(r), 0, 255), math.clamp(tonumber(g), 0, 255), math.clamp(tonumber(b), 0, 255)))
        end
        task.delay(0.18, function() c.set(false, true) end)
    end, 10)
    label(pCard, "Format: R, G, B (0-255)", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(10, 196), 9.5, theme.muted, false).ZIndex = 11

    local gCard = make("Frame", {
        Size = UDim2.fromOffset(234, 234), Position = UDim2.fromOffset(240, 0),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(gCard, 9); stroke(gCard, theme.border, 1.3, 0.1, true)
    label(gCard, "Ghost Logo Style", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 4), 12, theme.accentHi, true).ZIndex = 11
    label(gCard, "Ghost Transparency (0 - 0.90)", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 28), 10, theme.muted, true).ZIndex = 11

    ui.ghostTransBox = make("TextBox", {
        Size = UDim2.fromOffset(64, 24), Position = UDim2.fromOffset(85, 46),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.white, Text = string.format("%.2f", theme.ghostTrans),
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, gCard)
    corner(ui.ghostTransBox, 5); stroke(ui.ghostTransBox, theme.border, 1, 0.1, true)

    local function setGhostTrans(val)
        theme.ghostTrans = math.clamp(math.floor(val * 100 + 0.5) / 100, 0, 0.90)
        if ui.ghostTransBox then ui.ghostTransBox.Text = string.format("%.2f", theme.ghostTrans) end
        if gadgets.applyGhostTheme then gadgets.applyGhostTheme(theme.ghostColor) end
    end
    makeTileBtn(gCard, "-", UDim2.fromOffset(56, 24), UDim2.fromOffset(10, 46), function(_, c) setGhostTrans(theme.ghostTrans - 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    makeTileBtn(gCard, "+", UDim2.fromOffset(56, 24), UDim2.fromOffset(168, 46), function(_, c) setGhostTrans(theme.ghostTrans + 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    ui.ghostTransBox.FocusLost:Connect(function() setGhostTrans(tonumber(ui.ghostTransBox.Text) or 0) end)

    label(gCard, "Ghost Logo Color", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 76), 10, theme.muted, true).ZIndex = 11
    for idx, pr in ipairs(ghostPresets) do
        local col = ((idx - 1) % 3); local row = math.floor((idx - 1) / 3)
        local sw = make("TextButton", {
            Size = UDim2.fromOffset(69, 26), Position = UDim2.fromOffset(10 + col * 73, 96 + row * 30),
            BackgroundColor3 = pr[2], Text = pr[1],
            TextColor3 = (pr[1] == "White") and theme.bgDark or theme.white,
            TextSize = 10, Font = Enum.Font.GothamBold, ZIndex = 11,
        }, gCard)
        corner(sw, 6)
        sw.MouseButton1Click:Connect(function() if gadgets.applyGhostTheme then gadgets.applyGhostTheme(pr[2]) end end)
    end

    ui.ghostRgbBox = make("TextBox", {
        Size = UDim2.fromOffset(148, 26), Position = UDim2.fromOffset(10, 162),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "155, 48, 255",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, gCard)
    corner(ui.ghostRgbBox, 6); stroke(ui.ghostRgbBox, theme.border, 1, 0.1, true)
    makeTileBtn(gCard, "Set RGB", UDim2.fromOffset(64, 26), UDim2.fromOffset(162, 162), function(_, c)
        local r, g, b = ui.ghostRgbBox.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
        if r and g and b and gadgets.applyGhostTheme then
            gadgets.applyGhostTheme(Color3.fromRGB(math.clamp(tonumber(r), 0, 255), math.clamp(tonumber(g), 0, 255), math.clamp(tonumber(b), 0, 255)))
        end
        task.delay(0.18, function() c.set(false, true) end)
    end, 10)
    label(gCard, "Custom Ghost RGB (0-255)", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(10, 196), 9.5, theme.muted, false).ZIndex = 11
end

-- ============================================================================
--  LIVE THEME & TRANSPARENCY APPLIERS (Panel + Ghost Logo)
-- ============================================================================
gadgets.applyPanelTheme = function(newColor)
    theme.accent = newColor
    theme.accentHi = Color3.fromRGB(
        math.min(255, math.floor(newColor.R * 255 + 32)),
        math.min(255, math.floor(newColor.G * 255 + 32)),
        math.min(255, math.floor(newColor.B * 255 + 32))
    )
    theme.border = Color3.fromRGB(
        math.max(0, math.floor(newColor.R * 210)),
        math.max(0, math.floor(newColor.G * 210)),
        math.max(0, math.floor(newColor.B * 210))
    )
    for _, pnl in ipairs(ui.themedPanels) do
        if pnl and pnl.Parent then pnl.BackgroundColor3 = theme.bgDark pnl.BackgroundTransparency = theme.panelTrans end
    end
    for _, st in ipairs(ui.themedStrokes) do
        if st and st.Parent then st.Color = theme.accent end
    end
    for btn, _ in pairs(ui.themedActiveBtns) do
        if btn and btn.Parent then btn.BackgroundColor3 = theme.accent end
    end
    for _, el in ipairs(ui.themedAccents) do
        if el and el.Parent then
            if el:IsA("UIStroke") then el.Color = theme.border
            elseif el:IsA("TextBox") then el.TextColor3 = theme.accentHi
            else el.BackgroundColor3 = theme.accentHi end
        end
    end
    if gadgets.walkBlockPart and gadgets.walkBlockPart.Parent then
        gadgets.walkBlockPart.Color = theme.accent
    end
    if ui.panelRgbBox then
        ui.panelRgbBox.Text = string.format("%d, %d, %d", math.floor(newColor.R * 255), math.floor(newColor.G * 255), math.floor(newColor.B * 255))
    end
end

gadgets.applyGhostTheme = function(newColor)
    theme.ghostColor = newColor
    for _, box in ipairs({ ui.ghostBadgeIcon, ui.sideGhostIcon }) do
        if box and box.Parent then
            for _, ch in ipairs(box:GetChildren()) do
                if ch:IsA("Frame") then
                    if ch.Name:find("Eye") then
                        ch.BackgroundColor3 = theme.bgDark
                        ch.BackgroundTransparency = math.min(1, theme.ghostTrans)
                    else
                        ch.BackgroundColor3 = newColor
                        ch.BackgroundTransparency = theme.ghostTrans
                    end
                end
            end
        end
    end
    for _, holder in ipairs({ ui.ghostBadge, ui.sideGhost }) do
        if holder and holder.Parent then
            holder.BackgroundColor3 = theme.bgDark
            holder.BackgroundTransparency = math.min(1, theme.ghostTrans + 0.04)
            local st = holder:FindFirstChildOfClass("UIStroke")
            if st then st.Color = newColor end
        end
    end
    if ui.ghostRgbBox then
        ui.ghostRgbBox.Text = string.format("%d, %d, %d", math.floor(newColor.R * 255), math.floor(newColor.G * 255), math.floor(newColor.B * 255))
    end
end

-- ============================================================================
--  COMPACT DRAGGABLE MINI-GUIs (All Off Until Tapped!)
-- ============================================================================

-- 1. ESP Mini-GUI (Highlights, Skeleton, Name, Distance, + Box/Treasure!)
do
    local panel, _, closeBtn = createMiniPanel("EspMini", "ESP", 152, 152, UDim2.new(0.5, -416, 0.5, -76), ui.gui)
    ui.espPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.espMenu = false; panel.Visible = false
        if ui.mainToggles.espMenu then ui.mainToggles.espMenu.set(false, true) end
    end)
    local espItems = {
        { "Highlights",    "espHighlights" },
        { "Skeleton",      "espSkeleton" },
        { "Name",          "espName" },
        { "Distance",      "espDistance" },
        { "Box/Treasure",  "espBox" },
    }
    for idx, item in ipairs(espItems) do
        local row = make("Frame", { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 26 + (idx - 1) * 24), BackgroundTransparency = 1, ZIndex = 13 }, panel)
        label(row, item[1], UDim2.new(0.72, 0, 1, 0), UDim2.fromOffset(4, 0), 11.5, item[1] == "Box/Treasure" and theme.gold or theme.white, false).ZIndex = 14
        makeMiniPill(row, function(on) state[item[2]] = on end, false)
    end
end

-- 2. TP Mini-GUI (ONLY "SET" and "TP")
do
    local panel, _, closeBtn = createMiniPanel("TpMini", "TP", 128, 76, UDim2.new(0.5, 258, 0.5, -138), ui.gui)
    ui.tpPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.tpMenu = false; panel.Visible = false
        if ui.mainToggles.tpMenu then ui.mainToggles.tpMenu.set(false, true) end
    end)
    local setStatus = label(panel, "Not Set", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(7, 23), 10, theme.muted, false)
    setStatus.TextXAlignment = Enum.TextXAlignment.Center; setStatus.ZIndex = 13
    local btnRow = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 41), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(btnRow, "SET", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function(_, ctrl)
        local root = getRoot()
        if root then
            state.savedTpCFrame = root.CFrame
            setStatus.Text = "Pos Saved!"; setStatus.TextColor3 = theme.accentHi
            task.delay(0.3, function() ctrl.set(false, true) end)
        end
    end, 12)
    makeTileBtn(btnRow, "TP", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function(_, ctrl)
        local root = getRoot()
        if root and state.savedTpCFrame then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = state.savedTpCFrame + Vector3.new(0, 1.5, 0)
            setStatus.Text = "Teleported!"; setStatus.TextColor3 = theme.green
            task.delay(0.3, function() ctrl.set(false, true) end)
        else setStatus.Text = "Tap SET first" end
    end, 12)
end

-- 3. Walk Block Mini-GUI (ONLY Feet Follow pill, Size - / Size +, and Fly button — NO Up/Down!)
do
    local panel, _, closeBtn = createMiniPanel("WalkBlockMini", "Walk Block", 158, 108, UDim2.new(0.5, 258, 0.5, -52), ui.gui)
    ui.walkBlockPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.walkBlock = false; panel.Visible = false
        gadgets.removeWalkBlock()
        if ui.mainToggles.walkBlock then ui.mainToggles.walkBlock.set(false, true) end
    end)

    local fRow = make("Frame", { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    label(fRow, "Feet Follow", UDim2.new(0.7, 0, 1, 0), UDim2.fromOffset(4, 0), 11, theme.white, true).ZIndex = 14
    ui.walkBlockFollowPill = makeMiniPill(fRow, function(on)
        state.walkBlockFollow = on
        if on then
            local root, hum = getRoot(), getHum()
            if root then
                state.walkBlockY = root.Position.Y - ((hum and hum.HipHeight or 2.0) + 0.55)
            end
        end
    end, true)

    local rSize = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 52), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(rSize, "Size -", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function(_, c)
        state.walkBlockSize = math.max(3, state.walkBlockSize - 2)
        if gadgets.walkBlockPart then gadgets.walkBlockPart.Size = Vector3.new(state.walkBlockSize, 1, state.walkBlockSize) end
        task.delay(0.15, function() c.set(false, true) end)
    end, 10)
    makeTileBtn(rSize, "Size +", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function(_, c)
        state.walkBlockSize = math.min(24, state.walkBlockSize + 2)
        if gadgets.walkBlockPart then gadgets.walkBlockPart.Size = Vector3.new(state.walkBlockSize, 1, state.walkBlockSize) end
        task.delay(0.15, function() c.set(false, true) end)
    end, 10)

    local rFly = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 79), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    local _, wfCtrl = makeTileBtn(rFly, "Fly", UDim2.new(1, 0, 1, 0), UDim2.fromOffset(0, 0), function(on)
        state.fly = on
        if ui.mainToggles.fly then ui.mainToggles.fly.set(on, true) end
    end, 11)
    ui.mainToggles.walkBlockFly = wfCtrl
end

-- 4. Inventory (Backpack) Mini-GUI + Small Emote Button & Side Emote Pop-out on Top-Right!
do
    local panel, head, closeBtn = createMiniPanel("InvMini", "Backpack", 184, 188, UDim2.new(0.5, -416, 0.5, 76), ui.gui)
    ui.invPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.inventoryMenu = false; state.emoteMenu = false
        panel.Visible = false; if ui.emotePanel then ui.emotePanel.Visible = false end
        if ui.mainToggles.inventoryMenu then ui.mainToggles.inventoryMenu.set(false, true) end
    end)

    local emoteBtn = make("TextButton", {
        Size = UDim2.fromOffset(44, 18), Position = UDim2.new(1, -70, 0, 3),
        BackgroundColor3 = theme.accent, Text = "Emote", TextColor3 = theme.white,
        TextSize = 9.5, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 14,
    }, head)
    corner(emoteBtn, 5); stroke(emoteBtn, theme.accentHi, 1, 0, true)
    ui.themedActiveBtns[emoteBtn] = true

    ui.invScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30), Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, panel)
    corner(ui.invScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.invScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.invScroll)

    gadgets.refreshInventory = function()
        if not ui.invScroll or not ui.invScroll.Parent then return end
        for _, c in ipairs(ui.invScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local char = getChar()
        local bp = getBackpack()
        local equippedTool = char and char:FindFirstChildOfClass("Tool")
        local items = {}
        if equippedTool and equippedTool:IsA("Tool") then table.insert(items, { tool = equippedTool, eq = true }) end
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then table.insert(items, { tool = t, eq = false }) end
            end
        end
        if #items == 0 then
            local empty = label(ui.invScroll, "Backpack Empty", UDim2.new(1, 0, 0, 26), UDim2.new(), 11, theme.muted, false)
            empty.TextXAlignment = Enum.TextXAlignment.Center
            return
        end
        for idx, entry in ipairs(items) do
            local t = entry.tool
            local b = makeTileBtn(ui.invScroll, (entry.eq and "[Equipped] " or "") .. t.Name, UDim2.new(1, 0, 0, 25), UDim2.new(), function(_, c)
                local hum = getHum()
                if not hum then return end
                if t.Parent == getChar() then hum:UnequipTools() else hum:EquipTool(t) end
                task.delay(0.1, function()
                    c.set(false, true)
                    if gadgets.refreshInventory then gadgets.refreshInventory() end
                end)
            end, 10)
            b.LayoutOrder = idx
            if entry.eq then b.BackgroundColor3 = theme.accent ui.themedActiveBtns[b] = true end
        end
    end

    local emPanel, _, emClose = createMiniPanel("EmoteMini", "Emotes", 128, 174, UDim2.new(0.5, -226, 0.5, 76), ui.gui)
    ui.emotePanel = emPanel
    emClose.MouseButton1Click:Connect(function()
        state.emoteMenu = false; emPanel.Visible = false
        if gadgets.stopEmote then gadgets.stopEmote() end
    end)
    emoteBtn.MouseButton1Click:Connect(function()
        state.emoteMenu = not state.emoteMenu
        emPanel.Visible = state.emoteMenu
    end)

    local emScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -10, 1, -30), Position = UDim2.fromOffset(5, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, emPanel)
    corner(emScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, emScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, emScroll)

    local emoteConn = nil
    local activeEmote = nil
    gadgets.stopEmote = function()
        activeEmote = nil
        if emoteConn then pcall(function() emoteConn:Disconnect() end) emoteConn = nil end
        local char = getChar()
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("Motor6D") then part.Transform = CFrame.new() end
            end
        end
    end

    local function setJoint(char, partName, jointName, cf)
        local p = char and char:FindFirstChild(partName)
        local j = p and p:FindFirstChild(jointName)
        if j and j:IsA("Motor6D") then j.Transform = cf end
    end

    gadgets.playEmote = function(emName)
        gadgets.stopEmote()
        if emName == "Stop" then return end
        activeEmote = emName
        local t0 = os.clock()
        emoteConn = RunService.Stepped:Connect(function()
            if not activeEmote then return end
            local char = getChar()
            if not char then return end
            local t = os.clock() - t0
            if activeEmote == "Wave" then
                setJoint(char, "RightUpperArm", "RightShoulder", CFrame.Angles(math.rad(150), 0, math.rad(-20 + math.sin(t * 10) * 28)))
                setJoint(char, "Right Arm", "Right Shoulder", CFrame.Angles(math.rad(0), math.rad(90), math.rad(150 + math.sin(t * 10) * 25)))
            elseif activeEmote == "Dance" then
                setJoint(char, "UpperTorso", "Waist", CFrame.Angles(0, math.sin(t * 8) * 0.35, math.sin(t * 4) * 0.15))
                setJoint(char, "Torso", "RootJoint", CFrame.Angles(0, math.sin(t * 8) * 0.35, math.sin(t * 4) * 0.15))
                setJoint(char, "LeftUpperArm", "LeftShoulder", CFrame.Angles(math.rad(90 + math.sin(t * 8) * 35), 0, math.rad(20)))
                setJoint(char, "RightUpperArm", "RightShoulder", CFrame.Angles(math.rad(90 - math.sin(t * 8) * 35), 0, math.rad(-20)))
            elseif activeEmote == "Spin" then
                local r = getRoot()
                if r then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(14), 0) end
            elseif activeEmote == "Hero" then
                setJoint(char, "RightUpperArm", "RightShoulder", CFrame.Angles(math.rad(168), 0, math.rad(-8)))
                setJoint(char, "Right Arm", "Right Shoulder", CFrame.Angles(0, math.rad(90), math.rad(170)))
                setJoint(char, "LeftUpperArm", "LeftShoulder", CFrame.Angles(math.rad(-20), 0, math.rad(15)))
            elseif activeEmote == "T-Pose" then
                setJoint(char, "LeftUpperArm", "LeftShoulder", CFrame.Angles(0, 0, math.rad(-90)))
                setJoint(char, "RightUpperArm", "RightShoulder", CFrame.Angles(0, 0, math.rad(90)))
                setJoint(char, "Left Arm", "Left Shoulder", CFrame.Angles(0, math.rad(90), math.rad(-90)))
                setJoint(char, "Right Arm", "Right Shoulder", CFrame.Angles(0, math.rad(90), math.rad(90)))
            elseif activeEmote == "Zombie" then
                setJoint(char, "LeftUpperArm", "LeftShoulder", CFrame.Angles(math.rad(90), 0, 0))
                setJoint(char, "RightUpperArm", "RightShoulder", CFrame.Angles(math.rad(90), 0, 0))
                setJoint(char, "Left Arm", "Left Shoulder", CFrame.Angles(0, math.rad(90), math.rad(90)))
                setJoint(char, "Right Arm", "Right Shoulder", CFrame.Angles(0, math.rad(90), math.rad(90)))
            elseif activeEmote == "Sit" then
                local hum = getHum()
                if hum then hum.Sit = true end
                gadgets.stopEmote()
            end
        end)
    end

    for idx, emName in ipairs({ "Wave", "Dance", "Spin", "Hero", "T-Pose", "Zombie", "Sit", "Stop" }) do
        local eb, ec = makeTileBtn(emScroll, emName, UDim2.new(1, 0, 0, 24), UDim2.new(), function() gadgets.playEmote(emName) end, 10)
        eb.LayoutOrder = idx; ec.set(false, true)
    end
end

-- 5. Go To Mini-GUI
do
    local panel, _, closeBtn = createMiniPanel("GotoMini", "Go To", 164, 174, UDim2.new(0.5, 258, 0.5, 42), ui.gui)
    ui.gotoPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.gotoMenu = false; panel.Visible = false
        if ui.mainToggles.gotoMenu then ui.mainToggles.gotoMenu.set(false, true) end
    end)
    ui.gotoList = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30), Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, panel)
    corner(ui.gotoList, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.gotoList)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.gotoList)
end

-- 6. Detection Mini-GUI (Opens when holding Detect Tool!)
do
    local panel, _, closeBtn = createMiniPanel("DetectMini", "Detection", 178, 152, UDim2.new(0, 14, 0.5, -76), ui.gui)
    ui.detectPanel = panel
    closeBtn.MouseButton1Click:Connect(function() panel.Visible = false end)

    local rows = {
        { "Player", theme.white }, { "NPC", theme.white }, { "Anomaly", theme.red },
        { "Imposter", theme.accentHi }, { "Murderer", theme.red }, { "Sheriff", theme.green },
    }
    for idx, r in ipairs(rows) do
        local y = 26 + (idx - 1) * 17
        local lbl = label(panel, r[1] .. ": 0", UDim2.new(0.68, 0, 0, 16), UDim2.fromOffset(8, y), 11, r[2], true)
        lbl.ZIndex = 13; ui.detectLabels[r[1]] = lbl
        if r[1] == "NPC" or r[1] == "Anomaly" then
            local badge = label(panel, "", UDim2.new(0.32, -6, 0, 16), UDim2.new(0.68, 0, 0, y), 10, theme.green, true)
            badge.TextXAlignment = Enum.TextXAlignment.Right; badge.ZIndex = 13
            ui.detectLabels[r[1] .. "Badge"] = badge
        end
    end

    local distWrap = make("Frame", {
        Size = UDim2.new(1, -14, 0, 22), Position = UDim2.fromOffset(7, 126),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 13,
    }, panel)
    corner(distWrap, 5); stroke(distWrap, theme.green, 1, 0.35)
    local barBg = make("Frame", {
        Size = UDim2.new(1, -10, 0, 3), Position = UDim2.fromOffset(5, 17),
        BackgroundColor3 = Color3.fromRGB(20, 48, 30), BorderSizePixel = 0, ZIndex = 14,
    }, distWrap)
    ui.detectDistBar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = theme.green, BorderSizePixel = 0, ZIndex = 15 }, barBg)
    ui.detectDistLabel = label(distWrap, "Dist: --", UDim2.new(1, -10, 0, 14), UDim2.fromOffset(5, 1), 10, theme.green, true)
    ui.detectDistLabel.ZIndex = 15
end

-- 7. Circular Radar Map + Very Small Down Arrow (▼) -> Dropdown Player/Entity Teleport List!
do
    ui.mapWrap = make("Frame", {
        Name = "MapWrap", Size = UDim2.fromOffset(124, 144), Position = UDim2.new(1, -140, 0, 56),
        BackgroundTransparency = 1, Visible = false, ZIndex = 12,
    }, ui.gui)
    local mapDragged = false
    makeDraggable(ui.mapWrap, ui.mapWrap, function(moved) mapDragged = moved end)

    ui.mapCircle = make("TextButton", {
        Name = "MapRadar", Size = UDim2.fromOffset(114, 114), Position = UDim2.fromOffset(5, 0),
        BackgroundColor3 = theme.bgDark, BackgroundTransparency = math.min(1, theme.panelTrans + 0.06),
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 13,
    }, ui.mapWrap)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.mapCircle)
    stroke(ui.mapCircle, theme.accent, 2, 0, true)
    table.insert(ui.themedPanels, ui.mapCircle)
    makeDraggable(ui.mapCircle, ui.mapWrap, function(moved) mapDragged = moved end)

    make("Frame", { Size = UDim2.new(1, -12, 0, 1), Position = UDim2.fromOffset(6, 56), BackgroundColor3 = theme.border, BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 14 }, ui.mapCircle)
    make("Frame", { Size = UDim2.new(0, 1, 1, -12), Position = UDim2.fromOffset(56, 6), BackgroundColor3 = theme.border, BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 14 }, ui.mapCircle)

    ui.mapArrowBtn = make("TextButton", {
        Name = "MapDropdownArrow", Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -20, 0, 0),
        BackgroundColor3 = theme.bgDark, Text = "▼", TextColor3 = theme.white, TextSize = 9,
        Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 18,
    }, ui.mapWrap)
    corner(ui.mapArrowBtn, 5); stroke(ui.mapArrowBtn, theme.accent, 1.3, 0, true)

    ui.mapFooter = label(ui.mapWrap, "P:0 N:0 A:0", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 118), 10, theme.white, true)
    ui.mapFooter.BackgroundColor3 = theme.bgDark; ui.mapFooter.BackgroundTransparency = theme.panelTrans
    ui.mapFooter.TextXAlignment = Enum.TextXAlignment.Center; ui.mapFooter.ZIndex = 13
    corner(ui.mapFooter, 6); stroke(ui.mapFooter, theme.accent, 1.2, 0.1, true)
    table.insert(ui.themedPanels, ui.mapFooter)

    local mList, _, mClose = createMiniPanel("MapListMini", "Map Players", 172, 184, UDim2.new(1, -322, 0, 56), ui.gui)
    ui.mapListPanel = mList
    mClose.MouseButton1Click:Connect(function()
        state.mapListOpen = false; mList.Visible = false
        if ui.mapArrowBtn then ui.mapArrowBtn.Text = "▼" end
    end)

    ui.mapListScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30), Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, mList)
    corner(ui.mapListScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.mapListScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.mapListScroll)

    local function rebuildMapTeleportList()
        if not ui.mapListScroll then return end
        for _, c in ipairs(ui.mapListScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local scan = scanGameEntities()
        local function addEntry(tag, name, pos, color)
            local b = makeTileBtn(ui.mapListScroll, "[" .. tag .. "] " .. name, UDim2.new(1, 0, 0, 25), UDim2.new(), function(_, ctrl)
                local root = getRoot()
                if root and pos then
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
                    task.delay(0.22, function() ctrl.set(false, true) end)
                end
            end, 10)
            b.TextColor3 = color or theme.white; b.TextXAlignment = Enum.TextXAlignment.Left
        end
        for _, p in ipairs(scan.players) do addEntry("P", p.name, p.pos, theme.green) end
        for _, n in ipairs(scan.npcs) do addEntry(n.safe and "NPC Safe" or "NPC Unsafe", n.name, n.pos, theme.yellow) end
        for _, a in ipairs(scan.anomalies) do addEntry("Anomaly", a.name, a.pos, theme.red) end
    end

    local function toggleMapList()
        state.mapListOpen = not state.mapListOpen
        mList.Visible = state.mapListOpen
        if ui.mapArrowBtn then ui.mapArrowBtn.Text = state.mapListOpen and "▲" or "▼" end
        if state.mapListOpen then rebuildMapTeleportList() end
    end
    ui.mapArrowBtn.MouseButton1Click:Connect(toggleMapList)
    ui.mapCircle.MouseButton1Click:Connect(function()
        if mapDragged then mapDragged = false return end
        toggleMapList()
    end)
    ui.refreshMapList = rebuildMapTeleportList
end

-- ============================================================================
--  Unified Player Lists & Inventory Refreshers
-- ============================================================================
gadgets.refreshPlayerLists = function(leaving)
    if ui.trollPlayerScroll and ui.trollPlayerScroll.Parent then
        for _, c in ipairs(ui.trollPlayerScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= leaving then table.insert(list, p) end
        end
        if state.selectedTrollPlayer == leaving then
            state.selectedTrollPlayer = nil; state.trollRunning = false; state.activeTrollMode = nil
            if state.noclipJumpscareActive then state.noclipJumpscareActive = false gadgets.syncNoclipNow() end
        end
        if not state.selectedTrollPlayer and #list > 0 then state.selectedTrollPlayer = list[1] end
        if ui.trollCountLabel then
            ui.trollCountLabel.Text = "Players (" .. (state.selectedTrollPlayer and "1" or "0") .. "/" .. tostring(#Players:GetPlayers()) .. ")"
        end
        for i, p in ipairs(list) do
            local sel = (state.selectedTrollPlayer == p)
            local rowBtn = make("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundColor3 = sel and theme.accent or theme.bgCell,
                BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = i, ZIndex = 12,
            }, ui.trollPlayerScroll)
            corner(rowBtn, 6)
            if sel then ui.themedActiveBtns[rowBtn] = true end
            local ic = drawUserGlyph(rowBtn, 15)
            ic.Position = UDim2.fromOffset(5, 5)
            label(rowBtn, p.DisplayName, UDim2.new(1, -26, 1, 0), UDim2.fromOffset(24, 0), 11, theme.white, sel).ZIndex = 13
            rowBtn.MouseButton1Click:Connect(function()
                state.selectedTrollPlayer = p
                if gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end
            end)
        end
    end

    if ui.gotoList and ui.gotoList.Parent then
        for _, c in ipairs(ui.gotoList:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local idx = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= leaving then
                idx += 1
                local b = makeTileBtn(ui.gotoList, p.DisplayName, UDim2.new(1, 0, 0, 25), UDim2.new(), function(_, ctrl)
                    local root = getRoot()
                    local tRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if root and tRoot then
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.CFrame = tRoot.CFrame + Vector3.new(0, 2.2, 1.5)
                        task.delay(0.22, function() ctrl.set(false, true) end)
                    end
                end, 11)
                b.LayoutOrder = idx
            end
        end
    end

    if state.mapListOpen and ui.refreshMapList then ui.refreshMapList() end
end

gadgets.refreshPlayerLists()
track(Players.PlayerAdded:Connect(function() task.defer(gadgets.refreshPlayerLists) end))
track(Players.PlayerRemoving:Connect(function(p)
    if gadgets.tpFlingTarget == p then stopTpFlingAndReturn() end
    gadgets.refreshPlayerLists(p)
end))

-- ============================================================================
--  XXSmall Draggable Ghost Side Button (Live Color & Transparency!)
-- ============================================================================
ui.sideGhost = make("TextButton", {
    Name = "GhostSideButton",
    Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -50, 1, -52),
    BackgroundColor3 = theme.bgDark, BackgroundTransparency = math.min(1, theme.ghostTrans + 0.04),
    BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 20,
}, ui.gui)
corner(ui.sideGhost, 9)
stroke(ui.sideGhost, theme.ghostColor, 2, 0)
ui.sideGhostIcon = drawGhost(ui.sideGhost, 26)
ui.sideGhostIcon.Position = UDim2.fromOffset(5, 5)

local ghostDragged = false
makeDraggable(ui.sideGhost, ui.sideGhost, function(moved) ghostDragged = moved end)
ui.sideGhost.MouseButton1Click:Connect(function()
    if ghostDragged then ghostDragged = false return end
    ui.main.Visible = not ui.main.Visible
end)
closeMainBtn.MouseButton1Click:Connect(function() ui.main.Visible = false end)

showTab("Main")

-- ============================================================================
--  Character Respawn, Slow Move Speed Guard, & Inventory Watchers
-- ============================================================================
local function watchContainer(container)
    if not container then return end
    track(container.ChildAdded:Connect(function()
        task.defer(function() if gadgets.refreshInventory then gadgets.refreshInventory() end end)
    end))
    track(container.ChildRemoved:Connect(function()
        task.defer(function() if gadgets.refreshInventory then gadgets.refreshInventory() end end)
    end))
end
watchContainer(getBackpack())

local function setupCharacter(char)
    if not char then return end
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum or unloaded then return end
    hum.AutoRotate = true
    hum.PlatformStand = false
    gadgets.applySpeed()
    hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if (state.speedOn or state.slowMove) and not updatingSpeed then
            local expected = state.slowMove and 6 or math.clamp(state.speed, 1, 500)
            if hum.WalkSpeed ~= expected then gadgets.applySpeed() end
        end
    end)
    watchContainer(char)
    LocalPlayer:WaitForChild("Backpack", 5)
    if not unloaded then
        task.defer(function()
            if state.clickTpTool then giveClickTpTool() end
            if state.tpFlingTool then giveTpFlingTool() end
            if state.noclipTool then giveNoclipTool() end
            if state.wallTool then giveWallTool() end
            if state.detectTool then giveDetectTool() end
            if gadgets.refreshInventory then gadgets.refreshInventory() end
        end)
    end
end
if LocalPlayer.Character then task.spawn(setupCharacter, LocalPlayer.Character) end
track(LocalPlayer.CharacterAdded:Connect(setupCharacter))

-- ============================================================================
--  Clean Unload / Cleanup
-- ============================================================================
local function cleanupScript()
    if unloaded then return end
    unloaded = true

    state.infiniteJump = false; state.speedOn = false; state.slowMove = false
    state.fly = false; state.noclip = false; state.noclipToolActive = false; state.noclipJumpscareActive = false
    state.wallTool = false; state.wallToolActive = false; gadgets.wallNormal = nil
    state.slowFall = false; state.swim = false; state.float = false; state.freeCam = false
    state.antiFling = false; state.flingOn = false; state.autoClick = false
    state.autoFarmCoins = false; state.autoLoot = false; state.espBox = false
    state.camLock = false; state.showFov = false; state.mapOn = false
    state.walkBlock = false; state.detectTool = false; state.clickTpTool = false
    state.tpFlingTool = false; state.noclipTool = false; state.inventoryMenu = false
    state.trollRunning = false; state.activeTrollMode = nil; gadgets.trollLastCF = nil

    removeClickTpTool()
    removeTpFlingTool()
    removeNoclipTool()
    removeWallTool()
    removeDetectTool()
    gadgets.removeWalkBlock()
    clearBoxEsp()
    if gadgets.stopEmote then pcall(gadgets.stopEmote) end
    gadgets.stopFreeCam()
    applyTimeOfDay(nil)
    applyPerspective("Default")

    local hum = getHum()
    if hum then
        pcall(function() hum.AutoRotate = true end)
        pcall(function() hum.PlatformStand = false end)
        pcall(function() hum.Sit = false end)
        pcall(function() hum.WalkSpeed = 16 end)
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    end

    for _, e in pairs(gadgets.espPlayers) do
        if e.highlight then e.highlight:Destroy() end
        if e.label then e.label:Destroy() end
        for _, b in ipairs(e.bones) do if b and b.Parent then b:Destroy() end end
    end
    table.clear(gadgets.espPlayers)

    for _, conn in ipairs(connections) do
        pcall(function()
            if type(conn) == "thread" then task.cancel(conn)
            elseif conn and conn.Disconnect then conn:Disconnect() end
        end)
    end
    table.clear(connections)

    _G.__ReCreateCleanup = nil
    if highlightFolder and highlightFolder.Parent then highlightFolder:Destroy() end
    if ui.gui and ui.gui.Parent then ui.gui:Destroy() end
end

_G.__ReCreateCleanup = cleanupScript
print("ReCreate by Quirante (ReCreateVVIP.lua) loaded | ALLOWED_GAME_ID = " .. tostring(ALLOWED_GAME_ID))
