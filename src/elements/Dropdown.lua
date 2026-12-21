--[[
    elements/Dropdown
    Pluto Library v2.1 — Clean Sticky Dropdown & Blurred Icon Grid Modal:
      - Sticky RenderStepped anchor tracking (auto-flips above trigger near bottom edge)
      - Zero virtual-pool glitches: crisp UIListLayout rows with smooth hover & accent bar
      - Full Icon value support ({ Icon, Value, Display }), Searchable filter, Multi-select
        (All / Clear / count), SpecialType ("Player" / "Team"), Dividers & DisabledValues
      - Built-in Expand button + :OpenModal() launching a blurred responsive Icon Grid Modal
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Addons = require("elements/Addons")

local New = Create.New
local RunService = Services.RunService
local UserInputService = Services.UserInputService

local Dropdown = {}

local function IsDivider(Value: any): boolean
    return typeof(Value) == "table" and Value.DropdownDivider == true
end

function Library:DropdownDivider(Title: string?)
    return { DropdownDivider = true, Title = Title }
end

local DefaultInfo = {
    Text = nil,
    Description = nil,
    Placeholder = "Select...",
    Values = {},
    Default = nil,
    Multi = false,
    Searchable = false,
    Expandable = true,
    AllowNull = false,
    SpecialType = nil,
    ExcludeLocalPlayer = false,
    DisabledValues = {},
    ValueImages = nil,
    EnablePlayerImages = true,
    FormatValue = nil,
    MaxVisible = 6,
    Disabled = false,
    Visible = true,
    Tooltip = nil,
    DisabledTooltip = nil,
    Callback = function() end,
}

function Dropdown.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    -- Normalize Pluto icon-value entries: { Icon = "...", Value = "...", Display = "..." }
    local ValueDisplayMap: { [any]: string } = {}
    local ValueIconMap: { [any]: any } = if typeof(Config.ValueImages) == "table" then table.clone(Config.ValueImages) else {}

    local function NormalizeValues(RawValues: any): { any }
        if typeof(RawValues) ~= "table" then return {} end
        if not Util.IsArray(RawValues) then
            local Out = {}
            for K, V in RawValues do
                table.insert(Out, K)
                ValueDisplayMap[K] = tostring(V)
            end
            table.sort(Out, function(A, B) return tostring(A) < tostring(B) end)
            return Out
        end
        local Out = {}
        for _, Item in RawValues do
            if IsDivider(Item) then
                table.insert(Out, Item)
            elseif typeof(Item) == "table" and Item.Value ~= nil then
                local Val = Item.Value
                table.insert(Out, Val)
                if Item.Display ~= nil then ValueDisplayMap[Val] = tostring(Item.Display) end
                if Item.Icon ~= nil then ValueIconMap[Val] = Item.Icon end
            else
                table.insert(Out, Item)
            end
        end
        return Out
    end

    if Config.SpecialType == "Player" then
        Config.Values = Util.GetPlayers(Config.ExcludeLocalPlayer)
        Config.AllowNull = true
    elseif Config.SpecialType == "Team" then
        Config.Values = Util.GetTeams()
        Config.AllowNull = true
    else
        Config.Values = NormalizeValues(Config.Values)
    end

    local HasTitle = typeof(Config.Text) == "string" and Config.Text ~= ""
    local HasDesc = typeof(Config.Description) == "string" and Config.Description ~= ""

    local Holder = New("Frame", {
        Name = "Dropdown_" .. tostring(Idx),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = Config.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.List(Holder, Enum.FillDirection.Vertical, 4)

    local Label = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Config.Text or "",
        FontFace = "FontMedium",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = HasTitle,
        LayoutOrder = 0,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local DescLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Config.Description or "",
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = HasDesc,
        LayoutOrder = 1,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local FieldRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        LayoutOrder = 2,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })
    Create.List(FieldRow, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local Trigger = New("TextButton", {
        Name = "Trigger",
        Active = not Config.Disabled,
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = "ControlTransparency",
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = FieldRow.ZIndex + 1,
        Parent = FieldRow,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Trigger })
    Create.Corner(Trigger, Primitives.Radius.Control)
    Create.Padding(Trigger, 0, 10, 0, 10)
    local TriggerStroke = Create.Stroke(Trigger, "OutlineColor", "StrokeTransparency", 1)

    local DisplayIcon = Icons.Create(nil, {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        Visible = false,
        ZIndex = Trigger.ZIndex + 1,
        Parent = Trigger,
    })

    local DisplayLabel = New("TextLabel", {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, -20, 1, 0),
        Text = Config.Placeholder or "Select...",
        FontFace = "FontMedium",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = Trigger.ZIndex + 1,
        Parent = Trigger,
    })

    local Chevron = Icons.Create("chevron-down", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        ImageColor3 = "MutedColor",
        ZIndex = Trigger.ZIndex + 1,
        Parent = Trigger,
    })

    local AddonHost = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 24),
        LayoutOrder = 2,
        ZIndex = FieldRow.ZIndex + 1,
        Parent = FieldRow,
    })
    Create.List(AddonHost, Enum.FillDirection.Horizontal, 4, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local DisabledSet: { [any]: boolean } = {}
    for _, V in (Config.DisabledValues or {}) do DisabledSet[V] = true end

    local Obj = {
        Type = "Dropdown",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        TextLabel = Label,
        AddonHost = AddonHost,
        Text = Config.Text or tostring(Idx),
        Description = Config.Description,
        Placeholder = Config.Placeholder or "Select...",
        Values = Config.Values,
        Multi = Config.Multi == true,
        Searchable = Config.Searchable == true,
        Expandable = Config.Expandable ~= false,
        AllowNull = Config.AllowNull == true,
        SpecialType = Config.SpecialType,
        ExcludeLocalPlayer = Config.ExcludeLocalPlayer == true,
        EnablePlayerImages = Config.EnablePlayerImages ~= false,
        FormatValue = Config.FormatValue,
        Default = Config.Default,
        Value = if Config.Multi then {} else nil,
        Disabled = Config.Disabled == true,
        Visible = Config.Visible ~= false,
        Callback = Config.Callback,
        Changed = nil :: ((any) -> ())?,
        Addons = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    local function ResolveIcon(Val: any): any
        if ValueIconMap[Val] ~= nil then return ValueIconMap[Val] end
        if Obj.SpecialType == "Player" and Obj.EnablePlayerImages then
            local P = Services.Players:FindFirstChild(tostring(Val))
            if P and P:IsA("Player") then
                return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", P.UserId)
            end
        end
        return nil
    end

    local function FormatItem(Val: any): string
        if Obj.FormatValue then return tostring(Obj.FormatValue(Val)) end
        if ValueDisplayMap[Val] then return ValueDisplayMap[Val] end
        return tostring(Val)
    end

    local function ValueExists(Val: any): boolean
        for _, V in Obj.Values do
            if not IsDivider(V) and V == Val then return true end
        end
        return false
    end

    local function FireChanged()
        if Obj.Disabled then return end
        Util.SafeCall(Obj.Callback, Obj.Value)
        if Obj.Changed then Util.SafeCall(Obj.Changed, Obj.Value) end
        if Library.UpdateDependencyBoxes then Library:UpdateDependencyBoxes() end
    end

    function Obj:GetActiveValues(ReturnCount: boolean?): any
        if Obj.Multi then
            local Out = {}
            for K, Active in (Obj.Value or {}) do
                if Active then table.insert(Out, K) end
            end
            return if ReturnCount then #Out else Out
        end
        if ReturnCount then return if Obj.Value ~= nil then 1 else 0 end
        return if Obj.Value ~= nil then { Obj.Value } else {}
    end

    function Obj:Display()
        local Text = ""
        local FirstIcon: any = nil
        if Obj.Multi then
            local Parts = {}
            for _, Val in Obj.Values do
                if not IsDivider(Val) and Obj.Value[Val] then
                    if not FirstIcon then FirstIcon = ResolveIcon(Val) end
                    table.insert(Parts, FormatItem(Val))
                end
            end
            Text = table.concat(Parts, ", ")
        elseif Obj.Value ~= nil then
            FirstIcon = ResolveIcon(Obj.Value)
            Text = FormatItem(Obj.Value)
        end

        local IsEmpty = Text == ""
        DisplayLabel.Text = if IsEmpty then Obj.Placeholder else Text
        DisplayLabel.TextColor3 = if IsEmpty then Theme.Get("MutedColor") else Theme.Get("FontColor")
        if FirstIcon ~= nil then
            Icons.Apply(DisplayIcon, FirstIcon)
            DisplayIcon.Visible = true
            DisplayIcon.ImageColor3 = if Icons.IsImage(FirstIcon) then Color3.new(1, 1, 1) else Theme.Get("AccentColor")
            DisplayLabel.Position = UDim2.fromOffset(20, 0)
            DisplayLabel.Size = UDim2.new(1, -38, 1, 0)
        else
            DisplayIcon.Visible = false
            DisplayLabel.Position = UDim2.fromOffset(0, 0)
            DisplayLabel.Size = UDim2.new(1, -20, 1, 0)
        end
    end

    --// Sleek Floating Droplist (Sticky, Bouncy Pop-in, Ancestor-Safe) \\--
    local DropOpen = false
    local LastCloseAt = 0
    local DropMaid = Maid.new()
    local DropPanel: Frame? = nil
    local DropRowsHost: ScrollingFrame? = nil
    local DropSearchBox: TextBox? = nil
    local DropCountLbl: TextLabel? = nil
    local CurrentPanelH = 120
    local Hovered = false

    local function IsTriggerReallyVisible(): boolean
        if not Trigger or not Trigger.Parent then return false end
        local Cur: Instance? = Trigger
        while Cur do
            if Cur:IsA("GuiObject") and not Cur.Visible then
                return false
            end
            if Cur:IsA("ScreenGui") then
                return Cur.Enabled
            end
            Cur = Cur.Parent
        end
        return false
    end

    local function PaintTrigger()
        if Obj.Destroyed or Library.Unloaded then return end
        local Dis = Obj.Disabled
        TriggerStroke.Transparency = if Library.HoverOutline and (DropOpen or Hovered) and not Dis then 0.35 else 1
        Animator.Tween(Trigger, {
            BackgroundColor3 = if DropOpen and not Dis then Theme.Get("AccentDim") else Theme.Get("MainColor"),
        }, "Fast")
        Animator.Tween(Chevron, {
            Rotation = if DropOpen then 180 else 0,
            ImageColor3 = if DropOpen or Hovered then Theme.Get("AccentColor") else Theme.Get("MutedColor"),
        }, "Bounce")
    end

    local function CloseDrop()
        if not DropOpen then return end
        DropOpen = false
        LastCloseAt = os.clock()
        DropMaid:Clean()
        if DropPanel then
            DropPanel:Destroy()
            DropPanel = nil
            DropRowsHost = nil
            DropSearchBox = nil
            DropCountLbl = nil
        end
        PaintTrigger()
    end

    local function RebuildDropRows()
        if not DropRowsHost or not DropPanel then return end
        for _, C in DropRowsHost:GetChildren() do
            if C:IsA("GuiObject") then C:Destroy() end
        end

        local Query = if DropSearchBox then string.lower(Util.Trim(DropSearchBox.Text or "")) else ""
        local VisibleCount = 0
        local TotalItems = 0
        local AccentCol: Color3 = Theme.Get("AccentColor")
        local PanelCol: Color3 = Theme.Get("PanelColor")
        local SelectedBg = PanelCol:Lerp(AccentCol, 0.20)

        for i, Val in Obj.Values do
            if IsDivider(Val) then
                if Query == "" then
                    local Div = New("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 18),
                        Text = if Val.Title then string.upper(tostring(Val.Title)) else "───",
                        FontFace = "FontBold",
                        TextColor3 = "MutedColor",
                        TextTransparency = 0.35,
                        TextSize = 9,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = i,
                        ZIndex = DropRowsHost.ZIndex + 1,
                        Parent = DropRowsHost,
                    })
                    Create.Padding(Div, 2, 8, 0, 8)
                end
                continue
            end

            TotalItems += 1
            local LabelText = FormatItem(Val)
            if Query ~= "" and not string.find(string.lower(LabelText), Query, 1, true) then
                continue
            end

            VisibleCount += 1
            local IsDis = DisabledSet[Val] == true
            local Selected = if Obj.Multi then (Obj.Value[Val] == true) else (Obj.Value == Val)
            local ItemIcon = ResolveIcon(Val)

            local Row = New("TextButton", {
                Name = "Opt_" .. tostring(i),
                BackgroundColor3 = if Selected then SelectedBg else Theme.Get("MainColor"),
                BackgroundTransparency = if Selected then 0.08 else 1,
                Size = UDim2.new(1, 0, 0, 30),
                LayoutOrder = i,
                ZIndex = DropRowsHost.ZIndex + 1,
                Parent = DropRowsHost,
            })
            Create.Corner(Row, 7)
            Create.Padding(Row, 0, 10, 0, 10)

            -- Glowing left indicator pill on selected row
            local AccentBar = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, -5, 0.5, 0),
                Size = UDim2.fromOffset(3, 14),
                BackgroundColor3 = "AccentColor",
                Visible = Selected,
                ZIndex = Row.ZIndex + 1,
                Parent = Row,
            })
            Create.Corner(AccentBar, "full")

            local TextOffset = 4
            if ItemIcon ~= nil then
                Icons.Create(ItemIcon, {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 4, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    ImageColor3 = if Icons.IsImage(ItemIcon) then Color3.new(1, 1, 1) elseif Selected then "AccentColor" else "MutedColor",
                    ZIndex = Row.ZIndex + 1,
                    Parent = Row,
                })
                TextOffset = 24
            end

            New("TextLabel", {
                Position = UDim2.fromOffset(TextOffset, 0),
                Size = UDim2.new(1, -(TextOffset + 22), 1, 0),
                Text = LabelText,
                FontFace = if Selected then "FontSemi" else "FontMedium",
                TextColor3 = if Selected then "FontColor" else "MutedColor",
                TextTransparency = if IsDis then 0.6 else 0,
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = Row.ZIndex + 1,
                Parent = Row,
            })

            if Selected then
                Icons.Create("check", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(13, 13),
                    ImageColor3 = "AccentColor",
                    ZIndex = Row.ZIndex + 1,
                    Parent = Row,
                })
            end

            Row.MouseEnter:Connect(function()
                if not Selected and not IsDis then
                    Animator.Tween(Row, { BackgroundTransparency = 0.38 }, "Fast")
                end
            end)
            Row.MouseLeave:Connect(function()
                if not Selected then
                    Animator.Tween(Row, { BackgroundTransparency = 1 }, "Fast")
                end
            end)
            Row.MouseButton1Click:Connect(function()
                if IsDis or Obj.Destroyed then return end
                if Obj.Multi then
                    local Was = Obj.Value[Val] == true
                    if Was and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then return end
                    Obj.Value[Val] = if Was then nil else true
                    Obj:Display()
                    RebuildDropRows()
                    FireChanged()
                else
                    if Obj.Value == Val then
                        if not Obj.AllowNull then CloseDrop(); return end
                        Obj.Value = nil
                    else
                        Obj.Value = Val
                    end
                    Obj:Display()
                    FireChanged()
                    CloseDrop()
                end
            end)
        end

        if VisibleCount == 0 then
            New("TextLabel", {
                Size = UDim2.new(1, 0, 0, 30),
                Text = "No matching options",
                FontFace = "FontRegular",
                TextColor3 = "MutedColor",
                TextSize = 11,
                ZIndex = DropRowsHost.ZIndex + 1,
                Parent = DropRowsHost,
            })
        end

        if DropCountLbl then
            DropCountLbl.Text = tostring(Obj:GetActiveValues(true)) .. " / " .. tostring(TotalItems)
        end

        local MaxVis = Config.MaxVisible or 6
        local RowCount = math.max(1, VisibleCount)
        local ListH = math.clamp(RowCount * 33 + 6, 38, MaxVis * 33 + 6)
        local ExtraH = (if Obj.Searchable then 38 else 0) + (if (Obj.Multi or Obj.Expandable) then 34 else 0) + 12
        CurrentPanelH = ListH + ExtraH
        DropRowsHost.Size = UDim2.new(1, 0, 0, ListH)
        DropPanel.Size = UDim2.fromOffset(DropPanel.Size.X.Offset, CurrentPanelH)
    end

    local function OpenDrop()
        if Obj.Destroyed or Obj.Disabled then return end
        if DropOpen then CloseDrop(); return end
        if os.clock() - LastCloseAt < 0.08 then return end
        DropOpen = true
        PaintTrigger()

        local InitW = math.max(180, math.floor(Trigger.AbsoluteSize.X / math.max(0.5, Library.DPIScale)))
        local Panel = New("Frame", {
            Name = "PlutoDropList_" .. tostring(Idx),
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.03,
            Size = UDim2.fromOffset(InitW, 120),
            ClipsDescendants = false,
            ZIndex = 180,
            Parent = Library.Layers.Popups,
        })
        local PopScale = Screen.AddScale(Panel)
        Create.Corner(Panel, 10)
        Primitives.Shadow(Panel, 30, 0.36)
        Primitives.Bevel(Panel, 0.88)
        Theme.RegisterUIBlur(Panel)

        local Inner = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ClipsDescendants = true,
            ZIndex = 181,
            Parent = Panel,
        })
        Create.Corner(Inner, 10)
        Create.Padding(Inner, 6, 6, 6, 6)
        Create.List(Inner, Enum.FillDirection.Vertical, 5)
        DropPanel = Panel

        -- Sleek recessed search bar (only when Searchable = true)
        if Obj.Searchable then
            local SearchPill = New("Frame", {
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = 0.25,
                Size = UDim2.new(1, 0, 0, 30),
                LayoutOrder = 0,
                ZIndex = 182,
                Parent = Inner,
            })
            Create.Corner(SearchPill, 7)
            Create.Padding(SearchPill, 0, 8, 0, 9)
            Icons.Create("search", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(12, 12),
                ImageColor3 = "MutedColor",
                ZIndex = 183,
                Parent = SearchPill,
            })
            local SB = New("TextBox", {
                Position = UDim2.fromOffset(18, 0),
                Size = UDim2.new(1, -18, 1, 0),
                PlaceholderText = "Search...",
                FontFace = "FontRegular",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 183,
                Parent = SearchPill,
            })
            DropSearchBox = SB
            DropMaid:Give(SB:GetPropertyChangedSignal("Text"):Connect(RebuildDropRows))
        end

        -- Scrollable Rows Area
        local RowsHost = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Size = UDim2.new(1, 0, 0, 100),
            ScrollBarThickness = 0,
            LayoutOrder = 1,
            ZIndex = 182,
            Parent = Inner,
        })
        Create.Padding(RowsHost, 2, 2, 2, 2)
        Create.List(RowsHost, Enum.FillDirection.Vertical, 3)
        DropRowsHost = RowsHost

        -- Clean Bottom Footer (only when Multi or Expandable)
        if Obj.Multi or Obj.Expandable then
            local Footer = New("Frame", {
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = 0.45,
                Size = UDim2.new(1, 0, 0, 28),
                LayoutOrder = 2,
                ZIndex = 182,
                Parent = Inner,
            })
            Create.Corner(Footer, 7)
            Create.Padding(Footer, 0, 6, 0, 8)
            Create.List(Footer, Enum.FillDirection.Horizontal, 5, { VerticalAlignment = Enum.VerticalAlignment.Center })

            local Count = New("TextLabel", {
                Size = UDim2.new(1, 0, 1, 0),
                Text = "",
                FontFace = "FontSemi",
                TextColor3 = "MutedColor",
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 0,
                ZIndex = 183,
                Parent = Footer,
            })
            New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Count })
            DropCountLbl = Count

            if Obj.Multi then
                local function Mini(Cap: string, Order: number, Fn: () -> ())
                    local B = New("TextButton", {
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundColor3 = "MainColor",
                        Size = UDim2.fromOffset(0, 20),
                        Text = Cap,
                        FontFace = "FontSemi",
                        TextColor3 = "FontColor",
                        TextSize = 10,
                        LayoutOrder = Order,
                        ZIndex = 183,
                        Parent = Footer,
                    })
                    Create.Corner(B, 5)
                    Create.Padding(B, 0, 7, 0, 7)
                    DropMaid:Give(B.MouseButton1Click:Connect(Fn))
                end
                Mini("All", 1, function()
                    for _, V in Obj.Values do
                        if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true end
                    end
                    Obj:Display(); RebuildDropRows(); FireChanged()
                end)
                Mini("Clear", 2, function()
                    table.clear(Obj.Value)
                    if not Obj.AllowNull then
                        for _, V in Obj.Values do
                            if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true; break end
                        end
                    end
                    Obj:Display(); RebuildDropRows(); FireChanged()
                end)
            end

            if Obj.Expandable then
                local ExpBtn = Primitives.IconButton({
                    Icon = "maximize-2",
                    Size = 20,
                    IconSize = 11,
                    Filled = false,
                    LayoutOrder = 3,
                    ZIndex = 183,
                    Parent = Footer,
                    Callback = function()
                        CloseDrop()
                        Obj:OpenExtendModal()
                    end,
                })
                DropMaid:Give(ExpBtn)
            end
        end

        RebuildDropRows()

        -- Bouncy pop-in animation
        if Library.Animations.Enabled then
            local TargetS = Library.DPIScale
            PopScale.Scale = TargetS * 0.92
            Animator.Tween(PopScale, { Scale = TargetS }, "Bounce")
        end

        -- Sticky live position tracking (deterministic height + auto-flip + ancestor visibility guard)
        local function SyncPos()
            if not DropPanel or not IsTriggerReallyVisible() then
                CloseDrop()
                return
            end
            local VP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
            local Scale = math.max(0.5, Library.DPIScale)
            local Pos = Trigger.AbsolutePosition
            local Sz = Trigger.AbsoluteSize
            local PanelW = math.max(180, math.floor(Sz.X / Scale))
            local ScaledH = CurrentPanelH * Scale
            local BelowY = Pos.Y + Sz.Y + 6
            local AboveY = Pos.Y - ScaledH - 6
            local UseY = if (BelowY + ScaledH > VP.Y - 10 and AboveY > 10) then AboveY else BelowY
            DropPanel.Size = UDim2.fromOffset(PanelW, CurrentPanelH)
            DropPanel.Position = UDim2.fromOffset(math.clamp(Pos.X, 8, math.max(8, VP.X - PanelW * Scale - 8)), math.max(8, UseY))
        end
        SyncPos()
        DropMaid:Give(RunService.RenderStepped:Connect(SyncPos))

        -- Outside click dismissal
        DropMaid:Give(UserInputService.InputBegan:Connect(function(I: InputObject)
            if not DropOpen or not Input.IsClick(I) then return end
            local P = Vector2.new(I.Position.X, I.Position.Y)
            local function Inside(G: GuiObject?): boolean
                if not G then return false end
                local AP, AS = G.AbsolutePosition, G.AbsoluteSize
                return P.X >= AP.X and P.X <= AP.X + AS.X and P.Y >= AP.Y and P.Y <= AP.Y + AS.Y
            end
            if not Inside(DropPanel) and not Inside(Trigger) then
                CloseDrop()
            end
        end))
    end

    --// Blurred Responsive Icon Grid Modal \\--
    local ExtendBackdrop: TextButton? = nil

    function Obj:CloseExtendModal()
        if ExtendBackdrop then
            ExtendBackdrop:Destroy()
            ExtendBackdrop = nil
        end
    end

    function Obj:OpenExtendModal()
        if Obj.Destroyed or Obj.Disabled then return end
        Obj:CloseExtendModal()
        CloseDrop()

        local Backdrop = New("TextButton", {
            Name = "PlutoDropdownModal",
            AutoButtonColor = false,
            BackgroundColor3 = Color3.fromRGB(4, 5, 8),
            BackgroundTransparency = 0.42,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            ZIndex = 230,
            Parent = Library.Layers.Dialogs,
        })
        Create.Blur(Backdrop, { Enabled = true, Strength = "Medium", Transparency = 0 })
        ExtendBackdrop = Backdrop

        local Modal = New("Frame", {
            Name = "GridModal",
            Active = true,
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = "WindowTransparency",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(480, 400),
            ClipsDescendants = true,
            ZIndex = 231,
            Parent = Backdrop,
        })
        Screen.AddScale(Modal)
        Create.Corner(Modal, 12)
        Create.Stroke(Modal, "OutlineColor", 0.14, 1)
        Primitives.Shadow(Modal, 48, 0.42)

        local Header = New("Frame", {
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.new(1, 0, 0, 46),
            ZIndex = 232,
            Parent = Modal,
        })
        Create.Padding(Header, 0, 12, 0, 14)

        New("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0),
            Text = Obj.Text or tostring(Idx),
            FontFace = "FontBold",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 233,
            Parent = Header,
        })

        local CountBadge = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, -34, 0.5, 0),
            Size = UDim2.fromOffset(0, 20),
            BackgroundColor3 = "AccentDim",
            Text = "",
            FontFace = "FontBold",
            TextColor3 = "AccentColor",
            TextSize = 10,
            ZIndex = 233,
            Parent = Header,
        })
        Create.Corner(CountBadge, 5)
        Create.Padding(CountBadge, 0, 7, 0, 7)

        Primitives.IconButton({
            Icon = "x",
            Size = 24,
            IconSize = 13,
            Filled = true,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            ZIndex = 233,
            Parent = Header,
            Callback = function() Obj:CloseExtendModal() end,
        })

        -- Search & Action Toolbar
        local Bar = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 48),
            Size = UDim2.new(1, 0, 0, 40),
            ZIndex = 232,
            Parent = Modal,
        })
        Create.Padding(Bar, 6, 12, 6, 12)
        Create.List(Bar, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local SearchWrap = New("Frame", {
            BackgroundColor3 = "PanelColor",
            Size = UDim2.new(1, 0, 1, 0),
            LayoutOrder = 0,
            ZIndex = 233,
            Parent = Bar,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = SearchWrap })
        Create.Corner(SearchWrap, 7)
        Create.Stroke(SearchWrap, "OutlineColor", 0.3, 1)
        Create.Padding(SearchWrap, 0, 8, 0, 8)
        Icons.Create("search", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            ImageColor3 = "MutedColor",
            ZIndex = 234,
            Parent = SearchWrap,
        })
        local ModalSearch = New("TextBox", {
            Position = UDim2.fromOffset(18, 0),
            Size = UDim2.new(1, -18, 1, 0),
            PlaceholderText = "Search values...",
            FontFace = "FontRegular",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 234,
            Parent = SearchWrap,
        })

        local function MakeActionBtn(Cap: string, Order: number, OnClick: () -> ())
            local B = New("TextButton", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "MainColor",
                Size = UDim2.fromOffset(0, 26),
                Text = Cap,
                FontFace = "FontSemi",
                TextColor3 = "FontColor",
                TextSize = 11,
                LayoutOrder = Order,
                ZIndex = 233,
                Parent = Bar,
            })
            Create.Corner(B, 6)
            Create.Padding(B, 0, 10, 0, 10)
            B.MouseButton1Click:Connect(OnClick)
        end

        local GridScroll = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Position = UDim2.fromOffset(0, 90),
            Size = UDim2.new(1, 0, 1, -134),
            ScrollBarThickness = 0,
            ZIndex = 232,
            Parent = Modal,
        })
        Create.Padding(GridScroll, 4, 12, 8, 12)
        New("UIGridLayout", {
            CellSize = UDim2.fromOffset(142, 46),
            CellPadding = UDim2.fromOffset(8, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = GridScroll,
        })

        local function RefreshModal()
            for _, C in GridScroll:GetChildren() do
                if C:IsA("GuiObject") then C:Destroy() end
            end
            local Q = string.lower(Util.Trim(ModalSearch.Text or ""))
            local Total = 0
            for i, Val in Obj.Values do
                if IsDivider(Val) then continue end
                Total += 1
                local DisplayText = FormatItem(Val)
                if Q ~= "" and not string.find(string.lower(DisplayText), Q, 1, true) then continue end

                local IsDis = DisabledSet[Val] == true
                local Selected = if Obj.Multi then (Obj.Value[Val] == true) else (Obj.Value == Val)
                local IconName = ResolveIcon(Val)

                local Tile = New("TextButton", {
                    BackgroundColor3 = if Selected then "AccentDim" else "PanelColor",
                    BackgroundTransparency = if Selected then 0.1 else 0.15,
                    LayoutOrder = i,
                    ZIndex = 233,
                    Parent = GridScroll,
                })
                Create.Corner(Tile, 8)
                Create.Stroke(Tile, if Selected then "AccentColor" else "OutlineColor", if Selected then 0.25 else 0.35, 1)
                Create.Padding(Tile, 0, 8, 0, 10)
                Create.List(Tile, Enum.FillDirection.Horizontal, 7, { VerticalAlignment = Enum.VerticalAlignment.Center })

                if IconName then
                    Icons.Create(IconName, {
                        Size = UDim2.fromOffset(15, 15),
                        ImageColor3 = if Icons.IsImage(IconName) then Color3.new(1, 1, 1) elseif Selected then "AccentColor" else "MutedColor",
                        LayoutOrder = 0,
                        ZIndex = 234,
                        Parent = Tile,
                    })
                end

                local Lbl = New("TextLabel", {
                    Size = UDim2.new(1, 0, 1, 0),
                    Text = DisplayText,
                    FontFace = if Selected then "FontSemi" else "FontRegular",
                    TextColor3 = if Selected then "FontColor" else "MutedColor",
                    TextTransparency = if IsDis then 0.6 else 0,
                    TextSize = 11,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = 1,
                    ZIndex = 234,
                    Parent = Tile,
                })
                New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Lbl })

                if Selected then
                    Icons.Create("check", {
                        Size = UDim2.fromOffset(12, 12),
                        ImageColor3 = "AccentColor",
                        LayoutOrder = 2,
                        ZIndex = 234,
                        Parent = Tile,
                    })
                end

                Tile.MouseButton1Click:Connect(function()
                    if IsDis then return end
                    if Obj.Multi then
                        local Was = Obj.Value[Val] == true
                        if Was and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then return end
                        Obj.Value[Val] = if Was then nil else true
                    else
                        if Obj.Value == Val then
                            if not Obj.AllowNull then return end
                            Obj.Value = nil
                        else
                            Obj.Value = Val
                        end
                    end
                    Obj:Display(); FireChanged(); RefreshModal()
                end)
            end
            CountBadge.Text = tostring(Obj:GetActiveValues(true)) .. " / " .. tostring(Total)
        end

        if Obj.Multi then
            MakeActionBtn("All", 1, function()
                for _, V in Obj.Values do
                    if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true end
                end
                Obj:Display(); FireChanged(); RefreshModal()
            end)
            MakeActionBtn("Invert", 2, function()
                for _, V in Obj.Values do
                    if not IsDivider(V) and not DisabledSet[V] then
                        Obj.Value[V] = if Obj.Value[V] then nil else true
                    end
                end
                Obj:Display(); FireChanged(); RefreshModal()
            end)
        end
        MakeActionBtn("Clear", 3, function()
            if Obj.Multi then
                table.clear(Obj.Value)
                if not Obj.AllowNull then
                    for _, V in Obj.Values do
                        if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true; break end
                    end
                end
            elseif Obj.AllowNull then
                Obj.Value = nil
            end
            Obj:Display(); FireChanged(); RefreshModal()
        end)

        local Footer = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 42),
            ZIndex = 232,
            Parent = Modal,
        })
        Create.Padding(Footer, 7, 12, 7, 12)
        local DoneBtn = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = "AccentColor",
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(88, 28),
            Text = "Done",
            FontFace = "FontSemi",
            TextColor3 = "WhiteColor",
            TextSize = 12,
            ZIndex = 233,
            Parent = Footer,
        })
        Create.Corner(DoneBtn, 7)
        DoneBtn.MouseButton1Click:Connect(function() Obj:CloseExtendModal() end)
        Backdrop.MouseButton1Click:Connect(function() Obj:CloseExtendModal() end)
        ModalSearch:GetPropertyChangedSignal("Text"):Connect(RefreshModal)

        RefreshModal()
    end
    Obj.OpenModal = Obj.OpenExtendModal

    function Obj:SetValue(Value: any)
        if Obj.Multi then
            if typeof(Value) == "string" then
                Value = if Value == "" then {} else { [Value] = true }
            end
            local Next = {}
            for K, V in (Value or {}) do
                if typeof(V) == "boolean" then
                    if V and ValueExists(K) then Next[K] = true end
                elseif ValueExists(V) then
                    Next[V] = true
                end
            end
            Obj.Value = Next
        else
            if Value == nil then
                Obj.Value = nil
            elseif typeof(Value) == "number" and Obj.Values[Value] ~= nil and not IsDivider(Obj.Values[Value]) then
                Obj.Value = Obj.Values[Value]
            elseif ValueExists(Value) then
                Obj.Value = Value
            end
        end
        Obj:Display()
        if DropOpen then RebuildDropRows() end
        FireChanged()
    end

    function Obj:SetValues(NewValues: { any })
        table.clear(ValueDisplayMap)
        Obj.Values = NormalizeValues(NewValues)
        Obj:Display()
        if DropOpen then RebuildDropRows() end
    end

    function Obj:AddValues(MoreValues: { any })
        local Norm = NormalizeValues(MoreValues)
        for _, V in Norm do table.insert(Obj.Values, V) end
        Obj:Display()
        if DropOpen then RebuildDropRows() end
    end

    function Obj:SetDisabledValues(Values: { any })
        table.clear(DisabledSet)
        for _, V in (Values or {}) do DisabledSet[V] = true end
        if DropOpen then RebuildDropRows() end
    end

    function Obj:OnChanged(Callback: (any) -> ()) Obj.Changed = Callback end
    function Obj:SetDisabled(Disabled: boolean)
        Obj.Disabled = Disabled == true
        Trigger.Active = not Obj.Disabled
        if Obj.Disabled then CloseDrop(); Obj:CloseExtendModal() end
        PaintTrigger()
    end
    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Holder.Visible = Obj.Visible
        if not Obj.Visible then CloseDrop() end
        if Groupbox.Resize then Groupbox:Resize() end
    end
    function Obj:SetText(Text: string?)
        Obj.Text = Text or ""
        Label.Text = Obj.Text
        Label.Visible = Obj.Text ~= ""
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        CloseDrop()
        Obj:CloseExtendModal()
        Addons.DestroyAll(Obj)
        Cleanup:Clean()
        Holder:Destroy()
        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
        if Idx ~= nil then Library.Options[Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    -- Apply Default silently
    if Config.Default ~= nil then
        if Obj.Multi then
            if typeof(Config.Default) == "table" then
                for K, V in Config.Default do
                    if typeof(V) == "boolean" then
                        if V and ValueExists(K) then Obj.Value[K] = true end
                    elseif ValueExists(V) then
                        Obj.Value[V] = true
                    end
                end
            elseif ValueExists(Config.Default) then
                Obj.Value[Config.Default] = true
            end
        else
            if typeof(Config.Default) == "number" and Obj.Values[Config.Default] ~= nil and not IsDivider(Obj.Values[Config.Default]) then
                Obj.Value = Obj.Values[Config.Default]
            elseif ValueExists(Config.Default) then
                Obj.Value = Config.Default
            end
        end
    end

    -- Player / Team live sync
    if Obj.SpecialType == "Player" then
        local function SyncPlayers() Obj:SetValues(Util.GetPlayers(Obj.ExcludeLocalPlayer)) end
        Cleanup:Give(Services.Players.PlayerAdded:Connect(SyncPlayers))
        Cleanup:Give(Services.Players.PlayerRemoving:Connect(function() task.defer(SyncPlayers) end))
    elseif Obj.SpecialType == "Team" then
        local function SyncTeams() Obj:SetValues(Util.GetTeams()) end
        Cleanup:Give(Services.Teams.ChildAdded:Connect(SyncTeams))
        Cleanup:Give(Services.Teams.ChildRemoved:Connect(function() task.defer(SyncTeams) end))
    end

    Input.Track(Trigger, {
        Hover = function(H) Hovered = H; PaintTrigger() end,
        Click = function() OpenDrop() end,
    }, Cleanup)

    if Config.Tooltip or Config.DisabledTooltip then
        Cleanup:Give(Tooltip.Attach(Trigger, Config.Tooltip, Config.DisabledTooltip, function() return Obj.Disabled end))
    end
    Cleanup:Give(Theme.OnUpdate(function() Obj:Display(); PaintTrigger() end))

    setmetatable(Obj, Addons.Meta)
    Obj:Display()
    PaintTrigger()

    if Idx ~= nil then Library.Options[Idx] = Obj end
    table.insert(Groupbox.Elements, Obj)
    if Groupbox.Resize then Groupbox:Resize() end

    return Obj
end

return Dropdown
