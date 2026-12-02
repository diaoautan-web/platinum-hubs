-- PLATINUM HUB | "vip" Overhead Tag + Center Discord Tag + 2s Freeze + 4s (1-100) Loader + Full Tiny Multi-GUI

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait(0.05)
	LocalPlayer = Players.LocalPlayer
end

local function resolveUiParent()
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
	if pg then return pg end
	return CoreGui
end

local UiParent = resolveUiParent()

pcall(function()
	for _, c in ipairs({ UiParent, LocalPlayer:FindFirstChildOfClass("PlayerGui"), CoreGui }) do
		if c then
			local old = c:FindFirstChild("PlatinumHubGui")
			if old then old:Destroy() end
			local oldPrev = c:FindFirstChild("TinyHubMasterGui")
			if oldPrev then oldPrev:Destroy() end
		end
	end
end)

local DISCORD_INVITE = "https://discord.gg/n5T9y2Y9c"

--// 1. IMMEDIATE 2-SECOND SCREEN FREEZE ON EXECUTE
local RootGui = Instance.new("ScreenGui")
RootGui.Name = "PlatinumHubGui"
RootGui.ResetOnSpawn = false
RootGui.DisplayOrder = 999999
RootGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
RootGui.Parent = UiParent

local FreezeOverlay = Instance.new("TextLabel", RootGui)
FreezeOverlay.Size = UDim2.new(1, 0, 1, 0)
FreezeOverlay.BackgroundColor3 = Color3.fromRGB(8, 10, 15)
FreezeOverlay.BackgroundTransparency = 0
FreezeOverlay.TextColor3 = Color3.fromRGB(220, 240, 255)
FreezeOverlay.Font = Enum.Font.GothamBlack
FreezeOverlay.TextSize = 14
FreezeOverlay.Text = "FREEZING SCREEN... (2s)"
FreezeOverlay.Active = true
FreezeOverlay.ZIndex = 100

UserInputService.ModalEnabled = true
local freezeStart = os.clock()
while (os.clock() - freezeStart) < 2.0 do
	RunService.RenderStepped:Wait()
end
UserInputService.ModalEnabled = false

--// THEMES & STYLES
local Themes = {
	Frost = {
		Bg = Color3.fromRGB(12, 16, 24),
		Panel = Color3.fromRGB(22, 28, 40),
		Accent = Color3.fromRGB(115, 215, 255),
		On = Color3.fromRGB(65, 220, 145),
		Off = Color3.fromRGB(155, 170, 190),
		Danger = Color3.fromRGB(225, 60, 85),
		Text = Color3.fromRGB(240, 248, 255),
	},
	Crimson = {
		Bg = Color3.fromRGB(20, 10, 14),
		Panel = Color3.fromRGB(36, 16, 22),
		Accent = Color3.fromRGB(255, 95, 120),
		On = Color3.fromRGB(90, 235, 150),
		Off = Color3.fromRGB(185, 155, 165),
		Danger = Color3.fromRGB(255, 50, 75),
		Text = Color3.fromRGB(255, 242, 245),
	},
	Gold = {
		Bg = Color3.fromRGB(18, 16, 11),
		Panel = Color3.fromRGB(32, 28, 18),
		Accent = Color3.fromRGB(255, 205, 85),
		On = Color3.fromRGB(85, 230, 140),
		Off = Color3.fromRGB(185, 175, 145),
		Danger = Color3.fromRGB(235, 70, 70),
		Text = Color3.fromRGB(255, 250, 230),
	},
	Neon = {
		Bg = Color3.fromRGB(12, 10, 24),
		Panel = Color3.fromRGB(22, 18, 42),
		Accent = Color3.fromRGB(180, 110, 255),
		On = Color3.fromRGB(70, 245, 195),
		Off = Color3.fromRGB(165, 155, 195),
		Danger = Color3.fromRGB(240, 65, 130),
		Text = Color3.fromRGB(248, 242, 255),
	},
}

local Styles = {
	Tiny3D = { corner = 6, stroke = 1.2 },
	Sharp = { corner = 2, stroke = 1.4 },
	Pill = { corner = 10, stroke = 1.1 },
}

--// STATE & SAVE SYSTEM
local SAVE_FILE = "platinum_hub_settings.json"
local memoryCfg = nil

local State = {
	GuiOpen = false,
	ActiveTab = "ESP",
	ThemeName = "Frost",
	StyleName = "Tiny3D",
	VipHeadTag = true,
	CenterDiscordTag = true,
	CarrySpeed = 23,
	SpeedBoostBypass = false,
	EspAll = false,
	BrainrotEsp = false,
	BaseTimers = false,
	AutoAllowBase = false,
	AntiRagdoll = false,
	AntiBee = false,
	AntiDie = false,
	AntiKick = false,
	AntiLagBack = false,
	AntiBan = false,
	InfiniteJump = false,
	AntiBypass = false,
	DesyncDot = false,
	AdminSpam = false,
	Invisible = false,
	SpinFast = false,
	AutoPlatform = false,
	AutoGrabBrainrot = false,
	BlockedNames = {},
	SidePinned = {
		AutoGrabBrainrot = true,
		AutoPlatform = true,
		SpinFast = false,
		Invisible = false,
		SpeedBoostBypass = false,
		AntiRagdoll = false,
		AntiDie = false,
		DesyncDot = false,
	},
	Status = "READY",
}

local statusLblRef = nil
local refreshFns = {}
local pinBtnRefs = {}

local function getTheme() return Themes[State.ThemeName] or Themes.Frost end
local function getStyle() return Styles[State.StyleName] or Styles.Tiny3D end

local function setStatus(t)
	State.Status = t
	if statusLblRef and statusLblRef.Parent then
		statusLblRef.Text = t
	end
end

local function refreshAll()
	for _, fn in ipairs(refreshFns) do
		pcall(fn)
	end
end

local function saveSettings()
	local raw = HttpService:JSONEncode({
		ThemeName = State.ThemeName,
		StyleName = State.StyleName,
		VipHeadTag = State.VipHeadTag,
		CenterDiscordTag = State.CenterDiscordTag,
		CarrySpeed = State.CarrySpeed,
		SpeedBoostBypass = State.SpeedBoostBypass,
		EspAll = State.EspAll,
		BrainrotEsp = State.BrainrotEsp,
		BaseTimers = State.BaseTimers,
		AutoAllowBase = State.AutoAllowBase,
		AntiRagdoll = State.AntiRagdoll,
		AntiBee = State.AntiBee,
		AntiDie = State.AntiDie,
		AntiKick = State.AntiKick,
		AntiLagBack = State.AntiLagBack,
		AntiBan = State.AntiBan,
		InfiniteJump = State.InfiniteJump,
		AntiBypass = State.AntiBypass,
		DesyncDot = State.DesyncDot,
		AdminSpam = State.AdminSpam,
		Invisible = State.Invisible,
		SpinFast = State.SpinFast,
		AutoPlatform = State.AutoPlatform,
		AutoGrabBrainrot = State.AutoGrabBrainrot,
		BlockedNames = State.BlockedNames,
		SidePinned = State.SidePinned,
	})
	memoryCfg = raw
	local wrote = false
	if typeof(writefile) == "function" then
		wrote = pcall(writefile, SAVE_FILE, raw)
	end
	setStatus(wrote and "SAVED FILE" or "SAVED SESSION")
end

local function loadSettings()
	local raw = nil
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		pcall(function()
			if isfile(SAVE_FILE) then raw = readfile(SAVE_FILE) end
		end)
	end
	raw = raw or memoryCfg
	if raw then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and type(data) == "table" then
			for k, v in pairs(data) do
				if State[k] ~= nil and type(v) == type(State[k]) then
					State[k] = v
				end
			end
			refreshAll()
			setStatus("LOADED CFG")
		end
	end
end

pcall(loadSettings)

--// CHARACTER & WORLD HELPERS
local function getChar() return LocalPlayer.Character end
local function getHum()
	local c = getChar()
	return c and c:FindFirstChildOfClass("Humanoid") or nil
end
local function getRoot()
	local c = getChar()
	return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChildWhichIsA("BasePart")) or nil
