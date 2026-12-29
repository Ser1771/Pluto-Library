--[[
    Pluto Library v2.1 — Complete Full-Feature Showcase
    Demonstrates every feature in Pluto Library v2.1:
      - Top-Slide Orbital Blurred Loading Card (UIBlur on backdrop, crisp unblurred logo)
      - Grouped Sidebar Navigation (Core / World / Visuals / Data / System) + Curved Brand Underline
      - Top Breadcrumbs, Collapsible Search Circle (RichText highlights) & Avatar Quick-Menu
      - Horizontal Page Strip with Depth Shadows & Default / IconOnly / TextOnly styles
      - 3-Column Expandable Masonry Module Grid (Pin, Keybind badge, Pill switch, Drawers)
      - 1/2/3-Col Groupboxes, Boxless & Drawn Nested Groupboxes, Collapsible RichText Paragraphs
      - Toggle:AddSetting() Popover + Direct Toggle:AddToggle/AddSlider forwarding
      - Capsule Sliders w/ White Dot Knob & Inline Input, Sticky Icon Dropdowns & Blurred Grid Modal
      - Inline AddList(), AddSegmented(), AddProgressBar(), AddHoldButton(), DependencyBoxes
      - Full Overlay HUD Suite (DraggableLabel, Watermark, Split-Column HUD Cards, TargetHUD,
        MotionHUD, Split-Column Keybinds HUD & Bottom-Center Alerts)
      - Built-In Named Presets + ThemeManager & SaveManager + One-Line Window:AddSettingsTab()
]]

