--[[
    elements/Settings
    Gear icon addon that opens a frosted-glass popover container capable of
    hosting any child elements (toggles, sliders, dropdowns, etc.).
]]

local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Popup = require("overlay/Popup")
local Util = require("core/Util")
local Maid = require("core/Maid")

local New = Create.New

local Settings = {}
Settings.ContainerMeta = nil -- assigned by containers/BaseContainer

function Settings.Create(ParentObj: any, Info: { [string]: any }?)
    if ParentObj.Settings and not ParentObj.Settings.Destroyed then
        return ParentObj.Settings
    end

    local Config = Util.Validate(Info, { Width = 240 })
    local Cleanup = Maid.new()

    local Host: GuiObject = ParentObj.AddonHost or ParentObj.Holder
    local GearBtn = Primitives.IconButton({
        Icon = "ellipsis",
        Size = 22,
        IconSize = 14,
        Filled = false,
        LayoutOrder = 20,
        ZIndex = (Host.ZIndex or 1) + 1,
        Parent = Host,
    })
    Cleanup:Give(GearBtn)

    local Pop = Popup.Create({
        Anchor = GearBtn.Button,
        Size = UDim2.fromOffset(Config.Width or 240, 0),
        Placement = "bottom",
        AutoHeight = true,
        Radius = Primitives.Radius.Card,
        OnToggle = function(Active)
            GearBtn:SetActive(Active)
        end,
    })

    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 2,
        Parent = Pop.Frame,
    })
    Create.Padding(Body, 10, 10, 10, 10)
    Create.List(Body, Enum.FillDirection.Vertical, 8)

    local Handle = {
        Type = "Settings",
        Parent = ParentObj,
        Container = Body,
        Holder = Body,
        Menu = Pop,
        Elements = {},
        DependencyBoxes = {},
        Width = Config.Width or 240,
        Destroyed = false,
        Maid = Cleanup,
    }

    function Handle:Resize()
        if Pop.Active then
            Pop:Reposition()
        end
    end

    function Handle:SetWidth(Width: number?)
        Handle.Width = Width or 240
        Pop:SetSize(UDim2.fromOffset(Handle.Width, 0))
    end

    function Handle:Open()
        if not ParentObj.Disabled then
            Pop:Open()
        end
    end

    function Handle:Close()
        Pop:Close()
    end

    function Handle:Toggle()
        if Pop.Active then
            Handle:Close()
        else
            Handle:Open()
        end
    end

    function Handle:Update()
        local Disabled = ParentObj.Disabled == true
        GearBtn.Button.Active = not Disabled
        if Disabled then
            Handle:Close()
        end
    end

    function Handle:Destroy()
        if Handle.Destroyed then
            return
        end
        Handle.Destroyed = true
        for Index = #Handle.Elements, 1, -1 do
            local Elem = Handle.Elements[Index]
            if Elem and Elem.Destroy then
                Elem:Destroy()
            end
        end
        table.clear(Handle.Elements)
        Cleanup:Clean()
        Pop:Destroy()
        if ParentObj.Settings == Handle then
            ParentObj.Settings = nil
        end
    end

    GearBtn.Button.Activated:Connect(function()
        Handle:Toggle()
    end)

    if Settings.ContainerMeta then
        setmetatable(Handle, Settings.ContainerMeta)
    end

    ParentObj.Addons = ParentObj.Addons or {}
    table.insert(ParentObj.Addons, Handle)
    ParentObj.Settings = Handle

    return Handle
end

return Settings
