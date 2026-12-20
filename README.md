# Pluto Library

A modern, dark, modular Roblox UI library built on [Obsidian](https://github.com/deividcomsono/Obsidian)'s architecture and API conventions, featuring grouped sidebar navigation, live breadcrumbs, horizontal category cards, a 3-column expandable module grid, and drop-in `SaveManager` & `ThemeManager` addons.

## Highlights

- **Grouped Sidebar Navigation** — Organize tabs under section headers (`Core`, `World`, `Data`, `System`) with Lucide icons, active pills, auto/manual badge counters, and a bottom profile/status footer card.
- **Top Breadcrumb & Live Search Bar** — Displays `Tab > Category` breadcrumbs alongside instant fuzzy search filtering across modules and groupbox elements.
- **Horizontal Category / SubTab Strip** — Add categories (`Combat`, `Movement`, `Player`, `Render`, `Misc`) with icons and automatic module counters.
- **3-Column Masonry Module Grid** — Expandable module cards with pin-to-top, smooth pill toggle switches, descriptions, quick keybind badges, and nested settings drawers.
- **Obsidian-Compatible Groupbox API** — Supports `AddGroupbox`, `AddLeftGroupbox`, `AddRightGroupbox`, `AddLeftTabbox`, and `AddRightTabbox` so existing scripts and addons work seamlessly.
- **Top-Slide Frosted Loading Card** — Slides smoothly from the top with Roblox `UIBlur` applied only to the card backdrop while keeping your `Logo` / `Icon` / `Image` crisp and unblurred, revealing the main UI once loading finishes.
- **Native Roblox `UIBlur` & 26 Themes** — Live frosted-glass blur toggle (`Light` / `Medium` / `Heavy`), smooth animated theme transitions, corner radius slider, and 26 built-in themes (`Default`, `Midnight`, `Sakura`, `Emerald`, `Amethyst`, `Crimson`, `Amber`, `Frost Light`, `Obsidian`, `Tokyo Night`, `Dracula`, `Catppuccin`, and more).
- **Mobile & Touch Ready** — Responsive 3/2/1-column module grid, visible touch + mouse corner resize handle, and draggable mobile toggle button with tap-vs-drag protection.
- **Full Control Suite** — Checkboxes, Pill Toggles, Gradient Sliders with circular dot knobs (and right-click precision typing), Searchable Single/Multi Dropdowns, Inputs, Buttons/SubButtons, Labels, Dividers, Dependency Boxes, KeyPickers (Toggle/Hold/Always + Keybinds HUD), and Floating HSV + Alpha ColorPickers.
- **Bundled Addons** — `addons/ThemeManager.lua` (Pluto default dark `#89B1F8` theme + 25 additional themes + `UIBlur` controls + WCAG contrast checks) and `addons/SaveManager.lua` (JSON config save/load/autoload + module pin persistence).

## Repository Structure

```text
Pluto Library/
├── Library.lua             # Core Pluto UI Library
├── Library.d.luau          # Luau type definitions
├── Example.lua             # Complete showcase script
├── init.luau               # Module entrypoint (Wally / Rojo)
├── addons/
│   ├── SaveManager.lua     # Config persistence addon
│   └── ThemeManager.lua    # Theme & font customization addon
├── assets/                 # UI textures (SaturationMap, TransparencyTexture, CheckIcon, LoadingIcon)
├── .vscode/                # Luau-LSP globals & settings
├── wally.toml              # Wally package manifest
├── rokit.toml              # Rokit toolchain config
├── selene.toml             # Selene linter config
├── UNC.yml                 # Selene custom std definitions
├── .stylua.toml            # StyLua formatting config
├── CHANGELOG.md
└── LICENSE
```

## Quick Start

Upload this folder to your GitHub repository, then load it in your script:

```lua
local repo = "https://raw.githubusercontent.com/Ser1771/Pluto-Library/main/"

local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Window = Library:CreateWindow({
    Title = "Pluto",
    Size = UDim2.fromOffset(920, 610),
    Center = true,
    AutoShow = true,
    Profile = {
        Enabled = true,
        Subtitle = "UID: 12",
        Badge = "Beta",
    },
})

local ModulesTab = Window:AddTab({
    Name = "Modules",
    Icon = "layout-grid",
    Section = "Core",
    AutoBadge = true,
    SubTabs = true,
})

local Combat = ModulesTab:AddCategory({ Name = "Combat", Icon = "skull" })

local QuickPotion = Combat:AddModule("QuickPotion", {
    Name = "QuickPotion",
    Description = "Uses helpful potions automatically when health drops.",
    Default = true,
    Expanded = true,
})

QuickPotion:AddCheckbox("OnlyActive", {
    Text = "Only in Active Fight",
    Description = "Only triggers during active encounters.",
    Default = true,
})

QuickPotion:AddSlider("HealthThreshold", {
    Text = "Health Threshold",
    Description = "Health percentage to trigger potion usage.",
    Default = 54.8,
    Min = 5,
    Max = 100,
    Rounding = 1,
    Suffix = "%",
})

QuickPotion:AddKeyPicker("QuickPotionBind", {
    Text = "Keybind",
    Description = "Key to toggle QuickPotion.",
    Default = "X",
    SyncToggleState = true,
})
```

See [Example.lua](./Example.lua) for a full demo including `ThemeManager`, `SaveManager`, all control types, notifications, and settings.

## Default Theme Palette

| Token | Hex | Role |
|---|---|---|
| `BackgroundColor` | `#0D0E12` | Main window canvas |
| `MainColor` | `#14151B` | Module cards, groupboxes, category cards |
| `AccentColor` | `#89B1F8` | Active toggles, checkboxes, slider fill, icons, badges |
| `OutlineColor` | `#222530` | Borders and subtle dividers |
| `FontColor` | `#EEF0F6` | Primary text |

## Credits & License

Architecture, addon conventions, and asset helpers adapted from [Obsidian UI Library](https://github.com/deividcomsono/Obsidian) (MIT License).
Licensed under the [MIT License](./LICENSE).