local repo = "https://raw.githubusercontent.com/Ser1771/Pluto-Library/main/"
-- Uses the updated Library.lua from your executor's workspace folder.
-- After uploading it to your repo, change this back to game:HttpGet(repo .. "Library.lua").
assert(isfile and isfile("Library.lua"), "Put the new Library.lua in your workspace folder first")
local Library = loadstring(readfile("Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Options = Library.Options
local Toggles = Library.Toggles

--// 1. Create Window (with Top-Slide Orbital Blurred Loading Card) \\--
local Window = Library:CreateWindow({
    Title = "Pluto",
    Icon = "orbit",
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
    ShowShadow = true,
    HoverOutline = false,
    PageStyle = "Default", -- "Default" | "IconOnly" | "TextOnly"
    ShowFloatingToggle = true,
    Loading = {
        Enabled = true,
        Title = "Pluto",
        Subtitle = "Initializing Pluto Library v2.1...",
        Icon = "orbit",
        Blur = true,
        BlurStrength = "High",
        Duration = 1.6,
        Steps = {
            "Loading cosmic theme...",
            "Mounting modular components...",
            "Preparing HUD overlays...",
            "Ready!",
        },
    },
    Profile = {
        Enabled = true,
        Name = Library.LocalPlayer.DisplayName,
        Subtitle = "UID: 12",
        Badge = "v2.1",
    },
})

--// 2. Collapsible Grouped Sidebar Navigation \\--
Window:AddSidebarSection("Core", { Collapsible = true, Collapsed = false })
Window:AddSidebarSection("Visuals", { Collapsible = true, Collapsed = false })
Window:AddSidebarSection("Data", { Collapsible = true, Collapsed = false })

local ModulesTab = Window:AddTab({
    Name = "Modules",
    Icon = "layout-grid",
    Section = "Core",
    AutoBadge = true,
    Pages = true,
})
local ComponentsTab = Window:AddTab({ Name = "Components", Icon = "sparkles", Section = "Core" })
local HudTab = Window:AddTab({ Name = "Overlays", Icon = "eye", Section = "Visuals" })
local ConfigsTab = Window:AddTab({ Name = "Configs", Icon = "folder", Section = "Data" })

--// 3. Horizontal Page Strip + 3-Column Expandable Masonry Modules \\--
local CombatPage = ModulesTab:AddPage({ Name = "Combat", Icon = "swords", ModuleCount = 6 })
local MovementPage = ModulesTab:AddPage({ Name = "Movement", Icon = "rocket", ModuleCount = 2 })
local RenderPage = ModulesTab:AddPage({ Name = "Render", Icon = "camera", ModuleCount = 2 })
local MiscPage = ModulesTab:AddPage({ Name = "Misc", Icon = "box", ModuleCount = 1 })

-- Combat Modules (3 Columns)
CombatPage:AddModule("EntityFilter", {
    Name = "EntityFilter",
    Description = "Filters out artificial NPCs from targeting checks.",
    Default = true,
    Column = 1,
    Keybind = "N",
})

local QuickPotion = CombatPage:AddModule("QuickPotion", {
    Name = "QuickPotion",
    Description = "Uses healing potions automatically when health drops.",
    Default = true,
    Expanded = true,
    Column = 1,
})
QuickPotion:AddCheckbox("QP_OnlyActive", { Text = "Only in Active Fight", Default = true })
QuickPotion:AddSlider("QP_Health", {
    Text = "Health Threshold",
    Default = 55,
    Min = 5,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
})
QuickPotion:AddKeyPicker("QP_Bind", {
    Text = "QuickPotion",
    Icon = "heart",
    Default = "X",
    SyncToggleState = true,
})

local AutoEquip = CombatPage:AddModule("AutoEquip", {
    Name = "AutoEquip",
    Description = "Equips optimal gear automatically based on priority.",
    Default = true,
    Expanded = true,
    Column = 2,
})
AutoEquip:AddDropdown("AE_Priority", {
    Text = "Priority Mode",
    Placeholder = "Select Mode",
    Searchable = true,
    Expandable = true,
    Default = "protection",
    Values = {
        { Icon = "shield", Value = "protection", Display = "Protection" },
        { Icon = "box", Value = "durability", Display = "Durability" },
        { Icon = "rocket", Value = "speed", Display = "Mobility & Speed" },
        { Icon = "sparkles", Value = "Balanced" },
    },
})

local FocusStrike = CombatPage:AddModule("FocusStrike", {
    Name = "FocusStrike",
    Description = "Tunes action cadence for consistent strike alignment.",
    Default = false,
    Expanded = true,
    Column = 2,
})
FocusStrike:AddSlider("FS_Delay", { Text = "Action Delay", Default = 240, Min = 50, Max = 1000, Rounding = 0, Suffix = "ms" })
FocusStrike:AddSegmented("FS_Mode", {
    Text = "Cadence Mode",
    Values = { "Packet", "Smooth", "Instant" },
    Default = "Smooth",
})

local CrystalMarker = CombatPage:AddModule("CrystalMarker", {
    Name = "CrystalMarker",
    Description = "Highlights valid placement tiles with customizable tint.",
    Default = false,
    Expanded = true,
    Column = 3,
})
CrystalMarker:AddColorPicker("CM_Color", { Text = "Marker Tint", Default = Color3.fromHex("89B1F8") })
CrystalMarker:AddKeyPicker("CM_Bind", { Text = "Marker", Icon = "crosshair", Default = "R", SyncToggleState = true })

CombatPage:AddModule("TrailEcho", {
    Name = "TrailEcho",
    Description = "Renders smooth motion trails behind recent positions.",
    Default = false,
    Column = 3,
    Keybind = "M",
})

-- Movement / Render / Misc Modules
local SprintBoost = MovementPage:AddModule("SprintBoost", {
    Name = "SprintBoost",
    Description = "Maintains sprint velocity smoothly while moving.",
    Default = true,
    Expanded = true,
    Column = 1,
})
SprintBoost:AddSlider("SB_Speed", { Text = "Walk Speed", Default = 18, Min = 8, Max = 64, Rounding = 0, Suffix = " s/s" })

MovementPage:AddModule("AutoJump", {
    Name = "AutoJump",
    Description = "Automates hop cadence on terrain transitions.",
    Default = false,
    Column = 2,
    Keybind = "Z",
})

local EspOverlay = RenderPage:AddModule("EspOverlay", {
    Name = "Player ESP",
    Description = "Draws customizable tags and highlights for tracked targets.",
    Default = true,
    Expanded = true,
    Column = 1,
})
EspOverlay:AddKeyPicker("ESP_Key", { Text = "ESP", Icon = "eye", Default = "N", SyncToggleState = true })
RenderPage:AddModule("FullBright", { Name = "FullBright", Description = "Removes harsh shadows in dark zones.", Default = false, Column = 2 })
MiscPage:AddModule("SoundAlerts", { Name = "Sound Alerts", Description = "Subtle audio cues on notifications.", Default = true, Column = 1 })

--// 4. Full Components Tab (3-Column Groupboxes) \\--
-- Column 1: Settings Popovers, Direct Toggle Builders, Nested Groupboxes & Paragraphs
local Col1 = ComponentsTab:AddGroupbox({
    Column = 1,
    Name = "Toggles & Nesting",
    Description = "Settings popovers, nested groupboxes & collapsible paragraphs.",
    IconName = "sparkles",
})

Col1:AddParagraph({
    Title = "RichText Collapsible Paragraph",
    Content = 'Supports <font color="#89B1F8"><b>RichText</b></font>, icons, and a built-in collapse toggle!',
    Icon = "info",
    Collapsible = true,
    Collapsed = false,
})

local SmartAim = Col1:AddToggle("SmartAim", {
    Text = "Smart Assist",
    Description = "Click the ellipsis (...) icon to open the settings popover.",
    Default = true,
})
local SmartSettings = SmartAim:AddSetting({ Width = 240 })
SmartSettings:AddToggle("SA_Predict", { Text = "Velocity Prediction", Default = true })
SmartSettings:AddSlider("SA_Smooth", { Text = "Smoothing", Default = 35, Min = 1, Max = 100, Suffix = "%" })

-- Direct Toggle:AddToggle / AddSlider forwarding (auto-creates settings popover)
local AuraToggle = Col1:AddToggle("VisualAura", {
    Text = "Visual Aura",
    Description = "Uses direct Toggle:AddToggle / AddSlider shorthand.",
    Default = true,
})
AuraToggle:AddToggle("Aura_Pulse", { Text = "Pulse Wave", Default = true })
AuraToggle:AddSlider("Aura_Radius", { Text = "Radius", Default = 14, Min = 4, Max = 40, Suffix = "m" })

-- Collapsible Section inside Groupbox (lightweight alternative to nested groupbox)
local FilterSection = Col1:AddSection({
    Title = "Target Filters (Section)",
    Description = "Collapsible borderless section with icon & subtitle.",
    Icon = "filter",
    Collapsible = true,
    Collapsed = false,
})
FilterSection:AddCheckbox("Filter_Friends", { Text = "Ignore Friends", Default = true })
FilterSection:AddCheckbox("Filter_Team", { Text = "Ignore Teammates", Default = false })
FilterSection:AddToggle("Safe_LOS", { Text = "Line of Sight", Default = true })

-- Column 2: Dependencies, Inline AddList, Segmented, ProgressBar & Hold Buttons
local Col2 = ComponentsTab:AddGroupbox({
    Column = 2,
    Name = "Lists & Actions",
    Description = "Inline AddList, DependencyBox, HoldButton & ProgressBar.",
    IconName = "sliders-horizontal",
})

Col2:AddList("PriorityTargets", {
    Text = "Inline Selectable List",
    Description = "Always-visible multi-select list with search & All/Clear.",
    Values = { "Alpha", "Bravo", "Charlie", "Delta", "Echo", "Foxtrot" },
    Default = { "Alpha", "Charlie" },
    Multi = true,
    Searchable = true,
    MaxHeight = 115,
})

local DepMaster = Col2:AddToggle("DepMaster", {
    Text = "Enable Conditional Options",
    Description = "Toggle ON to reveal the DependencyBox below.",
    Default = false,
})
local DepBox = Col2:AddDependencyBox()
DepBox:SetupDependencies({ { Toggles.DepMaster, true } })
DepBox:AddSlider("DepPower", { Text = "Power Level", Default = 75, Min = 0, Max = 100, Suffix = "%" })
DepBox:AddInput("DepTag", { Text = "Custom Tag", Default = "Pluto", Placeholder = "Enter tag..." })

local DemoBar = Col2:AddProgressBar("DemoProgress", { Text = "Sync Progress", Default = 65, Max = 100, Suffix = "%" })
Col2:AddDivider("Buttons")
Col2:AddButton({
    Text = "Notify + Step Bar",
    Icon = "sparkles",
    Func = function()
        local Next = (DemoBar.Value + 15) % 105
        DemoBar:SetValue(Next)
        Library:Notify({ Title = "Pluto v2.1", Description = "Progress updated to " .. tostring(Next) .. "%", Time = 3 })
    end,
}):AddButton({
    Text = "Double Click",
    DoubleClick = true,
    Func = function()
        Library:Alert({ Text = "Double-click <b>confirmed</b>!", Type = "Success", Duration = 3 })
    end,
})

Col2:AddHoldButton({
    Text = "Hold 1.2s to Reset",
    HoldDuration = 1.2,
    Cooldown = 2.0,
    Risky = true,
    Func = function()
        DemoBar:SetValue(0)
        Library:Alert({ Text = "Progress bar has been reset!", Type = "Error", Duration = 3 })
    end,
})

-- Column 3: Sticky Icon Dropdown + Blurred Grid Modal + Player Dropdown
local Col3 = ComponentsTab:AddGroupbox({
    Column = 3,
    Name = "Dropdowns & Inputs",
    Description = "Sticky droplist, Blurred Icon Grid Modal & live Player selector.",
    IconName = "list",
})

local TrackedDrop = Col3:AddDropdown("TrackedItems", {
    Text = "Tracked Items (Multi + Modal)",
    Description = "Click the expand icon inside the list or the button below.",
    Searchable = true,
    Expandable = true,
    Multi = true,
    Default = { "health_potion", "ender_pearl" },
    Values = {
        { Icon = "sparkles", Value = "health_potion", Display = "Health Potion" },
        { Icon = "shield", Value = "golden_apple", Display = "Golden Apple" },
        { Icon = "swords", Value = "arrows", Display = "Arrows" },
        { Icon = "box", Value = "blocks", Display = "Building Blocks" },
        { Icon = "rocket", Value = "ender_pearl", Display = "Warp Orb" },
        { Icon = "eye", Value = "night_vision", Display = "Night Vision" },
    },
})

Col3:AddButton({
    Text = "Open Blurred Icon Grid Modal",
    Icon = "maximize-2",
    Func = function()
        TrackedDrop:OpenModal()
    end,
})

Col3:AddDropdown("TargetPlayer", {
    Text = "Select Player (Live)",
    SpecialType = "Player",
    Searchable = true,
    Placeholder = "Pick player...",
})

Col3:AddInput("WebhookTag", {
    Text = "Session Label",
    Default = "Pluto-Main",
    Placeholder = "Type label...",
})

Col3:AddButton({
    Text = "Replay Orbital Loading Card",
    Icon = "loader-2",
    Func = function()
        Library:Toggle(false)
        Library:CreateLoading({
            Title = "Pluto",
            Subtitle = "Replaying orbital frosted loader...",
            Icon = "orbit",
            Blur = true,
            BlurStrength = "High",
            Duration = 1.6,
            Steps = { "Checking integrity...", "Warming shaders...", "Ready!" },
            OnComplete = function()
                Library:Toggle(true)
            end,
        })
    end,
})

--// 5. Full Overlay HUD Suite Tab \\--
local SessionHUD = Library:AddDraggableLabel("SessionStats", {
    Title = "Pluto",
    Badge = "LIVE",
    Icon = "orbit",
    Position = UDim2.fromOffset(14, 48),
    Visible = false,
    Items = {
        { Key = "FPS", Value = "60", Icon = "rocket" },
        { Key = "Ping", Value = "24ms", Icon = "shield" },
    },
})

local Watermark = Library:CreateWatermark({
    Text = "pluto.lib",
    Icon = "orbit",
    ShowFPS = true,
    ShowPing = true,
    ShowTime = true,
})

local PotionsHUD = Library:CreateHUDCard({
    Title = "Potions",
    Icon = "flask-conical",
    Position = UDim2.new(1, -234, 0, 56),
    Visible = false,
    Rows = {
        { Icon = "zap", IconColor = Color3.fromRGB(242, 166, 74), Text = "Speed", Subtext = "3", RightText = "0:43" },
        { Icon = "flame", IconColor = Color3.fromRGB(242, 74, 92), Text = "Strength", Subtext = "2", RightText = "0:18" },
        { Icon = "shield", IconColor = Color3.fromRGB(137, 177, 248), Text = "Resistance", RightText = "2:47" },
    },
})

local EventsHUD = Library:CreateHUDCard({
    Title = "Events",
    Icon = "calendar",
    Position = UDim2.fromOffset(22, 220),
    Visible = false,
    Rows = {
        { Icon = "sparkles", Text = "Mystic", RightText = "106" },
        { Icon = "package", Text = "Airdrop", RightText = "202" },
    },
})

local TargetHUD = Library:CreateTargetHUD({
    Name = Library.LocalPlayer.DisplayName,
    Health = 84,
    MaxHealth = 100,
    Armor = 25,
    Effects = { "swords", "shield", "zap", "eye" },
    Visible = false,
})

local MotionHUD = Library:CreateMotionHUD({ Visible = false })

local HudLeft = HudTab:AddLeftGroupbox("Overlay Toggles", "layout-grid")
HudLeft:AddToggle("HUD_Watermark", { Text = "Watermark Bar", Default = true, Callback = function(V) Watermark:SetVisible(V) end })
HudLeft:AddToggle("HUD_Keybinds", {
    Text = "Split-Column Keybinds",
    Default = false,
    Callback = function(V)
        if Library.KeybindMenu then Library.KeybindMenu:SetVisible(V) end
    end,
})
HudLeft:AddToggle("HUD_Session", { Text = "DraggableLabel Monitor", Default = false, Callback = function(V) SessionHUD:SetVisible(V) end })
HudLeft:AddToggle("HUD_LockSession", { Text = "Lock Monitor Position", Default = false, Callback = function(V) SessionHUD:SetLocked(V) end })
HudLeft:AddToggle("HUD_Potions", { Text = "Potions Split Card", Default = false, Callback = function(V) PotionsHUD:SetVisible(V) end })
HudLeft:AddToggle("HUD_Events", { Text = "Events Split Card", Default = false, Callback = function(V) EventsHUD:SetVisible(V) end })
HudLeft:AddToggle("HUD_Target", { Text = "Target HUD", Default = false, Callback = function(V) TargetHUD:SetVisible(V) end })
HudLeft:AddToggle("HUD_Motion", { Text = "Speed & Coords HUD", Default = false, Callback = function(V) MotionHUD:SetVisible(V) end })

local HudRight = HudTab:AddRightGroupbox("Alerts & Notifications", "bell")
HudRight:AddButton({
    Text = "Info Alert Pill",
    Icon = "bell",
    Func = function() Library:Alert({ Text = "Airdrop will start in <b>5 minutes</b>!", Type = "Info", Duration = 4 }) end,
})
HudRight:AddButton({
    Text = "Success Alert Pill",
    Icon = "check",
    Func = function() Library:Alert({ Text = "Config profile <b>synced</b>!", Type = "Success", Duration = 4 }) end,
})
HudRight:AddButton({
    Text = "Error Alert Pill",
    Icon = "x",
    Risky = true,
    Func = function() Library:Alert({ Text = "Connection lost — retrying...", Type = "Error", Duration = 4 }) end,
})

-- Live FPS / Ping updater for DraggableLabel Monitor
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
            local Ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
            SessionHUD:UpdateItem("Ping", tostring(Ping) .. "ms")
        end)
    end
end))

