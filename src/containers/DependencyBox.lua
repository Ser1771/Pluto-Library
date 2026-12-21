--[[
    containers/DependencyBox
    Conditional containers whose visibility is driven by Toggle or Dropdown
    values. Supports both inline DependencyBox (inside a Groupbox) and
    standalone DependencyGroupbox (frosted sibling card).
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local DependencyBox = {}
DependencyBox.ContainerMeta = nil -- assigned by BaseContainer

local function EvaluateDependencies(Deps: { { any } }): boolean
    for _, Dep in Deps do
        local Element, Expected = Dep[1], Dep[2]
        if not Element or Element.Disabled then
            return false
        end
        if Element.Type == "Toggle" then
            if Element.Value ~= Expected then
                return false
            end
        elseif Element.Type == "Dropdown" then
            if typeof(Element.Value) == "table" then
                if not Element.Value[Expected] then
                    return false
                end
            else
                if Element.Value ~= Expected then
                    return false
                end
            end
        end
    end
    return true
end

local DeferredUpdate = Util.Debounce(function()
    if Library.Unloaded then
        return
    end
    for _, Box in Library.DependencyBoxes do
        if not Box.Destroyed then
            Box:Update(true)
        end
    end
    if Library.Searching and Library.UpdateSearch then
        Library:UpdateSearch(Library.SearchText)
    end
end)

function Library:UpdateDependencyBoxes(Immediate: boolean?)
    if Immediate then
        if Library.Unloaded then
            return
        end
        for _, Box in Library.DependencyBoxes do
            if not Box.Destroyed then
                Box:Update(true)
            end
        end
        return
    end
    DeferredUpdate()
end

function DependencyBox.CreateInline(Groupbox: any)
    local Cleanup = Maid.new()

    local Container = New("Frame", {
        Name = "DependencyBox",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = false,
        ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
        Parent = Groupbox.Container,
    })
    Create.List(Container, Enum.FillDirection.Vertical, 8)

    local Box = {
        Type = "DependencyBox",
        Parent = Groupbox,
        Holder = Container,
        Container = Container,
        Visible = false,
        Dependencies = {},
        Elements = {},
        DependencyBoxes = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    function Box:Resize()
        if Groupbox.Resize then
            Groupbox:Resize()
        end
    end

    function Box:Update(SkipSearch: boolean?)
        if Box.Destroyed then
            return
        end
        local Show = EvaluateDependencies(Box.Dependencies)
        Box.Visible = Show
        Container.Visible = Show
        if Groupbox.Resize then
            Groupbox:Resize()
        end
        if Show and not SkipSearch and Library.Searching and Library.UpdateSearch then
            Library:UpdateSearch(Library.SearchText)
        end
    end

    function Box:SetupDependencies(Deps: { { any } })
        for _, Dep in Deps do
            assert(typeof(Dep) == "table" and Dep[1] ~= nil and Dep[2] ~= nil, "Invalid dependency entry")
        end
        Box.Dependencies = Deps
        Box:Update()
    end

    function Box:Destroy()
        if Box.Destroyed then
            return
        end
        Box.Destroyed = true
        for Index = #Box.Elements, 1, -1 do
            local E = Box.Elements[Index]
            if E and E.Destroy then E:Destroy() end
        end
        for Index = #Box.DependencyBoxes, 1, -1 do
            local D = Box.DependencyBoxes[Index]
            if D and D.Destroy then D:Destroy() end
        end
        Cleanup:Clean()
        Container:Destroy()

        local GIdx = table.find(Groupbox.DependencyBoxes, Box)
        if GIdx then table.remove(Groupbox.DependencyBoxes, GIdx) end
        local LIdx = table.find(Library.DependencyBoxes, Box)
        if LIdx then table.remove(Library.DependencyBoxes, LIdx) end
    end

    if DependencyBox.ContainerMeta then
        setmetatable(Box, DependencyBox.ContainerMeta)
    end

    table.insert(Groupbox.DependencyBoxes, Box)
    table.insert(Library.DependencyBoxes, Box)
    return Box
end

function DependencyBox.CreateGroupbox(Groupbox: any)
    local Cleanup = Maid.new()
    local ParentSlot = Groupbox.BoxHolder or Groupbox.Container

    local Card = Primitives.Glass({
        Name = "DependencyGroupbox",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "PanelColor",
        BackgroundTransparency = "PanelTransparency",
        Size = UDim2.fromScale(1, 0),
        Visible = false,
        ZIndex = (ParentSlot.ZIndex or 1) + 1,
        Parent = ParentSlot,
    }, Primitives.Radius.Card)

    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = Card.ZIndex + 1,
        Parent = Card,
    })
    Create.Padding(Body, 10, 12, 10, 12)
    Create.List(Body, Enum.FillDirection.Vertical, 8)

    local Box = {
        Type = "DependencyGroupbox",
        Parent = Groupbox,
        Tab = Groupbox.Tab,
        BoxHolder = ParentSlot,
        Holder = Card,
        Container = Body,
        Visible = false,
        Dependencies = {},
        Elements = {},
        DependencyBoxes = {},
        Destroyed = false,
        Maid = Cleanup,
    }

    function Box:Resize() end

    function Box:Update(SkipSearch: boolean?)
        if Box.Destroyed then
            return
        end
        local Show = EvaluateDependencies(Box.Dependencies)
        Box.Visible = Show
        Card.Visible = Show
        if Show and not SkipSearch and Library.Searching and Library.UpdateSearch then
            Library:UpdateSearch(Library.SearchText)
        end
    end

    function Box:SetupDependencies(Deps: { { any } })
        for _, Dep in Deps do
            assert(typeof(Dep) == "table" and Dep[1] ~= nil and Dep[2] ~= nil, "Invalid dependency entry")
        end
        Box.Dependencies = Deps
        Box:Update()
    end

    function Box:Destroy()
        if Box.Destroyed then
            return
        end
        Box.Destroyed = true
        for Index = #Box.Elements, 1, -1 do
            local E = Box.Elements[Index]
            if E and E.Destroy then E:Destroy() end
        end
        for Index = #Box.DependencyBoxes, 1, -1 do
            local D = Box.DependencyBoxes[Index]
            if D and D.Destroy then D:Destroy() end
        end
        Cleanup:Clean()
        Card:Destroy()

        if Groupbox.Tab and Groupbox.Tab.DependencyGroupboxes then
            local TIdx = table.find(Groupbox.Tab.DependencyGroupboxes, Box)
            if TIdx then table.remove(Groupbox.Tab.DependencyGroupboxes, TIdx) end
        end
        local LIdx = table.find(Library.DependencyBoxes, Box)
        if LIdx then table.remove(Library.DependencyBoxes, LIdx) end
    end

    if DependencyBox.ContainerMeta then
        setmetatable(Box, DependencyBox.ContainerMeta)
    end

    if Groupbox.Tab and Groupbox.Tab.DependencyGroupboxes then
        table.insert(Groupbox.Tab.DependencyGroupboxes, Box)
    end
    table.insert(Library.DependencyBoxes, Box)
    return Box
end

return DependencyBox
