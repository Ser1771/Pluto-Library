--[[
    features/HUD
    Zen Library Overlay HUD Suite (matching visual references 2 & 3):
      - HUD.CreateSplitCard(Config)   -> Asymmetric outer-rounded / inner-sharp split card
      - Library:CreateHUDCard(Config) -> Potions / Events / Server Stats / Staffs cards
      - Library:CreateWatermark(...)  -> Top-left segmented pill bar (Logo | Name | FPS | MS | Time)
      - Library:CreateTargetHUD(...)  -> Centered combat target pill with HP bar & effect icons
      - Library:CreateMotionHUD(...)  -> Bottom-left live BPS speed & XYZ coordinate pills
      - Library:Alert(Config)         -> Bottom-center sleek dark/crimson alert pills
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Screen = require("render/Screen")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Drag = require("window/Drag")
local Maid = require("core/Maid")

local New = Create.New
local RunService = Services.RunService
local Stats = Services.Stats

local HUD = {}

function HUD.CreateSplitCard(Config: {
    Name: string?,
    Title: string,
    Icon: string?,
    Width: number?,
    Position: UDim2?,
    Visible: boolean?,
    ShowCloseToggle: boolean?,
    EmptyText: string?,
})
    Screen.Init()
    local Cleanup = Maid.new()

    local Root = New("Frame", {
        Name = Config.Name or ("ZenHUD_" .. tostring(Config.Title)),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Position = Config.Position or UDim2.fromOffset(22, 160),
        Size = UDim2.fromOffset(Config.Width or 212, 0),
        Visible = Config.Visible ~= false,
        ZIndex = 7,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)
    Create.List(Root, Enum.FillDirection.Vertical, 3)

    -- Top Header Panel: native per-edge UICorner (TL/TR 10px, BL/BR 2px)
    local HeaderCard = New("Frame", {
        Name = "HeaderCard",
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.new(1, 0, 0, 32),
        LayoutOrder = 0,
        ZIndex = 8,
        Parent = Root,
    })
    Create.CornerEx(HeaderCard, { TL = 10, TR = 10, BL = 2, BR = 2 })
    Create.Stroke(HeaderCard, "OutlineColor", 0.12, 1)
    Theme.RegisterUIBlur(HeaderCard)

    -- Signature top-center bright white glow bar
    local GlowBar = New("Frame", {
        Name = "TopGlowBar",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.new(0.46, 0, 0, 2),
        BackgroundColor3 = "WhiteColor",
        BackgroundTransparency = 0.08,
        ZIndex = 10,
        Parent = HeaderCard,
    })
    Create.Corner(GlowBar, "full")

    local HeaderTitle = New("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -40, 1, 0),
        Text = Config.Title or "HUD",
        FontFace = "FontSemi",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 10,
        Parent = HeaderCard,
    })

    local RightBtn: any = nil
    if Config.ShowCloseToggle then
        RightBtn = Primitives.IconButton({
            Icon = "x",
            Size = 20,
            IconSize = 11,
            Filled = false,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -7, 0.5, 0),
            ZIndex = 10,
            Parent = HeaderCard,
        })
        Cleanup:Give(RightBtn)
    elseif Config.Icon then
        Icons.Create(Config.Icon, {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "FontColor",
            ZIndex = 10,
            Parent = HeaderCard,
        })
    end

    -- Split Body Row: 3px gap between left IconCol (BL rounded 10px) and right DataCol (BR rounded 10px)
    local SplitRow = New("Frame", {
        Name = "SplitBody",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 1,
        ZIndex = 7,
        Parent = Root,
    })
    Create.List(SplitRow, Enum.FillDirection.Horizontal, 3)

    local IconCol = New("Frame", {
        Name = "IconColumn",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.fromOffset(32, 0),
        LayoutOrder = 0,
        ZIndex = 8,
        Parent = SplitRow,
    })
    Create.CornerEx(IconCol, { TL = 2, TR = 2, BL = 10, BR = 2 })
    Create.Stroke(IconCol, "OutlineColor", 0.12, 1)
    Theme.RegisterUIBlur(IconCol)

    local IconList = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 9,
        Parent = IconCol,
    })
    Create.Padding(IconList, 6, 0, 6, 0)
    Create.List(IconList, Enum.FillDirection.Vertical, 3, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

    local DataCol = New("Frame", {
        Name = "DataColumn",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.new(1, -35, 0, 0),
        LayoutOrder = 1,
        ZIndex = 8,
        Parent = SplitRow,
    })
    Create.CornerEx(DataCol, { TL = 2, TR = 2, BL = 2, BR = 10 })
    Create.Stroke(DataCol, "OutlineColor", 0.12, 1)
    Theme.RegisterUIBlur(DataCol)

    local DataList = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 9,
        Parent = DataCol,
    })
    Create.Padding(DataList, 6, 10, 6, 10)
    Create.List(DataList, Enum.FillDirection.Vertical, 3)

    Drag.MakeDraggable(Root, HeaderCard, true)
    table.insert(Library.DraggableElements, Root)

    local Card = {
        Frame = Root,
        HeaderCard = HeaderCard,
        HeaderTitle = HeaderTitle,
        RightBtn = RightBtn,
        SplitRow = SplitRow,
        IconCol = IconCol,
        IconList = IconList,
        DataCol = DataCol,
        DataList = DataList,
        Collapsed = false,
        Maid = Cleanup,
    }

    function Card:ClearRows()
        for _, C in IconList:GetChildren() do if C:IsA("GuiObject") then C:Destroy() end end
        for _, C in DataList:GetChildren() do if C:IsA("GuiObject") then C:Destroy() end end
    end

    function Card:AddRow(RowInfo: {
        Icon: string?,
        IconColor: any?,
        Text: string,
        Subtext: string?,
        RightText: string?,
        RightColor: any?,
        Active: boolean?,
        OnClick: (() -> ())?,
    })
        local IconSlot = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(22, 20),
            ZIndex = 10,
            Parent = IconList,
        })
        Icons.Create(RowInfo.Icon or "zap", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = RowInfo.IconColor or (if RowInfo.Active == false then "MutedColor" else "FontColor"),
            ZIndex = 11,
            Parent = IconSlot,
        })

        local RowBtn = New("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            Text = "",
            ZIndex = 10,
            Parent = DataList,
        })

        local LeftText = RowInfo.Text
        if RowInfo.Subtext and RowInfo.Subtext ~= "" then
            LeftText = LeftText .. ' <font color="#767886" size="10">' .. RowInfo.Subtext .. "</font>"
        end

        New("TextLabel", {
            Size = UDim2.new(1, -56, 1, 0),
            Text = LeftText,
            FontFace = if RowInfo.Active == false then "FontRegular" else "FontMedium",
            TextColor3 = if RowInfo.Active == false then "MutedColor" else "FontColor",
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = RowBtn,
        })

        if RowInfo.RightText and RowInfo.RightText ~= "" then
            New("TextLabel", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0, 56, 1, 0),
                Text = RowInfo.RightText,
                FontFace = "FontSemi",
                TextColor3 = RowInfo.RightColor or (if RowInfo.Active == false then "MutedColor" else "FontColor"),
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 11,
                Parent = RowBtn,
            })
        end

        if RowInfo.OnClick then
            RowBtn.Activated:Connect(RowInfo.OnClick)
        end
    end

    function Card:SetEmpty(Text: string?)
        IconCol.Visible = false
        DataCol.Size = UDim2.fromScale(1, 0)
        New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 20),
            Text = Text or Config.EmptyText or "None",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 11,
            ZIndex = 10,
            Parent = DataList,
        })
    end

    function Card:SetRows(Rows: { any })
        Card:ClearRows()
        if not Rows or #Rows == 0 then
            Card:SetEmpty()
            return
        end
        IconCol.Visible = true
        DataCol.Size = UDim2.new(1, -35, 0, 0)
        for _, R in Rows do
            Card:AddRow(R)
        end
    end

    function Card:SetTitle(Title: string)
        HeaderTitle.Text = tostring(Title)
    end

    function Card:SetCollapsed(State: boolean)
        Card.Collapsed = State == true
        SplitRow.Visible = not Card.Collapsed
        if RightBtn then
            RightBtn:SetIcon(if Card.Collapsed then "chevron-down" else "x")
        end
    end

    function Card:SetVisible(Visible: boolean)
        Root.Visible = Visible == true
    end

    function Card:Destroy()
        Cleanup:Clean()
        local Idx = table.find(Library.DraggableElements, Root)
        if Idx then table.remove(Library.DraggableElements, Idx) end
        Root:Destroy()
    end

    if RightBtn then
        RightBtn.Button.Activated:Connect(function()
            Card:SetCollapsed(not Card.Collapsed)
        end)
    end

    return Card
