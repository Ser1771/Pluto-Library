--[[
    overlay/Popup
    Stack-aware floating popup manager for dropdowns, color pickers, keypicker
    mode menus and settings popovers. Handles viewport clamping, anchor
    tracking, nested popups, outside-click dismissal, and glass entrance.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New
local UserInputService = Services.UserInputService

local Popup = {}

local Stack: { any } = {}
local GlobalBound = false

local function Top(): any?
    return Stack[#Stack]
end

function Popup.Current(): any?
    return Top()
end

function Popup.CloseAll(Until: any?, Predicate: ((any) -> boolean)?)
    while #Stack > 0 do
        local Menu = Stack[#Stack]
        if Menu == Until then
            break
        end
        if Predicate and not Predicate(Menu) then
            break
        end
        Menu:Close()
    end
end

local function BindGlobalClose()
    if GlobalBound then
        return
    end
    GlobalBound = true

    local Conn = UserInputService.InputBegan:Connect(function(InputObj: InputObject)
        if Library.Unloaded or #Stack == 0 then
            return
        end
        if not Input.IsClick(InputObj, true) then
            return
        end

        local Point = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
        Popup.CloseAll(nil, function(Menu)
            if Input.IsOver(Menu.Frame, Point) then
                return false
            end
            if Menu.Anchor and Input.IsOver(Menu.Anchor, Point) then
                return false
            end
            return true
        end)
    end)
    table.insert(Library.Signals, Conn)
end

--[[
    Popup.Create {
        Anchor: GuiObject,
        Size: UDim2 | () -> UDim2,
        Offset: Vector2 | () -> Vector2,
        Placement: "bottom" | "right" | "top" | "left",
        Scrollable: boolean?,
        AutoHeight: boolean?,
        Radius: number?,
        OnToggle: ((active: boolean) -> ())?,
    }
]]
function Popup.Create(Options: { [string]: any })
    Screen.Init()
    BindGlobalClose()

    local Cleanup = Maid.new()
    local Anchor: GuiObject = Options.Anchor
    local Scrollable = Options.Scrollable == true
    local AutoHeight = Options.AutoHeight == true
    local Placement = Options.Placement or "bottom"
    local Radius = Options.Radius or Primitives.Radius.Card

    local Frame: GuiObject
    if Scrollable then
        Frame = New("ScrollingFrame", {
            Name = "PopupScroll",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.08,
            ClipsDescendants = true,
            Visible = false,
            AutomaticCanvasSize = Enum.AutomaticSize.None,
            AutomaticSize = if AutoHeight then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
            ScrollBarThickness = 0,
            ZIndex = 1,
            Parent = Library.Layers.Popups,
        })
    else
        Frame = New("Frame", {
            Name = "PopupFrame",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.08,
            ClipsDescendants = true,
            AutomaticSize = if AutoHeight then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
            Visible = false,
            ZIndex = 1,
            Parent = Library.Layers.Popups,
        })
    end

    Create.Corner(Frame, Radius)
    Primitives.Rim(Frame, 0.7)
    Primitives.Sheen(Frame, 0.12)
    local Scale = Screen.AddScale(Frame)

    local ListLayout = if Options.List then Create.List(Frame, Enum.FillDirection.Vertical, Options.Padding or 2) else nil

    local Menu = {
        Anchor = Anchor,
        Frame = Frame,
        Menu = Frame, -- alias for compatibility
        List = ListLayout,
        Active = false,
        Destroyed = false,
        Size = Options.Size or UDim2.fromOffset(180, 0),
        Offset = Options.Offset,
        Placement = Placement,
        OnToggle = Options.OnToggle,
        ParentPopup = nil,
        _TrackMaid = Maid.new(),
        Maid = Cleanup,
    }

    local function ResolveSize(): UDim2
        if typeof(Menu.Size) == "function" then
            return Menu.Size()
        end
        return Menu.Size
    end

    local function PositionFrame()
        if not Anchor or not Anchor.Parent then
            return
        end
        local ScaleFactor = Library.DPIScale
        local AnchorPos = Anchor.AbsolutePosition
        local AnchorSize = Anchor.AbsoluteSize
        local Inset = Services.GuiService:GetGuiInset()

        local Viewport = if Services.Workspace.CurrentCamera
            then Services.Workspace.CurrentCamera.ViewportSize
            else Vector2.new(1920, 1080)

        local Extra = if typeof(Menu.Offset) == "function"
            then Menu.Offset()
            elseif typeof(Menu.Offset) == "Vector2" then Menu.Offset
            else Vector2.zero

        local X, Y
        if Menu.Placement == "right" then
            X = AnchorPos.X + AnchorSize.X + 6 + Extra.X
            Y = AnchorPos.Y + Inset.Y + Extra.Y
        elseif Menu.Placement == "left" then
            X = AnchorPos.X - Frame.AbsoluteSize.X - 6 + Extra.X
            Y = AnchorPos.Y + Inset.Y + Extra.Y
        elseif Menu.Placement == "top" then
            X = AnchorPos.X + Extra.X
            Y = AnchorPos.Y + Inset.Y - Frame.AbsoluteSize.Y - 6 + Extra.Y
        else
            X = AnchorPos.X + Extra.X
            Y = AnchorPos.Y + Inset.Y + AnchorSize.Y + 6 + Extra.Y
        end

        local FrameW = math.max(Frame.AbsoluteSize.X, ResolveSize().X.Offset * ScaleFactor)
        local FrameH = math.max(Frame.AbsoluteSize.Y, ResolveSize().Y.Offset * ScaleFactor)
        local Margin = 8

        -- Flip vertically if overflowing bottom
        if Menu.Placement == "bottom" and Y + FrameH > Viewport.Y - Margin then
            local AboveY = AnchorPos.Y + Inset.Y - FrameH - 6
            if AboveY >= Margin then
                Y = AboveY
            end
        end
        -- Flip horizontally if overflowing right
        if Menu.Placement == "right" and X + FrameW > Viewport.X - Margin then
            local LeftX = AnchorPos.X - FrameW - 6
            if LeftX >= Margin then
                X = LeftX
            end
        end

        X = math.clamp(X, Margin, math.max(Margin, Viewport.X - FrameW - Margin))
        Y = math.clamp(Y, Margin, math.max(Margin, Viewport.Y - FrameH - Margin))

        Frame.Position = UDim2.fromOffset(math.floor(X), math.floor(Y))
    end

    function Menu:Reposition()
        PositionFrame()
    end

    function Menu:SetSize(NewSize: UDim2 | () -> UDim2)
        Menu.Size = NewSize
        local Target = ResolveSize()
        if AutoHeight then
            Frame.Size = UDim2.new(Target.X.Scale, Target.X.Offset, 0, 0)
        else
            Frame.Size = Target
        end
        if Menu.Active then
            PositionFrame()
        end
    end

    function Menu:Open()
        if Menu.Destroyed or Menu.Active then
            return
        end

        -- Find if anchor is inside an already open popup (nested)
        local NestedParent = nil
        for Index = #Stack, 1, -1 do
            local Existing = Stack[Index]
            if Anchor and Anchor:IsDescendantOf(Existing.Frame) then
                NestedParent = Existing
                break
            end
        end

        Popup.CloseAll(NestedParent)

        Menu.ParentPopup = NestedParent
        Menu.Active = true
        table.insert(Stack, Menu)

        Frame.ZIndex = if NestedParent then NestedParent.Frame.ZIndex + 5 else 1
        local Target = ResolveSize()
        Frame.Size = if AutoHeight then UDim2.new(Target.X.Scale, Target.X.Offset, 0, 0) else Target
        Frame.Visible = true
        PositionFrame()

        if Library.Animations.Enabled then
            local AnimScale = Scale.Scale
            Scale.Scale = AnimScale * 0.94
            Animator.Tween(Scale, { Scale = AnimScale }, "Fast")
        end

        Menu._TrackMaid:Clean()
        if Anchor then
            Menu._TrackMaid:Connect(Anchor:GetPropertyChangedSignal("AbsolutePosition"), PositionFrame)
            Menu._TrackMaid:Connect(Anchor:GetPropertyChangedSignal("AbsoluteSize"), PositionFrame)
            Menu._TrackMaid:Connect(Anchor.AncestryChanged, function()
                if not Anchor:IsDescendantOf(game) then
                    Menu:Close()
                end
            end)
        end

        if Menu.OnToggle then
            Util.SafeCall(Menu.OnToggle, true)
        end
    end

    function Menu:Close()
        if not Menu.Active then
            return
        end

        -- Close any children opened on top of us first
        local Idx = table.find(Stack, Menu)
        if Idx then
            while #Stack > Idx do
                Stack[#Stack]:Close()
            end
            table.remove(Stack, Idx)
        end

        Menu.Active = false
        Menu.ParentPopup = nil
        Menu._TrackMaid:Clean()
        Frame.Visible = false

        if Menu.OnToggle then
            Util.SafeCall(Menu.OnToggle, false)
        end
    end

    function Menu:Toggle()
        if Menu.Active then
            Menu:Close()
        else
            Menu:Open()
        end
    end

    function Menu:Destroy()
        if Menu.Destroyed then
            return
        end
        Menu.Destroyed = true
        Menu:Close()
        Menu._TrackMaid:Clean()
        Cleanup:Clean()
        Screen.RemoveScale(Scale)
        Frame:Destroy()
    end

    return Menu
end

return Popup
