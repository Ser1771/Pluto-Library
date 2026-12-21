--[[
    containers/Tabbox
    Frosted liquid-glass card with a segmented pill tab header. Each sub-tab
    inherits BaseContainer so it holds any elements.
]]

local Create = require("render/Create")
local Icons = require("render/Icons")
local Primitives = require("render/Primitives")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local Tabbox = {}
Tabbox.ContainerMeta = nil -- assigned by BaseContainer

function Tabbox.Create(ParentTab: any, ParentColumn: GuiObject, Info: { [string]: any }?)
    local Config = Util.Validate(Info, {
        Side = 1,
        Name = nil,
        MaxHeight = nil,
    })
    local Cleanup = Maid.new()

    local Card = Primitives.Glass({
        Name = "Tabbox_" .. tostring(Config.Name or "Tabs"),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.fromScale(1, 0),
        ClipsDescendants = true,
        ZIndex = (ParentColumn.ZIndex or 1) + 1,
        Parent = ParentColumn,
    }, Primitives.Radius.Card)
    Create.List(Card, Enum.FillDirection.Vertical, 0)

    local HeaderBar = New("Frame", {
        Name = "TabHeader",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 38),
        LayoutOrder = 0,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    Create.Padding(HeaderBar, 6, 8, 6, 8)
    Create.List(HeaderBar, Enum.FillDirection.Horizontal, 4, {
        HorizontalFlex = Enum.UIFlexAlignment.Fill,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.6,
        Size = UDim2.new(1, 0, 0, 1),
        LayoutOrder = 1,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })

    local BodyHost = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        LayoutOrder = 2,
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })

    local Box = {
        Type = "Tabbox",
        Name = Config.Name,
        Tab = ParentTab,
        BoxHolder = Card,
        Holder = Card,
        ActiveTab = nil,
        MaxHeight = Config.MaxHeight,
        Tabs = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    function Box:Resize()
        if Box.ActiveTab and Box.ActiveTab.Resize then
            Box.ActiveTab:Resize()
        end
    end

    function Box:SetMaxHeight(H: number?)
        Box.MaxHeight = H
        Box:Resize()
    end

    function Box:UpdateCorners() end

    function Box:AddTab(Name: string?, IconName: any?, MaxHeight: number?)
        local TabName = Name or ("Tab " .. tostring(Util.TableSize(Box.Tabs) + 1))
        local SubCleanup = Maid.new()

        local TabBtn = New("TextButton", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = HeaderBar.ZIndex + 1,
            Parent = HeaderBar,
        })
        Create.Corner(TabBtn, Primitives.Radius.Small)

        local BtnInner = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0, 1),
            ZIndex = TabBtn.ZIndex + 1,
            Parent = TabBtn,
        })
        Create.List(BtnInner, Enum.FillDirection.Horizontal, 6, {
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local BtnIcon: ImageLabel?
        if IconName then
            BtnIcon = Icons.Create(IconName, {
                Size = UDim2.fromOffset(14, 14),
                ImageTransparency = 0.4,
                ZIndex = TabBtn.ZIndex + 1,
                Parent = BtnInner,
            })
        end

        local BtnLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = TabName,
            FontFace = "FontSemi",
            TextSize = 12,
            TextTransparency = 0.4,
            Visible = Name ~= nil and Util.Trim(tostring(Name)) ~= "",
            LayoutOrder = 1,
            ZIndex = TabBtn.ZIndex + 1,
            Parent = BtnInner,
        })

        local EffectiveMax = MaxHeight or Box.MaxHeight
        local Body = New("ScrollingFrame", {
            AutomaticSize = if EffectiveMax then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
            AutomaticCanvasSize = if EffectiveMax then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
            CanvasSize = UDim2.new(),
            ScrollingEnabled = EffectiveMax ~= nil,
            ScrollBarThickness = 0,
            Size = UDim2.new(1, 0, 0, EffectiveMax or 0),
            Visible = false,
            ZIndex = BodyHost.ZIndex + 1,
            Parent = BodyHost,
        })
        Create.Padding(Body, 10, 12, 12, 12)
        Create.List(Body, Enum.FillDirection.Vertical, 8)

        local SubTab = {
            Type = "SubTab",
            Name = TabName,
            Tab = ParentTab,
            Tabbox = Box,
            ButtonHolder = TabBtn,
            Container = Body,
            MaxHeight = MaxHeight,
            Elements = {},
            DependencyBoxes = {},
            Destroyed = false,
            Maid = SubCleanup,
        }

        local Hovered = false
        local function PaintButton()
            local Active = Box.ActiveTab == SubTab
            Animator.Tween(TabBtn, {
                BackgroundTransparency = if Active then 0.25 elseif Hovered then 0.6 else 1,
            }, "Fast")
            Animator.Tween(BtnLabel, {
                TextTransparency = if Active then 0 elseif Hovered then 0.2 else 0.45,
            }, "Fast")
            if BtnIcon then
                Animator.Tween(BtnIcon, {
                    ImageTransparency = if Active then 0 elseif Hovered then 0.2 else 0.45,
                    ImageColor3 = if Active then Theme.Get("AccentColor") else Theme.Get("FontColor"),
                }, "Fast")
            end
        end

        function SubTab:Show()
            if Box.ActiveTab == SubTab then
                return
            end
            local Prev = Box.ActiveTab
            Box.ActiveTab = SubTab
            if Prev then
                Prev:Hide()
            end
            Body.Visible = true
            PaintButton()
            SubTab:Resize()
        end

        function SubTab:Hide()
            Body.Visible = false
            PaintButton()
        end

        function SubTab:Resize()
            local Limit = SubTab.MaxHeight or Box.MaxHeight
            if Limit then
                Body.AutomaticSize = Enum.AutomaticSize.None
                Body.AutomaticCanvasSize = Enum.AutomaticSize.Y
                Body.ScrollingEnabled = true
                Body.ScrollBarThickness = 0
                Body.Size = UDim2.new(1, 0, 0, Limit)
            else
                Body.AutomaticSize = Enum.AutomaticSize.Y
                Body.AutomaticCanvasSize = Enum.AutomaticSize.None
                Body.ScrollingEnabled = false
                Body.ScrollBarThickness = 0
                Body.Size = UDim2.fromScale(1, 0)
            end
        end

        function SubTab:SetMaxHeight(H: number?)
            SubTab.MaxHeight = H
            SubTab:Resize()
        end

        function SubTab:Destroy()
            if SubTab.Destroyed then
                return
            end
            SubTab.Destroyed = true
            for Index = #SubTab.Elements, 1, -1 do
                local E = SubTab.Elements[Index]
                if E and E.Destroy then E:Destroy() end
            end
            SubCleanup:Clean()
            TabBtn:Destroy()
            Body:Destroy()
            Box.Tabs[TabName] = nil
        end

        Input.Track(TabBtn, {
            Hover = function(H)
                Hovered = H
                PaintButton()
            end,
            Click = function()
                SubTab:Show()
            end,
        }, SubCleanup)
        SubCleanup:Give(Theme.OnUpdate(PaintButton))

        if Tabbox.ContainerMeta then
            setmetatable(SubTab, Tabbox.ContainerMeta)
        end

        Box.Tabs[TabName] = SubTab
        if not Box.ActiveTab then
            SubTab:Show()
        else
            PaintButton()
        end

        return SubTab, TabName
    end

    function Box:Destroy()
        if Box.Destroyed then
            return
        end
        Box.Destroyed = true
        for _, Sub in Box.Tabs do
            Sub:Destroy()
        end
        table.clear(Box.Tabs)
        Cleanup:Clean()
        Card:Destroy()
    end

    if ParentTab and ParentTab.Tabboxes then
        if Config.Name then
            ParentTab.Tabboxes[Config.Name] = Box
        else
            table.insert(ParentTab.Tabboxes, Box)
        end
    end

    return Box
end

return Tabbox
