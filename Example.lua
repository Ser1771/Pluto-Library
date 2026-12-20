-- Pluto Library Full Feature Showcase (v1.4.0)
-- Demonstrates: Top-Slide Blurred Loading Card, Depth/Gradient AddPage Strip, 3-Col Modules,
-- Multi-Col & Nested Groupboxes, Curved Title Underlines, Toggle:AddSetting() Popover,
-- Nested Toggle Trees, iPhone Bouncy Sliders w/ Inline Input, Sticky Icon Dropdowns + Grid Modal,
-- Glowing Pull-Up & Hold Buttons, Dependency Boxes, DraggableLabel HUD, Built-In Settings Tab,
-- ThemeManager & SaveManager.

local repo = "https://raw.githubusercontent.com/Ser1771/Pluto-Library/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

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
    Glow = true,
    HoverOutline = false,
    PageStyle = "Default", -- "Default" | "IconOnly" | "TextOnly"
    ShowFloatingToggle = true,
    Loading = {
        Enabled = true,
        Title = "Pluto",
        Subtitle = "Initializing Pluto Library...",
        Logo = "", -- Set rbxassetid://..., asset ID, or Lucide icon name (Logo / Icon / Image)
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

--// Sidebar Navigation \\--
-- Core Section
local ModulesTab = Window:AddTab({
    Name = "Modules",
    Icon = "layout-grid",
    Section = "Core",
    Badge = 108,
    Pages = true,
})
local ShowcaseTab = Window:AddTab({ Name = "Components", Icon = "sparkles", Section = "Core" })
local AutoShopTab = Window:AddTab({ Name = "AutoShop", Icon = "shopping-cart", Section = "Core" })
local ScriptsTab = Window:AddTab({ Name = "Scripts", Icon = "file-code", Section = "Core" })

-- World Section
local HelpersTab = Window:AddTab({ Name = "Helpers", Icon = "bot", Section = "World" })
local WaypointsTab = Window:AddTab({ Name = "Waypoints", Icon = "map-pin", Section = "World" })

-- Data Section
local ConfigsTab = Window:AddTab({ Name = "Configs", Icon = "folder", Section = "Data" })

--// Page Strip inside Modules Tab (No outline, depth shadow, horizontal accent gradient on active) \\--
local CombatPage = ModulesTab:AddPage({ Name = "Combat", Icon = "skull", ModuleCount = 26 })
local MovementPage = ModulesTab:AddPage({ Name = "Movement", Icon = "rocket", ModuleCount = 24 })
local PlayerPage = ModulesTab:AddPage({ Name = "Player", Icon = "user", ModuleCount = 16 })
local RenderPage = ModulesTab:AddPage({ Name = "Render", Icon = "camera", ModuleCount = 20 })
local MiscPage = ModulesTab:AddPage({ Name = "Misc", Icon = "box", ModuleCount = 22 })

--// Combat Page: 3-Column Expandable Module Grid \\--
CombatPage:AddModule("EntityFilter", {
    Name = "EntityFilter",
    Description = "Detects and filters out artificial NPCs from targeting checks.",
    Default = true,
    Column = 1,
    Keybind = "N",
})

local QuickPotion = CombatPage:AddModule("QuickPotion", {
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
    Description = "Click the value pill to type an exact percentage.",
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

CombatPage:AddModule("BowAssist", {
    Name = "BowAssist",
    Description = "Calculates arrow arc and target velocity for ranged trajectory previews.",
    Default = false,
    Column = 1,
    Keybind = "B",
})

local AutoEquip = CombatPage:AddModule("AutoEquip", {
    Name = "AutoEquip",
    Description = "Scans inventory slots to equip your optimal gear automatically.",
    Default = true,
    Expanded = true,
    Column = 2,
})
AutoEquip:AddDropdown("AutoEquip_Priority", {
    Text = "Priority Mode",
    Description = "Click the expand icon in the list for the Icon Grid Modal.",
    Placeholder = "Select Mode",
    Searchable = true,
    Expandable = true,
    Values = {
        { Icon = "shield", Value = "protection", Display = "Protection" },
        { Icon = "box", Value = "durability", Display = "Durability" },
        { Icon = "rocket", Value = "speed", Display = "Mobility & Speed" },
        { Icon = "sparkles", Value = "Balanced" }, -- No Display -> falls back to Value
    },
})
AutoEquip:AddKeyPicker("AutoEquip_Keybind", {
    Text = "Keybind",
    Description = "Key to toggle AutoEquip.",
    Default = "None",
    SyncToggleState = true,
})

local FocusStrike = CombatPage:AddModule("FocusStrike", {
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

CombatPage:AddModule("TrailEcho", {
    Name = "TrailEcho",
    Description = "Visualizes recent movement trails and position history.",
    Default = false,
    Column = 3,
    Keybind = "M",
})

local CrystalMarker = CombatPage:AddModule("CrystalMarker", {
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

--// Movement / Player / Render / Misc Pages \\--
local SprintBoost = MovementPage:AddModule("SprintBoost", {
    Name = "SprintBoost",
    Description = "Maintains sprint state smoothly while moving forward.",
    Default = true,
    Expanded = true,
    Column = 1,
})
SprintBoost:AddSlider("SprintBoost_Speed", {
    Text = "Walk Speed",
    Default = 16,
    Min = 8,
    Max = 64,
    Rounding = 0,
    Suffix = " s/s",
})

PlayerPage:AddModule("FastInteract", {
    Name = "FastInteract",
    Description = "Reduces prompt hold delay when interacting with world objects.",
    Default = false,
    Column = 1,
})

local EspOverlay = RenderPage:AddModule("EspOverlay", {
    Name = "Visual Overlay",
    Description = "Draws customizable tags and highlights for tracked world items.",
    Default = true,
    Expanded = true,
    Column = 1,
})
EspOverlay:AddColorPicker("EspOverlay_Color", {
    Text = "Accent Tint",
    Default = Color3.fromHex("89B1F8"),
})

MiscPage:AddModule("NotifSound", {
    Name = "Sound Alerts",
    Description = "Plays subtle audio cues on key events and notifications.",
    Default = true,
    Column = 1,
})

--// Components Tab: Full Feature Showcase (3-Col Groupboxes, Nested Groupboxes, Toggle Settings, Nested Toggle Tree, Dependency Box, Hold Buttons) \\--
local Col1Box = ShowcaseTab:AddGroupbox({
    Column = 1,
    Name = "Hub Overview",
    Description = "Toggle settings popovers, nested toggle trees & nested groupboxes.",
    IconName = "sparkles",
})

-- Toggle with Settings Popover (:AddSetting)
local SmartAim = Col1Box:AddToggle("SmartAim", {
    Text = "Smart Assist",
    Description = "Click the sliders icon to open the floating Toggle Settings popover.",
    Default = true,
})
local TGS = SmartAim:AddSetting({ Title = "Smart Assist Settings", Width = 248 })
TGS:AddToggle("SmartAim_Predict", { Text = "Velocity Prediction", Default = true })
TGS:AddSlider("SmartAim_Smooth", { Text = "Smoothing", Default = 35, Min = 1, Max = 100, Suffix = "%" })
TGS:AddDropdown("SmartAim_Part", {
    Text = "Target Anchor",
    Default = "HumanoidRootPart",
    Values = {
        { Icon = "user", Value = "Head", Display = "Head" },
        { Icon = "shield", Value = "HumanoidRootPart", Display = "Center Mass" },
    },
})

-- Toggle with Nested Tree Sub-Elements (left vertical + horizontal branch lines!)
local AuraParent = Col1Box:AddToggle("AuraParent", {
    Text = "Visual Aura",
    Description = "Controls added directly onto a toggle render in a sleek nested tree.",
    Default = true,
})
AuraParent:AddToggle("Aura_Pulse", { Text = "Pulse Wave", Default = true })
AuraParent:AddSlider("Aura_Radius", { Text = "Aura Radius", Default = 14, Min = 4, Max = 40, Suffix = "m" })
AuraParent:AddDropdown("Aura_Shape", {
    Text = "Ring Style",
    Default = "Smooth",
    Values = { "Smooth", "Dashed", "Hexagon" },
})

-- Nested Groupbox (Default: Clean boxless collapsible section with hairline header)
local NestedGroup = Col1Box:AddGroupbox({
    Name = "Quick Filters",
    Collapsed = false,
})
NestedGroup:AddCheckbox("Filter_Friends", { Text = "Ignore Friends", Default = true })
NestedGroup:AddCheckbox("Filter_Team", { Text = "Ignore Teammates", Default = false })

-- Drawn Nested Groupbox (Inner card variant with no description clutter)
local DrawnNested = Col1Box:AddDrawnGroupbox({
    Name = "Safety Rules",
    IconName = "shield",
    Variant = "Compact",
    Collapsed = false,
})
DrawnNested:AddToggle("Safe_WallCheck", { Text = "Line of Sight", Default = true })
DrawnNested:AddToggle("Safe_VisibleOnly", { Text = "Visible Targets Only", Default = false })

-- Column 2: Dependency Box + Glowing Pull-Up & Hold Buttons
local Col2Box = ShowcaseTab:AddGroupbox({
    Column = 2,
    Name = "Dependencies & Actions",
    Description = "Conditional DependencyBox, glowing buttons & hold-to-confirm.",
    IconName = "sliders-horizontal",
})

local DepMaster = Col2Box:AddToggle("DepMaster", {
    Text = "Enable Custom Profile",
    Description = "Turn ON to reveal conditional dependency controls below.",
    Default = false,
})
local DepMode = Col2Box:AddDropdown("DepMode", {
    Text = "Profile Tier",
    Values = { "Basic", "Pro" },
    Default = "Basic",
})

local DepBox = Col2Box:AddDependencyBox()
DepBox:SetupDependencies({
    { Toggles.DepMaster, true },
})
DepBox:AddSlider("DepIntensity", {
    Text = "Profile Strength",
    Default = 70,
    Min = 0,
    Max = 100,
    Suffix = "%",
})
DepBox:AddInput("DepTag", {
    Text = "Custom Tag",
    Default = "Pluto",
    Placeholder = "Enter tag...",
})

local ProDepBox = Col2Box:AddDependencyBox()
ProDepBox:SetupDependencies({
    { Toggles.DepMaster, true },
    { Options.DepMode, "Pro" },
})
ProDepBox:AddLabel("Pro tier unlocked! Extra options active.")

Col2Box:AddDivider("Actions")
Col2Box:AddButton({
    Text = "Glow Pull-Up Button",
    Func = function()
        Library:Notify({
            Title = "Pluto Button",
            Description = "Hover lifts smoothly with ambient accent glow!",
            Icon = "sparkles",
            Time = 3,
        })
    end,
}):AddButton({
    Text = "Double Click",
    DoubleClick = true,
    Func = function()
        Library:Notify("Double-click confirmed!", 3)
    end,
})

Col2Box:AddHoldButton({
    Text = "Hold 1.5s to Reset Profile",
    HoldDuration = 1.5,
    Risky = true,
    Func = function()
        Library:Notify({
            Title = "Profile Reset",
            Description = "Hold button completed!",
            Icon = "check",
            Time = 3,
        })
    end,
})

-- Column 3: DraggableLabel HUD Demo
local Col3Box = ShowcaseTab:AddGroupbox({
    Column = 3,
    Name = "Draggable HUD",
    Description = "Multi-stat frosted draggable HUD panel (bigger Watermark).",
    IconName = "eye",
})

local SessionHUD = Library:AddDraggableLabel("SessionStats", {
    Title = "Pluto Monitor",
    Badge = "LIVE",
    Icon = "sparkles",
    Text = "Drag anywhere, or drag the Left/Right/Bottom edges & corner to resize (double-tap bottom edge to reset).",
    Position = UDim2.fromOffset(20, 20),
    Visible = false,
    Items = {
        { Key = "FPS", Value = "60", Icon = "rocket" },
        { Key = "Ping", Value = "42ms", Icon = "shield" },
    },
})

Col3Box:AddToggle("ShowSessionHUD", {
    Text = "Show DraggableLabel HUD",
    Description = "Toggles the live multi-stat draggable HUD card.",
    Default = false,
    Callback = function(Val)
        SessionHUD:SetVisible(Val)
    end,
})
Col3Box:AddToggle("LockSessionHUD", {
    Text = "Lock HUD Position",
    Default = false,
    Callback = function(Val)
        SessionHUD:SetLocked(Val)
    end,
})
Col3Box:AddButton({
    Text = "Replay Loading Card",
    Func = function()
        Library:Toggle(false)
        Library:CreateLoading({
            Title = "Pluto",
            Subtitle = "Replaying frosted top-slide loader...",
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

-- Live FPS / Ping updater for DraggableLabel HUD
local FrameCounter = 0
local LastTick = os.clock()
Library:GiveSignal(RunService.RenderStepped:Connect(function()
    FrameCounter += 1
    local Now = os.clock()
    if Now - LastTick >= 0.5 then
        local Fps = math.floor(FrameCounter / (Now - LastTick) + 0.5)
        FrameCounter = 0
        LastTick = Now
        SessionHUD:UpdateItem("FPS", tostring(Fps))
        pcall(function()
            local ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
            SessionHUD:UpdateItem("Ping", tostring(ping) .. "ms")
        end)
    end
end))

--// AutoShop Tab: Multi-Select Icon Grid Dropdown Demo \\--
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
    Text = "Open Grid Modal Directly",
    Func = function()
        Options.RestockItems:OpenModal()
    end,
})

--// Wire ThemeManager & SaveManager into Built-In Settings Tab + Configs Tab \\--
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "Pluto_MenuKeybind" })

ThemeManager:SetFolder("PlutoLibrary")
SaveManager:SetFolder("PlutoLibrary/default")

SaveManager:BuildConfigSection(ConfigsTab)

-- One-line Built-In Settings Tab (includes UI controls, Blur, Glow, Hover Outlines, DPI, PageStyle, Hold-Unload & ThemeManager!)
Window:AddSettingsTab({
    Name = "Settings",
    Section = "System",
    ThemeManager = ThemeManager,
})

SaveManager:LoadAutoloadConfig()

Library:Notify({
    Title = "Pluto v1.4 Loaded",
    Description = "Press RightControl or tap the floating orb to toggle.",
    Icon = "sparkles",
    Time = 4,
})