--// 6. Configs Tab (SaveManager + Built-In Named Presets) \\--
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "Pluto_MenuKeybind" })
ThemeManager:SetFolder("PlutoLibrary")
SaveManager:SetFolder("PlutoLibrary/default")
SaveManager:BuildConfigSection(ConfigsTab)

local PresetBox = ConfigsTab:AddRightGroupbox("Quick Presets (Built-In)", "save")
local PresetInput = PresetBox:AddInput("QuickPresetName", { Text = "Preset Name", Default = "ranked", Placeholder = "Enter name..." })
local PresetList = PresetBox:AddDropdown("QuickPresetList", { Text = "Saved Presets", Values = Library:ListPresets(), AllowNull = true })
PresetBox:AddButton({
    Text = "Save Preset",
    Icon = "save",
    Func = function()
        local Ok, Name = Library:SavePreset(PresetInput.Value)
        PresetList:SetValues(Library:ListPresets())
        Library:Alert({ Text = Ok and ("Saved preset <b>" .. tostring(Name) .. "</b>") or tostring(Name), Type = Ok and "Success" or "Error" })
    end,
}):AddButton({
    Text = "Load",
    Func = function()
        local Target = PresetList.Value or PresetInput.Value
        local Ok, Name = Library:LoadPreset(Target)
        Library:Alert({ Text = Ok and ("Loaded preset <b>" .. tostring(Name) .. "</b>") or tostring(Name), Type = Ok and "Success" or "Error" })
    end,
})

