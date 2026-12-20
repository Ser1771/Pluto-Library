-- Pluto Library Showcase Example
-- Replace the repo URL below with your own GitHub repository once uploaded.

local repo = "https://raw.githubusercontent.com/Ser1771/Pluto-Library/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

--// Create Window \\--
local Window = Library:CreateWindow({
    Title = "Pluto",
    Size = UDim2.fromOffset(920, 610),
    Center = true,
    AutoShow = true,
    Resizable = true,
    CornerRadius = 12,
    NotifySide = "Right",
    ToggleKeybind = Enum.KeyCode.RightControl,
    Blur = true,
    BlurStrength = "Heavy",
    BlurIntensity = 75,
    PageStyle = "Default", -- "Default" | "IconOnly" | "TextOnly"
    Loading = {
        Enabled = true,
        Title = "Pluto",
        Subtitle = "Initializing Pluto Library...",
        Logo = "", -- Set rbxassetid://..., asset ID, or Lucide icon name (Logo / Icon / Image all supported)
        Blur = true,
        BlurStrength = "Heavy",
        Duration = 1.6,
        Steps = {
            "Loading assets...",
            "Preparing modules...",
            "Applying theme...",
            "Ready!",
        },
    },
    Profile = {
        Enabled = true,
        Name = Library.LocalPlayer.DisplayName,
        Subtitle = "UID: 12",
        Badge = "Beta",
    },
})

--// Sidebar Navigation (Grouped Sections) \\--
-- Core Section
local ModulesTab = Window:AddTab({
    Name = "Modules",
    Icon = "layout-grid",
    Section = "Core",
    Badge = 108,
    SubTabs = true,
})
local AutoShopTab = Window:AddTab({ Name = "AutoShop", Icon = "shopping-cart", Section = "Core" })
local ScriptsTab = Window:AddTab({ Name = "Scripts", Icon = "file-code", Section = "Core" })
local FarmingTab = Window:AddTab({ Name = "Farming", Icon = "pickaxe", Section = "Core" })

-- World Section
local HelpersTab = Window:AddTab({ Name = "Helpers", Icon = "bot", Section = "World" })
local FriendsTab = Window:AddTab({ Name = "Friends", Icon = "users", Section = "World" })
local WaypointsTab = Window:AddTab({ Name = "Waypoints", Icon = "map-pin", Section = "World" })
local StaffTab = Window:AddTab({ Name = "Staff", Icon = "shield", Section = "World" })

-- Data Section
local ProfilesTab = Window:AddTab({ Name = "Profiles", Icon = "user", Section = "Data" })
local ConfigsTab = Window:AddTab({ Name = "Configs", Icon = "folder", Section = "Data" })

-- System Section
local ThemesTab = Window:AddTab({ Name = "Themes", Icon = "palette", Section = "System" })
local SettingsTab = Window:AddTab({ Name = "Settings", Icon = "settings", Section = "System" })

--// Page Strip inside Modules Tab (AddPage — horizontally scrollable with Default / IconOnly / TextOnly variants) \\--
local CombatCat = ModulesTab:AddPage({ Name = "Combat", Icon = "skull", ModuleCount = 26 })
local MovementCat = ModulesTab:AddPage({ Name = "Movement", Icon = "rocket", ModuleCount = 24 })
local PlayerCat = ModulesTab:AddPage({ Name = "Player", Icon = "user", ModuleCount = 16 })
local RenderCat = ModulesTab:AddPage({ Name = "Render", Icon = "camera", ModuleCount = 20 })
local MiscCat = ModulesTab:AddPage({ Name = "Misc", Icon = "box", ModuleCount = 22 })

--// Combat Category: 3-Column Expandable Module Grid \\--
-- Column 1
local EntityFilter = CombatCat:AddModule("EntityFilter", {
    Name = "EntityFilter",
    Description = "Detects and filters out artificial NPCs from targeting checks.",
    Default = true,
    Column = 1,
    Keybind = "N",
    Callback = function(Value)
        print("[Pluto] EntityFilter:", Value)
    end,
})

