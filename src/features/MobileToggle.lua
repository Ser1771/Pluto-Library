--[[
    features/MobileToggle
    Liquid-glass floating toggle pill/orb designed for mobile (and optionally
    desktop). Features:
      - Frosted glass surface with top-lit rim, soft outer shadow & status dot
      - Tap to toggle the main window
      - Smooth drag anywhere + smart spring edge-snap to left/right viewport edge
      - Mini lock toggle (or long-press) to lock dragging in place
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Maid = require("core/Maid")

local New = Create.New
local UserInputService = Services.UserInputService

local MobileToggle = {}

function MobileToggle.Create(Window: any, Options: { [string]: any }?)
    Screen.Init()
    local Opts = Options or {}
    local Cleanup = Maid.new()

    local Side = string.lower(tostring(Opts.Side or "left"))
    local Size = tonumber(Opts.Size) or 46
    local EdgeSnap = Opts.EdgeSnap ~= false
    local Locked = false

    local VP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
    local Margin = 14
    local InitX = if Side == "right" then (VP.X - Size - Margin) else Margin
    local InitY = math.floor(VP.Y * 0.35)

    local Wrapper = New("Frame", {
        Name = "FloatingToggle",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(InitX, InitY),
        Size = UDim2.fromOffset(Size, Size),
        Visible = Opts.Visible ~= false,
        ZIndex = 20,
        Parent = Library.Layers.Floats,
    })
    Primitives.Shadow(Wrapper, 24, 0.45)

    local Orb = New("TextButton", {
        Name = "Orb",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.08,
        Size = UDim2.fromScale(1, 1),
        Text = "",
        ZIndex = 21,
        Parent = Wrapper,
    })
    Create.Corner(Orb, "full")
    local Rim = Primitives.Rim(Orb, 0.58)
    Primitives.Sheen(Orb, 0.16)

    local AccentRing = Create.Stroke(Orb, "AccentColor", 0.35, 1.5)

    local OrbIconSource = Opts.Icon or "sparkles"
    local IsCustomImg = Icons.IsImage(OrbIconSource)

    local IconImg = Icons.Create(OrbIconSource, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(math.floor(Size * (if IsCustomImg then 0.72 else 0.56)), math.floor(Size * (if IsCustomImg then 0.72 else 0.56))),
        ScaleType = Enum.ScaleType.Fit,
        ImageColor3 = if IsCustomImg then Color3.new(1, 1, 1) else "AccentColor",
        ZIndex = 22,
        Parent = Orb,
    })

    -- Live open/closed status dot (top-right)
    local StatusDot = New("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -2, 0, 2),
        Size = UDim2.fromOffset(10, 10),
        BackgroundColor3 = Color3.fromRGB(74, 222, 128),
        ZIndex = 24,
        Parent = Wrapper,
    })
    Create.Corner(StatusDot, "full")
    Create.Stroke(StatusDot, "BackgroundColor", 0, 1.5)

    -- Mini lock badge (bottom-right)
    local LockBadge = New("TextButton", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 2, 1, 2),
        Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = 0.15,
        Text = "",
        ZIndex = 25,
        Parent = Wrapper,
    })
    Create.Corner(LockBadge, "full")
    Create.Stroke(LockBadge, "OutlineColor", 0.3, 1)
    local LockIcon = Icons.Create("unlock", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(10, 10),
        ImageTransparency = 0.25,
        ZIndex = 26,
        Parent = LockBadge,
    })

    local Handle = {
        Frame = Wrapper,
        Orb = Orb,
        Locked = false,
        Destroyed = false,
        Maid = Cleanup,
    }

    local function SyncVisuals()
        if Handle.Destroyed then
            return
        end
        local Open = Library.Toggled == true
        Animator.Tween(StatusDot, {
            BackgroundColor3 = if Open then Color3.fromRGB(74, 222, 128) else Color3.fromRGB(160, 160, 172),
        }, "Fast")
        AccentRing.Transparency = if Library.HoverOutline then (if Open then 0.35 else 0.75) else 1
        Animator.Tween(IconImg, {
            ImageColor3 = if IsCustomImg then Color3.new(1, 1, 1) elseif Open then Theme.Get("AccentColor") else Theme.Get("FontColor"),
            ImageTransparency = if Open then 0 else 0.25,
        }, "Fast")
        local _ = Rim
    end

    local function SetLocked(State: boolean)
        Locked = State == true
        Handle.Locked = Locked
        Icons.Apply(LockIcon, if Locked then "lock" else "unlock")
        Animator.Tween(LockBadge, {
            BackgroundColor3 = if Locked then Theme.Get("AccentColor") else Theme.Get("MainColor"),
        }, "Fast")
        Animator.Tween(LockIcon, {
            ImageColor3 = if Locked then Color3.fromRGB(14, 14, 16) else Theme.Get("FontColor"),
        }, "Fast")
    end

    Cleanup:Connect(LockBadge.Activated, function()
        SetLocked(not Locked)
    end)

    -- Drag + tap + edge snap
    local Dragging = false
    local Moved = false
    local StartMouse = Vector2.zero
    local StartPos = Vector2.zero
    local EndConn: RBXScriptConnection?

    local function SnapToEdge()
        if not EdgeSnap then
            return
        end
        local CurVP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
        local Pos = Wrapper.Position
        local CenterX = Pos.X.Offset + Size * 0.5
        local TargetX = if CenterX < CurVP.X * 0.5 then Margin else (CurVP.X - Size - Margin)
        local TargetY = math.clamp(Pos.Y.Offset, 44, math.max(44, CurVP.Y - Size - Margin))
        Animator.Tween(Wrapper, { Position = UDim2.fromOffset(math.floor(TargetX), math.floor(TargetY)) }, "Spring")
    end

    Cleanup:Connect(Orb.InputBegan, function(InputObj: InputObject)
        if not Input.IsClick(InputObj) then
            return
        end
        Dragging = true
        Moved = false
        StartMouse = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
        StartPos = Vector2.new(Wrapper.Position.X.Offset, Wrapper.Position.Y.Offset)
        Animator.Press(Orb, true, 0.9)

        if EndConn then EndConn:Disconnect() end
        EndConn = InputObj.Changed:Connect(function()
            if InputObj.UserInputState == Enum.UserInputState.End then
                Dragging = false
                Animator.Press(Orb, false)
                if EndConn then
                    EndConn:Disconnect()
                    EndConn = nil
                end
                if Moved then
                    SnapToEdge()
                else
                    Window:Toggle()
                    SyncVisuals()
                end
            end
        end)
    end)

    Cleanup:Connect(UserInputService.InputChanged, function(InputObj: InputObject)
        if not Dragging or Locked or not Input.IsMove(InputObj) then
            return
        end
        local Delta = Vector2.new(InputObj.Position.X, InputObj.Position.Y) - StartMouse
        if Delta.Magnitude > 6 then
            Moved = true
        end
        if Moved then
            local CurVP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
            local NextX = math.clamp(StartPos.X + Delta.X, 4, math.max(4, CurVP.X - Size - 4))
            local NextY = math.clamp(StartPos.Y + Delta.Y, 4, math.max(4, CurVP.Y - Size - 4))
            Wrapper.Position = UDim2.fromOffset(math.floor(NextX), math.floor(NextY))
        end
    end)

    Cleanup:Give(Theme.OnUpdate(SyncVisuals))

    function Handle:Sync()
        SyncVisuals()
    end

    function Handle:SetVisible(Visible: boolean)
        Wrapper.Visible = Visible == true
    end

    function Handle:SetIcon(Icon: any)
        Icons.Apply(IconImg, Icon)
    end

    function Handle:SetLocked(State: boolean)
        SetLocked(State)
    end

    function Handle:Destroy()
        if Handle.Destroyed then return end
        Handle.Destroyed = true
        if EndConn then EndConn:Disconnect() end
        Cleanup:Clean()
        Wrapper:Destroy()
    end

    SyncVisuals()
    return Handle
end

return MobileToggle
