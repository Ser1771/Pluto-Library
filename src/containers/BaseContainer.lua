--[[
    containers/BaseContainer
    Shared metatable attached to Groupboxes, Tabbox sub-tabs, DependencyBoxes,
    Settings popovers, Dialogs and Loading sidebars. Single source of truth
    for every element builder method.
]]

local Toggle = require("elements/Toggle")
local Button = require("elements/Button")
local Slider = require("elements/Slider")
local Input = require("elements/Input")
local Dropdown = require("elements/Dropdown")
local Label = require("elements/Label")
local Media = require("elements/Media")
local ProgressBar = require("elements/ProgressBar")
local Segmented = require("elements/Segmented")
local List = require("elements/List")
local DependencyBox = require("containers/DependencyBox")
local Groupbox = require("containers/Groupbox")
local Tabbox = require("containers/Tabbox")
local ModuleCard = require("containers/ModuleCard")
local Section = require("containers/Section")
local Settings = require("elements/Settings")
local Dialog = require("overlay/Dialog")
local Loading = require("overlay/Loading")

local Methods = {}

function Methods:AddToggle(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Toggle.Create(self, Idx, Info)
end

function Methods:AddCheckbox(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Toggle.CreateCheckbox(self, Idx, Info)
end

function Methods:AddButton(...: any)
    if self.Destroyed then return nil end
    return Button.Create(self, ...)
end

function Methods:AddHoldButton(Info: { [string]: any }?)
    if self.Destroyed then return nil end
    local Params = if typeof(Info) == "table" then table.clone(Info) else { Text = tostring(Info or "Hold") }
    if Params.HoldTime == nil then
        Params.HoldTime = tonumber(Params.HoldDuration) or 1.2
    end
    return Button.Create(self, Params)
end

function Methods:AddSlider(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Slider.Create(self, Idx, Info)
end

function Methods:AddInput(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Input.Create(self, Idx, Info)
end

function Methods:AddDropdown(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Dropdown.Create(self, Idx, Info)
end

function Methods:AddLabel(...: any)
    if self.Destroyed then return nil end
    return Label.Create(self, ...)
end

function Methods:AddParagraph(...: any)
    if self.Destroyed then return nil end
    return Label.CreateParagraph(self, ...)
end

function Methods:AddDivider(...: any)
    if self.Destroyed then return nil end
    return Label.CreateDivider(self, ...)
end

function Methods:AddViewport(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Media.CreateViewport(self, Idx, Info)
end

function Methods:AddImage(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Media.CreateImage(self, Idx, Info)
end

function Methods:AddVideo(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Media.CreateVideo(self, Idx, Info)
end

function Methods:AddUIPassthrough(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Media.CreatePassthrough(self, Idx, Info)
end

function Methods:AddProgressBar(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return ProgressBar.Create(self, Idx, Info)
end

function Methods:AddSegmented(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Segmented.Create(self, Idx, Info)
end

function Methods:AddList(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return List.Create(self, Idx, Info)
end

-- Allow calling :AddKeyPicker / :AddColorPicker directly on ModuleCards & Groupboxes
function Methods:AddKeyPicker(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    local Params = if typeof(Info) == "table" then table.clone(Info) else {}
    local RowLabel = Label.Create(self, { Text = Params.Text or "Keybind", DoesWrap = false })
    if not RowLabel then return nil end
    if self.IsModule and Params.SyncToggleState then
        local PrevCb = Params.Callback
        Params.SyncToggleState = false
        Params.Callback = function(State)
            if not self.Destroyed and self.SetValue then
                self:SetValue(State)
            end
            if PrevCb then PrevCb(State) end
        end
    end
    return RowLabel:AddKeyPicker(Idx, Params)
end

function Methods:AddColorPicker(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then return nil end
    local Params = if typeof(Info) == "table" then table.clone(Info) else {}
    local RowLabel = Label.Create(self, { Text = Params.Text or "Color", DoesWrap = false })
    if not RowLabel then return nil end
    return RowLabel:AddColorPicker(Idx, Params)
end

function Methods:AddDependencyBox()
    if self.Destroyed then return nil end
    return DependencyBox.CreateInline(self)
end

function Methods:AddDependencyGroupbox()
    if self.Destroyed then return nil end
    return DependencyBox.CreateGroupbox(self)
end

function Methods:AddTabbox(Info: { [string]: any }?)
    if self.Destroyed then return nil end
    return Tabbox.Create(self.Tab, self.Container, Info)
end

function Methods:AddSection(...: any)
    if self.Destroyed then return nil end
    return Section.Create(self, ...)
end

local Meta = { __index = Methods }

-- Wire container metatable to all container types
DependencyBox.ContainerMeta = Meta
Groupbox.ContainerMeta = Meta
Tabbox.ContainerMeta = Meta
ModuleCard.ContainerMeta = Meta
Section.ContainerMeta = Meta
Settings.ContainerMeta = Meta
Dialog.ContainerMeta = Meta
Loading.ContainerMeta = Meta

return {
    Meta = Meta,
    Methods = Methods,
}
