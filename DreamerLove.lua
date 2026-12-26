--!strict
-- DreamerLove UI Library
-- Standalone Roblox Luau UI module. Intended for Roblox Studio / PlayerGui.
-- No executor APIs, injected hooks, or game-memory interaction.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

local DreamerLove = {}
DreamerLove.__index = DreamerLove
DreamerLove.Version = "2.1.0"

local DEFAULT_THEME = {
    Background = Color3.fromRGB(11, 15, 27),
    Surface = Color3.fromRGB(19, 26, 43),
    Surface2 = Color3.fromRGB(27, 37, 59),
    Accent = Color3.fromRGB(151, 235, 205),
    AccentDark = Color3.fromRGB(48, 105, 91),
    Text = Color3.fromRGB(239, 245, 249),
    Muted = Color3.fromRGB(139, 157, 176),
    Border = Color3.fromRGB(43, 59, 82),
    Success = Color3.fromRGB(112, 222, 170),
    Warning = Color3.fromRGB(246, 193, 111),
    Danger = Color3.fromRGB(242, 116, 135),
}

local function create(className: string, props: {[string]: any}?, parent: Instance?): Instance
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        (object :: any)[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent: Instance, radius: number?)
    create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function stroke(parent: Instance, color: Color3, transparency: number?)
    create("UIStroke", {
        Color = color,
        Transparency = transparency or 0,
        Thickness = 1,
    }, parent)
end

local function tween(object: Instance, duration: number, properties: {[string]: any})
    local animation = TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), properties)
    animation:Play()
    return animation
end

local function textObject(parent: Instance, text: string, size: number, color: Color3, bold: boolean?)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = color,
        TextSize = size,
        Font = bold and Enum.Font.GothamSemibold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        BorderSizePixel = 0,
    }, parent)
end

local function buttonObject(parent: Instance, theme, text: string, size: UDim2?)
    local button = create("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = theme.Surface2,
        BorderSizePixel = 0,
        Size = size or UDim2.new(1, 0, 0, 34),
        Text = text,
        TextColor3 = theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
    }, parent)
    corner(button, 7)
    return button
end

