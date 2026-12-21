--[[
    theme/Theme
    Pluto Library v2.0 Cosmic Midnight (#0D0E12 / #14151B / #89B1F8) theme engine.
    Full ThemeManager.lua contract:
      - Library:SetTheme, SetScheme, SetFont, AddToRegistry, UpdateColorsUsingRegistry
      - Library:SetBlur, SetBlurStrength, SetBlurIntensity (native Roblox UIBlur)
      - Library:SetCornerRadius, SetTransparency, SetShadow, SetGlow, SetHoverOutline
]]

local Library = require("core/Context")

local Theme = {}

local FONT_FAMILY = "rbxasset://fonts/families/GothamSSm.json"

Theme.Defaults = {
    BackgroundColor = Color3.fromRGB(11, 12, 16),    -- #0B0C10 deep cosmic canvas
    PanelColor = Color3.fromRGB(19, 21, 28),         -- #13151C borderless elevated cards & sidebar
    MainColor = Color3.fromRGB(28, 31, 42),          -- #1C1F2A interactive control fill
    AccentColor = Color3.fromRGB(137, 177, 248),     -- #89B1F8 signature Pluto sky-blue
    AccentDark = Color3.fromRGB(82, 122, 204),       -- deep sky gradient end
    AccentDim = Color3.fromRGB(28, 38, 58),          -- tinted switch track / active pill
    OutlineColor = Color3.fromRGB(34, 37, 48),       -- kept for ThemeManager compatibility
    FontColor = Color3.fromRGB(238, 240, 246),       -- #EEF0F6 crisp primary text
    MutedColor = Color3.fromRGB(126, 131, 152),      -- #7E8398 subtle descriptions
    Font = Font.new(FONT_FAMILY, Enum.FontWeight.Medium),

    RedColor = Color3.fromRGB(242, 86, 104),
    DestructiveColor = Color3.fromRGB(224, 62, 80),
    GreenColor = Color3.fromRGB(78, 216, 146),
    DarkColor = Color3.fromRGB(8, 9, 12),
    WhiteColor = Color3.fromRGB(255, 255, 255),

    WindowTransparency = 0,
    PanelTransparency = 0,
    ControlTransparency = 0,
    StrokeTransparency = 1,

    BackgroundImage = "",
}

Theme.Presets = {
    Default = {},
    Midnight = {
        BackgroundColor = Color3.fromRGB(10, 12, 18),
        PanelColor = Color3.fromRGB(16, 19, 28),
        MainColor = Color3.fromRGB(24, 28, 42),
        AccentColor = Color3.fromRGB(112, 156, 255),
        AccentDark = Color3.fromRGB(64, 102, 198),
        AccentDim = Color3.fromRGB(24, 34, 60),
    },
    Sakura = {
        AccentColor = Color3.fromRGB(248, 146, 186),
        AccentDark = Color3.fromRGB(196, 94, 138),
        AccentDim = Color3.fromRGB(54, 30, 44),
    },
    Emerald = {
        AccentColor = Color3.fromRGB(72, 218, 152),
        AccentDark = Color3.fromRGB(38, 152, 102),
        AccentDim = Color3.fromRGB(22, 48, 38),
    },
    Amethyst = {
        AccentColor = Color3.fromRGB(172, 128, 255),
        AccentDark = Color3.fromRGB(116, 76, 196),
        AccentDim = Color3.fromRGB(40, 28, 62),
    },
    Crimson = {
        AccentColor = Color3.fromRGB(242, 74, 92),
        AccentDark = Color3.fromRGB(168, 44, 60),
        AccentDim = Color3.fromRGB(48, 28, 33),
    },
    Amber = {
        AccentColor = Color3.fromRGB(255, 182, 72),
        AccentDark = Color3.fromRGB(190, 122, 34),
        AccentDim = Color3.fromRGB(54, 42, 24),
    },
    ["Tokyo Night"] = {
        BackgroundColor = Color3.fromRGB(20, 22, 32),
        PanelColor = Color3.fromRGB(26, 29, 44),
        MainColor = Color3.fromRGB(36, 40, 59),
        AccentColor = Color3.fromRGB(122, 162, 247),
        AccentDark = Color3.fromRGB(80, 114, 198),
        AccentDim = Color3.fromRGB(32, 42, 68),
    },
    Dracula = {
        BackgroundColor = Color3.fromRGB(26, 27, 38),
        PanelColor = Color3.fromRGB(34, 36, 50),
        MainColor = Color3.fromRGB(46, 49, 68),
        AccentColor = Color3.fromRGB(189, 147, 249),
        AccentDark = Color3.fromRGB(134, 92, 198),
        AccentDim = Color3.fromRGB(48, 38, 68),
    },
    Catppuccin = {
        BackgroundColor = Color3.fromRGB(24, 24, 37),
        PanelColor = Color3.fromRGB(30, 30, 46),
        MainColor = Color3.fromRGB(43, 44, 64),
        AccentColor = Color3.fromRGB(137, 180, 250),
        AccentDark = Color3.fromRGB(88, 128, 198),
        AccentDim = Color3.fromRGB(34, 44, 68),
    },
    ["Frost Light"] = {
        BackgroundColor = Color3.fromRGB(240, 243, 250),
        PanelColor = Color3.fromRGB(250, 251, 255),
        MainColor = Color3.fromRGB(228, 233, 245),
        OutlineColor = Color3.fromRGB(202, 210, 226),
        FontColor = Color3.fromRGB(24, 28, 38),
        MutedColor = Color3.fromRGB(104, 112, 132),
        AccentColor = Color3.fromRGB(68, 124, 242),
        AccentDark = Color3.fromRGB(44, 92, 196),
        AccentDim = Color3.fromRGB(214, 226, 252),
    },
}

Library.Scheme = table.clone(Theme.Defaults)
Library.Registry = {}
Library.Themes = Theme.Presets

local FontWeights = {
    FontBold = Enum.FontWeight.Bold,
    FontSemi = Enum.FontWeight.SemiBold,
    FontMedium = Enum.FontWeight.Medium,
    FontRegular = Enum.FontWeight.Regular,
    FontHeavy = Enum.FontWeight.Heavy,
}

local Aliases = {
    Red = "RedColor",
    Dark = "DarkColor",
    White = "WhiteColor",
}

function Theme.Get(Key: string): any
    local Weight = FontWeights[Key]
    if Weight then
        local Base: Font = Library.Scheme.Font
        return Font.new(Base.Family, Weight, Base.Style)
    end
    -- Dynamically derive AccentDark & AccentDim from active AccentColor so external ThemeManagers never leave stale blue
    if Key == "AccentDark" then
        local Acc: Color3 = Library.Scheme.AccentColor or Theme.Defaults.AccentColor
        return Library:GetDarkerColor(Acc):Lerp(Color3.new(0, 0, 0), 0.22)
    elseif Key == "AccentDim" then
        local Acc: Color3 = Library.Scheme.AccentColor or Theme.Defaults.AccentColor
        local Pan: Color3 = Library.Scheme.PanelColor or Theme.Defaults.PanelColor
        return Pan:Lerp(Acc, 0.18)
    end
    local Value = Library.Scheme[Key]
    if Value == nil and Aliases[Key] then
        Value = Library.Scheme[Aliases[Key]]
    end
    if Value == nil then
        Value = Theme.Defaults[Key] or (Aliases[Key] and Theme.Defaults[Aliases[Key]])
    end
    return Value
end

function Theme.Resolve(Value: any): any
    if typeof(Value) == "function" then return Value() end
    if typeof(Value) == "string" then return Theme.Get(Value) end
    return Value
end

local Listeners: { [() -> ()]: boolean } = {}

function Theme.Bind(Instance: Instance, Property: string, Value: any)
    local Entry = Library.Registry[Instance]
    if not Entry then
        Entry = {}
        Library.Registry[Instance] = Entry
        Instance.Destroying:Once(function() Library.Registry[Instance] = nil end)
    end
    Entry[Property] = Value
    local Resolved = Theme.Resolve(Value)
    if Resolved ~= nil then
        local Inst: any = Instance
        Inst[Property] = Resolved
    end
end

function Theme.Unbind(Instance: Instance, Property: string?)
    if not Property then Library.Registry[Instance] = nil; return end
    local Entry = Library.Registry[Instance]
    if Entry then
        Entry[Property] = nil
        if next(Entry) == nil then Library.Registry[Instance] = nil end
    end
end

function Theme.OnUpdate(Callback: () -> ()): () -> ()
    Listeners[Callback] = true
    return function() Listeners[Callback] = nil end
end

function Theme.Refresh()
    for Instance, Properties in Library.Registry do
        if not Instance or not Instance.Parent then
            Library.Registry[Instance] = nil
            continue
        end
        for Property, Value in Properties do
            local Resolved = Theme.Resolve(Value)
            if Resolved ~= nil then
                pcall(function()
                    local Inst: any = Instance
                    Inst[Property] = Resolved
                end)
            end
        end
    end
    for Callback in Listeners do
        task.spawn(Callback)
    end
end

function Library:AddToRegistry(Instance: Instance, Properties: { [string]: any })
    for Property, Value in Properties do Theme.Bind(Instance, Property, Value) end
end
function Library:RemoveFromRegistry(Instance: Instance) Theme.Unbind(Instance) end
function Library:UpdateColorsUsingRegistry() Theme.Refresh() end
function Library:SetScheme(Values: { [string]: any })
    for Key, Value in Values do self.Scheme[Key] = Value end
    Theme.Refresh()
end
function Library:SetTheme(Preset: string | { [string]: any })
    local Values = if typeof(Preset) == "table" then Preset else Theme.Presets[Preset]
    assert(Values, "Unknown theme preset: " .. tostring(Preset))
    local Fresh = table.clone(Theme.Defaults)
    Fresh.Font = self.Scheme.Font
    Fresh.BackgroundImage = self.Scheme.BackgroundImage
    Fresh.WindowTransparency = self.Scheme.WindowTransparency
    Fresh.PanelTransparency = self.Scheme.PanelTransparency
    Fresh.ControlTransparency = self.Scheme.ControlTransparency
    for Key, Value in Values do Fresh[Key] = Value end
    self.Scheme = Fresh
    Theme.Refresh()
end
Library.ApplyThemePreset = Library.SetTheme
function Theme.ApplyPreset(Preset: string | { [string]: any })
    Library:SetTheme(Preset)
end

function Library:SetFont(FontFace: Font | Enum.Font | string)
    if typeof(FontFace) == "EnumItem" then FontFace = Font.fromEnum(FontFace :: Enum.Font)
    elseif typeof(FontFace) == "string" then FontFace = Font.new(FontFace :: string, Enum.FontWeight.Medium) end
    self.Scheme.Font = FontFace
    Theme.Refresh()
end
function Library:GetBetterColor(Color: Color3, Add: number): Color3
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, S, math.clamp(V + Add / 255, 0, 1))
end
function Library:GetLighterColor(Color: Color3): Color3 return self:GetBetterColor(Color, 14) end
function Library:GetDarkerColor(Color: Color3): Color3 return self:GetBetterColor(Color, -22) end

