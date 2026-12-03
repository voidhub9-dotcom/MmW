--[[
	Void Hub - Key System (v4 design)
	Compact centered card: logo, key input, Continue, Get Key (LootLabs), Premium, Discord/Website.

	Fill in CONFIG below. Nothing else needs editing.
]]

local CONFIG = {
	-- LootLabs link that "Get Key" copies. REQUIRED: unset until you paste yours.
	LootLabsLink = "",

	-- Premium purchase link (copied by the Premium button). Leave "" to hide the button.
	PremiumLink = "",

	DiscordLink = "https://discord.gg/server",
	WebsiteLink = "https://www.voidon.top",

	-- Logo PNG. Loaded through the executor (HttpGet + writefile + getcustomasset).
	-- If the executor lacks those functions, a "V" text logo is shown instead.
	LogoUrl = "https://pastevoid.lovable.app/img/Ru7BnfAV0N.png",

	-- Where the key is remembered between runs (writefile/readfile).
	SaveFile = "VoidHub/key.txt",

	-- PlaceIds you support -> display name. Unlisted games show "Game not supported".
	-- Fill with your real PlaceIds.
	SupportedGames = {
		-- [1234567890] = "Blox Fruits",
	},

	-- Key check. REQUIRED: replace with your real check (e.g. your LootLabs / backend API).
	-- Must return: ok (boolean), message (string, optional). Runs inside a pcall.
	ValidateKey = function(key)
		return false, "Key check is not set up yet"
	end,

	-- Runs once the key is accepted (load your hub here).
	OnUnlocked = function(key)
		-- loadstring(game:HttpGet("YOUR_HUB_URL"))()
	end,
}

---------------------------------------------------------------------------------------------

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local env = (getgenv and getgenv()) or _G
local httpGet = function(url) return game:HttpGet(url) end
local setClip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
local hasFs = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
local getAsset = getcustomasset or getsynasset

local FONT = "rbxasset://fonts/families/GothamSSm.json"
local function font(weight) return Font.new(FONT, weight or Enum.FontWeight.Regular) end

local COLORS = {
	Card = Color3.fromRGB(11, 11, 11),
	Field = Color3.fromRGB(21, 21, 21),
	Text = Color3.fromRGB(255, 255, 255),
	Sub = Color3.fromRGB(163, 163, 163),
	Muted = Color3.fromRGB(122, 122, 122),
	Placeholder = Color3.fromRGB(107, 107, 107),
	Green = Color3.fromRGB(52, 211, 153),
	Red = Color3.fromRGB(248, 113, 113),
	Amber = Color3.fromRGB(251, 191, 36),
	GoldA = Color3.fromRGB(247, 220, 134),
	GoldB = Color3.fromRGB(221, 174, 64),
	GoldText = Color3.fromRGB(35, 26, 4),
	GoldSub = Color3.fromRGB(90, 69, 16),
}

---------------------------------------------------------------------------------------------
-- helpers

