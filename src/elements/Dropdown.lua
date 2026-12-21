--[[
    elements/Dropdown
    Frosted-glass single & multi-select dropdown with virtualized row pooling,
    fuzzy search, drag-to-select (multi), player/team live lists with avatars,
    value images, disabled options, dividers and Settings addon.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Popup = require("overlay/Popup")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Addons = require("elements/Addons")

local New = Create.New
local UserInputService = Services.UserInputService

local Dropdown = {}

local DefaultInfo = {
    Text = nil,
    Values = {},
    DisabledValues = {},
    ValueImages = {},
    Default = nil,
    Multi = false,
    AllowNull = false,
    Searchable = false,
    DragSelect = false,
    MaxVisibleDropdownItems = 8,
    Expandable = true,
    KeepDisabledValuePosition = false,
    AutoWidth = false,
    SpecialType = nil,
    ExcludeLocalPlayer = false,
    EnablePlayerImages = true,
    FormatValue = nil,
    FormatDisplayValue = nil,
    FormatListValue = nil,
    Callback = function() end,
    Changed = function() end,
    Disabled = false,
    Visible = true,
    Tooltip = nil,
    DisabledTooltip = nil,
}

local function IsDivider(Value: any): boolean
    return typeof(Value) == "table" and Value.DropdownDivider == true
end

function Library:DropdownDivider(Title: string?)
    return { DropdownDivider = true, Title = Title }
end

function Dropdown.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    -- Normalize Pluto icon-value entries: { Icon = "...", Value = "...", Display = "..." }
    local ValueDisplayMap: { [any]: string } = {}
    local function NormalizeValues(RawValues: any): any
        if typeof(RawValues) ~= "table" or not Util.IsArray(RawValues) then
            return RawValues
        end
        local Out = {}
        for _, Item in RawValues do
            if typeof(Item) == "table" and not Item.DropdownDivider and Item.Value ~= nil then
                local Val = Item.Value
                table.insert(Out, Val)
                if Item.Display ~= nil then
                    ValueDisplayMap[Val] = tostring(Item.Display)
                end
                if Item.Icon ~= nil then
                    Config.ValueImages = Config.ValueImages or {}
                    Config.ValueImages[Val] = Item.Icon
                end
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
    local Holder = New("Frame", {
        Name = "Dropdown_" .. tostring(Idx),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, if HasTitle then 50 else 30),
        Visible = Config.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })

    local Label = New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        Text = Config.Text or "",
        FontFace = "FontMedium",
        TextSize = 13,
        TextTransparency = 0.15,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = HasTitle,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local FieldRow = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 30),
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })
    Create.List(FieldRow, Enum.FillDirection.Horizontal, 6, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local Trigger = New("TextButton", {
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
    local TriggerStroke = Create.Stroke(Trigger)

    local DisplayIcon = Icons.Create(nil, {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(16, 16),
        Visible = false,
        ZIndex = Trigger.ZIndex + 1,
        Parent = Trigger,
    })
    Create.Corner(DisplayIcon, 4)

    local DisplayLabel = New("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0),
        Text = "---",
        FontFace = "FontRegular",
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = Trigger.ZIndex + 1,
        Parent = Trigger,
    })

    local SearchBox: TextBox?
    if Config.Searchable then
        SearchBox = New("TextBox", {
            BackgroundTransparency = 1,
            PlaceholderText = "Search...",
            Size = UDim2.new(1, -20, 1, 0),
            FontFace = "FontRegular",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = false,
            ZIndex = Trigger.ZIndex + 2,
            Parent = Trigger,
        })
    end

    local Chevron = Icons.Create("chevron-down", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(14, 14),
        ImageTransparency = 0.3,
        ZIndex = Trigger.ZIndex + 1,
        Parent = Trigger,
    })

    local Obj = {
        Type = "Dropdown",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        Label = Label,
        Container = Trigger,
        AddonHost = FieldRow,
        Text = Config.Text,
        Value = if Config.Multi then {} else nil,
        Values = Config.Values,
        DefaultValues = Config.Values,
        DisabledValues = Config.DisabledValues,
        ValueImages = Config.ValueImages,
        Multi = Config.Multi == true,
        AllowNull = Config.AllowNull == true,
        DragSelect = Config.Multi == true and not Library.IsMobile and Config.DragSelect == true,
        KeepDisabledValuePosition = Config.KeepDisabledValuePosition == true,
        AutoWidth = Config.AutoWidth == true,
        SpecialType = Config.SpecialType,
        ExcludeLocalPlayer = Config.ExcludeLocalPlayer == true,
        EnablePlayerImages = Config.EnablePlayerImages ~= false,
        FormatValue = Config.FormatValue,
        FormatDisplayValue = Config.FormatDisplayValue,
        FormatListValue = Config.FormatListValue,
        Disabled = Config.Disabled == true,
        Visible = Config.Visible ~= false,
        Tooltip = Config.Tooltip,
        DisabledTooltip = Config.DisabledTooltip,
        TooltipTable = nil,
        Callback = Config.Callback,
        Changed = Config.Changed,
        Addons = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    local ItemHeight = 28
    local MaxVisible = math.max(1, Config.MaxVisibleDropdownItems or 8)
    local Expanded = false
    local Expandable = Config.Expandable ~= false
    local ShowToolbar = Expandable or Obj.Multi
    local ToolbarH = if ShowToolbar then 28 else 0
    local Pool: { any } = {}
    local Entries: { any } = {}

    local function ActiveVisibleLimit(): number
        if not Expanded then
            return MaxVisible
        end
        local VP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
        local MaxByScreen = math.max(MaxVisible, math.floor((VP.Y * 0.62 / Library.DPIScale - ToolbarH - 12) / ItemHeight))
        return math.min(math.max(MaxVisible * 2, 16), MaxByScreen)
    end

    local function ResolveImage(Key: any, Raw: any): any
        if Obj.ValueImages then
            local Img = Obj.ValueImages[Key]
            if Img == nil and Raw ~= nil then
                Img = Obj.ValueImages[Raw]
            end
            if Img ~= nil then
                return Img
            end
        end
        if Obj.SpecialType == "Player" and Obj.EnablePlayerImages then
            local Player = Services.Players:FindFirstChild(tostring(Raw or Key))
            if Player and Player:IsA("Player") then
                return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", Player.UserId)
            end
        end
        return nil
    end

    local MenuPopup: any
    local Hovered = false

    local function PaintTrigger()
        if Obj.Destroyed or Library.Unloaded then
            return
        end
        local Open = MenuPopup and MenuPopup.Active
        local Disabled = Obj.Disabled
        local BaseT: number = Theme.Get("ControlTransparency")
        Label.TextTransparency = if Disabled then 0.65 else 0.15
        DisplayLabel.TextTransparency = if Disabled then 0.65 elseif Open and SearchBox then 1 else 0
        Animator.Tween(Trigger, {
            BackgroundTransparency = if Disabled then 0.72 elseif Open or Hovered then math.max(BaseT - 0.18, 0) else BaseT,
        }, "Fast")
        Animator.Tween(TriggerStroke, {
            Color = if Open and not Disabled then Theme.Get("AccentColor") else Theme.Get("OutlineColor"),
            Transparency = if Disabled then 0.75 elseif Open then 0.15 else Theme.Get("StrokeTransparency"),
        }, "Fast")
        Animator.Tween(Chevron, {
            Rotation = if Open then 180 else 0,
            ImageTransparency = if Disabled then 0.65 elseif Open or Hovered then 0 else 0.3,
        }, "Fast")
    end

    local function GetListWidth(): number
        local Width = math.max(150, Trigger.AbsoluteSize.X / Library.DPIScale)
        if not Obj.AutoWidth and not Expanded then
            return Width
        end
        local Font: Font = Theme.Get("Font")
        for _, Entry in Entries do
            if not Entry.IsDivider then
                local Bounds = Util.TextBounds(Entry.Formatted, Font, 12)
                Width = math.max(Width, math.ceil(Bounds.X) + (if Entry.Image then 64 else 44))
            end
        end
        if Expanded then
            Width = math.max(Width, math.floor(Trigger.AbsoluteSize.X / Library.DPIScale) + 80)
        end
        return math.min(Width, 460)
    end

    MenuPopup = Popup.Create({
        Anchor = Trigger,
        Size = function()
            local Limit = ActiveVisibleLimit()
            local ListH = math.clamp(#Entries * ItemHeight + 8, ItemHeight + 8, Limit * ItemHeight + 8)
            return UDim2.fromOffset(GetListWidth(), ListH + ToolbarH)
        end,
        Placement = "bottom",
        Scrollable = false,
        Radius = Primitives.Radius.Card,
        OnToggle = function(Active)
            if SearchBox then
                SearchBox.Visible = Active
                if Active then
                    SearchBox.Text = ""
                    task.defer(function()
                        if SearchBox and SearchBox.Visible then
                            SearchBox:CaptureFocus()
                        end
                    end)
                else
                    SearchBox:ReleaseFocus()
                end
            end
            PaintTrigger()
        end,
    })
    Obj.Menu = MenuPopup

    -- Pinned Toolbar (item count + Multi All/Clear + Expand toggle)
    local ToolbarCountLabel: TextLabel?
    local ExpandBtn: any = nil
    if ShowToolbar then
        local Toolbar = New("Frame", {
            Name = "Toolbar",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, ToolbarH),
            ZIndex = 3,
            Parent = MenuPopup.Frame,
        })
        Create.Padding(Toolbar, 0, 6, 0, 10)

        ToolbarCountLabel = New("TextLabel", {
            Size = UDim2.new(0.55, 0, 1, 0),
            Text = "",
            FontFace = "FontMedium",
            TextTransparency = 0.4,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = Toolbar,
        })

        local ToolActions = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(0, 20),
            ZIndex = 4,
            Parent = Toolbar,
        })
        Create.List(ToolActions, Enum.FillDirection.Horizontal, 4, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if Obj.Multi then
            local function MakeMiniAction(Caption: string, Order: number, OnClick: () -> ())
                local Btn = New("TextButton", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = "MainColor",
                    BackgroundTransparency = 0.45,
                    Size = UDim2.fromOffset(0, 18),
                    LayoutOrder = Order,
                    ZIndex = 5,
                    Parent = ToolActions,
                })
                Create.Corner(Btn, Primitives.Radius.Small)
                Create.Padding(Btn, 0, 6, 0, 6)
                New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.fromScale(0, 1),
                    Text = Caption,
                    FontFace = "FontSemi",
                    TextSize = 10,
                    TextTransparency = 0.15,
                    ZIndex = 6,
                    Parent = Btn,
                })
                Input.Track(Btn, {
                    Hover = function(H)
                        Animator.Tween(Btn, { BackgroundTransparency = if H then 0.2 else 0.45 }, "Fast")
                    end,
                    Click = OnClick,
                }, Cleanup)
            end

            MakeMiniAction("All", 1, function()
                for _, E in Entries do
                    if not E.IsDivider and not E.IsDisabled then
                        Obj.Value[E.Value] = true
                    end
                end
                Obj:Display()
                Obj:RefreshPool()
                if not Obj.Disabled then
                    if Library.UpdateDependencyBoxes then Library:UpdateDependencyBoxes() end
                    Util.SafeCall(Obj.Callback, Obj.Value)
                    Util.SafeCall(Obj.Changed, Obj.Value)
                end
            end)

            MakeMiniAction("Clear", 2, function()
                if not Obj.AllowNull then
                    return
                end
                table.clear(Obj.Value)
                Obj:Display()
                Obj:RefreshPool()
                if not Obj.Disabled then
                    if Library.UpdateDependencyBoxes then Library:UpdateDependencyBoxes() end
                    Util.SafeCall(Obj.Callback, Obj.Value)
                    Util.SafeCall(Obj.Changed, Obj.Value)
                end
            end)
        end

        if Expandable then
            ExpandBtn = Primitives.IconButton({
                Icon = "maximize-2",
                Size = 20,
                IconSize = 11,
                Filled = false,
                LayoutOrder = 10,
                ZIndex = 5,
                Parent = ToolActions,
                Callback = function()
                    Obj:ToggleExpanded()
                end,
            })
            Cleanup:Give(ExpandBtn)
        end

        New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.6,
            Position = UDim2.fromOffset(0, ToolbarH - 1),
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 3,
            Parent = MenuPopup.Frame,
        })
    end

    local ListScroll: ScrollingFrame = New("ScrollingFrame", {
        Name = "ListScroll",
        Position = UDim2.fromOffset(0, ToolbarH),
        Size = UDim2.new(1, 0, 1, -ToolbarH),
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        CanvasSize = UDim2.new(),
        ScrollBarThickness = 0,
        ZIndex = 2,
        Parent = MenuPopup.Frame,
    })

    local function ValueExists(Val: any): boolean
        if IsDivider(Val) then
            return false
        end
        if Util.IsArray(Obj.Values) then
            for _, Existing in Obj.Values do
                if Existing == Val then
                    return true
                end
            end
            return false
        end
        return Obj.Values[Val] ~= nil
    end

    function Obj:GetActiveValues(ReturnCount: boolean?)
        local Out = {}
        if Obj.Multi then
            for Key, Active in Obj.Value do
                if Active then
                    table.insert(Out, Key)
                end
            end
        elseif Obj.Value ~= nil then
            table.insert(Out, Obj.Value)
        end
        return if ReturnCount then #Out else Out
    end

    function Obj:Display()
        if Obj.Destroyed or Library.Unloaded then
            return
        end
        local IsDict = not Util.IsArray(Obj.Values)
        local Formatter = Obj.FormatDisplayValue or Obj.FormatValue
        local FirstImg: any = nil
        local Text = ""

        if Obj.Multi then
            local Parts = {}
            for Key, Raw in Obj.Values do
                if IsDivider(Raw) then
                    continue
                end
                local Val = if IsDict then Key else Raw
                if Obj.Value[Val] then
                    if FirstImg == nil then
                        FirstImg = ResolveImage(Val, Raw)
                    end
                    table.insert(Parts, tostring(if Formatter then Formatter(Raw) elseif ValueDisplayMap[Val] then ValueDisplayMap[Val] else Raw))
                end
            end
            Text = table.concat(Parts, ", ")
        elseif Obj.Value ~= nil then
            local Raw = if IsDict then Obj.Values[Obj.Value] else Obj.Value
            FirstImg = ResolveImage(Obj.Value, Raw)
            Text = tostring(if Formatter then Formatter(Raw) elseif ValueDisplayMap[Obj.Value] then ValueDisplayMap[Obj.Value] else Raw)
        end

        DisplayLabel.Text = if Text == "" then "---" else Text
        if FirstImg ~= nil then
            Icons.Apply(DisplayIcon, FirstImg)
            DisplayIcon.Visible = true
            DisplayIcon.ImageColor3 = if Icons.IsImage(FirstImg) then Color3.new(1, 1, 1) else Theme.Get("FontColor")
            DisplayLabel.Position = UDim2.fromOffset(22, 0)
            DisplayLabel.Size = UDim2.new(1, -42, 1, 0)
        else
            DisplayIcon.Visible = false
            DisplayLabel.Position = UDim2.fromOffset(0, 0)
            DisplayLabel.Size = UDim2.new(1, -20, 1, 0)
        end
    end

    local function RecomputeEntries()
        table.clear(Entries)
        local IsDict = not Util.IsArray(Obj.Values)
        local Formatter = Obj.FormatListValue or Obj.FormatValue
        local Query = if SearchBox then Util.Trim(SearchBox.Text) else ""
        local IsSearching = Query ~= ""

        local Keys = {}
        for Key in Obj.Values do
            table.insert(Keys, Key)
        end
        if not IsDict then
            table.sort(Keys)
        end

        local ActiveList = {}
        local DisabledList = {}
        local OrderNum = 0

        for _, Key in Keys do
            local Raw = Obj.Values[Key]
            if IsDivider(Raw) then
                if not IsSearching and not IsDict then
                    table.insert(ActiveList, { IsDivider = true, Title = Raw.Title, Order = OrderNum })
                end
                continue
            end

            local Val = if IsDict then Key else Raw
            local Formatted = tostring(if Formatter then Formatter(Raw) elseif ValueDisplayMap[Val] then ValueDisplayMap[Val] else Raw)
            local Score = 0
            if IsSearching then
                local Matched, S = Util.Fuzzy(Formatted, Query)
                if not Matched then
                    continue
                end
                Score = S
            end

            local IsDis = table.find(Obj.DisabledValues, Val) ~= nil
                or (Raw ~= Val and table.find(Obj.DisabledValues, Raw) ~= nil)

            OrderNum += 1
            local Entry = {
                Value = Val,
                Raw = Raw,
                Formatted = Formatted,
                IsDisabled = IsDis,
                Image = ResolveImage(Val, Raw),
                Score = Score,
                Order = OrderNum,
            }

            if IsDis and not Obj.KeepDisabledValuePosition then
                table.insert(DisabledList, Entry)
            else
                table.insert(ActiveList, Entry)
            end
        end

        if IsSearching then
            table.sort(ActiveList, function(A, B)
                if A.Score ~= B.Score then
                    return A.Score > B.Score
                end
                return A.Order < B.Order
            end)
        end

        for _, Entry in ActiveList do
            table.insert(Entries, Entry)
        end
        for _, Entry in DisabledList do
            table.insert(Entries, Entry)
        end
    end

    -- Drag-select state (multi mode)
    local Dragging = false
    local DragStartIdx: number? = nil
    local DragInitial: { [any]: boolean } = {}
    local DragMaid = Maid.new()

    local function StopDrag()
        Dragging = false
        DragStartIdx = nil
        table.clear(DragInitial)
        DragMaid:Clean()
    end

    local function UpdateToolbarCount()
        if not ToolbarCountLabel then
            return
        end
        local Selectable = 0
        for _, E in Entries do
            if not E.IsDivider then
                Selectable += 1
            end
        end
        if Obj.Multi then
            ToolbarCountLabel.Text = string.format("%d / %d selected", Obj:GetActiveValues(true), Selectable)
        else
            ToolbarCountLabel.Text = string.format("%d %s", Selectable, if Selectable == 1 then "option" else "options")
        end
    end

    local function UpdatePool()
        local Total = #Entries
        local PoolCount = #Pool
        if PoolCount == 0 then
            return
        end
        local ScrollY = ListScroll.CanvasPosition.Y / Library.DPIScale
        local First = if Total <= PoolCount then 1 else math.clamp(math.floor(ScrollY / ItemHeight) + 1, 1, Total - PoolCount + 1)
        UpdateToolbarCount()

        for Slot, Row in Pool do
            local Index = First + Slot - 1
            local Entry = Entries[Index]
            Row.Entry = Entry
            Row.Index = Index

            if not Entry then
                Row.Frame.Visible = false
                continue
            end

            Row.Frame.Visible = true
            Row.Frame.Position = UDim2.fromOffset(4, 4 + (Index - 1) * ItemHeight)
            Row.Frame.Size = UDim2.new(1, -8, 0, ItemHeight - 2)

            if Entry.IsDivider then
                Row.Button.Visible = false
                Row.Divider.Visible = true
                Row.DividerLabel.Text = if Entry.Title then Util.Spaced(tostring(Entry.Title)) else ""
                Row.DividerLabel.Visible = Entry.Title ~= nil and Entry.Title ~= ""
            else
                Row.Divider.Visible = false
                Row.Button.Visible = true
                Row.Label.Text = Entry.Formatted
                if Entry.Image then
                    Icons.Apply(Row.Icon, Entry.Image)
                    Row.Icon.Visible = true
                    Row.Icon.ImageColor3 = if Icons.IsImage(Entry.Image) then Color3.new(1, 1, 1) else Theme.Get("FontColor")
                    Row.Label.Position = UDim2.fromOffset(24, 0)
                    Row.Label.Size = UDim2.new(1, -44, 1, 0)
                else
                    Row.Icon.Visible = false
                    Row.Label.Position = UDim2.fromOffset(0, 0)
                    Row.Label.Size = UDim2.new(1, -20, 1, 0)
                end
                Row:Paint()
            end
        end
    end

    local function FireChanged()
        if not Obj.Disabled then
            if Library.UpdateDependencyBoxes then
                Library:UpdateDependencyBoxes()
            end
            Util.SafeCall(Obj.Callback, Obj.Value)
            Util.SafeCall(Obj.Changed, Obj.Value)
        end
    end

    local function ApplyDragRange(TargetIdx: number)
        if not DragStartIdx then
            return
        end
        local Lo = math.min(DragStartIdx, TargetIdx)
        local Hi = math.max(DragStartIdx, TargetIdx)
        for Index, Entry in Entries do
            if Entry.IsDivider or Entry.IsDisabled then
                continue
            end
            local Initial = DragInitial[Entry.Value] == true
            local NextState = if Index >= Lo and Index <= Hi then not Initial else Initial
            Obj.Value[Entry.Value] = if NextState then true else nil
        end
        if not Obj.AllowNull and Obj:GetActiveValues(true) == 0 then
            local StartEntry = Entries[DragStartIdx]
            if StartEntry and not StartEntry.IsDivider then
                Obj.Value[StartEntry.Value] = true
            end
        end
        UpdatePool()
    end

    local function EnsurePool()
        local Needed = ActiveVisibleLimit() + 2
        if #Pool >= Needed then
            return
        end
        for _ = #Pool + 1, Needed do
            local SlotFrame = New("Frame", {
                BackgroundTransparency = 1,
                Visible = false,
                ZIndex = 2,
                Parent = ListScroll,
            })

            local RowBtn = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 2,
                Parent = SlotFrame,
            })
            Create.Corner(RowBtn, Primitives.Radius.Small)
            Create.Padding(RowBtn, 0, 8, 0, 8)

            local RowIcon = Icons.Create(nil, {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(16, 16),
                Visible = false,
                ZIndex = 3,
                Parent = RowBtn,
            })
            Create.Corner(RowIcon, 4)

            local RowLabel = New("TextLabel", {
                Size = UDim2.new(1, -20, 1, 0),
                Text = "",
                FontFace = "FontMedium",
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 3,
                Parent = RowBtn,
            })

            local Check = Icons.Create("check", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.fromScale(1, 0.5),
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = "AccentColor",
                ImageTransparency = 1,
                ZIndex = 3,
                Parent = RowBtn,
            })

            -- Divider visuals
            local DivFrame = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                ZIndex = 2,
                Parent = SlotFrame,
            })
            Create.Padding(DivFrame, 0, 8, 0, 8)
            Create.List(DivFrame, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })
            local Line1 = New("Frame", { BackgroundColor3 = "OutlineColor", BackgroundTransparency = 0.55, Size = UDim2.new(0.5, 0, 0, 1), Parent = DivFrame })
            New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Line1 })
            local DivLabel = New("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), TextSize = 10, TextTransparency = 0.45, FontFace = "FontSemi", LayoutOrder = 1, Parent = DivFrame })
            local Line2 = New("Frame", { BackgroundColor3 = "OutlineColor", BackgroundTransparency = 0.55, Size = UDim2.new(0.5, 0, 0, 1), LayoutOrder = 2, Parent = DivFrame })
            New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Line2 })

            local RowHovered = false
            local Row = {
                Frame = SlotFrame,
                Button = RowBtn,
                Icon = RowIcon,
                Label = RowLabel,
                Check = Check,
                Divider = DivFrame,
                DividerLabel = DivLabel,
                Entry = nil,
                Index = nil,
            }

            function Row:Paint()
                local Entry = Row.Entry
                if not Entry or Entry.IsDivider then
                    return
                end
                local Selected = if Obj.Multi then Obj.Value[Entry.Value] == true else Obj.Value == Entry.Value
                RowBtn.BackgroundTransparency = if Selected then 0.25 elseif RowHovered and not Entry.IsDisabled then 0.55 else 1
                RowLabel.TextTransparency = if Entry.IsDisabled then 0.65 elseif Selected or RowHovered then 0 else 0.25
                Check.ImageTransparency = if Selected then 0 else 1
                Check.ImageColor3 = Theme.Get("AccentColor")
            end

            Input.Track(RowBtn, {
                Hover = function(H)
                    RowHovered = H
                    Row:Paint()
                end,
                Click = function()
                    local Entry = Row.Entry
                    if not Entry or Entry.IsDivider or Entry.IsDisabled or Dragging then
                        return
                    end
                    if Obj.Multi then
                        local WasSelected = Obj.Value[Entry.Value] == true
                        if WasSelected and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then
                            return
                        end
                        Obj.Value[Entry.Value] = if WasSelected then nil else true
                    else
                        if Obj.Value == Entry.Value then
                            if not Obj.AllowNull then
                                MenuPopup:Close()
                                return
                            end
                            Obj.Value = nil
                        else
                            Obj.Value = Entry.Value
                        end
                        MenuPopup:Close()
                    end
                    Obj:Display()
                    UpdatePool()
                    FireChanged()
                end,
            }, Cleanup)

            Cleanup:Connect(RowBtn.InputBegan, function(InputObj: InputObject)
                if not (Obj.Multi and Obj.DragSelect) or not Input.IsClick(InputObj) then
                    return
                end
                local Entry = Row.Entry
                if not Entry or Entry.IsDivider or Entry.IsDisabled then
                    return
                end

                Dragging = true
                DragStartIdx = Row.Index
                table.clear(DragInitial)
                for _, E in Entries do
                    if not E.IsDivider then
                        DragInitial[E.Value] = Obj.Value[E.Value] == true
                    end
                end
                ApplyDragRange(Row.Index :: number)

                DragMaid:Clean()
                DragMaid:Connect(UserInputService.InputChanged, function(ChangeObj: InputObject)
                    if not Input.IsMove(ChangeObj) then
                        return
                    end
                    local Point = Input.MousePosition()
                    for _, Other in Pool do
                        if Other.Entry and Other.Frame.Visible and Input.IsOver(Other.Button, Point) then
                            ApplyDragRange(Other.Index)
                            break
                        end
                    end
                end)
                DragMaid:Connect(UserInputService.InputEnded, function(EndObj: InputObject)
                    if EndObj.UserInputType == InputObj.UserInputType then
                        StopDrag()
                        Obj:Display()
                        FireChanged()
                    end
                end)
            end)

            table.insert(Pool, Row)
        end
    end

    function Obj:RecalculateListSize()
        local ContentH = #Entries * ItemHeight + 8
        ListScroll.CanvasSize = UDim2.fromOffset(0, ContentH)
        local Limit = ActiveVisibleLimit()
        local ViewH = math.clamp(ContentH, ItemHeight + 8, Limit * ItemHeight + 8) + ToolbarH
        MenuPopup:SetSize(UDim2.fromOffset(GetListWidth(), ViewH))
    end

    local ExtendBackdrop: TextButton? = nil

    function Obj:CloseExtendModal()
        if ExtendBackdrop then
            ExtendBackdrop:Destroy()
            ExtendBackdrop = nil
        end
        Expanded = false
        if ExpandBtn then
            ExpandBtn:SetIcon("maximize-2")
            ExpandBtn:SetActive(false)
        end
    end

    function Obj:OpenExtendModal()
        if Obj.Destroyed or Obj.Disabled then
            return
        end
        Obj:CloseExtendModal()
        if MenuPopup and MenuPopup.Active then
            MenuPopup:Close()
        end
        Expanded = true
        if ExpandBtn then
            ExpandBtn:SetIcon("minimize-2")
            ExpandBtn:SetActive(true)
        end

        local Backdrop = New("TextButton", {
            Name = "DropdownExtendModal",
            AutoButtonColor = false,
            BackgroundColor3 = Color3.fromRGB(4, 4, 6),
            BackgroundTransparency = 0.42,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            ZIndex = 230,
            Parent = Library.Layers.Dialogs,
        })
        Create.Blur(Backdrop, { Enabled = true, Strength = "Medium", Transparency = 0 })
        ExtendBackdrop = Backdrop

        local Modal = New("Frame", {
            Name = "ModalCard",
            Active = true,
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = "WindowTransparency",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(440, 380),
            ClipsDescendants = true,
            ZIndex = 231,
            Parent = Backdrop,
        })
        Create.Corner(Modal, Primitives.Radius.Window)
        Create.Stroke(Modal, "OutlineColor", 0.15, 1)

        -- Header
        local Header = New("Frame", {
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.new(1, 0, 0, 44),
            ZIndex = 232,
            Parent = Modal,
        })
        Create.Padding(Header, 0, 12, 0, 14)

        local ModalTitle = New("TextLabel", {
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
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.2,
            Text = "",
            FontFace = "FontSemi",
            TextColor3 = "MutedColor",
            TextSize = 10,
            ZIndex = 233,
            Parent = Header,
        })
        Create.Corner(CountBadge, 5)
        Create.Padding(CountBadge, 0, 7, 0, 7)

        local CloseBtn = Primitives.IconButton({
            Icon = "x",
            Size = 24,
            IconSize = 13,
            Filled = true,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            ZIndex = 233,
            Parent = Header,
            Callback = function()
                Obj:CloseExtendModal()
            end,
        })

        -- Search + Actions Toolbar
        local Bar = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 46),
            Size = UDim2.new(1, 0, 0, 40),
            ZIndex = 232,
            Parent = Modal,
        })
        Create.Padding(Bar, 6, 12, 6, 12)
        Create.List(Bar, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local SearchWrap = New("Frame", {
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.new(1, 0, 1, 0),
            LayoutOrder = 0,
            ZIndex = 233,
            Parent = Bar,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = SearchWrap })
        Create.Corner(SearchWrap, Primitives.Radius.Control)
        Create.Stroke(SearchWrap, "OutlineColor", 0.3, 1)
        Create.Padding(SearchWrap, 0, 8, 0, 8)
        Icons.Create("search", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "MutedColor",
            ZIndex = 234,
            Parent = SearchWrap,
        })
        local ModalSearch = New("TextBox", {
            Position = UDim2.fromOffset(20, 0),
            Size = UDim2.new(1, -20, 1, 0),
            PlaceholderText = "Search values...",
            FontFace = "FontRegular",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 234,
            Parent = SearchWrap,
        })

        local function MakeActionBtn(Caption: string, Order: number, Accent: boolean, OnClick: () -> ())
            local Btn = New("TextButton", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = if Accent then "AccentColor" else "MainColor",
                BackgroundTransparency = if Accent then 0.12 else 0.1,
                Size = UDim2.fromOffset(0, 26),
                Text = Caption,
                FontFace = "FontSemi",
                TextColor3 = if Accent then "WhiteColor" else "FontColor",
                TextSize = 11,
                LayoutOrder = Order,
                ZIndex = 233,
                Parent = Bar,
            })
            Create.Corner(Btn, 6)
            Create.Padding(Btn, 0, 10, 0, 10)
            Btn.MouseButton1Click:Connect(OnClick)
            return Btn
        end

        local ListArea = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Position = UDim2.fromOffset(0, 88),
            Size = UDim2.new(1, 0, 1, -132),
            ScrollBarThickness = 0,
            ZIndex = 232,
            Parent = Modal,
        })
        Create.Padding(ListArea, 4, 12, 8, 12)
        Create.List(ListArea, Enum.FillDirection.Vertical, 4)

        local function RefreshModal()
            for _, C in ListArea:GetChildren() do
                if C:IsA("GuiObject") then C:Destroy() end
            end
            local Q = string.lower(ModalSearch.Text or "")
            local Total = 0
            for _, Entry in Entries do
                if Entry.IsDivider then continue end
                Total += 1
                if Q ~= "" and not string.find(string.lower(Entry.Formatted), Q, 1, true) then
                    continue
                end
                local Selected = if Obj.Multi then (Obj.Value[Entry.Value] == true) else (Obj.Value == Entry.Value)
                local Row = New("TextButton", {
                    BackgroundColor3 = if Selected then "AccentDim" else "PanelColor",
                    BackgroundTransparency = if Selected then 0.15 else 0.25,
                    Size = UDim2.new(1, 0, 0, 30),
                    ZIndex = 233,
                    Parent = ListArea,
                })
                Create.Corner(Row, 7)
                Create.Stroke(Row, if Selected then "AccentColor" else "OutlineColor", if Selected then 0.45 else 0.45, 1)
                Create.Padding(Row, 0, 10, 0, 10)

                New("TextLabel", {
                    Size = UDim2.new(1, -24, 1, 0),
                    Text = Entry.Formatted,
                    FontFace = if Selected then "FontSemi" else "FontRegular",
                    TextColor3 = if Selected then "FontColor" else "MutedColor",
                    TextTransparency = if Entry.IsDisabled then 0.6 else 0,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 234,
                    Parent = Row,
                })

                if Selected then
                    Icons.Create("check", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, 0, 0.5, 0),
                        Size = UDim2.fromOffset(14, 14),
                        ImageColor3 = "AccentColor",
                        ZIndex = 234,
                        Parent = Row,
                    })
                end

                Row.MouseButton1Click:Connect(function()
                    if Entry.IsDisabled then return end
                    if Obj.Multi then
                        local Was = Obj.Value[Entry.Value] == true
                        if Was and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then return end
                        Obj.Value[Entry.Value] = if Was then nil else true
                    else
                        if Obj.Value == Entry.Value then
                            if not Obj.AllowNull then return end
                            Obj.Value = nil
                        else
                            Obj.Value = Entry.Value
                        end
                    end
                    Obj:Display()
                    UpdatePool()
                    FireChanged()
                    RefreshModal()
                end)
            end
            CountBadge.Text = tostring(Obj:GetActiveValues(true)) .. " / " .. tostring(Total)
        end

        if Obj.Multi then
            MakeActionBtn("All", 1, false, function()
                for _, E in Entries do
                    if not E.IsDivider and not E.IsDisabled then
                        Obj.Value[E.Value] = true
                    end
                end
                Obj:Display()
                UpdatePool()
                FireChanged()
                RefreshModal()
            end)
            MakeActionBtn("Invert", 2, false, function()
                for _, E in Entries do
                    if not E.IsDivider and not E.IsDisabled then
                        Obj.Value[E.Value] = if Obj.Value[E.Value] then nil else true
                    end
                end
                Obj:Display()
                UpdatePool()
                FireChanged()
                RefreshModal()
            end)
        end
        MakeActionBtn("Clear", 3, false, function()
            if Obj.Multi then
                table.clear(Obj.Value)
                if not Obj.AllowNull then
                    for _, E in Entries do
                        if not E.IsDivider and not E.IsDisabled then
                            Obj.Value[E.Value] = true
                            break
                        end
                    end
                end
            elseif Obj.AllowNull then
                Obj.Value = nil
            end
            Obj:Display()
            UpdatePool()
            FireChanged()
            RefreshModal()
        end)

        -- Footer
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
        DoneBtn.MouseButton1Click:Connect(function()
            Obj:CloseExtendModal()
        end)

        Backdrop.MouseButton1Click:Connect(function()
            Obj:CloseExtendModal()
        end)
        ModalSearch:GetPropertyChangedSignal("Text"):Connect(RefreshModal)

        local _ = ModalTitle
        local _ = CloseBtn
        RefreshModal()
    end
    Obj.OpenModal = Obj.OpenExtendModal

    function Obj:SetExpanded(State: boolean)
        if State then
            Obj:OpenExtendModal()
        else
            Obj:CloseExtendModal()
        end
    end

    function Obj:ToggleExpanded()
        Obj:SetExpanded(not Expanded)
    end

    function Obj:RefreshPool()
        UpdatePool()
    end

    function Obj:BuildDropdownList()
        StopDrag()
        RecomputeEntries()
        ListScroll.CanvasPosition = Vector2.zero
        Obj:RecalculateListSize()
        UpdatePool()
    end

    function Obj:UpdateColors()
        PaintTrigger()
        UpdatePool()
    end

    function Obj:OnChanged(Callback: (any) -> ())
        Obj.Changed = Callback
    end

    function Obj:SetValue(Value: any)
        if Obj.Multi then
            if typeof(Value) == "string" then
                Value = if Value == "" then {} else { [Value] = true }
            end
            local Next = {}
            for Key, Active in (Value or {}) do
                if typeof(Active) ~= "boolean" then
                    if ValueExists(Active) then
                        Next[Active] = true
                    end
                elseif Active and ValueExists(Key) then
                    Next[Key] = true
                end
            end
            Obj.Value = Next
        else
            if Value == nil then
                Obj.Value = nil
            elseif ValueExists(Value) then
                Obj.Value = Value
            end
        end

        Obj:Display()
        UpdatePool()
        FireChanged()
    end

    function Obj:SetValues(Values: { [any]: any })
        Obj.Values = Values or {}
        local Changed = false
        if Obj.Multi then
            for Val in Obj.Value do
                if not ValueExists(Val) then
                    Obj.Value[Val] = nil
                    Changed = true
                end
            end
        elseif Obj.Value ~= nil and not ValueExists(Obj.Value) then
            Obj.Value = nil
            Changed = true
        end
        Obj:BuildDropdownList()
        Obj:Display()
        if Changed then
            FireChanged()
        end
    end

    function Obj:AddValues(Values: any)
        local IsDict = not Util.IsArray(Obj.Values)
        if IsDict then
            if typeof(Values) == "string" then
                Obj.Values[Values] = Values
            elseif typeof(Values) == "table" then
                for K, V in Values do
                    Obj.Values[if typeof(K) == "number" then V else K] = V
                end
            end
        else
            if typeof(Values) == "table" then
                for _, V in Values do
                    table.insert(Obj.Values, V)
                end
            elseif Values ~= nil then
                table.insert(Obj.Values, Values)
            end
        end
        Obj:BuildDropdownList()
    end

    function Obj:SetDisabledValues(Values: { any })
        Obj.DisabledValues = Values or {}
        Obj:BuildDropdownList()
    end

    function Obj:AddDisabledValues(Values: any)
        if typeof(Values) == "table" then
            for _, V in Values do
                table.insert(Obj.DisabledValues, V)
            end
        elseif Values ~= nil then
            table.insert(Obj.DisabledValues, Values)
        end
        Obj:BuildDropdownList()
    end

    function Obj:SetValueImages(Images: { [any]: any })
        Obj.ValueImages = Images or {}
        Obj:BuildDropdownList()
        Obj:Display()
    end

    function Obj:AddValueImages(Images: { [any]: any })
        for K, V in Images do
            Obj.ValueImages[K] = V
        end
        Obj:BuildDropdownList()
        Obj:Display()
    end

    function Obj:SetDisabled(Disabled: boolean)
        Obj.Disabled = Disabled == true
        Trigger.Active = not Obj.Disabled
        if Obj.Disabled then
            MenuPopup:Close()
        end
        if Obj.TooltipTable then
            Obj.TooltipTable.Disabled = Obj.Disabled
        end
        Addons.UpdateAll(Obj)
        PaintTrigger()
        if Library.UpdateDependencyBoxes then
            Library:UpdateDependencyBoxes()
        end
    end

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Holder.Visible = Obj.Visible
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    function Obj:SetText(Text: string?)
        Obj.Text = Text
        local Show = typeof(Text) == "string" and Text ~= ""
        Label.Text = Text or ""
        Label.Visible = Show
        Holder.Size = UDim2.new(1, 0, 0, if Show then 50 else 30)
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    function Obj:SetDragSelect(Enabled: boolean)
        Obj.DragSelect = Obj.Multi and not Library.IsMobile and Enabled == true
    end

    function Obj:Destroy()
        if Obj.Destroyed then
            return
        end
        Obj.Destroyed = true
        StopDrag()
        Addons.DestroyAll(Obj)
        if Obj.TooltipTable then
            Obj.TooltipTable:Destroy()
        end
        Cleanup:Clean()
        MenuPopup:Destroy()
        Holder:Destroy()

        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then
            table.remove(Groupbox.Elements, ElemIdx)
        end
        if Idx ~= nil then
            Library.Options[Idx] = nil
        end
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    -- Resolve default selection
    if Config.Default ~= nil then
        local IsDict = not Util.IsArray(Obj.Values)
        local function Pick(Candidate: any)
            if IsDict then
                return if Obj.Values[Candidate] ~= nil then Candidate else nil
            end
            if typeof(Candidate) == "number" and Obj.Values[Candidate] ~= nil and not IsDivider(Obj.Values[Candidate]) then
                return Obj.Values[Candidate]
            end
            for _, V in Obj.Values do
                if V == Candidate then
                    return V
                end
            end
            return nil
        end

        if Obj.Multi and typeof(Config.Default) == "table" then
            for _, C in Config.Default do
                local Resolved = Pick(C)
                if Resolved ~= nil then
                    Obj.Value[Resolved] = true
                end
            end
        else
            local Resolved = Pick(Config.Default)
            if Resolved ~= nil then
                if Obj.Multi then
                    Obj.Value[Resolved] = true
                else
                    Obj.Value = Resolved
                end
            end
        end
    end
    Obj.Default = Config.Default

    Input.Track(Trigger, {
        Hover = function(H)
            Hovered = H
            PaintTrigger()
        end,
        Click = function()
            if Obj.Disabled then
                return
            end
            EnsurePool()
            Obj:BuildDropdownList()
            MenuPopup:Toggle()
        end,
    }, Cleanup)

    Cleanup:Connect(ListScroll:GetPropertyChangedSignal("CanvasPosition"), UpdatePool)

    if SearchBox then
        Cleanup:Connect(SearchBox:GetPropertyChangedSignal("Text"), function()
            Obj:BuildDropdownList()
        end)
    end

    Cleanup:Give(Theme.OnUpdate(function()
        Obj:UpdateColors()
    end))

    if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
        Obj.TooltipTable = Tooltip.Attach(Trigger, Obj.Tooltip, Obj.DisabledTooltip)
        Obj.TooltipTable.Disabled = Obj.Disabled
    end

    Obj.AddSettings = Addons.Methods.AddSettings
    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then
        Library.Options[Idx] = Obj
    end

    Obj:Display()
    Obj:BuildDropdownList()
    PaintTrigger()
    if Groupbox.Resize then
        Groupbox:Resize()
    end

    return Obj
end

-- Live Player / Team auto-refresh
local function RefreshSpecial(Kind: string)
    if Library.Unloaded then
        return
    end
    for _, Opt in Library.Options do
        if Opt.Type == "Dropdown" and Opt.SpecialType == Kind and not Opt.Destroyed then
            if Kind == "Player" then
                Opt:SetValues(Util.GetPlayers(Opt.ExcludeLocalPlayer))
            else
                Opt:SetValues(Util.GetTeams())
            end
        end
    end
end

table.insert(Library.Signals, Services.Players.PlayerAdded:Connect(function() RefreshSpecial("Player") end))
table.insert(Library.Signals, Services.Players.PlayerRemoving:Connect(function() RefreshSpecial("Player") end))
table.insert(Library.Signals, Services.Teams.ChildAdded:Connect(function() RefreshSpecial("Team") end))
table.insert(Library.Signals, Services.Teams.ChildRemoved:Connect(function() RefreshSpecial("Team") end))

return Dropdown
