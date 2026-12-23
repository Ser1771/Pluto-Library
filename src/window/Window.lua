--[[
    window/Window
    Pluto Library v2.0 Main Window:
      - Grouped Left Sidebar (section headers, icon tabs, active pill, badge counters)
      - Smooth curved accent underline under BrandTitle
      - Top Breadcrumb bar (Tab > Page) + Collapsible Search Circle + Avatar Quick-Settings Popover
      - Native UIBlur, CornerRadius, Ambient Glow, Shadow toggle, Descartes Drag Guides
      - Top-Slide Blurred Loading Card integration + Floating Circular Toggle Orb
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Popup = require("overlay/Popup")
local Tooltip = require("overlay/Tooltip")
local Cursor = require("overlay/Cursor")
local Dialog = require("overlay/Dialog")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Drag = require("window/Drag")
local TabModule = require("window/Tab")
local MobileToggle = require("features/MobileToggle")
local SettingsTab = require("features/SettingsTab")

local New = Create.New
local UserInputService = Services.UserInputService

local WindowModule = {}

local DefaultWindow = {
    Title = "Pluto",
    Subtitle = nil,
    Footer = "v2.0.0",
    Icon = "orbit",
    Size = UDim2.fromOffset(920, 610),
    Position = nil,
    Center = true,
    AutoShow = true,
    Resizable = true,
    AlwaysOnTop = false,
    Snapping = false,
    SnapDistance = 24,
    SnapMargin = 10,
    SnapAvoidCoreGui = true,
    DisableSearch = false,
    GlobalSearch = true,
    SearchPlaceholder = "Search...",
    ShowCustomCursor = false,
    UnlockMouseWhileOpen = true,
    ToggleKeybind = Enum.KeyCode.RightControl,
    NotifySide = "Right",
    Font = nil,
    Theme = "Default",
    CornerRadius = 12,
    Blur = false,
    BlurStrength = "Heavy",
    BlurIntensity = 75,
    Glow = true,
    HoverOutline = false,
    ShowShadow = true,
    PageStyle = "Default",
    ShowMobileButtons = true,
    ShowFloatingToggle = true,
    FloatingToggleSide = "Left",
    FloatingToggleIcon = "orbit",
    FloatingToggleEdgeSnap = true,
    Profile = nil,
    Loading = nil,
}

function Library:CreateWindow(WindowInfo: { [string]: any }?)
    Screen.Init()
    local Config = Util.Validate(WindowInfo, DefaultWindow)
    local Cleanup = Maid.new()

    if Config.Font then Library:SetFont(Config.Font) end
    if Config.Theme and Theme.Presets[Config.Theme] then Library:SetTheme(Config.Theme) end
    if Config.CornerRadius then Library:SetCornerRadius(Config.CornerRadius) end
    if Config.Glow ~= nil then Library:SetGlow(Config.Glow) end
    if Config.HoverOutline ~= nil then Library:SetHoverOutline(Config.HoverOutline) end
    if Config.ShowShadow == false then Library:SetShadow(false) end
    if Config.Blur then
        Library.BlurStrength = Config.BlurStrength or "Heavy"
        Library.BlurIntensity = Config.BlurIntensity or 75
        Library:SetBlur(true, Config.BlurStrength)
    end

    Library.ToggleKeybind = Config.ToggleKeybind
    Library.ShowCustomCursor = Config.ShowCustomCursor == true
    Library.UnlockMouseWhileOpen = Config.UnlockMouseWhileOpen ~= false
    Library.GlobalSearch = Config.GlobalSearch ~= false
    if Config.NotifySide then Library:SetNotifySide(Config.NotifySide) end

    local StartPos = Config.Position
    if not StartPos then
        if Config.Center then
            local VP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
            local W = math.min(Config.Size.X.Offset, VP.X - 32)
            local H = math.min(Config.Size.Y.Offset, VP.Y - 32)
            StartPos = UDim2.fromOffset(math.floor((VP.X - W) * 0.5), math.floor((VP.Y - H) * 0.5))
        else
            StartPos = UDim2.fromOffset(80, 60)
        end
    end

    local Root = New("Frame", {
        Name = "PlutoWindow",
        BackgroundTransparency = 1,
        Position = StartPos,
        Size = Config.Size,
        Visible = false,
        ZIndex = 2,
        Parent = Library.Layers.Windows,
    })
    local WindowScale = Screen.AddScale(Root)

    local Shell = New("Frame", {
        Name = "PlutoShell",
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = "WindowTransparency",
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 2,
        Parent = Root,
    })
    local ShellCorner = Create.Corner(Shell, Config.CornerRadius or 12)
    table.insert(Library._Corners, { Corner = ShellCorner, Scale = 1 })
    Create.Stroke(Shell, "OutlineColor", 0.18, 1)
    Primitives.Shadow(if Primitives.HasNativeUIShadow then Shell else Root, 52, 0.36)
    Primitives.Bevel(Shell, 0.86)
    Theme.RegisterUIBlur(Shell)

    -- Subtle cosmic depth gradient
    New("UIGradient", {
        Rotation = 135,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(228, 232, 244)),
        }),
        Parent = Shell,
    })

    --// LEFT GROUPED SIDEBAR (204px) \\--
    local Sidebar = New("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.new(0, 204, 1, 0),
        ZIndex = 4,
        Parent = Shell,
    })
    Create.CornerEx(Sidebar, { TL = Config.CornerRadius or 12, TR = 0, BL = Config.CornerRadius or 12, BR = 0 })

    -- Brand Header with curved accent underline
    local BrandHeader = New("Frame", {
        Name = "BrandHeader",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 56),
        ZIndex = 6,
        Parent = Sidebar,
    })
    Create.Padding(BrandHeader, 12, 14, 6, 16)

    local BrandRow = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 7,
        Parent = BrandHeader,
    })
    Create.List(BrandRow, Enum.FillDirection.Horizontal, 9, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local HasCustomIcon = (WindowInfo ~= nil and WindowInfo.Icon ~= nil and WindowInfo.Icon ~= "") or Icons.IsImage(Config.Icon)
    local IsImageIcon = Icons.IsImage(Config.Icon)
    local LogoBox = New("Frame", {
        BackgroundColor3 = "AccentDim",
        BackgroundTransparency = if HasCustomIcon then 1 else 0,
        Size = UDim2.fromOffset(34, 34),
        ZIndex = 7,
        Parent = BrandRow,
    })
    Create.Corner(LogoBox, 8)
    Icons.Create(Config.Icon or "orbit", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(if HasCustomIcon then 32 else 22, if HasCustomIcon then 32 else 22),
        ScaleType = Enum.ScaleType.Fit,
        ImageColor3 = if IsImageIcon then Color3.new(1, 1, 1) else "AccentColor",
        ZIndex = 8,
        Parent = LogoBox,
    })

    local TitleWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        ZIndex = 7,
        Parent = BrandRow,
    })
    Create.List(TitleWrap, Enum.FillDirection.Vertical, 2)

    local BrandTitle = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        Text = Config.Title,
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 8,
        Parent = TitleWrap,
    })

    -- Fixed-width tapered accent underline under BrandTitle (no AutomaticSize feedback loop)
    local BrandUnderline = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromOffset(38, 2),
        LayoutOrder = 1,
        ZIndex = 8,
        Parent = TitleWrap,
    })
    Create.Corner(BrandUnderline, "full")
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.7, 0.15),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = BrandUnderline,
    })

    -- Sidebar Tab Scroll Container
    local SidebarScroll = New("ScrollingFrame", {
        Name = "SidebarScroll",
        Position = UDim2.fromOffset(0, 58),
        Size = UDim2.new(1, 0, 1, -66),
        ScrollBarThickness = 0,
        ZIndex = 5,
        Parent = Sidebar,
    })
    Create.Padding(SidebarScroll, 4, 10, 12, 10)
    Create.List(SidebarScroll, Enum.FillDirection.Vertical, 4)

    local Sections: { [string]: { Header: GuiObject, Container: Frame, Handle: any } } = {}
    local SectionOrder = 0

    local function EnsureSection(SectionName: string?, Options: { Collapsible: boolean?, Collapsed: boolean? }?): (Frame, any)
        local Key = if typeof(SectionName) == "string" and SectionName ~= "" then SectionName else "_Default"
        if Sections[Key] then
            return Sections[Key].Container, Sections[Key].Handle
        end
        SectionOrder += 1

        local Opt = Options or {}
        local Collapsible = Opt.Collapsible ~= false
        local Collapsed = Opt.Collapsed == true

        local SecWrap = New("Frame", {
            Name = "Section_" .. Key,
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = SectionOrder,
            ZIndex = 5,
            Parent = SidebarScroll,
        })
        Create.List(SecWrap, Enum.FillDirection.Vertical, 3)

        local ItemsHost = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = not Collapsed,
            LayoutOrder = 1,
            ZIndex = 6,
            Parent = SecWrap,
        })
        Create.List(ItemsHost, Enum.FillDirection.Vertical, 2)

        local HeaderObj: GuiObject
        local ChevronImg: ImageLabel? = nil

        local Handle = {
            Name = Key,
            Container = ItemsHost,
            Collapsed = Collapsed,
        }

        function Handle:SetCollapsed(State: boolean)
            if not Collapsible then return end
            Handle.Collapsed = State == true
            ItemsHost.Visible = not Handle.Collapsed
            if ChevronImg then
                Animator.Tween(ChevronImg, { Rotation = if Handle.Collapsed then -90 else 0 }, "Bounce")
            end
        end

        function Handle:ToggleCollapsed()
            Handle:SetCollapsed(not Handle.Collapsed)
        end

        if Key ~= "_Default" then
            local HeaderBtn = New("TextButton", {
                Name = "SectionHeader_" .. Key,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 22),
                Text = "",
                AutoButtonColor = false,
                Active = Collapsible,
                LayoutOrder = 0,
                ZIndex = 6,
                Parent = SecWrap,
            })
            Create.Padding(HeaderBtn, 4, 8, 0, 8)

            New("TextLabel", {
                Size = UDim2.new(1, -18, 1, 0),
                Text = string.upper(Key),
                FontFace = "FontBold",
                TextColor3 = "MutedColor",
                TextTransparency = 0.22,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 7,
                Parent = HeaderBtn,
            })

            if Collapsible then
                ChevronImg = Icons.Create("chevron-down", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 2),
                    Size = UDim2.fromOffset(11, 11),
                    ImageColor3 = "MutedColor",
                    ImageTransparency = 0.25,
                    Rotation = if Collapsed then -90 else 0,
                    ZIndex = 7,
                    Parent = HeaderBtn,
                })
                Cleanup:Give(HeaderBtn.MouseButton1Click:Connect(function()
                    Handle:ToggleCollapsed()
                end))
            end
            HeaderObj = HeaderBtn
        else
            HeaderObj = New("Frame", { Visible = false, Size = UDim2.new(), Parent = SecWrap })
        end

        Sections[Key] = { Header = HeaderObj, Container = ItemsHost, Handle = Handle }
        return ItemsHost, Handle
    end

    --// RIGHT WORKSPACE (Top Breadcrumb Bar + PageHost) \\--
    local RightArea = New("Frame", {
        Name = "RightArea",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(204, 0),
        Size = UDim2.new(1, -204, 1, 0),
        ZIndex = 3,
        Parent = Shell,
    })

    local TopBar = New("Frame", {
        Name = "TopBar",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 52),
        ZIndex = 7,
        Parent = RightArea,
    })
    Create.Padding(TopBar, 0, 14, 0, 16)

    -- Left Breadcrumb Trail ("Modules > Combat")
    local BreadcrumbLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, -280, 0, 24),
        Text = Config.Title,
        FontFace = "FontSemi",
        TextColor3 = "FontColor",
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 8,
        Parent = TopBar,
    })

    -- Top-Right Controls: Collapsible Search Circle + Player Avatar Quick-Menu
    local TopRight = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.fromScale(1, 0.5),
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 34),
        ZIndex = 8,
        Parent = TopBar,
    })
    Create.List(TopRight, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local SearchOpen = false
    local SearchPill = Primitives.Glass({
        Name = "SearchCircle",
        BackgroundColor3 = "PanelColor",
        Size = UDim2.fromOffset(34, 34),
        ClipsDescendants = true,
        Visible = not Config.DisableSearch,
        LayoutOrder = 0,
        ZIndex = 9,
        Parent = TopRight,
    }, 17)

    local SearchIconBtn = Primitives.IconButton({
        Icon = "search",
        Size = 34,
        IconSize = 14,
        Filled = false,
        ZIndex = 10,
        Parent = SearchPill,
    })
    Cleanup:Give(SearchIconBtn)

    local SearchBox = New("TextBox", {
        Position = UDim2.fromOffset(32, 0),
        Size = UDim2.new(1, -74, 1, 0),
        PlaceholderText = Config.SearchPlaceholder,
        FontFace = "FontRegular",
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = false,
        ZIndex = 10,
        Parent = SearchPill,
    })

    local SearchBadgeLabel = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(1, -26, 0.5, 0),
        Size = UDim2.fromOffset(0, 18),
        Text = "",
        FontFace = "FontBold",
        TextSize = 10,
        Visible = false,
        ZIndex = 10,
        Parent = SearchPill,
    })

    local ClearSearchBtn = Primitives.IconButton({
        Icon = "x",
        Size = 20,
        IconSize = 11,
        Filled = false,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -6, 0.5, 0),
        ZIndex = 10,
        Parent = SearchPill,
        Callback = function() SearchBox.Text = "" end,
    })
    ClearSearchBtn.Button.Visible = false
    Cleanup:Give(ClearSearchBtn)

    -- Top-Right Player Avatar Quick-Menu Button
    local ProfileCfg = if typeof(Config.Profile) == "table" then Config.Profile else {}
    local AnonymousMode = false
    local RealName = ProfileCfg.Name or Services.LocalPlayer.DisplayName
    local RealSub = ProfileCfg.Subtitle or "UID: 1"
    local RealBadge = ProfileCfg.Badge or "Pluto"

    local AvatarBtn = New("TextButton", {
        Name = "AvatarQuickMenu",
        BackgroundColor3 = "PanelColor",
        Size = UDim2.fromOffset(34, 34),
        Text = "",
        LayoutOrder = 1,
        ZIndex = 9,
        Parent = TopRight,
    })
    Create.Corner(AvatarBtn, "full")
    Create.Stroke(AvatarBtn, "AccentColor", 0.45, 1)

    local AvatarImg = Icons.Create(
        string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", Services.LocalPlayer.UserId),
        {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(28, 28),
            ImageColor3 = Color3.new(1, 1, 1),
            ZIndex = 10,
            Parent = AvatarBtn,
        }
    )
    Create.Corner(AvatarImg, "full")
    Cleanup:Give(Tooltip.Attach(AvatarBtn, "Quick Settings & Profile"))

    -- Avatar Quick-Menu Popover
    local QuickPop = Popup.Create({
        Anchor = AvatarBtn,
        Size = UDim2.fromOffset(236, 0),
        Placement = "bottom",
        AutoHeight = true,
        Radius = Primitives.Radius.Card,
    })
    local QuickBody = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 2,
        Parent = QuickPop.Frame,
    })
    Create.Padding(QuickBody, 10, 12, 12, 12)
    Create.List(QuickBody, Enum.FillDirection.Vertical, 8)

    local ProfileHeader = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 3,
        Parent = QuickBody,
    })
    Create.List(ProfileHeader, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })
    local ProfTextCol = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 3,
        Parent = ProfileHeader,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = ProfTextCol })
    Create.List(ProfTextCol, Enum.FillDirection.Vertical, 1)

    local QuickNameLbl = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = RealName,
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = ProfTextCol,
    })
    local QuickSubLbl = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = RealSub,
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        ZIndex = 4,
        Parent = ProfTextCol,
    })
    local BadgePill = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = "AccentDim",
        Size = UDim2.fromOffset(0, 18),
        Text = RealBadge,
        FontFace = "FontBold",
        TextColor3 = "AccentColor",
        TextSize = 10,
        LayoutOrder = 1,
        ZIndex = 4,
        Parent = ProfileHeader,
    })
    Create.Corner(BadgePill, 5)
    Create.Padding(BadgePill, 0, 7, 0, 7)

    local function MakeQuickToggle(Caption: string, Init: boolean, OnChange: (boolean) -> ())
        local State = Init
        local Btn = New("TextButton", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.25,
            Size = UDim2.new(1, 0, 0, 28),
            Text = "",
            ZIndex = 3,
            Parent = QuickBody,
        })
        Create.Corner(Btn, 7)
        Create.Padding(Btn, 0, 8, 0, 10)
        New("TextLabel", {
            Size = UDim2.new(1, -38, 1, 0),
            Text = Caption,
            FontFace = "FontMedium",
            TextColor3 = "FontColor",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = Btn,
        })
        local Pill = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(30, 16),
            BackgroundColor3 = if State then "AccentColor" else "BackgroundColor",
            ZIndex = 4,
            Parent = Btn,
        })
        Create.Corner(Pill, "full")
        local Dot = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, if State then 16 else 2, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            BackgroundColor3 = "WhiteColor",
            ZIndex = 5,
            Parent = Pill,
        })
        Create.Corner(Dot, "full")
        Btn.MouseButton1Click:Connect(function()
            State = not State
            Animator.Tween(Pill, { BackgroundColor3 = if State then Theme.Get("AccentColor") else Theme.Get("BackgroundColor") }, "Fast")
            Animator.Tween(Dot, { Position = UDim2.new(0, if State then 16 else 2, 0.5, 0) }, "Fast")
            OnChange(State)
        end)
    end

    MakeQuickToggle("Anonymous Mode", false, function(V)
        AnonymousMode = V
        QuickNameLbl.Text = if AnonymousMode then "Anonymous" else RealName
        QuickSubLbl.Text = if AnonymousMode then "UID: ***" else RealSub
        AvatarImg.ImageTransparency = if AnonymousMode then 0.85 else 0
    end)
    MakeQuickToggle("Window UIBlur", Library.BlurEnabled == true, function(V)
        Library:SetBlur(V, Library.BlurStrength)
    end)
    MakeQuickToggle("Window Shadow", Library.ShowShadow ~= false, function(V)
        Library:SetShadow(V)
    end)
    MakeQuickToggle("Descartes Drag Guides", Library.ShowDragGuides ~= false, function(V)
        Library.ShowDragGuides = V
    end)

    -- Main Page Host
    local PageHost = New("Frame", {
        Name = "PageHost",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 52),
        Size = UDim2.new(1, 0, 1, -52),
        ClipsDescendants = true,
        ZIndex = 3,
        Parent = RightArea,
    })

    -- Empty Search State Card
    local EmptySearchCard = Primitives.Glass({
        Name = "EmptySearch",
        AnchorPoint = Vector2.new(0.5, 0.5),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromScale(0.5, 0.45),
        Size = UDim2.fromOffset(280, 0),
        Visible = false,
        ZIndex = 8,
        Parent = PageHost,
    }, Primitives.Radius.Card)
    Create.Padding(EmptySearchCard, 18, 20, 18, 20)
    Create.List(EmptySearchCard, Enum.FillDirection.Vertical, 8, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
    Icons.Create("search-x", { Size = UDim2.fromOffset(24, 24), ImageColor3 = "AccentColor", ZIndex = 9, Parent = EmptySearchCard })
    New("TextLabel", { AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0), Text = "No matching results", FontFace = "FontBold", TextSize = 13, ZIndex = 9, Parent = EmptySearchCard })
    local EmptySearchSub = New("TextLabel", { AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0), Text = "", FontFace = "FontRegular", TextColor3 = "MutedColor", TextSize = 11, TextWrapped = true, ZIndex = 9, Parent = EmptySearchCard })
    local ClearEmptyBtn = Primitives.PillButton({ Text = "Clear Search", Icon = "x", Variant = "Primary", Height = 28, ZIndex = 9, Parent = EmptySearchCard, Callback = function() SearchBox.Text = "" end })
    Cleanup:Give(ClearEmptyBtn)

    -- 8-Direction Edge & Corner Resize Handles with subtle accent hover/drag glow strips
    local ResizeHandles: { { Btn: TextButton, Mode: any, Bar: Frame? } } = {}

    local function MakeEdgeHandle(Name: string, Mode: any, Anchor: Vector2, Pos: UDim2, Size: UDim2, BarPos: UDim2?, BarSize: UDim2?, BarAnchor: Vector2?)
        local Btn = New("TextButton", {
            Name = Name,
            AnchorPoint = Anchor,
            Position = Pos,
            Size = Size,
            BackgroundTransparency = 1,
            Text = "",
            Visible = Config.Resizable ~= false,
            ZIndex = 29,
            Parent = Root,
        })
        local GlowBar: Frame? = nil
        if BarPos and BarSize then
            GlowBar = New("Frame", {
                AnchorPoint = BarAnchor or Vector2.new(0.5, 0.5),
                Position = BarPos,
                Size = BarSize,
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                ZIndex = 30,
                Parent = Btn,
            })
            Create.Corner(GlowBar :: Frame, "full")
        end
        table.insert(ResizeHandles, { Btn = Btn, Mode = Mode, Bar = GlowBar })
        return Btn
    end

    -- 4 Edges (10px generous hit strips overhanging 4px outside shell, glowing 2px accent strip on hover/drag)
    MakeEdgeHandle("ResizeRight", "Right", Vector2.new(1, 0), UDim2.new(1, 4, 0, 14), UDim2.new(0, 10, 1, -28), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 2, 0.55, 0))
    MakeEdgeHandle("ResizeLeft", "Left", Vector2.new(0, 0), UDim2.new(0, -4, 0, 14), UDim2.new(0, 10, 1, -28), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 2, 0.55, 0))
    MakeEdgeHandle("ResizeBottom", "Bottom", Vector2.new(0, 1), UDim2.new(0, 14, 1, 4), UDim2.new(1, -28, 0, 10), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.55, 0, 0, 2))
    MakeEdgeHandle("ResizeTop", "Top", Vector2.new(0, 0), UDim2.new(0, 14, 0, -4), UDim2.new(1, -28, 0, 8), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.55, 0, 0, 2))

    -- 4 Corners (20x20 hit zones; Bottom-Right also shows subtle diagonal resize icon)
    MakeEdgeHandle("ResizeTopLeft", "TopLeft", Vector2.new(0, 0), UDim2.new(0, -4, 0, -4), UDim2.fromOffset(18, 18))
    MakeEdgeHandle("ResizeTopRight", "TopRight", Vector2.new(1, 0), UDim2.new(1, 4, 0, -4), UDim2.fromOffset(18, 18))
    MakeEdgeHandle("ResizeBottomLeft", "BottomLeft", Vector2.new(0, 1), UDim2.new(0, -4, 1, 4), UDim2.fromOffset(20, 20))
    local ResizeHandle = MakeEdgeHandle("ResizeBottomRight", "BottomRight", Vector2.new(1, 1), UDim2.new(1, 4, 1, 4), UDim2.fromOffset(24, 24))
    ResizeHandle.ZIndex = 31

    local ResizeIcon = Icons.Create("move-diagonal-2", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, -2, 0.5, -2),
        Size = UDim2.fromOffset(12, 12),
        ImageColor3 = "MutedColor",
        ImageTransparency = 0.45,
        ZIndex = 32,
        Parent = ResizeHandle,
    })
    ResizeHandle.MouseEnter:Connect(function()
        Animator.Tween(ResizeIcon, { ImageColor3 = Theme.Get("AccentColor"), ImageTransparency = 0 }, "Fast")
    end)
    ResizeHandle.MouseLeave:Connect(function()
        Animator.Tween(ResizeIcon, { ImageColor3 = Theme.Get("MutedColor"), ImageTransparency = 0.45 }, "Fast")
    end)

    --// Window Object \\--
    local SnapConfig = {
        Enabled = Config.Snapping == true,
        Distance = Config.SnapDistance,
        Margin = Config.SnapMargin,
        AvoidCoreGui = Config.SnapAvoidCoreGui ~= false,
    }

    local Window = {
        MainFrame = Root,
        Shell = Shell,
        ActiveTab = nil,
        PageStyle = Config.PageStyle or "Default",
        _Tabs = {},
        _EnsureSection = EnsureSection,
        _PageHost = PageHost,
        Maid = Cleanup,
        Destroyed = false,
    }

    local function SetSearchExpanded(Open: boolean)
        SearchOpen = Open
        SearchBox.Visible = Open
        ClearSearchBtn.Button.Visible = Open and SearchBox.Text ~= ""
        SearchBadgeLabel.Visible = Open and SearchBox.Text ~= ""
        Animator.Tween(SearchPill, { Size = UDim2.fromOffset(if Open then 220 else 34, 34) }, "Normal")
        if Open then
            task.defer(function() if SearchBox.Visible then SearchBox:CaptureFocus() end end)
        end
    end

    function Window:UpdateBreadcrumb(Tab: any?, Page: any?)
        local T = Tab or Window.ActiveTab
        if not T then
            BreadcrumbLbl.Text = Config.Title
            return
        end
        local Sub = Page or T.ActiveSubTab
        if Sub and Sub.Name then
            BreadcrumbLbl.Text = string.format('<font color="#7E8398">%s  ›  </font>%s', tostring(T.Name), tostring(Sub.Name))
        else
            BreadcrumbLbl.Text = tostring(T.Name)
        end
    end

    function Window:_OnTabActivated(Tab: any)
        Window:UpdateBreadcrumb(Tab, Tab.ActiveSubTab)
    end

    function Window:_OnSearchUpdated(Query: string, MatchCount: number)
        if Query == "" then
            EmptySearchCard.Visible = false
            SearchBadgeLabel.Visible = false
            ClearSearchBtn.Button.Visible = false
            return
        end
        ClearSearchBtn.Button.Visible = true
        SearchBadgeLabel.Visible = true
        SearchBadgeLabel.Text = tostring(MatchCount)
        SearchBadgeLabel.TextColor3 = if MatchCount == 0 then Theme.Get("RedColor") else Theme.Get("AccentColor")
        EmptySearchCard.Visible = MatchCount == 0
        if MatchCount == 0 then
            EmptySearchSub.Text = string.format('No controls matched "%s".', Query)
        end
    end

    function Window:AddSidebarSection(SectionName: string, Options: { Collapsible: boolean?, Collapsed: boolean? }?)
        local _, Handle = EnsureSection(SectionName, Options)
        return Handle
    end

    function Window:AddTab(...: any)
        local Tab = TabModule.Create(Window, nil, "Standard", ...)
        Library.Tabs[Tab.Name] = Tab
        return Tab
    end
    function Window:AddKeyTab(...: any) return TabModule.Create(Window, nil, "Key", ...) end
    function Window:AddCustomTab(...: any) return TabModule.Create(Window, nil, "Custom", ...) end
    function Window:AddDialog(Idx: any, Info: { [string]: any }?) return Dialog.Create(Idx, Info) end

    function Window:SetPageStyle(Style: string)
        Window.PageStyle = Style or "Default"
        for _, Tab in Window._Tabs do
            if Tab.SetPageStyle then Tab:SetPageStyle(Window.PageStyle) end
        end
    end

    function Window:SetSize(NewSize: UDim2)
        if typeof(NewSize) == "UDim2" then
            Root.Size = NewSize
        end
    end
    function Window:ChangeTitle(Title: string) Config.Title = tostring(Title); BrandTitle.Text = Config.Title end
    function Window:FocusSearch() if not Config.DisableSearch then SetSearchExpanded(true) end end
    function Window:ClearSearch() SearchBox.Text = ""; SetSearchExpanded(false) end
    function Window:SetAlwaysOnTop(Enabled: boolean) Screen.SetAlwaysOnTop(Library.ScreenGui, Enabled == true) end
    function Window:SetSnapping(Enabled: boolean, Distance: number?, Margin: number?, AvoidCoreGui: boolean?)
        SnapConfig.Enabled = Enabled == true
        if Distance ~= nil then SnapConfig.Distance = math.max(0, Distance) end
        if Margin ~= nil then SnapConfig.Margin = math.max(0, Margin) end
        if AvoidCoreGui ~= nil then SnapConfig.AvoidCoreGui = AvoidCoreGui == true end
    end
    function Window:SetAnimations(Enabled: any)
        if typeof(Enabled) == "boolean" then Library.Animations.Enabled = Enabled
        elseif typeof(Enabled) == "table" then Library.Animations.Enabled = Enabled.Enabled ~= false end
    end

    function Window:Toggle(Value: boolean?)
        if Library.ActiveLoading and not Library.ActiveLoading.Destroyed and Value == true then return end
        local Next = if typeof(Value) == "boolean" then Value else not Library.Toggled
        Library.Toggled = Next

        if Next then
            Root.Visible = true
            if Library.Animations.Enabled then
                local TargetScale = Library.DPIScale
                WindowScale.Scale = TargetScale * 0.94
                Animator.Tween(WindowScale, { Scale = TargetScale }, "Spring")
            end
        else
            Popup.CloseAll()
            Tooltip.Hide()
            if Library.Animations.Enabled then
                Animator.Tween(WindowScale, { Scale = Library.DPIScale * 0.95 }, "Fast")
                task.delay(0.12, function() if not Library.Toggled then Root.Visible = false end end)
            else
                Root.Visible = false
            end
        end

        Theme.SyncBlur()
        if Library.UnlockMouseWhileOpen and Library.ModalElement then Library.ModalElement.Modal = Next end
        Cursor.SetEnabled(Next)
        if Window.FloatingToggle then Window.FloatingToggle:Sync() end
    end

    function Library:Toggle(Value: boolean?) return Window:Toggle(Value) end

    -- Wire Events
    SearchIconBtn.Button.Activated:Connect(function() SetSearchExpanded(not SearchOpen) end)
    Cleanup:Connect(SearchBox:GetPropertyChangedSignal("Text"), function()
        if Library.UpdateSearch then Library:UpdateSearch(SearchBox.Text) end
    end)
    Cleanup:Connect(SearchBox.FocusLost, function()
        if SearchBox.Text == "" then SetSearchExpanded(false) end
    end)
    AvatarBtn.Activated:Connect(function()
        QuickPop:Toggle()
    end)

    Drag.MakeDraggable(Root, TopBar, false, true, SnapConfig)
    Drag.MakeDraggable(Root, BrandHeader, false, true, SnapConfig)
    if Config.Resizable ~= false then
        local function OnWindowResized()
            if Window.ActiveTab and Window.ActiveTab.Resize then
                Window.ActiveTab:Resize()
            end
        end
        for _, H in ResizeHandles do
            local IsHover = false
            local IsDrag = false
            local function PaintBar()
                if H.Bar then
                    Animator.Tween(H.Bar, {
                        BackgroundTransparency = if IsDrag then 0.08 elseif IsHover then 0.38 else 1,
                    }, "Fast")
                end
            end
            H.Btn.MouseEnter:Connect(function() IsHover = true; PaintBar() end)
            H.Btn.MouseLeave:Connect(function() IsHover = false; PaintBar() end)
            Drag.MakeResizable(Root, H.Btn, OnWindowResized, H.Mode, function(Active)
                IsDrag = Active
                PaintBar()
            end)
        end
    end

    Cleanup:Connect(UserInputService.InputBegan, function(InputObj: InputObject)
        if Library.Unloaded then return end
        if InputObj.KeyCode == Enum.KeyCode.Escape then
            local Focused = UserInputService:GetFocusedTextBox()
            if Focused then Focused:ReleaseFocus(); return end
            if Library.ActiveDialog and Library.ActiveDialog.OutsideClickDismiss ~= false then Library.ActiveDialog:Dismiss(); return end
            if Popup.Current() then Popup.Current():Close(); return end
            if Library.Searching then Window:ClearSearch(); return end
            return
        end
        if UserInputService:GetFocusedTextBox() or Library.IsPicking then return end

        local Ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
        if Library.Toggled and Ctrl and not Config.DisableSearch and InputObj.KeyCode == Enum.KeyCode.K then
            Window:FocusSearch()
            return
        end

        if typeof(Library.ToggleKeybind) == "EnumItem" and InputObj.KeyCode == Library.ToggleKeybind then
            Window:Toggle()
        end
    end)

    -- Floating Circular Toggle Orb
    local WantFloating = if Config.ShowFloatingToggle ~= nil then Config.ShowFloatingToggle == true else true
    Window.FloatingToggle = MobileToggle.Create(Window, {
        Side = Config.FloatingToggleSide,
        Icon = Config.FloatingToggleIcon or Config.Icon or "orbit",
        EdgeSnap = Config.FloatingToggleEdgeSnap ~= false,
        Visible = WantFloating,
    })
    Cleanup:Give(Window.FloatingToggle)

    function Window:SetFloatingToggleVisible(Visible: boolean)
        if Window.FloatingToggle then Window.FloatingToggle:SetVisible(Visible == true) end
    end
    function Library:SetFloatingToggleVisible(Visible: boolean)
        Window:SetFloatingToggleVisible(Visible)
    end

    Window:SetAlwaysOnTop(Config.AlwaysOnTop)
    SettingsTab.Attach(Window)
    Library.Window = Window
    table.insert(Library.Windows, Window)

    -- Optional Top-Slide Blurred Loading Card
    if typeof(Config.Loading) == "table" and Config.Loading.Enabled then
        local LoadCfg = table.clone(Config.Loading)
        LoadCfg.OnComplete = function()
            if not Library.Unloaded and Config.AutoShow then
                Window:Toggle(true)
            end
        end
        task.defer(function()
            if Library.CreateLoading then
                Library:CreateLoading(LoadCfg)
            elseif Config.AutoShow then
                Window:Toggle(true)
            end
        end)
    elseif Config.AutoShow and not Library.ActiveLoading then
        task.defer(function()
            if not Library.Unloaded then Window:Toggle(true) end
        end)
    end

    return Window
end

return WindowModule
