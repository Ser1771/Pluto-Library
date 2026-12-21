--[[
    elements/ColorPicker
    Frosted-glass color swatch + HSV/Alpha popover picker with live Hex & RGB
    editing, copy/paste actions and right-click context menu.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Popup = require("overlay/Popup")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New
local RunService = Services.RunService

local ColorPicker = {}

local DefaultInfo = {
    Default = Color3.new(1, 1, 1),
    Title = nil,
    Transparency = nil,
    Callback = function() end,
    Changed = function() end,
}

local SAT_MAP_ID = "rbxassetid://4155801252"
local CHECKER_ID = "rbxassetid://139785960036434"

local HueKeypoints = {}
for Step = 0, 6 do
    table.insert(HueKeypoints, ColorSequenceKeypoint.new(Step / 6, Color3.fromHSV(Step / 6, 1, 1)))
end
local HueSequence = ColorSequence.new(HueKeypoints)

function ColorPicker.Create(ParentObj: any, Idx: any, Info: { [string]: any }?)
    local Config = Util.Validate(Info, DefaultInfo)
    local Cleanup = Maid.new()

    local HasAlpha = Config.Transparency ~= nil
    local H, S, V = Config.Default:ToHSV()

    local Picker = {
        Type = "ColorPicker",
        Idx = Idx,
        Parent = ParentObj,
        Title = Config.Title,
        Value = Config.Default,
        Default = Config.Default,
        Transparency = Config.Transparency or 0,
        Hue = H,
        Sat = S,
        Vib = V,
        Callback = Config.Callback,
        Changed = Config.Changed,
        Destroyed = false,
        Maid = Cleanup,
    }

    local Host: GuiObject = ParentObj.AddonHost or ParentObj.Holder
    local Swatch = New("TextButton", {
        Name = "ColorSwatch",
        BackgroundColor3 = Picker.Value,
        Size = UDim2.fromOffset(22, 22),
        LayoutOrder = 10,
        ClipsDescendants = true,
        ZIndex = (Host.ZIndex or 1) + 1,
        Parent = Host,
    })
    Create.Corner(Swatch, Primitives.Radius.Small)
    local SwatchStroke = Create.Stroke(Swatch, Util.Darken(Picker.Value, 0.25), 0.2, 1)

    local SwatchChecker = New("ImageLabel", {
        Image = CHECKER_ID,
        ScaleType = Enum.ScaleType.Tile,
        TileSize = UDim2.fromOffset(8, 8),
        ImageTransparency = 1 - Picker.Transparency,
        Size = UDim2.fromScale(1, 1),
        ZIndex = Swatch.ZIndex + 1,
        Parent = Swatch,
    })

    -- Main Color Popover
    local MapSize = if Library.IsMobile then 150 else 188
    local BarW = 16
    local PopWidth = MapSize + BarW + 8 + 20 + (if HasAlpha then BarW + 8 else 0)

    local ColorPopup = Popup.Create({
        Anchor = Swatch,
        Size = UDim2.fromOffset(PopWidth, 0),
        Placement = "bottom",
        AutoHeight = true,
        Radius = Primitives.Radius.Card,
    })

    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 2,
        Parent = ColorPopup.Frame,
    })
    Create.Padding(Body, 10, 10, 10, 10)
    Create.List(Body, Enum.FillDirection.Vertical, 8)

    if typeof(Picker.Title) == "string" and Picker.Title ~= "" then
        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Picker.Title,
            FontFace = "FontSemi",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 3,
            Parent = Body,
        })
    end

    local PickerRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, MapSize),
        ZIndex = 2,
        Parent = Body,
    })
    Create.List(PickerRow, Enum.FillDirection.Horizontal, 8)

    -- Saturation / Value Square
    local SatMap = New("ImageButton", {
        BackgroundColor3 = Color3.fromHSV(Picker.Hue, 1, 1),
        Image = SAT_MAP_ID,
        Size = UDim2.fromOffset(MapSize, MapSize),
        ClipsDescendants = true,
        ZIndex = 3,
        Parent = PickerRow,
    })
    Create.Corner(SatMap, Primitives.Radius.Small)

    local SatCursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromOffset(10, 10),
        Position = UDim2.fromScale(Picker.Sat, 1 - Picker.Vib),
        ZIndex = 4,
        Parent = SatMap,
    })
    Create.Corner(SatCursor, "full")
    Create.Stroke(SatCursor, Color3.new(0, 0, 0), 0.15, 1.5)

    -- Hue Bar
    local HueBar = New("TextButton", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromOffset(BarW, MapSize),
        Text = "",
        ZIndex = 3,
        Parent = PickerRow,
    })
    Create.Corner(HueBar, Primitives.Radius.Small)
    New("UIGradient", {
        Color = HueSequence,
        Rotation = 90,
        Parent = HueBar,
    })

    local HueCursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.new(1, 4, 0, 4),
        Position = UDim2.fromScale(0.5, Picker.Hue),
        ZIndex = 4,
        Parent = HueBar,
    })
    Create.Corner(HueCursor, "full")
    Create.Stroke(HueCursor, Color3.new(0, 0, 0), 0.2, 1)

    -- Optional Alpha Bar
    local AlphaBar: ImageButton?
    local AlphaOverlay: Frame?
    local AlphaCursor: Frame?
    if HasAlpha then
        AlphaBar = New("ImageButton", {
            Image = CHECKER_ID,
            ScaleType = Enum.ScaleType.Tile,
            TileSize = UDim2.fromOffset(8, 8),
            Size = UDim2.fromOffset(BarW, MapSize),
            ClipsDescendants = true,
            ZIndex = 3,
            Parent = PickerRow,
        })
        Create.Corner(AlphaBar :: ImageButton, Primitives.Radius.Small)

        AlphaOverlay = New("Frame", {
            BackgroundColor3 = Picker.Value,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 4,
            Parent = AlphaBar,
        })
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = AlphaOverlay,
        })

        AlphaCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.new(1, 4, 0, 4),
            Position = UDim2.fromScale(0.5, Picker.Transparency),
            ZIndex = 5,
            Parent = AlphaBar,
        })
        Create.Corner(AlphaCursor :: Frame, "full")
        Create.Stroke(AlphaCursor :: Frame, Color3.new(0, 0, 0), 0.2, 1)
    end

    -- Hex & RGB input row
    local InputRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 24),
        ZIndex = 2,
        Parent = Body,
    })
    Create.List(InputRow, Enum.FillDirection.Horizontal, 6, { HorizontalFlex = Enum.UIFlexAlignment.Fill })

    local function MakeBox(Placeholder: string): TextBox
        local Box = New("TextBox", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Size = UDim2.fromScale(1, 1),
            PlaceholderText = Placeholder,
            FontFace = "FontMedium",
            TextSize = 11,
            ZIndex = 3,
            Parent = InputRow,
        })
        Create.Corner(Box, Primitives.Radius.Small)
        local Stroke = Create.Stroke(Box)
        Cleanup:Connect(Box.Focused, function()
            Animator.Tween(Stroke, { Color = Theme.Get("AccentColor"), Transparency = 0.15 }, "Fast")
        end)
        Cleanup:Connect(Box.FocusLost, function()
            Animator.Tween(Stroke, { Color = Theme.Get("OutlineColor"), Transparency = Theme.Get("StrokeTransparency") }, "Fast")
        end)
        return Box
    end

    local HexBox = MakeBox("#FFFFFF")
    local RgbBox = MakeBox("255, 255, 255")

    -- Copy / Paste action buttons
    local ActionRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 24),
        ZIndex = 2,
        Parent = Body,
    })
    Create.List(ActionRow, Enum.FillDirection.Horizontal, 6, { HorizontalFlex = Enum.UIFlexAlignment.Fill })

    local CopyBtn = Primitives.PillButton({
        Text = "Copy",
        Variant = "Secondary",
        Height = 24,
        Width = "fill",
        ZIndex = 3,
        Parent = ActionRow,
        Callback = function(Self)
            Library.CopiedColor = { Picker.Value, Picker.Transparency }
            Self:SetText("Copied!")
            task.delay(0.9, function()
                if not Picker.Destroyed then
                    Self:SetText("Copy")
                end
            end)
        end,
    })
    local PasteBtn = Primitives.PillButton({
        Text = "Paste",
        Variant = "Secondary",
        Height = 24,
        Width = "fill",
        ZIndex = 3,
        Parent = ActionRow,
        Callback = function(Self)
            if Library.CopiedColor then
                Picker:SetValueRGB(Library.CopiedColor[1], Library.CopiedColor[2])
                Self:SetText("Pasted!")
            else
                Self:SetText("Empty")
            end
            task.delay(0.9, function()
                if not Picker.Destroyed then
                    Self:SetText("Paste")
                end
            end)
        end,
    })
    Cleanup:Give(CopyBtn)
    Cleanup:Give(PasteBtn)

    -- Right-click Context Menu
    local ContextPopup = Popup.Create({
        Anchor = Swatch,
        Size = UDim2.fromOffset(112, 0),
        Placement = "right",
        AutoHeight = true,
        List = true,
        Padding = 2,
        Radius = Primitives.Radius.Control,
    })
    Create.Padding(ContextPopup.Frame, 4, 4, 4, 4)

    local function AddContextItem(Text: string, Callback: () -> ())
        local Row = New("TextButton", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            ZIndex = 2,
            Parent = ContextPopup.Frame,
        })
        Create.Corner(Row, Primitives.Radius.Small)
        Create.Padding(Row, 0, 8, 0, 8)
        New("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = Text,
            FontFace = "FontMedium",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 3,
            Parent = Row,
        })
        Input.Track(Row, {
            Hover = function(H)
                Animator.Tween(Row, { BackgroundTransparency = if H then 0.45 else 1 }, "Fast")
            end,
            Click = function()
                ContextPopup:Close()
                Util.SafeCall(Callback)
            end,
        }, Cleanup)
    end

    AddContextItem("Copy Color", function()
        Library.CopiedColor = { Picker.Value, Picker.Transparency }
    end)
    AddContextItem("Paste Color", function()
        if Library.CopiedColor then
            Picker:SetValueRGB(Library.CopiedColor[1], Library.CopiedColor[2])
        end
    end)
    if Services.setclipboard then
        AddContextItem("Copy Hex", function()
            Services.setclipboard("#" .. Picker.Value:ToHex())
        end)
        AddContextItem("Copy RGB", function()
            Services.setclipboard(string.format("%d, %d, %d",
                math.floor(Picker.Value.R * 255 + 0.5),
                math.floor(Picker.Value.G * 255 + 0.5),
                math.floor(Picker.Value.B * 255 + 0.5)))
        end)
    end

    function Picker:Display()
        Picker.Value = Color3.fromHSV(Picker.Hue, Picker.Sat, Picker.Vib)
        SatMap.BackgroundColor3 = Color3.fromHSV(Picker.Hue, 1, 1)
        SatCursor.Position = UDim2.fromScale(Picker.Sat, 1 - Picker.Vib)
        HueCursor.Position = UDim2.fromScale(0.5, Picker.Hue)

        if AlphaOverlay and AlphaCursor then
            AlphaOverlay.BackgroundColor3 = Picker.Value
            AlphaCursor.Position = UDim2.fromScale(0.5, Picker.Transparency)
        end

        local Disabled = ParentObj.Disabled == true
        Swatch.Active = not Disabled
        Swatch.BackgroundTransparency = if Disabled then 0.5 else 0
        Swatch.BackgroundColor3 = Picker.Value
        SwatchStroke.Color = Util.Darken(Picker.Value, 0.22)
        SwatchChecker.ImageTransparency = math.clamp((1 - Picker.Transparency) + (if Disabled then 0.5 else 0), 0, 1)

        HexBox.Text = "#" .. string.upper(Picker.Value:ToHex())
        RgbBox.Text = string.format("%d, %d, %d",
            math.floor(Picker.Value.R * 255 + 0.5),
            math.floor(Picker.Value.G * 255 + 0.5),
            math.floor(Picker.Value.B * 255 + 0.5))
    end

    function Picker:Update(Silent: boolean?)
        if Picker.Destroyed then
            return
        end
        Picker:Display()
        if ParentObj.Disabled then
            ColorPopup:Close()
            ContextPopup:Close()
            return
        end
        if not Silent then
            Util.SafeCall(Picker.Callback, Picker.Value)
            Util.SafeCall(Picker.Changed, Picker.Value)
        end
    end

    function Picker:SetValueRGB(Color: Color3, Transparency: number?)
        Picker.Hue, Picker.Sat, Picker.Vib = Color:ToHSV()
        if HasAlpha and Transparency ~= nil then
            Picker.Transparency = math.clamp(Transparency, 0, 1)
        end
        Picker:Update()
    end

    function Picker:SetValue(HSV: any, Transparency: number?)
        if typeof(HSV) == "Color3" then
            Picker:SetValueRGB(HSV, Transparency)
            return
        end
        if typeof(HSV) == "table" then
            Picker.Hue = math.clamp(HSV[1] or 0, 0, 1)
            Picker.Sat = math.clamp(HSV[2] or 0, 0, 1)
            Picker.Vib = math.clamp(HSV[3] or 0, 0, 1)
            if HasAlpha and Transparency ~= nil then
                Picker.Transparency = math.clamp(Transparency, 0, 1)
            end
            Picker:Update()
        end
    end

    function Picker:OnChanged(Callback: (Color3) -> ())
        Picker.Changed = Callback
    end

    -- Drag helper for SatMap, HueBar, AlphaBar
    local function BindDrag(Target: GuiObject, OnPoint: (Vector2) -> ())
        Cleanup:Connect(Target.InputBegan, function(InputObj: InputObject)
            if not Input.IsClick(InputObj) or Picker.Destroyed then
                return
            end
            local Dragging = true
            local EndConn: RBXScriptConnection?
            EndConn = InputObj.Changed:Connect(function()
                if InputObj.UserInputState == Enum.UserInputState.End then
                    Dragging = false
                    if EndConn then
                        EndConn:Disconnect()
                        EndConn = nil
                    end
                end
            end)
            while Dragging and not Picker.Destroyed and Target.Parent do
                OnPoint(Input.MousePosition())
                RunService.RenderStepped:Wait()
            end
        end)
    end

    BindDrag(SatMap, function(MousePos)
        local Pos, Size = SatMap.AbsolutePosition, SatMap.AbsoluteSize
        if Size.X <= 0 or Size.Y <= 0 then
            return
        end
        local NewS = math.clamp((MousePos.X - Pos.X) / Size.X, 0, 1)
        local NewV = 1 - math.clamp((MousePos.Y - Pos.Y) / Size.Y, 0, 1)
        if NewS ~= Picker.Sat or NewV ~= Picker.Vib then
            Picker.Sat, Picker.Vib = NewS, NewV
            Picker:Update()
        end
    end)

    BindDrag(HueBar, function(MousePos)
        local Pos, Size = HueBar.AbsolutePosition, HueBar.AbsoluteSize
        if Size.Y <= 0 then
            return
        end
        local NewH = math.clamp((MousePos.Y - Pos.Y) / Size.Y, 0, 1)
        if NewH ~= Picker.Hue then
            Picker.Hue = NewH
            Picker:Update()
        end
    end)

    if AlphaBar then
        BindDrag(AlphaBar, function(MousePos)
            local Pos, Size = (AlphaBar :: ImageButton).AbsolutePosition, (AlphaBar :: ImageButton).AbsoluteSize
            if Size.Y <= 0 then
                return
            end
            local NewA = math.clamp((MousePos.Y - Pos.Y) / Size.Y, 0, 1)
            if NewA ~= Picker.Transparency then
                Picker.Transparency = NewA
                Picker:Update()
            end
        end)
    end

    Cleanup:Connect(HexBox.FocusLost, function(Enter)
        if not Enter then
            Picker:Display()
            return
        end
        local Ok, Color = pcall(Color3.fromHex, HexBox.Text)
        if Ok and typeof(Color) == "Color3" then
            Picker:SetValueRGB(Color)
        else
            Picker:Display()
        end
    end)

    Cleanup:Connect(RgbBox.FocusLost, function(Enter)
        if not Enter then
            Picker:Display()
            return
        end
        local R, G, B = string.match(RgbBox.Text, "(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
        if R and G and B then
            Picker:SetValueRGB(Color3.fromRGB(math.clamp(tonumber(R) or 0, 0, 255), math.clamp(tonumber(G) or 0, 0, 255), math.clamp(tonumber(B) or 0, 0, 255)))
        else
            Picker:Display()
        end
    end)

    Input.Track(Swatch, {
        Press = function(P)
            if not ParentObj.Disabled then
                Animator.Press(Swatch, P, 0.9)
            end
        end,
        Click = function()
            if not ParentObj.Disabled then
                ColorPopup:Toggle()
            end
        end,
        RightClick = function()
            if not ParentObj.Disabled then
                ContextPopup:Toggle()
            end
        end,
    }, Cleanup)

    function Picker:Destroy()
        if Picker.Destroyed then
            return
        end
        Picker.Destroyed = true
        Cleanup:Clean()
        ColorPopup:Destroy()
        ContextPopup:Destroy()
        Swatch:Destroy()
        if Idx ~= nil then
            Library.Options[Idx] = nil
        end
        if ParentObj.Addons then
            local AddonIdx = table.find(ParentObj.Addons, Picker)
            if AddonIdx then
                table.remove(ParentObj.Addons, AddonIdx)
            end
        end
    end

    ParentObj.Addons = ParentObj.Addons or {}
    table.insert(ParentObj.Addons, Picker)
    if Idx ~= nil then
        Library.Options[Idx] = Picker
    end

    Picker:Update(true)
    return ParentObj
end

return ColorPicker