local function new(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then inst[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = inst end
	if props and props.Parent then inst.Parent = props.Parent end
	return inst
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(color, transparency, thickness)
	return new("UIStroke", {
		Color = color, Transparency = transparency, Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end
local function pad(t, r, b, l)
	return new("UIPadding", {
		PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b), PaddingLeft = UDim.new(0, l),
	})
end
local function list(dir, spacing, hAlign, vAlign)
	return new("UIListLayout", {
		FillDirection = dir, Padding = UDim.new(0, spacing or 0),
		HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Left,
		VerticalAlignment = vAlign or Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end
local function label(props)
	props.BackgroundTransparency = 1
	props.TextColor3 = props.TextColor3 or COLORS.Text
	props.FontFace = props.FontFace or font()
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.XY
	return new("TextLabel", props)
end
local function tween(obj, t, goal)
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play()
end
local function hover(button, target, normal, hovered)
	button.MouseEnter:Connect(function() tween(target, 0.15, hovered) end)
	button.MouseLeave:Connect(function() tween(target, 0.2, normal) end)
end

local function ensureFolder(path)
	local dir = path:match("^(.*)/[^/]+$")
	if dir and makefolder and isfolder and not isfolder(dir) then pcall(makefolder, dir) end
end
local function readSavedKey()
	if not hasFs then return nil end
	local ok, data = pcall(function() return isfile(CONFIG.SaveFile) and readfile(CONFIG.SaveFile) end)
	if ok and type(data) == "string" and #data > 0 then return (data:gsub("%s+", "")) end
	return nil
end
local function saveKey(key)
	if not hasFs then return end
	ensureFolder(CONFIG.SaveFile)
	pcall(writefile, CONFIG.SaveFile, key)
end
local function clearSavedKey()
	if hasFs and delfile then pcall(function() if isfile(CONFIG.SaveFile) then delfile(CONFIG.SaveFile) end end) end
end

local function loadLogo()
	if not (hasFs and getAsset and CONFIG.LogoUrl ~= "") then return nil end
	local path = "VoidHub/logo.png"
	local ok = pcall(function()
		if not isfile(path) then
			ensureFolder(path)
			writefile(path, httpGet(CONFIG.LogoUrl))
		end
	end)
	if not ok then return nil end
	local okAsset, asset = pcall(getAsset, path)
	return okAsset and asset or nil
end

local function detectGame()
	local name = CONFIG.SupportedGames[game.PlaceId]
	if name then return name, true end
	local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
	return (ok and info and info.Name) or "This game", false
end

local function validate(key)
	local ok, res, msg = pcall(CONFIG.ValidateKey, key)
	if not ok then return false, "Key check failed: " .. tostring(res) end
	return res == true, msg
end

---------------------------------------------------------------------------------------------
-- single instance

if env.VoidHubKeyUI and env.VoidHubKeyUI.Parent then env.VoidHubKeyUI:Destroy() end

local guiParent = (gethui and gethui()) or (pcall(function() return game:GetService("CoreGui").Name end) and game:GetService("CoreGui")) or LocalPlayer:WaitForChild("PlayerGui")

local Gui = new("ScreenGui", {
	Name = "VoidHubKeySystem",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, Gui) end
Gui.Parent = guiParent
env.VoidHubKeyUI = Gui

local Dim = new("Frame", {
	Name = "Dim", Parent = Gui, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
})

-- Card: designed at 520 px wide, scaled down on small screens.
local Card = new("Frame", {
	Name = "Card", Parent = Gui,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(520, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = COLORS.Card, BorderSizePixel = 0, ClipsDescendants = true,
}, { corner(28), stroke(Color3.new(1, 1, 1), 0.9), list(Enum.FillDirection.Vertical, 0, Enum.HorizontalAlignment.Center) })

local Scale = new("UIScale", { Parent = Card, Scale = 1 })
local function updateScale()
	local vp = Camera.ViewportSize
	local s = math.min(1, (vp.X * 0.92) / 520, (vp.Y * 0.92) / 610)
	Scale.Scale = math.max(s, 0.45)
end
updateScale()
local scaleConn = Camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)

-- Soft glow behind the logo (parented to the overlay later so the list layout ignores it)
local GlowFrame = new("Frame", {
	Name = "GlowSoft", Parent = Card, ZIndex = 0,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 30),
	Size = UDim2.fromOffset(420, 300), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
}, {
	corner(999),
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.72),
			NumberSequenceKeypoint.new(0.5, 0.9),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Rotation = 90,
	}),
})
---------------------------------------------------------------------------------------------
-- Hero

local Hero = new("Frame", {
	Name = "Hero", Parent = Card, LayoutOrder = 1, BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, { pad(44, 0, 30, 0), list(Enum.FillDirection.Vertical, 14, Enum.HorizontalAlignment.Center) })

local LogoBox = new("Frame", { Name = "Logo", Parent = Hero, LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.fromOffset(84, 84) })
local logoAsset = loadLogo()
if logoAsset then
	new("ImageLabel", {
		Parent = LogoBox, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Image = logoAsset, ImageColor3 = Color3.new(1, 1, 1), ScaleType = Enum.ScaleType.Fit,
	})
else
	label({
		Parent = LogoBox, Text = "V", TextSize = 72, FontFace = font(Enum.FontWeight.Bold),
		AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
end

local Titles = new("Frame", {
	Parent = Hero, LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY,
}, { list(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Center) })
label({ Parent = Titles, LayoutOrder = 1, Text = "Void Hub", TextSize = 30, FontFace = font(Enum.FontWeight.Bold) })
label({ Parent = Titles, LayoutOrder = 2, Text = "Enter your key to continue", TextSize = 15, TextColor3 = COLORS.Sub })

local gameName, supported = detectGame()
local pillColor = supported and COLORS.Green or COLORS.Amber
local Pill = new("Frame", {
	Name = "GamePill", Parent = Hero, LayoutOrder = 3, AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = pillColor, BackgroundTransparency = 0.88, BorderSizePixel = 0,
}, {
	corner(999), stroke(pillColor, 0.65), pad(8, 14, 8, 14),
	list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center),
})
new("Frame", { Parent = Pill, LayoutOrder = 1, Size = UDim2.fromOffset(8, 8), BackgroundColor3 = pillColor, BorderSizePixel = 0 }, { corner(999) })
label({
	Parent = Pill, LayoutOrder = 2, TextSize = 13, FontFace = font(Enum.FontWeight.SemiBold), TextColor3 = pillColor,
	Text = supported and (gameName .. " supported") or "Game not supported",
})

---------------------------------------------------------------------------------------------
-- Form

local Form = new("Frame", {
	Name = "Form", Parent = Card, LayoutOrder = 2, BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, { pad(0, 32, 24, 32), list(Enum.FillDirection.Vertical, 12, Enum.HorizontalAlignment.Center) })

local Field = new("Frame", {
	Name = "InputKey", Parent = Form, LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = COLORS.Field, BorderSizePixel = 0,
}, { corner(16), pad(0, 14, 0, 18) })
local FieldStroke = stroke(Color3.new(1, 1, 1), 0.86)
FieldStroke.Parent = Field

label({
	Parent = Field, Text = "🔑", TextSize = 16, AutomaticSize = Enum.AutomaticSize.None,
	Size = UDim2.fromOffset(22, 58), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.4,
})
local KeyBox = new("TextBox", {
	Name = "KeyBox", Parent = Field,
	Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -100, 1, 0),
	BackgroundTransparency = 1, ClearTextOnFocus = false, Text = "",
	PlaceholderText = "Paste your key here", PlaceholderColor3 = COLORS.Placeholder,
	TextColor3 = COLORS.Text, TextSize = 16, FontFace = font(), TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
})
local PasteBtn = new("TextButton", {
	Name = "PasteBtn", Parent = Field, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
	Size = UDim2.fromOffset(60, 34), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94,
	AutoButtonColor = false, Text = "Paste", TextSize = 14, FontFace = font(Enum.FontWeight.SemiBold), TextColor3 = COLORS.Text,
}, { corner(10) })
hover(PasteBtn, PasteBtn, { BackgroundTransparency = 0.94 }, { BackgroundTransparency = 0.86 })

KeyBox.Focused:Connect(function() tween(FieldStroke, 0.15, { Transparency = 0.6 }) end)
KeyBox.FocusLost:Connect(function() tween(FieldStroke, 0.2, { Transparency = 0.86 }) end)

local Continue = new("TextButton", {
	Name = "ContinueBtn", Parent = Form, LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
	AutoButtonColor = false, Text = "Continue  →", TextSize = 17, FontFace = font(Enum.FontWeight.SemiBold),
	TextColor3 = COLORS.Card,
}, { corner(16) })
hover(Continue, Continue, { BackgroundColor3 = Color3.new(1, 1, 1) }, { BackgroundColor3 = Color3.fromRGB(225, 225, 225) })

local Status = label({
	Name = "Status", Parent = Form, LayoutOrder = 3, Text = "", TextSize = 14, TextColor3 = COLORS.Sub,
	AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0),
	TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, Visible = false,
})

-- "Don't have a key?" divider
local Or = new("Frame", {
	Name = "Or", Parent = Form, LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30),
})
new("Frame", { Parent = Or, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0.5, -80, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9, BorderSizePixel = 0 })
new("Frame", { Parent = Or, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.new(0.5, -80, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9, BorderSizePixel = 0 })
label({
	Parent = Or, Text = "Don't have a key?", TextSize = 13, FontFace = font(Enum.FontWeight.Medium), TextColor3 = COLORS.Muted,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Center,
})

local Row = new("Frame", {
	Name = "GetRow", Parent = Form, LayoutOrder = 5, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 66),
}, { list(Enum.FillDirection.Horizontal, 12) })

local showPremium = CONFIG.PremiumLink ~= ""
local halfWidth = showPremium and UDim2.new(0.5, -6, 1, 0) or UDim2.new(1, 0, 1, 0)

local function bigButton(name, order, title, sub, icon, bg, titleColor, subColor)
	local b = new("TextButton", {
		Name = name, Parent = Row, LayoutOrder = order, Size = halfWidth,
		BackgroundColor3 = bg, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
	}, { corner(16), pad(0, 16, 0, 16) })
	label({ Parent = b, Text = title, TextSize = 16, FontFace = font(Enum.FontWeight.Bold), TextColor3 = titleColor, Position = UDim2.new(0, 0, 0.5, -19) })
	label({ Parent = b, Text = sub, TextSize = 13, FontFace = font(Enum.FontWeight.Medium), TextColor3 = subColor, Position = UDim2.new(0, 0, 0.5, 3) })
	label({
		Parent = b, Text = icon, TextSize = 18, TextColor3 = titleColor, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0), TextXAlignment = Enum.TextXAlignment.Right,
	})
	return b
end

local GetKey = bigButton("GetKeyBtn", 1, "Get Key", "Free via LootLabs", "↗", COLORS.Field, COLORS.Text, Color3.fromRGB(138, 138, 138))
local GetKeyStroke = stroke(Color3.new(1, 1, 1), 0.88)
GetKeyStroke.Parent = GetKey
hover(GetKey, GetKeyStroke, { Transparency = 0.88 }, { Transparency = 0.7 })

local Premium
if showPremium then
	Premium = bigButton("PremiumBtn", 2, "Premium", "No key needed", "👑", Color3.new(1, 1, 1), COLORS.GoldText, COLORS.GoldSub)
	new("UIGradient", { Parent = Premium, Color = ColorSequence.new(COLORS.GoldA, COLORS.GoldB) })
end

---------------------------------------------------------------------------------------------
-- Footer

local Footer = new("Frame", {
	Name = "Footer", Parent = Card, LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 56),
	BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.97, BorderSizePixel = 0,
}, { pad(0, 32, 0, 32) })
new("Frame", { Parent = Footer, Size = UDim2.new(1, 64, 0, 1), Position = UDim2.fromOffset(-32, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, BorderSizePixel = 0 })

local Links = new("Frame", {
	Parent = Footer, BackgroundTransparency = 1, Size = UDim2.new(0.6, 0, 1, 0),
}, { list(Enum.FillDirection.Horizontal, 18, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
local function footLink(text, order)
	local b = new("TextButton", {
		Parent = Links, LayoutOrder = order, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY,
		Text = text, TextSize = 14, FontFace = font(Enum.FontWeight.Medium), TextColor3 = Color3.fromRGB(189, 189, 189),
	})
	hover(b, b, { TextColor3 = Color3.fromRGB(189, 189, 189) }, { TextColor3 = COLORS.Text })
	return b
end
local DiscordBtn = footLink("💬  Discord", 1)
local WebsiteBtn = footLink("🌐  Website", 2)
label({
	Parent = Footer, Text = "Key saved after first use", TextSize = 13, TextColor3 = Color3.fromRGB(107, 107, 107),
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right,
})

-- Zero-height overlay: holds the glow and the close button outside the list flow
local Overlay = new("Frame", {
	Name = "Overlay", Parent = Card, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 0, ZIndex = 0,
})
local CloseBtn = new("TextButton", {
	Name = "CloseBtn", Parent = Overlay, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 18),
	Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94,
	AutoButtonColor = false, Text = "✕", TextSize = 16, FontFace = font(Enum.FontWeight.SemiBold),
	TextColor3 = Color3.fromRGB(212, 212, 212), ZIndex = 5,
}, { corner(12) })
hover(CloseBtn, CloseBtn, { BackgroundTransparency = 0.94 }, { BackgroundTransparency = 0.86 })

GlowFrame.Parent = Overlay
GlowFrame.Position = UDim2.new(0.5, 0, 0, 30)

---------------------------------------------------------------------------------------------
-- behaviour

local busy = false
local connections = { scaleConn }

local function setStatus(text, color)
	Status.Text = text or ""
	Status.TextColor3 = color or COLORS.Sub
	Status.Visible = text ~= nil and text ~= ""
end

local function copy(text, okMsg)
	if text == nil or text == "" then
		setStatus("Link not set", COLORS.Red)
		return
	end
	if setClip then
		pcall(setClip, text)
		setStatus(okMsg, COLORS.Green)
	else
		setStatus(text, COLORS.Sub) -- no clipboard: show it so the user can type it
	end
end

local closing = false
local function close()
	if closing then return end
	closing = true
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	tween(Dim, 0.25, { BackgroundTransparency = 1 })
	tween(Scale, 0.25, { Scale = Scale.Scale * 0.92 })
	tween(Card, 0.25, { BackgroundTransparency = 1 })
	for _, d in ipairs(Card:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then tween(d, 0.2, { TextTransparency = 1 }) end
		if d:IsA("ImageLabel") then tween(d, 0.2, { ImageTransparency = 1 }) end
		if d:IsA("UIStroke") then tween(d, 0.2, { Transparency = 1 }) end
	end
	task.delay(0.3, function()
		Gui:Destroy()
		if env.VoidHubKeyUI == Gui then env.VoidHubKeyUI = nil end
	end)
end

local function unlock(key)
	saveKey(key)
	setStatus("Key accepted — loading Void Hub…", COLORS.Green)
	task.delay(0.6, function()
		close()
		task.spawn(function()
			local ok, err = pcall(CONFIG.OnUnlocked, key)
			if not ok then warn("[Void Hub] OnUnlocked error: " .. tostring(err)) end
		end)
	end)
end

local function submit()
	if busy then return end
	local key = (KeyBox.Text or ""):gsub("%s+", "")
	if key == "" then
		setStatus("Paste your key first", COLORS.Amber)
		return
	end
	busy = true
	Continue.Text = "Checking…"
	setStatus(nil)
	local ok, msg = validate(key)
	busy = false
	Continue.Text = "Continue  →"
	if ok then
		unlock(key)
	else
		setStatus(msg or "Invalid key", COLORS.Red)
		tween(FieldStroke, 0.1, { Color = COLORS.Red, Transparency = 0.3 })
		task.delay(1.2, function() tween(FieldStroke, 0.3, { Color = Color3.new(1, 1, 1), Transparency = 0.86 }) end)
	end
end

Continue.MouseButton1Click:Connect(submit)
KeyBox.FocusLost:Connect(function(enter) if enter then submit() end end)

PasteBtn.MouseButton1Click:Connect(function()
	local getClip = getclipboard or (Clipboard and Clipboard.get)
	if getClip then
		local ok, text = pcall(getClip)
		if ok and type(text) == "string" then KeyBox.Text = text:gsub("%s+", "") return end
	end
	KeyBox:CaptureFocus() -- executor can't read the clipboard: focus so the user can long-press paste
end)

GetKey.MouseButton1Click:Connect(function() copy(CONFIG.LootLabsLink, "LootLabs link copied — open it in your browser") end)
if Premium then Premium.MouseButton1Click:Connect(function() copy(CONFIG.PremiumLink, "Premium link copied") end) end
DiscordBtn.MouseButton1Click:Connect(function() copy(CONFIG.DiscordLink, "Discord link copied") end)
WebsiteBtn.MouseButton1Click:Connect(function() copy(CONFIG.WebsiteLink, "Website link copied") end)
CloseBtn.MouseButton1Click:Connect(close)

-- drag (mouse + touch)
do
	local dragging, dragStart, startPos
	table.insert(connections, Card.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, Card.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			Card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
end

-- open animation
tween(Dim, 0.3, { BackgroundTransparency = 0.5 })
local target = Scale.Scale
Scale.Scale = target * 0.9
tween(Scale, 0.35, { Scale = target })

-- saved key: check silently and skip the UI if still valid
local saved = readSavedKey()
if saved then
	KeyBox.Text = saved
	task.spawn(function()
		setStatus("Checking saved key…", COLORS.Sub)
		local ok = validate(saved)
		if ok then
			unlock(saved)
		else
			clearSavedKey()
			setStatus("Saved key expired — get a new one", COLORS.Amber)
		end
	end)
end
