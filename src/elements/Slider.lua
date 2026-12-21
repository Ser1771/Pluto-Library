--[[
    elements/Slider
    Original Pluto iPhone / macOS Control Center Capsule Slider:
      - Thick 16px full-pill track that smoothly bounces to 19px while dragging
      - 3-stop accent gradient pill Fill wrapping an embedded circular white iOS knob
      - Interactive clickable ValuePill -> inline numeric TextBox (works on PC & Mobile)
      - Bouncy Back.Out animations + zero harsh borders
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New
local UserInputService = Services.UserInputService

local Slider = {}

local DefaultInfo = {
    Text = "Slider",
    Description = nil,
    Default = 0,
    Min = 0,
    Max = 100,
    Rounding = 0,
    Prefix = "",
    Suffix = "",
    HideMax = false,
    Compact = false,
    Disabled = false,
    Visible = true,
    Tooltip = nil,
    DisabledTooltip = nil,
    Callback = function() end,
}

function Slider.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    local TrackBaseH = 16
    local TrackActiveH = 19

    local Holder = New("Frame", {
        Name = "Slider_" .. tostring(Idx),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = Config.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.List(Holder, Enum.FillDirection.Vertical, 5)

    local TopRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        LayoutOrder = 0,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local TitleLabel = New("TextLabel", {
        Position = UDim2.fromOffset(0, 2),
        Size = UDim2.new(1, -78, 0, 16),
        Text = Config.Text,
        FontFace = "FontMedium",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = TopRow.ZIndex + 1,
        Parent = TopRow,
    })

    -- Interactive clickable ValuePill + inline numeric TextBox
    local ValuePill = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = "ControlTransparency",
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(0, 20),
        Text = "",
        ZIndex = TopRow.ZIndex + 1,
        Parent = TopRow,
    })
    Create.Corner(ValuePill, 6)
    Create.Padding(ValuePill, 0, 7, 0, 7)

    local ValueLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 20),
        Text = "",
        FontFace = "FontSemi",
        TextColor3 = "FontColor",
        TextSize = 11,
        ZIndex = ValuePill.ZIndex + 1,
        Parent = ValuePill,
    })

    local ValueInput = New("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = "BackgroundColor",
        ClearTextOnFocus = false,
        FontFace = "FontSemi",
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(66, 20),
        Text = "",
        TextColor3 = "FontColor",
        TextSize = 11,
        Visible = false,
        ZIndex = TopRow.ZIndex + 4,
        Parent = TopRow,
    })
    Create.Corner(ValueInput, 6)

    if typeof(Config.Description) == "string" and Config.Description ~= "" then
        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Description,
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
    end

    local TrackHit = New("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 22),
        Text = "",
        LayoutOrder = 2,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local Track = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = "ControlTransparency",
        ClipsDescendants = true,
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, TrackBaseH),
        ZIndex = TrackHit.ZIndex + 1,
        Parent = TrackHit,
    })
    Create.Corner(Track, "full")

    local Fill = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.new(0, TrackBaseH, 1, 0),
        ZIndex = Track.ZIndex + 1,
        Parent = Track,
    })
    Create.Corner(Fill, "full")

    local FillGrad = New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.Get("AccentDark")),
            ColorSequenceKeypoint.new(0.55, Theme.Get("AccentColor")),
            ColorSequenceKeypoint.new(1, Library:GetLighterColor(Theme.Get("AccentColor"))),
        }),
        Parent = Fill,
    })

    -- Embedded circular white iOS knob nested flush inside the right cap of Fill
    local SliderKnob = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Position = UDim2.new(1, -1.5, 0.5, 0),
        Size = UDim2.new(0, TrackBaseH - 3, 1, -3),
        ZIndex = Fill.ZIndex + 2,
        Parent = Fill,
    })
    Create.Corner(SliderKnob, "full")
    New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = SliderKnob })

    local Clamped = Util.Round(math.clamp(Config.Default, Config.Min, Config.Max), Config.Rounding)
    local Obj = {
        Type = "Slider",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        TextLabel = TitleLabel,
        Text = Config.Text,
        Description = Config.Description,
        Value = Clamped,
        Default = Clamped,
        Min = Config.Min,
        Max = Config.Max,
        Rounding = Config.Rounding,
        Prefix = Config.Prefix,
        Suffix = Config.Suffix,
        Disabled = Config.Disabled == true,
        Visible = Config.Visible ~= false,
        Callback = Config.Callback,
        Changed = nil :: ((number) -> ())?,
        Destroyed = false,
        Maid = Cleanup,
    }

    local Dragging = false

    local function FormatNum(N: number): string
        if Obj.Rounding <= 0 then
            return tostring(math.floor(N + 0.5))
        end
        return string.format("%." .. tostring(Obj.Rounding) .. "f", N)
    end

    local function Paint(Instant: boolean?)
        if Obj.Destroyed or Library.Unloaded then return end
        local Span = math.max(1e-6, Obj.Max - Obj.Min)
        local Ratio = math.clamp((Obj.Value - Obj.Min) / Span, 0, 1)
        local H = if Dragging then TrackActiveH else TrackBaseH
        local TargetSize = UDim2.new(Ratio, math.floor((1 - Ratio) * H), 1, 0)

        ValueLabel.Text = Obj.Prefix .. FormatNum(Obj.Value) .. Obj.Suffix
        TitleLabel.TextTransparency = if Obj.Disabled then 0.55 else 0

        if Instant or Dragging then
            Fill.Size = TargetSize
        else
            Animator.Tween(Fill, { Size = TargetSize }, "Bounce")
        end

        FillGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.Get("AccentDark")),
            ColorSequenceKeypoint.new(0.55, Theme.Get("AccentColor")),
            ColorSequenceKeypoint.new(1, Library:GetLighterColor(Theme.Get("AccentColor"))),
        })
    end

    function Obj:SetValue(Val: number)
        local Num = tonumber(Val)
        if not Num then return end
        local Next = Util.Round(math.clamp(Num, Obj.Min, Obj.Max), Obj.Rounding)
        if Next == Obj.Value then
            Paint(false)
            return
        end
        Obj.Value = Next
        Paint(false)
        Util.SafeCall(Obj.Callback, Obj.Value)
        if Obj.Changed then Util.SafeCall(Obj.Changed, Obj.Value) end
        if Library.UpdateDependencyBoxes then Library:UpdateDependencyBoxes() end
    end

    function Obj:OnChanged(Cb: (number) -> ()) Obj.Changed = Cb end
    function Obj:SetDisabled(D: boolean) Obj.Disabled = D == true; Paint(true) end
    function Obj:SetVisible(V: boolean)
        Obj.Visible = V == true
        Holder.Visible = Obj.Visible
        if Groupbox.Resize then Groupbox:Resize() end
    end
    function Obj:SetText(T: string) Obj.Text = tostring(T); TitleLabel.Text = Obj.Text end
    function Obj:SetMin(M: number) Obj.Min = M; Obj:SetValue(Obj.Value) end
    function Obj:SetMax(M: number) Obj.Max = M; Obj:SetValue(Obj.Value) end
    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        Holder:Destroy()
        local i = table.find(Groupbox.Elements, Obj)
        if i then table.remove(Groupbox.Elements, i) end
        if Idx ~= nil then Library.Options[Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    local function UpdateFromX(X: number)
        local Left = Track.AbsolutePosition.X
        local Width = math.max(1, Track.AbsoluteSize.X)
        local T = math.clamp((X - Left) / Width, 0, 1)
        Obj:SetValue(Obj.Min + (Obj.Max - Obj.Min) * T)
    end

    Cleanup:Give(TrackHit.InputBegan:Connect(function(I: InputObject)
        if Obj.Disabled or not Input.IsClick(I) then return end
        Dragging = true
        Animator.Tween(Track, { Size = UDim2.new(1, 0, 0, TrackActiveH) }, "Bounce")
        UpdateFromX(I.Position.X)
    end))

    Cleanup:Give(UserInputService.InputChanged:Connect(function(I: InputObject)
        if Dragging and Input.IsMove(I) then
            UpdateFromX(I.Position.X)
        end
    end))

    Cleanup:Give(UserInputService.InputEnded:Connect(function(I: InputObject)
        if Dragging and (I.UserInputType == Enum.UserInputType.MouseButton1 or I.UserInputType == Enum.UserInputType.Touch) then
            Dragging = false
            Animator.Tween(Track, { Size = UDim2.new(1, 0, 0, TrackBaseH) }, "Bounce")
            Paint(false)
        end
    end))

    -- Click ValuePill to type exact number inline
    Cleanup:Give(ValuePill.MouseButton1Click:Connect(function()
        if Obj.Disabled then return end
        ValuePill.Visible = false
        ValueInput.Visible = true
        ValueInput.Text = FormatNum(Obj.Value)
        ValueInput:CaptureFocus()
    end))

    Cleanup:Give(ValueInput.FocusLost:Connect(function()
        local Parsed = tonumber(ValueInput.Text)
        if Parsed then Obj:SetValue(Parsed) end
        ValueInput.Visible = false
        ValuePill.Visible = true
    end))

    if Config.Tooltip or Config.DisabledTooltip then
        Cleanup:Give(Tooltip.Attach(TrackHit, Config.Tooltip, Config.DisabledTooltip, function() return Obj.Disabled end))
    end
    Cleanup:Give(Theme.OnUpdate(function() Paint(true) end))

    Paint(true)
    if Idx ~= nil then Library.Options[Idx] = Obj end
    table.insert(Groupbox.Elements, Obj)
    if Groupbox.Resize then Groupbox:Resize() end

    return Obj
end

return Slider