end

--// 1. Generic Split-Column HUD Card (Potions, Events, Stats, Staffs) \\--
function Library:CreateHUDCard(Config: { [string]: any })
    local Card = HUD.CreateSplitCard(Config)
    if Config.Rows then
        Card:SetRows(Config.Rows)
    end
    return Card
end

--// 2. Top-Left Segmented Watermark Pill Bar (Image 3 top-left) \\--
function Library:CreateWatermark(Config: { Text: string?, Icon: string?, ShowFPS: boolean?, ShowPing: boolean?, ShowTime: boolean?, Position: UDim2? }?)
    Screen.Init()
    local Cfg = Config or {}
    local Cleanup = Maid.new()

    local Root = New("Frame", {
        Name = "ZenWatermark",
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.fromOffset(14, 14),
        Size = UDim2.fromOffset(0, 30),
        ZIndex = 9,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)
    Create.List(Root, Enum.FillDirection.Horizontal, 3)

    local function MakeSegment(IconName: string?, InitialText: string?, Order: number): (Frame, TextLabel?)
        local Seg = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromOffset(0, 30),
            LayoutOrder = Order,
            ZIndex = 10,
            Parent = Root,
        })
        Create.Corner(Seg, 7)
        Create.Stroke(Seg, "OutlineColor", 0.15, 1)
        Create.Padding(Seg, 0, 9, 0, 9)
        Create.List(Seg, Enum.FillDirection.Horizontal, 5, { VerticalAlignment = Enum.VerticalAlignment.Center })

        if IconName then
            Icons.Create(IconName, {
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = if Order == 0 then "AccentColor" else "MutedColor",
                LayoutOrder = 0,
                ZIndex = 11,
                Parent = Seg,
            })
        end
        local Lbl: TextLabel? = nil
        if InitialText ~= nil then
            Lbl = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.fromScale(0, 1),
                Text = InitialText,
                FontFace = "FontSemi",
                TextColor3 = "FontColor",
                TextSize = 11,
                LayoutOrder = 1,
                ZIndex = 11,
                Parent = Seg,
            })
        end
        return Seg, Lbl
    end

    local LogoSeg = MakeSegment(Cfg.Icon or "flame", nil, 0)
    local _, NameLbl = MakeSegment("user", Cfg.Text or "Zen", 1)
    local FpsLbl: TextLabel? = nil
    local PingLbl: TextLabel? = nil
    local TimeLbl: TextLabel? = nil
    if Cfg.ShowFPS ~= false then _, FpsLbl = MakeSegment("activity", "60FPS", 2) end
    if Cfg.ShowPing ~= false then _, PingLbl = MakeSegment("wifi", "0MS", 3) end
    if Cfg.ShowTime ~= false then _, TimeLbl = MakeSegment("clock", os.date("%I:%M%p"), 4) end

    Drag.MakeDraggable(Root, LogoSeg, true)
    table.insert(Library.DraggableElements, Root)

    local Frames, Accum = 0, 0
    Cleanup:Give(RunService.RenderStepped:Connect(function(Dt)
        Frames += 1
        Accum += Dt
        if Accum >= 0.5 then
            if FpsLbl then
                FpsLbl.Text = tostring(math.floor(Frames / Accum + 0.5)) .. "FPS"
            end
            if PingLbl then
                local Ok, PingVal = pcall(function()
                    return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
                end)
                PingLbl.Text = tostring(math.floor(if Ok and typeof(PingVal) == "number" then PingVal else 0)) .. "MS"
            end
            if TimeLbl then
                TimeLbl.Text = os.date("%I:%M%p")
            end
            Frames, Accum = 0, 0
        end
    end))

    local Handle = { Frame = Root, Maid = Cleanup }
    function Handle:SetText(T: string) if NameLbl then NameLbl.Text = tostring(T) end end
    function Handle:SetVisible(V: boolean) Root.Visible = V == true end
    function Handle:Destroy()
        Cleanup:Clean()
        local Idx = table.find(Library.DraggableElements, Root)
        if Idx then table.remove(Library.DraggableElements, Idx) end
        Root:Destroy()
    end
    return Handle
