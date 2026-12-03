--[=[
 d888b  db    db d888888b      .d888b.      db      db    db  .d8b.  
88' Y8b 88    88   `88'        VP  `8D      88      88    88 d8' `8b 
88      88    88    88            odD'      88      88    88 88ooo88 
88  ooo 88    88    88          .88'        88      88    88 88~~~88 
88. ~8~ 88b  d88   .88.        j88.         88booo. 88b  d88 88   88    @uniquadev
 Y888P  ~Y8888P' Y888888P      888888D      Y88888P ~Y8888P' YP   YP  CONVERTER 
]=]

-- Instances: 733 | Scripts: 0 | Modules: 0 | Tags: 0
local G2L = {};

-- StarterGui.VoidHubUI
G2L["1"] = Instance.new("ScreenGui", game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"));
G2L["1"]["IgnoreGuiInset"] = true;
G2L["1"]["ScreenInsets"] = Enum.ScreenInsets.None;
G2L["1"]["Name"] = [[VoidHubUI]];
G2L["1"]["ZIndexBehavior"] = Enum.ZIndexBehavior.Sibling;

-- StarterGui.VoidHubUI.Keysystem
G2L["13b"] = Instance.new("Frame", G2L["1"]);
G2L["13b"]["Visible"] = false;
G2L["13b"]["ZIndex"] = -1;
G2L["13b"]["BorderSizePixel"] = 0;
G2L["13b"]["BackgroundColor3"] = Color3.fromRGB(17, 17, 17);
G2L["13b"]["AnchorPoint"] = Vector2.new(0.5, 0.5);
G2L["13b"]["Size"] = UDim2.new(1, 0, 1, 0);
G2L["13b"]["Position"] = UDim2.new(0.5, 0, 0.5, 0);
G2L["13b"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["13b"]["Name"] = [[Keysystem]];


-- StarterGui.VoidHubUI.Keysystem.Main
G2L["13c"] = Instance.new("Frame", G2L["13b"]);
G2L["13c"]["BorderSizePixel"] = 0;
G2L["13c"]["BackgroundColor3"] = Color3.fromRGB(17, 17, 17);
G2L["13c"]["AnchorPoint"] = Vector2.new(0.5, 0.5);
G2L["13c"]["Size"] = UDim2.new(1, 0, 1, 0);
G2L["13c"]["Position"] = UDim2.new(0.5, 0, 0.5, 0);
G2L["13c"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["13c"]["Name"] = [[Main]];
G2L["13c"]["BackgroundTransparency"] = 1;


-- StarterGui.VoidHubUI.Keysystem.Main.UIAspectRatioConstraint
G2L["13d"] = Instance.new("UIAspectRatioConstraint", G2L["13c"]);
G2L["13d"]["AspectRatio"] = 1.81805;


-- StarterGui.VoidHubUI.Keysystem.Main.Logo
G2L["13e"] = Instance.new("ImageLabel", G2L["13c"]);
G2L["13e"]["BorderSizePixel"] = 0;
G2L["13e"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["13e"]["Image"] = [[rbxassetid://120706431417016]];
G2L["13e"]["Size"] = UDim2.new(0.1576, 0, 0.28653, 0);
G2L["13e"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["13e"]["BackgroundTransparency"] = 1;
G2L["13e"]["Name"] = [[Logo]];
G2L["13e"]["Position"] = UDim2.new(0.4208, 0, 0.11461, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.InputKey
G2L["13f"] = Instance.new("Frame", G2L["13c"]);
G2L["13f"]["BorderSizePixel"] = 0;
G2L["13f"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["13f"]["Size"] = UDim2.new(0.52009, 0, 0.09456, 0);
G2L["13f"]["Position"] = UDim2.new(0.23956, 0, 0.45272, 0);
G2L["13f"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["13f"]["Name"] = [[InputKey]];


-- StarterGui.VoidHubUI.Keysystem.Main.InputKey.UICorner
G2L["140"] = Instance.new("UICorner", G2L["13f"]);
G2L["140"]["CornerRadius"] = UDim.new(0.12121, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.InputKey.UIGradient
G2L["141"] = Instance.new("UIGradient", G2L["13f"]);
G2L["141"]["Rotation"] = 90;
G2L["141"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(36, 36, 36)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.Main.InputKey.Icon
G2L["142"] = Instance.new("ImageLabel", G2L["13f"]);
G2L["142"]["BorderSizePixel"] = 0;
G2L["142"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["142"]["ImageColor3"] = Color3.fromRGB(57, 57, 57);
G2L["142"]["Image"] = [[rbxassetid://92383235836969]];
G2L["142"]["Size"] = UDim2.new(0.05, 0, 0.5, 0);
G2L["142"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["142"]["BackgroundTransparency"] = 1;
G2L["142"]["Name"] = [[Icon]];
G2L["142"]["Position"] = UDim2.new(0.02424, 0, 0.24242, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.InputKey.TextBox
G2L["143"] = Instance.new("TextBox", G2L["13f"]);
G2L["143"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["143"]["PlaceholderColor3"] = Color3.fromRGB(57, 57, 57);
G2L["143"]["BorderSizePixel"] = 0;
G2L["143"]["TextWrapped"] = true;
G2L["143"]["TextStrokeColor3"] = Color3.fromRGB(214, 214, 214);
G2L["143"]["TextSize"] = 14;
G2L["143"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
G2L["143"]["TextScaled"] = true;
G2L["143"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["143"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["143"]["PlaceholderText"] = [[Enter your Key..]];
G2L["143"]["Size"] = UDim2.new(0.87727, 0, 0.5, 0);
G2L["143"]["Position"] = UDim2.new(0.09848, 0, 0.24242, 0);
G2L["143"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["143"]["Text"] = [[]];
G2L["143"]["BackgroundTransparency"] = 1;


-- StarterGui.VoidHubUI.Keysystem.Main.BuyKeyBtn
G2L["144"] = Instance.new("TextButton", G2L["13c"]);
G2L["144"]["BorderSizePixel"] = 0;
G2L["144"]["AutoButtonColor"] = false;
G2L["144"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["144"]["Selectable"] = false;
G2L["144"]["Size"] = UDim2.new(0.25217, 0, 0.09456, 0);
G2L["144"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["144"]["Text"] = [[]];
G2L["144"]["Name"] = [[BuyKeyBtn]];
G2L["144"]["Position"] = UDim2.new(0.23956, 0, 0.69771, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.BuyKeyBtn.UICorner
G2L["145"] = Instance.new("UICorner", G2L["144"]);
G2L["145"]["CornerRadius"] = UDim.new(0.12121, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.BuyKeyBtn.TextLabel
G2L["146"] = Instance.new("TextLabel", G2L["144"]);
G2L["146"]["TextWrapped"] = true;
G2L["146"]["TextStrokeTransparency"] = 0.9;
G2L["146"]["BorderSizePixel"] = 0;
G2L["146"]["TextSize"] = 14;
G2L["146"]["TextStrokeColor3"] = Color3.fromRGB(255, 255, 255);
G2L["146"]["TextScaled"] = true;
G2L["146"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["146"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["146"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
G2L["146"]["BackgroundTransparency"] = 1;
G2L["146"]["Size"] = UDim2.new(0.85789, 0, 0.50907, 0);
G2L["146"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["146"]["Text"] = [[Buy Premium]];
G2L["146"]["Position"] = UDim2.new(0.07081, 0, 0.24075, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.BuyKeyBtn.TextLabel.UIGradient
G2L["147"] = Instance.new("UIGradient", G2L["146"]);
G2L["147"]["Rotation"] = 90;
G2L["147"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(228, 221, 156)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(104, 100, 73))};


-- StarterGui.VoidHubUI.Keysystem.Main.BuyKeyBtn.UIGradient
G2L["148"] = Instance.new("UIGradient", G2L["144"]);
G2L["148"]["Rotation"] = 90;
G2L["148"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(130, 127, 89)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(48, 47, 34))};


-- StarterGui.VoidHubUI.Keysystem.Main.GetKeyBtn
G2L["149"] = Instance.new("TextButton", G2L["13c"]);
G2L["149"]["BorderSizePixel"] = 0;
G2L["149"]["AutoButtonColor"] = false;
G2L["149"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["149"]["Selectable"] = false;
G2L["149"]["Size"] = UDim2.new(0.52009, 0, 0.09456, 0);
G2L["149"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["149"]["Text"] = [[]];
G2L["149"]["Name"] = [[GetKeyBtn]];
G2L["149"]["Position"] = UDim2.new(0.23956, 0, 0.57593, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.GetKeyBtn.UICorner
G2L["14a"] = Instance.new("UICorner", G2L["149"]);
G2L["14a"]["CornerRadius"] = UDim.new(0.12121, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.GetKeyBtn.UIGradient
G2L["14b"] = Instance.new("UIGradient", G2L["149"]);
G2L["14b"]["Rotation"] = 90;
G2L["14b"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(54, 54, 54)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.Main.GetKeyBtn.TextLabel
G2L["14c"] = Instance.new("TextLabel", G2L["149"]);
G2L["14c"]["TextWrapped"] = true;
G2L["14c"]["TextStrokeTransparency"] = 0.9;
G2L["14c"]["BorderSizePixel"] = 0;
G2L["14c"]["TextSize"] = 14;
G2L["14c"]["TextStrokeColor3"] = Color3.fromRGB(255, 255, 255);
G2L["14c"]["TextScaled"] = true;
G2L["14c"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["14c"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["14c"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
G2L["14c"]["BackgroundTransparency"] = 1;
G2L["14c"]["Size"] = UDim2.new(0.85789, 0, 0.50907, 0);
G2L["14c"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["14c"]["Text"] = [[Get Key]];
G2L["14c"]["Position"] = UDim2.new(0.07081, 0, 0.24075, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.GetKeyBtn.TextLabel.UIGradient
G2L["14d"] = Instance.new("UIGradient", G2L["14c"]);
G2L["14d"]["Rotation"] = 90;
G2L["14d"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(167, 167, 167)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(60, 60, 60))};


-- StarterGui.VoidHubUI.Keysystem.Main.CheckKeyBtn
G2L["14e"] = Instance.new("TextButton", G2L["13c"]);
G2L["14e"]["BorderSizePixel"] = 0;
G2L["14e"]["AutoButtonColor"] = false;
G2L["14e"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["14e"]["Selectable"] = false;
G2L["14e"]["Size"] = UDim2.new(0.25217, 0, 0.09456, 0);
G2L["14e"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["14e"]["Text"] = [[]];
G2L["14e"]["Name"] = [[CheckKeyBtn]];
G2L["14e"]["Position"] = UDim2.new(0.50655, 0, 0.69771, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.CheckKeyBtn.UICorner
G2L["14f"] = Instance.new("UICorner", G2L["14e"]);
G2L["14f"]["CornerRadius"] = UDim.new(0.12121, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.CheckKeyBtn.TextLabel
G2L["150"] = Instance.new("TextLabel", G2L["14e"]);
G2L["150"]["TextWrapped"] = true;
G2L["150"]["TextStrokeTransparency"] = 0.9;
G2L["150"]["BorderSizePixel"] = 0;
G2L["150"]["TextSize"] = 14;
G2L["150"]["TextStrokeColor3"] = Color3.fromRGB(255, 255, 255);
G2L["150"]["TextScaled"] = true;
G2L["150"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["150"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["150"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
G2L["150"]["BackgroundTransparency"] = 1;
G2L["150"]["Size"] = UDim2.new(0.85789, 0, 0.50907, 0);
G2L["150"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["150"]["Text"] = [[Check Key]];
G2L["150"]["Position"] = UDim2.new(0.07081, 0, 0.24075, 0);


-- StarterGui.VoidHubUI.Keysystem.Main.CheckKeyBtn.TextLabel.UIGradient
G2L["151"] = Instance.new("UIGradient", G2L["150"]);
G2L["151"]["Rotation"] = 90;
G2L["151"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(255, 255, 255)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(121, 121, 121))};


-- StarterGui.VoidHubUI.Keysystem.Main.CheckKeyBtn.UIGradient
G2L["152"] = Instance.new("UIGradient", G2L["14e"]);
G2L["152"]["Rotation"] = 90;
G2L["152"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(173, 173, 173)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(62, 62, 62))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider
G2L["153"] = Instance.new("Frame", G2L["13b"]);
G2L["153"]["Visible"] = false;
G2L["153"]["BorderSizePixel"] = 0;
G2L["153"]["BackgroundColor3"] = Color3.fromRGB(17, 17, 17);
G2L["153"]["AnchorPoint"] = Vector2.new(0.5, 0.5);
G2L["153"]["Size"] = UDim2.new(1, 0, 1, 0);
G2L["153"]["Position"] = UDim2.new(0.5, 0, 0.5, 0);
G2L["153"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["153"]["Name"] = [[ChooseProvider]];
G2L["153"]["BackgroundTransparency"] = 0.6;


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.UIAspectRatioConstraint
G2L["154"] = Instance.new("UIAspectRatioConstraint", G2L["153"]);
G2L["154"]["AspectRatio"] = 1.81805;


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider
G2L["155"] = Instance.new("Frame", G2L["153"]);
G2L["155"]["BorderSizePixel"] = 0;
G2L["155"]["BackgroundColor3"] = Color3.fromRGB(34, 34, 34);
G2L["155"]["Size"] = UDim2.new(0.52009, 0, 0.79656, 0);
G2L["155"]["Position"] = UDim2.new(0.23956, 0, 0.10029, 0);
G2L["155"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["155"]["Name"] = [[ChooseProvider]];


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.Icon
G2L["156"] = Instance.new("ImageLabel", G2L["155"]);
G2L["156"]["BorderSizePixel"] = 0;
G2L["156"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["156"]["ImageColor3"] = Color3.fromRGB(231, 231, 231);
G2L["156"]["Image"] = [[rbxassetid://93061724939335]];
G2L["156"]["Size"] = UDim2.new(0.05406, 0, 0.06382, 0);
G2L["156"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["156"]["BackgroundTransparency"] = 1;
G2L["156"]["Name"] = [[Icon]];
G2L["156"]["Position"] = UDim2.new(0.0303, 0, 0.03661, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer
G2L["157"] = Instance.new("Frame", G2L["155"]);
G2L["157"]["Active"] = true;
G2L["157"]["BorderSizePixel"] = 0;
G2L["157"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["157"]["Selectable"] = true;
G2L["157"]["ClipsDescendants"] = true;
G2L["157"]["Size"] = UDim2.new(0.93939, 0, 0.65827, 0);
G2L["157"]["Position"] = UDim2.new(0.0303, 0, 0.14928, 0);
G2L["157"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["157"]["Name"] = [[OptionContainer]];
G2L["157"]["BackgroundTransparency"] = 1;


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.UIListLayout
G2L["158"] = Instance.new("UIListLayout", G2L["157"]);
G2L["158"]["HorizontalAlignment"] = Enum.HorizontalAlignment.Center;
G2L["158"]["Padding"] = UDim.new(0.05, 0);
G2L["158"]["SortOrder"] = Enum.SortOrder.LayoutOrder;


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise
G2L["159"] = Instance.new("Frame", G2L["157"]);
G2L["159"]["BorderSizePixel"] = 0;
G2L["159"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["159"]["Size"] = UDim2.new(1, 0, 0.30055, 0);
G2L["159"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["159"]["Name"] = [[Linkvertise]];


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.Active
G2L["15a"] = Instance.new("UIGradient", G2L["159"]);
G2L["15a"]["Rotation"] = 90;
G2L["15a"]["Name"] = [[Active]];
G2L["15a"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(64, 64, 64)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.UICorner
G2L["15b"] = Instance.new("UICorner", G2L["159"]);
G2L["15b"]["CornerRadius"] = UDim.new(0.07273, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.Icon
G2L["15c"] = Instance.new("ImageLabel", G2L["159"]);
G2L["15c"]["BorderSizePixel"] = 0;
G2L["15c"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["15c"]["ImageColor3"] = Color3.fromRGB(214, 214, 214);
G2L["15c"]["Image"] = [[rbxassetid://115738297358383]];
G2L["15c"]["Size"] = UDim2.new(0.04839, 0, 0.27273, 0);
G2L["15c"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["15c"]["BackgroundTransparency"] = 1;
G2L["15c"]["Name"] = [[Icon]];
G2L["15c"]["Position"] = UDim2.new(0.02419, 0, 0.13636, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.ProviderName
G2L["15d"] = Instance.new("TextLabel", G2L["159"]);
G2L["15d"]["TextWrapped"] = true;
G2L["15d"]["TextStrokeTransparency"] = 0.9;
G2L["15d"]["BorderSizePixel"] = 0;
G2L["15d"]["TextSize"] = 14;
G2L["15d"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["15d"]["TextStrokeColor3"] = Color3.fromRGB(214, 214, 214);
G2L["15d"]["TextScaled"] = true;
G2L["15d"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["15d"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["15d"]["TextColor3"] = Color3.fromRGB(226, 226, 226);
G2L["15d"]["BackgroundTransparency"] = 1;
G2L["15d"]["Size"] = UDim2.new(0.76239, 0, 0.33019, 0);
G2L["15d"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["15d"]["Text"] = [[Linkvertise]];
G2L["15d"]["Name"] = [[ProviderName]];
G2L["15d"]["Position"] = UDim2.new(0.09369, 0, 0.1, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.ProviderDescription
G2L["15e"] = Instance.new("TextLabel", G2L["159"]);
G2L["15e"]["TextWrapped"] = true;
G2L["15e"]["BorderSizePixel"] = 0;
G2L["15e"]["TextSize"] = 14;
G2L["15e"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["15e"]["TextStrokeColor3"] = Color3.fromRGB(141, 141, 141);
G2L["15e"]["TextScaled"] = true;
G2L["15e"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["15e"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["15e"]["TextColor3"] = Color3.fromRGB(141, 141, 141);
G2L["15e"]["BackgroundTransparency"] = 1;
G2L["15e"]["Size"] = UDim2.new(0.83336, 0, 0.42081, 0);
G2L["15e"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["15e"]["Text"] = [[Linkvertise is easy with 2 Ad Steps. Paste the link in your browser and complete the ad steprs to access the script.]];
G2L["15e"]["Name"] = [[ProviderDescription]];
G2L["15e"]["Position"] = UDim2.new(0.02272, 0, 0.43019, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.SelectBtn
G2L["15f"] = Instance.new("TextButton", G2L["159"]);
G2L["15f"]["BorderSizePixel"] = 0;
G2L["15f"]["TextSize"] = 14;
G2L["15f"]["AutoButtonColor"] = false;
G2L["15f"]["TextColor3"] = Color3.fromRGB(0, 0, 0);
G2L["15f"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["15f"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["15f"]["Size"] = UDim2.new(0.06129, 0, 0.34545, 0);
G2L["15f"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["15f"]["Text"] = [[]];
G2L["15f"]["Name"] = [[SelectBtn]];
G2L["15f"]["Position"] = UDim2.new(0.89355, 0, 0.32727, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.SelectBtn.UICorner
G2L["160"] = Instance.new("UICorner", G2L["15f"]);
G2L["160"]["CornerRadius"] = UDim.new(0.15789, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.SelectBtn.Active
G2L["161"] = Instance.new("UIGradient", G2L["15f"]);
G2L["161"]["Rotation"] = 90;
G2L["161"]["Name"] = [[Active]];
G2L["161"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(141, 141, 141)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(78, 78, 78))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.SelectBtn.Inactive
G2L["162"] = Instance.new("UIGradient", G2L["15f"]);
G2L["162"]["Enabled"] = false;
G2L["162"]["Rotation"] = 90;
G2L["162"]["Name"] = [[Inactive]];
G2L["162"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(36, 36, 36)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.SelectBtn.CheckIcon
G2L["163"] = Instance.new("ImageLabel", G2L["15f"]);
G2L["163"]["BorderSizePixel"] = 0;
G2L["163"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["163"]["Image"] = [[rbxassetid://131852959159581]];
G2L["163"]["Size"] = UDim2.new(0.78947, 0, 0.78947, 0);
G2L["163"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["163"]["BackgroundTransparency"] = 1;
G2L["163"]["Name"] = [[CheckIcon]];
G2L["163"]["Position"] = UDim2.new(0.10526, 0, 0.10526, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Linkvertise.Inactive
G2L["164"] = Instance.new("UIGradient", G2L["159"]);
G2L["164"]["Enabled"] = false;
G2L["164"]["Rotation"] = 90;
G2L["164"]["Name"] = [[Inactive]];
G2L["164"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(43, 43, 43)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink
G2L["165"] = Instance.new("Frame", G2L["157"]);
G2L["165"]["BorderSizePixel"] = 0;
G2L["165"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["165"]["Size"] = UDim2.new(1, 0, 0.30055, 0);
G2L["165"]["Position"] = UDim2.new(0, 0, 0.35055, 0);
G2L["165"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["165"]["Name"] = [[Lootlink]];


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.UICorner
G2L["166"] = Instance.new("UICorner", G2L["165"]);
G2L["166"]["CornerRadius"] = UDim.new(0.07273, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.Inactive
G2L["167"] = Instance.new("UIGradient", G2L["165"]);
G2L["167"]["Rotation"] = 90;
G2L["167"]["Name"] = [[Inactive]];
G2L["167"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(43, 43, 43)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.Active
G2L["168"] = Instance.new("UIGradient", G2L["165"]);
G2L["168"]["Enabled"] = false;
G2L["168"]["Rotation"] = 90;
G2L["168"]["Name"] = [[Active]];
G2L["168"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(64, 64, 64)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.SelectBtn
G2L["169"] = Instance.new("TextButton", G2L["165"]);
G2L["169"]["BorderSizePixel"] = 0;
G2L["169"]["TextSize"] = 14;
G2L["169"]["AutoButtonColor"] = false;
G2L["169"]["TextColor3"] = Color3.fromRGB(0, 0, 0);
G2L["169"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["169"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["169"]["Size"] = UDim2.new(0.06129, 0, 0.34545, 0);
G2L["169"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["169"]["Text"] = [[]];
G2L["169"]["Name"] = [[SelectBtn]];
G2L["169"]["Position"] = UDim2.new(0.89355, 0, 0.32727, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.SelectBtn.UICorner
G2L["16a"] = Instance.new("UICorner", G2L["169"]);
G2L["16a"]["CornerRadius"] = UDim.new(0.15789, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.SelectBtn.Active
G2L["16b"] = Instance.new("UIGradient", G2L["169"]);
G2L["16b"]["Enabled"] = false;
G2L["16b"]["Rotation"] = 90;
G2L["16b"]["Name"] = [[Active]];
G2L["16b"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(141, 141, 141)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(78, 78, 78))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.SelectBtn.Inactive
G2L["16c"] = Instance.new("UIGradient", G2L["169"]);
G2L["16c"]["Rotation"] = 90;
G2L["16c"]["Name"] = [[Inactive]];
G2L["16c"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(67, 67, 67)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(41, 41, 41))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.SelectBtn.CheckIcon
G2L["16d"] = Instance.new("ImageLabel", G2L["169"]);
G2L["16d"]["BorderSizePixel"] = 0;
G2L["16d"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["16d"]["Image"] = [[rbxassetid://131852959159581]];
G2L["16d"]["Size"] = UDim2.new(0.78947, 0, 0.78947, 0);
G2L["16d"]["Visible"] = false;
G2L["16d"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["16d"]["BackgroundTransparency"] = 1;
G2L["16d"]["Name"] = [[CheckIcon]];
G2L["16d"]["Position"] = UDim2.new(0.10526, 0, 0.10526, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.Icon
G2L["16e"] = Instance.new("ImageLabel", G2L["165"]);
G2L["16e"]["BorderSizePixel"] = 0;
G2L["16e"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["16e"]["ImageColor3"] = Color3.fromRGB(162, 162, 162);
G2L["16e"]["Image"] = [[rbxassetid://88615931418010]];
G2L["16e"]["Size"] = UDim2.new(0.06452, 0, 0.36364, 0);
G2L["16e"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["16e"]["BackgroundTransparency"] = 1;
G2L["16e"]["Name"] = [[Icon]];
G2L["16e"]["Position"] = UDim2.new(0.01613, 0, 0.08182, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.ProviderName
G2L["16f"] = Instance.new("TextLabel", G2L["165"]);
G2L["16f"]["TextWrapped"] = true;
G2L["16f"]["TextStrokeTransparency"] = 0.9;
G2L["16f"]["BorderSizePixel"] = 0;
G2L["16f"]["TextSize"] = 14;
G2L["16f"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["16f"]["TextStrokeColor3"] = Color3.fromRGB(162, 162, 162);
G2L["16f"]["TextScaled"] = true;
G2L["16f"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["16f"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["16f"]["TextColor3"] = Color3.fromRGB(162, 162, 162);
G2L["16f"]["BackgroundTransparency"] = 1;
G2L["16f"]["Size"] = UDim2.new(0.76239, 0, 0.33019, 0);
G2L["16f"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["16f"]["Text"] = [[LootLabs]];
G2L["16f"]["Name"] = [[ProviderName]];
G2L["16f"]["Position"] = UDim2.new(0.09369, 0, 0.1, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.ProviderDescription
G2L["170"] = Instance.new("TextLabel", G2L["165"]);
G2L["170"]["TextWrapped"] = true;
G2L["170"]["BorderSizePixel"] = 0;
G2L["170"]["TextSize"] = 14;
G2L["170"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["170"]["TextStrokeColor3"] = Color3.fromRGB(141, 141, 141);
G2L["170"]["TextScaled"] = true;
G2L["170"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["170"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["170"]["TextColor3"] = Color3.fromRGB(141, 141, 141);
G2L["170"]["BackgroundTransparency"] = 1;
G2L["170"]["Size"] = UDim2.new(0.83336, 0, 0.42081, 0);
G2L["170"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["170"]["Text"] = [[LootLabs is Medium with 2 Ad Steps. Paste the link in your browser and complete the ad steprs to access the script.]];
G2L["170"]["Name"] = [[ProviderDescription]];
G2L["170"]["Position"] = UDim2.new(0.02272, 0, 0.43019, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Lootlink.Frame
G2L["171"] = Instance.new("Frame", G2L["165"]);
G2L["171"]["Visible"] = false;
G2L["171"]["BorderSizePixel"] = 0;
G2L["171"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["171"]["Size"] = UDim2.new(0.02419, 0, 0.13636, 0);
G2L["171"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink
G2L["172"] = Instance.new("Frame", G2L["157"]);
G2L["172"]["BorderSizePixel"] = 0;
G2L["172"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["172"]["Size"] = UDim2.new(1, 0, 0.30055, 0);
G2L["172"]["Position"] = UDim2.new(0, 0, 0.70109, 0);
G2L["172"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["172"]["Name"] = [[Workink]];


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.UICorner
G2L["173"] = Instance.new("UICorner", G2L["172"]);
G2L["173"]["CornerRadius"] = UDim.new(0.07273, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.Active
G2L["174"] = Instance.new("UIGradient", G2L["172"]);
G2L["174"]["Enabled"] = false;
G2L["174"]["Rotation"] = 90;
G2L["174"]["Name"] = [[Active]];
G2L["174"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(64, 64, 64)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.Inactive
G2L["175"] = Instance.new("UIGradient", G2L["172"]);
G2L["175"]["Rotation"] = 90;
G2L["175"]["Name"] = [[Inactive]];
G2L["175"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(43, 43, 43)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.SelectBtn
G2L["176"] = Instance.new("TextButton", G2L["172"]);
G2L["176"]["BorderSizePixel"] = 0;
G2L["176"]["TextSize"] = 14;
G2L["176"]["AutoButtonColor"] = false;
G2L["176"]["TextColor3"] = Color3.fromRGB(0, 0, 0);
G2L["176"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["176"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["176"]["Size"] = UDim2.new(0.06129, 0, 0.34545, 0);
G2L["176"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["176"]["Text"] = [[]];
G2L["176"]["Name"] = [[SelectBtn]];
G2L["176"]["Position"] = UDim2.new(0.89355, 0, 0.32727, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.SelectBtn.UICorner
G2L["177"] = Instance.new("UICorner", G2L["176"]);
G2L["177"]["CornerRadius"] = UDim.new(0.15789, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.SelectBtn.Active
G2L["178"] = Instance.new("UIGradient", G2L["176"]);
G2L["178"]["Enabled"] = false;
G2L["178"]["Rotation"] = 90;
G2L["178"]["Name"] = [[Active]];
G2L["178"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(141, 141, 141)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(78, 78, 78))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.SelectBtn.Inactive
G2L["179"] = Instance.new("UIGradient", G2L["176"]);
G2L["179"]["Rotation"] = 90;
G2L["179"]["Name"] = [[Inactive]];
G2L["179"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(67, 67, 67)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(41, 41, 41))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.SelectBtn.CheckIcon
G2L["17a"] = Instance.new("ImageLabel", G2L["176"]);
G2L["17a"]["BorderSizePixel"] = 0;
G2L["17a"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["17a"]["Image"] = [[rbxassetid://131852959159581]];
G2L["17a"]["Size"] = UDim2.new(0.78947, 0, 0.78947, 0);
G2L["17a"]["Visible"] = false;
G2L["17a"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["17a"]["BackgroundTransparency"] = 1;
G2L["17a"]["Name"] = [[CheckIcon]];
G2L["17a"]["Position"] = UDim2.new(0.10526, 0, 0.10526, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.ProviderDescription
G2L["17b"] = Instance.new("TextLabel", G2L["172"]);
G2L["17b"]["TextWrapped"] = true;
G2L["17b"]["BorderSizePixel"] = 0;
G2L["17b"]["TextSize"] = 14;
G2L["17b"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["17b"]["TextStrokeColor3"] = Color3.fromRGB(141, 141, 141);
G2L["17b"]["TextScaled"] = true;
G2L["17b"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["17b"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["17b"]["TextColor3"] = Color3.fromRGB(141, 141, 141);
G2L["17b"]["BackgroundTransparency"] = 1;
G2L["17b"]["Size"] = UDim2.new(0.83336, 0, 0.42081, 0);
G2L["17b"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["17b"]["Text"] = [[Workink is easy ( high ) with 2 Ad Steps. Paste the link in your browser and complete the ad steprs to access the script.]];
G2L["17b"]["Name"] = [[ProviderDescription]];
G2L["17b"]["Position"] = UDim2.new(0.02272, 0, 0.43019, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.ProviderName
G2L["17c"] = Instance.new("TextLabel", G2L["172"]);
G2L["17c"]["TextWrapped"] = true;
G2L["17c"]["TextStrokeTransparency"] = 0.9;
G2L["17c"]["BorderSizePixel"] = 0;
G2L["17c"]["TextSize"] = 14;
G2L["17c"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["17c"]["TextStrokeColor3"] = Color3.fromRGB(162, 162, 162);
G2L["17c"]["TextScaled"] = true;
G2L["17c"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["17c"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["17c"]["TextColor3"] = Color3.fromRGB(162, 162, 162);
G2L["17c"]["BackgroundTransparency"] = 1;
G2L["17c"]["Size"] = UDim2.new(0.76239, 0, 0.33019, 0);
G2L["17c"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["17c"]["Text"] = [[Workink]];
G2L["17c"]["Name"] = [[ProviderName]];
G2L["17c"]["Position"] = UDim2.new(0.09369, 0, 0.1, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.OptionContainer.Workink.Icon
G2L["17d"] = Instance.new("ImageLabel", G2L["172"]);
G2L["17d"]["BorderSizePixel"] = 0;
G2L["17d"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["17d"]["ImageColor3"] = Color3.fromRGB(162, 162, 162);
G2L["17d"]["Image"] = [[rbxassetid://77621001729569]];
G2L["17d"]["Size"] = UDim2.new(0.05161, 0, 0.29091, 0);
G2L["17d"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["17d"]["BackgroundTransparency"] = 1;
G2L["17d"]["Name"] = [[Icon]];
G2L["17d"]["Position"] = UDim2.new(0.02258, 0, 0.11818, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.CopyLinkBtn
G2L["17e"] = Instance.new("TextButton", G2L["155"]);
G2L["17e"]["BorderSizePixel"] = 0;
G2L["17e"]["AutoButtonColor"] = false;
G2L["17e"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["17e"]["Selectable"] = false;
G2L["17e"]["Size"] = UDim2.new(0.93939, 0, 0.11871, 0);
G2L["17e"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["17e"]["Text"] = [[]];
G2L["17e"]["Name"] = [[CopyLinkBtn]];
G2L["17e"]["Position"] = UDim2.new(0.0303, 0, 0.84461, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.CopyLinkBtn.UIGradient
G2L["17f"] = Instance.new("UIGradient", G2L["17e"]);
G2L["17f"]["Rotation"] = 90;
G2L["17f"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(64, 64, 64)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(27, 27, 27))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.CopyLinkBtn.UICorner
G2L["180"] = Instance.new("UICorner", G2L["17e"]);
G2L["180"]["CornerRadius"] = UDim.new(0.12121, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.CopyLinkBtn.TextLabel
G2L["181"] = Instance.new("TextLabel", G2L["17e"]);
G2L["181"]["TextWrapped"] = true;
G2L["181"]["TextStrokeTransparency"] = 0.9;
G2L["181"]["BorderSizePixel"] = 0;
G2L["181"]["TextSize"] = 14;
G2L["181"]["TextStrokeColor3"] = Color3.fromRGB(255, 255, 255);
G2L["181"]["TextScaled"] = true;
G2L["181"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["181"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["181"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
G2L["181"]["BackgroundTransparency"] = 1;
G2L["181"]["Size"] = UDim2.new(0.85789, 0, 0.50907, 0);
G2L["181"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["181"]["Text"] = [[Copy Selected Provider Link]];
G2L["181"]["Position"] = UDim2.new(0.0692, 0, 0.1953, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.CopyLinkBtn.TextLabel.UIGradient
G2L["182"] = Instance.new("UIGradient", G2L["181"]);
G2L["182"]["Rotation"] = 90;
G2L["182"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(167, 167, 167)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(60, 60, 60))};


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.TextLabel
G2L["183"] = Instance.new("TextLabel", G2L["155"]);
G2L["183"]["TextWrapped"] = true;
G2L["183"]["BorderSizePixel"] = 0;
G2L["183"]["TextSize"] = 14;
G2L["183"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["183"]["TextStrokeColor3"] = Color3.fromRGB(255, 255, 255);
G2L["183"]["TextScaled"] = true;
G2L["183"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["183"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.SemiBold, Enum.FontStyle.Normal);
G2L["183"]["TextColor3"] = Color3.fromRGB(231, 231, 231);
G2L["183"]["BackgroundTransparency"] = 1;
G2L["183"]["Size"] = UDim2.new(0, 566, 0, 40);
G2L["183"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["183"]["Text"] = [[Select a Provider]];
G2L["183"]["Position"] = UDim2.new(0.10566, 0, 0.03122, 0);


-- StarterGui.VoidHubUI.Keysystem.ChooseProvider.ChooseProvider.TextLabel
G2L["184"] = Instance.new("TextLabel", G2L["155"]);
G2L["184"]["TextWrapped"] = true;
G2L["184"]["BorderSizePixel"] = 0;
G2L["184"]["TextSize"] = 14;
G2L["184"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["184"]["TextStrokeColor3"] = Color3.fromRGB(255, 255, 255);
G2L["184"]["TextScaled"] = true;
G2L["184"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["184"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.SemiBold, Enum.FontStyle.Normal);
G2L["184"]["TextColor3"] = Color3.fromRGB(231, 231, 231);
G2L["184"]["BackgroundTransparency"] = 1;
G2L["184"]["Size"] = UDim2.new(0.85789, 0, 0.06382, 0);
G2L["184"]["Visible"] = false;
G2L["184"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["184"]["Text"] = [[Select a Provider]];
G2L["184"]["Position"] = UDim2.new(0.10566, 0, 0.03661, 0);


-- StarterGui.VoidHubUI.Keysystem2
G2L["2a8"] = Instance.new("Frame", G2L["1"]);
G2L["2a8"]["BorderSizePixel"] = 0;
G2L["2a8"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2a8"]["AnchorPoint"] = Vector2.new(0.5, 0.5);
G2L["2a8"]["Size"] = UDim2.new(1, 0, 1, 0);
G2L["2a8"]["Position"] = UDim2.new(0.5, 0, 0.5, 0);
G2L["2a8"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2a8"]["Name"] = [[Keysystem2]];
G2L["2a8"]["BackgroundTransparency"] = 1;


-- StarterGui.VoidHubUI.Keysystem2.Main
G2L["2a9"] = Instance.new("Frame", G2L["2a8"]);
G2L["2a9"]["BorderSizePixel"] = 0;
G2L["2a9"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2a9"]["AnchorPoint"] = Vector2.new(0.5, 0.5);
G2L["2a9"]["Size"] = UDim2.new(1, 0, 1, 0);
G2L["2a9"]["Position"] = UDim2.new(0.5, 0, 0.5, 0);
G2L["2a9"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2a9"]["Name"] = [[Main]];
G2L["2a9"]["BackgroundTransparency"] = 1;


-- StarterGui.VoidHubUI.Keysystem2.Main.UIAspectRatioConstraint
G2L["2aa"] = Instance.new("UIAspectRatioConstraint", G2L["2a9"]);
G2L["2aa"]["AspectRatio"] = 1.81805;


-- StarterGui.VoidHubUI.Keysystem2.Main.Container
G2L["2ab"] = Instance.new("Frame", G2L["2a9"]);
G2L["2ab"]["BorderSizePixel"] = 0;
G2L["2ab"]["BackgroundColor3"] = Color3.fromRGB(17, 17, 17);
G2L["2ab"]["Size"] = UDim2.new(0.70922, 0, 0.80229, 0);
G2L["2ab"]["Position"] = UDim2.new(0.1446, 0, 0.09788, 0);
G2L["2ab"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2ab"]["Name"] = [[Container]];


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Logo
G2L["2ac"] = Instance.new("ImageLabel", G2L["2ab"]);
G2L["2ac"]["BorderSizePixel"] = 0;
G2L["2ac"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2ac"]["Image"] = [[rbxassetid://74487809796795]];
G2L["2ac"]["Size"] = UDim2.new(0.13333, 0, 0.20536, 0);
G2L["2ac"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2ac"]["BackgroundTransparency"] = 1;
G2L["2ac"]["Name"] = [[Logo]];
G2L["2ac"]["Position"] = UDim2.new(0.01667, 0, 0.02679, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.VoidHubLable
G2L["2ad"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2ad"]["TextWrapped"] = true;
G2L["2ad"]["TextStrokeTransparency"] = 0.9;
G2L["2ad"]["BorderSizePixel"] = 0;
G2L["2ad"]["TextSize"] = 14;
G2L["2ad"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2ad"]["TextStrokeColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2ad"]["TextScaled"] = true;
G2L["2ad"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2ad"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2ad"]["TextColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2ad"]["BackgroundTransparency"] = 1;
G2L["2ad"]["Size"] = UDim2.new(0.46696, 0, 0.05151, 0);
G2L["2ad"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2ad"]["Text"] = [[Your key is saved, you only enter it once]];
G2L["2ad"]["Name"] = [[VoidHubLable]];
G2L["2ad"]["Position"] = UDim2.new(0.04859, 0, 0.88956, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.VoidHubLable
G2L["2ae"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2ae"]["TextWrapped"] = true;
G2L["2ae"]["TextStrokeTransparency"] = 0.6;
G2L["2ae"]["BorderSizePixel"] = 0;
G2L["2ae"]["TextSize"] = 14;
G2L["2ae"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2ae"]["TextStrokeColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2ae"]["TextScaled"] = true;
G2L["2ae"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2ae"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2ae"]["TextColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2ae"]["BackgroundTransparency"] = 1;
G2L["2ae"]["Size"] = UDim2.new(0.36585, 0, 0.09618, 0);
G2L["2ae"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2ae"]["Text"] = [[Void Hub]];
G2L["2ae"]["Name"] = [[VoidHubLable]];
G2L["2ae"]["Position"] = UDim2.new(0.1497, 0, 0.05762, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.SubText
G2L["2af"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2af"]["TextWrapped"] = true;
G2L["2af"]["TextStrokeTransparency"] = 0.9;
G2L["2af"]["BorderSizePixel"] = 0;
G2L["2af"]["TextSize"] = 14;
G2L["2af"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2af"]["TextStrokeColor3"] = Color3.fromRGB(115, 115, 115);
G2L["2af"]["TextScaled"] = true;
G2L["2af"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2af"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2af"]["TextColor3"] = Color3.fromRGB(115, 115, 115);
G2L["2af"]["BackgroundTransparency"] = 1;
G2L["2af"]["Size"] = UDim2.new(0.36444, 0, 0.05893, 0);
G2L["2af"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2af"]["Text"] = [[Key system]];
G2L["2af"]["Name"] = [[SubText]];
G2L["2af"]["Position"] = UDim2.new(0.15, 0, 0.14075, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.DetectedGameLable
G2L["2b0"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2b0"]["TextWrapped"] = true;
G2L["2b0"]["BorderSizePixel"] = 0;
G2L["2b0"]["TextSize"] = 14;
G2L["2b0"]["TextXAlignment"] = Enum.TextXAlignment.Right;
G2L["2b0"]["TextStrokeColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2b0"]["TextScaled"] = true;
G2L["2b0"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2b0"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2b0"]["TextColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2b0"]["BackgroundTransparency"] = 1;
G2L["2b0"]["Size"] = UDim2.new(0.17888, 0, 0.05444, 0);
G2L["2b0"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2b0"]["Text"] = [[Key required]];
G2L["2b0"]["Name"] = [[DetectedGameLable]];
G2L["2b0"]["Position"] = UDim2.new(0.77178, 0, 0.47059, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Discord
G2L["2b1"] = Instance.new("Frame", G2L["2ab"]);
G2L["2b1"]["BorderSizePixel"] = 0;
G2L["2b1"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2b1"]["Size"] = UDim2.new(0.33556, 0, 0.13929, 0);
G2L["2b1"]["Position"] = UDim2.new(0.61444, 0, 0.61607, 0);
G2L["2b1"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2b1"]["Name"] = [[Discord]];


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Discord.UICorner
G2L["2b2"] = Instance.new("UICorner", G2L["2b1"]);
G2L["2b2"]["CornerRadius"] = UDim.new(0.10256, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Discord.UIGradient
G2L["2b3"] = Instance.new("UIGradient", G2L["2b1"]);
G2L["2b3"]["Rotation"] = 90;
G2L["2b3"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(77, 77, 77)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(37, 37, 37))};


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Discord.ImageLabel
G2L["2b4"] = Instance.new("ImageLabel", G2L["2b1"]);
G2L["2b4"]["BorderSizePixel"] = 0;
G2L["2b4"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2b4"]["ImageColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2b4"]["Image"] = [[rbxassetid://90419260067699]];
G2L["2b4"]["Size"] = UDim2.new(0.1457, 0, 0.58974, 0);
G2L["2b4"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2b4"]["BackgroundTransparency"] = 1;
G2L["2b4"]["Position"] = UDim2.new(0.0596, 0, 0.23887, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Discord.ImageLabel.UICorner
G2L["2b5"] = Instance.new("UICorner", G2L["2b4"]);
G2L["2b5"]["CornerRadius"] = UDim.new(0.13636, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Discord.DiscordLable
G2L["2b6"] = Instance.new("TextLabel", G2L["2b1"]);
G2L["2b6"]["TextWrapped"] = true;
G2L["2b6"]["TextStrokeTransparency"] = 0.9;
G2L["2b6"]["BorderSizePixel"] = 0;
G2L["2b6"]["TextSize"] = 14;
G2L["2b6"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2b6"]["TextStrokeColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2b6"]["TextScaled"] = true;
G2L["2b6"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2b6"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2b6"]["TextColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2b6"]["BackgroundTransparency"] = 1;
G2L["2b6"]["Size"] = UDim2.new(0.68874, 0, 0.35897, 0);
G2L["2b6"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2b6"]["Text"] = [[Discord]];
G2L["2b6"]["Name"] = [[DiscordLable]];
G2L["2b6"]["Position"] = UDim2.new(0.25266, 0, 0.15384, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Discord.DiscordLink
G2L["2b7"] = Instance.new("TextLabel", G2L["2b1"]);
G2L["2b7"]["TextWrapped"] = true;
G2L["2b7"]["TextStrokeTransparency"] = 0.9;
G2L["2b7"]["BorderSizePixel"] = 0;
G2L["2b7"]["TextSize"] = 14;
G2L["2b7"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2b7"]["TextStrokeColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2b7"]["TextScaled"] = true;
G2L["2b7"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2b7"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2b7"]["TextColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2b7"]["BackgroundTransparency"] = 1;
G2L["2b7"]["Size"] = UDim2.new(0.69062, 0, 0.25327, 0);
G2L["2b7"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2b7"]["Text"] = [[https://discord.gg/server]];
G2L["2b7"]["Name"] = [[DiscordLink]];
G2L["2b7"]["Position"] = UDim2.new(0.25266, 0, 0.51794, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.InputKey
G2L["2b8"] = Instance.new("Frame", G2L["2ab"]);
G2L["2b8"]["BorderSizePixel"] = 0;
G2L["2b8"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2b8"]["Size"] = UDim2.new(0.46667, 0, 0.10714, 0);
G2L["2b8"]["Position"] = UDim2.new(0.04778, 0, 0.375, 0);
G2L["2b8"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2b8"]["Name"] = [[InputKey]];


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.InputKey.UICorner
G2L["2b9"] = Instance.new("UICorner", G2L["2b8"]);
G2L["2b9"]["CornerRadius"] = UDim.new(0.13333, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.InputKey.UIGradient
G2L["2ba"] = Instance.new("UIGradient", G2L["2b8"]);
G2L["2ba"]["Rotation"] = 90;
G2L["2ba"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(77, 77, 77)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(37, 37, 37))};


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.InputKey.ImageLabel
G2L["2bb"] = Instance.new("ImageLabel", G2L["2b8"]);
G2L["2bb"]["BorderSizePixel"] = 0;
G2L["2bb"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2bb"]["ImageColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2bb"]["Image"] = [[rbxassetid://99128361623846]];
G2L["2bb"]["Size"] = UDim2.new(0.07143, 0, 0.5, 0);
G2L["2bb"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2bb"]["BackgroundTransparency"] = 1;
G2L["2bb"]["Position"] = UDim2.new(0.03571, 0, 0.24242, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.InputKey.TextBox
G2L["2bc"] = Instance.new("TextBox", G2L["2b8"]);
G2L["2bc"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2bc"]["PlaceholderColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2bc"]["BorderSizePixel"] = 0;
G2L["2bc"]["TextWrapped"] = true;
G2L["2bc"]["TextSize"] = 14;
G2L["2bc"]["TextColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2bc"]["TextScaled"] = true;
G2L["2bc"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2bc"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2bc"]["PlaceholderText"] = [[Paste your key here]];
G2L["2bc"]["Size"] = UDim2.new(0.78571, 0, 0.56667, 0);
G2L["2bc"]["Position"] = UDim2.new(0.13928, 0, 0.20909, 0);
G2L["2bc"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2bc"]["Text"] = [[]];
G2L["2bc"]["BackgroundTransparency"] = 1;


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.VoidHubLable
G2L["2bd"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2bd"]["TextWrapped"] = true;
G2L["2bd"]["TextStrokeTransparency"] = 0.6;
G2L["2bd"]["BorderSizePixel"] = 0;
G2L["2bd"]["TextSize"] = 14;
G2L["2bd"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2bd"]["TextStrokeColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2bd"]["TextScaled"] = true;
G2L["2bd"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2bd"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2bd"]["TextColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2bd"]["BackgroundTransparency"] = 1;
G2L["2bd"]["Size"] = UDim2.new(0.46696, 0, 0.05151, 0);
G2L["2bd"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2bd"]["Text"] = [[Link copied, open it in your browser]];
G2L["2bd"]["Name"] = [[VoidHubLable]];
G2L["2bd"]["Position"] = UDim2.new(0.04859, 0, 0.66456, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.CheckKeyBtn
G2L["2be"] = Instance.new("TextButton", G2L["2ab"]);
G2L["2be"]["BorderSizePixel"] = 0;
G2L["2be"]["AutoButtonColor"] = false;
G2L["2be"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2be"]["Selectable"] = false;
G2L["2be"]["Size"] = UDim2.new(0.22222, 0, 0.10714, 0);
G2L["2be"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2be"]["Text"] = [[]];
G2L["2be"]["Name"] = [[CheckKeyBtn]];
G2L["2be"]["Position"] = UDim2.new(0.04889, 0, 0.51786, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.CheckKeyBtn.UICorner
G2L["2bf"] = Instance.new("UICorner", G2L["2be"]);
G2L["2bf"]["CornerRadius"] = UDim.new(0.13333, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.CheckKeyBtn.UIGradient
G2L["2c0"] = Instance.new("UIGradient", G2L["2be"]);
G2L["2c0"]["Rotation"] = 90;
G2L["2c0"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(212, 212, 212)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(86, 86, 86))};


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.CheckKeyBtn.BtnName
G2L["2c1"] = Instance.new("TextLabel", G2L["2be"]);
G2L["2c1"]["TextWrapped"] = true;
G2L["2c1"]["TextStrokeTransparency"] = 0.9;
G2L["2c1"]["BorderSizePixel"] = 0;
G2L["2c1"]["TextSize"] = 14;
G2L["2c1"]["TextStrokeColor3"] = Color3.fromRGB(225, 225, 225);
G2L["2c1"]["TextScaled"] = true;
G2L["2c1"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2c1"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2c1"]["TextColor3"] = Color3.fromRGB(225, 225, 225);
G2L["2c1"]["BackgroundTransparency"] = 1;
G2L["2c1"]["Size"] = UDim2.new(0.45, 0, 0.56667, 0);
G2L["2c1"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2c1"]["Text"] = [[Submit]];
G2L["2c1"]["Name"] = [[BtnName]];
G2L["2c1"]["Position"] = UDim2.new(0.39359, 0, 0.22727, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.CheckKeyBtn.ImageLabel
G2L["2c2"] = Instance.new("ImageLabel", G2L["2be"]);
G2L["2c2"]["BorderSizePixel"] = 0;
G2L["2c2"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2c2"]["ImageColor3"] = Color3.fromRGB(225, 225, 225);
G2L["2c2"]["Image"] = [[rbxassetid://96434312707499]];
G2L["2c2"]["Size"] = UDim2.new(0.165, 0, 0.55, 0);
G2L["2c2"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2c2"]["BackgroundTransparency"] = 1;
G2L["2c2"]["Position"] = UDim2.new(0.11071, 0, 0.24242, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GetKeyBtn
G2L["2c3"] = Instance.new("TextButton", G2L["2ab"]);
G2L["2c3"]["BorderSizePixel"] = 0;
G2L["2c3"]["AutoButtonColor"] = false;
G2L["2c3"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2c3"]["Selectable"] = false;
G2L["2c3"]["Size"] = UDim2.new(0.22222, 0, 0.10714, 0);
G2L["2c3"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2c3"]["Text"] = [[]];
G2L["2c3"]["Name"] = [[GetKeyBtn]];
G2L["2c3"]["Position"] = UDim2.new(0.29333, 0, 0.51786, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GetKeyBtn.UICorner
G2L["2c4"] = Instance.new("UICorner", G2L["2c3"]);
G2L["2c4"]["CornerRadius"] = UDim.new(0.13333, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GetKeyBtn.UIGradient
G2L["2c5"] = Instance.new("UIGradient", G2L["2c3"]);
G2L["2c5"]["Rotation"] = 90;
G2L["2c5"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(125, 125, 125)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(50, 50, 50))};


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GetKeyBtn.ImageLabel
G2L["2c6"] = Instance.new("ImageLabel", G2L["2c3"]);
G2L["2c6"]["BorderSizePixel"] = 0;
G2L["2c6"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2c6"]["ImageColor3"] = Color3.fromRGB(185, 185, 185);
G2L["2c6"]["Image"] = [[rbxassetid://85408390622606]];
G2L["2c6"]["Size"] = UDim2.new(0.165, 0, 0.55, 0);
G2L["2c6"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2c6"]["BackgroundTransparency"] = 1;
G2L["2c6"]["Position"] = UDim2.new(0.0946, 0, 0.22372, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GetKeyBtn.ImageLabel.UICorner
G2L["2c7"] = Instance.new("UICorner", G2L["2c6"]);
G2L["2c7"]["CornerRadius"] = UDim.new(0.18182, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GetKeyBtn.BtnName
G2L["2c8"] = Instance.new("TextLabel", G2L["2c3"]);
G2L["2c8"]["TextWrapped"] = true;
G2L["2c8"]["TextStrokeTransparency"] = 0.9;
G2L["2c8"]["BorderSizePixel"] = 0;
G2L["2c8"]["TextSize"] = 14;
G2L["2c8"]["TextStrokeColor3"] = Color3.fromRGB(185, 185, 185);
G2L["2c8"]["TextScaled"] = true;
G2L["2c8"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2c8"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2c8"]["TextColor3"] = Color3.fromRGB(185, 185, 185);
G2L["2c8"]["BackgroundTransparency"] = 1;
G2L["2c8"]["Size"] = UDim2.new(0.45, 0, 0.56667, 0);
G2L["2c8"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2c8"]["Text"] = [[Get Key]];
G2L["2c8"]["Name"] = [[BtnName]];
G2L["2c8"]["Position"] = UDim2.new(0.38359, 0, 0.19394, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.DividerV
G2L["2c9"] = Instance.new("Frame", G2L["2ab"]);
G2L["2c9"]["BorderSizePixel"] = 0;
G2L["2c9"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
G2L["2c9"]["Size"] = UDim2.new(0.00222, 0, 0.84107, 0);
G2L["2c9"]["Position"] = UDim2.new(0.56444, 0, 0.07857, 0);
G2L["2c9"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2c9"]["Name"] = [[DividerV]];


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.DetectedGameLable
G2L["2ca"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2ca"]["TextWrapped"] = true;
G2L["2ca"]["BorderSizePixel"] = 0;
G2L["2ca"]["TextSize"] = 14;
G2L["2ca"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2ca"]["TextStrokeColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2ca"]["TextScaled"] = true;
G2L["2ca"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2ca"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2ca"]["TextColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2ca"]["BackgroundTransparency"] = 1;
G2L["2ca"]["Size"] = UDim2.new(0.12732, 0, 0.05444, 0);
G2L["2ca"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2ca"]["Text"] = [[Status]];
G2L["2ca"]["Name"] = [[DetectedGameLable]];
G2L["2ca"]["Position"] = UDim2.new(0.61556, 0, 0.47059, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.DividerH
G2L["2cb"] = Instance.new("Frame", G2L["2ab"]);
G2L["2cb"]["BorderSizePixel"] = 0;
G2L["2cb"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
G2L["2cb"]["Size"] = UDim2.new(0.33556, 0, 0.00357, 0);
G2L["2cb"]["Position"] = UDim2.new(0.61556, 0, 0.56786, 0);
G2L["2cb"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2cb"]["Name"] = [[DividerH]];


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Website
G2L["2cc"] = Instance.new("Frame", G2L["2ab"]);
G2L["2cc"]["BorderSizePixel"] = 0;
G2L["2cc"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2cc"]["Size"] = UDim2.new(0.33556, 0, 0.13929, 0);
G2L["2cc"]["Position"] = UDim2.new(0.61444, 0, 0.78214, 0);
G2L["2cc"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2cc"]["Name"] = [[Website]];


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Website.UICorner
G2L["2cd"] = Instance.new("UICorner", G2L["2cc"]);
G2L["2cd"]["CornerRadius"] = UDim.new(0.10256, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Website.UIGradient
G2L["2ce"] = Instance.new("UIGradient", G2L["2cc"]);
G2L["2ce"]["Rotation"] = 90;
G2L["2ce"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(77, 77, 77)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(37, 37, 37))};


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Website.ImageLabel
G2L["2cf"] = Instance.new("ImageLabel", G2L["2cc"]);
G2L["2cf"]["BorderSizePixel"] = 0;
G2L["2cf"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2cf"]["ImageColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2cf"]["Image"] = [[rbxassetid://85408390622606]];
G2L["2cf"]["Size"] = UDim2.new(0.13245, 0, 0.51282, 0);
G2L["2cf"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2cf"]["BackgroundTransparency"] = 1;
G2L["2cf"]["Position"] = UDim2.new(0.0596, 0, 0.23887, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Website.ImageLabel.UICorner
G2L["2d0"] = Instance.new("UICorner", G2L["2cf"]);
G2L["2d0"]["CornerRadius"] = UDim.new(0.15, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Website.WebsiteLink
G2L["2d1"] = Instance.new("TextLabel", G2L["2cc"]);
G2L["2d1"]["TextWrapped"] = true;
G2L["2d1"]["TextStrokeTransparency"] = 0.9;
G2L["2d1"]["BorderSizePixel"] = 0;
G2L["2d1"]["TextSize"] = 14;
G2L["2d1"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2d1"]["TextStrokeColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2d1"]["TextScaled"] = true;
G2L["2d1"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2d1"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2d1"]["TextColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2d1"]["BackgroundTransparency"] = 1;
G2L["2d1"]["Size"] = UDim2.new(0.69062, 0, 0.25327, 0);
G2L["2d1"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2d1"]["Text"] = [[https://www.voidon.top]];
G2L["2d1"]["Name"] = [[WebsiteLink]];
G2L["2d1"]["Position"] = UDim2.new(0.25266, 0, 0.51794, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.Website.WebsiteLable
G2L["2d2"] = Instance.new("TextLabel", G2L["2cc"]);
G2L["2d2"]["TextWrapped"] = true;
G2L["2d2"]["TextStrokeTransparency"] = 0.9;
G2L["2d2"]["BorderSizePixel"] = 0;
G2L["2d2"]["TextSize"] = 14;
G2L["2d2"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2d2"]["TextStrokeColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2d2"]["TextScaled"] = true;
G2L["2d2"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2d2"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2d2"]["TextColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2d2"]["BackgroundTransparency"] = 1;
G2L["2d2"]["Size"] = UDim2.new(0.68874, 0, 0.35897, 0);
G2L["2d2"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2d2"]["Text"] = [[Website]];
G2L["2d2"]["Name"] = [[WebsiteLable]];
G2L["2d2"]["Position"] = UDim2.new(0.25266, 0, 0.15384, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.DetectedGameLable
G2L["2d3"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2d3"]["TextWrapped"] = true;
G2L["2d3"]["BorderSizePixel"] = 0;
G2L["2d3"]["TextSize"] = 14;
G2L["2d3"]["TextXAlignment"] = Enum.TextXAlignment.Right;
G2L["2d3"]["TextStrokeColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2d3"]["TextScaled"] = true;
G2L["2d3"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2d3"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2d3"]["TextColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2d3"]["BackgroundTransparency"] = 1;
G2L["2d3"]["Size"] = UDim2.new(0.17888, 0, 0.05444, 0);
G2L["2d3"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2d3"]["Text"] = [[Delta IOS]];
G2L["2d3"]["Name"] = [[DetectedGameLable]];
G2L["2d3"]["Position"] = UDim2.new(0.77178, 0, 0.39023, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.KeysysLable
G2L["2d4"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2d4"]["TextWrapped"] = true;
G2L["2d4"]["BorderSizePixel"] = 0;
G2L["2d4"]["TextSize"] = 14;
G2L["2d4"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2d4"]["TextStrokeColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2d4"]["TextScaled"] = true;
G2L["2d4"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2d4"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2d4"]["TextColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2d4"]["BackgroundTransparency"] = 1;
G2L["2d4"]["Size"] = UDim2.new(0.46667, 0, 0.05418, 0);
G2L["2d4"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2d4"]["Text"] = [[Key system]];
G2L["2d4"]["Name"] = [[KeysysLable]];
G2L["2d4"]["Position"] = UDim2.new(0.04778, 0, 0.30906, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.DetectedGameLable
G2L["2d5"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2d5"]["TextWrapped"] = true;
G2L["2d5"]["BorderSizePixel"] = 0;
G2L["2d5"]["TextSize"] = 14;
G2L["2d5"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2d5"]["TextStrokeColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2d5"]["TextScaled"] = true;
G2L["2d5"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2d5"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2d5"]["TextColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2d5"]["BackgroundTransparency"] = 1;
G2L["2d5"]["Size"] = UDim2.new(0.29618, 0, 0.05406, 0);
G2L["2d5"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2d5"]["Text"] = [[Detected Game]];
G2L["2d5"]["Name"] = [[DetectedGameLable]];
G2L["2d5"]["Position"] = UDim2.new(0.61556, 0, 0.08669, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GameStatus
G2L["2d6"] = Instance.new("Frame", G2L["2ab"]);
G2L["2d6"]["BorderSizePixel"] = 0;
G2L["2d6"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2d6"]["Size"] = UDim2.new(0.33556, 0, 0.20357, 0);
G2L["2d6"]["Position"] = UDim2.new(0.61556, 0, 0.15357, 0);
G2L["2d6"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2d6"]["Name"] = [[GameStatus]];


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GameStatus.UICorner
G2L["2d7"] = Instance.new("UICorner", G2L["2d6"]);
G2L["2d7"]["CornerRadius"] = UDim.new(0.07018, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GameStatus.UIGradient
G2L["2d8"] = Instance.new("UIGradient", G2L["2d6"]);
G2L["2d8"]["Rotation"] = 90;
G2L["2d8"]["Color"] = ColorSequence.new{ColorSequenceKeypoint.new(0.000, Color3.fromRGB(77, 77, 77)),ColorSequenceKeypoint.new(1.000, Color3.fromRGB(37, 37, 37))};


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GameStatus.ImageLabel
G2L["2d9"] = Instance.new("ImageLabel", G2L["2d6"]);
G2L["2d9"]["BorderSizePixel"] = 0;
G2L["2d9"]["ScaleType"] = Enum.ScaleType.Crop;
G2L["2d9"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2d9"]["Image"] = [[rbxassetid://135964383828820]];
G2L["2d9"]["Size"] = UDim2.new(0.2649, 0, 0.70175, 0);
G2L["2d9"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2d9"]["BackgroundTransparency"] = 1;
G2L["2d9"]["Position"] = UDim2.new(0.05629, 0, 0.14912, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GameStatus.ImageLabel.UICorner
G2L["2da"] = Instance.new("UICorner", G2L["2d9"]);
G2L["2da"]["CornerRadius"] = UDim.new(0.075, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GameStatus.GameName
G2L["2db"] = Instance.new("TextLabel", G2L["2d6"]);
G2L["2db"]["TextWrapped"] = true;
G2L["2db"]["TextStrokeTransparency"] = 0.9;
G2L["2db"]["BorderSizePixel"] = 0;
G2L["2db"]["TextSize"] = 14;
G2L["2db"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2db"]["TextStrokeColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2db"]["TextScaled"] = true;
G2L["2db"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2db"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2db"]["TextColor3"] = Color3.fromRGB(171, 171, 171);
G2L["2db"]["BackgroundTransparency"] = 1;
G2L["2db"]["Size"] = UDim2.new(0.56385, 0, 0.29529, 0);
G2L["2db"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2db"]["Text"] = [[Blox Fruits]];
G2L["2db"]["Name"] = [[GameName]];
G2L["2db"]["Position"] = UDim2.new(0.37942, 0, 0.21388, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.GameStatus.GameName
G2L["2dc"] = Instance.new("TextLabel", G2L["2d6"]);
G2L["2dc"]["TextWrapped"] = true;
G2L["2dc"]["TextStrokeTransparency"] = 0.9;
G2L["2dc"]["BorderSizePixel"] = 0;
G2L["2dc"]["TextSize"] = 14;
G2L["2dc"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2dc"]["TextStrokeColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2dc"]["TextScaled"] = true;
G2L["2dc"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2dc"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2dc"]["TextColor3"] = Color3.fromRGB(215, 215, 215);
G2L["2dc"]["BackgroundTransparency"] = 1;
G2L["2dc"]["Size"] = UDim2.new(0.56385, 0, 0.25327, 0);
G2L["2dc"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2dc"]["Text"] = [[Supported]];
G2L["2dc"]["Name"] = [[GameName]];
G2L["2dc"]["Position"] = UDim2.new(0.37942, 0, 0.50917, 0);


-- StarterGui.VoidHubUI.Keysystem2.Main.Container.DetectedGameLable
G2L["2dd"] = Instance.new("TextLabel", G2L["2ab"]);
G2L["2dd"]["TextWrapped"] = true;
G2L["2dd"]["BorderSizePixel"] = 0;
G2L["2dd"]["TextSize"] = 14;
G2L["2dd"]["TextXAlignment"] = Enum.TextXAlignment.Left;
G2L["2dd"]["TextStrokeColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2dd"]["TextScaled"] = true;
G2L["2dd"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
G2L["2dd"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
G2L["2dd"]["TextColor3"] = Color3.fromRGB(105, 105, 105);
G2L["2dd"]["BackgroundTransparency"] = 1;
G2L["2dd"]["Size"] = UDim2.new(0.12732, 0, 0.05444, 0);
G2L["2dd"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
G2L["2dd"]["Text"] = [[Executor]];
G2L["2dd"]["Name"] = [[DetectedGameLable]];
G2L["2dd"]["Position"] = UDim2.new(0.61556, 0, 0.39023, 0);
return G2L["1"];
