--[[
    overlay/Tooltip
    Shared frosted-glass hover tooltip with viewport clamping and smooth fade.
    Supports separate text for normal and disabled states.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Theme = require("theme/Theme")
local Maid = require("core/Maid")

local New = Create.New
local RunService = Services.RunService

local Tooltip = {}

local Bubble: Frame?
local Label: TextLabel?
local ActiveTarget: GuiObject?
local RenderConn: RBXScriptConnection?

local function EnsureBubble()
    if Bubble then
        return
    end
    Screen.Init()

    Bubble = Primitives.Glass({
        Name = "Tooltip",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.08,
        Size = UDim2.fromOffset(0, 0),
        Visible = false,
        ZIndex = 2,
        Parent = Library.Layers.Tooltips,
    }, Primitives.Radius.Small)

    Screen.AddScale(Bubble :: Frame)
    Create.Padding(Bubble :: Frame, 5, 9, 5, 9)

    Label = New("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        Text = "",
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 3,
        Parent = Bubble,
    })
end

local function PositionAtMouse()
    if not Bubble or not Bubble.Visible then
        return
    end
    local MousePos = Services.UserInputService:GetMouseLocation()
    local Viewport = if Services.Workspace.CurrentCamera
        then Services.Workspace.CurrentCamera.ViewportSize
        else Vector2.new(1920, 1080)

    local OffsetX = if Library.ShowCustomCursor then 12 else 16
    local OffsetY = if Library.ShowCustomCursor then 12 else 14
    local Size = Bubble.AbsoluteSize

    local X = MousePos.X + OffsetX
    local Y = MousePos.Y + OffsetY
    if X + Size.X > Viewport.X - 8 then
        X = MousePos.X - Size.X - 10
    end
    if Y + Size.Y > Viewport.Y - 8 then
        Y = MousePos.Y - Size.Y - 10
    end

    Bubble.Position = UDim2.fromOffset(math.max(6, math.floor(X)), math.max(6, math.floor(Y)))
end

function Tooltip.Hide()
    ActiveTarget = nil
    if RenderConn then
        RenderConn:Disconnect()
        RenderConn = nil
    end
    if Bubble then
        Bubble.Visible = false
    end
end

function Tooltip.Show(Target: GuiObject, Text: string)
    EnsureBubble()
    if not Bubble or not Label then
        return
    end

    ActiveTarget = Target
    Label.Text = Text

    local Font: Font = Theme.Get("Font")
    local Bounds = Util.TextBounds(Text, Font, 12, 260)
    Bubble.Size = UDim2.fromOffset(math.ceil(Bounds.X) + 18, math.ceil(Bounds.Y) + 10)
    Bubble.Visible = true
    PositionAtMouse()

    if Library.Animations.Enabled then
        Label.TextTransparency = 0.6
        Animator.Tween(Label, { TextTransparency = 0 }, "Fast")
    end

    if RenderConn then
        RenderConn:Disconnect()
    end
    RenderConn = RunService.RenderStepped:Connect(function()
        if Library.Unloaded or not Target.Parent or not Input.IsVisible(Target) or not Input.IsOver(Target, Input.MousePosition()) then
            Tooltip.Hide()
            return
        end
        PositionAtMouse()
    end)
end

function Tooltip.Attach(Target: GuiObject, Text: string?, DisabledText: string?)
    local Cleanup = Maid.new()
    local Handle = {
        Text = Text,
        DisabledText = DisabledText,
        Disabled = false,
        Destroyed = false,
    }

    local function Resolve(): string?
        local Str = if Handle.Disabled then Handle.DisabledText else Handle.Text
        if typeof(Str) == "string" and Str ~= "" then
            return Str
        end
        return nil
    end

    Cleanup:Connect(Target.MouseEnter, function()
        if Handle.Destroyed or Library.ActiveDialog then
            return
        end
        local Str = Resolve()
        if Str then
            Tooltip.Show(Target, Str)
        end
    end)

    Cleanup:Connect(Target.MouseLeave, function()
        if ActiveTarget == Target then
            Tooltip.Hide()
        end
    end)

    function Handle:SetText(NewText: string?, NewDisabled: string?)
        Handle.Text = NewText
        if NewDisabled ~= nil then
            Handle.DisabledText = NewDisabled
        end
        if ActiveTarget == Target then
            local Str = Resolve()
            if Str then
                Tooltip.Show(Target, Str)
            else
                Tooltip.Hide()
            end
        end
    end

    function Handle:Destroy()
        if Handle.Destroyed then
            return
        end
        Handle.Destroyed = true
        if ActiveTarget == Target then
            Tooltip.Hide()
        end
        Cleanup:Clean()
    end

    return Handle
end

function Library:AddTooltip(InfoStr: string?, DisabledInfoStr: string?, HoverInstance: GuiObject)
    return Tooltip.Attach(HoverInstance, InfoStr, DisabledInfoStr)
end

return Tooltip