function DreamerLove.new(options: {[string]: any}?)
    options = options or {}
    local self = setmetatable({}, DreamerLove)
    self.Theme = table.clone(DEFAULT_THEME)
    for key, value in pairs(options.Theme or {}) do
        self.Theme[key] = value
    end
    self.Title = options.Title or "DreamerLove"
    self.Subtitle = options.Subtitle or "control center"
    self.ToggleKey = options.ToggleKey or Enum.KeyCode.RightShift
    self.Size = options.Size or UDim2.fromOffset(840, 560)
    self.Flags = {}
    self.Controls = {}
    self.Tabs = {}
    self.Connections = {}
    self.Destroyed = false
    self.Visible = true

    local playerGui = options.Parent or (LocalPlayer and LocalPlayer:WaitForChild("PlayerGui"))
    assert(playerGui, "DreamerLove requires a PlayerGui or options.Parent")

    local gui = create("ScreenGui", {
        Name = "DreamerLoveUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = options.DisplayOrder or 30,
    }, playerGui)
    self.Gui = gui

    local main = create("Frame", {
        Name = "Main",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = self.Size,
        BackgroundColor3 = self.Theme.Background,
        BorderSizePixel = 0,
    }, gui)
    corner(main, 18)
    stroke(main, self.Theme.Border, 0.12)
    create("UIGradient", {Color=ColorSequence.new(self.Theme.Background, Color3.fromRGB(17, 25, 42)), Rotation=28}, main)
    self.Main = main

    local scale = create("UIScale", { Scale = 1 }, main)
    self.Scale = scale

    local top = create("Frame", {
        Name = "Topbar",
        Size = UDim2.new(1, 0, 0, 66),
        BackgroundColor3 = self.Theme.Surface,
        BorderSizePixel = 0,
    }, main)
    corner(top, 18)
    self.Topbar = top
    create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(23, 34, 53), self.Theme.Surface), Rotation=0}, top)
    local topMask = create("Frame", {
        Position = UDim2.new(0, 0, 1, -16),
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundColor3 = self.Theme.Surface,
        BorderSizePixel = 0,
    }, top)
    local title = textObject(top, self.Title, 16, self.Theme.Text, true)
    title.Position = UDim2.fromOffset(60, 11)
    title.Size = UDim2.new(1, -250, 0, 23)
    title.TextSize = 17
    local logo = create("Frame", {Position=UDim2.fromOffset(18,13),Size=UDim2.fromOffset(30,30),BackgroundColor3=self.Theme.Accent,BorderSizePixel=0}, top)
    corner(logo, 10)
    local logoText = textObject(logo, "D", 17, Color3.fromRGB(10, 25, 28), true)
    logoText.Size = UDim2.fromScale(1,1); logoText.TextXAlignment = Enum.TextXAlignment.Center
    local subtitle = textObject(top, self.Subtitle, 10, self.Theme.Muted, false)
    subtitle.Position = UDim2.fromOffset(61, 35)
    subtitle.Size = UDim2.new(1, -250, 0, 15)
    local status = create("Frame", {AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-58,0,19),Size=UDim2.fromOffset(84,25),BackgroundColor3=Color3.fromRGB(28,57,53),BorderSizePixel=0},top)
    corner(status,13)
    local statusDot = create("Frame", {Position=UDim2.fromOffset(10,9),Size=UDim2.fromOffset(7,7),BackgroundColor3=self.Theme.Accent,BorderSizePixel=0},status)
    corner(statusDot,5)
    local statusText = textObject(status,"READY",9,self.Theme.Accent,true)
    statusText.Position=UDim2.fromOffset(23,0); statusText.Size=UDim2.new(1,-25,1,0)

    local close = buttonObject(top, self.Theme, "×", UDim2.fromOffset(32, 30))
    close.Position = UDim2.new(1, -42, 0, 17)
    close.TextSize = 20
    close.MouseButton1Click:Connect(function() self:Destroy() end)

    local sidebar = create("Frame", {
        Name = "Sidebar",
        Position = UDim2.fromOffset(13, 79),
        Size = UDim2.new(0, 158, 1, -92),
        BackgroundColor3 = self.Theme.Surface,
        BorderSizePixel = 0,
    }, main)
    corner(sidebar, 14)
    stroke(sidebar, self.Theme.Border, 0.4)
    self.Sidebar = sidebar
    local sideCaption = textObject(sidebar, "WORKSPACE", 9, self.Theme.Muted, true)
    sideCaption.Position=UDim2.fromOffset(13,10); sideCaption.Size=UDim2.new(1,-26,0,18)
    local tabList = create("ScrollingFrame", {
        Name = "TabList",
        Position = UDim2.fromOffset(7, 34),
        Size = UDim2.new(1, -14, 1, -68),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = self.Theme.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
    }, sidebar)
    create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)
    self.TabList = tabList
    local sideFoot = textObject(sidebar, "DREAMERLOVE  /  2.1", 8, self.Theme.Muted, true)
    sideFoot.Position=UDim2.new(0,12,1,-25); sideFoot.Size=UDim2.new(1,-24,0,14)

    local content = create("Frame", {
        Name = "Content",
        Position = UDim2.new(0, 184, 0, 79),
        Size = UDim2.new(1, -197, 1, -92),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, main)
    self.Content = content
    local pageTitle = textObject(content, "OVERVIEW", 16, self.Theme.Text, true)
    pageTitle.Position=UDim2.fromOffset(2,0); pageTitle.Size=UDim2.new(1,-230,0,25)
    self.PageTitle = pageTitle
    local pageCaption = textObject(content, "Your controls, arranged your way.", 10, self.Theme.Muted, false)
    pageCaption.Position=UDim2.fromOffset(3,24); pageCaption.Size=UDim2.new(1,-230,0,17)
    local searchFrame = create("Frame", {AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,3),Size=UDim2.fromOffset(218,34),BackgroundColor3=self.Theme.Surface2,BorderSizePixel=0},content)
    corner(searchFrame,10); stroke(searchFrame,self.Theme.Border,0.5)
    local searchGlyph = textObject(searchFrame,"⌕",19,self.Theme.Muted,true)
    searchGlyph.Position=UDim2.fromOffset(10,0); searchGlyph.Size=UDim2.fromOffset(20,32)
    local searchBox = create("TextBox", {Name="GlobalSearch",Position=UDim2.fromOffset(33,0),Size=UDim2.new(1,-42,1,0),BackgroundTransparency=1,ClearTextOnFocus=false,Text="",PlaceholderText="Find a control...",PlaceholderColor3=self.Theme.Muted,TextColor3=self.Theme.Text,TextSize=10,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left},searchFrame)
    self.SearchBox=searchBox
    self.SearchFrame=searchFrame
    self.StatusText=statusText
    self.Logo=logo
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local query=string.lower(searchBox.Text)
        for _, tabEntry in ipairs(self.Tabs) do
            for _, sectionEntry in ipairs(tabEntry.Sections) do
                local sectionFrame=sectionEntry.Frame
                local matches=0
                local titleMatch=query~="" and string.find(string.lower(sectionEntry.Title),query,1,true)~=nil
                for _, child in ipairs(sectionEntry.Holder:GetChildren()) do
                    if child:IsA("GuiObject") and not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
                        local haystack=""
                        if child:IsA("TextLabel") or child:IsA("TextButton") then haystack=child.Text end
                        for _, desc in ipairs(child:GetDescendants()) do
                            if desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox") then haystack=haystack.." "..desc.Text end
                        end
                        local visible=query=="" or titleMatch or string.find(string.lower(haystack),query,1,true)~=nil
                        child.Visible=visible
                        if visible then matches+=1 end
                    end
                end
                sectionFrame.Visible=query=="" or matches>0 or titleMatch
            end
        end
    end)

    -- Dragging is limited to the top bar and uses the native input API.
    local dragging = false
    local dragStart: Vector2? = nil
    local startPosition: UDim2? = nil
    top.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = main.Position
        end
    end)
    top.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and dragStart and startPosition and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end))

    table.insert(self.Connections, UserInputService.InputBegan:Connect(function(input, processed)
        if not processed and input.KeyCode == self.ToggleKey and not self.Destroyed then
            self:SetVisible(not self.Visible)
        end
    end))

    -- Fit the window to smaller touch screens without changing its authored size.
    local function fit()
        local camera = workspace.CurrentCamera
        if not camera then return end
        local viewport = camera.ViewportSize
        local ratio = math.min(1, (viewport.X - 24) / self.Size.X.Offset, (viewport.Y - 24) / self.Size.Y.Offset)
        scale.Scale = math.max(0.55, ratio)
    end
    fit()
    if workspace.CurrentCamera then
        table.insert(self.Connections, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
    end

    if UserInputService.TouchEnabled then
        -- Persistent touch toggle, centered along the top edge of the screen.
        local mobileButton = buttonObject(gui, self.Theme, "DREAMERLOVE", UDim2.fromOffset(116, 36))
        mobileButton.Name = "MobileMenuButton"
        mobileButton.AnchorPoint = Vector2.new(0.5, 0)
        mobileButton.Position = UDim2.new(0.5, 0, 0, 10)
        mobileButton.TextSize = 11
        mobileButton.ZIndex = 100
        corner(mobileButton, 18)
        stroke(mobileButton, self.Theme.Accent, 0.25)
        mobileButton.MouseButton1Click:Connect(function() self:SetVisible(not self.Visible) end)
        self.MobileButton = mobileButton
    end

    return self
end

function DreamerLove:SetVisible(visible: boolean)
    if self.Destroyed then return end
    self.Visible = visible
    self.Main.Visible = visible
end

function DreamerLove:SetTheme(theme: {[string]: Color3})
    for key, value in pairs(theme) do self.Theme[key] = value end
    -- Recreate only the UI on the next construction for deterministic theme application.
    -- Existing controls can be recolored by calling SetTheme before creating them.
end

function DreamerLove:CreateTab(name: string, icon: string?)
    assert(not self.Destroyed, "Library has been destroyed")
    local theme = self.Theme
    local page = create("ScrollingFrame", {
        Name = name .. "Page",
        Position = UDim2.fromOffset(0, 53),
        Size = UDim2.new(1, 0, 1, -53),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = theme.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Visible = #self.Tabs == 0,
    }, self.Content)
    local layout = create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    create("UIPadding", { PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 5) }, page)

    local tabButton = buttonObject(self.TabList, theme, (icon and (icon .. "  ") or "") .. name, UDim2.new(1, 0, 0, 35))
    tabButton.TextXAlignment = Enum.TextXAlignment.Left
    tabButton.TextColor3 = theme.Muted
    corner(tabButton,9)
    create("UIPadding", { PaddingLeft = UDim.new(0, 13) }, tabButton)

    local tab = { Name = name, Page = page, Button = tabButton, Layout = layout, Sections = {} }
    local marker = create("Frame", {Position=UDim2.fromOffset(0,7),Size=UDim2.fromOffset(3,21),BackgroundColor3=theme.Accent,BorderSizePixel=0,Visible=false},tabButton)
    corner(marker,3)
    tab.Marker = marker
    function tab:Select()
        self.Library.PageTitle.Text = string.upper(self.Name)
        self.Library.SearchBox.Text = ""
        for _, other in ipairs(self.Library.Tabs) do
            other.Page.Visible = other == self
            other.Marker.Visible = other == self
            tween(other.Button, 0.16, { BackgroundColor3 = other == self and Color3.fromRGB(34,57,68) or theme.Surface2, TextColor3 = other == self and theme.Accent or theme.Muted })
        end
    end
    tab.Library = self
    tabButton.MouseButton1Click:Connect(function() tab:Select() end)
    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then tab:Select() end
    return tab
end

