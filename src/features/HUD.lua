--[[
    features/HUD
    Pluto Library v2.2 — Bulletproof PC & Mobile Overlay HUD Suite:
      - HUD.CreateSplitCard(Config)   -> Deterministic-height per-edge UICorner split card
      - Library:CreateHUDCard(Config) -> Potions / Events / Server Stats / Staffs cards
      - Library:CreateWatermark(...)  -> Top segmented pill bar (Logo | Name | FPS | MS | Time)
      - Library:CreateTargetHUD(...)  -> Centered combat target pill with HP bar & effect icons
      - Library:CreateMotionHUD(...)  -> Bottom-left live BPS speed & XYZ coordinate pills
      - Library:Alert(Config)         -> Bottom-center crisp Info / Success / Error alert pills
    Zero nested AutomaticSize-collapse bugs: every label uses AutomaticSize.XY (Size 0,0)
    or explicit pixel bounds so text & sizes render reliably on both PC & Mobile at any DPI.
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

local function SafeTopInset(): number
    local Ok, TL = pcall(Services.GuiService.GetGuiInset, Services.GuiService)
    if Ok and typeof(TL) == "Vector2" then
        return math.max(10, TL.Y + 8)
    end
    return if Library.IsMobile then 46 else 14
end

--// 0. Split-Column Card Builder (Keybinds, Potions, Events, Stats, Staffs) \\--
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

    local CardW = Config.Width or (if Library.IsMobile then 172 else 192)
    local HeaderH = 28
    local GapY = 3
    local RowH = 20
    local RowGap = 2
    local PadV = 6
    local IconColW = 28

    local Root = New("Frame", {
        Name = Config.Name or ("PlutoHUD_" .. tostring(Config.Title)),
        BackgroundTransparency = 1,
        Position = Config.Position or UDim2.fromOffset(18, SafeTopInset() + 54),
        Size = UDim2.fromOffset(CardW, HeaderH),
        Visible = Config.Visible ~= false,
        ZIndex = 12,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)

    -- Header Pill (native per-edge UICorner: TL/TR 10px, BL/BR 2px)
    local HeaderCard = New("Frame", {
        Name = "HeaderCard",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, HeaderH),
        ZIndex = 13,
        Parent = Root,
    })
    Create.CornerEx(HeaderCard, { TL = 10, TR = 10, BL = 2, BR = 2 })
    Primitives.Shadow(HeaderCard, 20, 0.45)
    Theme.RegisterUIBlur(HeaderCard)

    -- Top-center crisp white glow bar
    local GlowBar = New("Frame", {
        Name = "TopGlowBar",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.new(0.46, 0, 0, 2),
        BackgroundColor3 = "WhiteColor",
        BackgroundTransparency = 0.08,
        ZIndex = 15,
        Parent = HeaderCard,
    })
    Create.Corner(GlowBar, "full")

    local HeaderTitle = New("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -40, 1, 0),
        Text = Config.Title or "HUD",
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 15,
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
            ZIndex = 15,
            Parent = HeaderCard,
        })
        Cleanup:Give(RightBtn)
    elseif Config.Icon then
        Icons.Create(Config.Icon, {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "AccentColor",
            ZIndex = 15,
            Parent = HeaderCard,
        })
    end

    -- Split Body Container (explicit deterministic height — never collapses!)
    local SplitRow = New("Frame", {
        Name = "SplitBody",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, HeaderH + GapY),
        Size = UDim2.new(1, 0, 0, RowH + PadV * 2),
        ZIndex = 12,
        Parent = Root,
    })

    local IconCol = New("Frame", {
        Name = "IconColumn",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(0, IconColW, 1, 0),
        ZIndex = 13,
        Parent = SplitRow,
    })
    Create.CornerEx(IconCol, { TL = 2, TR = 2, BL = 10, BR = 2 })
    Primitives.Shadow(IconCol, 18, 0.45)
    Theme.RegisterUIBlur(IconCol)

    local IconList = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 14,
        Parent = IconCol,
    })
    Create.Padding(IconList, PadV, 0, PadV, 0)
    Create.List(IconList, Enum.FillDirection.Vertical, RowGap, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

    local DataCol = New("Frame", {
        Name = "DataColumn",
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Position = UDim2.fromOffset(IconColW + 3, 0),
        Size = UDim2.new(1, -(IconColW + 3), 1, 0),
        ZIndex = 13,
        Parent = SplitRow,
    })
    Create.CornerEx(DataCol, { TL = 2, TR = 2, BL = 2, BR = 10 })
    Primitives.Shadow(DataCol, 18, 0.45)
    Theme.RegisterUIBlur(DataCol)

    local DataList = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 14,
        Parent = DataCol,
    })
    Create.Padding(DataList, PadV, 10, PadV, 10)
    Create.List(DataList, Enum.FillDirection.Vertical, RowGap)

    Drag.MakeDraggable(Root, HeaderCard, true)
    table.insert(Library.DraggableElements, Root)

    local CurrentRowCount = 0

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

    local function SyncHeights()
        local Rows = math.max(1, CurrentRowCount)
        local BodyH = Rows * RowH + (Rows - 1) * RowGap + PadV * 2
        SplitRow.Size = UDim2.new(1, 0, 0, BodyH)
        SplitRow.Visible = not Card.Collapsed
        Root.Size = UDim2.fromOffset(CardW, if Card.Collapsed then HeaderH else (HeaderH + GapY + BodyH))
    end

    function Card:ClearRows()
        CurrentRowCount = 0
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
        CurrentRowCount += 1
        local Order = CurrentRowCount

        local IconSlot = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(22, RowH),
            LayoutOrder = Order,
            ZIndex = 15,
            Parent = IconList,
        })
        Icons.Create(RowInfo.Icon or "zap", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = RowInfo.IconColor or (if RowInfo.Active == false then "MutedColor" else "FontColor"),
            ZIndex = 16,
            Parent = IconSlot,
        })

        local RowBtn = New("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, RowH),
            Text = "",
            LayoutOrder = Order,
            ZIndex = 15,
            Parent = DataList,
        })

        local LeftText = tostring(RowInfo.Text or "")
        if RowInfo.Subtext and RowInfo.Subtext ~= "" then
            LeftText = LeftText .. ' <font color="#7E8398" size="10">' .. tostring(RowInfo.Subtext) .. "</font>"
        end

        local HasRight = typeof(RowInfo.RightText) == "string" and RowInfo.RightText ~= ""
        New("TextLabel", {
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, if HasRight then -52 else 0, 1, 0),
            Text = LeftText,
            FontFace = if RowInfo.Active == false then "FontRegular" else "FontMedium",
            TextColor3 = if RowInfo.Active == false then "MutedColor" else "FontColor",
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 16,
            Parent = RowBtn,
        })

        if HasRight then
            New("TextLabel", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0, 50, 1, 0),
                Text = RowInfo.RightText,
                FontFace = "FontBold",
                TextColor3 = RowInfo.RightColor or (if RowInfo.Active == false then "MutedColor" else "AccentColor"),
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 16,
                Parent = RowBtn,
            })
        end

        if RowInfo.OnClick then
            RowBtn.Activated:Connect(RowInfo.OnClick)
        end
        SyncHeights()
    end

    function Card:SetEmpty(Text: string?)
        CurrentRowCount = 1
        IconCol.Visible = false
        DataCol.Position = UDim2.fromOffset(0, 0)
        DataCol.Size = UDim2.fromScale(1, 1)
        New("TextLabel", {
            Size = UDim2.new(1, 0, 0, RowH),
            Text = Text or Config.EmptyText or "None",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = 15,
            Parent = DataList,
        })
        SyncHeights()
    end

    function Card:SetRows(Rows: { any })
        Card:ClearRows()
        if not Rows or #Rows == 0 then
            Card:SetEmpty()
            return
        end
        IconCol.Visible = true
        DataCol.Position = UDim2.fromOffset(IconColW + 3, 0)
        DataCol.Size = UDim2.new(1, -(IconColW + 3), 1, 0)
        for _, R in Rows do
            Card:AddRow(R)
        end
        SyncHeights()
    end

    function Card:SetTitle(Title: string) HeaderTitle.Text = tostring(Title) end
    function Card:SetCollapsed(State: boolean)
        Card.Collapsed = State == true
        if RightBtn then RightBtn:SetIcon(if Card.Collapsed then "chevron-down" else "x") end
        SyncHeights()
    end
    function Card:SetVisible(Visible: boolean) Root.Visible = Visible == true end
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

    SyncHeights()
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

