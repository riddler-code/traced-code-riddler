--[[
    SAINT CODE-REDEEMER — Complete Merged Full Script
    (Header Banner 1486.png + Falling Snow + Soft Rounded UI + setStatus Fix)
]]

local ReplicatedStorage, UserInputService, localPlayer, playerGui, net, RunService, localPlayerRef, playerGuiRef, keyboardEnabled, isTouchOnly
local getUiScale, currentScale, spamInterval, wordMode, confirmDelay, isListening, autoRedeem, autoType, manualMode
local isSpamming, spamThread, spamCount, wordTarget, listenKey, redeemKey, rebindingTarget, capturedWords, lastCapturedText, notifyRemote
local usingFallbackNet, autoListen, spamOnListen, showKeybinds, ignoreSystem, handleIncomingMessage, stripRichText, trimString
local copyToClipboard, extractWords, extractSingleCode, extractTriggeredCode, findNotifyRemote, fillCodeBox, submitCode, eventBlocker, theme, fontMedium
local fontBold, fontBlack, createInstance, addCorner, addStroke, tweenObj, createLabel, createWindow, createSecondaryBtn, createPrimaryBtn
local ScreenGui, Main, statusDot, statusLabel, countLabel, perfLabel, testInput, sendBtn, startBtn, logContainer, setStatus
local logEntries, updateLog, SettingsWin, configTable