function DreamerLove:CreateSection(tab, title: string)
    assert(tab and tab.Library == self, "Section requires a tab from this library")
    local theme = self.Theme
    local section = create("Frame", {
        Name = title .. "Section",
        Size = UDim2.new(1, -4, 0, 40),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
    }, tab.Page)
    corner(section, 13)
    stroke(section, theme.Border, 0.35)
    local sectionAccent = create("Frame", {Position=UDim2.fromOffset(0,13),Size=UDim2.fromOffset(3,16),BackgroundColor3=theme.Accent,BorderSizePixel=0},section)
    corner(sectionAccent,3)
    local heading = textObject(section, title, 12, theme.Text, true)
    heading.Position = UDim2.fromOffset(14, 7)
    heading.Size = UDim2.new(1, -54, 0, 20)
    local collapse = buttonObject(section,theme,"−",UDim2.fromOffset(25,24))
    collapse.Position=UDim2.new(1,-34,0,5); collapse.BackgroundTransparency=1; collapse.TextColor3=theme.Muted
    local holder = create("Frame", {
        Name = "Controls",
        Position = UDim2.fromOffset(12, 36),
        Size = UDim2.new(1, -20, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
    }, section)
    create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
    create("UIPadding", { PaddingBottom = UDim.new(0, 10) }, holder)
    local api = { Library = self, Frame = section, Holder = holder, Title = title, Header = heading, Accent = sectionAccent, CollapseButton = collapse, Collapsed = false }
    function api:SetCollapsed(collapsed)
        self.Collapsed = collapsed == true
        holder.Visible = not self.Collapsed
        collapse.Text = self.Collapsed and "+" or "−"
        section.AutomaticSize = self.Collapsed and Enum.AutomaticSize.None or Enum.AutomaticSize.Y
        section.Size = self.Collapsed and UDim2.new(1,-4,0,36) or UDim2.new(1,-4,0,40)
    end
    collapse.MouseButton1Click:Connect(function() api:SetCollapsed(not api.Collapsed) end)
    table.insert(tab.Sections, api)
    return api
end

local function register(section, flag, value, callback)
    local lib = section.Library
    if flag then
        lib.Flags[flag] = value
        lib.Controls[flag] = { Value = value, Callback = callback }
    end
    return function(nextValue, silent)
        if flag then lib.Flags[flag] = nextValue end
        if callback and not silent then task.spawn(callback, nextValue) end
    end
end

function DreamerLove:AddLabel(section, text: string)
    local label = textObject(section.Holder, text, 11, self.Theme.Muted, false)
    label.Size = UDim2.new(1, 0, 0, 24)
    return { Set = function(_, value) label.Text = tostring(value) end }
end

function DreamerLove:AddParagraph(section, title: string, body: string)
    local frame = create("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = self.Theme.Surface2, BorderSizePixel = 0 }, section.Holder)
    corner(frame, 7)
    local head = textObject(frame, title, 11, self.Theme.Text, true)
    head.Position = UDim2.fromOffset(9, 5)
    head.Size = UDim2.new(1, -18, 0, 18)
    local desc = textObject(frame, body, 10, self.Theme.Muted, false)
    desc.Position = UDim2.fromOffset(9, 24)
    desc.Size = UDim2.new(1, -18, 0, 28)
    desc.TextWrapped = true
    desc.TextYAlignment = Enum.TextYAlignment.Top
    return { Set = function(_, value) desc.Text = tostring(value) end }
end

function DreamerLove:AddButton(section, options)
    local label = options.Name or options.Label or "Button"
    local button = buttonObject(section.Holder, self.Theme, label)
    button.MouseButton1Click:Connect(function()
        if options.Callback then task.spawn(options.Callback) end
        tween(button, 0.08, { BackgroundColor3 = self.Theme.AccentDark })
        task.delay(0.1, function() if button.Parent then tween(button, 0.12, { BackgroundColor3 = self.Theme.Surface2 }) end end)
    end)
    return button
end

function DreamerLove:AddToggle(section, options)
    local flag = options.Flag or options.Name or "Toggle"
    local value = options.Default == true
    local set = register(section, flag, value, options.Callback)
    local row = create("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, section.Holder)
    local label = textObject(row, options.Name or flag, 11, self.Theme.Text, false)
    label.Size = UDim2.new(1, -58, 1, 0)
    local toggle = create("TextButton", { AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(38, 21), BackgroundColor3 = value and self.Theme.Accent or self.Theme.Surface2, Text = "", BorderSizePixel = 0 }, row)
    corner(toggle, 11)
    local knob = create("Frame", { Size = UDim2.fromOffset(15, 15), Position = value and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 3, 0.5, -7), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, toggle)
    corner(knob, 9)
    local function update(nextValue, silent)
        value = nextValue == true
        set(value, silent)
        tween(toggle, 0.14, { BackgroundColor3 = value and self.Theme.Accent or self.Theme.Surface2 })
        tween(knob, 0.14, { Position = value and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 3, 0.5, -7) })
    end
    toggle.MouseButton1Click:Connect(function() update(not value) end)
    if self.Controls[flag] then self.Controls[flag].Apply = update end
    return { Set = update, Get = function() return value end }
end

function DreamerLove:AddSlider(section, options)
    local flag = options.Flag or options.Name or "Slider"
    local minimum, maximum = options.Min or 0, options.Max or 100
    assert(maximum > minimum, "Slider Max must be greater than Min")
    local value = math.clamp(options.Default or minimum, minimum, maximum)
    local set = register(section, flag, value, options.Callback)
    local row = create("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 }, section.Holder)
    local label = textObject(row, options.Name or flag, 11, self.Theme.Text, false)
    label.Size = UDim2.new(1, -60, 0, 20)
    local valueText = textObject(row, tostring(value), 10, self.Theme.Muted, false)
    valueText.Size = UDim2.fromOffset(55, 20)
    valueText.Position = UDim2.new(1, -55, 0, 0)
    valueText.TextXAlignment = Enum.TextXAlignment.Right
    local bar = create("Frame", { Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = self.Theme.Surface2, BorderSizePixel = 0 }, row)
    corner(bar, 5)
    local fill = create("Frame", { Size = UDim2.new((value - minimum) / (maximum - minimum), 0, 1, 0), BackgroundColor3 = self.Theme.Accent, BorderSizePixel = 0 }, bar)
    corner(fill, 5)
    local hit = create("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0.5, -11) }, bar)
    local dragging = false
    local function updateFromX(x, silent)
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local nextValue = minimum + (maximum - minimum) * alpha
        if options.Decimals == 0 then nextValue = math.floor(nextValue + 0.5) else
            local decimals = options.Decimals or 1
            local power = 10 ^ decimals
            nextValue = math.floor(nextValue * power + 0.5) / power
        end
        value = nextValue
        valueText.Text = tostring(value)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        set(value, silent)
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateFromX(input.Position.X)
        end
    end)
    hit.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then updateFromX(input.Position.X) end
    end))
    local api = { Set = function(_, nextValue, silent)
        value = math.clamp(nextValue, minimum, maximum)
        updateFromX(bar.AbsolutePosition.X + ((value - minimum) / (maximum - minimum)) * bar.AbsoluteSize.X, silent)
    end, Get = function() return value end }
    if self.Controls[flag] then self.Controls[flag].Apply = function(nextValue, silent) api:Set(nextValue, silent) end end
    return api
end

function DreamerLove:AddDropdown(section, options)
    local flag = options.Flag or options.Name or "Dropdown"
    local choices = options.Options or {}
    local value = options.Default or choices[1]
    local set = register(section, flag, value, options.Callback)
    local holder = create("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ClipsDescendants = true }, section.Holder)
    local trigger = buttonObject(holder, self.Theme, (options.Name or flag) .. "     " .. tostring(value or "select"), UDim2.new(1, 0, 0, 34))
    trigger.TextXAlignment = Enum.TextXAlignment.Left
    create("UIPadding", { PaddingLeft = UDim.new(0, 9) }, trigger)
    local list = create("ScrollingFrame", { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, math.min(#choices, 5) * 29), BackgroundColor3 = self.Theme.Surface2, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = self.Theme.Accent, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, holder)
    corner(list, 7)
    create("UIListLayout", { Padding = UDim.new(0, 2) }, list)
    local open = false
    for _, choice in ipairs(choices) do
        local item = buttonObject(list, self.Theme, tostring(choice), UDim2.new(1, 0, 0, 27))
        item.BackgroundTransparency = 1
        item.MouseButton1Click:Connect(function()
            value = choice
            set(value)
            trigger.Text = (options.Name or flag) .. "     " .. tostring(value)
            open = false
            holder.Size = UDim2.new(1, 0, 0, 36)
        end)
    end
    trigger.MouseButton1Click:Connect(function()
        open = not open
        holder.Size = UDim2.new(1, 0, 0, open and (42 + list.Size.Y.Offset) or 36)
    end)
    local api = { Set = function(_, nextValue, silent)
        if table.find(choices, nextValue) then
            value = nextValue; set(value, silent); trigger.Text = (options.Name or flag) .. "     " .. tostring(value)
        end
    end, Get = function() return value end }
    if self.Controls[flag] then self.Controls[flag].Apply = function(nextValue) api:Set(nextValue, true) end end
    return api
end

function DreamerLove:AddTextbox(section, options)
    local flag = options.Flag or options.Name or "Textbox"
    local value = options.Default or ""
    local set = register(section, flag, value, options.Callback)
    local multiline = options.MultiLine == true
    local row = create("Frame", { Size = UDim2.new(1, 0, 0, multiline and 96 or 58), BackgroundTransparency = 1 }, section.Holder)
    local label = textObject(row, options.Name or flag, 11, self.Theme.Text, false)
    label.Size = UDim2.new(1, 0, 0, 19)
    local box = create("TextBox", { Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, multiline and 70 or 32), BackgroundColor3 = self.Theme.Surface2, BorderSizePixel = 0, ClearTextOnFocus = false, MultiLine = multiline, TextWrapped = multiline, TextYAlignment = multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center, Text = value, PlaceholderText = options.Placeholder or "enter text...", PlaceholderColor3 = self.Theme.Muted, TextColor3 = self.Theme.Text, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left }, row)
    corner(box, 7)
    create("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, box)
    box.FocusLost:Connect(function(enterPressed)
        value = box.Text; set(value)
    end)
    local api = { Set = function(_, nextValue, silent) value = tostring(nextValue); box.Text = value; set(value, silent) end, Get = function() return value end }
    if self.Controls[flag] then self.Controls[flag].Apply = function(nextValue) api:Set(nextValue, true) end end
    return api
end

function DreamerLove:AddKeybind(section, options)
    local flag = options.Flag or options.Name or "Keybind"
    local value = options.Default or Enum.KeyCode.Unknown
    local set = register(section, flag, value.Name, options.Callback)
    local row = create("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, section.Holder)
    local label = textObject(row, options.Name or flag, 11, self.Theme.Text, false)
    label.Size = UDim2.new(1, -100, 1, 0)
    local keyButton = buttonObject(row, self.Theme, value.Name, UDim2.fromOffset(88, 30))
    keyButton.Position = UDim2.new(1, -88, 0, 2)
    local listening = false
    keyButton.MouseButton1Click:Connect(function() listening = true; keyButton.Text = "press key..." end)
    local connection = UserInputService.InputBegan:Connect(function(input, processed)
        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
            listening = false; value = input.KeyCode; keyButton.Text = value.Name; set(value.Name)
        elseif not processed and input.KeyCode == value and options.OnPressed then
            task.spawn(options.OnPressed)
        end
    end)
    table.insert(self.Connections, connection)
    local api = { Set = function(_, nextValue)
        if typeof(nextValue) == "EnumItem" then value = nextValue else value = Enum.KeyCode[tostring(nextValue)] or Enum.KeyCode.Unknown end
        keyButton.Text = value.Name; set(value.Name)
    end, Get = function() return value end }
    if self.Controls[flag] then self.Controls[flag].Apply = function(nextValue) api:Set(nextValue) end end
    return api
end

function DreamerLove:AddColorPicker(section, options)
    local flag = options.Flag or options.Name or "Color"
    local value = options.Default or self.Theme.Accent
    local set = register(section, flag, value, options.Callback)
    local row = create("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, section.Holder)
    local label = textObject(row, options.Name or flag, 11, self.Theme.Text, false)
    label.Size = UDim2.new(1, -50, 1, 0)
    local swatch = buttonObject(row, self.Theme, "", UDim2.fromOffset(38, 25))
    swatch.Position = UDim2.new(1, -38, 0, 4)
    swatch.BackgroundColor3 = value
    -- Simple deterministic picker: click cycles through a curated palette; Set() accepts any Color3.
    local palette = { Color3.fromRGB(174,116,255), Color3.fromRGB(91,184,255), Color3.fromRGB(100,210,145), Color3.fromRGB(245,190,90), Color3.fromRGB(235,95,110), Color3.fromRGB(245,245,250) }
    local index = 1
    swatch.MouseButton1Click:Connect(function()
        index = index % #palette + 1; value = palette[index]; swatch.BackgroundColor3 = value; set(value)
    end)
    local api = { Set = function(_, nextValue)
        assert(typeof(nextValue) == "Color3", "ColorPicker:Set expects Color3")
        value = nextValue; swatch.BackgroundColor3 = value; set(value)
    end, Get = function() return value end }
    if self.Controls[flag] then self.Controls[flag].Apply = function(nextValue) api:Set(nextValue) end end
    return api
end

function DreamerLove:Notify(options)
    options = options or {}
    self._Toasts = self._Toasts or {}
    local theme = self.Theme
    local kind = string.lower(options.Type or "info")
    local tone = kind == "success" and theme.Success or (kind == "warning" and theme.Warning or (kind == "error" and theme.Danger or theme.Accent))
    local toast = create("Frame", {AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,310,1,-18),Size=UDim2.fromOffset(286,76),BackgroundColor3=theme.Surface,BorderSizePixel=0},self.Gui)
    corner(toast,12); stroke(toast,theme.Border,0.25)
    local rail = create("Frame",{Size=UDim2.new(0,3,1,-18),Position=UDim2.fromOffset(0,9),BackgroundColor3=tone,BorderSizePixel=0},toast)
    corner(rail,3)
    local heading = textObject(toast,options.Title or "DreamerLove",11,tone,true)
    heading.Position=UDim2.fromOffset(14,9); heading.Size=UDim2.new(1,-26,0,18)
    local body = textObject(toast,options.Content or "Notification",10,theme.Text,false)
    body.Position=UDim2.fromOffset(14,30); body.Size=UDim2.new(1,-27,0,35); body.TextWrapped=true; body.TextYAlignment=Enum.TextYAlignment.Top
    table.insert(self._Toasts,toast)
    local function reposition()
        for index,item in ipairs(self._Toasts) do
            if item.Parent then tween(item,0.2,{Position=UDim2.new(1,-18,1,-18-((index-1)*84))}) end
        end
    end
    reposition()
    task.delay(options.Duration or 3.5,function()
        if not toast.Parent then return end
        for i,item in ipairs(self._Toasts) do if item==toast then table.remove(self._Toasts,i); break end end
        tween(toast,0.18,{Position=UDim2.new(1,310,1,-18),BackgroundTransparency=1})
        task.wait(0.2)
        if toast.Parent then toast:Destroy() end
        reposition()
    end)
    return toast
end

local function encodeValue(value)
    if type(value) == "table" and typeof(value.Color) == "Color3" then
        return { __dreamerlove = "ColorAlpha", r = value.Color.R, g = value.Color.G, b = value.Color.B, transparency = value.Transparency or 0 }
    elseif typeof(value) == "Color3" then
        return { __dreamerlove = "Color3", r = value.R, g = value.G, b = value.B }
    elseif typeof(value) == "EnumItem" then
        return { __dreamerlove = "EnumItem", enum = tostring(value.EnumType), name = value.Name }
    end
    return value
end

local function decodeValue(value)
    if type(value) == "table" and value.__dreamerlove == "ColorAlpha" then
        return { Color = Color3.new(value.r, value.g, value.b), Transparency = value.transparency or 0 }
    elseif type(value) == "table" and value.__dreamerlove == "Color3" then
        return Color3.new(value.r, value.g, value.b)
    elseif type(value) == "table" and value.__dreamerlove == "EnumItem" then
        local enumName = string.match(value.enum or "", "Enum%.(.+)")
        local enumType = enumName and Enum[enumName]
        return enumType and enumType[value.name] or Enum.KeyCode.Unknown
    end
    return value
end

function DreamerLove:GetConfig()
    local serializable = {}
    for flag, value in pairs(self.Flags) do serializable[flag] = encodeValue(value) end
    return HttpService:JSONEncode(serializable)
end

function DreamerLove:LoadConfig(json: string)
    local decoded = HttpService:JSONDecode(json)
    assert(type(decoded) == "table", "Config must decode to a table")
    for flag, encoded in pairs(decoded) do
        local control = self.Controls[flag]
        if control then
            local value = decodeValue(encoded)
            if control.Apply then
                control.Apply(value, true)
            else
                self.Flags[flag] = value
                control.Value = value
            end
        end
    end
end

function DreamerLove:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    for _, connection in ipairs(self.Connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(self.Connections)
    if self.Gui then self.Gui:Destroy() end
end


--[=[
    DreamerLove 2.0 extension layer.
    UI-only: all callbacks are supplied by the consuming experience.
    No executor APIs, hooks, remote manipulation, or game-state automation.
]=]

local function addThemeObject(self, object, property, key)
    self._ThemeObjects = self._ThemeObjects or {}
    table.insert(self._ThemeObjects, {Object = object, Property = property, Key = key})
end

local function addControlMethods(self, section)
    section.Label = function(sec, value) return self:AddLabel(sec, value) end
    section.Paragraph = function(sec, title, body) return self:AddParagraph(sec, title, body) end
    section.Button = function(sec, options) return self:AddButton(sec, options) end
    section.Toggle = function(sec, options) return self:AddToggle(sec, options) end
    section.Slider = function(sec, options) return self:AddSlider(sec, options) end
    section.Dropdown = function(sec, options) return self:AddDropdown(sec, options) end
    section.MultiDropdown = function(sec, options) return self:AddMultiDropdown(sec, options) end
    section.Textbox = function(sec, options) return self:AddTextbox(sec, options) end
    section.Keybind = function(sec, options) return self:AddKeybind(sec, options) end
    section.ColorPicker = function(sec, options) return self:AddColorPicker(sec, options) end
    section.Progress = function(sec, options) return self:AddProgress(sec, options) end
    section.Badge = function(sec, options) return self:AddBadge(sec, options) end
    section.Searchbox = function(sec, options) return self:AddSearchbox(sec, options) end
    section.Divider = function(sec) return self:AddDivider(sec) end
    return section
end

-- Extend section creation with fluent methods without changing the original API.
do
    local originalCreateSection = DreamerLove.CreateSection
    function DreamerLove:CreateSection(tab, title)
        return addControlMethods(self, originalCreateSection(self, tab, title))
    end
end

function DreamerLove:AddDivider(section)
    local line = create("Frame", {
        Name = "Divider", Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = self.Theme.Border, BorderSizePixel = 0,
    }, section.Holder)
    addThemeObject(self, line, "BackgroundColor3", "Border")
    return line
end

function DreamerLove:AddMultiDropdown(section, options)
    options = options or {}
    local flag = options.Flag or options.Name or "MultiDropdown"
    local choices = options.Options or {}
    local selected = {}
    for _, item in ipairs(options.Default or {}) do selected[item] = true end
    local function snapshot()
        local out = {}
        for _, item in ipairs(choices) do if selected[item] then table.insert(out, item) end end
        return out
    end
    local function setValue(nextValue, silent)
        table.clear(selected)
        for _, item in ipairs(nextValue or {}) do
            if table.find(choices, item) then selected[item] = true end
        end
        if flag then self.Flags[flag] = snapshot() end
        if options.Callback and not silent then task.spawn(options.Callback, snapshot()) end
    end
    local row = create("Frame", {Size=UDim2.new(1,0,0,36), BackgroundTransparency=1, ClipsDescendants=true}, section.Holder)
    local trigger = buttonObject(row, self.Theme, (options.Name or flag).."  ·  select", UDim2.new(1,0,0,34))
    trigger.TextXAlignment = Enum.TextXAlignment.Left
    create("UIPadding", {PaddingLeft=UDim.new(0,9)}, trigger)
    local list = create("ScrollingFrame", {Position=UDim2.fromOffset(0,38), Size=UDim2.new(1,0,0,math.min(#choices,6)*29), BackgroundColor3=self.Theme.Surface2, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=self.Theme.Accent, AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new()}, row)
    corner(list,7)
    create("UIListLayout", {Padding=UDim.new(0,2), SortOrder=Enum.SortOrder.LayoutOrder}, list)
    local open = false
    local function refresh()
        local values = snapshot()
        trigger.Text = (options.Name or flag).."  ·  "..(#values == 0 and "none" or table.concat(values, ", "))
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("TextButton") then
                local item = child:GetAttribute("DreamerValue")
                child.Text = (selected[item] and "✓  " or "   ")..tostring(item)
                child.TextColor3 = selected[item] and self.Theme.Accent or self.Theme.Text
            end
        end
    end
    for _, choice in ipairs(choices) do
        local item = buttonObject(list, self.Theme, tostring(choice), UDim2.new(1,0,0,27))
        item.BackgroundTransparency = 1
        item:SetAttribute("DreamerValue", choice)
        item.MouseButton1Click:Connect(function()
            selected[choice] = not selected[choice] or nil
            setValue(snapshot())
            refresh()
        end)
    end
    trigger.MouseButton1Click:Connect(function()
        open = not open
        row.Size = UDim2.new(1,0,0,open and (42+list.Size.Y.Offset) or 36)
    end)
    local api = {
        Set = function(_, value, silent) setValue(value, silent); refresh() end,
        Get = function() return snapshot() end,
        Refresh = function(_, newChoices)
            choices = newChoices or {}
            for _, child in ipairs(list:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
            for _, choice in ipairs(choices) do
                local item = buttonObject(list, self.Theme, tostring(choice), UDim2.new(1,0,0,27))
                item.BackgroundTransparency = 1
                item:SetAttribute("DreamerValue", choice)
                item.MouseButton1Click:Connect(function()
                    selected[choice] = not selected[choice] or nil
                    setValue(snapshot()); refresh()
                end)
            end
            list.Size = UDim2.new(1,0,0,math.min(#choices,6)*29)
            refresh()
        end,
    }
    self.Flags[flag] = snapshot()
    self.Controls[flag] = {Value=snapshot(), Apply=function(v,silent) api:Set(v,silent) end}
    refresh()
    return api
end

function DreamerLove:AddColorPicker(section, options)
    -- Replace the original palette-cycle picker with a real HSV picker.
    options = options or {}
    local flag = options.Flag or options.Name or "Color"
    local value = options.Default or self.Theme.Accent
    local h, sat, val = value:ToHSV()
    local alpha = options.Transparency or 0
    local function emit(silent)
        value = Color3.fromHSV(h,sat,val)
        self.Flags[flag] = {Color=value, Transparency=alpha}
        if options.Callback and not silent then task.spawn(options.Callback,value,alpha) end
    end
    local row = create("Frame", {Size=UDim2.new(1,0,0,34),BackgroundTransparency=1},section.Holder)
    local label = textObject(row,options.Name or flag,11,self.Theme.Text,false)
    label.Size = UDim2.new(1,-56,1,0)
    local swatch = buttonObject(row,self.Theme,"",UDim2.fromOffset(42,25))
    swatch.Position = UDim2.new(1,-42,0,4)
    swatch.BackgroundColor3 = value
    local popup = create("Frame",{Visible=false,Position=UDim2.new(0,0,1,4),Size=UDim2.new(1,0,0,142),BackgroundColor3=self.Theme.Surface2,BorderSizePixel=0,ZIndex=20},row)
    corner(popup,8); stroke(popup,self.Theme.Border)
    local preview = create("Frame",{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,0,18),BackgroundColor3=value,BorderSizePixel=0,ZIndex=21},popup)
    corner(preview,4)
    local hueBar = create("Frame",{Position=UDim2.fromOffset(8,36),Size=UDim2.new(1,-16,0,14),BackgroundColor3=Color3.fromRGB(255,0,0),BorderSizePixel=0,ZIndex=21},popup)
    create("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.new(1,0,0)),ColorSequenceKeypoint.new(.17,Color3.new(1,1,0)),ColorSequenceKeypoint.new(.33,Color3.new(0,1,0)),ColorSequenceKeypoint.new(.5,Color3.new(0,1,1)),ColorSequenceKeypoint.new(.67,Color3.new(0,0,1)),ColorSequenceKeypoint.new(.83,Color3.new(1,0,1)),ColorSequenceKeypoint.new(1,Color3.new(1,0,0))})},hueBar)
    local satBar = create("Frame",{Position=UDim2.fromOffset(8,61),Size=UDim2.new(1,-16,0,14),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=21},popup)
    local satGradient = create("UIGradient",{Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromHSV(h,1,1))},satBar)
    local valBar = create("Frame",{Position=UDim2.fromOffset(8,86),Size=UDim2.new(1,-16,0,14),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=21},popup)
    create("UIGradient",{Color=ColorSequence.new(Color3.new(0,0,0),Color3.new(1,1,1))},valBar)
    local alphaBar = create("Frame",{Position=UDim2.fromOffset(8,111),Size=UDim2.new(1,-16,0,14),BackgroundColor3=self.Theme.Border,BorderSizePixel=0,ZIndex=21},popup)
    local function updateVisuals()
        value = Color3.fromHSV(h,sat,val)
        swatch.BackgroundColor3 = value; preview.BackgroundColor3 = value
        satGradient.Color = ColorSequence.new(Color3.new(1,1,1),Color3.fromHSV(h,1,1))
        alphaBar.BackgroundColor3 = Color3.fromRGB(math.floor(alpha*255),math.floor(alpha*255),math.floor(alpha*255))
        emit(false)
    end
    local function bindBar(bar, setter)
        local active = false
        local function apply(x)
            local a = math.clamp((x-bar.AbsolutePosition.X)/math.max(bar.AbsoluteSize.X,1),0,1)
            setter(a); updateVisuals()
        end
        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then active=true; apply(input.Position.X) end
        end)
        table.insert(self.Connections,UserInputService.InputChanged:Connect(function(input)
            if active and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then apply(input.Position.X) end
        end))
        table.insert(self.Connections,UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then active=false end
        end))
    end
    bindBar(hueBar,function(a) h=a end)
    bindBar(satBar,function(a) sat=a end)
    bindBar(valBar,function(a) val=1-a end)
    bindBar(alphaBar,function(a) alpha=a end)
    swatch.MouseButton1Click:Connect(function() popup.Visible=not popup.Visible; row.Size=UDim2.new(1,0,0,popup.Visible and 180 or 34) end)
    local api = {
        Set = function(_, color, transparency, silent)
            assert(typeof(color)=="Color3","ColorPicker:Set expects Color3")
            value=color; h,sat,val=color:ToHSV(); if transparency~=nil then alpha=math.clamp(transparency,0,1) end
            swatch.BackgroundColor3=value; preview.BackgroundColor3=value; satGradient.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromHSV(h,1,1)); emit(silent)
        end,
        Get = function() return value,alpha end,
    }
    self.Flags[flag]={Color=value,Transparency=alpha}
    self.Controls[flag]={Value=self.Flags[flag],Apply=function(v,silent) if type(v)=="table" and v.Color then api:Set(v.Color,v.Transparency,silent) else api:Set(v,nil,silent) end end}
    return api
end

function DreamerLove:AddProgress(section, options)
    options=options or {}
    local flag=options.Flag or options.Name or "Progress"
    local minimum,maximum=options.Min or 0,options.Max or 100
    assert(maximum>minimum,"Progress Max must be greater than Min")
    local value=math.clamp(options.Default or minimum,minimum,maximum)
    local row=create("Frame",{Size=UDim2.new(1,0,0,43),BackgroundTransparency=1},section.Holder)
    local label=textObject(row,options.Name or flag,10,self.Theme.Text,false)
    label.Size=UDim2.new(1,-70,0,18)
    local valueLabel=textObject(row,"",10,self.Theme.Muted,false)
    valueLabel.Position=UDim2.new(1,-68,0,0); valueLabel.Size=UDim2.fromOffset(68,18); valueLabel.TextXAlignment=Enum.TextXAlignment.Right
    local track=create("Frame",{Position=UDim2.fromOffset(0,25),Size=UDim2.new(1,0,0,7),BackgroundColor3=self.Theme.Surface2,BorderSizePixel=0},row)
    corner(track,5)
    local fill=create("Frame",{Size=UDim2.new((value-minimum)/(maximum-minimum),0,1,0),BackgroundColor3=options.Color or self.Theme.Accent,BorderSizePixel=0},track)
    corner(fill,5)
    local function set(nextValue,silent)
        value=math.clamp(tonumber(nextValue) or minimum,minimum,maximum)
        local ratio=(value-minimum)/(maximum-minimum)
        tween(fill,0.18,{Size=UDim2.new(ratio,0,1,0)})
        valueLabel.Text=options.Format and options.Format(value) or string.format("%s%%",tostring(math.floor(ratio*100+0.5)))
        if options.Callback and not silent then task.spawn(options.Callback,value) end
    end
    set(value,true)
    local api={Set=function(_,v,silent) set(v,silent) end,Get=function() return value end}
    self.Flags[flag]=value; self.Controls[flag]={Value=value,Apply=function(v,silent) set(v,silent) end}
    return api
end

function DreamerLove:AddBadge(section, options)
    options=options or {}
    local row=create("Frame",{Size=UDim2.new(1,0,0,28),BackgroundTransparency=1},section.Holder)
    local label=textObject(row,options.Name or "Status",10,self.Theme.Muted,false)
    label.Size=UDim2.new(1,-112,1,0)
    local badge=create("TextLabel",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(options.Width or 104,22),BackgroundColor3=options.Background or Color3.fromRGB(31,61,54),Text=options.Text or "READY",TextColor3=options.Color or self.Theme.Success,TextSize=9,Font=Enum.Font.GothamSemibold,BorderSizePixel=0},row)
    corner(badge,8)
    local api={Set=function(_,textValue,colorValue) badge.Text=tostring(textValue); if colorValue then badge.TextColor3=colorValue end end,Get=function() return badge.Text end}
    return api
end

function DreamerLove:AddSearchbox(section, options)
    options = options or {}
    local flag = options.Flag or options.Name or "Search"
    local value = options.Default or ""
    local row = create("Frame",{Size=UDim2.new(1,0,0,58),BackgroundTransparency=1},section.Holder)
    local label = textObject(row,options.Name or "Search",11,self.Theme.Text,false)
    label.Size=UDim2.new(1,0,0,19)
    local box=create("TextBox",{Position=UDim2.fromOffset(0,23),Size=UDim2.new(1,0,0,32),BackgroundColor3=self.Theme.Surface2,BorderSizePixel=0,ClearTextOnFocus=false,Text=value,PlaceholderText=options.Placeholder or "search...",TextColor3=self.Theme.Text,PlaceholderColor3=self.Theme.Muted,TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left},row)
    corner(box,7); create("UIPadding",{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)},box)
    local function set(v,silent) value=tostring(v); box.Text=value; self.Flags[flag]=value; if options.Callback and not silent then task.spawn(options.Callback,value) end end
    box:GetPropertyChangedSignal("Text"):Connect(function() set(box.Text) end)
    local api={Set=function(_,v,silent) set(v,silent) end,Get=function() return value end}
    self.Flags[flag]=value; self.Controls[flag]={Value=value,Apply=function(v,silent) api:Set(v,silent) end}
    return api
end

function DreamerLove:AddKeybind(section, options)
    -- Preserve the simple API but support Toggle/Hold/Always modes and a keybind-list entry.
    options = options or {}
    local flag=options.Flag or options.Name or "Keybind"
    local value=options.Default or Enum.KeyCode.Unknown
    local mode=options.Mode or "Toggle"
    local active=mode=="Always"
    local row=create("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1},section.Holder)
    local label=textObject(row,options.Name or flag,11,self.Theme.Text,false); label.Size=UDim2.new(1,-150,1,0)
    local modeButton=buttonObject(row,self.Theme,mode,UDim2.fromOffset(58,29)); modeButton.Position=UDim2.new(1,-148,0,2)
    local keyButton=buttonObject(row,self.Theme,value.Name,UDim2.fromOffset(84,29)); keyButton.Position=UDim2.new(1,-84,0,2)
    local listening=false
    local function setKey(nextKey,silent)
        if typeof(nextKey)=="EnumItem" then value=nextKey else value=Enum.KeyCode[tostring(nextKey)] or Enum.KeyCode.Unknown end
        keyButton.Text=value.Name; self.Flags[flag]={Key=value.Name,Mode=mode}
        if options.Callback and not silent then task.spawn(options.Callback,active,value,mode) end
    end
    modeButton.MouseButton1Click:Connect(function()
        local modes={"Toggle","Hold","Always"}; local i=table.find(modes,mode) or 1; mode=modes[i%#modes+1]; modeButton.Text=mode
        if mode=="Always" then active=true end
        self.Flags[flag]={Key=value.Name,Mode=mode}
    end)
    keyButton.MouseButton1Click:Connect(function() listening=true; keyButton.Text="press key" end)
    local connection=UserInputService.InputBegan:Connect(function(input,processed)
        if listening and input.UserInputType==Enum.UserInputType.Keyboard then listening=false; setKey(input.KeyCode); return end
        if processed or input.KeyCode~=value then return end
        if mode=="Toggle" then active=not active elseif mode=="Hold" then active=true end
        self.Flags[flag]={Key=value.Name,Mode=mode}
        if options.Callback then task.spawn(options.Callback,active,value,mode) end
    end)
    table.insert(self.Connections,connection)
    table.insert(self.Connections,UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode==value and mode=="Hold" then active=false; if options.Callback then task.spawn(options.Callback,false,value,mode) end end
    end))
    local api={Set=function(_,key,silent) setKey(key,silent) end,SetMode=function(_,newMode) if table.find({"Toggle","Hold","Always"},newMode) then mode=newMode; modeButton.Text=mode end end,Get=function() return value,mode,active end}
    self.Flags[flag]={Key=value.Name,Mode=mode}
    self.Controls[flag]={Value=self.Flags[flag],Apply=function(v,silent) if type(v)=="table" then if v.Mode then api:SetMode(v.Mode) end; api:Set(v.Key or value.Name,silent) else api:Set(v,silent) end end}
    if self.KeybindList then self.KeybindList:Set(flag,value.Name,mode,active) end
    return api
end

function DreamerLove:CreateControls(section, definitions)
    assert(section and section.Library == self, "CreateControls requires a section from this library")
    local built = {}
    local methods = {
        toggle = "AddToggle", switch = "AddToggle",
        slider = "AddSlider", dropdown = "AddDropdown",
        multidropdown = "AddMultiDropdown", multiselect = "AddMultiDropdown",
        textbox = "AddTextbox", input = "AddTextbox", search = "AddSearchbox",
        keybind = "AddKeybind", color = "AddColorPicker", colorpicker = "AddColorPicker",
        progress = "AddProgress", badge = "AddBadge", button = "AddButton",
        label = "AddLabel", paragraph = "AddParagraph", divider = "AddDivider",
    }
    for _, definition in ipairs(definitions or {}) do
        local kind = string.lower(tostring(definition.Type or ""))
        local methodName = methods[kind]
        assert(methodName, "Unsupported DreamerLove control type: " .. kind)
        local result
        if kind == "label" then
            result = self:AddLabel(section, definition.Text or definition.Name or "")
        elseif kind == "paragraph" then
            result = self:AddParagraph(section, definition.Name or definition.Title or "Info", definition.Text or definition.Body or "")
        elseif kind == "divider" then
            result = self:AddDivider(section)
        else
            result = self[methodName](self, section, definition)
        end
        local key = definition.Flag or definition.Name or (kind .. tostring(#built + 1))
        built[key] = result
    end
    return built
end

function DreamerLove:CreateWatermark(options)
    options=options or {}
    local frame=create("Frame",{Name="DreamerLoveWatermark",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,14),Size=UDim2.fromOffset(options.Width or 210,30),BackgroundColor3=self.Theme.Surface,BorderSizePixel=0},self.Gui)
    corner(frame,7); stroke(frame,self.Theme.Border)
    local label=textObject(frame,options.Text or self.Title,11,self.Theme.Text,true); label.Position=UDim2.fromOffset(10,0); label.Size=UDim2.new(1,-20,1,0)
    self.Watermark={Frame=frame,Label=label,SetText=function(_,text) label.Text=tostring(text) end,SetVisible=function(_,visible) frame.Visible=visible end}
    addThemeObject(self,frame,"BackgroundColor3","Surface"); addThemeObject(self,label,"TextColor3","Text")
    return self.Watermark
end

function DreamerLove:CreateKeybindList(options)
    options=options or {}
    local frame=create("Frame",{Name="DreamerLoveKeybindList",Position=UDim2.new(0,14,0.5,0),AnchorPoint=Vector2.new(0,0.5),Size=UDim2.fromOffset(options.Width or 190,34),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=self.Theme.Surface,BorderSizePixel=0},self.Gui)
    corner(frame,8); stroke(frame,self.Theme.Border)
    local head=textObject(frame,options.Title or "KEYBINDS",10,self.Theme.Accent,true); head.Position=UDim2.fromOffset(10,5); head.Size=UDim2.new(1,-20,0,18)
    local holder=create("Frame",{Position=UDim2.fromOffset(8,26),Size=UDim2.new(1,-16,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1},frame)
    create("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},holder)
    local entries={}
    local api={Frame=frame}
    function api:Set(name,key,mode,active)
        local item=entries[name]
        if not item then
            item=textObject(holder,"",10,self.Theme.Text,false); item.Size=UDim2.new(1,0,0,17); entries[name]=item
        end
        item.Text=string.format("%s     %s  ·  %s",name,tostring(key),tostring(mode))
        item.TextColor3=active and self.Theme.Accent or self.Theme.Muted
    end
    function api:Remove(name) if entries[name] then entries[name]:Destroy(); entries[name]=nil end end
    function api:SetVisible(visible) frame.Visible=visible end
    self.KeybindList=api
    return api
end

function DreamerLove:CreateMultiSection(tab, names)
    assert(tab and tab.Library == self, "MultiSection requires a tab from this library")
    local library = self
    names = names or {"General", "Advanced"}
    local root = create("Frame", {Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1},tab.Page)
    local strip = create("Frame", {Size=UDim2.new(1,0,0,32),BackgroundTransparency=1},root)
    create("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},strip)
    local body = create("Frame",{Position=UDim2.fromOffset(0,38),Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1},root)
    local result={Library=self,Root=root,Sections={},Current=nil}
    function result:Add(name)
        local page=create("Frame",{Name=tostring(name),Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false},body)
        create("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},page)
        local section={Library=library,Frame=page,Holder=page,Title=name}
        function section:SetCollapsed(collapsed) page.Visible = not collapsed end
        function section:Destroy() page:Destroy() end
        addControlMethods(library,section)
        local button=buttonObject(strip,library.Theme,tostring(name),UDim2.fromOffset(110,29))
        button.MouseButton1Click:Connect(function()
            for _,entry in ipairs(result.Sections) do
                entry.Page.Visible=entry==section
                entry.Button.BackgroundColor3=entry==section and library.Theme.AccentDark or library.Theme.Surface2
            end
            result.Current=section
        end)
        table.insert(result.Sections,{Page=page,Button=button,Section=section})
        if #result.Sections==1 then
            page.Visible=true
            button.BackgroundColor3=library.Theme.AccentDark
            result.Current=section
        end
        return section
    end
    for _,name in ipairs(names) do result:Add(name) end
    return result
end

function DreamerLove:CreateSettingsTab(tabName)
    local tab=self:CreateTab(tabName or "Settings","⚙")
    local general=self:CreateSection(tab,"Interface")
    general:Toggle({Name="Show watermark",Flag="ui_watermark",Default=true,Callback=function(v) if self.Watermark then self.Watermark:SetVisible(v) end end})
    general:Button({Name="Reset window position",Callback=function() self.Main.Position=UDim2.fromScale(.5,.5) end})
    local configs=self:CreateSection(tab,"Configuration")
    configs:Paragraph("Portable config","Export creates JSON text. Save it in your own experience's data system, then paste it back to load.")
    local configInput=configs:Textbox({Name="Config JSON",Flag="ui_config_json",Placeholder="paste exported JSON here",Finished=true,MultiLine=true})
    configs:Button({Name="Export config to textbox",Callback=function() configInput:Set(self:GetConfig()) end})
    configs:Button({Name="Import config",Callback=function() local json=configInput:Get(); if json~="" then local ok,err=pcall(function() self:LoadConfig(json) end); self:Notify({Title=ok and "Config loaded" or "Config error",Content=ok and "Settings applied." or tostring(err),Duration=3}) end end})
    return tab
end

-- Fluent and compatibility aliases used by the source libraries.
function DreamerLove:Window(options)
    options=options or {}
    return DreamerLove.new(options)
end
DreamerLove.CreateWindow=DreamerLove.new
DreamerLove.Tab=DreamerLove.CreateTab
DreamerLove.Section=DreamerLove.CreateSection
DreamerLove.AddInput=DreamerLove.AddTextbox
DreamerLove.AddColorpicker=DreamerLove.AddColorPicker
DreamerLove.AddProgressBar=DreamerLove.AddProgress
DreamerLove.AddStatus=DreamerLove.AddBadge
DreamerLove.AddMultiDropdown=DreamerLove.AddMultiDropdown
DreamerLove.MultiSection=DreamerLove.CreateMultiSection

-- Live theme application for all tracked extension widgets.
local originalSetTheme=DreamerLove.SetTheme
function DreamerLove:SetTheme(theme)
    originalSetTheme(self,theme)
    for _,entry in ipairs(self._ThemeObjects or {}) do
        if entry.Object and entry.Object.Parent and self.Theme[entry.Key] then
            pcall(function() entry.Object[entry.Property]=self.Theme[entry.Key] end)
        end
    end
    if self.Main then self.Main.BackgroundColor3=self.Theme.Background end
    if self.Topbar then self.Topbar.BackgroundColor3=self.Theme.Surface end
    if self.Sidebar then self.Sidebar.BackgroundColor3=self.Theme.Surface end
    if self.SearchFrame then self.SearchFrame.BackgroundColor3=self.Theme.Surface2 end
    if self.SearchBox and self.SearchBox.Parent then self.SearchBox.TextColor3=self.Theme.Text end
    if self.PageTitle then self.PageTitle.TextColor3=self.Theme.Text end
    if self.StatusText then self.StatusText.TextColor3=self.Theme.Accent end
    if self.Logo then self.Logo.BackgroundColor3=self.Theme.Accent end
    for _, tab in ipairs(self.Tabs) do
        if tab.Button and tab.Button.Parent then tab.Button.BackgroundColor3=self.Theme.Surface2 end
        for _, section in ipairs(tab.Sections) do
            if section.Frame and section.Frame.Parent then section.Frame.BackgroundColor3=self.Theme.Surface end
            if section.Header then section.Header.TextColor3=self.Theme.Text end
            if section.Accent then section.Accent.BackgroundColor3=self.Theme.Accent end
            if section.CollapseButton then section.CollapseButton.TextColor3=self.Theme.Muted end
        end
    end
end


return DreamerLove