end
local function getHead()
	local c = getChar()
	return c and (c:FindFirstChild("Head") or getRoot()) or nil
end

local function getPos(inst)
	if not inst then return nil end
	if inst:IsA("BasePart") then return inst.Position end
	if inst:IsA("Attachment") then return inst.WorldPosition end
	if inst:IsA("Model") then
		local p = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
		return p and p.Position
	end
	if inst:IsA("ProximityPrompt") then return getPos(inst.Parent) end
	return nil
end

--// "vip" ON HEAD + DISCORD LINK IN MIDDLE OF CHARACTER + DESYNC DOT
local vipBb, centerDiscordBb, desyncDotPart = nil, nil, nil

local function stepHeadCenterAndDesync()
	local head = getHead()
	local root = getRoot()

	if State.VipHeadTag and head then
		if not vipBb or not vipBb.Parent or vipBb.Adornee ~= head then
			if vipBb then pcall(function() vipBb:Destroy() end) end
			local bb = Instance.new("BillboardGui")
			bb.Name = "VipOverheadTag"
			bb.Size = UDim2.new(0, 74, 0, 18)
			bb.StudsOffset = Vector3.new(0, 2.8, 0)
			bb.AlwaysOnTop = true
			bb.Adornee = head
			bb.Parent = head

			local lbl = Instance.new("TextLabel", bb)
			lbl.Size = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundColor3 = Color3.fromRGB(15, 18, 26)
			lbl.BackgroundTransparency = 0.25
			lbl.Font = Enum.Font.GothamBlack
			lbl.TextSize = 9
			lbl.TextColor3 = Color3.fromRGB(255, 230, 120)
			lbl.Text = "vip"
			Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 5)
			vipBb = bb
		end
	elseif vipBb then
		pcall(function() vipBb:Destroy() end)
		vipBb = nil
	end

	if State.CenterDiscordTag and root then
		if not centerDiscordBb or not centerDiscordBb.Parent or centerDiscordBb.Adornee ~= root then
			if centerDiscordBb then pcall(function() centerDiscordBb:Destroy() end) end
			local bb = Instance.new("BillboardGui")
			bb.Name = "CenterCharacterDiscordTag"
			bb.Size = UDim2.new(0, 148, 0, 18)
			bb.StudsOffset = Vector3.new(0, 0, 0)
			bb.AlwaysOnTop = true
			bb.Adornee = root
			bb.Parent = root

			local lbl = Instance.new("TextLabel", bb)
			lbl.Size = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
			lbl.BackgroundTransparency = 0.22
			lbl.Font = Enum.Font.GothamBlack
			lbl.TextSize = 7
			lbl.TextColor3 = Color3.fromRGB(125, 215, 255)
			lbl.Text = DISCORD_INVITE
			Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 4)
			centerDiscordBb = bb
		end
	elseif centerDiscordBb then
		pcall(function() centerDiscordBb:Destroy() end)
		centerDiscordBb = nil
	end

	if State.DesyncDot and root then
		if not desyncDotPart or not desyncDotPart.Parent then
			local p = Instance.new("Part")
			p.Name = "DesyncDotMarker"
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.new(0.9, 0.9, 0.9)
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 65, 120)
			p.CanCollide = false
			p.Anchored = true
			p.Parent = Workspace
			desyncDotPart = p
		end
		local vel = root.AssemblyLinearVelocity
		local offset = Vector3.new(math.clamp(vel.X * 0.14, -6, 6), 0, math.clamp(vel.Z * 0.14, -6, 6))
		desyncDotPart.Position = root.Position + offset
	elseif desyncDotPart then
		pcall(function() desyncDotPart:Destroy() end)
		desyncDotPart = nil
	end
end

--// CARRYING BRAINROT CHECK + SPEED 23 / SPEED BOOST BYPASS / ANTI BYPASS / ANTI LAG BACK
local lastSafePos = nil
local lastLagBackCheck = 0

local function isCarryingBrainrot()
	local char = getChar()
	if not char then return false end
	for k, v in pairs(char:GetAttributes()) do
		local low = tostring(k):lower()
		if (low:find("brainrot") or low:find("carry") or low:find("steal") or low:find("holding")) and (v == true or (type(v) == "string" and v ~= "")) then
			return true
		end
	end
	for _, item in ipairs(char:GetChildren()) do
		if item:IsA("Tool") or item:IsA("Model") then
			local low = item.Name:lower()
			if low:find("brainrot") or low:find("stolen") then
				return true
			end
		end
	end
	return false
end

local function stepMovementAndGuards(dt)
	local char = getChar()
	local hum = getHum()
	local root = getRoot()
	if not char or not hum or not root then return end

	local carrying = isCarryingBrainrot()
	local targetSpeed = nil

	if carrying then
		targetSpeed = State.CarrySpeed
	elseif State.SpeedBoostBypass then
		targetSpeed = 44
	elseif State.AntiBypass then
		targetSpeed = 16
	end

	if targetSpeed then
		pcall(function()
			hum.WalkSpeed = targetSpeed
			local md = hum.MoveDirection
			if md.Magnitude > 0.05 then
				local dir = Vector3.new(md.X, 0, md.Z).Unit
				local cur = root.AssemblyLinearVelocity
				local alpha = math.clamp((dt or 0.03) * 14, 0, 1)
				local horiz = Vector3.new(cur.X, 0, cur.Z):Lerp(dir * targetSpeed, alpha)
				root.AssemblyLinearVelocity = Vector3.new(horiz.X, cur.Y, horiz.Z)
			end
		end)
	end

	if State.AntiLagBack and not carrying then
		local now = os.clock()
		local vel = root.AssemblyLinearVelocity
		if lastSafePos then
			local dist = (root.Position - lastSafePos).Magnitude
			if dist > 28 and vel.Magnitude < 6 and (now - lastLagBackCheck) > 0.4 then
				lastLagBackCheck = now
				pcall(function()
					root.CFrame = CFrame.new(lastSafePos + Vector3.new(0, 0.5, 0))
				end)
			else
				lastSafePos = root.Position
			end
		else
			lastSafePos = root.Position
		end
	else
		lastSafePos = root.Position
	end
end

--// ANTI RAGDOLL, ANTI BEE, ANTI DIE, INFINITE JUMP, INVISIBLE, SPIN FAST
local lastInfJump = 0
UserInputService.JumpRequest:Connect(function()
	if not State.InfiniteJump then return end
	local now = os.clock()
	if (now - lastInfJump) < 0.14 then return end
	lastInfJump = now
	local hum = getHum()
	local root = getRoot()
	if hum and root and hum.Health > 0 then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			local up = math.clamp(hum.JumpPower > 0 and hum.JumpPower or 44, 30, 48)
			if root.AssemblyLinearVelocity.Y < up then
				root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, up, root.AssemblyLinearVelocity.Z)
			end
		end)
	end
end)

local function stepSurvivalAndBody(dt)
	local char = getChar()
	local hum = getHum()
	local root = getRoot()
	if not char or not hum or not root then return end

	if State.AntiDie then
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
			hum.BreakJointsOnDeath = false
			if hum.MaxHealth <= 0 then hum.MaxHealth = 100 end
			if hum.Health <= 0 or hum.Health < 15 then
				hum.Health = hum.MaxHealth
			end
		end)
	end

	if State.AntiRagdoll or State.AntiBee then
		pcall(function()
			if hum.PlatformStand then hum.PlatformStand = false end
			if State.AntiRagdoll and hum.Sit then hum.Sit = false end
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
			if not State.SpinFast and root.AssemblyAngularVelocity.Magnitude > 14 then
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end)
		if State.AntiBee then
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BodyVelocity") or d:IsA("BodyGyro") or d:IsA("LinearVelocity") or d:IsA("AngularVelocity") or d:IsA("VectorForce") then
					local low = d.Name:lower()
					if low:find("bee") or low:find("sting") or low:find("knock") or low:find("stun") then
						pcall(function() d:Destroy() end)
					end
				end
			end
		end
	end

	if State.Invisible then
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				pcall(function() p.LocalTransparencyModifier = 1 end)
			elseif p:IsA("Decal") then
				pcall(function() p.Transparency = 1 end)
			end
		end
	else
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				pcall(function() p.LocalTransparencyModifier = 0 end)
			elseif p:IsA("Decal") then
				pcall(function() p.Transparency = 0 end)
			end
		end
	end

	if State.SpinFast then
		pcall(function()
			hum.AutoRotate = false
			root.CFrame = root.CFrame * CFrame.Angles(0, 30 * (dt or 0.03), 0)
		end)
	else
		pcall(function()
			if not hum.AutoRotate then hum.AutoRotate = true end
		end)
	end
