--[[
    elements/Label
    Text labels (single-line with right-aligned addons or auto-wrapping
    paragraphs) and tapered liquid-glass dividers with edge-fading UIGradients,
    optional frosted caption pill, icon and accent tint.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Util = require("core/Util")
local Maid = require("core/Maid")
local Addons = require("elements/Addons")

local New = Create.New

local Label = {}

function Label.Create(Groupbox: any, ...: any)
    local First, Second = select(1, ...), select(2, ...)
    local Data: { [string]: any } = {}
    if typeof(First) == "table" or typeof(Second) == "table" then
        local Params = if typeof(First) == "table" then First else Second
        Data.Text = Params.Text or ""
        Data.DoesWrap = Params.DoesWrap == true
        Data.Size = Params.Size or 13
        Data.Visible = if typeof(Params.Visible) == "boolean" then Params.Visible else true
        Data.Idx = if typeof(Second) == "table" then First else nil
    else
        Data.Text = First or ""
        Data.DoesWrap = Second == true
        Data.Size = 13
        Data.Visible = true
        Data.Idx = select(3, ...)
    end

    local Cleanup = Maid.new()

    local Holder = New("Frame", {
        Name = "Label",
        AutomaticSize = if Data.DoesWrap then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, if Data.DoesWrap then 0 else 24),
        Visible = Data.Visible,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })

    local TextLabel = New("TextLabel", {
        AutomaticSize = if Data.DoesWrap then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
        Size = if Data.DoesWrap then UDim2.fromScale(1, 0) else UDim2.fromScale(1, 1),
        Text = Data.Text,
        FontFace = "FontRegular",
        TextSize = Data.Size,
        TextTransparency = 0.15,
        TextWrapped = Data.DoesWrap,
        TextXAlignment = if Groupbox.IsKeyTab then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
        ZIndex = Holder.ZIndex + 1,
        Parent = Holder,
    })

    local AddonHost: Frame?
    if not Data.DoesWrap then
        AddonHost = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(0, 22),
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.List(AddonHost :: Frame, Enum.FillDirection.Horizontal, 5, {
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })
    end

    local Obj = {
        Type = "Label",
        Idx = Data.Idx,
        Parent = Groupbox,
        Holder = Holder,
        TextLabel = TextLabel,
        AddonHost = AddonHost,
        Text = Data.Text,
        DoesWrap = Data.DoesWrap,
        Visible = Data.Visible,
        Addons = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    function Obj:SetText(Text: string)
        Obj.Text = tostring(Text)
        TextLabel.Text = Obj.Text
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Holder.Visible = Obj.Visible
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Addons.DestroyAll(Obj)
        Cleanup:Clean()
        Holder:Destroy()

        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
        if Data.Idx ~= nil then Library.Labels[Data.Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    if not Data.DoesWrap then
        setmetatable(Obj, Addons.Meta)
    end

    table.insert(Groupbox.Elements, Obj)
    if Data.Idx ~= nil then
        Library.Labels[Data.Idx] = Obj
    else
        table.insert(Library.Labels, Obj)
    end

    if Groupbox.Resize then Groupbox:Resize() end
    return Obj
end

-- Tapered gradient line: fades softly at the edges so dividers feel like liquid glass.
local function MakeGradientLine(Parent: Instance, ColorKey: string, Mode: "full" | "left" | "right", Order: number, Z: number): Frame
    local Line = New("Frame", {
        BackgroundColor3 = ColorKey,
        BackgroundTransparency = 0,
        Size = UDim2.new(0.5, 0, 0, 1),
        LayoutOrder = Order,
        ZIndex = Z,
        Parent = Parent,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Line })

    local Seq
    if Mode == "left" then
        Seq = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.65, 0.55),
            NumberSequenceKeypoint.new(1, 0.3),
        })
    elseif Mode == "right" then
        Seq = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.3),
            NumberSequenceKeypoint.new(0.35, 0.55),
            NumberSequenceKeypoint.new(1, 1),
        })
    else
        Seq = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.18, 0.45),
            NumberSequenceKeypoint.new(0.5, 0.25),
            NumberSequenceKeypoint.new(0.82, 0.45),
            NumberSequenceKeypoint.new(1, 1),
        })
    end

    New("UIGradient", { Transparency = Seq, Parent = Line })
    return Line
