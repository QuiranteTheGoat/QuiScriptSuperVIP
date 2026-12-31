-- QuiScript by Quirante (Find The Anomaly)
local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()
local RS = game:GetService("ReplicatedStorage")
local LP = game:GetService("Players").LocalPlayer

local function req(name)
	local m = RS:FindFirstChild(name)
	if not m then return nil end
	local ok, t = pcall(require, m)
	return ok and t or nil
end
local function coinRemote()
	local r = RS:FindFirstChild("Remotes")
	return r and r:FindFirstChild("CoinShop")
end
local function coins() return tonumber(LP:GetAttribute("Coins")) or 0 end

local info = {}
local function walk(t, depth)
	if type(t) ~= "table" or depth > 3 then return end
	if type(t.Id) == "string" and t.Name then info[t.Id] = t end
	for _, v in t do walk(v, depth + 1) end
end
walk(req("AnomalyInfo"), 0)

local cache, stamp = {}, 0
local function anomalies()
	if os.clock() - stamp < 1 then return cache end
	stamp, cache = os.clock(), {}
	for _, m in workspace:GetDescendants() do
		if m:IsA("Model") then
			local a = info[m:GetAttribute("Idle")] or info[m:GetAttribute("Anomaly")] or info[m:GetAttribute("AnomalyId")]
			if a then cache[m] = a end
		end
	end
	return cache
end

local Window = SN:CreateWindow({ Title = "QuiScript", Subtitle = "by Quirante" })
local Hunt = Window:CreateTab({ Name = "Anomaly", Icon = "eye" })

local marks = {}
Hunt:CreateToggle({ Name = "Anomaly ESP", Callback = function(on, active)
	while active() do
		local found = anomalies()
		for m in found do
			if not marks[m] or not marks[m].Parent then
				local h = Instance.new("Highlight")
				h.FillColor = Color3.fromRGB(255, 50, 50)
				h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				h.Parent = m
				marks[m] = h
			end
		end
		for m, h in marks do
			if not found[m] then h:Destroy() marks[m] = nil end
		end
		task.wait(1)
	end
	if not on then
		for _, h in marks do h:Destroy() end
		table.clear(marks)
	end
end })

local meter = Hunt:CreateProgress({ Name = "Anomaly signal", Value = 0, Max = 100 })
local label = Hunt:CreateLabel("Meter off")
local tip = Hunt:CreateLabel("")
Hunt:CreateToggle({ Name = "Anomaly meter", Callback = function(on, active)
	while active() do
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local best, dist, count = nil, math.huge, 0
		for m, a in anomalies() do
			count += 1
			local d = root and m.Parent and (m:GetPivot().Position - root.Position).Magnitude
			if d and d < dist then best, dist = a, d end
		end
		if best then
			meter:Set(math.floor(math.clamp(100 - dist, 0, 100)))
			label:SetText(best.Name .. ": " .. math.floor(dist) .. " studs (" .. count .. " found)")
			tip:SetText(tostring(best.Tip or best.Clue or ""))
		else
			meter:Set(0)
			label:SetText("No anomaly detected")
			tip:SetText("")
		end
		task.wait(0.5)
	end
	if not on then meter:Set(0) label:SetText("Meter off") tip:SetText("") end
end })

local locker = req("Locker")
local Shop = Window:CreateTab({ Name = "Shop", Icon = "shopping-cart" })
if not (locker and coinRemote()) then
	Shop:CreateLabel("Auto buy and auto draw work in the lobby only")
else
	local ups, upNames = {}, {}
	for _, u in locker.Upgrades do
		ups[u.Id] = u
		table.insert(upNames, u.Id)
	end
	local picked = {}
	Shop:CreateDropdown({ Name = "Upgrades to buy", Options = upNames, Multi = true, Callback = function(v) picked = v end })
	Shop:CreateToggle({ Name = "Auto buy upgrades", Callback = function(on, active)
		while active() do
			local id, price = nil, math.huge
			for _, name in picked do
				local u = ups[name]
				local cost = u and u.Cost[(tonumber(LP:GetAttribute("Upg" .. name)) or 0) + 1]
				if cost and cost < price then id, price = name, cost end
			end
			if id and coins() >= price then
				coinRemote():FireServer("Upgrade", id)
				SN:Notify({ Title = "Auto buy", Content = id .. " for " .. price })
			end
			task.wait(3)
		end
	end })

	local crates, crateNames = {}, {}
	for _, c in locker.Crates do
		if not c.Robux and (tonumber(c.Coins) or 0) > 0 then
			local text = c.Id .. " (" .. c.Coins .. ")"
			crates[text] = c
			table.insert(crateNames, text)
		end
	end
	local crate
	Shop:CreateDropdown({ Name = "Crate to draw", Options = crateNames, Callback = function(v) crate = crates[v] end })
	Shop:CreateToggle({ Name = "Auto draw", Callback = function(_, active)
		while active() do
			if crate and coins() >= crate.Coins then
				coinRemote():FireServer("Crate", crate.Id)
				SN:Notify({ Title = "Auto draw", Content = "Opened " .. crate.Id })
				task.wait(8)
			else
				task.wait(2)
			end
		end
	end })
end