-- ============================================================================
-- 1. SERVICES, CONFIGURATION & CORE PARSER / REDEEMER UTILITIES
-- ============================================================================
do
	local isMinimized, mainExpandedHeight, antiRagdollData

	local cloneref_ = cloneref or function(obj) return obj end
	local Players = cloneref_(game:GetService("Players"))
	ReplicatedStorage = cloneref_(game:GetService("ReplicatedStorage"))
	UserInputService = cloneref_(game:GetService("UserInputService"))
	local TweenService = cloneref_(game:GetService("TweenService"))
	local Stats = cloneref_(game:GetService("Stats"))

	localPlayer = Players.LocalPlayer
	playerGui = localPlayer:WaitForChild("PlayerGui")
	net = ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Net")
	RunService = cloneref_(game:GetService("RunService"))

	localPlayerRef = localPlayer
	playerGuiRef = playerGui

	local getupvalues_ = debug and debug.getupvalues or getupvalues
	local getconnections_ = getconnections or (debug and debug.getconnections)
	local setupvalue_ = debug and debug.setupvalue or setupvalue
	local writeClipboard = setclipboard or toclipboard or (syn and syn.write_clipboard)

	keyboardEnabled = UserInputService.KeyboardEnabled
	isTouchOnly = UserInputService.TouchEnabled and not keyboardEnabled

	getUiScale = function()
		if not isTouchOnly then
			return 1
		end
		local cam = workspace.CurrentCamera
		local vpY = cam and cam.ViewportSize.Y or 600
		local uiSize = _G.__RdmCfgStr and _G.__RdmCfgStr("uiSize", "MEDIUM") or "MEDIUM"
		local mult = uiSize == "BIG" and 1.15 or uiSize == "SMALL" and 0.8 or 1
		return math.clamp(vpY * 0.88 / 580, 0.5, 1.3) * mult
	end
	currentScale = getUiScale()

	-- Persistent Configuration Reader & Writer
	do
		local savedCfg = {}
		if readfile and isfile then
			local ok, result = pcall(function()
				if isfile("redeemer_settings.txt") then
					return readfile("redeemer_settings.txt")
				end
			end)
			if ok and type(result) == "string" then
				for line in result:gmatch("[^\n]+") do
					local k, v = line:match("^(%w+)=(.*)$")
					if k then
						savedCfg[k] = v
					end
				end
			end
		end
		_G.__RdmCfgBool = function(k, def)
			local v = savedCfg[k]
			if v == "1" then return true end
			if v == "0" then return false end
			return def
		end
		_G.__RdmCfgStr = function(k, def)
			local v = savedCfg[k]
			return (type(v) == "string" and v ~= "") and v or def
		end
		_G.__RdmCfgSet = function(k, v)
			savedCfg[k] = type(v) == "boolean" and (v and "1" or "0") or tostring(v)
			if not writefile then return end
			local lines = {}
			for key, val in pairs(savedCfg) do
				lines[#lines + 1] = key .. "=" .. tostring(val)
			end
			table.sort(lines)
			pcall(writefile, "redeemer_settings.txt", table.concat(lines, "\n"))
		end
	end

	configTable = {
		listenKey = Enum.KeyCode.F,
		maxFeed = 36,
	}
	local speedMap = { MAX = 0.15 }
	spamInterval = speedMap[_G.__RdmCfgStr("speed", "MAX")] or speedMap.MAX
	wordMode = _G.__RdmCfgBool("wordMode", false)
	confirmDelay = 0.5
	isListening = false
	autoRedeem = _G.__RdmCfgBool("autoRedeem", true)
	autoType = _G.__RdmCfgBool("autoType", true)
	manualMode = _G.__RdmCfgBool("manual", false)
	isSpamming = false
	spamThread = nil
	spamCount = 0
	wordTarget = 4
	listenKey = configTable.listenKey
	redeemKey = Enum.KeyCode.G
	rebindingTarget = nil
	capturedWords = {}
	lastCapturedText = nil
	notifyRemote = nil
	usingFallbackNet = false
	autoListen = _G.__RdmCfgBool("autoListen", true)
	spamOnListen = _G.__RdmCfgBool("spamOnListen", true)
	showKeybinds = _G.__RdmCfgBool("showKeybinds", keyboardEnabled)
	ignoreSystem = _G.__RdmCfgBool("ignoreSystem", true)
	_G.__RdmDuo = _G.__RdmCfgBool("duo", false)

	_G.__SabClassifyDrop = function(msg)
		local str = tostring(msg or "")
		local lower = str:lower()
		local words = {}
		for w in str:gmatch("[%w']+") do
			words[#words + 1] = w
		end
		local count = #words
		if count == 0 then return nil end
		local padded = " " .. lower:gsub("[^%w]", " ") .. " "
		if lower:find("?", 1, true) then return "riddle" end
		for _, kw in ipairs({ " what ", " how ", " which ", " whose ", " when ", " who ", " whats ", " where ", " why ", " guess ", " riddle ", " answer " }) do
			if padded:find(kw, 1, true) then return "riddle" end
		end
		if padded:find(" my ", 1, true) then return "riddle" end
		if count >= 2 and (padded:find(" plus ", 1, true) or lower:find("+", 1, true)) then return "riddle" end
		if count >= 4 and padded:find(" and ", 1, true) then return "riddle" end
		if lower:find("code", 1, true) then return "code" end
		for _, kw in ipairs({ " redeem ", " type ", " enter ", " claim " }) do
			if padded:find(kw, 1, true) then return "code" end
		end
		if count >= 7 then return "riddle" end
		if count == 1 then return "code" end
		if count <= 3 then
			local hits = 0
			for _, w in ipairs(words) do
				if #w >= 3 and ((w == w:upper() and w:match("%a")) or w:match("%d")) then
					hits += 1
				end
			end
			if hits == count then return "code" end
		end
		return nil
	end

	stripRichText = function(s)
		if type(s) ~= "string" then return tostring(s) end
		return (s:gsub("<[^>]->", ""))
	end
	trimString = function(s)
		return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
	end
	copyToClipboard = function(s)
		if not writeClipboard then return false end
		return (pcall(writeClipboard, s))
	end
	extractWords = function(s)
		local out = {}
		for w in s:gmatch("[%w_]+") do
			out[#out + 1] = w
		end
		return out
	end
	extractSingleCode = function(s)
		local found = nil
		for w in s:gmatch("[%w_]+") do
			if #w >= 4 and w:match("%a") and (w:match("%u") or w:match("%d")) then
				found = w
			end
		end
		if found then return found end
		for w in s:gmatch("[%w_]+") do
			if #w >= 4 then return w end
		end
	end

	-- Trigger Phrase & Code Extractor
	do
		local matcher = {
			leads = { "use", "using", "redeem", "type", "enter", "claim", "with", "grab", "got", "here is", "heres", "here's", "there is", "theres", "there's" },
			articles = { "", "the%s+", "a%s+", "an%s+", "this%s+", "your%s+", "new%s+" },
			patterns = { "code%s+is", "codes?%s+are", "code%s+for", "code%s+to%s+use", "code%s*[:%-]", "new%s+code", "free%s+code", "secret%s+code", "working%s+code", "another%s+code" },
			names = { "sammy" },
		}
		for _, lead in ipairs(matcher.leads) do
			local l = lead:gsub("%s+", "%%s+")
			for _, art in ipairs(matcher.articles) do
				matcher.patterns[#matcher.patterns + 1] = l .. "%s+" .. art .. "code"
			end
		end
		local function sliceAfter(str)
			for idx, word in str:gmatch("()([%w_]+)") do
				if #word >= 4 and word:match("%a") and (word:match("%u") or word:match("%d")) then
					return str:sub(idx)
				end
			end
		end
		extractTriggeredCode = function(str)
			local lower = str:lower()
			local bestEnd = nil
			local isName = nil
			local function scan(pat, plain, nameFlag)
				local pos = 1
				while true do
					local ok, s, e = pcall(string.find, lower, pat, pos, plain)
					if ok and s then
						if not bestEnd or e > bestEnd then
							bestEnd = e
							isName = nameFlag
						end
						pos = e + 1
					else
						break
					end
				end
			end
			for _, pat in ipairs(matcher.patterns) do
				scan(pat, false, false)
			end
			if lower:find("code") then
				for _, nm in ipairs(matcher.names) do
					scan(nm:lower(), true, true)
				end
			end
			if not bestEnd then return nil end
			local tail = str:sub(bestEnd + 1)
			local sliced = sliceAfter(tail)
			if isName then return sliced end
			return sliced or ""
		end
	end

	-- NotificationController Remote Lookup
	findNotifyRemote = function()
		local ok, mod = pcall(function()
			return require(ReplicatedStorage.Controllers:FindFirstChild("NotificationController", true))
		end)
		if ok and type(mod) == "table" and type(mod.Start) == "function" and getupvalues_ then
			local ok2, ups = pcall(getupvalues_, mod.Start)
			if ok2 and ups then
				for _, v in pairs(ups) do
					if typeof(v) == "Instance" and (v:IsA("RemoteEvent") or v:IsA("RemoteFunction") or v:IsA("UnreliableRemoteEvent")) and v.Parent == net then
						return v
					end
				end
			end
		end
	end

	-- Code Box Auto-Filler & Submitter
	do
		local function getGameCodeBox()
			local codes = playerGui:FindFirstChild("Codes")
			if not codes then return nil end
			local box = (codes:FindFirstChild("Codes") or codes):FindFirstChild("Main")
			box = box and box:FindFirstChild("TextBox")
			if box and box:IsA("TextBox") then return box end
			for _, d in ipairs(codes:GetDescendants()) do
				if d:IsA("TextBox") then return d end
			end
		end
		local function getGameConfirmBtn()
			local codes = playerGui:FindFirstChild("Codes")
			if not codes then return nil end
			local root = codes:FindFirstChild("Codes") or codes
			local btn = (root:FindFirstChild("Main") or root):FindFirstChild("Confirm")
			if btn and (btn:IsA("ImageButton") or btn:IsA("TextButton")) then return btn end
			local fallback = nil
			for _, d in ipairs(codes:GetDescendants()) do
				if d:IsA("ImageButton") or d:IsA("TextButton") then
					local nm = d.Name:lower()
					if nm:find("confirm") or nm:find("submit") or nm:find("redeem") or nm:find("enter") then
						return d
					end
					fallback = fallback or d
				end
			end
			return fallback
		end
		local function clearDebounce(fn, depth)
			if not (fn and setupvalue_ and getupvalues_) then return end
			depth = depth or 1
			local ok, ups = pcall(getupvalues_, fn)
			if ok and type(ups) == "table" then
				for k, v in pairs(ups) do
					if type(v) == "boolean" then
						pcall(setupvalue_, fn, k, false)
					elseif type(v) == "function" and depth > 0 then
						clearDebounce(v, depth - 1)
					end
				end
			end
		end
		local function fireSignalConnections(sig, ...)
			if not getconnections_ then return false end
			local ok, conns = pcall(getconnections_, sig)
			if not ok or type(conns) ~= "table" or #conns == 0 then return false end
			local args = table.pack(...)
			local fired = false
			for _, conn in ipairs(conns) do
				if conn.Enabled ~= false then
					local fn = nil
					pcall(function() fn = conn.Function end)
					clearDebounce(fn)
					local ok2
					if fn then
						ok2 = pcall(task.spawn, fn, table.unpack(args, 1, args.n))
					else
						ok2 = pcall(function() conn:Fire(table.unpack(args, 1, args.n)) end)
					end
					fired = fired or ok2
				end
			end
			return fired
		end
		fillCodeBox = function(text)
			if type(text) ~= "string" or text == "" then return end
			local box = getGameCodeBox()
			if not box then return end
			pcall(function()
				if box.Text ~= text then box.Text = text end
			end)
		end
		submitCode = function(text)
			if getconnections_ then
				local box = getGameCodeBox()
				if not box then return false, "code box not found" end
				pcall(function()
					box.Text = text
					box.Active = true
					box.Selectable = true
				end)
				local btn = getGameConfirmBtn()
				local ok = false
				if btn then
					ok = fireSignalConnections(btn.MouseButton1Click) or false
					ok = fireSignalConnections(btn.Activated) or ok
				end
				if not ok then
					ok = fireSignalConnections(box.FocusLost, true) or ok
				end
				return ok, ok and "submitted" or "no submit control"
			end
			local box = getGameCodeBox()
			if not box then return false, "code box not found" end
			if not pcall(function()
				box.Text = text
				box:CaptureFocus()
			end) then
				return false, "focus failed"
			end
			task.wait(0.1)
			local ok = pcall(function() box:ReleaseFocus(true) end)
			return ok, ok and "submitted" or "release failed"
		end
	end

	-- EventController Blocker
	eventBlocker = {
		ready = false,
		why = "EventController unavailable",
		IsBlocked = function() return false end,
	}
	do
		local function getCtrl(name)
			local c = ReplicatedStorage:FindFirstChild("Controllers")
			c = c and c:FindFirstChild(name, true)
			if not (c and c:IsA("ModuleScript")) then return nil end
			local ok, mod = pcall(require, c)
			if ok and type(mod) == "table" then return mod end
		end
		local EventCtrl = getCtrl("EventController")
		local EffectCtrl = getCtrl("EffectController")
		if EventCtrl and type(EventCtrl.Events) == "table" and type(EventCtrl.Execute) == "function" then
			local state = _G.__BrainrotEventTool or {}
			_G.__BrainrotEventTool = state
			state.origExecute = state.origExecute or EventCtrl.Execute
			state.origGetActive = state.origGetActive or EventCtrl.GetActiveEvents
			if EffectCtrl then state.origRun = state.origRun or EffectCtrl.Run end
			state.fakes = state.fakes or {}
			state.capture = state.capture or {}
			state.spawned = state.spawned or {}
			state.clearedAttrs = state.clearedAttrs or {}
			state.stashed = state.stashed or {}
			if state.blocked == nil then state.blocked = false end
			eventBlocker.S = state
			eventBlocker.IsBlocked = function() return state.blocked and true or false end

			if not state.shimmed then
				EventCtrl.GetActiveEvents = function(arg)
					local out = {}
					if not state.blocked then
						local ok, res = pcall(state.origGetActive, arg)
						if ok and type(res) == "table" then
							for _, v in pairs(res) do out[#out + 1] = v end
						end
					end
					for _, fake in pairs(state.fakes) do out[#out + 1] = fake end
					return out
				end
				state.shimmed = true
			end

			eventBlocker.Block = function()
				local count = 0
				for k, ev in pairs(EventCtrl.Events) do
					if type(ev) == "table" and rawget(ev, "Active") then
						if not (type(EventCtrl.Cancel) == "function" and pcall(function() return EventCtrl:Cancel(k) end)) then
							rawset(ev, "Active", false)
							rawset(ev, "__started", false)
						end
						count += 1
					end
				end
				if EffectCtrl and type(EffectCtrl.ActiveEffects) == "table" then
					for k in pairs(EffectCtrl.ActiveEffects) do
						EffectCtrl.ActiveEffects[k] = nil
					end
				end
				EventCtrl.Execute = function() return false end
				if EffectCtrl then EffectCtrl.Run = function() return false, false end end
				state.blocked = true
				for _, d in ipairs(workspace:GetDescendants()) do
					if d:IsA("Sound") and d.Playing and d.Looped then
						pcall(function() d:Stop() end)
					end
				end
				return true, ("blocked %d active event(s)"):format(count)
			end

			eventBlocker.Unblock = function()
				EventCtrl.Execute = state.origExecute
				if EffectCtrl and state.origRun then EffectCtrl.Run = state.origRun end
				state.blocked = false
				return true, "unblocked events"
			end
			eventBlocker.ready = true
			eventBlocker.why = nil
		end
	end

	-- ========================================================================
	-- 2. THEME & SOFT ROUNDED UI BUILDERS
	-- ========================================================================
	theme = {
		bg = Color3.fromRGB(14, 14, 17),
		headerTop = Color3.fromRGB(44, 34, 16),
		headerBot = Color3.fromRGB(16, 16, 19),
		panel = Color3.fromRGB(23, 23, 27),
		panel2 = Color3.fromRGB(32, 32, 37),
		line = Color3.fromRGB(48, 48, 54),
		gold = Color3.fromRGB(224, 174, 48),
		goldDark = Color3.fromRGB(178, 132, 30),
		goldHi = Color3.fromRGB(248, 198, 68),
		txt = Color3.fromRGB(242, 242, 245),
		sub = Color3.fromRGB(148, 148, 156),
		on = Color3.fromRGB(52, 200, 92),
		off = Color3.fromRGB(215, 65, 65),
		input = Color3.fromRGB(27, 27, 32),
		logBg = Color3.fromRGB(11, 11, 14),
		snow = Color3.fromRGB(245, 248, 255),
	}
	fontMedium = Enum.Font.GothamMedium
	fontBold = Enum.Font.GothamBold
	fontBlack = Enum.Font.GothamBlack

	createInstance = function(cls, props, parent)
		local inst = Instance.new(cls)
		for k, v in pairs(props or {}) do
			inst[k] = v
		end
		if parent then inst.Parent = parent end
		return inst
	end
	addCorner = function(inst, r)
		createInstance("UICorner", { CornerRadius = UDim.new(0, r or 8) }, inst)
	end
	addStroke = function(inst, col, thick, trans)
		return createInstance("UIStroke", { Color = col or theme.line, Thickness = thick or 1, Transparency = trans or 0.35 }, inst)
	end
	tweenObj = function(inst, dur, props, style)
		TweenService:Create(inst, TweenInfo.new(dur, style or Enum.EasingStyle.Quad), props):Play()
	end
	createLabel = function(text, size, col, font, align, parent)
		return createInstance("TextLabel", {
			BackgroundTransparency = 1,
			Text = text,
			Font = font or fontMedium,
			TextSize = size or 12,
			TextColor3 = col or theme.txt,
			TextXAlignment = align or Enum.TextXAlignment.Left,
		}, parent)
	end

	-- Falling Snow Background Effect inside UI
	local function attachSnowBackground(container, flakeCount, zIdx)
		local snowLayer = createInstance("Frame", {
			Name = "SnowBackground",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = zIdx or 0,
			ClipsDescendants = true,
		}, container)

		local flakes = {}
		for i = 1, (flakeCount or 28) do
			local sz = math.random(2, 5)
			local flake = createInstance("Frame", {
				Size = UDim2.fromOffset(sz, sz),
				Position = UDim2.new(math.random(), 0, math.random(), 0),
				BackgroundColor3 = theme.snow,
				BackgroundTransparency = math.random(35, 75) / 100,
				BorderSizePixel = 0,
				ZIndex = zIdx or 0,
			}, snowLayer)
			addCorner(flake, sz)
			flakes[#flakes + 1] = {
				obj = flake,
				x = math.random(),
				y = math.random(),
				speedY = math.random(35, 95) / 1000,
				driftAmp = math.random(6, 22) / 1000,
				driftFreq = math.random(12, 35) / 10,
				phase = math.random() * math.pi * 2,
			}
		end

		local elapsed = 0
		local conn = RunService.RenderStepped:Connect(function(dt)
			if not container.Parent then return end
			elapsed += dt
			for _, f in ipairs(flakes) do
				f.y += f.speedY * dt
				if f.y > 1.05 then
					f.y = -0.05
					f.x = math.random()
				end
				local sway = math.sin(elapsed * f.driftFreq + f.phase) * f.driftAmp
				f.obj.Position = UDim2.fromScale(math.clamp(f.x + sway, -0.02, 1.02), f.y)
			end
		end)
		return snowLayer, conn
	end

	local function makeDraggable(dragHandle, targetFrame)
		local dragging, dragStart, startPos
		dragHandle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = targetFrame.Position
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
				targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end)
	end

	createWindow = function(name, w, h, titleText)
		local win = createInstance("Frame", {
			Name = name,
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = theme.bg,
			BorderSizePixel = 0,
			Active = true,
			ClipsDescendants = true,
		})
		addCorner(win, 14)
		addStroke(win, theme.line, 1, 0.25)
		attachSnowBackground(win, 14, 0)
		if isTouchOnly then
			createInstance("UIScale", { Name = "WinScale", Scale = currentScale }, win)
		end
		local topBar = createInstance("Frame", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundColor3 = theme.panel,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, win)
		addCorner(topBar, 12)
		local titleLbl = createLabel(titleText, 13, theme.gold, fontBlack, Enum.TextXAlignment.Left, topBar)
		titleLbl.Size = UDim2.new(1, -60, 1, 0)
		titleLbl.Position = UDim2.fromOffset(14, 0)
		titleLbl.ZIndex = 3
		makeDraggable(topBar, win)
		return win, topBar, titleLbl
	end

	createSecondaryBtn = function(text, parent)
		local btn = createInstance("TextButton", {
			BackgroundColor3 = theme.panel2,
			Text = text,
			Font = fontBold,
			TextSize = 11,
			TextColor3 = theme.txt,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, parent)
		addCorner(btn, 7)
		addStroke(btn, theme.line, 1, 0.35)
		return btn
	end

	createPrimaryBtn = function(text, parent)
		local btn = createInstance("TextButton", {
			BackgroundColor3 = theme.gold,
			Text = text,
			Font = fontBlack,
			TextSize = 13,
			TextColor3 = Color3.fromRGB(16, 16, 18),
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, parent)
		addCorner(btn, 8)
		createInstance("UIGradient", {
			Color = ColorSequence.new(theme.goldHi, theme.goldDark),
			Rotation = 90,
		}, btn)
		return btn
	end

	-- Cleanup Previous Instance
	local hui = gethui and gethui() or playerGui
	local oldGui = hui:FindFirstChild("Traced")
	if oldGui then oldGui:Destroy() end

	ScreenGui = createInstance("ScreenGui", {
		Name = "Traced",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 250,
	}, hui)

	-- ========================================================================
	-- 3. MAIN WINDOW ("Saint Code-Redeemer" — Banner 1486.png Style)
	-- ========================================================================
	mainExpandedHeight = 532
	Main = createInstance("Frame", {
		Name = "Main",
		Size = UDim2.fromOffset(332, mainExpandedHeight),
		Position = UDim2.new(1, -352, 0.5, -266),
		BackgroundColor3 = theme.bg,
		BorderSizePixel = 0,
		Active = true,
		ClipsDescendants = true,
	}, ScreenGui)
	addCorner(Main, 14)
	addStroke(Main, theme.line, 1.2, 0.25)
	attachSnowBackground(Main, 30, 0)

	if isTouchOnly then
		createInstance("UIScale", { Name = "WinScale", Scale = currentScale }, Main)
		Main.Position = UDim2.new(1, -math.floor(332 * currentScale) - 8, 0.5, -math.floor(mainExpandedHeight * currentScale / 2))
	end

	-- Header Banner (Gold Lightning & Metallic Ribbon 1486.png)
	local header = createInstance("Frame", {
		Size = UDim2.new(1, -12, 0, 68),
		Position = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Color3.fromRGB(16, 15, 13),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	}, Main)
	addCorner(header, 11)
	addStroke(header, Color3.fromRGB(224, 174, 48), 1.2, 0.35)

	-- Ganti '0' dengan Asset ID Roblox gambar 1486.png setelah di-upload
	local BANNER_ASSET_ID = "rbxassetid://0"

	createInstance("ImageLabel", {
		Name = "BannerArt",
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Image = BANNER_ASSET_ID,
		ScaleType = Enum.ScaleType.Crop,
		ImageTransparency = 0.08,
		ZIndex = 2,
	}, header)

	local bannerShade = createInstance("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 10, 12),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, header)
	createInstance("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(0.65, 0.55),
			NumberSequenceKeypoint.new(1, 0.75),
		}),
		Rotation = 0,
	}, bannerShade)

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

	local gearBtn = createInstance("TextButton", {
		Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(1, -54, 0, 12),
		BackgroundTransparency = 1,
		Text = "⚙",
		Font = fontBold,
		TextSize = 15,
		TextColor3 = theme.txt,
		ZIndex = 4,
	}, header)

	local minBtn = createInstance("TextButton", {
		Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(1, -28, 0, 12),
		BackgroundTransparency = 1,
		Text = "-",
		Font = fontBlack,
		TextSize = 18,
		TextColor3 = theme.txt,
		ZIndex = 4,
	}, header)

	isMinimized = false
	minBtn.MouseButton1Click:Connect(function()
		isMinimized = not isMinimized
		minBtn.Text = isMinimized and "+" or "-"
		tweenObj(Main, 0.22, { Size = UDim2.fromOffset(332, isMinimized and 80 or mainExpandedHeight) })
	end)
	makeDraggable(header, Main)

	-- Body Container
	local body = createInstance("Frame", {
		Size = UDim2.new(1, -24, 1, -84),
		Position = UDim2.fromOffset(12, 80),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, Main)
	createInstance("UIListLayout", {
		Padding = UDim.new(0, 7),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, body)

	-- Row 1: Status Bar
	local statusRow = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 2,
	}, body)
	statusDot = createInstance("Frame", {
		Size = UDim2.fromOffset(8, 8),
		Position = UDim2.new(0, 2, 0.5, -4),
		BackgroundColor3 = theme.sub,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, statusRow)
	addCorner(statusDot, 99)

	statusLabel = createLabel("IDLE", 11, theme.sub, fontBlack, Enum.TextXAlignment.Left, statusRow)
	statusLabel.Size = UDim2.new(1, -55, 1, 0)
	statusLabel.Position = UDim2.fromOffset(16, 0)
	statusLabel.ZIndex = 3

	countLabel = createLabel("0/" .. tostring(wordTarget), 11, theme.sub, fontBold, Enum.TextXAlignment.Right, statusRow)
	countLabel.Size = UDim2.fromOffset(45, 22)
	countLabel.Position = UDim2.new(1, -47, 0, 0)
	countLabel.ZIndex = 3

	-- Row 2: Ping / FPS Box
	local pingBox = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = theme.panel,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		LayoutOrder = 2,
		ZIndex = 2,
	}, body)
	addCorner(pingBox, 8)
	addStroke(pingBox, theme.line, 1, 0.55)
	local pLeft = createLabel("Ping:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, pingBox)
	pLeft.Size = UDim2.new(0.4, 0, 1, 0)
	pLeft.Position = UDim2.fromOffset(10, 0)
	pLeft.ZIndex = 3

	perfLabel = createLabel("62 fps • 31 ms", 11, theme.gold, fontBold, Enum.TextXAlignment.Right, pingBox)
	perfLabel.Size = UDim2.new(0.6, -12, 1, 0)
	perfLabel.Position = UDim2.new(0.4, 0, 0, 0)
	perfLabel.ZIndex = 3

	task.spawn(function()
		local frames = 0
		local lastCheck = os.clock()
		local conn = RunService.RenderStepped:Connect(function()
			frames += 1
		end)
		while Main.Parent do
			task.wait(0.6)
			local now = os.clock()
			local fps = math.floor(frames / (now - lastCheck) + 0.5)
			frames = 0
			lastCheck = now
							local pingMs = 0
			pcall(function()
				pingMs = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
			end)
			perfLabel.Text = ("%d fps • %d ms"):format(fps, pingMs)
		end
		conn:Disconnect()
	end)

	local function createPillToggle(parent, pos, initialState, onToggle)
		local btn = createInstance("TextButton", {
			Size = UDim2.fromOffset(48, 20),
			Position = pos,
			BackgroundColor3 = initialState and theme.on or theme.off,
			Text = initialState and "ON" or "OFF",
			Font = fontBlack,
			TextSize = 10,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, parent)
		addCorner(btn, 6)
		local state = initialState
		local function refresh(newState)
			state = newState
			btn.Text = state and "ON" or "OFF"
			tweenObj(btn, 0.14, { BackgroundColor3 = state and theme.on or theme.off })
		end
		btn.MouseButton1Click:Connect(function()
			refresh(not state)
			if onToggle then onToggle(state) end
		end)
		return btn, refresh
	end

	-- Row 3: Auto Redeem | Auto Listen
	local gridRow1 = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		LayoutOrder = 3,
		ZIndex = 2,
	}, body)
	local l1 = createLabel("Auto Redeem:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow1)
	l1.Size = UDim2.new(0, 82, 1, 0)
	l1.ZIndex = 3
	createPillToggle(gridRow1, UDim2.new(0, 84, 0.5, -10), autoRedeem, function(v)
		autoRedeem = v
		_G.__RdmCfgSet("autoRedeem", v)
	end)

	local l2 = createLabel("Auto Listen:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow1)
	l2.Size = UDim2.new(0, 82, 1, 0)
	l2.Position = UDim2.new(0, 146, 0, 0)
	l2.ZIndex = 3
	createPillToggle(gridRow1, UDim2.new(1, -48, 0.5, -10), autoListen, function(v)
		autoListen = v
		_G.__RdmCfgSet("autoListen", v)
	end)

	-- Row 4: Keybind | Auto Type
	local gridRow2 = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		LayoutOrder = 4,
		ZIndex = 2,
	}, body)
	local l3 = createLabel("Keybind:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow2)
	l3.Size = UDim2.new(0, 56, 1, 0)
	l3.ZIndex = 3

	local keyBindBtn = createInstance("TextButton", {
		Size = UDim2.fromOffset(64, 20),
		Position = UDim2.new(0, 60, 0.5, -10),
		BackgroundTransparency = 1,
		Text = "Key: " .. (listenKey and listenKey.Name or "-"),
		Font = fontBlack,
		TextSize = 11,
		TextColor3 = theme.txt,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, gridRow2)
	keyBindBtn.MouseButton1Click:Connect(function()
		rebindingTarget = "listen"
		keyBindBtn.Text = "Key: ..."
		keyBindBtn.TextColor3 = theme.gold
	end)

	local l4 = createLabel("Auto Type:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow2)
	l4.Size = UDim2.new(0, 82, 1, 0)
	l4.Position = UDim2.new(0, 146, 0, 0)
	l4.ZIndex = 3
	createPillToggle(gridRow2, UDim2.new(1, -48, 0.5, -10), autoType, function(v)
		autoType = v
		_G.__RdmCfgSet("autoType", v)
	end)

	-- Row 5: Submit After (- 4 +) | Manual Mode
	local gridRow3 = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		LayoutOrder = 5,
		ZIndex = 2,
	}, body)
	local l5 = createLabel("Submit After:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow3)
	l5.Size = UDim2.new(0, 76, 1, 0)
	l5.ZIndex = 3

	local minusBtn = createInstance("TextButton", {
		Size = UDim2.fromOffset(18, 20),
		Position = UDim2.new(0, 78, 0.5, -10),
		BackgroundTransparency = 1,
		Text = "-",
		Font = fontBlack,
		TextSize = 13,
		TextColor3 = theme.sub,
		ZIndex = 3,
	}, gridRow3)

	local wordValLbl = createLabel(tostring(wordTarget), 11, theme.txt, fontBlack, Enum.TextXAlignment.Center, gridRow3)
	wordValLbl.Size = UDim2.fromOffset(18, 20)
	wordValLbl.Position = UDim2.new(0, 96, 0.5, -10)
	wordValLbl.ZIndex = 3

	local plusBtn = createInstance("TextButton", {
		Size = UDim2.fromOffset(18, 20),
		Position = UDim2.new(0, 114, 0.5, -10),
		BackgroundTransparency = 1,
		Text = "+",
		Font = fontBlack,
		TextSize = 13,
		TextColor3 = theme.sub,
		ZIndex = 3,
	}, gridRow3)

	local function setWordTarget(n)
		wordTarget = math.clamp(n, 1, 6)
		wordValLbl.Text = tostring(wordTarget)
		capturedWords = {}
		countLabel.Text = (#capturedWords) .. "/" .. tostring(wordTarget)
	end
	minusBtn.MouseButton1Click:Connect(function() setWordTarget(wordTarget - 1) end)
	plusBtn.MouseButton1Click:Connect(function() setWordTarget(wordTarget + 1) end)

	local l6 = createLabel("Manual Mode:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow3)
	l6.Size = UDim2.new(0, 82, 1, 0)
	l6.Position = UDim2.new(0, 146, 0, 0)
	l6.ZIndex = 3
	createPillToggle(gridRow3, UDim2.new(1, -48, 0.5, -10), manualMode, function(v)
		manualMode = v
		capturedWords = {}
		_G.__RdmCfgSet("manual", v)
	end)

	-- Row 6: Test / Code Input + SEND Button
	local testRow = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		LayoutOrder = 6,
		ZIndex = 2,
	}, body)
	local testLbl = createLabel("Test:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, testRow)
	testLbl.Size = UDim2.new(0, 36, 1, 0)
	testLbl.ZIndex = 3

	testInput = createInstance("TextBox", {
		Size = UDim2.new(1, -110, 1, 0),
		Position = UDim2.fromOffset(38, 0),
		BackgroundColor3 = theme.input,
		BackgroundTransparency = 0.1,
		Text = "",
		PlaceholderText = "type code or test message...",
		PlaceholderColor3 = theme.sub,
		Font = fontMedium,
		TextSize = 11,
		TextColor3 = theme.txt,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, testRow)
	addCorner(testInput, 7)
	addStroke(testInput, theme.line, 1, 0.5)
	createInstance("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, testInput)

	sendBtn = createPrimaryBtn("SEND", testRow)
	sendBtn.Size = UDim2.fromOffset(66, 30)
	sendBtn.Position = UDim2.new(1, -66, 0, 0)
	sendBtn.TextSize = 11

	-- Row 7: Spam on Listen
	local gridRow4 = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		LayoutOrder = 7,
		ZIndex = 2,
	}, body)
	local l7 = createLabel("Spam on Listen:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow4)
	l7.Size = UDim2.new(1, -55, 1, 0)
	l7.ZIndex = 3
	createPillToggle(gridRow4, UDim2.new(1, -48, 0.5, -10), spamOnListen, function(v)
		spamOnListen = v
		_G.__RdmCfgSet("spamOnListen", v)
	end)

	-- Row 8: Block Game Events
	local gridRow5 = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		LayoutOrder = 8,
		ZIndex = 2,
	}, body)
	local l8 = createLabel("Block Game Events:", 11, theme.sub, fontBold, Enum.TextXAlignment.Left, gridRow5)
	l8.Size = UDim2.new(1, -55, 1, 0)
	l8.ZIndex = 3
	createPillToggle(gridRow5, UDim2.new(1, -48, 0.5, -10), false, function(v)
		if not eventBlocker.ready then
			updateLog("events: " .. tostring(eventBlocker.why), theme.off)
			return
		end
		if v then
			local _, msg = eventBlocker.Block()
			updateLog(msg, theme.on)
		else
			local _, msg = eventBlocker.Unblock()
			updateLog(msg, theme.gold)
		end
	end)

	-- Row 9: START / STOP Button
	startBtn = createPrimaryBtn("START", body)
	startBtn.Size = UDim2.new(1, 0, 0, 36)
	startBtn.LayoutOrder = 9
	startBtn.TextSize = 13

	-- Row 10: LOG Terminal Panel
	local logBox = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 128),
		BackgroundColor3 = theme.logBg,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		LayoutOrder = 10,
		ZIndex = 2,
	}, body)
	addCorner(logBox, 9)
	addStroke(logBox, theme.line, 1, 0.45)

	local logHeader = createLabel("LOG", 9, theme.gold, fontBlack, Enum.TextXAlignment.Left, logBox)
	logHeader.Size = UDim2.new(1, -16, 0, 14)
	logHeader.Position = UDim2.fromOffset(10, 6)
	logHeader.ZIndex = 3

	logContainer = createInstance("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -24),
		Position = UDim2.fromOffset(10, 20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = theme.gold,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 3,
	}, logBox)
	createInstance("UIListLayout", {
		Padding = UDim.new(0, 3),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, logContainer)

	logEntries = {}
	updateLog = function(msg, col)
		local entry = createLabel(tostring(msg), 10, col or theme.sub, fontBold, Enum.TextXAlignment.Left, logContainer)
		entry.Size = UDim2.new(1, -4, 0, 0)
		entry.AutomaticSize = Enum.AutomaticSize.Y
		entry.TextWrapped = true
		entry.LayoutOrder = #logEntries + 1
		entry.ZIndex = 4
		logEntries[#logEntries + 1] = entry
		if #logEntries > 40 then
			local oldest = table.remove(logEntries, 1)
			if oldest then oldest:Destroy() end
		end
		task.defer(function()
			logContainer.CanvasPosition = Vector2.new(0, 99999)
		end)
	end

	-- Initial Log Entries
	updateLog("Saint Code-Redeemer loaded", theme.txt)
	updateLog("discord.gg/sainthub", theme.gold)
	updateLog("Key: " .. (listenKey and listenKey.Name or "None"), theme.sub)

	setStatus = function(text, stateKind)
		statusLabel.Text = text:upper()
		local c = stateKind == "ok" and theme.on or stateKind == "err" and theme.off or stateKind == "busy" and theme.gold or theme.sub
		statusLabel.TextColor3 = c
		statusDot.BackgroundColor3 = c
	end

	-- ========================================================================
	-- 4. EXTRA TOOLS & SETTINGS WINDOW
	-- ========================================================================
	local topBar
	SettingsWin, topBar = createWindow("Settings", 282, 264, "EXTRA TOOLS & SETTINGS")
	SettingsWin.Visible = false
	SettingsWin.Parent = ScreenGui

	local closeSettings = createSecondaryBtn("X", topBar)
	closeSettings.Size = UDim2.fromOffset(24, 24)
	closeSettings.Position = UDim2.new(1, -30, 0.5, -12)
	closeSettings.MouseButton1Click:Connect(function()
		SettingsWin.Visible = false
	end)

	local setBody = createInstance("Frame", {
		Size = UDim2.new(1, -20, 1, -48),
		Position = UDim2.fromOffset(10, 44),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, SettingsWin)
	createInstance("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, setBody)

	local function addSettingToggle(order, labelText, initial, cb)
		local row = createInstance("Frame", {
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundColor3 = theme.panel,
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			LayoutOrder = order,
			ZIndex = 2,
		}, setBody)
		addCorner(row, 8)
		addStroke(row, theme.line, 1, 0.55)
		local lbl = createLabel(labelText, 11, theme.txt, fontBold, Enum.TextXAlignment.Left, row)
		lbl.Size = UDim2.new(1, -60, 1, 0)
		lbl.Position = UDim2.fromOffset(10, 0)
		lbl.ZIndex = 3
		createPillToggle(row, UDim2.new(1, -54, 0.5, -10), initial, cb)
	end

	addSettingToggle(1, "Every Word Mode (Risky)", wordMode, function(v)
		wordMode = v
		_G.__RdmCfgSet("wordMode", v)
	end)
	addSettingToggle(2, "Ignore System Phrases", ignoreSystem, function(v)
		ignoreSystem = v
		_G.__RdmCfgSet("ignoreSystem", v)
	end)
	addSettingToggle(3, "Duo Mode (with Riddler)", _G.__RdmDuo, function(v)
		_G.__RdmDuo = v
		_G.__RdmCfgSet("duo", v)
	end)

	antiRagdollData = { Enabled = false, Conn = nil }
	addSettingToggle(4, "Anti-Ragdoll", false, function(v)
		antiRagdollData.Enabled = v
		if v then
			if not antiRagdollData.Conn then
				antiRagdollData.Conn = RunService.Heartbeat:Connect(function()
					if not antiRagdollData.Enabled then return end
					local char = localPlayerRef.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if hum and hrp and hum.Health > 0 then
						local st = hum:GetState()
						if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
							hum:ChangeState(Enum.HumanoidStateType.GettingUp)
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							hum.PlatformStand = false
						end
					end
				end)
			end
			updateLog("Anti-Ragdoll: ENABLED", theme.on)
		else
			if antiRagdollData.Conn then
				antiRagdollData.Conn:Disconnect()
				antiRagdollData.Conn = nil
			end
			updateLog("Anti-Ragdoll: DISABLED", theme.off)
		end
	end)

	local utilRow = createInstance("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		LayoutOrder = 5,
		ZIndex = 2,
	}, setBody)
	local copyBtn = createSecondaryBtn("COPY LAST CODE", utilRow)
	copyBtn.Size = UDim2.new(0.5, -3, 1, 0)
	copyBtn.MouseButton1Click:Connect(function()
		local txt = trimString(testInput.Text)
		if txt ~= "" and copyToClipboard(txt) then
			updateLog("Copied: " .. txt, theme.on)
		else
			updateLog("Nothing to copy", theme.off)
		end
	end)

	local clearBtn = createSecondaryBtn("CLEAR INPUT", utilRow)
	clearBtn.Size = UDim2.new(0.5, -3, 1, 0)
	clearBtn.Position = UDim2.new(0.5, 3, 0, 0)
	clearBtn.MouseButton1Click:Connect(function()
		testInput.Text = ""
		capturedWords = {}
		countLabel.Text = "0/" .. tostring(wordTarget)
		updateLog("Input & buffer cleared", theme.sub)
	end)

	gearBtn.MouseButton1Click:Connect(function()
		if SettingsWin.Visible then
			SettingsWin.Visible = false
			return
		end
		if isTouchOnly then
			SettingsWin.Position = UDim2.new(0.5, -141, 0.5, -132)
		else
			local pos = Main.Position
			SettingsWin.Position = UDim2.new(pos.X.Scale, pos.X.Offset - 292, pos.Y.Scale, pos.Y.Offset)
		end
		SettingsWin.Visible = true
	end)
end

-- ============================================================================
-- 5. REDEEMER EXECUTION, LISTENING & MESSAGE PIPELINE
-- ============================================================================
local redeemAttempt, toggleListening, handleCapturedFull
do
	redeemAttempt = function(codeStr, prefix)
		local clean = trimString(codeStr)
		if clean == "" then
			setStatus("EMPTY CODE", "err")
			return false, false
		end
		prefix = prefix and (prefix .. " ") or ""
		setStatus("REDEEMING...", "busy")
		local ok, res = submitCode(clean)
		local isTable = ok and type(res) == "table"
		if isTable and (res.success or res.Success) then
			setStatus("REDEEMED", "ok")
			updateLog(("%sREDEEMED: %s"):format(prefix, clean), theme.on)
		elseif isTable then
			setStatus("REJECTED", "err")
			updateLog(("%sREJECTED: %s"):format(prefix, clean), theme.off)
		elseif ok then
			setStatus("SENT", "busy")
			updateLog(("%sSENT: %s"):format(prefix, clean), theme.gold)
		else
			setStatus("FAILED", "err")
			updateLog(("%sFAILED: %s"):format(prefix, clean), theme.off)
		end
		return ok, isTable
	end

	local function setSpamState(active)
		if active == isSpamming then return end
		isSpamming = active
		if active then
			spamCount = 0
			spamThread = task.spawn(function()
				while isSpamming and isListening do
					if not wordMode then
						local cur = trimString(testInput.Text)
						if cur ~= "" then
							spamCount += 1
							redeemAttempt(cur, "[SPAM]")
						end
					end
					task.wait(spamInterval)
				end
			end)
		else
			spamThread = nil
		end
	end

	toggleListening = function(active)
		isListening = active
		if not active and isSpamming then
			setSpamState(false)
		end
		if active then
			capturedWords = {}
			countLabel.Text = "0/" .. tostring(wordTarget)
			startBtn.Text = "STOP"
			startBtn.BackgroundColor3 = theme.off
			setStatus("LISTENING...", "busy")
			updateLog("Snipe listener armed...", theme.gold)
			if spamOnListen and not isSpamming then
				setSpamState(true)
			end
		else
			startBtn.Text = "START"
			startBtn.BackgroundColor3 = theme.gold
			setStatus("IDLE", "idle")
		end
	end

	handleCapturedFull = function(codeStr)
		if autoType then
			lastCapturedText = codeStr
			testInput.Text = codeStr
		end
		if autoRedeem then
			redeemAttempt(codeStr, "[SNIPE]")
		else
			setStatus("CAPTURED", "ok")
			updateLog("CAPTURED: " .. codeStr, theme.on)
		end
	end

	startBtn.MouseButton1Click:Connect(function()
		if isListening and manualMode then
			local combined = table.concat(capturedWords)
			toggleListening(false)
			if combined ~= "" then
				handleCapturedFull(combined)
			end
		else
			toggleListening(not isListening)
		end
	end)

	local function onSendAction()
		local txt = trimString(testInput.Text)
		if txt == "" then
			updateLog("Nothing to send", theme.off)
			return
		end
		if txt:find("%s") then
			updateLog("TEST SENT: " .. txt, theme.gold)
			if notifyRemote and not usingFallbackNet and typeof(firesignal) == "function" then
				pcall(firesignal, notifyRemote.OnClientEvent, txt, nil, nil, "Top", 2678001507)
			else
				pcall(handleIncomingMessage, txt, nil, nil, "Top", 2678001507)
			end
		else
			redeemAttempt(txt)
		end
	end

	sendBtn.MouseButton1Click:Connect(onSendAction)
	testInput.FocusLost:Connect(function(enter)
		if enter then onSendAction() end
	end)

	local ignoredPhrases = {
		"code is", "use code", "font color", "sammy activated", "coins shop",
		"brainrot trader", "robux shop", "spin wheel", "trade plaza",
		"event has started", "your base is already locked", "your base is full",
		"you locked your base", "broke into your base", "someone is stealing",
		"trade has been completed", "brainrot express",
	}
	local function isSystemIgnored(msg)
		if not ignoreSystem or not isListening then return false end
		local lower = stripRichText(tostring(msg or "")):lower()
		for _, p in ipairs(ignoredPhrases) do
			if lower:find(p, 1, true) then return true end
		end
		return false
	end

	configTable.positions = { Top = true, Bottom = true, Center = true, Middle = true, Left = true, Right = true }

	handleIncomingMessage = function(...)
		local args = table.pack(...)
		if args.n == 0 or typeof(args[1]) ~= "string" then return end
		local validPos = false
		if ignoreSystem then
			validPos = (args[4] == "Top")
		else
			for i = 2, args.n do
				local v = args[i]
				if typeof(v) == "string" and (v:find("Sounds%.") or v:find("rbxassetid") or configTable.positions[v]) then
					validPos = true
					break
				end
			end
		end
		if not validPos then return end

		local cleanMsg = stripRichText(tostring(args[1] or ""))
		if cleanMsg == "" or isSystemIgnored(cleanMsg) then return end

		if _G.__RdmDuo and _G.__RiddlerDuo then
			local kind = _G.__SabClassifyDrop(cleanMsg)
			if kind == "riddle" then
				updateLog("Riddle skipped (Duo Mode)", theme.sub)
				return
			end
		end

		local workingText = cleanMsg
		if autoListen and not isListening then
			local triggered = extractTriggeredCode(cleanMsg)
			if triggered then
				toggleListening(true)
				if triggered == "" then
					updateLog("Trigger heard, waiting for code...", theme.gold)
					return
				end
				workingText = triggered
			end
		end

		if isListening then
			for _, w in ipairs(extractWords(workingText)) do
				capturedWords[#capturedWords + 1] = w
				if wordMode and isSpamming then
					redeemAttempt(table.concat(capturedWords), "[WORD]")
				end
			end
			countLabel.Text = (#capturedWords) .. "/" .. tostring(wordTarget)
			if manualMode then
				local combined = table.concat(capturedWords)
				testInput.Text = combined
				fillCodeBox(combined)
			else
				local slice = {}
				for i = 1, math.min(#capturedWords, wordTarget) do
					slice[i] = capturedWords[i]
				end
				local combined = table.concat(slice)
				testInput.Text = combined
				fillCodeBox(combined)
				if #capturedWords >= wordTarget then
					capturedWords = {}
					toggleListening(false)
					handleCapturedFull(combined)
				end
			end
		else
			local single = extractSingleCode(cleanMsg)
			if single then
				updateLog("Detected: " .. cleanMsg, theme.sub)
			end
		end
	end
end

-- ============================================================================
-- 6. REMOTE HOOKS, KEYBINDS & GLOBAL EXPORTS
-- ============================================================================
if getgenv and getgenv().StopTraced then
	pcall(getgenv().StopTraced)
end

do
	local connections = {}
	local lastMsgStr = nil
	local lastMsgTime = 0

	local function onRemoteEvent(...)
		local args = table.pack(...)
		local rawStr = tostring(...)
		local now = os.clock()
		if rawStr == lastMsgStr and (now - lastMsgTime) < 0.25 then return end
		lastMsgStr = rawStr
		lastMsgTime = now
		pcall(handleIncomingMessage, table.unpack(args, 1, args.n))
	end

	notifyRemote = findNotifyRemote()
	if notifyRemote then
		updateLog("webhook: spawn alerts armed", theme.on)
		connections[#connections + 1] = notifyRemote.OnClientEvent:Connect(onRemoteEvent)
	else
		local hooked = 0
		for _, child in ipairs(net:GetChildren()) do
			if child:IsA("RemoteEvent") or child:IsA("UnreliableRemoteEvent") then
				hooked += 1
				connections[#connections + 1] = child.OnClientEvent:Connect(onRemoteEvent)
				if hooked >= 400 then break end
			end
		end
		connections[#connections + 1] = net.ChildAdded:Connect(function(child)
			if child:IsA("RemoteEvent") or child:IsA("UnreliableRemoteEvent") then
				connections[#connections + 1] = child.OnClientEvent:Connect(onRemoteEvent)
			end
		end)
		usingFallbackNet = hooked > 0
		updateLog(usingFallbackNet and "webhook: fallback net armed" or "webhook: notify remote not found", usingFallbackNet and theme.gold or theme.off)
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard and input.UserInputType ~= Enum.UserInputType.Gamepad1 then
			return
		end
		if rebindingTarget == "listen" then
			rebindingTarget = nil
			if input.KeyCode ~= Enum.KeyCode.Escape then
				listenKey = input.KeyCode
			end
			for _, btn in ipairs(Main:GetDescendants()) do
				if btn:IsA("TextButton") and btn.Text:find("Key:") then
					btn.Text = "Key: " .. (listenKey and listenKey.Name or "-")
					btn.TextColor3 = theme.txt
				end
			end
			updateLog("Keybind set to: " .. (listenKey and listenKey.Name or "None"), theme.gold)
			return
		end
		if gameProcessed then return end
		if listenKey and input.KeyCode == listenKey then
			toggleListening(not isListening)
		end
		if redeemKey and input.KeyCode == redeemKey then
			redeemAttempt(testInput.Text)
		end
	end)

	if getgenv then
		getgenv().TracedAnnounce = function(...)
			handleIncomingMessage(...)
		end
		getgenv().TracedStatus = function()
			return statusLabel.Text
		end
		getgenv().StopTraced = function()
			isSpamming = false
			isListening = false
			for _, c in ipairs(connections) do
				pcall(function() c:Disconnect() end)
			end
			connections = {}
			if ScreenGui then ScreenGui:Destroy() end
		end
		getgenv().TracedUnblockEvents = function()
			if not eventBlocker.ready then return false, eventBlocker.why end
			return eventBlocker.Unblock()
		end
	end
end
