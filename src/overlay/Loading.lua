--[[
    overlay/Loading
    Frosted-glass startup / splash window with spinning loader, stepped
    progress bar, optional settings sidebar and error screen.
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

local Loading = {}
Loading.ContainerMeta = nil -- assigned by containers/BaseContainer

local DefaultLoading = {
    Title = "ZEN",
    Icon = nil,
    IconSize = UDim2.fromOffset(26, 26),
    LoadingIcon = "loader-2",
    LoadingIconColor = nil,
    LoadingIconTweenTime = 1,
    CurrentStep = 0,
    TotalSteps = 10,
    ShowSidebar = false,
    AlwaysOnTop = true,
    WindowWidth = 440,
    WindowHeight = 270,
    ContentWidth = 440,
    SidebarWidth = 240,
}

function Library:CreateLoading(LoadingInfo: { [string]: any }?)
    if Library.ActiveLoading and not Library.ActiveLoading.Destroyed then
        return Library.ActiveLoading
    end

    local Config = Util.Validate(LoadingInfo, DefaultLoading)
    local Cleanup = Maid.new()

    local Gui = New("ScreenGui", {
        Name = "ZenLoading",
        DisplayOrder = 999,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    Screen.ParentUI(Gui)
    Screen.SetAlwaysOnTop(Gui, Config.AlwaysOnTop)

    local InitialW = if Config.ShowSidebar then (Config.ContentWidth + Config.SidebarWidth) else Config.WindowWidth
    local Main = Primitives.Glass({
        Name = "LoadingWindow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(InitialW, Config.WindowHeight),
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = "WindowTransparency",
        ClipsDescendants = true,
        ZIndex = 2,
        Parent = Gui,
    }, Primitives.Radius.Window)

    local Scale = Screen.AddScale(Main, if Library.IsMobile then 0.15 else 0)

    local Content = New("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        Size = UDim2.new(0, if Config.ShowSidebar then Config.ContentWidth else Config.WindowWidth, 1, 0),
        ZIndex = 2,
        Parent = Main,
    })

    -- Top bar
    local TopBar = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 48),
        ZIndex = 3,
        Parent = Content,
    })
    Create.Padding(TopBar, 0, 16, 0, 16)
    Create.List(TopBar, Enum.FillDirection.Horizontal, 10, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    if Config.Icon then
        local IconBox = New("Frame", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.3,
            Size = Config.IconSize,
            ClipsDescendants = true,
            ZIndex = 3,
            Parent = TopBar,
        })
        Create.Corner(IconBox, Primitives.Radius.Small)
        Icons.Create(Config.Icon, {
            Size = UDim2.fromScale(1, 1),
            ImageColor3 = if Icons.IsImage(Config.Icon) then Color3.new(1, 1, 1) else "AccentColor",
            ZIndex = 4,
            Parent = IconBox,
        })
    end

    New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromScale(0, 1),
        Text = Util.Spaced(Config.Title),
        FontFace = "FontBold",
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = TopBar,
    })

    New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.55,
        Position = UDim2.fromOffset(0, 48),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 3,
        Parent = Content,
    })

    -- Center loading body
    local Inner = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 49),
        Size = UDim2.new(1, 0, 1, -49),
        ZIndex = 3,
        Parent = Content,
    })
    Create.Padding(Inner, 20, 28, 20, 28)
    Create.List(Inner, Enum.FillDirection.Vertical, 12, {
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local Spinner = Icons.Create(Config.LoadingIcon, {
        Size = UDim2.fromOffset(48, 48),
        ImageColor3 = Config.LoadingIconColor or "AccentColor",
        ZIndex = 4,
        Parent = Inner,
    })

    local StopSpin: (() -> ())?
    local function StartSpin(Period: number)
        if StopSpin then
            StopSpin()
            StopSpin = nil
        end
        if Period > 0 then
            StopSpin = Animator.Spin(Spinner, Period)
        else
            Spinner.Rotation = 0
        end
    end
    StartSpin(Config.LoadingIconTweenTime)

    local MessageLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = "Loading...",
        FontFace = "FontSemi",
        TextSize = 15,
        TextWrapped = true,
        ZIndex = 4,
        Parent = Inner,
    })

    local DescLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = "",
        FontFace = "FontRegular",
        TextTransparency = 0.35,
        TextSize = 12,
        TextWrapped = true,
        ZIndex = 4,
        Parent = Inner,
    })

    local BarTrack = New("Frame", {
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = 0.35,
        Size = UDim2.new(0.8, 0, 0, 8),
        ClipsDescendants = true,
        ZIndex = 4,
        Parent = Inner,
    })
    Create.Corner(BarTrack, "full")

    local BarFill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(0, 1),
        ZIndex = 5,
        Parent = BarTrack,
    })
    Create.Corner(BarFill, "full")

    local StepLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = string.format("%d / %d", Config.CurrentStep, Config.TotalSteps),
        FontFace = "FontMedium",
        TextTransparency = 0.4,
        TextSize = 11,
        ZIndex = 4,
        Parent = Inner,
    })

    -- Error page
    local ErrorFrame = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 49),
        Size = UDim2.new(1, 0, 1, -49),
        Visible = false,
        ZIndex = 3,
        Parent = Content,
    })
    Create.Padding(ErrorFrame, 18, 20, 18, 20)
    Create.List(ErrorFrame, Enum.FillDirection.Vertical, 10)

    New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = "Error",
        FontFace = "FontBold",
        TextColor3 = "RedColor",
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = ErrorFrame,
    })

    local ErrorLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = "",
        FontFace = "FontRegular",
        TextTransparency = 0.15,
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = ErrorFrame,
    })

    local ErrorButtons = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 5,
        ZIndex = 4,
        Parent = ErrorFrame,
    })
    Create.List(ErrorButtons, Enum.FillDirection.Horizontal, 8, {
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Wraps = true,
    })

    -- Optional Sidebar
    local SidebarFrame = New("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.25,
        Position = UDim2.fromOffset(Config.ContentWidth, 0),
        Size = UDim2.new(0, if Config.ShowSidebar then Config.SidebarWidth else 0, 1, 0),
        ClipsDescendants = true,
        Visible = Config.ShowSidebar,
        ZIndex = 2,
        Parent = Main,
    })
    New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.55,
        Size = UDim2.new(0, 1, 1, 0),
        ZIndex = 3,
        Parent = SidebarFrame,
    })

    local SidebarScroll = New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        ZIndex = 3,
        Parent = SidebarFrame,
    })
    Create.Padding(SidebarScroll, 12, 12, 12, 12)
    Create.List(SidebarScroll, Enum.FillDirection.Vertical, 8)

    local SidebarObj = {
        Container = SidebarScroll,
        Elements = {},
        DependencyBoxes = {},
        Resize = function() end,
    }
    if Loading.ContainerMeta then
        setmetatable(SidebarObj, Loading.ContainerMeta)
    end

    local Handle = {
        ScreenGui = Gui,
        Sidebar = SidebarObj,
        CurrentStep = Config.CurrentStep,
        TotalSteps = Config.TotalSteps,
        ShowSidebar = Config.ShowSidebar,
        WindowWidth = Config.WindowWidth,
        WindowHeight = Config.WindowHeight,
        ContentWidth = Config.ContentWidth,
        SidebarWidth = Config.SidebarWidth,
        IsError = false,
        Destroyed = false,
    }

    function Handle:UpdateLayout()
        local ShowSide = Handle.ShowSidebar and not Handle.IsError
        local TotalW = if ShowSide then (Handle.ContentWidth + Handle.SidebarWidth) else Handle.WindowWidth
        if ShowSide then
            SidebarFrame.Visible = true
        end
        Animator.Tween(Main, { Size = UDim2.fromOffset(TotalW, Handle.WindowHeight) }, "Normal")
        Animator.Tween(Content, { Size = UDim2.new(0, if ShowSide then Handle.ContentWidth else Handle.WindowWidth, 1, 0) }, "Normal")
        Animator.Tween(SidebarFrame, {
            Position = UDim2.fromOffset(Handle.ContentWidth, 0),
            Size = UDim2.new(0, if ShowSide then Handle.SidebarWidth else 0, 1, 0),
        }, "Normal")
        if not ShowSide then
            task.delay(0.22, function()
                if not Handle.ShowSidebar or Handle.IsError then
                    SidebarFrame.Visible = false
                end
            end)
        end
    end

    function Handle:SetMessage(Text: string)
        MessageLabel.Text = tostring(Text)
    end

    function Handle:SetDescription(Text: string)
        DescLabel.Text = tostring(Text)
    end

    function Handle:SetLoadingIcon(Icon: any)
        Icons.Apply(Spinner, Icon)
    end

    function Handle:SetLoadingIconTweenTime(Period: number)
        StartSpin(Period)
    end

    function Handle:SetLoadingIconColor(Color: Color3)
        Spinner.ImageColor3 = Color
    end

    function Handle:SetCurrentStep(Step: number)
        Handle.CurrentStep = math.clamp(Step, 0, math.max(1, Handle.TotalSteps))
        local Ratio = Handle.CurrentStep / math.max(1, Handle.TotalSteps)
        Animator.Tween(BarFill, { Size = UDim2.fromScale(Ratio, 1) }, "Fast")
        StepLabel.Text = string.format("%d / %d", Handle.CurrentStep, Handle.TotalSteps)
    end

    function Handle:SetTotalSteps(Total: number)
        Handle.TotalSteps = math.max(1, Total)
        Handle:SetCurrentStep(Handle.CurrentStep)
    end

    function Handle:SetWindowHeight(H: number)
        Handle.WindowHeight = H
        Handle:UpdateLayout()
    end

    function Handle:SetWindowWidth(W: number)
        Handle.WindowWidth = W
        Handle:UpdateLayout()
    end

    function Handle:SetContentWidth(W: number)
        Handle.ContentWidth = W
        Handle:UpdateLayout()
    end

    function Handle:SetSidebarWidth(W: number)
        Handle.SidebarWidth = W
        Handle:UpdateLayout()
    end

    function Handle:ShowSidebarPage(Enabled: boolean)
        Handle.ShowSidebar = Enabled == true
        Handle:UpdateLayout()
    end

    function Handle:ShowErrorPage(Enabled: boolean)
        Handle.IsError = Enabled == true
        Inner.Visible = not Handle.IsError
        ErrorFrame.Visible = Handle.IsError
        Handle:UpdateLayout()
    end

    function Handle:SetErrorMessage(Text: string)
        ErrorLabel.Text = tostring(Text)
    end

    function Handle:SetErrorButtons(Buttons: { [any]: any })
        for _, Child in ErrorButtons:GetChildren() do
            if Child:IsA("GuiObject") then
                Child:Destroy()
            end
        end
        for Idx, BtnInfo in Buttons do
            Primitives.PillButton({
                Text = BtnInfo.Title or tostring(Idx),
                Variant = BtnInfo.Variant or "Primary",
                Height = 28,
                ZIndex = 5,
                Parent = ErrorButtons,
                Callback = function()
                    if BtnInfo.Callback then
                        Util.SafeCall(BtnInfo.Callback, Handle)
                    end
                end,
            })
        end
    end

    function Handle:Destroy()
        if Handle.Destroyed then
            return
        end
        Handle.Destroyed = true
        if StopSpin then
            StopSpin()
            StopSpin = nil
        end
        Cleanup:Clean()
        Screen.RemoveScale(Scale)
        Gui:Destroy()
        if Library.ActiveLoading == Handle then
            Library.ActiveLoading = nil
        end
        if Library.Toggle and not Library.Toggled and not Library.Unloaded then
            Library:Toggle(true)
        end
    end

    Handle.Continue = Handle.Destroy

    Handle:SetCurrentStep(Handle.CurrentStep)
    if Library.Toggle and Library.Toggled and not Library.Unloaded then
        Library:Toggle(false)
    end

    Library.ActiveLoading = Handle
    return Handle
end

return Loading
