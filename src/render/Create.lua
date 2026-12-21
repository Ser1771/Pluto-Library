--[[
    render/Create
    Instance factory. String / function values on theme-able properties are
    bound to the scheme through the registry, everything else is assigned.
    Array entries in the property table are parented as children.
]]

local Theme = require("theme/Theme")

local Create = {}

local Bindable = {
    BackgroundColor3 = true,
    TextColor3 = true,
    ImageColor3 = true,
    Color = true,
    PlaceholderColor3 = true,
    ScrollBarImageColor3 = true,
    TextStrokeColor3 = true,
    FontFace = true,
    BackgroundTransparency = true,
    ImageTransparency = true,
    TextTransparency = true,
    Transparency = true,
}

local TextDefaults = {
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    FontFace = "Font",
    TextColor3 = "FontColor",
    TextSize = 13,
    RichText = true,
}

local Templates = {
    Frame = { BorderSizePixel = 0 },
    CanvasGroup = { BorderSizePixel = 0 },
    ImageLabel = { BackgroundTransparency = 1, BorderSizePixel = 0 },
    ImageButton = { BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false },
    TextLabel = TextDefaults,
    TextButton = table.clone(TextDefaults),
    TextBox = table.clone(TextDefaults),
    ScrollingFrame = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = "FontColor",
        ScrollBarImageTransparency = 1,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Never,
    },
    UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
    UIGridLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
    UIStroke = { ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
}
Templates.TextButton.AutoButtonColor = false
Templates.TextButton.Text = ""
Templates.TextBox.ClearTextOnFocus = false
Templates.TextBox.Text = ""
Templates.TextBox.PlaceholderColor3 = function()
    local Color: Color3 = Theme.Get("FontColor")
    return Color:Lerp(Theme.Get("PanelColor"), 0.55)
end

function Create.Set(Instance: Instance, Property: string, Value: any)
    if Bindable[Property] and (typeof(Value) == "string" or typeof(Value) == "function") then
        Theme.Bind(Instance, Property, Value)
    else
        (Instance :: any)[Property] = Value
    end
end

function Create.New(ClassName: string, Properties: { [any]: any }?): any
    local Object = Instance.new(ClassName)
    local Props = Properties or {}

    local Template = Templates[ClassName]
    if Template then
        for Property, Value in Template do
            if Props[Property] == nil then
                Create.Set(Object, Property, Value)
            end
        end
    end

    for Property, Value in Props do
        if typeof(Property) == "string" and Property ~= "Parent" then
            Create.Set(Object, Property, Value)
        end
    end

    for _, Child in ipairs(Props) do
        Child.Parent = Object
    end

    if Props.Parent then
        Object.Parent = Props.Parent
    end

    return Object
end

--// Decorators \\--
function Create.Corner(Parent: Instance, Radius: number | string | nil): UICorner
    return Create.New("UICorner", {
        CornerRadius = if Radius == "full" then UDim.new(1, 0) else UDim.new(0, (Radius :: number?) or 8),
        Parent = Parent,
    })
end

-- Per-edge UICorner using Roblox's TopLeftRadius / TopRightRadius / BottomLeftRadius / BottomRightRadius API
function Create.CornerEx(Parent: Instance, Radii: { TL: number?, TR: number?, BL: number?, BR: number?, Default: number? }): UICorner
    local Def = Radii.Default or 0
    local Corner = Create.New("UICorner", {
        CornerRadius = UDim.new(0, Def),
        Parent = Parent,
    })
    pcall(function()
        local C: any = Corner
        C.TopLeftRadius = UDim.new(0, if Radii.TL ~= nil then Radii.TL else Def)
        C.TopRightRadius = UDim.new(0, if Radii.TR ~= nil then Radii.TR else Def)
        C.BottomLeftRadius = UDim.new(0, if Radii.BL ~= nil then Radii.BL else Def)
        C.BottomRightRadius = UDim.new(0, if Radii.BR ~= nil then Radii.BR else Def)
    end)
    return Corner
end

-- Detect once whether native Roblox UIBlur (Beta) is available on this client
local HasNativeUIBlur = pcall(function()
    local Test = Instance.new("UIBlur")
    Test:Destroy()
end)
Create.HasNativeUIBlur = HasNativeUIBlur

-- Native Roblox UIBlur component attached directly to a GuiObject (with clean frosted transparency fallback)
function Create.Blur(Parent: Instance, Options: { Enabled: boolean?, Strength: any?, Transparency: number?, Color: Color3?, FallbackTransparency: number? }?): Instance?
    local Opt = Options or {}
    if not HasNativeUIBlur then
        if Parent:IsA("GuiObject") and Opt.Enabled ~= false then
            if Opt.FallbackTransparency ~= nil then
                Parent.BackgroundTransparency = Opt.FallbackTransparency
            end
        end
        return nil
    end
    local Ok, Blur = pcall(Instance.new, "UIBlur")
    if not Ok or not Blur then
        return nil
    end
    pcall(function()
        local B: any = Blur
        if Opt.Color then B.Color = Opt.Color end
        if Opt.Transparency ~= nil then B.Transparency = Opt.Transparency end
        if Opt.Strength ~= nil then
            if typeof(Opt.Strength) == "EnumItem" then
                B.Strength = Opt.Strength
            elseif typeof(Opt.Strength) == "string" then
                local Map = { Low = "Light", Light = "Light", Medium = "Medium", High = "Heavy", Heavy = "Heavy" }
                local Wanted = Map[Opt.Strength] or Opt.Strength
                local OkEnum, Item = pcall(function() return (Enum :: any).UIBlurStrength[Wanted] end)
                if OkEnum and Item then B.Strength = Item end
            end
        end
        B.Enabled = Opt.Enabled == true
    end)
    Blur.Parent = Parent
    return Blur
end

function Create.Stroke(Parent: Instance, Color: any?, _Transparency: any?, Thickness: number?): UIStroke
    -- Borderless design: strokes stay hidden globally (transparency = 1) so surface contrast & depth shadows lead
    return Create.New("UIStroke", {
        Color = Color or "OutlineColor",
        Transparency = 1,
        Thickness = Thickness or 1,
        Parent = Parent,
    })
end

function Create.Padding(Parent: Instance, Top: number, Right: number?, Bottom: number?, Left: number?): UIPadding
    local R = Right or Top
    return Create.New("UIPadding", {
        PaddingTop = UDim.new(0, Top),
        PaddingRight = UDim.new(0, R),
        PaddingBottom = UDim.new(0, Bottom or Top),
        PaddingLeft = UDim.new(0, Left or R),
        Parent = Parent,
    })
end

function Create.List(Parent: Instance, Direction: Enum.FillDirection?, Padding: number?, Extra: { [string]: any }?): UIListLayout
    local Props = Extra or {}
    Props.FillDirection = Direction or Enum.FillDirection.Vertical
    Props.Padding = UDim.new(0, Padding or 0)
    Props.Parent = Parent
    return Create.New("UIListLayout", Props)
end

return Create
