--[[
    core/Context
    The shared Library table. It only holds state; behaviour is attached by
    the modules that own it (theme, overlays, window, ...). Keeping state in a
    single place lets modules cooperate without circular requires.
]]

local Services = require("core/Services")

local Library = {
    Name = "Pluto",
    Version = "2.0.0",
    LocalPlayer = Services.LocalPlayer,

    --// Element registries (SaveManager / ThemeManager compatible) \\--
    Toggles = {},
    Options = {},
    Labels = {},
    Buttons = {},
    Modules = {},
    Tabs = {},
    Tooltips = {},

    --// Runtime state \\--
    Windows = {},
    Window = nil,
    KeyPickers = {},
    DependencyBoxes = {},
    Notifications = {},
    Signals = {},
    UnloadSignals = {},
    Scales = {},

    Toggled = false,
    Unloaded = false,
    IsPicking = false,

    --// Search \\--
    Searching = false,
    SearchText = "",

    --// Options \\--
    ToggleKeybind = Enum.KeyCode.RightControl,
    NotifySide = "Right",
    NotifyOnError = false,
    ShowCustomCursor = true,
    ForceCheckbox = false,
    ShowToggleFrameInKeybinds = true,
    UnlockMouseWhileOpen = true,

    DPIScale = 1,
    MinSize = Vector2.new(320, 220),
    CornerRadius = 12,
    GlowEnabled = true,
    HoverOutline = false,

    Animations = {
        Enabled = true,
    },

    IsMobile = Services.IsMobile,

    --// Filled by modules \\--
    Scheme = nil,
    Registry = nil,
    ScreenGui = nil,
    Layers = nil,
    KeybindFrame = nil,
}

return Library
