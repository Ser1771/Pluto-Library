--[[
    render/Primitives
    Zen Library matte charcoal-noir cards, subtle hairline borders, crimson
    accent buttons and rounded icon controls.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local Primitives = {}

Primitives.Radius = {
    Window = 16,
    Panel = 12,
    Card = 10,
    Control = 8,
    Small = 6,
}

function Primitives.Rim(Parent: GuiObject, _Strength: number?): UIStroke
    return New("UIStroke", {
        Color = "OutlineColor",
        Transparency = 1,
        Thickness = 1,
        Parent = Parent,
    })
end

function Primitives.Sheen(_Parent: GuiObject, _Amount: number?): UIGradient?
    return nil
end

function Primitives.Bevel(Parent: GuiObject, Transparency: number?): Frame
    local Line = New("Frame", {
        Name = "TopBevel",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.new(0.92, 0, 0, 1),
        BackgroundColor3 = "WhiteColor",
        BackgroundTransparency = Transparency or 0.9,
        BorderSizePixel = 0,
        ZIndex = (Parent.ZIndex or 1) + 2,
        Parent = Parent,
    })
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.25, 0),
            NumberSequenceKeypoint.new(0.75, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = Line,
    })
    return Line
end

function Primitives.Glass(Properties: { [any]: any }, Radius: number?): Frame
    local Props = Properties
    if Props.BackgroundColor3 == nil then Props.BackgroundColor3 = "PanelColor" end
    if Props.BackgroundTransparency == nil then Props.BackgroundTransparency = "PanelTransparency" end
    local ClassName = Props.ClassName or "Frame"
    Props.ClassName = nil
    local Frame = New(ClassName, Props)
    Create.Corner(Frame, Radius or Primitives.Radius.Card)
    Primitives.Rim(Frame)
    Primitives.Bevel(Frame, 0.92)
    return Frame
end

-- Detect once whether native Roblox UIShadow is available on this client
local HasNativeUIShadow = pcall(function()
    local Test = Instance.new("UIShadow")
    Test:Destroy()
end)
Primitives.HasNativeUIShadow = HasNativeUIShadow

-- Native Roblox UIShadow (matches parent shape/UICorner cleanly) with dual-layer ImageLabel fallback
function Primitives.Shadow(Parent: GuiObject, Spread: number?, Transparency: number?): Instance
    local Size = Spread or 36
    local BaseT = Transparency or 0.42
    Library._Shadows = Library._Shadows or {}

    if HasNativeUIShadow then
        local Ok, Shadow = pcall(Instance.new, "UIShadow")
        if Ok and Shadow then
            pcall(function()
                local S: any = Shadow
                S.Color = Color3.new(0, 0, 0)
                S.BlurRadius = UDim.new(0, math.clamp(math.floor(Size * 0.48), 8, 32))
                S.Spread = UDim2.fromOffset(2, 2)
                S.Offset = UDim2.fromOffset(0, 4)
                S.Transparency = math.clamp(BaseT, 0.15, 0.85)
                S.Inset = false
                S.ShowBehindParent = true
                S.Enabled = Library.ShowShadow ~= false
            end)
            Shadow.Name = "PlutoShadow"
            Shadow.Parent = Parent
            table.insert(Library._Shadows, Shadow)
            return Shadow
        end
    end

    local Ambient = New("ImageLabel", {
        Name = "AmbientShadow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 6),
        Size = UDim2.new(1, Size + 18, 1, Size + 18),
        Image = "rbxassetid://6015897843",
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = math.clamp(BaseT + 0.16, 0, 0.92),
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Visible = Library.ShowShadow ~= false,
        ZIndex = 0,
        Parent = Parent,
    })
    table.insert(Library._Shadows, Ambient)

    local Contact = New("ImageLabel", {
        Name = "ContactShadow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 2),
        Size = UDim2.new(1, math.max(18, math.floor(Size * 0.55)), 1, math.max(18, math.floor(Size * 0.55))),
        Image = "rbxassetid://6015897843",
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = BaseT,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Visible = Library.ShowShadow ~= false,
        ZIndex = 0,
        Parent = Parent,
    })
    table.insert(Library._Shadows, Contact)
    return Contact
end

