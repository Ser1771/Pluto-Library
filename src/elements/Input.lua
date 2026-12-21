--[[
    elements/Input
    Frosted glass text field with animated accent focus stroke, optional
    numeric filtering, MaxLength, AllowEmpty/EmptyReset, VerifyValue, Finished
    mode and Settings addon.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Addons = require("elements/Addons")

local New = Create.New

local InputElement = {}

local DefaultInfo = {
    Text = "Input",
    Default = "",
    Finished = false,
    Numeric = false,
    ClearTextOnFocus = true,
    ClearTextOnBlur = false,
    Placeholder = "",
    AllowEmpty = true,
    EmptyReset = "---",
    MaxLength = nil,
    VerifyValue = nil,
    Callback = function() end,
    Changed = function() end,
    Disabled = false,
    Visible = true,
    Tooltip = nil,
    DisabledTooltip = nil,
}

function InputElement.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    if typeof(Config.VerifyValue) == "function" then
        Config.Finished = true
    end
    local Cleanup = Maid.new()

    local HasTitle = typeof(Config.Text) == "string" and Config.Text ~= ""
    local Holder = New("Frame", {
        Name = "Input_" .. tostring(Idx),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, if HasTitle then 50 else 30),
        Visible = Config.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })

    local Label = New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        Text = Config.Text or "",
        FontFace = "FontMedium",
        TextSize = 13,
        TextTransparency = 0.15,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = HasTitle,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local FieldRow = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 30),
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })
    Create.List(FieldRow, Enum.FillDirection.Horizontal, 6, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local Box = New("TextBox", {
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = "ControlTransparency",
        ClearTextOnFocus = not Config.Disabled and Config.ClearTextOnFocus,
        PlaceholderText = Config.Placeholder or "",
        Size = UDim2.fromScale(1, 1),
        Text = tostring(Config.Default or ""),
        TextEditable = not Config.Disabled,
        FontFace = "FontRegular",
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClipsDescendants = true,
        ZIndex = FieldRow.ZIndex + 1,
        Parent = FieldRow,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Box })
    Create.Corner(Box, Primitives.Radius.Control)
    Create.Padding(Box, 0, 10, 0, 10)
    local Stroke = Create.Stroke(Box)

    local Obj = {
        Type = "Input",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        Label = Label,
        Container = Box,
        AddonHost = FieldRow,
        Text = Config.Text,
        Value = tostring(Config.Default or ""),
        Default = tostring(Config.Default or ""),
        Finished = Config.Finished == true,
        Numeric = Config.Numeric == true,
        ClearTextOnFocus = Config.ClearTextOnFocus == true,
        ClearTextOnBlur = Config.ClearTextOnBlur == true,
        Placeholder = Config.Placeholder or "",
        AllowEmpty = Config.AllowEmpty ~= false,
        EmptyReset = Config.EmptyReset or "---",
        MaxLength = Config.MaxLength,
        VerifyValue = Config.VerifyValue,
        Disabled = Config.Disabled == true,
        Visible = Config.Visible ~= false,
        Tooltip = Config.Tooltip,
        DisabledTooltip = Config.DisabledTooltip,
        TooltipTable = nil,
        Callback = Config.Callback,
        Changed = Config.Changed,
        Addons = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    local Focused = false
    function Obj:UpdateColors()
        if Obj.Destroyed or Library.Unloaded then
            return
        end
        local Disabled = Obj.Disabled
        Label.TextTransparency = if Disabled then 0.65 else 0.15
        Box.TextTransparency = if Disabled then 0.65 else 0
        Animator.Tween(Box, {
            BackgroundTransparency = if Disabled then 0.72 elseif Focused then math.max(Theme.Get("ControlTransparency") - 0.18, 0) else Theme.Get("ControlTransparency"),
        }, "Fast")
        Animator.Tween(Stroke, {
            Color = if Focused and not Disabled then Theme.Get("AccentColor") else Theme.Get("OutlineColor"),
            Transparency = if Disabled then 0.75 elseif Focused then 0.15 else Theme.Get("StrokeTransparency"),
        }, "Fast")
    end

    function Obj:OnChanged(Callback: (string) -> ())
        Obj.Changed = Callback
    end

    function Obj:SetValue(Raw: any)
        local Text = tostring(Raw or "")
        if not Obj.AllowEmpty and Util.Trim(Text) == "" then
            Text = Obj.EmptyReset
        end
        if typeof(Obj.MaxLength) == "number" and #Text > Obj.MaxLength then
            Text = string.sub(Text, 1, Obj.MaxLength)
        end
        if Obj.Numeric and #Text > 0 and tonumber(Text) == nil then
            Text = Obj.Value
        end
        if typeof(Obj.VerifyValue) == "function" and Text ~= Obj.EmptyReset and Obj.VerifyValue(Text) ~= true then
            Text = Obj.EmptyReset
        end

        Obj.Value = Text
        if Box.Text ~= Text then
            Box.Text = Text
        end

        if not Obj.Disabled then
            Util.SafeCall(Obj.Callback, Obj.Value)
            Util.SafeCall(Obj.Changed, Obj.Value)
        end
    end

    function Obj:SetDisabled(Disabled: boolean)
        Obj.Disabled = Disabled == true
        Box.TextEditable = not Obj.Disabled
        Box.ClearTextOnFocus = not Obj.Disabled and Obj.ClearTextOnFocus
        if Obj.TooltipTable then
            Obj.TooltipTable.Disabled = Obj.Disabled
        end
        Addons.UpdateAll(Obj)
        Obj:UpdateColors()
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
        Label.Text = Obj.Text
        local Show = Obj.Text ~= ""
        Label.Visible = Show
        Holder.Size = UDim2.new(1, 0, 0, if Show then 50 else 30)
        if Groupbox.Resize then
            Groupbox:Resize()
        end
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

    Cleanup:Connect(Box.Focused, function()
        Focused = true
        Obj:UpdateColors()
    end)

    Cleanup:Connect(Box.FocusLost, function(Enter)
        Focused = false
        Obj:UpdateColors()
        if Obj.Finished then
            if Enter then
                Obj:SetValue(Box.Text)
            elseif Obj.ClearTextOnBlur then
                Box.Text = Obj.Value
            end
        end
    end)

    if not Obj.Finished then
        Cleanup:Connect(Box:GetPropertyChangedSignal("Text"), function()
            if Box.Text ~= Obj.Value then
                Obj:SetValue(Box.Text)
            end
        end)
    end

    Cleanup:Give(Theme.OnUpdate(function()
        Obj:UpdateColors()
    end))

    if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
        Obj.TooltipTable = Tooltip.Attach(Box, Obj.Tooltip, Obj.DisabledTooltip)
        Obj.TooltipTable.Disabled = Obj.Disabled
    end

    Obj.AddSettings = Addons.Methods.AddSettings
    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then
        Library.Options[Idx] = Obj
    end

    Obj:UpdateColors()
    if Groupbox.Resize then
        Groupbox:Resize()
    end

    return Obj
end

return InputElement