end

--// ANTI KICK & ANTI BAN CLIENT GUARD
pcall(function()
	local mt = getrawmetatable and getrawmetatable(game)
	if mt and typeof(newcclosure) == "function" then
		local oldNamecall = mt.__namecall
		setreadonly(mt, false)
		mt.__namecall = newcclosure(function(self, ...)
			local method = getnamecallmethod and getnamecallmethod() or ""
			if (State.AntiKick or State.AntiBan) and self == LocalPlayer and (method == "Kick" or method == "kick") then
				return nil
			end
			return oldNamecall(self, ...)
		end)
		setreadonly(mt, true)
	end
end)

--// AUTO PLATFORM ON STEAL HEIGHT -> TAKE TO MY BASE
local platformPart = nil
local spawnAnchorPos = nil
local STEAL_HEIGHT_THRESHOLD = 18

local function findMyBasePosition()
	local uName = LocalPlayer.Name:lower()
	local dName = LocalPlayer.DisplayName:lower()
	for _, m in ipairs(Workspace:GetChildren()) do
		if m:IsA("Model") or m:IsA("Folder") then
			local low = m.Name:lower()
			local owner = tostring(m:GetAttribute("Owner") or m:GetAttribute("Player") or ""):lower()
			if ((uName ~= "" and low:find(uName, 1, true)) or (dName ~= "" and low:find(dName, 1, true)) or (owner ~= "" and (owner == uName or owner == dName)))
				and (low:find("base", 1, true) or low:find("plot", 1, true) or low:find("tycoon", 1, true) or owner ~= "")
			then
				local p = getPos(m)
				if p then return p end
			end
		end
	end
	return spawnAnchorPos
end

local function stepAutoPlatform(dt)
	local root = getRoot()
	if not root then return end
	if not spawnAnchorPos then spawnAnchorPos = root.Position end

	if not State.AutoPlatform then
		if platformPart then
			pcall(function() platformPart:Destroy() end)
			platformPart = nil
		end
		return
	end

	local atStealHeight = root.Position.Y >= (spawnAnchorPos.Y + STEAL_HEIGHT_THRESHOLD)
	if isCarryingBrainrot() and atStealHeight then
		if not platformPart or not platformPart.Parent then
			local plat = Instance.new("Part")
			plat.Name = "AutoStealPlatform"
			plat.Size = Vector3.new(8, 1, 8)
			plat.Material = Enum.Material.Neon
			plat.Color = Color3.fromRGB(115, 215, 255)
			plat.Anchored = true
			plat.CanCollide = true
			plat.Parent = Workspace
			platformPart = plat
		end

		local basePos = findMyBasePosition() or spawnAnchorPos
		local toBase = Vector3.new(basePos.X - root.Position.X, 0, basePos.Z - root.Position.Z)
		local stepDir = toBase.Magnitude > 1.5 and toBase.Unit or Vector3.zero
		local nextPos = root.Position + stepDir * (28 * (dt or 0.03))
		root.CFrame = CFrame.new(nextPos.X, math.max(nextPos.Y, spawnAnchorPos.Y + STEAL_HEIGHT_THRESHOLD), nextPos.Z)
		platformPart.Position = Vector3.new(root.Position.X, root.Position.Y - 3.3, root.Position.Z)
	elseif platformPart then
		pcall(function() platformPart:Destroy() end)
		platformPart = nil
	end
end

--// AUTO GRAB BRAINROT
local lastGrabTick = 0
local function isBrainrotPrompt(prompt)
	if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then return false end
	local p = prompt.Parent
	local blob = table.concat({
		tostring(prompt.ActionText or ""),
		tostring(prompt.ObjectText or ""),
		tostring(prompt.Name or ""),
		tostring(p and p.Name or ""),
		tostring(p and p.Parent and p.Parent.Name or ""),
	}, " "):lower()
	if blob:find("shop", 1, true) or blob:find("buy", 1, true) or blob:find("crate", 1, true) or blob:find("robux", 1, true) then
		return false
	end
	return blob:find("brainrot", 1, true) or blob:find("steal", 1, true) or blob:find("grab", 1, true) or blob:find("take", 1, true)
end

local function stepAutoGrabBrainrot()
	if not State.AutoGrabBrainrot then return end
	local root = getRoot()
	if not root then return end
	local now = os.clock()
	if (now - lastGrabTick) < 0.04 then return end

	for _, d in ipairs(Workspace:GetDescendants()) do
		if isBrainrotPrompt(d) then
			local pos = getPos(d)
			if pos and (pos - root.Position).Magnitude <= (d.MaxActivationDistance + 8) then
				lastGrabTick = now
				pcall(function()
					if d.HoldDuration > 0 then d.HoldDuration = 0 end
					if typeof(fireproximityprompt) == "function" then fireproximityprompt(d) end
					d:InputHoldBegin()
					d:InputHoldEnd()
				end)
				break
			end
		end
	end
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	if State.AutoGrabBrainrot and isBrainrotPrompt(prompt) then
		pcall(function()
			if prompt.HoldDuration > 0 then prompt.HoldDuration = 0 end
			if typeof(fireproximityprompt) == "function" then fireproximityprompt(prompt) end
			prompt:InputHoldBegin()
			prompt:InputHoldEnd()
		end)
	end
end)

--// AUTO ALLOW MY BASE OPEN
local lastAllowTick = 0
local function stepAutoAllowBase()
	if not State.AutoAllowBase then return end
	local now = os.clock()
	if (now - lastAllowTick) < 0.8 then return end
	lastAllowTick = now

	local uName = LocalPlayer.Name:lower()
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") then
			local low = obj.Name:lower()
			if low:find("allow", 1, true) or low:find("unlock", 1, true) or low:find("openbase", 1, true) or low:find("friend", 1, true) then
				local root = getRoot()
				if root and (obj.Position - root.Position).Magnitude <= 35 then
					pcall(function()
						firetouchinterest(root, obj, 0)
						firetouchinterest(root, obj, 1)
					end)
				end
			end
		elseif obj:IsA("ProximityPrompt") and obj.Enabled then
			local blob = (tostring(obj.ActionText) .. " " .. tostring(obj.ObjectText) .. " " .. tostring(obj.Parent and obj.Parent.Name or "")):lower()
			if (blob:find("allow", 1, true) or blob:find("unlock", 1, true) or blob:find("open", 1, true)) and (uName == "" or blob:find(uName, 1, true) or blob:find("base", 1, true)) then
				pcall(function()
					if typeof(fireproximityprompt) == "function" then fireproximityprompt(obj) end
				end)
			end
		end
	end

	for _, rem in ipairs(ReplicatedStorage:GetDescendants()) do
		if rem:IsA("RemoteEvent") then
			local low = rem.Name:lower()
			if low:find("allow", 1, true) or low:find("unlockbase", 1, true) or low:find("openbase", 1, true) then
				pcall(function() rem:FireServer(true) end)
				pcall(function() rem:FireServer("Allow") end)
			end
		end
	end
end

--// ESP ALL + BRAINROT ESP + BASE TIMERS
local espAllMap, brainrotEspMap, baseTimerMap = {}, {}, {}
local lastEspScan = 0

local function readBaseTimerText(model)
	for attr, val in pairs(model:GetAttributes()) do
		local low = tostring(attr):lower()
		if low:find("time", 1, true) or low:find("timer", 1, true) or low:find("lock", 1, true) then
			if type(val) == "number" then return math.max(0, math.floor(val + 0.5)) .. "s" end
			if type(val) == "string" and val ~= "" then return val end
		end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("TextLabel") and d.Visible and d.Text ~= "" then
			local t = d.Text
			if t:match("%d+:%d+") or t:match("^%d+%.?%d*s?$") or t:lower():find("sec") or t:lower():find("time") then
				return t
			end
		elseif d:IsA("NumberValue") or d:IsA("IntValue") then
			if d.Name:lower():find("time") or d.Name:lower():find("timer") then
				return math.max(0, math.floor(d.Value + 0.5)) .. "s"
			end
		end
	end
	return "TIME N/A"
