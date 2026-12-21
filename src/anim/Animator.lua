--[[
    anim/Animator
    Central tween presets and motion helpers. All animation goes through
    here so it can be globally disabled (Library.Animations.Enabled = false).
]]

local Library = require("core/Context")
local Services = require("core/Services")

local TweenService = Services.TweenService
local RunService = Services.RunService

local Animator = {}

Animator.Info = {
    Fast = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    Bounce = TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
    Normal = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    Smooth = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    Spring = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
    Slow = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    Linear = TweenInfo.new(0.2, Enum.EasingStyle.Linear),
}

-- Kept for scripts written against the original library.
Library.TweenInfo = Animator.Info.Fast

function Animator.Tween(Instance: Instance, Properties: { [string]: any }, Info: (TweenInfo | string)?): Tween?
    if not Library.Animations.Enabled then
        for Property, Value in Properties do
            (Instance :: any)[Property] = Value
        end
        return nil
    end

    local Resolved = if typeof(Info) == "TweenInfo" then Info else Animator.Info[Info or "Normal"] or Animator.Info.Normal
    local Tween = TweenService:Create(Instance, Resolved, Properties)
    Tween:Play()
    return Tween
end

-- Tween and yield until finished (or instantly when animations are off).
function Animator.TweenWait(Instance: Instance, Properties: { [string]: any }, Info: (TweenInfo | string)?)
    local Tween = Animator.Tween(Instance, Properties, Info)
    if Tween then
        Tween.Completed:Wait()
    end
end

-- Press feedback through a UIScale child.
function Animator.PressScale(Gui: GuiObject): UIScale
    local Scale = Gui:FindFirstChild("PressScale") :: UIScale?
    if not Scale then
        local NewScale = Instance.new("UIScale")
        NewScale.Name = "PressScale"
        NewScale.Parent = Gui
        Scale = NewScale
    end
    return Scale :: UIScale
end

function Animator.Press(Gui: GuiObject, Pressed: boolean, Amount: number?)
    Animator.Tween(Animator.PressScale(Gui), { Scale = if Pressed then (Amount or 0.96) else 1 }, if Pressed then "Fast" else "Spring")
end

-- Continuous rotation, returns a stop function.
function Animator.Spin(Gui: GuiObject, Period: number?): () -> ()
    local Speed = 360 / (Period or 1)
    local Connection = RunService.RenderStepped:Connect(function(Delta)
        Gui.Rotation = (Gui.Rotation + Speed * Delta) % 360
    end)
    return function()
        Connection:Disconnect()
    end
end

return Animator
