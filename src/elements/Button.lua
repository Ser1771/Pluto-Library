--[[
    elements/Button
    Frosted glass action button supporting:
      - Icon + optional frosted Badge pill (SetBadge)
      - DoubleClick confirmation with customizable ConfirmText
      - HoldTime (hold-to-trigger with smooth animated fill bar)
      - Cooldown / Timeout (post-click countdown label + draining bar)
      - Loading state (SetLoading with spinning loader icon)
      - Risky styling, Disabled state, Tooltips
      - SubButton (split row via Button:AddButton)
      - KeyPicker ("Press") & Settings addons
]]

local Library = require("core/Context")
local Services = require("core/Services")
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
local RunService = Services.RunService

local Button = {}

local function ParseArgs(...: any): { [string]: any }
    local First, Second = select(1, ...), select(2, ...)
    local Info: { [string]: any } = {}
    if typeof(First) == "table" or typeof(Second) == "table" then
        local Params = if typeof(First) == "table" then First else Second
        Info.Text = Params.Text or ""
        Info.Func = Params.Func or Params.Callback or function() end
        Info.DoubleClick = Params.DoubleClick == true
        Info.ConfirmText = Params.ConfirmText or "Confirm?"
        Info.HoldTime = tonumber(Params.HoldTime or Params.HoldDuration) or 0
        Info.Cooldown = tonumber(Params.Cooldown or Params.Timeout) or 0
        Info.Badge = Params.Badge
        Info.Icon = Params.Icon or Params.IconName
        Info.Tooltip = Params.Tooltip
        Info.DisabledTooltip = Params.DisabledTooltip
        Info.Risky = Params.Risky == true
        Info.Disabled = Params.Disabled == true
        Info.Visible = if typeof(Params.Visible) == "boolean" then Params.Visible else true
        Info.Idx = if typeof(Second) == "table" then First else nil
    else
        Info.Text = First or ""
        Info.Func = Second or function() end
        Info.DoubleClick = false
        Info.ConfirmText = "Confirm?"
        Info.HoldTime = 0
        Info.Cooldown = 0
        Info.Visible = true
        Info.Idx = select(3, ...)
    end
    return Info
end

