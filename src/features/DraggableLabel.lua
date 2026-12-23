--[[
    features/DraggableLabel
    Pluto Multi-Stat Frosted Draggable HUD Card (Library:AddDraggableLabel):
      - Clean separation of Shadow/Card shell and Body layout (fixes Shadow-in-UIListLayout bug!)
      - Reliable AutomaticSize.XY stat chips (fixes 0px text collapse on PC & Mobile!)
      - Real Lock support (SetLocked genuinely prevents dragging!) + SetSize / ResetSize / SetVisible
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Theme = require("theme/Theme")
local Input = require("core/Input")
local Maid = require("core/Maid")

local New = Create.New
local UserInputService = Services.UserInputService

local DraggableLabel = {}

function Library:AddDraggableLabel(Idx: string, Config: {
    Title: string?,
    Badge: string?,
    Icon: string?,
    Text: string?,
    Position: UDim2?,
    Size: UDim2?,
    Visible: boolean?,
    Locked: boolean?,
    Resizable: boolean?,
    Items: { { Key: string, Value: string, Icon: string? } }?,
}?)
    Screen.Init()
    local Cfg = Config or {}
    local Cleanup = Maid.new()

    local DefaultWidth = if Library.IsMobile then 240 else 280
    local Root = New("Frame", {
        Name = "PlutoHUD_" .. tostring(Idx),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.fromOffset(20, 66),
        Size = Cfg.Size or UDim2.fromOffset(DefaultWidth, 0),
        Visible = Cfg.Visible ~= false,
        ZIndex = 14,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)

    -- Card background (no UIListLayout directly on shadow-hosting frame!)
    local Card = New("Frame", {
        Name = "Card",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.fromScale(1, 0),
        ZIndex = 15,
        Parent = Root,
    })
    Create.Corner(Card, 11)
    Primitives.Shadow(if Primitives.HasNativeUIShadow then Card else Root, 28, 0.42)
    Primitives.Bevel(Card, 0.88)
    Theme.RegisterUIBlur(Card)

    local Body = New("Frame", {
        Name = "Body",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 16,
        Parent = Card,
    })
    Create.Padding(Body, 10, 12, 11, 12)
    Create.List(Body, Enum.FillDirection.Vertical, 7)

    -- Header (drag handle)
    local Header = New("TextButton", {
        Name = "Header",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 22),
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = 0,
        ZIndex = 17,
        Parent = Body,
    })
    Create.List(Header, Enum.FillDirection.Horizontal, 7, { VerticalAlignment = Enum.VerticalAlignment.Center })

    if Cfg.Icon then
        Icons.Create(Cfg.Icon, {
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "AccentColor",
            LayoutOrder = 0,
            ZIndex = 18,
            Parent = Header,
        })
    end

    local TitleLbl = New("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        Text = Cfg.Title or tostring(Idx),
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        ZIndex = 18,
        Parent = Header,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleLbl })

    if Cfg.Badge and Cfg.Badge ~= "" then
        local BadgeWrap = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "AccentDim",
            Size = UDim2.fromOffset(0, 18),
            LayoutOrder = 2,
            ZIndex = 18,
            Parent = Header,
        })
        Create.Corner(BadgeWrap, 5)
        Create.Padding(BadgeWrap, 0, 6, 0, 6)
        Create.List(BadgeWrap, Enum.FillDirection.Horizontal, 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = Cfg.Badge,
            FontFace = "FontBold",
            TextColor3 = "AccentColor",
            TextSize = 9,
            TextWrapped = false,
            ZIndex = 19,
            Parent = BadgeWrap,
        })
    end

    local LockIcon = Icons.Create("lock", {
        Size = UDim2.fromOffset(12, 12),
        ImageColor3 = "MutedColor",
        Visible = Cfg.Locked == true,
        LayoutOrder = 3,
        ZIndex = 18,
        Parent = Header,
    })

    -- Optional description text
    local TextLbl = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Cfg.Text or "",
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = typeof(Cfg.Text) == "string" and Cfg.Text ~= "",
        LayoutOrder = 1,
        ZIndex = 17,
        Parent = Body,
    })

    -- Wrapping Stat Chips Container
    local ChipsWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 2,
        ZIndex = 17,
        Parent = Body,
    })
    Create.List(ChipsWrap, Enum.FillDirection.Horizontal, 6, { Wraps = true })

    local Locked = Cfg.Locked == true
    local ItemMap: { [string]: TextLabel } = {}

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

    local Handle = {
        Frame = Root,
        Locked = Locked,
        Maid = Cleanup,
    }

    function Handle:AddItem(Item: { Key: string, Value: string, Icon: string? })
        local Chip = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Size = UDim2.fromOffset(0, 24),
            ZIndex = 18,
            Parent = ChipsWrap,
        })
        Create.Corner(Chip, 6)
        Create.Padding(Chip, 0, 8, 0, 8)
        Create.List(Chip, Enum.FillDirection.Horizontal, 5, { VerticalAlignment = Enum.VerticalAlignment.Center })

        if Item.Icon then
            Icons.Create(Item.Icon, {
                Size = UDim2.fromOffset(12, 12),
                ImageColor3 = "AccentColor",
                LayoutOrder = 0,
                ZIndex = 19,
                Parent = Chip,
            })
        end

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = tostring(Item.Key) .. ":",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 11,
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
            TextSize = 11,
            TextWrapped = false,
            LayoutOrder = 2,
            ZIndex = 19,
            Parent = Chip,
        })
        ItemMap[Item.Key] = ValLbl
        return ValLbl
    end

    function Handle:UpdateItem(Key: string, Value: string)
        local Lbl = ItemMap[Key]
        if Lbl then
            Lbl.Text = tostring(Value)
        else
            Handle:AddItem({ Key = Key, Value = tostring(Value) })
        end
    end

    function Handle:SetText(Text: string)
        TextLbl.Text = tostring(Text)
        TextLbl.Visible = Text ~= ""
    end

    function Handle:SetVisible(V: boolean) Root.Visible = V == true end

    function Handle:SetLocked(V: boolean)
        Locked = V == true
        Handle.Locked = Locked
        LockIcon.Visible = Locked
        if Locked then Dragging = false end
    end

    function Handle:SetSize(NewSize: UDim2)
        Root.AutomaticSize = Enum.AutomaticSize.None
        Root.Size = NewSize
    end

    function Handle:ResetSize()
        Root.AutomaticSize = Enum.AutomaticSize.Y
        Root.Size = UDim2.fromOffset(DefaultWidth, 0)
    end

    function Handle:SetResizable(_V: boolean) end

    function Handle:Destroy()
        Cleanup:Clean()
        local i = table.find(Library.DraggableElements, Root)
        if i then table.remove(Library.DraggableElements, i) end
        Root:Destroy()
    end

    for _, Item in (Cfg.Items or {}) do
        Handle:AddItem(Item)
    end

    table.insert(Library.DraggableElements, Root)
    return Handle
end

return DraggableLabel