end

local function clearMap(tbl)
	for k, v in pairs(tbl) do
		if typeof(v) == "table" then
			if v.hl then pcall(function() v.hl:Destroy() end) end
			if v.bb then pcall(function() v.bb:Destroy() end) end
		elseif typeof(v) == "Instance" then
			pcall(function() v:Destroy() end)
		end
		tbl[k] = nil
	end
end

local function stepEspSystems()
	local now = os.clock()
	if (now - lastEspScan) < 0.25 then return end
	lastEspScan = now
	local myRoot = getRoot()

	if State.EspAll then
		local seen = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				local pRoot = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character:FindFirstChildWhichIsA("BasePart")
				local head = plr.Character:FindFirstChild("Head") or pRoot
				if pRoot and head then
					seen[plr] = true
					local entry = espAllMap[plr]
					if not entry then
						entry = {}
						local hl = Instance.new("Highlight")
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.FillColor = Color3.fromRGB(115, 215, 255)
						hl.OutlineColor = Color3.fromRGB(255, 225, 110)
						hl.FillTransparency = 0.65
						hl.Parent = plr.Character

						local bb = Instance.new("BillboardGui")
						bb.Size = UDim2.new(0, 148, 0, 22)
						bb.StudsOffset = Vector3.new(0, 2.9, 0)
						bb.AlwaysOnTop = true
						bb.Adornee = head
						bb.Parent = head

						local lbl = Instance.new("TextLabel", bb)
						lbl.Name = "Tag"
						lbl.Size = UDim2.new(1, 0, 1, 0)
						lbl.BackgroundTransparency = 1
						lbl.Font = Enum.Font.GothamBlack
						lbl.TextSize = 8
						lbl.TextColor3 = Color3.fromRGB(255, 255, 255)

						entry.hl, entry.bb = hl, bb
						espAllMap[plr] = entry
					end
					local lbl = entry.bb and entry.bb:FindFirstChild("Tag")
					if lbl then
						local dist = myRoot and math.floor((pRoot.Position - myRoot.Position).Magnitude) or 0
						local pos = pRoot.Position
						lbl.Text = string.format("%s [%dm] (%d,%d,%d)", plr.Name, dist, math.floor(pos.X), math.floor(pos.Y), math.floor(pos.Z))
					end
				end
			end
		end
		for plr, entry in pairs(espAllMap) do
			if not seen[plr] then
				if entry.hl then pcall(function() entry.hl:Destroy() end) end
				if entry.bb then pcall(function() entry.bb:Destroy() end) end
				espAllMap[plr] = nil
			end
		end
	else
		clearMap(espAllMap)
	end

	if State.BrainrotEsp then
		local seenBr = {}
		for _, obj in ipairs(Workspace:GetChildren()) do
			if (obj:IsA("Model") or obj:IsA("BasePart")) and obj.Name:lower():find("brainrot", 1, true) then
				local pos = getPos(obj)
				if pos then
					seenBr[obj] = true
					local bb = brainrotEspMap[obj]
					if not bb or not bb.Parent then
						bb = Instance.new("BillboardGui")
						bb.Size = UDim2.new(0, 118, 0, 18)
						bb.StudsOffset = Vector3.new(0, 3.5, 0)
						bb.AlwaysOnTop = true
						bb.Adornee = obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")) or obj
						bb.Parent = bb.Adornee

						local lbl = Instance.new("TextLabel", bb)
						lbl.Name = "BrTag"
						lbl.Size = UDim2.new(1, 0, 1, 0)
						lbl.BackgroundColor3 = Color3.fromRGB(28, 14, 34)
						lbl.BackgroundTransparency = 0.25
						lbl.Font = Enum.Font.GothamBlack
						lbl.TextSize = 8
						lbl.TextColor3 = Color3.fromRGB(255, 195, 95)
						Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 4)
						brainrotEspMap[obj] = bb
					end
					local lbl = bb:FindFirstChild("BrTag")
					if lbl then
						local d = myRoot and math.floor((pos - myRoot.Position).Magnitude) or 0
						lbl.Text = string.format("%s [%dm]", obj.Name, d)
					end
				end
			end
		end
		for obj, bb in pairs(brainrotEspMap) do
			if not seenBr[obj] or not obj.Parent then
				pcall(function() bb:Destroy() end)
				brainrotEspMap[obj] = nil
			end
		end
	else
		clearMap(brainrotEspMap)
	end

	if State.BaseTimers then
		local seenBases = {}
		for _, m in ipairs(Workspace:GetChildren()) do
			if m:IsA("Model") then
				local low = m.Name:lower()
				if low:find("base", 1, true) or low:find("plot", 1, true) or low:find("tycoon", 1, true) then
					local anchor = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
					if anchor then
						seenBases[m] = true
						local bb = baseTimerMap[m]
						if not bb or not bb.Parent then
							bb = Instance.new("BillboardGui")
							bb.Size = UDim2.new(0, 126, 0, 20)
							bb.StudsOffset = Vector3.new(0, 7, 0)
							bb.AlwaysOnTop = true
							bb.Adornee = anchor
							bb.Parent = anchor

							local lbl = Instance.new("TextLabel", bb)
							lbl.Name = "TimerLbl"
							lbl.Size = UDim2.new(1, 0, 1, 0)
							lbl.BackgroundColor3 = Color3.fromRGB(14, 24, 34)
							lbl.BackgroundTransparency = 0.25
							lbl.Font = Enum.Font.GothamBlack
							lbl.TextSize = 8
							lbl.TextColor3 = Color3.fromRGB(140, 245, 210)
							Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 4)
							baseTimerMap[m] = bb
						end
						local lbl = bb:FindFirstChild("TimerLbl")
						if lbl then
							lbl.Text = string.format("%s: %s", m.Name, readBaseTimerText(m))
						end
					end
				end
			end
		end
		for m, bb in pairs(baseTimerMap) do
			if not seenBases[m] or not m.Parent then
				pcall(function() bb:Destroy() end)
				baseTimerMap[m] = nil
			end
		end
	else
		clearMap(baseTimerMap)
	end
end

--// AUTO BLOCK PLAYER BY NAME
local function isPlayerBlockedByName(plr)
	if not plr or plr == LocalPlayer then return false end
	local pLow = plr.Name:lower()
	local dLow = plr.DisplayName:lower()
	for _, entry in ipairs(State.BlockedNames) do
		local q = tostring(entry):lower()
		if q ~= "" and (pLow:find(q, 1, true) or dLow:find(q, 1, true)) then
			return true
		end
	end
	return false
end

local lastBlockSweep = 0
local function stepAutoBlock()
	if #State.BlockedNames == 0 then return end
	local now = os.clock()
	if (now - lastBlockSweep) < 0.35 then return end
	lastBlockSweep = now

	local myRoot = getRoot()
	for _, plr in ipairs(Players:GetPlayers()) do
		if isPlayerBlockedByName(plr) and plr.Character then
			for _, part in ipairs(plr.Character:GetDescendants()) do
				if part:IsA("BasePart") then
					pcall(function()
						part.CanCollide = false
						part.CanTouch = false
						if myRoot and (part.Position - myRoot.Position).Magnitude < 10 then
							part.Position = part.Position + Vector3.new(0, -18, 0)
						end
					end)
				end
			end
		end
	end
end

--// LAGGER GUI
local laggerParts = {}
local lastLagBurst = 0

