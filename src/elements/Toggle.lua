--[[
    elements/Toggle
    Frosted liquid-glass Switch (pill track + spring knob) and Checkbox
    (rounded glass square + check icon). Both share identical API and support
    addons (KeyPicker, ColorPicker, Settings), Risky styling, Disabled state,
    Tooltips and DependencyBox updates.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Addons = require("elements/Addons")

local New = Create.New

local Toggle = {}

local DefaultInfo = {
    Text = "Toggle",
    Description = nil,
    Default = false,
    Callback = function() end,
    Changed = function() end,
    Risky = false,
    Disabled = false,
    Visible = true,
    Tooltip = nil,
    DisabledTooltip = nil,
}

local function CreateToggle(Groupbox: any, Idx: any, Info: { [string]: any }?, Variant: "Switch" | "Checkbox")
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    local HasDesc = typeof(Config.Description) == "string" and Config.Description ~= ""
    local Row = New("TextButton", {
        Name = "Toggle_" .. tostring(Idx),
        Active = not Config.Disabled,
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, if HasDesc then 40 else 28),
        Visible = Config.Visible,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.Corner(Row, Primitives.Radius.Small)
    Create.Padding(Row, 0, 6, 0, 6)

    local Label = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(if Variant == "Checkbox" then 28 else 0, if HasDesc then 4 else 0),
        Size = UDim2.new(1, if Variant == "Checkbox" then -28 else -46, if HasDesc then 0 else 1, if HasDesc then 17 else 0),
        Text = Config.Text,
        FontFace = "FontSemi",
        TextColor3 = if Config.Risky then "RedColor" else "FontColor",
        TextSize = 12,
        TextTransparency = 0.2,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = Row.ZIndex + 1,
        Parent = Row,
    })

    if HasDesc then
        New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(if Variant == "Checkbox" then 28 else 0, 21),
            Size = UDim2.new(1, if Variant == "Checkbox" then -28 else -46, 0, 14),
            Text = Config.Description,
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Row.ZIndex + 1,
            Parent = Row,
        })
    end

    -- Right-aligned addon host (sits to the left of the switch, or on the right for checkbox)
    local AddonHost = New("Frame", {
        Name = "Addons",
        AnchorPoint = Vector2.new(1, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, if Variant == "Switch" then -44 else 0, 0.5, 0),
        Size = UDim2.fromOffset(0, 22),
        ZIndex = Row.ZIndex + 1,
        Parent = Row,
    })
    Create.List(AddonHost, Enum.FillDirection.Horizontal, 5, {
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local SwitchTrack: Frame?
    local SwitchStroke: UIStroke?
    local Knob: Frame?
    local BoxFrame: Frame?
    local BoxStroke: UIStroke?
    local CheckIcon: ImageLabel?

    if Variant == "Switch" then
        SwitchTrack = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(36, 20),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            ZIndex = Row.ZIndex + 1,
            Parent = Row,
        })
        Create.Corner(SwitchTrack :: Frame, "full")
        Create.Padding(SwitchTrack :: Frame, 2, 2, 2, 2)
        SwitchStroke = Create.Stroke(SwitchTrack :: Frame)

        Knob = New("Frame", {
            BackgroundColor3 = "FontColor",
            Size = UDim2.fromOffset(16, 16),
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            ZIndex = Row.ZIndex + 2,
            Parent = SwitchTrack,
        })
        Create.Corner(Knob :: Frame, "full")
    else
        BoxFrame = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(18, 18),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            ZIndex = Row.ZIndex + 1,
            Parent = Row,
        })
        Create.Corner(BoxFrame :: Frame, Primitives.Radius.Small)
        BoxStroke = Create.Stroke(BoxFrame :: Frame)

        CheckIcon = Icons.Create("check", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            ImageTransparency = 1,
            ZIndex = Row.ZIndex + 2,
            Parent = BoxFrame,
        })
    end

    local Obj = {
        Type = "Toggle",
        Variant = Variant,
        Idx = Idx,
        Parent = Groupbox,
        Holder = Row,
        TextLabel = Label,
        AddonHost = AddonHost,
        Text = Config.Text,
        Value = Config.Default == true,
        Default = Config.Default == true,
        Risky = Config.Risky == true,
        Disabled = Config.Disabled == true,
        Visible = Config.Visible ~= false,
        Tooltip = Config.Tooltip,
        DisabledTooltip = Config.DisabledTooltip,
        TooltipTable = nil,
        Callback = Config.Callback,
        Changed = Config.Changed,
        Addons = {},
        AnyKeyPickerPicking = false,
        Destroyed = false,
        Maid = Cleanup,
    }

    local Hovered = false
    function Obj:Display()
        if Obj.Destroyed or Library.Unloaded then
            return
        end

        local On = Obj.Value
        local Disabled = Obj.Disabled
        local Accent: Color3 = Theme.Get("AccentColor")
        local Main: Color3 = Theme.Get("MainColor")
        local Outline: Color3 = Theme.Get("OutlineColor")
        local ControlT: number = Theme.Get("ControlTransparency")

        Animator.Tween(Row, {
            BackgroundTransparency = if Hovered and not Disabled then 0.72 else 1,
        }, "Fast")
        Animator.Tween(Label, {
            TextTransparency = if Disabled then 0.65 elseif On or Hovered then 0 else 0.28,
        }, "Fast")

        if Variant == "Switch" and SwitchTrack and SwitchStroke and Knob then
            local TargetPos = if On then UDim2.fromScale(1, 0.5) else UDim2.fromScale(0, 0.5)
            local TargetAnchor = if On then Vector2.new(1, 0.5) else Vector2.new(0, 0.5)
            -- Zen signature: dark crimson-tinted track + bright coral-crimson knob when ON
            Animator.Tween(SwitchTrack, {
                BackgroundColor3 = if On then Theme.Get("AccentDim") else Main,
                BackgroundTransparency = if Disabled then 0.65 else 0,
            }, "Fast")
            Animator.Tween(SwitchStroke, {
                Color = if On then Accent else Outline,
                Transparency = if Disabled then 0.7 elseif On then 0.45 else Theme.Get("StrokeTransparency"),
            }, "Fast")
            Animator.Tween(Knob, {
                AnchorPoint = TargetAnchor,
                Position = TargetPos,
                BackgroundColor3 = if On then Accent else Theme.Get("MutedColor"),
                BackgroundTransparency = if Disabled then 0.5 else 0,
            }, "Spring")
        elseif BoxFrame and BoxStroke and CheckIcon then
            Animator.Tween(BoxFrame, {
                BackgroundColor3 = if On then Accent else Main,
                BackgroundTransparency = if Disabled then 0.7 elseif On then 0.05 else ControlT,
            }, "Fast")
            Animator.Tween(BoxStroke, {
                Color = if On then Accent else Outline,
                Transparency = if Disabled then 0.75 elseif On then 0.2 else Theme.Get("StrokeTransparency"),
            }, "Fast")
            Animator.Tween(CheckIcon, {
                ImageColor3 = Util.Contrast(Accent),
                ImageTransparency = if On then (if Disabled then 0.5 else 0) else 1,
            }, "Fast")
        end
    end

    function Obj:UpdateColors()
        Obj:Display()
    end

    function Obj:OnChanged(Callback: (boolean) -> ())
        Obj.Changed = Callback
    end

    function Obj:SetValue(Value: boolean)
        local NewVal = Value == true
        Obj.Value = NewVal
        Obj:Display()

        for _, Addon in Obj.Addons do
            if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                Addon.Toggled = NewVal
                Addon:Update()
            end
        end

        if not Obj.Disabled and Library.UpdateDependencyBoxes then
            Library:UpdateDependencyBoxes()
        end

        if not Obj.Disabled and not Obj.AnyKeyPickerPicking then
            Util.SafeCall(Obj.Callback, NewVal)
            Util.SafeCall(Obj.Changed, NewVal)
        end
    end

    function Obj:SetDisabled(Disabled: boolean)
        Obj.Disabled = Disabled == true
        Row.Active = not Obj.Disabled
        if Obj.TooltipTable then
            Obj.TooltipTable.Disabled = Obj.Disabled
        end
        Addons.UpdateAll(Obj)
        Obj:Display()
        if Library.UpdateDependencyBoxes then
            Library:UpdateDependencyBoxes()
        end
    end

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Row.Visible = Obj.Visible
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    function Obj:SetText(Text: string)
        Obj.Text = tostring(Text)
        Label.Text = Obj.Text
    end

    function Obj:Destroy()
        if Obj.Destroyed then
            return
        end
        Obj.Destroyed = true
        Addons.DestroyAll(Obj)
        if Obj.TooltipTable then
            Obj.TooltipTable:Destroy()
        end
        Cleanup:Clean()
        Row:Destroy()

        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then
            table.remove(Groupbox.Elements, ElemIdx)
        end
        if Idx ~= nil then
            Library.Toggles[Idx] = nil
        end
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    Input.Track(Row, {
        Hover = function(H)
            Hovered = H
            Obj:Display()
        end,
        Press = function(P)
            if not Obj.Disabled then
                if SwitchTrack then
                    Animator.Press(SwitchTrack, P, 0.92)
                elseif BoxFrame then
                    Animator.Press(BoxFrame, P, 0.9)
                end
            end
        end,
        Click = function()
            if not Obj.Disabled then
                Obj:SetValue(not Obj.Value)
            end
        end,
    }, Cleanup)

    Cleanup:Give(Theme.OnUpdate(function()
        Obj:Display()
    end))

    if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
        Obj.TooltipTable = Tooltip.Attach(Row, Obj.Tooltip, Obj.DisabledTooltip)
        Obj.TooltipTable.Disabled = Obj.Disabled
    end

    setmetatable(Obj, Addons.Meta)
    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then
        Library.Toggles[Idx] = Obj
    end

    Obj:Display()
    if Groupbox.Resize then
        Groupbox:Resize()
    end

    return Obj
end

function Toggle.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
    if Library.ForceCheckbox then
        return CreateToggle(Groupbox, Idx, Info, "Checkbox")
    end
    return CreateToggle(Groupbox, Idx, Info, "Switch")
end

function Toggle.CreateCheckbox(Groupbox: any, Idx: any, Info: { [string]: any }?)
    return CreateToggle(Groupbox, Idx, Info, "Checkbox")
end

return Toggle