end

function Label.CreateDivider(Groupbox: any, ...: any)
    local First = select(1, ...)
    local Text: string?
    local Icon: any = nil
    local Accent = false
    local MarginTop, MarginBottom = 6, 6

    if typeof(First) == "table" then
        Text = First.Text
        Icon = First.Icon
        Accent = First.Accent == true
        MarginTop = First.MarginTop or First.Margin or 6
        MarginBottom = First.MarginBottom or First.Margin or 6
    elseif typeof(First) == "string" then
        Text = First
    end

    local HasCaption = (typeof(Text) == "string" and Text ~= "") or Icon ~= nil
    local ColorKey = if Accent then "AccentColor" else "FontColor"

    local Holder = New("Frame", {
        Name = "Divider",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, (if HasCaption then 22 else 8) + MarginTop + MarginBottom),
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.Padding(Holder, MarginTop, 0, MarginBottom, 0)

    local Inner = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = Holder.ZIndex,
        Parent = Holder,
    })
    Create.List(Inner, Enum.FillDirection.Horizontal, 8, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    if HasCaption then
        MakeGradientLine(Inner, ColorKey, "left", 0, Holder.ZIndex)

        local Pill = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.55,
            Size = UDim2.fromOffset(0, 20),
            LayoutOrder = 1,
            ZIndex = Holder.ZIndex + 1,
            Parent = Inner,
        })
        Create.Corner(Pill, "full")
        Create.Padding(Pill, 0, 9, 0, 9)
        Create.Stroke(Pill, ColorKey, 0.78, 1)
        Create.List(Pill, Enum.FillDirection.Horizontal, 5, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
        })

        if Icon then
            Icons.Create(Icon, {
                Size = UDim2.fromOffset(11, 11),
                ImageColor3 = if Accent then "AccentColor" else "FontColor",
                ImageTransparency = 0.25,
                ZIndex = Holder.ZIndex + 2,
                Parent = Pill,
            })
        end

        if typeof(Text) == "string" and Text ~= "" then
            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.fromScale(0, 1),
                Text = Util.Spaced(Text),
                FontFace = "FontBold",
                TextColor3 = if Accent then "AccentColor" else "FontColor",
                TextSize = 9,
                TextTransparency = 0.25,
                LayoutOrder = 1,
                ZIndex = Holder.ZIndex + 2,
                Parent = Pill,
            })
        end

        MakeGradientLine(Inner, ColorKey, "right", 2, Holder.ZIndex)
    else
        local Full = MakeGradientLine(Inner, ColorKey, "full", 0, Holder.ZIndex)
        Full.Size = UDim2.new(1, 0, 0, 1)
    end

    local Obj = {
        Type = "Divider",
        Parent = Groupbox,
        Holder = Holder,
        Text = Text,
        Visible = true,
        Destroyed = false,
    }

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Holder.Visible = Obj.Visible
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Holder:Destroy()
        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    table.insert(Groupbox.Elements, Obj)
    if Groupbox.Resize then Groupbox:Resize() end
    return Obj
end