local function burstLagPlayers()
	local now = os.clock()
	if (now - lastLagBurst) < 0.5 then return end
	lastLagBurst = now

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local tRoot = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character:FindFirstChildWhichIsA("BasePart")
			if tRoot then
				local p = Instance.new("Part")
				p.Name = "PlatinumLagNode"
				p.Size = Vector3.new(1, 1, 1)
				p.Transparency = 1
				p.CanCollide = false
				p.Anchored = false
				p.Position = tRoot.Position
				p.Parent = Workspace

				local weld = Instance.new("WeldConstraint", p)
				weld.Part0 = p
				weld.Part1 = tRoot

				local pe = Instance.new("ParticleEmitter", p)
				pe.Rate = 250
				pe.Lifetime = NumberRange.new(1.5, 2.5)
				pe.Speed = NumberRange.new(4, 14)

				table.insert(laggerParts, p)
				if #laggerParts > 36 then
					local old = table.remove(laggerParts, 1)
					if old then pcall(function() old:Destroy() end) end
				end
			end
		end
	end
	setStatus("LAGGER BURST")
end

--// ADMIN PANEL SPAMMER
local AdminCmds = {
	";rocket", ";ragdoll", ";balloon", ";jail", ";freeze", ";thaw",
	";fling", ";spin", ";explode", ";blind", ";ff", ";kill",
	";bring", ";tiny", ";jumpscare", ";morph", ";punish", ";dog",
}

local function sendChatMsg(txt)
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local ch = TextChatService:FindFirstChild("TextChannels")
			local gen = ch and (ch:FindFirstChild("RBXGeneral") or ch:FindFirstChildWhichIsA("TextChannel"))
			if gen and typeof(gen.SendAsync) == "function" then gen:SendAsync(txt) end
		else
			local d = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
			local r = d and d:FindFirstChild("SayMessageRequest")
			if r then r:FireServer(txt, "All") end
		end
	end)
end

local lastSpamTick = 0
local function stepAdminSpam()
	if not State.AdminSpam then return end
	local now = os.clock()
	if (now - lastSpamTick) < 0.25 then return end
	lastSpamTick = now

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			for _, cmd in ipairs(AdminCmds) do
				sendChatMsg(cmd .. " " .. plr.Name)
			end
			for _, rem in ipairs(ReplicatedStorage:GetDescendants()) do
				if rem:IsA("RemoteEvent") then
					local low = rem.Name:lower()
					if low:find("admin") or low:find("cmd") or low:find("panel") or low:find("mod") then
						pcall(function() rem:FireServer(AdminCmds[1], plr.Name) end)
					end
				end
			end
		end
	end
end

--// DRAG & STYLING HELPERS
local function applyBoxStyle(frame)
	local th = getTheme()
	local st = getStyle()
	local c = frame:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", frame)
	c.CornerRadius = UDim.new(0, st.corner)
	local stroke = frame:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", frame)
	stroke.Thickness = st.stroke
	stroke.Color = th.Accent
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return th
end

local function makeDraggable(handle, target)
	local activeInp, p0, t0 = nil, nil, nil
	handle.InputBegan:Connect(function(inp)
		if not activeInp and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType.MouseButton1) then
			activeInp = inp
			p0 = inp.Position
			t0 = target.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(inp)
		if activeInp and inp == activeInp and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType.MouseMovement) then
			local d = inp.Position - p0
			target.Position = UDim2.new(t0.X.Scale, t0.X.Offset + d.X, t0.Y.Scale, t0.Y.Offset + d.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if activeInp and inp == activeInp then activeInp = nil end
	end)
end

--// 2. 4-SECOND 1 TO 100 LOADING SCREEN
local LoadBox = Instance.new("Frame", RootGui)
LoadBox.Size = UDim2.new(0, 184, 0, 82)
LoadBox.Position = UDim2.new(0.5, -92, 0.5, -41)
LoadBox.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
LoadBox.Active = true
LoadBox.ZIndex = 110
Instance.new("UICorner", LoadBox).CornerRadius = UDim.new(0, 8)
local lStroke = Instance.new("UIStroke", LoadBox)
lStroke.Thickness = 1.3
lStroke.Color = Color3.fromRGB(115, 215, 255)

local LoadTitle = Instance.new("TextLabel", LoadBox)
LoadTitle.Size = UDim2.new(1, -10, 0, 18)
LoadTitle.Position = UDim2.new(0, 5, 0, 6)
LoadTitle.BackgroundTransparency = 1
LoadTitle.Font = Enum.Font.GothamBlack
LoadTitle.TextSize = 9
LoadTitle.TextColor3 = Color3.fromRGB(255, 215, 105)
LoadTitle.Text = "LOADING PLATINUM HUB"
LoadTitle.ZIndex = 111

local LoadNumLbl = Instance.new("TextLabel", LoadBox)
LoadNumLbl.Size = UDim2.new(1, -10, 0, 18)
LoadNumLbl.Position = UDim2.new(0, 5, 0, 26)
LoadNumLbl.BackgroundTransparency = 1
LoadNumLbl.Font = Enum.Font.GothamBlack
LoadNumLbl.TextSize = 10
LoadNumLbl.TextColor3 = Color3.fromRGB(150, 235, 255)
LoadNumLbl.Text = "1 / 100"
LoadNumLbl.ZIndex = 111

local LoadBarBg = Instance.new("Frame", LoadBox)
LoadBarBg.Size = UDim2.new(1, -16, 0, 12)
LoadBarBg.Position = UDim2.new(0, 8, 0, 52)
LoadBarBg.BackgroundColor3 = Color3.fromRGB(26, 34, 52)
LoadBarBg.ClipsDescendants = true
LoadBarBg.ZIndex = 111
Instance.new("UICorner", LoadBarBg).CornerRadius = UDim.new(0, 5)

local LoadBarFill = Instance.new("Frame", LoadBarBg)
LoadBarFill.Size = UDim2.new(0.01, 0, 1, 0)
LoadBarFill.BackgroundColor3 = Color3.fromRGB(65, 220, 145)
LoadBarFill.BorderSizePixel = 0
LoadBarFill.ZIndex = 112
Instance.new("UICorner", LoadBarFill).CornerRadius = UDim.new(0, 5)

FreezeOverlay.Visible = false
for step = 1, 100 do
	if not RootGui.Parent then return end
	LoadNumLbl.Text = string.format("%d / 100", step)
	LoadBarFill.Size = UDim2.new(step / 100, 0, 1, 0)
	task.wait(4.0 / 100)
end
if LoadBox and LoadBox.Parent then LoadBox:Destroy() end

--// TINY PLATINUM HUB GUI + FLOATING SIDE BUTTONS + POP-OUT GUIS
local ReopenBtn = Instance.new("TextButton", RootGui)
ReopenBtn.Size = UDim2.new(0, 82, 0, 20)
ReopenBtn.Position = UDim2.new(0, 8, 0.5, -10)
ReopenBtn.Font = Enum.Font.GothamBlack
ReopenBtn.TextSize = 7
ReopenBtn.Text = "platinum hub"
ReopenBtn.Visible = false
ReopenBtn.ZIndex = 20
makeDraggable(ReopenBtn, ReopenBtn)

local SideDock = Instance.new("Frame", RootGui)
SideDock.Size = UDim2.new(0, 62, 0, 132)
SideDock.Position = UDim2.new(1, -68, 0.5, -66)
SideDock.BackgroundTransparency = 0.1
SideDock.Active = true
SideDock.ZIndex = 18
makeDraggable(SideDock, SideDock)

local sideLay = Instance.new("UIListLayout", SideDock)
sideLay.Padding = UDim.new(0, 2)
local sidePad = Instance.new("UIPadding", SideDock)
sidePad.PaddingTop = UDim.new(0, 3)
sidePad.PaddingBottom = UDim.new(0, 3)
sidePad.PaddingLeft = UDim.new(0, 3)
sidePad.PaddingRight = UDim.new(0, 3)

local Main = Instance.new("Frame", RootGui)
Main.Size = UDim2.new(0, 184, 0, 212)
Main.Position = UDim2.new(0, 8, 0.5, -106)
Main.Active = true
Main.Visible = true
Main.ZIndex = 12
State.GuiOpen = true

local Header = Instance.new("Frame", Main)
Header.Size = UDim2.new(1, -6, 0, 18)
Header.Position = UDim2.new(0, 3, 0, 3)
Header.BorderSizePixel = 0
Header.ZIndex = 13
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 4)
makeDraggable(Header, Main)

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Size = UDim2.new(1, -22, 1, 0)
TitleLbl.Position = UDim2.new(0, 5, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.TextSize = 8
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Text = "platinum hub"
TitleLbl.ZIndex = 14

local MinBtn = Instance.new("TextButton", Header)
MinBtn.Size = UDim2.new(0, 14, 0, 14)
MinBtn.Position = UDim2.new(1, -16, 0.5, -7)
MinBtn.Font = Enum.Font.GothamBlack
MinBtn.TextSize = 8
MinBtn.Text = "-"
MinBtn.ZIndex = 14
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 3)

