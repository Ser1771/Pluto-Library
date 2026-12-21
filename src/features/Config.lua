--[[
    features/Config
    Built-in configuration serialization & reset utilities:
      - Library:ExportConfig()        -> Lua table of all Toggles & Options
      - Library:ImportConfig(data)    -> Applies saved values cleanly
      - Library:ExportJSON()          -> JSON string via HttpService
      - Library:ImportJSON(jsonStr)   -> Parses & imports JSON string
      - Library:ResetAll()            -> Resets every element to its Default
]]

local Library = require("core/Context")
local Services = require("core/Services")

local Config = {}

local HttpService = Services.HttpService

function Library:ExportConfig(): { [string]: any }
    local Data = {
        Toggles = {},
        Options = {},
    }

    for Idx, Toggle in Library.Toggles do
        if typeof(Idx) == "string" and not Toggle.Destroyed then
            Data.Toggles[Idx] = Toggle.Value == true
        end
    end

    for Idx, Opt in Library.Options do
        if typeof(Idx) ~= "string" or Opt.Destroyed then
            continue
        end
        local Type = Opt.Type
        if Type == "Slider" or Type == "Input" or Type == "Segmented" then
            Data.Options[Idx] = { Type = Type, Value = Opt.Value }
        elseif Type == "Dropdown" or Type == "List" then
            if Opt.Multi then
                local List = {}
                for K, Active in (Opt.Value or {}) do
                    if Active then table.insert(List, K) end
                end
                Data.Options[Idx] = { Type = Type, Multi = true, Value = List }
            else
                Data.Options[Idx] = { Type = Type, Multi = false, Value = Opt.Value }
            end
        elseif Type == "ColorPicker" then
            Data.Options[Idx] = {
                Type = Type,
                Hex = Opt.Value:ToHex(),
                Transparency = Opt.Transparency or 0,
            }
        elseif Type == "KeyPicker" then
            Data.Options[Idx] = {
                Type = Type,
                Key = Opt.Value,
                Mode = Opt.Mode,
                Modifiers = table.clone(Opt.Modifiers or {}),
            }
        end
    end

    return Data
end

function Library:ImportConfig(Data: { [string]: any })
    if typeof(Data) ~= "table" then
        return false
    end

    if typeof(Data.Toggles) == "table" then
        for Idx, Value in Data.Toggles do
            local Toggle = Library.Toggles[Idx]
            if Toggle and not Toggle.Destroyed and Toggle.SetValue then
                Toggle:SetValue(Value == true)
            end
        end
    end

    if typeof(Data.Options) == "table" then
        for Idx, Entry in Data.Options do
            local Opt = Library.Options[Idx]
            if not Opt or Opt.Destroyed or typeof(Entry) ~= "table" then
                continue
            end
            local Type = Opt.Type
            if Type == "Slider" or Type == "Input" or Type == "Segmented" then
                Opt:SetValue(Entry.Value)
            elseif Type == "Dropdown" or Type == "List" then
                Opt:SetValue(Entry.Value)
            elseif Type == "ColorPicker" and typeof(Entry.Hex) == "string" then
                local Ok, Col = pcall(Color3.fromHex, Entry.Hex)
                if Ok and typeof(Col) == "Color3" then
                    Opt:SetValueRGB(Col, Entry.Transparency)
                end
            elseif Type == "KeyPicker" then
                Opt:SetValue({ Entry.Key, Entry.Mode, Entry.Modifiers })
            end
        end
    end

    return true
end

function Library:ExportJSON(): string
    return HttpService:JSONEncode(Library:ExportConfig())
end

function Library:ImportJSON(JsonStr: string): boolean
    local Ok, Decoded = pcall(function()
        return HttpService:JSONDecode(JsonStr)
    end)
    if not Ok or typeof(Decoded) ~= "table" then
        return false
    end
    return Library:ImportConfig(Decoded)
end

function Library:ResetAll()
    for _, Toggle in Library.Toggles do
        if not Toggle.Destroyed and Toggle.SetValue then
            Toggle:SetValue(Toggle.Default == true)
        end
    end
    for _, Opt in Library.Options do
        if Opt.Destroyed or not Opt.SetValue then
            continue
        end
        if Opt.Type == "Slider" or Opt.Type == "Input" or Opt.Type == "Segmented" then
            Opt:SetValue(Opt.Default)
        elseif Opt.Type == "Dropdown" or Opt.Type == "List" then
            Opt:SetValue(Opt.Default)
        elseif Opt.Type == "ColorPicker" and typeof(Opt.Default) == "Color3" then
            Opt:SetValueRGB(Opt.Default, 0)
        elseif Opt.Type == "KeyPicker" then
            Opt:SetValue({ Opt.Default, Opt.Mode, Opt.DefaultModifiers or {} })
        end
    end
    local _ = Services
end

return Config
