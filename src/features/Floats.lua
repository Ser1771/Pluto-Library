--[[
    features/Floats
    Floating draggable liquid-glass widgets modeled on the mini floating cards
    in the visual reference:
      - Library:AddDraggableLabel
      - Library:AddDraggableButton
      - Library:AddDraggableImageButton
      - Library:AddDraggableMenu
      - Library:SetWatermark / Library:SetWatermarkVisibility (compat shims)
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Drag = require("window/Drag")

local New = Create.New

local Floats = {}

function Library:AddDraggableLabel(...: any)
    Screen.Init()
    local First = select(1, ...)
    local Text, Icon, IconPos
    if typeof(First) == "table" then
        Text = First.Text or ""
        Icon = First.Icon
        IconPos = string.lower(tostring(First.IconPosition or "left"))
    else
        Text = tostring(First or "")
        Icon = select(2, ...)
        IconPos = string.lower(tostring(select(3, ...) or "left"))
    end

    local Cleanup = Maid.new()

    local Card = Primitives.Glass({
        Name = "DraggableLabel",
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.12,
        Size = UDim2.fromOffset(0, 0),
        ZIndex = 3,
        Parent = Library.Layers.Floats,
    }, Primitives.Radius.Card)
    local Scale = Screen.AddScale(Card)
    Create.Padding(Card, 8, 14, 8, 14)
    Create.List(Card, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local IconImg = Icons.Create(Icon, {
        Size = UDim2.fromOffset(16, 16),
        Visible = Icon ~= nil and Icon ~= "",
        LayoutOrder = if IconPos == "right" then 2 else 0,
        ZIndex = 4,
        Parent = Card,
    })

    local Label = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        Text = Text,
        FontFace = "FontMedium",
        TextSize = 13,
        LayoutOrder = 1,
        ZIndex = 4,
        Parent = Card,
    })

    Drag.MakeDraggable(Card, Card, true)
    table.insert(Library.DraggableElements, Card)
    Drag.PlaceNonOverlapping(Card)

    local Obj = { Label = Card, Destroyed = false, Maid = Cleanup }

    function Obj:SetText(NewText: string)
        Label.Text = tostring(NewText)
    end

    function Obj:SetIcon(NewIcon: any)
        Icons.Apply(IconImg, NewIcon)
        IconImg.Visible = NewIcon ~= nil and NewIcon ~= ""
    end

    function Obj:SetIconPosition(Pos: string)
        IconImg.LayoutOrder = if string.lower(Pos) == "right" then 2 else 0
    end

    function Obj:SetVisible(Visible: boolean)
        Card.Visible = Visible == true
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        Screen.RemoveScale(Scale)
        local Idx = table.find(Library.DraggableElements, Card)
        if Idx then table.remove(Library.DraggableElements, Idx) end
        Card:Destroy()
    end

    return Obj
end

function Library:AddDraggableButton(...: any)
    Screen.Init()
    local First = select(1, ...)
    local Text, Callback, ExcludeScaling, ExcludeDragging
    if typeof(First) == "table" then
        Text = First.Text or "Button"
        Callback = First.Callback or First.Func
        ExcludeScaling = First.ExcludeScaling == true
        ExcludeDragging = First.ExcludeDragging == true
    else
        Text = tostring(First or "Button")
        Callback = select(2, ...)
        ExcludeScaling = select(3, ...) == true
        ExcludeDragging = select(4, ...) == true
    end

    local Cleanup = Maid.new()

    local Btn = New("TextButton", {
        Name = "DraggableButton",
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.1,
        Size = UDim2.fromOffset(0, 0),
        Text = "",
        ZIndex = 3,
        Parent = Library.Layers.Floats,
    })
    Create.Corner(Btn, Primitives.Radius.Card)
    Primitives.Rim(Btn)
    Create.Padding(Btn, 9, 16, 9, 16)
    local Scale = if not ExcludeScaling then Screen.AddScale(Btn) else nil

    local Label = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        Text = Text,
        FontFace = "FontSemi",
        TextSize = 13,
        ZIndex = 4,
        Parent = Btn,
    })

    local Obj = { Button = Btn, Destroyed = false, Maid = Cleanup }

    local PressPos: Vector2? = nil
    Cleanup:Connect(Btn.InputBegan, function(InputObj: InputObject)
        if Input.IsClick(InputObj) then
            PressPos = Btn.AbsolutePosition
            Animator.Press(Btn, true, 0.94)
        end
    end)
    Cleanup:Connect(Btn.InputEnded, function(InputObj: InputObject)
        if Input.IsClick(InputObj) then
            Animator.Press(Btn, false)
        end
    end)
    Cleanup:Connect(Btn.Activated, function()
        if PressPos and (Btn.AbsolutePosition - PressPos).Magnitude > 10 then
            return
        end
        Util.SafeCall(Callback, Obj)
    end)

    if not ExcludeDragging then
        Drag.MakeDraggable(Btn, Btn, true)
    end
    table.insert(Library.DraggableElements, Btn)
    Drag.PlaceNonOverlapping(Btn)

    function Obj:SetText(NewText: string)
        Label.Text = tostring(NewText)
    end

    function Obj:SetVisible(Visible: boolean)
        Btn.Visible = Visible == true
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        if Scale then Screen.RemoveScale(Scale) end
        local Idx = table.find(Library.DraggableElements, Btn)
        if Idx then table.remove(Library.DraggableElements, Idx) end
        Btn:Destroy()
    end

    return Obj