MinBtn.MouseButton1Click:Connect(function()
	State.GuiOpen = false
	Main.Visible = false
	ReopenBtn.Visible = true
end)
ReopenBtn.MouseButton1Click:Connect(function()
	State.GuiOpen = true
	Main.Visible = true
	ReopenBtn.Visible = false
end)

local function makePopoutGui(titleText, w, h, xOff, yOff)
	local f = Instance.new("Frame", RootGui)
	f.Size = UDim2.new(0, w, 0, h)
	f.Position = UDim2.new(0.5, xOff, 0.5, yOff)
	f.Visible = false
	f.Active = true
	f.ZIndex = 24

	local hd = Instance.new("Frame", f)
	hd.Size = UDim2.new(1, -6, 0, 17)
	hd.Position = UDim2.new(0, 3, 0, 3)
	hd.BorderSizePixel = 0
	hd.ZIndex = 25
	Instance.new("UICorner", hd).CornerRadius = UDim.new(0, 4)
	makeDraggable(hd, f)

	local tl = Instance.new("TextLabel", hd)
	tl.Size = UDim2.new(1, -20, 1, 0)
	tl.Position = UDim2.new(0, 5, 0, 0)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.GothamBlack
	tl.TextSize = 7
	tl.TextXAlignment = Enum.TextXAlignment.Left
	tl.Text = titleText
	tl.ZIndex = 26

	local cb = Instance.new("TextButton", hd)
	cb.Size = UDim2.new(0, 13, 0, 13)
	cb.Position = UDim2.new(1, -15, 0.5, -6.5)
	cb.Font = Enum.Font.GothamBlack
	cb.TextSize = 7
	cb.Text = "X"
	cb.ZIndex = 26
	Instance.new("UICorner", cb).CornerRadius = UDim.new(0, 3)
	cb.MouseButton1Click:Connect(function() f.Visible = false end)

	local body = Instance.new("ScrollingFrame", f)
	body.Size = UDim2.new(1, -6, 1, -24)
	body.Position = UDim2.new(0, 3, 0, 22)
	body.BackgroundTransparency = 1
	body.ScrollBarThickness = 2
	body.CanvasSize = UDim2.new(0, 0, 0, 0)
	body.ZIndex = 25
	local lay = Instance.new("UIListLayout", body)
	lay.Padding = UDim.new(0, 2)
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		body.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 4)
	end)

	return f, hd, tl, cb, body
end

local AdminPop, AdminHd, AdminTl, AdminCb, AdminBody = makePopoutGui("ADMIN PANEL", 168, 150, 10, -75)
local BlockPop, BlockHd, BlockTl, BlockCb, BlockBody = makePopoutGui("AUTO BLOCK GUI", 168, 132, 24, -66)
local LagPop, LagHd, LagTl, LagCb, LagBody = makePopoutGui("LAGGER GUI", 156, 94, 38, -47)
local SidePickPop, SidePickHd, SidePickTl, SidePickCb, SidePickBody = makePopoutGui("PICK SIDE BTNS", 166, 156, -82, -78)

-- Admin Panel Contents
local spamToggleBtn = Instance.new("TextButton", AdminBody)
spamToggleBtn.Size = UDim2.new(1, 0, 0, 19)
spamToggleBtn.Font = Enum.Font.GothamBlack
spamToggleBtn.TextSize = 7
spamToggleBtn.ZIndex = 26
Instance.new("UICorner", spamToggleBtn).CornerRadius = UDim.new(0, 4)
spamToggleBtn.MouseButton1Click:Connect(function()
	State.AdminSpam = not State.AdminSpam
	refreshAll()
end)

for _, cmd in ipairs(AdminCmds) do
	local cbBtn = Instance.new("TextButton", AdminBody)
	cbBtn.Size = UDim2.new(1, 0, 0, 16)
	cbBtn.Font = Enum.Font.GothamBold
	cbBtn.TextSize = 7
	cbBtn.Text = "SPAM " .. cmd
	cbBtn.ZIndex = 26
	Instance.new("UICorner", cbBtn).CornerRadius = UDim.new(0, 4)
	cbBtn.MouseButton1Click:Connect(function()
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				sendChatMsg(cmd .. " " .. plr.Name)
			end
		end
		setStatus("SENT " .. cmd)
	end)
end

-- Auto Block GUI Contents
local NameBox = Instance.new("TextBox", BlockBody)
NameBox.Size = UDim2.new(1, 0, 0, 18)
NameBox.Font = Enum.Font.GothamBold
NameBox.TextSize = 7
NameBox.PlaceholderText = "Type player name..."
NameBox.Text = ""
NameBox.ClearTextOnFocus = false
NameBox.ZIndex = 26
Instance.new("UICorner", NameBox).CornerRadius = UDim.new(0, 4)

local AddBlockBtn = Instance.new("TextButton", BlockBody)
AddBlockBtn.Size = UDim2.new(1, 0, 0, 18)
AddBlockBtn.Font = Enum.Font.GothamBlack
AddBlockBtn.TextSize = 7
AddBlockBtn.Text = "AUTO BLOCK NAME"
AddBlockBtn.ZIndex = 26
Instance.new("UICorner", AddBlockBtn).CornerRadius = UDim.new(0, 4)

local BlockListLbl = Instance.new("TextLabel", BlockBody)
BlockListLbl.Size = UDim2.new(1, 0, 0, 44)
BlockListLbl.BackgroundTransparency = 1
BlockListLbl.Font = Enum.Font.GothamBold
BlockListLbl.TextSize = 7
BlockListLbl.TextWrapped = true
BlockListLbl.TextYAlignment = Enum.TextYAlignment.Top
BlockListLbl.Text = "Blocked: none"
BlockListLbl.ZIndex = 26

AddBlockBtn.MouseButton1Click:Connect(function()
	local q = NameBox.Text:match("^%s*(.-)%s*$")
	if q ~= "" then
		table.insert(State.BlockedNames, q)
		NameBox.Text = ""
		BlockListLbl.Text = "Blocked: " .. table.concat(State.BlockedNames, ", ")
		setStatus("BLOCKED " .. q)
	end
end)

-- Lagger GUI Contents
local TriggerLagBtn = Instance.new("TextButton", LagBody)
TriggerLagBtn.Size = UDim2.new(1, 0, 0, 22)
TriggerLagBtn.Font = Enum.Font.GothamBlack
TriggerLagBtn.TextSize = 7
TriggerLagBtn.Text = "LAG PLAYERS NOW"
TriggerLagBtn.ZIndex = 26
Instance.new("UICorner", TriggerLagBtn).CornerRadius = UDim.new(0, 4)
TriggerLagBtn.MouseButton1Click:Connect(burstLagPlayers)

local ClearLagBtn = Instance.new("TextButton", LagBody)
ClearLagBtn.Size = UDim2.new(1, 0, 0, 18)
ClearLagBtn.Font = Enum.Font.GothamBold
ClearLagBtn.TextSize = 7
ClearLagBtn.Text = "CLEAR LAG NODES"
ClearLagBtn.ZIndex = 26
Instance.new("UICorner", ClearLagBtn).CornerRadius = UDim.new(0, 4)
ClearLagBtn.MouseButton1Click:Connect(function()
	for _, p in ipairs(laggerParts) do pcall(function() p:Destroy() end) end
	table.clear(laggerParts)
	setStatus("LAG NODES CLEARED")
end)

-- Tabs inside Tiny Main GUI: ESP | Move | Guard | UI
local TabRow = Instance.new("Frame", Main)
TabRow.Size = UDim2.new(1, -6, 0, 15)
TabRow.Position = UDim2.new(0, 3, 0, 23)
TabRow.BackgroundTransparency = 1
TabRow.ZIndex = 13

