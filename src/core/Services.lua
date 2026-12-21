--[[
    core/Services
    Cloned service references and executor-environment shims.
    Every other module pulls services from here so cloneref is applied once.
]]

local cloneref = (cloneref or clonereference or function(Instance)
    return Instance
end)

local function Service(Name: string): any
    return cloneref(game:GetService(Name))
end

local Services = {
    Players = Service("Players"),
    RunService = Service("RunService"),
    UserInputService = Service("UserInputService"),
    TweenService = Service("TweenService"),
    TextService = Service("TextService"),
    CoreGui = Service("CoreGui"),
    GuiService = Service("GuiService"),
    Lighting = Service("Lighting"),
    SoundService = Service("SoundService"),
    Teams = Service("Teams"),
    Stats = Service("Stats"),
    HttpService = Service("HttpService"),
    Workspace = Service("Workspace"),
}

Services.LocalPlayer = Services.Players.LocalPlayer or Services.Players.PlayerAdded:Wait()

Services.gethui = gethui or function()
    return Services.CoreGui
end
Services.protectgui = protectgui or (syn and syn.protect_gui) or function() end
Services.setclipboard = setclipboard or toclipboard
Services.getclipboard = getclipboard
Services.getgenv = getgenv or function()
    return shared
end

Services.IsStudio = Services.RunService:IsStudio()

do
    local IsMobile = false
    if Services.IsStudio then
        IsMobile = Services.UserInputService.TouchEnabled and not Services.UserInputService.MouseEnabled
    else
        pcall(function()
            local Platform = Services.UserInputService:GetPlatform()
            IsMobile = Platform == Enum.Platform.Android or Platform == Enum.Platform.IOS
        end)
    end
    Services.IsMobile = IsMobile
end

return Services
