--[[
    window/Drag
    Dragging (with optional viewport edge/center snapping and accent snap
    guides), resizing with minimum-size clamping, and non-overlapping float
    placement.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Screen = require("render/Screen")
local Theme = require("theme/Theme")
local Input = require("core/Input")
local Util = require("core/Util")
local Groupbox = require("containers/Groupbox")

local New = Create.New
local UserInputService = Services.UserInputService

local Drag = {}
Library.DraggableElements = Library.DraggableElements or {}
if Library.ShowDragGuides == nil then
    Library.ShowDragGuides = true
end

local function ViewportSize(): Vector2
    local Cam = Services.Workspace.CurrentCamera
    return if Cam then Cam.ViewportSize else Vector2.new(1920, 1080)
end

local function SnapAxis(Val: number, ElemSize: number, MinBound: number, MaxBound: number, Margin: number, Distance: number): (number?, number?)
    local Targets = {
        { Val = MinBound + Margin, Guide = MinBound + Margin },
        { Val = MinBound + (MaxBound - MinBound - ElemSize) * 0.5, Guide = MinBound + (MaxBound - MinBound) * 0.5 },
        { Val = MaxBound - ElemSize - Margin, Guide = MaxBound - Margin },
    }
    local BestVal, BestGuide, BestDist = nil, nil, Distance
    for _, T in Targets do
        local D = math.abs(Val - T.Val)
        if D <= BestDist then
            BestDist = D
            BestVal = T.Val
            BestGuide = T.Guide
        end
    end
    return BestVal, BestGuide
end

function Drag.MakeDraggable(
    Target: GuiObject,
    Handle: GuiObject,
    IgnoreToggled: boolean?,
    IsMainWindow: boolean?,
    SnapConfig: { Enabled: boolean?, Distance: number?, Margin: number?, AvoidCoreGui: boolean? }?
)
    local Dragging = false
    local ActiveInput: InputObject? = nil
    local StartMouse = Vector2.zero
    local StartPos = UDim2.new()
    local TargetPos = UDim2.new()
    local EndConn: RBXScriptConnection?
    local SmoothConn: RBXScriptConnection?

    local GuideX: Frame?
    local GuideY: Frame?
    local AxisX: Frame?
    local AxisY: Frame?
    local CenterAxisX: Frame?
    local CenterAxisY: Frame?
    local CoordBadge: TextLabel?

    local function HideGuides()
        if GuideX then GuideX.Visible = false end
        if GuideY then GuideY.Visible = false end
        if AxisX then AxisX.Visible = false end
        if AxisY then AxisY.Visible = false end
        if CenterAxisX then CenterAxisX.Visible = false end
        if CenterAxisY then CenterAxisY.Visible = false end
        if CoordBadge then CoordBadge.Visible = false end
    end

    local function EnsureGuides()
        Screen.Init()
        if not GuideX then
            GuideX = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 0.2,
                Size = UDim2.new(0, 2, 1, 0),
                Visible = false,
                ZIndex = 92,
                Parent = Library.Layers.Tooltips,
            })
        end
        if not GuideY then
            GuideY = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 0.2,
                Size = UDim2.new(1, 0, 0, 2),
                Visible = false,
                ZIndex = 92,
                Parent = Library.Layers.Tooltips,
            })
        end
        if not CenterAxisX then
            CenterAxisX = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.fromScale(0.5, 0),
                BackgroundColor3 = "OutlineColor",
                BackgroundTransparency = 0.55,
                Size = UDim2.new(0, 1, 1, 0),
                Visible = false,
                ZIndex = 89,
                Parent = Library.Layers.Tooltips,
            })
        end
        if not CenterAxisY then
            CenterAxisY = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                BackgroundColor3 = "OutlineColor",
                BackgroundTransparency = 0.55,
                Size = UDim2.new(1, 0, 0, 1),
                Visible = false,
                ZIndex = 89,
                Parent = Library.Layers.Tooltips,
            })
        end
        if not AxisX then
            AxisX = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 0.58,
                Size = UDim2.new(0, 1, 1, 0),
                Visible = false,
                ZIndex = 90,
                Parent = Library.Layers.Tooltips,
            })
        end
        if not AxisY then
            AxisY = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 0.58,
                Size = UDim2.new(1, 0, 0, 1),
                Visible = false,
                ZIndex = 90,
                Parent = Library.Layers.Tooltips,
            })
        end
        if not CoordBadge then
            CoordBadge = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = 0.08,
                Size = UDim2.fromOffset(0, 22),
                Text = "X: 0  Y: 0",
                FontFace = "FontSemi",
                TextColor3 = "FontColor",
                TextSize = 10,
                Visible = false,
                ZIndex = 95,
                Parent = Library.Layers.Tooltips,
            })
            Create.Corner(CoordBadge :: TextLabel, 6)
            Create.Stroke(CoordBadge :: TextLabel, "AccentColor", 0.35, 1)
            Create.Padding(CoordBadge :: TextLabel, 0, 8, 0, 8)
        end
    end

    local function StopDrag()
        if not Dragging then return end
        Dragging = false
        ActiveInput = nil
        HideGuides()
        if EndConn then
            EndConn:Disconnect()
            EndConn = nil
        end
        if SmoothConn then
            SmoothConn:Disconnect()
            SmoothConn = nil
        end
    end

    local BeganConn = Handle.InputBegan:Connect(function(InputObj: InputObject)
        if not Input.IsClick(InputObj) then
            return
        end
        if IsMainWindow and Library.CantDragForced then
            return
        end
        Dragging = true
        ActiveInput = InputObj
        StartMouse = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
        StartPos = Target.Position
        TargetPos = Target.Position

        if EndConn then EndConn:Disconnect() end
        EndConn = InputObj.Changed:Connect(function()
            if InputObj.UserInputState == Enum.UserInputState.End or InputObj.UserInputState == Enum.UserInputState.Cancel then
                StopDrag()
            end
        end)

        if SmoothConn then SmoothConn:Disconnect() end
        SmoothConn = Services.RunService.RenderStepped:Connect(function(Dt)
            if not Dragging or not Target.Parent then
                StopDrag()
                return
            end
            local Cur = Target.Position
            local Alpha = math.clamp(1 - math.exp(-28 * Dt), 0.18, 1)
            local LerpX = Cur.X.Offset + (TargetPos.X.Offset - Cur.X.Offset) * Alpha
            local LerpY = Cur.Y.Offset + (TargetPos.Y.Offset - Cur.Y.Offset) * Alpha
            Target.Position = UDim2.new(TargetPos.X.Scale, LerpX, TargetPos.Y.Scale, LerpY)
        end)
    end)

    local GlobalEndConn = UserInputService.InputEnded:Connect(function(InputObj: InputObject)
        if not Dragging then return end
        if InputObj == ActiveInput or InputObj.UserInputType == Enum.UserInputType.MouseButton1 or InputObj.UserInputType == Enum.UserInputType.Touch then
            StopDrag()
        end
    end)

    local ChangedConn = UserInputService.InputChanged:Connect(function(InputObj: InputObject)
        if not Dragging or not Input.IsMove(InputObj) then
            return
        end
        if (not IgnoreToggled and not Library.Toggled) or (IsMainWindow and Library.CantDragForced) or not Target.Parent then
            StopDrag()
            return
        end

        local VP = ViewportSize()
        local ElemSize = Target.AbsoluteSize
        local Delta = Vector2.new(InputObj.Position.X, InputObj.Position.Y) - StartMouse
        local NewX = StartPos.X.Offset + Delta.X
        local NewY = StartPos.Y.Offset + Delta.Y

        -- Clamp within viewport so window/HUD can never get lost off-screen
        local MinVisible = 64
        local AbsXRaw = StartPos.X.Scale * VP.X + NewX
        local AbsYRaw = StartPos.Y.Scale * VP.Y + NewY
        local ClampedAbsX = math.clamp(AbsXRaw, -ElemSize.X + MinVisible, VP.X - MinVisible)
        local ClampedAbsY = math.clamp(AbsYRaw, 4, VP.Y - 40)
        NewX = ClampedAbsX - StartPos.X.Scale * VP.X
        NewY = ClampedAbsY - StartPos.Y.Scale * VP.Y

        if SnapConfig and SnapConfig.Enabled then
            local TopInset, BotInset = Vector2.zero, Vector2.zero
            if SnapConfig.AvoidCoreGui ~= false then
                local Ok, TL, BR = pcall(Services.GuiService.GetGuiInset, Services.GuiService)
                if Ok and TL and BR then
                    TopInset, BotInset = TL, BR
                end
            end
            local Dist = SnapConfig.Distance or 24
            local Margin = SnapConfig.Margin or 10
            local AbsX = StartPos.X.Scale * VP.X + NewX
            local AbsY = StartPos.Y.Scale * VP.Y + NewY

            local SX, GX = SnapAxis(AbsX, ElemSize.X, TopInset.X, VP.X - BotInset.X, Margin, Dist)
            local SY, GY = SnapAxis(AbsY, ElemSize.Y, TopInset.Y, VP.Y - BotInset.Y, Margin, Dist)

            EnsureGuides()
            if SX and GuideX then
                NewX = SX - StartPos.X.Scale * VP.X
                GuideX.Position = UDim2.fromOffset(GX :: number, 0)
                GuideX.Visible = true
            elseif GuideX then
                GuideX.Visible = false
            end

            if SY and GuideY then
                NewY = SY - StartPos.Y.Scale * VP.Y
                GuideY.Position = UDim2.fromOffset(0, GY :: number)
                GuideY.Visible = true
            elseif GuideY then
                GuideY.Visible = false
            end
        end

        TargetPos = UDim2.new(StartPos.X.Scale, NewX, StartPos.Y.Scale, NewY)

        -- Descartes Coordinate Guides & live theme-accented (X, Y) readout
        if Library.ShowDragGuides ~= false then
            EnsureGuides()
            local AbsPos = Vector2.new(StartPos.X.Scale * VP.X + NewX, StartPos.Y.Scale * VP.Y + NewY)
            local CenterX = AbsPos.X + ElemSize.X * 0.5
            local CenterY = AbsPos.Y + ElemSize.Y * 0.5
            local HalfW, HalfH = VP.X * 0.5, VP.Y * 0.5
            local AlignedX = math.abs(CenterX - HalfW) <= 8
            local AlignedY = math.abs(CenterY - HalfH) <= 8

            if CenterAxisX then
                CenterAxisX.Visible = true
                CenterAxisX.BackgroundColor3 = if AlignedX then Theme.Get("AccentColor") else Theme.Get("OutlineColor")
                CenterAxisX.BackgroundTransparency = if AlignedX then 0.15 else 0.7
            end
            if CenterAxisY then
                CenterAxisY.Visible = true
                CenterAxisY.BackgroundColor3 = if AlignedY then Theme.Get("AccentColor") else Theme.Get("OutlineColor")
                CenterAxisY.BackgroundTransparency = if AlignedY then 0.15 else 0.7
            end
            if AxisX then
                AxisX.Position = UDim2.fromOffset(CenterX, 0)
                AxisX.Visible = true
            end
            if AxisY then
                AxisY.Position = UDim2.fromOffset(0, CenterY)
                AxisY.Visible = true
            end
            if CoordBadge then
                local AccentHex = "#" .. (Theme.Get("AccentColor") :: Color3):ToHex()
                local RelX = math.floor(CenterX - HalfW + 0.5)
                local RelY = math.floor(HalfH - CenterY + 0.5)
                CoordBadge.Text = string.format(
                    'X: <font color="%s">%d</font>  Y: <font color="%s">%d</font>  <font color="#7E8398">(%d, %d)</font>',
                    AccentHex,
                    math.floor(AbsPos.X + 0.5),
                    AccentHex,
                    math.floor(AbsPos.Y + 0.5),
                    RelX,
                    RelY
                )
                CoordBadge.Position = UDim2.fromOffset(math.clamp(AbsPos.X + 8, 8, VP.X - 190), math.max(8, AbsPos.Y - 28))
                CoordBadge.Visible = true
            end
        end
    end)

    table.insert(Library.Signals, BeganConn)
    table.insert(Library.Signals, ChangedConn)
    table.insert(Library.Signals, GlobalEndConn)

    Target.Destroying:Once(function()
        StopDrag()
        BeganConn:Disconnect()
        ChangedConn:Disconnect()
        GlobalEndConn:Disconnect()
        if GuideX then GuideX:Destroy() end
        if GuideY then GuideY:Destroy() end
        if AxisX then AxisX:Destroy() end
        if AxisY then AxisY:Destroy() end
        if CenterAxisX then CenterAxisX:Destroy() end
        if CenterAxisY then CenterAxisY:Destroy() end
        if CoordBadge then CoordBadge:Destroy() end
    end)
