-- CompletewordsVip.lua | Word Battle! | tap the Q button to open the menu
if game.PlaceId ~= 83949585701274 then warn("CompleteWord: only for Word Battle!") return end
local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()
local lp = game:GetService("Players").LocalPlayer
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local env = (getgenv and getgenv()) or _G
if env.CW_CONN then env.CW_CONN:Disconnect() end

local UIS = game:GetService("UserInputService")
local common = game:HttpGet("https://raw.githubusercontent.com/dolph/dictionary/master/popular.txt"):lower()
local big -- 370,000 extra words, used when the common ones run out
task.spawn(function()
    local ok, text = pcall(game.HttpGet, game, "https://raw.githubusercontent.com/dwyl/english-words/master/words_alpha.txt")
    if ok then big = text:lower() end
end)

-- words YOU already played: never written again (saved between runs if the executor can)
local FILE = "CompletewordsVip_used.txt"
local mine, mineList = {}, {}
local function remember(w)
    if not mine[w] then
        mine[w] = true
        mineList[#mineList + 1] = w
    end
end
pcall(function() for w in readfile(FILE):gmatch("%a+") do remember(w) end end)
for w in pairs(env.CW_MINE or {}) do remember(w) end
env.CW_MINE = mine

local auto, delay, size = false, 0.15, "Medium"
local ranges = { Short = { 3, 5 }, Medium = { 5, 8 }, Long = { 8, 12 }, Any = { 3, 20 } }
local used, prefix, turn, myTable = {}, nil, 0, nil

local Window = SN:CreateWindow({ Title = "QuiScriptVip.lua", Size = UDim2.fromOffset(380, 280), OnClose = function()
    auto, turn = false, turn + 1
    if env.CW_CONN then env.CW_CONN:Disconnect() end
    if env.CW_Q then env.CW_Q:Destroy() end
end })
local wordTab = Window:CreateTab({ Name = "Words", Icon = "globe" })
local eggTab = Window:CreateTab({ Name = "Eggs", Icon = "gift" })
local status

local function pick()
    local r = ranges[size]
    for _, text in ipairs({ common, big }) do -- common words first
        local good, any = {}, {}
        for w in text:gmatch("%f[%a]" .. prefix .. "%a*") do
            if not mine[w] and not used[w] and #w >= 3 and #w > #prefix and #w <= 20 then
                any[#any + 1] = w
                if #w >= r[1] and #w <= r[2] then good[#good + 1] = w end
            end
        end
        local list = #good > 0 and good or any
        if #list > 0 then return list[math.random(#list)] end
    end
end

local function play()
    turn += 1
    local id = turn
    if not prefix then return end
    local word = pick()
    status:SetText(word and ("Word: " .. word) or ("No word for '" .. prefix .. "'"))
    if not (auto and word) then return end
    task.wait(1 + math.random())
    local hud = lp.PlayerGui:FindFirstChild("MatchHUD")
    local input = hud and hud:FindFirstChild("Input")
    local box = input and input:FindFirstChild("Word", true)
    if id ~= turn or not auto or not box then return end
    box:CaptureFocus()
    task.wait(0.1)
    for i = #prefix, #word do
        if id ~= turn or not auto then return end
        box.Text = word:sub(1, i)
        task.wait(delay * (0.7 + math.random() * 0.6))
    end
    box:ReleaseFocus(true) -- same as pressing Enter
end

env.CW_CONN = remotes:WaitForChild("Game").OnClientEvent:Connect(function(name, p)
    if type(p) ~= "table" then return end
    if name == "TurnStart" then
        if p.u == lp.UserId then
            myTable, prefix = p.t, table.concat(p.letters):lower()
            task.spawn(play)
        elseif p.t == myTable then
            prefix = nil
            turn += 1 -- someone else's turn now, stop typing
        end
    elseif name == "WordOk" then
        local w = tostring(p.word):lower()
        if p.t == myTable then used[w] = true end
        if p.u == lp.UserId then
            myTable, prefix = p.t, nil
            turn += 1
            remember(w)
            pcall(function() writefile(FILE, table.concat(mineList, "\n")) end)
        end
    elseif name == "Strike" and p.u == lp.UserId then
        used[tostring(p.word):lower()] = true -- rejected, try another
        task.delay(0.6, play)
    end
end)

wordTab:CreateToggle({ Name = "Auto write words", Callback = function(on)
    auto = on
    if on then task.spawn(play) end
end })
wordTab:CreateDropdown({ Name = "Word length", Options = { "Short", "Medium", "Long", "Any" }, Default = "Medium",
    Callback = function(v) size = v end })
wordTab:CreateSlider({ Name = "Seconds per letter", Min = 0.05, Max = 0.5, Default = 0.15, Step = 0.05,
    Callback = function(n) delay = n end })
status = wordTab:CreateLabel("Waiting for your turn...")
wordTab:CreateButton({ Name = "Forget my used words", Callback = function()
    table.clear(mine)
    table.clear(mineList)
    pcall(function() writefile(FILE, "") end)
    status:SetText("My used words cleared")
end })

local eggs = { ["Starter Egg - 300 cash"] = "Starter", ["Ruby Egg - 500 cash"] = "Rare",
    ["Sparkle Egg - 1500 cash"] = "Furry", ["Safari Egg - 20 gems"] = "Secret", ["Nebula Egg - 50 gems"] = "Galaxy" }
local egg = "Starter"
eggTab:CreateDropdown({ Name = "Egg", Default = "Starter Egg - 300 cash",
    Options = { "Starter Egg - 300 cash", "Ruby Egg - 500 cash", "Sparkle Egg - 1500 cash",
        "Safari Egg - 20 gems", "Nebula Egg - 50 gems" },
    Callback = function(v) egg = eggs[v] end })
local eggStatus
eggTab:CreateToggle({ Name = "Auto buy egg", Description = "Spends your cash or gems", Callback = function(on, active)
    while active() do
        local sent, ok, info = pcall(function() return remotes.Request:InvokeServer("OpenBlock", egg, 1) end)
        if not active() then break end
        if sent and ok then
            eggStatus:SetText("Bought " .. egg .. " egg")
        else
            local why = { cash = "Not enough cash", keys = "Not enough gems", full = "Pet backpack is full" }
            eggStatus:SetText(why[info] or ("Could not buy: " .. tostring(info or ok)))
        end
        task.wait(4)
    end
end })
eggStatus = eggTab:CreateLabel("Auto buy is off")
-- small draggable Q button
if env.CW_Q then env.CW_Q:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "QuiScriptVipQ", false, 100
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
    gui.Parent = lp.PlayerGui
end
env.CW_Q = gui
local q = Instance.new("TextButton")
q.Text, q.Size, q.Position = "Q", UDim2.fromOffset(42, 42), UDim2.new(0, 12, 0.45, 0)
q.BackgroundColor3, q.TextColor3 = Color3.fromRGB(79, 140, 255), Color3.new(1, 1, 1)
q.Font, q.TextSize = Enum.Font.GothamBlack, 24
q.Parent = gui
Instance.new("UICorner", q).CornerRadius = UDim.new(1, 0)

local drag, from, start, moved = nil, nil, nil, false
q.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        drag, from, start, moved = i, i.Position, q.Position, false
    end
end)
local c1 = UIS.InputChanged:Connect(function(i)
    if not drag or (i ~= drag and i.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
    local d = i.Position - from
    if not moved and Vector2.new(d.X, d.Y).Magnitude < 8 then return end
    moved = true
    q.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
end)
local c2 = UIS.InputEnded:Connect(function(i)
    if i == drag or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end
end)
gui.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
q.Activated:Connect(function()
    if not moved then Window:Toggle() end
end)
Window:Toggle(false)
-- hide the menu library's own open button, so Q is the only one
local lib = gui.Parent:FindFirstChild("ScriptNowUI")
for _, b in ipairs(lib and lib:GetChildren() or {}) do
    if b:IsA("TextButton") and b.Text == "scriptnow" then
        b.Visible = false
        b:GetPropertyChangedSignal("Visible"):Connect(function() b.Visible = false end)
    end
end
SN:Notify({ Title = "QuiScriptVip", Content = "Tap Q to open the menu. All toggles are off.", Duration = 5 })
print("[SN] CompletewordsVip ready")