end

--// 3. Centered Target HUD (Image 3 center) \\--
function Library:CreateTargetHUD(Config: { Name: string?, Health: number?, MaxHealth: number?, Armor: number?, Avatar: string?, Effects: { string }?, Position: UDim2?, Visible: boolean? }?)
    Screen.Init()
    local Cfg = Config or {}
    local Cleanup = Maid.new()

    local Root = New("Frame", {
        Name = "ZenTargetHUD",
        AutomaticSize = Enum.AutomaticSize.Y,
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.fromScale(0.5, 0.56),
        Size = UDim2.fromOffset(210, 0),
        Visible = Cfg.Visible ~= false,
        ZIndex = 9,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)
    Create.List(Root, Enum.FillDirection.Vertical, 4, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

    local Pill = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.new(1, 0, 0, 38),
        ZIndex = 10,
        Parent = Root,
    })
    Create.Corner(Pill, 10)
    Create.Stroke(Pill, "OutlineColor", 0.15, 1)
    Create.Padding(Pill, 0, 10, 0, 8)

    local Avatar = Icons.Create(
        Cfg.Avatar or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", Services.LocalPlayer.UserId),
        {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(24, 24),
            ImageColor3 = Color3.new(1, 1, 1),
            ZIndex = 11,
            Parent = Pill,
        }
    )
    Create.Corner(Avatar, "full")

    local NameLbl = New("TextLabel", {
        Position = UDim2.fromOffset(32, 0),
        Size = UDim2.new(1, -92, 1, 0),
        Text = Cfg.Name or Services.LocalPlayer.DisplayName,
        FontFace = "FontSemi",
        TextColor3 = "FontColor",
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 11,
        Parent = Pill,
    })

    local StatsLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.new(0, 62, 1, 0),
        Text = string.format("%dhp", math.floor(Cfg.Health or 100)),
        FontFace = "FontBold",
        TextColor3 = "AccentColor",
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 11,
        Parent = Pill,
    })

    -- Health bar
    local BarTrack = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = 0.15,
        Size = UDim2.new(0.86, 0, 0, 5),
        LayoutOrder = 1,
        ZIndex = 10,
        Parent = Root,
    })
    Create.Corner(BarTrack, "full")
    local BarFill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(math.clamp((Cfg.Health or 100) / math.max(1, Cfg.MaxHealth or 100), 0, 1), 1),
        ZIndex = 11,
        Parent = BarTrack,
    })
    Create.Corner(BarFill, "full")

    -- Mini effects row
    local EffectsRow = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(0, 20),
        LayoutOrder = 2,
        ZIndex = 10,
        Parent = Root,
    })
    Create.List(EffectsRow, Enum.FillDirection.Horizontal, 3, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

    local function SetEffects(IconsList: { string }?)
        for _, C in EffectsRow:GetChildren() do if C:IsA("GuiObject") then C:Destroy() end end
        for _, IconName in (IconsList or {}) do
            local Slot = New("Frame", {
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = "PanelTransparency",
                Size = UDim2.fromOffset(18, 18),
                ZIndex = 11,
                Parent = EffectsRow,
            })
            Create.Corner(Slot, 5)
            Create.Stroke(Slot, "OutlineColor", 0.2, 1)
            Icons.Create(IconName, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(11, 11),
                ImageColor3 = "AccentColor",
                ZIndex = 12,
                Parent = Slot,
            })
        end
    end
    SetEffects(Cfg.Effects)

    Drag.MakeDraggable(Root, Pill, true)
    table.insert(Library.DraggableElements, Root)

    local Handle = { Frame = Root, Maid = Cleanup }
    function Handle:Update(Data: { Name: string?, Health: number?, MaxHealth: number?, Armor: number?, Avatar: string?, Effects: { string }? })
        if Data.Name then NameLbl.Text = tostring(Data.Name) end
        if Data.Avatar then Icons.Apply(Avatar, Data.Avatar) end
        if Data.Health ~= nil or Data.MaxHealth ~= nil then
            local Hp = Data.Health or 0
            local MaxHp = math.max(1, Data.MaxHealth or 100)
            local Text = string.format("%dhp", math.floor(Hp))
            if Data.Armor and Data.Armor > 0 then
                Text = Text .. string.format(' <font color="#F2B84A">%dap</font>', math.floor(Data.Armor))
            end
            StatsLbl.Text = Text
            Animator.Tween(BarFill, { Size = UDim2.fromScale(math.clamp(Hp / MaxHp, 0, 1), 1) }, "Fast")
        end
        if Data.Effects then SetEffects(Data.Effects) end
    end
    function Handle:SetVisible(V: boolean) Root.Visible = V == true end
    function Handle:Destroy()
        Cleanup:Clean()
        local Idx = table.find(Library.DraggableElements, Root)
        if Idx then table.remove(Library.DraggableElements, Idx) end
        Root:Destroy()
    end
    return Handle
