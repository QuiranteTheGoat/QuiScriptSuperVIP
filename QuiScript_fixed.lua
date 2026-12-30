--[[
    QuiScript by D.Quirante
    Roblox Developer Utility - Universal GUI Framework
    Game Id = 0 means universal mode. Set CONFIG.GameId to a PlaceId to lock the script.
    This is a best-effort universal client script. Game-specific systems need adapter mapping.
]]

local CONFIG = {
    GameId = 0,
    Version = "1.0.0",
    ToggleKey = Enum.KeyCode.Q,
    PanicKey = Enum.KeyCode.Delete,
}

if CONFIG.GameId ~= 0 and game.PlaceId ~= CONFIG.GameId then
    warn("QuiScript: locked to PlaceId " .. tostring(CONFIG.GameId))
    return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    return
end

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera
-- CurrentCamera can be replaced when the character respawns or the camera changes.
-- Keep the shared reference fresh so every feature uses the active camera.
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = Workspace.CurrentCamera
end)
while not Camera do
    task.wait()
    Camera = Workspace.CurrentCamera
end
local Mouse = LocalPlayer:GetMouse()

local C = {
    Bg = Color3.fromRGB(13, 14, 18),
    Panel = Color3.fromRGB(20, 21, 27),
    Panel2 = Color3.fromRGB(27, 28, 35),
    Panel3 = Color3.fromRGB(34, 35, 44),
    Red = Color3.fromRGB(235, 35, 55),
    RedDark = Color3.fromRGB(135, 16, 31),
    RedSoft = Color3.fromRGB(70, 18, 28),
    Text = Color3.fromRGB(245, 245, 248),
    Muted = Color3.fromRGB(145, 147, 160),
    Green = Color3.fromRGB(55, 205, 115),
    Orange = Color3.fromRGB(255, 164, 45),
    Blue = Color3.fromRGB(65, 155, 255),
    Purple = Color3.fromRGB(170, 90, 255),
    Yellow = Color3.fromRGB(255, 220, 70),
}

local State = {
    Speed = false,
    SpeedValue = 50,
    Jump = false,
    JumpValue = 80,
    InfiniteJump = false,
    ClickTP = false,
    AntiFling = false,
    Noclip = false,
    Fly = false,
    FlySpeed = 65,
    SlowFall = false,
    AirWalk = false,
    HazardWalk = false,
    RideBlock = false,
    AutoLoot = false,
    AutoLootRadius = 45,
    AutoFarm = false,
    AutoShootMurderer = false,
    AutoShootNotTeam = false,
    AutoMine = false,
    MineTarget = "stone, coal, iron, gold, diamond, crystal",
    AutoChop = false,
    ChopTarget = "tree, trunk, wood",
    AutoFastClick = false,
    FastClickCPS = 12,
    SafeChat = true,
    Scanner = false,
    Hitbox = false,
    HitboxSize = 12,
    AutoGrab = false,
    AutoPickUp = false,
    AutoHealSelf = false,
    AutoHealOther = false,
    ForceFirstPerson = false,
    ForceThirdPerson = false,
    CameraLock = false,
    CameraSmoothness = 0.18,
    FOVCircle = false,
    POVFOV = 70,
    FreeCam = false,
    FreeCamSpeed = 55,
    AttachMode = "Head Side",
    AttachTarget = "",
    Attached = false,
    ESP = {
        Players = false,
        Items = false,
        Monsters = false,
        NPCs = false,
        Anomalies = false,
        Murderer = false,
        Sheriff = false,
        ShapeShifter = false,
        Imposter = false,
        Fruits = false,
        Skeleton = false,
    },
}

local allToggles = {}
local allSliders = {}
local espObjects = {}
local savedTP = nil
local originalWalkSpeed = nil
local originalJumpPower = nil
local originalJumpHeight = nil
local originalUseJumpPower = nil
local flyVelocity = nil
local flyGyro = nil
local airPlatform = nil
local rideBlock = nil
local hitboxPart = nil
local hitboxWeld = nil
local hitboxConnections = {}
local collisionStates = {}
local hazardStates = {}
local attachTargetPlayer = nil
local scannerResultLabel = nil
local mainWindow = nil
local dragIcon = nil
local fovCircle = nil
local freeCamCFrame = nil
local freeCamSavedType = nil
local freeCamYaw = 0
local freeCamPitch = 0
local lastHazardClear = 0
local gameInfo = {
    PlaceId = game.PlaceId,
    JobId = game.JobId,
    GameId = CONFIG.GameId,
    Name = "Unknown",
    Genre = "Universal",
    Detected = {},
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    if parent then
        object.Parent = parent
    end
    return object
end

local function roundify(object, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
    }, object)
end

local function stroke(object, color, thickness, transparency)
    return create("UIStroke", {
        Color = color or C.Red,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, object)
end

local function getCharacter()
    return LocalPlayer.Character
end

local function getHumanoid()
    local character = getCharacter()
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    local character = getCharacter()
    return character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso"))
end

local function getPlayerRoot(player)
    local character = player and player.Character
    return character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso"))
end

local function safeTeleport(position)
    local root = getRoot()
    if not root then
        return false
    end
    local destination = position
    if typeof(destination) == "Vector3" then
        destination = CFrame.new(destination + Vector3.new(0, 3.5, 0))
    elseif typeof(destination) ~= "CFrame" then
        return false
    end
    root.CFrame = destination
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    return true
end

local function modelFromInstance(instance)
    local current = instance
    while current and current ~= Workspace do
        if current:IsA("Model") then
            return current
        end
        current = current.Parent
    end
    return nil
end

local function playerFromModel(model)
    if not model then
        return nil
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character == model then
            return player
        end
    end
    return nil
end

local function getModelPart(model)
    if not model then
        return nil
    end
    if model:IsA("BasePart") then
        return model
    end
    if model:IsA("Model") and model.PrimaryPart then
        return model.PrimaryPart
    end
    return model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Handle")
        or model:FindFirstChildWhichIsA("BasePart", true)
end

local function getDisplayName(model)
    local player = playerFromModel(model)
    if player then
        return player.DisplayName ~= "" and player.DisplayName or player.Name
    end
    return model and model.Name or "Unknown"
end

local function hasKeyword(text, keywords)
    text = string.lower(text or "")
    for _, keyword in ipairs(keywords) do
        if string.find(text, string.lower(keyword), 1, true) then
            return true
        end
    end
    return false
end

local function classifyModel(model)
    if not model or model == Workspace then
        return nil
    end

    local player = playerFromModel(model)
    local name = string.lower(model.Name or "")
    local tags = CollectionService:GetTags(model)
    local tagText = string.lower(table.concat(tags, " "))
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local combined = name .. " " .. tagText

    -- Role detection comes before the generic player category so murderer/sheriff
    -- characters can still be identified from tags, attributes, or equipped tools.
    if player and player.Character then
        for _, attributeName in ipairs({ "Role", "Job", "TeamRole", "Class", "KillerRole" }) do
            local attribute = player.Character:GetAttribute(attributeName)
            if attribute then
                combined = combined .. " " .. string.lower(tostring(attribute))
            end
        end
        for _, child in ipairs(player.Character:GetChildren()) do
            if child:IsA("Tool") then
                combined = combined .. " " .. string.lower(child.Name)
            end
        end
    end

    if hasKeyword(combined, { "murderer", "killer", "murdere" }) then
        return "Murderer"
    end
    if hasKeyword(combined, { "sheriff", "sherif", "deputy" }) then
        return "Sheriff"
    end
    if hasKeyword(combined, { "shapeshifter", "shape shifter", "shifter" }) then
        return "ShapeShifter"
    end
    if hasKeyword(combined, { "impostor", "imposter" }) then
        return "Imposter"
    end
    if hasKeyword(combined, { "anomaly", "anomalies", "entity", "glitch" }) then
        return "Anomalies"
    end
    if hasKeyword(combined, { "monster", "zombie", "boss", "mob", "creature", "demon" }) then
        return "Monsters"
    end
    if player then
        return "Players"
    end
    if humanoid and hasKeyword(combined, { "npc", "villager", "merchant", "guard", "civilian", "survivor", "crewmate" }) then
        return "NPCs"
    end
    if hasKeyword(combined, { "fruit", "blox fruit", "devil fruit", "dough", "shadow", "flame", "light", "magma", "ice", "quake", "rubber", "bomb", "spike", "chop", "spring", "smoke", "sand", "dark", "string", "portal", "paw", "dragon", "phoenix", "mammoth", "spider", "love", "venom", "diamond", "control", "spirit", "gravity", "sound", "buddha", "pain", "t-rex", "kitsune", "gas", "rumble", "barrier" }) then
        return "Fruits"
    end
    if model:IsA("Tool") or model:FindFirstChildOfClass("Tool") or model:FindFirstChild("Handle") then
        return "Items"
    end
    if hasKeyword(combined, { "item", "loot", "drop", "chest", "box", "treasure", "crate", "pickup", "orb", "coin", "gem", "ore", "tool", "weapon", "sword", "gun", "knife", "potion", "key", "card", "artifact", "relic" }) then
        return "Items"
    end
    if humanoid then
        return "NPCs"
    end
    return nil
end

local function categoryColor(category)
    local colors = {
        Players = C.Blue,
        Items = C.Yellow,
        Monsters = C.Red,
        NPCs = C.Green,
        Anomalies = C.Purple,
        Murderer = Color3.fromRGB(255, 25, 35),
        Sheriff = Color3.fromRGB(60, 130, 255),
        ShapeShifter = Color3.fromRGB(190, 80, 255),
        Imposter = Color3.fromRGB(255, 90, 40),
        Fruits = Color3.fromRGB(255, 175, 45),
    }
    return colors[category] or C.Red
end

-- Remove old GUI before rebuilding.
local oldGui = PlayerGui:FindFirstChild("QuiScriptGui")
if oldGui then
    oldGui:Destroy()
end
for model, object in pairs(espObjects) do
    if object and object.Root then
        object.Root:Destroy()
    end
end
espObjects = {}

local gui = create("ScreenGui", {
    Name = "QuiScriptGui",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 9999,
}, PlayerGui)

local function notify(text, duration)
    duration = duration or 3
    local holder = create("Frame", {
        Name = "NotificationHolder",
        Size = UDim2.fromOffset(300, 58),
        Position = UDim2.new(1, -320, 0, 18),
        AnchorPoint = Vector2.new(0, 0),
        BackgroundTransparency = 1,
        ZIndex = 50,
    }, gui)
    local box = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.Panel,
        BorderSizePixel = 0,
        ZIndex = 50,
    }, holder)
    roundify(box, 10)
    stroke(box, C.Red, 1.2)
    create("Frame", {
        Size = UDim2.fromOffset(4, 34),
        Position = UDim2.new(0, 10, 0.5, -17),
        BackgroundColor3 = C.Red,
        BorderSizePixel = 0,
        ZIndex = 51,
    }, box)
    local label = create("TextLabel", {
        Size = UDim2.new(1, -36, 1, -12),
        Position = UDim2.fromOffset(24, 6),
        BackgroundTransparency = 1,
        Text = tostring(text),
        TextColor3 = C.Text,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 51,
    }, box)
    holder.Position = UDim2.new(1, -310, 0, 18)
    TweenService:Create(holder, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Position = UDim2.new(1, -320, 0, 18) }):Play()
    task.delay(duration, function()
        if holder and holder.Parent then
            TweenService:Create(holder, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Position = UDim2.new(1, -20, 0, 18), BackgroundTransparency = 1 }):Play()
            task.wait(0.28)
            holder:Destroy()
        end
    end)
    return label
