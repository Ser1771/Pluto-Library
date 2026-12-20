# Changelog

All notable changes to **Pluto Library** will be documented in this file.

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
