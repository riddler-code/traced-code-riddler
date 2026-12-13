-- [[ SAINT CODE-REDEEMER — FULL UI & BANNER INTEGRATION ]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:WaitForChild("PlayerGui")

local BANNER_ASSET_ID = "rbxassetid://129723385739097"

local theme = {
	bg = Color3.fromRGB(14, 14, 17),
	card = Color3.fromRGB(22, 22, 27),
	cardAlt = Color3.fromRGB(28, 28, 34),
	stroke = Color3.fromRGB(48, 44, 34),
	gold = Color3.fromRGB(224, 174, 48),
	goldHi = Color3.fromRGB(252, 208, 76),
	txt = Color3.fromRGB(240, 238, 232),
	muted = Color3.fromRGB(155, 152, 144),
	ok = Color3.fromRGB(45, 185, 95),
	bad = Color3.fromRGB(215, 65, 65),
}

local fontBlack = Enum.Font.GothamBlack
local fontBold = Enum.Font.GothamBold
local fontSemi = Enum.Font.GothamSemibold
local fontCode = Enum.Font.Code

local ScreenGui, Main, statusDot, statusLabel, countLabel, perfLabel, testInput, sendBtn, startBtn, logContainer, setStatus

local function createInstance(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function addCorner(inst, radius)
	return createInstance("UICorner", {
		CornerRadius = UDim.new(0, radius or 8),
	}, inst)
end

local function addStroke(inst, color, thickness, transparency)
	return createInstance("UIStroke", {
		Color = color or theme.stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inst)
end

local function createLabel(text, size, color, font, alignX, parent)
	return createInstance("TextLabel", {
		Text = text or "",
		TextSize = size or 13,
		TextColor3 = color or theme.txt,
		Font = font or fontSemi,
		TextXAlignment = alignX or Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)
end

local function getUiScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local base = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.72, 1.15)
	if isTouch then
		base = math.clamp(base * 1.05, 0.75, 1.1)
	end
	return base
end

local function clearOldGui()
	local targets = { PlayerGui, CoreGui }
	for _, container in ipairs(targets) do
		local ok, old = pcall(function()
			return container and container:FindFirstChild("SaintCodeRedeemerUI")
		end)
		if ok and old then
			pcall(function()
				old:Destroy()
			end)
		end
	end
end

clearOldGui()

ScreenGui = createInstance("ScreenGui", {
	Name = "SaintCodeRedeemerUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})

local parented = pcall(function()
	ScreenGui.Parent = CoreGui
end)
if not parented or not ScreenGui.Parent then
	ScreenGui.Parent = PlayerGui
end

Main = createInstance("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(360, 470),
	Position = UDim2.new(0.62, 0, 0.1, 0),
	BackgroundColor3 = theme.bg,
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
	ZIndex = 1,
}, ScreenGui)
addCorner(Main, 12)
addStroke(Main, theme.gold, 1.2, 0.25)

local uiScale = createInstance("UIScale", {
	Scale = getUiScale(),
}, Main)

-- Efek Salju Jatuh (Falling Snow) di Latar Belakang
local snowLayer = createInstance("Frame", {
	Name = "SnowLayer",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 1,
}, Main)

local snowflakes = {}
for i = 1, 18 do
	local sz = math.random(2, 4)
	local flake = createInstance("Frame", {
		Size = UDim2.fromOffset(sz, sz),
		Position = UDim2.new(math.random(), 0, math.random(), 0),
		BackgroundColor3 = Color3.fromRGB(255, 250, 230),
		BackgroundTransparency = math.random(35, 70) / 100,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, snowLayer)
	addCorner(flake, sz)
	table.insert(snowflakes, {
		obj = flake,
		speedY = math.random(14, 34),
		driftX = math.random(-10, 10),
		phase = math.random() * math.pi * 2,
	})
end

-- Header Banner (Menggunakan ImageLabel Tanpa Overlay Penghalang)
local header = createInstance("Frame", {
	Name = "Header",
	Size = UDim2.new(1, -12, 0, 68),
	Position = UDim2.fromOffset(6, 6),
	BackgroundColor3 = Color3.fromRGB(16, 15, 13),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 2,
}, Main)
addCorner(header, 11)
addStroke(header, theme.gold, 1.2, 0.35)

local bannerImg = createInstance("ImageLabel", {
	Name = "BannerArt",
	Size = UDim2.fromScale(1, 1),
	Position = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Image = BANNER_ASSET_ID,
	ScaleType = Enum.ScaleType.Crop,
	ImageTransparency = 0,
	ZIndex = 2,
}, header)

local mainTitle = createLabel("Saint Code-Redeemer", 16, theme.goldHi, fontBlack, Enum.TextXAlignment.Left, header)
mainTitle.Size = UDim2.new(1, -85, 0, 22)
mainTitle.Position = UDim2.fromOffset(12, 12)
mainTitle.ZIndex = 4
addStroke(mainTitle, Color3.fromRGB(0, 0, 0), 1, 0.2)

local subTitle = createLabel("discord.gg/sainthub", 11, theme.txt, fontBold, Enum.TextXAlignment.Left, header)
subTitle.Size = UDim2.new(1, -85, 0, 16)
subTitle.Position = UDim2.fromOffset(12, 36)
subTitle.ZIndex = 4
addStroke(subTitle, Color3.fromRGB(0, 0, 0), 1, 0.25)

-- Tombol Settings & Minimize di Kanan Atas Header
local settingsBtn = createInstance("TextButton", {
	Name = "SettingsBtn",
	Text = "⚙",
	TextSize = 15,
	TextColor3 = theme.goldHi,
	Font = fontBold,
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -66, 0, 10),
	BackgroundColor3 = theme.card,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ZIndex = 5,
}, header)
addCorner(settingsBtn, 7)
addStroke(settingsBtn, theme.gold, 1, 0.4)

local isMinimized = false
local minBtn = createInstance("TextButton", {
	Name = "MinimizeBtn",
	Text = "-",
	TextSize = 16,
	TextColor3 = theme.txt,
	Font = fontBlack,
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -34, 0, 10),
	BackgroundColor3 = theme.card,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ZIndex = 5,
}, header)
addCorner(minBtn, 7)
addStroke(minBtn, theme.stroke, 1, 0.3)

-- Body Container
local body = createInstance("Frame", {
	Name = "Body",
	Size = UDim2.new(1, -12, 1, -82),
	Position = UDim2.fromOffset(6, 78),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, Main)

-- Baris Status & Counter
local statusBar = createInstance("Frame", {
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundColor3 = theme.card,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	ZIndex = 3,
}, body)
addCorner(statusBar, 7)

statusDot = createInstance("Frame", {
	Size = UDim2.fromOffset(8, 8),
	Position = UDim2.new(0, 10, 0.5, -4),
	BackgroundColor3 = theme.gold,
	BorderSizePixel = 0,
	ZIndex = 4,
}, statusBar)
addCorner(statusDot, 8)

statusLabel = createLabel("IDLE", 11, theme.txt, fontBold, Enum.TextXAlignment.Left, statusBar)
statusLabel.Size = UDim2.new(0.6, -24, 1, 0)
statusLabel.Position = UDim2.fromOffset(24, 0)
statusLabel.ZIndex = 4

countLabel = createLabel("0/4", 11, theme.muted, fontBold, Enum.TextXAlignment.Right, statusBar)
countLabel.Size = UDim2.new(0.4, -10, 1, 0)
countLabel.Position = UDim2.new(0.6, 0, 0, 0)
countLabel.ZIndex = 4

-- Baris FPS & Ping
local perfBar = createInstance("Frame", {
	Size = UDim2.new(1, 0, 0, 26),
	Position = UDim2.fromOffset(0, 30),
	BackgroundColor3 = theme.card,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	ZIndex = 3,
}, body)
addCorner(perfBar, 7)

local pingTitle = createLabel("Ping:", 11, theme.muted, fontSemi, Enum.TextXAlignment.Left, perfBar)
pingTitle.Size = UDim2.new(0.35, -10, 1, 0)
pingTitle.Position = UDim2.fromOffset(10, 0)
pingTitle.ZIndex = 4

perfLabel = createLabel("60 fps • 45 ms", 11, theme.goldHi, fontBold, Enum.TextXAlignment.Right, perfBar)
perfLabel.Size = UDim2.new(0.65, -10, 1, 0)
perfLabel.Position = UDim2.new(0.35, 0, 0, 0)
perfLabel.ZIndex = 4

-- Tombol START
startBtn = createInstance("TextButton", {
	Name = "StartBtn",
	Text = "START",
	TextSize = 13,
	TextColor3 = Color3.fromRGB(16, 14, 10),
	Font = fontBlack,
	Size = UDim2.new(1, 0, 0, 34),
	Position = UDim2.new(1, 0, 0, 0), -- disesuaikan di bawah
	BackgroundColor3 = theme.gold,
	BorderSizePixel = 0,
	ZIndex = 3,
}, body)
startBtn.Position = UDim2.new(0, 0, 1, -138)
addCorner(startBtn, 8)

-- Panel LOG
local logPanel = createInstance("Frame", {
	Name = "LogPanel",
	Size = UDim2.new(1, 0, 0, 98),
	Position = UDim2.new(0, 0, 1, -98),
	BackgroundColor3 = theme.card,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ZIndex = 3,
}, body)
addCorner(logPanel, 8)
addStroke(logPanel, theme.stroke, 1, 0.35)

local logTitle = createLabel("LOG", 10, theme.goldHi, fontBold, Enum.TextXAlignment.Left, logPanel)
logTitle.Size = UDim2.new(1, -16, 0, 16)
logTitle.Position = UDim2.fromOffset(8, 4)
logTitle.ZIndex = 4

logContainer = createInstance("ScrollingFrame", {
	Name = "LogContainer",
	Size = UDim2.new(1, -12, 1, -24),
	Position = UDim2.fromOffset(6, 20),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 4,
}, logPanel)

createInstance("UIListLayout", {
	Padding = UDim.new(0, 2),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, logContainer)

setStatus = function(text, stateKind)
	if statusLabel then
		statusLabel.Text = tostring(text or "IDLE")
	end
	if statusDot then
		if stateKind == "ok" then
			statusDot.BackgroundColor3 = theme.ok
		elseif stateKind == "bad" then
			statusDot.BackgroundColor3 = theme.bad
		else
			statusDot.BackgroundColor3 = theme.gold
		end
	end
end

-- Drag Header (Support Touch & Mouse)
local dragging, dragStart, startPos = false, nil, nil
header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = Main.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		local s = uiScale.Scale > 0 and uiScale.Scale or 1
		Main.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + (delta.X / s),
			startPos.Y.Scale,
			startPos.Y.Offset + (delta.Y / s)
		)
	end
end)

-- Minimize Toggle
minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	minBtn.Text = isMinimized and "+" or "-"
	body.Visible = not isMinimized
	local targetSize = isMinimized and UDim2.fromOffset(360, 80) or UDim2.fromOffset(360, 470)
	TweenService:Create(Main, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = targetSize,
	}):Play()
end)

-- Loop Animasi Salju, FPS & Ping
local fpsAccum, fpsFrames = 0, 0
RunService.RenderStepped:Connect(function(dt)
	uiScale.Scale = getUiScale()

	fpsAccum += dt
	fpsFrames += 1
	if fpsAccum >= 0.5 then
		local fps = math.round(fpsFrames / fpsAccum)
		local pingMs = 0
		pcall(function()
			local statsItem = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]
			if statsItem then
				pingMs = math.round(statsItem:GetValue())
			end
		end)
		if perfLabel then
			perfLabel.Text = string.format("%d fps • %d ms", fps, pingMs)
		end
		fpsAccum = 0
		fpsFrames = 0
	end

	local now = os.clock()
	for _, f in ipairs(snowflakes) do
		local pos = f.obj.Position
		local nextY = pos.Y.Scale + ((f.speedY * dt) / 470)
		local nextX = pos.X.Scale + (((f.driftX + math.sin(now * 2 + f.phase) * 6) * dt) / 360)
		if nextY > 1.05 then
			nextY = -0.05
			nextX = math.random()
		end
		if nextX > 1.05 then
			nextX = -0.05
		elseif nextX < -0.05 then
			nextX = 1.05
		end
		f.obj.Position = UDim2.fromScale(nextX, nextY)
	end
end)

-- [[ TEMPELKAN BAGIAN LOGIKA FITUR UTAMA / REDEEM / LISTENER KAMU DI SINI ]]
setStatus("READY", "ok")