--// UI Transparency, Native UIBlur, CornerRadius, Glow, HoverOutline & Shadow \\--
Library.UITransparency = 0
Library.BlurEnabled = false
Library.BlurStrength = "Heavy"
Library.BlurIntensity = 75
Library.ShowShadow = true
Library._UIBlurs = {}
Library._Shadows = {}
Library._Corners = {}

local function ResolveBlurStrength(Strength: any): any
    if typeof(Strength) == "EnumItem" then return Strength end
    local Ok, BlurEnum = pcall(function() return (Enum :: any).UIBlurStrength end)
    if not Ok or not BlurEnum then return nil end

    local Map = { Low = "Light", Light = "Light", Medium = "Medium", High = "Heavy", Heavy = "Heavy" }
    local Wanted = if typeof(Strength) == "string" then (Map[Strength] or Strength) else "Medium"

    local FoundOk, Direct = pcall(function() return BlurEnum[Wanted] end)
    if FoundOk and Direct then return Direct end

    local ItemsOk, Items = pcall(function() return BlurEnum:GetEnumItems() end)
    if ItemsOk and typeof(Items) == "table" and #Items > 0 then
        local Lower = string.lower(Wanted)
        for _, Item in Items do
            if string.lower(Item.Name) == Lower then return Item end
        end
        return Items[math.min(2, #Items)]
    end
    return nil
end

-- Detect once whether native Roblox UIBlur (Beta) is available on this client
local HasNativeUIBlur = pcall(function()
    local Test = Instance.new("UIBlur")
    Test:Destroy()
end)
Library.HasNativeUIBlur = HasNativeUIBlur

local StrengthAlphaBonus = {
    Light = 0.06,
    Low = 0.06,
    Medium = 0.14,
    Heavy = 0.22,
    High = 0.22,
}

local function ComputeFallbackGlassAlpha(): number
    local Intensity = math.clamp((Library.BlurIntensity or 75) / 100, 0, 1)
    local StrengthKey = tostring(Library.BlurStrength or "Medium")
    local Bonus = StrengthAlphaBonus[StrengthKey] or 0.14
    -- Smooth frosted translucency range: 0.10 (light) up to 0.48 (heavy 100%)
    return math.clamp(0.08 + Intensity * 0.22 + Bonus * Intensity, 0.08, 0.50)
end

function Library:SetTransparency(Alpha: number)
    local Clamped = math.clamp(tonumber(Alpha) or 0, 0, 0.85)
    Library.UITransparency = Clamped
    Library.Scheme.WindowTransparency = Clamped
    Library.Scheme.PanelTransparency = math.clamp(Clamped * 0.82, 0, 0.78)
    Library.Scheme.ControlTransparency = math.clamp(Clamped * 0.52, 0, 0.65)
    Theme.Refresh()
end

function Theme.RegisterUIBlur(Parent: GuiObject): Instance?
    if not HasNativeUIBlur then
        return nil
    end
    local Ok, Blur = pcall(Instance.new, "UIBlur")
    if not Ok or not Blur then return nil end
    pcall(function()
        local B: any = Blur
        B.Enabled = Library.BlurEnabled == true
        local S = ResolveBlurStrength(Library.BlurStrength)
        if S then B.Strength = S end
        B.Transparency = math.clamp(1 - (Library.BlurIntensity or 75) / 100, 0, 0.9)
    end)
    Blur.Parent = Parent
    table.insert(Library._UIBlurs, Blur)
    return Blur
end

function Theme.SyncBlur()
    if not HasNativeUIBlur then
        -- Frosted transparency fallback for non-beta Roblox clients
        if Library.BlurEnabled and not Library.Unloaded then
            Library:SetTransparency(ComputeFallbackGlassAlpha())
        end
        return
    end
    local StrengthItem = ResolveBlurStrength(Library.BlurStrength)
    local BlurT = math.clamp(1 - (Library.BlurIntensity or 75) / 100, 0, 0.9)
    for i = #Library._UIBlurs, 1, -1 do
        local Blur = Library._UIBlurs[i]
        if not Blur or not Blur.Parent then
            table.remove(Library._UIBlurs, i)
        else
            pcall(function()
                local B: any = Blur
                B.Enabled = Library.BlurEnabled == true and not Library.Unloaded
                if StrengthItem then B.Strength = StrengthItem end
                B.Transparency = BlurT
            end)
        end
    end
end

function Theme.DestroyBlur()
    for i = #Library._UIBlurs, 1, -1 do
        local Blur = table.remove(Library._UIBlurs, i)
        if Blur and Blur.Parent then Blur:Destroy() end
    end
end

function Library:SetBlur(Enabled: boolean, Strength: any?)
    Library.BlurEnabled = Enabled == true
    if Strength ~= nil then Library.BlurStrength = Strength end
    if not HasNativeUIBlur then
        if Library.BlurEnabled then
            Library:SetTransparency(ComputeFallbackGlassAlpha())
        else
            Library:SetTransparency(0)
        end
        return
    end
    if Library.BlurEnabled and (Library.UITransparency or 0) < 0.12 then
        Library:SetTransparency(0.22)
    elseif not Library.BlurEnabled and math.abs((Library.UITransparency or 0) - 0.22) < 0.01 then
        Library:SetTransparency(0)
    end
    Theme.SyncBlur()
end

function Library:SetBlurStrength(Strength: any)
    Library.BlurStrength = Strength or "Medium"
    Theme.SyncBlur()
end

function Library:SetBlurIntensity(Intensity: number)
    Library.BlurIntensity = math.clamp(tonumber(Intensity) or 75, 0, 100)
    if Library.BlurEnabled then
        if not HasNativeUIBlur then
            Library:SetTransparency(ComputeFallbackGlassAlpha())
            return
        end
        local Alpha = math.clamp((Library.BlurIntensity / 100) * 0.35, 0.08, 0.45)
        Library:SetTransparency(Alpha)
    end
    Theme.SyncBlur()
end

function Library:SetCornerRadius(Radius: number)
    local R = math.clamp(tonumber(Radius) or 12, 0, 24)
    Library.CornerRadius = R
    for i = #Library._Corners, 1, -1 do
        local Entry = Library._Corners[i]
        if not Entry.Corner or not Entry.Corner.Parent then
            table.remove(Library._Corners, i)
        else
            Entry.Corner.CornerRadius = UDim.new(0, math.max(0, math.floor(R * (Entry.Scale or 1) + 0.5)))
        end
    end
end

function Library:SetShadow(Enabled: boolean)
    Library.ShowShadow = Enabled == true
    for i = #Library._Shadows, 1, -1 do
        local S = Library._Shadows[i]
        if not S or not S.Parent then
            table.remove(Library._Shadows, i)
        else
            if S:IsA("GuiObject") then
                S.Visible = Library.ShowShadow
            else
                pcall(function()
                    local ShadowObj: any = S
                    ShadowObj.Enabled = Library.ShowShadow
                end)
            end
        end
    end
end

function Library:SetGlow(Enabled: boolean)
    Library.GlowEnabled = Enabled == true
    Theme.Refresh()
end

function Library:SetHoverOutline(Enabled: boolean)
    Library.HoverOutline = Enabled == true
    Theme.Refresh()
end

return Theme
