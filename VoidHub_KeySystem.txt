local CONFIG = {
	LootLabsLink = "https://flowauth.net/reward/647035931b7937d31d2c841c29b48894",
	PremiumLink = "",
	DiscordLink = "",
	WebsiteLink = "https://www.voidon.top",
	SaveFile = "VoidHub/key.txt",
	AssetFolder = "VoidHub/assets",
	AssetBase = "https://pastevoid.lovable.app/pack/oMf8Azh2aJ/",
	LoaderUrl = "",
	ValidateKey = nil,
	OnUnlocked = nil,
}

local ASSETS = {
	"logo", "glow", "shadow",
	"icon_key", "icon_paste", "icon_arrow", "icon_close", "icon_external",
	"icon_crown", "icon_chat", "icon_globe", "icon_check", "icon_alert",
}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local env = (getgenv and getgenv()) or _G

local function fs(name)
	local f = env[name]
	if f == nil and getfenv then f = getfenv(0)[name] end
	return type(f) == "function" and f or nil
end
local function try(f, ...)
	local ok, r = pcall(f, ...)
	if ok then return r end
end

local hasFs = fs("writefile") ~= nil and fs("readfile") ~= nil and fs("isfile") ~= nil
local getAsset = fs("getcustomasset") or fs("getsynasset")
local setClip = fs("setclipboard") or fs("toclipboard")
local getClip = fs("getclipboard")

local function httpGet(url)
	local req = fs("request") or fs("http_request") or (syn and syn.request)
	if req then
		local r = try(req, { Url = url, Method = "GET" })
		if r and (r.StatusCode == nil or r.StatusCode < 400) and type(r.Body) == "string" then return r.Body end
	end
	return try(function() return game:HttpGet(url, true) end)
end

local FONT = "rbxasset://fonts/families/GothamSSm.json"
local function font(w) return Font.new(FONT, w or Enum.FontWeight.Regular) end

local WHITE = Color3.new(1, 1, 1)
local C = {
	Card = Color3.fromRGB(11, 11, 11),
	Field = Color3.fromRGB(21, 21, 21),
	Sub = Color3.fromRGB(163, 163, 163),
	Muted = Color3.fromRGB(122, 122, 122),
	Faint = Color3.fromRGB(107, 107, 107),
	Link = Color3.fromRGB(189, 189, 189),
	Green = Color3.fromRGB(52, 211, 153),
	Red = Color3.fromRGB(248, 113, 113),
	Amber = Color3.fromRGB(251, 191, 36),
	GoldA = Color3.fromRGB(247, 220, 134),
	GoldB = Color3.fromRGB(221, 174, 64),
	GoldText = Color3.fromRGB(35, 26, 4),
	GoldSub = Color3.fromRGB(90, 69, 16),
}

