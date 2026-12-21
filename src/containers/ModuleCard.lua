--[[
    containers/ModuleCard
    Pluto Library v2.0 — Expandable 3-Column Masonry Module Card:
      - Pin-to-top button, quick keybind pill, smooth pill toggle switch,
        expand/collapse settings drawer hosting any BaseContainer control.
      - Registers in Library.Toggles[Idx] & Library.Modules[Idx] for SaveManager.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local ModuleCard = {}
ModuleCard.ContainerMeta = nil -- assigned by containers/BaseContainer

local DefaultInfo = {
    Name = "Module",
    Description = nil,
    Default = false,
    Expanded = false,
    Column = nil,
    Keybind = nil,
    Pinned = false,
    Visible = true,
    Callback = function() end,
}

function ModuleCard.Create(Tab: any, ParentCol: GuiObject, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    local BaseOrder = #Tab.Modules + 1
    local Card = Primitives.Glass({
        Name = "Module_" .. tostring(Idx),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.fromScale(1, 0),
        ClipsDescendants = true,
        Visible = Config.Visible ~= false,
        LayoutOrder = if Config.Pinned then (-1000 + BaseOrder) else BaseOrder,
        ZIndex = (ParentCol.ZIndex or 1) + 1,
        Parent = ParentCol,
    }, Primitives.Radius.Card)
    Create.List(Card, Enum.FillDirection.Vertical, 0)

    local CardStroke = Card:FindFirstChildOfClass("UIStroke")

    -- Top Header Area
    local Header = New("Frame", {
        Name = "Header",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 0,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    Create.Padding(Header, 10, 12, 10, 12)
    Create.List(Header, Enum.FillDirection.Vertical, 5)

    local TopRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 22),
        LayoutOrder = 0,
        ZIndex = Header.ZIndex + 1,
        Parent = Header,
    })
    Create.List(TopRow, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local NameBtn = New("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Text = Config.Name,
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 0,
        ZIndex = TopRow.ZIndex + 1,
        Parent = TopRow,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = NameBtn })

    -- Optional quick keybind badge
    local BindBadge: TextLabel? = nil
    if typeof(Config.Keybind) == "string" and Config.Keybind ~= "" and Config.Keybind ~= "None" then
        BindBadge = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "MainColor",
            Size = UDim2.fromOffset(0, 18),
            Text = Config.Keybind,
            FontFace = "FontSemi",
            TextColor3 = "MutedColor",
            TextSize = 10,
            LayoutOrder = 1,
            ZIndex = TopRow.ZIndex + 1,
            Parent = TopRow,
        })
        Create.Corner(BindBadge :: TextLabel, 5)
        Create.Padding(BindBadge :: TextLabel, 0, 6, 0, 6)
    end

    -- Pin button
    local PinBtn = Primitives.IconButton({
        Icon = "pin",
        Size = 20,
        IconSize = 11,
        Filled = false,
        LayoutOrder = 2,
        ZIndex = TopRow.ZIndex + 1,
        Parent = TopRow,
    })
    Cleanup:Give(PinBtn)

    -- Expand Drawer Chevron (visible automatically once child elements are added)
    local ExpandBtn = Primitives.IconButton({
        Icon = "chevron-down",
        Size = 20,
        IconSize = 12,
        Filled = false,
        LayoutOrder = 3,
        ZIndex = TopRow.ZIndex + 1,
        Parent = TopRow,
    })
    ExpandBtn.Button.Visible = false
    Cleanup:Give(ExpandBtn)

    -- Pill Toggle Switch
    local SwitchTrack = New("TextButton", {
        Name = "Switch",
        BackgroundColor3 = "MainColor",
        Size = UDim2.fromOffset(36, 19),
        Text = "",
        LayoutOrder = 4,
        ZIndex = TopRow.ZIndex + 1,
        Parent = TopRow,
    })
    Create.Corner(SwitchTrack, "full")
    local SwitchKnob = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(15, 15),
        BackgroundColor3 = "WhiteColor",
        ZIndex = SwitchTrack.ZIndex + 1,
        Parent = SwitchTrack,
    })
    Create.Corner(SwitchKnob, "full")

    local DescLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Config.Description or "",
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = typeof(Config.Description) == "string" and Config.Description ~= "",
        LayoutOrder = 1,
        ZIndex = Header.ZIndex + 1,
        Parent = Header,
    })

    -- Collapsible Settings Drawer
    local Divider = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.45,
        Size = UDim2.new(1, 0, 0, 1),
        Visible = false,
        LayoutOrder = 1,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })

    local Drawer = New("Frame", {
        Name = "Drawer",
        AutomaticSize = Enum.AutomaticSize.None,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        ClipsDescendants = true,
        Visible = false,
        LayoutOrder = 2,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    Create.Padding(Drawer, 8, 12, 12, 12)
    local DrawerList = Create.List(Drawer, Enum.FillDirection.Vertical, 8)

    local Mod = {
        Type = "Toggle",
        IsModule = true,
        Idx = Idx,
        Name = Config.Name,
        Text = Config.Name,
        Description = Config.Description,
        Tab = Tab,
        Holder = Card,
        Container = Drawer,
        Value = Config.Default == true,
        Default = Config.Default == true,
        Expanded = Config.Expanded == true,
        Pinned = Config.Pinned == true,
        Visible = Config.Visible ~= false,
        Elements = {},
        DependencyBoxes = {},
        Callback = Config.Callback,
        Changed = nil :: ((boolean) -> ())?,
        Destroyed = false,
        Maid = Cleanup,
    }

    local function PaintSwitch()
        local On = Mod.Value
        Animator.Tween(SwitchTrack, {
            BackgroundColor3 = if On then Theme.Get("AccentColor") else Theme.Get("MainColor"),
        }, "Fast")
        Animator.Tween(SwitchKnob, {
            Position = UDim2.new(0, if On then 19 else 2, 0.5, 0),
            BackgroundColor3 = if On then Theme.Get("WhiteColor") else Theme.Get("MutedColor"),
        }, "Fast")
        if CardStroke then
            Animator.Tween(CardStroke, {
                Color = if On then Theme.Get("AccentColor") else Theme.Get("OutlineColor"),
                Transparency = if On then 0.58 else Theme.Get("StrokeTransparency"),
            }, "Fast")
        end
    end

    function Mod:Resize()
        if Mod.Destroyed then return end
        local HasChildren = #Mod.Elements > 0
        ExpandBtn.Button.Visible = HasChildren
        local ShowDrawer = HasChildren and Mod.Expanded
        Divider.Visible = ShowDrawer
        Drawer.Visible = ShowDrawer
        if ShowDrawer then
            local H = DrawerList.AbsoluteContentSize.Y
            Drawer.Size = UDim2.new(1, 0, 0, if H > 0 then (H + 20) else 0)
        else
            Drawer.Size = UDim2.new(1, 0, 0, 0)
        end
    end

    function Mod:SetExpanded(State: boolean)
        Mod.Expanded = State == true
        Animator.Tween(ExpandBtn.Icon, { Rotation = if Mod.Expanded then 180 else 0 }, "Fast")
        Mod:Resize()
    end

    function Mod:SetPinned(State: boolean)
        Mod.Pinned = State == true
        Card.LayoutOrder = if Mod.Pinned then (-1000 + BaseOrder) else BaseOrder
        PinBtn:SetActive(Mod.Pinned)
    end

    function Mod:SetValue(Val: boolean)
        Mod.Value = Val == true
        PaintSwitch()
        Util.SafeCall(Mod.Callback, Mod.Value)
        if Mod.Changed then Util.SafeCall(Mod.Changed, Mod.Value) end
        Library:UpdateDependencyBoxes()
    end

    function Mod:OnChanged(Cb: (boolean) -> ())
        Mod.Changed = Cb
    end

    function Mod:SetVisible(V: boolean)
        Mod.Visible = V == true
        Card.Visible = Mod.Visible
    end

    function Mod:Destroy()
        if Mod.Destroyed then return end
        Mod.Destroyed = true
        Cleanup:Clean()
        Card:Destroy()
        if Idx ~= nil then
            Library.Toggles[Idx] = nil
            Library.Modules[Idx] = nil
        end
    end

    Cleanup:Give(DrawerList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Mod:Resize()
    end))
    Cleanup:Give(Drawer.ChildAdded:Connect(function()
        task.defer(function() Mod:Resize() end)
    end))
    Cleanup:Give(SwitchTrack.MouseButton1Click:Connect(function()
        Mod:SetValue(not Mod.Value)
    end))
    Cleanup:Give(NameBtn.MouseButton1Click:Connect(function()
        if #Mod.Elements > 0 then
            Mod:SetExpanded(not Mod.Expanded)
        else
            Mod:SetValue(not Mod.Value)
        end
    end))
    Cleanup:Give(ExpandBtn.Button.Activated:Connect(function()
        Mod:SetExpanded(not Mod.Expanded)
    end))
    Cleanup:Give(PinBtn.Button.Activated:Connect(function()
        Mod:SetPinned(not Mod.Pinned)
    end))
    Cleanup:Give(Theme.OnUpdate(PaintSwitch))

    if ModuleCard.ContainerMeta then
        setmetatable(Mod, ModuleCard.ContainerMeta)
    end

    PaintSwitch()
    if Mod.Expanded then ExpandBtn.Icon.Rotation = 180 end
    if Mod.Pinned then PinBtn:SetActive(true) end

    if Idx ~= nil then
        Library.Toggles[Idx] = Mod
        Library.Modules[Idx] = Mod
    end
    table.insert(Tab.Modules, Mod)
    if Tab.UpdateBadge then Tab:UpdateBadge() end

    local _ = DescLabel
    return Mod
end

return ModuleCard