end

--// 4. Bottom-Left Live Speed (BPS) & Coords HUD (Image 3 bottom-left) \\--
function Library:CreateMotionHUD(Config: { Position: UDim2?, Visible: boolean? }?)
    Screen.Init()
    local Cfg = Config or {}
    local Cleanup = Maid.new()

    local Root = New("Frame", {
        Name = "ZenMotionHUD",
        AutomaticSize = Enum.AutomaticSize.XY,
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.new(0, 14, 1, -14),
        Size = UDim2.fromOffset(0, 0),
        Visible = Cfg.Visible ~= false,
        ZIndex = 9,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)
    Create.List(Root, Enum.FillDirection.Vertical, 4)

    local function MakePill(IconName: string, InitText: string, Order: number): (Frame, TextLabel)
        local Pill = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromOffset(0, 26),
            LayoutOrder = Order,
            ZIndex = 10,
            Parent = Root,
        })
        Create.Corner(Pill, 8)
        Create.Stroke(Pill, "OutlineColor", 0.15, 1)
        Create.Padding(Pill, 0, 10, 0, 8)
        Create.List(Pill, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })
        Icons.Create(IconName, { Size = UDim2.fromOffset(12, 12), ImageColor3 = "MutedColor", ZIndex = 11, Parent = Pill })
        local Lbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = InitText,
            FontFace = "FontSemi",
            TextColor3 = "FontColor",
            TextSize = 11,
            LayoutOrder = 1,
            ZIndex = 11,
            Parent = Pill,
        })
        return Pill, Lbl
    end

    local SpeedPill, SpeedLbl = MakePill("gauge", "0.00BPS", 0)
    local _, CoordLbl = MakePill("map-pin", "x:0 y:0 z:0", 1)

    Drag.MakeDraggable(Root, SpeedPill, true)
    table.insert(Library.DraggableElements, Root)

    local LastPos: Vector3? = nil
    local Accum = 0
    Cleanup:Give(RunService.RenderStepped:Connect(function(Dt)
        Accum += Dt
        if Accum < 0.1 then return end
        local Char = Services.LocalPlayer.Character
        local HRP = Char and Char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if HRP then
            local Pos = HRP.Position
            if LastPos then
                local Speed = (Vector3.new(Pos.X, 0, Pos.Z) - Vector3.new(LastPos.X, 0, LastPos.Z)).Magnitude / Accum
                SpeedLbl.Text = string.format("%.2fBPS", Speed)
            end
            CoordLbl.Text = string.format("x:%d y:%d z:%d", math.floor(Pos.X), math.floor(Pos.Y), math.floor(Pos.Z))
            LastPos = Pos
        end
        Accum = 0
    end))

    local Handle = { Frame = Root, Maid = Cleanup }
    function Handle:SetVisible(V: boolean) Root.Visible = V == true end
    function Handle:Destroy()
        Cleanup:Clean()
        local Idx = table.find(Library.DraggableElements, Root)
        if Idx then table.remove(Library.DraggableElements, Idx) end
        Root:Destroy()
    end
    return Handle
