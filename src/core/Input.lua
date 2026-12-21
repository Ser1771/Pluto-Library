--[[
    core/Input
    Input classification and a unified hover/press/click tracker that works
    for mouse and touch alike.
]]

local Services = require("core/Services")

local UserInputService = Services.UserInputService

local Input = {}

function Input.IsClick(InputObject: InputObject, IncludeRight: boolean?): boolean
    local Type = InputObject.UserInputType
    return Type == Enum.UserInputType.MouseButton1
        or Type == Enum.UserInputType.Touch
        or (IncludeRight == true and Type == Enum.UserInputType.MouseButton2)
end

function Input.IsMove(InputObject: InputObject): boolean
    local Type = InputObject.UserInputType
    return Type == Enum.UserInputType.MouseMovement or Type == Enum.UserInputType.Touch
end

function Input.MousePosition(): Vector2
    return UserInputService:GetMouseLocation() - Services.GuiService:GetGuiInset()
end

-- Screen-space point (ignoring the top inset) inside a GuiObject.
function Input.IsOver(Gui: GuiObject, Point: Vector2): boolean
    local Position, Size = Gui.AbsolutePosition, Gui.AbsoluteSize
    return Point.X >= Position.X and Point.X <= Position.X + Size.X
        and Point.Y >= Position.Y and Point.Y <= Position.Y + Size.Y
end

function Input.IsVisible(Gui: Instance?): boolean
    local Current = Gui
    while Current and Current:IsA("GuiBase2d") do
        if Current:IsA("GuiObject") and not Current.Visible then
            return false
        end
        if Current:IsA("LayerCollector") then
            return (Current :: any).Enabled ~= false
        end
        Current = Current.Parent
    end
    return Current ~= nil
end

--[[
    Track(Gui, Handlers, Maid)
      Handlers.Hover(isHovering)
      Handlers.Press(isPressed)
      Handlers.Click()          -- left click / tap
      Handlers.RightClick()
]]
function Input.Track(Gui: GuiObject, Handlers: { [string]: any }, Maid: any)
    local Hovering, Pressed = false, false

    local function SetHover(Value: boolean)
        if Hovering == Value then
            return
        end
        Hovering = Value
        if Handlers.Hover then
            Handlers.Hover(Value)
        end
    end

    local function SetPress(Value: boolean)
        if Pressed == Value then
            return
        end
        Pressed = Value
        if Handlers.Press then
            Handlers.Press(Value)
        end
    end

    Maid:Connect(Gui.MouseEnter, function()
        SetHover(true)
    end)
    Maid:Connect(Gui.MouseLeave, function()
        SetHover(false)
        SetPress(false)
    end)
    Maid:Connect(Gui.InputBegan, function(InputObject: InputObject)
        if Input.IsClick(InputObject) then
            SetPress(true)
        end
    end)
    Maid:Connect(Gui.InputEnded, function(InputObject: InputObject)
        if Input.IsClick(InputObject) then
            SetPress(false)
            if InputObject.UserInputType == Enum.UserInputType.Touch then
                SetHover(false)
            end
        end
    end)

    if Gui:IsA("GuiButton") then
        if Handlers.Click then
            Maid:Connect((Gui :: GuiButton).Activated, function()
                Handlers.Click()
            end)
        end
        if Handlers.RightClick then
            Maid:Connect((Gui :: GuiButton).MouseButton2Click, function()
                Handlers.RightClick()
            end)
        end
    end
end

return Input