end

-- Draggable Q icon, matching the uploaded reference.
dragIcon = create("TextButton", {
    Name = "QuiScriptDragIcon",
    Size = UDim2.fromOffset(178, 64),
    Position = UDim2.new(0, 18, 0.5, -32),
    BackgroundColor3 = C.Panel,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 20,
}, gui)
roundify(dragIcon, 14)
stroke(dragIcon, C.Red, 2)
create("Frame", {
    Size = UDim2.fromOffset(42, 42),
    Position = UDim2.new(0, 11, 0.5, -21),
    BackgroundColor3 = C.Red,
    BorderSizePixel = 0,
    ZIndex = 21,
}, dragIcon)
local qLabel = create("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "Q",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 26,
    Font = Enum.Font.GothamBold,
    ZIndex = 22,
}, dragIcon:FindFirstChildOfClass("Frame"))
local iconName = create("TextLabel", {
    Size = UDim2.new(1, -66, 1, 0),
    Position = UDim2.fromOffset(66, 0),
    BackgroundTransparency = 1,
    Text = "QuiScript",
    TextColor3 = C.Text,
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 22,
}, dragIcon)
create("TextLabel", {
    Size = UDim2.new(1, -66, 0, 18),
    Position = UDim2.new(0, 66, 1, -23),
    BackgroundTransparency = 1,
    Text = "by D.Quirante",
    TextColor3 = C.Muted,
    TextSize = 11,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 22,
}, dragIcon)

local draggingIcon = false
local dragMoved = false
local dragStart = nil
local iconStart = nil
dragIcon.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingIcon = true
        dragMoved = false
        dragStart = input.Position
        iconStart = dragIcon.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if draggingIcon and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        if delta.Magnitude > 4 then dragMoved = true end
        local newPos = UDim2.new(iconStart.X.Scale, iconStart.X.Offset + delta.X, iconStart.Y.Scale, iconStart.Y.Offset + delta.Y)
        local viewport = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
        local x = math.clamp(newPos.X.Offset, 4, math.max(4, viewport.X - dragIcon.AbsoluteSize.X - 4))
        local y = math.clamp(newPos.Y.Offset, 4, math.max(4, viewport.Y - dragIcon.AbsoluteSize.Y - 4))
        dragIcon.Position = UDim2.fromOffset(x, y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingIcon = false
    end
end)

mainWindow = create("Frame", {
    Name = "QuiScriptMain",
    Size = UDim2.fromOffset(680, 452),
    Position = UDim2.new(0.5, -340, 0.5, -226),
    BackgroundColor3 = C.Bg,
    BorderSizePixel = 0,
    ZIndex = 10,
}, gui)
roundify(mainWindow, 16)
stroke(mainWindow, C.Red, 2)
create("Frame", {
    Size = UDim2.new(0, 154, 1, 0),
    BackgroundColor3 = C.Panel,
    BorderSizePixel = 0,
    ZIndex = 11,
}, mainWindow)
create("Frame", {
    Size = UDim2.new(0, 3, 1, 0),
    Position = UDim2.new(0, 154, 0, 0),
    BackgroundColor3 = C.RedDark,
    BorderSizePixel = 0,
    ZIndex = 12,
}, mainWindow)
create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 30),
    Position = UDim2.fromOffset(18, 16),
    BackgroundTransparency = 1,
    Text = "QuiScript",
    TextColor3 = C.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 13,
}, mainWindow)
create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18),
    Position = UDim2.fromOffset(18, 44),
    BackgroundTransparency = 1,
    Text = "Roblox Developer Utility",
    TextColor3 = C.Muted,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 13,
}, mainWindow)
local closeButton = create("TextButton", {
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -40, 0, 14),
    BackgroundColor3 = C.Panel3,
    BorderSizePixel = 0,
    Text = "×",
    TextColor3 = C.Text,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    ZIndex = 14,
}, mainWindow)
roundify(closeButton, 7)
closeButton.MouseButton1Click:Connect(function()
    mainWindow.Visible = false
end)

local content = create("Frame", {
    Size = UDim2.new(1, -154, 1, 0),
    Position = UDim2.fromOffset(154, 0),
    BackgroundTransparency = 1,
    ZIndex = 12,
}, mainWindow)
create("TextLabel", {
    Size = UDim2.new(1, -48, 0, 24),
    Position = UDim2.fromOffset(20, 14),
    BackgroundTransparency = 1,
    Text = "QuiScript",
    TextColor3 = C.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 13,
}, content)
create("TextLabel", {
    Size = UDim2.new(1, -48, 0, 18),
    Position = UDim2.fromOffset(20, 37),
    BackgroundTransparency = 1,
    Text = "Universal client utility • Game Id = " .. tostring(CONFIG.GameId),
    TextColor3 = C.Muted,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 13,
}, content)
local pageHolder = create("Frame", {
    Size = UDim2.new(1, -24, 1, -70),
    Position = UDim2.fromOffset(12, 62),
    BackgroundTransparency = 1,
    ZIndex = 13,
}, content)

local pages = {}
local tabButtons = {}
local currentPage = "Home"

