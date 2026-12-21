--[[
    features/PlutoLoading
    Top-Slide Frosted Loading Card (Library:CreateLoading):
      - Slides down from the top of the screen with native UIBlur strictly on the
        card backdrop while keeping Logo / Icon crisp and unblurred.
      - Steps through progress labels with an animated accent bar, then slides out
        and calls OnComplete.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Animator = require("anim/Animator")
local Util = require("core/Util")

local New = Create.New

local PlutoLoading = {}

function Library:CreateLoading(Config: {
    Title: string?,
    Subtitle: string?,
    Logo: string?,
    Icon: string?,
    Image: string?,
    Blur: boolean?,
    BlurStrength: string?,
    Duration: number?,
    Steps: { string }?,
    OnComplete: (() -> ())?,
}?)
    Screen.Init()
    local Cfg = Config or {}

    local Card = New("Frame", {
        Name = "PlutoTopLoadingCard",
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = if Cfg.Blur ~= false then 0.22 else 0.04,
        Position = UDim2.new(0.5, 0, 0, -110),
        Size = UDim2.fromOffset(340, 88),
        ClipsDescendants = true,
        ZIndex = 250,
        Parent = Library.Layers.Dialogs,
    })
    Screen.AddScale(Card)
    Create.Corner(Card, 12)
    Create.Stroke(Card, "OutlineColor", 0.15, 1)
    Primitives.Shadow(Card, 40, 0.4)

    -- Apply native UIBlur strictly to the card backdrop
    if Cfg.Blur ~= false then
        Create.Blur(Card, {
            Enabled = true,
            Strength = Cfg.BlurStrength or "High",
            Transparency = 0,
        })
    end

    local Inner = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 252,
        Parent = Card,
    })
    Create.Padding(Inner, 14, 16, 14, 16)

    local Row = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 42),
        ZIndex = 253,
        Parent = Inner,
    })
    Create.List(Row, Enum.FillDirection.Horizontal, 12, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local LogoSource = (if typeof(Cfg.Logo) == "string" and Cfg.Logo ~= "" then Cfg.Logo
        elseif typeof(Cfg.Image) == "string" and Cfg.Image ~= "" then Cfg.Image
        elseif typeof(Cfg.Icon) == "string" and Cfg.Icon ~= "" then Cfg.Icon
        else "orbit")

    local LogoFrame = New("Frame", {
        BackgroundColor3 = "AccentDim",
        Size = UDim2.fromOffset(38, 38),
        ZIndex = 254,
        Parent = Row,
    })
    Create.Corner(LogoFrame, 10)
    Create.Stroke(LogoFrame, "AccentColor", 0.45, 1)
    Icons.Create(LogoSource, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(22, 22),
        ImageColor3 = if Icons.IsImage(LogoSource) then Color3.new(1, 1, 1) else "AccentColor",
        ZIndex = 255,
        Parent = LogoFrame,
    })

    local TextCol = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 1,
        ZIndex = 254,
        Parent = Row,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TextCol })
    Create.List(TextCol, Enum.FillDirection.Vertical, 2)

    New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Cfg.Title or "Pluto",
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 255,
        Parent = TextCol,
    })

    local SubLbl = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Cfg.Subtitle or "Initializing...",
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        ZIndex = 255,
        Parent = TextCol,
    })

    -- Progress Bar
    local Track = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1),
        BackgroundColor3 = "MainColor",
        Size = UDim2.new(1, 0, 0, 4),
        ZIndex = 254,
        Parent = Inner,
    })
    Create.Corner(Track, "full")

    local Fill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(0, 1),
        ZIndex = 255,
        Parent = Track,
    })
    Create.Corner(Fill, "full")

    local Handle = { Frame = Card, Destroyed = false }
    function Handle:Destroy()
        if Handle.Destroyed then return end
        Handle.Destroyed = true
        if Card and Card.Parent then Card:Destroy() end
    end

    -- Slide in from top
    Animator.Tween(Card, { Position = UDim2.new(0.5, 0, 0, 24) }, "Spring")

    local Duration = math.max(0.4, tonumber(Cfg.Duration) or 1.6)
    local Steps = if typeof(Cfg.Steps) == "table" and #Cfg.Steps > 0 then Cfg.Steps else { Cfg.Subtitle or "Loading...", "Ready!" }

    task.spawn(function()
        local PerStep = Duration / #Steps
        for i, StepText in Steps do
            if Handle.Destroyed or Library.Unloaded then return end
            SubLbl.Text = tostring(StepText)
            Animator.Tween(Fill, { Size = UDim2.fromScale(i / #Steps, 1) }, "Fast")
            task.wait(PerStep)
        end
        if Handle.Destroyed or Library.Unloaded then return end
        local OutTween = Animator.Tween(Card, { Position = UDim2.new(0.5, 0, 0, -110) }, "Fast")
        if OutTween then OutTween.Completed:Wait() end
        Handle:Destroy()
        if Cfg.OnComplete then
            Util.SafeCall(Cfg.OnComplete)
        end
    end)

    return Handle
end

return PlutoLoading
