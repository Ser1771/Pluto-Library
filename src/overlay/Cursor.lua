--[[
    overlay/Cursor
    Optional custom crosshair / icon cursor while the window is open on desktop.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Screen = require("render/Screen")

local New = Create.New
local RunService = Services.RunService
local UserInputService = Services.UserInputService

local Cursor = {}

local Root: Frame?
local Cross: Frame?
local InnerLines: { Frame } = {}
local CustomImage: ImageLabel?
local BindingName = "LucentCursor_" .. tostring(math.random(10000, 99999))
local Active = false
local SavedMouseIcon = true

local function Ensure()
    if Root then
        return
    end
    Screen.Init()

    Root = New("Frame", {
        Name = "Cursor",
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(1, 1),
        Visible = false,
        ZIndex = 10,
        Parent = Library.Layers.Cursor,
    })

    Cross = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(13, 13),
        Parent = Root,
    })

    -- Horizontal & vertical outer + inner strokes
    New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "DarkColor",
        BackgroundTransparency = 0.25,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 0, 0, 3),
        ZIndex = 1,
        Parent = Cross,
    })
    table.insert(InnerLines, New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, -2, 0, 1),
        ZIndex = 2,
        Parent = Cross,
    }))

    New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "DarkColor",
        BackgroundTransparency = 0.25,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0, 3, 1, 0),
        ZIndex = 1,
        Parent = Cross,
    })
    table.insert(InnerLines, New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0, 1, 1, -2),
        ZIndex = 2,
        Parent = Cross,
    }))

    CustomImage = Icons.Create(nil, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(20, 20),
        ImageColor3 = Color3.new(1, 1, 1),
        Visible = false,
        ZIndex = 3,
        Parent = Root,
    })
end

function Cursor.SetEnabled(Enabled: boolean)
    if Library.IsMobile then
        return
    end
    Ensure()

    if Enabled and not Active then
        Active = true
        SavedMouseIcon = UserInputService.MouseIconEnabled
        pcall(RunService.UnbindFromRenderStep, RunService, BindingName)
        RunService:BindToRenderStep(BindingName, Enum.RenderPriority.Last.Value, function()
            if Library.Unloaded or not Active then
                Cursor.SetEnabled(false)
                return
            end
            local Show = Library.ShowCustomCursor == true
            UserInputService.MouseIconEnabled = not Show
            if Root then
                local Pos = UserInputService:GetMouseLocation()
                Root.Position = UDim2.fromOffset(Pos.X, Pos.Y)
                Root.Visible = Show
            end
        end)
    elseif not Enabled and Active then
        Active = false
        pcall(RunService.UnbindFromRenderStep, RunService, BindingName)
        UserInputService.MouseIconEnabled = SavedMouseIcon
        if Root then
            Root.Visible = false
        end
    end
end

--// Public Cursor API \\--
Library.Cursor = {}

function Library.Cursor:ChangeCrossColor(Color: Color3)
    Ensure()
    for _, Line in InnerLines do
        Line.BackgroundColor3 = Color
    end
end

function Library.Cursor:ResetCross()
    Ensure()
    for _, Line in InnerLines do
        Create.Set(Line, "BackgroundColor3", "WhiteColor")
    end
end

function Library.Cursor:ChangeIcon(Icon: any)
    Ensure()
    if not Icon or Icon == "" then
        self:ResetIcon()
        return
    end
    if Cross and CustomImage then
        Cross.Visible = false
        Icons.Apply(CustomImage, Icon)
        CustomImage.Visible = true
    end
end

function Library.Cursor:ChangeIconColor(Color: Color3)
    Ensure()
    if CustomImage then
        CustomImage.ImageColor3 = Color
    end
end

function Library.Cursor:ChangeIconSize(Size: UDim2)
    Ensure()
    if CustomImage then
        CustomImage.Size = Size
    end
end

function Library.Cursor:ResetIcon()
    Ensure()
    if Cross and CustomImage then
        Cross.Visible = true
        CustomImage.Visible = false
        CustomImage.Size = UDim2.fromOffset(20, 20)
        CustomImage.ImageColor3 = Color3.new(1, 1, 1)
    end
end

function Library.Cursor:ResetCursor()
    self:ResetCross()
    self:ResetIcon()
end

return Cursor