end

function Drag.MakeResizable(
    Target: GuiObject,
    Handle: GuiObject,
    OnResize: (() -> ())?,
    EdgeMode: ("Corner" | "BottomRight" | "BottomLeft" | "TopRight" | "TopLeft" | "Right" | "Bottom" | "Left" | "Top")?,
    OnStateChange: ((boolean) -> ())?
)
    local Mode = if EdgeMode == "Corner" or EdgeMode == nil then "BottomRight" else EdgeMode
    local Dragging = false
    local ActiveInput: InputObject? = nil
    local StartMouse = Vector2.zero
    local StartW = 0
    local StartH = 0
    local StartPos = UDim2.new()
    local EndConn: RBXScriptConnection?

    local function StopResize()
        if not Dragging then return end
        Dragging = false
        ActiveInput = nil
        if OnStateChange then Util.SafeCall(OnStateChange, false) end
        if EndConn then
            EndConn:Disconnect()
            EndConn = nil
        end
    end

    local BeganConn = Handle.InputBegan:Connect(function(InputObj: InputObject)
        if not Input.IsClick(InputObj) then
            return
        end
        Dragging = true
        ActiveInput = InputObj
        local Scale = math.max(0.5, Library.DPIScale)
        StartMouse = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
        StartW = Target.AbsoluteSize.X / Scale
        StartH = Target.AbsoluteSize.Y / Scale
        StartPos = Target.Position
        if OnStateChange then Util.SafeCall(OnStateChange, true) end

        if EndConn then EndConn:Disconnect() end
        EndConn = InputObj.Changed:Connect(function()
            if InputObj.UserInputState == Enum.UserInputState.End or InputObj.UserInputState == Enum.UserInputState.Cancel then
                StopResize()
            end
        end)
    end)

    local GlobalEndConn = UserInputService.InputEnded:Connect(function(InputObj: InputObject)
        if not Dragging then return end
        if InputObj == ActiveInput or InputObj.UserInputType == Enum.UserInputType.MouseButton1 or InputObj.UserInputType == Enum.UserInputType.Touch then
            StopResize()
        end
    end)

    local ChangedConn = UserInputService.InputChanged:Connect(function(InputObj: InputObject)
        if not Dragging or not Input.IsMove(InputObj) then
            return
        end
        if not Target.Visible or not Target.Parent then
            StopResize()
            return
        end
        local Scale = math.max(0.5, Library.DPIScale)
        local Delta = (Vector2.new(InputObj.Position.X, InputObj.Position.Y) - StartMouse) / Scale
        local VP = ViewportSize() / Scale
        local Min = Library.MinSize
        local MaxW = math.max(Min.X, VP.X - 16)
        local MaxH = math.max(Min.Y, VP.Y - 16)

        local NextW = StartW
        local NextH = StartH
        local OffsetX = 0
        local OffsetY = 0

        local HasRight = Mode == "Right" or Mode == "BottomRight" or Mode == "TopRight"
        local HasLeft = Mode == "Left" or Mode == "BottomLeft" or Mode == "TopLeft"
        local HasBottom = Mode == "Bottom" or Mode == "BottomRight" or Mode == "BottomLeft"
        local HasTop = Mode == "Top" or Mode == "TopRight" or Mode == "TopLeft"

        if HasRight then
            NextW = math.clamp(StartW + Delta.X, Min.X, MaxW)
        elseif HasLeft then
            NextW = math.clamp(StartW - Delta.X, Min.X, MaxW)
            OffsetX = (StartW - NextW) * Scale
        end

        if HasBottom then
            NextH = math.clamp(StartH + Delta.Y, Min.Y, MaxH)
        elseif HasTop then
            NextH = math.clamp(StartH - Delta.Y, Min.Y, MaxH)
            OffsetY = (StartH - NextH) * Scale
        end

        if OffsetX ~= 0 or OffsetY ~= 0 then
            Target.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + OffsetX, StartPos.Y.Scale, StartPos.Y.Offset + OffsetY)
        end
        Target.Size = UDim2.fromOffset(math.floor(NextW + 0.5), math.floor(NextH + 0.5))
        if OnResize then
            Util.SafeCall(OnResize)
        end
    end)

    table.insert(Library.Signals, BeganConn)
    table.insert(Library.Signals, ChangedConn)
    table.insert(Library.Signals, GlobalEndConn)

    Target.Destroying:Once(function()
        StopResize()
        BeganConn:Disconnect()
        ChangedConn:Disconnect()
        GlobalEndConn:Disconnect()
    end)
