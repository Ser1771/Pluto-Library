--[[
    containers/Groupbox
    Frosted liquid-glass section card with icon + title + description header,
    smooth collapse toggle, optional MaxHeight scrolling, and PopOut to a
    floating draggable glass window (dock back with one click).
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Animator = require("anim/Animator")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local Groupbox = {}
Groupbox.ContainerMeta = nil -- assigned by BaseContainer
Groupbox.MakeDraggable = nil -- assigned by window/Drag

local DefaultInfo = {
    Side = 1,
    Name = "Groupbox",
    IconName = nil,
    Description = nil,
    Visible = true,
    Collapsed = false,
    DisableCollapsing = false,
    MaxHeight = nil,
    PopOut = true,
    PopOutWidth = nil,
}

function Groupbox.Create(Tab: any, ParentColumn: GuiObject, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    local Slot = New("Frame", {
        Name = "GroupboxSlot_" .. tostring(Config.Name),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = Config.Visible ~= false,
        ZIndex = (ParentColumn.ZIndex or 1) + 1,
        Parent = ParentColumn,
    })
    Create.List(Slot, Enum.FillDirection.Vertical, 8)

    local Card = Primitives.Glass({
        Name = "GroupboxCard",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.fromScale(1, 0),
        ClipsDescendants = true,
        ZIndex = Slot.ZIndex + 1,
        Parent = Slot,
    }, Primitives.Radius.Card)
    Create.List(Card, Enum.FillDirection.Vertical, 0)

    -- Header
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

    local HeaderRow = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = Header.ZIndex + 1,
        Parent = Header,
    })
    Create.List(HeaderRow, Enum.FillDirection.Horizontal, 8, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    if Config.IconName then
        Icons.Create(Config.IconName, {
            Size = UDim2.fromOffset(16, 16),
            ImageColor3 = "AccentColor",
            LayoutOrder = 0,
            ZIndex = Header.ZIndex + 1,
            Parent = HeaderRow,
        })
    end

    local TitleStack = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 1,
        ZIndex = Header.ZIndex + 1,
        Parent = HeaderRow,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleStack })
    Create.List(TitleStack, Enum.FillDirection.Vertical, 2)

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Config.Name,
        FontFace = "FontBold",
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = Header.ZIndex + 1,
        Parent = TitleStack,
    })

    local DescLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Config.Description or "",
        FontFace = "FontRegular",
        TextTransparency = 0.4,
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = typeof(Config.Description) == "string" and Config.Description ~= "",
        ZIndex = Header.ZIndex + 1,
        Parent = TitleStack,
    })

    local HeaderActions = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 22),
        LayoutOrder = 2,
        ZIndex = Header.ZIndex + 1,
        Parent = HeaderRow,
    })
    Create.List(HeaderActions, Enum.FillDirection.Horizontal, 4, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local Divider = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.6,
        Size = UDim2.new(1, 0, 0, 1),
        LayoutOrder = 1,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })

    local Body: ScrollingFrame = New("ScrollingFrame", {
        Name = "Body",
        AutomaticSize = Enum.AutomaticSize.None,
        AutomaticCanvasSize = if Config.MaxHeight then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
        CanvasSize = UDim2.new(),
        ScrollingEnabled = Config.MaxHeight ~= nil,
        ScrollBarThickness = 0,
        Size = UDim2.new(1, 0, 0, Config.MaxHeight or 0),
        LayoutOrder = 2,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    Create.Padding(Body, 10, 12, 12, 12)
    local BodyList = Create.List(Body, Enum.FillDirection.Vertical, 8)

    local Box = {
        Type = "Groupbox",
        Name = Config.Name,
        Description = Config.Description,
        Tab = Tab,
        BoxHolder = Slot,
        Holder = Card,
        Container = Body,
        Visible = Config.Visible ~= false,
        Collapsed = false,
        MaxHeight = Config.MaxHeight,
        PopOutEnabled = Config.PopOut ~= false,
        PopOutWidth = Config.PopOutWidth,
        PoppedOut = false,
        PopOutFloat = nil,
        PopOutPlaceholder = nil,
        Elements = {},
        DependencyBoxes = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    local PopOutBtn: any = nil
    local CollapseBtn: any = nil

    if Box.PopOutEnabled then
        PopOutBtn = Primitives.IconButton({
            Icon = "maximize-2",
            Size = 20,
            IconSize = 11,
            Filled = false,
            LayoutOrder = 1,
            ZIndex = Header.ZIndex + 2,
            Parent = HeaderActions,
            Callback = function()
                Box:TogglePoppedOut()
            end,
        })
        Cleanup:Give(PopOutBtn)
    end

    if not Config.DisableCollapsing then
        CollapseBtn = Primitives.IconButton({
            Icon = "chevron-up",
            Size = 20,
            IconSize = 12,
            Filled = false,
            LayoutOrder = 2,
            ZIndex = Header.ZIndex + 2,
            Parent = HeaderActions,
            Callback = function()
                Box:ToggleCollapsed()
            end,
        })
        Cleanup:Give(CollapseBtn)
    end

    function Box:Resize()
        if Box.Destroyed then
            return
        end
        if Box.MaxHeight then
            Body.AutomaticSize = Enum.AutomaticSize.None
            Body.AutomaticCanvasSize = Enum.AutomaticSize.Y
            Body.ScrollingEnabled = true
            Body.ScrollBarThickness = 0
            Body.Size = UDim2.new(1, 0, 0, Box.MaxHeight)
        else
            Body.AutomaticSize = Enum.AutomaticSize.None
            Body.AutomaticCanvasSize = Enum.AutomaticSize.None
            Body.ScrollingEnabled = false
            Body.ScrollBarThickness = 0
            local Scale = math.max(0.25, Library.DPIScale)
            local ContentH = BodyList.AbsoluteContentSize.Y / Scale
            local TargetH = if ContentH > 0 then math.ceil(ContentH + 22) else 0
            Body.Size = UDim2.new(1, 0, 0, TargetH)
        end
        if Box._ParentGroupbox and Box._ParentGroupbox.Resize then
            Box._ParentGroupbox:Resize()
        end
    end

    Cleanup:Give(BodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Box:Resize()
    end))
    Cleanup:Give(Body.ChildAdded:Connect(function()
        task.defer(function()
            Box:Resize()
        end)
    end))
    Cleanup:Give(Body.ChildRemoved:Connect(function()
        task.defer(function()
            Box:Resize()
        end)
    end))

    -- Nested Groupbox support:
    --   Groupbox:AddGroupbox({ Name, Collapsed }) -> Clean boxless collapsible section (or Boxed = true)
    --   Groupbox:AddDrawnGroupbox({ Name, IconName, Variant }) -> Recessed drawn inner card
    function Box:AddGroupbox(SubInfo: any)
        local Parsed: { [string]: any } = if typeof(SubInfo) == "table" then table.clone(SubInfo) else { Name = tostring(SubInfo or "Section") }
        if Parsed.Icon and not Parsed.IconName then
            Parsed.IconName = Parsed.Icon
        end
        if Parsed.PopOut == nil then
            Parsed.PopOut = false
        end
        local IsBoxed = Parsed.Boxed == true or Parsed.Variant == "Compact" or Parsed.Variant == "Drawn"
        local Nested = Groupbox.Create(Tab, Body, Parsed)
        Nested._ParentGroupbox = Box
        if IsBoxed then
            Nested.Holder.BackgroundColor3 = Library.Scheme.BackgroundColor
        else
            Nested.Holder.BackgroundTransparency = 1
            local S = Nested.Holder:FindFirstChildOfClass("UIStroke")
            if S then S.Transparency = 1 end
        end
        table.insert(Box.Elements, Nested)
        task.defer(function()
            Nested:Resize()
            Box:Resize()
        end)
        return Nested
    end
    Box.AddSubGroupbox = Box.AddGroupbox

    function Box:AddDrawnGroupbox(SubInfo: any)
        local Parsed: { [string]: any } = if typeof(SubInfo) == "table" then table.clone(SubInfo) else { Name = tostring(SubInfo or "Section") }
        Parsed.Boxed = true
        return Box:AddGroupbox(Parsed)
    end

    function Box:SetDescription(Text: string?)
        Box.Description = Text
        DescLabel.Text = Text or ""
        DescLabel.Visible = typeof(Text) == "string" and Text ~= ""
    end

    function Box:SetCollapsed(Collapsed: boolean)
        if Config.DisableCollapsing then
            return
        end
        Box.Collapsed = Collapsed == true
        Body.Visible = not Box.Collapsed
        Divider.Visible = not Box.Collapsed
        if CollapseBtn then
            Animator.Tween(CollapseBtn.Icon, { Rotation = if Box.Collapsed then 180 else 0 }, "Fast")
        end
    end

    function Box:ToggleCollapsed()
        Box:SetCollapsed(not Box.Collapsed)
    end

    function Box:SetMaxHeight(Height: number?)
        Box.MaxHeight = Height
        Box:Resize()
    end

    function Box:SetPoppedOut(Value: boolean, FloatPos: UDim2?)
        if not Box.PopOutEnabled or Box.Destroyed then
            return
        end
        local Target = Value == true
        if Box.PoppedOut == Target then
            return
        end

        if Target then
            Screen.Init()
            local Width = Box.PopOutWidth or math.max(240, math.floor(Card.AbsoluteSize.X / Library.DPIScale))
            local AbsPos = Card.AbsolutePosition
            local Inset = Services.GuiService:GetGuiInset()

            local Placeholder = Primitives.Glass({
                Name = "PopOutPlaceholder",
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = 0.65,
                Size = UDim2.new(1, 0, 0, 40),
                ZIndex = Slot.ZIndex + 1,
                Parent = Slot,
            }, Primitives.Radius.Card)
            Create.Padding(Placeholder, 0, 12, 0, 12)
            New("TextLabel", {
                Size = UDim2.new(1, -28, 1, 0),
                Text = Box.Name .. "  <font transparency='0.5'>(popped out)</font>",
                FontFace = "FontMedium",
                TextTransparency = 0.35,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = Placeholder.ZIndex + 1,
                Parent = Placeholder,
            })
            local DockBack = Primitives.IconButton({
                Icon = "minimize-2",
                Size = 22,
                IconSize = 12,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.fromScale(1, 0.5),
                ZIndex = Placeholder.ZIndex + 2,
                Parent = Placeholder,
                Callback = function()
                    Box:SetPoppedOut(false)
                end,
            })

            local Float = New("Frame", {
                Name = "PopOut_" .. tostring(Box.Name),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Position = FloatPos or UDim2.fromOffset(AbsPos.X, AbsPos.Y + Inset.Y),
                Size = UDim2.fromOffset(Width, 0),
                ZIndex = 5,
                Parent = Library.Layers.Floats,
            })
            local FloatScale = Screen.AddScale(Float)
            Card.Parent = Float

            if Groupbox.MakeDraggable then
                Groupbox.MakeDraggable(Float, Header, true)
            end

            Box.PopOutFloat = Float
            Box.PopOutScale = FloatScale
            Box.PopOutPlaceholder = Placeholder
            Box._DockBackBtn = DockBack
            Box.PoppedOut = true
            if PopOutBtn then
                PopOutBtn:SetIcon("minimize-2")
            end
        else
            Card.Parent = Slot
            if Box._DockBackBtn then
                Box._DockBackBtn:Destroy()
                Box._DockBackBtn = nil
            end
            if Box.PopOutPlaceholder then
                Box.PopOutPlaceholder:Destroy()
                Box.PopOutPlaceholder = nil
            end
            if Box.PopOutScale then
                Screen.RemoveScale(Box.PopOutScale)
                Box.PopOutScale = nil
            end
            if Box.PopOutFloat then
                Box.PopOutFloat:Destroy()
                Box.PopOutFloat = nil
            end
            Box.PoppedOut = false
            if PopOutBtn then
                PopOutBtn:SetIcon("maximize-2")
            end
        end
    end

    function Box:TogglePoppedOut()
        Box:SetPoppedOut(not Box.PoppedOut)
    end

    function Box:SetVisible(Visible: boolean)
        Box.Visible = Visible == true
        Slot.Visible = Box.Visible
        if Box.PopOutFloat then
            Box.PopOutFloat.Visible = Box.Visible
        end
    end

    function Box:Show() Box:SetVisible(true) end
    function Box:Hide() Box:SetVisible(false) end

    function Box:Destroy()
        if Box.Destroyed then
            return
        end
        if Box.PoppedOut then
            Box:SetPoppedOut(false)
        end
        Box.Destroyed = true
        for Index = #Box.Elements, 1, -1 do
            local E = Box.Elements[Index]
            if E and E.Destroy then E:Destroy() end
        end
        table.clear(Box.Elements)
        for Index = #Box.DependencyBoxes, 1, -1 do
            local D = Box.DependencyBoxes[Index]
            if D and D.Destroy then D:Destroy() end
        end
        table.clear(Box.DependencyBoxes)
        Cleanup:Clean()
        Slot:Destroy()
        if Tab and Tab.Groupboxes then
            Tab.Groupboxes[Config.Name] = nil
        end
    end

    if Groupbox.ContainerMeta then
        setmetatable(Box, Groupbox.ContainerMeta)
    end

    if Config.Collapsed and not Config.DisableCollapsing then
        Box:SetCollapsed(true)
    end

    if Tab and Tab.Groupboxes then
        Tab.Groupboxes[Config.Name] = Box
    end

    return Box
end

return Groupbox