--// 7. One-Line Built-In Settings Tab \\--
Window:AddSettingsTab({
    Name = "Settings",
    Section = "System",
    ThemeManager = ThemeManager,
})

--// 8. Live Tab: Graph, Console, Table + Glass controls \\--
local LiveTab = Window:AddTab({ Name = "Live", Icon = "eye", Section = "Data" })
local StyleBox = LiveTab:AddLeftGroupbox("Glass & Style", "sparkles")
local DataBox = LiveTab:AddRightGroupbox("Live Data", "list")

local Console = DataBox:AddConsole({ Text = "Console", Height = 120 })

DataBox:AddGraph({
    Text = "Memory",
    Suffix = " MB",
    Source = function()
        return Stats:GetTotalMemoryUsageMb()
    end,
})

local PlayerTable = DataBox:AddTable({ Text = "Players", Columns = { "Name", "Account age" } })
local function RefreshPlayers()
    local Rows = {}
    for _, Player in game:GetService("Players"):GetPlayers() do
        table.insert(Rows, { Player.Name, Player.AccountAge })
    end
    PlayerTable:SetRows(Rows)
end
RefreshPlayers()

-- Glass settings are applied together, shortly after the last change.
local GlassTicket = 0
local function ApplyGlass()
    GlassTicket += 1
    local Mine = GlassTicket
    task.delay(0.25, function()
        if Mine ~= GlassTicket or Library.Unloaded then
            return
        end
        Library:SetGlass(Toggles.GlassEnabled.Value, {
            Transparency = Options.GlassClarity.Value / 100,
            Liquid = Toggles.GlassLiquid.Value,
            Refraction = Toggles.GlassRefraction.Value,
            Frost = Toggles.GlassFrost.Value,
        })
        Console:Log(Toggles.GlassEnabled.Value and "Glass updated" or "Glass off", "accent")
    end)
