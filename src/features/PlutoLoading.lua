--[[
    features/PlutoLoading
    Redesigned Top-Slide Frosted Loading Card (Library:CreateLoading):
      - Floating frosted glass hero pill sliding smoothly from top-center
      - Native UIBlur strictly on the card backdrop (Logo / Icon stays razor-sharp)
      - Animated orbital spinning accent ring around the Logo emblem
      - Live step label + percentage readout (0% -> 100%) + gradient progress bar
      - Dual-layer depth shadow + top specular bevel + clean slide-out reveal
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Util = require("core/Util")

local New = Create.New
local RunService = Services.RunService

local PlutoLoading = {}

function Library:CreateLoading(Config: {
    Style: ("Card" | "Pop" | "CenterPop" | "Doodle" | "Minimal")?,
    Title: string?,
    Subtitle: string?,
    Text: string?,
    Logo: string?,
    Icon: string?,
    Image: string?,
    IconSize: number?,
    Blur: boolean?,
    BlurStrength: string?,
    Duration: number?,
    Steps: { string }?,
    OnComplete: (() -> ())?,
}?)
    Screen.Init()
    local Cfg = Config or {}

    local LogoSource = (if typeof(Cfg.Logo) == "string" and Cfg.Logo ~= "" then Cfg.Logo
        elseif typeof(Cfg.Image) == "string" and Cfg.Image ~= "" then Cfg.Image
        elseif typeof(Cfg.Icon) == "string" and Cfg.Icon ~= "" then Cfg.Icon
        else "orbit")

    local StyleKey = string.lower(tostring(Cfg.Style or "card"))
    local IsPopStyle = StyleKey == "pop" or StyleKey == "centerpop" or StyleKey == "center" or StyleKey == "doodle" or StyleKey == "minimal"

    --// VARIANT B: Mid-Screen Doodle Pop-In / Pop-Out Loading \\--
    if IsPopStyle then
        local IconSz = tonumber(Cfg.IconSize) or 78

        local Scrim = New("Frame", {
            Name = "PlutoPopLoading",
            BackgroundColor3 = Color3.fromRGB(6, 7, 10),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 250,
            Parent = Library.Layers.Dialogs,
        })
        if Cfg.Blur == true then
            Create.Blur(Scrim, { Enabled = true, Strength = Cfg.BlurStrength or "Medium", Transparency = 0 })
        end

        local Center = New("Frame", {
            Name = "DoodleCenter",
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(220, IconSz + 52),
            ZIndex = 251,
            Parent = Scrim,
        })
        local PopScale = New("UIScale", { Scale = 0.01, Parent = Center })

        -- Floating unboxed icon with playful doodle pop & wobble
        local IconHolder = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 0, 0),
            Size = UDim2.fromOffset(IconSz, IconSz),
            Rotation = -14,
            ZIndex = 252,
            Parent = Center,
        })
        local IconScale = New("UIScale", { Scale = 1, Parent = IconHolder })

        Icons.Create(LogoSource, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(1, 1),
            ScaleType = Enum.ScaleType.Fit,
            ImageColor3 = if Icons.IsImage(LogoSource) then Color3.new(1, 1, 1) else "AccentColor",
            ZIndex = 253,
            Parent = IconHolder,
        })

        -- Subtle loading label underneath
        local BaseText = tostring(Cfg.Text or Cfg.Subtitle or "Loading")
        local StatusLbl = New("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, IconSz + 10),
            Size = UDim2.new(1, 0, 0, 20),
            Text = BaseText .. "...",
            FontFace = "FontSemi",
            TextColor3 = "FontColor",
            TextTransparency = 0.1,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = 253,
            Parent = Center,
        })

        -- Slim glowing accent underline bar underneath "Loading..."
        local MiniTrack = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, IconSz + 36),
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.3,
            Size = UDim2.fromOffset(96, 4),
            ClipsDescendants = true,
            ZIndex = 252,
            Parent = Center,
        })
        Create.Corner(MiniTrack, "full")
        local MiniFill = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromScale(0, 1),
            ZIndex = 253,
            Parent = MiniTrack,
        })
        Create.Corner(MiniFill, "full")

        -- Bouncy doodle idle wobble + breathing loop
        local StartT = os.clock()
        local WobbleConn = RunService.RenderStepped:Connect(function()
            local Elapsed = os.clock() - StartT
            if Elapsed > 0.32 then
                IconHolder.Rotation = math.sin(Elapsed * 4.8) * 6.5
                IconScale.Scale = 1 + math.sin(Elapsed * 6.4) * 0.055
            end
        end)

        local Handle = { Frame = Scrim, Destroyed = false }
        function Handle:Destroy()
            if Handle.Destroyed then return end
            Handle.Destroyed = true
            if WobbleConn then WobbleConn:Disconnect() end
            if Scrim and Scrim.Parent then Scrim:Destroy() end
        end

        -- Juicy doodle pop-in!
        Animator.Tween(Scrim, { BackgroundTransparency = if Cfg.Blur == true then 0.55 else 0.72 }, "Fast")
        Animator.Tween(PopScale, { Scale = Library.DPIScale }, "Spring")
        Animator.Tween(IconHolder, { Rotation = 0 }, "Spring")

        local Duration = math.max(0.5, tonumber(Cfg.Duration) or 1.8)
        local Steps = if typeof(Cfg.Steps) == "table" and #Cfg.Steps > 0 then Cfg.Steps else nil

        task.spawn(function()
            if Steps then
                local PerStep = Duration / #Steps
                for i, StepText in Steps do
                    if Handle.Destroyed or Library.Unloaded then return end
                    StatusLbl.Text = tostring(StepText)
                    Animator.Tween(MiniFill, { Size = UDim2.fromScale(i / #Steps, 1) }, "Bounce")
                    task.wait(PerStep)
                end
            else
                local Ticks = math.max(4, math.floor(Duration / 0.28))
                local PerTick = Duration / Ticks
                for i = 1, Ticks do
                    if Handle.Destroyed or Library.Unloaded then return end
                    local Dots = string.rep(".", ((i - 1) % 3) + 1)
                    StatusLbl.Text = BaseText .. Dots
                    Animator.Tween(MiniFill, { Size = UDim2.fromScale(i / Ticks, 1) }, "Normal")
                    task.wait(PerTick)
                end
            end

            if Handle.Destroyed or Library.Unloaded then return end
            if WobbleConn then WobbleConn:Disconnect(); WobbleConn = nil end

            -- Playful pop-out anticipation -> shrink away
            local Bump = Animator.Tween(PopScale, { Scale = Library.DPIScale * 1.14 }, "Fast")
            Animator.Tween(IconHolder, { Rotation = 10 }, "Fast")
            if Bump then Bump.Completed:Wait() end

            if Handle.Destroyed or Library.Unloaded then return end
            Animator.Tween(Scrim, { BackgroundTransparency = 1 }, "Fast")
            Animator.Tween(StatusLbl, { TextTransparency = 1 }, "Fast")
            local Out = Animator.Tween(PopScale, { Scale = 0.01 }, "Fast")
            Animator.Tween(IconHolder, { Rotation = -16 }, "Fast")
            if Out then Out.Completed:Wait() end

            Handle:Destroy()
            if Cfg.OnComplete then
                Util.SafeCall(Cfg.OnComplete)
            end
        end)

        return Handle
    end

    --// VARIANT A (Default): Top-Slide Frosted Card \\--
    local Wrapper = New("Frame", {
        Name = "PlutoLoadingWrapper",
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0, -124),
        Size = UDim2.fromOffset(368, 96),
        ZIndex = 250,
        Parent = Library.Layers.Dialogs,
    })
    Screen.AddScale(Wrapper)

    -- Backdrop glass layer (UIBlur lives strictly here so foreground Logo & text stay crystal sharp)
    local Backdrop = New("Frame", {
        Name = "GlassBackdrop",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = if Cfg.Blur ~= false then 0.24 else 0.04,
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 251,
        Parent = Wrapper,
    })
    Create.Corner(Backdrop, 14)
    Create.Stroke(Backdrop, "OutlineColor", 0.14, 1)
    Primitives.Shadow(if Primitives.HasNativeUIShadow then Backdrop else Wrapper, 42, 0.38)
    Primitives.Bevel(Backdrop, 0.86)
    if Cfg.Blur ~= false then
        Create.Blur(Backdrop, {
            Enabled = true,
            Strength = Cfg.BlurStrength or "High",
            Transparency = 0,
        })
    end

    -- Subtle top accent glow bar
    local TopGlow = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.new(0.38, 0, 0, 2),
        BackgroundColor3 = "AccentColor",
        ZIndex = 254,
        Parent = Backdrop,
    })
    Create.Corner(TopGlow, "full")

    -- Unblurred Foreground Content
    local Content = New("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 255,
        Parent = Wrapper,
    })
    Create.Padding(Content, 14, 18, 14, 16)

    local TopRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 44),
        ZIndex = 256,
        Parent = Content,
    })
    Create.List(TopRow, Enum.FillDirection.Horizontal, 13, { VerticalAlignment = Enum.VerticalAlignment.Center })

    -- Emblem with animated spinning orbital accent ring (transparent box when custom logo/image is set)
    local IsCustomLogo = Icons.IsImage(LogoSource) or (typeof(Cfg.Logo) == "string" and Cfg.Logo ~= "") or (typeof(Cfg.Image) == "string" and Cfg.Image ~= "")
    local EmblemWrap = New("Frame", {
        BackgroundColor3 = "AccentDim",
        BackgroundTransparency = if IsCustomLogo then 1 else 0,
        Size = UDim2.fromOffset(44, 44),
        ZIndex = 257,
        Parent = TopRow,
    })
    Create.Corner(EmblemWrap, 11)
    local RingStroke = New("UIStroke", {
        Color = "AccentColor",
        Transparency = if IsCustomLogo then 1 else 0.18,
        Thickness = 1.6,
        Parent = EmblemWrap,
    })
    local RingGrad = New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.45, 0.78),
            NumberSequenceKeypoint.new(1, 0.95),
        }),
        Parent = RingStroke,
    })

    Icons.Create(LogoSource, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(if IsCustomLogo then 38 else 24, if IsCustomLogo then 38 else 24),
        ScaleType = Enum.ScaleType.Fit,
        ImageColor3 = if Icons.IsImage(LogoSource) then Color3.new(1, 1, 1) else "AccentColor",
        ZIndex = 258,
        Parent = EmblemWrap,
    })

    local TextCol = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 1,
        ZIndex = 257,
        Parent = TopRow,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TextCol })
    Create.List(TextCol, Enum.FillDirection.Vertical, 2)

    local TitleRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 18),
        ZIndex = 257,
        Parent = TextCol,
    })
    New("TextLabel", {
        Size = UDim2.new(1, -48, 1, 0),
        Text = Cfg.Title or "Pluto",
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 258,
        Parent = TitleRow,
    })
    local PctLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.new(0, 48, 1, 0),
        Text = "0%",
        FontFace = "FontBold",
        TextColor3 = "AccentColor",
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 258,
        Parent = TitleRow,
    })

    local SubLbl = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Cfg.Subtitle or "Initializing Pluto Library...",
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        ZIndex = 258,
        Parent = TextCol,
    })

    -- Gradient Progress Bar
    local Track = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1),
        BackgroundColor3 = "MainColor",
        Size = UDim2.new(1, 0, 0, 5),
        ClipsDescendants = true,
        ZIndex = 257,
        Parent = Content,
    })
    Create.Corner(Track, "full")

    local Fill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(0, 1),
        ZIndex = 258,
        Parent = Track,
    })
    Create.Corner(Fill, "full")
    local Acc: Color3 = Theme.Get("AccentColor")
    New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Acc:Lerp(Color3.new(0, 0, 0), 0.34)),
            ColorSequenceKeypoint.new(1, Acc:Lerp(Color3.new(1, 1, 1), 0.18)),
        }),
        Parent = Fill,
    })

    local SpinConn = RunService.RenderStepped:Connect(function(Dt)
        RingGrad.Rotation = (RingGrad.Rotation + Dt * 240) % 360
    end)

    local Handle = { Frame = Wrapper, Destroyed = false }
    function Handle:Destroy()
        if Handle.Destroyed then return end
        Handle.Destroyed = true
        if SpinConn then SpinConn:Disconnect() end
        if Wrapper and Wrapper.Parent then Wrapper:Destroy() end
    end

    -- Smooth Spring slide-in from top
    Animator.Tween(Wrapper, { Position = UDim2.new(0.5, 0, 0, 26) }, "Spring")

    local Duration = math.max(0.4, tonumber(Cfg.Duration) or 1.6)
    local Steps = if typeof(Cfg.Steps) == "table" and #Cfg.Steps > 0 then Cfg.Steps else { Cfg.Subtitle or "Loading...", "Ready!" }

    task.spawn(function()
        local PerStep = Duration / #Steps
        for i, StepText in Steps do
            if Handle.Destroyed or Library.Unloaded then return end
            local Ratio = i / #Steps
            SubLbl.Text = tostring(StepText)
            PctLbl.Text = tostring(math.floor(Ratio * 100 + 0.5)) .. "%"
            Animator.Tween(Fill, { Size = UDim2.fromScale(Ratio, 1) }, "Normal")
            task.wait(PerStep)
        end
        if Handle.Destroyed or Library.Unloaded then return end
        task.wait(0.12)
        local OutTween = Animator.Tween(Wrapper, { Position = UDim2.new(0.5, 0, 0, -124) }, "Fast")
        if OutTween then OutTween.Completed:Wait() end
        Handle:Destroy()
        if Cfg.OnComplete then
            Util.SafeCall(Cfg.OnComplete)
        end
    end)

    return Handle
end

return PlutoLoading