end

function Library:AddDraggableImageButton(...: any)
    Screen.Init()
    local First = select(1, ...)
    local Icon, IconSize, Callback, ExcludeScaling, ExcludeDragging
    if typeof(First) == "table" then
        Icon = First.Icon
        IconSize = First.IconSize or 22
        Callback = First.Callback or First.Func
        ExcludeScaling = First.ExcludeScaling == true
        ExcludeDragging = First.ExcludeDragging == true
    else
        Icon = First
        IconSize = select(2, ...) or 22
        Callback = select(3, ...)
        ExcludeScaling = select(4, ...) == true
        ExcludeDragging = select(5, ...) == true
    end

    local Cleanup = Maid.new()

    local Btn = New("TextButton", {
        Name = "DraggableImageButton",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.1,
        Size = UDim2.fromOffset(IconSize + 16, IconSize + 16),
        Text = "",
        ZIndex = 3,
        Parent = Library.Layers.Floats,
    })
    Create.Corner(Btn, Primitives.Radius.Card)
    Primitives.Rim(Btn)
    local Scale = if not ExcludeScaling then Screen.AddScale(Btn) else nil

    local Img = Icons.Create(Icon, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(IconSize, IconSize),
        ZIndex = 4,
        Parent = Btn,
    })

    local Obj = { Button = Btn, Destroyed = false, Maid = Cleanup }

    local PressPos: Vector2? = nil
    Cleanup:Connect(Btn.InputBegan, function(InputObj: InputObject)
        if Input.IsClick(InputObj) then
            PressPos = Btn.AbsolutePosition
            Animator.Press(Btn, true, 0.92)
        end
    end)
    Cleanup:Connect(Btn.InputEnded, function(InputObj: InputObject)
        if Input.IsClick(InputObj) then
            Animator.Press(Btn, false)
        end
    end)
    Cleanup:Connect(Btn.Activated, function()
        if PressPos and (Btn.AbsolutePosition - PressPos).Magnitude > 10 then
            return
        end
        Util.SafeCall(Callback, Obj)
    end)

    if not ExcludeDragging then
        Drag.MakeDraggable(Btn, Btn, true)
    end
    table.insert(Library.DraggableElements, Btn)
    Drag.PlaceNonOverlapping(Btn)

    function Obj:SetIcon(NewIcon: any) Icons.Apply(Img, NewIcon) end
    function Obj:SetIconSize(Size: number)
        Img.Size = UDim2.fromOffset(Size, Size)
        Btn.Size = UDim2.fromOffset(Size + 16, Size + 16)
    end
    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        if Scale then Screen.RemoveScale(Scale) end
        local Idx = table.find(Library.DraggableElements, Btn)
        if Idx then table.remove(Library.DraggableElements, Idx) end
        Btn:Destroy()
    end

    return Obj
end

function Library:AddDraggableMenu(Name: string)
    Screen.Init()
    local Card = Primitives.Glass({
        Name = "DraggableMenu_" .. tostring(Name),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.1,
        Size = UDim2.fromOffset(0, 0),
        ZIndex = 3,
        Parent = Library.Layers.Floats,
    }, Primitives.Radius.Card)
    Screen.AddScale(Card)
    Create.List(Card, Enum.FillDirection.Vertical, 0)

    local TitleLabel = New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 32),
        Text = Name,
        FontFace = "FontBold",
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = Card,
    })
    local TitlePadding = Create.Padding(TitleLabel, 0, 12, 0, 12)

    local Divider = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.6,
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 4,
        Parent = Card,
    })

    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 0),
        ZIndex = 4,
        Parent = Card,
    })
    Create.Padding(Body, 8, 10, 10, 10)
    Create.List(Body, Enum.FillDirection.Vertical, 6)

    Drag.MakeDraggable(Card, TitleLabel, true)
    table.insert(Library.DraggableElements, Card)
    Drag.PlaceNonOverlapping(Card)

    return Card, Body, TitleLabel, Divider, TitlePadding
end

-- Watermark compatibility shims
local Watermark: any = nil
function Library:SetWatermark(Text: string)
    if not Watermark or Watermark.Destroyed then
        Watermark = Library:AddDraggableLabel(Text)
    else
        Watermark:SetText(Text)
    end
end

function Library:SetWatermarkVisibility(Visible: boolean)
    if not Watermark or Watermark.Destroyed then
        Watermark = Library:AddDraggableLabel("")
    end
    Watermark:SetVisible(Visible == true)
end

return Floats