local QuickPotion = CombatCat:AddModule("QuickPotion", {
    Name = "QuickPotion",
    Description = "Uses helpful healing potions automatically to restore health and buffs.",
    Default = true,
    Expanded = true,
    Column = 1,
})
QuickPotion:AddCheckbox("QuickPotion_OnlyActive", {
    Text = "Only in Active Fight",
    Description = "Only uses potions during active encounters.",
    Default = true,
})
QuickPotion:AddSlider("QuickPotion_Health", {
    Text = "Health Threshold",
    Description = "Health percentage to trigger potion usage.",
    Default = 54.8,
    Min = 5,
    Max = 100,
    Rounding = 1,
    Suffix = "%",
})
QuickPotion:AddKeyPicker("QuickPotion_Keybind", {
    Text = "Keybind",
    Description = "Key to toggle QuickPotion.",
    Default = "X",
    SyncToggleState = true,
})

local BowAssist = CombatCat:AddModule("BowAssist", {
    Name = "BowAssist",
    Description = "Calculates arrow arc and target velocity for ranged trajectory previews.",
    Default = false,
    Column = 1,
    Keybind = "B",
})

local HitIndicators = CombatCat:AddModule("HitIndicators", {
    Name = "HitIndicators",
    Description = "Displays crisp visual feedback bounds around active targets.",
    Default = true,
    Column = 1,
})

-- Column 2
local AutoEquip = CombatCat:AddModule("AutoEquip", {
    Name = "AutoEquip",
    Description = "Scans inventory slots to equip your optimal gear automatically.",
    Default = true,
    Expanded = true,
    Column = 2,
})
AutoEquip:AddDropdown("AutoEquip_Priority", {
    Text = "Priority Mode",
    Description = "Gear evaluation focus based on stat modifiers.",
    Placeholder = "Select Mode",
    Searchable = true,
    Expandable = true,
    Values = {
        { Icon = "shield", Value = "protection", Display = "Protection" },
        { Icon = "box", Value = "durability", Display = "Durability" },
        { Icon = "rocket", Value = "speed", Display = "Mobility & Speed" },
        { Icon = "sparkles", Value = "Balanced" }, -- No Display -> automatically shows Value ("Balanced")
    },
})
AutoEquip:AddKeyPicker("AutoEquip_Keybind", {
    Text = "Keybind",
    Description = "Key to toggle AutoEquip.",
    Default = "None",
    SyncToggleState = true,
})

local QuickTotem = CombatCat:AddModule("QuickTotem", {
    Name = "QuickTotem",
    Description = "Swaps a charm into your offhand slot automatically when low.",
    Default = false,
    Column = 2,
})

local FocusStrike = CombatCat:AddModule("FocusStrike", {
    Name = "FocusStrike",
    Description = "Adjusts action timing cadence for consistent strike alignment.",
    Default = true,
    Expanded = true,
    Column = 2,
})
FocusStrike:AddSlider("FocusStrike_Delay", {
    Text = "Action Delay",
    Description = "Delay in ms between focus strike cycles.",
    Default = 800,
    Min = 50,
    Max = 1500,
    Rounding = 0,
    Suffix = "ms",
})
FocusStrike:AddDropdown("FocusStrike_Mode", {
    Text = "Timing Mode",
    Description = "Cadence profile selection.",
    Default = "Packet",
    Values = { "Packet", "Smooth", "Instant" },
})

-- Column 3
local TrailEcho = CombatCat:AddModule("TrailEcho", {
    Name = "TrailEcho",
    Description = "Visualizes recent movement trails and position history.",
    Default = false,
    Column = 3,
    Keybind = "M",
})

local QuickFood = CombatCat:AddModule("QuickFood", {
    Name = "QuickFood",
    Description = "Consumes regular or golden food items when stamina drops below threshold.",
    Default = true,
    Column = 3,
})

