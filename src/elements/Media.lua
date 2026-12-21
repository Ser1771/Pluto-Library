--[[
    elements/Media
    Rich media and custom embedding elements:
      - AddViewport      (3D model/part preview with orbit, zoom & pinch)
      - AddImage         (rounded glass image card)
      - AddVideo         (VideoFrame with play/pause/volume/loop)
      - AddUIPassthrough (embed any custom Roblox GuiBase2d)
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New
local UserInputService = Services.UserInputService

local Media = {}

local function WrapCard(Groupbox: any, Height: number, Visible: boolean): (Frame, Frame)
    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, Height),
        Visible = Visible,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })

    local Card = New("Frame", {
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = "ControlTransparency",
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })
    Create.Corner(Card, Primitives.Radius.Control)
    Create.Stroke(Card)

    return Holder, Card
end

--// Viewport \\--
function Media.CreateViewport(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, {
        Object = nil,
        Camera = nil,
        Clone = true,
        AutoFocus = true,
        Interactive = false,
        Height = 180,
        Visible = true,
    })
    local Cleanup = Maid.new()

    local Target = Config.Object
    if Config.Clone and typeof(Target) == "Instance" then
        local WasArch = Target.Archivable
        Target.Archivable = true
        Target = Target:Clone()
        Config.Object.Archivable = WasArch
    end
    assert(typeof(Target) == "Instance" and (Target:IsA("BasePart") or Target:IsA("Model")), "Viewport Object must be a BasePart or Model")

    local Camera = Config.Camera or Instance.new("Camera")
    local Holder, Card = WrapCard(Groupbox, Config.Height, Config.Visible ~= false)

    local ViewportFrame = New("ViewportFrame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        CurrentCamera = Camera,
        Active = Config.Interactive == true,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    Target.Parent = ViewportFrame

    local Obj = {
        Type = "Viewport",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        ViewportFrame = ViewportFrame,
        Object = Target,
        Camera = Camera,
        Interactive = Config.Interactive == true,
        Visible = Config.Visible ~= false,
        Destroyed = false,
        Maid = Cleanup,
    }

    local function PivotPos(): Vector3
        return (Obj.Object :: PVInstance):GetPivot().Position
    end

    local function FocusCamera()
        local Size = if Obj.Object:IsA("BasePart") then Obj.Object.Size else select(2, (Obj.Object :: Model):GetBoundingBox())
        local Extent = math.max(Size.X, Size.Y, Size.Z, 1)
        local Pos = PivotPos()
        Obj.Camera.CFrame = CFrame.new(Pos + Vector3.new(0, Extent * 0.45, Extent * 2), Pos)
    end

    local function Orbit(Yaw: number, Pitch: number)
        local Pos = PivotPos()
        local CF = Obj.Camera.CFrame
        CF = CFrame.new(Pos) * CFrame.fromAxisAngle(Vector3.yAxis, Yaw) * CFrame.new(-Pos) * CF
        local Pitched = CFrame.new(Pos) * CFrame.fromAxisAngle(CF.RightVector, Pitch) * CFrame.new(-Pos) * CF
        if Pitched.UpVector.Y > 0.1 then
            CF = Pitched
        end
        Obj.Camera.CFrame = CF
    end

    local function Zoom(Delta: number)
        Obj.Camera.CFrame += Obj.Camera.CFrame.LookVector * Delta
    end

    if Config.AutoFocus then
        FocusCamera()
    end

    -- Interactive orbit & zoom
    local Dragging = false
    local LastPos: Vector3? = nil

    Cleanup:Connect(ViewportFrame.InputBegan, function(InputObj: InputObject)
        if not Obj.Interactive then
            return
        end
        if InputObj.UserInputType == Enum.UserInputType.MouseButton2 or InputObj.UserInputType == Enum.UserInputType.Touch then
            Dragging = true
            LastPos = InputObj.Position
        end
    end)

    Cleanup:Connect(UserInputService.InputEnded, function(InputObj: InputObject)
        if InputObj.UserInputType == Enum.UserInputType.MouseButton2 or InputObj.UserInputType == Enum.UserInputType.Touch then
            Dragging = false
        end
    end)

    Cleanup:Connect(UserInputService.InputChanged, function(InputObj: InputObject)
        if not Obj.Interactive or not Dragging or not LastPos then
            return
        end
        if Input.IsMove(InputObj) then
            local Delta = InputObj.Position - LastPos
            LastPos = InputObj.Position
            Orbit(-Delta.X * 0.01, -Delta.Y * 0.01)
        end
    end)

    Cleanup:Connect(ViewportFrame.InputChanged, function(InputObj: InputObject)
        if Obj.Interactive and InputObj.UserInputType == Enum.UserInputType.MouseWheel then
            Zoom(InputObj.Position.Z * 2)
        end
    end)

    function Obj:Focus() FocusCamera() end
    function Obj:Rotate(Yaw: number, Pitch: number?) Orbit(math.rad(Yaw or 0), math.rad(Pitch or 0)) end
    function Obj:Zoom(Amount: number) Zoom(Amount) end
    function Obj:SetCamera(NewCam: Camera) Obj.Camera = NewCam; ViewportFrame.CurrentCamera = NewCam end
    function Obj:SetCameraCFrame(CF: CFrame) Obj.Camera.CFrame = CF end
    function Obj:GetCameraCFrame(): CFrame return Obj.Camera.CFrame end
    function Obj:SetFieldOfView(FOV: number) Obj.Camera.FieldOfView = math.clamp(FOV, 1, 120) end
    function Obj:SetInteractive(Value: boolean) Obj.Interactive = Value == true; ViewportFrame.Active = Obj.Interactive end

    function Obj:SetObject(NewObj: Instance, Clone: boolean?)
        if Clone then NewObj = NewObj:Clone() end
        if Obj.Object then Obj.Object:Destroy() end
        Obj.Object = NewObj
        NewObj.Parent = ViewportFrame
    end

    function Obj:SetHeight(H: number)
        Holder.Size = UDim2.new(1, 0, 0, math.max(20, H))
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:SetVisible(V: boolean)
        Obj.Visible = V == true
        Holder.Visible = Obj.Visible
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        Holder:Destroy()
        local EIdx = table.find(Groupbox.Elements, Obj)
        if EIdx then table.remove(Groupbox.Elements, EIdx) end
        if Idx ~= nil then Library.Options[Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then Library.Options[Idx] = Obj end
    if Groupbox.Resize then Groupbox:Resize() end
    return Obj
end

--// Image \\--
function Media.CreateImage(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, {
        Image = "",
        Transparency = 0,
        BackgroundTransparency = nil,
        Color = Color3.new(1, 1, 1),
        RectOffset = Vector2.zero,
        RectSize = Vector2.zero,
        ScaleType = Enum.ScaleType.Fit,
        Height = 160,
        Visible = true,
    })

    local Holder, Card = WrapCard(Groupbox, Config.Height, Config.Visible ~= false)
    if Config.BackgroundTransparency ~= nil then
        Card.BackgroundTransparency = Config.BackgroundTransparency
    end

    local Img = Icons.Create(Config.Image, {
        Size = UDim2.fromScale(1, 1),
        ImageColor3 = Config.Color,
        ImageTransparency = Config.Transparency,
        ScaleType = Config.ScaleType,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    if Config.RectOffset ~= Vector2.zero then Img.ImageRectOffset = Config.RectOffset end
    if Config.RectSize ~= Vector2.zero then Img.ImageRectSize = Config.RectSize end

    local Obj = {
        Type = "Image",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        ImageLabel = Img,
        Image = Config.Image,
        Visible = Config.Visible ~= false,
        Destroyed = false,
    }

    function Obj:SetImage(NewImg: any) Obj.Image = NewImg; Icons.Apply(Img, NewImg) end
    function Obj:SetColor(Col: Color3) Img.ImageColor3 = Col end
    function Obj:SetTransparency(T: number) Img.ImageTransparency = math.clamp(T, 0, 1) end
    function Obj:SetScaleType(S: Enum.ScaleType) Img.ScaleType = S end
    function Obj:SetRectOffset(V: Vector2) Img.ImageRectOffset = V end
    function Obj:SetRectSize(V: Vector2) Img.ImageRectSize = V end
    function Obj:SetHeight(H: number) Holder.Size = UDim2.new(1, 0, 0, math.max(16, H)); if Groupbox.Resize then Groupbox:Resize() end end
    function Obj:SetVisible(V: boolean) Obj.Visible = V == true; Holder.Visible = Obj.Visible; if Groupbox.Resize then Groupbox:Resize() end end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Holder:Destroy()
        local EIdx = table.find(Groupbox.Elements, Obj)
        if EIdx then table.remove(Groupbox.Elements, EIdx) end
        if Idx ~= nil then Library.Options[Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then Library.Options[Idx] = Obj end
    if Groupbox.Resize then Groupbox:Resize() end
    return Obj
end

--// Video \\--
function Media.CreateVideo(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, {
        Video = "",
        Looped = false,
        Playing = false,
        Volume = 1,
        Height = 160,
        Visible = true,
    })

    local Holder, Card = WrapCard(Groupbox, Config.Height, Config.Visible ~= false)
    local VideoFrame = New("VideoFrame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Video = Config.Video,
        Looped = Config.Looped == true,
        Volume = Config.Volume,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    VideoFrame.Playing = Config.Playing == true

    local Obj = {
        Type = "Video",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        VideoFrame = VideoFrame,
        Visible = Config.Visible ~= false,
        Destroyed = false,
    }

    function Obj:SetVideo(V: string) VideoFrame.Video = V end
    function Obj:SetLooped(L: boolean) VideoFrame.Looped = L == true end
    function Obj:SetVolume(V: number) VideoFrame.Volume = V end
    function Obj:SetPlaying(P: boolean) VideoFrame.Playing = P == true end
    function Obj:Play() VideoFrame.Playing = true end
    function Obj:Pause() VideoFrame.Playing = false end
    function Obj:SetHeight(H: number) Holder.Size = UDim2.new(1, 0, 0, math.max(16, H)); if Groupbox.Resize then Groupbox:Resize() end end
    function Obj:SetVisible(V: boolean) Obj.Visible = V == true; Holder.Visible = Obj.Visible; if Groupbox.Resize then Groupbox:Resize() end end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Holder:Destroy()
        local EIdx = table.find(Groupbox.Elements, Obj)
        if EIdx then table.remove(Groupbox.Elements, EIdx) end
        if Idx ~= nil then Library.Options[Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then Library.Options[Idx] = Obj end
    if Groupbox.Resize then Groupbox:Resize() end
    return Obj
end

--// UIPassthrough \\--
function Media.CreatePassthrough(Groupbox: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, {
        Instance = nil,
        Height = 28,
        Visible = true,
    })
    assert(typeof(Config.Instance) == "Instance" and Config.Instance:IsA("GuiBase2d"), "Instance must be a GuiBase2d")

    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, Config.Height),
        Visible = Config.Visible ~= false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Config.Instance.Parent = Holder

    local Obj = {
        Type = "UIPassthrough",
        Idx = Idx,
        Parent = Groupbox,
        Holder = Holder,
        Instance = Config.Instance,
        Visible = Config.Visible ~= false,
        Destroyed = false,
    }

    function Obj:SetInstance(Inst: GuiBase2d)
        if Obj.Instance then Obj.Instance.Parent = nil end
        Obj.Instance = Inst
        Inst.Parent = Holder
    end
    function Obj:SetHeight(H: number) Holder.Size = UDim2.new(1, 0, 0, math.max(1, H)); if Groupbox.Resize then Groupbox:Resize() end end
    function Obj:SetVisible(V: boolean) Obj.Visible = V == true; Holder.Visible = Obj.Visible; if Groupbox.Resize then Groupbox:Resize() end end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Holder:Destroy()
        local EIdx = table.find(Groupbox.Elements, Obj)
        if EIdx then table.remove(Groupbox.Elements, EIdx) end
        if Idx ~= nil then Library.Options[Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    table.insert(Groupbox.Elements, Obj)
    if Idx ~= nil then Library.Options[Idx] = Obj end
    if Groupbox.Resize then Groupbox:Resize() end
    return Obj
end

return Media
