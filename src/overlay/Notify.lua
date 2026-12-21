--[[
    overlay/Notify
    Frosted-glass toast notifications modeled on the floating mini-cards in the
    visual reference. Supports all 4 screen corners, timed countdown bar, step
    progress, instance-bound lifetimes, persistent toasts, close buttons, icons
    and sound cues.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Animator = require("anim/Animator")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New
local SoundService = Services.SoundService

local Notify = {}

local Area: Frame?
local Order: { any } = {}

local function ParseSide(): (boolean, boolean)
    local Side = string.lower(tostring(Library.NotifySide or "Right"))
    return string.find(Side, "left") ~= nil, string.find(Side, "bottom") ~= nil
end

local function EnsureArea()
    if Area then
        return
    end
    Screen.Init()

    local IsLeft, IsBottom = ParseSide()
    Area = New("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(if IsLeft then 0 else 1, if IsBottom then 1 else 0),
        BackgroundTransparency = 1,
        Position = UDim2.new(if IsLeft then 0 else 1, if IsLeft then 14 else -14, if IsBottom then 1 else 0, if IsBottom then -14 else 14),
        Size = UDim2.new(0, 320, 1, -28),
        ZIndex = 1,
        Parent = Library.Layers.Notify,
    })
    Screen.AddScale(Area :: Frame)
end

local function Reflow(Snap: boolean?)
    local IsLeft, IsBottom = ParseSide()
    local XScale = if IsLeft then 0 else 1
    local YScale = if IsBottom then 1 else 0
    local Sign = if IsBottom then -1 else 1
    local OffsetY = 0

    for _, Toast in Order do
        local Wrapper: Frame = Toast._Wrapper
        if not Wrapper or not Wrapper.Parent then
            continue
        end
        local Target = UDim2.new(XScale, 0, YScale, OffsetY * Sign)
        if Snap or not Toast._Positioned then
            Wrapper.Position = Target
            Toast._Positioned = true
        else
            Animator.Tween(Wrapper, { Position = Target }, "Normal")
        end
        local Height = Wrapper.AbsoluteSize.Y / Library.DPIScale
        OffsetY += math.max(Height, 44) + 10
    end
end

function Library:SetNotifySide(Side: string)
    Library.NotifySide = Side
    EnsureArea()
    if not Area then
        return
    end

    local IsLeft, IsBottom = ParseSide()
    local Anchor = Vector2.new(if IsLeft then 0 else 1, if IsBottom then 1 else 0)
    Area.AnchorPoint = Anchor
    Area.Position = UDim2.new(Anchor.X, if IsLeft then 14 else -14, Anchor.Y, if IsBottom then -14 else 14)

    for _, Toast in Order do
        if Toast._Wrapper and Toast._Wrapper.Parent then
            Toast._Wrapper.AnchorPoint = Anchor
        end
    end
    Reflow(true)
end

function Library:Notify(...: any)
    EnsureArea()

    local First = select(1, ...)
    local Info: { [string]: any }
    if typeof(First) == "table" then
        Info = {
            Title = if First.Title ~= nil then tostring(First.Title) else nil,
            TitleColor = First.TitleColor,
            Description = if First.Description ~= nil then tostring(First.Description) else nil,
            DescriptionColor = First.DescriptionColor,
            Time = First.Time or First.Duration or 5,
            SoundId = First.SoundId,
            Volume = tonumber(First.Volume) or 1,
            Steps = First.Steps,
            Persist = First.Persist == true,
            Callback = if typeof(First.Callback) == "function" then First.Callback else nil,
            Closable = First.Closable == true,
            Icon = First.Icon,
            BigIcon = First.BigIcon,
            IconColor = First.IconColor,
        }
    else
        Info = {
            Description = tostring(First),
            Time = select(2, ...) or 5,
            SoundId = select(3, ...),
            Volume = tonumber(select(4, ...)) or 1,
        }
    end

    local Cleanup = Maid.new()
    local IsLeft, IsBottom = ParseSide()
    local Anchor = Vector2.new(if IsLeft then 0 else 1, if IsBottom then 1 else 0)

    local Wrapper = New("Frame", {
        Name = "ToastSlot",
        AnchorPoint = Anchor,
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(300, 0),
        Parent = Area,
    })

    local Card = Primitives.Glass({
        Name = "ToastCard",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.08,
        Position = UDim2.new(if IsLeft then -1 else 1, if IsLeft then -20 else 20, 0, 0),
        Size = UDim2.new(1, 0, 0, 0),
        ClipsDescendants = true,
        ZIndex = 2,
        Parent = Wrapper,
    }, Primitives.Radius.Card)

    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 3,
        Parent = Card,
    })
    Create.Padding(Body, 11, 13, 11, 13)
    Create.List(Body, Enum.FillDirection.Vertical, 8)

    local TopRow = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 3,
        Parent = Body,
    })
    Create.List(TopRow, Enum.FillDirection.Horizontal, 10, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    if Info.BigIcon then
        local Thumb = New("Frame", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.3,
            Size = UDim2.fromOffset(36, 36),
            ClipsDescendants = true,
            LayoutOrder = 0,
            ZIndex = 3,
            Parent = TopRow,
        })
        Create.Corner(Thumb, Primitives.Radius.Control)
        Icons.Create(Info.BigIcon, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = if Icons.IsImage(Info.BigIcon) then UDim2.fromScale(1, 1) else UDim2.fromOffset(20, 20),
            ImageColor3 = Info.IconColor or (if Icons.IsImage(Info.BigIcon) then Color3.new(1, 1, 1) else "AccentColor"),
            ScaleType = Enum.ScaleType.Crop,
            ZIndex = 4,
            Parent = Thumb,
        })
    end

    local TextCol = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, (if Info.BigIcon then -46 else 0) - (if Info.Closable then 24 else 0), 0, 0),
        LayoutOrder = 1,
        ZIndex = 3,
        Parent = TopRow,
    })
    Create.List(TextCol, Enum.FillDirection.Vertical, 3)

    local TitleLabel: TextLabel?
    if Info.Title then
        local TitleRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            ZIndex = 3,
            Parent = TextCol,
        })
        Create.List(TitleRow, Enum.FillDirection.Horizontal, 6, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if Info.Icon then
            Icons.Create(Info.Icon, {
                Size = UDim2.fromOffset(14, 14),
                ImageColor3 = Info.IconColor or "AccentColor",
                ZIndex = 4,
                Parent = TitleRow,
            })
        end

        TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, if Info.Icon then -20 else 0, 0, 0),
            Text = Info.Title,
            FontFace = "FontBold",
            TextColor3 = Info.TitleColor or "FontColor",
            TextSize = 13,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = TitleRow,
        })
    end

    local DescLabel: TextLabel?
    if Info.Description then
        DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Text = Info.Description,
            FontFace = "FontRegular",
            TextColor3 = Info.DescriptionColor or "FontColor",
            TextTransparency = if Info.DescriptionColor then 0 else 0.25,
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = TextCol,
        })
    end

    local ShowBar = (not Info.Persist and typeof(Info.Time) ~= "Instance") or typeof(Info.Steps) == "number"
    local BarTrack = New("Frame", {
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = 0.35,
        Size = UDim2.new(1, 0, 0, 3),
        Visible = ShowBar,
        LayoutOrder = 2,
        ZIndex = 3,
        Parent = Body,
    })
    Create.Corner(BarTrack, "full")

    local BarFill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(if typeof(Info.Steps) == "number" then 0 else 1, 1),
        ZIndex = 4,
        Parent = BarTrack,
    })
    Create.Corner(BarFill, "full")

    local Toast = {
        _Wrapper = Wrapper,
        _Positioned = false,
        Holder = Card,
        Destroyed = false,
        Steps = Info.Steps,
        Maid = Cleanup,
    }

    if Info.Closable then
        local CloseBtn = Primitives.IconButton({
            Icon = "x",
            Size = 20,
            IconSize = 11,
            Filled = false,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -8, 0, 8),
            ZIndex = 5,
            Parent = Card,
            Callback = function()
                Toast:Destroy("user")
            end,
        })
        Cleanup:Give(CloseBtn)
    end

    function Toast:Resize()
        Reflow(true)
    end

    function Toast:ChangeTitle(Text: string)
        if TitleLabel then
            TitleLabel.Text = tostring(Text)
            task.defer(Reflow, false)
        end
    end

    function Toast:ChangeDescription(Text: string)
        if DescLabel then
            DescLabel.Text = tostring(Text)
            task.defer(Reflow, false)
        end
    end

    function Toast:ChangeStep(Step: number)
        if typeof(Toast.Steps) == "number" and Toast.Steps > 0 then
            local Ratio = math.clamp((Step or 0) / Toast.Steps, 0, 1)
            Animator.Tween(BarFill, { Size = UDim2.fromScale(Ratio, 1) }, "Fast")
        end
    end

    function Toast:Destroy(Reason: string?)
        if Toast.Destroyed then
            return
        end
        Toast.Destroyed = true

        local Idx = table.find(Order, Toast)
        if Idx then
            table.remove(Order, Idx)
        end
        Library.Notifications[Wrapper] = nil

        if Info.Callback then
            Util.SafeCall(Info.Callback, Reason or "script")
        end

        Reflow(false)

        local Left = ParseSide()
        Animator.Tween(Card, { Position = UDim2.new(if Left then -1 else 1, if Left then -20 else 20, 0, 0) }, "Normal")
        task.delay(0.24, function()
            Cleanup:Clean()
            Wrapper:Destroy()
        end)
    end

    -- Optional sound cue
    if Info.SoundId then
        local SoundId = if typeof(Info.SoundId) == "number" then ("rbxassetid://" .. tostring(Info.SoundId)) else tostring(Info.SoundId)
        local Sound = New("Sound", {
            SoundId = SoundId,
            Volume = Info.Volume,
            PlayOnRemove = true,
            Parent = SoundService,
        })
        Sound:Destroy()
    end

    table.insert(Order, Toast)
    Library.Notifications[Wrapper] = Toast

    Cleanup:Connect(Wrapper:GetPropertyChangedSignal("AbsoluteSize"), function()
        Reflow(false)
    end)

    Reflow(true)
    Animator.Tween(Card, { Position = UDim2.fromOffset(0, 0) }, "Smooth")

    -- Lifetime handling
    if not Info.Persist then
        if typeof(Info.Time) == "Instance" then
            Cleanup:Connect((Info.Time :: Instance).Destroying, function()
                Toast:Destroy("instance")
            end)
        elseif typeof(Info.Time) == "number" and Info.Time > 0 then
            if typeof(Info.Steps) ~= "number" then
                Animator.Tween(BarFill, { Size = UDim2.fromScale(0, 1) }, TweenInfo.new(Info.Time, Enum.EasingStyle.Linear))
            end
            task.delay(Info.Time, function()
                if not Toast.Destroyed then
                    Toast:Destroy("timer")
                end
            end)
        end
    end

    return Toast
end

function Notify.ClearAll()
    for Index = #Order, 1, -1 do
        Order[Index]:Destroy("unload")
    end
end

return Notify
