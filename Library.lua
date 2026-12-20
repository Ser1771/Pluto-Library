--[[
    Pluto UI Library v1.0.0
    Modern dark modular UI library for Roblox, built on Obsidian's core architecture and API.
    License: MIT
]]

local cloneref = (cloneref or clonereference or function(instance: any)
    return instance
end)

local CoreGui: CoreGui = cloneref(game:GetService("CoreGui"))
local Players: Players = cloneref(game:GetService("Players"))
local RunService: RunService = cloneref(game:GetService("RunService"))
local SoundService: SoundService = cloneref(game:GetService("SoundService"))
local UserInputService: UserInputService = cloneref(game:GetService("UserInputService"))
local TextService: TextService = cloneref(game:GetService("TextService"))
local Teams: Teams = cloneref(game:GetService("Teams"))
local TweenService: TweenService = cloneref(game:GetService("TweenService"))
local GuiService: GuiService = cloneref(game:GetService("GuiService"))

local getgenv = getgenv or function()
    return shared
end
local setclipboard = setclipboard or nil
local protectgui = protectgui or (syn and syn.protect_gui) or function() end
local gethui = gethui or function()
    return CoreGui
end

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

local Labels = {}
local Buttons = {}
local Toggles = {}
local Options = {}
local Modules = {}
local Tooltips = {}

--// Font Helpers \\--
local function GetDefaultFontFace(): Font
    local ok, font = pcall(function()
        return Font.fromEnum(Enum.Font.Gotham)
    end)
    if ok and font then
        return font
    end
    return Font.fromEnum(Enum.Font.SourceSans)
end

local function MakeWeightedFont(baseFont: Font, weight: Enum.FontWeight): Font
    local ok, weighted = pcall(function()
        return Font.new(baseFont.Family, weight, baseFont.Style)
    end)
    if ok and weighted then
        return weighted
    end
    return baseFont
end

--// Custom Image Asset Manager (Obsidian-compatible) \\--
local BaseURL = "https://raw.githubusercontent.com/Ser1771/Pluto-Library/refs/heads/main/"
local CustomImageManager = {}
local CustomImageManagerAssets = {
    TransparencyTexture = {
        RobloxId = 139785960036434,
        Path = "PlutoLibrary/assets/TransparencyTexture.png",
        URL = BaseURL .. "assets/TransparencyTexture.png",
        Id = nil,
    },
    SaturationMap = {
        RobloxId = 4155801252,
        Path = "PlutoLibrary/assets/SaturationMap.png",
        URL = BaseURL .. "assets/SaturationMap.png",
        Id = nil,
    },
    LoadingIcon = {
        RobloxId = 97544096941083,
        Path = "PlutoLibrary/assets/LoadingIcon.png",
        URL = BaseURL .. "assets/LoadingIcon.png",
        Id = nil,
    },
    CheckIcon = {
        RobloxId = 97682394690683,
        Path = "PlutoLibrary/assets/CheckIcon.png",
        URL = BaseURL .. "assets/CheckIcon.png",
        Id = nil,
    },
}

do
    local function RecursiveCreatePath(Path: string, IsFile: boolean?)
        if not isfolder or not makefolder then
            return
        end

        local Segments = Path:split("/")
        local TraversedPath = ""

        if IsFile then
            table.remove(Segments, #Segments)
        end

        for _, Segment in ipairs(Segments) do
            if not isfolder(TraversedPath .. Segment) then
                pcall(makefolder, TraversedPath .. Segment)
            end
            TraversedPath = TraversedPath .. Segment .. "/"
        end

        return TraversedPath
    end

    function CustomImageManager.AddAsset(AssetName: string, RobloxAssetId: number, URL: string, ForceRedownload: boolean?)
        if CustomImageManagerAssets[AssetName] ~= nil then
            error(string.format("Asset %q already exists", AssetName))
        end

        assert(typeof(RobloxAssetId) == "number", "RobloxAssetId must be a number")

        CustomImageManagerAssets[AssetName] = {
            RobloxId = RobloxAssetId,
            Path = string.format("PlutoLibrary/custom_assets/%s", AssetName),
            URL = URL,
            Id = nil,
        }

        CustomImageManager.DownloadAsset(AssetName, ForceRedownload)
    end

    function CustomImageManager.GetAsset(AssetName: string)
        local AssetData = CustomImageManagerAssets[AssetName]
        if not AssetData then
            return nil
        end

        if AssetData.Id then
            return AssetData.Id
        end

        local AssetID = string.format("rbxassetid://%s", tostring(AssetData.RobloxId))

        if getcustomasset and isfile and isfile(AssetData.Path) then
            local Success, NewID = pcall(getcustomasset, AssetData.Path)
            if Success and NewID then
                AssetID = NewID
            end
        end

        AssetData.Id = AssetID
        return AssetID
    end

    function CustomImageManager.DownloadAsset(AssetName: string, ForceRedownload: boolean?)
        if not getcustomasset or not writefile or not isfile then
            return false, "missing functions"
        end

        local AssetData = CustomImageManagerAssets[AssetName]
        if not AssetData then
            return false, "unknown asset"
        end

        RecursiveCreatePath(AssetData.Path, true)

        if ForceRedownload ~= true and isfile(AssetData.Path) then
            return true, nil
        end

        local success, errorMessage = pcall(function()
            writefile(AssetData.Path, game:HttpGet(AssetData.URL))
        end)

        return success, errorMessage
    end

    for AssetName, _ in CustomImageManagerAssets do
        task.spawn(CustomImageManager.DownloadAsset, AssetName)
    end
end

--// Library State \\--
local Library = {
    LocalPlayer = LocalPlayer,
    IsRobloxFocused = true,

    --// Device \\--
    DevicePlatform = nil,
    IsMobile = false,

    --// UI Roots \\--
    ScreenGui = nil,
    Floats = nil,
    Overlay = nil,
    Window = nil,
    WindowContainer = nil,

    --// Search \\--
    SearchText = "",
    Searching = false,
    GlobalSearch = false,

    --// Tabs \\--
    ActiveTab = nil,
    PreviousTab = nil,
    Tabs = {},
    TabButtons = {},

    --// Dependency Boxes \\--
    DependencyBoxes = {},

    --// Keybinds Frame \\--
    KeybindFrame = nil,
    KeybindContainer = nil,
    KeybindToggles = {},
    KeybindMenu = nil,

    --// Notifications \\--
    Notifications = {},
    NotifySide = "Right",
    NotifyTweenInfo = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),

    --// Dialogues \\--
    Dialogues = {},
    ActiveDialog = nil,

    --// Corners & Scales \\--
    Corners = {},
    SpecificCorners = {},
    Scales = {},

    --// Animations \\--
    TweenInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
    FastTweenInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
    SmoothTweenInfo = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
    ThemeTweenInfo = TweenInfo.new(0.30, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
    SpringTweenInfo = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
    BouncyTweenInfo = TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
    BounceEdgeTweenInfo = TweenInfo.new(0.44, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
    WindowAnimationInfo = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),

    Animations = {
        ToggleWindow = true,
        TabSwitch = true,
        Groupbox = true,
        Dropdown = true,
        KeyPicker = true,
        ColorPicker = true,
        ThemeChange = true,
    },

    --// Blur (Roblox UIBlur) & Glow \\--
    BlurEnabled = false,
    BlurStrength = "Heavy",
    BlurIntensity = 65, -- 0..100 slider controlling UIBlur.Transparency, Strength, glass opacity, and high-intensity dual-pass blur
    BlurInstances = {},
    BlurSupported = nil,
    GlowEnabled = true,
    GlowInstances = {},
    HoverOutline = false,
    AnonymousMode = false,

    --// Loading Card & Draggable Labels \\--
    ActiveLoading = nil,
    DraggableLabels = {},

    --// States \\--
    Toggled = false,
    Unloaded = false,

    --// Elements \\--
    Labels = Labels,
    Buttons = Buttons,
    Toggles = Toggles,
    Options = Options,
    Modules = Modules,

    --// Options \\--
    ToggleKeybind = Enum.KeyCode.RightControl,
    ShowToggleFrameInKeybinds = true,
    NotifyOnError = false,
    ShowCustomCursor = false,
    ForceCheckbox = false,

    --// Signals \\--
    Signals = {},
    UnloadSignals = {},

    OriginalMinSize = Vector2.new(300, 220),
    MinSize = Vector2.new(300, 220),
    DPIScale = 1,
    CornerRadius = 12,

    --// Scheme (Pluto Default Palette) \\--
    IsLightTheme = false,
    Scheme = {
        BackgroundColor = Color3.fromRGB(13, 14, 18),
        MainColor = Color3.fromRGB(20, 21, 27),
        AccentColor = Color3.fromRGB(137, 177, 248),
        OutlineColor = Color3.fromRGB(34, 37, 48),
        FontColor = Color3.fromRGB(238, 240, 246),
        Font = GetDefaultFontFace(),

        RedColor = Color3.fromRGB(240, 82, 82),
        DestructiveColor = Color3.fromRGB(220, 38, 38),
        DarkColor = Color3.fromRGB(0, 0, 0),
        WhiteColor = Color3.fromRGB(255, 255, 255),

        BackgroundImage = "",
    },

    --// Registry \\--
    Registry = {},

    --// Image Manager \\--
    ImageManager = CustomImageManager,

    --// Watermark \\--
    WatermarkFrame = nil,
    WatermarkLabel = nil,
}

if RunService:IsStudio() then
    Library.IsMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
else
    pcall(function()
        Library.DevicePlatform = UserInputService:GetPlatform()
    end)
    Library.IsMobile = (Library.DevicePlatform == Enum.Platform.Android or Library.DevicePlatform == Enum.Platform.IOS)
        or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
end
if Library.IsMobile then
    Library.OriginalMinSize = Vector2.new(360, 280)
    Library.MinSize = Vector2.new(360, 280)
end

--// Templates \\--
local Templates = {
    Frame = {
        BorderSizePixel = 0,
    },
    ImageLabel = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    },
    ImageButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
    },
    ScrollingFrame = {
        BorderSizePixel = 0,
    },
    TextLabel = {
        BorderSizePixel = 0,
        FontFace = "Font",
        RichText = true,
        TextColor3 = "FontColor",
    },
    TextButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
        FontFace = "Font",
        RichText = true,
        TextColor3 = "FontColor",
    },
    TextBox = {
        BorderSizePixel = 0,
        FontFace = "Font",
        Text = "",
        TextColor3 = "FontColor",
    },
    UIListLayout = {
        SortOrder = Enum.SortOrder.LayoutOrder,
    },
    UIStroke = {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    },

    Window = {
        Title = "Pluto",
        Footer = "UID: 1",
        Icon = nil,
        IconSize = UDim2.fromOffset(22, 22),

        Position = UDim2.fromOffset(60, 60),
        Size = UDim2.fromOffset(920, 610),
        SidebarWidth = 188,

        AutoShow = true,
        Center = true,
        Resizable = true,
        AlwaysOnTop = false,

        CornerRadius = 12,
        NotifySide = "Right",
        ShowCustomCursor = false,
        GlobalSearch = false,

        Font = Enum.Font.Gotham,
        ToggleKeybind = Enum.KeyCode.RightControl,

        ShowMobileButtons = true,
        ShowFloatingToggle = true,
        ForceMobileButtons = false,
        BackgroundImage = "",
        Blur = false,
        BlurStrength = "Heavy",
        BlurIntensity = 65,
        Glow = true,
        HoverOutline = false,
        PageStyle = "Default", -- "Default" | "IconOnly" | "TextOnly"

        Loading = {
            Enabled = false,
            Title = nil,
            Subtitle = "Initializing interface...",
            Logo = nil,
            Icon = nil,
            Image = nil,
            Blur = true,
            BlurStrength = "Heavy",
            Duration = 1.6,
            Steps = nil,
        },

        Profile = {
            Enabled = true,
            Name = nil,
            Subtitle = nil,
            Badge = "Beta",
            Avatar = nil,
        },
    },
    Loading = {
        Title = "Pluto",
        Subtitle = "Loading interface...",
        Logo = nil,
        Icon = nil,
        Image = nil,
        Blur = true,
        BlurStrength = "Heavy",
        Duration = 0,
        Steps = nil,
        Width = 320,
    },
    Groupbox = {
        Side = 1,
        Name = "Groupbox",
        IconName = nil,
        Description = nil,
        Visible = true,
        Collapsed = false,
        DisableCollapsing = false,
        MaxHeight = nil,
    },
    Module = {
        Name = "Module",
        Description = "",
        Default = false,
        Pinned = false,
        Expanded = false,
        Column = nil,
        Keybind = nil,
        KeybindMode = "Toggle",
        Disabled = false,
        Visible = true,
        Callback = function() end,
        Changed = function() end,
    },
    Toggle = {
        Text = "Toggle",
        Description = nil,
        Default = false,
        Callback = function() end,
        Changed = function() end,
        Risky = false,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
        DisabledTooltip = nil,
    },
    Input = {
        Text = "Input",
        Description = nil,
        Default = "",
        Finished = false,
        Numeric = false,
        ClearTextOnFocus = false,
        ClearTextOnBlur = false,
        Placeholder = "Type here...",
        AllowEmpty = true,
        EmptyReset = "---",
        Callback = function() end,
        Changed = function() end,
        VerifyValue = nil,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
    },
    Slider = {
        Text = "Slider",
        Description = nil,
        Default = 0,
        Min = 0,
        Max = 100,
        Rounding = 0,
        Prefix = "",
        Suffix = "",
        Callback = function() end,
        Changed = function() end,
        Disabled = false,
        Visible = true,
        AllowRightClickInput = true,
        Tooltip = nil,
    },
    Dropdown = {
        Text = nil,
        Description = nil,
        Placeholder = "Select Mode",
        Values = {},
        DisabledValues = {},
        ValueImages = {},
        Multi = false,
        Searchable = false,
        MaxVisibleDropdownItems = 7,
        SpecialType = nil,
        ExcludeLocalPlayer = false,
        AllowNull = false,
        Callback = function() end,
        Changed = function() end,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
    },
    KeyPicker = {
        Text = "Keybind",
        Description = nil,
        Default = "None",
        DefaultModifiers = {},
        Blacklisted = {},
        Whitelisted = {},
        Mode = "Toggle",
        Modes = { "Always", "Toggle", "Hold" },
        SyncToggleState = false,
        NoUI = false,
        Callback = function() end,
        ChangedCallback = function() end,
        Changed = function() end,
        Clicked = function() end,
    },
    ColorPicker = {
        Title = "Color",
        Description = nil,
        Default = Color3.fromRGB(137, 177, 248),
        Transparency = nil,
        Callback = function() end,
        Changed = function() end,
    },
    Dialog = {
        Title = "Dialog",
        Description = "Are you sure?",
        AutoDismiss = true,
        OutsideClickDismiss = true,
        FooterButtons = {},
    },
}

local SideIndex = {
    left = 1,
    right = 2,
}

--// Color & Scheme Helpers \\--
local SchemeReplaceAlias = {
    RedColor = "Red",
    WhiteColor = "White",
    DarkColor = "Dark",
}

local function BlendColor(a: Color3, b: Color3, alpha: number): Color3
    return a:Lerp(b, math.clamp(alpha, 0, 1))
end

local function OffsetColor(Color: Color3, Delta: number): Color3
    return Color3.fromRGB(
        math.clamp(math.floor(Color.R * 255 + Delta + 0.5), 0, 255),
        math.clamp(math.floor(Color.G * 255 + Delta + 0.5), 0, 255),
        math.clamp(math.floor(Color.B * 255 + Delta + 0.5), 0, 255)
    )
end

function Library:GetBetterColor(Color: Color3, Add: number): Color3
    Add = Add * (Library.IsLightTheme and -4 or 2)
    return OffsetColor(Color, Add)
end

function Library:GetLighterColor(Color: Color3): Color3
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, math.max(0, S * 0.88), math.min(1, V * 1.18 + 0.05))
end

function Library:GetDarkerColor(Color: Color3): Color3
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, S, V / 2)
end

local function GetSurfaceColor(): Color3
    return BlendColor(Library.Scheme.BackgroundColor, Library.Scheme.MainColor, 0.45)
end

local function GetElevatedColor(): Color3
    return BlendColor(Library.Scheme.MainColor, Library.Scheme.OutlineColor, 0.35)
end

local function GetSubtleBorderColor(): Color3
    return BlendColor(Library.Scheme.MainColor, Library.Scheme.OutlineColor, 0.7)
end

local function GetMutedTextColor(): Color3
    return BlendColor(Library.Scheme.FontColor, Library.Scheme.BackgroundColor, 0.48)
end

local function GetDimTextColor(): Color3
    return BlendColor(Library.Scheme.FontColor, Library.Scheme.BackgroundColor, 0.64)
end

local function GetAccentTintColor(): Color3
    return BlendColor(Library.Scheme.MainColor, Library.Scheme.AccentColor, 0.16)
end

local function GetSchemeValue(Index: any): any
    if typeof(Index) ~= "string" then
        return nil
    end

    if Index == "SurfaceColor" then
        return GetSurfaceColor()
    elseif Index == "ElevatedColor" then
        return GetElevatedColor()
    elseif Index == "SubtleBorderColor" then
        return GetSubtleBorderColor()
    elseif Index == "MutedFontColor" then
        return GetMutedTextColor()
    elseif Index == "DimFontColor" then
        return GetDimTextColor()
    elseif Index == "AccentTintColor" then
        return GetAccentTintColor()
    elseif Index == "FontMedium" then
        return MakeWeightedFont(Library.Scheme.Font, Enum.FontWeight.Medium)
    elseif Index == "FontSemiBold" then
        return MakeWeightedFont(Library.Scheme.Font, Enum.FontWeight.SemiBold)
    elseif Index == "FontBold" then
        return MakeWeightedFont(Library.Scheme.Font, Enum.FontWeight.Bold)
    end

    local Val = Library.Scheme[Index]
    if Val ~= nil then
        return Val
    end

    for Key, Alias in SchemeReplaceAlias do
        if Index == Alias then
            return Library.Scheme[Key]
        end
    end

    return nil
end

--// Basic Utilities \\--
local function Round(Value: number, Rounding: number): number
    assert(Rounding >= 0, "Rounding must be non-negative")
    if Rounding == 0 then
        return math.floor(Value + 0.5)
    end
    local Factor = 10 ^ Rounding
    return math.floor(Value * Factor + 0.5) / Factor
end

local function Trim(Text: string): string
    return (Text:gsub("^%s*(.-)%s*$", "%1"))
end

local function LowerText(Text: any): string
    return string.lower(tostring(Text or ""))
end

local function MatchesQuery(Text: any, Query: string): boolean
    if Query == "" then
        return true
    end
    local haystack = LowerText(Text)
    if haystack:find(Query, 1, true) then
        return true
    end
    -- Lightweight subsequence fuzzy match
    local qi = 1
    local qlen = #Query
    for i = 1, #haystack do
        if haystack:sub(i, i) == Query:sub(qi, qi) then
            qi += 1
            if qi > qlen then
                return true
            end
        end
    end
    return false
end

local function GetPlayers(ExcludeLocalPlayer: boolean?): { string }
    local Result = {}
    for _, Player in Players:GetPlayers() do
        if ExcludeLocalPlayer and Player == LocalPlayer then
            continue
        end
        table.insert(Result, Player.Name)
    end
    table.sort(Result)
    return Result
end

local function GetTeams(): { string }
    local Result = {}
    for _, Team in Teams:GetTeams() do
        table.insert(Result, Team.Name)
    end
    table.sort(Result)
    return Result
end

function Library:Validate(Table: { [string]: any }?, Template: { [string]: any }): { [string]: any }
    local Result = {}
    for Key, DefaultValue in Template do
        if typeof(DefaultValue) == "table" then
            Result[Key] = table.clone(DefaultValue)
        else
            Result[Key] = DefaultValue
        end
    end

    if typeof(Table) == "table" then
        for Key, Value in Table do
            if typeof(Value) == "table" and typeof(Result[Key]) == "table" and Key ~= "Values" and Key ~= "DisabledValues" and Key ~= "ValueImages" and Key ~= "FooterButtons" and Key ~= "Modes" and Key ~= "DefaultModifiers" and Key ~= "Blacklisted" and Key ~= "Whitelisted" then
                Result[Key] = Library:Validate(Value, Result[Key])
            else
                Result[Key] = Value
            end
        end
    end

    return Result
end

function Library:SafeCallback(Func: ((...any) -> ...any)?, ...: any)
    if typeof(Func) ~= "function" then
        return
    end
    local Success, Err = pcall(Func, ...)
    if not Success then
        if Library.NotifyOnError and Library.Notify then
            Library:Notify({
                Title = "Callback Error",
                Description = tostring(Err),
                Time = 5,
            })
        else
            warn("[Pluto Library] Callback error:", Err)
        end
    end
end

function Library:GiveSignal(Signal: RBXScriptConnection): RBXScriptConnection
    table.insert(Library.Signals, Signal)
    return Signal
end

function Library:OnUnload(Callback: () -> ())
    table.insert(Library.UnloadSignals, Callback)
end

function Library:GetTextBounds(Text: string, FontFace: Font?, Size: number, Width: number?): (number, number)
    local Params = Instance.new("GetTextBoundsParams")
    Params.Text = Text or ""
    Params.RichText = true
    Params.Font = FontFace or Library.Scheme.Font
    Params.Size = Size
    Params.Width = Width or 10000

    local ok, bounds = pcall(function()
        return TextService:GetTextBoundsAsync(Params)
    end)
    if ok and bounds then
        return bounds.X, bounds.Y
    end
    return #Params.Text * (Size * 0.55), Size
end

function Library:GetKeyString(KeyCode: any): string
    if typeof(KeyCode) == "EnumItem" then
        local Name = KeyCode.Name
        local ShortMap = {
            MouseButton1 = "MB1",
            MouseButton2 = "MB2",
            MouseButton3 = "MB3",
            LeftShift = "LShift",
            RightShift = "RShift",
            LeftControl = "LCtrl",
            RightControl = "RCtrl",
            LeftAlt = "LAlt",
            RightAlt = "RAlt",
            Return = "Enter",
            BackSpace = "Back",
            Space = "Space",
            Escape = "Esc",
            Unknown = "n/a",
        }
        return ShortMap[Name] or Name
    elseif typeof(KeyCode) == "string" then
        if KeyCode == "" or KeyCode == "None" or KeyCode == "Unknown" then
            return "n/a"
        end
        return KeyCode
    end
    return "n/a"
end

function Library:DropdownDivider(Title: string?)
    return { __PlutoDivider = true, Title = Title }
end

--// Instance Creator & Theme Registry \\--
local function FillInstance(Table: { [string]: any }, Inst: any)
    local ThemeProperties = Library.Registry[Inst] or {}

    for key, value in Table do
        if key == "Parent" then
            continue
        end

        if key ~= "Text" then
            local SchemeValue = GetSchemeValue(value)
            if SchemeValue ~= nil or typeof(value) == "function" then
                ThemeProperties[key] = value
                value = if SchemeValue ~= nil then SchemeValue else value()
            else
                ThemeProperties[key] = nil
            end
        end

        Inst[key] = value
    end

    if next(ThemeProperties) ~= nil then
        Library.Registry[Inst] = ThemeProperties
    end

    if Table.Parent ~= nil then
        Inst.Parent = Table.Parent
    end
end

local function New(ClassName: string, Properties: { [string]: any }): any
    local Inst = Instance.new(ClassName)

    if Templates[ClassName] then
        FillInstance(Templates[ClassName], Inst)
    end

    FillInstance(Properties, Inst)
    return Inst
end

function Library:AddToRegistry(Inst: Instance, Properties: { [string]: any })
    local Current = Library.Registry[Inst] or {}
    for Property, Value in Properties do
        Current[Property] = Value
    end
    Library.Registry[Inst] = Current
end

function Library:RemoveFromRegistry(Inst: Instance)
    Library.Registry[Inst] = nil
end

--// Roblox UIBlur Support \\--
local function ResolveBlurStrength(Strength: any): any
    local ok, enumObj = pcall(function()
        return (Enum :: any).UIBlurStrength
    end)
    if not ok or not enumObj then
        return nil
    end
    if typeof(Strength) == "EnumItem" then
        return Strength
    end
    local Key = tostring(Strength or "Medium")
    local okItem, item = pcall(function()
        return enumObj[Key]
    end)
    if okItem and item then
        return item
    end
    local okDef, def = pcall(function()
        return enumObj.Medium
    end)
    return okDef and def or nil
end

function Library:IsUIBlurSupported(): boolean
    if Library.BlurSupported ~= nil then
        return Library.BlurSupported
    end
    local ok, inst = pcall(function()
        local b = Instance.new("UIBlur" :: any)
        b:Destroy()
        return true
    end)
    Library.BlurSupported = (ok == true and inst == true)
    return Library.BlurSupported
end

function Library:AttachUIBlur(Target: GuiObject, Enabled: boolean?, Strength: any?, OpaqueTransparency: number?, BlurTransparency: number?, CreateBlurObj: boolean?, AllowDualBlur: boolean?)
    local Entry: any = {
        Target = Target,
        Blur = nil,
        ExtraBlur = nil,
        OpaqueTransparency = OpaqueTransparency or 0,
        BlurTransparency = BlurTransparency or 0.18,
        AllowDualBlur = AllowDualBlur == true,
        FixedOpacity = false,
    }

    if CreateBlurObj ~= false and Library:IsUIBlurSupported() then
        local ok, blurObj = pcall(function()
            local b = Instance.new("UIBlur" :: any)
            b.Name = "PlutoUIBlur"
            b.Enabled = Enabled == true
            local s = ResolveBlurStrength(Strength or Library.BlurStrength)
            if s ~= nil then
                (b :: any).Strength = s
            end
            (b :: any).Color = Color3.new(1, 1, 1)
            pcall(function()
                (b :: any).Transparency = math.clamp(1 - (Library.BlurIntensity / 100), 0, 0.85)
            end)
            b.Parent = Target
            return b
        end)
        if ok and blurObj then
            Entry.Blur = blurObj
        end

        -- Optional second UIBlur pass for extra-heavy frosted glass at high BlurIntensity (>= 70%)
        if Entry.AllowDualBlur then
            local ok2, blurObj2 = pcall(function()
                local b2 = Instance.new("UIBlur" :: any)
                b2.Name = "PlutoUIBlurExtra"
                b2.Enabled = (Enabled == true) and (Library.BlurIntensity >= 70)
                local heavy = ResolveBlurStrength("Heavy")
                if heavy ~= nil then
                    (b2 :: any).Strength = heavy
                end
                (b2 :: any).Color = Color3.new(1, 1, 1)
                pcall(function()
                    (b2 :: any).Transparency = math.clamp(1 - ((Library.BlurIntensity - 60) / 40), 0, 1)
                end)
                b2.Parent = Target
                return b2
            end)
            if ok2 and blurObj2 then
                Entry.ExtraBlur = blurObj2
            end
        end
    end

    table.insert(Library.BlurInstances, Entry)
    if Enabled then
        Target.BackgroundTransparency = Entry.BlurTransparency
    end
    return Entry
end

local function ApplyBlurState()
    local Enabled = Library.BlurEnabled
    local Intensity = math.clamp(tonumber(Library.BlurIntensity) or 65, 0, 100)
    local AlphaNorm = Intensity / 100

    -- Auto-scale strength if user hasn't forced a specific strength, or use current BlurStrength
    local EffectiveStrength = Library.BlurStrength
    if Intensity <= 30 then
        EffectiveStrength = "Light"
    elseif Intensity <= 65 then
        EffectiveStrength = "Medium"
    else
        EffectiveStrength = "Heavy"
    end
    local ResolvedStrength = ResolveBlurStrength(EffectiveStrength)
    local HeavyStrength = ResolveBlurStrength("Heavy")

    -- Map 0..100 intensity to UIBlur.Transparency (0 = strongest blur, 0.85 = subtle)
    local BlurTrans = math.clamp(0.82 * (1 - AlphaNorm), 0, 0.85)
    local UseDual = Enabled and Intensity >= 70
    local ExtraTrans = math.clamp(1 - ((Intensity - 65) / 35), 0, 1)

    for i = #Library.BlurInstances, 1, -1 do
        local Entry = Library.BlurInstances[i]
        if not Entry or not Entry.Target or not Entry.Target.Parent then
            table.remove(Library.BlurInstances, i)
            continue
        end
        if Entry.Blur and Entry.Blur.Parent then
            pcall(function()
                Entry.Blur.Enabled = Enabled and Intensity > 0
                if ResolvedStrength ~= nil then
                    Entry.Blur.Strength = ResolvedStrength
                end
                (Entry.Blur :: any).Transparency = BlurTrans
            end)
        end
        if Entry.ExtraBlur and Entry.ExtraBlur.Parent then
            pcall(function()
                Entry.ExtraBlur.Enabled = UseDual
                if HeavyStrength ~= nil then
                    Entry.ExtraBlur.Strength = HeavyStrength
                end
                (Entry.ExtraBlur :: any).Transparency = ExtraTrans
            end)
        end

        local TargetAlpha
        if not Enabled or Intensity <= 0 then
            TargetAlpha = Entry.OpaqueTransparency
        elseif Entry.FixedOpacity then
            TargetAlpha = Entry.BlurTransparency
        else
            -- Scale glass translucency smoothly with blur intensity so heavy blur really shines through
            TargetAlpha = Entry.OpaqueTransparency + (Entry.BlurTransparency - Entry.OpaqueTransparency) * math.clamp(0.45 + AlphaNorm * 0.75, 0.4, 1.2)
            TargetAlpha = math.clamp(TargetAlpha, 0, 1)
        end

        TweenService:Create(Entry.Target, Library.SmoothTweenInfo, {
            BackgroundTransparency = TargetAlpha,
        }):Play()
    end
end

function Library:SetBlur(Enabled: boolean, Strength: string?)
    Library.BlurEnabled = Enabled == true
    if Strength ~= nil then
        Library.BlurStrength = tostring(Strength)
        if Strength == "Light" then
            Library.BlurIntensity = 25
        elseif Strength == "Medium" then
            Library.BlurIntensity = 55
        elseif Strength == "Heavy" then
            Library.BlurIntensity = 85
        end
    end
    ApplyBlurState()
end

function Library:SetBlurStrength(Strength: string)
    Library.BlurStrength = tostring(Strength or "Heavy")
    if Library.BlurStrength == "Light" then
        Library.BlurIntensity = 25
    elseif Library.BlurStrength == "Medium" then
        Library.BlurIntensity = 55
    else
        Library.BlurIntensity = 85
    end
    ApplyBlurState()
end

function Library:SetBlurIntensity(Intensity: number)
    Library.BlurIntensity = math.clamp(tonumber(Intensity) or 65, 0, 100)
    if Library.BlurIntensity <= 30 then
        Library.BlurStrength = "Light"
    elseif Library.BlurIntensity <= 65 then
        Library.BlurStrength = "Medium"
    else
        Library.BlurStrength = "Heavy"
    end
    ApplyBlurState()
end

--// Coalesced Smooth Theme Updater \\--
local ThemeUpdateQueued = false
local ThemeUpdateInstant = false

local function PerformThemeUpdate(Instant: boolean)
    local H, S, V = Library.Scheme.BackgroundColor:ToHSV()
    Library.IsLightTheme = V > 0.55

    local ShouldAnimate = (not Instant) and (Library.Animations.ThemeChange ~= false)

    for Inst, Properties in Library.Registry do
        if not Inst or not Inst.Parent then
            Library.Registry[Inst] = nil
            continue
        end

        local TweenGoals: { [string]: any }? = nil
        for Property, Value in Properties do
            local Resolved
            if typeof(Value) == "function" then
                local ok, res = pcall(Value)
                if ok then
                    Resolved = res
                end
            else
                Resolved = GetSchemeValue(Value)
            end

            if Resolved ~= nil then
                if ShouldAnimate and typeof(Resolved) == "Color3" then
                    if not TweenGoals then
                        TweenGoals = {}
                    end
                    TweenGoals[Property] = Resolved
                else
                    pcall(function()
                        (Inst :: any)[Property] = Resolved
                    end)
                end
            end
        end

        if TweenGoals then
            pcall(function()
                TweenService:Create(Inst, Library.ThemeTweenInfo, TweenGoals):Play()
            end)
        end
    end

    -- Refresh custom visual callbacks once per element (Modules are also in Toggles, so skip double calls)
    for _, Toggle in Toggles do
        if Toggle.IsModule then
            if Toggle.UpdateVisuals then
                pcall(Toggle.UpdateVisuals, Toggle)
            end
        elseif Toggle.UpdateColors then
            pcall(Toggle.UpdateColors, Toggle)
        end
    end
    for _, Opt in Options do
        if Opt.UpdateColors then
            pcall(Opt.UpdateColors, Opt)
        end
    end
    if Library.Window and Library.Window._RefreshTabColors then
        pcall(Library.Window._RefreshTabColors)
    end
end

function Library:UpdateColorsUsingRegistry(Instant: boolean?)
    if Instant then
        ThemeUpdateInstant = true
        PerformThemeUpdate(true)
        ThemeUpdateQueued = false
        ThemeUpdateInstant = false
        return
    end
    if ThemeUpdateQueued then
        return
    end
    ThemeUpdateQueued = true
    task.defer(function()
        ThemeUpdateQueued = false
        if not Library.Unloaded then
            PerformThemeUpdate(ThemeUpdateInstant)
        end
        ThemeUpdateInstant = false
    end)
end

function Library:SetFont(FontFace: any)
    if typeof(FontFace) == "EnumItem" then
        FontFace = Font.fromEnum(FontFace)
    end
    Library.Scheme.Font = FontFace
    Library:UpdateColorsUsingRegistry()
end

function Library:SetBackgroundImage(Image: string | number)
    Library.Scheme.BackgroundImage = Image or ""
    if Library.Window and Library.Window.SetBackgroundImage then
        Library.Window:SetBackgroundImage(Image)
    end
    Library:UpdateColorsUsingRegistry()
end

function Library:AttachDPIScale(Inst: GuiObject, Multiplier: number?): UIScale
    local ScaleObj = New("UIScale", {
        Scale = Library.DPIScale * (Multiplier or 1),
        Parent = Inst,
    })
    table.insert(Library.Scales, ScaleObj)
    return ScaleObj
end

function Library:SetDPIScale(Scale: number)
    Scale = math.clamp(tonumber(Scale) or 1, 0.5, 2)
    Library.DPIScale = Scale
    for i = #Library.Scales, 1, -1 do
        local UIScaleObj = Library.Scales[i]
        if UIScaleObj and UIScaleObj.Parent then
            UIScaleObj.Scale = Scale
        else
            table.remove(Library.Scales, i)
        end
    end
end

--// Ambient Accent Glow Engine \\--
function Library:AttachGlow(Target: GuiObject, BaseTransparency: number?, Thickness: number?)
    local GlowStroke = New("UIStroke", {
        Name = "PlutoGlowStroke",
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = "AccentColor",
        Thickness = Thickness or 2.4,
        Transparency = Library.GlowEnabled and (BaseTransparency or 0.72) or 1,
        Parent = Target,
    })
    local Entry = {
        Stroke = GlowStroke,
        BaseTransparency = BaseTransparency or 0.72,
    }
    table.insert(Library.GlowInstances, Entry)
    return Entry
end

function Library:SetGlow(Enabled: boolean)
    Library.GlowEnabled = Enabled == true
    for i = #Library.GlowInstances, 1, -1 do
        local Entry = Library.GlowInstances[i]
        if not Entry or not Entry.Stroke or not Entry.Stroke.Parent then
            table.remove(Library.GlowInstances, i)
            continue
        end
        TweenService:Create(Entry.Stroke, Library.SmoothTweenInfo, {
            Transparency = Library.GlowEnabled and Entry.BaseTransparency or 1,
        }):Play()
    end
end

function Library:SetHoverOutline(Enabled: boolean)
    Library.HoverOutline = Enabled == true
    for _, Mod in Modules do
        if Mod.UpdateVisuals then
            pcall(Mod.UpdateVisuals, Mod)
        end
    end
end

--// Smooth Curved Accent Underline (Organic gentle wave under titles, like "Hub Overview") \\--
local function CreateCurvedUnderline(Parent: GuiObject, Width: number?, LayoutOrder: number?)
    local LineW = Width or 110
    local Holder = New("Frame", {
        Name = "PlutoCurvedUnderline",
        BackgroundTransparency = 1,
        LayoutOrder = LayoutOrder or 2,
        Size = UDim2.fromOffset(LineW, 8),
        ZIndex = (Parent.ZIndex or 4) + 1,
        Parent = Parent,
    })

    local Segments = 14
    local SegW = (LineW / Segments) + 2.4
    local function CurveY(t: number): number
        -- Gentle smooth hand-drawn arch + subtle S-wave (matches organic curved underline)
        return math.sin(t * math.pi) * -2.2 + math.sin(t * math.pi * 2) * 0.55 + 4.5
    end

    for i = 0, Segments - 1 do
        local t0 = i / Segments
        local t1 = (i + 1) / Segments
        local tm = (t0 + t1) * 0.5
        local x0, y0 = t0 * LineW, CurveY(t0)
        local x1, y1 = t1 * LineW, CurveY(t1)
        local xm, ym = (x0 + x1) * 0.5, (y0 + y1) * 0.5
        local angle = math.deg(math.atan2(y1 - y0, x1 - x0))
        -- Slight taper at ends for smooth brush stroke feel
        local thickness = (i == 0 or i == Segments - 1) and 2.2 or 2.8

        local Seg = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "AccentColor",
            Position = UDim2.fromOffset(xm, ym),
            Rotation = angle,
            Size = UDim2.fromOffset(SegW, thickness),
            ZIndex = Holder.ZIndex,
            Parent = Holder,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Seg })
        if tm > 0.55 then
            Library:AddToRegistry(Seg, {
                BackgroundColor3 = function()
                    return Library.Scheme.AccentColor:Lerp(Library:GetLighterColor(Library.Scheme.AccentColor), (tm - 0.55) / 0.45)
                end,
            })
            Seg.BackgroundColor3 = Library.Scheme.AccentColor:Lerp(Library:GetLighterColor(Library.Scheme.AccentColor), (tm - 0.55) / 0.45)
        end
    end

    return Holder
end

--// Icon System (Lucide via Molto / lucide-roblox-direct + clean fallbacks) \\--
local Icons: any = nil
local FetchIcons = false

function Library:GetIcon(IconName: any): any
    if not IconName then
        return nil
    end

    if typeof(IconName) == "number" then
        return { Url = "rbxassetid://" .. tostring(IconName), Custom = true }
    end

    if typeof(IconName) == "string" then
        if IconName:find("rbxassetid://") or IconName:find("rbxasset://") then
            return { Url = IconName, Custom = true }
        end
        if FetchIcons and Icons then
            local ok, icon = pcall(function()
                if Icons.GetAsset then
                    return Icons.GetAsset(IconName)
                elseif Icons.getAsset then
                    return Icons.getAsset(IconName)
                elseif Icons[IconName] then
                    return Icons[IconName]
                end
                return nil
            end)
            if ok and icon then
                return icon
            end
        end
    elseif typeof(IconName) == "table" then
        return IconName
    end

    return nil
end

function Library:SetIconModule(module: any)
    FetchIcons = true
    Icons = module
end

-- Try loading online Lucide icon provider asynchronously/safely without blocking offline usage
do
    local ok, mod = pcall(function()
        return (loadstring(game:HttpGet("https://raw.githubusercontent.com/notpoiu/Molto/refs/heads/main/source.lua")) :: any)()
    end)
    if ok and mod then
        pcall(function()
            if mod.SetProvider then
                mod.SetProvider("lucide")
            end
        end)
        Library:SetIconModule(mod)
    else
        local ok2, mod2 = pcall(function()
            return (loadstring(game:HttpGet("https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/refs/heads/main/source.lua")) :: any)()
        end)
        if ok2 and mod2 then
            Library:SetIconModule(mod2)
        end
    end
end

-- Clean Unicode fallback glyphs if Lucide network fetch is unavailable
local FallbackGlyphs = {
    ["layout-grid"] = "⊞",
    ["swords"] = "⚔",
    ["sword"] = "⚔",
    ["skull"] = "☠",
    ["rocket"] = "▲",
    ["user"] = "●",
    ["eye"] = "◉",
    ["camera"] = "◎",
    ["box"] = "◆",
    ["boxes"] = "❖",
    ["pin"] = "•",
    ["sliders-horizontal"] = "≡",
    ["settings"] = "⚙",
    ["palette"] = "◐",
    ["search"] = "⌕",
    ["chevron-down"] = "▾",
    ["chevron-left"] = "‹",
    ["chevron-right"] = "›",
    ["maximize-2"] = "⤢",
    ["move-diagonal-2"] = "⤢",
    ["check"] = "✓",
    ["x"] = "✕",
    ["folder"] = "▣",
    ["file-code"] = "</>",
    ["shopping-cart"] = "◈",
    ["bot"] = "◎",
    ["users"] = "◉",
    ["map-pin"] = "◉",
    ["shield"] = "◈",
    ["sparkles"] = "✦",
    ["pickaxe"] = "⛏",
    ["key"] = "⌘",
}

function Library:CreateIcon(IconNameOrData: any, Properties: { [string]: any }?, IsButton: boolean?): GuiObject
    local Icon = if typeof(IconNameOrData) == "table" then IconNameOrData else Library:GetIcon(IconNameOrData)
    local Props = Properties or {}

    if Icon and Icon.FontFace then
        local ClassName = if IsButton then "TextButton" else "TextLabel"
        local Merged: { [string]: any } = {
            BackgroundTransparency = 1,
            FontFace = Icon.FontFace,
            RichText = false,
            Text = Icon.Text,
            TextScaled = true,
            TextColor3 = Props.ImageColor3 or Props.TextColor3 or "FontColor",
            TextTransparency = Props.ImageTransparency or Props.TextTransparency or 0,
        }
        for k, v in Props do
            if k ~= "ImageColor3" and k ~= "ImageTransparency" then
                Merged[k] = v
            end
        end
        return New(ClassName, Merged)
    elseif Icon and Icon.Url then
        local ClassName = if IsButton then "ImageButton" else "ImageLabel"
        local Merged: { [string]: any } = {
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            Image = Icon.Url,
            ImageRectOffset = Icon.ImageRectOffset or Vector2.zero,
            ImageRectSize = Icon.ImageRectSize or Vector2.zero,
            ImageColor3 = Props.ImageColor3 or "FontColor",
            ImageTransparency = Props.ImageTransparency or 0,
        }
        for k, v in Props do
            if k ~= "TextColor3" and k ~= "TextTransparency" then
                Merged[k] = v
            end
        end
        return New(ClassName, Merged)
    else
        -- Clean fallback glyph when offline or icon not found
        local ClassName = if IsButton then "TextButton" else "TextLabel"
        local Glyph = if typeof(IconNameOrData) == "string" then (FallbackGlyphs[IconNameOrData] or "●") else "●"
        local Merged: { [string]: any } = {
            BackgroundTransparency = 1,
            FontFace = "FontSemiBold",
            Text = Glyph,
            TextSize = 13,
            TextColor3 = Props.ImageColor3 or Props.TextColor3 or "MutedFontColor",
            TextTransparency = Props.ImageTransparency or Props.TextTransparency or 0,
        }
        for k, v in Props do
            if k ~= "ImageColor3" and k ~= "ImageTransparency" then
                Merged[k] = v
            end
        end
        return New(ClassName, Merged)
    end
end

local function SetIconColor(IconObj: GuiObject?, ColorOrKey: any, Transparency: number?)
    if not IconObj then
        return
    end
    local Props: { [string]: any } = {}
    if IconObj:IsA("ImageLabel") or IconObj:IsA("ImageButton") then
        if ColorOrKey ~= nil then
            Props.ImageColor3 = ColorOrKey
        end
        if Transparency ~= nil then
            Props.ImageTransparency = Transparency
        end
    else
        if ColorOrKey ~= nil then
            Props.TextColor3 = ColorOrKey
        end
        if Transparency ~= nil then
            Props.TextTransparency = Transparency
        end
    end
    FillInstance(Props, IconObj)
end

--// Safe ScreenGui Setup \\--
local function SafeParentUI(Inst: Instance)
    local ok = pcall(function()
        protectgui(Inst)
        Inst.Parent = gethui()
    end)
    if not ok or not Inst.Parent then
        local ok2 = pcall(function()
            Inst.Parent = CoreGui
        end)
        if not ok2 or not Inst.Parent then
            Inst.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end
    end
end

local ScreenGui = New("ScreenGui", {
    Name = "PlutoLibrary",
    DisplayOrder = 100,
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
SafeParentUI(ScreenGui)
Library.ScreenGui = ScreenGui

local Floats = New("Frame", {
    Name = "Floats",
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    ZIndex = 20,
    Parent = ScreenGui,
})
Library.Floats = Floats

local Overlay = New("Frame", {
    Name = "Overlay",
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    ZIndex = 100,
    Parent = ScreenGui,
})
Library.Overlay = Overlay

-- Global Popover Stack (supports nested popovers, e.g., Dropdown / ColorPicker inside Toggle:AddSetting()!)
local PopoverStack: { { Close: () -> (), Frame: GuiObject, Anchor: GuiObject? } } = {}

local function SetActivePopover(Popover: { Close: () -> (), Frame: GuiObject, Anchor: GuiObject? }?, CloseOnlyFrame: GuiObject?)
    if Popover == nil then
        if CloseOnlyFrame then
            -- Close that specific popover and any child popovers stacked above it, keeping parent popovers open!
            local FoundIdx: number? = nil
            for i = #PopoverStack, 1, -1 do
                if PopoverStack[i].Frame == CloseOnlyFrame then
                    FoundIdx = i
                    break
                end
            end
            if FoundIdx then
                for i = #PopoverStack, FoundIdx, -1 do
                    local Entry = PopoverStack[i]
                    table.remove(PopoverStack, i)
                    pcall(Entry.Close)
                end
            end
        else
            for i = #PopoverStack, 1, -1 do
                local Entry = PopoverStack[i]
                table.remove(PopoverStack, i)
                pcall(Entry.Close)
            end
        end
        return
    end

    -- Keep any existing ancestor popovers that contain this new popover's Anchor!
    local Anchor = Popover.Anchor
    for i = #PopoverStack, 1, -1 do
        local Existing = PopoverStack[i]
        if Existing == Popover then
            return
        end
        local IsAncestor = Anchor ~= nil and Existing.Frame and Existing.Frame.Parent ~= nil and Anchor:IsDescendantOf(Existing.Frame)
        if IsAncestor then
            break
        else
            table.remove(PopoverStack, i)
            pcall(Existing.Close)
        end
    end

    -- Lift nested child popover ZIndex cleanly above its parent popover
    local TopZ = if #PopoverStack > 0 and PopoverStack[#PopoverStack].Frame then PopoverStack[#PopoverStack].Frame.ZIndex else 145
    local BaseZ = math.max(155 + #PopoverStack * 20, TopZ + 10)
    if Popover.Frame and Popover.Frame.ZIndex < BaseZ then
        local Delta = BaseZ - Popover.Frame.ZIndex
        Popover.Frame.ZIndex = BaseZ
        for _, Desc in Popover.Frame:GetDescendants() do
            if Desc:IsA("GuiObject") then
                Desc.ZIndex += Delta
            end
        end
    end

    table.insert(PopoverStack, Popover)
end

--// Tooltip System \\--
local TooltipFrame = New("Frame", {
    Name = "Tooltip",
    AutomaticSize = Enum.AutomaticSize.XY,
    BackgroundColor3 = "MainColor",
    Visible = false,
    ZIndex = 300,
    Parent = Overlay,
})
New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = TooltipFrame })
New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = TooltipFrame })
Library:AttachDPIScale(TooltipFrame)
New("UIPadding", {
    PaddingTop = UDim.new(0, 5),
    PaddingBottom = UDim.new(0, 5),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9),
    Parent = TooltipFrame,
})
local TooltipLabel = New("TextLabel", {
    AutomaticSize = Enum.AutomaticSize.XY,
    BackgroundTransparency = 1,
    Text = "",
    TextSize = 12,
    TextColor3 = "FontColor",
    TextWrapped = true,
    ZIndex = 301,
    Parent = TooltipFrame,
})
New("UISizeConstraint", { MaxSize = Vector2.new(260, 200), Parent = TooltipLabel })

local ActiveTooltipData: any = nil

local function HideActiveTooltip()
    ActiveTooltipData = nil
    if TooltipFrame then
        TooltipFrame.Visible = false
    end
end

local function PositionTooltipAtMouse()
    local Pos = UserInputService:GetMouseLocation()
    local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
    local Size = TooltipFrame.AbsoluteSize
    local X = math.clamp(Pos.X + 14, 8, math.max(8, View.X - Size.X - 8))
    local Y = math.clamp(Pos.Y + 14, 8, math.max(8, View.Y - Size.Y - 8))
    TooltipFrame.Position = UDim2.fromOffset(X, Y)
end

local function IsTooltipTargetStillHovered(Target: GuiObject?): boolean
    if Library.Unloaded or not Target or not Target.Parent or not Target:IsDescendantOf(ScreenGui) then
        return false
    end
    if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
        return false
    end

    local Pos = UserInputService:GetMouseLocation()
    local Inset = GuiService:GetGuiInset()
    local MousePos = Vector2.new(Pos.X, Pos.Y - Inset.Y)

    local TPos = Target.AbsolutePosition
    local TSize = Target.AbsoluteSize
    if TSize.X <= 0 or TSize.Y <= 0 then
        return false
    end
    if MousePos.X < TPos.X - 2 or MousePos.X > TPos.X + TSize.X + 2 or MousePos.Y < TPos.Y - 2 or MousePos.Y > TPos.Y + TSize.Y + 2 then
        return false
    end

    -- Walk ancestors: ensure none are hidden, and if clipped (e.g. ScrollingFrame), mouse is within the clip viewport too
    local Cur: Instance? = Target
    while Cur and Cur ~= ScreenGui do
        if Cur:IsA("GuiObject") then
            if not Cur.Visible then
                return false
            end
            if Cur ~= Target and Cur.ClipsDescendants then
                local CPos = Cur.AbsolutePosition
                local CSize = Cur.AbsoluteSize
                if MousePos.X < CPos.X or MousePos.X > CPos.X + CSize.X or MousePos.Y < CPos.Y or MousePos.Y > CPos.Y + CSize.Y then
                    return false
                end
            end
        end
        Cur = Cur.Parent
    end
    return true
end

function Library:AddTooltip(InfoStr: string?, DisabledInfoStr: string?, HoverInstance: GuiObject)
    local Data = {
        Text = InfoStr,
        DisabledText = DisabledInfoStr,
        Disabled = false,
        Destroyed = false,
        HoverInstance = HoverInstance,
    }

    local function Hide()
        if ActiveTooltipData == Data then
            HideActiveTooltip()
        end
    end

    local function Show()
        if Data.Destroyed or Library.Unloaded then
            return
        end
        -- Ignore mobile/touch ghost hover triggers (touch fires MouseEnter without MouseLeave!)
        local LastInput = UserInputService:GetLastInputType()
        if LastInput == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) then
            return
        end
        local Msg = if Data.Disabled and Data.DisabledText then Data.DisabledText else Data.Text
        if not Msg or Msg == "" then
            Hide()
            return
        end
        if not IsTooltipTargetStillHovered(HoverInstance) then
            return
        end
        ActiveTooltipData = Data
        TooltipLabel.Text = Msg
        PositionTooltipAtMouse()
        TooltipFrame.Visible = true
        task.defer(function()
            if ActiveTooltipData == Data and TooltipFrame.Visible then
                PositionTooltipAtMouse()
            end
        end)
    end

    local Conns: { RBXScriptConnection } = {
        HoverInstance.MouseEnter:Connect(Show),
        HoverInstance.MouseLeave:Connect(Hide),
        HoverInstance.Destroying:Connect(Hide),
        HoverInstance.AncestryChanged:Connect(function()
            if not HoverInstance:IsDescendantOf(ScreenGui) then
                Hide()
            end
        end),
        HoverInstance:GetPropertyChangedSignal("Visible"):Connect(function()
            if not HoverInstance.Visible then
                Hide()
            end
        end),
        HoverInstance.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Hide()
            end
        end),
    }
    table.insert(Tooltips, Data)

    function Data:Destroy()
        Data.Destroyed = true
        Hide()
        for _, c in Conns do
            c:Disconnect()
        end
        table.clear(Conns)
    end

    return Data
end

Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
    if TooltipFrame.Visible and Input.UserInputType == Enum.UserInputType.MouseMovement then
        if not ActiveTooltipData or ActiveTooltipData.Destroyed or not IsTooltipTargetStillHovered(ActiveTooltipData.HoverInstance) then
            HideActiveTooltip()
        else
            PositionTooltipAtMouse()
        end
    end
end))

Library:GiveSignal(UserInputService.WindowFocusReleased:Connect(HideActiveTooltip))

-- Real-time safety guard: guarantees tooltips NEVER stay stuck if a tab/popover/scroll hides or moves the hovered element
Library:GiveSignal(RunService.RenderStepped:Connect(function()
    if not TooltipFrame.Visible then
        return
    end
    local Data = ActiveTooltipData
    if not Data or Data.Destroyed then
        HideActiveTooltip()
        return
    end
    local Msg = if Data.Disabled and Data.DisabledText then Data.DisabledText else Data.Text
    if not Msg or Msg == "" or not IsTooltipTargetStillHovered(Data.HoverInstance) then
        HideActiveTooltip()
    end
end))

--// Draggable Helper \\--
function Library:MakeDraggable(Target: GuiObject, Handle: GuiObject?)
    local DragHandle = Handle or Target
    local Dragging = false
    local DragStart: Vector2
    local StartPos: UDim2

    Library:GiveSignal(DragHandle.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging = true
            DragStart = Input.Position
            StartPos = Target.Position
        end
    end))

    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
        if Dragging and (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch) then
            local Delta = Input.Position - DragStart
            local Scale = math.max(0.01, Library.DPIScale)
            Target.Position = UDim2.new(
                StartPos.X.Scale,
                StartPos.X.Offset + Delta.X / Scale,
                StartPos.Y.Scale,
                StartPos.Y.Offset + Delta.Y / Scale
            )
        end
    end))

    Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging = false
        end
    end))
end

--// Notifications \\--
local NotificationArea = New("Frame", {
    Name = "Notifications",
    AnchorPoint = Vector2.new(1, 0),
    BackgroundTransparency = 1,
    Position = UDim2.new(1, -14, 0, 14),
    Size = UDim2.new(0, 310, 1, -28),
    ZIndex = 200,
    Parent = ScreenGui,
})
Library:AttachDPIScale(NotificationArea)
local NotificationLayout = New("UIListLayout", {
    Padding = UDim.new(0, 8),
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = NotificationArea,
})

function Library:SetNotifySide(Side: string)
    Library.NotifySide = Side or "Right"
    local Lower = string.lower(Library.NotifySide)
    local IsLeft = Lower:find("left") ~= nil
    local IsBottom = Lower:find("bottom") ~= nil

    NotificationArea.AnchorPoint = Vector2.new(IsLeft and 0 or 1, IsBottom and 1 or 0)
    NotificationArea.Position = UDim2.new(IsLeft and 0 or 1, IsLeft and 14 or -14, IsBottom and 1 or 0, IsBottom and -14 or 14)
    NotificationLayout.HorizontalAlignment = IsLeft and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right
    NotificationLayout.VerticalAlignment = IsBottom and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
end

function Library:Notify(...)
    local First = select(1, ...)
    local Data: { [string]: any } = {}
    if typeof(First) == "table" then
        Data.Title = First.Title or "Pluto"
        Data.Description = tostring(First.Description or "")
        Data.Time = First.Time or 4
        Data.Icon = First.Icon
        Data.SoundId = First.SoundId
        Data.Volume = tonumber(First.Volume) or 1
        Data.Closable = First.Closable ~= false
    else
        Data.Title = "Pluto"
        Data.Description = tostring(First or "")
        Data.Time = select(2, ...) or 4
        Data.SoundId = select(3, ...)
        Data.Volume = select(4, ...) or 1
        Data.Closable = true
    end

    if Data.SoundId then
        pcall(function()
            local Sound = Instance.new("Sound")
            Sound.SoundId = typeof(Data.SoundId) == "number" and ("rbxassetid://" .. tostring(Data.SoundId)) or tostring(Data.SoundId)
            Sound.Volume = Data.Volume
            Sound.Parent = SoundService
            Sound:Play()
            Sound.Ended:Connect(function()
                Sound:Destroy()
            end)
        end)
    end

    local Wrapper = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 201,
        Parent = NotificationArea,
    })

    local Card = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "MainColor",
        ClipsDescendants = true,
        Position = UDim2.fromOffset(24, 0),
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 202,
        Parent = Wrapper,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Card })
    New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = Card })

    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 203,
        Parent = Card,
    })
    New("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 12),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        Parent = Body,
    })
    New("UIListLayout", { Padding = UDim.new(0, 4), Parent = Body })

    local HeaderRow = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 18),
        ZIndex = 204,
        Parent = Body,
    })

    local TitleOffset = 0
    if Data.Icon then
        Library:CreateIcon(Data.Icon, {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "AccentColor",
            ZIndex = 205,
            Parent = HeaderRow,
        })
        TitleOffset = 20
    end

    New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        FontFace = "FontSemiBold",
        Position = UDim2.fromOffset(TitleOffset, 0),
        Size = UDim2.new(1, -TitleOffset - 18, 0, 16),
        Text = Data.Title,
        TextColor3 = "FontColor",
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 205,
        Parent = HeaderRow,
    })

    local Dismissed = false
    local function Dismiss()
        if Dismissed then
            return
        end
        Dismissed = true
        local t = TweenService:Create(Card, Library.NotifyTweenInfo, {
            Position = UDim2.fromOffset(30, 0),
            BackgroundTransparency = 1,
        })
        t:Play()
        task.delay(0.24, function()
            if Wrapper and Wrapper.Parent then
                Wrapper:Destroy()
            end
        end)
    end

    if Data.Closable then
        local CloseBtn = Library:CreateIcon("x", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "MutedFontColor",
            ZIndex = 206,
            Parent = HeaderRow,
        }, true)
        CloseBtn.MouseButton1Click:Connect(Dismiss)
    end

    if Data.Description ~= "" then
        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Text = Data.Description,
            TextColor3 = "MutedFontColor",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 205,
            Parent = Body,
        })
    end

    -- Progress bar (inset pill so it never clips outside rounded notification corners)
    local ProgressTrack = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = "OutlineColor",
        Position = UDim2.new(0, 10, 1, -4),
        Size = UDim2.new(1, -20, 0, 2.5),
        ZIndex = 206,
        Parent = Card,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ProgressTrack })

    local ProgressFill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(1, 1),
        ZIndex = 207,
        Parent = ProgressTrack,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ProgressFill })

    if Library.BlurEnabled then
        Library:AttachUIBlur(Card, true, Library.BlurStrength, 0, 0.18)
    end

    TweenService:Create(Card, Library.NotifyTweenInfo, { Position = UDim2.fromOffset(0, 0) }):Play()

    local Duration = tonumber(Data.Time) or 4
    if Duration > 0 then
        TweenService:Create(ProgressFill, TweenInfo.new(Duration, Enum.EasingStyle.Linear), {
            Size = UDim2.fromScale(0, 1),
        }):Play()
        task.delay(Duration, Dismiss)
    end

    return {
        Destroy = Dismiss,
    }
end

--// Watermark \\--
function Library:SetWatermark(Text: string)
    if not Library.WatermarkFrame then
        local Wm = New("Frame", {
            Name = "Watermark",
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundColor3 = "MainColor",
            Position = UDim2.fromOffset(16, 16),
            Visible = false,
            ZIndex = 50,
            Parent = Floats,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 9), Parent = Wm })
        New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = Wm })
        Library:AttachDPIScale(Wm)
        New("UIPadding", {
            PaddingTop = UDim.new(0, 6),
            PaddingBottom = UDim.new(0, 6),
            PaddingLeft = UDim.new(0, 12),
            PaddingRight = UDim.new(0, 12),
            Parent = Wm,
        })

        local Dot = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "AccentColor",
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(6, 6),
            ZIndex = 51,
            Parent = Wm,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Dot })

        local Label = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            FontFace = "FontMedium",
            Position = UDim2.fromOffset(12, 0),
            Text = Text,
            TextColor3 = "FontColor",
            TextSize = 12,
            ZIndex = 51,
            Parent = Wm,
        })
        Library:MakeDraggable(Wm)
        Library.WatermarkFrame = Wm
        Library.WatermarkLabel = Label
    else
        Library.WatermarkLabel.Text = Text
    end
end

function Library:SetWatermarkVisibility(Visible: boolean)
    if not Library.WatermarkFrame then
        Library:SetWatermark("Pluto Library")
    end
    Library.WatermarkFrame.Visible = Visible == true
end

--// DraggableLabel HUD (Upgraded bigger, multi-stat interactive draggable & edge-resizable HUD card) \\--
function Library:AddDraggableLabel(Idx: string, Info: { [string]: any }?)
    if typeof(Idx) == "table" then
        Info = Idx
        Idx = Info.Idx or Info.Title or ("HUD_" .. tostring(#Library.DraggableLabels + 1))
    end
    Info = Info or {}

    local MinW = Info.MinWidth or 175
    local MinH = Info.MinHeight or 42
    local InitW = math.max(MinW, Info.Width or (Info.Size and Info.Size.X.Offset) or 268)
    local ManualHeight: number? = (Info.Size and Info.Size.Y.Offset > 0) and math.max(MinH, Info.Size.Y.Offset) or nil

    local Frame = New("Frame", {
        Name = "PlutoDraggableLabel_" .. tostring(Idx),
        AutomaticSize = ManualHeight and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = 0.08,
        ClipsDescendants = false,
        Position = Info.Position or UDim2.fromOffset(18, 18),
        Size = ManualHeight and UDim2.fromOffset(InitW, ManualHeight) or UDim2.fromOffset(InitW, 0),
        Visible = Info.Visible ~= false,
        ZIndex = 55,
        Parent = Floats,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 12), Parent = Frame })
    local FrameStroke = New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = Frame })
    New("UISizeConstraint", { MinSize = Vector2.new(MinW, MinH), Parent = Frame })
    Library:AttachDPIScale(Frame)
    Library:AttachGlow(Frame, 0.78, 2.2)

    New("UIGradient", {
        Rotation = 135,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(228, 232, 246)),
        }),
        Parent = Frame,
    })
    if Library.BlurEnabled then
        local e = Library:AttachUIBlur(Frame, true, "Heavy", 0.06, 0.16, true, false)
        e.FixedOpacity = true
    end

    -- Padded inner content wrapper so edge-resize overlays never conflict with UIListLayout
    local ContentWrap = New("Frame", {
        Name = "ContentWrap",
        AutomaticSize = ManualHeight and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Size = ManualHeight and UDim2.fromScale(1, 1) or UDim2.new(1, 0, 0, 0),
        ZIndex = 56,
        Parent = Frame,
    })
    New("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 13),
        PaddingRight = UDim.new(0, 13),
        Parent = ContentWrap,
    })
    New("UIListLayout", { Padding = UDim.new(0, 8), Parent = ContentWrap })

    -- Header Row (Icon + Title + Badge + Lock indicator + Collapse Chevron)
    local HeaderWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 56,
        Parent = ContentWrap,
    })
    New("UIListLayout", { Padding = UDim.new(0, 3), Parent = HeaderWrap })

    local TopRow = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 20),
        ZIndex = 57,
        Parent = HeaderWrap,
    })

    local TitleRow = New("Frame", {
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Size = UDim2.new(1, -34, 0, 20),
        ZIndex = 57,
        Parent = TopRow,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 7),
        Parent = TitleRow,
    })

    if Info.Icon then
        Library:CreateIcon(Info.Icon, {
            LayoutOrder = 1,
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "AccentColor",
            ZIndex = 58,
            Parent = TitleRow,
        })
    else
        local PulseDot = New("Frame", {
            BackgroundColor3 = "AccentColor",
            LayoutOrder = 1,
            Size = UDim2.fromOffset(7, 7),
            ZIndex = 58,
            Parent = TitleRow,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = PulseDot })
    end

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        FontFace = "FontBold",
        LayoutOrder = 2,
        Size = UDim2.fromOffset(0, 18),
        Text = Info.Title or "Pluto HUD",
        TextColor3 = "FontColor",
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 58,
        Parent = TitleRow,
    })

    if Info.Badge and Info.Badge ~= "" then
        local Badge = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "AccentTintColor",
            FontFace = "FontSemiBold",
            LayoutOrder = 3,
            Size = UDim2.fromOffset(0, 17),
            Text = tostring(Info.Badge),
            TextColor3 = "AccentColor",
            TextSize = 10,
            ZIndex = 58,
            Parent = TitleRow,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = Badge })
        New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = Badge })
    end

    local LockIndicator = Library:CreateIcon("lock", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -18, 0.5, 0),
        Size = UDim2.fromOffset(11, 11),
        ImageColor3 = "DimFontColor",
        Visible = Info.Locked == true,
        ZIndex = 58,
        Parent = TopRow,
    })

    local CollapseBtn = Library:CreateIcon("chevron-down", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(13, 13),
        ImageColor3 = "MutedFontColor",
        ZIndex = 58,
        Parent = TopRow,
    }, true)

    -- Body Container (Primary text + Wrapping Stat Chips)
    local BodyWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 56,
        Parent = ContentWrap,
    })
    New("UIListLayout", { Padding = UDim.new(0, 6), Parent = BodyWrap })

    local MainTextLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        Text = Info.Text or "",
        TextColor3 = "MutedFontColor",
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = (Info.Text ~= nil and Info.Text ~= ""),
        ZIndex = 57,
        Parent = BodyWrap,
    })

    local ItemsRow = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        Visible = false,
        ZIndex = 57,
        Parent = BodyWrap,
    })
    New("UIListLayout", {
        FillDirection = (Info.Horizontal == false) and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal,
        Wraps = (Info.Horizontal ~= false),
        Padding = UDim.new(0, 6),
        Parent = ItemsRow,
    })

    local HudObj: any = {
        Idx = Idx,
        Frame = Frame,
        Locked = Info.Locked == true,
        Resizable = Info.Resizable ~= false,
        Collapsed = false,
        Items = {},
    }

    -- Interactive Edge & Corner Resize Handles (Right, Left, Bottom, Bottom-Right Corner; mouse + touch + DPI-aware)
    local ResizingMode: string? = nil -- "R" | "L" | "B" | "BR"
    local ResizeStartInput: Vector2
    local ResizeStartW = InitW
    local ResizeStartH = 0
    local ResizeStartPos = Frame.Position
    local LastResetTap = 0

    local ResizeHandles: { GuiObject } = {}

    local function ApplyManualSize(NewW: number, NewH: number?)
        local Scale = math.max(0.01, Library.DPIScale)
        local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
        local MaxW = Info.MaxWidth or math.max(MinW, math.floor(View.X / Scale) - 16)
        local MaxH = Info.MaxHeight or math.max(MinH, math.floor(View.Y / Scale) - 16)
        local ClampedW = math.clamp(math.round(NewW), MinW, MaxW)

        if NewH ~= nil then
            local ClampedH = math.clamp(math.round(NewH), MinH, MaxH)
            ManualHeight = ClampedH
            Frame.AutomaticSize = Enum.AutomaticSize.None
            ContentWrap.AutomaticSize = Enum.AutomaticSize.None
            ContentWrap.Size = UDim2.fromScale(1, 1)
            Frame.Size = UDim2.fromOffset(ClampedW, ClampedH)
        else
            ManualHeight = nil
            Frame.AutomaticSize = Enum.AutomaticSize.Y
            ContentWrap.AutomaticSize = Enum.AutomaticSize.Y
            ContentWrap.Size = UDim2.new(1, 0, 0, 0)
            Frame.Size = UDim2.fromOffset(ClampedW, 0)
        end
    end

    local function MakeEdgeHandle(Mode: string, Pos: UDim2, Size: UDim2, Anchor: Vector2, BarPos: UDim2, BarSize: UDim2, BarAnchor: Vector2)
        local Zone = New("TextButton", {
            Name = "ResizeEdge_" .. Mode,
            Active = true,
            AnchorPoint = Anchor,
            BackgroundTransparency = 1,
            Position = Pos,
            Size = Size,
            Text = "",
            Visible = HudObj.Resizable and not HudObj.Locked,
            ZIndex = 62,
            Parent = Frame,
        })
        local GlowBar = New("Frame", {
            AnchorPoint = BarAnchor,
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Position = BarPos,
            Size = BarSize,
            ZIndex = 63,
            Parent = Zone,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = GlowBar })

        Zone.MouseEnter:Connect(function()
            if HudObj.Locked or not HudObj.Resizable then
                return
            end
            TweenService:Create(GlowBar, Library.FastTweenInfo, { BackgroundTransparency = 0.28 }):Play()
        end)
        Zone.MouseLeave:Connect(function()
            if ResizingMode ~= Mode then
                TweenService:Create(GlowBar, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
            end
        end)
        Zone.InputBegan:Connect(function(Input)
            if HudObj.Locked or not HudObj.Resizable then
                return
            end
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                -- Double-tap bottom edge to reset height back to auto-fit
                if Mode == "B" then
                    local Now = tick()
                    if Now - LastResetTap < 0.32 then
                        LastResetTap = 0
                        ApplyManualSize(Frame.Size.X.Offset, nil)
                        return
                    end
                    LastResetTap = Now
                end
                local Scale = math.max(0.01, Library.DPIScale)
                ResizingMode = Mode
                ResizeStartInput = Vector2.new(Input.Position.X, Input.Position.Y)
                ResizeStartW = Frame.AbsoluteSize.X / Scale
                ResizeStartH = Frame.AbsoluteSize.Y / Scale
                ResizeStartPos = Frame.Position
                TweenService:Create(GlowBar, Library.FastTweenInfo, { BackgroundTransparency = 0.08 }):Play()
                FillInstance({ Color = "AccentColor" }, FrameStroke)
            end
        end)

        table.insert(ResizeHandles, Zone)
        return Zone, GlowBar
    end

    local _, RightBar = MakeEdgeHandle("R", UDim2.new(1, 3, 0.5, 0), UDim2.new(0, 8, 1, -20), Vector2.new(1, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(0, 2.5, 0.45, 0), Vector2.new(0.5, 0.5))
    local _, LeftBar = MakeEdgeHandle("L", UDim2.new(0, -3, 0.5, 0), UDim2.new(0, 8, 1, -20), Vector2.new(0, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(0, 2.5, 0.45, 0), Vector2.new(0.5, 0.5))
    local _, BottomBar = MakeEdgeHandle("B", UDim2.new(0.5, 0, 1, 3), UDim2.new(1, -24, 0, 8), Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.5), UDim2.new(0.35, 0, 0, 2.5), Vector2.new(0.5, 0.5))

    -- Bottom-Right Corner Resize Grip (auto-fades in on hover/drag)
    local CornerZone = New("TextButton", {
        Name = "ResizeCorner_BR",
        Active = true,
        AnchorPoint = Vector2.new(1, 1),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, 3, 1, 3),
        Size = UDim2.fromOffset(18, 18),
        Text = "",
        Visible = HudObj.Resizable and not HudObj.Locked,
        ZIndex = 64,
        Parent = Frame,
    })
    local CornerIcon = Library:CreateIcon("move-diagonal-2", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(10, 10),
        ImageColor3 = "AccentColor",
        ImageTransparency = 1,
        ZIndex = 65,
        Parent = CornerZone,
    })
    CornerZone.MouseEnter:Connect(function()
        if HudObj.Locked or not HudObj.Resizable then
            return
        end
        if CornerIcon:IsA("ImageLabel") then
            TweenService:Create(CornerIcon, Library.FastTweenInfo, { ImageTransparency = 0.25 }):Play()
        end
    end)
    CornerZone.MouseLeave:Connect(function()
        if ResizingMode ~= "BR" and CornerIcon:IsA("ImageLabel") then
            TweenService:Create(CornerIcon, Library.FastTweenInfo, { ImageTransparency = 1 }):Play()
        end
    end)
    CornerZone.InputBegan:Connect(function(Input)
        if HudObj.Locked or not HudObj.Resizable then
            return
        end
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            local Now = tick()
            if Now - LastResetTap < 0.32 then
                LastResetTap = 0
                ApplyManualSize(InitW, nil)
                return
            end
            LastResetTap = Now
            local Scale = math.max(0.01, Library.DPIScale)
            ResizingMode = "BR"
            ResizeStartInput = Vector2.new(Input.Position.X, Input.Position.Y)
            ResizeStartW = Frame.AbsoluteSize.X / Scale
            ResizeStartH = Frame.AbsoluteSize.Y / Scale
            ResizeStartPos = Frame.Position
            if CornerIcon:IsA("ImageLabel") then
                TweenService:Create(CornerIcon, Library.FastTweenInfo, { ImageTransparency = 0 }):Play()
            end
            FillInstance({ Color = "AccentColor" }, FrameStroke)
        end
    end)
    table.insert(ResizeHandles, CornerZone)

    local function SyncResizeHandleVisibility()
        local Show = HudObj.Resizable and not HudObj.Locked
        for _, H in ResizeHandles do
            H.Visible = Show
        end
    end

    -- Draggable when unlocked (ignored while actively resizing an edge)
    local Dragging = false
    local StartMouse: Vector2
    local StartPos: UDim2
    Frame.InputBegan:Connect(function(Input)
        if HudObj.Locked or ResizingMode ~= nil then
            return
        end
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging = true
            StartMouse = Input.Position
            StartPos = Frame.Position
            FillInstance({ Color = "AccentColor" }, FrameStroke)
        end
    end)
    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        if ResizingMode then
            local Scale = math.max(0.01, Library.DPIScale)
            local DX = (Input.Position.X - ResizeStartInput.X) / Scale
            local DY = (Input.Position.Y - ResizeStartInput.Y) / Scale

            if ResizingMode == "R" then
                ApplyManualSize(ResizeStartW + DX, ManualHeight)
            elseif ResizingMode == "L" then
                local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
                local MaxW = Info.MaxWidth or math.max(MinW, math.floor(View.X / Scale) - 16)
                local NewW = math.clamp(math.round(ResizeStartW - DX), MinW, MaxW)
                local ActualShift = (ResizeStartW - NewW) * Scale
                Frame.Position = UDim2.new(ResizeStartPos.X.Scale, ResizeStartPos.X.Offset + ActualShift, ResizeStartPos.Y.Scale, ResizeStartPos.Y.Offset)
                ApplyManualSize(NewW, ManualHeight)
            elseif ResizingMode == "B" then
                if HudObj.Collapsed then
                    HudObj.Collapsed = false
                    BodyWrap.Visible = true
                    TweenService:Create(CollapseBtn, Library.BouncyTweenInfo, { Rotation = 0 }):Play()
                end
                ApplyManualSize(ResizeStartW, ResizeStartH + DY)
            elseif ResizingMode == "BR" then
                if HudObj.Collapsed then
                    HudObj.Collapsed = false
                    BodyWrap.Visible = true
                    TweenService:Create(CollapseBtn, Library.BouncyTweenInfo, { Rotation = 0 }):Play()
                end
                ApplyManualSize(ResizeStartW + DX, ResizeStartH + DY)
            end
            return
        end

        if Dragging then
            local Delta = Input.Position - StartMouse
            Frame.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + Delta.X, StartPos.Y.Scale, StartPos.Y.Offset + Delta.Y)
        end
    end))
    Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            if ResizingMode then
                ResizingMode = nil
                TweenService:Create(RightBar, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                TweenService:Create(LeftBar, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                TweenService:Create(BottomBar, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                if CornerIcon:IsA("ImageLabel") then
                    TweenService:Create(CornerIcon, Library.FastTweenInfo, { ImageTransparency = 1 }):Play()
                end
                FillInstance({ Color = "OutlineColor" }, FrameStroke)
            end
            if Dragging then
                Dragging = false
                FillInstance({ Color = "OutlineColor" }, FrameStroke)
            end
        end
    end))

    CollapseBtn.MouseButton1Click:Connect(function()
        HudObj.Collapsed = not HudObj.Collapsed
        BodyWrap.Visible = not HudObj.Collapsed
        if HudObj.Collapsed then
            Frame.AutomaticSize = Enum.AutomaticSize.Y
            ContentWrap.AutomaticSize = Enum.AutomaticSize.Y
            ContentWrap.Size = UDim2.new(1, 0, 0, 0)
            Frame.Size = UDim2.fromOffset(Frame.Size.X.Offset, 0)
        elseif ManualHeight then
            ApplyManualSize(Frame.Size.X.Offset, ManualHeight)
        end
        TweenService:Create(CollapseBtn, Library.BouncyTweenInfo, { Rotation = HudObj.Collapsed and -90 or 0 }):Play()
    end)

    function HudObj:SetTitle(NewTitle: string)
        TitleLabel.Text = NewTitle
    end

    function HudObj:SetText(NewText: string)
        MainTextLabel.Text = NewText or ""
        MainTextLabel.Visible = (NewText ~= nil and NewText ~= "")
    end

    function HudObj:SetVisible(Visible: boolean)
        Frame.Visible = Visible == true
    end

    function HudObj:SetLocked(Locked: boolean)
        HudObj.Locked = Locked == true
        LockIndicator.Visible = HudObj.Locked
        SyncResizeHandleVisibility()
    end

    function HudObj:SetResizable(Resizable: boolean)
        HudObj.Resizable = Resizable == true
        SyncResizeHandleVisibility()
    end

    function HudObj:SetSize(Width: number, Height: number?)
        ApplyManualSize(Width, Height)
    end

    function HudObj:ResetSize()
        ApplyManualSize(InitW, nil)
    end

    function HudObj:AddItem(Key: string, Value: any, Icon: any?)
        ItemsRow.Visible = true
        if HudObj.Items[Key] then
            HudObj:UpdateItem(Key, Value)
            return HudObj.Items[Key]
        end

        local Chip = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "ElevatedColor",
            Size = UDim2.fromOffset(0, 24),
            ZIndex = 58,
            Parent = ItemsRow,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = Chip })
        New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = Chip })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 5),
            Parent = Chip,
        })

        if Icon then
            Library:CreateIcon(Icon, {
                LayoutOrder = 1,
                Size = UDim2.fromOffset(12, 12),
                ImageColor3 = "AccentColor",
                ZIndex = 59,
                Parent = Chip,
            })
        end

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            Size = UDim2.fromOffset(0, 16),
            Text = Key .. ":",
            TextColor3 = "DimFontColor",
            TextSize = 11,
            ZIndex = 59,
            Parent = Chip,
        })

        local ValLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            FontFace = "FontSemiBold",
            LayoutOrder = 3,
            Size = UDim2.fromOffset(0, 16),
            Text = tostring(Value or ""),
            TextColor3 = "FontColor",
            TextSize = 11,
            ZIndex = 59,
            Parent = Chip,
        })

        HudObj.Items[Key] = { Chip = Chip, ValueLabel = ValLbl }
        return HudObj.Items[Key]
    end

    function HudObj:UpdateItem(Key: string, NewValue: any)
        local Item = HudObj.Items[Key]
        if Item and Item.ValueLabel then
            Item.ValueLabel.Text = tostring(NewValue or "")
        end
    end

    function HudObj:RemoveItem(Key: string)
        local Item = HudObj.Items[Key]
        if Item and Item.Chip then
            Item.Chip:Destroy()
            HudObj.Items[Key] = nil
        end
    end

    function HudObj:Destroy()
        Frame:Destroy()
        Library.DraggableLabels[Idx] = nil
    end

    if typeof(Info.Items) == "table" then
        for _, ItemDef in Info.Items do
            HudObj:AddItem(ItemDef.Key or ItemDef[1], ItemDef.Value or ItemDef[2], ItemDef.Icon)
        end
    end

    Library.DraggableLabels[Idx] = HudObj
    return HudObj
end

--// Top-Slide Frosted Loading Card (Blur card backdrop only; Logo/Icon/Image stays crisp) \\--
function Library:CreateLoading(Info: { [string]: any }?)
    Info = Library:Validate(Info, Templates.Loading)

    if Library.ActiveLoading and Library.ActiveLoading.Destroy then
        Library.ActiveLoading:Destroy()
    end

    local CardWidth = Info.Width or 320
    local CardHeight = 96

    local Root = New("Frame", {
        Name = "PlutoLoadingCard",
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0, -(CardHeight + 48)),
        Size = UDim2.fromOffset(CardWidth, CardHeight),
        ZIndex = 250,
        Parent = Overlay,
    })

    local CardScale = New("UIScale", {
        Scale = Library.DPIScale * 0.94,
        Parent = Root,
    })

    -- Dedicated frosted blur backdrop (ONLY this layer receives UIBlur; Logo/Icon/Image stays completely unblurred)
    local BlurBackdrop = New("Frame", {
        Name = "BlurBackdrop",
        BackgroundColor3 = "MainColor",
        BackgroundTransparency = Info.Blur ~= false and 0.24 or 0.04,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 251,
        Parent = Root,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 14), Parent = BlurBackdrop })
    New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = BlurBackdrop })

    if Info.Blur ~= false and Library:IsUIBlurSupported() then
        pcall(function()
            local blurObj = Instance.new("UIBlur" :: any)
            blurObj.Name = "LoadingCardBlur"
            blurObj.Enabled = true
            local s = ResolveBlurStrength(Info.BlurStrength or "Heavy")
            if s ~= nil then
                (blurObj :: any).Strength = s
            end
            (blurObj :: any).Color = Color3.new(1, 1, 1)
            blurObj.Parent = BlurBackdrop
        end)
    end

    -- Crisp unblurred foreground content layer
    local Foreground = New("Frame", {
        Name = "Foreground",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 255,
        Parent = Root,
    })

    -- Logo / Icon / Image badge (always sharp, never blurred)
    local MediaSource = Info.Logo or Info.Icon or Info.Image
    if MediaSource == "" then
        MediaSource = nil
    end

    local LogoHolder = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = MediaSource and "ElevatedColor" or "AccentColor",
        ClipsDescendants = true,
        Position = UDim2.new(0, 16, 0, 40),
        Size = UDim2.fromOffset(42, 42),
        ZIndex = 256,
        Parent = Foreground,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = LogoHolder })
    New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = LogoHolder })

    if MediaSource then
        local IconData = Library:GetIcon(MediaSource)
        if IconData and IconData.Url then
            local LogoImg = New("ImageLabel", {
                BackgroundTransparency = 1,
                Image = IconData.Url,
                ImageRectOffset = IconData.ImageRectOffset or Vector2.zero,
                ImageRectSize = IconData.ImageRectSize or Vector2.zero,
                ScaleType = Enum.ScaleType.Fit,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 257,
                Parent = LogoHolder,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = LogoImg })
        else
            Library:CreateIcon(MediaSource, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(24, 24),
                ImageColor3 = "AccentColor",
                ZIndex = 257,
                Parent = LogoHolder,
            })
        end
    else
        New("TextLabel", {
            BackgroundTransparency = 1,
            FontFace = "FontBold",
            Size = UDim2.fromScale(1, 1),
            Text = string.sub(Info.Title or "P", 1, 1):upper(),
            TextColor3 = Color3.fromRGB(13, 14, 18),
            TextSize = 19,
            ZIndex = 257,
            Parent = LogoHolder,
        })
    end

    local TitleLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        FontFace = "FontBold",
        Position = UDim2.fromOffset(70, 20),
        Size = UDim2.new(1, -126, 0, 18),
        Text = Info.Title or "Pluto",
        TextColor3 = "FontColor",
        TextSize = 15,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 256,
        Parent = Foreground,
    })

    local PercentLabel = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        FontFace = "FontSemiBold",
        Position = UDim2.new(1, -16, 0, 22),
        Size = UDim2.fromOffset(44, 16),
        Text = "0%",
        TextColor3 = "AccentColor",
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 256,
        Parent = Foreground,
    })

    local StatusLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(70, 41),
        Size = UDim2.new(1, -86, 0, 15),
        Text = Info.Subtitle or "Loading interface...",
        TextColor3 = "MutedFontColor",
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 256,
        Parent = Foreground,
    })

    -- Rounded pill progress bar (inset cleanly inside card corners)
    local Track = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = "ElevatedColor",
        Position = UDim2.new(0, 16, 1, -14),
        Size = UDim2.new(1, -32, 0, 5),
        ZIndex = 256,
        Parent = Foreground,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Track })

    local Fill = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromScale(0, 1),
        ZIndex = 257,
        Parent = Track,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Fill })
    New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.Scheme.AccentColor):Lerp(Library.Scheme.AccentColor, 0.55)),
            ColorSequenceKeypoint.new(1, Library:GetLighterColor(Library.Scheme.AccentColor)),
        }),
        Parent = Fill,
    })

    -- Slide smoothly down from top of screen
    TweenService:Create(Root, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0.5, 0, 0, 26),
    }):Play()
    TweenService:Create(CardScale, TweenInfo.new(0.36, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Scale = Library.DPIScale,
    }):Play()

    local LoaderObj: any = {
        Progress = 0,
        Finished = false,
        Destroyed = false,
        Root = Root,
    }

    function LoaderObj:SetProgress(Alpha: number, StatusText: string?)
        if LoaderObj.Destroyed then
            return
        end
        Alpha = math.clamp(tonumber(Alpha) or 0, 0, 1)
        LoaderObj.Progress = Alpha
        PercentLabel.Text = tostring(math.floor(Alpha * 100 + 0.5)) .. "%"
        if StatusText ~= nil then
            StatusLabel.Text = tostring(StatusText)
        end
        TweenService:Create(Fill, Library.SmoothTweenInfo, {
            Size = UDim2.fromScale(Alpha, 1),
        }):Play()
    end

    function LoaderObj:SetStep(Current: number, Total: number, StatusText: string?)
        local Alpha = math.clamp((Current or 0) / math.max(1, Total or 1), 0, 1)
        LoaderObj:SetProgress(Alpha, StatusText)
    end

    function LoaderObj:SetStatus(StatusText: string)
        if not LoaderObj.Destroyed then
            StatusLabel.Text = tostring(StatusText)
        end
    end

    function LoaderObj:SetTitle(TitleText: string)
        if not LoaderObj.Destroyed then
            TitleLabel.Text = tostring(TitleText)
        end
    end

    function LoaderObj:Destroy()
        if LoaderObj.Destroyed then
            return
        end
        LoaderObj.Destroyed = true
        if Library.ActiveLoading == LoaderObj then
            Library.ActiveLoading = nil
        end
        if Root and Root.Parent then
            Root:Destroy()
        end
    end

    function LoaderObj:Finish(OnComplete: (() -> ())?)
        if LoaderObj.Finished or LoaderObj.Destroyed then
            return
        end
        LoaderObj.Finished = true
        LoaderObj:SetProgress(1, "Ready!")

        task.delay(0.28, function()
            if LoaderObj.Destroyed then
                return
            end
            -- Slide cleanly back up above top edge
            TweenService:Create(Root, TweenInfo.new(0.34, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                Position = UDim2.new(0.5, 0, 0, -(CardHeight + 52)),
            }):Play()
            TweenService:Create(CardScale, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                Scale = Library.DPIScale * 0.92,
            }):Play()

            task.delay(0.36, function()
                LoaderObj:Destroy()
                if OnComplete then
                    Library:SafeCallback(OnComplete)
                end
            end)
        end)
    end

    Library.ActiveLoading = LoaderObj

    -- Optional timed auto-steps
    if tonumber(Info.Duration) and Info.Duration > 0 then
        local Steps = (typeof(Info.Steps) == "table" and #Info.Steps > 0) and Info.Steps or {
            "Loading assets...",
            "Building components...",
            "Applying theme...",
            "Finishing up...",
        }
        task.spawn(function()
            local StepTime = Info.Duration / #Steps
            for i, StepMsg in Steps do
                if LoaderObj.Destroyed or LoaderObj.Finished then
                    return
                end
                LoaderObj:SetStep(i, #Steps, StepMsg)
                task.wait(StepTime)
            end
            if not LoaderObj.Destroyed and not LoaderObj.Finished then
                LoaderObj:Finish(Info.OnComplete)
            end
        end)
    end

    return LoaderObj
end

--// Dependency Boxes Update \\--
function Library:UpdateDependencyBoxes()
    for _, Depbox in Library.DependencyBoxes do
        if Depbox and not Depbox.Destroyed and Depbox.Update then
            Depbox:Update()
        end
    end
end

--// Shared Popover Builders (ColorPicker & Dropdown & Keybind Context) \\--
local function PositionPopoverNear(Popover: GuiObject, Anchor: GuiObject, PreferRight: boolean?)
    local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
    local APos = Anchor.AbsolutePosition
    local ASize = Anchor.AbsoluteSize
    local PSize = Popover.AbsoluteSize

    local X, Y
    if PreferRight then
        X = APos.X + ASize.X + 12
        Y = APos.Y - 12
        if X + PSize.X > View.X - 10 then
            X = APos.X - PSize.X - 12
        end
    else
        X = APos.X
        Y = APos.Y + ASize.Y + 6
    end

    if Y + PSize.Y > View.Y - 10 then
        Y = math.max(10, APos.Y - PSize.Y - 6)
    end
    X = math.clamp(X, 10, math.max(10, View.X - PSize.X - 10))
    Y = math.clamp(Y, 10, math.max(10, View.Y - PSize.Y - 10))

    Popover.Position = UDim2.fromOffset(X, Y)
end

-- Close topmost popovers on outside click (preserves parent popover when clicking inside it or a child popover!)
Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input)
    if #PopoverStack == 0 then
        return
    end
    if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
        local Pos = UserInputService:GetMouseLocation()
        local Inset = GuiService:GetGuiInset()
        local MousePos = Vector2.new(Pos.X, Pos.Y - Inset.Y)

        local function IsInsideFrame(F: GuiObject?): boolean
            if not (F and F.Parent) then
                return false
            end
            local FPos = F.AbsolutePosition
            local FSize = F.AbsoluteSize
            return MousePos.X >= FPos.X and MousePos.X <= FPos.X + FSize.X and MousePos.Y >= FPos.Y and MousePos.Y <= FPos.Y + FSize.Y
        end

        task.defer(function()
            for i = #PopoverStack, 1, -1 do
                local Entry = PopoverStack[i]
                if not Entry then
                    continue
                end
                if IsInsideFrame(Entry.Frame) then
                    break
                end
                if IsInsideFrame(Entry.Anchor) then
                    break
                end
                table.remove(PopoverStack, i)
                pcall(Entry.Close)
            end
        end)
    end
end))

--// Base Element Mixins (Addons + Container Controls) \\--
local BaseAddons = {}
local BaseGroupbox = {}

-- Helper: create floating ColorPicker popover matching Pluto's dark rounded HSV + Hue + Alpha + Hex layout
local function OpenColorPickerPopover(ColorPicker: any, Anchor: GuiObject)
    if ColorPicker._Popover and ColorPicker._Popover.Parent then
        SetActivePopover(nil)
        return
    end

    local HasAlpha = ColorPicker.Transparency ~= nil
    local PopWidth = HasAlpha and 236 or 214
    local PopHeight = 178

    local Popover = New("Frame", {
        Name = "PlutoColorPickerPopover",
        BackgroundColor3 = "MainColor",
        Size = UDim2.fromOffset(PopWidth, PopHeight),
        ZIndex = 150,
        Parent = Overlay,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 11), Parent = Popover })
    New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = Popover })

    local PopScale = Library:AttachDPIScale(Popover, 0.92)
    TweenService:Create(PopScale, Library.SpringTweenInfo, { Scale = Library.DPIScale }):Play()
    if Library.BlurEnabled then
        Library:AttachUIBlur(Popover, true, Library.BlurStrength, 0, 0.16)
    end

    local Inner = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(10, 10),
        Size = UDim2.new(1, -20, 1, -20),
        ZIndex = 151,
        Parent = Popover,
    })

    local MapWidth = HasAlpha and 166 or 166
    local MapHeight = 122

    -- Saturation/Value Map
    local SVBox = New("ImageButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1),
        ClipsDescendants = true,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(MapWidth, MapHeight),
        Image = CustomImageManager.GetAsset("SaturationMap") or "rbxassetid://4155801252",
        ZIndex = 152,
        Parent = Inner,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = SVBox })

    local SVCursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.2,
        Position = UDim2.fromScale(ColorPicker.Sat, 1 - ColorPicker.Vib),
        Size = UDim2.fromOffset(11, 11),
        ZIndex = 154,
        Parent = SVBox,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = SVCursor })
    New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = SVCursor })

    -- Vertical Rainbow Hue Bar
    local HueBar = New("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Color3.new(1, 1, 1),
        Position = UDim2.fromOffset(MapWidth + 10, 0),
        Size = UDim2.fromOffset(14, MapHeight),
        Text = "",
        ZIndex = 152,
        Parent = Inner,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = HueBar })
    New("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
        }),
        Parent = HueBar,
    })

    local HueCursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Position = UDim2.new(0.5, 0, ColorPicker.Hue, 0),
        Size = UDim2.fromOffset(16, 8),
        ZIndex = 154,
        Parent = HueBar,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = HueCursor })
    New("UIStroke", { Color = Color3.fromRGB(20, 21, 27), Thickness = 1.5, Parent = HueCursor })

    -- Optional Vertical Transparency/Alpha Bar
    local AlphaBar, AlphaFill, AlphaCursor
    if HasAlpha then
        AlphaBar = New("ImageButton", {
            AutoButtonColor = false,
            BackgroundColor3 = Color3.new(1, 1, 1),
            ClipsDescendants = true,
            Image = CustomImageManager.GetAsset("TransparencyTexture") or "rbxassetid://139785960036434",
            ScaleType = Enum.ScaleType.Tile,
            TileSize = UDim2.fromOffset(8, 8),
            Position = UDim2.fromOffset(MapWidth + 32, 0),
            Size = UDim2.fromOffset(14, MapHeight),
            ZIndex = 152,
            Parent = Inner,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = AlphaBar })

        AlphaFill = New("Frame", {
            BackgroundColor3 = ColorPicker.Value,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 153,
            Parent = AlphaBar,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = AlphaFill })
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = AlphaFill,
        })

        AlphaCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.new(0.5, 0, ColorPicker.Transparency or 0, 0),
            Size = UDim2.fromOffset(16, 8),
            ZIndex = 154,
            Parent = AlphaBar,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = AlphaCursor })
        New("UIStroke", { Color = Color3.fromRGB(20, 21, 27), Thickness = 1.5, Parent = AlphaCursor })
    end

    -- Bottom Hex Row
    local HexRow = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        Position = UDim2.fromOffset(0, MapHeight + 10),
        Size = UDim2.new(1, 0, 0, 26),
        ZIndex = 152,
        Parent = Inner,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = HexRow })
    New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = HexRow })

    local PreviewDot = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = ColorPicker.Value,
        Position = UDim2.new(1, -7, 0.5, 0),
        Size = UDim2.fromOffset(13, 13),
        ZIndex = 153,
        Parent = HexRow,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = PreviewDot })
    New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = PreviewDot })

    local HexInput = New("TextBox", {
        BackgroundTransparency = 1,
        ClearTextOnFocus = false,
        FontFace = "FontMedium",
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -30, 1, 0),
        Text = "#" .. ColorPicker.Value:ToHex():upper(),
        TextColor3 = "FontColor",
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 153,
        Parent = HexRow,
    })

    local function SyncPopoverVisuals()
        SVBox.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)
        SVCursor.Position = UDim2.fromScale(ColorPicker.Sat, 1 - ColorPicker.Vib)
        HueCursor.Position = UDim2.new(0.5, 0, ColorPicker.Hue, 0)
        PreviewDot.BackgroundColor3 = ColorPicker.Value
        if not HexInput:IsFocused() then
            HexInput.Text = "#" .. ColorPicker.Value:ToHex():upper()
        end
        if HasAlpha and AlphaFill and AlphaCursor then
            AlphaFill.BackgroundColor3 = ColorPicker.Value
            AlphaCursor.Position = UDim2.new(0.5, 0, ColorPicker.Transparency or 0, 0)
        end
    end

    local DragMode: string? = nil
    local Conns: { RBXScriptConnection } = {}

    local function UpdateFromMouse()
        local MousePos = UserInputService:GetMouseLocation()
        local Inset = GuiService:GetGuiInset()
        local M = Vector2.new(MousePos.X, MousePos.Y - Inset.Y)

        if DragMode == "SV" then
            local RelX = math.clamp((M.X - SVBox.AbsolutePosition.X) / math.max(1, SVBox.AbsoluteSize.X), 0, 1)
            local RelY = math.clamp((M.Y - SVBox.AbsolutePosition.Y) / math.max(1, SVBox.AbsoluteSize.Y), 0, 1)
            ColorPicker:SetValue({ ColorPicker.Hue, RelX, 1 - RelY }, ColorPicker.Transparency)
            SyncPopoverVisuals()
        elseif DragMode == "Hue" then
            local RelY = math.clamp((M.Y - HueBar.AbsolutePosition.Y) / math.max(1, HueBar.AbsoluteSize.Y), 0, 1)
            ColorPicker:SetValue({ RelY, ColorPicker.Sat, ColorPicker.Vib }, ColorPicker.Transparency)
            SyncPopoverVisuals()
        elseif DragMode == "Alpha" and AlphaBar then
            local RelY = math.clamp((M.Y - AlphaBar.AbsolutePosition.Y) / math.max(1, AlphaBar.AbsoluteSize.Y), 0, 1)
            ColorPicker:SetValue({ ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib }, RelY)
            SyncPopoverVisuals()
        end
    end

    table.insert(Conns, SVBox.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            DragMode = "SV"
            UpdateFromMouse()
        end
    end))

    table.insert(Conns, HueBar.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            DragMode = "Hue"
            UpdateFromMouse()
        end
    end))

    if AlphaBar then
        table.insert(Conns, AlphaBar.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                DragMode = "Alpha"
                UpdateFromMouse()
            end
        end))
    end

    table.insert(Conns, UserInputService.InputChanged:Connect(function(Input)
        if DragMode and (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch) then
            UpdateFromMouse()
        end
    end))

    table.insert(Conns, UserInputService.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            DragMode = nil
        end
    end))

    table.insert(Conns, HexInput.FocusLost:Connect(function()
        local Raw = Trim(HexInput.Text):gsub("^#", "")
        if #Raw == 6 then
            local ok, col = pcall(Color3.fromHex, Raw)
            if ok and col then
                ColorPicker:SetValueRGB(col, ColorPicker.Transparency)
                SyncPopoverVisuals()
                return
            end
        end
        HexInput.Text = "#" .. ColorPicker.Value:ToHex():upper()
    end))

    PositionPopoverNear(Popover, Anchor, true)
    ColorPicker._Popover = Popover

    SetActivePopover({
        Frame = Popover,
        Anchor = Anchor,
        Close = function()
            for _, c in Conns do
                c:Disconnect()
            end
            table.clear(Conns)
            if Popover and Popover.Parent then
                Popover:Destroy()
            end
            ColorPicker._Popover = nil
        end,
    })
end

--// Keybind Mode Context Menu \\--
local function OpenKeybindModeMenu(KeyPicker: any, Anchor: GuiObject)
    local Modes = KeyPicker.Modes or { "Always", "Toggle", "Hold" }
    local Menu = New("Frame", {
        Name = "KeybindModeMenu",
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "MainColor",
        Size = UDim2.fromOffset(96, 0),
        ZIndex = 160,
        Parent = Overlay,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = Menu })
    New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = Menu })
    New("UIListLayout", { Padding = UDim.new(0, 2), Parent = Menu })
    New("UIPadding", {
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
        PaddingLeft = UDim.new(0, 4),
        PaddingRight = UDim.new(0, 4),
        Parent = Menu,
    })

    for _, ModeName in Modes do
        local IsActive = KeyPicker.Mode == ModeName
        local Btn = New("TextButton", {
            BackgroundColor3 = IsActive and "AccentTintColor" or "MainColor",
            BackgroundTransparency = IsActive and 0 or 1,
            FontFace = IsActive and "FontSemiBold" or "Font",
            Size = UDim2.new(1, 0, 0, 24),
            Text = ModeName,
            TextColor3 = IsActive and "AccentColor" or "FontColor",
            TextSize = 12,
            ZIndex = 161,
            Parent = Menu,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = Btn })

        Btn.MouseButton1Click:Connect(function()
            KeyPicker.Mode = ModeName
            if KeyPicker.Update then
                KeyPicker:Update()
            end
            SetActivePopover(nil, Menu)
        end)
    end

    PositionPopoverNear(Menu, Anchor, false)
    SetActivePopover({
        Frame = Menu,
        Anchor = Anchor,
        Close = function()
            if Menu and Menu.Parent then
                Menu:Destroy()
            end
        end,
    })
end

--// Shared KeyPicker Logic Factory \\--
local function CreateKeyPickerObject(Idx: string, Info: { [string]: any }, Button: TextButton, ParentToggle: any?, OnDisplayChange: ((string, boolean) -> ())?)
    Info = Library:Validate(Info, Templates.KeyPicker)

    local KeyPicker: any = {
        Type = "KeyPicker",
        Idx = Idx,
        Text = Info.Text,
        Description = Info.Description,
        Value = Info.Default or "None",
        Modifiers = Info.DefaultModifiers or {},
        Mode = Info.Mode or "Toggle",
        Modes = Info.Modes or { "Always", "Toggle", "Hold" },
        SyncToggleState = Info.SyncToggleState == true,
        NoUI = Info.NoUI == true,
        MenuVisible = true,
        Toggled = false,
        Picking = false,
        Callback = Info.Callback,
        ChangedCallback = Info.ChangedCallback,
        Changed = Info.Changed,
        Clicked = Info.Clicked,
        ParentToggle = ParentToggle,
        Connections = {},
        Destroyed = false,
    }

    -- HUD row in KeybindContainer if available
    local HudRow: TextLabel? = nil
    local function EnsureHudRow()
        if KeyPicker.NoUI or not Library.KeybindContainer then
            return
        end
        if not HudRow then
            HudRow = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 18),
                Text = "",
                TextColor3 = "FontColor",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                Visible = false,
                Parent = Library.KeybindContainer,
            })
        end
    end

    function KeyPicker:Display(OverrideText: string?)
        local DisplayStr = OverrideText
        if not DisplayStr then
            if KeyPicker.Picking then
                DisplayStr = "..."
            else
                DisplayStr = Library:GetKeyString(KeyPicker.Value)
            end
        end
        KeyPicker.DisplayValue = DisplayStr

        local IsBound = (DisplayStr ~= "n/a" and DisplayStr ~= "None" and DisplayStr ~= "")
        local IsHighlighted = KeyPicker.Picking or (IsBound and (KeyPicker.Toggled or (KeyPicker.SyncToggleState and ParentToggle and ParentToggle.Value)))

        Button.Text = DisplayStr
        if IsHighlighted then
            FillInstance({
                BackgroundColor3 = "AccentColor",
                TextColor3 = Color3.fromRGB(14, 16, 22),
            }, Button)
        else
            FillInstance({
                BackgroundColor3 = "ElevatedColor",
                TextColor3 = IsBound and "FontColor" or "DimFontColor",
            }, Button)
        end

        if OnDisplayChange then
            OnDisplayChange(DisplayStr, IsBound)
        end

        EnsureHudRow()
        if HudRow then
            local Active = KeyPicker:GetState()
            HudRow.Text = string.format("[%s] %s (%s)", DisplayStr, KeyPicker.Text or Idx, KeyPicker.Mode)
            HudRow.Visible = (not KeyPicker.NoUI) and KeyPicker.MenuVisible and IsBound and Active
        end
    end

    function KeyPicker:Update()
        KeyPicker:Display()
    end

    function KeyPicker:UpdateColors()
        KeyPicker:Display()
    end

    function KeyPicker:GetState(): boolean
        if KeyPicker.Mode == "Always" then
            return true
        elseif KeyPicker.Mode == "Hold" then
            if KeyPicker.Value == "None" or KeyPicker.Value == "n/a" then
                return false
            end
            if KeyPicker.Value == "MB1" then
                return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
            elseif KeyPicker.Value == "MB2" then
                return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
            else
                local ok, keyEnum = pcall(function()
                    return (Enum.KeyCode :: any)[KeyPicker.Value]
                end)
                if ok and keyEnum then
                    return UserInputService:IsKeyDown(keyEnum)
                end
            end
            return false
        else
            return KeyPicker.Toggled
        end
    end

    function KeyPicker:OnChanged(Func)
        KeyPicker.Changed = Func
    end

    function KeyPicker:OnClick(Func)
        KeyPicker.Clicked = Func
    end

    function KeyPicker:RunChanged()
        Library:SafeCallback(KeyPicker.ChangedCallback, KeyPicker.Value, KeyPicker.Modifiers)
        Library:SafeCallback(KeyPicker.Changed, KeyPicker.Value, KeyPicker.Modifiers)
    end

    function KeyPicker:SetMenuVisibility(Visible: boolean)
        KeyPicker.MenuVisible = Visible == true
        KeyPicker:Update()
    end

    function KeyPicker:SetValue(Data: any)
        if typeof(Data) == "table" then
            local Key, Mode, Modifiers = Data[1], Data[2], Data[3]
            if Key ~= nil then
                KeyPicker.Value = typeof(Key) == "EnumItem" and Key.Name or tostring(Key)
            end
            if Mode ~= nil then
                KeyPicker.Mode = tostring(Mode)
            end
            if typeof(Modifiers) == "table" then
                KeyPicker.Modifiers = Modifiers
            end
        elseif typeof(Data) == "EnumItem" then
            KeyPicker.Value = Data.Name
        elseif typeof(Data) == "string" then
            KeyPicker.Value = Data
        end
        KeyPicker:Display()
        KeyPicker:RunChanged()
    end

    function KeyPicker:SetText(Text: string)
        KeyPicker.Text = Text
        KeyPicker:Update()
    end

    function KeyPicker:StartPicking()
        if KeyPicker.Picking then
            return
        end
        KeyPicker.Picking = true
        KeyPicker:Display("...")
    end

    table.insert(KeyPicker.Connections, Button.MouseButton1Click:Connect(function()
        KeyPicker:StartPicking()
    end))

    table.insert(KeyPicker.Connections, Button.MouseButton2Click:Connect(function()
        OpenKeybindModeMenu(KeyPicker, Button)
    end))

    local function InputMatchesKey(Input: InputObject): boolean
        if KeyPicker.Value == "None" or KeyPicker.Value == "n/a" or KeyPicker.Value == "" then
            return false
        end
        if Input.UserInputType == Enum.UserInputType.Keyboard then
            return Input.KeyCode.Name == KeyPicker.Value or Library:GetKeyString(Input.KeyCode) == KeyPicker.Value
        elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
            return KeyPicker.Value == "MB1" or KeyPicker.Value == "MouseButton1"
        elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
            return KeyPicker.Value == "MB2" or KeyPicker.Value == "MouseButton2"
        elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
            return KeyPicker.Value == "MB3" or KeyPicker.Value == "MouseButton3"
        end
        return false
    end

    table.insert(KeyPicker.Connections, Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input, GameProcessed)
        if KeyPicker.Destroyed then
            return
        end

        if KeyPicker.Picking then
            local NewKey: string? = nil
            if Input.UserInputType == Enum.UserInputType.Keyboard then
                if Input.KeyCode == Enum.KeyCode.Escape or Input.KeyCode == Enum.KeyCode.Backspace then
                    NewKey = "None"
                elseif Input.KeyCode ~= Enum.KeyCode.Unknown then
                    NewKey = Input.KeyCode.Name
                end
            elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
                NewKey = "MB1"
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                NewKey = "MB2"
            elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
                NewKey = "MB3"
            end

            if NewKey then
                KeyPicker.Picking = false
                KeyPicker.Value = NewKey
                KeyPicker:Display()
                KeyPicker:RunChanged()
            end
            return
        end

        if GameProcessed then
            return
        end

        if InputMatchesKey(Input) then
            if KeyPicker.Mode == "Toggle" then
                KeyPicker.Toggled = not KeyPicker.Toggled
                if KeyPicker.SyncToggleState and ParentToggle and ParentToggle.SetValue then
                    ParentToggle:SetValue(KeyPicker.Toggled)
                end
                Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
                Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)
            elseif KeyPicker.Mode == "Hold" then
                KeyPicker.Toggled = true
                if KeyPicker.SyncToggleState and ParentToggle and ParentToggle.SetValue then
                    ParentToggle:SetValue(true)
                end
                Library:SafeCallback(KeyPicker.Callback, true)
                Library:SafeCallback(KeyPicker.Clicked, true)
            elseif KeyPicker.Mode == "Always" then
                Library:SafeCallback(KeyPicker.Clicked, true)
            end
            KeyPicker:Display()
        end
    end)))

    table.insert(KeyPicker.Connections, Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
        if KeyPicker.Destroyed or KeyPicker.Mode ~= "Hold" then
            return
        end
        if InputMatchesKey(Input) then
            KeyPicker.Toggled = false
            if KeyPicker.SyncToggleState and ParentToggle and ParentToggle.SetValue then
                ParentToggle:SetValue(false)
            end
            Library:SafeCallback(KeyPicker.Callback, false)
            KeyPicker:Display()
        end
    end)))

    function KeyPicker:Destroy()
        KeyPicker.Destroyed = true
        for _, c in KeyPicker.Connections do
            c:Disconnect()
        end
        if HudRow and HudRow.Parent then
            HudRow:Destroy()
        end
        Options[Idx] = nil
    end

    Options[Idx] = KeyPicker
    KeyPicker:Display()
    return KeyPicker
end

--// Shared ColorPicker Logic Factory \\--
local function CreateColorPickerObject(Idx: string, Info: { [string]: any }, SwatchButton: GuiButton, HexLabel: TextLabel?)
    Info = Library:Validate(Info, Templates.ColorPicker)
    local DefaultColor = typeof(Info.Default) == "Color3" and Info.Default or Color3.fromRGB(137, 177, 248)
    local H, S, V = DefaultColor:ToHSV()

    local ColorPicker: any = {
        Type = "ColorPicker",
        Idx = Idx,
        Title = Info.Title or "Color",
        Value = DefaultColor,
        Hue = H,
        Sat = S,
        Vib = V,
        Transparency = Info.Transparency,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Destroyed = false,
    }

    function ColorPicker:Display()
        ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)
        SwatchButton.BackgroundColor3 = ColorPicker.Value
        if HexLabel then
            HexLabel.Text = "#" .. ColorPicker.Value:ToHex():upper()
        end
    end

    function ColorPicker:RunChanged()
        Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value)
        Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value)
    end

    function ColorPicker:OnChanged(Func)
        ColorPicker.Changed = Func
    end

    function ColorPicker:SetHSVFromRGB(Color: Color3)
        local h, s, v = Color:ToHSV()
        ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = h, s, v
    end

    function ColorPicker:SetValue(HSV: any, Transparency: number?)
        if typeof(HSV) == "Color3" then
            ColorPicker:SetValueRGB(HSV, Transparency)
            return
        elseif typeof(HSV) == "string" then
            local ok, col = pcall(Color3.fromHex, HSV:gsub("^#", ""))
            if ok and col then
                ColorPicker:SetValueRGB(col, Transparency)
            end
            return
        elseif typeof(HSV) ~= "table" then
            return
        end
        ColorPicker.Hue = math.clamp(HSV[1] or 0, 0, 1)
        ColorPicker.Sat = math.clamp(HSV[2] or 0, 0, 1)
        ColorPicker.Vib = math.clamp(HSV[3] or 0, 0, 1)
        if Transparency ~= nil then
            ColorPicker.Transparency = math.clamp(Transparency, 0, 1)
        end
        ColorPicker:Display()
        ColorPicker:RunChanged()
    end

    function ColorPicker:SetValueRGB(Color: Color3, Transparency: number?)
        ColorPicker:SetHSVFromRGB(Color)
        if Transparency ~= nil then
            ColorPicker.Transparency = math.clamp(Transparency, 0, 1)
        end
        ColorPicker:Display()
        ColorPicker:RunChanged()
    end

    function ColorPicker:Destroy()
        ColorPicker.Destroyed = true
        if ColorPicker._Popover and ColorPicker._Popover.Parent then
            SetActivePopover(nil, ColorPicker._Popover)
        end
        Options[Idx] = nil
    end

    SwatchButton.MouseButton1Click:Connect(function()
        OpenColorPickerPopover(ColorPicker, SwatchButton)
    end)

    Options[Idx] = ColorPicker
    ColorPicker:Display()
    return ColorPicker
end

--// Inline Addon Methods (Chained on Toggle / Label, Obsidian-compatible) \\--
do
    local AddonFuncs = {}

    function AddonFuncs:AddColorPicker(Idx: string, Info: { [string]: any })
        local Parent = self
        local AddonHolder = Parent.AddonHolder
        if not AddonHolder then
            return Parent
        end

        local Swatch = New("TextButton", {
            BackgroundColor3 = (Info and Info.Default) or Color3.fromRGB(137, 177, 248),
            Size = UDim2.fromOffset(16, 16),
            Text = "",
            Parent = AddonHolder,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Swatch })
        New("UIStroke", { Color = "OutlineColor", Thickness = 1.5, Parent = Swatch })

        CreateColorPickerObject(Idx, Info, Swatch, nil)
        return Parent
    end

    function AddonFuncs:AddKeyPicker(Idx: string, Info: { [string]: any })
        local Parent = self
        local AddonHolder = Parent.AddonHolder
        if not AddonHolder then
            return Parent
        end

        local KeyBtn = New("TextButton", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "ElevatedColor",
            FontFace = "FontSemiBold",
            Size = UDim2.fromOffset(26, 20),
            Text = "n/a",
            TextColor3 = "DimFontColor",
            TextSize = 11,
            Parent = AddonHolder,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = KeyBtn })
        New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = KeyBtn })
        New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = KeyBtn })

        CreateKeyPickerObject(Idx, Info, KeyBtn, Parent.Type == "Toggle" and Parent or nil, nil)
        return Parent
    end

    --// Toggle:AddSetting() — Gear button beside toggle that opens a sticky DPI-scaled frosted Settings Popover \\--
    function AddonFuncs:AddSetting(Info: { Width: number?, Title: string? }?)
        local Parent = self
        local AddonHolder = Parent.AddonHolder
        if not AddonHolder then
            return nil
        end
        Info = Info or {}
        local PopWidth = Info.Width or 244

        local GearBtn = Library:CreateIcon("sliders-horizontal", {
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "MutedFontColor",
            Parent = AddonHolder,
        }, true)
        Library:AddTooltip(Info.Title or "Toggle Settings", nil, GearBtn)

        -- Persistent hidden storage frame keeps all child elements alive when popover closes
        local StorageHolder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = false,
            Parent = ScreenGui,
        })
        New("UIListLayout", { Padding = UDim.new(0, 10), Parent = StorageHolder })

        local SettingsObj: any = {
            Type = "ToggleSettings",
            Container = StorageHolder,
            Elements = {},
            _OpenPopover = nil,
        }
        setmetatable(SettingsObj, BaseGroupbox)

        local function OpenSettingsPopover()
            if SettingsObj._OpenPopover and SettingsObj._OpenPopover.Parent then
                SetActivePopover(nil, SettingsObj._OpenPopover)
                return
            end

            local Pop = New("Frame", {
                Name = "PlutoToggleSettingsPopover",
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = 0.02,
                Size = UDim2.fromOffset(PopWidth, 0),
                ZIndex = 165,
                Parent = Overlay,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 11), Parent = Pop })
            New("UIStroke", { Color = "AccentColor", Transparency = 0.45, Thickness = 1.2, Parent = Pop })
            local PopScale = Library:AttachDPIScale(Pop, 0.92)
            TweenService:Create(PopScale, Library.BouncyTweenInfo, { Scale = Library.DPIScale }):Play()
            if Library.BlurEnabled then
                local e = Library:AttachUIBlur(Pop, true, "Heavy", 0.02, 0.05, true, false)
                e.FixedOpacity = true
            end

            New("UIPadding", {
                PaddingTop = UDim.new(0, 11),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                Parent = Pop,
            })
            New("UIListLayout", { Padding = UDim.new(0, 8), Parent = Pop })

            if Info.Title then
                New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    FontFace = "FontSemiBold",
                    LayoutOrder = 0,
                    Size = UDim2.new(1, 0, 0, 16),
                    Text = Info.Title,
                    TextColor3 = "FontColor",
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 167,
                    Parent = Pop,
                })
                New("Frame", {
                    BackgroundColor3 = "SubtleBorderColor",
                    LayoutOrder = 1,
                    Size = UDim2.new(1, 0, 0, 1),
                    ZIndex = 166,
                    Parent = Pop,
                })
            end

            StorageHolder.LayoutOrder = 2
            StorageHolder.Visible = true
            StorageHolder.Parent = Pop

            local function SyncPos()
                if not (Pop and Pop.Parent and GearBtn and GearBtn.Parent) then
                    return
                end
                if not Library.Toggled then
                    SetActivePopover(nil, Pop)
                    return
                end
                local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
                local APos = GearBtn.AbsolutePosition
                local ASize = GearBtn.AbsoluteSize
                local PSize = Pop.AbsoluteSize
                local X = math.clamp(APos.X + ASize.X - PSize.X, 10, math.max(10, View.X - PSize.X - 10))
                local Y = APos.Y + ASize.Y + 6
                if Y + PSize.Y > View.Y - 10 then
                    Y = math.max(10, APos.Y - PSize.Y - 6)
                end
                Pop.Position = UDim2.fromOffset(X, Y)
            end
            task.defer(SyncPos)
            local Conn = RunService.RenderStepped:Connect(SyncPos)

            SetIconColor(GearBtn, "AccentColor")
            SettingsObj._OpenPopover = Pop

            SetActivePopover({
                Frame = Pop,
                Anchor = GearBtn,
                Close = function()
                    if Conn then
                        Conn:Disconnect()
                    end
                    if StorageHolder and StorageHolder.Parent == Pop then
                        StorageHolder.Visible = false
                        StorageHolder.Parent = ScreenGui
                    end
                    if Pop and Pop.Parent then
                        Pop:Destroy()
                    end
                    SettingsObj._OpenPopover = nil
                    if GearBtn and GearBtn.Parent then
                        SetIconColor(GearBtn, "MutedFontColor")
                    end
                end,
            })
        end

        GearBtn.MouseEnter:Connect(function()
            SetIconColor(GearBtn, "AccentColor")
        end)
        GearBtn.MouseLeave:Connect(function()
            if not SettingsObj._OpenPopover then
                SetIconColor(GearBtn, "MutedFontColor")
            end
        end)
        GearBtn.MouseButton1Click:Connect(OpenSettingsPopover)

        return SettingsObj
    end
    AddonFuncs.AddSettings = AddonFuncs.AddSetting

    --// Nested Inline Controls Directly Under a Toggle (Left Vertical Trunk + Horizontal Branch Line!) \\--
    local function EnsureNestedTreeContainer(ToggleObj: any)
        if ToggleObj._NestedProxy then
            return ToggleObj._NestedProxy
        end

        local WrapParent = ToggleObj._OuterWrap or ToggleObj.Holder
        local TreeOuter = New("Frame", {
            Name = "PlutoNestedTree",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, 0),
            Parent = WrapParent,
        })
        New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 2), Parent = TreeOuter })

        -- Sleek vertical left accent trunk bar (dynamically sized to terminate flush at the last visible branch tick!)
        local VerticalLine = New("Frame", {
            Name = "TrunkLine",
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 0.42,
            Position = UDim2.fromOffset(6, 0),
            Size = UDim2.fromOffset(2, 11),
            Visible = false,
            Parent = TreeOuter,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = VerticalLine })

        local TreeList = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(18, 0),
            Size = UDim2.new(1, -18, 0, 0),
            Parent = TreeOuter,
        })
        local TreeLayout = New("UIListLayout", { Padding = UDim.new(0, 8), Parent = TreeList })

        local Proxy: any
        local UpdateQueued = false

        local function UpdateTrunkLineNow()
            UpdateQueued = false
            if not (TreeOuter and TreeOuter.Parent and TreeList and TreeList.Parent) then
                return
            end

            local LastHolder: GuiObject? = nil
            local LastTick: GuiObject? = nil
            local MaxY = -math.huge

            for _, Elem in Proxy.Elements do
                local H = Elem and Elem.Holder
                if H and H.Parent == TreeList and H.Visible then
                    local Tick = H:FindFirstChild("_BranchTick")
                    local PosY = H.AbsolutePosition.Y
                    if PosY >= MaxY then
                        MaxY = PosY
                        LastHolder = H
                        LastTick = (Tick and Tick:IsA("GuiObject")) and Tick or nil
                    end
                end
            end

            if not LastHolder then
                VerticalLine.Visible = false
                TreeOuter.Visible = false
                return
            end

            TreeOuter.Visible = true
            VerticalLine.Visible = true

            local Scale = math.max(0.01, Library.DPIScale)
            local TargetH: number
            if LastTick and LastTick.AbsoluteSize.Y > 0 and TreeList.AbsoluteSize.Y > 0 then
                -- Terminate flush with the exact bottom edge of the last visible child's horizontal branch tick (zero leftover overhang!)
                TargetH = math.round((LastTick.AbsolutePosition.Y + LastTick.AbsoluteSize.Y - TreeList.AbsolutePosition.Y) / Scale)
            else
                local FallbackTickY = (LastTick and LastTick.Position.Y.Offset or 9) + 2
                local RelY = (TreeList.AbsoluteSize.Y > 0) and ((LastHolder.AbsolutePosition.Y - TreeList.AbsolutePosition.Y) / Scale) or 0
                TargetH = math.round(RelY + FallbackTickY)
            end
            VerticalLine.Size = UDim2.fromOffset(2, math.max(10, TargetH))
        end

        local function ScheduleTrunkUpdate()
            if UpdateQueued then
                return
            end
            UpdateQueued = true
            task.defer(UpdateTrunkLineNow)
        end

        TreeLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ScheduleTrunkUpdate)
        TreeList:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleTrunkUpdate)
        TreeOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleTrunkUpdate)
        TreeList.ChildRemoved:Connect(ScheduleTrunkUpdate)

        Proxy = {
            Container = TreeList,
            Elements = {},
            _OnElementAdded = function()
                -- Add crisp horizontal branch connector line flush with the vertical trunk on every newly added nested control
                local Latest = Proxy.Elements[#Proxy.Elements]
                if Latest and Latest.Holder and not Latest.Holder:FindFirstChild("_BranchTick") then
                    local TickY = (Latest.Type == "Button") and 14 or 9
                    local Tick = New("Frame", {
                        Name = "_BranchTick",
                        BackgroundColor3 = "AccentColor",
                        BackgroundTransparency = 0.42,
                        Position = UDim2.fromOffset(-12, TickY),
                        Size = UDim2.fromOffset(9, 2),
                        Parent = Latest.Holder,
                    })
                    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Tick })

                    Latest.Holder:GetPropertyChangedSignal("Visible"):Connect(ScheduleTrunkUpdate)
                    Latest.Holder:GetPropertyChangedSignal("AbsolutePosition"):Connect(ScheduleTrunkUpdate)
                    Latest.Holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleTrunkUpdate)
                end
                ScheduleTrunkUpdate()
            end,
        }
        setmetatable(Proxy, BaseGroupbox)
        ToggleObj._NestedProxy = Proxy
        ToggleObj._NestedTreeOuter = TreeOuter
        return Proxy
    end

    local NestedDelegateMethods = {
        "AddToggle", "AddCheckbox", "AddSlider", "AddDropdown",
        "AddInput", "AddButton", "AddHoldButton", "AddLabel",
        "AddDivider", "AddDependencyBox", "AddGroupbox",
    }
    for _, MethodName in NestedDelegateMethods do
        AddonFuncs[MethodName] = function(self, ...)
            local Proxy = EnsureNestedTreeContainer(self)
            return Proxy[MethodName](Proxy, ...)
        end
    end

    BaseAddons.__index = AddonFuncs
end

--// Container Element Builders (Shared by Modules, Groupboxes, Tabboxes, DependencyBoxes) \\--
do
    local Funcs = {}

    local function NotifyContainerChange(ContainerObj: any)
        if ContainerObj._OnElementAdded then
            ContainerObj._OnElementAdded()
        end
        if ContainerObj.Resize then
            ContainerObj:Resize()
        end
    end

    local function RegisterElement(ContainerObj: any, Element: any, Holder: GuiObject, SearchText: string)
        Element.Holder = Holder
        Element.SearchText = SearchText
        Element.Parent = ContainerObj
        if ContainerObj.Elements then
            table.insert(ContainerObj.Elements, Element)
        end
        NotifyContainerChange(ContainerObj)
    end

    -- Helper: Title + optional Description column on left of a control row
    local function CreateTextBlock(Parent: GuiObject, Title: string, Description: string?, RightReserve: number, Risky: boolean?)
        local Block = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -RightReserve, 0, 0),
            Parent = Parent,
        })
        New("UIListLayout", { Padding = UDim.new(0, 2), Parent = Block })

        local TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            FontFace = "FontMedium",
            Size = UDim2.new(1, 0, 0, 0),
            Text = Title,
            TextColor3 = Risky and "RedColor" or "FontColor",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Block,
        })

        local DescLabel: TextLabel? = nil
        if Description and Description ~= "" then
            DescLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                Text = Description,
                TextColor3 = "MutedFontColor",
                TextSize = 11,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Block,
            })
        end

        return Block, TitleLabel, DescLabel
    end

    --// AddDivider \\--
    function Funcs:AddDivider(Text: string?)
        local Container = self.Container
        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Text and 16 or 6),
            Parent = Container,
        })

        if Text and Text ~= "" then
            New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "SubtleBorderColor",
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.new(1, 0, 0, 1),
                Parent = Holder,
            })
            local Pill = New("TextLabel", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "MainColor",
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(0, 14),
                Text = "  " .. Text .. "  ",
                TextColor3 = "DimFontColor",
                TextSize = 11,
                Parent = Holder,
            })
            local _ = Pill
        else
            New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "SubtleBorderColor",
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.new(1, 0, 0, 1),
                Parent = Holder,
            })
        end

        local Divider = {
            Type = "Divider",
            Holder = Holder,
        }
        function Divider:SetVisible(Visible: boolean)
            Holder.Visible = Visible == true
        end
        function Divider:Destroy()
            Holder:Destroy()
        end

        RegisterElement(self, Divider, Holder, Text or "")
        return Divider
    end

    --// AddLabel \\--
    function Funcs:AddLabel(...)
        local First, Second, Third = select(1, ...), select(2, ...), select(3, ...)
        local Idx: string? = nil
        local Text = ""
        local DoesWrap = true

        if typeof(First) == "table" then
            Text = tostring(First.Text or "")
            DoesWrap = First.DoesWrap ~= false
            Idx = First.Idx
        elseif typeof(Second) == "table" then
            Idx = tostring(First)
            Text = tostring(Second.Text or "")
            DoesWrap = Second.DoesWrap ~= false
        else
            Text = tostring(First or "")
            DoesWrap = Second ~= false
            Idx = Third
        end

        local Holder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Parent = self.Container,
        })

        local AddonHolder = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(0, 20),
            Parent = Holder,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            Parent = AddonHolder,
        })

        local TextLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -24, 0, 18),
            Text = Text,
            TextColor3 = "FontColor",
            TextSize = 12,
            TextWrapped = DoesWrap,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            Parent = Holder,
        })

        local LabelObj: any = {
            Type = "Label",
            Text = Text,
            DoesWrap = DoesWrap,
            TextLabel = TextLabel,
            AddonHolder = AddonHolder,
            Holder = OuterWrap,
            _OuterWrap = OuterWrap,
        }

        function LabelObj:SetText(NewText: string)
            LabelObj.Text = NewText
            TextLabel.Text = NewText
        end

        function LabelObj:SetVisible(Visible: boolean)
            Holder.Visible = Visible == true
        end

        function LabelObj:Destroy()
            Holder:Destroy()
            if Idx then
                Labels[Idx] = nil
                Options[Idx] = nil
            end
        end

        setmetatable(LabelObj, BaseAddons)
        if Idx then
            Labels[Idx] = LabelObj
            Options[Idx] = LabelObj
        end

        RegisterElement(self, LabelObj, Holder, Text)
        return LabelObj
    end

    --// AddCheckbox (Pluto rounded blue square checkmark, supports :AddSetting() & nested toggle tree!) \\--
    function Funcs:AddCheckbox(Idx: string, Info: { [string]: any })
        Info = Library:Validate(Info, Templates.Toggle)

        local OuterWrap = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = Info.Visible ~= false,
            Parent = self.Container,
        })
        New("UIListLayout", { Padding = UDim.new(0, 0), Parent = OuterWrap })

        local Holder = New("TextButton", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 20),
            Text = "",
            Parent = OuterWrap,
        })

        local _, TitleLabel, DescLabel = CreateTextBlock(Holder, Info.Text, Info.Description, 32, Info.Risky)

        local RightCluster = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(0, 20),
            Parent = Holder,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            Parent = RightCluster,
        })

        local AddonHolder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Size = UDim2.fromOffset(0, 20),
            Parent = RightCluster,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 5),
            Parent = AddonHolder,
        })

        local Box = New("Frame", {
            BackgroundColor3 = GetElevatedColor(),
            LayoutOrder = 2,
            Size = UDim2.fromOffset(17, 17),
            Parent = RightCluster,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = Box })
        local BoxStroke = New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1, Parent = Box })

        local CheckImg = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = CustomImageManager.GetAsset("CheckIcon") or "rbxassetid://97682394690683",
            ImageColor3 = Color3.fromRGB(15, 17, 23),
            ImageTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(11, 11),
            Parent = Box,
        })
        local CheckScale = New("UIScale", { Scale = 0.6, Parent = CheckImg })

        local ToggleObj: any = {
            Type = "Toggle",
            Idx = Idx,
            Value = Info.Default == true,
            Disabled = Info.Disabled == true,
            Visible = Info.Visible ~= false,
            Risky = Info.Risky == true,
            Callback = Info.Callback,
            Changed = Info.Changed,
            AddonHolder = AddonHolder,
            Holder = OuterWrap,
            _OuterWrap = OuterWrap,
        }

        local TooltipTable = (Info.Tooltip or Info.DisabledTooltip) and Library:AddTooltip(Info.Tooltip, Info.DisabledTooltip, Holder) or nil

        function ToggleObj:UpdateColors()
            local On = ToggleObj.Value
            local TargetBg = On and Library.Scheme.AccentColor or GetElevatedColor()
            local TargetStroke = On and Library.Scheme.AccentColor or Library.Scheme.OutlineColor
            TweenService:Create(Box, Library.SmoothTweenInfo, { BackgroundColor3 = TargetBg }):Play()
            TweenService:Create(BoxStroke, Library.SmoothTweenInfo, { Color = TargetStroke }):Play()
            TweenService:Create(CheckImg, Library.FastTweenInfo, { ImageTransparency = On and 0 or 1 }):Play()
            TweenService:Create(CheckScale, Library.SpringTweenInfo, { Scale = On and 1 or 0.6 }):Play()
            TitleLabel.TextTransparency = ToggleObj.Disabled and 0.55 or 0
            if DescLabel then
                DescLabel.TextTransparency = ToggleObj.Disabled and 0.55 or 0
            end
        end

        function ToggleObj:RunChanged()
            Library:SafeCallback(ToggleObj.Callback, ToggleObj.Value)
            Library:SafeCallback(ToggleObj.Changed, ToggleObj.Value)
            Library:UpdateDependencyBoxes()
        end

        function ToggleObj:SetValue(Val: boolean)
            ToggleObj.Value = Val == true
            ToggleObj:UpdateColors()
            ToggleObj:RunChanged()
        end

        function ToggleObj:OnChanged(Func)
            ToggleObj.Changed = Func
        end

        function ToggleObj:SetDisabled(Disabled: boolean)
            ToggleObj.Disabled = Disabled == true
            if TooltipTable then
                TooltipTable.Disabled = ToggleObj.Disabled
            end
            ToggleObj:UpdateColors()
        end

        function ToggleObj:SetVisible(Visible: boolean)
            ToggleObj.Visible = Visible == true
            OuterWrap.Visible = ToggleObj.Visible
        end

        function ToggleObj:SetText(Text: string)
            TitleLabel.Text = Text
        end

        function ToggleObj:Destroy()
            if TooltipTable then
                TooltipTable:Destroy()
            end
            OuterWrap:Destroy()
            Toggles[Idx] = nil
        end

        Holder.MouseButton1Click:Connect(function()
            if ToggleObj.Disabled then
                return
            end
            ToggleObj:SetValue(not ToggleObj.Value)
        end)

        setmetatable(ToggleObj, BaseAddons)
        Toggles[Idx] = ToggleObj
        ToggleObj:UpdateColors()
        RegisterElement(self, ToggleObj, OuterWrap, Info.Text .. " " .. (Info.Description or ""))
        return ToggleObj
    end

    --// AddToggle (Pluto pill switch, supports :AddSetting() & nested toggle tree!) \\--
    function Funcs:AddToggle(Idx: string, Info: { [string]: any })
        if Library.ForceCheckbox then
            return self:AddCheckbox(Idx, Info)
        end
        Info = Library:Validate(Info, Templates.Toggle)

        local OuterWrap = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = Info.Visible ~= false,
            Parent = self.Container,
        })
        New("UIListLayout", { Padding = UDim.new(0, 0), Parent = OuterWrap })

        local Holder = New("TextButton", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 22),
            Text = "",
            Parent = OuterWrap,
        })

        local _, TitleLabel, DescLabel = CreateTextBlock(Holder, Info.Text, Info.Description, 48, Info.Risky)

        local RightCluster = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(0, 20),
            Parent = Holder,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            Parent = RightCluster,
        })

        local AddonHolder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Size = UDim2.fromOffset(0, 20),
            Parent = RightCluster,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 5),
            Parent = AddonHolder,
        })

        local Track = New("Frame", {
            BackgroundColor3 = GetElevatedColor(),
            LayoutOrder = 2,
            Size = UDim2.fromOffset(34, 18),
            Parent = RightCluster,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Track })
        local TrackStroke = New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1, Parent = Track })

        local Knob = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            Parent = Track,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Knob })

        local ToggleObj: any = {
            Type = "Toggle",
            Idx = Idx,
            Value = Info.Default == true,
            Disabled = Info.Disabled == true,
            Visible = Info.Visible ~= false,
            Risky = Info.Risky == true,
            Callback = Info.Callback,
            Changed = Info.Changed,
            AddonHolder = AddonHolder,
            Holder = OuterWrap,
            _OuterWrap = OuterWrap,
        }

        local TooltipTable = (Info.Tooltip or Info.DisabledTooltip) and Library:AddTooltip(Info.Tooltip, Info.DisabledTooltip, Holder) or nil

        function ToggleObj:UpdateColors()
            local On = ToggleObj.Value
            local TargetTrack = On and Library.Scheme.AccentColor or GetElevatedColor()
            local TargetStroke = On and Library.Scheme.AccentColor or Library.Scheme.OutlineColor
            local TargetKnobPos = On and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
            local TargetKnobColor = On and Color3.new(1, 1, 1) or GetMutedTextColor()

            TweenService:Create(Track, Library.SmoothTweenInfo, { BackgroundColor3 = TargetTrack }):Play()
            TweenService:Create(TrackStroke, Library.SmoothTweenInfo, { Color = TargetStroke }):Play()
            TweenService:Create(Knob, Library.SpringTweenInfo, { Position = TargetKnobPos, BackgroundColor3 = TargetKnobColor }):Play()

            TitleLabel.TextTransparency = ToggleObj.Disabled and 0.55 or 0
            if DescLabel then
                DescLabel.TextTransparency = ToggleObj.Disabled and 0.55 or 0
            end
        end

        function ToggleObj:RunChanged()
            Library:SafeCallback(ToggleObj.Callback, ToggleObj.Value)
            Library:SafeCallback(ToggleObj.Changed, ToggleObj.Value)
            Library:UpdateDependencyBoxes()
        end

        function ToggleObj:SetValue(Val: boolean)
            ToggleObj.Value = Val == true
            ToggleObj:UpdateColors()
            ToggleObj:RunChanged()
        end

        function ToggleObj:OnChanged(Func)
            ToggleObj.Changed = Func
        end

        function ToggleObj:SetDisabled(Disabled: boolean)
            ToggleObj.Disabled = Disabled == true
            if TooltipTable then
                TooltipTable.Disabled = ToggleObj.Disabled
            end
            ToggleObj:UpdateColors()
        end

        function ToggleObj:SetVisible(Visible: boolean)
            ToggleObj.Visible = Visible == true
            OuterWrap.Visible = ToggleObj.Visible
        end

        function ToggleObj:SetText(Text: string)
            TitleLabel.Text = Text
        end

        function ToggleObj:Destroy()
            if TooltipTable then
                TooltipTable:Destroy()
            end
            OuterWrap:Destroy()
            Toggles[Idx] = nil
        end

        Holder.MouseButton1Click:Connect(function()
            if ToggleObj.Disabled then
                return
            end
            ToggleObj:SetValue(not ToggleObj.Value)
        end)

        setmetatable(ToggleObj, BaseAddons)
        Toggles[Idx] = ToggleObj
        ToggleObj:UpdateColors()
        RegisterElement(self, ToggleObj, OuterWrap, Info.Text .. " " .. (Info.Description or ""))
        return ToggleObj
    end

    --// AddSlider (Pluto iPhone Bouncy Capsule Slider + Inline Clickable Value Input Pill) \\--
    function Funcs:AddSlider(Idx: string, Info: { [string]: any })
        Info = Library:Validate(Info, Templates.Slider)

        local Holder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = Info.Visible ~= false,
            Parent = self.Container,
        })
        New("UIListLayout", { Padding = UDim.new(0, 5), Parent = Holder })

        local TopRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            Parent = Holder,
        })

        local TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            FontFace = "FontMedium",
            Position = UDim2.fromOffset(0, 2),
            Size = UDim2.new(1, -76, 0, 16),
            Text = Info.Text,
            TextColor3 = "FontColor",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = TopRow,
        })

        -- Interactive clickable value pill + inline numeric input (works on both PC & Mobile!)
        local ValuePill = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "ElevatedColor",
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(0, 20),
            Text = "",
            Parent = TopRow,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = ValuePill })
        local ValuePillStroke = New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = ValuePill })
        New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = ValuePill })

        local ValueLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            FontFace = "FontSemiBold",
            Size = UDim2.fromOffset(0, 20),
            Text = "",
            TextColor3 = "FontColor",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Center,
            Parent = ValuePill,
        })

        local ValueInput = New("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = "BackgroundColor",
            ClearTextOnFocus = false,
            FontFace = "FontSemiBold",
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(64, 20),
            Text = "",
            TextColor3 = "FontColor",
            TextSize = 11,
            Visible = false,
            ZIndex = 6,
            Parent = TopRow,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = ValueInput })
        New("UIStroke", { Color = "AccentColor", Thickness = 1.2, Parent = ValueInput })

        ValuePill.MouseEnter:Connect(function()
            FillInstance({ Color = "AccentColor" }, ValuePillStroke)
        end)
        ValuePill.MouseLeave:Connect(function()
            FillInstance({ Color = "SubtleBorderColor" }, ValuePillStroke)
        end)
        ValuePill.MouseButton1Click:Connect(function()
            ValuePill.Visible = false
            ValueInput.Visible = true
            ValueInput.Text = tostring(SliderObj.Value)
            ValueInput:CaptureFocus()
        end)

        if Info.Description and Info.Description ~= "" then
            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                Text = Info.Description,
                TextColor3 = "MutedFontColor",
                TextSize = 11,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        local TrackHit = New("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 22),
            Text = "",
            Parent = Holder,
        })

        -- iPhone / macOS Control Center thick capsule slider track
        local TrackBaseH = 16
        local TrackActiveH = 19

        local Track = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "ElevatedColor",
            ClipsDescendants = true,
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.new(1, 0, 0, TrackBaseH),
            Parent = TrackHit,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Track })
        local TrackStroke = New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = Track })

        -- Full-height accent gradient pill fill wrapping the embedded circular white thumb
        local Fill = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.new(0, TrackBaseH, 1, 0),
            ZIndex = 2,
            Parent = Track,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Fill })

        local FillGradient = New("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.Scheme.AccentColor):Lerp(Library.Scheme.AccentColor, 0.45)),
                ColorSequenceKeypoint.new(0.55, Library.Scheme.AccentColor),
                ColorSequenceKeypoint.new(1, Library:GetLighterColor(Library.Scheme.AccentColor)),
            }),
            Parent = Fill,
        })

        -- Embedded circular white iOS thumb nested cleanly inside the right cap of Fill
        local SliderKnob = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.new(1, -1.5, 0.5, 0),
            Size = UDim2.new(0, TrackBaseH - 3, 1, -3),
            ZIndex = 4,
            Parent = Fill,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = SliderKnob })
        New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = SliderKnob })
        local SliderKnobStroke = New("UIStroke", {
            Color = Color3.fromRGB(0, 0, 0),
            Transparency = 0.82,
            Thickness = 1,
            Parent = SliderKnob,
        })

        local SliderObj: any = {
            Type = "Slider",
            Idx = Idx,
            Value = math.clamp(Info.Default or Info.Min, Info.Min, Info.Max),
            Min = Info.Min,
            Max = Info.Max,
            Rounding = Info.Rounding or 0,
            Prefix = Info.Prefix or "",
            Suffix = Info.Suffix or "",
            Disabled = Info.Disabled == true,
            Visible = Info.Visible ~= false,
            Callback = Info.Callback,
            Changed = Info.Changed,
            Holder = Holder,
        }

        local IsDraggingSlider = false

        function SliderObj:UpdateColors()
            FillGradient.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.Scheme.AccentColor):Lerp(Library.Scheme.AccentColor, 0.45)),
                ColorSequenceKeypoint.new(0.55, Library.Scheme.AccentColor),
                ColorSequenceKeypoint.new(1, Library:GetLighterColor(Library.Scheme.AccentColor)),
            })
            TitleLabel.TextTransparency = SliderObj.Disabled and 0.55 or 0
            ValueLabel.TextTransparency = SliderObj.Disabled and 0.55 or 0
            Fill.BackgroundTransparency = SliderObj.Disabled and 0.45 or 0
            SliderKnob.BackgroundTransparency = SliderObj.Disabled and 0.4 or 0
            local _ = SliderKnobStroke
        end

        function SliderObj:Display(Animate: boolean?)
            local Range = math.max(0.0001, SliderObj.Max - SliderObj.Min)
            local Alpha = math.clamp((SliderObj.Value - SliderObj.Min) / Range, 0, 1)
            local CapH = IsDraggingSlider and TrackActiveH or TrackBaseH
            local TargetSize = UDim2.new(Alpha, math.floor((1 - Alpha) * CapH + 0.5), 1, 0)

            if Animate then
                TweenService:Create(Fill, Library.BouncyTweenInfo, { Size = TargetSize }):Play()
            elseif IsDraggingSlider then
                TweenService:Create(Fill, TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = TargetSize }):Play()
            else
                Fill.Size = TargetSize
            end
            local Formatted = if SliderObj.Rounding > 0 then string.format("%." .. SliderObj.Rounding .. "f", SliderObj.Value) else tostring(SliderObj.Value)
            ValueLabel.Text = string.format("%s%s%s", SliderObj.Prefix, Formatted, SliderObj.Suffix)
        end

        function SliderObj:RunChanged()
            Library:SafeCallback(SliderObj.Callback, SliderObj.Value)
            Library:SafeCallback(SliderObj.Changed, SliderObj.Value)
        end

        function SliderObj:SetValue(Val: any, Animate: boolean?)
            local Num = tonumber(Val)
            if not Num then
                return
            end
            Num = Round(math.clamp(Num, SliderObj.Min, SliderObj.Max), SliderObj.Rounding)
            SliderObj.Value = Num
            SliderObj:Display(Animate)
            SliderObj:RunChanged()
        end

        TrackHit.MouseEnter:Connect(function()
            if not SliderObj.Disabled then
                TweenService:Create(Track, Library.BouncyTweenInfo, { Size = UDim2.new(1, 0, 0, TrackBaseH + 2) }):Play()
                FillInstance({ Color = "OutlineColor" }, TrackStroke)
            end
        end)
        TrackHit.MouseLeave:Connect(function()
            if not IsDraggingSlider then
                TweenService:Create(Track, Library.BouncyTweenInfo, { Size = UDim2.new(1, 0, 0, TrackBaseH) }):Play()
                FillInstance({ Color = "SubtleBorderColor" }, TrackStroke)
            end
        end)

        function SliderObj:SetMin(NewMin: number)
            SliderObj.Min = NewMin
            SliderObj:SetValue(SliderObj.Value)
        end

        function SliderObj:SetMax(NewMax: number)
            SliderObj.Max = NewMax
            SliderObj:SetValue(SliderObj.Value)
        end

        function SliderObj:SetPrefix(Prefix: string)
            SliderObj.Prefix = Prefix or ""
            SliderObj:Display()
        end

        function SliderObj:SetSuffix(Suffix: string)
            SliderObj.Suffix = Suffix or ""
            SliderObj:Display()
        end

        function SliderObj:SetText(Text: string)
            TitleLabel.Text = Text
        end

        function SliderObj:SetDisabled(Disabled: boolean)
            SliderObj.Disabled = Disabled == true
            SliderObj:UpdateColors()
        end

        function SliderObj:SetVisible(Visible: boolean)
            SliderObj.Visible = Visible == true
            Holder.Visible = SliderObj.Visible
        end

        function SliderObj:OnChanged(Func)
            SliderObj.Changed = Func
        end

        function SliderObj:Destroy()
            Holder:Destroy()
            Options[Idx] = nil
        end

        local function SetFromInput(InputPosX: number?, Animate: boolean?)
            if SliderObj.Disabled then
                return
            end
            local X = InputPosX or UserInputService:GetMouseLocation().X
            local RelX = math.clamp((X - Track.AbsolutePosition.X) / math.max(1, Track.AbsoluteSize.X), 0, 1)
            local NewVal = SliderObj.Min + (SliderObj.Max - SliderObj.Min) * RelX
            SliderObj:SetValue(NewVal, Animate)
        end

        TrackHit.InputBegan:Connect(function(Input)
            if SliderObj.Disabled then
                return
            end
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                IsDraggingSlider = true
                TweenService:Create(Track, Library.BouncyTweenInfo, { Size = UDim2.new(1, 0, 0, TrackActiveH) }):Play()
                FillInstance({ Color = "AccentColor" }, TrackStroke)
                SetFromInput(Input.Position.X, true)
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 and Info.AllowRightClickInput then
                ValuePill.Visible = false
                ValueInput.Visible = true
                ValueInput.Text = tostring(SliderObj.Value)
                ValueInput:CaptureFocus()
            end
        end)

        Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
            if IsDraggingSlider and (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch) then
                SetFromInput(Input.Position.X, false)
            end
        end))

        Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
            if IsDraggingSlider and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                IsDraggingSlider = false
                TweenService:Create(Track, Library.BouncyTweenInfo, { Size = UDim2.new(1, 0, 0, TrackBaseH) }):Play()
                FillInstance({ Color = "SubtleBorderColor" }, TrackStroke)
                SliderObj:Display(true)
            end
        end))

        ValueInput.FocusLost:Connect(function()
            ValueInput.Visible = false
            ValuePill.Visible = true
            local Num = tonumber(ValueInput.Text)
            if Num then
                SliderObj:SetValue(Num, true)
            end
        end)

        if Info.Tooltip then
            Library:AddTooltip(Info.Tooltip, nil, Holder)
        end

        Options[Idx] = SliderObj
        SliderObj:Display()
        SliderObj:UpdateColors()
        RegisterElement(self, SliderObj, Holder, Info.Text .. " " .. (Info.Description or ""))
        return SliderObj
    end

    --// AddDropdown (Pluto Title + Description + Full-Width Select Box + Overlay Popover) \\--
    function Funcs:AddDropdown(Idx: string, Info: { [string]: any })
        Info = Library:Validate(Info, Templates.Dropdown)

        local Holder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = Info.Visible ~= false,
            Parent = self.Container,
        })
        New("UIListLayout", { Padding = UDim.new(0, 5), Parent = Holder })

        local TitleLabel: TextLabel? = nil
        if Info.Text and Info.Text ~= "" then
            TitleLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                FontFace = "FontMedium",
                Size = UDim2.new(1, 0, 0, 15),
                Text = Info.Text,
                TextColor3 = "FontColor",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        if Info.Description and Info.Description ~= "" then
            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                Text = Info.Description,
                TextColor3 = "MutedFontColor",
                TextSize = 11,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        local SelectBtn = New("TextButton", {
            BackgroundColor3 = "BackgroundColor",
            Size = UDim2.new(1, 0, 0, 30),
            Text = "",
            Parent = Holder,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = SelectBtn })
        local SelectStroke = New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = SelectBtn })

        local SelectIconHolder = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 9, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            Visible = false,
            Parent = SelectBtn,
        })

        local SelectedText = New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -32, 1, 0),
            Text = Info.Placeholder or "Select Mode",
            TextColor3 = "MutedFontColor",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = SelectBtn,
        })

        local Chevron = Library:CreateIcon("chevron-down", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "MutedFontColor",
            Parent = SelectBtn,
        })

        -- Helper: normalize plain strings/numbers OR rich { Icon = "", Value = "", Display = "" } entries
        local function NormalizeItem(Entry: any): { IsDivider: boolean, Title: string?, Value: any, Display: string, Icon: any }
            if typeof(Entry) == "table" then
                if Entry.__PlutoDivider then
                    return { IsDivider = true, Title = Entry.Title, Value = nil, Display = "", Icon = nil }
                end
                local RawVal = if Entry.Value ~= nil then Entry.Value else Entry.Display
                local Disp = (Entry.Display ~= nil and tostring(Entry.Display) ~= "") and tostring(Entry.Display) or tostring(RawVal or "")
                local Ic = (Entry.Icon ~= nil and Entry.Icon ~= "") and Entry.Icon or nil
                return { IsDivider = false, Value = RawVal, Display = Disp, Icon = Ic }
            end
            return { IsDivider = false, Value = Entry, Display = tostring(Entry), Icon = nil }
        end

        -- Initialize values
        local InitialValues = Info.Values or {}
        if Info.SpecialType == "Player" then
            InitialValues = GetPlayers(Info.ExcludeLocalPlayer)
        elseif Info.SpecialType == "Team" then
            InitialValues = GetTeams()
        end

        local DropdownObj: any = {
            Type = "Dropdown",
            Idx = Idx,
            Text = Info.Text or "Select Option",
            Values = InitialValues,
            DisabledValues = Info.DisabledValues or {},
            Multi = Info.Multi == true,
            Searchable = Info.Searchable == true,
            Expandable = Info.Expandable ~= false,
            MaxVisibleDropdownItems = Info.MaxVisibleDropdownItems or 7,
            AllowNull = Info.AllowNull == true,
            SpecialType = Info.SpecialType,
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer == true,
            Placeholder = Info.Placeholder or "Select Mode",
            Disabled = Info.Disabled == true,
            Visible = Info.Visible ~= false,
            Callback = Info.Callback,
            Changed = Info.Changed,
            Value = Info.Multi and {} or nil,
            Holder = Holder,
        }

        local function FindItemByValue(TargetVal: any)
            for _, Entry in DropdownObj.Values do
                local Norm = NormalizeItem(Entry)
                if not Norm.IsDivider and Norm.Value == TargetVal then
                    return Norm
                end
            end
            return nil
        end

        -- Resolve Default value (supports numeric index or raw Value)
        if Info.Default ~= nil then
            if DropdownObj.Multi then
                if typeof(Info.Default) == "table" then
                    for k, v in Info.Default do
                        if typeof(k) == "number" then
                            DropdownObj.Value[v] = true
                        elseif v == true then
                            DropdownObj.Value[k] = true
                        end
                    end
                elseif typeof(Info.Default) == "string" then
                    DropdownObj.Value[Info.Default] = true
                end
            else
                if typeof(Info.Default) == "number" and DropdownObj.Values[Info.Default] ~= nil then
                    local Norm = NormalizeItem(DropdownObj.Values[Info.Default])
                    DropdownObj.Value = Norm.Value
                else
                    DropdownObj.Value = Info.Default
                end
            end
        end

        local function UpdateSelectBtnIcon(IconSource: any)
            for _, Child in SelectIconHolder:GetChildren() do
                Child:Destroy()
            end
            if IconSource then
                Library:CreateIcon(IconSource, {
                    Size = UDim2.fromScale(1, 1),
                    ImageColor3 = "AccentColor",
                    Parent = SelectIconHolder,
                })
                SelectIconHolder.Visible = true
                SelectedText.Position = UDim2.fromOffset(29, 0)
                SelectedText.Size = UDim2.new(1, -50, 1, 0)
            else
                SelectIconHolder.Visible = false
                SelectedText.Position = UDim2.fromOffset(10, 0)
                SelectedText.Size = UDim2.new(1, -32, 1, 0)
            end
        end

        function DropdownObj:Display()
            if DropdownObj.Multi then
                UpdateSelectBtnIcon(nil)
                local Active = {}
                for _, Entry in DropdownObj.Values do
                    local Norm = NormalizeItem(Entry)
                    if not Norm.IsDivider and DropdownObj.Value[Norm.Value] then
                        table.insert(Active, Norm.Display)
                    end
                end
                if #Active == 0 then
                    SelectedText.Text = DropdownObj.Placeholder
                    FillInstance({ TextColor3 = "MutedFontColor" }, SelectedText)
                else
                    SelectedText.Text = table.concat(Active, ", ")
                    FillInstance({ TextColor3 = "FontColor" }, SelectedText)
                end
            else
                if DropdownObj.Value == nil or DropdownObj.Value == "" then
                    UpdateSelectBtnIcon(nil)
                    SelectedText.Text = DropdownObj.Placeholder
                    FillInstance({ TextColor3 = "MutedFontColor" }, SelectedText)
                else
                    local Found = FindItemByValue(DropdownObj.Value)
                    UpdateSelectBtnIcon(Found and Found.Icon or nil)
                    SelectedText.Text = Found and Found.Display or tostring(DropdownObj.Value)
                    FillInstance({ TextColor3 = "FontColor" }, SelectedText)
                end
            end
        end

        function DropdownObj:RunChanged()
            Library:SafeCallback(DropdownObj.Callback, DropdownObj.Value)
            Library:SafeCallback(DropdownObj.Changed, DropdownObj.Value)
            Library:UpdateDependencyBoxes()
        end

        function DropdownObj:GetActiveValues(ReturnCount: boolean?)
            if DropdownObj.Multi then
                local List = {}
                for k, v in DropdownObj.Value do
                    if v then
                        table.insert(List, k)
                    end
                end
                return ReturnCount and #List or List
            else
                if ReturnCount then
                    return DropdownObj.Value ~= nil and 1 or 0
                end
                return DropdownObj.Value
            end
        end

        function DropdownObj:SetValue(Val: any)
            if DropdownObj.Multi then
                local NewMap = {}
                if typeof(Val) == "table" then
                    for k, v in Val do
                        if typeof(k) == "number" then
                            NewMap[v] = true
                        elseif v == true then
                            NewMap[k] = true
                        end
                    end
                end
                DropdownObj.Value = NewMap
            else
                DropdownObj.Value = Val
            end
            DropdownObj:Display()
            DropdownObj:RunChanged()
        end

        function DropdownObj:SetValues(NewValues: { any })
            DropdownObj.Values = NewValues or {}
            DropdownObj:Display()
        end

        function DropdownObj:AddValues(MoreValues: { any })
            for _, v in MoreValues do
                table.insert(DropdownObj.Values, v)
            end
            DropdownObj:Display()
        end

        function DropdownObj:SetDisabledValues(DisabledVals: { any })
            DropdownObj.DisabledValues = DisabledVals or {}
        end

        function DropdownObj:SetDisabled(Disabled: boolean)
            DropdownObj.Disabled = Disabled == true
            if TitleLabel then
                TitleLabel.TextTransparency = DropdownObj.Disabled and 0.55 or 0
            end
            SelectBtn.BackgroundTransparency = DropdownObj.Disabled and 0.45 or 0
        end

        function DropdownObj:SetVisible(Visible: boolean)
            DropdownObj.Visible = Visible == true
            Holder.Visible = DropdownObj.Visible
        end

        function DropdownObj:SetText(Text: string)
            DropdownObj.Text = Text
            if TitleLabel then
                TitleLabel.Text = Text
            end
        end

        function DropdownObj:OnChanged(Func)
            DropdownObj.Changed = Func
        end

        function DropdownObj:Destroy()
            if DropdownObj._Popover and DropdownObj._Popover.Parent then
                SetActivePopover(nil)
            end
            Holder:Destroy()
            Options[Idx] = nil
        end

        --// Expanded Grid Modal View (Select All, Unselect All, Search, Icon Tile Grid) \\--
        local function OpenDropdownGridModal()
            SetActivePopover(nil)

            if DropdownObj.SpecialType == "Player" then
                DropdownObj.Values = GetPlayers(DropdownObj.ExcludeLocalPlayer)
            elseif DropdownObj.SpecialType == "Team" then
                DropdownObj.Values = GetTeams()
            end

            local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
            local ModalW = math.clamp(View.X - 48, 320, 540)
            local ModalH = math.clamp(View.Y - 64, 300, 410)

            local Backdrop = New("TextButton", {
                Name = "PlutoDropdownModalBackdrop",
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = "",
                ZIndex = 230,
                Parent = Overlay,
            })
            TweenService:Create(Backdrop, Library.FastTweenInfo, { BackgroundTransparency = 0.48 }):Play()

            local Modal = New("Frame", {
                Name = "PlutoDropdownGridModal",
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = 0.02,
                ClipsDescendants = true,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(ModalW, ModalH),
                ZIndex = 232,
                Parent = Backdrop,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 14), Parent = Modal })
            New("UIStroke", { Color = "OutlineColor", Thickness = 1.2, Parent = Modal })
            local ModalScale = Library:AttachDPIScale(Modal, 0.90)
            TweenService:Create(ModalScale, Library.BouncyTweenInfo, { Scale = Library.DPIScale }):Play()
            if Library.BlurEnabled then
                local e = Library:AttachUIBlur(Modal, true, "Heavy", 0.02, 0.06, true, false)
                e.FixedOpacity = true
            end

            local function CloseModal()
                TweenService:Create(Backdrop, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                TweenService:Create(ModalScale, Library.FastTweenInfo, { Scale = Library.DPIScale * 0.92 }):Play()
                task.delay(0.14, function()
                    if Backdrop and Backdrop.Parent then
                        Backdrop:Destroy()
                    end
                end)
            end

            -- Modal Header
            local ModalHeader = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 46),
                ZIndex = 233,
                Parent = Modal,
            })
            New("TextLabel", {
                BackgroundTransparency = 1,
                FontFace = "FontBold",
                Position = UDim2.fromOffset(16, 0),
                Size = UDim2.new(1, -130, 1, 0),
                Text = DropdownObj.Text or "Select Option",
                TextColor3 = "FontColor",
                TextSize = 14,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 234,
                Parent = ModalHeader,
            })

            local CountPill = New("TextLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "AccentTintColor",
                FontFace = "FontSemiBold",
                Position = UDim2.new(1, -46, 0.5, 0),
                Size = UDim2.fromOffset(0, 22),
                Text = "0 selected",
                TextColor3 = "AccentColor",
                TextSize = 11,
                ZIndex = 234,
                Parent = ModalHeader,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = CountPill })
            New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = CountPill })

            local CloseBtn = Library:CreateIcon("x", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -14, 0.5, 0),
                Size = UDim2.fromOffset(16, 16),
                ImageColor3 = "MutedFontColor",
                ZIndex = 235,
                Parent = ModalHeader,
            }, true)
            CloseBtn.MouseButton1Click:Connect(CloseModal)

            -- Toolbar Row: Search + Select All + Unselect All
            local Toolbar = New("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(14, 46),
                Size = UDim2.new(1, -28, 0, 32),
                ZIndex = 233,
                Parent = Modal,
            })

            local ActionBtnW = DropdownObj.Multi and 166 or 78
            local ModalSearchFrame = New("Frame", {
                BackgroundColor3 = "MainColor",
                Size = UDim2.new(1, -(ActionBtnW + 8), 1, 0),
                ZIndex = 234,
                Parent = Toolbar,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = ModalSearchFrame })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = ModalSearchFrame })
            Library:CreateIcon("search", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, 0),
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = "DimFontColor",
                ZIndex = 235,
                Parent = ModalSearchFrame,
            })
            local ModalSearchInput = New("TextBox", {
                BackgroundTransparency = 1,
                ClearTextOnFocus = false,
                PlaceholderText = "Search options...",
                PlaceholderColor3 = "DimFontColor",
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -38, 1, 0),
                Text = "",
                TextColor3 = "FontColor",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 235,
                Parent = ModalSearchFrame,
            })

            local ActionRow = New("Frame", {
                AnchorPoint = Vector2.new(1, 0),
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0, ActionBtnW, 1, 0),
                ZIndex = 234,
                Parent = Toolbar,
            })
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 6),
                Parent = ActionRow,
            })

            local ModalQuery = ""
            local GridScroll = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                CanvasSize = UDim2.fromScale(0, 0),
                ClipsDescendants = true,
                Position = UDim2.fromOffset(14, 88),
                ScrollBarImageColor3 = "OutlineColor",
                ScrollBarThickness = 3,
                Size = UDim2.new(1, -28, 1, -142),
                ZIndex = 233,
                Parent = Modal,
            })
            local CellGap = 8
            local GridLayout = New("UIGridLayout", {
                CellPadding = UDim2.fromOffset(CellGap, CellGap),
                CellSize = UDim2.fromOffset(156, 56),
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = GridScroll,
            })
            New("UIPadding", {
                PaddingTop = UDim.new(0, 2),
                PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 2),
                PaddingRight = UDim.new(0, 8),
                Parent = GridScroll,
            })

            local function UpdateGridCellSize()
                local Scale = math.max(0.01, Library.DPIScale)
                local InnerW = (GridScroll.AbsoluteSize.X / Scale) - 10
                if InnerW <= 20 then
                    InnerW = ModalW - 38
                end
                local Cols = if InnerW >= 420 then 3 elseif InnerW >= 250 then 2 else 1
                local DynamicCellW = math.max(100, math.floor((InnerW - (Cols - 1) * CellGap) / Cols))
                GridLayout.CellSize = UDim2.fromOffset(DynamicCellW, 56)
            end
            UpdateGridCellSize()
            GridScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateGridCellSize)

            local function UpdateModalCount()
                local C = DropdownObj:GetActiveValues(true)
                CountPill.Text = string.format("%d selected", C)
            end

            local function RebuildGrid()
                for _, Child in GridScroll:GetChildren() do
                    if Child:IsA("GuiObject") then
                        Child:Destroy()
                    end
                end
                UpdateModalCount()

                for _, Entry in DropdownObj.Values do
                    local Norm = NormalizeItem(Entry)
                    if Norm.IsDivider then
                        continue
                    end
                    if ModalQuery ~= "" and not MatchesQuery(Norm.Display, ModalQuery) and not MatchesQuery(Norm.Value, ModalQuery) then
                        continue
                    end

                    local IsDisabled = table.find(DropdownObj.DisabledValues, Norm.Value) ~= nil
                    local IsSelected = if DropdownObj.Multi then (DropdownObj.Value[Norm.Value] == true) else (DropdownObj.Value == Norm.Value)

                    local Tile = New("TextButton", {
                        BackgroundColor3 = IsSelected and "AccentTintColor" or "MainColor",
                        Size = UDim2.fromScale(1, 1),
                        Text = "",
                        ZIndex = 234,
                        Parent = GridScroll,
                    })
                    New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Tile })
                    local TileStroke = New("UIStroke", {
                        Color = IsSelected and "AccentColor" or "SubtleBorderColor",
                        Thickness = IsSelected and 1.4 or 1,
                        Parent = Tile,
                    })

                    local TextX = 12
                    if Norm.Icon then
                        local IconBox = New("Frame", {
                            AnchorPoint = Vector2.new(0, 0.5),
                            BackgroundColor3 = IsSelected and "AccentColor" or "ElevatedColor",
                            BackgroundTransparency = IsSelected and 0.15 or 0,
                            Position = UDim2.new(0, 10, 0.5, 0),
                            Size = UDim2.fromOffset(32, 32),
                            ZIndex = 235,
                            Parent = Tile,
                        })
                        New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = IconBox })
                        Library:CreateIcon(Norm.Icon, {
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Position = UDim2.fromScale(0.5, 0.5),
                            Size = UDim2.fromOffset(16, 16),
                            ImageColor3 = IsSelected and "FontColor" or "MutedFontColor",
                            ZIndex = 236,
                            Parent = IconBox,
                        })
                        TextX = 50
                    end

                    New("TextLabel", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        BackgroundTransparency = 1,
                        FontFace = IsSelected and "FontSemiBold" or "FontMedium",
                        Position = UDim2.new(0, TextX, 0.5, 0),
                        Size = UDim2.new(1, -(TextX + 24), 0, 32),
                        Text = Norm.Display,
                        TextColor3 = IsSelected and "FontColor" or (IsDisabled and "DimFontColor" or "MutedFontColor"),
                        TextSize = 12,
                        TextWrapped = true,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = 235,
                        Parent = Tile,
                    })

                    if IsSelected then
                        Library:CreateIcon("check", {
                            AnchorPoint = Vector2.new(1, 0),
                            Position = UDim2.new(1, -8, 0, 8),
                            Size = UDim2.fromOffset(12, 12),
                            ImageColor3 = "AccentColor",
                            ZIndex = 236,
                            Parent = Tile,
                        })
                    end

                    if not IsDisabled then
                        Tile.MouseEnter:Connect(function()
                            if not IsSelected then
                                FillInstance({ Color = "OutlineColor" }, TileStroke)
                            end
                        end)
                        Tile.MouseLeave:Connect(function()
                            if not IsSelected then
                                FillInstance({ Color = "SubtleBorderColor" }, TileStroke)
                            end
                        end)
                        Tile.MouseButton1Click:Connect(function()
                            if DropdownObj.Multi then
                                DropdownObj.Value[Norm.Value] = not DropdownObj.Value[Norm.Value]
                                if not DropdownObj.Value[Norm.Value] then
                                    DropdownObj.Value[Norm.Value] = nil
                                end
                                DropdownObj:Display()
                                DropdownObj:RunChanged()
                                RebuildGrid()
                            else
                                if DropdownObj.AllowNull and DropdownObj.Value == Norm.Value then
                                    DropdownObj.Value = nil
                                else
                                    DropdownObj.Value = Norm.Value
                                end
                                DropdownObj:Display()
                                DropdownObj:RunChanged()
                                RebuildGrid()
                            end
                        end)
                    end
                end
            end

            if DropdownObj.Multi then
                local SelectAllBtn = New("TextButton", {
                    BackgroundColor3 = "ElevatedColor",
                    FontFace = "FontMedium",
                    LayoutOrder = 1,
                    Size = UDim2.new(0, 76, 1, 0),
                    Text = "Select All",
                    TextColor3 = "FontColor",
                    TextSize = 11,
                    ZIndex = 235,
                    Parent = ActionRow,
                })
                New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = SelectAllBtn })
                New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = SelectAllBtn })
                SelectAllBtn.MouseButton1Click:Connect(function()
                    for _, Entry in DropdownObj.Values do
                        local Norm = NormalizeItem(Entry)
                        if not Norm.IsDivider and table.find(DropdownObj.DisabledValues, Norm.Value) == nil then
                            if ModalQuery == "" or MatchesQuery(Norm.Display, ModalQuery) or MatchesQuery(Norm.Value, ModalQuery) then
                                DropdownObj.Value[Norm.Value] = true
                            end
                        end
                    end
                    DropdownObj:Display()
                    DropdownObj:RunChanged()
                    RebuildGrid()
                end)
            end

            local ClearAllBtn = New("TextButton", {
                BackgroundColor3 = "ElevatedColor",
                FontFace = "FontMedium",
                LayoutOrder = 2,
                Size = UDim2.new(0, DropdownObj.Multi and 84 or 76, 1, 0),
                Text = DropdownObj.Multi and "Unselect All" or "Clear",
                TextColor3 = "MutedFontColor",
                TextSize = 11,
                ZIndex = 235,
                Parent = ActionRow,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = ClearAllBtn })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = ClearAllBtn })
            ClearAllBtn.MouseButton1Click:Connect(function()
                if DropdownObj.Multi then
                    table.clear(DropdownObj.Value)
                elseif DropdownObj.AllowNull then
                    DropdownObj.Value = nil
                end
                DropdownObj:Display()
                DropdownObj:RunChanged()
                RebuildGrid()
            end)

            -- Modal Footer
            local Footer = New("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 14, 1, -10),
                Size = UDim2.new(1, -28, 0, 34),
                ZIndex = 233,
                Parent = Modal,
            })
            local DoneBtn = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundColor3 = "AccentColor",
                FontFace = "FontSemiBold",
                Position = UDim2.fromScale(1, 0.5),
                Size = UDim2.fromOffset(88, 30),
                Text = "Done",
                TextColor3 = Color3.fromRGB(13, 14, 18),
                TextSize = 12,
                ZIndex = 234,
                Parent = Footer,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = DoneBtn })
            DoneBtn.MouseButton1Click:Connect(CloseModal)

            Backdrop.MouseButton1Click:Connect(function()
                CloseModal()
            end)

            ModalSearchInput:GetPropertyChangedSignal("Text"):Connect(function()
                ModalQuery = LowerText(Trim(ModalSearchInput.Text))
                RebuildGrid()
            end)

            RebuildGrid()
        end

        --// Sticky Attached Dropdown Popover (stays locked flush to SelectBtn while scrolling/dragging!) \\--
        local function OpenDropdownMenu()
            if DropdownObj.Disabled then
                return
            end
            if DropdownObj._Popover and DropdownObj._Popover.Parent then
                SetActivePopover(nil, DropdownObj._Popover)
                return
            end

            if DropdownObj.SpecialType == "Player" then
                DropdownObj.Values = GetPlayers(DropdownObj.ExcludeLocalPlayer)
            elseif DropdownObj.SpecialType == "Team" then
                DropdownObj.Values = GetTeams()
            end

            local ScaleNow = math.max(0.01, Library.DPIScale)
            local Width = math.max(150, SelectBtn.AbsoluteSize.X / ScaleNow)
            local ItemHeight = 28
            local VisibleCount = math.min(DropdownObj.MaxVisibleDropdownItems, math.max(1, #DropdownObj.Values))
            local ShowTopTools = DropdownObj.Searchable or DropdownObj.Expandable
            local TopBarH = ShowTopTools and 32 or 0
            local ListH = VisibleCount * (ItemHeight + 2) + 8
            local TargetH = ListH + TopBarH

            -- High-contrast dark frosted backing attached seamlessly to SelectBtn (DPI-scaled!)
            local Popover = New("Frame", {
                Name = "PlutoDropdownPopover",
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = 0.02,
                ClipsDescendants = true,
                Size = UDim2.fromOffset(Width, TargetH),
                ZIndex = 155,
                Parent = Overlay,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 9), Parent = Popover })
            New("UIStroke", { Color = "AccentColor", Transparency = 0.45, Thickness = 1.2, Parent = Popover })
            Library:AttachDPIScale(Popover)
            if Library.BlurEnabled then
                local e = Library:AttachUIBlur(Popover, true, "Heavy", 0.02, 0.04, true, false)
                e.FixedOpacity = true
            end

            local FilterQuery = ""
            if ShowTopTools then
                local MiniBar = New("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(6, 5),
                    Size = UDim2.new(1, -12, 0, 24),
                    ZIndex = 157,
                    Parent = Popover,
                })

                local SearchWOffset = DropdownObj.Expandable and -28 or 0
                if DropdownObj.Searchable or #DropdownObj.Values > 5 then
                    local SearchHolder = New("Frame", {
                        BackgroundColor3 = "MainColor",
                        Size = UDim2.new(1, SearchWOffset, 1, 0),
                        ZIndex = 157,
                        Parent = MiniBar,
                    })
                    New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = SearchHolder })
                    New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = SearchHolder })

                    local SearchInput = New("TextBox", {
                        BackgroundTransparency = 1,
                        ClearTextOnFocus = false,
                        PlaceholderText = "Search...",
                        PlaceholderColor3 = "DimFontColor",
                        Position = UDim2.fromOffset(8, 0),
                        Size = UDim2.new(1, -14, 1, 0),
                        Text = "",
                        TextColor3 = "FontColor",
                        TextSize = 11,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = 158,
                        Parent = SearchHolder,
                    })
                    SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
                        FilterQuery = LowerText(Trim(SearchInput.Text))
                        -- RebuildItems declared below
                        if DropdownObj._RebuildOpenList then
                            DropdownObj._RebuildOpenList()
                        end
                    end)
                else
                    New("TextLabel", {
                        BackgroundTransparency = 1,
                        FontFace = "FontMedium",
                        Position = UDim2.fromOffset(4, 0),
                        Size = UDim2.new(1, SearchWOffset - 4, 1, 0),
                        Text = DropdownObj.Multi and "Select multiple" or "Select option",
                        TextColor3 = "DimFontColor",
                        TextSize = 10,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = 158,
                        Parent = MiniBar,
                    })
                end

                if DropdownObj.Expandable then
                    local ExpandModalBtn = New("TextButton", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        BackgroundColor3 = "ElevatedColor",
                        Position = UDim2.fromScale(1, 0.5),
                        Size = UDim2.fromOffset(24, 24),
                        Text = "",
                        ZIndex = 158,
                        Parent = MiniBar,
                    })
                    New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = ExpandModalBtn })
                    New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = ExpandModalBtn })
                    Library:CreateIcon("maximize-2", {
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        Size = UDim2.fromOffset(12, 12),
                        ImageColor3 = "AccentColor",
                        ZIndex = 159,
                        Parent = ExpandModalBtn,
                    })
                    Library:AddTooltip("Expand Grid Modal", nil, ExpandModalBtn)
                    ExpandModalBtn.MouseButton1Click:Connect(OpenDropdownGridModal)
                end
            end

            local ListScroll = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                CanvasSize = UDim2.fromScale(0, 0),
                Position = UDim2.fromOffset(0, TopBarH),
                ScrollBarImageColor3 = "OutlineColor",
                ScrollBarThickness = 3,
                Size = UDim2.new(1, 0, 1, -TopBarH),
                ZIndex = 156,
                Parent = Popover,
            })
            New("UIListLayout", { Padding = UDim.new(0, 2), Parent = ListScroll })
            New("UIPadding", {
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 4),
                PaddingRight = UDim.new(0, 4),
                Parent = ListScroll,
            })

            local function RebuildItems()
                for _, Child in ListScroll:GetChildren() do
                    if Child:IsA("GuiObject") then
                        Child:Destroy()
                    end
                end

                local RowZ = Popover.ZIndex + 2
                local ContentZ = Popover.ZIndex + 3

                for _, Entry in DropdownObj.Values do
                    local Norm = NormalizeItem(Entry)
                    if Norm.IsDivider then
                        New("TextLabel", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, 18),
                            Text = Norm.Title or "───",
                            TextColor3 = "DimFontColor",
                            TextSize = 10,
                            ZIndex = RowZ,
                            Parent = ListScroll,
                        })
                        continue
                    end

                    if FilterQuery ~= "" and not MatchesQuery(Norm.Display, FilterQuery) and not MatchesQuery(Norm.Value, FilterQuery) then
                        continue
                    end

                    local IsDisabled = table.find(DropdownObj.DisabledValues, Norm.Value) ~= nil
                    local IsSelected = if DropdownObj.Multi then (DropdownObj.Value[Norm.Value] == true) else (DropdownObj.Value == Norm.Value)

                    local Row = New("TextButton", {
                        BackgroundColor3 = IsSelected and "AccentTintColor" or "MainColor",
                        BackgroundTransparency = IsSelected and 0 or 1,
                        Size = UDim2.new(1, 0, 0, ItemHeight),
                        Text = "",
                        ZIndex = RowZ,
                        Parent = ListScroll,
                    })
                    New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = Row })

                    local LabelOffset = 8
                    if Norm.Icon then
                        Library:CreateIcon(Norm.Icon, {
                            AnchorPoint = Vector2.new(0, 0.5),
                            Position = UDim2.new(0, 8, 0.5, 0),
                            Size = UDim2.fromOffset(14, 14),
                            ImageColor3 = IsSelected and "AccentColor" or "MutedFontColor",
                            ZIndex = ContentZ,
                            Parent = Row,
                        })
                        LabelOffset = 28
                    end

                    New("TextLabel", {
                        BackgroundTransparency = 1,
                        FontFace = IsSelected and "FontSemiBold" or "Font",
                        Position = UDim2.fromOffset(LabelOffset, 0),
                        Size = UDim2.new(1, -(LabelOffset + 22), 1, 0),
                        Text = Norm.Display,
                        TextColor3 = IsSelected and "AccentColor" or (IsDisabled and "DimFontColor" or "FontColor"),
                        TextSize = 12,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = ContentZ,
                        Parent = Row,
                    })

                    if IsSelected then
                        Library:CreateIcon("check", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, -8, 0.5, 0),
                            Size = UDim2.fromOffset(12, 12),
                            ImageColor3 = "AccentColor",
                            ZIndex = ContentZ,
                            Parent = Row,
                        })
                    end

                    if not IsDisabled then
                        Row.MouseEnter:Connect(function()
                            if not IsSelected then
                                FillInstance({ BackgroundColor3 = "ElevatedColor", BackgroundTransparency = 0 }, Row)
                            end
                        end)
                        Row.MouseLeave:Connect(function()
                            if not IsSelected then
                                Row.BackgroundTransparency = 1
                            end
                        end)
                        Row.MouseButton1Click:Connect(function()
                            if DropdownObj.Multi then
                                DropdownObj.Value[Norm.Value] = not DropdownObj.Value[Norm.Value]
                                if not DropdownObj.Value[Norm.Value] then
                                    DropdownObj.Value[Norm.Value] = nil
                                end
                                DropdownObj:Display()
                                DropdownObj:RunChanged()
                                RebuildItems()
                            else
                                if DropdownObj.AllowNull and DropdownObj.Value == Norm.Value then
                                    DropdownObj.Value = nil
                                else
                                    DropdownObj.Value = Norm.Value
                                end
                                DropdownObj:Display()
                                DropdownObj:RunChanged()
                                SetActivePopover(nil, Popover)
                            end
                        end)
                    end
                end
            end

            DropdownObj._RebuildOpenList = RebuildItems
            RebuildItems()

            -- Lock/stick popover directly to SelectBtn every frame so scrolling or dragging never detaches it
            local function SyncStickyPosition()
                if not (Popover and Popover.Parent and SelectBtn and SelectBtn.Parent) then
                    return
                end
                if not Library.Toggled or not SelectBtn.Visible then
                    SetActivePopover(nil, Popover)
                    return
                end
                local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
                local Scale = math.max(0.01, Library.DPIScale)
                local APos = SelectBtn.AbsolutePosition
                local ASize = SelectBtn.AbsoluteSize
                local LogicalW = math.max(140, ASize.X / Scale)
                local VisualW = LogicalW * Scale
                local VisualH = Popover.AbsoluteSize.Y
                local X = math.clamp(APos.X, 6, math.max(6, View.X - VisualW - 6))
                local BelowY = APos.Y + ASize.Y + 2
                local Y = if (BelowY + TargetH * Scale <= View.Y - 8) then BelowY else math.max(8, APos.Y - VisualH - 2)
                Popover.Position = UDim2.fromOffset(X, Y)
                if math.abs(Popover.Size.X.Offset - LogicalW) > 1 then
                    Popover.Size = UDim2.fromOffset(LogicalW, Popover.Size.Y.Offset)
                end
            end

            SyncStickyPosition()
            if Library.Animations.Dropdown then
                Popover.Size = UDim2.fromOffset(Width, math.min(26, TargetH))
                TweenService:Create(Popover, Library.BouncyTweenInfo, { Size = UDim2.fromOffset(Width, TargetH) }):Play()
            end

            local StickyConn = RunService.RenderStepped:Connect(SyncStickyPosition)

            DropdownObj._Popover = Popover
            TweenService:Create(Chevron, Library.BouncyTweenInfo, { Rotation = 180 }):Play()
            FillInstance({ Color = "AccentColor" }, SelectStroke)

            SetActivePopover({
                Frame = Popover,
                Anchor = SelectBtn,
                Close = function()
                    if StickyConn then
                        StickyConn:Disconnect()
                        StickyConn = nil
                    end
                    DropdownObj._RebuildOpenList = nil
                    if Popover and Popover.Parent then
                        Popover:Destroy()
                    end
                    DropdownObj._Popover = nil
                    if Chevron and Chevron.Parent then
                        TweenService:Create(Chevron, Library.FastTweenInfo, { Rotation = 0 }):Play()
                    end
                    if SelectStroke and SelectStroke.Parent then
                        FillInstance({ Color = "SubtleBorderColor" }, SelectStroke)
                    end
                end,
            })
        end

        DropdownObj.OpenModal = OpenDropdownGridModal
        SelectBtn.MouseButton1Click:Connect(OpenDropdownMenu)

        if Info.Tooltip then
            Library:AddTooltip(Info.Tooltip, nil, Holder)
        end

        Options[Idx] = DropdownObj
        DropdownObj:Display()
        RegisterElement(self, DropdownObj, Holder, (Info.Text or "") .. " " .. (Info.Description or ""))
        return DropdownObj
    end

    --// Standalone AddColorPicker inside a Module or Groupbox (like "Placement Color" #89B1F8 [dot]) \\--
    function Funcs:AddColorPicker(Idx: string, Info: { [string]: any })
        Info = Library:Validate(Info, Templates.ColorPicker)
        local LabelTitle = Info.Text or Info.Title or Idx

        local Holder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            Parent = self.Container,
        })

        CreateTextBlock(Holder, LabelTitle, Info.Description, 98, false)

        local RightRow = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(0, 22),
            Parent = Holder,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            Parent = RightRow,
        })

        local HexBadge = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "ElevatedColor",
            FontFace = "FontMedium",
            LayoutOrder = 1,
            Size = UDim2.fromOffset(0, 20),
            Text = "#89B1F8",
            TextColor3 = "MutedFontColor",
            TextSize = 10,
            Parent = RightRow,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = HexBadge })
        New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = HexBadge })

        local SwatchOuter = New("TextButton", {
            BackgroundColor3 = Info.Default,
            LayoutOrder = 2,
            Size = UDim2.fromOffset(17, 17),
            Text = "",
            Parent = RightRow,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = SwatchOuter })
        New("UIStroke", { Color = "OutlineColor", Thickness = 2, Parent = SwatchOuter })

        local CP = CreateColorPickerObject(Idx, Info, SwatchOuter, HexBadge)
        RegisterElement(self, CP, Holder, LabelTitle .. " " .. (Info.Description or ""))
        return CP
    end

    --// Standalone AddKeyPicker inside a Module or Groupbox (like "Keybind" + description + pill) \\--
    function Funcs:AddKeyPicker(Idx: string, Info: { [string]: any })
        Info = Library:Validate(Info, Templates.KeyPicker)
        local LabelTitle = Info.Text or "Keybind"

        local Holder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            Parent = self.Container,
        })

        CreateTextBlock(Holder, LabelTitle, Info.Description, 58, false)

        local KeyBtn = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "ElevatedColor",
            FontFace = "FontSemiBold",
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(30, 22),
            Text = "n/a",
            TextColor3 = "DimFontColor",
            TextSize = 11,
            Parent = Holder,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = KeyBtn })
        New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = KeyBtn })
        New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = KeyBtn })

        local ParentToggle = self.IsModule and self or nil
        local OnDisplay = nil
        if self.IsModule and self._SyncKeybindBadge then
            OnDisplay = function(DisplayStr: string, IsBound: boolean)
                self._SyncKeybindBadge(DisplayStr, IsBound)
            end
        end

        local KP = CreateKeyPickerObject(Idx, Info, KeyBtn, ParentToggle, OnDisplay)
        if self.IsModule and not self.KeyPicker then
            self.KeyPicker = KP
        end
        RegisterElement(self, KP, Holder, LabelTitle .. " " .. (Info.Description or ""))
        return KP
    end

    --// AddInput \\--
    function Funcs:AddInput(Idx: string, Info: { [string]: any })
        Info = Library:Validate(Info, Templates.Input)

        local Holder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = Info.Visible ~= false,
            Parent = self.Container,
        })
        New("UIListLayout", { Padding = UDim.new(0, 5), Parent = Holder })

        local TitleLabel: TextLabel? = nil
        if Info.Text and Info.Text ~= "" then
            TitleLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                FontFace = "FontMedium",
                Size = UDim2.new(1, 0, 0, 15),
                Text = Info.Text,
                TextColor3 = "FontColor",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        if Info.Description and Info.Description ~= "" then
            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                Text = Info.Description,
                TextColor3 = "MutedFontColor",
                TextSize = 11,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        local BoxFrame = New("Frame", {
            BackgroundColor3 = "BackgroundColor",
            Size = UDim2.new(1, 0, 0, 30),
            Parent = Holder,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = BoxFrame })
        local BoxStroke = New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = BoxFrame })

        local TextBox = New("TextBox", {
            BackgroundTransparency = 1,
            ClearTextOnFocus = Info.ClearTextOnFocus == true,
            PlaceholderText = Info.Placeholder or "",
            PlaceholderColor3 = "DimFontColor",
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -20, 1, 0),
            Text = tostring(Info.Default or ""),
            TextColor3 = "FontColor",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = BoxFrame,
        })

        local InputObj: any = {
            Type = "Input",
            Idx = Idx,
            Value = tostring(Info.Default or ""),
            Numeric = Info.Numeric == true,
            Finished = Info.Finished == true,
            AllowEmpty = Info.AllowEmpty ~= false,
            EmptyReset = Info.EmptyReset or "---",
            Disabled = Info.Disabled == true,
            Visible = Info.Visible ~= false,
            Callback = Info.Callback,
            Changed = Info.Changed,
            VerifyValue = Info.VerifyValue,
            Holder = Holder,
        }

        function InputObj:RunChanged()
            Library:SafeCallback(InputObj.Callback, InputObj.Value)
            Library:SafeCallback(InputObj.Changed, InputObj.Value)
        end

        function InputObj:SetValue(NewText: string)
            NewText = tostring(NewText or "")
            if InputObj.Numeric and NewText ~= "" and not tonumber(NewText) then
                TextBox.Text = InputObj.Value
                return
            end
            if not InputObj.AllowEmpty and NewText == "" then
                NewText = InputObj.EmptyReset
            end
            if InputObj.VerifyValue then
                local ok, valid = pcall(InputObj.VerifyValue, NewText)
                if ok and valid == false then
                    TextBox.Text = InputObj.Value
                    return
                end
            end
            InputObj.Value = NewText
            if TextBox.Text ~= NewText then
                TextBox.Text = NewText
            end
            InputObj:RunChanged()
        end

        function InputObj:OnChanged(Func)
            InputObj.Changed = Func
        end

        function InputObj:SetText(Text: string)
            if TitleLabel then
                TitleLabel.Text = Text
            end
        end

        function InputObj:SetDisabled(Disabled: boolean)
            InputObj.Disabled = Disabled == true
            TextBox.TextEditable = not InputObj.Disabled
        end

        function InputObj:SetVisible(Visible: boolean)
            InputObj.Visible = Visible == true
            Holder.Visible = InputObj.Visible
        end

        function InputObj:Destroy()
            Holder:Destroy()
            Options[Idx] = nil
        end

        TextBox.Focused:Connect(function()
            FillInstance({ Color = "AccentColor" }, BoxStroke)
        end)

        TextBox.FocusLost:Connect(function()
            FillInstance({ Color = "SubtleBorderColor" }, BoxStroke)
            InputObj:SetValue(TextBox.Text)
        end)

        if not InputObj.Finished then
            TextBox:GetPropertyChangedSignal("Text"):Connect(function()
                if not InputObj.Disabled then
                    InputObj.Value = TextBox.Text
                    InputObj:RunChanged()
                end
            end)
        end

        Options[Idx] = InputObj
        RegisterElement(self, InputObj, Holder, (Info.Text or "") .. " " .. (Info.Description or ""))
        return InputObj
    end

    --// AddButton (Supports both table config and Obsidian 2-arg form, plus chained :AddButton sub-buttons) \\--
    function Funcs:AddButton(...)
        local First, Second = select(1, ...), select(2, ...)
        local Info: { [string]: any }
        if typeof(First) == "table" then
            Info = First
        else
            Info = { Text = tostring(First or "Button"), Func = Second }
        end

        local Row = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 34),
            Visible = Info.Visible ~= false,
            Parent = self.Container,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            Padding = UDim.new(0, 6),
            Parent = Row,
        })

        local RowSlots: { Frame } = {}

        local function ResizeRowButtons()
            local Count = #RowSlots
            if Count == 0 then
                return
            end
            local GapTotal = (Count - 1) * 6
            for _, Slot in RowSlots do
                Slot.Size = UDim2.new(1 / Count, -GapTotal / Count, 0, 30)
            end
        end

        local function CreateSingleButton(BtnInfo: { [string]: any })
            local Text = tostring(BtnInfo.Text or "Button")
            local Func = BtnInfo.Func or BtnInfo.Callback
            local DoubleClick = BtnInfo.DoubleClick == true
            local HoldDuration = tonumber(BtnInfo.HoldDuration or BtnInfo.HoldTime) or 0
            local Risky = BtnInfo.Risky == true
            local Disabled = BtnInfo.Disabled == true

            -- Outer non-clipping slot lets the button smoothly pull UP by -2px on hover!
            local Slot = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 30),
                Parent = Row,
            })

            local Btn = New("TextButton", {
                BackgroundColor3 = "ElevatedColor",
                ClipsDescendants = true,
                FontFace = "FontMedium",
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.fromScale(1, 1),
                Text = "",
                Parent = Slot,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = Btn })
            local Stroke = New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = Btn })
            local GlowEntry = Library:AttachGlow(Btn, 0.80, 2.2)

            -- Subtle vertical top highlight gradient on button
            New("UIGradient", {
                Rotation = 90,
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(224, 226, 238)),
                }),
                Parent = Btn,
            })

            -- Animated Hold progress fill bar (used when HoldDuration > 0)
            local HoldFill = New("Frame", {
                BackgroundColor3 = Risky and "RedColor" or "AccentColor",
                BackgroundTransparency = 0.25,
                Size = UDim2.fromScale(0, 1),
                Visible = HoldDuration > 0,
                ZIndex = 2,
                Parent = Btn,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = HoldFill })

            local BtnLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                FontFace = "FontMedium",
                Size = UDim2.fromScale(1, 1),
                Text = Text,
                TextColor3 = Risky and "RedColor" or "FontColor",
                TextSize = 12,
                ZIndex = 4,
                Parent = Btn,
            })

            table.insert(RowSlots, Slot)
            ResizeRowButtons()

            local BtnObj: any = {
                Type = "Button",
                Text = Text,
                Func = Func,
                Disabled = Disabled,
                DoubleClick = DoubleClick,
                HoldDuration = HoldDuration,
                Risky = Risky,
                Holder = Row,
                Button = Btn,
            }

            local ConfirmPending = false
            local Holding = false
            local HoldToken = 0
            local TooltipTable = (BtnInfo.Tooltip or BtnInfo.DisabledTooltip) and Library:AddTooltip(BtnInfo.Tooltip, BtnInfo.DisabledTooltip, Btn) or nil

            -- Pull-up hover lift (-2px) + glowing accent bloom!
            Btn.MouseEnter:Connect(function()
                if BtnObj.Disabled then
                    return
                end
                TweenService:Create(Btn, Library.BouncyTweenInfo, { Position = UDim2.fromOffset(0, -2) }):Play()
                FillInstance({ Color = Risky and "RedColor" or "AccentColor" }, Stroke)
                if Library.GlowEnabled and GlowEntry.Stroke then
                    TweenService:Create(GlowEntry.Stroke, Library.FastTweenInfo, { Transparency = 0.42 }):Play()
                end
            end)
            Btn.MouseLeave:Connect(function()
                TweenService:Create(Btn, Library.BouncyTweenInfo, { Position = UDim2.fromOffset(0, 0) }):Play()
                FillInstance({ Color = "SubtleBorderColor" }, Stroke)
                if GlowEntry.Stroke then
                    TweenService:Create(GlowEntry.Stroke, Library.FastTweenInfo, {
                        Transparency = Library.GlowEnabled and GlowEntry.BaseTransparency or 1,
                    }):Play()
                end
            end)

            if HoldDuration > 0 then
                Btn.InputBegan:Connect(function(Input)
                    if BtnObj.Disabled then
                        return
                    end
                    if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                        Holding = true
                        HoldToken += 1
                        local MyToken = HoldToken
                        TweenService:Create(Btn, Library.FastTweenInfo, { Position = UDim2.fromOffset(0, 0) }):Play()
                        TweenService:Create(HoldFill, TweenInfo.new(HoldDuration, Enum.EasingStyle.Linear), {
                            Size = UDim2.fromScale(1, 1),
                        }):Play()

                        task.spawn(function()
                            local StartT = os.clock()
                            while Holding and HoldToken == MyToken do
                                local Elapsed = os.clock() - StartT
                                local Rem = math.max(0, HoldDuration - Elapsed)
                                if Elapsed >= HoldDuration then
                                    Holding = false
                                    BtnLabel.Text = BtnObj.Text
                                    TweenService:Create(HoldFill, Library.BouncyTweenInfo, { Size = UDim2.fromScale(0, 1) }):Play()
                                    TweenService:Create(Btn, Library.BouncyTweenInfo, { Position = UDim2.fromOffset(0, -2) }):Play()
                                    Library:SafeCallback(BtnObj.Func)
                                    return
                                end
                                BtnLabel.Text = string.format("Hold... %.1fs", Rem)
                                task.wait(0.05)
                            end
                        end)
                    end
                end)

                Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
                    if Holding and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                        Holding = false
                        HoldToken += 1
                        BtnLabel.Text = BtnObj.Text
                        TweenService:Create(HoldFill, Library.BouncyTweenInfo, { Size = UDim2.fromScale(0, 1) }):Play()
                    end
                end))
            else
                Btn.MouseButton1Down:Connect(function()
                    if not BtnObj.Disabled then
                        TweenService:Create(Btn, Library.FastTweenInfo, { Position = UDim2.fromOffset(0, 1) }):Play()
                    end
                end)
                Btn.MouseButton1Up:Connect(function()
                    if not BtnObj.Disabled then
                        TweenService:Create(Btn, Library.BouncyTweenInfo, { Position = UDim2.fromOffset(0, -2) }):Play()
                    end
                end)
                Btn.MouseButton1Click:Connect(function()
                    if BtnObj.Disabled then
                        return
                    end
                    if BtnObj.DoubleClick and not ConfirmPending then
                        ConfirmPending = true
                        BtnLabel.Text = "Confirm?"
                        FillInstance({ TextColor3 = "AccentColor" }, BtnLabel)
                        task.delay(1.8, function()
                            if ConfirmPending then
                                ConfirmPending = false
                                BtnLabel.Text = BtnObj.Text
                                FillInstance({ TextColor3 = BtnObj.Risky and "RedColor" or "FontColor" }, BtnLabel)
                            end
                        end)
                        return
                    end
                    ConfirmPending = false
                    BtnLabel.Text = BtnObj.Text
                    FillInstance({ TextColor3 = BtnObj.Risky and "RedColor" or "FontColor" }, BtnLabel)
                    Library:SafeCallback(BtnObj.Func)
                end)
            end

            function BtnObj:AddButton(...)
                local a, b = select(1, ...), select(2, ...)
                local SubInfo = typeof(a) == "table" and a or { Text = tostring(a or "Button"), Func = b }
                return CreateSingleButton(SubInfo)
            end

            function BtnObj:SetText(NewText: string)
                BtnObj.Text = NewText
                BtnLabel.Text = NewText
            end

            function BtnObj:SetDisabled(Val: boolean)
                BtnObj.Disabled = Val == true
                BtnLabel.TextTransparency = BtnObj.Disabled and 0.55 or 0
                if TooltipTable then
                    TooltipTable.Disabled = BtnObj.Disabled
                end
            end

            function BtnObj:SetVisible(Val: boolean)
                Slot.Visible = Val == true
            end

            function BtnObj:Destroy()
                if TooltipTable then
                    TooltipTable:Destroy()
                end
                Slot:Destroy()
            end

            if Disabled then
                BtnObj:SetDisabled(true)
            end

            table.insert(Buttons, BtnObj)
            return BtnObj
        end

        local Primary = CreateSingleButton(Info)
        RegisterElement(self, Primary, Row, Primary.Text)
        return Primary
    end

    --// Convenience Shorthand: AddHoldButton (Hold for X seconds with animated fill bar) \\--
    function Funcs:AddHoldButton(InfoOrText: any, DurationOrFunc: any, MaybeFunc: any)
        local Info: { [string]: any }
        if typeof(InfoOrText) == "table" then
            Info = table.clone(InfoOrText)
            Info.HoldDuration = Info.HoldDuration or Info.HoldTime or 1.2
        else
            Info = {
                Text = tostring(InfoOrText or "Hold"),
                HoldDuration = tonumber(DurationOrFunc) or 1.2,
                Func = MaybeFunc,
            }
        end
        return self:AddButton(Info)
    end

    --// Nested Groupbox (Default: Clean boxless collapsible section; Optional Boxed / Variant = "Card" | "Compact" | "NoDesc" for drawn inner box!) \\--
    function Funcs:AddGroupbox(InfoOrName: any, CollapsedDefault: boolean?)
        local Info: { [string]: any }
        if typeof(InfoOrName) == "table" then
            Info = InfoOrName
        else
            Info = { Name = tostring(InfoOrName or "Groupbox"), Collapsed = CollapsedDefault == true }
        end

        local NameText = tostring(Info.Name or "Groupbox")
        local VariantRaw = typeof(Info.Variant) == "string" and string.lower(Info.Variant) or ""
        local IsBoxed = (Info.Boxed == true)
            or (Info.Box == true)
            or (Info.Drawn == true)
            or (VariantRaw == "box")
            or (VariantRaw == "card")
            or (VariantRaw == "drawn")
            or (VariantRaw == "compact")
            or (VariantRaw == "nodesc")
            or (VariantRaw == "clean")
        if Info.Boxed == false or Info.Box == false or VariantRaw == "minimal" or VariantRaw == "plain" or VariantRaw == "nobox" then
            IsBoxed = false
        end

        local HideDesc = (Info.ShowDescription == false)
            or (Info.NoDescription == true)
            or (VariantRaw == "compact")
            or (VariantRaw == "nodesc")
            or (VariantRaw == "clean")
        local HasDesc = (not HideDesc) and (Info.Description ~= nil and Info.Description ~= "")

        local InnerCard = New("Frame", {
            Name = "NestedGroupbox_" .. NameText,
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = IsBoxed and 0.22 or 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = Info.Visible ~= false,
            Parent = self.Container,
        })
        if IsBoxed then
            New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = InnerCard })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = InnerCard })
        end
        New("UIListLayout", { Padding = UDim.new(0, 0), Parent = InnerCard })

        local HeaderBtn = New("TextButton", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, IsBoxed and (HasDesc and 32 or 28) or 26),
            Text = "",
            Parent = InnerCard,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, IsBoxed and (HasDesc and 8 or 6) or 4),
            PaddingBottom = UDim.new(0, IsBoxed and (HasDesc and 8 or 6) or 4),
            PaddingLeft = UDim.new(0, IsBoxed and 10 or 0),
            PaddingRight = UDim.new(0, IsBoxed and 10 or 0),
            Parent = HeaderBtn,
        })

        local IconOffset = 0
        if Info.IconName or Info.Icon then
            Library:CreateIcon(Info.IconName or Info.Icon, {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = "AccentColor",
                Parent = HeaderBtn,
            })
            IconOffset = 19
        end

        if IsBoxed then
            local TitleStack = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(IconOffset, 0),
                Size = UDim2.new(1, -(IconOffset + 20), 0, 0),
                Parent = HeaderBtn,
            })
            New("UIListLayout", { Padding = UDim.new(0, 2), Parent = TitleStack })

            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                FontFace = "FontSemiBold",
                Size = UDim2.new(1, 0, 0, 15),
                Text = NameText,
                TextColor3 = "FontColor",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = TitleStack,
            })

            if HasDesc then
                New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    Text = Info.Description,
                    TextColor3 = "MutedFontColor",
                    TextSize = 10,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = TitleStack,
                })
            end
        else
            -- Clean boxless header: title + fading horizontal rule line extending cleanly to the chevron
            local HeaderRow = New("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(IconOffset, 0),
                Size = UDim2.new(1, -(IconOffset + 18), 0, 18),
                Parent = HeaderBtn,
            })
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                Parent = HeaderRow,
            })

            local SectionTitle = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                FontFace = "FontSemiBold",
                LayoutOrder = 1,
                Size = UDim2.fromOffset(0, 16),
                Text = NameText,
                TextColor3 = "FontColor",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = HeaderRow,
            })

            local Hairline = New("Frame", {
                BackgroundColor3 = "SubtleBorderColor",
                BackgroundTransparency = 0.25,
                LayoutOrder = 2,
                Size = UDim2.new(1, 0, 0, 1),
                Parent = HeaderRow,
            })
            New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Hairline })
            New("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.15),
                    NumberSequenceKeypoint.new(0.75, 0.55),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Parent = Hairline,
            })

            if HasDesc then
                New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(IconOffset, 19),
                    Size = UDim2.new(1, -(IconOffset + 18), 0, 0),
                    Text = Info.Description,
                    TextColor3 = "MutedFontColor",
                    TextSize = 10,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = HeaderBtn,
                })
            end
            local _ = SectionTitle
        end

        local Chevron = Library:CreateIcon("chevron-down", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(12, 12),
            ImageColor3 = "DimFontColor",
            Rotation = Info.Collapsed and -90 or 0,
            Visible = Info.DisableCollapsing ~= true,
            Parent = HeaderBtn,
        })

        local Div: Frame? = nil
        if IsBoxed then
            Div = New("Frame", {
                BackgroundColor3 = "SubtleBorderColor",
                BackgroundTransparency = 0.35,
                LayoutOrder = 2,
                Size = UDim2.new(1, 0, 0, 1),
                Visible = not (Info.Collapsed == true),
                Parent = InnerCard,
            })
        end

        local Body = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = not (Info.Collapsed == true),
            Parent = InnerCard,
        })
        New("UIListLayout", { Padding = UDim.new(0, 9), Parent = Body })
        New("UIPadding", {
            PaddingTop = UDim.new(0, IsBoxed and 8 or 5),
            PaddingBottom = UDim.new(0, IsBoxed and 10 or 4),
            PaddingLeft = UDim.new(0, IsBoxed and 10 or 4),
            PaddingRight = UDim.new(0, IsBoxed and 10 or 0),
            Parent = Body,
        })

        local NestedObj: any = {
            Type = "Groupbox",
            IsNested = true,
            Boxed = IsBoxed,
            Name = NameText,
            Collapsed = Info.Collapsed == true,
            Holder = InnerCard,
            Container = Body,
            Elements = {},
        }

        function NestedObj:SetCollapsed(Collapsed: boolean)
            if Info.DisableCollapsing == true then
                return
            end
            NestedObj.Collapsed = Collapsed == true
            if Div then
                Div.Visible = not NestedObj.Collapsed
            end
            Body.Visible = not NestedObj.Collapsed
            TweenService:Create(Chevron, Library.BouncyTweenInfo, { Rotation = NestedObj.Collapsed and -90 or 0 }):Play()
        end

        function NestedObj:SetVisible(Visible: boolean)
            InnerCard.Visible = Visible == true
        end

        function NestedObj:Destroy()
            InnerCard:Destroy()
        end

        if Info.DisableCollapsing ~= true then
            HeaderBtn.MouseButton1Click:Connect(function()
                NestedObj:SetCollapsed(not NestedObj.Collapsed)
            end)
        end

        setmetatable(NestedObj, BaseGroupbox)
        RegisterElement(self, NestedObj, InnerCard, NameText)
        return NestedObj
    end

    -- Convenience shorthand for a drawn inner groupbox card (no description by default unless passed)
    function Funcs:AddDrawnGroupbox(InfoOrName: any, CollapsedDefault: boolean?)
        local Info: { [string]: any }
        if typeof(InfoOrName) == "table" then
            Info = table.clone(InfoOrName)
        else
            Info = { Name = tostring(InfoOrName or "Groupbox"), Collapsed = CollapsedDefault == true }
        end
        Info.Boxed = true
        if Info.Variant == nil and Info.Description == nil then
            Info.Variant = "Compact"
        end
        return self:AddGroupbox(Info)
    end

    --// AddDependencyBox \\--
    function Funcs:AddDependencyBox()
        local Holder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = false,
            Parent = self.Container,
        })
        New("UIListLayout", { Padding = UDim.new(0, 8), Parent = Holder })

        local Depbox: any = {
            Type = "DependencyBox",
            Container = Holder,
            Holder = Holder,
            Dependencies = {},
            Elements = {},
            Visible = false,
            Destroyed = false,
        }

        function Depbox:Update()
            for _, Dep in Depbox.Dependencies do
                local Element, Expected = Dep[1], Dep[2]
                if not Element or Element.Disabled then
                    Depbox.Visible = false
                    Holder.Visible = false
                    return
                end
                if Element.Type == "Toggle" and Element.Value ~= Expected then
                    Depbox.Visible = false
                    Holder.Visible = false
                    return
                elseif Element.Type == "Dropdown" then
                    if typeof(Element.Value) == "table" then
                        if not Element.Value[Expected] then
                            Depbox.Visible = false
                            Holder.Visible = false
                            return
                        end
                    elseif Element.Value ~= Expected then
                        Depbox.Visible = false
                        Holder.Visible = false
                        return
                    end
                end
            end
            Depbox.Visible = true
            Holder.Visible = true
        end

        function Depbox:SetupDependencies(Deps: { { any } })
            Depbox.Dependencies = Deps or {}
            Depbox:Update()
        end

        function Depbox:Destroy()
            Depbox.Destroyed = true
            Holder:Destroy()
        end

        setmetatable(Depbox, BaseGroupbox)
        table.insert(Library.DependencyBoxes, Depbox)
        return Depbox
    end

    BaseGroupbox.__index = Funcs
end

--// Window & Layout Construction \\--
function Library:CreateWindow(WindowInfo: { [string]: any }?)
    WindowInfo = Library:Validate(WindowInfo, Templates.Window)

    local ViewportSize = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    local MaxX = math.max(500, ViewportSize.X - 48)
    local MaxY = math.max(380, ViewportSize.Y - 48)

    WindowInfo.Size = UDim2.fromOffset(
        math.clamp(WindowInfo.Size.X.Offset, math.min(Library.OriginalMinSize.X, MaxX), MaxX),
        math.clamp(WindowInfo.Size.Y.Offset, math.min(Library.OriginalMinSize.Y, MaxY), MaxY)
    )

    if typeof(WindowInfo.Font) == "EnumItem" then
        WindowInfo.Font = Font.fromEnum(WindowInfo.Font :: any)
    end
    Library.Scheme.Font = WindowInfo.Font
    Library.CornerRadius = math.clamp(WindowInfo.CornerRadius or 12, 4, 20)
    Library.ToggleKeybind = WindowInfo.ToggleKeybind or Enum.KeyCode.RightControl
    Library.GlobalSearch = WindowInfo.GlobalSearch == true
    Library.GlowEnabled = WindowInfo.Glow ~= false
    Library.HoverOutline = WindowInfo.HoverOutline == true
    Library:SetNotifySide(WindowInfo.NotifySide or "Right")

    --// Keybind HUD Frame (Obsidian & SaveManager compatible) \\--
    do
        local KeybindFrame = New("Frame", {
            Name = "PlutoKeybindHUD",
            AnchorPoint = Vector2.new(0, 0.5),
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundColor3 = "MainColor",
            Position = UDim2.new(0, 14, 0.5, 0),
            Visible = false,
            ZIndex = 40,
            Parent = Floats,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = KeybindFrame })
        New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = KeybindFrame })
        New("UISizeConstraint", { MinSize = Vector2.new(170, 34), Parent = KeybindFrame })
        Library:AttachDPIScale(KeybindFrame)

        local KbHeader = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 32),
            Parent = KeybindFrame,
        })
        New("TextLabel", {
            BackgroundTransparency = 1,
            FontFace = "FontSemiBold",
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -24, 1, 0),
            Text = "Keybinds",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = KbHeader,
        })
        local KbDiv = New("Frame", {
            BackgroundColor3 = "SubtleBorderColor",
            Position = UDim2.fromOffset(0, 32),
            Size = UDim2.new(1, 0, 0, 1),
            Parent = KeybindFrame,
        })
        local KbContainer = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 33),
            Size = UDim2.new(1, 0, 0, 0),
            Parent = KeybindFrame,
        })
        New("UIListLayout", { Padding = UDim.new(0, 4), Parent = KbContainer })
        New("UIPadding", {
            PaddingTop = UDim.new(0, 8),
            PaddingBottom = UDim.new(0, 8),
            PaddingLeft = UDim.new(0, 12),
            PaddingRight = UDim.new(0, 12),
            Parent = KbContainer,
        })

        Library:MakeDraggable(KeybindFrame, KbHeader)

        local KeybindMenu = {
            Collapsed = false,
            VisibilityControl = false,
            Frame = KeybindFrame,
            Container = KbContainer,
        }
        function KeybindMenu:SetCollapsed(Collapsed: boolean)
            KeybindMenu.Collapsed = Collapsed == true
            KbContainer.Visible = not KeybindMenu.Collapsed
            KbDiv.Visible = not KeybindMenu.Collapsed
        end
        function KeybindMenu:SetVisibilityControl(Enabled: boolean)
            KeybindMenu.VisibilityControl = Enabled == true
        end

        Library.KeybindFrame = KeybindFrame
        Library.KeybindContainer = KbContainer
        Library.KeybindMenu = KeybindMenu
    end

    --// Main Window Container \\--
    local MainFrame = New("Frame", {
        Name = "PlutoWindow",
        AnchorPoint = WindowInfo.Center and Vector2.new(0.5, 0.5) or Vector2.zero,
        BackgroundColor3 = "BackgroundColor",
        ClipsDescendants = true,
        Position = WindowInfo.Center and UDim2.fromScale(0.5, 0.5) or WindowInfo.Position,
        Size = WindowInfo.Size,
        Visible = false,
        ZIndex = 1,
        Parent = ScreenGui,
    })
    local MainCorner = New("UICorner", { CornerRadius = UDim.new(0, Library.CornerRadius), Parent = MainFrame })
    New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = MainFrame })

    -- Subtle diagonal depth gradient on MainFrame (reacts dynamically to theme changes)
    New("UIGradient", {
        Rotation = 135,
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(0.65, Color3.fromRGB(246, 246, 252)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(224, 226, 240)),
            })
        end,
        Parent = MainFrame,
    })

    local WindowScale = New("UIScale", { Scale = Library.DPIScale, Parent = MainFrame })
    table.insert(Library.Scales, WindowScale)

    -- Optional Window Background Image
    local BgImage = New("ImageLabel", {
        BackgroundTransparency = 1,
        Image = "",
        ImageTransparency = 0.85,
        ScaleType = Enum.ScaleType.Crop,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 1,
        Parent = MainFrame,
    })
    local BgImageCorner = New("UICorner", { CornerRadius = UDim.new(0, Library.CornerRadius), Parent = BgImage })

    local SidebarWidth = WindowInfo.SidebarWidth or 188
    local TopBarHeight = 46
    local ProfileEnabled = WindowInfo.Profile and WindowInfo.Profile.Enabled ~= false

    --// Left Sidebar (Rounded left corners matching MainFrame; borderless seamless transition into Main) \\--
    local Sidebar = New("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = "SurfaceColor",
        Size = UDim2.new(0, SidebarWidth, 1, 0),
        ZIndex = 2,
        Parent = MainFrame,
    })
    local SidebarCorner = New("UICorner", { CornerRadius = UDim.new(0, Library.CornerRadius), Parent = Sidebar })
    New("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 234, 244)),
        }),
        Parent = Sidebar,
    })
    local SidebarRightMask = New("Frame", {
        Name = "RightCornerMask",
        AnchorPoint = Vector2.new(1, 0),
        BackgroundColor3 = "SurfaceColor",
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.new(0, math.max(12, Library.CornerRadius), 1, 0),
        ZIndex = 2,
        Parent = Sidebar,
    })

    -- Attach Roblox UIBlur with dual-pass heavy support to MainFrame
    Library.BlurIntensity = math.clamp(tonumber(WindowInfo.BlurIntensity) or 65, 0, 100)
    Library:AttachUIBlur(MainFrame, WindowInfo.Blur == true, WindowInfo.BlurStrength or "Heavy", 0, 0.24, true, true)
    Library:AttachUIBlur(Sidebar, false, WindowInfo.BlurStrength or "Heavy", 0, 0.34, false, false)
    Library:AttachUIBlur(SidebarRightMask, false, WindowInfo.BlurStrength or "Heavy", 0, 1, false, false)
    if WindowInfo.Blur == true then
        Library.BlurEnabled = true
        Library.BlurStrength = tostring(WindowInfo.BlurStrength or "Heavy")
        Library:SetBlurIntensity(Library.BlurIntensity)
    end

    function Library:SetCornerRadius(Radius: number)
        Radius = math.clamp(tonumber(Radius) or 12, 0, 20)
        Library.CornerRadius = Radius
        local u = UDim.new(0, Radius)
        MainCorner.CornerRadius = u
        BgImageCorner.CornerRadius = u
        SidebarCorner.CornerRadius = u
        SidebarRightMask.Size = UDim2.new(0, math.max(1, Radius), 1, 0)
    end

    -- Sidebar Brand Header
    local BrandHeader = New("Frame", {
        Name = "BrandHeader",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, TopBarHeight),
        ZIndex = 3,
        Parent = Sidebar,
    })

    local BrandRow = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 16, 0.5, 0),
        Size = UDim2.fromOffset(0, 26),
        ZIndex = 4,
        Parent = BrandHeader,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 9),
        Parent = BrandRow,
    })

    -- Brand Emblem (accent rounded square or user-supplied Icon)
    local BrandBadge = New("Frame", {
        BackgroundColor3 = "AccentColor",
        LayoutOrder = 1,
        Size = UDim2.fromOffset(22, 22),
        ZIndex = 4,
        Parent = BrandRow,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = BrandBadge })
    New("UIGradient", {
        Rotation = 135,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 210, 255)),
        }),
        Parent = BrandBadge,
    })

    if WindowInfo.Icon then
        Library:CreateIcon(WindowInfo.Icon, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(15, 15),
            ImageColor3 = Color3.fromRGB(13, 14, 18),
            ZIndex = 5,
            Parent = BrandBadge,
        })
    else
        New("TextLabel", {
            BackgroundTransparency = 1,
            FontFace = "FontBold",
            Size = UDim2.fromScale(1, 1),
            Text = string.sub(WindowInfo.Title or "P", 1, 1):upper(),
            TextColor3 = Color3.fromRGB(13, 14, 18),
            TextSize = 13,
            ZIndex = 5,
            Parent = BrandBadge,
        })
    end

    -- Window Title + Smooth Curved Accent Underline (only on Window Title!)
    local BrandTitleWrap = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.fromOffset(0, 24),
        ZIndex = 4,
        Parent = BrandRow,
    })
    New("UIListLayout", { Padding = UDim.new(0, 0), Parent = BrandTitleWrap })

    local BrandTitle = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        FontFace = "FontBold",
        LayoutOrder = 1,
        Size = UDim2.fromOffset(0, 18),
        Text = WindowInfo.Title or "Pluto",
        TextColor3 = "FontColor",
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = BrandTitleWrap,
    })

    local BrandUnderline = CreateCurvedUnderline(BrandTitleWrap, math.clamp(#(WindowInfo.Title or "Pluto") * 8.5, 42, 118), 2)

    -- Sidebar Scrollable Navigation List (full height now that Profile lives in TopBar!)
    local NavScroll = New("ScrollingFrame", {
        Name = "NavScroll",
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        CanvasSize = UDim2.fromScale(0, 0),
        Position = UDim2.fromOffset(0, TopBarHeight),
        ScrollBarImageColor3 = "OutlineColor",
        ScrollBarThickness = 2,
        Size = UDim2.new(1, 0, 1, -TopBarHeight),
        ZIndex = 3,
        Parent = Sidebar,
    })
    New("UIListLayout", { Padding = UDim.new(0, 3), Parent = NavScroll })
    New("UIPadding", {
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 12),
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        Parent = NavScroll,
    })

    -- Profile State (shown in Top-Right Avatar Button & Quick Popover)
    local ProfileState = {
        Name = (WindowInfo.Profile and WindowInfo.Profile.Name) or LocalPlayer.DisplayName or LocalPlayer.Name,
        Subtitle = (WindowInfo.Profile and WindowInfo.Profile.Subtitle) or WindowInfo.Footer or ("UID: " .. tostring(LocalPlayer.UserId)),
        Badge = (WindowInfo.Profile and WindowInfo.Profile.Badge) or "Beta",
        AvatarUrl = "",
        Anonymous = false,
    }

    --// Right Main Panel (Seamless borderless join with Sidebar) \\--
    local RightPanel = New("Frame", {
        Name = "RightPanel",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(SidebarWidth, 0),
        Size = UDim2.new(1, -SidebarWidth, 1, 0),
        ZIndex = 2,
        Parent = MainFrame,
    })

    -- Top Header Bar (Breadcrumbs + Collapsible Search Circle + Player Avatar Quick-Menu)
    local TopBar = New("Frame", {
        Name = "TopBar",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, TopBarHeight),
        ZIndex = 3,
        Parent = RightPanel,
    })

    -- Breadcrumb Container (Left of TopBar)
    local BreadcrumbHolder = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 16, 0.5, 0),
        Size = UDim2.fromOffset(0, 24),
        ZIndex = 4,
        Parent = TopBar,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 7),
        Parent = BreadcrumbHolder,
    })

    -- Right Action Cluster (Collapsible Search Circle + Player Avatar Button)
    local TopActions = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(0, 32),
        ZIndex = 5,
        Parent = TopBar,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        Parent = TopActions,
    })

    -- Collapsible Search Circle -> expands smoothly into Search Pill on click
    local SearchExpanded = false
    local SearchFrame = New("TextButton", {
        Name = "PlutoSearchCircle",
        BackgroundColor3 = "MainColor",
        ClipsDescendants = true,
        LayoutOrder = 1,
        Size = UDim2.fromOffset(32, 32),
        Text = "",
        ZIndex = 5,
        Parent = TopActions,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = SearchFrame })
    local SearchStroke = New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = SearchFrame })

    local SearchIcon = Library:CreateIcon("search", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 9.5, 0.5, 0),
        Size = UDim2.fromOffset(13, 13),
        ImageColor3 = "MutedFontColor",
        ZIndex = 6,
        Parent = SearchFrame,
    })

    local SearchBox = New("TextBox", {
        BackgroundTransparency = 1,
        ClearTextOnFocus = false,
        PlaceholderText = "Search modules...",
        PlaceholderColor3 = "DimFontColor",
        Position = UDim2.fromOffset(30, 0),
        Size = UDim2.new(1, -54, 1, 0),
        Text = "",
        TextColor3 = "FontColor",
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = false,
        ZIndex = 6,
        Parent = SearchFrame,
    })

    local ClearSearchBtn = Library:CreateIcon("x", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -9, 0.5, 0),
        Size = UDim2.fromOffset(12, 12),
        ImageColor3 = "MutedFontColor",
        Visible = false,
        ZIndex = 6,
        Parent = SearchFrame,
    }, true)

    local function SetSearchExpanded(Expand: boolean)
        if SearchExpanded == Expand then
            return
        end
        SearchExpanded = Expand
        if Expand then
            SearchBox.Visible = true
            local MaxW = math.clamp(RightPanel.AbsoluteSize.X * 0.42, 140, 210)
            TweenService:Create(SearchFrame, Library.SmoothTweenInfo, { Size = UDim2.fromOffset(MaxW, 32) }):Play()
            FillInstance({ Color = "AccentColor" }, SearchStroke)
            SetIconColor(SearchIcon, "AccentColor")
            task.defer(function()
                if SearchBox and SearchBox.Parent then
                    SearchBox:CaptureFocus()
                end
            end)
        else
            SearchBox.Visible = false
            ClearSearchBtn.Visible = false
            TweenService:Create(SearchFrame, Library.SmoothTweenInfo, { Size = UDim2.fromOffset(32, 32) }):Play()
            FillInstance({ Color = "SubtleBorderColor" }, SearchStroke)
            SetIconColor(SearchIcon, "MutedFontColor")
        end
    end

    SearchFrame.MouseEnter:Connect(function()
        if not SearchExpanded then
            FillInstance({ Color = "OutlineColor" }, SearchStroke)
            SetIconColor(SearchIcon, "FontColor")
        end
    end)
    SearchFrame.MouseLeave:Connect(function()
        if not SearchExpanded then
            FillInstance({ Color = "SubtleBorderColor" }, SearchStroke)
            SetIconColor(SearchIcon, "MutedFontColor")
        end
    end)
    SearchFrame.MouseButton1Click:Connect(function()
        if not SearchExpanded then
            SetSearchExpanded(true)
        else
            SearchBox:CaptureFocus()
        end
    end)
    SearchBox.Focused:Connect(function()
        FillInstance({ Color = "AccentColor" }, SearchStroke)
    end)
    SearchBox.FocusLost:Connect(function()
        if Trim(SearchBox.Text) == "" then
            SetSearchExpanded(false)
        else
            FillInstance({ Color = "SubtleBorderColor" }, SearchStroke)
        end
    end)

    -- Player Avatar Button (right next to Search; opens Quick-Settings Popover on click)
    local AvatarBtn: TextButton? = nil
    local AvatarImg: ImageLabel? = nil
    local AvatarAnonIcon: GuiObject? = nil
    local RefreshProfileAvatarDisplay: (() -> ())? = nil

    if ProfileEnabled then
        local Btn = New("TextButton", {
            Name = "PlutoAvatarButton",
            BackgroundColor3 = "ElevatedColor",
            LayoutOrder = 2,
            Size = UDim2.fromOffset(32, 32),
            Text = "",
            ZIndex = 5,
            Parent = TopActions,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Btn })
        local AvatarStroke = New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1.2, Parent = Btn })

        local Img = New("ImageLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ScaleType = Enum.ScaleType.Crop,
            ZIndex = 6,
            Parent = Btn,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Img })

        local AnonIcon = Library:CreateIcon("user", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(15, 15),
            ImageColor3 = "AccentColor",
            Visible = false,
            ZIndex = 6,
            Parent = Btn,
        })

        -- Subtle accent status dot on avatar corner
        local StatusDot = New("Frame", {
            AnchorPoint = Vector2.new(1, 1),
            BackgroundColor3 = "AccentColor",
            Position = UDim2.new(1, -1, 1, -1),
            Size = UDim2.fromOffset(8, 8),
            ZIndex = 7,
            Parent = Btn,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = StatusDot })
        New("UIStroke", { Color = "BackgroundColor", Thickness = 1.5, Parent = StatusDot })

        AvatarBtn = Btn
        AvatarImg = Img
        AvatarAnonIcon = AnonIcon

        RefreshProfileAvatarDisplay = function()
            if ProfileState.Anonymous then
                Img.Visible = false
                AnonIcon.Visible = true
            else
                Img.Visible = true
                AnonIcon.Visible = false
                if ProfileState.AvatarUrl ~= "" then
                    Img.Image = ProfileState.AvatarUrl
                end
            end
        end

        if WindowInfo.Profile and WindowInfo.Profile.Avatar then
            ProfileState.AvatarUrl = typeof(WindowInfo.Profile.Avatar) == "number"
                and ("rbxassetid://" .. tostring(WindowInfo.Profile.Avatar))
                or tostring(WindowInfo.Profile.Avatar)
            RefreshProfileAvatarDisplay()
        else
            task.spawn(function()
                local ok, thumb = pcall(function()
                    return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                end)
                if ok and thumb then
                    ProfileState.AvatarUrl = thumb
                    if RefreshProfileAvatarDisplay then
                        RefreshProfileAvatarDisplay()
                    end
                end
            end)
        end

        Btn.MouseEnter:Connect(function()
            FillInstance({ Color = "AccentColor" }, AvatarStroke)
        end)
        Btn.MouseLeave:Connect(function()
            FillInstance({ Color = "SubtleBorderColor" }, AvatarStroke)
        end)

        -- Quick Profile Popover (Anonymous mode, Window Blur, Blur Intensity, Hide UI)
        local ProfilePopover: Frame? = nil
        local function OpenProfilePopover()
            if ProfilePopover and ProfilePopover.Parent then
                SetActivePopover(nil)
                return
            end

            local Pop = New("Frame", {
                Name = "PlutoProfilePopover",
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = 0.03,
                Size = UDim2.fromOffset(244, 0),
                ZIndex = 165,
                Parent = Overlay,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 12), Parent = Pop })
            New("UIStroke", { Color = "OutlineColor", Thickness = 1.2, Parent = Pop })
            local PopScale = Library:AttachDPIScale(Pop, 0.92)
            TweenService:Create(PopScale, Library.SpringTweenInfo, { Scale = Library.DPIScale }):Play()
            if Library.BlurEnabled then
                local e = Library:AttachUIBlur(Pop, true, "Heavy", 0.02, 0.05, true, false)
                e.FixedOpacity = true
            end

            New("UIPadding", {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                Parent = Pop,
            })
            New("UIListLayout", { Padding = UDim.new(0, 10), Parent = Pop })

            -- Player Header Row inside Popover
            local HeaderRow = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 36),
                ZIndex = 166,
                Parent = Pop,
            })

            local PopAvatar = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "ElevatedColor",
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(34, 34),
                ZIndex = 167,
                Parent = HeaderRow,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = PopAvatar })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = PopAvatar })

            local PopAvatarImg = New("ImageLabel", {
                BackgroundTransparency = 1,
                Image = ProfileState.AvatarUrl,
                ScaleType = Enum.ScaleType.Crop,
                Size = UDim2.fromScale(1, 1),
                Visible = not ProfileState.Anonymous,
                ZIndex = 168,
                Parent = PopAvatar,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = PopAvatarImg })

            local PopAnonIcon = Library:CreateIcon("user", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(16, 16),
                ImageColor3 = "AccentColor",
                Visible = ProfileState.Anonymous,
                ZIndex = 168,
                Parent = PopAvatar,
            })

            local PopName = New("TextLabel", {
                BackgroundTransparency = 1,
                FontFace = "FontSemiBold",
                Position = UDim2.fromOffset(42, 2),
                Size = UDim2.new(1, -92, 0, 16),
                Text = ProfileState.Anonymous and "Anonymous" or ProfileState.Name,
                TextColor3 = "FontColor",
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 167,
                Parent = HeaderRow,
            })

            local PopSub = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(42, 19),
                Size = UDim2.new(1, -92, 0, 14),
                Text = ProfileState.Anonymous and "UID: Hidden" or ProfileState.Subtitle,
                TextColor3 = "DimFontColor",
                TextSize = 10,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 167,
                Parent = HeaderRow,
            })

            if ProfileState.Badge and ProfileState.Badge ~= "" then
                local PopBadge = New("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = "AccentTintColor",
                    FontFace = "FontSemiBold",
                    Position = UDim2.fromScale(1, 0.5),
                    Size = UDim2.fromOffset(0, 20),
                    Text = tostring(ProfileState.Badge),
                    TextColor3 = "AccentColor",
                    TextSize = 10,
                    ZIndex = 167,
                    Parent = HeaderRow,
                })
                New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = PopBadge })
                New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = PopBadge })
            end

            -- Subtle Divider
            New("Frame", {
                BackgroundColor3 = "SubtleBorderColor",
                Size = UDim2.new(1, 0, 0, 1),
                ZIndex = 166,
                Parent = Pop,
            })

            -- Helper: Mini Switch Row inside Profile Popover
            local function AddQuickToggle(LabelText: string, SubText: string, GetState: () -> boolean, OnToggle: (boolean) -> ())
                local Row = New("TextButton", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 26),
                    Text = "",
                    ZIndex = 166,
                    Parent = Pop,
                })

                New("TextLabel", {
                    BackgroundTransparency = 1,
                    FontFace = "FontMedium",
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, -44, 0, 14),
                    Text = LabelText,
                    TextColor3 = "FontColor",
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 167,
                    Parent = Row,
                })
                New("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 15),
                    Size = UDim2.new(1, -44, 0, 12),
                    Text = SubText,
                    TextColor3 = "DimFontColor",
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 167,
                    Parent = Row,
                })

                local Track = New("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = GetState() and Library.Scheme.AccentColor or GetElevatedColor(),
                    Position = UDim2.fromScale(1, 0.5),
                    Size = UDim2.fromOffset(32, 17),
                    ZIndex = 167,
                    Parent = Row,
                })
                New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Track })
                local Stroke = New("UIStroke", {
                    Color = GetState() and Library.Scheme.AccentColor or Library.Scheme.OutlineColor,
                    Thickness = 1,
                    Parent = Track,
                })

                local Knob = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundColor3 = GetState() and Color3.new(1, 1, 1) or GetMutedTextColor(),
                    Position = GetState() and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                    Size = UDim2.fromOffset(11, 11),
                    ZIndex = 168,
                    Parent = Track,
                })
                New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Knob })

                local function Sync()
                    local On = GetState()
                    TweenService:Create(Track, Library.FastTweenInfo, {
                        BackgroundColor3 = On and Library.Scheme.AccentColor or GetElevatedColor(),
                    }):Play()
                    TweenService:Create(Stroke, Library.FastTweenInfo, {
                        Color = On and Library.Scheme.AccentColor or Library.Scheme.OutlineColor,
                    }):Play()
                    TweenService:Create(Knob, Library.SpringTweenInfo, {
                        Position = On and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                        BackgroundColor3 = On and Color3.new(1, 1, 1) or GetMutedTextColor(),
                    }):Play()
                end

                Row.MouseButton1Click:Connect(function()
                    local Next = not GetState()
                    OnToggle(Next)
                    Sync()
                end)
            end

            -- 1. Anonymous / Hide Identity toggle
            AddQuickToggle("Anonymous Mode", "Hide avatar, username & UID", function()
                return ProfileState.Anonymous
            end, function(Val)
                ProfileState.Anonymous = Val
                Library.AnonymousMode = Val
                PopName.Text = Val and "Anonymous" or ProfileState.Name
                PopSub.Text = Val and "UID: Hidden" or ProfileState.Subtitle
                PopAvatarImg.Visible = not Val
                PopAnonIcon.Visible = Val
                if RefreshProfileAvatarDisplay then
                    RefreshProfileAvatarDisplay()
                end
            end)

            -- 2. Window Blur toggle
            AddQuickToggle("Window Blur", "Frosted Roblox UIBlur backdrop", function()
                return Library.BlurEnabled
            end, function(Val)
                Library:SetBlur(Val)
                if Toggles.ThemeManager_UIBlur and Toggles.ThemeManager_UIBlur.Value ~= Val then
                    Toggles.ThemeManager_UIBlur:SetValue(Val)
                end
            end)

            -- 3. Live Blur Intensity Slider inside Popover
            local BlurSliderWrap = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 34),
                ZIndex = 166,
                Parent = Pop,
            })
            New("TextLabel", {
                BackgroundTransparency = 1,
                FontFace = "FontMedium",
                Size = UDim2.new(1, -44, 0, 14),
                Text = "Blur Intensity",
                TextColor3 = "FontColor",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 167,
                Parent = BlurSliderWrap,
            })
            local BlurPct = New("TextLabel", {
                AnchorPoint = Vector2.new(1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                FontFace = "FontSemiBold",
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.fromOffset(0, 14),
                Text = tostring(math.floor(Library.BlurIntensity + 0.5)) .. "%",
                TextColor3 = "AccentColor",
                TextSize = 11,
                ZIndex = 167,
                Parent = BlurSliderWrap,
            })
            local MiniHit = New("TextButton", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 17),
                Size = UDim2.new(1, 0, 0, 18),
                Text = "",
                ZIndex = 167,
                Parent = BlurSliderWrap,
            })
            local MiniTrack = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "ElevatedColor",
                ClipsDescendants = true,
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.new(1, 0, 0, 14),
                ZIndex = 167,
                Parent = MiniHit,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = MiniTrack })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = MiniTrack })
            local MiniFill = New("Frame", {
                BackgroundColor3 = Color3.new(1, 1, 1),
                Size = UDim2.new(Library.BlurIntensity / 100, math.floor((1 - Library.BlurIntensity / 100) * 14 + 0.5), 1, 0),
                ZIndex = 168,
                Parent = MiniTrack,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = MiniFill })
            New("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.Scheme.AccentColor):Lerp(Library.Scheme.AccentColor, 0.45)),
                    ColorSequenceKeypoint.new(1, Library:GetLighterColor(Library.Scheme.AccentColor)),
                }),
                Parent = MiniFill,
            })
            local MiniKnob = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundColor3 = Color3.new(1, 1, 1),
                Position = UDim2.new(1, -1.5, 0.5, 0),
                Size = UDim2.new(0, 11, 1, -3),
                ZIndex = 169,
                Parent = MiniFill,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = MiniKnob })
            New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = MiniKnob })

            local MiniConns: { RBXScriptConnection } = {}
            local DragMini = false
            local function UpdateMiniBlur(X: number, Bounce: boolean?)
                local Rel = math.clamp((X - MiniTrack.AbsolutePosition.X) / math.max(1, MiniTrack.AbsoluteSize.X), 0, 1)
                local Pct = math.floor(Rel * 100 + 0.5)
                local TargetSz = UDim2.new(Rel, math.floor((1 - Rel) * 14 + 0.5), 1, 0)
                TweenService:Create(MiniFill, Bounce and Library.BouncyTweenInfo or TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = TargetSz }):Play()
                BlurPct.Text = tostring(Pct) .. "%"
                if not Library.BlurEnabled and Pct > 0 then
                    Library.BlurEnabled = true
                end
                Library:SetBlurIntensity(Pct)
                if Options.ThemeManager_BlurIntensity and Options.ThemeManager_BlurIntensity.Value ~= Pct then
                    Options.ThemeManager_BlurIntensity.Value = Pct
                    Options.ThemeManager_BlurIntensity:Display(false)
                end
            end
            table.insert(MiniConns, MiniHit.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                    DragMini = true
                    TweenService:Create(MiniTrack, Library.BouncyTweenInfo, { Size = UDim2.new(1, 0, 0, 16) }):Play()
                    UpdateMiniBlur(Input.Position.X, true)
                end
            end))
            table.insert(MiniConns, UserInputService.InputChanged:Connect(function(Input)
                if DragMini and (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch) then
                    UpdateMiniBlur(Input.Position.X, false)
                end
            end))
            table.insert(MiniConns, UserInputService.InputEnded:Connect(function(Input)
                if DragMini and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                    DragMini = false
                    TweenService:Create(MiniTrack, Library.BouncyTweenInfo, { Size = UDim2.new(1, 0, 0, 14) }):Play()
                end
            end))

            -- 4. Hide Menu Quick Action Button
            local HideBtn = New("TextButton", {
                BackgroundColor3 = "ElevatedColor",
                FontFace = "FontMedium",
                Size = UDim2.new(1, 0, 0, 28),
                Text = "Hide Menu",
                TextColor3 = "FontColor",
                TextSize = 11,
                ZIndex = 167,
                Parent = Pop,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = HideBtn })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = HideBtn })
            HideBtn.MouseButton1Click:Connect(function()
                SetActivePopover(nil)
                Library:Toggle(false)
            end)

            -- Position cleanly below & right-aligned to the Avatar Button
            task.defer(function()
                if not (Pop and Pop.Parent) then
                    return
                end
                local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
                local APos = Btn.AbsolutePosition
                local ASize = Btn.AbsoluteSize
                local PSize = Pop.AbsoluteSize
                local X = math.clamp(APos.X + ASize.X - PSize.X, 10, math.max(10, View.X - PSize.X - 10))
                local Y = math.clamp(APos.Y + ASize.Y + 8, 10, math.max(10, View.Y - PSize.Y - 10))
                Pop.Position = UDim2.fromOffset(X, Y)
            end)

            ProfilePopover = Pop
            SetActivePopover({
                Frame = Pop,
                Anchor = Btn,
                Close = function()
                    for _, c in MiniConns do
                        c:Disconnect()
                    end
                    table.clear(MiniConns)
                    if Pop and Pop.Parent then
                        Pop:Destroy()
                    end
                    ProfilePopover = nil
                end,
            })
        end

        Btn.MouseButton1Click:Connect(OpenProfilePopover)
    end

    -- Main Content Container directly below TopBar (no harsh divider line)
    local ContentHolder = New("Frame", {
        Name = "ContentHolder",
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Position = UDim2.fromOffset(0, TopBarHeight),
        Size = UDim2.new(1, 0, 1, -TopBarHeight),
        ZIndex = 2,
        Parent = RightPanel,
    })

    -- Enable dragging window from TopBar & BrandHeader
    Library:MakeDraggable(MainFrame, TopBar)
    Library:MakeDraggable(MainFrame, BrandHeader)

    -- Auto-Hiding Corner Resize Button + Full Edge Resizing (Right, Bottom, Left, Corner — Mouse & Touch!)
    if WindowInfo.Resizable then
        local Resizing = false
        local ResizeMode = "BR" -- "R" | "B" | "L" | "BR"
        local ResizeInputObj: InputObject? = nil
        local StartMouse: Vector2
        local StartSize: UDim2
        local StartPos: UDim2

        -- Subtle auto-hiding corner grip button (near-invisible when idle, reveals cleanly on hover/drag)
        local ResizeHandle = New("TextButton", {
            Name = "PlutoResizeHandle",
            AnchorPoint = Vector2.new(1, 1),
            BackgroundColor3 = "ElevatedColor",
            BackgroundTransparency = 0.92,
            Position = UDim2.new(1, -4, 1, -4),
            Size = UDim2.fromOffset(Library.IsMobile and 26 or 20, Library.IsMobile and 26 or 20),
            Text = "",
            ZIndex = 42,
            Parent = MainFrame,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = ResizeHandle })
        local ResizeStroke = New("UIStroke", { Color = "SubtleBorderColor", Transparency = 0.85, Thickness = 1, Parent = ResizeHandle })

        local ResizeIcon = Library:CreateIcon("move-diagonal-2", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            ImageColor3 = "MutedFontColor",
            ImageTransparency = 0.78,
            ZIndex = 43,
            Parent = ResizeHandle,
        })

        local function SetCornerGripVisible(Active: boolean)
            TweenService:Create(ResizeHandle, Library.FastTweenInfo, {
                BackgroundTransparency = Active and 0.12 or 0.92,
            }):Play()
            TweenService:Create(ResizeStroke, Library.FastTweenInfo, {
                Transparency = Active and 0 or 0.85,
            }):Play()
            SetIconColor(ResizeIcon, Active and "AccentColor" or "MutedFontColor", Active and 0 or 0.78)
            FillInstance({ Color = Active and "AccentColor" or "SubtleBorderColor" }, ResizeStroke)
        end

        -- Edge resize strips (Right, Bottom, Left) with subtle glow indicator when hovered/dragged
        local function CreateEdgeGrip(Mode: string, Pos: UDim2, Size: UDim2, Anchor: Vector2, GlowPos: UDim2, GlowSize: UDim2)
            local Edge = New("TextButton", {
                Name = "PlutoEdge_" .. Mode,
                AnchorPoint = Anchor,
                BackgroundTransparency = 1,
                Position = Pos,
                Size = Size,
                Text = "",
                ZIndex = 40,
                Parent = MainFrame,
            })
            local Glow = New("Frame", {
                AnchorPoint = Anchor,
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                Position = GlowPos,
                Size = GlowSize,
                ZIndex = 41,
                Parent = Edge,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Glow })

            Edge.MouseEnter:Connect(function()
                TweenService:Create(Glow, Library.FastTweenInfo, { BackgroundTransparency = 0.35 }):Play()
            end)
            Edge.MouseLeave:Connect(function()
                if not Resizing then
                    TweenService:Create(Glow, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                end
            end)
            Edge.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                    Resizing = true
                    ResizeMode = Mode
                    ResizeInputObj = Input
                    StartMouse = Input.Position
                    StartSize = MainFrame.Size
                    StartPos = MainFrame.Position
                    TweenService:Create(Glow, Library.FastTweenInfo, { BackgroundTransparency = 0.05 }):Play()
                end
            end)
            return Glow
        end

        local EdgeGlows = {
            CreateEdgeGrip("R", UDim2.new(1, 0, 0, 20), UDim2.new(0, 8, 1, -40), Vector2.new(1, 0), UDim2.new(1, -1, 0.5, 0), UDim2.new(0, 2, 0.45, 0)),
            CreateEdgeGrip("B", UDim2.new(0, 20, 1, 0), UDim2.new(1, -40, 0, 8), Vector2.new(0, 1), UDim2.new(0.5, 0, 1, -1), UDim2.new(0.35, 0, 0, 2)),
            CreateEdgeGrip("L", UDim2.new(0, 0, 0, 20), UDim2.new(0, 8, 1, -40), Vector2.new(0, 0), UDim2.new(0, 1, 0.5, 0), UDim2.new(0, 2, 0.45, 0)),
        }

        ResizeHandle.MouseEnter:Connect(function()
            SetCornerGripVisible(true)
        end)
        ResizeHandle.MouseLeave:Connect(function()
            if not Resizing then
                SetCornerGripVisible(false)
            end
        end)
        ResizeHandle.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Resizing = true
                ResizeMode = "BR"
                ResizeInputObj = Input
                StartMouse = Input.Position
                StartSize = MainFrame.Size
                StartPos = MainFrame.Position
                SetCornerGripVisible(true)
            end
        end)

        Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
            if not Resizing then
                return
            end
            local ValidMove = (Input.UserInputType == Enum.UserInputType.MouseMovement)
                or (Input.UserInputType == Enum.UserInputType.Touch and (ResizeInputObj == nil or Input == ResizeInputObj))
            if not ValidMove then
                return
            end

            local CurViewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or ViewportSize
            local Scale = math.max(0.01, Library.DPIScale)
            local DynMaxX = math.max(280, (CurViewport.X - 8) / Scale)
            local DynMaxY = math.max(200, (CurViewport.Y - 8) / Scale)
            local MinW = math.min(280, DynMaxX)
            local MinH = math.min(200, DynMaxY)
            local Delta = Input.Position - StartMouse
            local Dx = Delta.X / Scale
            local Dy = Delta.Y / Scale

            local NewW = StartSize.X.Offset
            local NewH = StartSize.Y.Offset
            local AnchorX = MainFrame.AnchorPoint.X

            if ResizeMode == "R" or ResizeMode == "BR" then
                NewW = math.clamp(StartSize.X.Offset + Dx, MinW, DynMaxX)
                if AnchorX > 0 then
                    local WDiff = NewW - StartSize.X.Offset
                    MainFrame.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + WDiff * AnchorX, MainFrame.Position.Y.Scale, MainFrame.Position.Y.Offset)
                end
            elseif ResizeMode == "L" then
                NewW = math.clamp(StartSize.X.Offset - Dx, MinW, DynMaxX)
                local WDiff = NewW - StartSize.X.Offset
                MainFrame.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset - WDiff * (1 - AnchorX), StartPos.Y.Scale, StartPos.Y.Offset)
            end

            if ResizeMode == "B" or ResizeMode == "BR" then
                NewH = math.clamp(StartSize.Y.Offset + Dy, MinH, DynMaxY)
                local AnchorY = MainFrame.AnchorPoint.Y
                if AnchorY > 0 then
                    local HDiff = NewH - StartSize.Y.Offset
                    MainFrame.Position = UDim2.new(MainFrame.Position.X.Scale, MainFrame.Position.X.Offset, StartPos.Y.Scale, StartPos.Y.Offset + HDiff * AnchorY)
                end
            end

            MainFrame.Size = UDim2.fromOffset(NewW, NewH)
        end))

        Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
            if Resizing and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                if ResizeInputObj == nil or Input == ResizeInputObj or Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    Resizing = false
                    ResizeInputObj = nil
                    SetCornerGripVisible(false)
                    for _, g in EdgeGlows do
                        TweenService:Create(g, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                    end
                end
            end
        end))
    end

    --// Breadcrumb Updater \\--
    local function UpdateBreadcrumb(TabObj: any, SubTabObj: any?)
        for _, Child in BreadcrumbHolder:GetChildren() do
            if Child:IsA("GuiObject") then
                Child:Destroy()
            end
        end
        if not TabObj then
            return
        end

        local Order = 1
        if TabObj.IconName then
            Library:CreateIcon(TabObj.IconName, {
                LayoutOrder = Order,
                Size = UDim2.fromOffset(14, 14),
                ImageColor3 = SubTabObj and "MutedFontColor" or "AccentColor",
                ZIndex = 5,
                Parent = BreadcrumbHolder,
            })
            Order += 1
        end

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            FontFace = SubTabObj and "Font" or "FontSemiBold",
            LayoutOrder = Order,
            Size = UDim2.fromOffset(0, 20),
            Text = TabObj.Name,
            TextColor3 = SubTabObj and "MutedFontColor" or "FontColor",
            TextSize = 13,
            ZIndex = 5,
            Parent = BreadcrumbHolder,
        })
        Order += 1

        if SubTabObj then
            Library:CreateIcon("chevron-right", {
                LayoutOrder = Order,
                Size = UDim2.fromOffset(12, 12),
                ImageColor3 = "DimFontColor",
                ZIndex = 5,
                Parent = BreadcrumbHolder,
            })
            Order += 1

            if SubTabObj.IconName then
                Library:CreateIcon(SubTabObj.IconName, {
                    LayoutOrder = Order,
                    Size = UDim2.fromOffset(14, 14),
                    ImageColor3 = "AccentColor",
                    ZIndex = 5,
                    Parent = BreadcrumbHolder,
                })
                Order += 1
            end

            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                FontFace = "FontSemiBold",
                LayoutOrder = Order,
                Size = UDim2.fromOffset(0, 20),
                Text = SubTabObj.Name,
                TextColor3 = "FontColor",
                TextSize = 13,
                ZIndex = 5,
                Parent = BreadcrumbHolder,
            })
        end
    end

    --// Window Object \\--
    local Window: any = {
        Frame = MainFrame,
        Tabs = {},
        SidebarOrder = 0,
        ActiveTab = nil,
    }

    Library.Window = Window
    Library.WindowContainer = MainFrame

    function Window:SetTitle(NewTitle: string)
        BrandTitle.Text = NewTitle
        if BrandUnderline and BrandUnderline.Parent then
            BrandUnderline:Destroy()
        end
        BrandUnderline = CreateCurvedUnderline(BrandTitleWrap, math.clamp(#tostring(NewTitle) * 8.5, 42, 118), 2)
    end

    function Window:SetFooter(NewFooter: string)
        ProfileState.Subtitle = NewFooter
    end

    function Window:SetProfile(ProfileInfo: { Name: string?, Subtitle: string?, Badge: string?, Anonymous: boolean? })
        if ProfileInfo.Name then
            ProfileState.Name = ProfileInfo.Name
        end
        if ProfileInfo.Subtitle then
            ProfileState.Subtitle = ProfileInfo.Subtitle
        end
        if ProfileInfo.Badge then
            ProfileState.Badge = ProfileInfo.Badge
        end
        if ProfileInfo.Anonymous ~= nil then
            ProfileState.Anonymous = ProfileInfo.Anonymous == true
            Library.AnonymousMode = ProfileState.Anonymous
            if RefreshProfileAvatarDisplay then
                RefreshProfileAvatarDisplay()
            end
        end
    end

    function Window:SetAnonymous(Enabled: boolean)
        Window:SetProfile({ Anonymous = Enabled == true })
    end

    function Window:SetBackgroundImage(Image: string | number)
        local Str = tostring(Image or "")
        if Str == "" then
            BgImage.Visible = false
            BgImage.Image = ""
        else
            BgImage.Image = tonumber(Str) and ("rbxassetid://" .. Str) or Str
            BgImage.Visible = true
        end
    end

    if WindowInfo.BackgroundImage and WindowInfo.BackgroundImage ~= "" then
        Window:SetBackgroundImage(WindowInfo.BackgroundImage)
    end

    --// Dialog Modal (Used by SaveManager & ThemeManager confirmations) \\--
    function Window:AddDialog(Idx: string, Info: { [string]: any })
        Info = Library:Validate(Info, Templates.Dialog)

        if Library.ActiveDialog and Library.ActiveDialog.Destroy then
            Library.ActiveDialog:Destroy()
        end

        local Backdrop = New("TextButton", {
            Name = "PlutoDialogBackdrop",
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            ZIndex = 240,
            Parent = Overlay,
        })
        TweenService:Create(Backdrop, Library.FastTweenInfo, { BackgroundTransparency = 0.45 }):Play()

        local Card = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "MainColor",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(340, 0),
            ZIndex = 242,
            Parent = Backdrop,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 12), Parent = Card })
        New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = Card })
        local DialogScale = Library:AttachDPIScale(Card, 0.92)
        TweenService:Create(DialogScale, Library.SpringTweenInfo, { Scale = Library.DPIScale }):Play()
        if Library.BlurEnabled then
            Library:AttachUIBlur(Card, true, Library.BlurStrength, 0, 0.16)
        end
        New("UIPadding", {
            PaddingTop = UDim.new(0, 16),
            PaddingBottom = UDim.new(0, 16),
            PaddingLeft = UDim.new(0, 18),
            PaddingRight = UDim.new(0, 18),
            Parent = Card,
        })
        New("UIListLayout", { Padding = UDim.new(0, 10), Parent = Card })

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            FontFace = "FontBold",
            Size = UDim2.new(1, 0, 0, 18),
            Text = Info.Title,
            TextColor3 = "FontColor",
            TextSize = 15,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 243,
            Parent = Card,
        })

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Text = Info.Description,
            TextColor3 = "MutedFontColor",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 243,
            Parent = Card,
        })

        local FooterRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 32),
            ZIndex = 243,
            Parent = Card,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 8),
            Parent = FooterRow,
        })

        local DialogObj: any = {
            Idx = Idx,
            Destroyed = false,
        }

        function DialogObj:Dismiss()
            if DialogObj.Destroyed then
                return
            end
            DialogObj.Destroyed = true
            Backdrop:Destroy()
            if Library.ActiveDialog == DialogObj then
                Library.ActiveDialog = nil
            end
        end
        DialogObj.Destroy = DialogObj.Dismiss

        -- Sort footer buttons by Order
        local SortedBtns = {}
        for Name, BtnData in Info.FooterButtons do
            table.insert(SortedBtns, { Name = Name, Data = BtnData })
        end
        table.sort(SortedBtns, function(a, b)
            return (a.Data.Order or 99) < (b.Data.Order or 99)
        end)

        for _, Entry in SortedBtns do
            local BData = Entry.Data
            local Variant = BData.Variant or "Secondary"
            local IsPrimary = Variant == "Primary"
            local IsDestructive = Variant == "Destructive"

            local Btn = New("TextButton", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = IsPrimary and "AccentColor" or (IsDestructive and "DestructiveColor" or "ElevatedColor"),
                FontFace = "FontSemiBold",
                Size = UDim2.fromOffset(0, 30),
                Text = BData.Title or Entry.Name,
                TextColor3 = IsPrimary and Color3.fromRGB(13, 14, 18) or "FontColor",
                TextSize = 12,
                ZIndex = 244,
                Parent = FooterRow,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = Btn })
            New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = Btn })

            Btn.MouseButton1Click:Connect(function()
                Library:SafeCallback(BData.Callback)
                if Info.AutoDismiss ~= false then
                    DialogObj:Dismiss()
                end
            end)
        end

        if Info.OutsideClickDismiss ~= false then
            Backdrop.MouseButton1Click:Connect(function()
                DialogObj:Dismiss()
            end)
        end

        Library.ActiveDialog = DialogObj
        Library.Dialogues[Idx] = DialogObj
        return DialogObj
    end

    --// Sidebar Section Header (e.g. "Core", "World", "Data", "System") \\--
    function Window:AddSidebarSection(Title: string)
        Window.SidebarOrder += 1
        local IsFirst = Window.SidebarOrder == 1

        local Sec = New("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = Window.SidebarOrder,
            Size = UDim2.new(1, 0, 0, IsFirst and 22 or 30),
            ZIndex = 4,
            Parent = NavScroll,
        })

        New("TextLabel", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundTransparency = 1,
            FontFace = "FontMedium",
            Position = UDim2.new(0, 8, 1, -3),
            Size = UDim2.new(1, -12, 0, 15),
            Text = Title,
            TextColor3 = "DimFontColor",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 5,
            Parent = Sec,
        })

        return Sec
    end

    --// Shared Page Content Builder (Supports BOTH 3-Column Modules AND 2-Column Groupboxes/Tabboxes) \\--
    local function AttachPageBuilder(PageObj: any, PageFrame: Frame, OnModuleCountChanged: (() -> ())?)
        local Scroll = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.fromScale(0, 0),
            ScrollBarImageColor3 = "OutlineColor",
            ScrollBarThickness = 3,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 3,
            Parent = PageFrame,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, 12),
            PaddingBottom = UDim.new(0, 16),
            PaddingLeft = UDim.new(0, 14),
            PaddingRight = UDim.new(0, 14),
            Parent = Scroll,
        })
        New("UIListLayout", { Padding = UDim.new(0, 12), Parent = Scroll })

        -- 3-Column Masonry Container for Module Cards (lazy visible when AddModule is called)
        local ModuleGrid = New("Frame", {
            Name = "ModuleGrid",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = false,
            ZIndex = 3,
            Parent = Scroll,
        })

        local ModuleCols: { Frame } = {}
        local ColCounts = { 0, 0, 0 }
        local ColGap = 10
        local ActiveColCount = 3

        for i = 1, 3 do
            local Col = New("Frame", {
                Name = "Col" .. tostring(i),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Position = UDim2.new((i - 1) / 3, (i - 1) * (ColGap / 3), 0, 0),
                Size = UDim2.new(1 / 3, -((2 * ColGap) / 3), 0, 0),
                ZIndex = 3,
                Parent = ModuleGrid,
            })
            New("UIListLayout", { Padding = UDim.new(0, 10), Parent = Col })
            ModuleCols[i] = Col
        end

        local function ReflowModuleColumns()
            local W = Scroll.AbsoluteSize.X / math.max(0.01, Library.DPIScale)
            local TargetCols = if W >= 560 then 3 elseif W >= 360 then 2 else 1
            if TargetCols == ActiveColCount then
                return
            end
            ActiveColCount = TargetCols

            for i = 1, 3 do
                if i <= TargetCols then
                    ModuleCols[i].Visible = true
                    local TotalGap = (TargetCols - 1) * ColGap
                    ModuleCols[i].Size = UDim2.new(1 / TargetCols, -(TotalGap / TargetCols), 0, 0)
                    ModuleCols[i].Position = UDim2.new((i - 1) / TargetCols, (i - 1) * (ColGap / TargetCols), 0, 0)
                else
                    ModuleCols[i].Visible = false
                end
            end

            -- Re-distribute module cards across active columns
            local Counts = { 0, 0, 0 }
            for _, Mod in PageObj.Modules do
                local Pref = Mod._PreferredColumn
                local Target = 1
                if TargetCols == 3 and (Pref == 1 or Pref == 2 or Pref == 3) then
                    Target = Pref
                else
                    for c = 2, TargetCols do
                        if Counts[c] < Counts[Target] then
                            Target = c
                        end
                    end
                end
                Counts[Target] += 1
                Mod.Holder.Parent = ModuleCols[Target]
            end
        end

        Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(ReflowModuleColumns)

        -- Multi-Column Groupbox Container (Supports 1/2/3 columns via Column or Side = 1|2|3 / Left|Center|Right, responsive on mobile!)
        local GroupboxGrid = New("Frame", {
            Name = "GroupboxGrid",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = false,
            ZIndex = 3,
            Parent = Scroll,
        })

        local GroupCols: { Frame } = {}
        local MaxGroupColUsed = 2
        local ActiveGroupCols = 2

        for i = 1, 3 do
            local GCol = New("Frame", {
                Name = "GroupCol" .. tostring(i),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Position = UDim2.new((i - 1) / 2, (i - 1) * 5, 0, 0),
                Size = UDim2.new(0.5, -5, 0, 0),
                Visible = i <= 2,
                ZIndex = 3,
                Parent = GroupboxGrid,
            })
            New("UIListLayout", { Padding = UDim.new(0, 10), Parent = GCol })
            GroupCols[i] = GCol
        end
        local LeftCol = GroupCols[1]
        local RightCol = GroupCols[2]

        local GroupboxListOrder: { any } = {}
        local function ReflowGroupboxColumns()
            local W = Scroll.AbsoluteSize.X / math.max(0.01, Library.DPIScale)
            local Desired = MaxGroupColUsed
            local TargetCols = if W < 380 then 1 elseif (Desired >= 3 and W >= 580) then 3 else math.min(2, Desired)
            ActiveGroupCols = TargetCols
            local Gap = 10

            for i = 1, 3 do
                if i <= TargetCols then
                    GroupCols[i].Visible = true
                    local TotalGap = (TargetCols - 1) * Gap
                    GroupCols[i].Size = UDim2.new(1 / TargetCols, -(TotalGap / TargetCols), 0, 0)
                    GroupCols[i].Position = UDim2.new((i - 1) / TargetCols, (i - 1) * (Gap / TargetCols), 0, 0)
                else
                    GroupCols[i].Visible = false
                end
            end

            for _, Gb in GroupboxListOrder do
                if Gb and Gb.Holder and Gb.Holder.Parent then
                    local Pref = math.clamp(Gb._PreferredColumn or 1, 1, TargetCols)
                    Gb.Holder.Parent = GroupCols[Pref]
                end
            end
        end
        Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(ReflowGroupboxColumns)

        PageObj.Modules = {}
        PageObj.ModuleCount = 0
        PageObj.Groupboxes = {}
        PageObj.Tabboxes = {}
        PageObj.Scroll = Scroll

        local ModuleOrderCounter = 0

        --// Page:AddModule (Pluto Signature Expandable Module Card) \\--
        function PageObj:AddModule(Idx: string, Info: { [string]: any }?)
            if typeof(Idx) == "table" then
                Info = Idx
                Idx = Info.Idx or Info.Name or ("Module_" .. tostring(ModuleOrderCounter + 1))
            end
            Info = Library:Validate(Info, Templates.Module)
            if Info.Name == "Module" and typeof(Idx) == "string" then
                Info.Name = Idx
            end

            ModuleGrid.Visible = true
            ModuleOrderCounter += 1
            local BaseOrder = ModuleOrderCounter

            -- Pick column (explicit or balanced)
            local ColIdx = Info.Column
            if ColIdx ~= 1 and ColIdx ~= 2 and ColIdx ~= 3 then
                ColIdx = 1
                if ColCounts[2] < ColCounts[ColIdx] then
                    ColIdx = 2
                end
                if ColCounts[3] < ColCounts[ColIdx] then
                    ColIdx = 3
                end
            end
            ColCounts[ColIdx] += 1

            local Card = New("Frame", {
                Name = "Module_" .. tostring(Idx),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "MainColor",
                LayoutOrder = Info.Pinned and (-1000 + BaseOrder) or BaseOrder,
                Size = UDim2.new(1, 0, 0, 0),
                Visible = Info.Visible ~= false,
                ZIndex = 4,
                Parent = ModuleCols[math.min(ColIdx, ActiveColCount)],
            })
            New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Card })
            local CardStroke = New("UIStroke", { Color = GetSubtleBorderColor(), Thickness = 1, Parent = Card })
            New("UIListLayout", { Padding = UDim.new(0, 0), Parent = Card })

            -- Card Header Row
            local Header = New("TextButton", {
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                Size = UDim2.new(1, 0, 0, 38),
                Text = "",
                ZIndex = 5,
                Parent = Card,
            })

            local PinBtn = Library:CreateIcon("pin", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 12, 0.5, 0),
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = Info.Pinned and "AccentColor" or "DimFontColor",
                ZIndex = 6,
                Parent = Header,
            }, true)

            local TitleLabel = New("TextLabel", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundTransparency = 1,
                FontFace = "FontSemiBold",
                Position = UDim2.new(0, 31, 0.5, 0),
                Size = UDim2.new(1, -102, 0, 18),
                Text = Info.Name,
                TextColor3 = Info.Default and "FontColor" or "MutedFontColor",
                TextSize = 13,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 6,
                Parent = Header,
            })

            -- Right Controls: Expand Tune Icon + Pill Toggle Switch
            local HeaderRight = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Position = UDim2.new(1, -11, 0.5, 0),
                Size = UDim2.fromOffset(0, 22),
                ZIndex = 6,
                Parent = Header,
            })
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                Parent = HeaderRight,
            })

            local ExpandBtn = Library:CreateIcon("sliders-horizontal", {
                LayoutOrder = 1,
                Size = UDim2.fromOffset(14, 14),
                ImageColor3 = Info.Expanded and "AccentColor" or "DimFontColor",
                Visible = false,
                ZIndex = 7,
                Parent = HeaderRight,
            }, true)

            local SwitchTrack = New("TextButton", {
                BackgroundColor3 = GetElevatedColor(),
                LayoutOrder = 2,
                Size = UDim2.fromOffset(32, 17),
                Text = "",
                ZIndex = 7,
                Parent = HeaderRight,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = SwitchTrack })
            local SwitchStroke = New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1, Parent = SwitchTrack })

            local SwitchKnob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = Color3.new(1, 1, 1),
                Position = UDim2.new(0, 3, 0.5, 0),
                Size = UDim2.fromOffset(11, 11),
                ZIndex = 8,
                Parent = SwitchTrack,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = SwitchKnob })

            -- Subtle Header Divider
            New("Frame", {
                BackgroundColor3 = "SubtleBorderColor",
                BackgroundTransparency = 0.35,
                LayoutOrder = 2,
                Size = UDim2.new(1, 0, 0, 1),
                ZIndex = 5,
                Parent = Card,
            })

            -- Description + Quick Keybind Badge Row
            local DescRow = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                Size = UDim2.new(1, 0, 0, 0),
                ZIndex = 5,
                Parent = Card,
            })
            New("UIPadding", {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 11),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                Parent = DescRow,
            })

            local DescLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -30, 0, 0),
                Text = Info.Description or "",
                TextColor3 = "MutedFontColor",
                TextSize = 11,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 6,
                Parent = DescRow,
            })

            local QuickKeyBadge = New("TextButton", {
                AnchorPoint = Vector2.new(1, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "ElevatedColor",
                FontFace = "FontSemiBold",
                Position = UDim2.fromScale(1, 1),
                Size = UDim2.fromOffset(22, 20),
                Text = "",
                TextColor3 = "FontColor",
                TextSize = 10,
                Visible = false,
                ZIndex = 7,
                Parent = DescRow,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = QuickKeyBadge })
            New("UIStroke", { Color = "OutlineColor", Thickness = 1, Parent = QuickKeyBadge })
            New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), Parent = QuickKeyBadge })

            -- Expandable Settings Drawer Divider & Container
            local SettingsDivider = New("Frame", {
                BackgroundColor3 = "SubtleBorderColor",
                BackgroundTransparency = 0.25,
                LayoutOrder = 4,
                Size = UDim2.new(1, 0, 0, 1),
                Visible = false,
                ZIndex = 5,
                Parent = Card,
            })

            local SettingsContainer = New("Frame", {
                Name = "Settings",
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 5,
                Size = UDim2.new(1, 0, 0, 0),
                Visible = false,
                ZIndex = 5,
                Parent = Card,
            })
            New("UIListLayout", { Padding = UDim.new(0, 11), Parent = SettingsContainer })
            New("UIPadding", {
                PaddingTop = UDim.new(0, 11),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                Parent = SettingsContainer,
            })

            -- Module Object (Compatible with Toggles & BaseGroupbox!)
            local ModuleObj: any = {
                Type = "Toggle",
                IsModule = true,
                Idx = Idx,
                Name = Info.Name,
                Description = Info.Description or "",
                Value = Info.Default == true,
                Pinned = Info.Pinned == true,
                Expanded = Info.Expanded == true,
                Disabled = Info.Disabled == true,
                Visible = Info.Visible ~= false,
                Callback = Info.Callback,
                Changed = Info.Changed,
                Holder = Card,
                Container = SettingsContainer,
                Elements = {},
                KeyPicker = nil,
                HasSettings = false,
                _PreferredColumn = Info.Column,
            }

            local IsHoveringCard = false

            function ModuleObj._SyncKeybindBadge(DisplayStr: string, IsBound: boolean)
                QuickKeyBadge.Visible = IsBound
                QuickKeyBadge.Text = DisplayStr
                DescLabel.Size = IsBound and UDim2.new(1, -32, 0, 0) or UDim2.new(1, 0, 0, 0)
            end

            function ModuleObj._OnElementAdded()
                ModuleObj.HasSettings = true
                ExpandBtn.Visible = true
                if ModuleObj.Expanded then
                    SettingsDivider.Visible = true
                    SettingsContainer.Visible = true
                end
            end

            function ModuleObj:UpdateVisuals()
                local On = ModuleObj.Value
                local TargetTrack = On and Library.Scheme.AccentColor or GetElevatedColor()
                local TargetStroke = On and Library.Scheme.AccentColor or Library.Scheme.OutlineColor
                local TargetKnobPos = On and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
                local TargetKnobCol = On and Color3.new(1, 1, 1) or GetMutedTextColor()
                local TargetCardStroke = if Library.HoverOutline
                    then (IsHoveringCard and Library.Scheme.AccentColor:Lerp(Library.Scheme.OutlineColor, 0.45)
                        or (On and Library.Scheme.OutlineColor or GetSubtleBorderColor()))
                    else GetSubtleBorderColor()

                TweenService:Create(SwitchTrack, Library.SmoothTweenInfo, { BackgroundColor3 = TargetTrack }):Play()
                TweenService:Create(SwitchStroke, Library.SmoothTweenInfo, { Color = TargetStroke }):Play()
                TweenService:Create(SwitchKnob, Library.SpringTweenInfo, { Position = TargetKnobPos, BackgroundColor3 = TargetKnobCol }):Play()
                TweenService:Create(CardStroke, Library.SmoothTweenInfo, { Color = TargetCardStroke }):Play()

                FillInstance({ TextColor3 = On and "FontColor" or "MutedFontColor" }, TitleLabel)
                SetIconColor(PinBtn, ModuleObj.Pinned and "AccentColor" or "DimFontColor")
                SetIconColor(ExpandBtn, ModuleObj.Expanded and "AccentColor" or "DimFontColor")
            end
            ModuleObj.UpdateColors = ModuleObj.UpdateVisuals

            Card.MouseEnter:Connect(function()
                IsHoveringCard = true
                ModuleObj:UpdateVisuals()
            end)
            Card.MouseLeave:Connect(function()
                IsHoveringCard = false
                ModuleObj:UpdateVisuals()
            end)

            function ModuleObj:RunChanged()
                Library:SafeCallback(ModuleObj.Callback, ModuleObj.Value)
                Library:SafeCallback(ModuleObj.Changed, ModuleObj.Value)
                Library:UpdateDependencyBoxes()
            end

            function ModuleObj:SetValue(Val: boolean)
                ModuleObj.Value = Val == true
                ModuleObj:UpdateVisuals()
                ModuleObj:RunChanged()
            end

            function ModuleObj:OnChanged(Func)
                ModuleObj.Changed = Func
            end

            function ModuleObj:SetPinned(Pinned: boolean)
                ModuleObj.Pinned = Pinned == true
                Card.LayoutOrder = ModuleObj.Pinned and (-1000 + BaseOrder) or BaseOrder
                ModuleObj:UpdateVisuals()
            end

            function ModuleObj:SetExpanded(Expanded: boolean)
                if not ModuleObj.HasSettings then
                    ModuleObj.Expanded = false
                    return
                end
                ModuleObj.Expanded = Expanded == true
                SettingsDivider.Visible = ModuleObj.Expanded
                SettingsContainer.Visible = ModuleObj.Expanded
                ModuleObj:UpdateVisuals()
            end

            function ModuleObj:SetVisible(Visible: boolean)
                ModuleObj.Visible = Visible == true
                Card.Visible = ModuleObj.Visible
            end

            function ModuleObj:SetDisabled(Disabled: boolean)
                ModuleObj.Disabled = Disabled == true
                TitleLabel.TextTransparency = ModuleObj.Disabled and 0.5 or 0
            end

            function ModuleObj:MatchesSearch(Query: string): boolean
                if Query == "" then
                    return true
                end
                if MatchesQuery(ModuleObj.Name, Query) or MatchesQuery(ModuleObj.Description, Query) then
                    return true
                end
                for _, Elem in ModuleObj.Elements do
                    if Elem.SearchText and MatchesQuery(Elem.SearchText, Query) then
                        return true
                    end
                end
                return false
            end

            function ModuleObj:Destroy()
                Card:Destroy()
                Toggles[Idx] = nil
                Modules[Idx] = nil
            end

            -- Interactions
            SwitchTrack.MouseButton1Click:Connect(function()
                if not ModuleObj.Disabled then
                    ModuleObj:SetValue(not ModuleObj.Value)
                end
            end)

            PinBtn.MouseButton1Click:Connect(function()
                ModuleObj:SetPinned(not ModuleObj.Pinned)
            end)

            ExpandBtn.MouseButton1Click:Connect(function()
                ModuleObj:SetExpanded(not ModuleObj.Expanded)
            end)

            Header.MouseButton1Click:Connect(function()
                if ModuleObj.HasSettings then
                    ModuleObj:SetExpanded(not ModuleObj.Expanded)
                elseif not ModuleObj.Disabled then
                    ModuleObj:SetValue(not ModuleObj.Value)
                end
            end)

            QuickKeyBadge.MouseButton1Click:Connect(function()
                if ModuleObj.KeyPicker and ModuleObj.KeyPicker.StartPicking then
                    ModuleObj.KeyPicker:StartPicking()
                end
            end)

            setmetatable(ModuleObj, BaseGroupbox)

            -- Optional quick keybind option directly on AddModule
            if Info.Keybind ~= nil then
                ModuleObj:AddKeyPicker(tostring(Idx) .. "_Keybind", {
                    Text = "Keybind",
                    Description = "Key to toggle " .. Info.Name .. ".",
                    Default = Info.Keybind,
                    Mode = Info.KeybindMode or "Toggle",
                    SyncToggleState = true,
                })
            end

            Toggles[Idx] = ModuleObj
            Modules[Idx] = ModuleObj
            table.insert(PageObj.Modules, ModuleObj)
            PageObj.ModuleCount += 1

            ModuleObj:UpdateVisuals()
            if OnModuleCountChanged then
                OnModuleCountChanged()
            end

            return ModuleObj
        end

        --// Page:AddGroupbox (Obsidian-compatible + Multi-Column 1/2/3 + Smooth Curved Title Underline!) \\--
        function PageObj:AddGroupbox(Info: { [string]: any })
            Info = Library:Validate(Info, Templates.Groupbox)
            local Col = Info.Column or Info.Side or 1
            if typeof(Col) == "string" then
                local low = string.lower(Col)
                if low == "center" or low == "middle" then
                    Col = 2
                elseif low == "right" then
                    Col = (MaxGroupColUsed >= 3) and 3 or 2
                else
                    Col = SideIndex[low] or 1
                end
            end
            Col = math.clamp(tonumber(Col) or 1, 1, 3)
            if Col > MaxGroupColUsed then
                MaxGroupColUsed = Col
            end

            GroupboxGrid.Visible = true
            local ParentCol = GroupCols[math.min(Col, ActiveGroupCols)]

            local Card = New("Frame", {
                Name = "Groupbox_" .. tostring(Info.Name),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "MainColor",
                Size = UDim2.new(1, 0, 0, 0),
                Visible = Info.Visible ~= false,
                ZIndex = 4,
                Parent = ParentCol,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Card })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = Card })
            New("UIListLayout", { Padding = UDim.new(0, 0), Parent = Card })

            local GroupVariant = typeof(Info.Variant) == "string" and string.lower(Info.Variant) or ""
            local HideGroupDesc = (Info.ShowDescription == false)
                or (Info.NoDescription == true)
                or (GroupVariant == "compact")
                or (GroupVariant == "nodesc")
                or (GroupVariant == "clean")
            local HasGroupDesc = (not HideGroupDesc) and (Info.Description ~= nil and Info.Description ~= "")

            local Header = New("TextButton", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                Size = UDim2.new(1, 0, 0, HasGroupDesc and 38 or 34),
                Text = "",
                ZIndex = 5,
                Parent = Card,
            })
            New("UIPadding", {
                PaddingTop = UDim.new(0, HasGroupDesc and 10 or 8),
                PaddingBottom = UDim.new(0, HasGroupDesc and 10 or 8),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                Parent = Header,
            })

            local TextOffset = 0
            if Info.IconName then
                Library:CreateIcon(Info.IconName, {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(15, 15),
                    ImageColor3 = "AccentColor",
                    ZIndex = 6,
                    Parent = Header,
                })
                TextOffset = 22
            end

            local TitleBlock = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(TextOffset, 0),
                Size = UDim2.new(1, -TextOffset - 22, 0, 0),
                ZIndex = 6,
                Parent = Header,
            })
            New("UIListLayout", { Padding = UDim.new(0, 2), Parent = TitleBlock })

            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                FontFace = "FontBold",
                LayoutOrder = 1,
                Size = UDim2.new(1, 0, 0, 16),
                Text = Info.Name,
                TextColor3 = "FontColor",
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 6,
                Parent = TitleBlock,
            })

            if HasGroupDesc then
                New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = 3,
                    Size = UDim2.new(1, 0, 0, 0),
                    Text = Info.Description,
                    TextColor3 = "MutedFontColor",
                    TextSize = 11,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 6,
                    Parent = TitleBlock,
                })
            end

            local CollapseIcon = Library:CreateIcon("chevron-down", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.fromScale(1, 0.5),
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = "DimFontColor",
                Visible = Info.DisableCollapsing ~= true,
                ZIndex = 6,
                Parent = Header,
            })

            local Div = New("Frame", {
                BackgroundColor3 = "SubtleBorderColor",
                BackgroundTransparency = 0.3,
                LayoutOrder = 2,
                Size = UDim2.new(1, 0, 0, 1),
                Visible = not Info.Collapsed,
                ZIndex = 5,
                Parent = Card,
            })

            local Body = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                Size = UDim2.new(1, 0, 0, 0),
                Visible = not Info.Collapsed,
                ZIndex = 5,
                Parent = Card,
            })
            New("UIListLayout", { Padding = UDim.new(0, 10), Parent = Body })
            New("UIPadding", {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                Parent = Body,
            })

            local Groupbox: any = {
                Type = "Groupbox",
                Name = Info.Name,
                Collapsed = Info.Collapsed == true,
                Holder = Card,
                Container = Body,
                Elements = {},
                _PreferredColumn = Col,
            }

            function Groupbox:SetCollapsed(Collapsed: boolean)
                if Info.DisableCollapsing == true then
                    return
                end
                Groupbox.Collapsed = Collapsed == true
                Div.Visible = not Groupbox.Collapsed
                Body.Visible = not Groupbox.Collapsed
                TweenService:Create(CollapseIcon, Library.FastTweenInfo, {
                    Rotation = Groupbox.Collapsed and -90 or 0,
                }):Play()
            end

            function Groupbox:SetVisible(Visible: boolean)
                Card.Visible = Visible == true
            end

            function Groupbox:Destroy()
                Card:Destroy()
            end

            if Info.DisableCollapsing ~= true then
                Header.MouseButton1Click:Connect(function()
                    Groupbox:SetCollapsed(not Groupbox.Collapsed)
                end)
            end

            setmetatable(Groupbox, BaseGroupbox)
            PageObj.Groupboxes[Info.Name] = Groupbox
            table.insert(GroupboxListOrder, Groupbox)
            ReflowGroupboxColumns()
            return Groupbox
        end

        function PageObj:AddLeftGroupbox(Name: string, IconName: string?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?)
            return PageObj:AddGroupbox({
                Side = 1,
                Name = Name,
                IconName = IconName,
                Visible = Visible ~= false,
                Collapsed = Collapsed == true,
                DisableCollapsing = DisableCollapsing == true,
            })
        end

        function PageObj:AddRightGroupbox(Name: string, IconName: string?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?)
            return PageObj:AddGroupbox({
                Side = 2,
                Name = Name,
                IconName = IconName,
                Visible = Visible ~= false,
                Collapsed = Collapsed == true,
                DisableCollapsing = DisableCollapsing == true,
            })
        end

        --// Tabbox (Obsidian-compatible multi-tab card inside left/right column) \\--
        local function AddTabbox(Side: number, Name: string?)
            GroupboxGrid.Visible = true
            local ParentCol = (Side == 2) and RightCol or LeftCol

            local Card = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "MainColor",
                Size = UDim2.new(1, 0, 0, 0),
                ZIndex = 4,
                Parent = ParentCol,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Card })
            New("UIStroke", { Color = "SubtleBorderColor", Thickness = 1, Parent = Card })
            New("UIListLayout", { Padding = UDim.new(0, 0), Parent = Card })

            local HeaderRow = New("Frame", {
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                Size = UDim2.new(1, 0, 0, 34),
                ZIndex = 5,
                Parent = Card,
            })
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 4),
                Parent = HeaderRow,
            })
            New("UIPadding", {
                PaddingTop = UDim.new(0, 5),
                PaddingBottom = UDim.new(0, 5),
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 6),
                Parent = HeaderRow,
            })

            New("Frame", {
                BackgroundColor3 = "SubtleBorderColor",
                BackgroundTransparency = 0.3,
                LayoutOrder = 2,
                Size = UDim2.new(1, 0, 0, 1),
                ZIndex = 5,
                Parent = Card,
            })

            local BodyHolder = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                Size = UDim2.new(1, 0, 0, 0),
                ZIndex = 5,
                Parent = Card,
            })

            local TabboxObj: any = {
                Name = Name,
                Tabs = {},
                ActiveTab = nil,
            }

            function TabboxObj:AddTab(TabName: string)
                local Btn = New("TextButton", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = "ElevatedColor",
                    BackgroundTransparency = 1,
                    FontFace = "FontMedium",
                    Size = UDim2.fromOffset(0, 24),
                    Text = TabName,
                    TextColor3 = "MutedFontColor",
                    TextSize = 12,
                    ZIndex = 6,
                    Parent = HeaderRow,
                })
                New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = Btn })
                New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = Btn })

                local Inner = New("Frame", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    Visible = false,
                    ZIndex = 5,
                    Parent = BodyHolder,
                })
                New("UIListLayout", { Padding = UDim.new(0, 10), Parent = Inner })
                New("UIPadding", {
                    PaddingTop = UDim.new(0, 10),
                    PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    Parent = Inner,
                })

                local SubObj: any = {
                    Name = TabName,
                    Container = Inner,
                    Button = Btn,
                    Elements = {},
                }

                function SubObj:Show()
                    for _, Other in TabboxObj.Tabs do
                        Other.Container.Visible = false
                        Other.Button.BackgroundTransparency = 1
                        FillInstance({ TextColor3 = "MutedFontColor" }, Other.Button)
                    end
                    Inner.Visible = true
                    Btn.BackgroundTransparency = 0
                    FillInstance({ TextColor3 = "FontColor" }, Btn)
                    TabboxObj.ActiveTab = SubObj
                end

                Btn.MouseButton1Click:Connect(function()
                    SubObj:Show()
                end)

                setmetatable(SubObj, BaseGroupbox)
                table.insert(TabboxObj.Tabs, SubObj)
                if not TabboxObj.ActiveTab then
                    SubObj:Show()
                end
                return SubObj
            end

            table.insert(PageObj.Tabboxes, TabboxObj)
            return TabboxObj
        end

        function PageObj:AddLeftTabbox(Name: string?)
            return AddTabbox(1, Name)
        end

        function PageObj:AddRightTabbox(Name: string?)
            return AddTabbox(2, Name)
        end
    end

    --// Window:AddTab (Supports Obsidian string args AND rich Pluto table config) \\--
    function Window:AddTab(...)
        local First, Second, Third = select(1, ...), select(2, ...), select(3, ...)
        local Name: string
        local IconName: any = nil
        local Description: string? = nil
        local SectionName: string? = nil
        local BadgeValue: any = nil
        local AutoBadge = false
        local HasSubTabs = false
        local TabPageStyle = WindowInfo.PageStyle or "Default"

        if typeof(First) == "table" then
            Name = tostring(First.Name or "Tab")
            IconName = First.Icon or First.IconName
            Description = First.Description
            SectionName = First.Section
            BadgeValue = First.Badge
            AutoBadge = First.AutoBadge == true
            HasSubTabs = First.SubTabs == true or First.Pages == true
            if First.PageStyle then
                TabPageStyle = tostring(First.PageStyle)
            end
        else
            Name = tostring(First or "Tab")
            IconName = Second
            Description = Third
        end

        -- Auto-create section header if Section passed inline and not yet rendered
        if SectionName and not Window["_Section_" .. SectionName] then
            Window["_Section_" .. SectionName] = Window:AddSidebarSection(SectionName)
        end

        Window.SidebarOrder += 1

        -- Sidebar Nav Pill Button
        local NavBtn = New("TextButton", {
            Name = "Tab_" .. Name,
            BackgroundColor3 = "ElevatedColor",
            BackgroundTransparency = 1,
            LayoutOrder = Window.SidebarOrder,
            Size = UDim2.new(1, 0, 0, 34),
            Text = "",
            ZIndex = 4,
            Parent = NavScroll,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = NavBtn })

        -- Active left vertical accent indicator
        local ActiveBar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(3, 6),
            ZIndex = 6,
            Parent = NavBtn,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ActiveBar })

        local NavIcon: GuiObject? = nil
        if IconName then
            NavIcon = Library:CreateIcon(IconName, {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, 0),
                Size = UDim2.fromOffset(15, 15),
                ImageColor3 = "MutedFontColor",
                ZIndex = 5,
                Parent = NavBtn,
            })
        end

        local NavLabel = New("TextLabel", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
            FontFace = "FontMedium",
            Position = UDim2.new(0, IconName and 33 or 12, 0.5, 0),
            Size = UDim2.new(1, -(IconName and 66 or 44), 0, 18),
            Text = Name,
            TextColor3 = "MutedFontColor",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 5,
            Parent = NavBtn,
        })

        local BadgeLabel = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "ElevatedColor",
            FontFace = "FontSemiBold",
            Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(0, 18),
            Text = BadgeValue ~= nil and tostring(BadgeValue) or "",
            TextColor3 = "MutedFontColor",
            TextSize = 10,
            Visible = BadgeValue ~= nil,
            ZIndex = 5,
            Parent = NavBtn,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = BadgeLabel })
        New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = BadgeLabel })

        -- Tab Root Frame inside ContentHolder
        local TabFrame = New("Frame", {
            Name = "TabPage_" .. Name,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Visible = false,
            ZIndex = 3,
            Parent = ContentHolder,
        })

        -- Higher, sleek horizontally scrollable Page / Category Strip (supports Default, IconOnly, TextOnly variants)
        local PageStripWrap = New("Frame", {
            Name = "PageStripWrap",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 2),
            Size = UDim2.new(1, 0, 0, 50),
            Visible = false,
            ZIndex = 4,
            Parent = TabFrame,
        })

        local CategoryStrip = New("ScrollingFrame", {
            Name = "CategoryStrip",
            AutomaticCanvasSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.fromScale(0, 0),
            ClipsDescendants = true,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
            Position = UDim2.fromOffset(0, 0),
            ScrollBarImageTransparency = 1,
            ScrollBarThickness = 0,
            ScrollingDirection = Enum.ScrollingDirection.X,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 4,
            Parent = PageStripWrap,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 7),
            PaddingLeft = UDim.new(0, 14),
            PaddingRight = UDim.new(0, 14),
            Parent = CategoryStrip,
        })
        local StripLayout = New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
            Parent = CategoryStrip,
        })

        -- Clean chevron-only horizontal scroll navigation (no box/border; auto-shown only when overflowing)
        local ScrollLeftBtn = Library:CreateIcon("chevron-left", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 2, 0.5, -1),
            Size = UDim2.fromOffset(16, 16),
            ImageColor3 = "MutedFontColor",
            Visible = false,
            ZIndex = 9,
            Parent = PageStripWrap,
        }, true)
        local ScrollLeftScale = New("UIScale", { Scale = 1, Parent = ScrollLeftBtn })
        ScrollLeftBtn.MouseEnter:Connect(function()
            SetIconColor(ScrollLeftBtn, "AccentColor")
            TweenService:Create(ScrollLeftScale, Library.BouncyTweenInfo, { Scale = 1.22 }):Play()
        end)
        ScrollLeftBtn.MouseLeave:Connect(function()
            SetIconColor(ScrollLeftBtn, "MutedFontColor")
            TweenService:Create(ScrollLeftScale, Library.FastTweenInfo, { Scale = 1 }):Play()
        end)

        local ScrollRightBtn = Library:CreateIcon("chevron-right", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -2, 0.5, -1),
            Size = UDim2.fromOffset(16, 16),
            ImageColor3 = "MutedFontColor",
            Visible = false,
            ZIndex = 9,
            Parent = PageStripWrap,
        }, true)
        local ScrollRightScale = New("UIScale", { Scale = 1, Parent = ScrollRightBtn })
        ScrollRightBtn.MouseEnter:Connect(function()
            SetIconColor(ScrollRightBtn, "AccentColor")
            TweenService:Create(ScrollRightScale, Library.BouncyTweenInfo, { Scale = 1.22 }):Play()
        end)
        ScrollRightBtn.MouseLeave:Connect(function()
            SetIconColor(ScrollRightBtn, "MutedFontColor")
            TweenService:Create(ScrollRightScale, Library.FastTweenInfo, { Scale = 1 }):Play()
        end)

        local function UpdatePageScrollArrows()
            local MaxScroll = math.max(0, StripLayout.AbsoluteContentSize.X + 28 - CategoryStrip.AbsoluteSize.X)
            local CanScroll = MaxScroll > 4
            ScrollLeftBtn.Visible = CanScroll and CategoryStrip.CanvasPosition.X > 4
            ScrollRightBtn.Visible = CanScroll and CategoryStrip.CanvasPosition.X < (MaxScroll - 4)
        end

        ScrollLeftBtn.MouseButton1Click:Connect(function()
            local Target = math.max(0, CategoryStrip.CanvasPosition.X - 150)
            TweenService:Create(CategoryStrip, Library.SmoothTweenInfo, { CanvasPosition = Vector2.new(Target, 0) }):Play()
        end)
        ScrollRightBtn.MouseButton1Click:Connect(function()
            local MaxScroll = math.max(0, StripLayout.AbsoluteContentSize.X + 28 - CategoryStrip.AbsoluteSize.X)
            local Target = math.min(MaxScroll, CategoryStrip.CanvasPosition.X + 150)
            TweenService:Create(CategoryStrip, Library.SmoothTweenInfo, { CanvasPosition = Vector2.new(Target, 0) }):Play()
        end)
        CategoryStrip:GetPropertyChangedSignal("CanvasPosition"):Connect(UpdatePageScrollArrows)
        CategoryStrip:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdatePageScrollArrows)
        StripLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(UpdatePageScrollArrows)

        -- SubTab Pages Holder (or direct page body)
        local BodyArea = New("Frame", {
            Name = "BodyArea",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(1, 1),
            ZIndex = 3,
            Parent = TabFrame,
        })

        local TabObj: any = {
            Name = Name,
            IconName = IconName,
            Description = Description,
            Button = NavBtn,
            Frame = TabFrame,
            SubTabs = {},
            Pages = nil,
            ActiveSubTab = nil,
            HasSubTabs = HasSubTabs,
            AutoBadge = AutoBadge,
            ManualBadge = BadgeValue,
            PageStyle = TabPageStyle,
        }
        TabObj.Pages = TabObj.SubTabs

        local function RefreshTabBadge()
            if TabObj.ManualBadge ~= nil then
                BadgeLabel.Text = tostring(TabObj.ManualBadge)
                BadgeLabel.Visible = true
                return
            end
            if not TabObj.AutoBadge then
                return
            end
            local Total = TabObj.ModuleCount or 0
            for _, Sub in TabObj.SubTabs do
                Total += (Sub.DisplayModuleCount or Sub.ModuleCount or 0)
            end
            if Total > 0 then
                BadgeLabel.Text = tostring(Total)
                BadgeLabel.Visible = true
            else
                BadgeLabel.Visible = false
            end
        end

        function TabObj:SetBadge(Val: string | number | nil)
            TabObj.ManualBadge = Val
            BadgeLabel.Visible = Val ~= nil
            if Val ~= nil then
                BadgeLabel.Text = tostring(Val)
            else
                RefreshTabBadge()
            end
        end

        AttachPageBuilder(TabObj, BodyArea, RefreshTabBadge)

        local function ApplyPageStripLayout()
            local Style = TabObj.PageStyle or "Default"
            local IsCompact = (Style == "IconOnly" or Style == "TextOnly")
            local StripH = IsCompact and 44 or 56

            if PageStripWrap.Visible then
                PageStripWrap.Size = UDim2.new(1, 0, 0, StripH)
                BodyArea.Position = UDim2.fromOffset(0, StripH + 2)
                BodyArea.Size = UDim2.new(1, 0, 1, -(StripH + 2))
            end

            local Count = #TabObj.SubTabs
            if Count == 0 then
                return
            end

            local AvailW = math.max(0, CategoryStrip.AbsoluteSize.X - 28)
            local TotalGap = (Count - 1) * 8
            local EvenDefaultW = math.floor((AvailW - TotalGap) / Count)

            for _, Sub in TabObj.SubTabs do
                local Slot = Sub.CardSlot
                local Card = Sub.CardButton
                local Title = Sub.TitleLabel
                local Subtitle = Sub.SubtitleLabel
                local Icon = Sub.IconObj
                local CountPill = Sub.CountPill
                local CardPad = Sub.CardPadding
                local C = Sub.DisplayModuleCount or Sub.ModuleCount or 0
                if Sub.PageTooltip then
                    Sub.PageTooltip.Text = (Style == "IconOnly") and string.format("%s (%d)", Sub.Name, C) or nil
                end

                if Style == "IconOnly" then
                    if CardPad then CardPad.PaddingRight = UDim.new(0, 0) end
                    Slot.AutomaticSize = Enum.AutomaticSize.None
                    Slot.Size = UDim2.fromOffset(40, 34)
                    Card.AutomaticSize = Enum.AutomaticSize.None
                    Card.Size = UDim2.fromScale(1, 1)
                    Title.Visible = false
                    Subtitle.Visible = false
                    if CountPill then
                        CountPill.Visible = false
                    end
                    if Icon then
                        Icon.Visible = true
                        Icon.AnchorPoint = Vector2.new(0.5, 0.5)
                        Icon.Position = UDim2.fromScale(0.5, 0.5)
                    end
                elseif Style == "TextOnly" then
                    if CardPad then CardPad.PaddingRight = UDim.new(0, 36) end
                    Slot.AutomaticSize = Enum.AutomaticSize.X
                    Slot.Size = UDim2.fromOffset(0, 32)
                    Card.AutomaticSize = Enum.AutomaticSize.X
                    Card.Size = UDim2.fromOffset(0, 32)
                    Title.Visible = true
                    Title.AutomaticSize = Enum.AutomaticSize.X
                    Title.AnchorPoint = Vector2.new(0, 0.5)
                    Title.Position = UDim2.new(0, 12, 0.5, 0)
                    Title.Size = UDim2.fromOffset(0, 16)
                    Subtitle.Visible = false
                    if Icon then
                        Icon.Visible = false
                    end
                    if CountPill then
                        CountPill.Visible = true
                    end
                else
                    if CardPad then CardPad.PaddingRight = UDim.new(0, 0) end
                    -- Default card: generous minimum width so labels never truncate into "Com..." / "26..."
                    local CardW = math.max(122, EvenDefaultW)
                    Slot.AutomaticSize = Enum.AutomaticSize.None
                    Slot.Size = UDim2.fromOffset(CardW, 44)
                    Card.AutomaticSize = Enum.AutomaticSize.None
                    Card.Size = UDim2.fromScale(1, 1)
                    Title.Visible = true
                    Title.AutomaticSize = Enum.AutomaticSize.None
                    Title.AnchorPoint = Vector2.zero
                    Title.Position = UDim2.fromOffset(12, 7)
                    Title.Size = UDim2.new(1, -38, 0, 16)
                    Subtitle.Visible = true
                    if CountPill then
                        CountPill.Visible = false
                    end
                    if Icon then
                        Icon.Visible = true
                        Icon.AnchorPoint = Vector2.new(1, 0.5)
                        Icon.Position = UDim2.new(1, -11, 0.5, 0)
                    end
                end
            end

            task.defer(UpdatePageScrollArrows)
        end

        CategoryStrip:GetPropertyChangedSignal("AbsoluteSize"):Connect(ApplyPageStripLayout)

        function TabObj:SetPageStyle(Style: "Default" | "IconOnly" | "TextOnly" | string)
            TabObj.PageStyle = Style or "Default"
            ApplyPageStripLayout()
        end

        --// Tab:AddPage (also aliased as Tab:AddCategory / Tab:AddSubTab) \\--
        function TabObj:AddPage(...)
            local a, b, c = select(1, ...), select(2, ...), select(3, ...)
            local SubName: string
            local SubIcon: any = nil
            local CustomSubtitle: string? = nil
            local DisplayCount: number? = nil

            if typeof(a) == "table" then
                SubName = tostring(a.Name or "Page")
                SubIcon = a.Icon or a.IconName
                CustomSubtitle = a.Subtitle or a.Description
                DisplayCount = a.ModuleCount
            else
                SubName = tostring(a or "Page")
                SubIcon = b
                CustomSubtitle = c
            end

            -- Activate page strip automatically!
            if not PageStripWrap.Visible then
                PageStripWrap.Visible = true
                if TabObj.Scroll then
                    TabObj.Scroll.Visible = false
                end
            end
            TabObj.HasSubTabs = true

            -- Depth-styled Page Card Slot (Sibling shadows genuinely render UNDERNEATH CatCard under ZIndexBehavior.Sibling!)
            local CardSlot = New("Frame", {
                Name = "PageSlot_" .. SubName,
                BackgroundTransparency = 1,
                ClipsDescendants = false,
                Size = UDim2.fromOffset(126, 44),
                ZIndex = 4,
                Parent = CategoryStrip,
            })

            -- Soft wide ambient drop shadow underneath the card
            local AmbientShadow = New("Frame", {
                Name = "AmbientShadow",
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 0.84,
                Position = UDim2.fromOffset(0, 4),
                Size = UDim2.new(1, 0, 1, 1),
                ZIndex = 3,
                Parent = CardSlot,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 11), Parent = AmbientShadow })

            -- Crisp contact shadow directly below the card edge
            local DepthShadow = New("Frame", {
                Name = "DepthShadow",
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 0.72,
                Position = UDim2.fromOffset(0, 2),
                Size = UDim2.new(1, 0, 1, 0),
                ZIndex = 4,
                Parent = CardSlot,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = DepthShadow })

            -- Interactive elevated surface (no outline; lifts smoothly on hover/select with top bevel sheen + horizontal gradient!)
            local CatCard = New("TextButton", {
                Name = "Page_" .. SubName,
                BackgroundColor3 = "MainColor",
                ClipsDescendants = true,
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.fromScale(1, 1),
                Text = "",
                ZIndex = 5,
                Parent = CardSlot,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = CatCard })

            -- Subtle top specular bevel sheen (gives clean physical 3D depth without an outline border)
            local TopSheen = New("Frame", {
                Name = "TopSheen",
                BackgroundColor3 = Color3.new(1, 1, 1),
                BackgroundTransparency = 0.90,
                Position = UDim2.fromOffset(6, 0),
                Size = UDim2.new(1, -12, 0, 1),
                ZIndex = 7,
                Parent = CatCard,
            })
            New("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.25, 0),
                    NumberSequenceKeypoint.new(0.75, 0),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Parent = TopSheen,
            })

            -- Horizontal accent gradient wash (visible on selected page!)
            local SelectedGradLayer = New("Frame", {
                Name = "SelectedGradient",
                BackgroundColor3 = Color3.new(1, 1, 1),
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 5,
                Parent = CatCard,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = SelectedGradLayer })
            local SelectedGrad = New("UIGradient", {
                Rotation = 0,
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library.Scheme.AccentColor),
                    ColorSequenceKeypoint.new(0.55, Library.Scheme.AccentColor:Lerp(Library.Scheme.MainColor, 0.65)),
                    ColorSequenceKeypoint.new(1, Library.Scheme.MainColor),
                }),
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.64),
                    NumberSequenceKeypoint.new(0.58, 0.84),
                    NumberSequenceKeypoint.new(1, 0.96),
                }),
                Parent = SelectedGradLayer,
            })

            -- Subtle bottom horizontal accent pill bar for active depth highlight
            local ActiveBottomBar = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 1),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                Position = UDim2.new(0.5, 0, 1, -1),
                Size = UDim2.new(0.52, 0, 0, 2.5),
                ZIndex = 7,
                Parent = CatCard,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ActiveBottomBar })

            local CatTitle = New("TextLabel", {
                BackgroundTransparency = 1,
                FontFace = "FontSemiBold",
                Position = UDim2.fromOffset(12, 7),
                Size = UDim2.new(1, -38, 0, 16),
                Text = SubName,
                TextColor3 = "MutedFontColor",
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 6,
                Parent = CatCard,
            })

            local CatSubtitle = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(12, 23),
                Size = UDim2.new(1, -38, 0, 14),
                Text = CustomSubtitle or (DisplayCount and (tostring(DisplayCount) .. " modules") or "0 modules"),
                TextColor3 = "DimFontColor",
                TextSize = 10,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 6,
                Parent = CatCard,
            })

            -- Compact spacing tail for TextOnly variant (shows subtle right padding + module count pill)
            local CountPill = New("TextLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "ElevatedColor",
                FontFace = "FontSemiBold",
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(0, 16),
                Text = tostring(DisplayCount or 0),
                TextColor3 = "DimFontColor",
                TextSize = 10,
                Visible = false,
                ZIndex = 6,
                Parent = CatCard,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 5), Parent = CountPill })
            New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), Parent = CountPill })
            local CardPadding = New("UIPadding", { PaddingRight = UDim.new(0, 0), Parent = CatCard })

            local CatIconObj: GuiObject? = nil
            if SubIcon then
                CatIconObj = Library:CreateIcon(SubIcon, {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -11, 0.5, 0),
                    Size = UDim2.fromOffset(16, 16),
                    ImageColor3 = "DimFontColor",
                    ZIndex = 6,
                    Parent = CatCard,
                })
            end

            -- Tooltip shown cleanly when in IconOnly variant
            local PageTooltip = Library:AddTooltip(SubName, nil, CatCard)

            local SubPageFrame = New("Frame", {
                Name = "SubPage_" .. SubName,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                ZIndex = 3,
                Parent = BodyArea,
            })

            local SubObj: any = {
                Name = SubName,
                IconName = SubIcon,
                ParentTab = TabObj,
                CardSlot = CardSlot,
                CardButton = CatCard,
                SelectedGradLayer = SelectedGradLayer,
                SelectedGrad = SelectedGrad,
                ActiveBottomBar = ActiveBottomBar,
                AmbientShadow = AmbientShadow,
                DepthShadow = DepthShadow,
                TopSheen = TopSheen,
                TitleLabel = CatTitle,
                SubtitleLabel = CatSubtitle,
                CountPill = CountPill,
                CardPadding = CardPadding,
                PageTooltip = PageTooltip,
                IconObj = CatIconObj,
                Frame = SubPageFrame,
                CustomSubtitle = CustomSubtitle,
                DisplayModuleCount = DisplayCount,
            }

            local function RefreshSubCount()
                local C = SubObj.DisplayModuleCount or SubObj.ModuleCount or 0
                if not SubObj.CustomSubtitle then
                    CatSubtitle.Text = string.format("%d %s", C, C == 1 and "module" or "modules")
                end
                CountPill.Text = tostring(C)
                PageTooltip.Text = (TabObj.PageStyle == "IconOnly") and string.format("%s (%d)", SubName, C) or nil
                RefreshTabBadge()
            end

            AttachPageBuilder(SubObj, SubPageFrame, RefreshSubCount)

            function SubObj:Show()
                for _, Other in TabObj.SubTabs do
                    Other.Frame.Visible = false
                    TweenService:Create(Other.CardButton, Library.FastTweenInfo, {
                        BackgroundColor3 = Library.Scheme.MainColor,
                        Position = UDim2.fromOffset(0, 0),
                    }):Play()
                    if Other.SelectedGradLayer then
                        TweenService:Create(Other.SelectedGradLayer, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                    end
                    if Other.ActiveBottomBar then
                        TweenService:Create(Other.ActiveBottomBar, Library.FastTweenInfo, { BackgroundTransparency = 1, Size = UDim2.new(0.2, 0, 0, 2.5) }):Play()
                    end
                    if Other.DepthShadow then
                        TweenService:Create(Other.DepthShadow, Library.FastTweenInfo, {
                            BackgroundTransparency = 0.74,
                            Position = UDim2.fromOffset(0, 2),
                        }):Play()
                    end
                    if Other.AmbientShadow then
                        TweenService:Create(Other.AmbientShadow, Library.FastTweenInfo, {
                            BackgroundTransparency = 0.86,
                            Position = UDim2.fromOffset(0, 3),
                        }):Play()
                    end
                    if Other.TopSheen then
                        TweenService:Create(Other.TopSheen, Library.FastTweenInfo, { BackgroundTransparency = 0.92 }):Play()
                    end
                    FillInstance({ TextColor3 = "MutedFontColor" }, Other.TitleLabel)
                    SetIconColor(Other.IconObj, "DimFontColor")
                end

                SubPageFrame.Visible = true
                if Library.Animations.TabSwitch then
                    SubPageFrame.Position = UDim2.fromOffset(0, 8)
                    TweenService:Create(SubPageFrame, Library.SmoothTweenInfo, { Position = UDim2.fromOffset(0, 0) }):Play()
                end
                SelectedGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library.Scheme.AccentColor),
                    ColorSequenceKeypoint.new(0.55, Library.Scheme.AccentColor:Lerp(Library.Scheme.MainColor, 0.65)),
                    ColorSequenceKeypoint.new(1, Library.Scheme.MainColor),
                })
                TweenService:Create(CatCard, Library.BouncyTweenInfo, {
                    BackgroundColor3 = GetElevatedColor(),
                    Position = UDim2.fromOffset(0, -2),
                }):Play()
                TweenService:Create(SelectedGradLayer, Library.SmoothTweenInfo, { BackgroundTransparency = 0 }):Play()
                TweenService:Create(ActiveBottomBar, Library.BouncyTweenInfo, { BackgroundTransparency = 0, Size = UDim2.new(0.55, 0, 0, 2.5) }):Play()
                TweenService:Create(DepthShadow, Library.FastTweenInfo, {
                    BackgroundTransparency = 0.48,
                    Position = UDim2.fromOffset(0, 3),
                }):Play()
                TweenService:Create(AmbientShadow, Library.FastTweenInfo, {
                    BackgroundTransparency = 0.70,
                    Position = UDim2.fromOffset(0, 5),
                }):Play()
                TweenService:Create(TopSheen, Library.FastTweenInfo, { BackgroundTransparency = 0.78 }):Play()
                FillInstance({ TextColor3 = "FontColor" }, CatTitle)
                SetIconColor(CatIconObj, "AccentColor")
                TabObj.ActiveSubTab = SubObj

                if Window.ActiveTab == TabObj then
                    UpdateBreadcrumb(TabObj, SubObj)
                end
            end

            CatCard.MouseEnter:Connect(function()
                if TabObj.ActiveSubTab ~= SubObj then
                    TweenService:Create(CatCard, Library.FastTweenInfo, {
                        BackgroundColor3 = GetElevatedColor():Lerp(Library.Scheme.MainColor, 0.35),
                        Position = UDim2.fromOffset(0, -1),
                    }):Play()
                    TweenService:Create(DepthShadow, Library.FastTweenInfo, {
                        BackgroundTransparency = 0.60,
                        Position = UDim2.fromOffset(0, 3),
                    }):Play()
                    TweenService:Create(TopSheen, Library.FastTweenInfo, { BackgroundTransparency = 0.84 }):Play()
                end
            end)
            CatCard.MouseLeave:Connect(function()
                if TabObj.ActiveSubTab ~= SubObj then
                    TweenService:Create(CatCard, Library.FastTweenInfo, {
                        BackgroundColor3 = Library.Scheme.MainColor,
                        Position = UDim2.fromOffset(0, 0),
                    }):Play()
                    TweenService:Create(DepthShadow, Library.FastTweenInfo, {
                        BackgroundTransparency = 0.74,
                        Position = UDim2.fromOffset(0, 2),
                    }):Play()
                    TweenService:Create(TopSheen, Library.FastTweenInfo, { BackgroundTransparency = 0.92 }):Play()
                end
            end)

            function SubObj:SetSubtitle(Text: string)
                SubObj.CustomSubtitle = Text
                CatSubtitle.Text = Text
            end

            CatCard.MouseButton1Click:Connect(function()
                SubObj:Show()
            end)

            table.insert(TabObj.SubTabs, SubObj)
            ApplyPageStripLayout()
            RefreshSubCount()

            if not TabObj.ActiveSubTab then
                SubObj:Show()
            end

            return SubObj
        end
        TabObj.AddSubTab = TabObj.AddPage
        TabObj.AddCategory = TabObj.AddPage

        function TabObj:Show()
            for _, Other in Window.Tabs do
                Other.Frame.Visible = false
                TweenService:Create(Other.Button, Library.FastTweenInfo, { BackgroundTransparency = 1 }):Play()
                if Other._ActiveBar then
                    TweenService:Create(Other._ActiveBar, Library.FastTweenInfo, { BackgroundTransparency = 1, Size = UDim2.fromOffset(3, 6) }):Play()
                end
                FillInstance({ TextColor3 = "MutedFontColor" }, Other._NavLabel)
                SetIconColor(Other._NavIcon, "MutedFontColor")
            end

            TabFrame.Visible = true
            if Library.Animations.TabSwitch then
                TabFrame.Position = UDim2.fromOffset(0, 8)
                TweenService:Create(TabFrame, Library.SmoothTweenInfo, { Position = UDim2.fromOffset(0, 0) }):Play()
            end
            TweenService:Create(NavBtn, Library.FastTweenInfo, { BackgroundTransparency = 0 }):Play()
            TweenService:Create(ActiveBar, Library.SpringTweenInfo, { BackgroundTransparency = 0, Size = UDim2.fromOffset(3, 18) }):Play()
            FillInstance({ TextColor3 = "FontColor" }, NavLabel)
            SetIconColor(NavIcon, "AccentColor")
            Window.ActiveTab = TabObj
            Library.ActiveTab = TabObj

            UpdateBreadcrumb(TabObj, TabObj.ActiveSubTab)
        end

        TabObj._NavLabel = NavLabel
        TabObj._NavIcon = NavIcon
        TabObj._ActiveBar = ActiveBar

        NavBtn.MouseEnter:Connect(function()
            if Window.ActiveTab ~= TabObj then
                NavBtn.BackgroundTransparency = 0.55
            end
        end)
        NavBtn.MouseLeave:Connect(function()
            if Window.ActiveTab ~= TabObj then
                NavBtn.BackgroundTransparency = 1
            end
        end)
        NavBtn.MouseButton1Click:Connect(function()
            TabObj:Show()
        end)

        table.insert(Window.Tabs, TabObj)
        Library.Tabs[Name] = TabObj

        if not Window.ActiveTab then
            TabObj:Show()
        end

        return TabObj
    end

    --// Reworked Global Fuzzy Search (Live Page Filter + Click-to-Jump Global Results Popover!) \\--
    local SearchResultsPop: Frame? = nil
    local function CloseSearchResults()
        if SearchResultsPop and SearchResultsPop.Parent then
            SearchResultsPop:Destroy()
        end
        SearchResultsPop = nil
    end

    local function ApplySearch(Query: string)
        Query = LowerText(Trim(Query))
        Library.SearchText = Query
        Library.Searching = Query ~= ""
        ClearSearchBtn.Visible = Library.Searching

        local GlobalMatches: { { Name: string, Path: string, Tab: any, Sub: any? } } = {}

        local function FilterPage(Page: any, TabRef: any, SubRef: any?)
            if not Page then
                return
            end
            local PathStr = SubRef and (TabRef.Name .. " › " .. SubRef.Name) or TabRef.Name
            for _, Mod in Page.Modules or {} do
                local IsMatch = Mod:MatchesSearch(Query)
                if Mod.Visible then
                    Mod.Holder.Visible = IsMatch
                end
                if Query ~= "" and IsMatch and #GlobalMatches < 12 then
                    table.insert(GlobalMatches, { Name = Mod.Name, Path = PathStr, Tab = TabRef, Sub = SubRef })
                end
            end
            for _, Gb in Page.Groupboxes or {} do
                local AnyVisible = Query == ""
                for _, Elem in Gb.Elements or {} do
                    local Match = (Query == "") or MatchesQuery(Elem.SearchText, Query) or MatchesQuery(Gb.Name, Query)
                    if Elem.Holder then
                        Elem.Holder.Visible = Match
                    end
                    if Match then
                        AnyVisible = true
                    end
                end
                if Gb.Holder then
                    Gb.Holder.Visible = AnyVisible
                end
                if Query ~= "" and AnyVisible and #GlobalMatches < 12 then
                    table.insert(GlobalMatches, { Name = Gb.Name, Path = PathStr, Tab = TabRef, Sub = SubRef })
                end
            end
        end

        for _, Tab in Window.Tabs do
            if Tab.HasSubTabs then
                for _, Sub in Tab.SubTabs do
                    FilterPage(Sub, Tab, Sub)
                end
            else
                FilterPage(Tab, Tab, nil)
            end
        end

        -- Show sleek DPI-scaled quick-jump Search Results Popover right below SearchFrame
        CloseSearchResults()
        if Query == "" then
            return
        end

        local Scale = math.max(0.01, Library.DPIScale)
        local PopW = math.max(220, SearchFrame.AbsoluteSize.X / Scale)
        local Pop = New("Frame", {
            Name = "PlutoSearchResults",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = 0.02,
            Size = UDim2.fromOffset(PopW, 0),
            ZIndex = 170,
            Parent = Overlay,
        })
        New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Pop })
        New("UIStroke", { Color = "AccentColor", Transparency = 0.45, Thickness = 1.2, Parent = Pop })
        Library:AttachDPIScale(Pop)
        if Library.BlurEnabled then
            local e = Library:AttachUIBlur(Pop, true, "Heavy", 0.02, 0.04, true, false)
            e.FixedOpacity = true
        end
        New("UIPadding", {
            PaddingTop = UDim.new(0, 5),
            PaddingBottom = UDim.new(0, 5),
            PaddingLeft = UDim.new(0, 5),
            PaddingRight = UDim.new(0, 5),
            Parent = Pop,
        })
        New("UIListLayout", { Padding = UDim.new(0, 2), Parent = Pop })

        if #GlobalMatches == 0 then
            New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 28),
                Text = "No matching modules found",
                TextColor3 = "DimFontColor",
                TextSize = 11,
                ZIndex = 171,
                Parent = Pop,
            })
        else
            for _, Hit in GlobalMatches do
                local Row = New("TextButton", {
                    BackgroundColor3 = "ElevatedColor",
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 30),
                    Text = "",
                    ZIndex = 171,
                    Parent = Pop,
                })
                New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = Row })
                New("TextLabel", {
                    BackgroundTransparency = 1,
                    FontFace = "FontMedium",
                    Position = UDim2.fromOffset(8, 2),
                    Size = UDim2.new(1, -16, 0, 14),
                    Text = Hit.Name,
                    TextColor3 = "FontColor",
                    TextSize = 11,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 172,
                    Parent = Row,
                })
                New("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(8, 16),
                    Size = UDim2.new(1, -16, 0, 12),
                    Text = Hit.Path,
                    TextColor3 = "AccentColor",
                    TextSize = 9,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 172,
                    Parent = Row,
                })
                Row.MouseEnter:Connect(function()
                    Row.BackgroundTransparency = 0
                end)
                Row.MouseLeave:Connect(function()
                    Row.BackgroundTransparency = 1
                end)
                Row.MouseButton1Click:Connect(function()
                    Hit.Tab:Show()
                    if Hit.Sub then
                        Hit.Sub:Show()
                    end
                    CloseSearchResults()
                end)
            end
        end

        local APos = SearchFrame.AbsolutePosition
        local ASize = SearchFrame.AbsoluteSize
        local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
        local X = math.clamp(APos.X + ASize.X - PopW * Scale, 8, math.max(8, View.X - PopW * Scale - 8))
        Pop.Position = UDim2.fromOffset(X, APos.Y + ASize.Y + 6)
        SearchResultsPop = Pop
    end

    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        ApplySearch(SearchBox.Text)
    end)
    ClearSearchBtn.MouseButton1Click:Connect(function()
        SearchBox.Text = ""
        CloseSearchResults()
        SetSearchExpanded(false)
    end)

    function Window:SetPageStyle(Style: string)
        for _, Tab in Window.Tabs do
            if Tab.SetPageStyle then
                Tab:SetPageStyle(Style)
            end
        end
    end

    --// Toggle Visibility (Smooth Scale/Fade) \\--
    function Library:Toggle(State: boolean?)
        if Library.Unloaded then
            return
        end
        local Target = if State ~= nil then (State == true) else (not Library.Toggled)
        Library.Toggled = Target
        SetActivePopover(nil)
        CloseSearchResults()
        HideActiveTooltip()

        if Target then
            MainFrame.Visible = true
            if Library.Animations.ToggleWindow then
                WindowScale.Scale = Library.DPIScale * 0.96
                TweenService:Create(WindowScale, Library.WindowAnimationInfo, { Scale = Library.DPIScale }):Play()
            else
                WindowScale.Scale = Library.DPIScale
            end
        else
            if Library.Animations.ToggleWindow then
                local tw = TweenService:Create(WindowScale, Library.FastTweenInfo, { Scale = Library.DPIScale * 0.96 })
                tw:Play()
                task.delay(0.12, function()
                    if not Library.Toggled then
                        MainFrame.Visible = false
                    end
                end)
            else
                MainFrame.Visible = false
            end
        end
    end

    -- Toggle keybind listener
    Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input, GameProcessed)
        if GameProcessed or Library.Unloaded then
            return
        end
        if Input.UserInputType == Enum.UserInputType.Keyboard then
            local Bind = Library.ToggleKeybind
            local Matches = false
            if typeof(Bind) == "EnumItem" then
                Matches = Input.KeyCode == Bind
            elseif typeof(Bind) == "table" and Bind.Value then
                Matches = Input.KeyCode.Name == Bind.Value
            elseif typeof(Bind) == "string" then
                Matches = Input.KeyCode.Name == Bind
            end
            if Matches then
                Library:Toggle()
            end
        end
    end))

    -- Refresh active/inactive page horizontal gradients & cards cleanly on theme switch
    function Window._RefreshTabColors()
        for _, Tab in Window.Tabs do
            for _, Sub in Tab.SubTabs or {} do
                local IsActive = (Tab.ActiveSubTab == Sub)
                TweenService:Create(Sub.CardButton, Library.ThemeTweenInfo, {
                    BackgroundColor3 = IsActive and GetElevatedColor() or Library.Scheme.MainColor,
                }):Play()
                if Sub.SelectedGrad then
                    Sub.SelectedGrad.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Library.Scheme.AccentColor),
                        ColorSequenceKeypoint.new(0.55, Library.Scheme.AccentColor:Lerp(Library.Scheme.MainColor, 0.65)),
                        ColorSequenceKeypoint.new(1, Library.Scheme.MainColor),
                    })
                end
            end
        end
    end

    --// Built-In Ready-To-Use Settings Tab (Themes, UI Visuals, Controls, & Optional ThemeManager/SaveManager) \\--
    function Window:AddSettingsTab(SettingsInfo: { [string]: any }?)
        SettingsInfo = SettingsInfo or {}
        local TabName = SettingsInfo.Name or "Settings"
        local Section = SettingsInfo.Section or "System"
        local SettingsTab = Window:AddTab({
            Name = TabName,
            Icon = SettingsInfo.Icon or "settings",
            Section = Section,
        })

        -- Left: Built-in Interface & Controls
        local InterfaceBox = SettingsTab:AddLeftGroupbox("Interface", "settings")

        InterfaceBox:AddLabel("Toggle Menu Keybind"):AddKeyPicker("Pluto_MenuKeybind", {
            Default = Library:GetKeyString(Library.ToggleKeybind),
            NoUI = true,
            Text = "Menu keybind",
        })
        Library.ToggleKeybind = Options.Pluto_MenuKeybind

        InterfaceBox:AddToggle("Pluto_FloatingOrb", {
            Text = "Floating Toggle Orb",
            Description = "Draggable edge-snapping circular toggle button (PC & Mobile).",
            Default = true,
            Callback = function(Val)
                Library:SetFloatingToggleVisible(Val)
            end,
        })

        InterfaceBox:AddToggle("Pluto_KeybindHud", {
            Text = "Keybinds HUD",
            Description = "Show floating active keybinds panel.",
            Default = false,
            Callback = function(Val)
                if Library.KeybindFrame then
                    Library.KeybindFrame.Visible = Val
                end
            end,
        })

        InterfaceBox:AddToggle("Pluto_Anonymous", {
            Text = "Anonymous Mode",
            Description = "Hide player avatar, display name, and UID.",
            Default = Library.AnonymousMode == true,
            Callback = function(Val)
                Window:SetAnonymous(Val)
            end,
        })

        InterfaceBox:AddDropdown("Pluto_PageStyle", {
            Text = "Page Strip Variant",
            Description = "Switch page strip between full cards, icons only, or text pills.",
            Values = {
                { Icon = "layout-grid", Value = "Default", Display = "Default Cards" },
                { Icon = "sparkles", Value = "IconOnly", Display = "Icon Only" },
                { Icon = "file-code", Value = "TextOnly", Display = "Text Only" },
            },
            Default = WindowInfo.PageStyle or "Default",
            Callback = function(Val)
                Window:SetPageStyle(Val)
            end,
        })

        InterfaceBox:AddDropdown("Pluto_DPIScale", {
            Text = "DPI Scale",
            Values = { "75%", "85%", "100%", "115%", "125%" },
            Default = "100%",
            Callback = function(Val)
                local Num = tonumber((tostring(Val):gsub("%%", ""))) or 100
                Library:SetDPIScale(Num / 100)
            end,
        })

        -- Nested Visuals sub-groupbox (boxless curved underline!)
        local VisualSub = InterfaceBox:AddGroupbox({ Name = "Visual Effects", Collapsed = false })
        VisualSub:AddToggle("Pluto_WindowBlur", {
            Text = "Window Blur (UIBlur)",
            Description = "Enable Roblox frosted glass blur.",
            Default = Library.BlurEnabled == true,
            Callback = function(Val)
                Library:SetBlur(Val)
            end,
        })
        VisualSub:AddSlider("Pluto_BlurIntensity", {
            Text = "Blur Intensity",
            Description = "Controls UIBlur strength, transparency & dual-pass depth.",
            Default = Library.BlurIntensity or 65,
            Min = 0,
            Max = 100,
            Rounding = 0,
            Suffix = "%",
            Callback = function(Val)
                Library:SetBlurIntensity(Val)
            end,
        })
        VisualSub:AddToggle("Pluto_AmbientGlow", {
            Text = "Ambient Glow",
            Description = "Soft accent glow around buttons and HUD elements.",
            Default = Library.GlowEnabled == true,
            Callback = function(Val)
                Library:SetGlow(Val)
            end,
        })
        VisualSub:AddToggle("Pluto_HoverOutline", {
            Text = "Card Hover Outline",
            Description = "Highlight module card borders on hover/active.",
            Default = Library.HoverOutline == true,
            Callback = function(Val)
                Library:SetHoverOutline(Val)
            end,
        })
        VisualSub:AddSlider("Pluto_CornerRadius", {
            Text = "Corner Radius",
            Default = Library.CornerRadius or 12,
            Min = 0,
            Max = 20,
            Rounding = 0,
            Suffix = "px",
            Callback = function(Val)
                Library:SetCornerRadius(Val)
            end,
        })

        InterfaceBox:AddDivider()
        InterfaceBox:AddHoldButton({
            Text = "Hold to Unload UI",
            HoldDuration = 1.2,
            Risky = true,
            Func = function()
                Library:Unload()
            end,
        })

        -- Right: Wire external ThemeManager / SaveManager OR provide built-in quick themes!
        if SettingsInfo.ThemeManager then
            SettingsInfo.ThemeManager:ApplyToTab(SettingsTab)
        else
            local BuiltInThemeBox = SettingsTab:AddRightGroupbox("Quick Themes", "palette")
            local QuickThemes = {
                ["Default"] = { BackgroundColor = "0d0e12", MainColor = "14151b", AccentColor = "89b1f8", OutlineColor = "222530", FontColor = "eef0f6" },
                ["Midnight"] = { BackgroundColor = "090d16", MainColor = "101522", AccentColor = "38bdf8", OutlineColor = "1e293b", FontColor = "f0f6fc" },
                ["Sakura"] = { BackgroundColor = "110d16", MainColor = "1a1420", AccentColor = "f472b6", OutlineColor = "31243b", FontColor = "fdf2f8" },
                ["Emerald"] = { BackgroundColor = "0b1210", MainColor = "111a17", AccentColor = "34d399", OutlineColor = "1f312b", FontColor = "ecfdf5" },
                ["Amethyst"] = { BackgroundColor = "0e0c18", MainColor = "161322", AccentColor = "a78bfa", OutlineColor = "2b2442", FontColor = "f5f3ff" },
                ["Crimson"] = { BackgroundColor = "120b0d", MainColor = "1c1215", AccentColor = "fb7185", OutlineColor = "362026", FontColor = "fff1f2" },
                ["Amber"] = { BackgroundColor = "120f0b", MainColor = "1b1712", AccentColor = "fbbf24", OutlineColor = "332b20", FontColor = "fffbeb" },
                ["Frost Light"] = { BackgroundColor = "f3f4f8", MainColor = "ffffff", AccentColor = "3b82f6", OutlineColor = "d1d5db", FontColor = "111827" },
            }
            BuiltInThemeBox:AddDropdown("Pluto_QuickTheme", {
                Text = "Theme Preset",
                Values = { "Default", "Midnight", "Sakura", "Emerald", "Amethyst", "Crimson", "Amber", "Frost Light" },
                Default = "Default",
                Callback = function(Name)
                    local Data = QuickThemes[Name]
                    if not Data then
                        return
                    end
                    for k, hex in Data do
                        Library.Scheme[k] = Color3.fromHex(hex)
                    end
                    Library:UpdateColorsUsingRegistry()
                end,
            })
        end

        if SettingsInfo.SaveManager then
            SettingsInfo.SaveManager:BuildConfigSection(SettingsTab)
        end

        return SettingsTab
    end

    -- Redesigned Circular Floating Toggle Orb (PC & Mobile — smooth drag + bouncy auto-stick to nearest screen edge!)
    local FloatingToggleBtn: TextButton? = nil
    local FloatingStatusDot: Frame? = nil

    if WindowInfo.ShowFloatingToggle ~= false and WindowInfo.ShowMobileButtons ~= false then
        local OrbSize = 48
        local EdgeMargin = 14

        local Orb = New("TextButton", {
            Name = "PlutoFloatingToggle",
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.14,
            Position = UDim2.new(0, EdgeMargin, 0.5, -OrbSize / 2),
            Size = UDim2.fromOffset(OrbSize, OrbSize),
            Text = "",
            ZIndex = 90,
            Parent = Floats,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Orb })
        local OrbStroke = New("UIStroke", { Color = "AccentColor", Transparency = 0.25, Thickness = 1.6, Parent = Orb })
        Library:AttachGlow(Orb, 0.72, 3)
        local OrbScale = Library:AttachDPIScale(Orb)

        -- Soft diagonal glass sheen gradient on the orb
        New("UIGradient", {
            Rotation = 135,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 214, 232)),
            }),
            Parent = Orb,
        })

        if Library.BlurEnabled then
            local e = Library:AttachUIBlur(Orb, true, "Heavy", 0.08, 0.22, true, false)
            e.FixedOpacity = true
        end

        -- Inner crisp emblem (custom Icon or glowing Pluto initial)
        local InnerBadge = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "AccentColor",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(28, 28),
            ZIndex = 91,
            Parent = Orb,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = InnerBadge })
        New("UIGradient", {
            Rotation = 135,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 206, 255)),
            }),
            Parent = InnerBadge,
        })

        if WindowInfo.Icon then
            Library:CreateIcon(WindowInfo.Icon, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(16, 16),
                ImageColor3 = Color3.fromRGB(13, 14, 18),
                ZIndex = 92,
                Parent = InnerBadge,
            })
        else
            New("TextLabel", {
                BackgroundTransparency = 1,
                FontFace = "FontBold",
                Size = UDim2.fromScale(1, 1),
                Text = string.sub(WindowInfo.Title or "P", 1, 1):upper(),
                TextColor3 = Color3.fromRGB(13, 14, 18),
                TextSize = 14,
                ZIndex = 92,
                Parent = InnerBadge,
            })
        end

        -- Tiny live status dot (glows AccentColor when window open, muted when hidden)
        local Dot = New("Frame", {
            AnchorPoint = Vector2.new(1, 1),
            BackgroundColor3 = "AccentColor",
            Position = UDim2.new(1, -2, 1, -2),
            Size = UDim2.fromOffset(10, 10),
            ZIndex = 93,
            Parent = Orb,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Dot })
        New("UIStroke", { Color = "BackgroundColor", Thickness = 2, Parent = Dot })

        FloatingToggleBtn = Orb
        FloatingStatusDot = Dot

        local DraggingOrb = false
        local DragMoved = false
        local DragInputObj: InputObject? = nil
        local StartInputPos: Vector2
        local StartOrbAbs: Vector2

        local function SnapOrbToNearestEdge()
            local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
            local CurAbs = Orb.AbsolutePosition
            local CenterX = CurAbs.X + OrbSize / 2
            local SnapLeft = CenterX < (View.X / 2)
            local TargetX = SnapLeft and EdgeMargin or math.max(EdgeMargin, View.X - OrbSize - EdgeMargin)
            local TargetY = math.clamp(CurAbs.Y, 44, math.max(44, View.Y - OrbSize - 18))

            TweenService:Create(Orb, Library.BounceEdgeTweenInfo, {
                Position = UDim2.fromOffset(TargetX, TargetY),
            }):Play()
        end

        Orb.MouseEnter:Connect(function()
            TweenService:Create(OrbScale, Library.BouncyTweenInfo, { Scale = Library.DPIScale * 1.09 }):Play()
            TweenService:Create(OrbStroke, Library.FastTweenInfo, { Transparency = 0 }):Play()
        end)
        Orb.MouseLeave:Connect(function()
            if not DraggingOrb then
                TweenService:Create(OrbScale, Library.BouncyTweenInfo, { Scale = Library.DPIScale }):Play()
                TweenService:Create(OrbStroke, Library.FastTweenInfo, { Transparency = 0.25 }):Play()
            end
        end)

        Orb.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                DraggingOrb = true
                DragMoved = false
                DragInputObj = Input
                StartInputPos = Input.Position
                StartOrbAbs = Orb.AbsolutePosition
                TweenService:Create(OrbScale, Library.BouncyTweenInfo, { Scale = Library.DPIScale * 1.12 }):Play()
            end
        end)

        Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
            if not DraggingOrb then
                return
            end
            local ValidMove = (Input.UserInputType == Enum.UserInputType.MouseMovement)
                or (Input.UserInputType == Enum.UserInputType.Touch and (DragInputObj == nil or Input == DragInputObj))
            if not ValidMove then
                return
            end
            local Delta = Input.Position - StartInputPos
            if Delta.Magnitude > 7 then
                DragMoved = true
            end
            if DragMoved then
                local View = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
                local NextX = math.clamp(StartOrbAbs.X + Delta.X, 4, math.max(4, View.X - OrbSize - 4))
                local NextY = math.clamp(StartOrbAbs.Y + Delta.Y, 24, math.max(24, View.Y - OrbSize - 4))
                TweenService:Create(Orb, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Position = UDim2.fromOffset(NextX, NextY),
                }):Play()
            end
        end))

        Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
            if DraggingOrb and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                if DragInputObj == nil or Input == DragInputObj or Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    DraggingOrb = false
                    DragInputObj = nil
                    if DragMoved then
                        TweenService:Create(OrbScale, Library.BouncyTweenInfo, { Scale = Library.DPIScale }):Play()
                        SnapOrbToNearestEdge()
                    else
                        -- Juicy spring squeeze tap feedback
                        OrbScale.Scale = Library.DPIScale * 0.88
                        TweenService:Create(OrbScale, Library.BouncyTweenInfo, { Scale = Library.DPIScale }):Play()
                        Library:Toggle()
                    end
                end
            end
        end))

        -- Sync status dot with window visibility
        local OrigToggle = Library.Toggle
        function Library:Toggle(State: boolean?)
            OrigToggle(self, State)
            if FloatingStatusDot and FloatingStatusDot.Parent then
                TweenService:Create(FloatingStatusDot, Library.FastTweenInfo, {
                    BackgroundColor3 = Library.Toggled and Library.Scheme.AccentColor or GetDimTextColor(),
                }):Play()
            end
        end
    end

    function Library:SetFloatingToggleVisible(Visible: boolean)
        if FloatingToggleBtn and FloatingToggleBtn.Parent then
            FloatingToggleBtn.Visible = Visible == true
        end
    end

    -- Optional Top-Slide Frosted Loading Card -> reveals main UI right after loading finishes
    if WindowInfo.Loading and WindowInfo.Loading.Enabled == true then
        local LoadCfg = table.clone(WindowInfo.Loading)
        LoadCfg.Title = LoadCfg.Title or WindowInfo.Title or "Pluto"
        if LoadCfg.Logo == nil and LoadCfg.Icon == nil and LoadCfg.Image == nil then
            LoadCfg.Icon = WindowInfo.Icon
        end
        LoadCfg.OnComplete = function()
            if WindowInfo.AutoShow ~= false then
                Library:Toggle(true)
            end
        end
        Window.Loading = Library:CreateLoading(LoadCfg)
    elseif WindowInfo.AutoShow ~= false then
        Library:Toggle(true)
    end

    return Window
end

--// Unload \\--
function Library:Unload()
    if Library.Unloaded then
        return
    end
    Library.Unloaded = true
    SetActivePopover(nil)

    for _, Callback in Library.UnloadSignals do
        Library:SafeCallback(Callback)
    end

    for _, Signal in Library.Signals do
        pcall(function()
            Signal:Disconnect()
        end)
    end
    table.clear(Library.Signals)

    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end

    local env = getgenv()
    if env.PlutoLibrary == Library then
        env.PlutoLibrary = nil
    end
end

--// Export Globals (Obsidian-compatible) \\--
do
    local env = getgenv()
    env.Toggles = Toggles
    env.Options = Options
    env.Modules = Modules
    env.PlutoLibrary = Library
end

return Library