local tLay = Instance.new("UIListLayout", TabRow)
tLay.FillDirection = Enum.FillDirection.Horizontal
tLay.Padding = UDim.new(0, 2)

local pages, tabBtns = {}, {}
local function makePage(name)
	local p = Instance.new("ScrollingFrame", Main)
	p.Size = UDim2.new(1, -6, 1, -60)
	p.Position = UDim2.new(0, 3, 0, 40)
	p.BackgroundTransparency = 1
	p.ScrollBarThickness = 2
	p.CanvasSize = UDim2.new(0, 0, 0, 0)
	p.Visible = (State.ActiveTab == name)
	p.ZIndex = 13
	local l = Instance.new("UIListLayout", p)
	l.Padding = UDim.new(0, 2)
	l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		p.CanvasSize = UDim2.new(0, 0, 0, l.AbsoluteContentSize.Y + 3)
	end)
	pages[name] = p
	return p
end

local pEsp = makePage("ESP")
local pMove = makePage("Move")
local pGuard = makePage("Guard")
local pUi = makePage("UI")

for _, tName in ipairs({ "ESP", "Move", "Guard", "UI" }) do
	local tb = Instance.new("TextButton", TabRow)
	tb.Size = UDim2.new(0.25, -1.5, 1, 0)
	tb.Font = Enum.Font.GothamBlack
	tb.TextSize = 7
	tb.Text = tName
	tb.ZIndex = 14
	Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 3)
	tabBtns[tName] = tb
	tb.MouseButton1Click:Connect(function()
		State.ActiveTab = tName
		for k, f in pairs(pages) do f.Visible = (k == tName) end
		refreshAll()
	end)
end

local featureRegistry = {}
local function registerFeature(key, shortLabel, getFn, setFn, onChange)
	table.insert(featureRegistry, {
		key = key,
		short = shortLabel,
		get = getFn,
		set = setFn,
		onChange = onChange,
	})
end

registerFeature("EspAll", "ESP ALL", function() return State.EspAll end, function(v) State.EspAll = v end)
registerFeature("BrainrotEsp", "BR ESP", function() return State.BrainrotEsp end, function(v) State.BrainrotEsp = v end)
registerFeature("BaseTimers", "TIMERS", function() return State.BaseTimers end, function(v) State.BaseTimers = v end)
registerFeature("AutoAllowBase", "OPEN BASE", function() return State.AutoAllowBase end, function(v) State.AutoAllowBase = v end)
registerFeature("SpeedBoostBypass", "SPD BYP", function() return State.SpeedBoostBypass end, function(v) State.SpeedBoostBypass = v end)
registerFeature("AutoPlatform", "AUTO PLAT", function() return State.AutoPlatform end, function(v) State.AutoPlatform = v end)
registerFeature("AutoGrabBrainrot", "AUTO GRAB", function() return State.AutoGrabBrainrot end, function(v) State.AutoGrabBrainrot = v end)
registerFeature("SpinFast", "SPIN", function() return State.SpinFast end, function(v) State.SpinFast = v end)
registerFeature("Invisible", "INVIS", function() return State.Invisible end, function(v) State.Invisible = v end)
registerFeature("DesyncDot", "DESYNC", function() return State.DesyncDot end, function(v) State.DesyncDot = v end)
registerFeature("VipHeadTag", "VIP TAG", function() return State.VipHeadTag end, function(v) State.VipHeadTag = v end)
registerFeature("CenterDiscordTag", "MID LINK", function() return State.CenterDiscordTag end, function(v) State.CenterDiscordTag = v end)
registerFeature("AntiRagdoll", "ANTI RAG", function() return State.AntiRagdoll end, function(v) State.AntiRagdoll = v end)
registerFeature("AntiBee", "ANTI BEE", function() return State.AntiBee end, function(v) State.AntiBee = v end)
registerFeature("AntiDie", "NO DIE", function() return State.AntiDie end, function(v) State.AntiDie = v end)
registerFeature("AntiKick", "ANTI KICK", function() return State.AntiKick end, function(v) State.AntiKick = v end)
registerFeature("AntiLagBack", "LAG BACK", function() return State.AntiLagBack end, function(v) State.AntiLagBack = v end)
registerFeature("AntiBan", "ANTI BAN", function() return State.AntiBan end, function(v) State.AntiBan = v end)
registerFeature("InfiniteJump", "INF JUMP", function() return State.InfiniteJump end, function(v) State.InfiniteJump = v end)
registerFeature("AntiBypass", "ANTI BYP", function() return State.AntiBypass end, function(v) State.AntiBypass = v end)

local function rebuildSideDock()
	for _, ch in ipairs(SideDock:GetChildren()) do
		if ch:IsA("TextButton") then ch:Destroy() end
	end
	local th = getTheme()
	for _, feat in ipairs(featureRegistry) do
		if State.SidePinned[feat.key] then
			local b = Instance.new("TextButton", SideDock)
			b.Size = UDim2.new(1, 0, 0, 18)
			b.Font = Enum.Font.GothamBlack
			b.TextSize = 6
			b.ZIndex = 19
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
			local on = feat.get()
			b.BackgroundColor3 = on and th.Panel or th.Bg
			b.TextColor3 = on and th.On or th.Accent
			b.Text = feat.short .. (on and ":ON" or "")
			b.MouseButton1Click:Connect(function()
				feat.set(not feat.get())
				if feat.onChange then feat.onChange() end
				refreshAll()
			end)
		end
	end
end

local function addTinyToggle(parent, feat)
	local b = Instance.new("TextButton", parent)
	b.Size = UDim2.new(1, 0, 0, 19)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 7
	b.ZIndex = 14
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)

	table.insert(refreshFns, function()
		local th = getTheme()
		local on = feat.get()
		b.BackgroundColor3 = on and th.Panel or th.Bg
		b.TextColor3 = on and th.On or th.Off
		b.Text = string.format("%s: %s", feat.short, on and "ON" or "OFF")
	end)

	b.MouseButton1Click:Connect(function()
		feat.set(not feat.get())
		if feat.onChange then feat.onChange() end
		refreshAll()
	end)
end

-- Populate ESP Tab
addTinyToggle(pEsp, featureRegistry[1]) -- ESP ALL
addTinyToggle(pEsp, featureRegistry[2]) -- Brainrot ESP
addTinyToggle(pEsp, featureRegistry[3]) -- Base Timers
addTinyToggle(pEsp, featureRegistry[4]) -- Auto Allow Base

-- Populate Move Tab
addTinyToggle(pMove, featureRegistry[5])  -- Speed Boost Bypass
addTinyToggle(pMove, featureRegistry[6])  -- Auto Platform
addTinyToggle(pMove, featureRegistry[7])  -- Auto Grab Brainrot
addTinyToggle(pMove, featureRegistry[8])  -- Spin Fast
addTinyToggle(pMove, featureRegistry[9])  -- Invisible
addTinyToggle(pMove, featureRegistry[10]) -- Desync Dot
addTinyToggle(pMove, featureRegistry[11]) -- VIP Head Tag
addTinyToggle(pMove, featureRegistry[12]) -- Center Discord Link Tag

-- Populate Guard Tab + Pop-Out GUIs
addTinyToggle(pGuard, featureRegistry[13]) -- Anti Ragdoll
addTinyToggle(pGuard, featureRegistry[14]) -- Anti Bee
addTinyToggle(pGuard, featureRegistry[15]) -- Anti Die / No Die
addTinyToggle(pGuard, featureRegistry[16]) -- Anti Kick
addTinyToggle(pGuard, featureRegistry[17]) -- Anti Lag Back
addTinyToggle(pGuard, featureRegistry[18]) -- Anti Ban
addTinyToggle(pGuard, featureRegistry[19]) -- Infinite Jump
addTinyToggle(pGuard, featureRegistry[20]) -- Anti Bypass

local function makePopoutTrigger(parent, text, targetFrame)
	local btn = Instance.new("TextButton", parent)
	btn.Size = UDim2.new(1, 0, 0, 19)
	btn.Font = Enum.Font.GothamBlack
	btn.TextSize = 7
	btn.Text = text
	btn.ZIndex = 14
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	table.insert(refreshFns, function()
		local th = getTheme()
		btn.BackgroundColor3 = th.Panel
		btn.TextColor3 = th.Accent
	end)
	btn.MouseButton1Click:Connect(function()
		targetFrame.Visible = not targetFrame.Visible
	end)
	return btn
