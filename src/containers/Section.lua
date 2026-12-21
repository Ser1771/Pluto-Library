--[[
    containers/Section
    Lightweight collapsible section container for Groupboxes & ModuleCards
    (clean alternative to nested groupboxes):
      - Supports Title, Description, Icon, Collapsible (default true), Collapsed
      - Full BaseContainer element builder API (:AddToggle, :AddSlider, :AddDropdown, etc.)
      - Bouncy chevron animation & automatic parent Groupbox height sync
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Icons = require("render/Icons")
local Animator = require("anim/Animator")
local Maid = require("core/Maid")

local New = Create.New

local Section = {}
Section.ContainerMeta = nil -- assigned by containers/BaseContainer

function Section.Create(ParentContainer: any, ...: any)
    local First, Second = select(1, ...), select(2, ...)
    local Config: { [string]: any }
    if typeof(First) == "table" then
        Config = First
    else
        Config = {
            Title = tostring(First or "Section"),
            Icon = Second,
        }
    end

    local Title = Config.Title or Config.Name or "Section"
    local Description = Config.Description or Config.Desc
    local Icon = Config.Icon or Config.IconName
    local Collapsible = Config.Collapsible ~= false
    local Collapsed = Config.Collapsed == true
    local Visible = Config.Visible ~= false

    local Cleanup = Maid.new()

    local Wrapper = New("Frame", {
        Name = "Section_" .. tostring(Title),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "BackgroundColor",
        BackgroundTransparency = 0.48,
        Size = UDim2.fromScale(1, 0),
        Visible = Visible,
        ZIndex = (ParentContainer.Container.ZIndex or 1) + 1,
        Parent = ParentContainer.Container,
    })
    Create.Corner(Wrapper, 8)
    Create.Padding(Wrapper, 8, 10, 8, 10)
    Create.List(Wrapper, Enum.FillDirection.Vertical, 6)

    -- Clickable Header
    local HeaderBtn = New("TextButton", {
        Name = "Header",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Text = "",
        AutoButtonColor = false,
        Active = Collapsible,
        LayoutOrder = 0,
        ZIndex = Wrapper.ZIndex + 1,
        Parent = Wrapper,
    })
    Create.List(HeaderBtn, Enum.FillDirection.Horizontal, 7, { VerticalAlignment = Enum.VerticalAlignment.Center })

    if Icon then
        Icons.Create(Icon, {
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "AccentColor",
            LayoutOrder = 0,
            ZIndex = HeaderBtn.ZIndex + 1,
            Parent = HeaderBtn,
        })
    end

    local TextCol = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 1,
        ZIndex = HeaderBtn.ZIndex + 1,
        Parent = HeaderBtn,
    })
    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TextCol })
    Create.List(TextCol, Enum.FillDirection.Vertical, 1)

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Title,
        FontFace = "FontBold",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = TextCol.ZIndex + 1,
        Parent = TextCol,
    })

    local DescLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
        Text = Description or "",
        FontFace = "FontRegular",
        TextColor3 = "MutedColor",
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = typeof(Description) == "string" and Description ~= "",
        LayoutOrder = 1,
        ZIndex = TextCol.ZIndex + 1,
        Parent = TextCol,
    })

    local Chevron: ImageLabel? = nil
    if Collapsible then
        Chevron = Icons.Create("chevron-down", {
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "MutedColor",
            Rotation = if Collapsed then -90 else 0,
            LayoutOrder = 2,
            ZIndex = HeaderBtn.ZIndex + 1,
            Parent = HeaderBtn,
        })
    end

    -- Subtle tapered divider under header
    local Rule = New("Frame", {
        BackgroundColor3 = "AccentColor",
        BackgroundTransparency = 0.72,
        Size = UDim2.new(1, 0, 0, 1),
        Visible = not Collapsed,
        LayoutOrder = 1,
        ZIndex = Wrapper.ZIndex + 1,
        Parent = Wrapper,
    })
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.65, 0.45),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = Rule,
    })

    -- Section Body
    local Body = New("Frame", {
        Name = "Body",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = not Collapsed,
        LayoutOrder = 2,
        ZIndex = Wrapper.ZIndex + 1,
        Parent = Wrapper,
    })
    Create.Padding(Body, 2, 0, 2, 0)
    local BodyList = Create.List(Body, Enum.FillDirection.Vertical, 7)

    local Obj = {
        Type = "Section",
        Name = Title,
        Text = Title,
        Description = Description,
        Tab = ParentContainer.Tab,
        Parent = ParentContainer,
        Holder = Wrapper,
        Container = Body,
        TextLabel = TitleLabel,
        Collapsible = Collapsible,
        Collapsed = Collapsed,
        Visible = Visible,
        Elements = {},
        DependencyBoxes = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    function Obj:Resize()
        if Obj.Destroyed then return end
        if ParentContainer.Resize then
            ParentContainer:Resize()
        end
    end

    function Obj:SetCollapsed(State: boolean)
        if not Obj.Collapsible then return end
        Obj.Collapsed = State == true
        Rule.Visible = not Obj.Collapsed
        Body.Visible = not Obj.Collapsed
        if Chevron then
            Animator.Tween(Chevron, { Rotation = if Obj.Collapsed then -90 else 0 }, "Bounce")
        end
        task.defer(function() Obj:Resize() end)
    end

    function Obj:ToggleCollapsed()
        Obj:SetCollapsed(not Obj.Collapsed)
    end

    function Obj:SetTitle(NewTitle: string)
        Obj.Name = tostring(NewTitle)
        Obj.Text = Obj.Name
        TitleLabel.Text = Obj.Name
    end

    function Obj:SetDescription(NewDesc: string?)
        Obj.Description = NewDesc
        DescLabel.Text = NewDesc or ""
        DescLabel.Visible = typeof(NewDesc) == "string" and NewDesc ~= ""
        task.defer(function() Obj:Resize() end)
    end

    function Obj:SetVisible(V: boolean)
        Obj.Visible = V == true
        Wrapper.Visible = Obj.Visible
        task.defer(function() Obj:Resize() end)
    end

    function Obj:Destroy()
        if Obj.Destroyed then return end
        Obj.Destroyed = true
        Cleanup:Clean()
        Wrapper:Destroy()
        local i = table.find(ParentContainer.Elements, Obj)
        if i then table.remove(ParentContainer.Elements, i) end
        if ParentContainer.Resize then ParentContainer:Resize() end
    end

    if Collapsible then
        Cleanup:Give(HeaderBtn.MouseButton1Click:Connect(function()
            Obj:ToggleCollapsed()
        end))
    end

    Cleanup:Give(BodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Obj:Resize()
    end))

    if Section.ContainerMeta then
        setmetatable(Obj, Section.ContainerMeta)
    end

    table.insert(ParentContainer.Elements, Obj)
    task.defer(function() Obj:Resize() end)

    local _ = Library
    return Obj
end

return Section
