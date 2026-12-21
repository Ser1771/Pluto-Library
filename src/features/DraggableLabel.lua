--[[
    features/DraggableLabel
    Pluto Multi-Stat Frosted Draggable HUD Card (Library:AddDraggableLabel):
      - Header with Icon, Title, live Badge pill, and Lock indicator
      - Wrapping stat chips (AddItem / UpdateItem) + optional body text
      - Draggable with Descartes guides + resizable corner + SetLocked / SetVisible / ResetSize
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Theme = require("theme/Theme")
local Drag = require("window/Drag")
local Maid = require("core/Maid")

local New = Create.New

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

    local DefaultWidth = 280
    local Root = New("Frame", {
        Name = "PlutoHUD_" .. tostring(Idx),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Position = Cfg.Position or UDim2.fromOffset(20, 20),
        Size = Cfg.Size or UDim2.fromOffset(DefaultWidth, 0),
        Visible = Cfg.Visible ~= false,
        ZIndex = 12,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)
    Create.Corner(Root, 11)
    Create.Stroke(Root, "OutlineColor", 0.15, 1)
    Primitives.Shadow(Root, 36, 0.42)
    Theme.RegisterUIBlur(Root)
    Create.Padding(Root, 10, 12, 10, 12)
    Create.List(Root, Enum.FillDirection.Vertical, 7)

    -- Header
    local Header = New("Frame", {
        Name = "Header",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 22),
        LayoutOrder = 0,
        ZIndex = 13,
        Parent = Root,
    })
    Create.List(Header, Enum.FillDirection.Horizontal, 7, { VerticalAlignment = Enum.VerticalAlignment.Center })

    if Cfg.Icon then
        Icons.Create(Cfg.Icon, {
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "AccentColor",
            LayoutOrder = 0,
            ZIndex = 14,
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
        ZIndex = 14,
        Parent = Header,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleLbl })

    local BadgeLbl: TextLabel? = nil
    if Cfg.Badge and Cfg.Badge ~= "" then
        BadgeLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "AccentDim",
            Size = UDim2.fromOffset(0, 18),
            Text = Cfg.Badge,
            FontFace = "FontBold",
            TextColor3 = "AccentColor",
            TextSize = 9,
            LayoutOrder = 2,
            ZIndex = 14,
            Parent = Header,
        })
        Create.Corner(BadgeLbl :: TextLabel, 5)
        Create.Padding(BadgeLbl :: TextLabel, 0, 6, 0, 6)
    end

    local LockIcon = Icons.Create("lock", {
        Size = UDim2.fromOffset(12, 12),
        ImageColor3 = "MutedColor",
        Visible = Cfg.Locked == true,
        LayoutOrder = 3,
        ZIndex = 14,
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
        ZIndex = 13,
        Parent = Root,
    })

    -- Wrapping Stat Chips Container
    local ChipsWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 2,
        ZIndex = 13,
        Parent = Root,
    })
    Create.List(ChipsWrap, Enum.FillDirection.Horizontal, 6, { Wraps = true })

    local Locked = Cfg.Locked == true
    local ItemMap: { [string]: TextLabel } = {}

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
            ZIndex = 14,
            Parent = ChipsWrap,
        })
        Create.Corner(Chip, 6)
        Create.Stroke(Chip, "OutlineColor", 0.35, 1)
        Create.Padding(Chip, 0, 8, 0, 8)
        Create.List(Chip, Enum.FillDirection.Horizontal, 5, { VerticalAlignment = Enum.VerticalAlignment.Center })

        if Item.Icon then
            Icons.Create(Item.Icon, {
                Size = UDim2.fromOffset(12, 12),
                ImageColor3 = "AccentColor",
                LayoutOrder = 0,
                ZIndex = 15,
                Parent = Chip,
            })
        end

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = tostring(Item.Key) .. ":",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 11,
            LayoutOrder = 1,
            ZIndex = 15,
            Parent = Chip,
        })

        local ValLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = tostring(Item.Value or ""),
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 11,
            LayoutOrder = 2,
            ZIndex = 15,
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

    function Handle:SetVisible(V: boolean)
        Root.Visible = V == true
    end

    function Handle:SetLocked(V: boolean)
        Locked = V == true
        Handle.Locked = Locked
        LockIcon.Visible = Locked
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

    Drag.MakeDraggable(Root, Header, true)
    table.insert(Library.DraggableElements, Root)

    return Handle
end

return DraggableLabel