end

StyleBox:AddToggle("GlassEnabled", { Text = "Glass", Default = true, Callback = ApplyGlass })
StyleBox:AddToggle("GlassLiquid", { Text = "Liquid edges & tabs", Default = true, Callback = ApplyGlass })
StyleBox:AddToggle("GlassRefraction", { Text = "World refraction (PC)", Default = true, Callback = ApplyGlass })
StyleBox:AddToggle("GlassFrost", { Text = "Frost blur", Default = true, Callback = ApplyGlass })
StyleBox:AddSlider("GlassClarity", {
    Text = "Clarity",
    Default = 45,
    Min = 20,
    Max = 70,
    Rounding = 0,
    Suffix = "%",
    Callback = ApplyGlass,
})
StyleBox:AddToggle("AccentGradient", {
    Text = "Two-color accent",
    Default = false,
    Callback = function(V)
        Library:SetAccentGradient(V and Color3.fromRGB(196, 130, 255) or nil)
    end,
})
StyleBox:AddToggle("CompactMode", {
    Text = "Compact mode",
    Default = false,
    Callback = function(V)
        Library:SetCompact(V)
    end,
})
StyleBox:AddButton({
    Text = "Open Command Palette",
    Icon = "search",
    Func = function()
        Library:OpenPalette()
    end,
})
StyleBox:AddButton({
    Text = "Refresh Player Table",
    Func = function()
        RefreshPlayers()
        Console:Log("Player list refreshed", "success")
    end,
})

-- Favorites tab, right-click / long-press menu, Ctrl+P, tab drop, floating toolbar
Library:EnableExtras(Window)

SaveManager:LoadAutoloadConfig()

ApplyGlass()
if Toggles.CompactMode.Value then
    Library:SetCompact(true)
end

Library:Alert({
    Text = "<b>Pluto Library v2.1</b> loaded — RightControl or Floating Orb to toggle!",
    Type = "Info",
    Duration = 4,
})
