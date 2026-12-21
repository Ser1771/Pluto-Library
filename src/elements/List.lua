--[[
    elements/List
    Inline selectable list control (dropdown parity without a popover):
      - Always-visible scrollable list inside any Groupbox
      - Supports Single & Multi select, Searchable filter, All/Clear toolbar,
        DisabledValues, AllowNull, Description, RichText & Config serialization.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Theme = require("theme/Theme")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local List = {}

local DefaultInfo = {
    Text = nil,
    Description = nil,
    Values = {},
    Default = nil,
    Multi = false,
    Searchable = false,
    AllowNull = false,
    MaxHeight = 148,
    DisabledValues = {},
    Disabled = false,
    Visible = true,
    Callback = function() end,
}

function List.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    local Holder = New("Frame", {
        Name = "List_" .. tostring(Idx),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = Config.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.List(Holder, Enum.FillDirection.Vertical, 5)

    -- Header row (title + optional count / All / Clear buttons)
    local HeaderRow = New("Frame", {
        Name = "Header",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = Config.Text ~= nil or Config.Multi,
        LayoutOrder = 0,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })
    Create.List(HeaderRow, Enum.FillDirection.Horizontal, 6, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local TitleCol = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 0,
        ZIndex = HeaderRow.ZIndex + 1,
        Parent = HeaderRow,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleCol })
    Create.List(TitleCol, Enum.FillDirection.Vertical, 1)

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Config.Text or "",
        FontFace = "FontMedium",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = typeof(Config.Text) == "string" and Config.Text ~= "",
        ZIndex = TitleCol.ZIndex + 1,
        Parent = TitleCol,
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
        Visible = typeof(Config.Description) == "string" and Config.Description ~= "",
        LayoutOrder = 1,
        ZIndex = TitleCol.ZIndex + 1,
        Parent = TitleCol,
    })

    local Toolbar = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 20),
        Visible = Config.Multi == true,
        LayoutOrder = 1,
        ZIndex = HeaderRow.ZIndex + 1,
        Parent = HeaderRow,
    })
    Create.List(Toolbar, Enum.FillDirection.Horizontal, 4, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local CountLbl = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 18),
        Text = "0",
        FontFace = "FontSemi",
        TextColor3 = "MutedColor",
        TextSize = 10,
        LayoutOrder = 0,
        ZIndex = Toolbar.ZIndex + 1,
        Parent = Toolbar,
    })

    local function MakeMiniBtn(Caption: string, Order: number, OnClick: () -> ())
        local B = New("TextButton", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Size = UDim2.fromOffset(0, 18),
            Text = Caption,
            FontFace = "FontSemi",
            TextColor3 = "MutedColor",
            TextSize = 10,
            LayoutOrder = Order,
            ZIndex = Toolbar.ZIndex + 1,
            Parent = Toolbar,
        })
        Create.Corner(B, 5)
        Create.Padding(B, 0, 6, 0, 6)
        Cleanup:Give(B.MouseButton1Click:Connect(OnClick))
        return B
    end

    -- Box frame containing optional search bar + scrollable rows
    local BoxFrame = New("Frame", {
        Name = "ListBox",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = 0.15,
        Size = UDim2.fromScale(1, 0),
        ClipsDescendants = true,
        LayoutOrder = 1,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })
    Create.Corner(BoxFrame, Primitives.Radius.Control)
    Create.Stroke(BoxFrame, "OutlineColor", 0.3, 1)
    Create.List(BoxFrame, Enum.FillDirection.Vertical, 0)

    local SearchBox: TextBox? = nil
    if Config.Searchable then
        local SearchWrap = New("Frame", {
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.25,
            Size = UDim2.new(1, 0, 0, 28),
            LayoutOrder = 0,
            ZIndex = BoxFrame.ZIndex + 1,
            Parent = BoxFrame,
        })
        Create.Padding(SearchWrap, 0, 8, 0, 8)
        Icons.Create("search", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            ImageColor3 = "MutedColor",
            ZIndex = SearchWrap.ZIndex + 1,
            Parent = SearchWrap,
        })
        SearchBox = New("TextBox", {
            Position = UDim2.fromOffset(18, 0),
            Size = UDim2.new(1, -18, 1, 0),
            PlaceholderText = "Filter items...",
            FontFace = "FontRegular",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = SearchWrap.ZIndex + 1,
            Parent = SearchWrap,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.45,
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = SearchWrap.ZIndex + 1,
            Parent = SearchWrap,
        })
    end

    local Scroll = New("ScrollingFrame", {
        Name = "Rows",
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Size = UDim2.new(1, 0, 0, math.min(Config.MaxHeight, math.max(36, #Config.Values * 28 + 8))),
        ScrollBarThickness = 0,
        LayoutOrder = 1,
        ZIndex = BoxFrame.ZIndex + 1,
        Parent = BoxFrame,
    })
    Create.Padding(Scroll, 4, 4, 4, 4)
    Create.List(Scroll, Enum.FillDirection.Vertical, 2)

    local DisabledSet: { [any]: boolean } = {}
    for _, V in (Config.DisabledValues or {}) do
        DisabledSet[V] = true
    end

    local Obj = {
        Type = "List",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        TextLabel = TitleLabel,
        Text = Config.Text or tostring(Idx),
        Description = Config.Description,
        Values = table.clone(Config.Values or {}),
        Multi = Config.Multi == true,
        AllowNull = Config.AllowNull == true,
        MaxHeight = Config.MaxHeight,
        Default = Config.Default,
        Value = if Config.Multi then {} else nil,
        Disabled = Config.Disabled == true,
        Visible = Config.Visible ~= false,
        Callback = Config.Callback,
        Changed = nil :: ((any) -> ())?,
        Destroyed = false,
        Maid = Cleanup,
    }

    local function ValueExists(Val: any): boolean
        for _, V in Obj.Values do
            if V == Val then
                return true
            end
        end
        return false
    end

    local function FireChanged()
        Util.SafeCall(Obj.Callback, Obj.Value)
        if Obj.Changed then
            Util.SafeCall(Obj.Changed, Obj.Value)
        end
        Library:UpdateDependencyBoxes()
    end

    function Obj:GetActiveValues(ReturnCount: boolean?): any
        if Obj.Multi then
            local Out = {}
            for K, Active in (Obj.Value or {}) do
                if Active then
                    table.insert(Out, K)
                end
            end
            return if ReturnCount then #Out else Out
        end
        if ReturnCount then
            return if Obj.Value ~= nil then 1 else 0
        end
        return if Obj.Value ~= nil then { Obj.Value } else {}
    end

    local function RebuildRows()
        for _, C in Scroll:GetChildren() do
            if C:IsA("GuiObject") then
                C:Destroy()
            end
        end

        local Query = if SearchBox then string.lower(SearchBox.Text or "") else ""
        local Shown = 0

        for i, Val in Obj.Values do
            local Text = tostring(Val)
            if Query ~= "" and not string.find(string.lower(Text), Query, 1, true) then
                continue
            end
            Shown += 1
            local IsDisabled = Obj.Disabled or DisabledSet[Val] == true
            local Selected = if Obj.Multi then (Obj.Value[Val] == true) else (Obj.Value == Val)

            local Row = New("TextButton", {
                Name = "Item_" .. tostring(i),
                BackgroundColor3 = if Selected then "AccentDim" else "PanelColor",
                BackgroundTransparency = if Selected then 0.25 else 0.75,
                Size = UDim2.new(1, 0, 0, 26),
                LayoutOrder = i,
                ZIndex = Scroll.ZIndex + 1,
                Parent = Scroll,
            })
            Create.Corner(Row, 6)
            Create.Padding(Row, 0, 8, 0, 8)

            local Bar = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, -4, 0.5, 0),
                Size = UDim2.fromOffset(3, 14),
                BackgroundColor3 = "AccentColor",
                Visible = Selected,
                ZIndex = Row.ZIndex + 1,
                Parent = Row,
            })
            Create.Corner(Bar, "full")

            local Lbl = New("TextLabel", {
                Position = UDim2.fromOffset(4, 0),
                Size = UDim2.new(1, -24, 1, 0),
                Text = Text,
                FontFace = if Selected then "FontSemi" else "FontRegular",
                TextColor3 = if Selected then "FontColor" else "MutedColor",
                TextTransparency = if IsDisabled then 0.6 else 0,
                TextSize = 11,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = Row.ZIndex + 1,
                Parent = Row,
            })

            if Selected then
                Icons.Create("check", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(12, 12),
                    ImageColor3 = "AccentColor",
                    ZIndex = Row.ZIndex + 1,
                    Parent = Row,
                })
            end

            Row.MouseButton1Click:Connect(function()
                if IsDisabled or Obj.Destroyed then
                    return
                end
                if Obj.Multi then
                    local Was = Obj.Value[Val] == true
                    if Was and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then
                        return
                    end
                    Obj.Value[Val] = if Was then nil else true
                else
                    if Obj.Value == Val then
                        if not Obj.AllowNull then
                            return
                        end
                        Obj.Value = nil
                    else
                        Obj.Value = Val
                    end
                end
                RebuildRows()
                FireChanged()
            end)

            local _ = Lbl
        end

        local TargetH = math.min(Obj.MaxHeight, math.max(34, Shown * 28 + 8))
        Scroll.Size = UDim2.new(1, 0, 0, TargetH)
        CountLbl.Text = tostring(Obj:GetActiveValues(true)) .. "/" .. tostring(#Obj.Values)
        if Groupbox.Resize then Groupbox:Resize() end
    end

    if Obj.Multi then
        MakeMiniBtn("All", 1, function()
            if Obj.Disabled then return end
            for _, V in Obj.Values do
                if not DisabledSet[V] then
                    Obj.Value[V] = true
                end
            end
            RebuildRows()
            FireChanged()
        end)
        MakeMiniBtn("Clear", 2, function()
            if Obj.Disabled then return end
            table.clear(Obj.Value)
            if not Obj.AllowNull and Obj.Values[1] ~= nil then
                Obj.Value[Obj.Values[1]] = true
            end
            RebuildRows()
            FireChanged()
        end)
    end

    if SearchBox then
        Cleanup:Give(SearchBox:GetPropertyChangedSignal("Text"):Connect(RebuildRows))
    end

    function Obj:SetValue(Value: any)
        if Obj.Multi then
            local Next = {}
            if typeof(Value) == "table" then
                for K, V in Value do
                    if typeof(V) == "boolean" then
                        if V and ValueExists(K) then Next[K] = true end
                    elseif ValueExists(V) then
                        Next[V] = true
                    end
                end
            elseif Value ~= nil and ValueExists(Value) then
                Next[Value] = true
            end
            Obj.Value = Next
        else
            if Value == nil then
                Obj.Value = nil
            elseif ValueExists(Value) then
                Obj.Value = Value
            end
        end
        RebuildRows()
        FireChanged()
    end

    function Obj:SetValues(NewValues: { any })
        Obj.Values = table.clone(NewValues or {})
        RebuildRows()
    end

    function Obj:AddValues(MoreValues: { any })
        for _, V in (MoreValues or {}) do
            table.insert(Obj.Values, V)
        end
        RebuildRows()
    end

    function Obj:SetDisabledValues(Values: { any })
        table.clear(DisabledSet)
        for _, V in (Values or {}) do
            DisabledSet[V] = true
        end
        RebuildRows()
    end

    function Obj:OnChanged(Callback: (any) -> ())
        Obj.Changed = Callback
    end

    function Obj:SetDisabled(Disabled: boolean)
        Obj.Disabled = Disabled == true
        RebuildRows()
    end

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Holder.Visible = Obj.Visible
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        Holder:Destroy()
        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
        if Idx ~= nil then Library.Options[Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    -- Apply Default without firing callback on init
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
            if typeof(Config.Default) == "number" and Obj.Values[Config.Default] ~= nil then
                Obj.Value = Obj.Values[Config.Default]
            elseif ValueExists(Config.Default) then
                Obj.Value = Config.Default
            end
        end
    end

    RebuildRows()
    if Idx ~= nil then
        Library.Options[Idx] = Obj
    end
    table.insert(Groupbox.Elements, Obj)
    if Groupbox.Resize then Groupbox:Resize() end

    local _ = Theme
    return Obj
end

return List
