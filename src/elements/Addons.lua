--[[
    elements/Addons
    Shared metatable giving Toggles, Labels, Buttons, Inputs and Dropdowns
    fluent :AddKeyPicker / :AddColorPicker / :AddSettings methods.
]]

local KeyPicker = require("elements/KeyPicker")
local ColorPicker = require("elements/ColorPicker")
local Settings = require("elements/Settings")

local Addons = {}

local Methods = {}

function Methods:AddKeyPicker(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then
        return self
    end
    return KeyPicker.Create(self, Idx, Info)
end

function Methods:AddColorPicker(Idx: any, Info: { [string]: any }?)
    if self.Destroyed then
        return self
    end
    return ColorPicker.Create(self, Idx, Info)
end

function Methods:AddSettings(Info: { [string]: any }?)
    if self.Destroyed then
        return nil
    end
    return Settings.Create(self, Info)
end
Methods.AddSetting = Methods.AddSettings

-- Allow direct Library.Toggles[idx]:AddToggle / :AddSlider / etc. by lazily creating Settings popover
local ForwardedBuilders = {
    "AddToggle",
    "AddCheckbox",
    "AddSlider",
    "AddDropdown",
    "AddInput",
    "AddButton",
    "AddLabel",
    "AddParagraph",
    "AddDivider",
    "AddSegmented",
    "AddList",
    "AddProgressBar",
}
for _, MethodName in ForwardedBuilders do
    Methods[MethodName] = function(self: any, ...: any)
        if self.Destroyed then
            return nil
        end
        local Box = self:AddSettings()
        if Box and Box[MethodName] then
            return Box[MethodName](Box, ...)
        end
        return nil
    end
end

Addons.Meta = { __index = Methods }
Addons.Methods = Methods

function Addons.UpdateAll(Parent: any)
    if not Parent or not Parent.Addons then
        return
    end
    for _, Addon in Parent.Addons do
        if Addon.Update then
            Addon:Update()
        end
    end
end

function Addons.DestroyAll(Parent: any)
    if not Parent or not Parent.Addons then
        return
    end
    for Index = #Parent.Addons, 1, -1 do
        local Addon = Parent.Addons[Index]
        if Addon and Addon.Destroy then
            Addon:Destroy()
        end
    end
    table.clear(Parent.Addons)
end

return Addons