end

--// 5. Bottom-Center Alert Pills (Image 3 bottom-center) \\--
local AlertHost: Frame? = nil
function Library:Alert(Config: string | { Text: string, Icon: string?, Type: ("Info" | "Error" | "Success")?, Duration: number? })
    Screen.Init()
    if not AlertHost or not AlertHost.Parent then
        AlertHost = New("Frame", {
            Name = "ZenAlertHost",
            AnchorPoint = Vector2.new(0.5, 1),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 1, -26),
            Size = UDim2.fromOffset(420, 0),
            ZIndex = 20,
            Parent = Library.Layers.Notify,
        })
        Screen.AddScale(AlertHost :: Frame)
        Create.List(AlertHost :: Frame, Enum.FillDirection.Vertical, 5, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
    end

    local Cfg = if typeof(Config) == "string" then { Text = Config } else Config
    local Kind = Cfg.Type or "Info"
    local IsErr = Kind == "Error"
    local IsOk = Kind == "Success"

    local Pill = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = if IsErr then "AccentDim" else "BackgroundColor",
        BackgroundTransparency = 0.08,
        Size = UDim2.fromOffset(0, 28),
        ZIndex = 21,
        Parent = AlertHost,
    })
    Create.Corner(Pill, 8)
    Create.Stroke(Pill, if IsErr then "AccentColor" elseif IsOk then "GreenColor" else "OutlineColor", 0.2, 1)
    Create.Padding(Pill, 0, 12, 0, 10)
    Create.List(Pill, Enum.FillDirection.Horizontal, 7, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local DefaultIcon = if IsErr then "x-circle" elseif IsOk then "check-circle-2" else "bell"
    Icons.Create(Cfg.Icon or DefaultIcon, {
        Size = UDim2.fromOffset(13, 13),
        ImageColor3 = if IsErr then "AccentColor" elseif IsOk then "GreenColor" else "FontColor",
        ZIndex = 22,
        Parent = Pill,
    })

    New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromScale(0, 1),
        Text = tostring(Cfg.Text or ""),
        FontFace = "FontMedium",
        TextColor3 = if IsErr then "AccentColor" else "FontColor",
        TextSize = 11,
        LayoutOrder = 1,
        ZIndex = 22,
        Parent = Pill,
    })

    local Duration = Cfg.Duration or 4
    task.delay(Duration, function()
        if Pill and Pill.Parent then
            local T = Animator.Tween(Pill, { BackgroundTransparency = 1 }, "Fast")
            if T then
                T.Completed:Once(function()
                    if Pill and Pill.Parent then Pill:Destroy() end
                end)
            else
                Pill:Destroy()
            end
        end
    end)

    return Pill
end

return HUD
