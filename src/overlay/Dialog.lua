--[[
    overlay/Dialog
    Modal frosted-glass dialog with dimmed backdrop, optional custom element
    body (via BaseContainer metatable), and action footer buttons with
    variants and optional countdown wait-timers.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Animator = require("anim/Animator")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local Dialog = {}
Dialog.ContainerMeta = nil -- assigned by containers/BaseContainer

local DefaultDialog = {
    Title = "Dialog",
    Description = "",
    Icon = nil,
    TitleColor = nil,
    DescriptionColor = nil,
    AutoDismiss = true,
    OutsideClickDismiss = true,
    FooterButtons = {},
}

function Dialog.Create(Idx: any, Info: { [string]: any }?)
    Screen.Init()
    local Config = Util.Validate(Info, DefaultDialog)
    local Cleanup = Maid.new()

    local Backdrop = New("TextButton", {
        Name = "DialogBackdrop",
        BackgroundColor3 = "DarkColor",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 1,
        Parent = Library.Layers.Dialogs,
    })
    Animator.Tween(Backdrop, { BackgroundTransparency = 0.45 }, "Normal")

    local Card = Primitives.Glass({
        Name = "DialogCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(400, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.06,
        ZIndex = 2,
        Parent = Backdrop,
    }, Primitives.Radius.Window)

    local CardScale = Screen.AddScale(Card)
    if Library.Animations.Enabled then
        local Base = CardScale.Scale
        CardScale.Scale = Base * 0.92
        Animator.Tween(CardScale, { Scale = Base }, "Spring")
    end

    local Inner = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 3,
        Parent = Card,
    })
    Create.Padding(Inner, 18, 20, 18, 20)
    Create.List(Inner, Enum.FillDirection.Vertical, 12)

    -- Header
    local Header = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 1,
        ZIndex = 3,
        Parent = Inner,
    })
    Create.List(Header, Enum.FillDirection.Vertical, 6)

    local TitleRow = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 3,
        Parent = Header,
    })
    Create.List(TitleRow, Enum.FillDirection.Horizontal, 8, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    if Config.Icon then
        Icons.Create(Config.Icon, {
            Size = UDim2.fromOffset(18, 18),
            ImageColor3 = Config.TitleColor or "AccentColor",
            ZIndex = 4,
            Parent = TitleRow,
        })
    end

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, if Config.Icon then -26 else 0, 0, 0),
        Text = Config.Title,
        FontFace = "FontBold",
        TextColor3 = Config.TitleColor or "FontColor",
        TextSize = 16,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = TitleRow,
    })

    local DescLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Config.Description or "",
        FontFace = "FontRegular",
        TextColor3 = Config.DescriptionColor or "FontColor",
        TextTransparency = if Config.DescriptionColor then 0 else 0.25,
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = Config.Description ~= nil and Config.Description ~= "",
        ZIndex = 4,
        Parent = Header,
    })

    -- Body for child elements
    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = false,
        LayoutOrder = 2,
        ZIndex = 3,
        Parent = Inner,
    })
    Create.List(Body, Enum.FillDirection.Vertical, 8)

    local Divider = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.55,
        Size = UDim2.new(1, 0, 0, 1),
        Visible = false,
        LayoutOrder = 3,
        ZIndex = 3,
        Parent = Inner,
    })

    local Footer = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = false,
        LayoutOrder = 4,
        ZIndex = 3,
        Parent = Inner,
    })
    Create.List(Footer, Enum.FillDirection.Horizontal, 8, {
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Wraps = true,
    })

    local FooterMap: { [any]: any } = {}

    local Handle = {
        Idx = Idx,
        Destroyed = false,
        Elements = {},
        DependencyBoxes = {},
        Container = Body,
        Holder = Card,
        OutsideClickDismiss = Config.OutsideClickDismiss,
        Maid = Cleanup,
    }

    function Handle:Resize()
        Body.Visible = #Handle.Elements > 0
        local HasButtons = next(FooterMap) ~= nil
        Footer.Visible = HasButtons
        Divider.Visible = HasButtons
    end

    function Handle:SetTitle(Text: string)
        TitleLabel.Text = tostring(Text)
    end

    function Handle:SetDescription(Text: string)
        DescLabel.Text = tostring(Text)
        DescLabel.Visible = Text ~= ""
    end

    function Handle:RemoveFooterButton(ButtonIdx: any)
        local Existing = FooterMap[ButtonIdx]
        if Existing then
            Existing:Destroy()
            FooterMap[ButtonIdx] = nil
            Handle:Resize()
        end
    end

    function Handle:SetButtonDisabled(ButtonIdx: any, Disabled: boolean)
        local Existing = FooterMap[ButtonIdx]
        if Existing then
            Existing:SetDisabled(Disabled)
        end
    end

    function Handle:SetButtonOrder(ButtonIdx: any, Order: number)
        local Existing = FooterMap[ButtonIdx]
        if Existing and Existing.Button then
            Existing.Button.LayoutOrder = Order
        end
    end

    function Handle:AddFooterButton(ButtonIdx: any, ButtonInfo: { [string]: any })
        Handle:RemoveFooterButton(ButtonIdx)
        local WaitTime = tonumber(ButtonInfo.WaitTime) or 0

        local Btn = Primitives.PillButton({
            Text = ButtonInfo.Title or tostring(ButtonIdx),
            Icon = ButtonInfo.Icon,
            Variant = ButtonInfo.Variant or "Primary",
            Height = 30,
            LayoutOrder = ButtonInfo.Order or 0,
            ZIndex = 4,
            Parent = Footer,
            Callback = function()
                if ButtonInfo.Callback then
                    Util.SafeCall(ButtonInfo.Callback, Handle)
                end
                if Config.AutoDismiss then
                    Handle:Dismiss()
                end
            end,
        })

        if WaitTime > 0 then
            Btn:SetDisabled(true)
            local Bar = New("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.fromScale(0, 1),
                Size = UDim2.new(0, 0, 0, 2),
                BackgroundColor3 = "AccentColor",
                ZIndex = 5,
                Parent = Btn.Button,
            })
            Animator.Tween(Bar, { Size = UDim2.new(1, 0, 0, 2) }, TweenInfo.new(WaitTime, Enum.EasingStyle.Linear))
            task.delay(WaitTime, function()
                if Handle.Destroyed or not Btn.Button.Parent then
                    return
                end
                Btn:SetDisabled(false)
                Animator.Tween(Bar, { BackgroundTransparency = 1 }, "Fast")
            end)
        end

        FooterMap[ButtonIdx] = Btn
        Handle:Resize()
        return Btn
    end

    function Handle:Dismiss()
        if Handle.Destroyed then
            return
        end
        Handle.Destroyed = true
        if Library.ActiveDialog == Handle then
            Library.ActiveDialog = nil
        end
        if Idx ~= nil and Library.Dialogues then
            Library.Dialogues[Idx] = nil
        end

        for Index = #Handle.Elements, 1, -1 do
            local Elem = Handle.Elements[Index]
            if Elem and Elem.Destroy then
                Elem:Destroy()
            end
        end
        table.clear(Handle.Elements)

        for _, Btn in FooterMap do
            Btn:Destroy()
        end
        table.clear(FooterMap)

        Animator.Tween(Backdrop, { BackgroundTransparency = 1 }, "Fast")
        Animator.Tween(CardScale, { Scale = CardScale.Scale * 0.94 }, "Fast")
        task.delay(0.16, function()
            Cleanup:Clean()
            Screen.RemoveScale(CardScale)
            Backdrop:Destroy()
        end)
    end

    Handle.Destroy = Handle.Dismiss

    Cleanup:Connect(Backdrop.MouseButton1Click, function()
        if Handle.OutsideClickDismiss then
            Handle:Dismiss()
        end
    end)

    if Dialog.ContainerMeta then
        setmetatable(Handle, Dialog.ContainerMeta)
    end

    for ButtonIdx, ButtonInfo in Config.FooterButtons do
        local Key = if typeof(ButtonIdx) == "number" and ButtonInfo.Id then ButtonInfo.Id else ButtonIdx
        Handle:AddFooterButton(Key, ButtonInfo)
    end

    Handle:Resize()
    Library.Dialogues = Library.Dialogues or {}
    if Idx ~= nil then
        Library.Dialogues[Idx] = Handle
    end
    Library.ActiveDialog = Handle

    return Handle
end

function Library:AddDialog(Idx: any, Info: { [string]: any }?)
    return Dialog.Create(Idx, Info)
end

return Dialog