--// 2. Top-Left Segmented Watermark Pill Bar \\--
function Library:CreateWatermark(Config: { Text: string?, Icon: string?, ShowFPS: boolean?, ShowPing: boolean?, ShowTime: boolean?, Position: UDim2?, Visible: boolean? }?)
    Screen.Init()
    local Cfg = Config or {}
    local Cleanup = Maid.new()

    local Root = New("Frame", {
        Name = "PlutoWatermark",
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.fromOffset(14, SafeTopInset()),
        Size = UDim2.fromOffset(0, 26),
        Visible = Cfg.Visible ~= false,
        ZIndex = 14,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)
    Create.List(Root, Enum.FillDirection.Horizontal, 4, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local function MakeSegment(IconName: string?, InitialText: string?, Order: number): (Frame, TextLabel?)
        local Seg = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromOffset(0, 26),
            LayoutOrder = Order,
            ZIndex = 15,
            Parent = Root,
        })
        Create.Corner(Seg, 8)
        if Primitives.HasNativeUIShadow then Primitives.Shadow(Seg, 14, 0.48) end
        Theme.RegisterUIBlur(Seg)
        Create.Padding(Seg, 0, 10, 0, 10)
        Create.List(Seg, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

        if IconName then
            Icons.Create(IconName, {
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = if Order == 0 then "AccentColor" else "MutedColor",
                LayoutOrder = 0,
                ZIndex = 16,
                Parent = Seg,
            })
        end
        local Lbl: TextLabel? = nil
        if InitialText ~= nil then
            -- AutomaticSize.XY with Size (0,0) prevents 0px collapse on Mobile & PC!
            Lbl = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.XY,
                Size = UDim2.fromOffset(0, 0),
                Text = InitialText,
                FontFace = "FontSemi",
                TextColor3 = "FontColor",
                TextSize = 11,
                TextWrapped = false,
                LayoutOrder = 1,
                ZIndex = 16,
                Parent = Seg,
            })
        end
        return Seg, Lbl
    end

    local LogoSeg = MakeSegment(Cfg.Icon or "orbit", nil, 0)
    local _, NameLbl = MakeSegment("user", Cfg.Text or "Pluto", 1)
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

