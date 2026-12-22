--[[
    features/SettingsTab
    One-line Built-In Settings Tab (Window:AddSettingsTab):
      - Left Column: UI Blur, Blur Strength, Blur Intensity, UI Transparency,
        Corner Radius, Window Shadow, Ambient Glow, Hover Outlines, Descartes
        Drag Guides, Page Strip Style, Floating Toggle Orb, Keybinds HUD,
        Custom Cursor, DPI Scale, and Hold-to-Unload button.
      - Right Column: ThemeManager integration (when passed) or Built-In Quick Themes.
]]

local Library = require("core/Context")
local Screen = require("render/Screen")
local Cursor = require("overlay/Cursor")
local Theme = require("theme/Theme")

local SettingsTab = {}

function SettingsTab.Attach(Window: any)
    function Window:AddSettingsTab(Info: {
        Name: string?,
        Icon: string?,
        Section: string?,
        ThemeManager: any?,
    }?)
        local Cfg = Info or {}
        local Tab = Window:AddTab({
            Name = Cfg.Name or "Settings",
            Icon = Cfg.Icon or "settings",
            Section = Cfg.Section or "System",
        })

        local UIBox = Tab:AddLeftGroupbox("Interface & Visuals", "sliders-horizontal")

        UIBox:AddToggle("Pluto_UIBlur", {
            Text = "Native UIBlur",
            Description = "Applies Roblox UIBlur directly to UI panels.",
            Default = Library.BlurEnabled == true,
            Callback = function(V)
                Library:SetBlur(V, Library.BlurStrength)
            end,
        })

        UIBox:AddDropdown("Pluto_BlurStrength", {
            Text = "Blur Strength",
            Values = { "Light", "Medium", "Heavy" },
            Default = Library.BlurStrength or "Heavy",
            Callback = function(V)
                Library:SetBlurStrength(V)
            end,
        })

        UIBox:AddSlider("Pluto_BlurIntensity", {
            Text = "Blur Intensity",
            Default = Library.BlurIntensity or 75,
            Min = 0,
            Max = 100,
            Rounding = 0,
            Suffix = "%",
            Callback = function(V)
                Library:SetBlurIntensity(V)
            end,
        })

        UIBox:AddSlider("Pluto_Transparency", {
            Text = "UI Transparency",
            Default = math.floor((Library.UITransparency or 0) * 100),
            Min = 0,
            Max = 80,
            Rounding = 0,
            Suffix = "%",
            Callback = function(V)
                Library:SetTransparency(V / 100)
            end,
        })

        UIBox:AddSlider("Pluto_CornerRadius", {
            Text = "Corner Radius",
            Default = Library.CornerRadius or 12,
            Min = 0,
            Max = 20,
            Rounding = 0,
            Suffix = "px",
            Callback = function(V)
                Library:SetCornerRadius(V)
            end,
        })

        UIBox:AddToggle("Pluto_Shadow", {
            Text = "Window Shadow",
            Default = Library.ShowShadow ~= false,
            Callback = function(V)
                Library:SetShadow(V)
            end,
        })

        UIBox:AddToggle("Pluto_Glow", {
            Text = "Ambient Glow",
            Default = Library.GlowEnabled ~= false,
            Callback = function(V)
                Library:SetGlow(V)
            end,
        })

        UIBox:AddToggle("Pluto_HoverOutline", {
            Text = "Hover Outlines",
            Default = Library.HoverOutline == true,
            Callback = function(V)
                Library:SetHoverOutline(V)
            end,
        })

        UIBox:AddToggle("Pluto_DragGuides", {
            Text = "Descartes Drag Guides",
            Description = "Shows X/Y alignment axes & coordinates when dragging.",
            Default = Library.ShowDragGuides ~= false,
            Callback = function(V)
                Library.ShowDragGuides = V
            end,
        })

        UIBox:AddDropdown("Pluto_PageStyle", {
            Text = "Page Strip Style",
            Values = { "Default", "IconOnly", "TextOnly" },
            Default = Window.PageStyle or "Default",
            Callback = function(V)
                Window:SetPageStyle(V)
            end,
        })

        UIBox:AddToggle("Pluto_FloatingOrb", {
            Text = "Floating Toggle Orb",
            Default = true,
            Callback = function(V)
                Window:SetFloatingToggleVisible(V)
            end,
        })

        UIBox:AddToggle("Pluto_KeybindHUD", {
            Text = "Keybinds HUD",
            Default = Library.ShowKeybindFrame == true,
            Callback = function(V)
                if Library.KeybindMenu and Library.KeybindMenu.SetVisible then
                    Library.KeybindMenu:SetVisible(V)
                end
            end,
        })

        UIBox:AddToggle("Pluto_CustomCursor", {
            Text = "Custom Cursor",
            Default = Library.ShowCustomCursor == true,
            Callback = function(V)
                Library.ShowCustomCursor = V
                Cursor.SetEnabled(V and Library.Toggled)
            end,
        })

        UIBox:AddDropdown("Pluto_DPIScale", {
            Text = "DPI Scale",
            Values = { "75%", "85%", "100%", "115%", "125%", "150%" },
            Default = "100%",
            Callback = function(V)
                local Clean = string.gsub(tostring(V), "%%", "")
                local Num = tonumber(Clean) or 100
                Library:SetDPIScale(Num)
            end,
        })

        UIBox:AddHoldButton({
            Text = "Hold to Unload Pluto",
            HoldDuration = 1.2,
            Risky = true,
            Func = function()
                Library:Unload()
            end,
        })

        -- Right Column: External ThemeManager OR Built-in Quick Themes
        if Cfg.ThemeManager and Cfg.ThemeManager.ApplyToGroupbox then
            local ThemeBox = Tab:AddRightGroupbox("Themes", "palette")
            Cfg.ThemeManager:ApplyToGroupbox(ThemeBox)
        else
            local ThemeBox = Tab:AddRightGroupbox("Quick Themes", "palette")
            local Names = {}
            for K in Theme.Presets do table.insert(Names, K) end
            table.sort(Names)
            ThemeBox:AddList("Pluto_QuickTheme", {
                Text = "Select Theme",
                Values = Names,
                Default = "Default",
                MaxHeight = 260,
                Callback = function(Name)
                    Library:SetTheme(Name)
                end,
            })
        end

        return Tab
    end
end

return SettingsTab
