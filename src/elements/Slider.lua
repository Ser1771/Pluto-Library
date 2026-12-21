--[[
    elements/Slider
    Liquid-glass horizontal slider inspired by the pill scrubber bar in the
    visual reference: clean track, bright accent fill, circular thumb that
    expands on hover/drag, value pill and optional right-click (or mobile
    double-tap) inline numeric editor.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New
local RunService = Services.RunService

local Slider = {}

local DefaultInfo = {
    Text = "Slider",
    Default = 0,
    Min = 0,
    Max = 100,
    Rounding = 0,
    Prefix = "",
    Suffix = "",
    Compact = false,
    HideMax = false,
    FormatDisplayValue = nil,
    AllowRightClickInput = true,
    Callback = function() end,
    Changed = function() end,
    Disabled = false,
    Visible = true,
    Tooltip = nil,
    DisabledTooltip = nil,
}

function Slider.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    local Compact = Config.Compact == true
    local Holder = New("Frame", {
        Name = "Slider_" .. tostring(Idx),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, if Compact then 26 else 44),
        Visible = Config.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })

    local HeaderRow: Frame?
    local TitleLabel: TextLabel?
    local ValueLabel: TextLabel

    if not Compact then
        HeaderRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        TitleLabel = New("TextLabel", {
            Size = UDim2.new(0.65, 0, 1, 0),
            Text = Config.Text,
            FontFace = "FontMedium",
            TextSize = 13,
            TextTransparency = 0.15,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Holder.ZIndex + 1,
            Parent = HeaderRow,
        })
        ValueLabel = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.new(0.35, 0, 1, 0),
            Text = "",
            FontFace = "FontSemi",
            TextSize = 12,
            TextTransparency = 0.3,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = Holder.ZIndex + 1,
            Parent = HeaderRow,
        })
    end

    -- Hitbox for comfortable dragging
    local Hitbox = New("TextButton", {
        Active = not Config.Disabled,
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, if Compact then 24 else 22),
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local Track = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, if Compact then 18 else 12),
        BackgroundColor3 = "MainColor",
        ClipsDescendants = Compact,
        ZIndex = Hitbox.ZIndex + 1,
        Parent = Hitbox,
    })
    Create.Corner(Track, "full")

    local Fill = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromScale(0, 1),
        ZIndex = Track.ZIndex + 1,
        Parent = Track,
    })
    Create.Corner(Fill, "full")
    local FillGrad = New("UIGradient", {
        Color = ColorSequence.new(Theme.Get("AccentDark"), Theme.Get("AccentColor")),
        Parent = Fill,
    })

    local Thumb: Frame?
    if not Compact then
        -- Pluto signature circular white dot thumb with accent ring
        Thumb = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = "WhiteColor",
            ZIndex = Track.ZIndex + 2,
            Parent = Track,
        })
        Create.Corner(Thumb :: Frame, "full")
        Create.Stroke(Thumb :: Frame, "AccentColor", 0.25, 1.5)
    else
        ValueLabel = New("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = "",
            FontFace = "FontSemi",
            TextSize = 11,
            ZIndex = Track.ZIndex + 2,
            Parent = Track,
        })
    end

    local EditBox: TextBox?
    if Config.AllowRightClickInput then
        EditBox = New("TextBox", {
            AnchorPoint = Vector2.new(1, 0),
            Position = if Compact then UDim2.fromScale(1, 0) else UDim2.fromScale(1, 0),
            Size = if Compact then UDim2.fromScale(1, 1) else UDim2.fromOffset(68, 18),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.15,
            FontFace = "FontSemi",
            TextSize = 11,
            Visible = false,
            ZIndex = Holder.ZIndex + 5,
            Parent = if Compact then Track else HeaderRow,
        })
        Create.Corner(EditBox :: TextBox, Primitives.Radius.Small)
        Create.Stroke(EditBox :: TextBox, "AccentColor", 0.2)
    end

    local Clamped = Util.Round(math.clamp(Config.Default, Config.Min, Config.Max), Config.Rounding)
    local Obj = {
        Type = "Slider",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        Text = Config.Text,
        Value = Clamped,
        Default = Clamped,
        Min = Config.Min,
        Max = Config.Max,
        Rounding = Config.Rounding,
        Prefix = Config.Prefix,
        Suffix = Config.Suffix,
        Compact = Compact,
        HideMax = Config.HideMax == true,
        FormatDisplayValue = Config.FormatDisplayValue,
        Disabled = Config.Disabled == true,
        Visible = Config.Visible ~= false,
        Tooltip = Config.Tooltip,
        DisabledTooltip = Config.DisabledTooltip,
        TooltipTable = nil,
        Callback = Config.Callback,
        Changed = Config.Changed,
        Destroyed = false,
        Maid = Cleanup,
    }

    local Hovered = false
    local Dragging = false

    local function FormatText(): string
        if typeof(Obj.FormatDisplayValue) == "function" then
            local Custom = Obj.FormatDisplayValue(Obj, Obj.Value)
            if Custom ~= nil then
                return tostring(Custom)
            end
        end
        local ValStr = Util.FormatNumber(Obj.Value, Obj.Rounding)
        if Compact then
            return string.format("%s: %s%s%s", Obj.Text, Obj.Prefix, ValStr, Obj.Suffix)
        elseif Obj.HideMax then
            return string.format("%s%s%s", Obj.Prefix, ValStr, Obj.Suffix)
        end
        local MaxStr = Util.FormatNumber(Obj.Max, Obj.Rounding)
        return string.format("%s%s%s / %s%s%s", Obj.Prefix, ValStr, Obj.Suffix, Obj.Prefix, MaxStr, Obj.Suffix)
    end

    function Obj:Display()
        if Obj.Destroyed or Library.Unloaded then
            return
        end
        local Span = math.max(Obj.Max - Obj.Min, 1e-6)
        local Ratio = math.clamp((Obj.Value - Obj.Min) / Span, 0, 1)

        ValueLabel.Text = FormatText()
        Fill.Size = UDim2.fromScale(Ratio, 1)
        if Thumb then
            Thumb.Position = UDim2.fromScale(Ratio, 0.5)
            local ThumbH = if Dragging then 19 elseif Hovered then 18 else 16
            Animator.Tween(Thumb, {
                Size = UDim2.fromOffset(if Dragging then 6 else 5, ThumbH),
                BackgroundColor3 = if Obj.Disabled then Theme.Get("OutlineColor") else Theme.Get("WhiteColor"),
            }, "Fast")
        end

        if Obj.Disabled then
            FillGrad.Color = ColorSequence.new(Theme.Get("OutlineColor"), Theme.Get("OutlineColor"))
        else
            FillGrad.Color = ColorSequence.new(Theme.Get("AccentColor"), Theme.Get("AccentDark"))
        end
        if TitleLabel then
            TitleLabel.TextTransparency = if Obj.Disabled then 0.65 elseif Hovered or Dragging then 0 else 0.18
        end
        ValueLabel.TextTransparency = if Obj.Disabled then 0.65 elseif Hovered or Dragging then 0 else 0.3
    end

    function Obj:UpdateColors()
        Obj:Display()
    end

    function Obj:OnChanged(Callback: (number) -> ())
        Obj.Changed = Callback
    end

    function Obj:SetValue(Raw: any)
        local Num = tonumber(Raw)
        if not Num then
            return
        end
        Num = Util.Round(math.clamp(Num, Obj.Min, Obj.Max), Obj.Rounding)
        if Num == Obj.Value then
            Obj:Display()
            return
        end
        Obj.Value = Num
        Obj:Display()
        if not Obj.Disabled then
            Util.SafeCall(Obj.Callback, Obj.Value)
            Util.SafeCall(Obj.Changed, Obj.Value)
        end
    end

    function Obj:SetMin(NewMin: number)
        assert(NewMin < Obj.Max, "Min must be less than Max")
        Obj.Min = NewMin
        Obj:SetValue(math.clamp(Obj.Value, Obj.Min, Obj.Max))
        Obj:Display()
    end

    function Obj:SetMax(NewMax: number)
        assert(NewMax > Obj.Min, "Max must be greater than Min")
        Obj.Max = NewMax
        Obj:SetValue(math.clamp(Obj.Value, Obj.Min, Obj.Max))
        Obj:Display()
    end

    function Obj:SetDisabled(Disabled: boolean)
        Obj.Disabled = Disabled == true
        Hitbox.Active = not Obj.Disabled
        if Obj.TooltipTable then
            Obj.TooltipTable.Disabled = Obj.Disabled
        end
        Obj:Display()
    end

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Holder.Visible = Obj.Visible
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    function Obj:SetText(Text: string)
        Obj.Text = tostring(Text)
        if TitleLabel then
            TitleLabel.Text = Obj.Text
        else
            Obj:Display()
        end
    end

    function Obj:SetPrefix(Prefix: string)
        Obj.Prefix = tostring(Prefix)
        Obj:Display()
    end

    function Obj:SetSuffix(Suffix: string)
        Obj.Suffix = tostring(Suffix)
        Obj:Display()
    end

    function Obj:Destroy()
        if Obj.Destroyed then
            return
        end
        Obj.Destroyed = true
        if Obj.TooltipTable then
            Obj.TooltipTable:Destroy()
        end
        Cleanup:Clean()
        Holder:Destroy()

        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then
            table.remove(Groupbox.Elements, ElemIdx)
        end
        if Idx ~= nil then
            Library.Options[Idx] = nil
        end
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    if EditBox then
        Cleanup:Connect(EditBox.FocusLost, function()
            (EditBox :: TextBox).Visible = false
            ValueLabel.Visible = true
            local Num = tonumber((EditBox :: TextBox).Text)
            if Num then
                Obj:SetValue(Num)
            end
        end)
    end

    local function OpenInlineEdit()
        if not EditBox or Obj.Disabled then
            return
        end
        EditBox.Text = tostring(Obj.Value)
        EditBox.Visible = true
        ValueLabel.Visible = false
        task.defer(function()
            if EditBox and EditBox.Parent then
                EditBox:CaptureFocus()
            end
        end)
    end

    local LastTap = 0
    Cleanup:Connect(Hitbox.InputBegan, function(InputObj: InputObject)
        if Obj.Disabled then
            return
        end
        if InputObj.UserInputType == Enum.UserInputType.MouseButton2 then
            OpenInlineEdit()
            return
        end
        if not Input.IsClick(InputObj) then
            return
        end
        if Library.IsMobile and InputObj.UserInputType == Enum.UserInputType.Touch then
            local Now = os.clock()
            if Now - LastTap < 0.3 then
                LastTap = 0
                OpenInlineEdit()
                return
            end
            LastTap = Now
        end

        Dragging = true
        Obj:Display()

        local EndConn: RBXScriptConnection?
        EndConn = InputObj.Changed:Connect(function()
            if InputObj.UserInputState == Enum.UserInputState.End then
                Dragging = false
                if EndConn then
                    EndConn:Disconnect()
                    EndConn = nil
                end
                Obj:Display()
            end
        end)

        while Dragging and not Obj.Destroyed and Track.Parent do
            local MouseX = Input.MousePosition().X
            local TrackX, TrackW = Track.AbsolutePosition.X, Track.AbsoluteSize.X
            if TrackW > 0 then
                local Ratio = math.clamp((MouseX - TrackX) / TrackW, 0, 1)
                local Raw = Obj.Min + (Obj.Max - Obj.Min) * Ratio
                Obj:SetValue(Raw)
            end
            RunService.RenderStepped:Wait()
        end
    end)

    Input.Track(Hitbox, {
        Hover = function(H)
            Hovered = H
            Obj:Display()
        end,
    }, Cleanup)

    Cleanup:Give(Theme.OnUpdate(function()
        Obj:Display()
    end))

    if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
        Obj.TooltipTable = Tooltip.Attach(Hitbox, Obj.Tooltip, Obj.DisabledTooltip)
        Obj.TooltipTable.Disabled = Obj.Disabled
    end

    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then
        Library.Options[Idx] = Obj
    end

    Obj:Display()
    if Groupbox.Resize then
        Groupbox:Resize()
    end

    return Obj
end

return Slider