--// 3. Centered Target HUD \\--
function Library:CreateTargetHUD(Config: { Name: string?, Health: number?, MaxHealth: number?, Armor: number?, Avatar: string?, Effects: { string }?, Position: UDim2?, Visible: boolean? }?)
    Screen.Init()
    local Cfg = Config or {}
    local Cleanup = Maid.new()

    local HasEffects = typeof(Cfg.Effects) == "table" and #Cfg.Effects > 0
    local RootH = if HasEffects then 66 else 46
    local RootW = if Library.IsMobile then 184 else 204

    local Root = New("Frame", {
        Name = "PlutoTargetHUD",
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.fromScale(0.5, 0.58),
        Size = UDim2.fromOffset(RootW, RootH),
        Visible = Cfg.Visible ~= false,
        ZIndex = 14,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)

    local Pill = New("Frame", {
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, 40),
        ZIndex = 15,
        Parent = Root,
    })
    Create.Corner(Pill, 10)
    Primitives.Shadow(Pill, 22, 0.45)
    Theme.RegisterUIBlur(Pill)
    Create.Padding(Pill, 0, 10, 0, 8)

    local Avatar = Icons.Create(
        Cfg.Avatar or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", Services.LocalPlayer.UserId),
        {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(26, 26),
            ImageColor3 = Color3.new(1, 1, 1),
            ZIndex = 16,
            Parent = Pill,
        }
    )
    Create.Corner(Avatar, "full")

    local NameLbl = New("TextLabel", {
        Position = UDim2.fromOffset(34, 0),
        Size = UDim2.new(1, -104, 1, 0),
        Text = Cfg.Name or Services.LocalPlayer.DisplayName,
        FontFace = "FontSemi",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 16,
        Parent = Pill,
    })

    local InitHpText = string.format("%dhp", math.floor(Cfg.Health or 100))
    if Cfg.Armor and Cfg.Armor > 0 then
        InitHpText = InitHpText .. string.format(' <font color="#F2B84A">%dap</font>', math.floor(Cfg.Armor))
    end
    local StatsLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.new(0, 70, 1, 0),
        Text = InitHpText,
        FontFace = "FontBold",
        TextColor3 = "AccentColor",
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 16,
        Parent = Pill,
    })

    -- Health Bar
    local BarTrack = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 44),
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = 0.15,
        Size = UDim2.new(0.88, 0, 0, 6),
        ClipsDescendants = true,
        ZIndex = 15,
        Parent = Root,
    })
    Create.Corner(BarTrack, "full")
    local BarFill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(math.clamp((Cfg.Health or 100) / math.max(1, Cfg.MaxHealth or 100), 0, 1), 1),
        ZIndex = 16,
        Parent = BarTrack,
    })
    Create.Corner(BarFill, "full")

    -- Mini Effects Row
    local EffectsRow = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 54),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Visible = HasEffects,
        ZIndex = 15,
        Parent = Root,
    })
    Create.List(EffectsRow, Enum.FillDirection.Horizontal, 4, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })

    local function SetEffects(IconsList: { string }?)
        for _, C in EffectsRow:GetChildren() do if C:IsA("GuiObject") then C:Destroy() end end
        local Count = if typeof(IconsList) == "table" then #IconsList else 0
        EffectsRow.Visible = Count > 0
        Root.Size = UDim2.fromOffset(RootW, if Count > 0 then 74 else 52)
        for _, IconName in (IconsList or {}) do
            local Slot = New("Frame", {
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = "PanelTransparency",
                Size = UDim2.fromOffset(20, 20),
                ZIndex = 16,
                Parent = EffectsRow,
            })
            Create.Corner(Slot, 5)
            Icons.Create(IconName, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(11, 11),
                ImageColor3 = "AccentColor",
                ZIndex = 17,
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
            Animator.Tween(BarFill, { Size = UDim2.fromScale(math.clamp(Hp / MaxHp, 0, 1), 1) }, "Bounce")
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

--// 4. Bottom-Left Live Speed (BPS) & Coords HUD \\--
function Library:CreateMotionHUD(Config: { Position: UDim2?, Visible: boolean? }?)
    Screen.Init()
    local Cfg = Config or {}
    local Cleanup = Maid.new()

    local Root = New("Frame", {
        Name = "PlutoMotionHUD",
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = Cfg.Position or UDim2.new(0, 14, 1, -18),
        Size = UDim2.fromOffset(176, 52),
        Visible = Cfg.Visible ~= false,
        ZIndex = 14,
        Parent = Library.Layers.Floats,
    })
    Screen.AddScale(Root)
    Create.List(Root, Enum.FillDirection.Vertical, 4)

    local function MakePill(IconName: string, InitText: string, Order: number): (Frame, TextLabel)
        local Pill = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromOffset(0, 24),
            LayoutOrder = Order,
            ZIndex = 15,
            Parent = Root,
        })
        Create.Corner(Pill, 8)
        if Primitives.HasNativeUIShadow then Primitives.Shadow(Pill, 14, 0.46) end
        Theme.RegisterUIBlur(Pill)
        Create.Padding(Pill, 0, 10, 0, 9)
        Create.List(Pill, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

        Icons.Create(IconName, { Size = UDim2.fromOffset(12, 12), ImageColor3 = "AccentColor", LayoutOrder = 0, ZIndex = 16, Parent = Pill })
        local Lbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = InitText,
            FontFace = "FontSemi",
            TextColor3 = "FontColor",
            TextSize = 11,
            TextWrapped = false,
            LayoutOrder = 1,
            ZIndex = 16,
            Parent = Pill,
        })
        return Pill, Lbl
    end

    local SpeedPill, SpeedLbl = MakePill("gauge", "0.00 BPS", 0)
    local _, CoordLbl = MakePill("map-pin", "X:0  Y:0  Z:0", 1)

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
                SpeedLbl.Text = string.format("%.2f BPS", Speed)
            end
            CoordLbl.Text = string.format("X:%d  Y:%d  Z:%d", math.floor(Pos.X), math.floor(Pos.Y), math.floor(Pos.Z))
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