local function makePage(name)
    local scrolling = create("ScrollingFrame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = C.Red,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
        ZIndex = 14,
    }, pageHolder)
    local layout = create("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, scrolling)
    pages[name] = scrolling
    return scrolling
end

local function addHeader(parent, text)
    local header = create("TextLabel", {
        Size = UDim2.new(1, -6, 0, 28),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = C.Red,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = #parent:GetChildren() * 2,
        ZIndex = 15,
    }, parent)
    return header
end

local function addNote(parent, text, height)
    local note = create("TextLabel", {
        Size = UDim2.new(1, -6, 0, height or 42),
        BackgroundColor3 = C.Panel2,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = C.Muted,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        LayoutOrder = #parent:GetChildren() * 2 + 1,
        ZIndex = 15,
    }, parent)
    roundify(note, 7)
    return note
end

local function addToggle(parent, text, default, callback)
    local value = default == true
    local row = create("Frame", {
        Size = UDim2.new(1, -6, 0, 38),
        BackgroundColor3 = C.Panel2,
        BorderSizePixel = 0,
        LayoutOrder = #parent:GetChildren() * 2,
        ZIndex = 15,
    }, parent)
    roundify(row, 7)
    local label = create("TextLabel", {
        Size = UDim2.new(1, -66, 1, 0),
        Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 16,
    }, row)
    local switch = create("TextButton", {
        Size = UDim2.fromOffset(44, 23),
        Position = UDim2.new(1, -56, 0.5, -11.5),
        BackgroundColor3 = value and C.Red or C.Panel3,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 16,
    }, row)
    roundify(switch, 12)
    local knob = create("Frame", {
        Size = UDim2.fromOffset(17, 17),
        Position = value and UDim2.new(1, -20, 0.5, -8.5) or UDim2.new(0, 3, 0.5, -8.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 17,
    }, switch)
    roundify(knob, 9)
    local function set(newValue)
        value = newValue == true
        switch.BackgroundColor3 = value and C.Red or C.Panel3
        knob.Position = value and UDim2.new(1, -20, 0.5, -8.5) or UDim2.new(0, 3, 0.5, -8.5)
        if callback then
            local ok, err = pcall(callback, value)
            if not ok then
                warn("QuiScript toggle error [" .. text .. "]: " .. tostring(err))
            end
        end
    end
    switch.MouseButton1Click:Connect(function()
        set(not value)
    end)
    local api = {
        Set = set,
        Get = function() return value end,
        Row = row,
    }
    allToggles[#allToggles + 1] = api
    return api
end

local function addSlider(parent, text, default, min, max, callback)
    local value = default
    local row = create("Frame", {
        Size = UDim2.new(1, -6, 0, 50),
        BackgroundColor3 = C.Panel2,
        BorderSizePixel = 0,
        LayoutOrder = #parent:GetChildren() * 2,
        ZIndex = 15,
    }, parent)
    roundify(row, 7)
    create("TextLabel", {
        Size = UDim2.new(1, -70, 0, 20),
        Position = UDim2.fromOffset(12, 5),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 16,
    }, row)
    local valueLabel = create("TextLabel", {
        Size = UDim2.fromOffset(52, 20),
        Position = UDim2.new(1, -62, 0, 5),
        BackgroundTransparency = 1,
        Text = tostring(value),
        TextColor3 = C.Red,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 16,
    }, row)
    local bar = create("Frame", {
        Size = UDim2.new(1, -24, 0, 6),
        Position = UDim2.fromOffset(12, 34),
        BackgroundColor3 = C.Panel3,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 16,
    }, row)
    roundify(bar, 3)
    local fill = create("Frame", {
        Size = UDim2.fromScale((value - min) / (max - min), 1),
        BackgroundColor3 = C.Red,
        BorderSizePixel = 0,
        ZIndex = 17,
    }, bar)
    local knob = create("Frame", {
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.new((value - min) / (max - min), -6, 0.5, -6),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 18,
    }, bar)
    roundify(knob, 6)
    local dragging = false
    local function updateFromX(x)
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
        value = math.floor(min + (max - min) * alpha)
        fill.Size = UDim2.fromScale(alpha, 1)
        knob.Position = UDim2.new(alpha, -6, 0.5, -6)
        valueLabel.Text = tostring(value)
        if callback then
            pcall(callback, value)
        end
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateFromX(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    local api = {
        Set = function(newValue)
            value = math.clamp(newValue, min, max)
            local alpha = (value - min) / (max - min)
            fill.Size = UDim2.fromScale(alpha, 1)
            knob.Position = UDim2.new(alpha, -6, 0.5, -6)
            valueLabel.Text = tostring(value)
            if callback then pcall(callback, value) end
        end,
        Get = function() return value end,
    }
    allSliders[#allSliders + 1] = api
    return api
end

local function addButton(parent, text, callback)
    local button = create("TextButton", {
        Size = UDim2.new(1, -6, 0, 36),
        BackgroundColor3 = C.Panel2,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        AutoButtonColor = true,
        LayoutOrder = #parent:GetChildren() * 2,
        ZIndex = 15,
    }, parent)
    roundify(button, 7)
    button.MouseButton1Click:Connect(function()
        local ok, err = pcall(callback or function() end)
        if not ok then
            warn("QuiScript button error [" .. text .. "]: " .. tostring(err))
            notify("Action failed: " .. tostring(err), 4)
        end
    end)
    return button
end

local function addTextbox(parent, title, placeholder, default)
    local holder = create("Frame", {
        Size = UDim2.new(1, -6, 0, 68),
        BackgroundColor3 = C.Panel2,
        BorderSizePixel = 0,
        LayoutOrder = #parent:GetChildren() * 2,
        ZIndex = 15,
    }, parent)
    roundify(holder, 7)
    create("TextLabel", {
        Size = UDim2.new(1, -24, 0, 20),
        Position = UDim2.fromOffset(12, 5),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 16,
    }, holder)
    local box = create("TextBox", {
        Size = UDim2.new(1, -24, 0, 30),
        Position = UDim2.fromOffset(12, 29),
        BackgroundColor3 = C.Panel3,
        BorderSizePixel = 0,
        Text = default or "",
        PlaceholderText = placeholder or "",
        PlaceholderColor3 = C.Muted,
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        ClearTextOnFocus = false,
        ZIndex = 16,
    }, holder)
    roundify(box, 6)
    return box
end

local function addDropdown(parent, title, options, default, callback)
    local value = default
    local holder = create("Frame", {
        Size = UDim2.new(1, -6, 0, 38),
        BackgroundColor3 = C.Panel2,
        BorderSizePixel = 0,
        LayoutOrder = #parent:GetChildren() * 2,
        ZIndex = 15,
        ClipsDescendants = false,
    }, parent)
    roundify(holder, 7)
    create("TextLabel", {
        Size = UDim2.new(0.48, -12, 1, 0),
        Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 16,
    }, holder)
    local button = create("TextButton", {
        Size = UDim2.new(0.5, -12, 0, 28),
        Position = UDim2.new(0.5, 6, 0.5, -14),
        BackgroundColor3 = C.Panel3,
        BorderSizePixel = 0,
        Text = tostring(value) .. "  ▾",
        TextColor3 = C.Text,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        ZIndex = 17,
    }, holder)
    roundify(button, 6)
    local list = create("Frame", {
        Size = UDim2.new(0.5, -12, 0, #options * 28 + 8),
        Position = UDim2.new(0.5, 6, 1, 4),
        BackgroundColor3 = C.Panel3,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 30,
    }, holder)
    roundify(list, 6)
    stroke(list, C.RedDark, 1)
    local listLayout = create("UIListLayout", {
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, list)
    for index, option in ipairs(options) do
        local optionButton = create("TextButton", {
            Size = UDim2.new(1, -8, 0, 26),
            BackgroundColor3 = option == value and C.RedSoft or C.Panel3,
            BorderSizePixel = 0,
            Text = tostring(option),
            TextColor3 = C.Text,
            Font = Enum.Font.Gotham,
            TextSize = 11,
            LayoutOrder = index,
            ZIndex = 31,
        }, list)
        roundify(optionButton, 5)
        optionButton.MouseButton1Click:Connect(function()
            value = option
            button.Text = tostring(value) .. "  ▾"
            list.Visible = false
            for _, child in ipairs(list:GetChildren()) do
                if child:IsA("TextButton") then
                    child.BackgroundColor3 = child.Text == tostring(value) and C.RedSoft or C.Panel3
                end
            end
            if callback then pcall(callback, value) end
        end)
    end
    button.MouseButton1Click:Connect(function()
        list.Visible = not list.Visible
    end)
    return {
        Set = function(newValue)
            value = newValue
            button.Text = tostring(value) .. "  ▾"
            if callback then pcall(callback, value) end
        end,
        Get = function() return value end,
    }
end

local function openPage(name)
    if not pages[name] then
        return
    end
    currentPage = name
    for pageName, page in pairs(pages) do
        page.Visible = pageName == name
    end
    for tabName, button in pairs(tabButtons) do
        button.BackgroundColor3 = tabName == name and C.RedSoft or C.Panel
        button.TextColor3 = tabName == name and C.Text or C.Muted
    end
end

local tabDefinitions = {
    { Name = "Home", Text = "H   Home" },
    { Name = "Player", Text = "P   Player" },
    { Name = "Combat", Text = "C   Combat" },
    { Name = "Visual", Text = "V   Visual" },
    { Name = "Settings", Text = "S   Settings" },
    { Name = "More", Text = "••• More" },
}
for index, definition in ipairs(tabDefinitions) do
    local button = create("TextButton", {
        Size = UDim2.new(1, -20, 0, 36),
        Position = UDim2.fromOffset(10, 82 + (index - 1) * 43),
        BackgroundColor3 = definition.Name == "Home" and C.RedSoft or C.Panel,
        BorderSizePixel = 0,
        Text = definition.Text,
        TextColor3 = definition.Name == "Home" and C.Text or C.Muted,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 14,
    }, mainWindow)
    roundify(button, 7)
    create("Frame", {
        Size = UDim2.fromOffset(3, 18),
        Position = UDim2.new(0, 0, 0.5, -9),
        BackgroundColor3 = definition.Name == "Home" and C.Red or C.Panel,
        BorderSizePixel = 0,
        ZIndex = 15,
    }, button)
    button.MouseButton1Click:Connect(function()
        openPage(definition.Name)
    end)
    tabButtons[definition.Name] = button
    makePage(definition.Name)
end

dragIcon.MouseButton1Click:Connect(function()
    if dragMoved then
        dragMoved = false
        return
    end
    mainWindow.Visible = not mainWindow.Visible
end)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == CONFIG.ToggleKey then
        mainWindow.Visible = not mainWindow.Visible
    end
end)

-- FOV circle overlay.
fovCircle = create("Frame", {
    Name = "QuiScriptFOVCircle",
    Size = UDim2.fromOffset(90, 90),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 8,
}, gui)
roundify(fovCircle, 100)
stroke(fovCircle, C.Red, 1.5, 0.15)

-- ===== Feature engine =====

local function findRemote(keywords)
    for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
        if object:IsA("RemoteEvent") or object:IsA("RemoteFunction") then
            local name = string.lower(object.Name)
            for _, keyword in ipairs(keywords) do
                if string.find(name, string.lower(keyword), 1, true) then
                    return object
                end
            end
        end
    end
    return nil
end

local function callRemote(remote, ...)
    if not remote then
        return false
    end
    if remote:IsA("RemoteEvent") then
        local ok = pcall(function() remote:FireServer(...) end)
        return ok
    elseif remote:IsA("RemoteFunction") then
        local ok = pcall(function() remote:InvokeServer(...) end)
        return ok
    end
    return false
end

local grabRemote = findRemote({ "grab", "carry", "pickupplayer", "pickupplayer" })
local healRemote = findRemote({ "heal", "revive", "medkit" })
local pickupRemote = findRemote({ "pickup", "collect", "loot" })

local function findTool(keywords)
    local character = getCharacter()
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local containers = {}
    if character then table.insert(containers, character) end
    if backpack then table.insert(containers, backpack) end
    for _, container in ipairs(containers) do
        for _, object in ipairs(container:GetChildren()) do
            if object:IsA("Tool") and hasKeyword(object.Name, keywords) then
                return object
            end
        end
    end
    return nil
end

local function equipTool(tool)
    local humanoid = getHumanoid()
    if humanoid and tool then
        pcall(function() humanoid:EquipTool(tool) end)
    end
end

local function triggerPrompt(prompt)
    if not prompt then return false end
    if fireproximityprompt then
        local ok = pcall(function() fireproximityprompt(prompt) end)
        if ok then return true end
    end
    return false
end

local function touchObject(object, root)
    if not object or not root then return false end
    local part = object
    if object:IsA("Tool") then
        part = object:FindFirstChild("Handle")
    elseif object:IsA("Model") then
        part = getModelPart(object)
    end
    if not part or not part:IsA("BasePart") then return false end
    if firetouchinterest then
        local ok = pcall(function()
            firetouchinterest(part, root, 0)
            task.wait(0.04)
            firetouchinterest(part, root, 1)
        end)
        return ok
    end
    return false
end

local function getNearestPlayer(includeLocal)
    local root = getRoot()
    local nearest = nil
    local nearestDistance = math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer and not includeLocal then continue end
        local playerRoot = getPlayerRoot(player)
        if root and playerRoot then
            local distance = (root.Position - playerRoot.Position).Magnitude
            if distance < nearestDistance then
                nearest = player
                nearestDistance = distance
            end
        end
    end
    return nearest, nearestDistance
end

local function findTargets(query)
    query = string.lower(string.gsub(query or "", "^%s+", ""))
    if query == "" then return {} end
    local root = getRoot()
    local origin = root and root.Position or Vector3.zero
    local results = {}
    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Model") or object:IsA("Tool") or object:IsA("BasePart") then
            local name = string.lower(object.Name)
            if string.find(name, query, 1, true) then
                local part = getModelPart(object)
                if part then
                    table.insert(results, { Object = object, Part = part, Distance = (part.Position - origin).Magnitude })
                end
            end
        end
    end
    table.sort(results, function(a, b) return a.Distance < b.Distance end)
    return results
end

local function nearestTarget(query)
    local best = nil
    for token in string.gmatch(tostring(query or ""), "[^,]+") do
        local cleaned = string.gsub(token, "^%s+", "")
        cleaned = string.gsub(cleaned, "%s+$", "")
        if cleaned ~= "" then
            local results = findTargets(cleaned)
            if results[1] and (not best or results[1].Distance < best.Distance) then
                best = results[1]
            end
        end
    end
    return best
end

local function tpToTarget(target)
    if not target or not target.Part then return false end
    return safeTeleport(target.Part.Position + Vector3.new(0, 3, 0))
end

local function takeTarget(target)
    if not target then return false end
    local object = target.Object
    if object:IsA("Tool") then
        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        if backpack then
            local clone = object:Clone()
            if clone then
                clone.Parent = backpack
                notify("Tool cloned to backpack: " .. object.Name)
                return true
            end
        end
    end
    local prompt = object:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt and triggerPrompt(prompt) then
        return true
    end
    return touchObject(object, getRoot())
end

local function serverhop()
    -- HTTP access is executor-dependent. Fail gracefully when it is unavailable.
    local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
    local httpGet = game.HttpGet
    if type(httpGet) == "function" then
        local ok, response = pcall(function() return game:HttpGet(url) end)
        if ok and type(response) == "string" then
            local decoded, data = pcall(function() return HttpService:JSONDecode(response) end)
            if decoded and type(data) == "table" and type(data.data) == "table" then
                for _, server in ipairs(data.data) do
                    if server.id and server.id ~= game.JobId and (server.playing or 0) < (server.maxPlayers or 0) then
                        local teleported = pcall(function()
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                        end)
                        if teleported then return end
                    end
                end
            end
        end
    end
    local ok = pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    if not ok then notify("Server hop is unavailable in this environment.") end
end

local function setFly(enabled)
    State.Fly = enabled
    local root = getRoot()
    if not enabled or not root then
        if flyVelocity then flyVelocity:Destroy() end
        if flyGyro then flyGyro:Destroy() end
        flyVelocity = nil
        flyGyro = nil
        return
    end
    if flyVelocity then flyVelocity:Destroy() end
    if flyGyro then flyGyro:Destroy() end
    flyVelocity = create("BodyVelocity", {
        Name = "QuiScriptFlyVelocity",
        MaxForce = Vector3.new(math.huge, math.huge, math.huge),
        Velocity = Vector3.zero,
        P = 1250,
    }, root)
    flyGyro = create("BodyGyro", {
        Name = "QuiScriptFlyGyro",
        MaxTorque = Vector3.new(math.huge, math.huge, math.huge),
        P = 1250,
    }, root)
end

local function setNoclip(enabled)
    State.Noclip = enabled
    local character = getCharacter()
    if not enabled then
        for part, original in pairs(collisionStates) do
            if part and part.Parent then
                pcall(function() part.CanCollide = original end)
            end
        end
        collisionStates = {}
        return
    end
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            if collisionStates[part] == nil then
                collisionStates[part] = part.CanCollide
            end
            part.CanCollide = false
        end
    end
end

local function setRideBlock(enabled)
    State.RideBlock = enabled
    if rideBlock then rideBlock:Destroy() rideBlock = nil end
    if not enabled then return end
    rideBlock = create("Part", {
        Name = "QuiScriptRideBlock",
        Size = Vector3.new(5, 1, 5),
        Transparency = 0.35,
        Color = C.Red,
        Material = Enum.Material.Neon,
        CanCollide = true,
        CanTouch = false,
        Anchored = true,
        Parent = Workspace,
    })
end

local function setAirPlatform(enabled)
    State.AirWalk = enabled
    if airPlatform then airPlatform:Destroy() airPlatform = nil end
    if not enabled then return end
    airPlatform = create("Part", {
        Name = "QuiScriptAirPlatform",
        Size = Vector3.new(9, 1, 9),
        Transparency = 1,
        CanCollide = true,
        CanTouch = false,
        Anchored = true,
        Parent = Workspace,
    })
end

local function setHazardWalk(enabled)
    State.HazardWalk = enabled
    if enabled then return end
    for part, original in pairs(hazardStates) do
        if part and part.Parent then
            pcall(function() part.CanTouch = original end)
        end
    end
    hazardStates = {}
end

local function ensureHitbox()
    local root = getRoot()
    if not root then return nil end
    if hitboxPart and hitboxPart.Parent then
        hitboxPart.Size = Vector3.one * State.HitboxSize
        return hitboxPart
    end
    hitboxPart = create("Part", {
        Name = "QuiScriptHitbox",
        Size = Vector3.one * State.HitboxSize,
        Transparency = 1,
        CanCollide = false,
        CanTouch = true,
        CanQuery = false,
        Massless = true,
        Parent = getCharacter(),
    })
    hitboxWeld = create("WeldConstraint", {
        Name = "QuiScriptHitboxWeld",
        Part0 = root,
        Part1 = hitboxPart,
        Parent = hitboxPart,
    })
    hitboxPart.CFrame = root.CFrame
    return hitboxPart
end

local function clearHitbox()
    for _, connection in ipairs(hitboxConnections) do
        connection:Disconnect()
    end
    hitboxConnections = {}
    if hitboxPart then hitboxPart:Destroy() hitboxPart = nil end
    if hitboxWeld then hitboxWeld:Destroy() hitboxWeld = nil end
end

local function setHitbox(enabled)
    State.Hitbox = enabled
    clearHitbox()
    if not enabled then return end
    ensureHitbox()
    local function bindTool(tool)
        if not tool:IsA("Tool") then return end
        local connection = tool.Activated:Connect(function()
            local root = getRoot()
            local targetPlayer = getNearestPlayer(false)
            local targetRoot = targetPlayer and getPlayerRoot(targetPlayer)
            if root and targetRoot and (root.Position - targetRoot.Position).Magnitude < 90 then
                local box = ensureHitbox()
                if box then
                    pcall(function()
                        firetouchinterest(box, targetRoot, 0)
                        task.wait(0.03)
                        firetouchinterest(box, targetRoot, 1)
                    end)
                end
                local handle = tool:FindFirstChild("Handle")
                if handle and handle:IsA("BasePart") then
                    touchObject(handle, targetRoot)
                end
                local direction = (targetRoot.Position - Camera.CFrame.Position).Unit
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = { getCharacter() }
                local hit = Workspace:Raycast(Camera.CFrame.Position, direction * 400, params)
                if hit and box then
                    pcall(function()
                        firetouchinterest(box, hit.Instance, 0)
                        task.wait(0.03)
                        firetouchinterest(box, hit.Instance, 1)
                    end)
                end
            end
        end)
        table.insert(hitboxConnections, connection)
    end
    local character = getCharacter()
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if character then for _, child in ipairs(character:GetChildren()) do bindTool(child) end end
    if backpack then for _, child in ipairs(backpack:GetChildren()) do bindTool(child) end end
end

local quiBackpack = LocalPlayer:WaitForChild("Backpack")
quiBackpack.ChildAdded:Connect(function(child)
    if State.Hitbox and child:IsA("Tool") then
        task.defer(function()
            if State.Hitbox then setHitbox(true) end
        end)
    end
end)
LocalPlayer.CharacterAdded:Connect(function(character)
    character.ChildAdded:Connect(function(child)
        if State.Hitbox and child:IsA("Tool") then
            task.defer(function()
                if State.Hitbox then setHitbox(true) end
            end)
        end
    end)
end)

local function flingNearest()
    local targetPlayer = getNearestPlayer(false)
    local targetRoot = targetPlayer and getPlayerRoot(targetPlayer)
    local root = getRoot()
    if not targetRoot or not root then
        notify("No valid player found to fling.")
        return
    end
    local direction = (targetRoot.Position - root.Position)
    if direction.Magnitude < 0.1 then direction = Camera.CFrame.LookVector end
    direction = direction.Unit
    pcall(function()
        targetRoot.AssemblyLinearVelocity = direction * 520 + Vector3.new(0, 120, 0)
        targetRoot.AssemblyAngularVelocity = Vector3.new(40, 60, 40)
    end)
    notify("Fling attempted on " .. targetPlayer.Name)
end

local function attachToPlayer(player)
    if not player or player == LocalPlayer then
        notify("Choose another player to attach to.")
        return
    end
    attachTargetPlayer = player
    State.Attached = true
    State.AttachTarget = player.Name
    notify("Attached to " .. player.Name .. " • " .. State.AttachMode)
end

local function detach()
    State.Attached = false
    attachTargetPlayer = nil
    State.AttachTarget = ""
    local humanoid = getHumanoid()
    if humanoid then humanoid.Sit = false end
end

local function setFreeCam(enabled)
    State.FreeCam = enabled
    if enabled then
        freeCamCFrame = Camera.CFrame
        freeCamSavedType = Camera.CameraType
        Camera.CameraType = Enum.CameraType.Scriptable
        local look = freeCamCFrame.LookVector
        freeCamPitch = math.asin(math.clamp(look.Y, -1, 1))
        freeCamYaw = math.atan2(-look.X, -look.Z)
        notify("Free Cam: WASD move, Q/E down/up, mouse look. Toggle off to restore.")
    else
        if freeCamSavedType then Camera.CameraType = freeCamSavedType end
        if freeCamCFrame then Camera.CFrame = freeCamCFrame end
    end
end

local function setCameraLock(enabled)
    State.CameraLock = enabled
    if enabled then
        local target = getNearestPlayer(false)
        if not target then notify("No player found for camera lock.") end
    end
end

local function sanitizeChat(text)
    text = tostring(text or "")
    text = string.gsub(text, "https?://%S+", "[link]")
    text = string.gsub(text, "@[%w_]+", "[user]")
    text = string.gsub(text, "#", "")
    text = string.gsub(text, "(%a)%1%1%1+", "%1%1")
    text = string.gsub(text, "%s+", " ")
    text = string.gsub(text, "^%s+", "")
    text = string.gsub(text, "%s+$", "")
    if #text > 180 then text = string.sub(text, 1, 180) end
    return text
end

local function sendChat(text)
    local message = State.SafeChat and sanitizeChat(text) or tostring(text or "")
    if message == "" then return end
    local remote = findRemote({ "saymessagerequest", "chatmessage", "sendchat" })
    if remote then
        if callRemote(remote, message, false) then
            notify("Chat sent.")
        else
            notify("Chat remote rejected the message.")
        end
    else
        notify("Chat service not detected in this game.")
    end
end

local function grabPremiumTools()
    local keywords = { "premium", "gamepass", "vip", "legendary", "mythic", "exclusive", "paid" }
    local found = nil
    for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
        if object:IsA("Tool") and hasKeyword(object.Name, keywords) then
            found = object
            break
        end
    end
    if not found then
        for _, object in ipairs(Workspace:GetDescendants()) do
            if object:IsA("Tool") and hasKeyword(object.Name, keywords) then
                found = object
                break
            end
        end
    end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not backpack then return end
    if found then
        local clone = found:Clone()
        clone.Parent = backpack
        equipTool(clone)
        notify("Premium tool cloned: " .. found.Name)
        return
    end
    local fake = create("Tool", {
        Name = "QuiScript Premium Tool",
        ToolTip = "QuiScript local premium tool",
        RequiresHandle = true,
        CanBeDropped = false,
    }, backpack)
    local handle = create("Part", {
        Name = "Handle",
        Size = Vector3.new(1.2, 4.5, 1.2),
        Transparency = 0.15,
        Material = Enum.Material.Neon,
        Color = C.Red,
        CanCollide = false,
    }, fake)
    equipTool(fake)
    notify("Fake premium tool created locally. Server/player visibility is not guaranteed.", 5)
end

-- ESP creation and update.
local function createSkeleton(model, object)
    local joints = {
        "Head", "UpperTorso", "LowerTorso", "Torso",
        "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
    }
    local parts = {}
    for _, jointName in ipairs(joints) do
        local part = model:FindFirstChild(jointName, true)
        if part and part:IsA("BasePart") then
            parts[jointName] = part
            local attachment = create("Attachment", {
                Name = "QuiScriptSkeletonAttachment",
            }, part)
        end
    end
    local pairsToConnect = {
        { "Head", "UpperTorso" }, { "Head", "Torso" },
        { "UpperTorso", "LowerTorso" },
        { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
        { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
        { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
        { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
        { "Torso", "LeftUpperArm" }, { "Torso", "RightUpperArm" },
        { "Torso", "LeftUpperLeg" }, { "Torso", "RightUpperLeg" },
    }
    for _, pair in ipairs(pairsToConnect) do
        local partA = parts[pair[1]]
        local partB = parts[pair[2]]
        if partA and partB then
            local beam = create("Beam", {
                Name = "QuiScriptSkeletonBeam",
                Attachment0 = partA:FindFirstChild("QuiScriptSkeletonAttachment"),
                Attachment1 = partB:FindFirstChild("QuiScriptSkeletonAttachment"),
                FaceCamera = true,
                LightEmission = 1,
                LightInfluence = 0,
                Width0 = 0.08,
                Width1 = 0.08,
                Color = ColorSequence.new(C.Red),
                Transparency = NumberSequence.new(0.1),
                Parent = model,
            })
            table.insert(object.Skeleton, beam)
        end
    end
end

local function createESP(model, category)
    if espObjects[model] then return espObjects[model] end
    local part = getModelPart(model)
    if not part then return nil end
    local color = categoryColor(category)
    local highlightAdornee = model:IsA("Model") and model or part
    local highlight = create("Highlight", {
        Name = "QuiScriptHighlight_" .. category,
        Adornee = highlightAdornee,
        FillColor = color,
        OutlineColor = color,
        FillTransparency = 0.72,
        OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, model)
    local billboard = create("BillboardGui", {
        Name = "QuiScriptBillboard_" .. category,
        Adornee = part,
        Size = UDim2.fromOffset(190, 40),
        StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0),
        AlwaysOnTop = true,
        LightInfluence = 0,
        MaxDistance = 1200,
    }, model)
    local nameLabel = create("TextLabel", {
        Size = UDim2.new(1, 0, 0.56, 0),
        BackgroundTransparency = 1,
        Text = getDisplayName(model),
        TextColor3 = Color3.new(1, 1, 1),
        TextStrokeColor3 = Color3.new(0, 0, 0),
        TextStrokeTransparency = 0.25,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextWrapped = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 5,
    }, billboard)
    local distanceLabel = create("TextLabel", {
        Size = UDim2.new(1, 0, 0.42, 0),
        Position = UDim2.new(0, 0.56, 0),
        BackgroundTransparency = 1,
        Text = "0m",
        TextColor3 = color,
        TextStrokeColor3 = Color3.new(0, 0, 0),
        TextStrokeTransparency = 0.25,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        ZIndex = 5,
    }, billboard)
    local object = {
        Root = model,
        Category = category,
        Highlight = highlight,
        Billboard = billboard,
        NameLabel = nameLabel,
        DistanceLabel = distanceLabel,
        Skeleton = {},
    }
    espObjects[model] = object
    return object
end

local function removeESP(model)
    local object = espObjects[model]
    if not object then return end
    if object.Highlight then object.Highlight:Destroy() end
    if object.Billboard then object.Billboard:Destroy() end
    for _, beam in ipairs(object.Skeleton) do
        if beam then beam:Destroy() end
    end
    for _, descendant in ipairs(model:GetDescendants()) do
        if descendant.Name == "QuiScriptSkeletonAttachment" then descendant:Destroy() end
    end
    espObjects[model] = nil
end

local function categoryEnabled(category)
    return State.ESP[category] == true
end

local function updateESP()
    local root = getRoot()
    local origin = root and root.Position or Vector3.zero
    local candidates = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then table.insert(candidates, player.Character) end
    end
    for _, tagged in ipairs(CollectionService:GetAllTags()) do
        for _, model in ipairs(CollectionService:GetTagged(tagged)) do
            if model:IsA("Model") then table.insert(candidates, model) end
        end
    end
    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Model") or object:IsA("Tool") then
            table.insert(candidates, object)
        end
    end
    local seen = {}
    for _, model in ipairs(candidates) do
        if model and model.Parent and not seen[model] then
            seen[model] = true
            local category = classifyModel(model)
            if category and categoryEnabled(category) then
                local object = createESP(model, category)
                if object and root then
                    local part = getModelPart(model)
                    if part then
                        local distance = math.floor((part.Position - origin).Magnitude)
                        object.DistanceLabel.Text = tostring(distance) .. "m"
                        object.NameLabel.Text = getDisplayName(model)
                    end
                    if State.ESP.Skeleton and (category == "Players" or category == "Monsters" or category == "NPCs") and #object.Skeleton == 0 then
                        createSkeleton(model, object)
                    elseif not State.ESP.Skeleton and #object.Skeleton > 0 then
                        for _, beam in ipairs(object.Skeleton) do beam:Destroy() end
                        object.Skeleton = {}
                        for _, descendant in ipairs(model:GetDescendants()) do
                            if descendant.Name == "QuiScriptSkeletonAttachment" then descendant:Destroy() end
                        end
                    end
                end
            elseif espObjects[model] then
                removeESP(model)
            end
        end
    end
    for model in pairs(espObjects) do
        if not model or not model.Parent or not seen[model] then
            removeESP(model)
        end
    end
end

-- Auto actions.
local function doLoot()
    local root = getRoot()
    if not root then return end
    for _, object in ipairs(Workspace:GetDescendants()) do
        local prompt = object:IsA("ProximityPrompt") and object or nil
        local part = object:IsA("BasePart") and object or nil
        local model = object:IsA("Model") and object or nil
        if prompt or part or model then
            local name = string.lower(object.Name)
            local isLoot = hasKeyword(name, { "loot", "drop", "chest", "treasure", "crate", "pickup", "orb", "coin", "gem", "item", "key", "card", "artifact", "relic", "potion", "tool", "sword", "gun", "knife" })
            if isLoot then
                local targetPart = prompt and prompt.Parent or part or (model and getModelPart(model))
                if targetPart and targetPart:IsA("BasePart") and (root.Position - targetPart.Position).Magnitude <= State.AutoLootRadius then
                    if prompt then triggerPrompt(prompt) else touchObject(object, root) end
                end
            end
        end
    end
end

local function doMine()
    local root = getRoot()
    if not root then return end
    local tool = findTool({ "pickaxe", "pick", "mine", "drill" })
    if not tool then return end
    equipTool(tool)
    local target = nearestTarget(State.MineTarget)
    if not target then return end
    if (root.Position - target.Part.Position).Magnitude > 14 then
        safeTeleport(target.Part.Position + Vector3.new(0, 3, 3))
    end
    local prompt = target.Object:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then triggerPrompt(prompt) else
        pcall(function() tool:Activate() end)
        touchObject(tool:FindFirstChild("Handle"), target.Part)
    end
end

local function doChop()
    local root = getRoot()
    if not root then return end
    local tool = findTool({ "axe", "chop", "saw", "hatchet" })
    if not tool then return end
    equipTool(tool)
    local target = nearestTarget(State.ChopTarget)
    if not target then return end
    if (root.Position - target.Part.Position).Magnitude > 14 then
        safeTeleport(target.Part.Position + Vector3.new(0, 3, 3))
    end
    local prompt = target.Object:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then triggerPrompt(prompt) else
        pcall(function() tool:Activate() end)
        touchObject(tool:FindFirstChild("Handle"), target.Part)
    end
end

local function doAutoShoot(targetCategory)
    local root = getRoot()
    if not root then return end
    local targetPlayer = nil
    local targetRoot = nil
    local bestDistance = math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if targetCategory == "Murderer" then
            local model = player.Character
            if model and classifyModel(model) ~= "Murderer" and not hasKeyword(model.Name, { "murderer", "killer" }) then
                continue
            end
        elseif targetCategory == "NotTeam" then
            if LocalPlayer.Team and player.Team == LocalPlayer.Team then continue end
        end
        local playerRoot = getPlayerRoot(player)
        if playerRoot then
            local distance = (root.Position - playerRoot.Position).Magnitude
            if distance < bestDistance then
                targetPlayer = player
                targetRoot = playerRoot
                bestDistance = distance
            end
        end
    end
    if not targetRoot then return end
    local tool = findTool({ "gun", "rifle", "sniper", "pistol", "sword", "knife", "blade", "bow", "crossbow" })
    if not tool then return end
    equipTool(tool)
    local direction = (targetRoot.Position - Camera.CFrame.Position).Unit
    Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, Camera.CFrame.Position + direction)
    pcall(function() tool:Activate() end)
    if State.Hitbox then
        local box = ensureHitbox()
        if box then touchObject(box, targetRoot) end
    end
end

local function doGrab()
    local target = getNearestPlayer(false)
    if target then callRemote(grabRemote, target) end
end

local function doPickUp()
    local target = getNearestPlayer(false)
    if target then callRemote(pickupRemote, target) end
end

local function doHeal(targetPlayer)
    if targetPlayer then callRemote(healRemote, targetPlayer) end
end

-- Main update loops.
RunService.RenderStepped:Connect(function(deltaTime)
    local character = getCharacter()
    local humanoid = getHumanoid()
    local root = getRoot()

    if humanoid and character then
        if State.Speed then
            if originalWalkSpeed == nil then originalWalkSpeed = humanoid.WalkSpeed end
            humanoid.WalkSpeed = State.SpeedValue
        elseif originalWalkSpeed ~= nil then
            humanoid.WalkSpeed = originalWalkSpeed
            originalWalkSpeed = nil
        end

        if State.Jump then
            if originalJumpPower == nil then originalJumpPower = humanoid.JumpPower end
            if originalJumpHeight == nil then originalJumpHeight = humanoid.JumpHeight end
            if originalUseJumpPower == nil then originalUseJumpPower = humanoid.UseJumpPower end
            humanoid.UseJumpPower = true
            humanoid.JumpPower = State.JumpValue
        elseif originalJumpPower ~= nil then
            humanoid.JumpPower = originalJumpPower
            humanoid.JumpHeight = originalJumpHeight
            humanoid.UseJumpPower = originalUseJumpPower
            originalJumpPower = nil
            originalJumpHeight = nil
            originalUseJumpPower = nil
        end

        if State.Noclip then
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    if collisionStates[part] == nil then collisionStates[part] = part.CanCollide end
                    part.CanCollide = false
                end
            end
        end

        if State.SlowFall and root then
            local velocity = root.AssemblyLinearVelocity
            if velocity.Y < -18 then
                root.AssemblyLinearVelocity = Vector3.new(velocity.X, -18, velocity.Z)
            end
        end

        if State.AntiFling and root then
            local velocity = root.AssemblyLinearVelocity
            if velocity.Magnitude > 180 then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end

        if State.Fly and root and flyVelocity and flyGyro then
            local camLook = Camera.CFrame.LookVector
            local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
            if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
            local flatRight = Vector3.new(flatLook.Z, 0, -flatLook.X)
            local direction = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction = direction + flatLook end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction = direction - flatLook end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction = direction + flatRight end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction = direction - flatRight end
            local vertical = 0
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical = vertical + 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) then vertical = vertical - 1 end
            if direction.Magnitude > 0 then direction = direction.Unit end
            flyVelocity.Velocity = direction * State.FlySpeed + Vector3.new(0, vertical * State.FlySpeed, 0)
            flyGyro.CFrame = CFrame.new(Vector3.zero, camLook)
        end

        if State.AirWalk and root and airPlatform then
            airPlatform.CFrame = CFrame.new(root.Position - Vector3.new(0, 3.4, 0))
            airPlatform.Size = Vector3.new(9, 1, 9)
        end

        if State.RideBlock and root and rideBlock then
            rideBlock.CFrame = root.CFrame * CFrame.new(0, -3.1, 0)
        end

        if State.HazardWalk and root then
            local now = os.clock()
            if now - lastHazardClear > 0.2 then
                lastHazardClear = now
                local params = OverlapParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = { character }
                local parts = Workspace:GetPartBoundsInBox(root.CFrame, Vector3.new(10, 10, 10), params)
                for _, part in ipairs(parts) do
                    local material = string.lower(tostring(part.Material))
                    local name = string.lower(part.Name)
                    if hasKeyword(name, { "lava", "fire", "water", "void", "kill", "hazard" }) or hasKeyword(material, { "lava", "water" }) then
                        if hazardStates[part] == nil then hazardStates[part] = part.CanTouch end
                        part.CanTouch = false
                        part.CanCollide = true
                    end
                end
            end
        end

        if State.Attached and attachTargetPlayer and root then
            local targetRoot = getPlayerRoot(attachTargetPlayer)
            local targetHumanoid = attachTargetPlayer.Character and attachTargetPlayer.Character:FindFirstChildOfClass("Humanoid")
            if targetRoot then
                local offsets = {
                    ["Head Side"] = CFrame.new(2.2, 2.1, 0),
                    ["Back"] = CFrame.new(0, 1.1, -1.6),
                    ["Feet"] = CFrame.new(0, -2.7, 0),
                    ["Stick Feet"] = CFrame.new(0, -2.7, 0),
                }
                local offset = offsets[State.AttachMode] or offsets["Head Side"]
                root.CFrame = targetRoot.CFrame * offset
                root.AssemblyAngularVelocity = Vector3.zero
                humanoid.Sit = true
                if State.AttachMode == "Stick Feet" and targetHumanoid then
                    local state = targetHumanoid:GetState()
                    if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
                        root.AssemblyLinearVelocity = Vector3.zero
                    end
                end
            else
                detach()
            end
        end
    end

    if Camera then
        Camera.FieldOfView = State.POVFOV
        if State.CameraLock and root then
            local target = getNearestPlayer(false)
            local targetRoot = target and getPlayerRoot(target)
            if targetRoot then
                local desired = CFrame.lookAt(Camera.CFrame.Position, targetRoot.Position)
                Camera.CFrame = Camera.CFrame:Lerp(desired, math.clamp(State.CameraSmoothness, 0.01, 1))
            end
        end
        if State.FreeCam then
            local speed = State.FreeCamSpeed * deltaTime
            local look = freeCamCFrame.LookVector
            local right = freeCamCFrame.RightVector
            local movement = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then movement = movement + look end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then movement = movement - look end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then movement = movement + right end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then movement = movement - right end
            if UserInputService:IsKeyDown(Enum.KeyCode.E) then movement = movement + Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.Q) then movement = movement - Vector3.yAxis end
            if movement.Magnitude > 0 then movement = movement.Unit * speed end
            freeCamCFrame = freeCamCFrame + movement
            local pitchCFrame = CFrame.Angles(freeCamPitch, 0, 0)
            local yawCFrame = CFrame.Angles(0, freeCamYaw, 0)
            freeCamCFrame = CFrame.new(freeCamCFrame.Position) * yawCFrame * pitchCFrame
            Camera.CFrame = freeCamCFrame
        end
    end

    if fovCircle then
        fovCircle.Visible = State.FOVCircle and mainWindow.Visible
        fovCircle.Size = UDim2.fromOffset(State.POVFOV, State.POVFOV)
    end
end)

UserInputService.InputChanged:Connect(function(input, gameProcessed)
    if State.FreeCam and input.UserInputType == Enum.UserInputType.MouseMovement and not gameProcessed then
        freeCamYaw = freeCamYaw - input.Delta.X * 0.003
        freeCamPitch = math.clamp(freeCamPitch - input.Delta.Y * 0.003, -math.rad(85), math.rad(85))
    end
end)

UserInputService.JumpRequest:Connect(function()
    if State.InfiniteJump then
        local humanoid = getHumanoid()
        if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if State.Scanner then
            local ray = Camera:ViewportPointToRay(input.Position.X, input.Position.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { getCharacter() }
            local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1200, params)
            if hit then
                local model = modelFromInstance(hit.Instance)
                if model then
                    local category = classifyModel(model)
                    local text = getDisplayName(model)
                    if category and category ~= "Items" then text = text .. "  •  " .. category end
                    notify(text, 4)
                    if scannerResultLabel then scannerResultLabel.Text = text end
                end
            end
        elseif State.ClickTP then
            local ray = Camera:ViewportPointToRay(input.Position.X, input.Position.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { getCharacter() }
            local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1500, params)
            if hit then safeTeleport(hit.Position + Vector3.new(0, 3, 0)) end
        end
    end
end)

task.spawn(function()
    while true do
        if State.AutoLoot or State.AutoFarm then doLoot() end
        task.wait(0.45)
    end
end)

task.spawn(function()
    while true do
        if State.AutoMine or State.AutoFarm then doMine() end
        task.wait(0.8)
    end
end)

task.spawn(function()
    while true do
        if State.AutoChop or State.AutoFarm then doChop() end
        task.wait(0.8)
    end
end)

task.spawn(function()
    while true do
        if State.AutoShootMurderer then doAutoShoot("Murderer") end
        if State.AutoShootNotTeam then doAutoShoot("NotTeam") end
        task.wait(0.25)
    end
end)

task.spawn(function()
    while true do
        if State.AutoGrab then doGrab() end
        if State.AutoPickUp then doPickUp() end
        if State.AutoHealSelf then doHeal(LocalPlayer) end
        if State.AutoHealOther then doHeal(getNearestPlayer(false)) end
        task.wait(1)
    end
end)

task.spawn(function()
    while true do
        if State.AutoFastClick then
            if mouse1click then
                pcall(function() mouse1click() end)
            elseif mouse1press and mouse1release then
                pcall(function() mouse1press() task.wait(0.015) mouse1release() end)
            end
            task.wait(1 / math.max(1, State.FastClickCPS))
        else
            task.wait(0.1)
        end
    end
end)

task.spawn(function()
    while true do
        updateESP()
        task.wait(0.5)
    end
end)

-- Game detection.
local function detectGame()
    local success, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
    if success and info then
        gameInfo.Name = info.Name or "Unknown"
    else
        gameInfo.Name = "Universal / Unknown"
    end
    local names = {}
    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Model") or object:IsA("Tool") then
            table.insert(names, string.lower(object.Name))
        end
    end
    local allNames = table.concat(names, " ")
    if hasKeyword(allNames, { "murderer", "sheriff", "murdermystery" }) then
        gameInfo.Genre = "Murder Mystery"
        table.insert(gameInfo.Detected, "Murderer/Sheriff")
    end
    if hasKeyword(allNames, { "impostor", "imposter", "crewmate", "emergency" }) then
        gameInfo.Genre = "Impostor / Social"
        table.insert(gameInfo.Detected, "Imposter")
    end
    if hasKeyword(allNames, { "fruit", "bloxfruit", "devilfruit" }) then
        gameInfo.Genre = "Fruit / Anime"
        table.insert(gameInfo.Detected, "Fruits")
    end
    if hasKeyword(allNames, { "ore", "mining", "pickaxe", "coal", "stone" }) then
        table.insert(gameInfo.Detected, "Mining")
    end
    if hasKeyword(allNames, { "tree", "axe", "chop", "wood" }) then
        table.insert(gameInfo.Detected, "Chopping")
    end
    if #gameInfo.Detected == 0 then
        gameInfo.Detected = { "Universal" }
    end
end
detectGame()

-- ===== Pages and controls =====

-- HOME
do
    local page = pages.Home
    addNote(page, "Welcome!  QuiScript by D.Quirante", 58)
    addHeader(page, "Info")
    addNote(page, "Game: " .. gameInfo.Name .. "\nGenre: " .. gameInfo.Genre .. "  •  Detected: " .. table.concat(gameInfo.Detected, ", ") .. "\nPlace Id: " .. tostring(game.PlaceId) .. "  •  Job Id: " .. tostring(game.JobId), 82)
    addHeader(page, "Quick Actions")
    addButton(page, "Turn Everything Off", function() end)
    addButton(page, "Rejoin Server", function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    addButton(page, "Respawn Character", function() LocalPlayer:LoadCharacter() end)
    addButton(page, "Serverhop", serverhop)
    addNote(page, "Q toggles the window. The red Q icon is draggable. Delete is the panic key. Features are best-effort and may require game-specific adapter mapping.", 64)
end

-- PLAYER
do
    local page = pages.Player
    addHeader(page, "Movement")
    addToggle(page, "Speed", State.Speed, function(v) State.Speed = v end)
    addSlider(page, "Speed Value", State.SpeedValue, 16, 250, function(v) State.SpeedValue = v end)
    addToggle(page, "Jump Power", State.Jump, function(v) State.Jump = v end)
    addSlider(page, "Jump Value", State.JumpValue, 50, 300, function(v) State.JumpValue = v end)
    addToggle(page, "Infinite Jump", State.InfiniteJump, function(v) State.InfiniteJump = v end)
    addToggle(page, "Noclip", State.Noclip, setNoclip)
    addToggle(page, "Fly", State.Fly, setFly)
    addSlider(page, "Fly Speed", State.FlySpeed, 20, 200, function(v) State.FlySpeed = v end)
    addToggle(page, "Slow Fall", State.SlowFall, function(v) State.SlowFall = v end)
    addToggle(page, "Walk On Air / Void", State.AirWalk, setAirPlatform)
    addToggle(page, "Walk On Lava / Fire / Water", State.HazardWalk, setHazardWalk)
    addToggle(page, "Ride On Block", State.RideBlock, setRideBlock)

    addHeader(page, "Teleport")
    addButton(page, "Set TP Point", function()
        local root = getRoot()
        if root then savedTP = root.CFrame notify("TP point saved.") end
    end)
    addButton(page, "TP To Saved Point", function()
        if savedTP then safeTeleport(savedTP) else notify("No TP point saved.") end
    end)
    addToggle(page, "Click TP Tool", State.ClickTP, function(v) State.ClickTP = v end)
    local tpPlayerBox = addTextbox(page, "TP To Player", "Enter player name", "")
    addButton(page, "TP To Named Player", function()
        local name = tpPlayerBox.Text
        for _, player in ipairs(Players:GetPlayers()) do
            if string.lower(player.Name) == string.lower(name) or string.lower(player.DisplayName) == string.lower(name) then
                local root = getPlayerRoot(player)
                if root then safeTeleport(root.Position + Vector3.new(0, 2, 3)) notify("Teleported to " .. player.Name) end
                return
            end
        end
        notify("Player not found.")
    end)
    addButton(page, "TP To Nearest Player", function()
        local player = getNearestPlayer(false)
        local root = player and getPlayerRoot(player)
        if root then safeTeleport(root.Position + Vector3.new(0, 2, 3)) notify("Teleported to " .. player.Name) end
    end)
    addButton(page, "Fling Nearest Player", flingNearest)

    addHeader(page, "Attach / Troll")
    local attachBox = addTextbox(page, "Attach Target Player", "Enter player name", "")
    local attachDropdown = addDropdown(page, "Attach Mode", { "Head Side", "Back", "Feet", "Stick Feet" }, State.AttachMode, function(v) State.AttachMode = v end)
    addButton(page, "Attach To Player", function()
        local name = attachBox.Text
        for _, player in ipairs(Players:GetPlayers()) do
            if string.lower(player.Name) == string.lower(name) or string.lower(player.DisplayName) == string.lower(name) then
                attachToPlayer(player)
                return
            end
        end
        notify("Player not found.")
    end)
    addButton(page, "Detach", detach)

    addHeader(page, "Automation")
    addToggle(page, "Auto Loot Everything", State.AutoLoot, function(v) State.AutoLoot = v end)
    addSlider(page, "Auto Loot Radius", State.AutoLootRadius, 10, 150, function(v) State.AutoLootRadius = v end)
    addToggle(page, "Auto Farm", State.AutoFarm, function(v) State.AutoFarm = v end)
    addToggle(page, "Auto Mine", State.AutoMine, function(v) State.AutoMine = v end)
    local mineBox = addTextbox(page, "Mine Targets", "stone, coal, iron, gold, diamond, crystal", State.MineTarget)
    mineBox.FocusLost:Connect(function()
        if mineBox.Text ~= "" then State.MineTarget = mineBox.Text end
    end)
    addToggle(page, "Auto Chop Trees", State.AutoChop, function(v) State.AutoChop = v end)
    local chopBox = addTextbox(page, "Chop Targets", "tree, trunk, wood", State.ChopTarget)
    chopBox.FocusLost:Connect(function()
        if chopBox.Text ~= "" then State.ChopTarget = chopBox.Text end
    end)
    addToggle(page, "Auto Fast Click", State.AutoFastClick, function(v) State.AutoFastClick = v end)
    addSlider(page, "Fast Click CPS", State.FastClickCPS, 1, 40, function(v) State.FastClickCPS = v end)
    addToggle(page, "Auto Grab Player", State.AutoGrab, function(v) State.AutoGrab = v end)
    addToggle(page, "Auto Pick Up Player", State.AutoPickUp, function(v) State.AutoPickUp = v end)
    addToggle(page, "Auto Heal Self", State.AutoHealSelf, function(v) State.AutoHealSelf = v end)
    addToggle(page, "Auto Heal Other Player", State.AutoHealOther, function(v) State.AutoHealOther = v end)
end

-- COMBAT
do
    local page = pages.Combat
    addHeader(page, "Combat")
    addToggle(page, "Anti Fling", State.AntiFling, function(v) State.AntiFling = v end)
    addButton(page, "Fling Player Without Self", flingNearest)
    addToggle(page, "Hitbox Fuse + Hit Expander", State.Hitbox, setHitbox)
    addSlider(page, "Hitbox Size", State.HitboxSize, 4, 30, function(v)
        State.HitboxSize = v
        if hitboxPart then hitboxPart.Size = Vector3.one * v end
    end)
    addToggle(page, "Auto Shoot Murderer", State.AutoShootMurderer, function(v) State.AutoShootMurderer = v end)
    addToggle(page, "Auto Shoot Not In Team", State.AutoShootNotTeam, function(v) State.AutoShootNotTeam = v end)
    addButton(page, "Grab Premium Tools", grabPremiumTools)
    addNote(page, "Hitbox, fling, premium-tool, and auto-shoot behavior depends on the game's client/server architecture. Client-created objects are not guaranteed to replicate to other players.", 68)

    addHeader(page, "Safe Chat")
    addToggle(page, "Safe Chat Filter", State.SafeChat, function(v) State.SafeChat = v end)
    local chatBox = addTextbox(page, "QuiScript Chat", "Type a message", "")
    addButton(page, "Send Filtered Chat", function() sendChat(chatBox.Text) end)
    addNote(page, "Safe Chat strips links, mentions, hashtags, and repeated characters. It cannot guarantee protection from server moderation.", 52)
end

-- VISUAL
do
    local page = pages.Visual
    addHeader(page, "ESP • Name + Distance Only")
    addToggle(page, "Players", State.ESP.Players, function(v) State.ESP.Players = v end)
    addToggle(page, "Items", State.ESP.Items, function(v) State.ESP.Items = v end)
    addToggle(page, "Monsters", State.ESP.Monsters, function(v) State.ESP.Monsters = v end)
    addToggle(page, "NPCs", State.ESP.NPCs, function(v) State.ESP.NPCs = v end)
    addToggle(page, "Anomalies", State.ESP.Anomalies, function(v) State.ESP.Anomalies = v end)
    addToggle(page, "Murderer", State.ESP.Murderer, function(v) State.ESP.Murderer = v end)
    addToggle(page, "Sheriffs", State.ESP.Sheriff, function(v) State.ESP.Sheriff = v end)
    addToggle(page, "Shape Shifter", State.ESP.ShapeShifter, function(v) State.ESP.ShapeShifter = v end)
    addToggle(page, "Imposter", State.ESP.Imposter, function(v) State.ESP.Imposter = v end)
    addToggle(page, "Fruits", State.ESP.Fruits, function(v) State.ESP.Fruits = v end)
    addToggle(page, "Skeleton", State.ESP.Skeleton, function(v) State.ESP.Skeleton = v end)
    addToggle(page, "Tap Scanner", State.Scanner, function(v)
        State.Scanner = v
        if scannerResultLabel then scannerResultLabel.Text = v and "Tap a player, item, NPC, or monster..." or "Scanner off" end
    end)
    addNote(page, "Scanner shows only the name for items. Players, NPCs, monsters, anomalies, murderers, sheriffs, shape shifters, and imposters show name + identified type.", 62)

    addHeader(page, "Camera")
    addToggle(page, "Force First Person", State.ForceFirstPerson, function(v)
        State.ForceFirstPerson = v
        if v then LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson else LocalPlayer.CameraMode = Enum.CameraMode.Classic end
    end)
    addToggle(page, "Force Third Person", State.ForceThirdPerson, function(v)
        State.ForceThirdPerson = v
        if v then LocalPlayer.CameraMode = Enum.CameraMode.Classic LocalPlayer.CameraMinZoomDistance = 8 else LocalPlayer.CameraMinZoomDistance = 0.5 end
    end)
    addSlider(page, "POV / FOV", State.POVFOV, 40, 120, function(v) State.POVFOV = v end)
    addToggle(page, "Camera Lock Closest Player", State.CameraLock, setCameraLock)
    addToggle(page, "FOV Circle", State.FOVCircle, function(v) State.FOVCircle = v end)
    addSlider(page, "Camera Smoothness", math.floor(State.CameraSmoothness * 100), 1, 100, function(v) State.CameraSmoothness = v / 100 end)
    addToggle(page, "Free Cam", State.FreeCam, setFreeCam)
    addSlider(page, "Free Cam Speed", State.FreeCamSpeed, 15, 150, function(v) State.FreeCamSpeed = v end)
end

-- SETTINGS
do
    local page = pages.Settings
    addHeader(page, "General")
    addNote(page, "QuiScript by D.Quirante\nVersion " .. CONFIG.Version .. "  •  Game Id = " .. tostring(CONFIG.GameId) .. "\nUniversal mode uses deep workspace/service detection and safe fallbacks.", 76)
    addButton(page, "Turn Everything Off", function() end)
    addButton(page, "Rejoin", function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    addButton(page, "Serverhop", serverhop)
    addButton(page, "Respawn", function() LocalPlayer:LoadCharacter() end)
    addButton(page, "Reset Camera", function()
        Camera.CameraType = Enum.CameraType.Custom
        LocalPlayer.CameraMode = Enum.CameraMode.Classic
        State.POVFOV = 70
        State.CameraLock = false
        State.FreeCam = false
    end)
    addNote(page, "Panic key: Delete\nWindow key: Q\nIf a feature does not work, the game likely uses custom remotes, tools, or replication rules.", 58)
end

-- MORE
do
    local page = pages.More
    addHeader(page, "Scanner")
    scannerResultLabel = addNote(page, "Scanner off", 46)
    addToggle(page, "Enable Tap Scanner", State.Scanner, function(v)
        State.Scanner = v
        scannerResultLabel.Text = v and "Tap a player, item, NPC, or monster..." or "Scanner off"
    end)

    addHeader(page, "TP / Item Chat Table")
    local commandBox = addTextbox(page, "Box, Treasure, Item, or Chat Command", "Example: chest  |  tp chest  |  chat hello", "")
    addButton(page, "Find & TP", function()
        local query = commandBox.Text
        if string.sub(string.lower(query), 1, 3) == "tp " then query = string.sub(query, 4) end
        local target = nearestTarget(query)
        if target then tpToTarget(target) notify("Teleported to " .. target.Object.Name) else notify("Target not found.") end
    end)
    addButton(page, "Take Target", function()
        local query = commandBox.Text
        if string.sub(string.lower(query), 1, 3) == "tp " then query = string.sub(query, 4) end
        local target = nearestTarget(query)
        if target and takeTarget(target) then notify("Take attempted: " .. target.Object.Name) else notify("Take failed or target not found.") end
    end)
    addButton(page, "Send As Chat", function()
        local text = commandBox.Text
        if string.sub(string.lower(text), 1, 5) == "chat " then text = string.sub(text, 6) end
        sendChat(text)
    end)

    addHeader(page, "Tools / Utility")
    addButton(page, "Grab Premium Tools", grabPremiumTools)
    addToggle(page, "Ride On Block", State.RideBlock, setRideBlock)
    addToggle(page, "Walk On Air / Void", State.AirWalk, setAirPlatform)
    addToggle(page, "Walk On Lava / Fire / Water", State.HazardWalk, setHazardWalk)
    addToggle(page, "Auto Grab Player", State.AutoGrab, function(v) State.AutoGrab = v end)
    addToggle(page, "Auto Pick Up Player", State.AutoPickUp, function(v) State.AutoPickUp = v end)
    addToggle(page, "Auto Heal Self", State.AutoHealSelf, function(v) State.AutoHealSelf = v end)
    addToggle(page, "Auto Heal Other", State.AutoHealOther, function(v) State.AutoHealOther = v end)
    addNote(page, "Deep detection: ReplicatedStorage remotes, Workspace models, Humanoids, Tools, CollectionService tags, MarketplaceService game info, and team data are used when available.", 62)
end

-- Replace placeholder Turn Everything Off buttons with the real panic function.
local function disableAll()
    for _, toggle in ipairs(allToggles) do
        pcall(toggle.Set, false)
    end
    State.Speed = false
    State.Jump = false
    State.InfiniteJump = false
    State.ClickTP = false
    State.AntiFling = false
    State.Noclip = false
    State.Fly = false
    State.SlowFall = false
    State.AirWalk = false
    State.HazardWalk = false
    State.RideBlock = false
    State.AutoLoot = false
    State.AutoFarm = false
    State.AutoShootMurderer = false
    State.AutoShootNotTeam = false
    State.AutoMine = false
    State.AutoChop = false
    State.AutoFastClick = false
    State.SafeChat = false
    State.Scanner = false
    State.Hitbox = false
    State.AutoGrab = false
    State.AutoPickUp = false
    State.AutoHealSelf = false
    State.AutoHealOther = false
    State.ForceFirstPerson = false
    State.ForceThirdPerson = false
    State.CameraLock = false
    State.FOVCircle = false
    State.FreeCam = false
    State.POVFOV = 70
    State.Attached = false
    for category in pairs(State.ESP) do State.ESP[category] = false end
    detach()
    setFly(false)
    setNoclip(false)
    setAirPlatform(false)
    setHazardWalk(false)
    setRideBlock(false)
    clearHitbox()
    setFreeCam(false)
    for model in pairs(espObjects) do removeESP(model) end
    LocalPlayer.CameraMode = Enum.CameraMode.Classic
    if Camera then
        Camera.CameraType = Enum.CameraType.Custom
        Camera.FieldOfView = 70
    end
    notify("QuiScript: all features disabled.", 4)
end

for _, page in pairs(pages) do
    for _, descendant in ipairs(page:GetDescendants()) do
        if descendant:IsA("TextButton") and descendant.Text == "Turn Everything Off" then
            descendant.MouseButton1Click:Connect(disableAll)
        end
    end
end
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == CONFIG.PanicKey then
        disableAll()
    end
end)

LocalPlayer.CharacterAdded:Connect(function(character)
    task.wait(0.3)
    Camera = Workspace.CurrentCamera or Camera
    originalWalkSpeed = nil
    originalJumpPower = nil
    originalJumpHeight = nil
    originalUseJumpPower = nil
    if State.Fly then setFly(true) end
    if State.Noclip then setNoclip(true) end
    if State.Hitbox then setHitbox(true) end
end)

openPage("Home")
notify("QuiScript loaded • by D.Quirante", 4)