function Label.CreateParagraph(Groupbox: any, ...: any)
    local First, Second = select(1, ...), select(2, ...)
    local Data: { [string]: any } = {}
    if typeof(First) == "table" or typeof(Second) == "table" then
        local Params = if typeof(First) == "table" then First else Second
        Data.Title = Params.Title or Params.Header or "Note"
        Data.Content = Params.Content or Params.Text or Params.Description or ""
        Data.Icon = Params.Icon or Params.IconName
        Data.Collapsible = Params.Collapsible == true
        Data.Collapsed = Params.Collapsed == true
        Data.Visible = if typeof(Params.Visible) == "boolean" then Params.Visible else true
        Data.Idx = if typeof(Second) == "table" then First else Params.Idx
    else
        Data.Title = tostring(First or "Note")
        Data.Content = tostring(Second or "")
        Data.Collapsible = false
        Data.Collapsed = false
        Data.Visible = true
        Data.Idx = select(3, ...)
    end

    local Cleanup = Maid.new()

    local Card = New("Frame", {
        Name = "Paragraph",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = 0.2,
        Size = UDim2.fromScale(1, 0),
        Visible = Data.Visible,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.Corner(Card, Primitives.Radius.Control)
    Create.Stroke(Card, "OutlineColor", 0.35, 1)
    Create.Padding(Card, 8, 10, 8, 10)
    Create.List(Card, Enum.FillDirection.Vertical, 5)

    local HeaderBtn = New("TextButton", {
        Name = "Header",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Text = "",
        AutoButtonColor = false,
        Active = Data.Collapsible,
        LayoutOrder = 0,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    Create.List(HeaderBtn, Enum.FillDirection.Horizontal, 6, {
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    if Data.Icon then
        Icons.Create(Data.Icon, {
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "AccentColor",
            LayoutOrder = 0,
            ZIndex = HeaderBtn.ZIndex + 1,
            Parent = HeaderBtn,
        })
    end

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Data.Title,
        FontFace = "FontSemi",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        ZIndex = HeaderBtn.ZIndex + 1,
        Parent = HeaderBtn,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleLabel })

    local CollapseBtn: any = nil
    if Data.Collapsible then
        CollapseBtn = Primitives.IconButton({
            Icon = "chevron-up",
            Size = 18,
            IconSize = 11,
            Filled = false,
            LayoutOrder = 2,
            ZIndex = HeaderBtn.ZIndex + 2,
            Parent = HeaderBtn,
        })
        Cleanup:Give(CollapseBtn)
    end

    local ContentLabel = New("TextLabel", {
        Name = "Content",
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Data.Content,
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = not (Data.Collapsible and Data.Collapsed),
        LayoutOrder = 1,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })

    local Obj = {
        Type = "Paragraph",
        Idx = Data.Idx,
        Parent = Groupbox,
        Holder = Card,
        TextLabel = TitleLabel,
        ContentLabel = ContentLabel,
        Text = Data.Title,
        Title = Data.Title,
        Content = Data.Content,
        Collapsible = Data.Collapsible,
        Collapsed = Data.Collapsed,
        Visible = Data.Visible,
        Destroyed = false,
        Maid = Cleanup,
    }

    function Obj:SetTitle(NewTitle: string)
        Obj.Title = tostring(NewTitle)
        Obj.Text = Obj.Title
        TitleLabel.Text = Obj.Title
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:SetContent(NewContent: string)
        Obj.Content = tostring(NewContent)
        ContentLabel.Text = Obj.Content
        if Groupbox.Resize then Groupbox:Resize() end
    end
    Obj.SetText = Obj.SetContent

    function Obj:SetCollapsed(State: boolean)
        if not Obj.Collapsible then
            return
        end
        Obj.Collapsed = State == true
        ContentLabel.Visible = not Obj.Collapsed
        if CollapseBtn and CollapseBtn.Icon then
            CollapseBtn.Icon.Rotation = if Obj.Collapsed then 180 else 0
        end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:ToggleCollapsed()
        Obj:SetCollapsed(not Obj.Collapsed)
    end

    function Obj:SetVisible(Visible: boolean)
        Obj.Visible = Visible == true
        Card.Visible = Obj.Visible
        if Groupbox.Resize then Groupbox:Resize() end
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        Card:Destroy()
        local ElemIdx = table.find(Groupbox.Elements, Obj)
        if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
        if Data.Idx ~= nil then Library.Labels[Data.Idx] = nil end
        if Groupbox.Resize then Groupbox:Resize() end
    end

    if Data.Collapsible then
        if Data.Collapsed and CollapseBtn and CollapseBtn.Icon then
            CollapseBtn.Icon.Rotation = 180
        end
        Cleanup:Give(HeaderBtn.MouseButton1Click:Connect(function()
            Obj:ToggleCollapsed()
        end))
        if CollapseBtn and CollapseBtn.Button then
            Cleanup:Give(CollapseBtn.Button.Activated:Connect(function()
                Obj:ToggleCollapsed()
            end))
        end
    end

    if Data.Idx ~= nil then
        Library.Labels[Data.Idx] = Obj
    end
    table.insert(Groupbox.Elements, Obj)
    if Groupbox.Resize then Groupbox:Resize() end
    return Obj
end

return Label