--// 5. Bottom-Center Alert Pills \\--
local AlertHost: Frame? = nil
function Library:Alert(Config: string | { Text: string, Icon: string?, Type: ("Info" | "Error" | "Success")?, Duration: number? })
    Screen.Init()
    if not AlertHost or not AlertHost.Parent then
        AlertHost = New("Frame", {
            Name = "PlutoAlertHost",
            AnchorPoint = Vector2.new(0.5, 1),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 1, -24),
            Size = UDim2.new(0.92, 0, 0, 0),
            ZIndex = 25,
            Parent = Library.Layers.Notify,
        })
        Screen.AddScale(AlertHost :: Frame)
        Create.List(AlertHost :: Frame, Enum.FillDirection.Vertical, 6, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
    end

    local Cfg = if typeof(Config) == "string" then { Text = Config } else Config
    local Kind = Cfg.Type or "Info"
    local IsErr = Kind == "Error"
    local IsOk = Kind == "Success"

    local Pill = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = if IsErr then Color3.fromRGB(44, 18, 24) else "PanelColor",
        BackgroundTransparency = 0.06,
        Size = UDim2.fromOffset(0, 30),
        ZIndex = 26,
        Parent = AlertHost,
    })
    Create.Corner(Pill, 9)
    if Primitives.HasNativeUIShadow then Primitives.Shadow(Pill, 18, 0.42) end
    Theme.RegisterUIBlur(Pill)
    Create.Padding(Pill, 0, 14, 0, 11)
    Create.List(Pill, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local DefaultIcon = if IsErr then "x-circle" elseif IsOk then "check-circle-2" else "bell"
    Icons.Create(Cfg.Icon or DefaultIcon, {
        Size = UDim2.fromOffset(14, 14),
        ImageColor3 = if IsErr then "RedColor" elseif IsOk then "GreenColor" else "AccentColor",
        LayoutOrder = 0,
        ZIndex = 27,
        Parent = Pill,
    })

    New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        Text = tostring(Cfg.Text or ""),
        FontFace = "FontMedium",
        TextColor3 = if IsErr then "RedColor" else "FontColor",
        TextSize = 12,
        TextWrapped = false,
        LayoutOrder = 1,
        ZIndex = 27,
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