local CrystalMarker = CombatCat:AddModule("CrystalMarker", {
    Name = "CrystalMarker",
    Description = "Highlights and previews valid crystal placement tiles nearby.",
    Default = false,
    Expanded = true,
    Column = 3,
})
CrystalMarker:AddCheckbox("CrystalMarker_AutoPreview", {
    Text = "Auto Preview",
    Description = "Automatically previews valid marker positions.",
    Default = false,
})
CrystalMarker:AddSlider("CrystalMarker_Speed", {
    Text = "Update Speed",
    Description = "Frequency and delay of preview refresh cycles.",
    Default = 350,
    Min = 50,
    Max = 1000,
    Rounding = 0,
    Suffix = "ms",
})
CrystalMarker:AddColorPicker("CrystalMarker_Color", {
    Text = "Placement Color",
    Description = "Outline tint for valid placement locations.",
    Default = Color3.fromHex("89B1F8"),
    Transparency = 0,
})
CrystalMarker:AddKeyPicker("CrystalMarker_Keybind", {
    Text = "Keybind",
    Description = "Key to toggle CrystalMarker.",
    Default = "None",
    SyncToggleState = true,
})

local RangeGuide = CombatCat:AddModule("RangeGuide", {
    Name = "RangeGuide",
    Description = "Shows interaction radius rings around your character.",
    Default = true,
    Column = 3,
})

--// Movement Category Examples \\--
local SprintBoost = MovementCat:AddModule("SprintBoost", {
    Name = "SprintBoost",
    Description = "Maintains sprint state smoothly while moving forward.",
    Default = true,
    Expanded = true,
    Column = 1,
})
SprintBoost:AddSlider("SprintBoost_Speed", {
    Text = "Walk Speed",
    Description = "Target character walk speed value.",
    Default = 16,
    Min = 8,
    Max = 64,
    Rounding = 0,
    Suffix = " s/s",
})

local JumpHelper = MovementCat:AddModule("JumpHelper", {
    Name = "JumpHelper",
    Description = "Customizes jump power and air control responsiveness.",
    Default = false,
    Column = 2,
})
JumpHelper:AddSlider("JumpHelper_Power", {
    Text = "Jump Power",
    Description = "Vertical impulse applied when jumping.",
    Default = 50,
    Min = 20,
    Max = 120,
    Rounding = 0,
})

local StepAssist = MovementCat:AddModule("StepAssist", {
    Name = "StepAssist",
    Description = "Smoothly steps over small ledges and terrain bumps.",
    Default = false,
    Column = 3,
})

--// Player / Render / Misc Category Examples \\--
PlayerCat:AddModule("FastInteract", {
    Name = "FastInteract",
    Description = "Reduces prompt hold delay when interacting with world objects.",
    Default = false,
    Column = 1,
})

local EspOverlay = RenderCat:AddModule("EspOverlay", {
    Name = "Visual Overlay",
    Description = "Draws customizable tags and highlights for tracked world items.",
    Default = true,
    Expanded = true,
    Column = 1,
})
EspOverlay:AddColorPicker("EspOverlay_Color", {
    Text = "Accent Tint",
    Description = "Primary highlight color for tracked objects.",
    Default = Color3.fromHex("89B1F8"),
})

MiscCat:AddModule("NotifSound", {
    Name = "Sound Alerts",
    Description = "Plays subtle audio cues on key events and notifications.",
    Default = true,
    Column = 1,
})

--// Obsidian-Style Groupboxes Example (on AutoShop Tab) \\--
local ShopLeft = AutoShopTab:AddLeftGroupbox("Quick Purchase", "shopping-cart")
ShopLeft:AddToggle("AutoRestock", {
    Text = "Auto Restock",
    Description = "Automatically buys supplies when inventory falls below minimum.",
    Default = false,
})
ShopLeft:AddDropdown("RestockItems", {
    Text = "Tracked Items",
    Description = "Click the expand icon in the dropdown to open the Icon Grid Modal.",
    Searchable = true,
    Expandable = true,
    Values = {
        { Icon = "sparkles", Value = "health_potion", Display = "Health Potion" },
        { Icon = "shield", Value = "golden_apple", Display = "Golden Apple" },
        { Icon = "swords", Value = "arrows", Display = "Arrows" },
        { Icon = "box", Value = "blocks", Display = "Building Blocks" },
        { Icon = "rocket", Value = "ender_pearl", Display = "Warp Orb" },
        { Icon = "eye", Value = "night_vision", Display = "Night Vision" },
    },
    Multi = true,
    Default = { "health_potion" },
})
ShopLeft:AddButton({
    Text = "Run Restock Now",
    Func = function()
        Library:Notify({
            Title = "AutoShop",
            Description = "Checked inventory restock rules.",
            Icon = "shopping-cart",
            Time = 3,
        })
    end,
})

