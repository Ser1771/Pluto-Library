# Changelog

All notable changes to **Pluto Library** will be documented in this file.

## [1.3.0] - 2026-12-20

### Added
- **iPhone / macOS Control Center Capsule Sliders**: Thick full-pill track with vibrant accent gradient fill, embedded circular white thumb, bouncy `Back.Out` animations, and subtle vertical swell while dragging.
- **Floating Circular Toggle Orb (PC & Mobile)**: Frosted glass circle with accent emblem, live status dot, smooth dragging, bouncy tap feedback, and automatic bouncy edge-snapping to the nearest left/right screen edge (`ShowFloatingToggle`, `Library:SetFloatingToggleVisible`).
- **Dropdown Rework**:
  - **Sticky Attachment**: Dropdown list locks dynamically to the dropdown button frame every render step so scrolling/dragging never detaches it.
  - **Icon Values**: Supports `Values = { { Icon = "...", Value = "...", Display = "..." } }` (falls back to `Value` when `Display` is omitted) alongside plain strings.
  - **Expandable Grid Modal**: Built-in expand button (`maximize-2`) opens a centered frosted Grid Modal with live search, **Select All**, **Unselect All / Clear**, selection counter, and responsive icon tile cards.
- **Refined UI Gradients**: Added subtle theme-reactive depth gradients on `MainFrame`, `Sidebar`, slider fills, and floating toggle orb.
- **Clean Chevron-Only Page Scroll Navigation**: Replaced boxed scroll buttons with clean borderless `chevron-left` / `chevron-right` icons with bouncy hover feedback.

## [1.2.0] - 2026-12-20

### Added
- **Collapsible Search Circle**: Search collapses into a sleek circular icon button in the TopBar when unused and smoothly expands into a pill search bar when clicked.
- **Top-Right Player Avatar Quick-Menu**: Moved player profile out of the bottom-left sidebar into a circular avatar button right next to Search; clicking opens a frosted quick-settings popover with **Anonymous Mode** (hides avatar/name/UID), **Window Blur** toggle, **Blur Intensity** slider, and **Hide Menu**.
- **`Tab:AddPage` + Page Strip Variants & Horizontal Scroll**: Moved page strip higher with smooth horizontal scrolling + auto scroll arrows (`‹` / `›`) so cards never truncate, plus `"Default"`, `"IconOnly"`, and `"TextOnly"` styles (`Tab:SetPageStyle` / `Window:SetPageStyle`).
- **Blur Intensity Slider (`0%–100%`)**: Controls `UIBlur.Transparency`, `Strength`, glass translucency, and dual-pass heavy frosted blur at high intensities (`Library:SetBlurIntensity`).
- **Window Edge Resizing + Auto-Hiding Corner Grip**: Resize from Right, Bottom, Left edges (with subtle hover/drag glow strip) or bottom-right corner grip which auto-fades out when idle.

### Fixed
- **Full Theme Switching Bug (`ColorPicker:SetValue`)**: Fixed `ColorPicker:SetValue` failing when `ThemeManager` passed `Color3` values (previously leaving themes like Sakura half-applied). All 26 themes now smoothly animate every element across the entire window.
- **Borderless Chrome**: Removed harsh divider lines between TopBar/Main and Sidebar/Main for a cleaner seamless look.
- **Dropdown Blur Readability**: Gave dropdown popovers a high-contrast dark frosted surface (`0.03–0.05` opacity) so items remain razor-sharp even with heavy `UIBlur` enabled.

## [1.1.0] - 2026-12-20

### Added
- **Top-Slide Frosted Loading Card (`Library:CreateLoading` / `Window.Loading`)**: Slides down from the top of the screen with `UIBlur` applied strictly to the card backdrop while keeping `Logo` / `Icon` / `Image` crisp and unblurred; main window appears smoothly once loading finishes.
- **Roblox `UIBlur` Support (`Library:SetBlur`, `Library:SetBlurStrength`)**: Native `UIBlur` toggle and `Light` / `Medium` / `Heavy` strength selector built into `ThemeManager`.
- **Slider Dot Knob**: Circular white thumb knob with accent ring and spring hover/drag scaling on all sliders.
- **New Curated Themes**: Added `Midnight`, `Sakura`, `Emerald`, `Amethyst`, `Crimson`, `Amber`, and `Frost Light` themes to `ThemeManager.lua`, plus live `Corner Radius` slider.
- **Responsive Module Grid**: Automatically reflows 3 -> 2 -> 1 columns when resizing narrow or viewing on mobile screens.
- **Visible Touch + Mouse Resize Handle**: Bottom-right diagonal resize grip (`move-diagonal-2`) working seamlessly on both touch and mouse devices, plus tap-vs-drag mobile toggle button protection.

### Fixed
- **Rounded Corner Bleed Bugs**: Fixed sidebar left corners, notification progress bar corners, and popover shadows poking outside rounded frames; added dynamic `Library:SetCornerRadius(radius)`.
- **Theme Switch Flicker & State Bugs**: Fixed toggles/switches/checkboxes fighting `Library.Registry` on theme switches and added coalesced smooth `0.30s` color tween animations across the entire UI.
- **Animations**: Added spring & quart micro-animations for sidebar active indicator bar, tab/category transitions, checkbox pop, toggle switches, dropdown expand, color picker pop-in, and dialogs.

## [1.0.0] - 2026-12-20

### Added
- Initial release of **Pluto Library**, built on Obsidian's core architecture and API conventions with a modern dark modular card interface.
- Grouped Sidebar Navigation (`AddSidebarSection`, `AddTab`, auto/manual badge counters, active pill highlight, bottom profile/UID footer card with status badge).
- Top Header Bar with live Breadcrumb trail (`Tab > Category`) and fuzzy Search Bar (`Search modules...`).
- Horizontal Category / SubTab Strip (`Tab:AddCategory` / `Tab:AddSubTab`) with automatic module counters and icons.
- 3-Column Masonry Module Grid (`AddModule`) featuring pin-to-top, smooth expandable settings drawers, pill toggle switches, descriptions, and quick keybind badges.
- Full Obsidian-compatible Groupbox & Tabbox API (`AddGroupbox`, `AddLeftGroupbox`, `AddRightGroupbox`, `AddLeftTabbox`, `AddRightTabbox`) for drop-in addon and script compatibility.
- Complete control suite with Title + Description layouts: Toggles, Checkboxes, Gradient Sliders (with right-click typing), Searchable Single/Multi Dropdowns, Inputs, Buttons/SubButtons, Labels, Dividers, Dependency Boxes, KeyPickers (with mode selector & HUD), and Floating HSV + Alpha ColorPickers with hex display.
- Notifications, Tooltips, Confirmation Dialogs, Watermark, Keybind HUD, DPI Scaling, Mobile Toggle Button, and Lucide icon support.
- Bundled `addons/SaveManager.lua` and `addons/ThemeManager.lua` adapted for Pluto Library.