local function new(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else inst[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = inst end
	if parent then inst.Parent = parent end
	return inst
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(color, tr, th)
	return new("UIStroke", { Color = color, Transparency = tr, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function pad(t, r, b, l)
	return new("UIPadding", { PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b), PaddingLeft = UDim.new(0, l) })
end
local function list(dir, gap, h, v)
	return new("UIListLayout", {
		FillDirection = dir, Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = h or Enum.HorizontalAlignment.Left, VerticalAlignment = v or Enum.VerticalAlignment.Top,
	})
end
local function text(props)
	props.BackgroundTransparency = 1
	props.TextColor3 = props.TextColor3 or WHITE
	props.FontFace = props.FontFace or font()
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.XY
	return new("TextLabel", props)
end
local function tween(obj, t, goal)
	local tw = TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function hover(btn, target, normal, over)
	btn.MouseEnter:Connect(function() tween(target, 0.15, over) end)
	btn.MouseLeave:Connect(function() tween(target, 0.2, normal) end)
end

local function ensureFolder(path)
	if not (makefolder and isfolder) then return end
	local acc = ""
	for part in path:gmatch("[^/]+") do
		acc = acc == "" and part or (acc .. "/" .. part)
		if not isfolder(acc) then pcall(makefolder, acc) end
	end
end

local Images = {}
local function loadAssets()
	if not (hasFs and getAsset) then return end
	ensureFolder(CONFIG.AssetFolder)
	local pending = #ASSETS
	for _, name in ipairs(ASSETS) do
		task.spawn(function()
			local path = CONFIG.AssetFolder .. "/" .. name .. ".png"
			local ok = pcall(function()
				if not isfile(path) then
					local data = httpGet(CONFIG.AssetBase .. name .. ".png")
					if type(data) ~= "string" or data:sub(2, 4) ~= "PNG" then error("bad png") end
					writefile(path, data)
				end
			end)
			if ok then
				local okA, id = pcall(getAsset, path)
				if okA and id then Images[name] = id end
			end
			pending = pending - 1
		end)
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 8 do task.wait() end
end

local function icon(parent, name, size, color, props)
	local img = new("ImageLabel", {
		Name = name, Parent = parent, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size),
		Image = Images[name] or "", ImageColor3 = color or WHITE, ScaleType = Enum.ScaleType.Fit,
	})
	for k, v in pairs(props or {}) do img[k] = v end
	img.Visible = Images[name] ~= nil
	return img
end

local function readSavedKey()
	if not hasFs then return nil end
	local ok, data = pcall(function() return isfile(CONFIG.SaveFile) and readfile(CONFIG.SaveFile) end)
	if ok and type(data) == "string" and #data > 0 then return (data:gsub("%s+", "")) end
	return nil
end
local function saveKey(key)
	if not hasFs then return end
	ensureFolder(CONFIG.SaveFile:match("^(.*)/[^/]+$") or "")
	pcall(writefile, CONFIG.SaveFile, key)
end
local function clearSavedKey()
	if hasFs and delfile then pcall(function() if isfile(CONFIG.SaveFile) then delfile(CONFIG.SaveFile) end end) end
end
local function describeError(err)
	local m = tostring(err or ""):lower()
	if m:find("linked to another device") or m:find("hwid") or m:find("device mismatch") then
		return "Key is linked to another device, reset it or get a new one", "HWID"
	elseif m:find("expir") or m:find("inactive") then
		return "Your key has expired, get a new one", "EXPIRED"
	elseif m:find("blacklist") or m:find("banned") then
		return "This key has been blacklisted", "BLACKLIST"
	elseif m:find("rate") or m:find("cooldown") or m:find("too many") then
		return "Rate limited, try again in a moment", "RATE"
	elseif m:find("invalid") or m:find("not found") or m:find("wrong") or m:find("unauthorized") then
		return "Invalid key", "INVALID"
	end
	return "Key check failed: " .. tostring(err), "UNKNOWN"
end

local function runLoader(key)
	if CONFIG.LoaderUrl == "" then return false, "Loader URL is not set yet" end
	env.script_key = key
	if _G then _G.script_key = key end
	local done, ok, err = false, false, nil
	task.spawn(function()
		local body = httpGet(CONFIG.LoaderUrl)
		if type(body) ~= "string" or #body < 16 then
			ok, err, done = false, "Empty or invalid loader response", true
			return
		end
		local ls = fs("loadstring") or loadstring
		if not ls then
			ok, err, done = false, "loadstring unavailable", true
			return
		end
		local fn, perr = ls(body)
		if type(fn) ~= "function" then
			ok, err, done = false, "Loader parse error: " .. tostring(perr), true
			return
		end
		ok, err = pcall(fn, key)
		done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 6 do task.wait() end
	if done then return ok, err end
	return true
end

local function checkKey(key)
	if type(CONFIG.ValidateKey) == "function" then
		local ok, valid, msg = pcall(CONFIG.ValidateKey, key)
		if not ok then return false, "UNKNOWN", "Key check failed: " .. tostring(valid) end
		if valid == true then return true end
		local text, kind = describeError(msg or "invalid")
		return false, kind, msg or text
	end
	local ok, err = runLoader(key)
	if ok then return true end
	local text, kind = describeError(err)
	return false, kind, text
end

local function afterValidate(key)
	if type(CONFIG.ValidateKey) == "function" then
		if type(CONFIG.OnUnlocked) == "function" then
			local ok, err = pcall(CONFIG.OnUnlocked, key)
			if not ok then warn("[Void Hub] OnUnlocked error: " .. tostring(err)) end
		elseif CONFIG.LoaderUrl ~= "" then
			runLoader(key)
		end
	end
end

if env.VoidHubKeyUI and env.VoidHubKeyUI.Parent then env.VoidHubKeyUI:Destroy() end

do
	local saved = readSavedKey()
	if saved then
		local ok, kind = checkKey(saved)
		if ok then
			env.VoidHubKey = saved
			task.spawn(afterValidate, saved)
			return
		end
		if kind ~= "UNKNOWN" and kind ~= "RATE" then clearSavedKey() end
	end
end

loadAssets()

local guiParent
do
	local ok, hui = pcall(function() return gethui and gethui() end)
	if ok and hui then
		guiParent = hui
	else
		local okC, core = pcall(function() return game:GetService("CoreGui") end)
		guiParent = (okC and core) or LocalPlayer:WaitForChild("PlayerGui")
	end
end

local Gui = new("ScreenGui", {
	Name = "VoidHubKeySystem", IgnoreGuiInset = true, ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, Gui) end
Gui.Parent = guiParent
env.VoidHubKeyUI = Gui

local Dim = new("Frame", {
	Name = "Dim", Parent = Gui, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
})

local CARD_W = 520
local Holder = new("Frame", {
	Name = "Holder", Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(CARD_W, 600), BackgroundTransparency = 1,
})
local Scale = new("UIScale", { Parent = Holder, Scale = 1 })

new("ImageLabel", {
	Name = "Shadow", Parent = Holder, ZIndex = 0, BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 18),
	Size = UDim2.new(1, 90, 1, 90), Image = Images.shadow or "", ImageTransparency = 0.35,
	ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(96, 96, 160, 160),
})

local Card = new("Frame", {
	Name = "Card", Parent = Holder, ZIndex = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = C.Card, BorderSizePixel = 0, ClipsDescendants = true,
}, { corner(28), stroke(WHITE, 0.9) })

new("ImageLabel", {
	Name = "Glow", Parent = Card, ZIndex = 1, BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.fromOffset(460, 400), Image = Images.glow or "", ImageTransparency = 0.82,
})

local Body = new("Frame", {
	Name = "Body", Parent = Card, ZIndex = 2, BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, { list(Enum.FillDirection.Vertical, 0, Enum.HorizontalAlignment.Center) })

local function syncHolder()
	local s = Scale.Scale
	if s > 0 then Holder.Size = UDim2.fromOffset(CARD_W, Card.AbsoluteSize.Y / s) end
end
local function updateScale()
	local vp = Camera.ViewportSize
	local h = math.max(Card.AbsoluteSize.Y / math.max(Scale.Scale, 0.01), 560)
	Scale.Scale = math.clamp(math.min(vp.X * 0.9 / CARD_W, vp.Y * 0.9 / h), 0.45, 1)
	syncHolder()
end

local Hero = new("Frame", {
	Name = "Hero", Parent = Body, LayoutOrder = 1, BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, { pad(40, 0, 28, 0), list(Enum.FillDirection.Vertical, 14, Enum.HorizontalAlignment.Center) })

local LogoBox = new("Frame", { Name = "Logo", Parent = Hero, LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.fromOffset(84, 84) })
if Images.logo then
	icon(LogoBox, "logo", 84, WHITE)
else
	text({ Parent = LogoBox, Text = "V", TextSize = 72, FontFace = font(Enum.FontWeight.Bold),
		AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
end

local Titles = new("Frame", { Parent = Hero, LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY },
	{ list(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Center) })
text({ Parent = Titles, LayoutOrder = 1, Text = "Void Hub", TextSize = 30, FontFace = font(Enum.FontWeight.Bold) })
text({ Parent = Titles, LayoutOrder = 2, Text = "Enter your key to continue", TextSize = 15, TextColor3 = C.Sub })

local Form = new("Frame", {
	Name = "Form", Parent = Body, LayoutOrder = 2, BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, { pad(0, 32, 26, 32), list(Enum.FillDirection.Vertical, 12, Enum.HorizontalAlignment.Center) })

local Field = new("Frame", {
	Name = "InputKey", Parent = Form, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 58),
	BackgroundColor3 = C.Field, BorderSizePixel = 0,
}, { corner(16) })
local FieldStroke = stroke(WHITE, 0.86)
FieldStroke.Parent = Field

local keyIconShown = Images.icon_key ~= nil
icon(Field, "icon_key", 20, C.Muted, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0) })
local KeyBox = new("TextBox", {
	Name = "KeyBox", Parent = Field, BackgroundTransparency = 1, ClearTextOnFocus = false, Text = "",
	Position = UDim2.fromOffset(keyIconShown and 50 or 18, 0), Size = UDim2.new(1, (keyIconShown and -50 or -18) - 98, 1, 0),
	PlaceholderText = "Paste your key here", PlaceholderColor3 = C.Faint, TextColor3 = WHITE, TextSize = 16,
	FontFace = font(), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
})
local PasteBtn = new("TextButton", {
	Name = "PasteBtn", Parent = Field, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(84, 38), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, AutoButtonColor = false, Text = "",
}, { corner(11), list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
icon(PasteBtn, "icon_paste", 15, WHITE, { LayoutOrder = 1 })
text({ Parent = PasteBtn, LayoutOrder = 2, Text = "Paste", TextSize = 14, FontFace = font(Enum.FontWeight.Medium) })
hover(PasteBtn, PasteBtn, { BackgroundTransparency = 0.93 }, { BackgroundTransparency = 0.85 })
KeyBox.Focused:Connect(function() tween(FieldStroke, 0.15, { Transparency = 0.55 }) end)
KeyBox.FocusLost:Connect(function() tween(FieldStroke, 0.2, { Transparency = 0.86 }) end)

local Continue = new("TextButton", {
	Name = "ContinueBtn", Parent = Form, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 58),
	BackgroundColor3 = WHITE, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
}, { corner(16), list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
local ContinueText = text({ Parent = Continue, LayoutOrder = 1, Text = "Continue", TextSize = 17, FontFace = font(Enum.FontWeight.Bold), TextColor3 = C.Card })
local ContinueIcon = icon(Continue, "icon_arrow", 18, C.Card, { LayoutOrder = 2 })
hover(Continue, Continue, { BackgroundColor3 = WHITE }, { BackgroundColor3 = Color3.fromRGB(226, 226, 226) })

local Status = new("Frame", {
	Name = "Status", Parent = Form, LayoutOrder = 3, BackgroundTransparency = 1, Visible = false,
	Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, { list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
local StatusIcon = icon(Status, "icon_alert", 15, C.Red, { LayoutOrder = 1 })
local StatusText = text({ Parent = Status, LayoutOrder = 2, Text = "", TextSize = 14, TextColor3 = C.Sub })

local Or = new("Frame", { Name = "Or", Parent = Form, LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28) })
for _, side in ipairs({ 0, 1 }) do
	new("Frame", {
		Parent = Or, AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.fromScale(side, 0.5),
		Size = UDim2.new(0.5, -82, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0,
	})
end
text({ Parent = Or, Text = "Don't have a key?", TextSize = 13, FontFace = font(Enum.FontWeight.Medium), TextColor3 = C.Muted,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Center })

local Row = new("Frame", { Name = "GetRow", Parent = Form, LayoutOrder = 5, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 68) },
	{ list(Enum.FillDirection.Horizontal, 12) })

local function bigButton(name, order, title, sub, iconName, bg, tc, sc)
	local b = new("TextButton", {
		Name = name, Parent = Row, LayoutOrder = order, Size = UDim2.new(0.5, -6, 1, 0),
		BackgroundColor3 = bg, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
	}, { corner(16) })
	text({ Parent = b, Text = title, TextSize = 16, FontFace = font(Enum.FontWeight.Bold), TextColor3 = tc, Position = UDim2.new(0, 18, 0.5, -19) })
	text({ Parent = b, Text = sub, TextSize = 13, FontFace = font(Enum.FontWeight.Medium), TextColor3 = sc, Position = UDim2.new(0, 18, 0.5, 3) })
	icon(b, iconName, 20, tc, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0) })
	return b
end

local showPremium = CONFIG.PremiumLink ~= ""

local GetKey = bigButton("GetKeyBtn", 1, "Get Key", "Free via LootLabs", "icon_external", C.Field, WHITE, Color3.fromRGB(138, 138, 138))
local GetStroke = stroke(WHITE, 0.88)
GetStroke.Parent = GetKey
hover(GetKey, GetStroke, { Transparency = 0.88 }, { Transparency = 0.7 })

local Premium
if showPremium then
	Premium = bigButton("PremiumBtn", 2, "Premium", "No key needed", "icon_crown", WHITE, C.GoldText, C.GoldSub)
	local PremiumGrad = new("UIGradient", { Parent = Premium, Color = ColorSequence.new(C.GoldA, C.GoldB) })
	hover(Premium, PremiumGrad, { Rotation = 0 }, { Rotation = 25 })
else
	GetKey.Size = UDim2.new(1, 0, 1, 0)
end

local Footer = new("Frame", {
	Name = "Footer", Parent = Body, LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58),
})
new("Frame", { Parent = Footer, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0 })
local Links = new("Frame", { Parent = Footer, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 0), Size = UDim2.new(0.6, 0, 1, 0) },
	{ list(Enum.FillDirection.Horizontal, 20, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
local function footLink(iconName, label, order)
	local b = new("TextButton", {
		Parent = Links, LayoutOrder = order, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Text = "",
	}, { list(Enum.FillDirection.Horizontal, 7, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
	local ic = icon(b, iconName, 16, C.Link, { LayoutOrder = 1 })
	local tx = text({ Parent = b, LayoutOrder = 2, Text = label, TextSize = 14, FontFace = font(Enum.FontWeight.Medium), TextColor3 = C.Link })
	b.MouseEnter:Connect(function() tween(tx, 0.15, { TextColor3 = WHITE }) tween(ic, 0.15, { ImageColor3 = WHITE }) end)
	b.MouseLeave:Connect(function() tween(tx, 0.2, { TextColor3 = C.Link }) tween(ic, 0.2, { ImageColor3 = C.Link }) end)
	return b
end
local DiscordBtn = footLink("icon_chat", "Discord", 1)
local WebsiteBtn = footLink("icon_globe", "Website", 2)
text({ Parent = Footer, Text = "Key saved after first use", TextSize = 13, TextColor3 = C.Faint,
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -32, 0.5, 0), TextXAlignment = Enum.TextXAlignment.Right })

local CloseBtn = new("TextButton", {
	Name = "CloseBtn", Parent = Card, ZIndex = 5, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 18),
	Size = UDim2.fromOffset(38, 38), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, AutoButtonColor = false,
	Text = Images.icon_close and "" or "X", TextSize = 15, FontFace = font(Enum.FontWeight.Bold), TextColor3 = Color3.fromRGB(212, 212, 212),
}, { corner(12) })
icon(CloseBtn, "icon_close", 16, Color3.fromRGB(212, 212, 212), { ZIndex = 6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
hover(CloseBtn, CloseBtn, { BackgroundTransparency = 0.94 }, { BackgroundTransparency = 0.86 })

local connections = {}
table.insert(connections, Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncHolder))
table.insert(connections, Camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))

local function setStatus(msg, color, iconName)
	if not msg or msg == "" then Status.Visible = false return end
	StatusText.Text = msg
	StatusText.TextColor3 = color or C.Sub
	if iconName and Images[iconName] then
		StatusIcon.Image = Images[iconName]
		StatusIcon.ImageColor3 = color or C.Sub
		StatusIcon.Visible = true
	else
		StatusIcon.Visible = false
	end
	Status.Visible = true
end

local function copy(value, okMsg)
	if not value or value == "" then setStatus("Link not set yet", C.Amber, "icon_alert") return end
	if setClip then
		pcall(setClip, value)
		setStatus(okMsg, C.Green, "icon_check")
	else
		setStatus(value, C.Sub)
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
	for _, d in ipairs(Holder:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			tween(d, 0.2, { TextTransparency = 1, BackgroundTransparency = 1 })
		elseif d:IsA("ImageLabel") then
			tween(d, 0.2, { ImageTransparency = 1 })
		elseif d:IsA("Frame") then
			tween(d, 0.2, { BackgroundTransparency = 1 })
		elseif d:IsA("UIStroke") then
			tween(d, 0.2, { Transparency = 1 })
		end
	end
	task.delay(0.3, function()
		Gui:Destroy()
		if env.VoidHubKeyUI == Gui then env.VoidHubKeyUI = nil end
	end)
end

local function unlock(key)
	saveKey(key)
	env.VoidHubKey = key
	setStatus("Key accepted, loading Void Hub", C.Green, "icon_check")
	task.delay(0.6, function()
		close()
		task.spawn(afterValidate, key)
	end)
end

local busy = false
local function submit()
	if busy or closing then return end
	local key = (KeyBox.Text or ""):gsub("%s+", "")
	if key == "" then setStatus("Paste your key first", C.Amber, "icon_alert") return end
	busy = true
	ContinueText.Text = "Checking..."
	ContinueIcon.Visible = false
	setStatus(nil)
	local ok, kind, msg = checkKey(key)
	busy = false
	ContinueText.Text = "Continue"
	ContinueIcon.Visible = Images.icon_arrow ~= nil
	if ok then
		unlock(key)
	else
		if kind ~= "UNKNOWN" and kind ~= "RATE" then clearSavedKey() end
		setStatus(msg or "Invalid key", C.Red, "icon_alert")
		tween(FieldStroke, 0.1, { Color = C.Red, Transparency = 0.3 })
		task.delay(1.2, function() tween(FieldStroke, 0.3, { Color = WHITE, Transparency = 0.86 }) end)
	end
end

Continue.MouseButton1Click:Connect(submit)
KeyBox.FocusLost:Connect(function(enter) if enter then submit() end end)
PasteBtn.MouseButton1Click:Connect(function()
	if getClip then
		local ok, v = pcall(getClip)
		if ok and type(v) == "string" and v ~= "" then KeyBox.Text = (v:gsub("%s+", "")) return end
	end
	KeyBox:CaptureFocus()
end)
GetKey.MouseButton1Click:Connect(function() copy(CONFIG.LootLabsLink, "LootLabs link copied, open it in your browser") end)
if Premium then Premium.MouseButton1Click:Connect(function() copy(CONFIG.PremiumLink, "Premium link copied") end) end
DiscordBtn.MouseButton1Click:Connect(function() copy(CONFIG.DiscordLink, "Discord link copied") end)
WebsiteBtn.MouseButton1Click:Connect(function() copy(CONFIG.WebsiteLink, "Website link copied") end)
CloseBtn.MouseButton1Click:Connect(close)

do
	local dragging, startInput, startPos
	table.insert(connections, Card.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startInput, startPos = true, input.Position, Holder.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			Holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
end

tween(Dim, 0.3, { BackgroundTransparency = 0.45 })
task.defer(function()
	updateScale()
	local target = Scale.Scale
	Scale.Scale = target * 0.92
	tween(Scale, 0.35, { Scale = target })
end)