function Primitives.IconButton(Options: { [string]: any })
    local Size = Options.Size or 28
    local Filled = Options.Filled ~= false
    local Cleanup = Maid.new()

    local Button = New("TextButton", {
        Name = Options.Name or "IconButton",
        AnchorPoint = Options.AnchorPoint or Vector2.zero,
        Position = Options.Position or UDim2.new(),
        Size = UDim2.fromOffset(Size, Size),
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = if Filled then 0 else 1,
        LayoutOrder = Options.LayoutOrder or 0,
        ZIndex = Options.ZIndex or 1,
        Parent = Options.Parent,
    })
    Create.Corner(Button, if Options.Round == false then Primitives.Radius.Control else "full")
    local Stroke = if Filled then Create.Stroke(Button) else nil

    local IconSize = Options.IconSize or math.floor(Size * 0.52)
    local Glyph = Icons.Create(Options.Icon, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(IconSize, IconSize),
        ImageColor3 = "MutedColor",
        ZIndex = (Options.ZIndex or 1) + 1,
        Parent = Button,
    })

    local Object = { Button = Button, Icon = Glyph, Stroke = Stroke, Active = false, Maid = Cleanup }

    local Hovered = false
    local function Paint()
        local Accent: Color3 = Theme.Get("AccentColor")
        local Panel: Color3 = Theme.Get("PanelColor")
        local Main: Color3 = Theme.Get("MainColor")
        if Object.Active then
            Animator.Tween(Button, { BackgroundColor3 = Theme.Get("AccentDim"), BackgroundTransparency = 0 }, "Fast")
            Animator.Tween(Glyph, { ImageColor3 = Accent, ImageTransparency = 0 }, "Fast")
            if Stroke then Animator.Tween(Stroke, { Color = Accent, Transparency = 0.35 }, "Fast") end
        elseif Filled then
            Animator.Tween(Button, { BackgroundColor3 = if Hovered then Main else Panel, BackgroundTransparency = 0 }, "Fast")
            Animator.Tween(Glyph, { ImageColor3 = if Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor"), ImageTransparency = 0 }, "Fast")
            if Stroke then Animator.Tween(Stroke, { Color = Theme.Get("OutlineColor"), Transparency = Theme.Get("StrokeTransparency") }, "Fast") end
        else
            Animator.Tween(Button, { BackgroundColor3 = Main, BackgroundTransparency = if Hovered then 0.25 else 1 }, "Fast")
            Animator.Tween(Glyph, { ImageColor3 = if Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor"), ImageTransparency = 0 }, "Fast")
        end
    end

    Input.Track(Button, {
        Hover = function(V) Hovered = V; Paint() end,
        Press = function(V) Animator.Press(Button, V, 0.9) end,
        Click = function() if Options.Callback then Util.SafeCall(Options.Callback, Object) end end,
    }, Cleanup)
    Cleanup:Give(Theme.OnUpdate(Paint))
    Paint()

    function Object:SetIcon(Name: any) Icons.Apply(Glyph, Name) end
    function Object:SetActive(Value: boolean) Object.Active = Value == true; Paint() end
    function Object:Destroy() Cleanup:Clean(); Button:Destroy() end
    return Object
end

function Primitives.PillButton(Options: { [string]: any })
    local Cleanup = Maid.new()
    local Height = Options.Height or 30

    local Button = New("TextButton", {
        AutomaticSize = if Options.Width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
        Size = UDim2.new(if Options.Width == "fill" then 1 else 0, if typeof(Options.Width) == "number" then Options.Width else 0, 0, Height),
        LayoutOrder = Options.LayoutOrder or 0,
        ZIndex = Options.ZIndex or 1,
        Parent = Options.Parent,
    })
    Create.Corner(Button, Primitives.Radius.Control)
    Create.Padding(Button, 0, 14, 0, 14)
    Create.List(Button, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center })
    local Stroke = Create.Stroke(Button)

    local Glyph = Icons.Create(Options.Icon, { Size = UDim2.fromOffset(14, 14), Visible = Options.Icon ~= nil, LayoutOrder = 0, ZIndex = Options.ZIndex or 1, Parent = Button })
    local Label = New("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Text = Options.Text or "Button", FontFace = "FontSemi", TextSize = 12, LayoutOrder = 1, ZIndex = Options.ZIndex or 1, Parent = Button })

    local Object = { Button = Button, Label = Label, Icon = Glyph, Variant = Options.Variant or "Secondary", Disabled = false, Maid = Cleanup }

    local Hovered = false
    local function Paint()
        local Variant = Object.Variant
        local Accent: Color3 = Theme.Get("AccentColor")
        local Fill: Color3 = Theme.Get("MainColor")
        local Text: Color3 = Theme.Get("FontColor")
        local StrokeT: number = Theme.Get("StrokeTransparency")
        local BgT = 0

        if Variant == "Primary" then
            Fill = Accent
            Text = Util.Contrast(Accent)
            StrokeT = 1
        elseif Variant == "Destructive" then
            Fill = Theme.Get("DestructiveColor")
            Text = Color3.new(1, 1, 1)
            StrokeT = 1
        elseif Variant == "Ghost" then
            BgT, StrokeT = 1, 1
        end

        if Hovered and not Object.Disabled then
            if Variant == "Ghost" then BgT = 0.35
            else Fill = Util.Lighten(Fill, 0.06) end
        end

        Animator.Tween(Button, { BackgroundColor3 = Fill, BackgroundTransparency = BgT }, "Fast")
        Animator.Tween(Stroke, { Transparency = StrokeT }, "Fast")
        Animator.Tween(Label, { TextColor3 = Text, TextTransparency = if Object.Disabled then 0.55 else 0 }, "Fast")
        Animator.Tween(Glyph, { ImageColor3 = Text, ImageTransparency = if Object.Disabled then 0.55 else 0 }, "Fast")
    end

    Input.Track(Button, {
        Hover = function(V) Hovered = V; Paint() end,
        Press = function(V) if not Object.Disabled then Animator.Press(Button, V) end end,
        Click = function() if not Object.Disabled and Options.Callback then Util.SafeCall(Options.Callback, Object) end end,
    }, Cleanup)
    Cleanup:Give(Theme.OnUpdate(Paint))
    Paint()

    function Object:SetText(Text: string) Label.Text = Text end
    function Object:SetVariant(Variant: string) Object.Variant = Variant; Paint() end
    function Object:SetDisabled(Disabled: boolean) Object.Disabled = Disabled; Button.Active = not Disabled; Paint() end
    function Object:Destroy() Cleanup:Clean(); Button:Destroy() end
    return Object
end

return Primitives