local function BuildOne(Groupbox: any, Holder: Frame, Info: { [string]: any }, IsSub: boolean)
    local Cleanup = Maid.new()

    local Base = New("TextButton", {
        Name = if IsSub then "SubButton" else "Button",
        Active = not Info.Disabled,
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = "ControlTransparency",
        LayoutOrder = if IsSub then 2 else 0,
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        Visible = Info.Visible ~= false,
        ZIndex = (Holder.ZIndex or 1) + 1,
        Parent = Holder,
    })
    Create.Corner(Base, Primitives.Radius.Control)
    local Stroke = Create.Stroke(Base)

    -- Progress fill overlay (used by HoldTime and Cooldown) — rounded to fit button
    local ProgressFill = New("Frame", {
        Name = "ProgressFill",
        BackgroundColor3 = if Info.Risky then "DestructiveColor" else "AccentColor",
        BackgroundTransparency = 0.72,
        Size = UDim2.fromScale(0, 1),
        Visible = false,
        ZIndex = Base.ZIndex + 1,
        Parent = Base,
    })
    Create.Corner(ProgressFill, Primitives.Radius.Control)

    -- Inset rounded bottom progress bar (fits cleanly inside button corners)
    local ProgressTrack = New("Frame", {
        Name = "ProgressTrack",
        AnchorPoint = Vector2.new(0.5, 1),
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 1, -2),
        Size = UDim2.new(1, -12, 0, 2),
        ClipsDescendants = true,
        ZIndex = Base.ZIndex + 3,
        Parent = Base,
    })
    local ProgressLine = New("Frame", {
        Name = "ProgressLine",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = if Info.Risky then "RedColor" else "AccentColor",
        Size = UDim2.new(0, 0, 1, 0),
        Visible = false,
        ZIndex = Base.ZIndex + 3,
        Parent = ProgressTrack,
    })
    Create.Corner(ProgressLine, "full")

    local Content = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(0, 1),
        ZIndex = Base.ZIndex + 2,
        Parent = Base,
    })
    Create.List(Content, Enum.FillDirection.Horizontal, 6, {
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local IconImg = Icons.Create(Info.Icon, {
        Size = UDim2.fromOffset(14, 14),
        Visible = Info.Icon ~= nil,
        ImageColor3 = if Info.Risky then "RedColor" else "FontColor",
        ZIndex = Base.ZIndex + 2,
        Parent = Content,
    })

    local SpinnerImg = Icons.Create("loader-2", {
        Size = UDim2.fromOffset(14, 14),
        Visible = false,
        ImageColor3 = "AccentColor",
        ZIndex = Base.ZIndex + 2,
        Parent = Content,
    })

    local Label = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromScale(0, 1),
        Text = Info.Text,
        FontFace = "FontSemi",
        TextColor3 = if Info.Risky then "RedColor" else "FontColor",
        TextSize = 12,
        Visible = Info.Text ~= "",
        LayoutOrder = 1,
        ZIndex = Base.ZIndex + 2,
        Parent = Content,
    })

    -- Optional frosted pill badge (e.g. "HOLD", "NEW", "3s")
    local DefaultBadge = Info.Badge
    if DefaultBadge == nil and Info.HoldTime > 0 then
        DefaultBadge = string.format("HOLD %.1fs", Info.HoldTime)
    end

    local BadgePill = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(1, -6, 0.5, 0),
        Size = UDim2.fromOffset(0, 16),
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = 0.45,
        Visible = DefaultBadge ~= nil and DefaultBadge ~= "",
        ZIndex = Base.ZIndex + 2,
        Parent = Base,
    })
    Create.Corner(BadgePill, "full")
    Create.Padding(BadgePill, 0, 6, 0, 6)
    local BadgeLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromScale(0, 1),
        Text = tostring(DefaultBadge or ""),
        FontFace = "FontBold",
        TextSize = 9,
        TextTransparency = 0.2,
        ZIndex = Base.ZIndex + 3,
        Parent = BadgePill,
    })

    local Obj = {
        Type = if IsSub then "SubButton" else "Button",
        Idx = Info.Idx,
        Parent = Groupbox,
        Holder = Holder,
        Base = Base,
        Label = Label,
        TextLabel = Label,
        AddonHost = Holder,
        Text = Info.Text,
        Func = Info.Func,
        DoubleClick = Info.DoubleClick == true,
        ConfirmText = Info.ConfirmText,
        HoldTime = Info.HoldTime,
        Cooldown = Info.Cooldown,
        Badge = DefaultBadge,
        Icon = Info.Icon,
        Risky = Info.Risky == true,
        Disabled = Info.Disabled == true,
        Loading = false,
        OnCooldown = false,
        Visible = Info.Visible ~= false,
        Tooltip = Info.Tooltip,
        DisabledTooltip = Info.DisabledTooltip,
        TooltipTable = nil,
        Addons = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    local Hovered = false
    local Confirming = false
    local Holding = false
    local StopSpin: (() -> ())?

    local function IsBlocked(): boolean
        return Obj.Disabled or Obj.Loading or Obj.OnCooldown
    end

    function Obj:UpdateColors()
        if Obj.Destroyed or Library.Unloaded then
            return
        end
        local Blocked = IsBlocked()
        local BaseT: number = Theme.Get("ControlTransparency")
        local Fill: Color3 = if Confirming then Theme.Get("AccentColor") else Theme.Get("MainColor")
        local TextCol: Color3 = if Confirming
            then Util.Contrast(Fill)
            elseif Obj.Risky then Theme.Get("RedColor")
            else Theme.Get("FontColor")

        Animator.Tween(Base, {
            BackgroundColor3 = Fill,
            BackgroundTransparency = if Blocked then 0.72 elseif Confirming then 0.08 elseif Hovered or Holding then math.max(BaseT - 0.22, 0) else BaseT,
        }, "Fast")
        Animator.Tween(Stroke, {
            Color = if Confirming or Holding then Theme.Get("AccentColor") else Theme.Get("OutlineColor"),
            Transparency = if Blocked then 0.75 elseif Holding then 0.15 else Theme.Get("StrokeTransparency"),
        }, "Fast")
        Animator.Tween(Label, {
            TextColor3 = TextCol,
            TextTransparency = if Blocked then 0.55 elseif Hovered or Confirming or Holding then 0 else 0.12,
        }, "Fast")
        Animator.Tween(IconImg, {
            ImageColor3 = TextCol,
            ImageTransparency = if Blocked then 0.55 elseif Hovered or Confirming or Holding then 0 else 0.12,
        }, "Fast")
        ProgressFill.BackgroundColor3 = if Obj.Risky then Theme.Get("DestructiveColor") else Theme.Get("AccentColor")
        ProgressLine.BackgroundColor3 = if Obj.Risky then Theme.Get("RedColor") else Theme.Get("AccentColor")
    end

    local function StartCooldown()
        if Obj.Cooldown <= 0 then
            return
        end
        Obj.OnCooldown = true
        Base.Active = false
        ProgressFill.Visible = true
        ProgressLine.Visible = true
        ProgressFill.Size = UDim2.fromScale(1, 1)
        ProgressLine.Size = UDim2.new(1, 0, 0, 2)
        Obj:UpdateColors()

        local Start = os.clock()
        local Duration = Obj.Cooldown
        task.spawn(function()
            while Obj.OnCooldown and not Obj.Destroyed do
                local Elapsed = os.clock() - Start
                local Remaining = Duration - Elapsed
                if Remaining <= 0 then
                    break
                end
                local Ratio = math.clamp(Remaining / Duration, 0, 1)
                ProgressFill.Size = UDim2.fromScale(Ratio, 1)
                ProgressLine.Size = UDim2.new(Ratio, 0, 0, 2)
                Label.Text = string.format("%s (%.1fs)", Obj.Text, Remaining)
                RunService.RenderStepped:Wait()
            end
            if Obj.Destroyed then
                return
            end
            Obj.OnCooldown = false
            Base.Active = not Obj.Disabled
            ProgressFill.Visible = false
            ProgressLine.Visible = false
            Label.Text = Obj.Text
            Obj:UpdateColors()
        end)
    end

    local function TriggerAction()
        StartCooldown()
        Util.SafeCall(Obj.Func, Obj)
    end

    local ConfirmToken = 0
    local function HandleClick()
        if IsBlocked() or Obj.HoldTime > 0 then
            return
        end
        if Obj.DoubleClick then
            if not Confirming then
                Confirming = true
                ConfirmToken += 1
                local Token = ConfirmToken
                Label.Text = Obj.ConfirmText
                Label.Visible = true
                IconImg.Visible = false
                Obj:UpdateColors()
                task.delay(1.4, function()
                    if Token == ConfirmToken and Confirming and not Obj.Destroyed then
                        Confirming = false
                        Label.Text = Obj.Text
                        Label.Visible = Obj.Text ~= ""
                        IconImg.Visible = Obj.Icon ~= nil
                        Obj:UpdateColors()
                    end
                end)
                return
            end
            Confirming = false
            ConfirmToken += 1
            Label.Text = Obj.Text
            Label.Visible = Obj.Text ~= ""
            IconImg.Visible = Obj.Icon ~= nil
            Obj:UpdateColors()
        end
        TriggerAction()
    end

    -- Hold-to-confirm logic
    local HoldToken = 0
    local function BeginHold()
        if IsBlocked() or Obj.HoldTime <= 0 or Holding then
            return
        end
        Holding = true
        HoldToken += 1
        local Token = HoldToken
        ProgressFill.Visible = true
        ProgressLine.Visible = true
        ProgressFill.Size = UDim2.fromScale(0, 1)
        ProgressLine.Size = UDim2.new(0, 0, 0, 2)
        Obj:UpdateColors()

        local Start = os.clock()
        local Duration = Obj.HoldTime
        task.spawn(function()
            while Holding and Token == HoldToken and not Obj.Destroyed do
                local Ratio = math.clamp((os.clock() - Start) / Duration, 0, 1)
                ProgressFill.Size = UDim2.fromScale(Ratio, 1)
                ProgressLine.Size = UDim2.new(Ratio, 0, 0, 2)
                if Ratio >= 1 then
                    Holding = false
                    ProgressFill.Visible = false
                    ProgressLine.Visible = false
                    Obj:UpdateColors()
                    TriggerAction()
                    return
                end
                RunService.RenderStepped:Wait()
            end
        end)
    end

    local function CancelHold()
        if not Holding then
            return
        end
        Holding = false
        HoldToken += 1
        Animator.Tween(ProgressFill, { Size = UDim2.fromScale(0, 1) }, "Fast")
        Animator.Tween(ProgressLine, { Size = UDim2.new(0, 0, 0, 2) }, "Fast")
        task.delay(0.14, function()
            if not Holding and not Obj.OnCooldown and not Obj.Destroyed then
                ProgressFill.Visible = false
                ProgressLine.Visible = false
            end
        end)
        Obj:UpdateColors()
    end

    Input.Track(Base, {
        Hover = function(H)
            Hovered = H
            if not H then
                CancelHold()
            end
            Obj:UpdateColors()
        end,
        Press = function(P)
            if not IsBlocked() then
                Animator.Press(Base, P, 0.96)
                if Obj.HoldTime > 0 then
                    if P then BeginHold() else CancelHold() end
                end
            elseif not P then
                CancelHold()
            end
        end,
        Click = HandleClick,
    }, Cleanup)

    Cleanup:Give(Theme.OnUpdate(function()
        Obj:UpdateColors()
    end))

    function Obj:SetDisabled(Disabled: boolean)
        Obj.Disabled = Disabled == true
        Base.Active = not IsBlocked()
        if Obj.TooltipTable then
            Obj.TooltipTable.Disabled = Obj.Disabled
        end
        Addons.UpdateAll(Obj)
        Obj:UpdateColors()
    end

    function Obj:SetLoading(Loading: boolean, LoadingText: string?)
        Obj.Loading = Loading == true
        Base.Active = not IsBlocked()
        if StopSpin then
            StopSpin()
            StopSpin = nil
        end
        if Obj.Loading then
            IconImg.Visible = false
            SpinnerImg.Visible = true
            StopSpin = Animator.Spin(SpinnerImg, 0.9)
            if LoadingText then
                Label.Text = LoadingText
            end
        else
            SpinnerImg.Visible = false
            IconImg.Visible = Obj.Icon ~= nil
            Label.Text = Obj.Text
        end
        Obj:UpdateColors()
    end

    function Obj:SetBadge(Text: string?)
        Obj.Badge = Text
        local Show = typeof(Text) == "string" and Text ~= ""
        BadgeLabel.Text = Text or ""
        BadgePill.Visible = Show
    end

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        if IsSub then
            Base.Visible = Obj.Visible
        else
            Holder.Visible = Obj.Visible
        end
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    function Obj:SetText(Text: string)
        Obj.Text = tostring(Text)
        if not Confirming and not Obj.Loading and not Obj.OnCooldown then
            Label.Text = Obj.Text
            Label.Visible = Obj.Text ~= ""
        end
    end

    function Obj:SetIcon(Icon: any)
        Obj.Icon = Icon
        Icons.Apply(IconImg, Icon)
        IconImg.Visible = Icon ~= nil and not Confirming and not Obj.Loading
    end

    function Obj:Trigger()
        if not IsBlocked() then
            TriggerAction()
        end
    end

    Cleanup:Give(function()
        if StopSpin then
            StopSpin()
            StopSpin = nil
        end
    end)

    if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
        Obj.TooltipTable = Tooltip.Attach(Base, Obj.Tooltip, Obj.DisabledTooltip)
        Obj.TooltipTable.Disabled = Obj.Disabled
    end

    Obj.AddKeyPicker = Addons.Methods.AddKeyPicker
    Obj.AddSettings = Addons.Methods.AddSettings

    if Info.Idx ~= nil then
        Library.Buttons[Info.Idx] = Obj
    else
        table.insert(Library.Buttons, Obj)
    end

    Obj:UpdateColors()
    return Obj
end

function Button.Create(Groupbox: any, ...: any)
    local Info = ParseArgs(...)

    local Holder = New("Frame", {
        Name = "ButtonRow",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        Visible = Info.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.List(Holder, Enum.FillDirection.Horizontal, 6, {
        HorizontalFlex = Enum.UIFlexAlignment.Fill,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local Primary = BuildOne(Groupbox, Holder, Info, false)

    function Primary:AddButton(...: any)
        local SubInfo = ParseArgs(...)
        local Sub = BuildOne(Groupbox, Holder, SubInfo, true)
        Primary.SubButton = Sub

        function Sub:Destroy()
            if Sub.Destroyed then return end
            Sub.Destroyed = true
            Addons.DestroyAll(Sub)
            if Sub.TooltipTable then Sub.TooltipTable:Destroy() end
            Sub.Maid:Clean()
            Sub.Base:Destroy()
            if SubInfo.Idx ~= nil then Library.Buttons[SubInfo.Idx] = nil end
        end

        return Sub
    end

    function Primary:Destroy()
        if Primary.Destroyed then return end
        Primary.Destroyed = true
        if Primary.SubButton then Primary.SubButton:Destroy() end
        Addons.DestroyAll(Primary)
        if Primary.TooltipTable then Primary.TooltipTable:Destroy() end
        Primary.Maid:Clean()
        Holder:Destroy()

        local ElemIdx = table.find(Groupbox.Elements, Primary)
        if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
        if Info.Idx ~= nil then Library.Buttons[Info.Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    table.insert(Groupbox.Elements, Primary)
    if Groupbox.Resize then Groupbox:Resize() end

    return Primary
end

return Button