end

function Drag.PlaceNonOverlapping(Target: GuiObject, StartPos: UDim2?)
    local X = if StartPos then StartPos.X.Offset else 14
    local Y = if StartPos then StartPos.Y.Offset else 14
    local StepY = 44
    local VP = ViewportSize()

    for _ = 1, 20 do
        local Overlap = false
        for _, Other in Library.DraggableElements do
            if Other ~= Target and Other.Parent and Other.Visible then
                local Pos, Size = Other.AbsolutePosition, Other.AbsoluteSize
                if math.abs(Pos.X - X) < math.max(Size.X, 120) and math.abs(Pos.Y - Y) < math.max(Size.Y, 34) then
                    Overlap = true
                    Y = Pos.Y + math.max(Size.Y, 34) + 10
                    if Y > VP.Y - 80 then
                        Y = 14
                        X += math.max(Size.X, 140) + 12
                    end
                    break
                end
            end
        end
        if not Overlap then
            break
        end
    end

    Target.Position = UDim2.fromOffset(X, Y)
end

-- Wire to Groupbox pop-out & Library helpers
Groupbox.MakeDraggable = Drag.MakeDraggable
function Library:MakeDraggable(UI, Handle, IgnoreToggled, IsMain, SnapConfig)
    return Drag.MakeDraggable(UI, Handle, IgnoreToggled, IsMain, SnapConfig)
end
function Library:MakeResizable(UI, Handle, Callback)
    return Drag.MakeResizable(UI, Handle, Callback)
end

return Drag
