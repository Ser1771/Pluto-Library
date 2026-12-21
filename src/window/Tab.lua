--[[
    window/Tab
    Pluto Library v2.0 Grouped Sidebar Tabs + Horizontal Page/Category Strip + 1/2/3-Col Layout:
      - Primary Tabs mount in Sidebar sections with icon, label, active indicator & badge pill
      - Horizontal Page Strip (Pages = true / SubTabs = true) with depth shadow,
        gradient active sweep, module counter & Default/IconOnly/TextOnly styles
      - Supports 1/2/3-column Groupboxes AND 3-column Masonry Module Grid (AddModule)
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Groupbox = require("containers/Groupbox")
local Tabbox = require("containers/Tabbox")
local ModuleCard = require("containers/ModuleCard")
local BaseContainer = require("containers/BaseContainer")

local New = Create.New

local TabModule = {}

local SideMap = { left = 1, right = 2 }

local function ParseTabArgs(...: any): { [string]: any }
    local First = select(1, ...)
    if select("#", ...) == 1 and typeof(First) == "table" then
        return {
            Name = First.Name or "Tab",
            Icon = First.Icon,
            Section = First.Section,
            Badge = First.Badge,
            AutoBadge = First.AutoBadge == true,
            ModuleCount = First.ModuleCount,
            Description = First.Description,
            Tooltip = First.Tooltip,
            Order = First.Order,
            SubTabs = (First.SubTabs == true) or (First.Pages == true),
        }
    end
    local Third = select(3, ...)
    if typeof(Third) == "table" then
        return {
            Name = First or "Tab",
            Icon = select(2, ...) or Third.Icon,
            Section = Third.Section,
            Badge = Third.Badge,
            AutoBadge = Third.AutoBadge == true,
            ModuleCount = Third.ModuleCount,
            Description = Third.Description,
            Tooltip = Third.Tooltip,
            Order = Third.Order or select(4, ...),
            SubTabs = (Third.SubTabs == true) or (Third.Pages == true),
        }
    end
    return {
        Name = First or "Tab",
        Icon = select(2, ...),
        Description = Third,
        Order = select(4, ...),
        SubTabs = false,
    }
end

function TabModule.Create(Window: any, ParentTab: any?, Mode: "Standard" | "Key" | "Custom", ...: any)
    local Config = ParseTabArgs(...)
    local Cleanup = Maid.new()

    if Mode == "Key" and not Config.Icon then Config.Icon = "key" end
    local IsSub = ParentTab ~= nil
    if not tonumber(Config.Order) then
        Config.Order = if IsSub then (#ParentTab.SubTabs + 1) else (#Window._Tabs + 1)
    end

    local HasSubTabs = Mode == "Standard" and Config.SubTabs == true and not IsSub

    local NavBtn: TextButton
    local NavIcon: ImageLabel?
    local NavLabel: TextLabel?
    local ActiveBar: Frame?
    local BadgeLbl: TextLabel?
    local PageGrad: UIGradient?

    if IsSub then
        -- Horizontal Page / Category Card inside ParentTab's Page Strip
        local CardSlot = New("Frame", {
            Name = "PageSlot_" .. tostring(Config.Name),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 44),
            LayoutOrder = Config.Order or 0,
            ZIndex = 6,
            Parent = ParentTab._PageStripList,
        })

        NavBtn = New("TextButton", {
            Name = "PageCard_" .. tostring(Config.Name),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromOffset(0, 38),
            Position = UDim2.fromOffset(0, 3),
            ClipsDescendants = true,
            ZIndex = 7,
            Parent = CardSlot,
        })
        Create.Corner(NavBtn, 9)
        Create.Padding(NavBtn, 0, 14, 0, 12)
        Primitives.Shadow(if Primitives.HasNativeUIShadow then NavBtn else CardSlot, 16, 0.56)
        Primitives.Bevel(NavBtn, 0.88)

        PageGrad = New("UIGradient", {
            Rotation = 0,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 230, 240)),
            }),
            Enabled = false,
            Parent = NavBtn,
        })

        local Row = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(0, 1),
            ZIndex = 8,
            Parent = NavBtn,
        })
        Create.List(Row, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

        if Config.Icon then
            NavIcon = Icons.Create(Config.Icon, {
                Size = UDim2.fromOffset(15, 15),
                ImageColor3 = "MutedColor",
                LayoutOrder = 0,
                ZIndex = 8,
                Parent = Row,
            })
        end

        NavLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = Config.Name,
            FontFace = "FontSemi",
            TextColor3 = "MutedColor",
            TextSize = 12,
            LayoutOrder = 1,
            ZIndex = 8,
            Parent = Row,
        })

        if Config.ModuleCount ~= nil then
            BadgeLbl = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "MainColor",
                Size = UDim2.fromOffset(0, 18),
                Text = tostring(Config.ModuleCount),
                FontFace = "FontBold",
                TextColor3 = "MutedColor",
                TextSize = 10,
                LayoutOrder = 2,
                ZIndex = 8,
                Parent = Row,
            })
            Create.Corner(BadgeLbl :: TextLabel, 5)
            Create.Padding(BadgeLbl :: TextLabel, 0, 6, 0, 6)
        end

        ActiveBar = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, 0),
            Size = UDim2.new(0.65, 0, 0, 2),
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            ZIndex = 9,
            Parent = NavBtn,
        })
        Create.Corner(ActiveBar :: Frame, "full")
    else
        -- Grouped Sidebar Navigation Button
        local SectionHost = Window._EnsureSection(Config.Section)
        NavBtn = New("TextButton", {
            Name = "SideTab_" .. tostring(Config.Name),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 34),
            LayoutOrder = Config.Order or 0,
            ZIndex = 6,
            Parent = SectionHost,
        })
        Create.Corner(NavBtn, 8)
        Create.Padding(NavBtn, 0, 8, 0, 10)

        ActiveBar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, -10, 0.5, 0),
            Size = UDim2.fromOffset(3, 18),
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            ZIndex = 8,
            Parent = NavBtn,
        })
        Create.Corner(ActiveBar :: Frame, "full")

        local Row = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 7,
            Parent = NavBtn,
        })
        Create.List(Row, Enum.FillDirection.Horizontal, 9, { VerticalAlignment = Enum.VerticalAlignment.Center })

        NavIcon = Icons.Create(Config.Icon or "circle", {
            Size = UDim2.fromOffset(15, 15),
            ImageColor3 = "MutedColor",
            LayoutOrder = 0,
            ZIndex = 7,
            Parent = Row,
        })

        NavLabel = New("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            Text = Config.Name,
            FontFace = "FontMedium",
            TextColor3 = "MutedColor",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = 7,
            Parent = Row,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = NavLabel })

        if Config.Badge ~= nil or Config.AutoBadge then
            BadgeLbl = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "AccentDim",
                Size = UDim2.fromOffset(0, 18),
                Text = tostring(Config.Badge or 0),
                FontFace = "FontBold",
                TextColor3 = "AccentColor",
                TextSize = 10,
                LayoutOrder = 2,
                ZIndex = 7,
                Parent = Row,
            })
            Create.Corner(BadgeLbl :: TextLabel, 5)
            Create.Padding(BadgeLbl :: TextLabel, 0, 6, 0, 6)
        end
    end

    -- Content Page
    local PageParent = if IsSub then ParentTab._SubPageHost else Window._PageHost
    local Page = New("Frame", {
        Name = "Page_" .. tostring(Config.Name),
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 3,
        Parent = PageParent,
    })

    local PageStripList: ScrollingFrame? = nil
    local SubPageHost: Frame? = nil
    local ColumnsFrame: Frame? = nil
    local Cols: { ScrollingFrame } = {}
    local ActiveColCount = 2
    local KeyScroll: ScrollingFrame? = nil

    if HasSubTabs then
        local StripHolder = New("Frame", {
            Name = "PageStrip",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 50),
            ZIndex = 6,
            Parent = Page,
        })
        Create.Padding(StripHolder, 0, 14, 0, 16)

        PageStripList = New("ScrollingFrame", {
            Name = "PageStripScroll",
            Size = UDim2.fromScale(1, 1),
            ScrollingDirection = Enum.ScrollingDirection.X,
            AutomaticCanvasSize = Enum.AutomaticSize.X,
            ScrollBarThickness = 0,
            ZIndex = 6,
            Parent = StripHolder,
        })
        Create.List(PageStripList :: ScrollingFrame, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

        SubPageHost = New("Frame", {
            Name = "SubPageHost",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 54),
            Size = UDim2.new(1, 0, 1, -54),
            ClipsDescendants = true,
            ZIndex = 3,
            Parent = Page,
        })
    elseif Mode == "Standard" then
        ColumnsFrame = New("Frame", {
            Name = "Columns",
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 3,
            Parent = Page,
        })
        Create.Padding(ColumnsFrame :: Frame, 4, 14, 14, 16)
        Create.List(ColumnsFrame :: Frame, Enum.FillDirection.Horizontal, 12)

        for i = 1, 3 do
            local Col = New("ScrollingFrame", {
                Name = "Col" .. tostring(i),
                Size = UDim2.fromScale(1, 1),
                ScrollBarThickness = 0,
                Visible = i <= 2,
                LayoutOrder = i,
                ZIndex = 3,
                Parent = ColumnsFrame,
            })
            New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Col })
            Create.Padding(Col, 2, 2, 12, 2)
            Create.List(Col, Enum.FillDirection.Vertical, 12)
            Cols[i] = Col
        end
    elseif Mode == "Key" then
        KeyScroll = New("ScrollingFrame", { Size = UDim2.fromScale(1, 1), ScrollBarThickness = 0, ZIndex = 3, Parent = Page })
        Create.Padding(KeyScroll :: ScrollingFrame, 24, 36, 24, 36)
        Create.List(KeyScroll :: ScrollingFrame, Enum.FillDirection.Vertical, 10, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
    end

    local Tab = {
        Name = Config.Name,
        Description = Config.Description,
        Icon = Config.Icon,
        Tooltip = Config.Tooltip,
        Window = Window,
        NavBtn = NavBtn,
        ParentTab = ParentTab,
        IsSubTab = IsSub,
        HasSubTabs = HasSubTabs,
        IsKeyTab = Mode == "Key",
        Mode = Mode,
        Page = Page,
        Container = KeyScroll or Page,
        _PageStripList = PageStripList,
        _SubPageHost = SubPageHost,
        Groupboxes = {},
        Tabboxes = {},
        Modules = {},
        Elements = {},
        DependencyBoxes = {},
        SubTabs = {},
        ActiveSubTab = nil,
        AutoBadge = Config.AutoBadge == true,
        Visible = true,
        Destroyed = false,
        Maid = Cleanup,
    }

    local Hovered = false

    local function IsActive(): boolean
        if IsSub then return ParentTab.ActiveSubTab == Tab end
        return Window.ActiveTab == Tab
    end

    local function PaintNav()
        if Tab.Destroyed or Library.Unloaded then return end
        local Active = IsActive()
        if IsSub then
            Animator.Tween(NavBtn, {
                Position = UDim2.fromOffset(0, if Active or Hovered then 0 else 3),
                BackgroundColor3 = if Active then Theme.Get("AccentDim") else Theme.Get("PanelColor"),
                BackgroundTransparency = if Active then 0.08 elseif Hovered then 0.04 else Theme.Get("PanelTransparency"),
            }, "Bounce")
            if PageGrad then PageGrad.Enabled = Active end
            if NavIcon then
                Animator.Tween(NavIcon, { ImageColor3 = if Active then Theme.Get("AccentColor") elseif Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
            end
            if NavLabel then
                Animator.Tween(NavLabel, { TextColor3 = if Active or Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
            end
            if ActiveBar then
                Animator.Tween(ActiveBar, { BackgroundTransparency = if Active then 0 else 1 }, "Fast")
            end
        else
            Animator.Tween(NavBtn, {
                BackgroundColor3 = if Active then Theme.Get("AccentDim") else Theme.Get("MainColor"),
                BackgroundTransparency = if Active then 0.25 elseif Hovered then 0.55 else 1,
            }, "Fast")
            if NavIcon then
                Animator.Tween(NavIcon, { ImageColor3 = if Active then Theme.Get("AccentColor") elseif Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
            end
            if NavLabel then
                Animator.Tween(NavLabel, { TextColor3 = if Active or Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
            end
            if ActiveBar then
                Animator.Tween(ActiveBar, { BackgroundTransparency = if Active then 0 else 1 }, "Fast")
            end
        end
    end

    function Tab:UpdateBadge()
        if not BadgeLbl or not Tab.AutoBadge then return end
        local Total = #Tab.Modules
        for _, Sub in Tab.SubTabs do
            Total += #Sub.Modules
        end
        BadgeLbl.Text = tostring(Total)
    end

    function Tab:SetPageStyle(Style: string)
        if IsSub then
            if NavIcon then NavIcon.Visible = Style ~= "TextOnly" end
            if NavLabel then NavLabel.Visible = Style ~= "IconOnly" end
            return
        end
        for _, Sub in Tab.SubTabs do
            Sub:SetPageStyle(Style)
        end
    end

    function Tab:RefreshSides()
        if not ColumnsFrame then return end
        local Used = { false, false, false }
        for _, Box in Tab.Groupboxes do
            if Box.Visible ~= false and Box._ColIndex then Used[Box._ColIndex] = true end
        end
        for _, Box in Tab.Tabboxes do
            if Box.Visible ~= false and Box._ColIndex then Used[Box._ColIndex] = true end
        end
        for _, Mod in Tab.Modules do
            if Mod.Visible ~= false and Mod._ColIndex then Used[Mod._ColIndex] = true end
        end
        local Count = if Used[3] then 3 elseif Used[2] then 2 else 1
        ActiveColCount = Count
        for i = 1, 3 do
            Cols[i].Visible = i <= Count
        end
    end

    function Tab:Resize()
        for _, Box in Tab.Groupboxes do
            if not Box.Destroyed and Box.Resize then Box:Resize() end
        end
        for _, Mod in Tab.Modules do
            if not Mod.Destroyed and Mod.Resize then Mod:Resize() end
        end
    end

    local function ResolveCol(SideOrCol: any): (ScrollingFrame, number)
        local Idx = 1
        if typeof(SideOrCol) == "number" then
            Idx = math.clamp(math.floor(SideOrCol), 1, 3)
        elseif typeof(SideOrCol) == "string" then
            Idx = SideMap[string.lower(SideOrCol)] or 1
        end
        if Idx > ActiveColCount then
            ActiveColCount = Idx
            for i = 1, 3 do Cols[i].Visible = i <= ActiveColCount end
        end
        return Cols[Idx], Idx
    end

    function Tab:AddGroupbox(Info: { [string]: any }?)
        assert(Mode == "Standard" and not HasSubTabs, "AddGroupbox requires a Standard Tab or Page")
        local Params = Info or {}
        local Col, ColIdx = ResolveCol(Params.Column or Params.Side or 1)
        local Box = Groupbox.Create(Tab, Col, Params)
        Box._ColIndex = ColIdx
        Tab.Groupboxes[Box.Name] = Box
        Tab:RefreshSides()
        return Box
    end

    function Tab:AddLeftGroupbox(Name: string, IconName: any?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?)
        return Tab:AddGroupbox({ Side = 1, Name = Name, IconName = IconName, Visible = Visible, Collapsed = Collapsed, DisableCollapsing = DisableCollapsing })
    end
    function Tab:AddRightGroupbox(Name: string, IconName: any?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?)
        return Tab:AddGroupbox({ Side = 2, Name = Name, IconName = IconName, Visible = Visible, Collapsed = Collapsed, DisableCollapsing = DisableCollapsing })
    end

    function Tab:AddTabbox(Info: { [string]: any }?)
        assert(Mode == "Standard" and not HasSubTabs, "AddTabbox requires a Standard Tab or Page")
        local Params = Info or {}
        local Col, ColIdx = ResolveCol(Params.Column or Params.Side or 1)
        local Box = Tabbox.Create(Tab, Col, Params)
        Box._ColIndex = ColIdx
        Tab.Tabboxes[Box.Name] = Box
        Tab:RefreshSides()
        return Box
    end
    function Tab:AddLeftTabbox(Name: string?) return Tab:AddTabbox({ Side = 1, Name = Name }) end
    function Tab:AddRightTabbox(Name: string?) return Tab:AddTabbox({ Side = 2, Name = Name }) end

    -- 3-Column Expandable Masonry Module Card
    function Tab:AddModule(Idx: any, Info: { [string]: any }?)
        assert(Mode == "Standard" and not HasSubTabs, "AddModule requires a Standard Tab or Page")
        local Params = if typeof(Info) == "table" then Info else {}
        local DefaultCol = ((#Tab.Modules) % 3) + 1
        local Col, ColIdx = ResolveCol(Params.Column or DefaultCol)
        local Mod = ModuleCard.Create(Tab, Col, Idx, Params)
        Mod._ColIndex = ColIdx
        Tab:RefreshSides()
        if ParentTab and ParentTab.UpdateBadge then ParentTab:UpdateBadge() end
        return Mod
    end

    -- Page / Category / SubTab aliases
    function Tab:AddSubTab(...: any)
        assert(HasSubTabs, "Tab was not created with Pages = true or SubTabs = true")
        local Sub = TabModule.Create(Window, Tab, "Standard", ...)
        Sub:SetPageStyle(Window.PageStyle or "Default")
        if #Tab.SubTabs == 1 then
            Sub:Show(true)
        end
        return Sub
    end
    Tab.AddPage = Tab.AddSubTab
    Tab.AddCategory = Tab.AddSubTab

    function Tab:Show(SkipParent: boolean?)
        if Tab.Destroyed then return end
        if IsSub then
            if ParentTab.ActiveSubTab == Tab then
                if not SkipParent and Window.ActiveTab ~= ParentTab then ParentTab:Show() end
                return
            end
            local Prev = ParentTab.ActiveSubTab
            ParentTab.ActiveSubTab = Tab
            if Prev then Prev:Hide() end
            Page.Visible = true
            PaintNav()
            Window:UpdateBreadcrumb(ParentTab, Tab)
            task.defer(function() if not Tab.Destroyed then Tab:Resize() end end)
            if not SkipParent and Window.ActiveTab ~= ParentTab then ParentTab:Show() end
            return
        end

        if Window.ActiveTab == Tab then return end
        local Prev = Window.ActiveTab
        Window.ActiveTab = Tab
        if Prev then Prev:Hide() end
        Page.Visible = true
        if Library.Animations.Enabled then
            Page.Position = UDim2.fromOffset(0, 6)
            Animator.Tween(Page, { Position = UDim2.fromOffset(0, 0) }, "Fast")
        end
        PaintNav()
        task.defer(function()
            if not Tab.Destroyed then
                Tab:Resize()
                if Tab.ActiveSubTab and not Tab.ActiveSubTab.Destroyed then Tab.ActiveSubTab:Resize() end
            end
        end)
        Window:_OnTabActivated(Tab)
    end
    Tab.Select = Tab.Show

    function Tab:Hide()
        Page.Visible = false
        PaintNav()
    end

    function Tab:SetVisible(V: boolean) NavBtn.Visible = V == true end
    function Tab:SetOrder(O: number) NavBtn.LayoutOrder = O end
    function Tab:Destroy()
        if Tab.Destroyed then return end
        Tab.Destroyed = true
        Cleanup:Clean()
        NavBtn:Destroy()
        Page:Destroy()
    end

    if Mode == "Key" then setmetatable(Tab, BaseContainer.Meta) end

    Input.Track(NavBtn, {
        Hover = function(V) Hovered = V; PaintNav() end,
        Click = function() Tab:Show() end,
    }, Cleanup)
    Cleanup:Give(Theme.OnUpdate(PaintNav))
    PaintNav()

    if IsSub then
        table.insert(ParentTab.SubTabs, Tab)
    else
        table.insert(Window._Tabs, Tab)
        if #Window._Tabs == 1 then Tab:Show() end
    end

    return Tab
end

return TabModule
