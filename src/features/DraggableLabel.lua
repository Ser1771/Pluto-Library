--[[
    features/DraggableLabel
    Compact Multi-Stat Frosted Draggable HUD Card (Library:AddDraggableLabel):
      - Compact HUD proportions (218px PC / 188px Mobile) with deterministic height
        (zero AutomaticSize + Shadow feedback explosion!)
      - Header collapse chevron (:SetCollapsed / :ToggleCollapsed)
      - Lock toggle (:SetLocked) that blocks dragging & resizing
      - Right / Left / Bottom edge + Bottom-Right corner resizing (double-tap grip to reset)
      - Crisp wrapping stat chips (AddItem / UpdateItem) + optional body text
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Drag = require("window/Drag")
local Maid = require("core/Maid")

local New = Create.New
local UserInputService = Services.UserInputService

local DraggableLabel = {}

function Library:AddDraggableLabel(First: any, Second: any?)
    Screen.Init()
    local Idx: string
    local Cfg: { [string]: any }
    if typeof(First) == "table" then
        Cfg = First
        Idx = tostring(First.Title or "HUD")
    elseif typeof(Second) == "table" then
        Idx = tostring(First or "HUD")
        Cfg = Second
    else
        Idx = tostring(First or "HUD")
        Cfg = { Title = Idx, Icon = Second }
    end
    local Cleanup = Maid.new()

    local OkInset, TL = pcall(Services.GuiService.GetGuiInset, Services.GuiService)
    local TopY = if OkInset and typeof(TL) == "Vector2" then math.max(10, TL.Y + 6) else (if Library.IsMobile then 42 else 12)

    local DefaultW = if Library.IsMobile then 166 else 196
    local HeaderH = 22
    local PadX = 8
    local PadY = 5

    -- Small compact rectangle in the top-left corner
    local Root = New("Frame", {
        Name = "PlutoHUD_" .. tostring(Idx),
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.fromOffset(14, TopY),
        Size = Cfg.Size or UDim2.fromOffset(DefaultW, HeaderH + 26),
        Visible = Cfg.Visible ~= false,
        ZIndex = 14,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)

    local Card = New("Frame", {
        Name = "Card",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 15,
        Parent = Root,
    })
    Create.Corner(Card, 8)
    Primitives.Shadow(if Primitives.HasNativeUIShadow then Card else Root, 22, 0.44)
    Primitives.Bevel(Card, 0.88)
    Theme.RegisterUIBlur(Card)

    -- Header Bar (always visible, fixed height, drag handle)
    local Header = New("TextButton", {
        Name = "Header",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, HeaderH),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 17,
        Parent = Card,
    })
    Create.Padding(Header, 0, 8, 0, PadX)
    Create.List(Header, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local HeaderIcon = Icons.Create(Cfg.Icon, {
        Size = UDim2.fromOffset(13, 13),
        ImageColor3 = "AccentColor",
        Visible = Cfg.Icon ~= nil and Cfg.Icon ~= "",
        LayoutOrder = 0,
        ZIndex = 18,
        Parent = Header,
    })

    local TitleLbl = New("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        Text = Cfg.Title or tostring(Idx),
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        ZIndex = 18,
        Parent = Header,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleLbl })

    local BadgeWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = "AccentDim",
        Size = UDim2.fromOffset(0, 16),
        Visible = typeof(Cfg.Badge) == "string" and Cfg.Badge ~= "",
        LayoutOrder = 2,
        ZIndex = 18,
        Parent = Header,
    })
    Create.Corner(BadgeWrap, 5)
    Create.Padding(BadgeWrap, 0, 5, 0, 5)
    Create.List(BadgeWrap, Enum.FillDirection.Horizontal, 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
    local BadgeLbl = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        Text = Cfg.Badge or "",
        FontFace = "FontBold",
        TextColor3 = "AccentColor",
        TextSize = 9,
        TextWrapped = false,
        ZIndex = 19,
        Parent = BadgeWrap,
    })

    local LockIcon = Icons.Create("lock", {
        Size = UDim2.fromOffset(11, 11),
        ImageColor3 = "MutedColor",
        Visible = Cfg.Locked == true,
        LayoutOrder = 3,
        ZIndex = 18,
        Parent = Header,
    })

    local CollapseBtn = Primitives.IconButton({
        Icon = "chevron-down",
        Size = 18,
        IconSize = 11,
        Filled = false,
        LayoutOrder = 4,
        ZIndex = 18,
        Parent = Header,
    })
    Cleanup:Give(CollapseBtn)

    -- Collapsible Body
    local Body = New("Frame", {
        Name = "Body",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, HeaderH),
        Size = UDim2.new(1, 0, 1, -HeaderH),
        ClipsDescendants = true,
        ZIndex = 16,
        Parent = Card,
    })
    Create.Padding(Body, 1, PadX, PadY, PadX)
    local BodyList = Create.List(Body, Enum.FillDirection.Vertical, 4)

    -- Optional compact single-line subtitle so card stays a clean horizontal rectangle
    local TextLbl = New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 14),
        Text = Cfg.Text or "",
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 10,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextWrapped = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = typeof(Cfg.Text) == "string" and Cfg.Text ~= "",
        LayoutOrder = 0,
        ZIndex = 17,
        Parent = Body,
    })

    -- Wrapping Stat Chips
    local ChipsWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 1,
        ZIndex = 17,
        Parent = Body,
    })
    Create.List(ChipsWrap, Enum.FillDirection.Horizontal, 5, { Wraps = true })

    local Locked = Cfg.Locked == true
    local Collapsed = Cfg.Collapsed == true
    local Resizable = Cfg.Resizable ~= false
    local CustomHeight: number? = if Cfg.Size and Cfg.Size.Y.Offset > 0 then Cfg.Size.Y.Offset else nil
    local ItemMap: { [string]: TextLabel } = {}

    local function SyncHeight()
        Body.Visible = not Collapsed
        if Collapsed then
            Root.Size = UDim2.fromOffset(Root.Size.X.Offset, HeaderH)
            return
        end
        if CustomHeight then
            Root.Size = UDim2.fromOffset(Root.Size.X.Offset, math.max(HeaderH + 28, CustomHeight))
            return
        end
        local Scale = math.max(0.25, Library.DPIScale)
        local ContentH = BodyList.AbsoluteContentSize.Y / Scale
        local TargetH = HeaderH + math.ceil(ContentH) + PadY + 2
        Root.Size = UDim2.fromOffset(Root.Size.X.Offset, math.max(HeaderH + 22, TargetH))
    end

    Cleanup:Give(BodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if not CustomHeight and not Collapsed then
            SyncHeight()
        end
    end))

    -- Lock-aware smooth dragging (PC + Touch)
    local Dragging = false
    local ActiveInput: InputObject? = nil
    local StartMouse = Vector2.zero
    local StartPos = UDim2.new()

    Cleanup:Give(Header.InputBegan:Connect(function(I: InputObject)
        if Locked or not Input.IsClick(I) then return end
        Dragging = true
        ActiveInput = I
        StartMouse = Vector2.new(I.Position.X, I.Position.Y)
        StartPos = Root.Position
    end))
    Cleanup:Give(UserInputService.InputChanged:Connect(function(I: InputObject)
        if not Dragging or Locked or not Input.IsMove(I) then return end
        local Delta = Vector2.new(I.Position.X, I.Position.Y) - StartMouse
        Root.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + Delta.X, StartPos.Y.Scale, StartPos.Y.Offset + Delta.Y)
    end))
    Cleanup:Give(UserInputService.InputEnded:Connect(function(I: InputObject)
        if Dragging and (I == ActiveInput or I.UserInputType == Enum.UserInputType.MouseButton1 or I.UserInputType == Enum.UserInputType.Touch) then
            Dragging = false
            ActiveInput = nil
        end
    end))

    -- Compact Edge & Corner Resize Handles (Right, Left, Bottom, BottomRight)
    local EdgeHandles: { TextButton } = {}
    local function AddEdge(Name: string, Mode: any, Anchor: Vector2, Pos: UDim2, Size: UDim2, BarSize: UDim2?)
        local Btn = New("TextButton", {
            Name = Name,
            AnchorPoint = Anchor,
            Position = Pos,
            Size = Size,
            BackgroundTransparency = 1,
            Text = "",
            Visible = Resizable and not Locked,
            ZIndex = 22,
            Parent = Root,
        })
        local Bar: Frame? = nil
        if BarSize then
            Bar = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = BarSize,
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                ZIndex = 23,
                Parent = Btn,
            })
            Create.Corner(Bar :: Frame, "full")
        end

        local IsHover, IsDrag = false, false
        local function PaintBar()
            if Bar then
                Animator.Tween(Bar, { BackgroundTransparency = if IsDrag then 0.1 elseif IsHover then 0.4 else 1 }, "Fast")
            end
        end
        Btn.MouseEnter:Connect(function() IsHover = true; PaintBar() end)
        Btn.MouseLeave:Connect(function() IsHover = false; PaintBar() end)

        -- Custom min size clamp for compact HUD card (150x56)
        local SavedMin = Library.MinSize
        Drag.MakeResizable(Root, Btn, function()
            if Mode == "Bottom" or Mode == "BottomRight" then
                CustomHeight = math.max(HeaderH + 26, Root.Size.Y.Offset)
            end
            if Root.Size.X.Offset < 150 then
                Root.Size = UDim2.fromOffset(150, Root.Size.Y.Offset)
            end
            if not CustomHeight and not Collapsed then
                task.defer(SyncHeight)
            end
        end, Mode, function(Active)
            IsDrag = Active
            PaintBar()
            if Active then
                SavedMin = Library.MinSize
                Library.MinSize = Vector2.new(150, HeaderH + 26)
            else
                Library.MinSize = SavedMin
            end
        end)

        table.insert(EdgeHandles, Btn)
        return Btn
    end

    AddEdge("HudRight", "Right", Vector2.new(1, 0), UDim2.new(1, 3, 0, 8), UDim2.new(0, 8, 1, -16), UDim2.new(0, 2, 0.5, 0))
    AddEdge("HudLeft", "Left", Vector2.new(0, 0), UDim2.new(0, -3, 0, 8), UDim2.new(0, 8, 1, -16), UDim2.new(0, 2, 0.5, 0))
    local BotEdge = AddEdge("HudBottom", "Bottom", Vector2.new(0, 1), UDim2.new(0, 8, 1, 3), UDim2.new(1, -16, 0, 8), UDim2.new(0.5, 0, 0, 2))
    AddEdge("HudCorner", "BottomRight", Vector2.new(1, 1), UDim2.new(1, 3, 1, 3), UDim2.fromOffset(14, 14), nil)

    -- Double-tap bottom edge to reset auto-height
    local LastBotTap = 0
    Cleanup:Give(BotEdge.MouseButton1Click:Connect(function()
        local Now = os.clock()
        if Now - LastBotTap < 0.35 then
            CustomHeight = nil
            SyncHeight()
        end
        LastBotTap = Now
    end))

    local Handle = {
        Frame = Root,
        Locked = Locked,
        Collapsed = Collapsed,
        Maid = Cleanup,
    }

    local ItemChips: { [string]: Frame } = {}

    -- Compact Stat Chip (20px tall)
    function Handle:AddItem(Item: { Key: string, Value: string, Icon: string? })
        local Key = tostring(Item.Key)
        if ItemChips[Key] then
            Handle:UpdateItem(Key, tostring(Item.Value or ""))
            return ItemMap[Key]
        end
        local Chip = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Size = UDim2.fromOffset(0, 20),
            ZIndex = 18,
            Parent = ChipsWrap,
        })
        Create.Corner(Chip, 5)
        Create.Padding(Chip, 0, 6, 0, 6)
        Create.List(Chip, Enum.FillDirection.Horizontal, 4, { VerticalAlignment = Enum.VerticalAlignment.Center })

        if Item.Icon then
            Icons.Create(Item.Icon, {
                Size = UDim2.fromOffset(11, 11),
                ImageColor3 = "AccentColor",
                LayoutOrder = 0,
                ZIndex = 19,
                Parent = Chip,
            })
        end

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = Key .. ":",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextWrapped = false,
            LayoutOrder = 1,
            ZIndex = 19,
            Parent = Chip,
        })

        local ValLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = tostring(Item.Value or ""),
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 10,
            TextWrapped = false,
            LayoutOrder = 2,
            ZIndex = 19,
            Parent = Chip,
        })
        ItemMap[Key] = ValLbl
        ItemChips[Key] = Chip
        task.defer(SyncHeight)
        return ValLbl
    end

    function Handle:UpdateItem(Key: string, Value: any)
        local K = tostring(Key)
        local Lbl = ItemMap[K]
        if Lbl then
            Lbl.Text = tostring(Value)
        else
            Handle:AddItem({ Key = K, Value = tostring(Value) })
        end
    end

    function Handle:RemoveItem(Key: string)
        local K = tostring(Key)
        if ItemChips[K] then
            ItemChips[K]:Destroy()
            ItemChips[K] = nil
        end
        ItemMap[K] = nil
        task.defer(SyncHeight)
    end

    function Handle:ClearItems()
        for _, Chip in ItemChips do
            Chip:Destroy()
        end
        table.clear(ItemChips)
        table.clear(ItemMap)
        task.defer(SyncHeight)
    end

    function Handle:SetItems(Items: { { Key: string, Value: any, Icon: string? } })
        Handle:ClearItems()
        for _, Item in (Items or {}) do
            Handle:AddItem(Item)
        end
    end

    function Handle:SetText(Text: any)
        local Str = if Text ~= nil then tostring(Text) else ""
        TextLbl.Text = Str
        TextLbl.Visible = Str ~= ""
        task.defer(SyncHeight)
    end

    -- Flexible SetValue:
    --   HUD:SetValue("FPS", "144")                  -> updates stat chip
    --   HUD:SetValue({ FPS = "144", Ping = "18ms" }) -> batch-updates chips
    --   HUD:SetValue("Status: Farming")              -> sets body text
    function Handle:SetValue(FirstArg: any, SecondArg: any?)
        if SecondArg ~= nil then
            Handle:UpdateItem(tostring(FirstArg), SecondArg)
        elseif typeof(FirstArg) == "table" then
            for K, V in FirstArg do
                Handle:UpdateItem(tostring(K), V)
            end
        else
            Handle:SetText(FirstArg)
        end
    end

    function Handle:SetTitle(Title: string)
        TitleLbl.Text = tostring(Title)
    end

    function Handle:SetBadge(Text: string?)
        local Str = if Text ~= nil then tostring(Text) else ""
        BadgeLbl.Text = Str
        BadgeWrap.Visible = Str ~= ""
    end

    function Handle:SetIcon(IconName: any)
        Icons.Apply(HeaderIcon, IconName)
        HeaderIcon.Visible = IconName ~= nil and IconName ~= ""
    end

    function Handle:SetCollapsed(State: boolean)
        Collapsed = State == true
        Handle.Collapsed = Collapsed
        Animator.Tween(CollapseBtn.Icon, { Rotation = if Collapsed then -90 else 0 }, "Bounce")
        SyncHeight()
    end

    function Handle:ToggleCollapsed()
        Handle:SetCollapsed(not Collapsed)
    end

    function Handle:SetVisible(V: boolean)
        Root.Visible = V == true
        if V then task.defer(SyncHeight) end
    end

    function Handle:SetLocked(V: boolean)
        Locked = V == true
        Handle.Locked = Locked
        LockIcon.Visible = Locked
        if Locked then Dragging = false end
        for _, B in EdgeHandles do
            B.Visible = Resizable and not Locked
        end
    end

    function Handle:SetSize(NewSize: UDim2)
        CustomHeight = if NewSize.Y.Offset > 0 then NewSize.Y.Offset else nil
        Root.Size = NewSize
        SyncHeight()
    end

    function Handle:ResetSize()
        CustomHeight = nil
        Root.Size = UDim2.fromOffset(DefaultW, HeaderH + 36)
        SyncHeight()
    end

    function Handle:SetResizable(V: boolean)
        Resizable = V == true
        for _, B in EdgeHandles do
            B.Visible = Resizable and not Locked
        end
    end

    function Handle:Destroy()
        Cleanup:Clean()
        local i = table.find(Library.DraggableElements, Root)
        if i then table.remove(Library.DraggableElements, i) end
        Root:Destroy()
    end

    CollapseBtn.Button.Activated:Connect(function()
        Handle:ToggleCollapsed()
    end)

    for _, Item in (Cfg.Items or {}) do
        Handle:AddItem(Item)
    end

    if Collapsed then CollapseBtn.Icon.Rotation = -90 end
    task.defer(SyncHeight)
    task.delay(0.06, SyncHeight)

    table.insert(Library.DraggableElements, Root)
    return Handle
end

return DraggableLabel