--// Wire Up ThemeManager (Themes Tab) & SaveManager (Configs Tab) \\--
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })

ThemeManager:SetFolder("PlutoLibrary")
SaveManager:SetFolder("PlutoLibrary/default")

ThemeManager:ApplyToTab(ThemesTab)
SaveManager:BuildConfigSection(ConfigsTab)

--// Settings Tab \\--
local MenuGroup = SettingsTab:AddLeftGroupbox("Menu", "settings")
MenuGroup:AddLabel("Toggle Menu Keybind"):AddKeyPicker("MenuKeybind", {
    Default = "RightControl",
    NoUI = true,
    Text = "Menu keybind",
})
Library.ToggleKeybind = Options.MenuKeybind

MenuGroup:AddToggle("KeybindHudToggle", {
    Text = "Show Keybinds HUD",
    Description = "Display the floating active keybinds panel.",
    Default = false,
    Callback = function(Value)
        if Library.KeybindFrame then
            Library.KeybindFrame.Visible = Value
        end
    end,
})

MenuGroup:AddToggle("FloatingOrbToggle", {
    Text = "Floating Toggle Orb",
    Description = "Show the draggable edge-snapping circular toggle button on PC & Mobile.",
    Default = true,
    Callback = function(Value)
        Library:SetFloatingToggleVisible(Value)
    end,
})

MenuGroup:AddToggle("WatermarkToggle", {
    Text = "Show Watermark",
    Description = "Display the floating Pluto status watermark.",
    Default = false,
    Callback = function(Value)
        Library:SetWatermark("Pluto Library  |  v1.0.0")
        Library:SetWatermarkVisibility(Value)
    end,
})

MenuGroup:AddDropdown("PageStyleSelect", {
    Text = "Page Strip Style",
    Description = "Switch top page strip between full cards, icons only, or text pills.",
    Values = { "Default", "IconOnly", "TextOnly" },
    Default = "Default",
    Callback = function(Value)
        Window:SetPageStyle(Value)
    end,
})

MenuGroup:AddDropdown("DPIScaleSelect", {
    Text = "DPI Scale",
    Values = { "75%", "85%", "100%", "115%", "125%" },
    Default = "100%",
    Callback = function(Value)
        local Num = tonumber((tostring(Value):gsub("%%", ""))) or 100
        Library:SetDPIScale(Num / 100)
    end,
})

MenuGroup:AddDivider()
MenuGroup:AddButton({
    Text = "Preview Loading Card",
    Func = function()
        Library:Toggle(false)
        Library:CreateLoading({
            Title = "Pluto",
            Subtitle = "Replaying loading preview...",
            Logo = "",
            Blur = true,
            BlurStrength = "Heavy",
            Duration = 1.6,
            OnComplete = function()
                Library:Toggle(true)
            end,
        })
    end,
})

MenuGroup:AddButton({
    Text = "Test Notification",
    Func = function()
        Library:Notify({
            Title = "Pluto Library",
            Description = "Everything is running smoothly!",
            Icon = "sparkles",
            Time = 4,
        })
    end,
}):AddButton({
    Text = "Unload UI",
    Risky = true,
    DoubleClick = true,
    Func = function()
        Library:Unload()
    end,
})

-- Auto-load saved default config if present
SaveManager:LoadAutoloadConfig()

Library:Notify({
    Title = "Pluto Loaded",
    Description = "Press RightControl to toggle the menu.",
    Icon = "sparkles",
    Time = 4,
})
