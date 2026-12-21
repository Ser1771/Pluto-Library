--[[
    Pluto Library v2.0 — Entrypoint
    Modern cosmic-midnight modular Roblox UI library featuring Grouped Sidebar,
    Breadcrumbs, Horizontal Page Strip, 3-Column Expandable Masonry Modules,
    Nested Groupboxes, Icon Grid Dropdowns, Top-Slide Blurred Loading Card,
    Native UIBlur, Split-Column HUD Suite, DraggableLabel HUD, and full
    Obsidian / ThemeManager / SaveManager compatibility.
]]

-- Core
local Services = require("core/Services")
local Library = require("core/Context")
local Util = require("core/Util")

-- Theme & Animation
local Theme = require("theme/Theme")
require("anim/Animator")

-- Rendering & Overlays
local Screen = require("render/Screen")
require("render/Create")
require("render/Icons")
require("render/Primitives")
local Popup = require("overlay/Popup")
local Tooltip = require("overlay/Tooltip")
local Cursor = require("overlay/Cursor")
local Notify = require("overlay/Notify")
require("overlay/Dialog")
require("overlay/Loading")

-- Elements & Containers
require("elements/Addons")
require("containers/BaseContainer")

-- Window & Features
require("window/Drag")
require("window/Tab")
require("window/Window")
require("features/Search")
require("features/HUD")
local KeybindList = require("features/KeybindList")
require("features/PlutoLoading")
require("features/DraggableLabel")
require("features/SettingsTab")
require("features/Floats")
require("features/MobileToggle")
require("features/Config")
require("features/Presets")

-- Initialize ScreenGui & Split-Column Keybinds HUD
Screen.Init()
KeybindList.Init()

--// Global Library lifecycle helpers \\--
function Library:GiveSignal(Connection: RBXScriptConnection)
    if typeof(Connection) == "RBXScriptConnection" then
        table.insert(Library.Signals, Connection)
    end
    return Connection
end

function Library:OnUnload(Callback: () -> ())
    if typeof(Callback) == "function" then
        table.insert(Library.UnloadSignals, Callback)
    end
end

function Library:SafeCallback(Callback: any, ...: any)
    return Util.SafeCall(Callback, ...)
end

function Library:SetBackgroundImage(Image: any, Transparency: number?)
    Library.Scheme.BackgroundImage = Image or ""
    if Library.Window and Library.Window.SetBackgroundImage then
        Library.Window:SetBackgroundImage(Image, Transparency)
    end
end

function Library:Unload()
    if Library.Unloaded then
        return
    end
    Library.Unloaded = true

    Cursor.SetEnabled(false)
    Popup.CloseAll()
    Tooltip.Hide()
    Notify.ClearAll()

    for Index = #Library.Signals, 1, -1 do
        local Conn = table.remove(Library.Signals, Index)
        if Conn and Conn.Connected then
            Conn:Disconnect()
        end
    end

    for Index = 1, #Library.UnloadSignals do
        local Cb = Library.UnloadSignals[Index]
        if Cb then
            Util.SafeCall(Cb)
        end
    end
    table.clear(Library.UnloadSignals)

    if Library.ActiveLoading and not Library.ActiveLoading.Destroyed then
        Library.ActiveLoading:Destroy()
    end
    if Library.ActiveDialog and not Library.ActiveDialog.Destroyed then
        Library.ActiveDialog:Dismiss()
    end
    if Library.KeybindMenu then
        Library.KeybindMenu:Destroy()
    end
    Theme.DestroyBlur()

    for _, Win in Library.Windows do
        if Win.Maid then
            Win.Maid:Clean()
        end
    end
    if Library.ScreenGui then
        Library.ScreenGui:Destroy()
    end

    table.clear(Library.Registry)
    table.clear(Library.Toggles)
    table.clear(Library.Options)
    table.clear(Library.Labels)
    table.clear(Library.Buttons)
    table.clear(Library.Modules)
    table.clear(Library.Tabs)
    table.clear(Library.KeyPickers)
    table.clear(Library.DependencyBoxes)
    table.clear(Library.Windows)

    Library.ScreenGui = nil
    Library.Window = nil
    Library.Toggle = function() end

    Services.getgenv().Library = nil
end

Services.getgenv().Library = Library
return Library