end

makePopoutTrigger(pGuard, "OPEN PANEL", AdminPop)
makePopoutTrigger(pGuard, "AUTO BLOCK GUI", BlockPop)
makePopoutTrigger(pGuard, "LAGGER GUI", LagPop)

-- Populate UI Tab
makePopoutTrigger(pUi, "CHOOSE SIDE BTNS", SidePickPop)

for _, feat in ipairs(featureRegistry) do
	local pb = Instance.new("TextButton", SidePickBody)
	pb.Size = UDim2.new(1, 0, 0, 17)
	pb.Font = Enum.Font.GothamBold
	pb.TextSize = 7
	pb.ZIndex = 26
	Instance.new("UICorner", pb).CornerRadius = UDim.new(0, 4)
	pinBtnRefs[feat.key] = { btn = pb, feat = feat }
	pb.MouseButton1Click:Connect(function()
		State.SidePinned[feat.key] = not State.SidePinned[feat.key]
		rebuildSideDock()
		refreshAll()
	end)
end

local CopyDiscordBtn = Instance.new("TextButton", pUi)
CopyDiscordBtn.Size = UDim2.new(1, 0, 0, 19)
CopyDiscordBtn.Font = Enum.Font.GothamBlack
CopyDiscordBtn.TextSize = 7
CopyDiscordBtn.Text = "COPY DISCORD LINK"
CopyDiscordBtn.ZIndex = 14
Instance.new("UICorner", CopyDiscordBtn).CornerRadius = UDim.new(0, 4)
CopyDiscordBtn.MouseButton1Click:Connect(function()
	if typeof(setclipboard) == "function" then
		pcall(setclipboard, DISCORD_INVITE)
		setStatus("COPIED INVITE")
	else
		setStatus("n5T9y2Y9c")
	end
end)

local ThemeBtn = Instance.new("TextButton", pUi)
ThemeBtn.Size = UDim2.new(1, 0, 0, 19)
ThemeBtn.Font = Enum.Font.GothamBlack
ThemeBtn.TextSize = 7
ThemeBtn.ZIndex = 14
Instance.new("UICorner", ThemeBtn).CornerRadius = UDim.new(0, 4)
local themeOrder = { "Frost", "Crimson", "Gold", "Neon" }
ThemeBtn.MouseButton1Click:Connect(function()
	local idx = table.find(themeOrder, State.ThemeName) or 1
	State.ThemeName = themeOrder[(idx % #themeOrder) + 1]
	refreshAll()
end)

local StyleBtn = Instance.new("TextButton", pUi)
StyleBtn.Size = UDim2.new(1, 0, 0, 19)
StyleBtn.Font = Enum.Font.GothamBlack
StyleBtn.TextSize = 7
StyleBtn.ZIndex = 14
Instance.new("UICorner", StyleBtn).CornerRadius = UDim.new(0, 4)
local styleOrder = { "Tiny3D", "Sharp", "Pill" }
StyleBtn.MouseButton1Click:Connect(function()
	local idx = table.find(styleOrder, State.StyleName) or 1
	State.StyleName = styleOrder[(idx % #styleOrder) + 1]
	refreshAll()
end)

local SaveBtn = Instance.new("TextButton", pUi)
SaveBtn.Size = UDim2.new(1, 0, 0, 19)
SaveBtn.Font = Enum.Font.GothamBlack
SaveBtn.TextSize = 7
SaveBtn.Text = "SAVE SETTINGS"
SaveBtn.ZIndex = 14
Instance.new("UICorner", SaveBtn).CornerRadius = UDim.new(0, 4)
SaveBtn.MouseButton1Click:Connect(saveSettings)

-- Status Bar
local StatusBar = Instance.new("TextLabel", Main)
StatusBar.Size = UDim2.new(1, -6, 0, 15)
StatusBar.Position = UDim2.new(0, 3, 1, -18)
StatusBar.Font = Enum.Font.GothamBlack
StatusBar.TextSize = 7
StatusBar.Text = State.Status
StatusBar.ZIndex = 14
Instance.new("UICorner", StatusBar).CornerRadius = UDim.new(0, 4)
statusLblRef = StatusBar

table.insert(refreshFns, function()
	local th = getTheme()
	Main.BackgroundColor3 = th.Bg
	applyBoxStyle(Main)
	Header.BackgroundColor3 = th.Panel
	TitleLbl.TextColor3 = th.Accent
	MinBtn.BackgroundColor3 = th.Danger
	MinBtn.TextColor3 = th.Text

	SideDock.BackgroundColor3 = th.Bg
	applyBoxStyle(SideDock)

	ReopenBtn.BackgroundColor3 = th.Panel
	ReopenBtn.TextColor3 = th.Accent
	applyBoxStyle(ReopenBtn)

	for _, pop in ipairs({ AdminPop, BlockPop, LagPop, SidePickPop }) do
		pop.BackgroundColor3 = th.Bg
		applyBoxStyle(pop)
	end
	for _, hd in ipairs({ AdminHd, BlockHd, LagHd, SidePickHd }) do
		hd.BackgroundColor3 = th.Panel
	end
	for _, tl in ipairs({ AdminTl, BlockTl, LagTl, SidePickTl }) do
		tl.TextColor3 = th.Accent
	end
	for _, cb in ipairs({ AdminCb, BlockCb, LagCb, SidePickCb }) do
		cb.BackgroundColor3 = th.Danger
		cb.TextColor3 = th.Text
	end

	spamToggleBtn.BackgroundColor3 = State.AdminSpam and th.On or th.Panel
	spamToggleBtn.TextColor3 = State.AdminSpam and th.Bg or th.Text
	spamToggleBtn.Text = State.AdminSpam and "SPAMMER: ON" or "SPAMMER: OFF"

	NameBox.BackgroundColor3 = th.Panel
	NameBox.TextColor3 = th.Text
	AddBlockBtn.BackgroundColor3 = th.Panel
	AddBlockBtn.TextColor3 = th.Accent
	BlockListLbl.TextColor3 = th.Text

	TriggerLagBtn.BackgroundColor3 = th.Danger
	TriggerLagBtn.TextColor3 = th.Text
	ClearLagBtn.BackgroundColor3 = th.Panel
	ClearLagBtn.TextColor3 = th.Accent

	CopyDiscordBtn.BackgroundColor3 = th.Panel
	CopyDiscordBtn.TextColor3 = th.Accent

	ThemeBtn.BackgroundColor3 = th.Panel
	ThemeBtn.TextColor3 = th.Accent
	ThemeBtn.Text = "COLOR: " .. string.upper(State.ThemeName)

	StyleBtn.BackgroundColor3 = th.Panel
	StyleBtn.TextColor3 = th.Accent
	StyleBtn.Text = "STYLE: " .. string.upper(State.StyleName)

	SaveBtn.BackgroundColor3 = th.Panel
	SaveBtn.TextColor3 = th.On

	StatusBar.BackgroundColor3 = th.Panel
	StatusBar.TextColor3 = th.Accent

	for k, tb in pairs(tabBtns) do
		local act = (State.ActiveTab == k)
		tb.BackgroundColor3 = act and th.Accent or th.Panel
		tb.TextColor3 = act and th.Bg or th.Text
	end

	for key, ref in pairs(pinBtnRefs) do
		local pinned = State.SidePinned[key]
		ref.btn.BackgroundColor3 = pinned and th.Panel or th.Bg
		ref.btn.TextColor3 = pinned and th.On or th.Off
		ref.btn.Text = string.format("%s: %s", ref.feat.short, pinned and "SIDE" or "OFF")
	end

	rebuildSideDock()
end)

refreshAll()

RunService.Heartbeat:Connect(function(dt)
	stepHeadCenterAndDesync()
	stepMovementAndGuards(dt)
	stepSurvivalAndBody(dt)
	stepAutoPlatform(dt)
	stepAutoGrabBrainrot()
	stepAutoAllowBase()
	stepEspSystems()
	stepAutoBlock()
	stepAdminSpam()
end)
