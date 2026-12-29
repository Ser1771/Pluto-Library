--!nocheck
--[[
    Pluto Library v2.0.0
    Cosmic-midnight modular Roblox UI library.
    Auto-bundled from src/ via build.py — edit modules in src/ and rebuild.
]]

local __MODULES: { [string]: () -> any } = {}
local __CACHE: { [string]: any } = {}

local function __require(Name: string): any
    local Cached = __CACHE[Name]
    if Cached ~= nil then
        return Cached
    end
    local Loader = __MODULES[Name]
    assert(Loader, "[Pluto] unknown module: " .. tostring(Name))
    local Result = Loader()
    __CACHE[Name] = Result
    return Result
end

__MODULES["core/Services"] = function()
    --[[
        core/Services
        Cloned service references and executor-environment shims.
        Every other module pulls services from here so cloneref is applied once.
    ]]

    local cloneref = (cloneref or clonereference or function(Instance)
        return Instance
    end)

    local function Service(Name: string): any
        return cloneref(game:GetService(Name))
    end

    local Services = {
        Players = Service("Players"),
        RunService = Service("RunService"),
        UserInputService = Service("UserInputService"),
        TweenService = Service("TweenService"),
        TextService = Service("TextService"),
        CoreGui = Service("CoreGui"),
        GuiService = Service("GuiService"),
        Lighting = Service("Lighting"),
        SoundService = Service("SoundService"),
        Teams = Service("Teams"),
        Stats = Service("Stats"),
        HttpService = Service("HttpService"),
        Workspace = Service("Workspace"),
    }

    Services.LocalPlayer = Services.Players.LocalPlayer or Services.Players.PlayerAdded:Wait()

    Services.gethui = gethui or function()
        return Services.CoreGui
    end
    Services.protectgui = protectgui or (syn and syn.protect_gui) or function() end
    Services.setclipboard = setclipboard or toclipboard
    Services.getclipboard = getclipboard
    Services.getgenv = getgenv or function()
        return shared
    end

    Services.IsStudio = Services.RunService:IsStudio()

    do
        local IsMobile = false
        if Services.IsStudio then
            IsMobile = Services.UserInputService.TouchEnabled and not Services.UserInputService.MouseEnabled
        else
            pcall(function()
                local Platform = Services.UserInputService:GetPlatform()
                IsMobile = Platform == Enum.Platform.Android or Platform == Enum.Platform.IOS
            end)
        end
        Services.IsMobile = IsMobile
    end

    return Services
end

__MODULES["core/Context"] = function()
    --[[
        core/Context
        The shared Library table. It only holds state; behaviour is attached by
        the modules that own it (theme, overlays, window, ...). Keeping state in a
        single place lets modules cooperate without circular requires.
    ]]

    local Services = __require("core/Services")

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
        LiquidGlass = true,
        _Rims = {},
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
end

__MODULES["core/Maid"] = function()
    --[[
        core/Maid
        Tracks connections, instances, callbacks and destroyable objects so a
        component can release everything it created with a single :Clean().
    ]]

    local Maid = {}
    Maid.__index = Maid

    function Maid.new()
        return setmetatable({ _Tasks = {} }, Maid)
    end

    function Maid:Give(Task: any): any
        table.insert(self._Tasks, Task)
        return Task
    end

    function Maid:Connect(Signal: RBXScriptSignal, Callback: (...any) -> ()): RBXScriptConnection
        return self:Give(Signal:Connect(Callback))
    end

    function Maid:Clean()
        local Tasks = self._Tasks
        for Index = #Tasks, 1, -1 do
            local Task = Tasks[Index]
            Tasks[Index] = nil

            local Kind = typeof(Task)
            if Kind == "RBXScriptConnection" then
                Task:Disconnect()
            elseif Kind == "Instance" then
                Task:Destroy()
            elseif Kind == "function" then
                task.spawn(Task)
            elseif Kind == "thread" then
                pcall(task.cancel, Task)
            elseif Kind == "table" and typeof(Task.Destroy) == "function" then
                Task:Destroy()
            end
        end
    end

    Maid.Destroy = Maid.Clean

    return Maid
end

__MODULES["core/Util"] = function()
    --[[
        core/Util
        Pure helpers: validation, math, text, search matching, colours.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")

    local TextService = Services.TextService

    local Util = {}

    --// Tables \\--
    function Util.Validate(Table: any, Template: { [any]: any }): { [any]: any }
        if typeof(Table) ~= "table" then
            Table = {}
        end

        for Key, Default in Template do
            if Table[Key] == nil then
                Table[Key] = if typeof(Default) == "table" then table.clone(Default) else Default
            end
        end

        return Table
    end

    function Util.TableSize(Table: { [any]: any }): number
        local Count = 0
        for _ in Table do
            Count += 1
        end
        return Count
    end

    function Util.IsArray(Table: { [any]: any }): boolean
        local Count = 0
        for Key in Table do
            Count += 1
            if typeof(Key) ~= "number" then
                return false
            end
        end
        return Count == #Table
    end

    --// Math \\--
    function Util.Round(Value: number, Decimals: number?): number
        local Places = Decimals or 0
        if Places <= 0 then
            return math.floor(Value + 0.5)
        end
        local Factor = 10 ^ Places
        return math.floor(Value * Factor + 0.5) / Factor
    end

    function Util.FormatNumber(Value: number, Decimals: number?): string
        local Places = Decimals or 0
        if Places <= 0 then
            return tostring(math.floor(Value + 0.5))
        end
        return string.format("%." .. Places .. "f", Value)
    end

    --// Text \\--
    function Util.Trim(Text: string): string
        return (string.gsub(Text, "^%s*(.-)%s*$", "%1"))
    end

    function Util.StripTags(Text: string): string
        return (string.gsub(Text, "<[^>]->", ""))
    end

    function Util.Lower(Text: any): string
        if typeof(Text) ~= "string" then
            return ""
        end
        return string.lower(Util.StripTags(Text))
    end

    -- Letter-spaced uppercase label, used for section titles ("L I Q U I D").
    local THIN_SPACE = utf8.char(0x2009)
    function Util.Spaced(Text: string): string
        local Upper = string.upper(Util.StripTags(Text))
        local Out = {}
        for _, Code in utf8.codes(Upper) do
            table.insert(Out, utf8.char(Code))
        end
        return table.concat(Out, THIN_SPACE)
    end

    local BoundsParams = Instance.new("GetTextBoundsParams")
    function Util.TextBounds(Text: string, Font: Font, Size: number, Width: number?): Vector2
        local Ok, Result = pcall(function()
            BoundsParams.Text = Text
            BoundsParams.Font = Font
            BoundsParams.Size = Size
            BoundsParams.Width = Width or 1e5
            BoundsParams.RichText = true
            return TextService:GetTextBoundsAsync(BoundsParams)
        end)
        if Ok and typeof(Result) == "Vector2" then
            return Result
        end
        return TextService:GetTextSize(Util.StripTags(Text), Size, Enum.Font.GothamMedium, Vector2.new(Width or 1e5, 1e5))
    end

    --// Search \\--
    -- Returns (matched, score). Every whitespace separated token must appear,
    -- either as a substring (strong) or as an ordered subsequence (weak).
    function Util.Fuzzy(Text: any, Query: string): (boolean, number)
        local Haystack = Util.Lower(Text)
        if Query == "" then
            return true, 0
        end
        if Haystack == "" then
            return false, 0
        end

        local Score = 0
        for Token in string.gmatch(string.lower(Query), "%S+") do
            local Start = string.find(Haystack, Token, 1, true)
            if Start then
                Score += 100 - math.min(Start, 60) + #Token
            else
                local Cursor = 1
                for Index = 1, #Token do
                    local Found = string.find(Haystack, string.sub(Token, Index, Index), Cursor, true)
                    if not Found then
                        return false, 0
                    end
                    Cursor = Found + 1
                end
                Score += 10
            end
        end

        return true, Score
    end

    --// Colours \\--
    function Util.Luminance(Color: Color3): number
        return Color.R * 0.299 + Color.G * 0.587 + Color.B * 0.114
    end

    function Util.Contrast(Color: Color3): Color3
        return if Util.Luminance(Color) > 0.6 then Color3.fromRGB(14, 14, 16) else Color3.new(1, 1, 1)
    end

    function Util.Shift(Color: Color3, Amount: number): Color3
        local H, S, V = Color:ToHSV()
        return Color3.fromHSV(H, S, math.clamp(V + Amount, 0, 1))
    end

    function Util.Lighten(Color: Color3, Amount: number?): Color3
        return Util.Shift(Color, Amount or 0.08)
    end

    function Util.Darken(Color: Color3, Amount: number?): Color3
        return Util.Shift(Color, -(Amount or 0.08))
    end

    --// Players / Teams \\--
    function Util.GetPlayers(ExcludeLocal: boolean?): { string }
        local List = {}
        for _, Player in Services.Players:GetPlayers() do
            if ExcludeLocal and Player == Services.LocalPlayer then
                continue
            end
            table.insert(List, Player.Name)
        end
        table.sort(List, function(A, B)
            return string.lower(A) < string.lower(B)
        end)
        return List
    end

    function Util.GetTeams(): { string }
        local List = {}
        for _, Team in Services.Teams:GetTeams() do
            table.insert(List, Team.Name)
        end
        table.sort(List)
        return List
    end

    --// Callbacks \\--
    function Util.SafeCall(Callback: any, ...: any): ...any
        if typeof(Callback) ~= "function" then
            return
        end

        local Result = table.pack(xpcall(Callback, function(Message)
            return debug.traceback(tostring(Message), 2)
        end, ...))

        if not Result[1] then
            local Message = tostring(Result[2])
            warn("[Lucent] callback error:\n" .. Message)
            if Library.NotifyOnError and Library.Notify then
                Library:Notify({ Title = "Callback error", Description = string.split(Message, "\n")[1], Time = 6, Icon = "triangle-alert" })
            end
            return
        end

        return table.unpack(Result, 2, Result.n)
    end

    -- Coalesces repeated calls into a single deferred run per frame.
    function Util.Debounce(Callback: () -> ()): () -> ()
        local Queued = false
        return function()
            if Queued then
                return
            end
            Queued = true
            task.defer(function()
                Queued = false
                Callback()
            end)
        end
    end

    --// Key names \\--
    local ShortKeys = {
        LeftShift = "LShift", RightShift = "RShift",
        LeftControl = "LCtrl", RightControl = "RCtrl",
        LeftAlt = "LAlt", RightAlt = "RAlt",
        Return = "Enter", Backspace = "Back",
        PageUp = "PgUp", PageDown = "PgDn",
        LeftBracket = "[", RightBracket = "]",
        Semicolon = ";", Quote = "'", Comma = ",", Period = ".", Slash = "/", BackSlash = "\\",
        Minus = "-", Equals = "=", Backquote = "`",
        One = "1", Two = "2", Three = "3", Four = "4", Five = "5",
        Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0",
    }

    function Util.KeyName(Key: any): string
        if typeof(Key) == "EnumItem" then
            Key = Key.Name
        end
        if typeof(Key) ~= "string" then
            return "None"
        end
        return ShortKeys[Key] or Key
    end

    return Util
end

__MODULES["core/Input"] = function()
    --[[
        core/Input
        Input classification and a unified hover/press/click tracker that works
        for mouse and touch alike.
    ]]

    local Services = __require("core/Services")

    local UserInputService = Services.UserInputService

    local Input = {}

    function Input.IsClick(InputObject: InputObject, IncludeRight: boolean?): boolean
        local Type = InputObject.UserInputType
        return Type == Enum.UserInputType.MouseButton1
            or Type == Enum.UserInputType.Touch
            or (IncludeRight == true and Type == Enum.UserInputType.MouseButton2)
    end

    function Input.IsMove(InputObject: InputObject): boolean
        local Type = InputObject.UserInputType
        return Type == Enum.UserInputType.MouseMovement or Type == Enum.UserInputType.Touch
    end

    function Input.MousePosition(): Vector2
        return UserInputService:GetMouseLocation() - Services.GuiService:GetGuiInset()
    end

    -- Screen-space point (ignoring the top inset) inside a GuiObject.
    function Input.IsOver(Gui: GuiObject, Point: Vector2): boolean
        local Position, Size = Gui.AbsolutePosition, Gui.AbsoluteSize
        return Point.X >= Position.X and Point.X <= Position.X + Size.X
            and Point.Y >= Position.Y and Point.Y <= Position.Y + Size.Y
    end

    function Input.IsVisible(Gui: Instance?): boolean
        local Current = Gui
        while Current and Current:IsA("GuiBase2d") do
            if Current:IsA("GuiObject") and not Current.Visible then
                return false
            end
            if Current:IsA("LayerCollector") then
                return (Current :: any).Enabled ~= false
            end
            Current = Current.Parent
        end
        return Current ~= nil
    end

    --[[
        Track(Gui, Handlers, Maid)
          Handlers.Hover(isHovering)
          Handlers.Press(isPressed)
          Handlers.Click()          -- left click / tap
          Handlers.RightClick()
    ]]
    function Input.Track(Gui: GuiObject, Handlers: { [string]: any }, Maid: any)
        local Hovering, Pressed = false, false

        local function SetHover(Value: boolean)
            if Hovering == Value then
                return
            end
            Hovering = Value
            if Handlers.Hover then
                Handlers.Hover(Value)
            end
        end

        local function SetPress(Value: boolean)
            if Pressed == Value then
                return
            end
            Pressed = Value
            if Handlers.Press then
                Handlers.Press(Value)
            end
        end

        Maid:Connect(Gui.MouseEnter, function()
            SetHover(true)
        end)
        Maid:Connect(Gui.MouseLeave, function()
            SetHover(false)
            SetPress(false)
        end)
        Maid:Connect(Gui.InputBegan, function(InputObject: InputObject)
            if Input.IsClick(InputObject) then
                SetPress(true)
            end
        end)
        Maid:Connect(Gui.InputEnded, function(InputObject: InputObject)
            if Input.IsClick(InputObject) then
                SetPress(false)
                if InputObject.UserInputType == Enum.UserInputType.Touch then
                    SetHover(false)
                end
            end
        end)

        if Gui:IsA("GuiButton") then
            if Handlers.Click then
                Maid:Connect((Gui :: GuiButton).Activated, function()
                    if os.clock() >= (Input.SuppressUntil or 0) then
                        Handlers.Click()
                    end
                end)
            end
            if Handlers.RightClick then
                Maid:Connect((Gui :: GuiButton).MouseButton2Click, function()
                    Handlers.RightClick()
                end)
            end
        end
    end

    return Input
end

__MODULES["theme/Theme"] = function()
    --[[
        theme/Theme
        Pluto Library v2.0 Cosmic Midnight (#0D0E12 / #14151B / #89B1F8) theme engine.
        Full ThemeManager.lua contract:
          - Library:SetTheme, SetScheme, SetFont, AddToRegistry, UpdateColorsUsingRegistry
          - Library:SetBlur, SetBlurStrength, SetBlurIntensity (native Roblox UIBlur)
          - Library:SetCornerRadius, SetTransparency, SetShadow, SetGlow, SetHoverOutline
    ]]

    local Library = __require("core/Context")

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
            -- Entries are removed by the Destroying hook. A temporarily unparented
            -- instance must stay registered or it keeps the old theme forever.
            for Property, Value in Properties do
                local Resolved = Theme.Resolve(Value)
                if Resolved ~= nil then
                    pcall(function()
                        local Inst: any = Instance
                        if Library.ThemeFade ~= false and Library.Animations.Enabled and typeof(Resolved) == "Color3" then
                            game:GetService("TweenService"):Create(Inst, TweenInfo.new(0.25), { [Property] = Resolved }):Play()
                        else
                            Inst[Property] = Resolved
                        end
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
        local WasEnabled = Library.BlurEnabled
        Library.BlurEnabled = Enabled == true
        if Strength ~= nil then Library.BlurStrength = Strength end
        if not HasNativeUIBlur then
            if Library.BlurEnabled then
                if not WasEnabled then
                    Library._PreBlurTransparency = Library.UITransparency
                end
                Library:SetTransparency(ComputeFallbackGlassAlpha())
            elseif WasEnabled then
                Library:SetTransparency(Library._PreBlurTransparency or 0)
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
end

__MODULES["anim/Animator"] = function()
    --[[
        anim/Animator
        Central tween presets and motion helpers. All animation goes through
        here so it can be globally disabled (Library.Animations.Enabled = false).
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")

    local TweenService = Services.TweenService
    local RunService = Services.RunService

    local Animator = {}

    Animator.Info = {
        Fast = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        Bounce = TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        Normal = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        Smooth = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        Spring = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        Slow = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        Linear = TweenInfo.new(0.2, Enum.EasingStyle.Linear),
    }

    -- Kept for scripts written against the original library.
    Library.TweenInfo = Animator.Info.Fast

    function Animator.Tween(Instance: Instance, Properties: { [string]: any }, Info: (TweenInfo | string)?): Tween?
        if not Library.Animations.Enabled then
            for Property, Value in Properties do
                (Instance :: any)[Property] = Value
            end
            return nil
        end

        local Resolved = if typeof(Info) == "TweenInfo" then Info else Animator.Info[Info or "Normal"] or Animator.Info.Normal
        local Tween = TweenService:Create(Instance, Resolved, Properties)
        Tween:Play()
        return Tween
    end

    -- Tween and yield until finished (or instantly when animations are off).
    function Animator.TweenWait(Instance: Instance, Properties: { [string]: any }, Info: (TweenInfo | string)?)
        local Tween = Animator.Tween(Instance, Properties, Info)
        if Tween then
            Tween.Completed:Wait()
        end
    end

    -- Damped springs (interruptible: retargeting keeps the current velocity).
    local Springs: { [Instance]: { [string]: any } } = {}
    local SpringConnection: RBXScriptConnection? = nil

    local function StepSprings(Delta: number)
        Delta = math.min(Delta, 1 / 20)
        local Steps = math.max(1, math.ceil(Delta / (1 / 240)))
        local Step = Delta / Steps
        for Object, Properties in Springs do
            for Property, State in Properties do
                for _ = 1, Steps do
                    local Force = (State.Target - State.Value) * State.Stiffness - State.Velocity * State.Friction
                    State.Velocity += Force * Step
                    State.Value += State.Velocity * Step
                end
                local Settled = math.abs(State.Target - State.Value) < State.Epsilon
                    and math.abs(State.Velocity) < State.Epsilon * 10
                if Settled then
                    State.Value = State.Target
                    Properties[Property] = nil
                end
                State.Apply(State.Value)
                if Settled and State.Done then
                    State.Done()
                end
            end
            if next(Properties) == nil or (Object :: any).Parent == nil then
                Springs[Object] = nil
            end
        end
        if next(Springs) == nil and SpringConnection then
            SpringConnection:Disconnect()
            SpringConnection = nil
        end
    end

    function Animator.Spring(Object: Instance, Key: string, From: number, Target: number, Stiffness: number, Damping: number, Epsilon: number, Apply: (number) -> (), Done: (() -> ())?)
        local Properties = Springs[Object]
        local State = Properties and Properties[Key]
        if not Library.Animations.Enabled then
            if Properties then
                Properties[Key] = nil
            end
            Apply(Target)
            if Done then
                Done()
            end
            return
        end
        if not Properties then
            Properties = {}
            Springs[Object] = Properties
        end
        if not State then
            State = { Value = From, Velocity = 0 }
            Properties[Key] = State
        end
        State.Target = Target
        State.Stiffness = Stiffness
        State.Friction = 2 * Damping * math.sqrt(Stiffness)
        State.Epsilon = Epsilon
        State.Apply = Apply
        State.Done = Done
        if not SpringConnection then
            SpringConnection = RunService.RenderStepped:Connect(StepSprings)
        end
    end

    -- Press feedback through a UIScale child.
    function Animator.PressScale(Gui: GuiObject): UIScale
        local Scale = Gui:FindFirstChild("PressScale") :: UIScale?
        if not Scale then
            local NewScale = Instance.new("UIScale")
            NewScale.Name = "PressScale"
            NewScale.Parent = Gui
            Scale = NewScale
        end
        return Scale :: UIScale
    end

    -- Material-style pressed corner, stepped by control height.
    local function PressedRadius(Height: number): number
        if Height <= 24 then
            return math.floor(Height * 0.25)
        elseif Height <= 32 then
            return 8
        elseif Height <= 48 then
            return 12
        elseif Height <= 64 then
            return 16
        end
        return 20
    end

    local RestCorners: { [UICorner]: UDim } = setmetatable({}, { __mode = "k" }) :: any

    -- Pills squish into a rounded rect while held, then return to their own radius.
    local function MorphCorner(Gui: GuiObject, Pressed: boolean, Height: number)
        local Corner = Gui:FindFirstChildOfClass("UICorner")
        if not Corner or Height <= 0 then
            return
        end
        local Rest = RestCorners[Corner]
        if not Rest then
            if not Pressed then
                return
            end
            Rest = Corner.CornerRadius
        end
        local RestPixels = math.min(Rest.Scale * Height + Rest.Offset, Height / 2)
        -- Only round-ended controls morph; cards and soft rects keep their shape.
        if RestPixels < Height / 2 - 1 then
            return
        end
        RestCorners[Corner] = Rest
        local Target = if Pressed then PressedRadius(Height) else RestPixels
        Animator.Spring(Corner, "Radius", Corner.CornerRadius.Scale * Height + Corner.CornerRadius.Offset, Target, 700, 0.8, 0.1, function(Value)
            Corner.CornerRadius = UDim.new(0, math.clamp(Value, 0, Height / 2))
        end, if Pressed then nil else function()
            Corner.CornerRadius = Rest :: UDim
            RestCorners[Corner] = nil
        end)
    end

    -- Small controls grow under the finger; wide rows compress so they never clip.
    function Animator.Press(Gui: GuiObject, Pressed: boolean, Amount: number?)
        local Scale = Animator.PressScale(Gui)
        local Factor = math.max(0.01, Scale.Scale * Library.DPIScale)
        local Width = Gui.AbsoluteSize.X / Factor
        local Height = Gui.AbsoluteSize.Y / Factor
        local Small = math.max(Width, Height) <= 64
        local Target = if not Pressed then 1 elseif Small then 1.1 else math.max(Amount or 0.97, 0.97)

        Animator.Spring(Scale, "Scale", Scale.Scale, Target, if Pressed then 600 else 320, if Pressed then 0.72 else 0.45, 0.001, function(Value)
            Scale.Scale = Value
        end)
        MorphCorner(Gui, Pressed, Height)
    end

    -- Continuous rotation, returns a stop function.
    function Animator.Spin(Gui: GuiObject, Period: number?): () -> ()
        local Speed = 360 / (Period or 1)
        local Connection = RunService.RenderStepped:Connect(function(Delta)
            Gui.Rotation = (Gui.Rotation + Speed * Delta) % 360
        end)
        return function()
            Connection:Disconnect()
        end
    end

    return Animator
end

__MODULES["render/Create"] = function()
    --[[
        render/Create
        Instance factory. String / function values on theme-able properties are
        bound to the scheme through the registry, everything else is assigned.
        Array entries in the property table are parented as children.
    ]]

    local Theme = __require("theme/Theme")

    local Create = {}

    local Bindable = {
        BackgroundColor3 = true,
        TextColor3 = true,
        ImageColor3 = true,
        Color = true,
        PlaceholderColor3 = true,
        ScrollBarImageColor3 = true,
        TextStrokeColor3 = true,
        FontFace = true,
        BackgroundTransparency = true,
        ImageTransparency = true,
        TextTransparency = true,
        Transparency = true,
    }

    local TextDefaults = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        FontFace = "Font",
        TextColor3 = "FontColor",
        TextSize = 13,
        RichText = true,
    }

    local Templates = {
        Frame = { BorderSizePixel = 0 },
        CanvasGroup = { BorderSizePixel = 0 },
        ImageLabel = { BackgroundTransparency = 1, BorderSizePixel = 0 },
        ImageButton = { BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false },
        TextLabel = TextDefaults,
        TextButton = table.clone(TextDefaults),
        TextBox = table.clone(TextDefaults),
        ScrollingFrame = {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 0,
            ScrollBarImageColor3 = "FontColor",
            ScrollBarImageTransparency = 1,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.Never,
        },
        UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
        UIGridLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
        UIStroke = { ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
    }
    Templates.TextButton.AutoButtonColor = false
    Templates.TextButton.Text = ""
    Templates.TextBox.ClearTextOnFocus = false
    Templates.TextBox.Text = ""
    Templates.TextBox.PlaceholderColor3 = function()
        local Color: Color3 = Theme.Get("FontColor")
        return Color:Lerp(Theme.Get("PanelColor"), 0.55)
    end

    function Create.Set(Instance: Instance, Property: string, Value: any)
        if Bindable[Property] and (typeof(Value) == "string" or typeof(Value) == "function") then
            Theme.Bind(Instance, Property, Value)
        else
            (Instance :: any)[Property] = Value
        end
    end

    function Create.New(ClassName: string, Properties: { [any]: any }?): any
        local Object = Instance.new(ClassName)
        local Props = Properties or {}

        local Template = Templates[ClassName]
        if Template then
            for Property, Value in Template do
                if Props[Property] == nil then
                    Create.Set(Object, Property, Value)
                end
            end
        end

        for Property, Value in Props do
            if typeof(Property) == "string" and Property ~= "Parent" then
                Create.Set(Object, Property, Value)
            end
        end

        for _, Child in ipairs(Props) do
            Child.Parent = Object
        end

        if Props.Parent then
            Object.Parent = Props.Parent
        end

        return Object
    end

    --// Decorators \\--
    function Create.Corner(Parent: Instance, Radius: number | string | nil): UICorner
        return Create.New("UICorner", {
            CornerRadius = if Radius == "full" then UDim.new(1, 0) else UDim.new(0, (Radius :: number?) or 8),
            Parent = Parent,
        })
    end

    -- Per-edge UICorner using Roblox's TopLeftRadius / TopRightRadius / BottomLeftRadius / BottomRightRadius API
    function Create.CornerEx(Parent: Instance, Radii: { TL: number?, TR: number?, BL: number?, BR: number?, Default: number? }): UICorner
        local Def = Radii.Default or 0
        local Corner = Create.New("UICorner", {
            CornerRadius = UDim.new(0, Def),
            Parent = Parent,
        })
        pcall(function()
            local C: any = Corner
            C.TopLeftRadius = UDim.new(0, if Radii.TL ~= nil then Radii.TL else Def)
            C.TopRightRadius = UDim.new(0, if Radii.TR ~= nil then Radii.TR else Def)
            C.BottomLeftRadius = UDim.new(0, if Radii.BL ~= nil then Radii.BL else Def)
            C.BottomRightRadius = UDim.new(0, if Radii.BR ~= nil then Radii.BR else Def)
        end)
        return Corner
    end

    -- Detect once whether native Roblox UIBlur (Beta) is available on this client
    local HasNativeUIBlur = pcall(function()
        local Test = Instance.new("UIBlur")
        Test:Destroy()
    end)
    Create.HasNativeUIBlur = HasNativeUIBlur

    -- Native Roblox UIBlur component attached directly to a GuiObject (with clean frosted transparency fallback)
    function Create.Blur(Parent: Instance, Options: { Enabled: boolean?, Strength: any?, Transparency: number?, Color: Color3?, FallbackTransparency: number? }?): Instance?
        local Opt = Options or {}
        if not HasNativeUIBlur then
            if Parent:IsA("GuiObject") and Opt.Enabled ~= false then
                if Opt.FallbackTransparency ~= nil then
                    Parent.BackgroundTransparency = Opt.FallbackTransparency
                end
            end
            return nil
        end
        local Ok, Blur = pcall(Instance.new, "UIBlur")
        if not Ok or not Blur then
            return nil
        end
        pcall(function()
            local B: any = Blur
            if Opt.Color then B.Color = Opt.Color end
            if Opt.Transparency ~= nil then B.Transparency = Opt.Transparency end
            if Opt.Strength ~= nil then
                if typeof(Opt.Strength) == "EnumItem" then
                    B.Strength = Opt.Strength
                elseif typeof(Opt.Strength) == "string" then
                    local Map = { Low = "Light", Light = "Light", Medium = "Medium", High = "Heavy", Heavy = "Heavy" }
                    local Wanted = Map[Opt.Strength] or Opt.Strength
                    local OkEnum, Item = pcall(function() return (Enum :: any).UIBlurStrength[Wanted] end)
                    if OkEnum and Item then B.Strength = Item end
                end
            end
            B.Enabled = Opt.Enabled == true
        end)
        Blur.Parent = Parent
        return Blur
    end

    function Create.Stroke(Parent: Instance, Color: any?, _Transparency: any?, Thickness: number?): UIStroke
        -- Borderless design: strokes stay hidden globally (transparency = 1) so surface contrast & depth shadows lead
        return Create.New("UIStroke", {
            Color = Color or "OutlineColor",
            Transparency = 1,
            Thickness = Thickness or 1,
            Parent = Parent,
        })
    end

    function Create.Padding(Parent: Instance, Top: number, Right: number?, Bottom: number?, Left: number?): UIPadding
        local R = Right or Top
        return Create.New("UIPadding", {
            PaddingTop = UDim.new(0, Top),
            PaddingRight = UDim.new(0, R),
            PaddingBottom = UDim.new(0, Bottom or Top),
            PaddingLeft = UDim.new(0, Left or R),
            Parent = Parent,
        })
    end

    function Create.List(Parent: Instance, Direction: Enum.FillDirection?, Padding: number?, Extra: { [string]: any }?): UIListLayout
        local Props = Extra or {}
        Props.FillDirection = Direction or Enum.FillDirection.Vertical
        Props.Padding = UDim.new(0, Padding or 0)
        Props.Parent = Parent
        return Create.New("UIListLayout", Props)
    end

    return Create
end

__MODULES["render/Icons"] = function()
    --[[
        render/Icons
        Resolves icon names (lucide via an online module), asset ids, rbxthumb and
        rbxasset urls into image data. Falls back to a text glyph when the icon
        module is unavailable so core chrome is never blank.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")

    local Icons = {
        Module = nil,
    }

    local Fallbacks = {
        ["check"] = "✓",
        ["x"] = "✕",
        ["chevron-down"] = "⌄",
        ["chevron-up"] = "⌃",
        ["chevron-left"] = "‹",
        ["chevron-right"] = "›",
        ["search"] = "⌕",
        ["plus"] = "+",
        ["minus"] = "–",
        ["ellipsis"] = "•••",
        ["house"] = "⌂",
        ["copy"] = "⧉",
        ["maximize-2"] = "□",
        ["minimize-2"] = "▫",
        ["square"] = "□",
    }

    local function LoadModule()
        local HttpGet = (game :: any).HttpGet
        if typeof(HttpGet) ~= "function" or typeof(loadstring) ~= "function" then
            return
        end

        local Sources = {
            { Url = "https://raw.githubusercontent.com/notpoiu/Molto/refs/heads/main/source.lua", Provider = "lucide" },
            { Url = "https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/refs/heads/main/source.lua" },
        }

        for _, Source in Sources do
            local Ok, Module = pcall(function()
                return (loadstring(game:HttpGet(Source.Url)) :: any)()
            end)
            if Ok and typeof(Module) == "table" and typeof(Module.GetAsset) == "function" then
                if Source.Provider and typeof(Module.SetProvider) == "function" then
                    pcall(Module.SetProvider, Source.Provider)
                end
                Icons.Module = Module
                return
            end
        end
    end

    -- Loaded synchronously (like the original) so icons resolve on first use.
    LoadModule()

    local function IsAsset(Name: string): boolean
        return string.match(Name, "^rbxassetid://") ~= nil
            or string.match(Name, "^rbxasset://") ~= nil
            or string.match(Name, "^rbxthumb://") ~= nil
            or string.match(Name, "^rbxhttp://") ~= nil
            or string.match(Name, "^https?://") ~= nil
    end

    -- Returns icon data { Url, ImageRectOffset, ImageRectSize, IsImage } or nil.
    function Icons.Get(Name: any): { [string]: any }?
        if Name == nil or Name == "" then
            return nil
        end
        if typeof(Name) == "table" and Name.Url then
            return Name
        end
        if typeof(Name) == "number" or tonumber(Name) then
            return { Url = "rbxassetid://" .. tostring(Name), ImageRectOffset = Vector2.zero, ImageRectSize = Vector2.zero, IsImage = true }
        end
        if typeof(Name) ~= "string" then
            return nil
        end
        if IsAsset(Name) then
            return { Url = Name, ImageRectOffset = Vector2.zero, ImageRectSize = Vector2.zero, IsImage = true }
        end

        local Module = Icons.Module
        if not Module then
            return nil
        end
        local Ok, Asset = pcall(Module.GetAsset, Name)
        if Ok and typeof(Asset) == "table" and Asset.Url then
            return {
                Url = Asset.Url,
                ImageRectOffset = Asset.ImageRectOffset or Vector2.zero,
                ImageRectSize = Asset.ImageRectSize or Vector2.zero,
                IsImage = false,
            }
        end
        return nil
    end

    -- True when the value refers to a picture (asset/thumbnail) rather than a glyph.
    function Icons.IsImage(Name: any): boolean
        local Data = Icons.Get(Name)
        return Data ~= nil and Data.IsImage == true
    end

    function Icons.Apply(Image: ImageLabel | ImageButton, Name: any)
        local Data = Icons.Get(Name)
        local Fallback = Image:FindFirstChild("Fallback") :: TextLabel?

        if Data then
            Image.Image = Data.Url
            Image.ImageRectOffset = Data.ImageRectOffset
            Image.ImageRectSize = Data.ImageRectSize
            if Fallback then
                Fallback.Visible = false
            end
            return
        end

        Image.Image = ""
        local Glyph = typeof(Name) == "string" and Fallbacks[Name] or nil
        if not Glyph then
            if Fallback then
                Fallback.Visible = false
            end
            return
        end

        if not Fallback then
            Fallback = Create.New("TextLabel", {
                Name = "Fallback",
                Size = UDim2.fromScale(1, 1),
                FontFace = "FontBold",
                TextScaled = true,
                TextColor3 = Image.ImageColor3,
                Parent = Image,
            })
            Image:GetPropertyChangedSignal("ImageColor3"):Connect(function()
                (Fallback :: TextLabel).TextColor3 = Image.ImageColor3
            end)
            Image:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
                (Fallback :: TextLabel).TextTransparency = Image.ImageTransparency
            end)
        end
        local Label = Fallback :: TextLabel
        Label.Text = Glyph
        Label.TextTransparency = Image.ImageTransparency
        Label.Visible = true
    end

    function Icons.Create(Name: any, Properties: { [any]: any }?): ImageLabel
        local Props = Properties or {}
        if Props.ImageColor3 == nil then
            Props.ImageColor3 = "FontColor"
        end
        local Image = Create.New("ImageLabel", Props)
        Icons.Apply(Image, Name)
        return Image
    end

    --// Library compatibility \\--
    function Library:SetIconModule(Module: any)
        Icons.Module = Module
    end

    function Library:GetIcon(Name: string)
        return Icons.Get(Name)
    end

    function Library:GetCustomIcon(Name: string)
        return Icons.Get(Name)
    end

    return Icons
end

__MODULES["render/Primitives"] = function()
    --[[
        render/Primitives
        Zen Library matte charcoal-noir cards, subtle hairline borders, crimson
        accent buttons and rounded icon controls.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Primitives = {}

    Primitives.Radius = {
        Window = 16,
        Panel = 12,
        Card = 10,
        Control = 8,
        Small = 6,
    }

    -- Specular glass edge: bright top-left, faint in the middle, soft bounce bottom-right.
    function Primitives.Rim(Parent: GuiObject, Strength: number?): UIStroke
        local Visible = math.clamp(1 - (Strength or 0.4), 0, 1)
        local Stroke = New("UIStroke", {
            Color = "WhiteColor",
            Transparency = if Library.LiquidGlass then Visible else 1,
            Thickness = 1,
            Parent = Parent,
        })
        New("UIGradient", {
            Rotation = 60,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.35, 0.85),
                NumberSequenceKeypoint.new(0.65, 0.92),
                NumberSequenceKeypoint.new(1, 0.45),
            }),
            Parent = Stroke,
        })
        Library._Rims[Stroke] = Visible
        Stroke.Destroying:Once(function()
            Library._Rims[Stroke] = nil
        end)
        return Stroke
    end

    function Library:SetLiquidGlass(Enabled: boolean)
        Library.LiquidGlass = Enabled == true
        for Stroke, Visible in Library._Rims do
            Stroke.Transparency = if Library.LiquidGlass then Visible else 1
        end
    end

    function Primitives.Sheen(_Parent: GuiObject, _Amount: number?): UIGradient?
        return nil
    end

    function Primitives.Bevel(Parent: GuiObject, Transparency: number?): Frame
        local Line = New("Frame", {
            Name = "TopBevel",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 0),
            Size = UDim2.new(0.92, 0, 0, 1),
            BackgroundColor3 = "WhiteColor",
            BackgroundTransparency = Transparency or 0.9,
            BorderSizePixel = 0,
            ZIndex = (Parent.ZIndex or 1) + 2,
            Parent = Parent,
        })
        New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.25, 0),
                NumberSequenceKeypoint.new(0.75, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = Line,
        })
        return Line
    end

    function Primitives.Glass(Properties: { [any]: any }, Radius: number?): Frame
        local Props = Properties
        if Props.BackgroundColor3 == nil then Props.BackgroundColor3 = "PanelColor" end
        if Props.BackgroundTransparency == nil then Props.BackgroundTransparency = "PanelTransparency" end
        local ClassName = Props.ClassName or "Frame"
        Props.ClassName = nil
        local Frame = New(ClassName, Props)
        Create.Corner(Frame, Radius or Primitives.Radius.Card)
        Primitives.Rim(Frame)
        Primitives.Bevel(Frame, 0.92)
        return Frame
    end

    -- Detect once whether native Roblox UIShadow is available on this client
    local HasNativeUIShadow = pcall(function()
        local Test = Instance.new("UIShadow")
        Test:Destroy()
    end)
    Primitives.HasNativeUIShadow = HasNativeUIShadow

    -- Native Roblox UIShadow (matches parent shape/UICorner cleanly) with dual-layer ImageLabel fallback
    function Primitives.Shadow(Parent: GuiObject, Spread: number?, Transparency: number?): Instance
        local Size = Spread or 36
        local BaseT = Transparency or 0.42
        Library._Shadows = Library._Shadows or {}

        if HasNativeUIShadow then
            local Ok, Shadow = pcall(Instance.new, "UIShadow")
            if Ok and Shadow then
                pcall(function()
                    local S: any = Shadow
                    S.Color = Color3.new(0, 0, 0)
                    S.BlurRadius = UDim.new(0, math.clamp(math.floor(Size * 0.48), 8, 32))
                    S.Spread = UDim2.fromOffset(2, 2)
                    S.Offset = UDim2.fromOffset(0, 4)
                    S.Transparency = math.clamp(BaseT, 0.15, 0.85)
                    S.Inset = false
                    S.ShowBehindParent = true
                    S.Enabled = Library.ShowShadow ~= false
                end)
                Shadow.Name = "PlutoShadow"
                Shadow.Parent = Parent
                table.insert(Library._Shadows, Shadow)
                return Shadow
            end
        end

        local Ambient = New("ImageLabel", {
            Name = "AmbientShadow",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 6),
            Size = UDim2.new(1, Size + 18, 1, Size + 18),
            Image = "rbxassetid://6015897843",
            ImageColor3 = Color3.new(0, 0, 0),
            ImageTransparency = math.clamp(BaseT + 0.16, 0, 0.92),
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = Rect.new(49, 49, 450, 450),
            Visible = Library.ShowShadow ~= false,
            ZIndex = 0,
            Parent = Parent,
        })
        table.insert(Library._Shadows, Ambient)

        local Contact = New("ImageLabel", {
            Name = "ContactShadow",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 2),
            Size = UDim2.new(1, math.max(18, math.floor(Size * 0.55)), 1, math.max(18, math.floor(Size * 0.55))),
            Image = "rbxassetid://6015897843",
            ImageColor3 = Color3.new(0, 0, 0),
            ImageTransparency = BaseT,
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = Rect.new(49, 49, 450, 450),
            Visible = Library.ShowShadow ~= false,
            ZIndex = 0,
            Parent = Parent,
        })
        table.insert(Library._Shadows, Contact)
        return Contact
    end

    function Primitives.IconButton(Options: { [string]: any })
        local Size = Options.Size or 28
        local Filled = Options.Filled ~= false
        local Cleanup = Maid.new()

        local Button = New("TextButton", {
            Name = Options.Name or "IconButton",
            AnchorPoint = Options.AnchorPoint or Vector2.zero,
            Position = Options.Position or UDim2.new(),
            Size = UDim2.fromOffset(Size, Size),
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = if Filled then 0 else 1,
            LayoutOrder = Options.LayoutOrder or 0,
            ZIndex = Options.ZIndex or 1,
            Parent = Options.Parent,
        })
        Create.Corner(Button, if Options.Round == false then Primitives.Radius.Control else "full")
        local Stroke = if Filled then Create.Stroke(Button) else nil

        local IconSize = Options.IconSize or math.floor(Size * 0.52)
        local Glyph = Icons.Create(Options.Icon, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(IconSize, IconSize),
            ImageColor3 = "MutedColor",
            ZIndex = (Options.ZIndex or 1) + 1,
            Parent = Button,
        })

        local Object = { Button = Button, Icon = Glyph, Stroke = Stroke, Active = false, Maid = Cleanup }

        local Hovered = false
        local function Paint()
            local Accent: Color3 = Theme.Get("AccentColor")
            local Panel: Color3 = Theme.Get("PanelColor")
            local Main: Color3 = Theme.Get("MainColor")
            if Object.Active then
                Animator.Tween(Button, { BackgroundColor3 = Theme.Get("AccentDim"), BackgroundTransparency = 0 }, "Fast")
                Animator.Tween(Glyph, { ImageColor3 = Accent, ImageTransparency = 0 }, "Fast")
                if Stroke then Animator.Tween(Stroke, { Color = Accent, Transparency = 0.35 }, "Fast") end
            elseif Filled then
                Animator.Tween(Button, { BackgroundColor3 = if Hovered then Main else Panel, BackgroundTransparency = 0 }, "Fast")
                Animator.Tween(Glyph, { ImageColor3 = if Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor"), ImageTransparency = 0 }, "Fast")
                if Stroke then Animator.Tween(Stroke, { Color = Theme.Get("OutlineColor"), Transparency = Theme.Get("StrokeTransparency") }, "Fast") end
            else
                Animator.Tween(Button, { BackgroundColor3 = Main, BackgroundTransparency = if Hovered then 0.25 else 1 }, "Fast")
                Animator.Tween(Glyph, { ImageColor3 = if Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor"), ImageTransparency = 0 }, "Fast")
            end
        end

        Input.Track(Button, {
            Hover = function(V) Hovered = V; Paint() end,
            Press = function(V) Animator.Press(Button, V, 0.9) end,
            Click = function() if Options.Callback then Util.SafeCall(Options.Callback, Object) end end,
        }, Cleanup)
        Cleanup:Give(Theme.OnUpdate(Paint))
        Paint()

        function Object:SetIcon(Name: any) Icons.Apply(Glyph, Name) end
        function Object:SetActive(Value: boolean) Object.Active = Value == true; Paint() end
        function Object:Destroy() Cleanup:Clean(); Button:Destroy() end
        return Object
    end

    function Primitives.PillButton(Options: { [string]: any })
        local Cleanup = Maid.new()
        local Height = Options.Height or 30

        local Button = New("TextButton", {
            AutomaticSize = if Options.Width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
            Size = UDim2.new(if Options.Width == "fill" then 1 else 0, if typeof(Options.Width) == "number" then Options.Width else 0, 0, Height),
            LayoutOrder = Options.LayoutOrder or 0,
            ZIndex = Options.ZIndex or 1,
            Parent = Options.Parent,
        })
        Create.Corner(Button, Primitives.Radius.Control)
        Create.Padding(Button, 0, 14, 0, 14)
        Create.List(Button, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center })
        local Stroke = Create.Stroke(Button)

        local Glyph = Icons.Create(Options.Icon, { Size = UDim2.fromOffset(14, 14), Visible = Options.Icon ~= nil, LayoutOrder = 0, ZIndex = Options.ZIndex or 1, Parent = Button })
        local Label = New("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Text = Options.Text or "Button", FontFace = "FontSemi", TextSize = 12, LayoutOrder = 1, ZIndex = Options.ZIndex or 1, Parent = Button })

        local Object = { Button = Button, Label = Label, Icon = Glyph, Variant = Options.Variant or "Secondary", Disabled = false, Maid = Cleanup }

        local Hovered = false
        local function Paint()
            local Variant = Object.Variant
            local Accent: Color3 = Theme.Get("AccentColor")
            local Fill: Color3 = Theme.Get("MainColor")
            local Text: Color3 = Theme.Get("FontColor")
            local StrokeT: number = Theme.Get("StrokeTransparency")
            local BgT = 0

            if Variant == "Primary" then
                Fill = Accent
                Text = Util.Contrast(Accent)
                StrokeT = 1
            elseif Variant == "Destructive" then
                Fill = Theme.Get("DestructiveColor")
                Text = Color3.new(1, 1, 1)
                StrokeT = 1
            elseif Variant == "Ghost" then
                BgT, StrokeT = 1, 1
            end

            if Hovered and not Object.Disabled then
                if Variant == "Ghost" then BgT = 0.35
                else Fill = Util.Lighten(Fill, 0.06) end
            end

            Animator.Tween(Button, { BackgroundColor3 = Fill, BackgroundTransparency = BgT }, "Fast")
            Animator.Tween(Stroke, { Transparency = StrokeT }, "Fast")
            Animator.Tween(Label, { TextColor3 = Text, TextTransparency = if Object.Disabled then 0.55 else 0 }, "Fast")
            Animator.Tween(Glyph, { ImageColor3 = Text, ImageTransparency = if Object.Disabled then 0.55 else 0 }, "Fast")
        end

        Input.Track(Button, {
            Hover = function(V) Hovered = V; Paint() end,
            Press = function(V) if not Object.Disabled then Animator.Press(Button, V) end end,
            Click = function() if not Object.Disabled and Options.Callback then Util.SafeCall(Options.Callback, Object) end end,
        }, Cleanup)
        Cleanup:Give(Theme.OnUpdate(Paint))
        Paint()

        function Object:SetText(Text: string) Label.Text = Text end
        function Object:SetVariant(Variant: string) Object.Variant = Variant; Paint() end
        function Object:SetDisabled(Disabled: boolean) Object.Disabled = Disabled; Button.Active = not Disabled; Paint() end
        function Object:Destroy() Cleanup:Clean(); Button:Destroy() end
        return Object
    end

    return Primitives
end

__MODULES["render/Screen"] = function()
    --[[
        render/Screen
        Creates and mounts the root ScreenGui and its ordered Z-layers:
          Windows   (1)   - main window(s)
          Floats    (10)  - popped-out boxes, keybind menu, draggable widgets
          Popups    (20)  - dropdown menus, color pickers, context menus, settings popovers
          Dialogs   (30)  - modal dialogs
          Notify    (40)  - toast notifications
          Tooltips  (50)  - hover tooltips
          Cursor    (100) - custom cursor
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Theme = __require("theme/Theme")

    local New = Create.New

    local Screen = {}

    function Screen.ParentUI(Gui: Instance, SkipHidden: boolean?)
        if not SkipHidden then
            pcall(Services.protectgui, Gui)
        end

        local Ok = pcall(function()
            Gui.Parent = if SkipHidden then Services.CoreGui else Services.gethui()
        end)

        if not Ok or not Gui.Parent then
            Gui.Parent = Services.LocalPlayer:WaitForChild("PlayerGui")
        end
    end

    function Screen.SetAlwaysOnTop(Gui: ScreenGui, Enabled: boolean)
        if not Gui then
            return
        end
        pcall(function()
            if sethiddenproperty then
                sethiddenproperty(Gui, "OnTopOfCoreBlur", Enabled)
            elseif setscriptable then
                setscriptable(Gui, "OnTopOfCoreBlur", true);
                (Gui :: any).OnTopOfCoreBlur = Enabled
                setscriptable(Gui, "OnTopOfCoreBlur", false)
            end
        end)
    end

    local function MakeLayer(Name: string, ZIndex: number, Parent: Instance): Frame
        return New("Frame", {
            Name = Name,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = ZIndex,
            Active = false,
            Parent = Parent,
        })
    end

    function Screen.Init()
        if Library.ScreenGui then
            return Library.ScreenGui
        end

        local Gui = New("ScreenGui", {
            Name = "PlutoLibrary",
            DisplayOrder = 998,
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        })
        Screen.ParentUI(Gui)

        -- Auto-prune destroyed instances from theme registry
        Gui.DescendantRemoving:Connect(function(Descendant)
            task.defer(function()
                if Descendant.Parent and Descendant:IsDescendantOf(Gui) then
                    return
                end
                Theme.Unbind(Descendant)
            end)
        end)

        local Modal = New("TextButton", {
            Name = "ModalBlocker",
            BackgroundTransparency = 1,
            Modal = false,
            Size = UDim2.fromOffset(0, 0),
            Text = "",
            ZIndex = -10,
            Parent = Gui,
        })

        local Layers = {
            Windows = MakeLayer("Windows", 1, Gui),
            Floats = MakeLayer("Floats", 10, Gui),
            Popups = MakeLayer("Popups", 20, Gui),
            Dialogs = MakeLayer("Dialogs", 30, Gui),
            Notify = MakeLayer("Notify", 40, Gui),
            Tooltips = MakeLayer("Tooltips", 50, Gui),
            Cursor = MakeLayer("Cursor", 100, Gui),
        }

        Library.ScreenGui = Gui
        Library.ModalElement = Modal
        Library.Layers = Layers
        Library.Floats = Layers.Floats
        Library.Overlay = Layers.Popups

        return Gui
    end

    function Screen.AddScale(Target: Instance, Offset: number?): UIScale
        local Scale = New("UIScale", {
            Scale = Library.DPIScale - (Offset or 0),
            Parent = Target,
        })
        table.insert(Library.Scales, { Instance = Scale, Offset = Offset or 0 })
        return Scale
    end

    function Screen.RemoveScale(Scale: UIScale)
        for Index = #Library.Scales, 1, -1 do
            if Library.Scales[Index].Instance == Scale then
                table.remove(Library.Scales, Index)
                break
            end
        end
    end

    function Library:SetDPIScale(Value: any)
        local Raw: number
        if typeof(Value) == "string" then
            local Cleaned = string.gsub(Value, "%%", "")
            Raw = tonumber(Cleaned) or 100
        else
            Raw = tonumber(Value) or 100
        end
        -- Accept both percentage (50..200) and direct scale factor (0.5..2.0)
        local Factor = math.clamp(if Raw <= 3 then Raw else (Raw / 100), 0.5, 2)
        Library.DPIScale = Factor
        for Index = #Library.Scales, 1, -1 do
            local Entry = Library.Scales[Index]
            if Entry.Instance and Entry.Instance.Parent then
                Entry.Instance.Scale = math.max(0.25, Factor - Entry.Offset)
            else
                table.remove(Library.Scales, Index)
            end
        end

        -- Reflow all Groupboxes & ModuleCards once Roblox applies the new UIScale
        local function ReflowAll()
            if Library.Unloaded then return end
            for _, Win in Library.Windows do
                if Win._Tabs then
                    for _, Tab in Win._Tabs do
                        if not Tab.Destroyed and Tab.Resize then Tab:Resize() end
                        if Tab.SubTabs then
                            for _, Sub in Tab.SubTabs do
                                if not Sub.Destroyed and Sub.Resize then Sub:Resize() end
                            end
                        end
                    end
                end
            end
        end
        task.defer(ReflowAll)
        task.delay(0.05, ReflowAll)
    end
    Screen.SetDPIScale = function(Value: any)
        Library:SetDPIScale(Value)
    end

    return Screen
end

__MODULES["overlay/Popup"] = function()
    --[[
        overlay/Popup
        Stack-aware floating popup manager for dropdowns, color pickers, keypicker
        mode menus and settings popovers. Handles viewport clamping, anchor
        tracking, nested popups, outside-click dismissal, and glass entrance.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local Popup = {}

    local Stack: { any } = {}
    local GlobalBound = false

    local function Top(): any?
        return Stack[#Stack]
    end

    function Popup.Current(): any?
        return Top()
    end

    function Popup.CloseAll(Until: any?, Predicate: ((any) -> boolean)?)
        while #Stack > 0 do
            local Menu = Stack[#Stack]
            if Menu == Until then
                break
            end
            if Predicate and not Predicate(Menu) then
                break
            end
            Menu:Close()
        end
    end

    local function BindGlobalClose()
        if GlobalBound then
            return
        end
        GlobalBound = true

        local Conn = UserInputService.InputBegan:Connect(function(InputObj: InputObject)
            if Library.Unloaded or #Stack == 0 then
                return
            end
            if not Input.IsClick(InputObj, true) then
                return
            end

            local Point = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
            Popup.CloseAll(nil, function(Menu)
                if Input.IsOver(Menu.Frame, Point) then
                    return false
                end
                if Menu.Anchor and Input.IsOver(Menu.Anchor, Point) then
                    return false
                end
                return true
            end)
        end)
        table.insert(Library.Signals, Conn)
    end

    --[[
        Popup.Create {
            Anchor: GuiObject,
            Size: UDim2 | () -> UDim2,
            Offset: Vector2 | () -> Vector2,
            Placement: "bottom" | "right" | "top" | "left",
            Scrollable: boolean?,
            AutoHeight: boolean?,
            Radius: number?,
            OnToggle: ((active: boolean) -> ())?,
        }
    ]]
    function Popup.Create(Options: { [string]: any })
        Screen.Init()
        BindGlobalClose()

        local Cleanup = Maid.new()
        local Anchor: GuiObject = Options.Anchor
        local Scrollable = Options.Scrollable == true
        local AutoHeight = Options.AutoHeight == true
        local Placement = Options.Placement or "bottom"
        local Radius = Options.Radius or Primitives.Radius.Card

        local Frame: GuiObject
        if Scrollable then
            Frame = New("ScrollingFrame", {
                Name = "PopupScroll",
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = 0.08,
                ClipsDescendants = true,
                Visible = false,
                AutomaticCanvasSize = Enum.AutomaticSize.None,
                AutomaticSize = if AutoHeight then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
                ScrollBarThickness = 0,
                ZIndex = 1,
                Parent = Library.Layers.Popups,
            })
        else
            Frame = New("Frame", {
                Name = "PopupFrame",
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = 0.08,
                ClipsDescendants = true,
                AutomaticSize = if AutoHeight then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
                Visible = false,
                ZIndex = 1,
                Parent = Library.Layers.Popups,
            })
        end

        Create.Corner(Frame, Radius)
        Primitives.Rim(Frame, 0.7)
        Primitives.Sheen(Frame, 0.12)
        local Scale = Screen.AddScale(Frame)

        local ListLayout = if Options.List then Create.List(Frame, Enum.FillDirection.Vertical, Options.Padding or 2) else nil

        local Menu = {
            Anchor = Anchor,
            Frame = Frame,
            Menu = Frame, -- alias for compatibility
            List = ListLayout,
            Active = false,
            Destroyed = false,
            Size = Options.Size or UDim2.fromOffset(180, 0),
            Offset = Options.Offset,
            Placement = Placement,
            OnToggle = Options.OnToggle,
            ParentPopup = nil,
            _TrackMaid = Maid.new(),
            Maid = Cleanup,
        }

        local function ResolveSize(): UDim2
            if typeof(Menu.Size) == "function" then
                return Menu.Size()
            end
            return Menu.Size
        end

        local function PositionFrame()
            if not Anchor or not Anchor.Parent then
                return
            end
            local ScaleFactor = Library.DPIScale
            local AnchorPos = Anchor.AbsolutePosition
            local AnchorSize = Anchor.AbsoluteSize
            local Inset = Services.GuiService:GetGuiInset()

            local Viewport = if Services.Workspace.CurrentCamera
                then Services.Workspace.CurrentCamera.ViewportSize
                else Vector2.new(1920, 1080)

            local Extra = if typeof(Menu.Offset) == "function"
                then Menu.Offset()
                elseif typeof(Menu.Offset) == "Vector2" then Menu.Offset
                else Vector2.zero

            local X, Y
            if Menu.Placement == "right" then
                X = AnchorPos.X + AnchorSize.X + 6 + Extra.X
                Y = AnchorPos.Y + Inset.Y + Extra.Y
            elseif Menu.Placement == "left" then
                X = AnchorPos.X - Frame.AbsoluteSize.X - 6 + Extra.X
                Y = AnchorPos.Y + Inset.Y + Extra.Y
            elseif Menu.Placement == "top" then
                X = AnchorPos.X + Extra.X
                Y = AnchorPos.Y + Inset.Y - Frame.AbsoluteSize.Y - 6 + Extra.Y
            else
                X = AnchorPos.X + Extra.X
                Y = AnchorPos.Y + Inset.Y + AnchorSize.Y + 6 + Extra.Y
            end

            local FrameW = math.max(Frame.AbsoluteSize.X, ResolveSize().X.Offset * ScaleFactor)
            local FrameH = math.max(Frame.AbsoluteSize.Y, ResolveSize().Y.Offset * ScaleFactor)
            local Margin = 8

            -- Flip vertically if overflowing bottom
            if Menu.Placement == "bottom" and Y + FrameH > Viewport.Y - Margin then
                local AboveY = AnchorPos.Y + Inset.Y - FrameH - 6
                if AboveY >= Margin then
                    Y = AboveY
                end
            end
            -- Flip horizontally if overflowing right
            if Menu.Placement == "right" and X + FrameW > Viewport.X - Margin then
                local LeftX = AnchorPos.X - FrameW - 6
                if LeftX >= Margin then
                    X = LeftX
                end
            end

            X = math.clamp(X, Margin, math.max(Margin, Viewport.X - FrameW - Margin))
            Y = math.clamp(Y, Margin, math.max(Margin, Viewport.Y - FrameH - Margin))

            Frame.Position = UDim2.fromOffset(math.floor(X), math.floor(Y))
        end

        function Menu:Reposition()
            PositionFrame()
        end

        function Menu:SetSize(NewSize: UDim2 | () -> UDim2)
            Menu.Size = NewSize
            local Target = ResolveSize()
            if AutoHeight then
                Frame.Size = UDim2.new(Target.X.Scale, Target.X.Offset, 0, 0)
            else
                Frame.Size = Target
            end
            if Menu.Active then
                PositionFrame()
            end
        end

        function Menu:Open()
            if Menu.Destroyed or Menu.Active then
                return
            end

            -- Find if anchor is inside an already open popup (nested)
            local NestedParent = nil
            for Index = #Stack, 1, -1 do
                local Existing = Stack[Index]
                if Anchor and Anchor:IsDescendantOf(Existing.Frame) then
                    NestedParent = Existing
                    break
                end
            end

            Popup.CloseAll(NestedParent)

            Menu.ParentPopup = NestedParent
            Menu.Active = true
            table.insert(Stack, Menu)

            Frame.ZIndex = if NestedParent then NestedParent.Frame.ZIndex + 5 else 1
            local Target = ResolveSize()
            Frame.Size = if AutoHeight then UDim2.new(Target.X.Scale, Target.X.Offset, 0, 0) else Target
            Frame.Visible = true
            PositionFrame()

            if Library.Animations.Enabled then
                local AnimScale = Scale.Scale
                Scale.Scale = AnimScale * 0.72
                Animator.Tween(Scale, { Scale = AnimScale }, "Spring")

                -- Items pop in one after another (first 10 only).
                local Order = 0
                for _, Child in Frame:GetChildren() do
                    if Child:IsA("GuiButton") and Child.Visible and Order < 10 then
                        Order += 1
                        local Pop = Instance.new("UIScale")
                        Pop.Scale = 0.6
                        Pop.Parent = Child
                        task.delay(Order * 0.025, function()
                            local Tween = Animator.Tween(Pop, { Scale = 1 }, "Spring")
                            if Tween then
                                Tween.Completed:Once(function() Pop:Destroy() end)
                            else
                                Pop:Destroy()
                            end
                        end)
                    end
                end
            end

            Menu._TrackMaid:Clean()
            if Anchor then
                Menu._TrackMaid:Connect(Anchor:GetPropertyChangedSignal("AbsolutePosition"), PositionFrame)
                Menu._TrackMaid:Connect(Anchor:GetPropertyChangedSignal("AbsoluteSize"), PositionFrame)
                Menu._TrackMaid:Connect(Anchor.AncestryChanged, function()
                    if not Anchor:IsDescendantOf(game) then
                        Menu:Close()
                    end
                end)
            end

            if Menu.OnToggle then
                Util.SafeCall(Menu.OnToggle, true)
            end
        end

        function Menu:Close()
            if not Menu.Active then
                return
            end

            -- Close any children opened on top of us first
            local Idx = table.find(Stack, Menu)
            if Idx then
                while #Stack > Idx do
                    Stack[#Stack]:Close()
                end
                table.remove(Stack, Idx)
            end

            Menu.Active = false
            Menu.ParentPopup = nil
            Menu._TrackMaid:Clean()
            Frame.Visible = false

            if Menu.OnToggle then
                Util.SafeCall(Menu.OnToggle, false)
            end
        end

        function Menu:Toggle()
            if Menu.Active then
                Menu:Close()
            else
                Menu:Open()
            end
        end

        function Menu:Destroy()
            if Menu.Destroyed then
                return
            end
            Menu.Destroyed = true
            Menu:Close()
            Menu._TrackMaid:Clean()
            Cleanup:Clean()
            Screen.RemoveScale(Scale)
            Frame:Destroy()
        end

        return Menu
    end

    return Popup
end

__MODULES["overlay/Tooltip"] = function()
    --[[
        overlay/Tooltip
        Shared frosted-glass hover tooltip with viewport clamping and smooth fade.
        Supports separate text for normal and disabled states.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Theme = __require("theme/Theme")
    local Maid = __require("core/Maid")

    local New = Create.New
    local RunService = Services.RunService

    local Tooltip = {}

    local Bubble: Frame?
    local Label: TextLabel?
    local ActiveTarget: GuiObject?
    local RenderConn: RBXScriptConnection?

    local function EnsureBubble()
        if Bubble then
            return
        end
        Screen.Init()

        Bubble = Primitives.Glass({
            Name = "Tooltip",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.08,
            Size = UDim2.fromOffset(0, 0),
            Visible = false,
            ZIndex = 2,
            Parent = Library.Layers.Tooltips,
        }, Primitives.Radius.Small)

        Screen.AddScale(Bubble :: Frame)
        Create.Padding(Bubble :: Frame, 5, 9, 5, 9)

        Label = New("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = "",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = 3,
            Parent = Bubble,
        })
    end

    local function PositionAtMouse()
        if not Bubble or not Bubble.Visible then
            return
        end
        local MousePos = Services.UserInputService:GetMouseLocation()
        local Viewport = if Services.Workspace.CurrentCamera
            then Services.Workspace.CurrentCamera.ViewportSize
            else Vector2.new(1920, 1080)

        local OffsetX = if Library.ShowCustomCursor then 12 else 16
        local OffsetY = if Library.ShowCustomCursor then 12 else 14
        local Size = Bubble.AbsoluteSize

        local X = MousePos.X + OffsetX
        local Y = MousePos.Y + OffsetY
        if X + Size.X > Viewport.X - 8 then
            X = MousePos.X - Size.X - 10
        end
        if Y + Size.Y > Viewport.Y - 8 then
            Y = MousePos.Y - Size.Y - 10
        end

        Bubble.Position = UDim2.fromOffset(math.max(6, math.floor(X)), math.max(6, math.floor(Y)))
    end

    function Tooltip.Hide()
        ActiveTarget = nil
        if RenderConn then
            RenderConn:Disconnect()
            RenderConn = nil
        end
        if Bubble then
            Bubble.Visible = false
        end
    end

    function Tooltip.Show(Target: GuiObject, Text: string)
        EnsureBubble()
        if not Bubble or not Label then
            return
        end

        ActiveTarget = Target
        Label.Text = Text

        local Font: Font = Theme.Get("Font")
        local Bounds = Util.TextBounds(Text, Font, 12, 260)
        Bubble.Size = UDim2.fromOffset(math.ceil(Bounds.X) + 18, math.ceil(Bounds.Y) + 10)
        Bubble.Visible = true
        PositionAtMouse()

        if Library.Animations.Enabled then
            Label.TextTransparency = 0.6
            Animator.Tween(Label, { TextTransparency = 0 }, "Fast")
        end

        if RenderConn then
            RenderConn:Disconnect()
        end
        RenderConn = RunService.RenderStepped:Connect(function()
            if Library.Unloaded or not Target.Parent or not Input.IsVisible(Target) or not Input.IsOver(Target, Input.MousePosition()) then
                Tooltip.Hide()
                return
            end
            PositionAtMouse()
        end)
    end

    function Tooltip.Attach(Target: GuiObject, Text: string?, DisabledText: string?)
        local Cleanup = Maid.new()
        local Handle = {
            Text = Text,
            DisabledText = DisabledText,
            Disabled = false,
            Destroyed = false,
        }

        local function Resolve(): string?
            local Str = if Handle.Disabled then Handle.DisabledText else Handle.Text
            if typeof(Str) == "string" and Str ~= "" then
                return Str
            end
            return nil
        end

        Cleanup:Connect(Target.MouseEnter, function()
            if Handle.Destroyed or Library.ActiveDialog then
                return
            end
            local Str = Resolve()
            if Str then
                Tooltip.Show(Target, Str)
            end
        end)

        Cleanup:Connect(Target.MouseLeave, function()
            if ActiveTarget == Target then
                Tooltip.Hide()
            end
        end)

        function Handle:SetText(NewText: string?, NewDisabled: string?)
            Handle.Text = NewText
            if NewDisabled ~= nil then
                Handle.DisabledText = NewDisabled
            end
            if ActiveTarget == Target then
                local Str = Resolve()
                if Str then
                    Tooltip.Show(Target, Str)
                else
                    Tooltip.Hide()
                end
            end
        end

        function Handle:Destroy()
            if Handle.Destroyed then
                return
            end
            Handle.Destroyed = true
            if ActiveTarget == Target then
                Tooltip.Hide()
            end
            Cleanup:Clean()
        end

        return Handle
    end

    function Library:AddTooltip(InfoStr: string?, DisabledInfoStr: string?, HoverInstance: GuiObject)
        return Tooltip.Attach(HoverInstance, InfoStr, DisabledInfoStr)
    end

    return Tooltip
end

__MODULES["overlay/Cursor"] = function()
    --[[
        overlay/Cursor
        Optional custom crosshair / icon cursor while the window is open on desktop.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Screen = __require("render/Screen")

    local New = Create.New
    local RunService = Services.RunService
    local UserInputService = Services.UserInputService

    local Cursor = {}

    local Root: Frame?
    local Cross: Frame?
    local InnerLines: { Frame } = {}
    local CustomImage: ImageLabel?
    local BindingName = "LucentCursor_" .. tostring(math.random(10000, 99999))
    local Active = false
    local SavedMouseIcon = true

    local function Ensure()
        if Root then
            return
        end
        Screen.Init()

        Root = New("Frame", {
            Name = "Cursor",
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(1, 1),
            Visible = false,
            ZIndex = 10,
            Parent = Library.Layers.Cursor,
        })

        Cross = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            Parent = Root,
        })

        -- Horizontal & vertical outer + inner strokes
        New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "DarkColor",
            BackgroundTransparency = 0.25,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, 0, 0, 3),
            ZIndex = 1,
            Parent = Cross,
        })
        table.insert(InnerLines, New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "WhiteColor",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, -2, 0, 1),
            ZIndex = 2,
            Parent = Cross,
        }))

        New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "DarkColor",
            BackgroundTransparency = 0.25,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(0, 3, 1, 0),
            ZIndex = 1,
            Parent = Cross,
        })
        table.insert(InnerLines, New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "WhiteColor",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(0, 1, 1, -2),
            ZIndex = 2,
            Parent = Cross,
        }))

        CustomImage = Icons.Create(nil, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(20, 20),
            ImageColor3 = Color3.new(1, 1, 1),
            Visible = false,
            ZIndex = 3,
            Parent = Root,
        })
    end

    function Cursor.SetEnabled(Enabled: boolean)
        if Library.IsMobile then
            return
        end
        Ensure()

        if Enabled and not Active then
            Active = true
            SavedMouseIcon = UserInputService.MouseIconEnabled
            pcall(RunService.UnbindFromRenderStep, RunService, BindingName)
            RunService:BindToRenderStep(BindingName, Enum.RenderPriority.Last.Value, function()
                if Library.Unloaded or not Active then
                    Cursor.SetEnabled(false)
                    return
                end
                local Show = Library.ShowCustomCursor == true
                UserInputService.MouseIconEnabled = not Show
                if Root then
                    local Pos = UserInputService:GetMouseLocation()
                    Root.Position = UDim2.fromOffset(Pos.X, Pos.Y)
                    Root.Visible = Show
                end
            end)
        elseif not Enabled and Active then
            Active = false
            pcall(RunService.UnbindFromRenderStep, RunService, BindingName)
            UserInputService.MouseIconEnabled = SavedMouseIcon
            if Root then
                Root.Visible = false
            end
        end
    end

    --// Public Cursor API \\--
    Library.Cursor = {}

    function Library.Cursor:ChangeCrossColor(Color: Color3)
        Ensure()
        for _, Line in InnerLines do
            Line.BackgroundColor3 = Color
        end
    end

    function Library.Cursor:ResetCross()
        Ensure()
        for _, Line in InnerLines do
            Create.Set(Line, "BackgroundColor3", "WhiteColor")
        end
    end

    function Library.Cursor:ChangeIcon(Icon: any)
        Ensure()
        if not Icon or Icon == "" then
            self:ResetIcon()
            return
        end
        if Cross and CustomImage then
            Cross.Visible = false
            Icons.Apply(CustomImage, Icon)
            CustomImage.Visible = true
        end
    end

    function Library.Cursor:ChangeIconColor(Color: Color3)
        Ensure()
        if CustomImage then
            CustomImage.ImageColor3 = Color
        end
    end

    function Library.Cursor:ChangeIconSize(Size: UDim2)
        Ensure()
        if CustomImage then
            CustomImage.Size = Size
        end
    end

    function Library.Cursor:ResetIcon()
        Ensure()
        if Cross and CustomImage then
            Cross.Visible = true
            CustomImage.Visible = false
            CustomImage.Size = UDim2.fromOffset(20, 20)
            CustomImage.ImageColor3 = Color3.new(1, 1, 1)
        end
    end

    function Library.Cursor:ResetCursor()
        self:ResetCross()
        self:ResetIcon()
    end

    return Cursor
end

__MODULES["overlay/Notify"] = function()
    --[[
        overlay/Notify
        Frosted-glass toast notifications modeled on the floating mini-cards in the
        visual reference. Supports all 4 screen corners, timed countdown bar, step
        progress, instance-bound lifetimes, persistent toasts, close buttons, icons
        and sound cues.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New
    local SoundService = Services.SoundService

    local Notify = {}

    local Area: Frame?
    local Order: { any } = {}

    local function ParseSide(): (boolean, boolean)
        local Side = string.lower(tostring(Library.NotifySide or "Right"))
        return string.find(Side, "left") ~= nil, string.find(Side, "bottom") ~= nil
    end

    local function EnsureArea()
        if Area then
            return
        end
        Screen.Init()

        local IsLeft, IsBottom = ParseSide()
        Area = New("Frame", {
            Name = "Notifications",
            AnchorPoint = Vector2.new(if IsLeft then 0 else 1, if IsBottom then 1 else 0),
            BackgroundTransparency = 1,
            Position = UDim2.new(if IsLeft then 0 else 1, if IsLeft then 14 else -14, if IsBottom then 1 else 0, if IsBottom then -14 else 14),
            Size = UDim2.new(0, 320, 1, -28),
            ZIndex = 1,
            Parent = Library.Layers.Notify,
        })
        Screen.AddScale(Area :: Frame)
    end

    local function Reflow(Snap: boolean?)
        local IsLeft, IsBottom = ParseSide()
        local XScale = if IsLeft then 0 else 1
        local YScale = if IsBottom then 1 else 0
        local Sign = if IsBottom then -1 else 1
        local OffsetY = 0

        for _, Toast in Order do
            local Wrapper: Frame = Toast._Wrapper
            if not Wrapper or not Wrapper.Parent then
                continue
            end
            local Target = UDim2.new(XScale, 0, YScale, OffsetY * Sign)
            if Snap or not Toast._Positioned then
                Wrapper.Position = Target
                Toast._Positioned = true
            else
                Animator.Tween(Wrapper, { Position = Target }, "Normal")
            end
            local Height = Wrapper.AbsoluteSize.Y / Library.DPIScale
            OffsetY += math.max(Height, 44) + 10
        end
    end

    function Library:SetNotifySide(Side: string)
        Library.NotifySide = Side
        EnsureArea()
        if not Area then
            return
        end

        local IsLeft, IsBottom = ParseSide()
        local Anchor = Vector2.new(if IsLeft then 0 else 1, if IsBottom then 1 else 0)
        Area.AnchorPoint = Anchor
        Area.Position = UDim2.new(Anchor.X, if IsLeft then 14 else -14, Anchor.Y, if IsBottom then -14 else 14)

        for _, Toast in Order do
            if Toast._Wrapper and Toast._Wrapper.Parent then
                Toast._Wrapper.AnchorPoint = Anchor
            end
        end
        Reflow(true)
    end

    function Library:Notify(...: any)
        EnsureArea()

        local First = select(1, ...)
        local Info: { [string]: any }
        if typeof(First) == "table" then
            Info = {
                Title = if First.Title ~= nil then tostring(First.Title) else nil,
                TitleColor = First.TitleColor,
                Description = if First.Description ~= nil then tostring(First.Description) else nil,
                DescriptionColor = First.DescriptionColor,
                Time = First.Time or First.Duration or 5,
                SoundId = First.SoundId,
                Volume = tonumber(First.Volume) or 1,
                Steps = First.Steps,
                Persist = First.Persist == true,
                Callback = if typeof(First.Callback) == "function" then First.Callback else nil,
                Closable = First.Closable == true,
                Icon = First.Icon,
                BigIcon = First.BigIcon,
                IconColor = First.IconColor,
            }
        else
            Info = {
                Description = tostring(First),
                Time = select(2, ...) or 5,
                SoundId = select(3, ...),
                Volume = tonumber(select(4, ...)) or 1,
            }
        end

        local Cleanup = Maid.new()
        local IsLeft, IsBottom = ParseSide()
        local Anchor = Vector2.new(if IsLeft then 0 else 1, if IsBottom then 1 else 0)

        local Wrapper = New("Frame", {
            Name = "ToastSlot",
            AnchorPoint = Anchor,
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(300, 0),
            Parent = Area,
        })

        local Card = Primitives.Glass({
            Name = "ToastCard",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.08,
            Position = UDim2.new(if IsLeft then -1 else 1, if IsLeft then -20 else 20, 0, 0),
            Size = UDim2.new(1, 0, 0, 0),
            ClipsDescendants = true,
            ZIndex = 2,
            Parent = Wrapper,
        }, Primitives.Radius.Card)

        local Body = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            ZIndex = 3,
            Parent = Card,
        })
        Create.Padding(Body, 11, 13, 11, 13)
        Create.List(Body, Enum.FillDirection.Vertical, 8)

        local TopRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            ZIndex = 3,
            Parent = Body,
        })
        Create.List(TopRow, Enum.FillDirection.Horizontal, 10, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if Info.BigIcon then
            local Thumb = New("Frame", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 0.3,
                Size = UDim2.fromOffset(36, 36),
                ClipsDescendants = true,
                LayoutOrder = 0,
                ZIndex = 3,
                Parent = TopRow,
            })
            Create.Corner(Thumb, Primitives.Radius.Control)
            Icons.Create(Info.BigIcon, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = if Icons.IsImage(Info.BigIcon) then UDim2.fromScale(1, 1) else UDim2.fromOffset(20, 20),
                ImageColor3 = Info.IconColor or (if Icons.IsImage(Info.BigIcon) then Color3.new(1, 1, 1) else "AccentColor"),
                ScaleType = Enum.ScaleType.Crop,
                ZIndex = 4,
                Parent = Thumb,
            })
        end

        local TextCol = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, (if Info.BigIcon then -46 else 0) - (if Info.Closable then 24 else 0), 0, 0),
            LayoutOrder = 1,
            ZIndex = 3,
            Parent = TopRow,
        })
        Create.List(TextCol, Enum.FillDirection.Vertical, 3)

        local TitleLabel: TextLabel?
        if Info.Title then
            local TitleRow = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                ZIndex = 3,
                Parent = TextCol,
            })
            Create.List(TitleRow, Enum.FillDirection.Horizontal, 6, {
                VerticalAlignment = Enum.VerticalAlignment.Center,
            })

            if Info.Icon then
                Icons.Create(Info.Icon, {
                    Size = UDim2.fromOffset(14, 14),
                    ImageColor3 = Info.IconColor or "AccentColor",
                    ZIndex = 4,
                    Parent = TitleRow,
                })
            end

            TitleLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.new(1, if Info.Icon then -20 else 0, 0, 0),
                Text = Info.Title,
                FontFace = "FontBold",
                TextColor3 = Info.TitleColor or "FontColor",
                TextSize = 13,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 4,
                Parent = TitleRow,
            })
        end

        local DescLabel: TextLabel?
        if Info.Description then
            DescLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.new(1, 0, 0, 0),
                Text = Info.Description,
                FontFace = "FontRegular",
                TextColor3 = Info.DescriptionColor or "FontColor",
                TextTransparency = if Info.DescriptionColor then 0 else 0.25,
                TextSize = 12,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 4,
                Parent = TextCol,
            })
        end

        local ShowBar = (not Info.Persist and typeof(Info.Time) ~= "Instance") or typeof(Info.Steps) == "number"
        local BarTrack = New("Frame", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.35,
            Size = UDim2.new(1, 0, 0, 3),
            Visible = ShowBar,
            LayoutOrder = 2,
            ZIndex = 3,
            Parent = Body,
        })
        Create.Corner(BarTrack, "full")

        local BarFill = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromScale(if typeof(Info.Steps) == "number" then 0 else 1, 1),
            ZIndex = 4,
            Parent = BarTrack,
        })
        Create.Corner(BarFill, "full")

        local Toast = {
            _Wrapper = Wrapper,
            _Positioned = false,
            Holder = Card,
            Destroyed = false,
            Steps = Info.Steps,
            Maid = Cleanup,
        }

        if Info.Closable then
            local CloseBtn = Primitives.IconButton({
                Icon = "x",
                Size = 20,
                IconSize = 11,
                Filled = false,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -8, 0, 8),
                ZIndex = 5,
                Parent = Card,
                Callback = function()
                    Toast:Destroy("user")
                end,
            })
            Cleanup:Give(CloseBtn)
        end

        function Toast:Resize()
            Reflow(true)
        end

        function Toast:ChangeTitle(Text: string)
            if TitleLabel then
                TitleLabel.Text = tostring(Text)
                task.defer(Reflow, false)
            end
        end

        function Toast:ChangeDescription(Text: string)
            if DescLabel then
                DescLabel.Text = tostring(Text)
                task.defer(Reflow, false)
            end
        end

        function Toast:ChangeStep(Step: number)
            if typeof(Toast.Steps) == "number" and Toast.Steps > 0 then
                local Ratio = math.clamp((Step or 0) / Toast.Steps, 0, 1)
                Animator.Tween(BarFill, { Size = UDim2.fromScale(Ratio, 1) }, "Fast")
            end
        end

        function Toast:Destroy(Reason: string?)
            if Toast.Destroyed then
                return
            end
            Toast.Destroyed = true

            local Idx = table.find(Order, Toast)
            if Idx then
                table.remove(Order, Idx)
            end
            Library.Notifications[Wrapper] = nil

            if Info.Callback then
                Util.SafeCall(Info.Callback, Reason or "script")
            end

            Reflow(false)

            local Left = ParseSide()
            Animator.Tween(Card, { Position = UDim2.new(if Left then -1 else 1, if Left then -20 else 20, 0, 0) }, "Normal")
            task.delay(0.24, function()
                Cleanup:Clean()
                Wrapper:Destroy()
            end)
        end

        -- Optional sound cue
        if Info.SoundId then
            local SoundId = if typeof(Info.SoundId) == "number" then ("rbxassetid://" .. tostring(Info.SoundId)) else tostring(Info.SoundId)
            local Sound = New("Sound", {
                SoundId = SoundId,
                Volume = Info.Volume,
                PlayOnRemove = true,
                Parent = SoundService,
            })
            Sound:Destroy()
        end

        table.insert(Order, Toast)
        Library.Notifications[Wrapper] = Toast

        Cleanup:Connect(Wrapper:GetPropertyChangedSignal("AbsoluteSize"), function()
            Reflow(false)
        end)

        Reflow(true)
        Animator.Tween(Card, { Position = UDim2.fromOffset(0, 0) }, "Smooth")

        -- Lifetime handling
        if not Info.Persist then
            if typeof(Info.Time) == "Instance" then
                Cleanup:Connect((Info.Time :: Instance).Destroying, function()
                    Toast:Destroy("instance")
                end)
            elseif typeof(Info.Time) == "number" and Info.Time > 0 then
                if typeof(Info.Steps) ~= "number" then
                    Animator.Tween(BarFill, { Size = UDim2.fromScale(0, 1) }, TweenInfo.new(Info.Time, Enum.EasingStyle.Linear))
                end
                task.delay(Info.Time, function()
                    if not Toast.Destroyed then
                        Toast:Destroy("timer")
                    end
                end)
            end
        end

        return Toast
    end

    function Notify.ClearAll()
        for Index = #Order, 1, -1 do
            Order[Index]:Destroy("unload")
        end
    end

    return Notify
end

__MODULES["overlay/Dialog"] = function()
    --[[
        overlay/Dialog
        Modal frosted-glass dialog with dimmed backdrop, optional custom element
        body (via BaseContainer metatable), and action footer buttons with
        variants and optional countdown wait-timers.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Dialog = {}
    Dialog.ContainerMeta = nil -- assigned by containers/BaseContainer

    local DefaultDialog = {
        Title = "Dialog",
        Description = "",
        Icon = nil,
        TitleColor = nil,
        DescriptionColor = nil,
        AutoDismiss = true,
        OutsideClickDismiss = true,
        FooterButtons = {},
    }

    function Dialog.Create(Idx: any, Info: { [string]: any }?)
        Screen.Init()
        local Config = Util.Validate(Info, DefaultDialog)
        local Cleanup = Maid.new()

        local Backdrop = New("TextButton", {
            Name = "DialogBackdrop",
            BackgroundColor3 = "DarkColor",
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 1,
            Parent = Library.Layers.Dialogs,
        })
        Animator.Tween(Backdrop, { BackgroundTransparency = 0.45 }, "Normal")

        local Card = Primitives.Glass({
            Name = "DialogCard",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(400, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.06,
            ZIndex = 2,
            Parent = Backdrop,
        }, Primitives.Radius.Window)

        local CardScale = Screen.AddScale(Card)
        if Library.Animations.Enabled then
            local Base = CardScale.Scale
            CardScale.Scale = Base * 0.92
            Animator.Tween(CardScale, { Scale = Base }, "Spring")
        end

        local Inner = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 3,
            Parent = Card,
        })
        Create.Padding(Inner, 18, 20, 18, 20)
        Create.List(Inner, Enum.FillDirection.Vertical, 12)

        -- Header
        local Header = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 1,
            ZIndex = 3,
            Parent = Inner,
        })
        Create.List(Header, Enum.FillDirection.Vertical, 6)

        local TitleRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 3,
            Parent = Header,
        })
        Create.List(TitleRow, Enum.FillDirection.Horizontal, 8, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if Config.Icon then
            Icons.Create(Config.Icon, {
                Size = UDim2.fromOffset(18, 18),
                ImageColor3 = Config.TitleColor or "AccentColor",
                ZIndex = 4,
                Parent = TitleRow,
            })
        end

        local TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, if Config.Icon then -26 else 0, 0, 0),
            Text = Config.Title,
            FontFace = "FontBold",
            TextColor3 = Config.TitleColor or "FontColor",
            TextSize = 16,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = TitleRow,
        })

        local DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Description or "",
            FontFace = "FontRegular",
            TextColor3 = Config.DescriptionColor or "FontColor",
            TextTransparency = if Config.DescriptionColor then 0 else 0.25,
            TextSize = 13,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = Config.Description ~= nil and Config.Description ~= "",
            ZIndex = 4,
            Parent = Header,
        })

        -- Body for child elements
        local Body = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = false,
            LayoutOrder = 2,
            ZIndex = 3,
            Parent = Inner,
        })
        Create.List(Body, Enum.FillDirection.Vertical, 8)

        local Divider = New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.55,
            Size = UDim2.new(1, 0, 0, 1),
            Visible = false,
            LayoutOrder = 3,
            ZIndex = 3,
            Parent = Inner,
        })

        local Footer = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = false,
            LayoutOrder = 4,
            ZIndex = 3,
            Parent = Inner,
        })
        Create.List(Footer, Enum.FillDirection.Horizontal, 8, {
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Wraps = true,
        })

        local FooterMap: { [any]: any } = {}

        local Handle = {
            Idx = Idx,
            Destroyed = false,
            Elements = {},
            DependencyBoxes = {},
            Container = Body,
            Holder = Card,
            OutsideClickDismiss = Config.OutsideClickDismiss,
            Maid = Cleanup,
        }

        function Handle:Resize()
            Body.Visible = #Handle.Elements > 0
            local HasButtons = next(FooterMap) ~= nil
            Footer.Visible = HasButtons
            Divider.Visible = HasButtons
        end

        function Handle:SetTitle(Text: string)
            TitleLabel.Text = tostring(Text)
        end

        function Handle:SetDescription(Text: string)
            DescLabel.Text = tostring(Text)
            DescLabel.Visible = Text ~= ""
        end

        function Handle:RemoveFooterButton(ButtonIdx: any)
            local Existing = FooterMap[ButtonIdx]
            if Existing then
                Existing:Destroy()
                FooterMap[ButtonIdx] = nil
                Handle:Resize()
            end
        end

        function Handle:SetButtonDisabled(ButtonIdx: any, Disabled: boolean)
            local Existing = FooterMap[ButtonIdx]
            if Existing then
                Existing:SetDisabled(Disabled)
            end
        end

        function Handle:SetButtonOrder(ButtonIdx: any, Order: number)
            local Existing = FooterMap[ButtonIdx]
            if Existing and Existing.Button then
                Existing.Button.LayoutOrder = Order
            end
        end

        function Handle:AddFooterButton(ButtonIdx: any, ButtonInfo: { [string]: any })
            Handle:RemoveFooterButton(ButtonIdx)
            local WaitTime = tonumber(ButtonInfo.WaitTime) or 0

            local Btn = Primitives.PillButton({
                Text = ButtonInfo.Title or tostring(ButtonIdx),
                Icon = ButtonInfo.Icon,
                Variant = ButtonInfo.Variant or "Primary",
                Height = 30,
                LayoutOrder = ButtonInfo.Order or 0,
                ZIndex = 4,
                Parent = Footer,
                Callback = function()
                    if ButtonInfo.Callback then
                        Util.SafeCall(ButtonInfo.Callback, Handle)
                    end
                    if Config.AutoDismiss then
                        Handle:Dismiss()
                    end
                end,
            })

            if WaitTime > 0 then
                Btn:SetDisabled(true)
                local Bar = New("Frame", {
                    AnchorPoint = Vector2.new(0, 1),
                    Position = UDim2.fromScale(0, 1),
                    Size = UDim2.new(0, 0, 0, 2),
                    BackgroundColor3 = "AccentColor",
                    ZIndex = 5,
                    Parent = Btn.Button,
                })
                Animator.Tween(Bar, { Size = UDim2.new(1, 0, 0, 2) }, TweenInfo.new(WaitTime, Enum.EasingStyle.Linear))
                task.delay(WaitTime, function()
                    if Handle.Destroyed or not Btn.Button.Parent then
                        return
                    end
                    Btn:SetDisabled(false)
                    Animator.Tween(Bar, { BackgroundTransparency = 1 }, "Fast")
                end)
            end

            FooterMap[ButtonIdx] = Btn
            Handle:Resize()
            return Btn
        end

        function Handle:Dismiss()
            if Handle.Destroyed then
                return
            end
            Handle.Destroyed = true
            if Library.ActiveDialog == Handle then
                Library.ActiveDialog = nil
            end
            if Idx ~= nil and Library.Dialogues then
                Library.Dialogues[Idx] = nil
            end

            for Index = #Handle.Elements, 1, -1 do
                local Elem = Handle.Elements[Index]
                if Elem and Elem.Destroy then
                    Elem:Destroy()
                end
            end
            table.clear(Handle.Elements)

            for _, Btn in FooterMap do
                Btn:Destroy()
            end
            table.clear(FooterMap)

            Animator.Tween(Backdrop, { BackgroundTransparency = 1 }, "Fast")
            Animator.Tween(CardScale, { Scale = CardScale.Scale * 0.94 }, "Fast")
            task.delay(0.16, function()
                Cleanup:Clean()
                Screen.RemoveScale(CardScale)
                Backdrop:Destroy()
            end)
        end

        Handle.Destroy = Handle.Dismiss

        Cleanup:Connect(Backdrop.MouseButton1Click, function()
            if Handle.OutsideClickDismiss then
                Handle:Dismiss()
            end
        end)

        if Dialog.ContainerMeta then
            setmetatable(Handle, Dialog.ContainerMeta)
        end

        for ButtonIdx, ButtonInfo in Config.FooterButtons do
            local Key = if typeof(ButtonIdx) == "number" and ButtonInfo.Id then ButtonInfo.Id else ButtonIdx
            Handle:AddFooterButton(Key, ButtonInfo)
        end

        Handle:Resize()
        Library.Dialogues = Library.Dialogues or {}
        if Idx ~= nil then
            Library.Dialogues[Idx] = Handle
        end
        Library.ActiveDialog = Handle

        return Handle
    end

    function Library:AddDialog(Idx: any, Info: { [string]: any }?)
        return Dialog.Create(Idx, Info)
    end

    return Dialog
end

__MODULES["overlay/Loading"] = function()
    --[[
        overlay/Loading
        Frosted-glass startup / splash window with spinning loader, stepped
        progress bar, optional settings sidebar and error screen.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Loading = {}
    Loading.ContainerMeta = nil -- assigned by containers/BaseContainer

    local DefaultLoading = {
        Title = "ZEN",
        Icon = nil,
        IconSize = UDim2.fromOffset(26, 26),
        LoadingIcon = "loader-2",
        LoadingIconColor = nil,
        LoadingIconTweenTime = 1,
        CurrentStep = 0,
        TotalSteps = 10,
        ShowSidebar = false,
        AlwaysOnTop = true,
        WindowWidth = 440,
        WindowHeight = 270,
        ContentWidth = 440,
        SidebarWidth = 240,
    }

    function Library:CreateLoading(LoadingInfo: { [string]: any }?)
        if Library.ActiveLoading and not Library.ActiveLoading.Destroyed then
            return Library.ActiveLoading
        end

        local Config = Util.Validate(LoadingInfo, DefaultLoading)
        local Cleanup = Maid.new()

        local Gui = New("ScreenGui", {
            Name = "ZenLoading",
            DisplayOrder = 999,
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        })
        Screen.ParentUI(Gui)
        Screen.SetAlwaysOnTop(Gui, Config.AlwaysOnTop)

        local InitialW = if Config.ShowSidebar then (Config.ContentWidth + Config.SidebarWidth) else Config.WindowWidth
        local Main = Primitives.Glass({
            Name = "LoadingWindow",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(InitialW, Config.WindowHeight),
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = "WindowTransparency",
            ClipsDescendants = true,
            ZIndex = 2,
            Parent = Gui,
        }, Primitives.Radius.Window)

        local Scale = Screen.AddScale(Main, if Library.IsMobile then 0.15 else 0)

        local Content = New("Frame", {
            Name = "Content",
            BackgroundTransparency = 1,
            Size = UDim2.new(0, if Config.ShowSidebar then Config.ContentWidth else Config.WindowWidth, 1, 0),
            ZIndex = 2,
            Parent = Main,
        })

        -- Top bar
        local TopBar = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 48),
            ZIndex = 3,
            Parent = Content,
        })
        Create.Padding(TopBar, 0, 16, 0, 16)
        Create.List(TopBar, Enum.FillDirection.Horizontal, 10, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if Config.Icon then
            local IconBox = New("Frame", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 0.3,
                Size = Config.IconSize,
                ClipsDescendants = true,
                ZIndex = 3,
                Parent = TopBar,
            })
            Create.Corner(IconBox, Primitives.Radius.Small)
            Icons.Create(Config.Icon, {
                Size = UDim2.fromScale(1, 1),
                ImageColor3 = if Icons.IsImage(Config.Icon) then Color3.new(1, 1, 1) else "AccentColor",
                ZIndex = 4,
                Parent = IconBox,
            })
        end

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = Util.Spaced(Config.Title),
            FontFace = "FontBold",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = TopBar,
        })

        New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.55,
            Position = UDim2.fromOffset(0, 48),
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 3,
            Parent = Content,
        })

        -- Center loading body
        local Inner = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 49),
            Size = UDim2.new(1, 0, 1, -49),
            ZIndex = 3,
            Parent = Content,
        })
        Create.Padding(Inner, 20, 28, 20, 28)
        Create.List(Inner, Enum.FillDirection.Vertical, 12, {
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local Spinner = Icons.Create(Config.LoadingIcon, {
            Size = UDim2.fromOffset(48, 48),
            ImageColor3 = Config.LoadingIconColor or "AccentColor",
            ZIndex = 4,
            Parent = Inner,
        })

        local StopSpin: (() -> ())?
        local function StartSpin(Period: number)
            if StopSpin then
                StopSpin()
                StopSpin = nil
            end
            if Period > 0 then
                StopSpin = Animator.Spin(Spinner, Period)
            else
                Spinner.Rotation = 0
            end
        end
        StartSpin(Config.LoadingIconTweenTime)

        local MessageLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = "Loading...",
            FontFace = "FontSemi",
            TextSize = 15,
            TextWrapped = true,
            ZIndex = 4,
            Parent = Inner,
        })

        local DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = "",
            FontFace = "FontRegular",
            TextTransparency = 0.35,
            TextSize = 12,
            TextWrapped = true,
            ZIndex = 4,
            Parent = Inner,
        })

        local BarTrack = New("Frame", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.35,
            Size = UDim2.new(0.8, 0, 0, 8),
            ClipsDescendants = true,
            ZIndex = 4,
            Parent = Inner,
        })
        Create.Corner(BarTrack, "full")

        local BarFill = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromScale(0, 1),
            ZIndex = 5,
            Parent = BarTrack,
        })
        Create.Corner(BarFill, "full")

        local StepLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = string.format("%d / %d", Config.CurrentStep, Config.TotalSteps),
            FontFace = "FontMedium",
            TextTransparency = 0.4,
            TextSize = 11,
            ZIndex = 4,
            Parent = Inner,
        })

        -- Error page
        local ErrorFrame = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 49),
            Size = UDim2.new(1, 0, 1, -49),
            Visible = false,
            ZIndex = 3,
            Parent = Content,
        })
        Create.Padding(ErrorFrame, 18, 20, 18, 20)
        Create.List(ErrorFrame, Enum.FillDirection.Vertical, 10)

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = "Error",
            FontFace = "FontBold",
            TextColor3 = "RedColor",
            TextSize = 16,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = ErrorFrame,
        })

        local ErrorLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = "",
            FontFace = "FontRegular",
            TextTransparency = 0.15,
            TextSize = 13,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = ErrorFrame,
        })

        local ErrorButtons = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 5,
            ZIndex = 4,
            Parent = ErrorFrame,
        })
        Create.List(ErrorButtons, Enum.FillDirection.Horizontal, 8, {
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Wraps = true,
        })

        -- Optional Sidebar
        local SidebarFrame = New("Frame", {
            Name = "Sidebar",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.25,
            Position = UDim2.fromOffset(Config.ContentWidth, 0),
            Size = UDim2.new(0, if Config.ShowSidebar then Config.SidebarWidth else 0, 1, 0),
            ClipsDescendants = true,
            Visible = Config.ShowSidebar,
            ZIndex = 2,
            Parent = Main,
        })
        New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.55,
            Size = UDim2.new(0, 1, 1, 0),
            ZIndex = 3,
            Parent = SidebarFrame,
        })

        local SidebarScroll = New("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
            ZIndex = 3,
            Parent = SidebarFrame,
        })
        Create.Padding(SidebarScroll, 12, 12, 12, 12)
        Create.List(SidebarScroll, Enum.FillDirection.Vertical, 8)

        local SidebarObj = {
            Container = SidebarScroll,
            Elements = {},
            DependencyBoxes = {},
            Resize = function() end,
        }
        if Loading.ContainerMeta then
            setmetatable(SidebarObj, Loading.ContainerMeta)
        end

        local Handle = {
            ScreenGui = Gui,
            Sidebar = SidebarObj,
            CurrentStep = Config.CurrentStep,
            TotalSteps = Config.TotalSteps,
            ShowSidebar = Config.ShowSidebar,
            WindowWidth = Config.WindowWidth,
            WindowHeight = Config.WindowHeight,
            ContentWidth = Config.ContentWidth,
            SidebarWidth = Config.SidebarWidth,
            IsError = false,
            Destroyed = false,
        }

        function Handle:UpdateLayout()
            local ShowSide = Handle.ShowSidebar and not Handle.IsError
            local TotalW = if ShowSide then (Handle.ContentWidth + Handle.SidebarWidth) else Handle.WindowWidth
            if ShowSide then
                SidebarFrame.Visible = true
            end
            Animator.Tween(Main, { Size = UDim2.fromOffset(TotalW, Handle.WindowHeight) }, "Normal")
            Animator.Tween(Content, { Size = UDim2.new(0, if ShowSide then Handle.ContentWidth else Handle.WindowWidth, 1, 0) }, "Normal")
            Animator.Tween(SidebarFrame, {
                Position = UDim2.fromOffset(Handle.ContentWidth, 0),
                Size = UDim2.new(0, if ShowSide then Handle.SidebarWidth else 0, 1, 0),
            }, "Normal")
            if not ShowSide then
                task.delay(0.22, function()
                    if not Handle.ShowSidebar or Handle.IsError then
                        SidebarFrame.Visible = false
                    end
                end)
            end
        end

        function Handle:SetMessage(Text: string)
            MessageLabel.Text = tostring(Text)
        end

        function Handle:SetDescription(Text: string)
            DescLabel.Text = tostring(Text)
        end

        function Handle:SetLoadingIcon(Icon: any)
            Icons.Apply(Spinner, Icon)
        end

        function Handle:SetLoadingIconTweenTime(Period: number)
            StartSpin(Period)
        end

        function Handle:SetLoadingIconColor(Color: Color3)
            Spinner.ImageColor3 = Color
        end

        function Handle:SetCurrentStep(Step: number)
            Handle.CurrentStep = math.clamp(Step, 0, math.max(1, Handle.TotalSteps))
            local Ratio = Handle.CurrentStep / math.max(1, Handle.TotalSteps)
            Animator.Tween(BarFill, { Size = UDim2.fromScale(Ratio, 1) }, "Fast")
            StepLabel.Text = string.format("%d / %d", Handle.CurrentStep, Handle.TotalSteps)
        end

        function Handle:SetTotalSteps(Total: number)
            Handle.TotalSteps = math.max(1, Total)
            Handle:SetCurrentStep(Handle.CurrentStep)
        end

        function Handle:SetWindowHeight(H: number)
            Handle.WindowHeight = H
            Handle:UpdateLayout()
        end

        function Handle:SetWindowWidth(W: number)
            Handle.WindowWidth = W
            Handle:UpdateLayout()
        end

        function Handle:SetContentWidth(W: number)
            Handle.ContentWidth = W
            Handle:UpdateLayout()
        end

        function Handle:SetSidebarWidth(W: number)
            Handle.SidebarWidth = W
            Handle:UpdateLayout()
        end

        function Handle:ShowSidebarPage(Enabled: boolean)
            Handle.ShowSidebar = Enabled == true
            Handle:UpdateLayout()
        end

        function Handle:ShowErrorPage(Enabled: boolean)
            Handle.IsError = Enabled == true
            Inner.Visible = not Handle.IsError
            ErrorFrame.Visible = Handle.IsError
            Handle:UpdateLayout()
        end

        function Handle:SetErrorMessage(Text: string)
            ErrorLabel.Text = tostring(Text)
        end

        function Handle:SetErrorButtons(Buttons: { [any]: any })
            for _, Child in ErrorButtons:GetChildren() do
                if Child:IsA("GuiObject") then
                    Child:Destroy()
                end
            end
            for Idx, BtnInfo in Buttons do
                Primitives.PillButton({
                    Text = BtnInfo.Title or tostring(Idx),
                    Variant = BtnInfo.Variant or "Primary",
                    Height = 28,
                    ZIndex = 5,
                    Parent = ErrorButtons,
                    Callback = function()
                        if BtnInfo.Callback then
                            Util.SafeCall(BtnInfo.Callback, Handle)
                        end
                    end,
                })
            end
        end

        function Handle:Destroy()
            if Handle.Destroyed then
                return
            end
            Handle.Destroyed = true
            if StopSpin then
                StopSpin()
                StopSpin = nil
            end
            Cleanup:Clean()
            Screen.RemoveScale(Scale)
            Gui:Destroy()
            if Library.ActiveLoading == Handle then
                Library.ActiveLoading = nil
            end
            if Library.Toggle and not Library.Toggled and not Library.Unloaded then
                Library:Toggle(true)
            end
        end

        Handle.Continue = Handle.Destroy

        Handle:SetCurrentStep(Handle.CurrentStep)
        if Library.Toggle and Library.Toggled and not Library.Unloaded then
            Library:Toggle(false)
        end

        Library.ActiveLoading = Handle
        return Handle
    end

    return Loading
end

__MODULES["elements/KeyPicker"] = function()
    --[[
        elements/KeyPicker
        Keybind addon attachable to Toggles, Labels and Buttons.
        Supports keyboard keys, mouse buttons (MB1/MB2/MB3), modifier combos,
        whitelist/blacklist filters, modes (Toggle / Hold / Always / Press),
        SyncToggleState, right-click mode menu and live KeybindList sync.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Popup = __require("overlay/Popup")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local KeyPicker = {}

    local DefaultInfo = {
        Text = "KeyPicker",
        Icon = nil,
        Default = "None",
        DefaultModifiers = {},
        Blacklisted = {},
        BlacklistedModifiers = {},
        Whitelisted = {},
        WhitelistedModifiers = {},
        Mode = "Toggle",
        Modes = { "Always", "Toggle", "Hold" },
        SyncToggleState = false,
        NoUI = false,
        WaitForCallback = false,
        Callback = function() end,
        ChangedCallback = function() end,
        Changed = function() end,
        Clicked = function() end,
    }

    local SpecialKeys = {
        MB1 = Enum.UserInputType.MouseButton1,
        MB2 = Enum.UserInputType.MouseButton2,
        MB3 = Enum.UserInputType.MouseButton3,
    }

    local SpecialByInput = {
        [Enum.UserInputType.MouseButton1] = "MB1",
        [Enum.UserInputType.MouseButton2] = "MB2",
        [Enum.UserInputType.MouseButton3] = "MB3",
    }

    local Modifiers = {
        LAlt = Enum.KeyCode.LeftAlt,
        RAlt = Enum.KeyCode.RightAlt,
        LCtrl = Enum.KeyCode.LeftControl,
        RCtrl = Enum.KeyCode.RightControl,
        LShift = Enum.KeyCode.LeftShift,
        RShift = Enum.KeyCode.RightShift,
        Tab = Enum.KeyCode.Tab,
        CapsLock = Enum.KeyCode.CapsLock,
    }

    local ModifierByKey = {}
    for Name, Code in Modifiers do
        ModifierByKey[Code] = Name
    end

    local function AreModifiersHeld(Required: { string }?): boolean
        if not Required or #Required == 0 then
            return true
        end
        for _, Name in Required do
            local Code = Modifiers[Name]
            if Code and not UserInputService:IsKeyDown(Code) then
                return false
            end
        end
        return true
    end

    local function VerifyModifiers(List: any): { string }
        if typeof(List) ~= "table" then
            return {}
        end
        local Out = {}
        for _, Name in List do
            if Modifiers[Name] and not table.find(Out, Name) then
                table.insert(Out, Name)
            end
        end
        return Out
    end

    local function ConvertModifiers(List: { string }): { Enum.KeyCode }
        local Out = {}
        for _, Name in List do
            if Modifiers[Name] then
                table.insert(Out, Modifiers[Name])
            end
        end
        return Out
    end

    local function NotifyKeybindMenu()
        if Library.KeybindMenu and Library.KeybindMenu.Refresh then
            Library.KeybindMenu:Refresh()
        end
    end

    function KeyPicker.Create(ParentObj: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local IsButton = ParentObj.Type == "Button" or ParentObj.Type == "SubButton"
        if IsButton then
            Config.Mode = "Press"
        end
        if Config.Mode == "Press" then
            Config.SyncToggleState = false
            Config.Modes = { "Press" }
        elseif Config.SyncToggleState then
            Config.Modes = { "Toggle", "Hold" }
            if not table.find(Config.Modes, Config.Mode) then
                Config.Mode = "Toggle"
            end
        end

        local Picker = {
            Type = "KeyPicker",
            Idx = Idx,
            Parent = ParentObj,
            Text = Config.Text,
            Icon = Config.Icon,
            Value = Config.Default,
            Default = Config.Default,
            Modifiers = VerifyModifiers(Config.DefaultModifiers),
            DefaultModifiers = VerifyModifiers(Config.DefaultModifiers),
            DisplayValue = Config.Default,
            Mode = Config.Mode,
            Modes = Config.Modes,
            SyncToggleState = Config.SyncToggleState,
            NoUI = Config.NoUI == true,
            MenuVisible = Config.NoUI ~= true,
            Toggled = false,
            Picking = false,
            Destroyed = false,
            Blacklisted = Config.Blacklisted,
            BlacklistedModifiers = Config.BlacklistedModifiers,
            Whitelisted = Config.Whitelisted,
            WhitelistedModifiers = Config.WhitelistedModifiers,
            Callback = Config.Callback,
            ChangedCallback = Config.ChangedCallback,
            Changed = Config.Changed,
            Clicked = Config.Clicked,
            Maid = Cleanup,
        }

        local Host: GuiObject = ParentObj.AddonHost or ParentObj.Holder
        local Pill = New("TextButton", {
            Name = "KeyPicker",
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Size = UDim2.fromOffset(0, 22),
            LayoutOrder = 10,
            ZIndex = (Host.ZIndex or 1) + 1,
            Parent = Host,
        })
        Create.Corner(Pill, Primitives.Radius.Small)
        Create.Padding(Pill, 0, 8, 0, 8)
        local PillStroke = Create.Stroke(Pill)

        local PillLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = Util.KeyName(Picker.Value),
            FontFace = "FontSemi",
            TextSize = 11,
            TextTransparency = 0.15,
            ZIndex = Pill.ZIndex + 1,
            Parent = Pill,
        })

        -- Right-click Mode Context Menu
        local ModePopup = Popup.Create({
            Anchor = Pill,
            Size = UDim2.fromOffset(96, 0),
            Placement = "right",
            AutoHeight = true,
            List = true,
            Padding = 2,
            Radius = Primitives.Radius.Control,
        })
        Create.Padding(ModePopup.Frame, 4, 4, 4, 4)

        local ModeRows: { [string]: { Button: TextButton, Label: TextLabel } } = {}

        local function PaintModes()
            for ModeName, Row in ModeRows do
                local Selected = Picker.Mode == ModeName
                Animator.Tween(Row.Button, {
                    BackgroundTransparency = if Selected then 0.25 else 1,
                }, "Fast")
                Animator.Tween(Row.Label, {
                    TextTransparency = if Selected then 0 else 0.35,
                }, "Fast")
            end
        end

        for _, ModeName in Config.Modes do
            local RowBtn = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 24),
                ZIndex = 2,
                Parent = ModePopup.Frame,
            })
            Create.Corner(RowBtn, Primitives.Radius.Small)
            Create.Padding(RowBtn, 0, 8, 0, 8)

            local RowLabel = New("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                Text = ModeName,
                FontFace = "FontMedium",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 3,
                Parent = RowBtn,
            })

            Input.Track(RowBtn, {
                Hover = function(H)
                    if Picker.Mode ~= ModeName then
                        Animator.Tween(RowBtn, { BackgroundTransparency = if H then 0.55 else 1 }, "Fast")
                    end
                end,
                Click = function()
                    Picker.Mode = ModeName
                    PaintModes()
                    ModePopup:Close()
                    Picker:Update()
                end,
            }, Cleanup)

            ModeRows[ModeName] = { Button = RowBtn, Label = RowLabel }
        end

        -- Clear / Remove bind item
        local ClearBtn = New("TextButton", {
            BackgroundColor3 = "DestructiveColor",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            LayoutOrder = 99,
            ZIndex = 2,
            Parent = ModePopup.Frame,
        })
        Create.Corner(ClearBtn, Primitives.Radius.Small)
        Create.Padding(ClearBtn, 0, 8, 0, 8)

        local ClearLabel = New("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = "Clear",
            FontFace = "FontMedium",
            TextColor3 = "RedColor",
            TextTransparency = 0.2,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 3,
            Parent = ClearBtn,
        })

        Input.Track(ClearBtn, {
            Hover = function(H)
                Animator.Tween(ClearBtn, { BackgroundTransparency = if H then 0.75 else 1 }, "Fast")
            end,
            Click = function()
                ModePopup:Close()
                Picker:SetValue({ "None", Picker.Mode, {} })
            end,
        }, Cleanup)

        local Hovered = false
        local function PaintPill()
            local Disabled = ParentObj.Disabled == true
            local Base: number = Theme.Get("ControlTransparency")
            Animator.Tween(Pill, {
                BackgroundTransparency = if Picker.Picking then 0.1 elseif Disabled then 0.7 elseif Hovered then math.max(Base - 0.2, 0) else Base,
                BackgroundColor3 = if Picker.Picking then Theme.Get("AccentColor") else Theme.Get("MainColor"),
            }, "Fast")
            Animator.Tween(PillLabel, {
                TextColor3 = if Picker.Picking then Util.Contrast(Theme.Get("AccentColor")) else Theme.Get("FontColor"),
                TextTransparency = if Disabled then 0.65 elseif Hovered or Picker.Picking then 0 else 0.15,
            }, "Fast")
            Animator.Tween(PillStroke, {
                Color = if Picker.Picking then Theme.Get("AccentColor") else Theme.Get("OutlineColor"),
            }, "Fast")
        end

        local function FormatDisplay(): string
            local KeyText = Util.KeyName(Picker.Value)
            if #Picker.Modifiers > 0 and Picker.Value ~= "None" then
                return table.concat(Picker.Modifiers, "+") .. "+" .. KeyText
            end
            return KeyText
        end

        function Picker:Display(Override: string?)
            PillLabel.Text = Override or Picker.DisplayValue
        end

        function Picker:GetState(): boolean
            if Picker.Mode == "Always" then
                return true
            elseif Picker.Mode == "Hold" then
                if Picker.Value == "None" or Picker.Picking then
                    return false
                end
                if not AreModifiersHeld(Picker.Modifiers) or UserInputService:GetFocusedTextBox() then
                    return false
                end
                local MouseBtn = SpecialKeys[Picker.Value]
                if MouseBtn then
                    if Library.Toggled then
                        return false
                    end
                    return UserInputService:IsMouseButtonPressed(MouseBtn)
                end
                local Ok, Code = pcall(function()
                    return (Enum.KeyCode :: any)[Picker.Value]
                end)
                return Ok and Code ~= nil and UserInputService:IsKeyDown(Code)
            end
            return Picker.Toggled
        end

        function Picker:Update()
            if Picker.Destroyed then
                return
            end
            local Disabled = ParentObj.Disabled == true
            if Disabled and Picker.Picking then
                Picker.Picking = false
                Library.IsPicking = false
            end
            if Disabled and ModePopup.Active then
                ModePopup:Close()
            end

            Picker.DisplayValue = FormatDisplay()
            Picker:Display()
            PaintPill()
            PaintModes()

            local State = Picker:GetState()
            if Picker.SyncToggleState and ParentObj.Type == "Toggle" and ParentObj.Value ~= State then
                ParentObj:SetValue(State)
            end

            NotifyKeybindMenu()
        end

        function Picker:DoClick()
            if Picker.Picking or ParentObj.Disabled then
                return
            end
            if Picker.Mode == "Press" then
                if Picker.Toggled and Config.WaitForCallback then
                    return
                end
                Picker.Toggled = true
            end

            Util.SafeCall(Picker.Callback, Picker.Toggled)
            Util.SafeCall(Picker.Clicked, Picker.Toggled)
            if IsButton and ParentObj.Func then
                Util.SafeCall(ParentObj.Func, Picker.Toggled)
            end
            if Library.ToggleKeybind == Picker and Library.Toggle then
                Library:Toggle()
            end

            if Picker.Mode == "Press" then
                Picker.Toggled = false
            end
        end

        function Picker:SetValue(Data: { any })
            local Key, Mode, Mods = Data[1], Data[2], Data[3]
            if Key == nil or Key == "" then
                Key = "None"
            elseif typeof(Key) == "EnumItem" then
                Key = Key.Name
            end

            local KeyCode: any = nil
            if Key ~= "None" then
                if SpecialKeys[Key] then
                    KeyCode = SpecialKeys[Key]
                else
                    local Ok, Code = pcall(function()
                        return (Enum.KeyCode :: any)[Key]
                    end)
                    if Ok and Code then
                        KeyCode = Code
                    else
                        Key = "Unknown"
                    end
                end
            end

            Picker.Value = Key
            if typeof(Mods) == "table" then
                Picker.Modifiers = VerifyModifiers(Mods)
            end
            if Mode and ModeRows[Mode] then
                Picker.Mode = Mode
            end

            Picker:Update()
            local Converted = ConvertModifiers(Picker.Modifiers)
            Util.SafeCall(Picker.ChangedCallback, KeyCode, Converted)
            Util.SafeCall(Picker.Changed, KeyCode, Converted)
        end

        function Picker:SetText(Text: string)
            Picker.Text = tostring(Text)
            NotifyKeybindMenu()
        end

        function Picker:SetMenuVisibility(Visible: boolean)
            Picker.MenuVisible = Visible == true
            NotifyKeybindMenu()
        end

        function Picker:OnChanged(Callback: (...any) -> ())
            Picker.Changed = Callback
        end

        function Picker:OnClick(Callback: (...any) -> ())
            Picker.Clicked = Callback
        end

        -- Picking flow
        local function IsAllowed(InputObj: InputObject): boolean
            if InputObj.KeyCode == Enum.KeyCode.Escape then
                return true
            end
            local IsMod = InputObj.UserInputType == Enum.UserInputType.Keyboard and ModifierByKey[InputObj.KeyCode] ~= nil
            local Name = SpecialByInput[InputObj.UserInputType]
                or (if InputObj.UserInputType == Enum.UserInputType.Keyboard then (ModifierByKey[InputObj.KeyCode] or InputObj.KeyCode.Name) else nil)
            if not Name then
                return false
            end
            if IsMod then
                if #Picker.WhitelistedModifiers > 0 and not table.find(Picker.WhitelistedModifiers, Name) then
                    return false
                end
                if table.find(Picker.BlacklistedModifiers, Name) then
                    return false
                end
            else
                if #Picker.Whitelisted > 0 and not table.find(Picker.Whitelisted, Name) then
                    return false
                end
                if table.find(Picker.Blacklisted, Name) then
                    return false
                end
            end
            return true
        end

        local function BeginPick()
            if Picker.Picking or Library.IsPicking or ParentObj.Disabled then
                return
            end
            Picker.Picking = true
            Library.IsPicking = true
            ParentObj.AnyKeyPickerPicking = true
            Picker:Display("...")
            PaintPill()

            task.spawn(function()
                local ActiveMods: { string } = {}
                local Chosen: InputObject? = nil

                while Picker.Picking and not Picker.Destroyed and not Library.Unloaded do
                    local InputObj = UserInputService.InputBegan:Wait()
                    if UserInputService:GetFocusedTextBox() then
                        break
                    end
                    if IsAllowed(InputObj) then
                        Chosen = InputObj
                        break
                    end
                end

                while Chosen and Chosen.UserInputType == Enum.UserInputType.Keyboard and ModifierByKey[Chosen.KeyCode] do
                    local ModName = ModifierByKey[Chosen.KeyCode]
                    local Preview = if #ActiveMods > 0 then (table.concat(ActiveMods, "+") .. "+" .. ModName .. "+...") else (ModName .. "+...")
                    Picker:Display(Preview)

                    local NextObj: InputObject? = nil
                    local Released = false
                    local C1 = UserInputService.InputBegan:Connect(function(Obj)
                        if not UserInputService:GetFocusedTextBox() and IsAllowed(Obj) then
                            NextObj = Obj
                        end
                    end)
                    local C2 = UserInputService.InputEnded:Connect(function(Obj)
                        if Obj.KeyCode == (Chosen :: InputObject).KeyCode then
                            Released = true
                        end
                    end)

                    repeat
                        task.wait()
                    until Released or NextObj or Library.Unloaded or Picker.Destroyed

                    C1:Disconnect()
                    C2:Disconnect()

                    if Released or Library.Unloaded or Picker.Destroyed then
                        break
                    end
                    if NextObj then
                        if not table.find(ActiveMods, ModName) then
                            table.insert(ActiveMods, ModName)
                        end
                        Chosen = NextObj
                        if (Chosen :: InputObject).KeyCode == Enum.KeyCode.Escape then
                            break
                        end
                    end
                end

                if Chosen and not Picker.Destroyed then
                    local Key = "None"
                    if SpecialByInput[Chosen.UserInputType] then
                        Key = SpecialByInput[Chosen.UserInputType]
                    elseif Chosen.UserInputType == Enum.UserInputType.Keyboard then
                        Key = if Chosen.KeyCode == Enum.KeyCode.Escape then "None" else Chosen.KeyCode.Name
                    end
                    if Key == "None" then
                        ActiveMods = {}
                    end
                    Picker.Toggled = if ParentObj.Type == "Toggle" then ParentObj.Value else false
                    Picker:SetValue({ Key, Picker.Mode, ActiveMods })
                end

                task.wait(0.05)
                Picker.Picking = false
                Library.IsPicking = false
                ParentObj.AnyKeyPickerPicking = false
                Picker:Update()
            end)
        end

        Input.Track(Pill, {
            Hover = function(H)
                Hovered = H
                PaintPill()
            end,
            Press = function(P)
                if not ParentObj.Disabled then
                    Animator.Press(Pill, P, 0.93)
                end
            end,
            Click = BeginPick,
            RightClick = function()
                if not ParentObj.Disabled then
                    ModePopup:Toggle()
                end
            end,
        }, Cleanup)

        -- Global trigger listener
        Cleanup:Connect(UserInputService.InputBegan, function(InputObj: InputObject)
            if Library.Unloaded or Picker.Destroyed or ParentObj.Disabled then
                return
            end
            if Picker.Picking or Library.IsPicking or Picker.Mode == "Always" or Picker.Value == "None" or Picker.Value == "Unknown" then
                return
            end
            if UserInputService:GetFocusedTextBox() then
                return
            end
            if SpecialByInput[InputObj.UserInputType] and Library.Toggled then
                return
            end

            local Matches = SpecialByInput[InputObj.UserInputType] == Picker.Value
                or (InputObj.UserInputType == Enum.UserInputType.Keyboard and InputObj.KeyCode.Name == Picker.Value)

            if not Matches or not AreModifiersHeld(Picker.Modifiers) then
                return
            end

            if Picker.Mode == "Toggle" then
                Picker.Toggled = not Picker.Toggled
                Picker:DoClick()
                Picker:Update()
            elseif Picker.Mode == "Press" then
                Picker:DoClick()
            elseif Picker.Mode == "Hold" then
                Picker:Update()
                local EndConn: RBXScriptConnection?
                EndConn = UserInputService.InputEnded:Connect(function()
                    if not Picker:GetState() then
                        if EndConn then
                            EndConn:Disconnect()
                            EndConn = nil
                        end
                        Picker:Update()
                    end
                end)
            end
        end)

        Cleanup:Give(Theme.OnUpdate(PaintPill))

        function Picker:Destroy()
            if Picker.Destroyed then
                return
            end
            Picker.Destroyed = true
            Cleanup:Clean()
            ModePopup:Destroy()
            Pill:Destroy()

            local ListIdx = table.find(Library.KeyPickers, Picker)
            if ListIdx then
                table.remove(Library.KeyPickers, ListIdx)
            end
            if Idx ~= nil then
                Library.Options[Idx] = nil
            end
            if ParentObj.Addons then
                local AddonIdx = table.find(ParentObj.Addons, Picker)
                if AddonIdx then
                    table.remove(ParentObj.Addons, AddonIdx)
                end
            end
            NotifyKeybindMenu()
        end

        ParentObj.Addons = ParentObj.Addons or {}
        table.insert(ParentObj.Addons, Picker)
        table.insert(Library.KeyPickers, Picker)
        if Idx ~= nil then
            Library.Options[Idx] = Picker
        end

        Picker:Update()
        return ParentObj
    end

    return KeyPicker
end

__MODULES["elements/ColorPicker"] = function()
    --[[
        elements/ColorPicker
        Frosted-glass color swatch + HSV/Alpha popover picker with live Hex & RGB
        editing, copy/paste actions and right-click context menu.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Popup = __require("overlay/Popup")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New
    local RunService = Services.RunService

    local ColorPicker = {}

    local DefaultInfo = {
        Default = Color3.new(1, 1, 1),
        Title = nil,
        Transparency = nil,
        Callback = function() end,
        Changed = function() end,
    }

    local SAT_MAP_ID = "rbxassetid://4155801252"
    local CHECKER_ID = "rbxassetid://139785960036434"

    local HueKeypoints = {}
    for Step = 0, 6 do
        table.insert(HueKeypoints, ColorSequenceKeypoint.new(Step / 6, Color3.fromHSV(Step / 6, 1, 1)))
    end
    local HueSequence = ColorSequence.new(HueKeypoints)

    function ColorPicker.Create(ParentObj: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local HasAlpha = Config.Transparency ~= nil
        local H, S, V = Config.Default:ToHSV()

        local Picker = {
            Type = "ColorPicker",
            Idx = Idx,
            Parent = ParentObj,
            Title = Config.Title,
            Value = Config.Default,
            Default = Config.Default,
            Transparency = Config.Transparency or 0,
            Hue = H,
            Sat = S,
            Vib = V,
            Callback = Config.Callback,
            Changed = Config.Changed,
            Destroyed = false,
            Maid = Cleanup,
        }

        local Host: GuiObject = ParentObj.AddonHost or ParentObj.Holder
        local Swatch = New("TextButton", {
            Name = "ColorSwatch",
            BackgroundColor3 = Picker.Value,
            Size = UDim2.fromOffset(22, 22),
            LayoutOrder = 10,
            ClipsDescendants = true,
            ZIndex = (Host.ZIndex or 1) + 1,
            Parent = Host,
        })
        Create.Corner(Swatch, Primitives.Radius.Small)
        local SwatchStroke = Create.Stroke(Swatch, Util.Darken(Picker.Value, 0.25), 0.2, 1)

        local SwatchChecker = New("ImageLabel", {
            Image = CHECKER_ID,
            ScaleType = Enum.ScaleType.Tile,
            TileSize = UDim2.fromOffset(8, 8),
            ImageTransparency = 1 - Picker.Transparency,
            Size = UDim2.fromScale(1, 1),
            ZIndex = Swatch.ZIndex + 1,
            Parent = Swatch,
        })

        -- Main Color Popover
        local MapSize = if Library.IsMobile then 150 else 188
        local BarW = 16
        local PopWidth = MapSize + BarW + 8 + 20 + (if HasAlpha then BarW + 8 else 0)

        local ColorPopup = Popup.Create({
            Anchor = Swatch,
            Size = UDim2.fromOffset(PopWidth, 0),
            Placement = "bottom",
            AutoHeight = true,
            Radius = Primitives.Radius.Card,
        })

        local Body = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 2,
            Parent = ColorPopup.Frame,
        })
        Create.Padding(Body, 10, 10, 10, 10)
        Create.List(Body, Enum.FillDirection.Vertical, 8)

        if typeof(Picker.Title) == "string" and Picker.Title ~= "" then
            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.fromScale(1, 0),
                Text = Picker.Title,
                FontFace = "FontSemi",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 3,
                Parent = Body,
            })
        end

        local PickerRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, MapSize),
            ZIndex = 2,
            Parent = Body,
        })
        Create.List(PickerRow, Enum.FillDirection.Horizontal, 8)

        -- Saturation / Value Square
        local SatMap = New("ImageButton", {
            BackgroundColor3 = Color3.fromHSV(Picker.Hue, 1, 1),
            Image = SAT_MAP_ID,
            Size = UDim2.fromOffset(MapSize, MapSize),
            ClipsDescendants = true,
            ZIndex = 3,
            Parent = PickerRow,
        })
        Create.Corner(SatMap, Primitives.Radius.Small)

        local SatCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromOffset(10, 10),
            Position = UDim2.fromScale(Picker.Sat, 1 - Picker.Vib),
            ZIndex = 4,
            Parent = SatMap,
        })
        Create.Corner(SatCursor, "full")
        Create.Stroke(SatCursor, Color3.new(0, 0, 0), 0.15, 1.5)

        -- Hue Bar
        local HueBar = New("TextButton", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromOffset(BarW, MapSize),
            Text = "",
            ZIndex = 3,
            Parent = PickerRow,
        })
        Create.Corner(HueBar, Primitives.Radius.Small)
        New("UIGradient", {
            Color = HueSequence,
            Rotation = 90,
            Parent = HueBar,
        })

        local HueCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.new(1, 4, 0, 4),
            Position = UDim2.fromScale(0.5, Picker.Hue),
            ZIndex = 4,
            Parent = HueBar,
        })
        Create.Corner(HueCursor, "full")
        Create.Stroke(HueCursor, Color3.new(0, 0, 0), 0.2, 1)

        -- Optional Alpha Bar
        local AlphaBar: ImageButton?
        local AlphaOverlay: Frame?
        local AlphaCursor: Frame?
        if HasAlpha then
            AlphaBar = New("ImageButton", {
                Image = CHECKER_ID,
                ScaleType = Enum.ScaleType.Tile,
                TileSize = UDim2.fromOffset(8, 8),
                Size = UDim2.fromOffset(BarW, MapSize),
                ClipsDescendants = true,
                ZIndex = 3,
                Parent = PickerRow,
            })
            Create.Corner(AlphaBar :: ImageButton, Primitives.Radius.Small)

            AlphaOverlay = New("Frame", {
                BackgroundColor3 = Picker.Value,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 4,
                Parent = AlphaBar,
            })
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Parent = AlphaOverlay,
            })

            AlphaCursor = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Color3.new(1, 1, 1),
                Size = UDim2.new(1, 4, 0, 4),
                Position = UDim2.fromScale(0.5, Picker.Transparency),
                ZIndex = 5,
                Parent = AlphaBar,
            })
            Create.Corner(AlphaCursor :: Frame, "full")
            Create.Stroke(AlphaCursor :: Frame, Color3.new(0, 0, 0), 0.2, 1)
        end

        -- Hex & RGB input row
        local InputRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            ZIndex = 2,
            Parent = Body,
        })
        Create.List(InputRow, Enum.FillDirection.Horizontal, 6, { HorizontalFlex = Enum.UIFlexAlignment.Fill })

        local function MakeBox(Placeholder: string): TextBox
            local Box = New("TextBox", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = "ControlTransparency",
                Size = UDim2.fromScale(1, 1),
                PlaceholderText = Placeholder,
                FontFace = "FontMedium",
                TextSize = 11,
                ZIndex = 3,
                Parent = InputRow,
            })
            Create.Corner(Box, Primitives.Radius.Small)
            local Stroke = Create.Stroke(Box)
            Cleanup:Connect(Box.Focused, function()
                Animator.Tween(Stroke, { Color = Theme.Get("AccentColor"), Transparency = 0.15 }, "Fast")
            end)
            Cleanup:Connect(Box.FocusLost, function()
                Animator.Tween(Stroke, { Color = Theme.Get("OutlineColor"), Transparency = Theme.Get("StrokeTransparency") }, "Fast")
            end)
            return Box
        end

        local HexBox = MakeBox("#FFFFFF")
        local RgbBox = MakeBox("255, 255, 255")

        -- Copy / Paste action buttons
        local ActionRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            ZIndex = 2,
            Parent = Body,
        })
        Create.List(ActionRow, Enum.FillDirection.Horizontal, 6, { HorizontalFlex = Enum.UIFlexAlignment.Fill })

        local CopyBtn = Primitives.PillButton({
            Text = "Copy",
            Variant = "Secondary",
            Height = 24,
            Width = "fill",
            ZIndex = 3,
            Parent = ActionRow,
            Callback = function(Self)
                Library.CopiedColor = { Picker.Value, Picker.Transparency }
                Self:SetText("Copied!")
                task.delay(0.9, function()
                    if not Picker.Destroyed then
                        Self:SetText("Copy")
                    end
                end)
            end,
        })
        local PasteBtn = Primitives.PillButton({
            Text = "Paste",
            Variant = "Secondary",
            Height = 24,
            Width = "fill",
            ZIndex = 3,
            Parent = ActionRow,
            Callback = function(Self)
                if Library.CopiedColor then
                    Picker:SetValueRGB(Library.CopiedColor[1], Library.CopiedColor[2])
                    Self:SetText("Pasted!")
                else
                    Self:SetText("Empty")
                end
                task.delay(0.9, function()
                    if not Picker.Destroyed then
                        Self:SetText("Paste")
                    end
                end)
            end,
        })
        Cleanup:Give(CopyBtn)
        Cleanup:Give(PasteBtn)

        -- Right-click Context Menu
        local ContextPopup = Popup.Create({
            Anchor = Swatch,
            Size = UDim2.fromOffset(112, 0),
            Placement = "right",
            AutoHeight = true,
            List = true,
            Padding = 2,
            Radius = Primitives.Radius.Control,
        })
        Create.Padding(ContextPopup.Frame, 4, 4, 4, 4)

        local function AddContextItem(Text: string, Callback: () -> ())
            local Row = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 24),
                ZIndex = 2,
                Parent = ContextPopup.Frame,
            })
            Create.Corner(Row, Primitives.Radius.Small)
            Create.Padding(Row, 0, 8, 0, 8)
            New("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                Text = Text,
                FontFace = "FontMedium",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 3,
                Parent = Row,
            })
            Input.Track(Row, {
                Hover = function(H)
                    Animator.Tween(Row, { BackgroundTransparency = if H then 0.45 else 1 }, "Fast")
                end,
                Click = function()
                    ContextPopup:Close()
                    Util.SafeCall(Callback)
                end,
            }, Cleanup)
        end

        AddContextItem("Copy Color", function()
            Library.CopiedColor = { Picker.Value, Picker.Transparency }
        end)
        AddContextItem("Paste Color", function()
            if Library.CopiedColor then
                Picker:SetValueRGB(Library.CopiedColor[1], Library.CopiedColor[2])
            end
        end)
        if Services.setclipboard then
            AddContextItem("Copy Hex", function()
                Services.setclipboard("#" .. Picker.Value:ToHex())
            end)
            AddContextItem("Copy RGB", function()
                Services.setclipboard(string.format("%d, %d, %d",
                    math.floor(Picker.Value.R * 255 + 0.5),
                    math.floor(Picker.Value.G * 255 + 0.5),
                    math.floor(Picker.Value.B * 255 + 0.5)))
            end)
        end

        function Picker:Display()
            Picker.Value = Color3.fromHSV(Picker.Hue, Picker.Sat, Picker.Vib)
            SatMap.BackgroundColor3 = Color3.fromHSV(Picker.Hue, 1, 1)
            SatCursor.Position = UDim2.fromScale(Picker.Sat, 1 - Picker.Vib)
            HueCursor.Position = UDim2.fromScale(0.5, Picker.Hue)

            if AlphaOverlay and AlphaCursor then
                AlphaOverlay.BackgroundColor3 = Picker.Value
                AlphaCursor.Position = UDim2.fromScale(0.5, Picker.Transparency)
            end

            local Disabled = ParentObj.Disabled == true
            Swatch.Active = not Disabled
            Swatch.BackgroundTransparency = if Disabled then 0.5 else 0
            Swatch.BackgroundColor3 = Picker.Value
            SwatchStroke.Color = Util.Darken(Picker.Value, 0.22)
            SwatchChecker.ImageTransparency = math.clamp((1 - Picker.Transparency) + (if Disabled then 0.5 else 0), 0, 1)

            HexBox.Text = "#" .. string.upper(Picker.Value:ToHex())
            RgbBox.Text = string.format("%d, %d, %d",
                math.floor(Picker.Value.R * 255 + 0.5),
                math.floor(Picker.Value.G * 255 + 0.5),
                math.floor(Picker.Value.B * 255 + 0.5))
        end

        function Picker:Update(Silent: boolean?)
            if Picker.Destroyed then
                return
            end
            Picker:Display()
            if ParentObj.Disabled then
                ColorPopup:Close()
                ContextPopup:Close()
                return
            end
            if not Silent then
                Util.SafeCall(Picker.Callback, Picker.Value)
                Util.SafeCall(Picker.Changed, Picker.Value)
            end
        end

        function Picker:SetValueRGB(Color: Color3, Transparency: number?)
            Picker.Hue, Picker.Sat, Picker.Vib = Color:ToHSV()
            if HasAlpha and Transparency ~= nil then
                Picker.Transparency = math.clamp(Transparency, 0, 1)
            end
            Picker:Update()
        end

        function Picker:SetValue(HSV: any, Transparency: number?)
            if typeof(HSV) == "Color3" then
                Picker:SetValueRGB(HSV, Transparency)
                return
            end
            if typeof(HSV) == "table" then
                Picker.Hue = math.clamp(HSV[1] or 0, 0, 1)
                Picker.Sat = math.clamp(HSV[2] or 0, 0, 1)
                Picker.Vib = math.clamp(HSV[3] or 0, 0, 1)
                if HasAlpha and Transparency ~= nil then
                    Picker.Transparency = math.clamp(Transparency, 0, 1)
                end
                Picker:Update()
            end
        end

        function Picker:OnChanged(Callback: (Color3) -> ())
            Picker.Changed = Callback
        end

        -- Drag helper for SatMap, HueBar, AlphaBar
        local function BindDrag(Target: GuiObject, OnPoint: (Vector2) -> ())
            Cleanup:Connect(Target.InputBegan, function(InputObj: InputObject)
                if not Input.IsClick(InputObj) or Picker.Destroyed then
                    return
                end
                local Dragging = true
                local EndConn: RBXScriptConnection?
                EndConn = InputObj.Changed:Connect(function()
                    if InputObj.UserInputState == Enum.UserInputState.End then
                        Dragging = false
                        if EndConn then
                            EndConn:Disconnect()
                            EndConn = nil
                        end
                    end
                end)
                while Dragging and not Picker.Destroyed and Target.Parent do
                    OnPoint(Input.MousePosition())
                    RunService.RenderStepped:Wait()
                end
            end)
        end

        BindDrag(SatMap, function(MousePos)
            local Pos, Size = SatMap.AbsolutePosition, SatMap.AbsoluteSize
            if Size.X <= 0 or Size.Y <= 0 then
                return
            end
            local NewS = math.clamp((MousePos.X - Pos.X) / Size.X, 0, 1)
            local NewV = 1 - math.clamp((MousePos.Y - Pos.Y) / Size.Y, 0, 1)
            if NewS ~= Picker.Sat or NewV ~= Picker.Vib then
                Picker.Sat, Picker.Vib = NewS, NewV
                Picker:Update()
            end
        end)

        BindDrag(HueBar, function(MousePos)
            local Pos, Size = HueBar.AbsolutePosition, HueBar.AbsoluteSize
            if Size.Y <= 0 then
                return
            end
            local NewH = math.clamp((MousePos.Y - Pos.Y) / Size.Y, 0, 1)
            if NewH ~= Picker.Hue then
                Picker.Hue = NewH
                Picker:Update()
            end
        end)

        if AlphaBar then
            BindDrag(AlphaBar, function(MousePos)
                local Pos, Size = (AlphaBar :: ImageButton).AbsolutePosition, (AlphaBar :: ImageButton).AbsoluteSize
                if Size.Y <= 0 then
                    return
                end
                local NewA = math.clamp((MousePos.Y - Pos.Y) / Size.Y, 0, 1)
                if NewA ~= Picker.Transparency then
                    Picker.Transparency = NewA
                    Picker:Update()
                end
            end)
        end

        Cleanup:Connect(HexBox.FocusLost, function(Enter)
            if not Enter then
                Picker:Display()
                return
            end
            local Ok, Color = pcall(Color3.fromHex, HexBox.Text)
            if Ok and typeof(Color) == "Color3" then
                Picker:SetValueRGB(Color)
            else
                Picker:Display()
            end
        end)

        Cleanup:Connect(RgbBox.FocusLost, function(Enter)
            if not Enter then
                Picker:Display()
                return
            end
            local R, G, B = string.match(RgbBox.Text, "(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
            if R and G and B then
                Picker:SetValueRGB(Color3.fromRGB(math.clamp(tonumber(R) or 0, 0, 255), math.clamp(tonumber(G) or 0, 0, 255), math.clamp(tonumber(B) or 0, 0, 255)))
            else
                Picker:Display()
            end
        end)

        Input.Track(Swatch, {
            Press = function(P)
                if not ParentObj.Disabled then
                    Animator.Press(Swatch, P, 0.9)
                end
            end,
            Click = function()
                if not ParentObj.Disabled then
                    ColorPopup:Toggle()
                end
            end,
            RightClick = function()
                if not ParentObj.Disabled then
                    ContextPopup:Toggle()
                end
            end,
        }, Cleanup)

        function Picker:Destroy()
            if Picker.Destroyed then
                return
            end
            Picker.Destroyed = true
            Cleanup:Clean()
            ColorPopup:Destroy()
            ContextPopup:Destroy()
            Swatch:Destroy()
            if Idx ~= nil then
                Library.Options[Idx] = nil
            end
            if ParentObj.Addons then
                local AddonIdx = table.find(ParentObj.Addons, Picker)
                if AddonIdx then
                    table.remove(ParentObj.Addons, AddonIdx)
                end
            end
        end

        ParentObj.Addons = ParentObj.Addons or {}
        table.insert(ParentObj.Addons, Picker)
        if Idx ~= nil then
            Library.Options[Idx] = Picker
        end

        Picker:Update(true)
        return ParentObj
    end

    return ColorPicker
end

__MODULES["elements/Settings"] = function()
    --[[
        elements/Settings
        Gear icon addon that opens a frosted-glass popover container capable of
        hosting any child elements (toggles, sliders, dropdowns, etc.).
    ]]

    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Popup = __require("overlay/Popup")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Settings = {}
    Settings.ContainerMeta = nil -- assigned by containers/BaseContainer

    function Settings.Create(ParentObj: any, Info: { [string]: any }?)
        if ParentObj.Settings and not ParentObj.Settings.Destroyed then
            return ParentObj.Settings
        end

        local Config = Util.Validate(Info, { Width = 240 })
        local Cleanup = Maid.new()

        local Host: GuiObject = ParentObj.AddonHost or ParentObj.Holder
        local GearBtn = Primitives.IconButton({
            Icon = "ellipsis",
            Size = 22,
            IconSize = 14,
            Filled = false,
            LayoutOrder = 20,
            ZIndex = (Host.ZIndex or 1) + 1,
            Parent = Host,
        })
        Cleanup:Give(GearBtn)

        local Pop = Popup.Create({
            Anchor = GearBtn.Button,
            Size = UDim2.fromOffset(Config.Width or 240, 0),
            Placement = "bottom",
            AutoHeight = true,
            Radius = Primitives.Radius.Card,
            OnToggle = function(Active)
                GearBtn:SetActive(Active)
            end,
        })

        local Body = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 2,
            Parent = Pop.Frame,
        })
        Create.Padding(Body, 10, 10, 10, 10)
        Create.List(Body, Enum.FillDirection.Vertical, 8)

        local Handle = {
            Type = "Settings",
            Parent = ParentObj,
            Container = Body,
            Holder = Body,
            Menu = Pop,
            Elements = {},
            DependencyBoxes = {},
            Width = Config.Width or 240,
            Destroyed = false,
            Maid = Cleanup,
        }

        function Handle:Resize()
            if Pop.Active then
                Pop:Reposition()
            end
        end

        function Handle:SetWidth(Width: number?)
            Handle.Width = Width or 240
            Pop:SetSize(UDim2.fromOffset(Handle.Width, 0))
        end

        function Handle:Open()
            if not ParentObj.Disabled then
                Pop:Open()
            end
        end

        function Handle:Close()
            Pop:Close()
        end

        function Handle:Toggle()
            if Pop.Active then
                Handle:Close()
            else
                Handle:Open()
            end
        end

        function Handle:Update()
            local Disabled = ParentObj.Disabled == true
            GearBtn.Button.Active = not Disabled
            if Disabled then
                Handle:Close()
            end
        end

        function Handle:Destroy()
            if Handle.Destroyed then
                return
            end
            Handle.Destroyed = true
            for Index = #Handle.Elements, 1, -1 do
                local Elem = Handle.Elements[Index]
                if Elem and Elem.Destroy then
                    Elem:Destroy()
                end
            end
            table.clear(Handle.Elements)
            Cleanup:Clean()
            Pop:Destroy()
            if ParentObj.Settings == Handle then
                ParentObj.Settings = nil
            end
        end

        GearBtn.Button.Activated:Connect(function()
            Handle:Toggle()
        end)

        if Settings.ContainerMeta then
            setmetatable(Handle, Settings.ContainerMeta)
        end

        ParentObj.Addons = ParentObj.Addons or {}
        table.insert(ParentObj.Addons, Handle)
        ParentObj.Settings = Handle

        return Handle
    end

    return Settings
end

__MODULES["elements/Addons"] = function()
    --[[
        elements/Addons
        Shared metatable giving Toggles, Labels, Buttons, Inputs and Dropdowns
        fluent :AddKeyPicker / :AddColorPicker / :AddSettings methods.
    ]]

    local KeyPicker = __require("elements/KeyPicker")
    local ColorPicker = __require("elements/ColorPicker")
    local Settings = __require("elements/Settings")

    local Addons = {}

    local Methods = {}

    function Methods:AddKeyPicker(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then
            return self
        end
        return KeyPicker.Create(self, Idx, Info)
    end

    function Methods:AddColorPicker(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then
            return self
        end
        return ColorPicker.Create(self, Idx, Info)
    end

    function Methods:AddSettings(Info: { [string]: any }?)
        if self.Destroyed then
            return nil
        end
        return Settings.Create(self, Info)
    end
    Methods.AddSetting = Methods.AddSettings

    -- Allow direct Library.Toggles[idx]:AddToggle / :AddSlider / etc. by lazily creating Settings popover
    local ForwardedBuilders = {
        "AddToggle",
        "AddCheckbox",
        "AddSlider",
        "AddDropdown",
        "AddInput",
        "AddButton",
        "AddLabel",
        "AddParagraph",
        "AddDivider",
        "AddSegmented",
        "AddList",
        "AddProgressBar",
    }
    for _, MethodName in ForwardedBuilders do
        Methods[MethodName] = function(self: any, ...: any)
            if self.Destroyed then
                return nil
            end
            local Box = self:AddSettings()
            if Box and Box[MethodName] then
                return Box[MethodName](Box, ...)
            end
            return nil
        end
    end

    Addons.Meta = { __index = Methods }
    Addons.Methods = Methods

    function Addons.UpdateAll(Parent: any)
        if not Parent or not Parent.Addons then
            return
        end
        for _, Addon in Parent.Addons do
            if Addon.Update then
                Addon:Update()
            end
        end
    end

    function Addons.DestroyAll(Parent: any)
        if not Parent or not Parent.Addons then
            return
        end
        for Index = #Parent.Addons, 1, -1 do
            local Addon = Parent.Addons[Index]
            if Addon and Addon.Destroy then
                Addon:Destroy()
            end
        end
        table.clear(Parent.Addons)
    end

    return Addons
end

__MODULES["elements/Toggle"] = function()
    --[[
        elements/Toggle
        Frosted liquid-glass Switch (pill track + spring knob) and Checkbox
        (rounded glass square + check icon). Both share identical API and support
        addons (KeyPicker, ColorPicker, Settings), Risky styling, Disabled state,
        Tooltips and DependencyBox updates.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Tooltip = __require("overlay/Tooltip")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Addons = __require("elements/Addons")

    local New = Create.New

    local Toggle = {}

    local DefaultInfo = {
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
    }

    local function CreateToggle(Groupbox: any, Idx: any, Info: { [string]: any }?, Variant: "Switch" | "Checkbox")
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local HasDesc = typeof(Config.Description) == "string" and Config.Description ~= ""
        local Row = New("TextButton", {
            Name = "Toggle_" .. tostring(Idx),
            Active = not Config.Disabled,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, if HasDesc then 40 else 28),
            Visible = Config.Visible,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.Corner(Row, Primitives.Radius.Small)
        Create.Padding(Row, 0, 6, 0, 6)

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(if Variant == "Checkbox" then 28 else 0, if HasDesc then 4 else 0),
            Size = UDim2.new(1, if Variant == "Checkbox" then -28 else -46, if HasDesc then 0 else 1, if HasDesc then 17 else 0),
            Text = Config.Text,
            FontFace = "FontSemi",
            TextColor3 = if Config.Risky then "RedColor" else "FontColor",
            TextSize = 12,
            TextTransparency = 0.2,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Row.ZIndex + 1,
            Parent = Row,
        })

        if HasDesc then
            New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(if Variant == "Checkbox" then 28 else 0, 21),
                Size = UDim2.new(1, if Variant == "Checkbox" then -28 else -46, 0, 14),
                Text = Config.Description,
                FontFace = "FontRegular",
                TextColor3 = "MutedColor",
                TextSize = 10,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = Row.ZIndex + 1,
                Parent = Row,
            })
        end

        -- Right-aligned addon host (sits to the left of the switch, or on the right for checkbox)
        local AddonHost = New("Frame", {
            Name = "Addons",
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.new(1, if Variant == "Switch" then -44 else 0, 0.5, 0),
            Size = UDim2.fromOffset(0, 22),
            ZIndex = Row.ZIndex + 1,
            Parent = Row,
        })
        Create.List(AddonHost, Enum.FillDirection.Horizontal, 5, {
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local SwitchTrack: Frame?
        local SwitchStroke: UIStroke?
        local Knob: Frame?
        local BoxFrame: Frame?
        local BoxStroke: UIStroke?
        local CheckIcon: ImageLabel?

        if Variant == "Switch" then
            SwitchTrack = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.fromScale(1, 0.5),
                Size = UDim2.fromOffset(36, 20),
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = "ControlTransparency",
                ZIndex = Row.ZIndex + 1,
                Parent = Row,
            })
            Create.Corner(SwitchTrack :: Frame, "full")
            Create.Padding(SwitchTrack :: Frame, 2, 2, 2, 2)
            SwitchStroke = Create.Stroke(SwitchTrack :: Frame)

            Knob = New("Frame", {
                BackgroundColor3 = "FontColor",
                Size = UDim2.fromOffset(16, 16),
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                ZIndex = Row.ZIndex + 2,
                Parent = SwitchTrack,
            })
            Create.Corner(Knob :: Frame, "full")
        else
            BoxFrame = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(18, 18),
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = "ControlTransparency",
                ZIndex = Row.ZIndex + 1,
                Parent = Row,
            })
            Create.Corner(BoxFrame :: Frame, Primitives.Radius.Small)
            BoxStroke = Create.Stroke(BoxFrame :: Frame)

            CheckIcon = Icons.Create("check", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(12, 12),
                ImageTransparency = 1,
                ZIndex = Row.ZIndex + 2,
                Parent = BoxFrame,
            })
        end

        local Obj = {
            Type = "Toggle",
            Variant = Variant,
            Idx = Idx,
            Parent = Groupbox,
            Holder = Row,
            TextLabel = Label,
            AddonHost = AddonHost,
            Text = Config.Text,
            Value = Config.Default == true,
            Default = Config.Default == true,
            Risky = Config.Risky == true,
            Disabled = Config.Disabled == true,
            Visible = Config.Visible ~= false,
            Tooltip = Config.Tooltip,
            DisabledTooltip = Config.DisabledTooltip,
            TooltipTable = nil,
            Callback = Config.Callback,
            Changed = Config.Changed,
            Addons = {},
            AnyKeyPickerPicking = false,
            Destroyed = false,
            Maid = Cleanup,
        }

        local Hovered = false
        function Obj:Display()
            if Obj.Destroyed or Library.Unloaded then
                return
            end

            local On = Obj.Value
            local Disabled = Obj.Disabled
            local Accent: Color3 = Theme.Get("AccentColor")
            local Main: Color3 = Theme.Get("MainColor")
            local Outline: Color3 = Theme.Get("OutlineColor")
            local ControlT: number = Theme.Get("ControlTransparency")

            Animator.Tween(Row, {
                BackgroundTransparency = if Hovered and not Disabled then 0.72 else 1,
            }, "Fast")
            Animator.Tween(Label, {
                TextTransparency = if Disabled then 0.65 elseif On or Hovered then 0 else 0.28,
            }, "Fast")

            if Variant == "Switch" and SwitchTrack and SwitchStroke and Knob then
                local TargetPos = if On then UDim2.fromScale(1, 0.5) else UDim2.fromScale(0, 0.5)
                local TargetAnchor = if On then Vector2.new(1, 0.5) else Vector2.new(0, 0.5)
                Animator.Tween(SwitchTrack, {
                    BackgroundColor3 = if On then Accent else Main,
                    BackgroundTransparency = if Disabled then 0.65 else 0,
                }, "Fast")
                SwitchStroke.Transparency = 1
                local Gradient = SwitchTrack:FindFirstChild("AccentGradient") :: UIGradient?
                if Library.AccentGradient and not Gradient then
                    local NewGradient = Instance.new("UIGradient")
                    NewGradient.Name = "AccentGradient"
                    NewGradient.Parent = SwitchTrack
                    Gradient = NewGradient
                end
                if Gradient then
                    Gradient.Enabled = On and Library.AccentGradient ~= nil
                    if Gradient.Enabled then
                        Gradient.Color = ColorSequence.new(Accent, Library.AccentGradient)
                        -- the gradient multiplies the fill, so the fill goes white
                        Animator.Tween(SwitchTrack, { BackgroundColor3 = Color3.new(1, 1, 1) }, "Fast")
                    end
                end
                Animator.Tween(Knob, {
                    AnchorPoint = TargetAnchor,
                    Position = TargetPos,
                    BackgroundColor3 = if On then Theme.Get("WhiteColor") else Theme.Get("MutedColor"),
                    BackgroundTransparency = if Disabled then 0.5 else 0,
                }, "Bounce")
            elseif BoxFrame and BoxStroke and CheckIcon then
                Animator.Tween(BoxFrame, {
                    BackgroundColor3 = if On then Accent else Main,
                    BackgroundTransparency = if Disabled then 0.7 elseif On then 0.05 else ControlT,
                }, "Bounce")
                BoxStroke.Transparency = 1
                Animator.Tween(CheckIcon, {
                    ImageColor3 = Util.Contrast(Accent),
                    ImageTransparency = if On then (if Disabled then 0.5 else 0) else 1,
                }, "Fast")
            end
        end

        function Obj:UpdateColors()
            Obj:Display()
        end

        function Obj:OnChanged(Callback: (boolean) -> ())
            Obj.Changed = Callback
        end

        function Obj:SetValue(Value: boolean)
            local NewVal = Value == true
            Obj.Value = NewVal
            Obj:Display()

            for _, Addon in Obj.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = NewVal
                    Addon:Update()
                end
            end

            if not Obj.Disabled and Library.UpdateDependencyBoxes then
                Library:UpdateDependencyBoxes()
            end

            if not Obj.Disabled and not Obj.AnyKeyPickerPicking then
                Util.SafeCall(Obj.Callback, NewVal)
                Util.SafeCall(Obj.Changed, NewVal)
            end
        end

        function Obj:SetDisabled(Disabled: boolean)
            Obj.Disabled = Disabled == true
            Row.Active = not Obj.Disabled
            if Obj.TooltipTable then
                Obj.TooltipTable.Disabled = Obj.Disabled
            end
            Addons.UpdateAll(Obj)
            Obj:Display()
            if Library.UpdateDependencyBoxes then
                Library:UpdateDependencyBoxes()
            end
        end

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Row.Visible = Obj.Visible
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        function Obj:SetText(Text: string)
            Obj.Text = tostring(Text)
            Label.Text = Obj.Text
        end

        function Obj:Destroy()
            if Obj.Destroyed then
                return
            end
            Obj.Destroyed = true
            Addons.DestroyAll(Obj)
            if Obj.TooltipTable then
                Obj.TooltipTable:Destroy()
            end
            Cleanup:Clean()
            Row:Destroy()

            local ElemIdx = table.find(Groupbox.Elements, Obj)
            if ElemIdx then
                table.remove(Groupbox.Elements, ElemIdx)
            end
            if Idx ~= nil then
                Library.Toggles[Idx] = nil
            end
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        Input.Track(Row, {
            Hover = function(H)
                Hovered = H
                Obj:Display()
            end,
            Press = function(P)
                if not Obj.Disabled then
                    if SwitchTrack then
                        Animator.Press(SwitchTrack, P, 0.92)
                        if Knob then
                            Animator.Tween(Knob, { Size = UDim2.fromOffset(if P then 22 else 16, 16) }, if P then "Fast" else "Spring")
                        end
                    elseif BoxFrame then
                        Animator.Press(BoxFrame, P, 0.9)
                    end
                end
            end,
            Click = function()
                if not Obj.Disabled then
                    Obj:SetValue(not Obj.Value)
                end
            end,
        }, Cleanup)

        Cleanup:Give(Theme.OnUpdate(function()
            Obj:Display()
        end))

        if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
            Obj.TooltipTable = Tooltip.Attach(Row, Obj.Tooltip, Obj.DisabledTooltip)
            Obj.TooltipTable.Disabled = Obj.Disabled
        end

        setmetatable(Obj, Addons.Meta)
        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then
            Library.Toggles[Idx] = Obj
        end

        Obj:Display()
        if Groupbox.Resize then
            Groupbox:Resize()
        end

        return Obj
    end

    function Toggle.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
        if Library.ForceCheckbox then
            return CreateToggle(Groupbox, Idx, Info, "Checkbox")
        end
        return CreateToggle(Groupbox, Idx, Info, "Switch")
    end

    function Toggle.CreateCheckbox(Groupbox: any, Idx: any, Info: { [string]: any }?)
        return CreateToggle(Groupbox, Idx, Info, "Checkbox")
    end

    return Toggle
end

__MODULES["elements/Button"] = function()
    --[[
        elements/Button
        Frosted glass action button supporting:
          - Icon + optional frosted Badge pill (SetBadge)
          - DoubleClick confirmation with customizable ConfirmText
          - HoldTime (hold-to-trigger with smooth animated fill bar)
          - Cooldown / Timeout (post-click countdown label + draining bar)
          - Loading state (SetLoading with spinning loader icon)
          - Risky styling, Disabled state, Tooltips
          - SubButton (split row via Button:AddButton)
          - KeyPicker ("Press") & Settings addons
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Tooltip = __require("overlay/Tooltip")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Addons = __require("elements/Addons")

    local New = Create.New
    local RunService = Services.RunService

    local Button = {}

    local function ParseArgs(...: any): { [string]: any }
        local First, Second = select(1, ...), select(2, ...)
        local Info: { [string]: any } = {}
        if typeof(First) == "table" or typeof(Second) == "table" then
            local Params = if typeof(First) == "table" then First else Second
            Info.Text = Params.Text or ""
            Info.Func = Params.Func or Params.Callback or function() end
            Info.DoubleClick = Params.DoubleClick == true
            Info.ConfirmText = Params.ConfirmText or "Confirm?"
            Info.HoldTime = tonumber(Params.HoldTime or Params.HoldDuration) or 0
            Info.Cooldown = tonumber(Params.Cooldown or Params.Timeout) or 0
            Info.Badge = Params.Badge
            Info.Icon = Params.Icon or Params.IconName
            Info.Tooltip = Params.Tooltip
            Info.DisabledTooltip = Params.DisabledTooltip
            Info.Risky = Params.Risky == true
            Info.Disabled = Params.Disabled == true
            Info.Visible = if typeof(Params.Visible) == "boolean" then Params.Visible else true
            Info.Idx = if typeof(Second) == "table" then First else nil
        else
            Info.Text = First or ""
            Info.Func = Second or function() end
            Info.DoubleClick = false
            Info.ConfirmText = "Confirm?"
            Info.HoldTime = 0
            Info.Cooldown = 0
            Info.Visible = true
            Info.Idx = select(3, ...)
        end
        return Info
    end

    local function BuildOne(Groupbox: any, Holder: Frame, Info: { [string]: any }, IsSub: boolean)
        local Cleanup = Maid.new()

        local Base = New("TextButton", {
            Name = if IsSub then "SubButton" else "Button",
            Active = not Info.Disabled,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            LayoutOrder = if IsSub then 2 else 0,
            Size = UDim2.fromScale(1, 1),
            ClipsDescendants = true,
            Visible = Info.Visible ~= false,
            ZIndex = (Holder.ZIndex or 1) + 1,
            Parent = Holder,
        })
        Create.Corner(Base, Primitives.Radius.Control)
        local Stroke = Create.Stroke(Base)

        -- Progress fill overlay (used by HoldTime and Cooldown) — rounded to fit button
        local ProgressFill = New("Frame", {
            Name = "ProgressFill",
            BackgroundColor3 = if Info.Risky then "DestructiveColor" else "AccentColor",
            BackgroundTransparency = 0.72,
            Size = UDim2.fromScale(0, 1),
            Visible = false,
            ZIndex = Base.ZIndex + 1,
            Parent = Base,
        })
        Create.Corner(ProgressFill, Primitives.Radius.Control)

        -- Inset rounded bottom progress bar (fits cleanly inside button corners)
        local ProgressTrack = New("Frame", {
            Name = "ProgressTrack",
            AnchorPoint = Vector2.new(0.5, 1),
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 1, -2),
            Size = UDim2.new(1, -12, 0, 2),
            ClipsDescendants = true,
            ZIndex = Base.ZIndex + 3,
            Parent = Base,
        })
        local ProgressLine = New("Frame", {
            Name = "ProgressLine",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            BackgroundColor3 = if Info.Risky then "RedColor" else "AccentColor",
            Size = UDim2.new(0, 0, 1, 0),
            Visible = false,
            ZIndex = Base.ZIndex + 3,
            Parent = ProgressTrack,
        })
        Create.Corner(ProgressLine, "full")

        local Content = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0, 1),
            ZIndex = Base.ZIndex + 2,
            Parent = Base,
        })
        Create.List(Content, Enum.FillDirection.Horizontal, 6, {
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local IconImg = Icons.Create(Info.Icon, {
            Size = UDim2.fromOffset(14, 14),
            Visible = Info.Icon ~= nil,
            ImageColor3 = if Info.Risky then "RedColor" else "FontColor",
            ZIndex = Base.ZIndex + 2,
            Parent = Content,
        })

        local SpinnerImg = Icons.Create("loader-2", {
            Size = UDim2.fromOffset(14, 14),
            Visible = false,
            ImageColor3 = "AccentColor",
            ZIndex = Base.ZIndex + 2,
            Parent = Content,
        })

        local Label = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = Info.Text,
            FontFace = "FontSemi",
            TextColor3 = if Info.Risky then "RedColor" else "FontColor",
            TextSize = 12,
            Visible = Info.Text ~= "",
            LayoutOrder = 1,
            ZIndex = Base.ZIndex + 2,
            Parent = Content,
        })

        -- Optional frosted pill badge (e.g. "HOLD", "NEW", "3s")
        local DefaultBadge = Info.Badge
        if DefaultBadge == nil and Info.HoldTime > 0 then
            DefaultBadge = string.format("HOLD %.1fs", Info.HoldTime)
        end

        local BadgePill = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(0, 16),
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = 0.45,
            Visible = DefaultBadge ~= nil and DefaultBadge ~= "",
            ZIndex = Base.ZIndex + 2,
            Parent = Base,
        })
        Create.Corner(BadgePill, "full")
        Create.Padding(BadgePill, 0, 6, 0, 6)
        local BadgeLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromScale(0, 1),
            Text = tostring(DefaultBadge or ""),
            FontFace = "FontBold",
            TextSize = 9,
            TextTransparency = 0.2,
            ZIndex = Base.ZIndex + 3,
            Parent = BadgePill,
        })

        local Obj = {
            Type = if IsSub then "SubButton" else "Button",
            Idx = Info.Idx,
            Parent = Groupbox,
            Holder = Holder,
            Base = Base,
            Label = Label,
            TextLabel = Label,
            AddonHost = Holder,
            Text = Info.Text,
            Func = Info.Func,
            DoubleClick = Info.DoubleClick == true,
            ConfirmText = Info.ConfirmText,
            HoldTime = Info.HoldTime,
            Cooldown = Info.Cooldown,
            Badge = DefaultBadge,
            Icon = Info.Icon,
            Risky = Info.Risky == true,
            Disabled = Info.Disabled == true,
            Loading = false,
            OnCooldown = false,
            Visible = Info.Visible ~= false,
            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,
            Addons = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        local Hovered = false
        local Confirming = false
        local Holding = false
        local StopSpin: (() -> ())?

        local function IsBlocked(): boolean
            return Obj.Disabled or Obj.Loading or Obj.OnCooldown
        end

        function Obj:UpdateColors()
            if Obj.Destroyed or Library.Unloaded then
                return
            end
            local Blocked = IsBlocked()
            local BaseT: number = Theme.Get("ControlTransparency")
            local Fill: Color3 = if Confirming then Theme.Get("AccentColor") else Theme.Get("MainColor")
            local TextCol: Color3 = if Confirming
                then Util.Contrast(Fill)
                elseif Obj.Risky then Theme.Get("RedColor")
                else Theme.Get("FontColor")

            Animator.Tween(Base, {
                Position = UDim2.fromOffset(0, if (Hovered and not Blocked) then -2 else 0),
                BackgroundColor3 = Fill,
                BackgroundTransparency = if Blocked then 0.72 elseif Confirming then 0.08 elseif Hovered or Holding then math.max(BaseT - 0.16, 0) else BaseT,
            }, "Bounce")
            Stroke.Transparency = if Library.HoverOutline and Hovered and not Blocked then 0.35 else 1
            Animator.Tween(Label, {
                TextColor3 = TextCol,
                TextTransparency = if Blocked then 0.55 elseif Hovered or Confirming or Holding then 0 else 0.12,
            }, "Fast")
            Animator.Tween(IconImg, {
                ImageColor3 = TextCol,
                ImageTransparency = if Blocked then 0.55 elseif Hovered or Confirming or Holding then 0 else 0.12,
            }, "Fast")
            ProgressFill.BackgroundColor3 = if Obj.Risky then Theme.Get("DestructiveColor") else Theme.Get("AccentColor")
            ProgressLine.BackgroundColor3 = if Obj.Risky then Theme.Get("RedColor") else Theme.Get("AccentColor")
        end

        local function StartCooldown()
            if Obj.Cooldown <= 0 then
                return
            end
            Obj.OnCooldown = true
            Base.Active = false
            ProgressFill.Visible = true
            ProgressLine.Visible = true
            ProgressFill.Size = UDim2.fromScale(1, 1)
            ProgressLine.Size = UDim2.new(1, 0, 0, 2)
            Obj:UpdateColors()

            local Start = os.clock()
            local Duration = Obj.Cooldown
            task.spawn(function()
                while Obj.OnCooldown and not Obj.Destroyed do
                    local Elapsed = os.clock() - Start
                    local Remaining = Duration - Elapsed
                    if Remaining <= 0 then
                        break
                    end
                    local Ratio = math.clamp(Remaining / Duration, 0, 1)
                    ProgressFill.Size = UDim2.fromScale(Ratio, 1)
                    ProgressLine.Size = UDim2.new(Ratio, 0, 0, 2)
                    Label.Text = string.format("%s (%.1fs)", Obj.Text, Remaining)
                    RunService.RenderStepped:Wait()
                end
                if Obj.Destroyed then
                    return
                end
                Obj.OnCooldown = false
                Base.Active = not Obj.Disabled
                ProgressFill.Visible = false
                ProgressLine.Visible = false
                Label.Text = Obj.Text
                Obj:UpdateColors()
            end)
        end

        local function TriggerAction()
            StartCooldown()
            Util.SafeCall(Obj.Func, Obj)
        end

        local ConfirmToken = 0
        local function HandleClick()
            if IsBlocked() or Obj.HoldTime > 0 then
                return
            end
            if Obj.DoubleClick then
                if not Confirming then
                    Confirming = true
                    ConfirmToken += 1
                    local Token = ConfirmToken
                    Label.Text = Obj.ConfirmText
                    Label.Visible = true
                    IconImg.Visible = false
                    Obj:UpdateColors()
                    task.delay(1.4, function()
                        if Token == ConfirmToken and Confirming and not Obj.Destroyed then
                            Confirming = false
                            Label.Text = Obj.Text
                            Label.Visible = Obj.Text ~= ""
                            IconImg.Visible = Obj.Icon ~= nil
                            Obj:UpdateColors()
                        end
                    end)
                    return
                end
                Confirming = false
                ConfirmToken += 1
                Label.Text = Obj.Text
                Label.Visible = Obj.Text ~= ""
                IconImg.Visible = Obj.Icon ~= nil
                Obj:UpdateColors()
            end
            TriggerAction()
        end

        -- Hold-to-confirm logic
        local HoldToken = 0
        local function BeginHold()
            if IsBlocked() or Obj.HoldTime <= 0 or Holding then
                return
            end
            Holding = true
            HoldToken += 1
            local Token = HoldToken
            ProgressFill.Visible = true
            ProgressLine.Visible = true
            ProgressFill.Size = UDim2.fromScale(0, 1)
            ProgressLine.Size = UDim2.new(0, 0, 0, 2)
            Obj:UpdateColors()

            local Start = os.clock()
            local Duration = Obj.HoldTime
            task.spawn(function()
                while Holding and Token == HoldToken and not Obj.Destroyed do
                    local Ratio = math.clamp((os.clock() - Start) / Duration, 0, 1)
                    ProgressFill.Size = UDim2.fromScale(Ratio, 1)
                    ProgressLine.Size = UDim2.new(Ratio, 0, 0, 2)
                    if Ratio >= 1 then
                        Holding = false
                        ProgressFill.Visible = false
                        ProgressLine.Visible = false
                        Obj:UpdateColors()
                        TriggerAction()
                        return
                    end
                    RunService.RenderStepped:Wait()
                end
            end)
        end

        local function CancelHold()
            if not Holding then
                return
            end
            Holding = false
            HoldToken += 1
            Animator.Tween(ProgressFill, { Size = UDim2.fromScale(0, 1) }, "Fast")
            Animator.Tween(ProgressLine, { Size = UDim2.new(0, 0, 0, 2) }, "Fast")
            task.delay(0.14, function()
                if not Holding and not Obj.OnCooldown and not Obj.Destroyed then
                    ProgressFill.Visible = false
                    ProgressLine.Visible = false
                end
            end)
            Obj:UpdateColors()
        end

        Input.Track(Base, {
            Hover = function(H)
                Hovered = H
                if not H then
                    CancelHold()
                end
                Obj:UpdateColors()
            end,
            Press = function(P)
                if not IsBlocked() then
                    Animator.Press(Base, P, 0.96)
                    if Obj.HoldTime > 0 then
                        if P then BeginHold() else CancelHold() end
                    end
                elseif not P then
                    CancelHold()
                end
            end,
            Click = HandleClick,
        }, Cleanup)

        Cleanup:Give(Theme.OnUpdate(function()
            Obj:UpdateColors()
        end))

        function Obj:SetDisabled(Disabled: boolean)
            Obj.Disabled = Disabled == true
            Base.Active = not IsBlocked()
            if Obj.TooltipTable then
                Obj.TooltipTable.Disabled = Obj.Disabled
            end
            Addons.UpdateAll(Obj)
            Obj:UpdateColors()
        end

        function Obj:SetLoading(Loading: boolean, LoadingText: string?)
            Obj.Loading = Loading == true
            Base.Active = not IsBlocked()
            if StopSpin then
                StopSpin()
                StopSpin = nil
            end
            if Obj.Loading then
                IconImg.Visible = false
                SpinnerImg.Visible = true
                StopSpin = Animator.Spin(SpinnerImg, 0.9)
                if LoadingText then
                    Label.Text = LoadingText
                end
            else
                SpinnerImg.Visible = false
                IconImg.Visible = Obj.Icon ~= nil
                Label.Text = Obj.Text
            end
            Obj:UpdateColors()
        end

        function Obj:SetBadge(Text: string?)
            Obj.Badge = Text
            local Show = typeof(Text) == "string" and Text ~= ""
            BadgeLabel.Text = Text or ""
            BadgePill.Visible = Show
        end

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            if IsSub then
                Base.Visible = Obj.Visible
            else
                Holder.Visible = Obj.Visible
            end
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        function Obj:SetText(Text: string)
            Obj.Text = tostring(Text)
            if not Confirming and not Obj.Loading and not Obj.OnCooldown then
                Label.Text = Obj.Text
                Label.Visible = Obj.Text ~= ""
            end
        end

        function Obj:SetIcon(Icon: any)
            Obj.Icon = Icon
            Icons.Apply(IconImg, Icon)
            IconImg.Visible = Icon ~= nil and not Confirming and not Obj.Loading
        end

        function Obj:Trigger()
            if not IsBlocked() then
                TriggerAction()
            end
        end

        Cleanup:Give(function()
            if StopSpin then
                StopSpin()
                StopSpin = nil
            end
        end)

        if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
            Obj.TooltipTable = Tooltip.Attach(Base, Obj.Tooltip, Obj.DisabledTooltip)
            Obj.TooltipTable.Disabled = Obj.Disabled
        end

        Obj.AddKeyPicker = Addons.Methods.AddKeyPicker
        Obj.AddSettings = Addons.Methods.AddSettings

        if Info.Idx ~= nil then
            Library.Buttons[Info.Idx] = Obj
        else
            table.insert(Library.Buttons, Obj)
        end

        Obj:UpdateColors()
        return Obj
    end

    function Button.Create(Groupbox: any, ...: any)
        local Info = ParseArgs(...)

        local Holder = New("Frame", {
            Name = "ButtonRow",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 32),
            Visible = Info.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.List(Holder, Enum.FillDirection.Horizontal, 6, {
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local Primary = BuildOne(Groupbox, Holder, Info, false)

        function Primary:AddButton(...: any)
            local SubInfo = ParseArgs(...)
            local Sub = BuildOne(Groupbox, Holder, SubInfo, true)
            Primary.SubButton = Sub

            function Sub:Destroy()
                if Sub.Destroyed then return end
                Sub.Destroyed = true
                Addons.DestroyAll(Sub)
                if Sub.TooltipTable then Sub.TooltipTable:Destroy() end
                Sub.Maid:Clean()
                Sub.Base:Destroy()
                if SubInfo.Idx ~= nil then Library.Buttons[SubInfo.Idx] = nil end
            end

            return Sub
        end

        function Primary:Destroy()
            if Primary.Destroyed then return end
            Primary.Destroyed = true
            if Primary.SubButton then Primary.SubButton:Destroy() end
            Addons.DestroyAll(Primary)
            if Primary.TooltipTable then Primary.TooltipTable:Destroy() end
            Primary.Maid:Clean()
            Holder:Destroy()

            local ElemIdx = table.find(Groupbox.Elements, Primary)
            if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
            if Info.Idx ~= nil then Library.Buttons[Info.Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        table.insert(Groupbox.Elements, Primary)
        if Groupbox.Resize then Groupbox:Resize() end

        return Primary
    end

    return Button
end

__MODULES["elements/Slider"] = function()
    --[[
        elements/Slider
        Original Pluto iPhone / macOS Control Center Capsule Slider:
          - Thick 16px full-pill track that smoothly bounces to 19px while dragging
          - 3-stop accent gradient pill Fill wrapping an embedded circular white iOS knob
          - Interactive clickable ValuePill -> inline numeric TextBox (works on PC & Mobile)
          - Bouncy Back.Out animations + zero harsh borders
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Tooltip = __require("overlay/Tooltip")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local Slider = {}

    local DefaultInfo = {
        Text = "Slider",
        Description = nil,
        Default = 0,
        Min = 0,
        Max = 100,
        Rounding = 0,
        Prefix = "",
        Suffix = "",
        HideMax = false,
        Compact = false,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
        DisabledTooltip = nil,
        Callback = function() end,
    }

    function Slider.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local TrackBaseH = 16
        local TrackActiveH = 19

        local Holder = New("Frame", {
            Name = "Slider_" .. tostring(Idx),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = Config.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.List(Holder, Enum.FillDirection.Vertical, 5)

        local TopRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            LayoutOrder = 0,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local TitleLabel = New("TextLabel", {
            Position = UDim2.fromOffset(0, 2),
            Size = UDim2.new(1, -78, 0, 16),
            Text = Config.Text,
            FontFace = "FontMedium",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = TopRow.ZIndex + 1,
            Parent = TopRow,
        })

        -- Interactive clickable ValuePill + inline numeric TextBox
        local ValuePill = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(0, 20),
            Text = "",
            ZIndex = TopRow.ZIndex + 1,
            Parent = TopRow,
        })
        Create.Corner(ValuePill, 6)
        Create.Padding(ValuePill, 0, 7, 0, 7)

        local ValueLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 20),
            Text = "",
            FontFace = "FontSemi",
            TextColor3 = "FontColor",
            TextSize = 11,
            ZIndex = ValuePill.ZIndex + 1,
            Parent = ValuePill,
        })

        local ValueInput = New("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = "BackgroundColor",
            ClearTextOnFocus = false,
            FontFace = "FontSemi",
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(66, 20),
            Text = "",
            TextColor3 = "FontColor",
            TextSize = 11,
            Visible = false,
            ZIndex = TopRow.ZIndex + 4,
            Parent = TopRow,
        })
        Create.Corner(ValueInput, 6)

        if typeof(Config.Description) == "string" and Config.Description ~= "" then
            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.fromScale(1, 0),
                Text = Config.Description,
                FontFace = "FontRegular",
                TextColor3 = "MutedColor",
                TextSize = 10,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 1,
                ZIndex = Holder.ZIndex + 1,
                Parent = Holder,
            })
        end

        local TrackHit = New("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 22),
            Text = "",
            LayoutOrder = 2,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local Track = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            ClipsDescendants = true,
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.new(1, 0, 0, TrackBaseH),
            ZIndex = TrackHit.ZIndex + 1,
            Parent = TrackHit,
        })
        Create.Corner(Track, "full")

        local Fill = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.new(0, TrackBaseH, 1, 0),
            ZIndex = Track.ZIndex + 1,
            Parent = Track,
        })
        Create.Corner(Fill, "full")

        local function MakeAccentSequence(): ColorSequence
            local Base: Color3 = Theme.Get("AccentColor")
            if Library.AccentGradient then
                return ColorSequence.new(Base, Library.AccentGradient)
            end
            local DarkEnd = Base:Lerp(Color3.new(0, 0, 0), 0.34)
            local LightEnd = Base:Lerp(Color3.new(1, 1, 1), 0.22)
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, DarkEnd),
                ColorSequenceKeypoint.new(0.55, Base),
                ColorSequenceKeypoint.new(1, LightEnd),
            })
        end

        local FillGrad = New("UIGradient", {
            Color = MakeAccentSequence(),
            Parent = Fill,
        })

        -- Embedded circular white iOS knob nested flush inside the right cap of Fill
        local SliderKnob = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.new(1, -1.5, 0.5, 0),
            Size = UDim2.new(0, TrackBaseH - 3, 1, -3),
            ZIndex = Fill.ZIndex + 2,
            Parent = Fill,
        })
        Create.Corner(SliderKnob, "full")
        New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = SliderKnob })

        local Clamped = Util.Round(math.clamp(Config.Default, Config.Min, Config.Max), Config.Rounding)
        local Obj = {
            Type = "Slider",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            TextLabel = TitleLabel,
            Text = Config.Text,
            Description = Config.Description,
            Value = Clamped,
            Default = Clamped,
            Min = Config.Min,
            Max = Config.Max,
            Rounding = Config.Rounding,
            Prefix = Config.Prefix,
            Suffix = Config.Suffix,
            Disabled = Config.Disabled == true,
            Visible = Config.Visible ~= false,
            Callback = Config.Callback,
            Changed = nil :: ((number) -> ())?,
            Destroyed = false,
            Maid = Cleanup,
        }

        local Dragging = false

        local function FormatNum(N: number): string
            if Obj.Rounding <= 0 then
                return tostring(math.floor(N + 0.5))
            end
            return string.format("%." .. tostring(Obj.Rounding) .. "f", N)
        end

        local function Paint(Instant: boolean?)
            if Obj.Destroyed or Library.Unloaded then return end
            local Span = math.max(1e-6, Obj.Max - Obj.Min)
            local Ratio = math.clamp((Obj.Value - Obj.Min) / Span, 0, 1)
            local H = if Dragging then TrackActiveH else TrackBaseH
            local TargetSize = UDim2.new(Ratio, math.floor((1 - Ratio) * H), 1, 0)

            ValueLabel.Text = Obj.Prefix .. FormatNum(Obj.Value) .. Obj.Suffix
            TitleLabel.TextTransparency = if Obj.Disabled then 0.55 else 0

            if Instant or Dragging then
                Fill.Size = TargetSize
            else
                Animator.Tween(Fill, { Size = TargetSize }, "Bounce")
            end

            FillGrad.Color = MakeAccentSequence()
        end

        function Obj:SetValue(Val: number)
            local Num = tonumber(Val)
            if not Num then return end
            local Next = Util.Round(math.clamp(Num, Obj.Min, Obj.Max), Obj.Rounding)
            if Next == Obj.Value then
                Paint(false)
                return
            end
            Obj.Value = Next
            Paint(false)
            Util.SafeCall(Obj.Callback, Obj.Value)
            if Obj.Changed then Util.SafeCall(Obj.Changed, Obj.Value) end
            if Library.UpdateDependencyBoxes then Library:UpdateDependencyBoxes() end
        end

        function Obj:OnChanged(Cb: (number) -> ()) Obj.Changed = Cb end
        function Obj:SetDisabled(D: boolean) Obj.Disabled = D == true; Paint(true) end
        function Obj:SetVisible(V: boolean)
            Obj.Visible = V == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end
        function Obj:SetText(T: string) Obj.Text = tostring(T); TitleLabel.Text = Obj.Text end
        function Obj:SetMin(M: number) Obj.Min = M; Obj:SetValue(Obj.Value) end
        function Obj:SetMax(M: number) Obj.Max = M; Obj:SetValue(Obj.Value) end
        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            Holder:Destroy()
            local i = table.find(Groupbox.Elements, Obj)
            if i then table.remove(Groupbox.Elements, i) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        local function UpdateFromX(X: number)
            local Left = Track.AbsolutePosition.X
            local Width = math.max(1, Track.AbsoluteSize.X)
            local T = math.clamp((X - Left) / Width, 0, 1)
            Obj:SetValue(Obj.Min + (Obj.Max - Obj.Min) * T)
        end

        Cleanup:Give(TrackHit.InputBegan:Connect(function(I: InputObject)
            if Obj.Disabled or not Input.IsClick(I) then return end
            Dragging = true
            Animator.Tween(Track, { Size = UDim2.new(1, 0, 0, TrackActiveH) }, "Bounce")
            UpdateFromX(I.Position.X)
        end))

        Cleanup:Give(UserInputService.InputChanged:Connect(function(I: InputObject)
            if Dragging and Input.IsMove(I) then
                UpdateFromX(I.Position.X)
            end
        end))

        Cleanup:Give(UserInputService.InputEnded:Connect(function(I: InputObject)
            if Dragging and (I.UserInputType == Enum.UserInputType.MouseButton1 or I.UserInputType == Enum.UserInputType.Touch) then
                Dragging = false
                Animator.Tween(Track, { Size = UDim2.new(1, 0, 0, TrackBaseH) }, "Bounce")
                Paint(false)
            end
        end))

        -- Click ValuePill to type exact number inline
        Cleanup:Give(ValuePill.MouseButton1Click:Connect(function()
            if Obj.Disabled then return end
            ValuePill.Visible = false
            ValueInput.Visible = true
            ValueInput.Text = FormatNum(Obj.Value)
            ValueInput:CaptureFocus()
        end))

        Cleanup:Give(ValueInput.FocusLost:Connect(function()
            local Parsed = tonumber(ValueInput.Text)
            if Parsed then Obj:SetValue(Parsed) end
            ValueInput.Visible = false
            ValuePill.Visible = true
        end))

        if Config.Tooltip or Config.DisabledTooltip then
            Cleanup:Give(Tooltip.Attach(TrackHit, Config.Tooltip, Config.DisabledTooltip, function() return Obj.Disabled end))
        end
        Cleanup:Give(Theme.OnUpdate(function() Paint(true) end))

        Paint(true)
        if Idx ~= nil then Library.Options[Idx] = Obj end
        table.insert(Groupbox.Elements, Obj)
        if Groupbox.Resize then Groupbox:Resize() end

        return Obj
    end

    return Slider
end

__MODULES["elements/Input"] = function()
    --[[
        elements/Input
        Frosted glass text field with animated accent focus stroke, optional
        numeric filtering, MaxLength, AllowEmpty/EmptyReset, VerifyValue, Finished
        mode and Settings addon.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Tooltip = __require("overlay/Tooltip")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Addons = __require("elements/Addons")

    local New = Create.New

    local InputElement = {}

    local DefaultInfo = {
        Text = "Input",
        Default = "",
        Finished = false,
        Numeric = false,
        ClearTextOnFocus = true,
        ClearTextOnBlur = false,
        Placeholder = "",
        AllowEmpty = true,
        EmptyReset = "---",
        MaxLength = nil,
        VerifyValue = nil,
        Callback = function() end,
        Changed = function() end,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
        DisabledTooltip = nil,
    }

    function InputElement.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        if typeof(Config.VerifyValue) == "function" then
            Config.Finished = true
        end
        local Cleanup = Maid.new()

        local HasTitle = typeof(Config.Text) == "string" and Config.Text ~= ""
        local Holder = New("Frame", {
            Name = "Input_" .. tostring(Idx),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, if HasTitle then 50 else 30),
            Visible = Config.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })

        local Label = New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            Text = Config.Text or "",
            FontFace = "FontMedium",
            TextSize = 13,
            TextTransparency = 0.15,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = HasTitle,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local FieldRow = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 30),
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.List(FieldRow, Enum.FillDirection.Horizontal, 6, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local Box = New("TextBox", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            ClearTextOnFocus = not Config.Disabled and Config.ClearTextOnFocus,
            PlaceholderText = Config.Placeholder or "",
            Size = UDim2.fromScale(1, 1),
            Text = tostring(Config.Default or ""),
            TextEditable = not Config.Disabled,
            FontFace = "FontRegular",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClipsDescendants = true,
            ZIndex = FieldRow.ZIndex + 1,
            Parent = FieldRow,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Box })
        Create.Corner(Box, Primitives.Radius.Control)
        Create.Padding(Box, 0, 10, 0, 10)
        local Stroke = Create.Stroke(Box)

        local Obj = {
            Type = "Input",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            Label = Label,
            Container = Box,
            AddonHost = FieldRow,
            Text = Config.Text,
            Value = tostring(Config.Default or ""),
            Default = tostring(Config.Default or ""),
            Finished = Config.Finished == true,
            Numeric = Config.Numeric == true,
            ClearTextOnFocus = Config.ClearTextOnFocus == true,
            ClearTextOnBlur = Config.ClearTextOnBlur == true,
            Placeholder = Config.Placeholder or "",
            AllowEmpty = Config.AllowEmpty ~= false,
            EmptyReset = Config.EmptyReset or "---",
            MaxLength = Config.MaxLength,
            VerifyValue = Config.VerifyValue,
            Disabled = Config.Disabled == true,
            Visible = Config.Visible ~= false,
            Tooltip = Config.Tooltip,
            DisabledTooltip = Config.DisabledTooltip,
            TooltipTable = nil,
            Callback = Config.Callback,
            Changed = Config.Changed,
            Addons = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        local Focused = false
        function Obj:UpdateColors()
            if Obj.Destroyed or Library.Unloaded then
                return
            end
            local Disabled = Obj.Disabled
            Label.TextTransparency = if Disabled then 0.65 else 0.15
            Box.TextTransparency = if Disabled then 0.65 else 0
            Animator.Tween(Box, {
                BackgroundTransparency = if Disabled then 0.72 elseif Focused then math.max(Theme.Get("ControlTransparency") - 0.18, 0) else Theme.Get("ControlTransparency"),
            }, "Fast")
            Animator.Tween(Stroke, {
                Color = if Focused and not Disabled then Theme.Get("AccentColor") else Theme.Get("OutlineColor"),
                Transparency = if Disabled then 0.75 elseif Focused then 0.15 else Theme.Get("StrokeTransparency"),
            }, "Fast")
        end

        function Obj:OnChanged(Callback: (string) -> ())
            Obj.Changed = Callback
        end

        function Obj:SetValue(Raw: any)
            local Text = tostring(Raw or "")
            if not Obj.AllowEmpty and Util.Trim(Text) == "" then
                Text = Obj.EmptyReset
            end
            if typeof(Obj.MaxLength) == "number" and #Text > Obj.MaxLength then
                Text = string.sub(Text, 1, Obj.MaxLength)
            end
            if Obj.Numeric and #Text > 0 and tonumber(Text) == nil then
                Text = Obj.Value
            end
            if typeof(Obj.VerifyValue) == "function" and Text ~= Obj.EmptyReset and Obj.VerifyValue(Text) ~= true then
                Text = Obj.EmptyReset
            end

            Obj.Value = Text
            if Box.Text ~= Text then
                Box.Text = Text
            end

            if not Obj.Disabled then
                Util.SafeCall(Obj.Callback, Obj.Value)
                Util.SafeCall(Obj.Changed, Obj.Value)
            end
        end

        function Obj:SetDisabled(Disabled: boolean)
            Obj.Disabled = Disabled == true
            Box.TextEditable = not Obj.Disabled
            Box.ClearTextOnFocus = not Obj.Disabled and Obj.ClearTextOnFocus
            if Obj.TooltipTable then
                Obj.TooltipTable.Disabled = Obj.Disabled
            end
            Addons.UpdateAll(Obj)
            Obj:UpdateColors()
        end

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        function Obj:SetText(Text: string)
            Obj.Text = tostring(Text)
            Label.Text = Obj.Text
            local Show = Obj.Text ~= ""
            Label.Visible = Show
            Holder.Size = UDim2.new(1, 0, 0, if Show then 50 else 30)
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        function Obj:Destroy()
            if Obj.Destroyed then
                return
            end
            Obj.Destroyed = true
            Addons.DestroyAll(Obj)
            if Obj.TooltipTable then
                Obj.TooltipTable:Destroy()
            end
            Cleanup:Clean()
            Holder:Destroy()

            local ElemIdx = table.find(Groupbox.Elements, Obj)
            if ElemIdx then
                table.remove(Groupbox.Elements, ElemIdx)
            end
            if Idx ~= nil then
                Library.Options[Idx] = nil
            end
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        Cleanup:Connect(Box.Focused, function()
            Focused = true
            Obj:UpdateColors()
        end)

        Cleanup:Connect(Box.FocusLost, function(Enter)
            Focused = false
            Obj:UpdateColors()
            if Obj.Finished then
                if Enter then
                    Obj:SetValue(Box.Text)
                elseif Obj.ClearTextOnBlur then
                    Box.Text = Obj.Value
                end
            end
        end)

        if not Obj.Finished then
            Cleanup:Connect(Box:GetPropertyChangedSignal("Text"), function()
                if Box.Text ~= Obj.Value then
                    Obj:SetValue(Box.Text)
                end
            end)
        end

        Cleanup:Give(Theme.OnUpdate(function()
            Obj:UpdateColors()
        end))

        if typeof(Obj.Tooltip) == "string" or typeof(Obj.DisabledTooltip) == "string" then
            Obj.TooltipTable = Tooltip.Attach(Box, Obj.Tooltip, Obj.DisabledTooltip)
            Obj.TooltipTable.Disabled = Obj.Disabled
        end

        Obj.AddSettings = Addons.Methods.AddSettings
        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then
            Library.Options[Idx] = Obj
        end

        Obj:UpdateColors()
        if Groupbox.Resize then
            Groupbox:Resize()
        end

        return Obj
    end

    return InputElement
end

__MODULES["elements/Dropdown"] = function()
    --[[
        elements/Dropdown
        Pluto Library v2.1 — Clean Sticky Dropdown & Blurred Icon Grid Modal:
          - Sticky RenderStepped anchor tracking (auto-flips above trigger near bottom edge)
          - Zero virtual-pool glitches: crisp UIListLayout rows with smooth hover & accent bar
          - Full Icon value support ({ Icon, Value, Display }), Searchable filter, Multi-select
            (All / Clear / count), SpecialType ("Player" / "Team"), Dividers & DisabledValues
          - Built-in Expand button + :OpenModal() launching a blurred responsive Icon Grid Modal
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Tooltip = __require("overlay/Tooltip")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Addons = __require("elements/Addons")

    local New = Create.New
    local RunService = Services.RunService
    local UserInputService = Services.UserInputService

    local Dropdown = {}

    local function IsDivider(Value: any): boolean
        return typeof(Value) == "table" and Value.DropdownDivider == true
    end

    function Library:DropdownDivider(Title: string?)
        return { DropdownDivider = true, Title = Title }
    end

    local DefaultInfo = {
        Text = nil,
        Description = nil,
        Placeholder = "Select...",
        Values = {},
        Default = nil,
        Multi = false,
        Searchable = false,
        Expandable = true,
        AllowNull = false,
        SpecialType = nil,
        ExcludeLocalPlayer = false,
        DisabledValues = {},
        ValueImages = nil,
        EnablePlayerImages = true,
        FormatValue = nil,
        MaxVisible = 6,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
        DisabledTooltip = nil,
        Callback = function() end,
    }

    function Dropdown.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        -- Normalize Pluto icon-value entries: { Icon = "...", Value = "...", Display = "..." }
        local ValueDisplayMap: { [any]: string } = {}
        local ValueIconMap: { [any]: any } = if typeof(Config.ValueImages) == "table" then table.clone(Config.ValueImages) else {}

        local function NormalizeValues(RawValues: any): { any }
            if typeof(RawValues) ~= "table" then return {} end
            if not Util.IsArray(RawValues) then
                local Out = {}
                for K, V in RawValues do
                    table.insert(Out, K)
                    ValueDisplayMap[K] = tostring(V)
                end
                table.sort(Out, function(A, B) return tostring(A) < tostring(B) end)
                return Out
            end
            local Out = {}
            for _, Item in RawValues do
                if IsDivider(Item) then
                    table.insert(Out, Item)
                elseif typeof(Item) == "table" and Item.Value ~= nil then
                    local Val = Item.Value
                    table.insert(Out, Val)
                    if Item.Display ~= nil then ValueDisplayMap[Val] = tostring(Item.Display) end
                    if Item.Icon ~= nil then ValueIconMap[Val] = Item.Icon end
                else
                    table.insert(Out, Item)
                end
            end
            return Out
        end

        if Config.SpecialType == "Player" then
            Config.Values = Util.GetPlayers(Config.ExcludeLocalPlayer)
            Config.AllowNull = true
        elseif Config.SpecialType == "Team" then
            Config.Values = Util.GetTeams()
            Config.AllowNull = true
        else
            Config.Values = NormalizeValues(Config.Values)
        end

        local HasTitle = typeof(Config.Text) == "string" and Config.Text ~= ""
        local HasDesc = typeof(Config.Description) == "string" and Config.Description ~= ""

        local Holder = New("Frame", {
            Name = "Dropdown_" .. tostring(Idx),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = Config.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.List(Holder, Enum.FillDirection.Vertical, 4)

        local Label = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Text or "",
            FontFace = "FontMedium",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = HasTitle,
            LayoutOrder = 0,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Description or "",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = HasDesc,
            LayoutOrder = 1,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local FieldRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 32),
            LayoutOrder = 2,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.List(FieldRow, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local Trigger = New("TextButton", {
            Name = "Trigger",
            Active = not Config.Disabled,
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Size = UDim2.fromScale(1, 1),
            ClipsDescendants = true,
            ZIndex = FieldRow.ZIndex + 1,
            Parent = FieldRow,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Trigger })
        Create.Corner(Trigger, Primitives.Radius.Control)
        Create.Padding(Trigger, 0, 10, 0, 10)
        local TriggerStroke = Create.Stroke(Trigger, "OutlineColor", "StrokeTransparency", 1)

        local DisplayIcon = Icons.Create(nil, {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            Visible = false,
            ZIndex = Trigger.ZIndex + 1,
            Parent = Trigger,
        })

        local DisplayLabel = New("TextLabel", {
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, -20, 1, 0),
            Text = Config.Placeholder or "Select...",
            FontFace = "FontMedium",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Trigger.ZIndex + 1,
            Parent = Trigger,
        })

        local Chevron = Icons.Create("chevron-down", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = "MutedColor",
            ZIndex = Trigger.ZIndex + 1,
            Parent = Trigger,
        })

        local AddonHost = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 24),
            LayoutOrder = 2,
            ZIndex = FieldRow.ZIndex + 1,
            Parent = FieldRow,
        })
        Create.List(AddonHost, Enum.FillDirection.Horizontal, 4, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local DisabledSet: { [any]: boolean } = {}
        for _, V in (Config.DisabledValues or {}) do DisabledSet[V] = true end

        local Obj = {
            Type = "Dropdown",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            TextLabel = Label,
            AddonHost = AddonHost,
            Text = Config.Text or tostring(Idx),
            Description = Config.Description,
            Placeholder = Config.Placeholder or "Select...",
            Values = Config.Values,
            Multi = Config.Multi == true,
            Searchable = Config.Searchable == true,
            Expandable = Config.Expandable ~= false,
            AllowNull = Config.AllowNull == true,
            SpecialType = Config.SpecialType,
            ExcludeLocalPlayer = Config.ExcludeLocalPlayer == true,
            EnablePlayerImages = Config.EnablePlayerImages ~= false,
            FormatValue = Config.FormatValue,
            Default = Config.Default,
            Value = if Config.Multi then {} else nil,
            Disabled = Config.Disabled == true,
            Visible = Config.Visible ~= false,
            Callback = Config.Callback,
            Changed = nil :: ((any) -> ())?,
            Addons = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        local function ResolveIcon(Val: any): any
            if ValueIconMap[Val] ~= nil then return ValueIconMap[Val] end
            if Obj.SpecialType == "Player" and Obj.EnablePlayerImages then
                local P = Services.Players:FindFirstChild(tostring(Val))
                if P and P:IsA("Player") then
                    return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", P.UserId)
                end
            end
            return nil
        end

        local function FormatItem(Val: any): string
            if Obj.FormatValue then return tostring(Obj.FormatValue(Val)) end
            if ValueDisplayMap[Val] then return ValueDisplayMap[Val] end
            return tostring(Val)
        end

        local function ValueExists(Val: any): boolean
            for _, V in Obj.Values do
                if not IsDivider(V) and V == Val then return true end
            end
            return false
        end

        local function FireChanged()
            if Obj.Disabled then return end
            Util.SafeCall(Obj.Callback, Obj.Value)
            if Obj.Changed then Util.SafeCall(Obj.Changed, Obj.Value) end
            if Library.UpdateDependencyBoxes then Library:UpdateDependencyBoxes() end
        end

        function Obj:GetActiveValues(ReturnCount: boolean?): any
            if Obj.Multi then
                local Out = {}
                for K, Active in (Obj.Value or {}) do
                    if Active then table.insert(Out, K) end
                end
                return if ReturnCount then #Out else Out
            end
            if ReturnCount then return if Obj.Value ~= nil then 1 else 0 end
            return if Obj.Value ~= nil then { Obj.Value } else {}
        end

        function Obj:Display()
            local Text = ""
            local FirstIcon: any = nil
            if Obj.Multi then
                local Parts = {}
                for _, Val in Obj.Values do
                    if not IsDivider(Val) and Obj.Value[Val] then
                        if not FirstIcon then FirstIcon = ResolveIcon(Val) end
                        table.insert(Parts, FormatItem(Val))
                    end
                end
                Text = table.concat(Parts, ", ")
            elseif Obj.Value ~= nil then
                FirstIcon = ResolveIcon(Obj.Value)
                Text = FormatItem(Obj.Value)
            end

            local IsEmpty = Text == ""
            DisplayLabel.Text = if IsEmpty then Obj.Placeholder else Text
            DisplayLabel.TextColor3 = if IsEmpty then Theme.Get("MutedColor") else Theme.Get("FontColor")
            if FirstIcon ~= nil then
                Icons.Apply(DisplayIcon, FirstIcon)
                DisplayIcon.Visible = true
                DisplayIcon.ImageColor3 = if Icons.IsImage(FirstIcon) then Color3.new(1, 1, 1) else Theme.Get("AccentColor")
                DisplayLabel.Position = UDim2.fromOffset(20, 0)
                DisplayLabel.Size = UDim2.new(1, -38, 1, 0)
            else
                DisplayIcon.Visible = false
                DisplayLabel.Position = UDim2.fromOffset(0, 0)
                DisplayLabel.Size = UDim2.new(1, -20, 1, 0)
            end
        end

        --// Sleek Floating Droplist (Sticky, Bouncy Pop-in, Ancestor-Safe) \\--
        local DropOpen = false
        local LastCloseAt = 0
        local DropMaid = Maid.new()
        local DropPanel: Frame? = nil
        local DropRowsHost: ScrollingFrame? = nil
        local DropSearchBox: TextBox? = nil
        local DropCountLbl: TextLabel? = nil
        local CurrentPanelH = 120
        local Hovered = false

        local function IsTriggerReallyVisible(): boolean
            if not Trigger or not Trigger.Parent then return false end
            local Cur: Instance? = Trigger
            while Cur do
                if Cur:IsA("GuiObject") and not Cur.Visible then
                    return false
                end
                if Cur:IsA("ScreenGui") then
                    return Cur.Enabled
                end
                Cur = Cur.Parent
            end
            return false
        end

        local function PaintTrigger()
            if Obj.Destroyed or Library.Unloaded then return end
            local Dis = Obj.Disabled
            TriggerStroke.Transparency = if Library.HoverOutline and (DropOpen or Hovered) and not Dis then 0.35 else 1
            Animator.Tween(Trigger, {
                BackgroundColor3 = if DropOpen and not Dis then Theme.Get("AccentDim") else Theme.Get("MainColor"),
            }, "Fast")
            Animator.Tween(Chevron, {
                Rotation = if DropOpen then 180 else 0,
                ImageColor3 = if DropOpen or Hovered then Theme.Get("AccentColor") else Theme.Get("MutedColor"),
            }, "Bounce")
        end

        local function CloseDrop()
            if not DropOpen then return end
            DropOpen = false
            LastCloseAt = os.clock()
            DropMaid:Clean()
            if DropPanel then
                DropPanel:Destroy()
                DropPanel = nil
                DropRowsHost = nil
                DropSearchBox = nil
                DropCountLbl = nil
            end
            PaintTrigger()
        end

        local function RebuildDropRows()
            if not DropRowsHost or not DropPanel then return end
            for _, C in DropRowsHost:GetChildren() do
                if C:IsA("GuiObject") then C:Destroy() end
            end

            local Query = if DropSearchBox then string.lower(Util.Trim(DropSearchBox.Text or "")) else ""
            local VisibleCount = 0
            local TotalItems = 0
            local AccentCol: Color3 = Theme.Get("AccentColor")
            local PanelCol: Color3 = Theme.Get("PanelColor")
            local SelectedBg = PanelCol:Lerp(AccentCol, 0.20)

            for i, Val in Obj.Values do
                if IsDivider(Val) then
                    if Query == "" then
                        local Div = New("TextLabel", {
                            Size = UDim2.new(1, 0, 0, 18),
                            Text = if Val.Title then string.upper(tostring(Val.Title)) else "───",
                            FontFace = "FontBold",
                            TextColor3 = "MutedColor",
                            TextTransparency = 0.35,
                            TextSize = 9,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            LayoutOrder = i,
                            ZIndex = DropRowsHost.ZIndex + 1,
                            Parent = DropRowsHost,
                        })
                        Create.Padding(Div, 2, 8, 0, 8)
                    end
                    continue
                end

                TotalItems += 1
                local LabelText = FormatItem(Val)
                if Query ~= "" and not string.find(string.lower(LabelText), Query, 1, true) then
                    continue
                end

                VisibleCount += 1
                local IsDis = DisabledSet[Val] == true
                local Selected = if Obj.Multi then (Obj.Value[Val] == true) else (Obj.Value == Val)
                local ItemIcon = ResolveIcon(Val)

                local Row = New("TextButton", {
                    Name = "Opt_" .. tostring(i),
                    BackgroundColor3 = if Selected then SelectedBg else Theme.Get("MainColor"),
                    BackgroundTransparency = if Selected then 0.08 else 1,
                    Size = UDim2.new(1, 0, 0, 30),
                    LayoutOrder = i,
                    ZIndex = DropRowsHost.ZIndex + 1,
                    Parent = DropRowsHost,
                })
                Create.Corner(Row, 7)
                Create.Padding(Row, 0, 10, 0, 10)

                -- Glowing left indicator pill on selected row
                local AccentBar = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, -5, 0.5, 0),
                    Size = UDim2.fromOffset(3, 14),
                    BackgroundColor3 = "AccentColor",
                    Visible = Selected,
                    ZIndex = Row.ZIndex + 1,
                    Parent = Row,
                })
                Create.Corner(AccentBar, "full")

                local TextOffset = 4
                if ItemIcon ~= nil then
                    Icons.Create(ItemIcon, {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = UDim2.new(0, 4, 0.5, 0),
                        Size = UDim2.fromOffset(14, 14),
                        ImageColor3 = if Icons.IsImage(ItemIcon) then Color3.new(1, 1, 1) elseif Selected then "AccentColor" else "MutedColor",
                        ZIndex = Row.ZIndex + 1,
                        Parent = Row,
                    })
                    TextOffset = 24
                end

                New("TextLabel", {
                    Position = UDim2.fromOffset(TextOffset, 0),
                    Size = UDim2.new(1, -(TextOffset + 22), 1, 0),
                    Text = LabelText,
                    FontFace = if Selected then "FontSemi" else "FontMedium",
                    TextColor3 = if Selected then "FontColor" else "MutedColor",
                    TextTransparency = if IsDis then 0.6 else 0,
                    TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = Row.ZIndex + 1,
                    Parent = Row,
                })

                if Selected then
                    Icons.Create("check", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, 0, 0.5, 0),
                        Size = UDim2.fromOffset(13, 13),
                        ImageColor3 = "AccentColor",
                        ZIndex = Row.ZIndex + 1,
                        Parent = Row,
                    })
                end

                Row.MouseEnter:Connect(function()
                    if not Selected and not IsDis then
                        Animator.Tween(Row, { BackgroundTransparency = 0.38 }, "Fast")
                    end
                end)
                Row.MouseLeave:Connect(function()
                    if not Selected then
                        Animator.Tween(Row, { BackgroundTransparency = 1 }, "Fast")
                    end
                end)
                Row.MouseButton1Click:Connect(function()
                    if IsDis or Obj.Destroyed then return end
                    if Obj.Multi then
                        local Was = Obj.Value[Val] == true
                        if Was and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then return end
                        Obj.Value[Val] = if Was then nil else true
                        Obj:Display()
                        RebuildDropRows()
                        FireChanged()
                    else
                        if Obj.Value == Val then
                            if not Obj.AllowNull then CloseDrop(); return end
                            Obj.Value = nil
                        else
                            Obj.Value = Val
                        end
                        Obj:Display()
                        FireChanged()
                        CloseDrop()
                    end
                end)
            end

            if VisibleCount == 0 then
                New("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 30),
                    Text = "No matching options",
                    FontFace = "FontRegular",
                    TextColor3 = "MutedColor",
                    TextSize = 11,
                    ZIndex = DropRowsHost.ZIndex + 1,
                    Parent = DropRowsHost,
                })
            end

            if DropCountLbl then
                DropCountLbl.Text = tostring(Obj:GetActiveValues(true)) .. " / " .. tostring(TotalItems)
            end

            local MaxVis = Config.MaxVisible or 6
            local RowCount = math.max(1, VisibleCount)
            local ListH = math.clamp(RowCount * 33 + 6, 38, MaxVis * 33 + 6)
            local ExtraH = (if Obj.Searchable then 38 else 0) + (if (Obj.Multi or Obj.Expandable) then 34 else 0) + 12
            CurrentPanelH = ListH + ExtraH
            DropRowsHost.Size = UDim2.new(1, 0, 0, ListH)
            DropPanel.Size = UDim2.fromOffset(DropPanel.Size.X.Offset, CurrentPanelH)
        end

        local function OpenDrop()
            if Obj.Destroyed or Obj.Disabled then return end
            if DropOpen then CloseDrop(); return end
            if os.clock() - LastCloseAt < 0.08 then return end
            DropOpen = true
            PaintTrigger()

            local InitW = math.max(180, math.floor(Trigger.AbsoluteSize.X / math.max(0.5, Library.DPIScale)))
            local Panel = New("Frame", {
                Name = "PlutoDropList_" .. tostring(Idx),
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = 0.03,
                Size = UDim2.fromOffset(InitW, 120),
                ClipsDescendants = false,
                ZIndex = 180,
                Parent = Library.Layers.Popups,
            })
            local PopScale = Screen.AddScale(Panel)
            Create.Corner(Panel, 10)
            Primitives.Shadow(Panel, 30, 0.36)
            Primitives.Bevel(Panel, 0.88)
            Theme.RegisterUIBlur(Panel)

            local Inner = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ClipsDescendants = true,
                ZIndex = 181,
                Parent = Panel,
            })
            Create.Corner(Inner, 10)
            Create.Padding(Inner, 6, 6, 6, 6)
            Create.List(Inner, Enum.FillDirection.Vertical, 5)
            DropPanel = Panel

            -- Sleek recessed search bar (only when Searchable = true)
            if Obj.Searchable then
                local SearchPill = New("Frame", {
                    BackgroundColor3 = "BackgroundColor",
                    BackgroundTransparency = 0.25,
                    Size = UDim2.new(1, 0, 0, 30),
                    LayoutOrder = 0,
                    ZIndex = 182,
                    Parent = Inner,
                })
                Create.Corner(SearchPill, 7)
                Create.Padding(SearchPill, 0, 8, 0, 9)
                Icons.Create("search", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(12, 12),
                    ImageColor3 = "MutedColor",
                    ZIndex = 183,
                    Parent = SearchPill,
                })
                local SB = New("TextBox", {
                    Position = UDim2.fromOffset(18, 0),
                    Size = UDim2.new(1, -18, 1, 0),
                    PlaceholderText = "Search...",
                    FontFace = "FontRegular",
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 183,
                    Parent = SearchPill,
                })
                DropSearchBox = SB
                DropMaid:Give(SB:GetPropertyChangedSignal("Text"):Connect(RebuildDropRows))
            end

            -- Scrollable Rows Area
            local RowsHost = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Size = UDim2.new(1, 0, 0, 100),
                ScrollBarThickness = 0,
                LayoutOrder = 1,
                ZIndex = 182,
                Parent = Inner,
            })
            Create.Padding(RowsHost, 2, 2, 2, 2)
            Create.List(RowsHost, Enum.FillDirection.Vertical, 3)
            DropRowsHost = RowsHost

            -- Clean Bottom Footer (only when Multi or Expandable)
            if Obj.Multi or Obj.Expandable then
                local Footer = New("Frame", {
                    BackgroundColor3 = "BackgroundColor",
                    BackgroundTransparency = 0.45,
                    Size = UDim2.new(1, 0, 0, 28),
                    LayoutOrder = 2,
                    ZIndex = 182,
                    Parent = Inner,
                })
                Create.Corner(Footer, 7)
                Create.Padding(Footer, 0, 6, 0, 8)
                Create.List(Footer, Enum.FillDirection.Horizontal, 5, { VerticalAlignment = Enum.VerticalAlignment.Center })

                local Count = New("TextLabel", {
                    Size = UDim2.new(1, 0, 1, 0),
                    Text = "",
                    FontFace = "FontSemi",
                    TextColor3 = "MutedColor",
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = 0,
                    ZIndex = 183,
                    Parent = Footer,
                })
                New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Count })
                DropCountLbl = Count

                if Obj.Multi then
                    local function Mini(Cap: string, Order: number, Fn: () -> ())
                        local B = New("TextButton", {
                            AutomaticSize = Enum.AutomaticSize.X,
                            BackgroundColor3 = "MainColor",
                            Size = UDim2.fromOffset(0, 20),
                            Text = Cap,
                            FontFace = "FontSemi",
                            TextColor3 = "FontColor",
                            TextSize = 10,
                            LayoutOrder = Order,
                            ZIndex = 183,
                            Parent = Footer,
                        })
                        Create.Corner(B, 5)
                        Create.Padding(B, 0, 7, 0, 7)
                        DropMaid:Give(B.MouseButton1Click:Connect(Fn))
                    end
                    Mini("All", 1, function()
                        for _, V in Obj.Values do
                            if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true end
                        end
                        Obj:Display(); RebuildDropRows(); FireChanged()
                    end)
                    Mini("Clear", 2, function()
                        table.clear(Obj.Value)
                        if not Obj.AllowNull then
                            for _, V in Obj.Values do
                                if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true; break end
                            end
                        end
                        Obj:Display(); RebuildDropRows(); FireChanged()
                    end)
                end

                if Obj.Expandable then
                    local ExpBtn = Primitives.IconButton({
                        Icon = "maximize-2",
                        Size = 20,
                        IconSize = 11,
                        Filled = false,
                        LayoutOrder = 3,
                        ZIndex = 183,
                        Parent = Footer,
                        Callback = function()
                            CloseDrop()
                            Obj:OpenExtendModal()
                        end,
                    })
                    DropMaid:Give(ExpBtn)
                end
            end

            RebuildDropRows()

            -- Bouncy pop-in animation
            if Library.Animations.Enabled then
                local TargetS = Library.DPIScale
                PopScale.Scale = TargetS * 0.92
                Animator.Tween(PopScale, { Scale = TargetS }, "Bounce")
            end

            -- Sticky live position tracking (deterministic height + auto-flip + ancestor visibility guard)
            local function SyncPos()
                if not DropPanel or not IsTriggerReallyVisible() then
                    CloseDrop()
                    return
                end
                local VP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
                local Scale = math.max(0.5, Library.DPIScale)
                local Pos = Trigger.AbsolutePosition
                local Sz = Trigger.AbsoluteSize
                local PanelW = math.max(180, math.floor(Sz.X / Scale))
                local ScaledH = CurrentPanelH * Scale
                local BelowY = Pos.Y + Sz.Y + 6
                local AboveY = Pos.Y - ScaledH - 6
                local UseY = if (BelowY + ScaledH > VP.Y - 10 and AboveY > 10) then AboveY else BelowY
                DropPanel.Size = UDim2.fromOffset(PanelW, CurrentPanelH)
                DropPanel.Position = UDim2.fromOffset(math.clamp(Pos.X, 8, math.max(8, VP.X - PanelW * Scale - 8)), math.max(8, UseY))
            end
            SyncPos()
            DropMaid:Give(RunService.RenderStepped:Connect(SyncPos))

            -- Outside click dismissal
            DropMaid:Give(UserInputService.InputBegan:Connect(function(I: InputObject)
                if not DropOpen or not Input.IsClick(I) then return end
                local P = Vector2.new(I.Position.X, I.Position.Y)
                local function Inside(G: GuiObject?): boolean
                    if not G then return false end
                    local AP, AS = G.AbsolutePosition, G.AbsoluteSize
                    return P.X >= AP.X and P.X <= AP.X + AS.X and P.Y >= AP.Y and P.Y <= AP.Y + AS.Y
                end
                if not Inside(DropPanel) and not Inside(Trigger) then
                    CloseDrop()
                end
            end))
        end

        --// Blurred Responsive Icon Grid Modal \\--
        local ExtendBackdrop: TextButton? = nil

        function Obj:CloseExtendModal()
            if ExtendBackdrop then
                ExtendBackdrop:Destroy()
                ExtendBackdrop = nil
            end
        end

        function Obj:OpenExtendModal()
            if Obj.Destroyed or Obj.Disabled then return end
            Obj:CloseExtendModal()
            CloseDrop()

            local Backdrop = New("TextButton", {
                Name = "PlutoDropdownModal",
                AutoButtonColor = false,
                BackgroundColor3 = Color3.fromRGB(4, 5, 8),
                BackgroundTransparency = 0.42,
                Size = UDim2.fromScale(1, 1),
                Text = "",
                ZIndex = 230,
                Parent = Library.Layers.Dialogs,
            })
            Create.Blur(Backdrop, { Enabled = true, Strength = "Medium", Transparency = 0 })
            ExtendBackdrop = Backdrop

            local Modal = New("Frame", {
                Name = "GridModal",
                Active = true,
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = "BackgroundColor",
                BackgroundTransparency = "WindowTransparency",
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(480, 400),
                ClipsDescendants = true,
                ZIndex = 231,
                Parent = Backdrop,
            })
            Screen.AddScale(Modal)
            Create.Corner(Modal, 12)
            Create.Stroke(Modal, "OutlineColor", 0.14, 1)
            Primitives.Shadow(Modal, 48, 0.42)

            local Header = New("Frame", {
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = "PanelTransparency",
                Size = UDim2.new(1, 0, 0, 46),
                ZIndex = 232,
                Parent = Modal,
            })
            Create.Padding(Header, 0, 12, 0, 14)

            New("TextLabel", {
                Size = UDim2.new(1, -110, 1, 0),
                Text = Obj.Text or tostring(Idx),
                FontFace = "FontBold",
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 233,
                Parent = Header,
            })

            local CountBadge = New("TextLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.new(1, -34, 0.5, 0),
                Size = UDim2.fromOffset(0, 20),
                BackgroundColor3 = "AccentDim",
                Text = "",
                FontFace = "FontBold",
                TextColor3 = "AccentColor",
                TextSize = 10,
                ZIndex = 233,
                Parent = Header,
            })
            Create.Corner(CountBadge, 5)
            Create.Padding(CountBadge, 0, 7, 0, 7)

            Primitives.IconButton({
                Icon = "x",
                Size = 24,
                IconSize = 13,
                Filled = true,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                ZIndex = 233,
                Parent = Header,
                Callback = function() Obj:CloseExtendModal() end,
            })

            -- Search & Action Toolbar
            local Bar = New("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 48),
                Size = UDim2.new(1, 0, 0, 40),
                ZIndex = 232,
                Parent = Modal,
            })
            Create.Padding(Bar, 6, 12, 6, 12)
            Create.List(Bar, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

            local SearchWrap = New("Frame", {
                BackgroundColor3 = "PanelColor",
                Size = UDim2.new(1, 0, 1, 0),
                LayoutOrder = 0,
                ZIndex = 233,
                Parent = Bar,
            })
            New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = SearchWrap })
            Create.Corner(SearchWrap, 7)
            Create.Stroke(SearchWrap, "OutlineColor", 0.3, 1)
            Create.Padding(SearchWrap, 0, 8, 0, 8)
            Icons.Create("search", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(12, 12),
                ImageColor3 = "MutedColor",
                ZIndex = 234,
                Parent = SearchWrap,
            })
            local ModalSearch = New("TextBox", {
                Position = UDim2.fromOffset(18, 0),
                Size = UDim2.new(1, -18, 1, 0),
                PlaceholderText = "Search values...",
                FontFace = "FontRegular",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 234,
                Parent = SearchWrap,
            })

            local function MakeActionBtn(Cap: string, Order: number, OnClick: () -> ())
                local B = New("TextButton", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = "MainColor",
                    Size = UDim2.fromOffset(0, 26),
                    Text = Cap,
                    FontFace = "FontSemi",
                    TextColor3 = "FontColor",
                    TextSize = 11,
                    LayoutOrder = Order,
                    ZIndex = 233,
                    Parent = Bar,
                })
                Create.Corner(B, 6)
                Create.Padding(B, 0, 10, 0, 10)
                B.MouseButton1Click:Connect(OnClick)
            end

            local GridScroll = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Position = UDim2.fromOffset(0, 90),
                Size = UDim2.new(1, 0, 1, -134),
                ScrollBarThickness = 0,
                ZIndex = 232,
                Parent = Modal,
            })
            Create.Padding(GridScroll, 4, 12, 8, 12)
            New("UIGridLayout", {
                CellSize = UDim2.fromOffset(142, 46),
                CellPadding = UDim2.fromOffset(8, 8),
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = GridScroll,
            })

            local function RefreshModal()
                for _, C in GridScroll:GetChildren() do
                    if C:IsA("GuiObject") then C:Destroy() end
                end
                local Q = string.lower(Util.Trim(ModalSearch.Text or ""))
                local Total = 0
                for i, Val in Obj.Values do
                    if IsDivider(Val) then continue end
                    Total += 1
                    local DisplayText = FormatItem(Val)
                    if Q ~= "" and not string.find(string.lower(DisplayText), Q, 1, true) then continue end

                    local IsDis = DisabledSet[Val] == true
                    local Selected = if Obj.Multi then (Obj.Value[Val] == true) else (Obj.Value == Val)
                    local IconName = ResolveIcon(Val)

                    local Tile = New("TextButton", {
                        BackgroundColor3 = if Selected then "AccentDim" else "PanelColor",
                        BackgroundTransparency = if Selected then 0.1 else 0.15,
                        LayoutOrder = i,
                        ZIndex = 233,
                        Parent = GridScroll,
                    })
                    Create.Corner(Tile, 8)
                    Create.Stroke(Tile, if Selected then "AccentColor" else "OutlineColor", if Selected then 0.25 else 0.35, 1)
                    Create.Padding(Tile, 0, 8, 0, 10)
                    Create.List(Tile, Enum.FillDirection.Horizontal, 7, { VerticalAlignment = Enum.VerticalAlignment.Center })

                    if IconName then
                        Icons.Create(IconName, {
                            Size = UDim2.fromOffset(15, 15),
                            ImageColor3 = if Icons.IsImage(IconName) then Color3.new(1, 1, 1) elseif Selected then "AccentColor" else "MutedColor",
                            LayoutOrder = 0,
                            ZIndex = 234,
                            Parent = Tile,
                        })
                    end

                    local Lbl = New("TextLabel", {
                        Size = UDim2.new(1, 0, 1, 0),
                        Text = DisplayText,
                        FontFace = if Selected then "FontSemi" else "FontRegular",
                        TextColor3 = if Selected then "FontColor" else "MutedColor",
                        TextTransparency = if IsDis then 0.6 else 0,
                        TextSize = 11,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 1,
                        ZIndex = 234,
                        Parent = Tile,
                    })
                    New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Lbl })

                    if Selected then
                        Icons.Create("check", {
                            Size = UDim2.fromOffset(12, 12),
                            ImageColor3 = "AccentColor",
                            LayoutOrder = 2,
                            ZIndex = 234,
                            Parent = Tile,
                        })
                    end

                    Tile.MouseButton1Click:Connect(function()
                        if IsDis then return end
                        if Obj.Multi then
                            local Was = Obj.Value[Val] == true
                            if Was and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then return end
                            Obj.Value[Val] = if Was then nil else true
                        else
                            if Obj.Value == Val then
                                if not Obj.AllowNull then return end
                                Obj.Value = nil
                            else
                                Obj.Value = Val
                            end
                        end
                        Obj:Display(); FireChanged(); RefreshModal()
                    end)
                end
                CountBadge.Text = tostring(Obj:GetActiveValues(true)) .. " / " .. tostring(Total)
            end

            if Obj.Multi then
                MakeActionBtn("All", 1, function()
                    for _, V in Obj.Values do
                        if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true end
                    end
                    Obj:Display(); FireChanged(); RefreshModal()
                end)
                MakeActionBtn("Invert", 2, function()
                    for _, V in Obj.Values do
                        if not IsDivider(V) and not DisabledSet[V] then
                            Obj.Value[V] = if Obj.Value[V] then nil else true
                        end
                    end
                    Obj:Display(); FireChanged(); RefreshModal()
                end)
            end
            MakeActionBtn("Clear", 3, function()
                if Obj.Multi then
                    table.clear(Obj.Value)
                    if not Obj.AllowNull then
                        for _, V in Obj.Values do
                            if not IsDivider(V) and not DisabledSet[V] then Obj.Value[V] = true; break end
                        end
                    end
                elseif Obj.AllowNull then
                    Obj.Value = nil
                end
                Obj:Display(); FireChanged(); RefreshModal()
            end)

            local Footer = New("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = "PanelTransparency",
                Position = UDim2.fromScale(0, 1),
                Size = UDim2.new(1, 0, 0, 42),
                ZIndex = 232,
                Parent = Modal,
            })
            Create.Padding(Footer, 7, 12, 7, 12)
            local DoneBtn = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundColor3 = "AccentColor",
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(88, 28),
                Text = "Done",
                FontFace = "FontSemi",
                TextColor3 = "WhiteColor",
                TextSize = 12,
                ZIndex = 233,
                Parent = Footer,
            })
            Create.Corner(DoneBtn, 7)
            DoneBtn.MouseButton1Click:Connect(function() Obj:CloseExtendModal() end)
            Backdrop.MouseButton1Click:Connect(function() Obj:CloseExtendModal() end)
            ModalSearch:GetPropertyChangedSignal("Text"):Connect(RefreshModal)

            RefreshModal()
        end
        Obj.OpenModal = Obj.OpenExtendModal

        function Obj:SetValue(Value: any)
            if Obj.Multi then
                if typeof(Value) == "string" then
                    Value = if Value == "" then {} else { [Value] = true }
                end
                local Next = {}
                for K, V in (Value or {}) do
                    if typeof(V) == "boolean" then
                        if V and ValueExists(K) then Next[K] = true end
                    elseif ValueExists(V) then
                        Next[V] = true
                    end
                end
                Obj.Value = Next
            else
                if Value == nil then
                    Obj.Value = nil
                elseif typeof(Value) == "number" and Obj.Values[Value] ~= nil and not IsDivider(Obj.Values[Value]) then
                    Obj.Value = Obj.Values[Value]
                elseif ValueExists(Value) then
                    Obj.Value = Value
                end
            end
            Obj:Display()
            if DropOpen then RebuildDropRows() end
            FireChanged()
        end

        function Obj:SetValues(NewValues: { any })
            table.clear(ValueDisplayMap)
            Obj.Values = NormalizeValues(NewValues)
            Obj:Display()
            if DropOpen then RebuildDropRows() end
        end

        function Obj:AddValues(MoreValues: { any })
            local Norm = NormalizeValues(MoreValues)
            for _, V in Norm do table.insert(Obj.Values, V) end
            Obj:Display()
            if DropOpen then RebuildDropRows() end
        end

        function Obj:SetDisabledValues(Values: { any })
            table.clear(DisabledSet)
            for _, V in (Values or {}) do DisabledSet[V] = true end
            if DropOpen then RebuildDropRows() end
        end

        function Obj:OnChanged(Callback: (any) -> ()) Obj.Changed = Callback end
        function Obj:SetDisabled(Disabled: boolean)
            Obj.Disabled = Disabled == true
            Trigger.Active = not Obj.Disabled
            if Obj.Disabled then CloseDrop(); Obj:CloseExtendModal() end
            PaintTrigger()
        end
        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Holder.Visible = Obj.Visible
            if not Obj.Visible then CloseDrop() end
            if Groupbox.Resize then Groupbox:Resize() end
        end
        function Obj:SetText(Text: string?)
            Obj.Text = Text or ""
            Label.Text = Obj.Text
            Label.Visible = Obj.Text ~= ""
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            CloseDrop()
            Obj:CloseExtendModal()
            Addons.DestroyAll(Obj)
            Cleanup:Clean()
            Holder:Destroy()
            local ElemIdx = table.find(Groupbox.Elements, Obj)
            if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        -- Apply Default silently
        if Config.Default ~= nil then
            if Obj.Multi then
                if typeof(Config.Default) == "table" then
                    for K, V in Config.Default do
                        if typeof(V) == "boolean" then
                            if V and ValueExists(K) then Obj.Value[K] = true end
                        elseif ValueExists(V) then
                            Obj.Value[V] = true
                        end
                    end
                elseif ValueExists(Config.Default) then
                    Obj.Value[Config.Default] = true
                end
            else
                if typeof(Config.Default) == "number" and Obj.Values[Config.Default] ~= nil and not IsDivider(Obj.Values[Config.Default]) then
                    Obj.Value = Obj.Values[Config.Default]
                elseif ValueExists(Config.Default) then
                    Obj.Value = Config.Default
                end
            end
        end

        -- Player / Team live sync
        if Obj.SpecialType == "Player" then
            local function SyncPlayers() Obj:SetValues(Util.GetPlayers(Obj.ExcludeLocalPlayer)) end
            Cleanup:Give(Services.Players.PlayerAdded:Connect(SyncPlayers))
            Cleanup:Give(Services.Players.PlayerRemoving:Connect(function() task.defer(SyncPlayers) end))
        elseif Obj.SpecialType == "Team" then
            local function SyncTeams() Obj:SetValues(Util.GetTeams()) end
            Cleanup:Give(Services.Teams.ChildAdded:Connect(SyncTeams))
            Cleanup:Give(Services.Teams.ChildRemoved:Connect(function() task.defer(SyncTeams) end))
        end

        Input.Track(Trigger, {
            Hover = function(H) Hovered = H; PaintTrigger() end,
            Click = function() OpenDrop() end,
        }, Cleanup)

        if Config.Tooltip or Config.DisabledTooltip then
            Cleanup:Give(Tooltip.Attach(Trigger, Config.Tooltip, Config.DisabledTooltip, function() return Obj.Disabled end))
        end
        Cleanup:Give(Theme.OnUpdate(function() Obj:Display(); PaintTrigger() end))

        setmetatable(Obj, Addons.Meta)
        Obj:Display()
        PaintTrigger()

        if Idx ~= nil then Library.Options[Idx] = Obj end
        table.insert(Groupbox.Elements, Obj)
        if Groupbox.Resize then Groupbox:Resize() end

        return Obj
    end

    return Dropdown
end

__MODULES["elements/Label"] = function()
    --[[
        elements/Label
        Text labels (single-line with right-aligned addons or auto-wrapping
        paragraphs) and tapered liquid-glass dividers with edge-fading UIGradients,
        optional frosted caption pill, icon and accent tint.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Addons = __require("elements/Addons")

    local New = Create.New

    local Label = {}

    function Label.Create(Groupbox: any, ...: any)
        local First, Second = select(1, ...), select(2, ...)
        local Data: { [string]: any } = {}
        if typeof(First) == "table" or typeof(Second) == "table" then
            local Params = if typeof(First) == "table" then First else Second
            Data.Text = Params.Text or ""
            Data.DoesWrap = Params.DoesWrap == true
            Data.Size = Params.Size or 13
            Data.Visible = if typeof(Params.Visible) == "boolean" then Params.Visible else true
            Data.Idx = if typeof(Second) == "table" then First else nil
        else
            Data.Text = First or ""
            Data.DoesWrap = Second == true
            Data.Size = 13
            Data.Visible = true
            Data.Idx = select(3, ...)
        end

        local Cleanup = Maid.new()

        local Holder = New("Frame", {
            Name = "Label",
            AutomaticSize = if Data.DoesWrap then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, if Data.DoesWrap then 0 else 24),
            Visible = Data.Visible,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })

        local TextLabel = New("TextLabel", {
            AutomaticSize = if Data.DoesWrap then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
            Size = if Data.DoesWrap then UDim2.fromScale(1, 0) else UDim2.fromScale(1, 1),
            Text = Data.Text,
            FontFace = "FontRegular",
            TextSize = Data.Size,
            TextTransparency = 0.15,
            TextWrapped = Data.DoesWrap,
            TextXAlignment = if Groupbox.IsKeyTab then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local AddonHost: Frame?
        if not Data.DoesWrap then
            AddonHost = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(1, 0.5),
                Size = UDim2.fromOffset(0, 22),
                ZIndex = Holder.ZIndex + 1,
                Parent = Holder,
            })
            Create.List(AddonHost :: Frame, Enum.FillDirection.Horizontal, 5, {
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
            })
        end

        local Obj = {
            Type = "Label",
            Idx = Data.Idx,
            Parent = Groupbox,
            Holder = Holder,
            TextLabel = TextLabel,
            AddonHost = AddonHost,
            Text = Data.Text,
            DoesWrap = Data.DoesWrap,
            Visible = Data.Visible,
            Addons = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        function Obj:SetText(Text: string)
            Obj.Text = tostring(Text)
            TextLabel.Text = Obj.Text
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Addons.DestroyAll(Obj)
            Cleanup:Clean()
            Holder:Destroy()

            local ElemIdx = table.find(Groupbox.Elements, Obj)
            if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
            if Data.Idx ~= nil then Library.Labels[Data.Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        if not Data.DoesWrap then
            setmetatable(Obj, Addons.Meta)
        end

        table.insert(Groupbox.Elements, Obj)
        if Data.Idx ~= nil then
            Library.Labels[Data.Idx] = Obj
        else
            table.insert(Library.Labels, Obj)
        end

        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    -- Tapered gradient line: fades softly at the edges so dividers feel like liquid glass.
    local function MakeGradientLine(Parent: Instance, ColorKey: string, Mode: "full" | "left" | "right", Order: number, Z: number): Frame
        local Line = New("Frame", {
            BackgroundColor3 = ColorKey,
            BackgroundTransparency = 0,
            Size = UDim2.new(0.5, 0, 0, 1),
            LayoutOrder = Order,
            ZIndex = Z,
            Parent = Parent,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Line })

        local Seq
        if Mode == "left" then
            Seq = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.65, 0.55),
                NumberSequenceKeypoint.new(1, 0.3),
            })
        elseif Mode == "right" then
            Seq = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.3),
                NumberSequenceKeypoint.new(0.35, 0.55),
                NumberSequenceKeypoint.new(1, 1),
            })
        else
            Seq = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.18, 0.45),
                NumberSequenceKeypoint.new(0.5, 0.25),
                NumberSequenceKeypoint.new(0.82, 0.45),
                NumberSequenceKeypoint.new(1, 1),
            })
        end

        New("UIGradient", { Transparency = Seq, Parent = Line })
        return Line
    end

    function Label.CreateDivider(Groupbox: any, ...: any)
        local First = select(1, ...)
        local Text: string?
        local Icon: any = nil
        local Accent = false
        local MarginTop, MarginBottom = 6, 6

        if typeof(First) == "table" then
            Text = First.Text
            Icon = First.Icon
            Accent = First.Accent == true
            MarginTop = First.MarginTop or First.Margin or 6
            MarginBottom = First.MarginBottom or First.Margin or 6
        elseif typeof(First) == "string" then
            Text = First
        end

        local HasCaption = (typeof(Text) == "string" and Text ~= "") or Icon ~= nil
        local ColorKey = if Accent then "AccentColor" else "FontColor"

        local Holder = New("Frame", {
            Name = "Divider",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, (if HasCaption then 22 else 8) + MarginTop + MarginBottom),
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.Padding(Holder, MarginTop, 0, MarginBottom, 0)

        local Inner = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = Holder.ZIndex,
            Parent = Holder,
        })
        Create.List(Inner, Enum.FillDirection.Horizontal, 8, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if HasCaption then
            MakeGradientLine(Inner, ColorKey, "left", 0, Holder.ZIndex)

            local Pill = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 0.55,
                Size = UDim2.fromOffset(0, 20),
                LayoutOrder = 1,
                ZIndex = Holder.ZIndex + 1,
                Parent = Inner,
            })
            Create.Corner(Pill, "full")
            Create.Padding(Pill, 0, 9, 0, 9)
            Create.Stroke(Pill, ColorKey, 0.78, 1)
            Create.List(Pill, Enum.FillDirection.Horizontal, 5, {
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
            })

            if Icon then
                Icons.Create(Icon, {
                    Size = UDim2.fromOffset(11, 11),
                    ImageColor3 = if Accent then "AccentColor" else "FontColor",
                    ImageTransparency = 0.25,
                    ZIndex = Holder.ZIndex + 2,
                    Parent = Pill,
                })
            end

            if typeof(Text) == "string" and Text ~= "" then
                New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.fromScale(0, 1),
                    Text = Util.Spaced(Text),
                    FontFace = "FontBold",
                    TextColor3 = if Accent then "AccentColor" else "FontColor",
                    TextSize = 9,
                    TextTransparency = 0.25,
                    LayoutOrder = 1,
                    ZIndex = Holder.ZIndex + 2,
                    Parent = Pill,
                })
            end

            MakeGradientLine(Inner, ColorKey, "right", 2, Holder.ZIndex)
        else
            local Full = MakeGradientLine(Inner, ColorKey, "full", 0, Holder.ZIndex)
            Full.Size = UDim2.new(1, 0, 0, 1)
        end

        local Obj = {
            Type = "Divider",
            Parent = Groupbox,
            Holder = Holder,
            Text = Text,
            Visible = true,
            Destroyed = false,
        }

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Holder:Destroy()
            local ElemIdx = table.find(Groupbox.Elements, Obj)
            if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        table.insert(Groupbox.Elements, Obj)
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    function Label.CreateParagraph(Groupbox: any, ...: any)
        local First, Second = select(1, ...), select(2, ...)
        local Data: { [string]: any } = {}
        if typeof(First) == "table" or typeof(Second) == "table" then
            local Params = if typeof(First) == "table" then First else Second
            Data.Title = Params.Title or Params.Header or "Note"
            Data.Content = Params.Content or Params.Text or Params.Description or ""
            Data.Icon = Params.Icon or Params.IconName
            Data.Collapsible = Params.Collapsible == true
            Data.Collapsed = Params.Collapsed == true
            Data.Visible = if typeof(Params.Visible) == "boolean" then Params.Visible else true
            Data.Idx = if typeof(Second) == "table" then First else Params.Idx
        else
            Data.Title = tostring(First or "Note")
            Data.Content = tostring(Second or "")
            Data.Collapsible = false
            Data.Collapsed = false
            Data.Visible = true
            Data.Idx = select(3, ...)
        end

        local Cleanup = Maid.new()

        local Card = New("Frame", {
            Name = "Paragraph",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = 0.2,
            Size = UDim2.fromScale(1, 0),
            Visible = Data.Visible,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.Corner(Card, Primitives.Radius.Control)
        Create.Stroke(Card, "OutlineColor", 0.35, 1)
        Create.Padding(Card, 8, 10, 8, 10)
        Create.List(Card, Enum.FillDirection.Vertical, 5)

        local HeaderBtn = New("TextButton", {
            Name = "Header",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Text = "",
            AutoButtonColor = false,
            Active = Data.Collapsible,
            LayoutOrder = 0,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Create.List(HeaderBtn, Enum.FillDirection.Horizontal, 6, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if Data.Icon then
            Icons.Create(Data.Icon, {
                Size = UDim2.fromOffset(14, 14),
                ImageColor3 = "AccentColor",
                LayoutOrder = 0,
                ZIndex = HeaderBtn.ZIndex + 1,
                Parent = HeaderBtn,
            })
        end

        local TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Data.Title,
            FontFace = "FontSemi",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = HeaderBtn.ZIndex + 1,
            Parent = HeaderBtn,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleLabel })

        local CollapseBtn: any = nil
        if Data.Collapsible then
            CollapseBtn = Primitives.IconButton({
                Icon = "chevron-up",
                Size = 18,
                IconSize = 11,
                Filled = false,
                LayoutOrder = 2,
                ZIndex = HeaderBtn.ZIndex + 2,
                Parent = HeaderBtn,
            })
            Cleanup:Give(CollapseBtn)
        end

        local ContentLabel = New("TextLabel", {
            Name = "Content",
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Data.Content,
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = not (Data.Collapsible and Data.Collapsed),
            LayoutOrder = 1,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })

        local Obj = {
            Type = "Paragraph",
            Idx = Data.Idx,
            Parent = Groupbox,
            Holder = Card,
            TextLabel = TitleLabel,
            ContentLabel = ContentLabel,
            Text = Data.Title,
            Title = Data.Title,
            Content = Data.Content,
            Collapsible = Data.Collapsible,
            Collapsed = Data.Collapsed,
            Visible = Data.Visible,
            Destroyed = false,
            Maid = Cleanup,
        }

        function Obj:SetTitle(NewTitle: string)
            Obj.Title = tostring(NewTitle)
            Obj.Text = Obj.Title
            TitleLabel.Text = Obj.Title
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:SetContent(NewContent: string)
            Obj.Content = tostring(NewContent)
            ContentLabel.Text = Obj.Content
            if Groupbox.Resize then Groupbox:Resize() end
        end
        Obj.SetText = Obj.SetContent

        function Obj:SetCollapsed(State: boolean)
            if not Obj.Collapsible then
                return
            end
            Obj.Collapsed = State == true
            ContentLabel.Visible = not Obj.Collapsed
            if CollapseBtn and CollapseBtn.Icon then
                CollapseBtn.Icon.Rotation = if Obj.Collapsed then 180 else 0
            end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:ToggleCollapsed()
            Obj:SetCollapsed(not Obj.Collapsed)
        end

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Card.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            Card:Destroy()
            local ElemIdx = table.find(Groupbox.Elements, Obj)
            if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
            if Data.Idx ~= nil then Library.Labels[Data.Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        if Data.Collapsible then
            if Data.Collapsed and CollapseBtn and CollapseBtn.Icon then
                CollapseBtn.Icon.Rotation = 180
            end
            Cleanup:Give(HeaderBtn.MouseButton1Click:Connect(function()
                Obj:ToggleCollapsed()
            end))
            if CollapseBtn and CollapseBtn.Button then
                Cleanup:Give(CollapseBtn.Button.Activated:Connect(function()
                    Obj:ToggleCollapsed()
                end))
            end
        end

        if Data.Idx ~= nil then
            Library.Labels[Data.Idx] = Obj
        end
        table.insert(Groupbox.Elements, Obj)
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    return Label
end

__MODULES["elements/Media"] = function()
    --[[
        elements/Media
        Rich media and custom embedding elements:
          - AddViewport      (3D model/part preview with orbit, zoom & pinch)
          - AddImage         (rounded glass image card)
          - AddVideo         (VideoFrame with play/pause/volume/loop)
          - AddUIPassthrough (embed any custom Roblox GuiBase2d)
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local Media = {}

    local function WrapCard(Groupbox: any, Height: number, Visible: boolean): (Frame, Frame)
        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Height),
            Visible = Visible,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })

        local Card = New("Frame", {
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            Size = UDim2.fromScale(1, 1),
            ClipsDescendants = true,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.Corner(Card, Primitives.Radius.Control)
        Create.Stroke(Card)

        return Holder, Card
    end

    --// Viewport \\--
    function Media.CreateViewport(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, {
            Object = nil,
            Camera = nil,
            Clone = true,
            AutoFocus = true,
            Interactive = false,
            Height = 180,
            Visible = true,
        })
        local Cleanup = Maid.new()

        local Target = Config.Object
        if Config.Clone and typeof(Target) == "Instance" then
            local WasArch = Target.Archivable
            Target.Archivable = true
            Target = Target:Clone()
            Config.Object.Archivable = WasArch
        end
        assert(typeof(Target) == "Instance" and (Target:IsA("BasePart") or Target:IsA("Model")), "Viewport Object must be a BasePart or Model")

        local Camera = Config.Camera or Instance.new("Camera")
        local Holder, Card = WrapCard(Groupbox, Config.Height, Config.Visible ~= false)

        local ViewportFrame = New("ViewportFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            CurrentCamera = Camera,
            Active = Config.Interactive == true,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Target.Parent = ViewportFrame

        local Obj = {
            Type = "Viewport",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            ViewportFrame = ViewportFrame,
            Object = Target,
            Camera = Camera,
            Interactive = Config.Interactive == true,
            Visible = Config.Visible ~= false,
            Destroyed = false,
            Maid = Cleanup,
        }

        local function PivotPos(): Vector3
            return (Obj.Object :: PVInstance):GetPivot().Position
        end

        local function FocusCamera()
            local Size = if Obj.Object:IsA("BasePart") then Obj.Object.Size else select(2, (Obj.Object :: Model):GetBoundingBox())
            local Extent = math.max(Size.X, Size.Y, Size.Z, 1)
            local Pos = PivotPos()
            Obj.Camera.CFrame = CFrame.new(Pos + Vector3.new(0, Extent * 0.45, Extent * 2), Pos)
        end

        local function Orbit(Yaw: number, Pitch: number)
            local Pos = PivotPos()
            local CF = Obj.Camera.CFrame
            CF = CFrame.new(Pos) * CFrame.fromAxisAngle(Vector3.yAxis, Yaw) * CFrame.new(-Pos) * CF
            local Pitched = CFrame.new(Pos) * CFrame.fromAxisAngle(CF.RightVector, Pitch) * CFrame.new(-Pos) * CF
            if Pitched.UpVector.Y > 0.1 then
                CF = Pitched
            end
            Obj.Camera.CFrame = CF
        end

        local function Zoom(Delta: number)
            Obj.Camera.CFrame += Obj.Camera.CFrame.LookVector * Delta
        end

        if Config.AutoFocus then
            FocusCamera()
        end

        -- Interactive orbit & zoom
        local Dragging = false
        local LastPos: Vector3? = nil

        Cleanup:Connect(ViewportFrame.InputBegan, function(InputObj: InputObject)
            if not Obj.Interactive then
                return
            end
            if InputObj.UserInputType == Enum.UserInputType.MouseButton2 or InputObj.UserInputType == Enum.UserInputType.Touch then
                Dragging = true
                LastPos = InputObj.Position
            end
        end)

        Cleanup:Connect(UserInputService.InputEnded, function(InputObj: InputObject)
            if InputObj.UserInputType == Enum.UserInputType.MouseButton2 or InputObj.UserInputType == Enum.UserInputType.Touch then
                Dragging = false
            end
        end)

        Cleanup:Connect(UserInputService.InputChanged, function(InputObj: InputObject)
            if not Obj.Interactive or not Dragging or not LastPos then
                return
            end
            if Input.IsMove(InputObj) then
                local Delta = InputObj.Position - LastPos
                LastPos = InputObj.Position
                Orbit(-Delta.X * 0.01, -Delta.Y * 0.01)
            end
        end)

        Cleanup:Connect(ViewportFrame.InputChanged, function(InputObj: InputObject)
            if Obj.Interactive and InputObj.UserInputType == Enum.UserInputType.MouseWheel then
                Zoom(InputObj.Position.Z * 2)
            end
        end)

        function Obj:Focus() FocusCamera() end
        function Obj:Rotate(Yaw: number, Pitch: number?) Orbit(math.rad(Yaw or 0), math.rad(Pitch or 0)) end
        function Obj:Zoom(Amount: number) Zoom(Amount) end
        function Obj:SetCamera(NewCam: Camera) Obj.Camera = NewCam; ViewportFrame.CurrentCamera = NewCam end
        function Obj:SetCameraCFrame(CF: CFrame) Obj.Camera.CFrame = CF end
        function Obj:GetCameraCFrame(): CFrame return Obj.Camera.CFrame end
        function Obj:SetFieldOfView(FOV: number) Obj.Camera.FieldOfView = math.clamp(FOV, 1, 120) end
        function Obj:SetInteractive(Value: boolean) Obj.Interactive = Value == true; ViewportFrame.Active = Obj.Interactive end

        function Obj:SetObject(NewObj: Instance, Clone: boolean?)
            if Clone then NewObj = NewObj:Clone() end
            if Obj.Object then Obj.Object:Destroy() end
            Obj.Object = NewObj
            NewObj.Parent = ViewportFrame
        end

        function Obj:SetHeight(H: number)
            Holder.Size = UDim2.new(1, 0, 0, math.max(20, H))
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:SetVisible(V: boolean)
            Obj.Visible = V == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            Holder:Destroy()
            local EIdx = table.find(Groupbox.Elements, Obj)
            if EIdx then table.remove(Groupbox.Elements, EIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then Library.Options[Idx] = Obj end
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    --// Image \\--
    function Media.CreateImage(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, {
            Image = "",
            Transparency = 0,
            BackgroundTransparency = nil,
            Color = Color3.new(1, 1, 1),
            RectOffset = Vector2.zero,
            RectSize = Vector2.zero,
            ScaleType = Enum.ScaleType.Fit,
            Height = 160,
            Visible = true,
        })

        local Holder, Card = WrapCard(Groupbox, Config.Height, Config.Visible ~= false)
        if Config.BackgroundTransparency ~= nil then
            Card.BackgroundTransparency = Config.BackgroundTransparency
        end

        local Img = Icons.Create(Config.Image, {
            Size = UDim2.fromScale(1, 1),
            ImageColor3 = Config.Color,
            ImageTransparency = Config.Transparency,
            ScaleType = Config.ScaleType,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        if Config.RectOffset ~= Vector2.zero then Img.ImageRectOffset = Config.RectOffset end
        if Config.RectSize ~= Vector2.zero then Img.ImageRectSize = Config.RectSize end

        local Obj = {
            Type = "Image",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            ImageLabel = Img,
            Image = Config.Image,
            Visible = Config.Visible ~= false,
            Destroyed = false,
        }

        function Obj:SetImage(NewImg: any) Obj.Image = NewImg; Icons.Apply(Img, NewImg) end
        function Obj:SetColor(Col: Color3) Img.ImageColor3 = Col end
        function Obj:SetTransparency(T: number) Img.ImageTransparency = math.clamp(T, 0, 1) end
        function Obj:SetScaleType(S: Enum.ScaleType) Img.ScaleType = S end
        function Obj:SetRectOffset(V: Vector2) Img.ImageRectOffset = V end
        function Obj:SetRectSize(V: Vector2) Img.ImageRectSize = V end
        function Obj:SetHeight(H: number) Holder.Size = UDim2.new(1, 0, 0, math.max(16, H)); if Groupbox.Resize then Groupbox:Resize() end end
        function Obj:SetVisible(V: boolean) Obj.Visible = V == true; Holder.Visible = Obj.Visible; if Groupbox.Resize then Groupbox:Resize() end end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Holder:Destroy()
            local EIdx = table.find(Groupbox.Elements, Obj)
            if EIdx then table.remove(Groupbox.Elements, EIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then Library.Options[Idx] = Obj end
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    --// Video \\--
    function Media.CreateVideo(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, {
            Video = "",
            Looped = false,
            Playing = false,
            Volume = 1,
            Height = 160,
            Visible = true,
        })

        local Holder, Card = WrapCard(Groupbox, Config.Height, Config.Visible ~= false)
        local VideoFrame = New("VideoFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Video = Config.Video,
            Looped = Config.Looped == true,
            Volume = Config.Volume,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        VideoFrame.Playing = Config.Playing == true

        local Obj = {
            Type = "Video",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            VideoFrame = VideoFrame,
            Visible = Config.Visible ~= false,
            Destroyed = false,
        }

        function Obj:SetVideo(V: string) VideoFrame.Video = V end
        function Obj:SetLooped(L: boolean) VideoFrame.Looped = L == true end
        function Obj:SetVolume(V: number) VideoFrame.Volume = V end
        function Obj:SetPlaying(P: boolean) VideoFrame.Playing = P == true end
        function Obj:Play() VideoFrame.Playing = true end
        function Obj:Pause() VideoFrame.Playing = false end
        function Obj:SetHeight(H: number) Holder.Size = UDim2.new(1, 0, 0, math.max(16, H)); if Groupbox.Resize then Groupbox:Resize() end end
        function Obj:SetVisible(V: boolean) Obj.Visible = V == true; Holder.Visible = Obj.Visible; if Groupbox.Resize then Groupbox:Resize() end end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Holder:Destroy()
            local EIdx = table.find(Groupbox.Elements, Obj)
            if EIdx then table.remove(Groupbox.Elements, EIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then Library.Options[Idx] = Obj end
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    --// UIPassthrough \\--
    function Media.CreatePassthrough(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, {
            Instance = nil,
            Height = 28,
            Visible = true,
        })
        assert(typeof(Config.Instance) == "Instance" and Config.Instance:IsA("GuiBase2d"), "Instance must be a GuiBase2d")

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Config.Height),
            Visible = Config.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Config.Instance.Parent = Holder

        local Obj = {
            Type = "UIPassthrough",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            Instance = Config.Instance,
            Visible = Config.Visible ~= false,
            Destroyed = false,
        }

        function Obj:SetInstance(Inst: GuiBase2d)
            if Obj.Instance then Obj.Instance.Parent = nil end
            Obj.Instance = Inst
            Inst.Parent = Holder
        end
        function Obj:SetHeight(H: number) Holder.Size = UDim2.new(1, 0, 0, math.max(1, H)); if Groupbox.Resize then Groupbox:Resize() end end
        function Obj:SetVisible(V: boolean) Obj.Visible = V == true; Holder.Visible = Obj.Visible; if Groupbox.Resize then Groupbox:Resize() end end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Holder:Destroy()
            local EIdx = table.find(Groupbox.Elements, Obj)
            if EIdx then table.remove(Groupbox.Elements, EIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then Library.Options[Idx] = Obj end
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    return Media
end

__MODULES["elements/ProgressBar"] = function()
    --[[
        elements/ProgressBar
        Frosted liquid-glass progress / telemetry bar with smooth animated fill,
        percentage or custom value caption, optional custom color and live updates.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local ProgressBar = {}

    local DefaultInfo = {
        Text = "Progress",
        Default = 0,
        Min = 0,
        Max = 100,
        Suffix = "%",
        Color = nil,
        ShowPercent = true,
        Visible = true,
    }

    function ProgressBar.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local Holder = New("Frame", {
            Name = "ProgressBar_" .. tostring(Idx),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 34),
            Visible = Config.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })

        local Header = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local TitleLabel = New("TextLabel", {
            Size = UDim2.new(0.7, 0, 1, 0),
            Text = Config.Text,
            FontFace = "FontMedium",
            TextSize = 12,
            TextTransparency = 0.15,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Holder.ZIndex + 1,
            Parent = Header,
        })

        local ValueLabel = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.new(0.3, 0, 1, 0),
            Text = "",
            FontFace = "FontSemi",
            TextSize = 11,
            TextTransparency = 0.3,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = Holder.ZIndex + 1,
            Parent = Header,
        })

        local Track = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 8),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = "ControlTransparency",
            ClipsDescendants = true,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.Corner(Track, "full")

        local Fill = New("Frame", {
            BackgroundColor3 = Config.Color or "AccentColor",
            Size = UDim2.fromScale(0, 1),
            ZIndex = Track.ZIndex + 1,
            Parent = Track,
        })
        Create.Corner(Fill, "full")

        local Obj = {
            Type = "ProgressBar",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            Text = Config.Text,
            Value = math.clamp(Config.Default, Config.Min, Config.Max),
            Min = Config.Min,
            Max = Config.Max,
            Suffix = Config.Suffix,
            Color = Config.Color,
            ShowPercent = Config.ShowPercent ~= false,
            Visible = Config.Visible ~= false,
            Destroyed = false,
            Maid = Cleanup,
        }

        function Obj:Display(Instant: boolean?)
            if Obj.Destroyed or Library.Unloaded then
                return
            end
            local Span = math.max(Obj.Max - Obj.Min, 1e-6)
            local Ratio = math.clamp((Obj.Value - Obj.Min) / Span, 0, 1)
            if Instant then
                Fill.Size = UDim2.fromScale(Ratio, 1)
            else
                Animator.Tween(Fill, { Size = UDim2.fromScale(Ratio, 1) }, "Normal")
            end
            Fill.BackgroundColor3 = Obj.Color or Theme.Get("AccentColor")
            if Obj.ShowPercent then
                ValueLabel.Text = string.format("%d%s", math.floor(Ratio * 100 + 0.5), Obj.Suffix)
            else
                ValueLabel.Text = string.format("%s / %s", tostring(Util.Round(Obj.Value, 1)), tostring(Obj.Max))
            end
        end

        function Obj:SetValue(Val: number)
            Obj.Value = math.clamp(tonumber(Val) or Obj.Min, Obj.Min, Obj.Max)
            Obj:Display(false)
        end

        function Obj:SetText(Text: string)
            Obj.Text = tostring(Text)
            TitleLabel.Text = Obj.Text
        end

        function Obj:SetColor(Col: Color3?)
            Obj.Color = Col
            Obj:Display(true)
        end

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            Holder:Destroy()
            local EIdx = table.find(Groupbox.Elements, Obj)
            if EIdx then table.remove(Groupbox.Elements, EIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        Cleanup:Give(Theme.OnUpdate(function()
            Obj:Display(true)
        end))

        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then Library.Options[Idx] = Obj end

        Obj:Display(true)
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    return ProgressBar
end

__MODULES["elements/Segmented"] = function()
    --[[
        elements/Segmented
        Signature Zen Segmented Mode Selector ("Legit | Rage | Custom").
        Supports optional two-line Description, Disabled state, and instant
        crimson-accent active pill highlighting.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Tooltip = __require("overlay/Tooltip")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Segmented = {}

    local DefaultInfo = {
        Text = "Mode",
        Description = nil,
        Values = { "Option A", "Option B" },
        Default = nil,
        Callback = function() end,
        Changed = function() end,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
    }

    function Segmented.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local HasDesc = typeof(Config.Description) == "string" and Config.Description ~= ""
        local Holder = New("Frame", {
            Name = "Segmented_" .. tostring(Idx),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, if HasDesc then 66 else 52),
            Visible = Config.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })

        local TitleLabel = New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            Text = Config.Text,
            FontFace = "FontSemi",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })

        local DescLabel: TextLabel?
        if HasDesc then
            DescLabel = New("TextLabel", {
                Position = UDim2.fromOffset(0, 16),
                Size = UDim2.new(1, 0, 0, 14),
                Text = Config.Description,
                FontFace = "FontRegular",
                TextColor3 = "MutedColor",
                TextSize = 10,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = Holder.ZIndex + 1,
                Parent = Holder,
            })
        end

        local Bar = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundColor3 = "BackgroundColor",
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.Corner(Bar, Primitives.Radius.Control)
        Create.Stroke(Bar)
        Create.Padding(Bar, 3, 3, 3, 3)
        Create.List(Bar, Enum.FillDirection.Horizontal, 3, {
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local Initial = Config.Default
        if Initial == nil or not table.find(Config.Values, Initial) then
            Initial = Config.Values[1]
        end

        local Obj = {
            Type = "Segmented",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            Text = Config.Text,
            Description = Config.Description,
            Values = Config.Values,
            Value = Initial,
            Default = Initial,
            Disabled = Config.Disabled == true,
            Visible = Config.Visible ~= false,
            Callback = Config.Callback,
            Changed = Config.Changed,
            TooltipTable = nil,
            Destroyed = false,
            Maid = Cleanup,
        }

        local Buttons: { [any]: { Btn: TextButton, Lbl: TextLabel, Hovered: boolean } } = {}

        local function PaintAll()
            if Obj.Destroyed or Library.Unloaded then return end
            local Accent: Color3 = Theme.Get("AccentColor")
            local AccentDim: Color3 = Theme.Get("AccentDim")
            local Main: Color3 = Theme.Get("MainColor")
            TitleLabel.TextTransparency = if Obj.Disabled then 0.6 else 0

            for Val, Entry in Buttons do
                local Selected = Obj.Value == Val
                Animator.Tween(Entry.Btn, {
                    BackgroundColor3 = if Selected then AccentDim else Main,
                    BackgroundTransparency = if Selected then 0 elseif Entry.Hovered and not Obj.Disabled then 0.45 else 1,
                }, "Fast")
                Animator.Tween(Entry.Lbl, {
                    TextColor3 = if Selected then Accent else (if Entry.Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor")),
                    TextTransparency = if Obj.Disabled then 0.6 else 0,
                }, "Fast")
            end
        end

        for Index, Val in Config.Values do
            local SegBtn = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                LayoutOrder = Index,
                ZIndex = Bar.ZIndex + 1,
                Parent = Bar,
            })
            Create.Corner(SegBtn, Primitives.Radius.Small)

            local SegLbl = New("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                Text = tostring(Val),
                FontFace = "FontSemi",
                TextSize = 11,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = Bar.ZIndex + 2,
                Parent = SegBtn,
            })

            local Entry = { Btn = SegBtn, Lbl = SegLbl, Hovered = false }
            Buttons[Val] = Entry

            Input.Track(SegBtn, {
                Hover = function(H) Entry.Hovered = H; PaintAll() end,
                Press = function(P) if not Obj.Disabled then Animator.Press(SegBtn, P, 0.96) end end,
                Click = function()
                    if not Obj.Disabled then Obj:SetValue(Val) end
                end,
            }, Cleanup)
        end

        function Obj:SetValue(Val: any)
            if not Buttons[Val] then return end
            Obj.Value = Val
            PaintAll()
            if not Obj.Disabled then
                Util.SafeCall(Obj.Callback, Obj.Value)
                Util.SafeCall(Obj.Changed, Obj.Value)
            end
        end

        function Obj:OnChanged(Cb: (any) -> ()) Obj.Changed = Cb end
        function Obj:SetDisabled(D: boolean) Obj.Disabled = D == true; PaintAll() end
        function Obj:SetVisible(V: boolean) Obj.Visible = V == true; Holder.Visible = Obj.Visible; if Groupbox.Resize then Groupbox:Resize() end end
        function Obj:SetText(T: string) Obj.Text = tostring(T); TitleLabel.Text = Obj.Text end
        function Obj:SetDescription(T: string?) if DescLabel then DescLabel.Text = T or "" end end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            if Obj.TooltipTable then Obj.TooltipTable:Destroy() end
            Cleanup:Clean()
            Holder:Destroy()
            local EIdx = table.find(Groupbox.Elements, Obj)
            if EIdx then table.remove(Groupbox.Elements, EIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        if typeof(Config.Tooltip) == "string" and Config.Tooltip ~= "" then
            Obj.TooltipTable = Tooltip.Attach(Bar, Config.Tooltip)
        end

        Cleanup:Give(Theme.OnUpdate(PaintAll))
        table.insert(Groupbox.Elements, Obj)
        if Idx ~= nil then Library.Options[Idx] = Obj end

        PaintAll()
        if Groupbox.Resize then Groupbox:Resize() end
        return Obj
    end

    return Segmented
end

__MODULES["elements/List"] = function()
    --[[
        elements/List
        Inline selectable list control (dropdown parity without a popover):
          - Always-visible scrollable list inside any Groupbox
          - Supports Single & Multi select, Searchable filter, All/Clear toolbar,
            DisabledValues, AllowNull, Description, RichText & Config serialization.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Theme = __require("theme/Theme")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local List = {}

    local DefaultInfo = {
        Text = nil,
        Description = nil,
        Values = {},
        Default = nil,
        Multi = false,
        Searchable = false,
        AllowNull = false,
        MaxHeight = 148,
        DisabledValues = {},
        Disabled = false,
        Visible = true,
        Callback = function() end,
    }

    function List.Create(Groupbox: any, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local Holder = New("Frame", {
            Name = "List_" .. tostring(Idx),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = Config.Visible ~= false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.List(Holder, Enum.FillDirection.Vertical, 5)

        -- Header row (title + optional count / All / Clear buttons)
        local HeaderRow = New("Frame", {
            Name = "Header",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = Config.Text ~= nil or Config.Multi,
            LayoutOrder = 0,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.List(HeaderRow, Enum.FillDirection.Horizontal, 6, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local TitleCol = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 0,
            ZIndex = HeaderRow.ZIndex + 1,
            Parent = HeaderRow,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleCol })
        Create.List(TitleCol, Enum.FillDirection.Vertical, 1)

        local TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Text or "",
            FontFace = "FontMedium",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = typeof(Config.Text) == "string" and Config.Text ~= "",
            ZIndex = TitleCol.ZIndex + 1,
            Parent = TitleCol,
        })

        local DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Description or "",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = typeof(Config.Description) == "string" and Config.Description ~= "",
            LayoutOrder = 1,
            ZIndex = TitleCol.ZIndex + 1,
            Parent = TitleCol,
        })

        local Toolbar = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 20),
            Visible = Config.Multi == true,
            LayoutOrder = 1,
            ZIndex = HeaderRow.ZIndex + 1,
            Parent = HeaderRow,
        })
        Create.List(Toolbar, Enum.FillDirection.Horizontal, 4, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local CountLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 18),
            Text = "0",
            FontFace = "FontSemi",
            TextColor3 = "MutedColor",
            TextSize = 10,
            LayoutOrder = 0,
            ZIndex = Toolbar.ZIndex + 1,
            Parent = Toolbar,
        })

        local function MakeMiniBtn(Caption: string, Order: number, OnClick: () -> ())
            local B = New("TextButton", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = "ControlTransparency",
                Size = UDim2.fromOffset(0, 18),
                Text = Caption,
                FontFace = "FontSemi",
                TextColor3 = "MutedColor",
                TextSize = 10,
                LayoutOrder = Order,
                ZIndex = Toolbar.ZIndex + 1,
                Parent = Toolbar,
            })
            Create.Corner(B, 5)
            Create.Padding(B, 0, 6, 0, 6)
            Cleanup:Give(B.MouseButton1Click:Connect(OnClick))
            return B
        end

        -- Box frame containing optional search bar + scrollable rows
        local BoxFrame = New("Frame", {
            Name = "ListBox",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = 0.15,
            Size = UDim2.fromScale(1, 0),
            ClipsDescendants = true,
            LayoutOrder = 1,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.Corner(BoxFrame, Primitives.Radius.Control)
        Create.Stroke(BoxFrame, "OutlineColor", 0.3, 1)
        Create.List(BoxFrame, Enum.FillDirection.Vertical, 0)

        local SearchBox: TextBox? = nil
        if Config.Searchable then
            local SearchWrap = New("Frame", {
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = 0.25,
                Size = UDim2.new(1, 0, 0, 28),
                LayoutOrder = 0,
                ZIndex = BoxFrame.ZIndex + 1,
                Parent = BoxFrame,
            })
            Create.Padding(SearchWrap, 0, 8, 0, 8)
            Icons.Create("search", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(12, 12),
                ImageColor3 = "MutedColor",
                ZIndex = SearchWrap.ZIndex + 1,
                Parent = SearchWrap,
            })
            SearchBox = New("TextBox", {
                Position = UDim2.fromOffset(18, 0),
                Size = UDim2.new(1, -18, 1, 0),
                PlaceholderText = "Filter items...",
                FontFace = "FontRegular",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = SearchWrap.ZIndex + 1,
                Parent = SearchWrap,
            })
            New("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.fromScale(0, 1),
                BackgroundColor3 = "OutlineColor",
                BackgroundTransparency = 0.45,
                Size = UDim2.new(1, 0, 0, 1),
                ZIndex = SearchWrap.ZIndex + 1,
                Parent = SearchWrap,
            })
        end

        local Scroll = New("ScrollingFrame", {
            Name = "Rows",
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Size = UDim2.new(1, 0, 0, math.min(Config.MaxHeight, math.max(36, #Config.Values * 28 + 8))),
            ScrollBarThickness = 0,
            LayoutOrder = 1,
            ZIndex = BoxFrame.ZIndex + 1,
            Parent = BoxFrame,
        })
        Create.Padding(Scroll, 4, 4, 4, 4)
        Create.List(Scroll, Enum.FillDirection.Vertical, 2)

        local DisabledSet: { [any]: boolean } = {}
        for _, V in (Config.DisabledValues or {}) do
            DisabledSet[V] = true
        end

        local Obj = {
            Type = "List",
            Idx = Idx,
            Parent = Groupbox,
            Holder = Holder,
            TextLabel = TitleLabel,
            Text = Config.Text or tostring(Idx),
            Description = Config.Description,
            Values = table.clone(Config.Values or {}),
            Multi = Config.Multi == true,
            AllowNull = Config.AllowNull == true,
            MaxHeight = Config.MaxHeight,
            Default = Config.Default,
            Value = if Config.Multi then {} else nil,
            Disabled = Config.Disabled == true,
            Visible = Config.Visible ~= false,
            Callback = Config.Callback,
            Changed = nil :: ((any) -> ())?,
            Destroyed = false,
            Maid = Cleanup,
        }

        local function ValueExists(Val: any): boolean
            for _, V in Obj.Values do
                if V == Val then
                    return true
                end
            end
            return false
        end

        local function FireChanged()
            Util.SafeCall(Obj.Callback, Obj.Value)
            if Obj.Changed then
                Util.SafeCall(Obj.Changed, Obj.Value)
            end
            Library:UpdateDependencyBoxes()
        end

        function Obj:GetActiveValues(ReturnCount: boolean?): any
            if Obj.Multi then
                local Out = {}
                for K, Active in (Obj.Value or {}) do
                    if Active then
                        table.insert(Out, K)
                    end
                end
                return if ReturnCount then #Out else Out
            end
            if ReturnCount then
                return if Obj.Value ~= nil then 1 else 0
            end
            return if Obj.Value ~= nil then { Obj.Value } else {}
        end

        local function RebuildRows()
            for _, C in Scroll:GetChildren() do
                if C:IsA("GuiObject") then
                    C:Destroy()
                end
            end

            local Query = if SearchBox then string.lower(SearchBox.Text or "") else ""
            local Shown = 0

            for i, Val in Obj.Values do
                local Text = tostring(Val)
                if Query ~= "" and not string.find(string.lower(Text), Query, 1, true) then
                    continue
                end
                Shown += 1
                local IsDisabled = Obj.Disabled or DisabledSet[Val] == true
                local Selected = if Obj.Multi then (Obj.Value[Val] == true) else (Obj.Value == Val)

                local Row = New("TextButton", {
                    Name = "Item_" .. tostring(i),
                    BackgroundColor3 = if Selected then "AccentDim" else "PanelColor",
                    BackgroundTransparency = if Selected then 0.25 else 0.75,
                    Size = UDim2.new(1, 0, 0, 26),
                    LayoutOrder = i,
                    ZIndex = Scroll.ZIndex + 1,
                    Parent = Scroll,
                })
                Create.Corner(Row, 6)
                Create.Padding(Row, 0, 8, 0, 8)

                local Bar = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, -4, 0.5, 0),
                    Size = UDim2.fromOffset(3, 14),
                    BackgroundColor3 = "AccentColor",
                    Visible = Selected,
                    ZIndex = Row.ZIndex + 1,
                    Parent = Row,
                })
                Create.Corner(Bar, "full")

                local Lbl = New("TextLabel", {
                    Position = UDim2.fromOffset(4, 0),
                    Size = UDim2.new(1, -24, 1, 0),
                    Text = Text,
                    FontFace = if Selected then "FontSemi" else "FontRegular",
                    TextColor3 = if Selected then "FontColor" else "MutedColor",
                    TextTransparency = if IsDisabled then 0.6 else 0,
                    TextSize = 11,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = Row.ZIndex + 1,
                    Parent = Row,
                })

                if Selected then
                    Icons.Create("check", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, 0, 0.5, 0),
                        Size = UDim2.fromOffset(12, 12),
                        ImageColor3 = "AccentColor",
                        ZIndex = Row.ZIndex + 1,
                        Parent = Row,
                    })
                end

                Row.MouseButton1Click:Connect(function()
                    if IsDisabled or Obj.Destroyed then
                        return
                    end
                    if Obj.Multi then
                        local Was = Obj.Value[Val] == true
                        if Was and not Obj.AllowNull and Obj:GetActiveValues(true) <= 1 then
                            return
                        end
                        Obj.Value[Val] = if Was then nil else true
                    else
                        if Obj.Value == Val then
                            if not Obj.AllowNull then
                                return
                            end
                            Obj.Value = nil
                        else
                            Obj.Value = Val
                        end
                    end
                    RebuildRows()
                    FireChanged()
                end)

                local _ = Lbl
            end

            local TargetH = math.min(Obj.MaxHeight, math.max(34, Shown * 28 + 8))
            Scroll.Size = UDim2.new(1, 0, 0, TargetH)
            CountLbl.Text = tostring(Obj:GetActiveValues(true)) .. "/" .. tostring(#Obj.Values)
            if Groupbox.Resize then Groupbox:Resize() end
        end

        if Obj.Multi then
            MakeMiniBtn("All", 1, function()
                if Obj.Disabled then return end
                for _, V in Obj.Values do
                    if not DisabledSet[V] then
                        Obj.Value[V] = true
                    end
                end
                RebuildRows()
                FireChanged()
            end)
            MakeMiniBtn("Clear", 2, function()
                if Obj.Disabled then return end
                table.clear(Obj.Value)
                if not Obj.AllowNull and Obj.Values[1] ~= nil then
                    Obj.Value[Obj.Values[1]] = true
                end
                RebuildRows()
                FireChanged()
            end)
        end

        if SearchBox then
            Cleanup:Give(SearchBox:GetPropertyChangedSignal("Text"):Connect(RebuildRows))
        end

        function Obj:SetValue(Value: any)
            if Obj.Multi then
                local Next = {}
                if typeof(Value) == "table" then
                    for K, V in Value do
                        if typeof(V) == "boolean" then
                            if V and ValueExists(K) then Next[K] = true end
                        elseif ValueExists(V) then
                            Next[V] = true
                        end
                    end
                elseif Value ~= nil and ValueExists(Value) then
                    Next[Value] = true
                end
                Obj.Value = Next
            else
                if Value == nil then
                    Obj.Value = nil
                elseif ValueExists(Value) then
                    Obj.Value = Value
                end
            end
            RebuildRows()
            FireChanged()
        end

        function Obj:SetValues(NewValues: { any })
            Obj.Values = table.clone(NewValues or {})
            RebuildRows()
        end

        function Obj:AddValues(MoreValues: { any })
            for _, V in (MoreValues or {}) do
                table.insert(Obj.Values, V)
            end
            RebuildRows()
        end

        function Obj:SetDisabledValues(Values: { any })
            table.clear(DisabledSet)
            for _, V in (Values or {}) do
                DisabledSet[V] = true
            end
            RebuildRows()
        end

        function Obj:OnChanged(Callback: (any) -> ())
            Obj.Changed = Callback
        end

        function Obj:SetDisabled(Disabled: boolean)
            Obj.Disabled = Disabled == true
            RebuildRows()
        end

        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            Holder:Destroy()
            local ElemIdx = table.find(Groupbox.Elements, Obj)
            if ElemIdx then table.remove(Groupbox.Elements, ElemIdx) end
            if Idx ~= nil then Library.Options[Idx] = nil end
            if Groupbox.Resize then Groupbox:Resize() end
        end

        -- Apply Default without firing callback on init
        if Config.Default ~= nil then
            if Obj.Multi then
                if typeof(Config.Default) == "table" then
                    for K, V in Config.Default do
                        if typeof(V) == "boolean" then
                            if V and ValueExists(K) then Obj.Value[K] = true end
                        elseif ValueExists(V) then
                            Obj.Value[V] = true
                        end
                    end
                elseif ValueExists(Config.Default) then
                    Obj.Value[Config.Default] = true
                end
            else
                if typeof(Config.Default) == "number" and Obj.Values[Config.Default] ~= nil then
                    Obj.Value = Obj.Values[Config.Default]
                elseif ValueExists(Config.Default) then
                    Obj.Value = Config.Default
                end
            end
        end

        RebuildRows()
        if Idx ~= nil then
            Library.Options[Idx] = Obj
        end
        table.insert(Groupbox.Elements, Obj)
        if Groupbox.Resize then Groupbox:Resize() end

        local _ = Theme
        return Obj
    end

    return List
end

__MODULES["containers/DependencyBox"] = function()
    --[[
        containers/DependencyBox
        Conditional containers whose visibility is driven by Toggle or Dropdown
        values. Supports both inline DependencyBox (inside a Groupbox) and
        standalone DependencyGroupbox (frosted sibling card).
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local DependencyBox = {}
    DependencyBox.ContainerMeta = nil -- assigned by BaseContainer

    local function EvaluateDependencies(Deps: { { any } }): boolean
        for _, Dep in Deps do
            local Element, Expected = Dep[1], Dep[2]
            if not Element or Element.Disabled then
                return false
            end
            if Element.Type == "Toggle" then
                if Element.Value ~= Expected then
                    return false
                end
            elseif Element.Type == "Dropdown" then
                if typeof(Element.Value) == "table" then
                    if not Element.Value[Expected] then
                        return false
                    end
                else
                    if Element.Value ~= Expected then
                        return false
                    end
                end
            end
        end
        return true
    end

    local DeferredUpdate = Util.Debounce(function()
        if Library.Unloaded then
            return
        end
        for _, Box in Library.DependencyBoxes do
            if not Box.Destroyed then
                Box:Update(true)
            end
        end
        if Library.Searching and Library.UpdateSearch then
            Library:UpdateSearch(Library.SearchText)
        end
    end)

    function Library:UpdateDependencyBoxes(Immediate: boolean?)
        if Immediate then
            if Library.Unloaded then
                return
            end
            for _, Box in Library.DependencyBoxes do
                if not Box.Destroyed then
                    Box:Update(true)
                end
            end
            return
        end
        DeferredUpdate()
    end

    function DependencyBox.CreateInline(Groupbox: any)
        local Cleanup = Maid.new()

        local Container = New("Frame", {
            Name = "DependencyBox",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = false,
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        Create.List(Container, Enum.FillDirection.Vertical, 8)

        local Box = {
            Type = "DependencyBox",
            Parent = Groupbox,
            Holder = Container,
            Container = Container,
            Visible = false,
            Dependencies = {},
            Elements = {},
            DependencyBoxes = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        function Box:Resize()
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        function Box:Update(SkipSearch: boolean?)
            if Box.Destroyed then
                return
            end
            local Show = EvaluateDependencies(Box.Dependencies)
            Box.Visible = Show
            Container.Visible = Show
            if Groupbox.Resize then
                Groupbox:Resize()
            end
            if Show and not SkipSearch and Library.Searching and Library.UpdateSearch then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function Box:SetupDependencies(Deps: { { any } })
            for _, Dep in Deps do
                assert(typeof(Dep) == "table" and Dep[1] ~= nil and Dep[2] ~= nil, "Invalid dependency entry")
            end
            Box.Dependencies = Deps
            Box:Update()
        end

        function Box:Destroy()
            if Box.Destroyed then
                return
            end
            Box.Destroyed = true
            for Index = #Box.Elements, 1, -1 do
                local E = Box.Elements[Index]
                if E and E.Destroy then E:Destroy() end
            end
            for Index = #Box.DependencyBoxes, 1, -1 do
                local D = Box.DependencyBoxes[Index]
                if D and D.Destroy then D:Destroy() end
            end
            Cleanup:Clean()
            Container:Destroy()

            local GIdx = table.find(Groupbox.DependencyBoxes, Box)
            if GIdx then table.remove(Groupbox.DependencyBoxes, GIdx) end
            local LIdx = table.find(Library.DependencyBoxes, Box)
            if LIdx then table.remove(Library.DependencyBoxes, LIdx) end
        end

        if DependencyBox.ContainerMeta then
            setmetatable(Box, DependencyBox.ContainerMeta)
        end

        table.insert(Groupbox.DependencyBoxes, Box)
        table.insert(Library.DependencyBoxes, Box)
        return Box
    end

    function DependencyBox.CreateGroupbox(Groupbox: any)
        local Cleanup = Maid.new()
        local ParentSlot = Groupbox.BoxHolder or Groupbox.Container

        local Card = Primitives.Glass({
            Name = "DependencyGroupbox",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromScale(1, 0),
            Visible = false,
            ZIndex = (ParentSlot.ZIndex or 1) + 1,
            Parent = ParentSlot,
        }, Primitives.Radius.Card)

        local Body = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Create.Padding(Body, 10, 12, 10, 12)
        Create.List(Body, Enum.FillDirection.Vertical, 8)

        local Box = {
            Type = "DependencyGroupbox",
            Parent = Groupbox,
            Tab = Groupbox.Tab,
            BoxHolder = ParentSlot,
            Holder = Card,
            Container = Body,
            Visible = false,
            Dependencies = {},
            Elements = {},
            DependencyBoxes = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        function Box:Resize() end

        function Box:Update(SkipSearch: boolean?)
            if Box.Destroyed then
                return
            end
            local Show = EvaluateDependencies(Box.Dependencies)
            Box.Visible = Show
            Card.Visible = Show
            if Show and not SkipSearch and Library.Searching and Library.UpdateSearch then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function Box:SetupDependencies(Deps: { { any } })
            for _, Dep in Deps do
                assert(typeof(Dep) == "table" and Dep[1] ~= nil and Dep[2] ~= nil, "Invalid dependency entry")
            end
            Box.Dependencies = Deps
            Box:Update()
        end

        function Box:Destroy()
            if Box.Destroyed then
                return
            end
            Box.Destroyed = true
            for Index = #Box.Elements, 1, -1 do
                local E = Box.Elements[Index]
                if E and E.Destroy then E:Destroy() end
            end
            for Index = #Box.DependencyBoxes, 1, -1 do
                local D = Box.DependencyBoxes[Index]
                if D and D.Destroy then D:Destroy() end
            end
            Cleanup:Clean()
            Card:Destroy()

            if Groupbox.Tab and Groupbox.Tab.DependencyGroupboxes then
                local TIdx = table.find(Groupbox.Tab.DependencyGroupboxes, Box)
                if TIdx then table.remove(Groupbox.Tab.DependencyGroupboxes, TIdx) end
            end
            local LIdx = table.find(Library.DependencyBoxes, Box)
            if LIdx then table.remove(Library.DependencyBoxes, LIdx) end
        end

        if DependencyBox.ContainerMeta then
            setmetatable(Box, DependencyBox.ContainerMeta)
        end

        if Groupbox.Tab and Groupbox.Tab.DependencyGroupboxes then
            table.insert(Groupbox.Tab.DependencyGroupboxes, Box)
        end
        table.insert(Library.DependencyBoxes, Box)
        return Box
    end

    return DependencyBox
end

__MODULES["containers/Groupbox"] = function()
    --[[
        containers/Groupbox
        Frosted liquid-glass section card with icon + title + description header,
        smooth collapse toggle, optional MaxHeight scrolling, and PopOut to a
        floating draggable glass window (dock back with one click).
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Groupbox = {}
    Groupbox.ContainerMeta = nil -- assigned by BaseContainer
    Groupbox.MakeDraggable = nil -- assigned by window/Drag

    local DefaultInfo = {
        Side = 1,
        Name = "Groupbox",
        IconName = nil,
        Description = nil,
        Visible = true,
        Collapsed = false,
        DisableCollapsing = false,
        MaxHeight = nil,
        PopOut = true,
        PopOutWidth = nil,
    }

    function Groupbox.Create(Tab: any, ParentColumn: GuiObject, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local Slot = New("Frame", {
            Name = "GroupboxSlot_" .. tostring(Config.Name),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = Config.Visible ~= false,
            ZIndex = (ParentColumn.ZIndex or 1) + 1,
            Parent = ParentColumn,
        })
        Create.List(Slot, Enum.FillDirection.Vertical, 8)

        local Card = Primitives.Glass({
            Name = "GroupboxCard",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromScale(1, 0),
            ClipsDescendants = true,
            ZIndex = Slot.ZIndex + 1,
            Parent = Slot,
        }, Primitives.Radius.Card)
        Create.List(Card, Enum.FillDirection.Vertical, 0)

        -- Header
        local Header = New("Frame", {
            Name = "Header",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 0,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Create.Padding(Header, 10, 12, 10, 12)

        local HeaderRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = Header.ZIndex + 1,
            Parent = Header,
        })
        Create.List(HeaderRow, Enum.FillDirection.Horizontal, 8, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        if Config.IconName then
            Icons.Create(Config.IconName, {
                Size = UDim2.fromOffset(16, 16),
                ImageColor3 = "AccentColor",
                LayoutOrder = 0,
                ZIndex = Header.ZIndex + 1,
                Parent = HeaderRow,
            })
        end

        local TitleStack = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 1,
            ZIndex = Header.ZIndex + 1,
            Parent = HeaderRow,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleStack })
        Create.List(TitleStack, Enum.FillDirection.Vertical, 2)

        local TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Name,
            FontFace = "FontBold",
            TextSize = 13,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Header.ZIndex + 1,
            Parent = TitleStack,
        })

        local DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Description or "",
            FontFace = "FontRegular",
            TextTransparency = 0.4,
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = typeof(Config.Description) == "string" and Config.Description ~= "",
            ZIndex = Header.ZIndex + 1,
            Parent = TitleStack,
        })

        local HeaderActions = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 22),
            LayoutOrder = 2,
            ZIndex = Header.ZIndex + 1,
            Parent = HeaderRow,
        })
        Create.List(HeaderActions, Enum.FillDirection.Horizontal, 4, {
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        local Divider = New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.6,
            Size = UDim2.new(1, 0, 0, 1),
            LayoutOrder = 1,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })

        local Body: ScrollingFrame = New("ScrollingFrame", {
            Name = "Body",
            AutomaticSize = Enum.AutomaticSize.None,
            AutomaticCanvasSize = if Config.MaxHeight then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
            CanvasSize = UDim2.new(),
            ScrollingEnabled = Config.MaxHeight ~= nil,
            ScrollBarThickness = 0,
            Size = UDim2.new(1, 0, 0, Config.MaxHeight or 0),
            LayoutOrder = 2,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Create.Padding(Body, 10, 12, 12, 12)
        local BodyList = Create.List(Body, Enum.FillDirection.Vertical, 8)

        local Box = {
            Type = "Groupbox",
            Name = Config.Name,
            Description = Config.Description,
            Tab = Tab,
            BoxHolder = Slot,
            Holder = Card,
            Container = Body,
            Visible = Config.Visible ~= false,
            Collapsed = false,
            MaxHeight = Config.MaxHeight,
            PopOutEnabled = Config.PopOut ~= false,
            PopOutWidth = Config.PopOutWidth,
            PoppedOut = false,
            PopOutFloat = nil,
            PopOutPlaceholder = nil,
            Elements = {},
            DependencyBoxes = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        local PopOutBtn: any = nil
        local CollapseBtn: any = nil

        if Box.PopOutEnabled then
            PopOutBtn = Primitives.IconButton({
                Icon = "maximize-2",
                Size = 20,
                IconSize = 11,
                Filled = false,
                LayoutOrder = 1,
                ZIndex = Header.ZIndex + 2,
                Parent = HeaderActions,
                Callback = function()
                    Box:TogglePoppedOut()
                end,
            })
            Cleanup:Give(PopOutBtn)
        end

        if not Config.DisableCollapsing then
            CollapseBtn = Primitives.IconButton({
                Icon = "chevron-up",
                Size = 20,
                IconSize = 12,
                Filled = false,
                LayoutOrder = 2,
                ZIndex = Header.ZIndex + 2,
                Parent = HeaderActions,
                Callback = function()
                    Box:ToggleCollapsed()
                end,
            })
            Cleanup:Give(CollapseBtn)
        end

        function Box:Resize()
            if Box.Destroyed then
                return
            end
            if Box.MaxHeight then
                Body.AutomaticSize = Enum.AutomaticSize.None
                Body.AutomaticCanvasSize = Enum.AutomaticSize.Y
                Body.ScrollingEnabled = true
                Body.ScrollBarThickness = 0
                Body.Size = UDim2.new(1, 0, 0, Box.MaxHeight)
            else
                Body.AutomaticSize = Enum.AutomaticSize.None
                Body.AutomaticCanvasSize = Enum.AutomaticSize.None
                Body.ScrollingEnabled = false
                Body.ScrollBarThickness = 0
                local Scale = math.max(0.25, Library.DPIScale)
                local ContentH = BodyList.AbsoluteContentSize.Y / Scale
                local TargetH = if ContentH > 0 then math.ceil(ContentH + 22) else 0
                Body.Size = UDim2.new(1, 0, 0, TargetH)
            end
            if Box._ParentGroupbox and Box._ParentGroupbox.Resize then
                Box._ParentGroupbox:Resize()
            end
        end

        Cleanup:Give(BodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            Box:Resize()
        end))
        Cleanup:Give(Body.ChildAdded:Connect(function()
            task.defer(function()
                Box:Resize()
            end)
        end))
        Cleanup:Give(Body.ChildRemoved:Connect(function()
            task.defer(function()
                Box:Resize()
            end)
        end))

        -- Nested Groupbox support:
        --   Groupbox:AddGroupbox({ Name, Collapsed }) -> Clean boxless collapsible section (or Boxed = true)
        --   Groupbox:AddDrawnGroupbox({ Name, IconName, Variant }) -> Recessed drawn inner card
        function Box:AddGroupbox(SubInfo: any)
            local Parsed: { [string]: any } = if typeof(SubInfo) == "table" then table.clone(SubInfo) else { Name = tostring(SubInfo or "Section") }
            if Parsed.Icon and not Parsed.IconName then
                Parsed.IconName = Parsed.Icon
            end
            if Parsed.PopOut == nil then
                Parsed.PopOut = false
            end
            local IsBoxed = Parsed.Boxed == true or Parsed.Variant == "Compact" or Parsed.Variant == "Drawn"
            local Nested = Groupbox.Create(Tab, Body, Parsed)
            Nested._ParentGroupbox = Box
            if IsBoxed then
                Nested.Holder.BackgroundColor3 = Library.Scheme.BackgroundColor
            else
                Nested.Holder.BackgroundTransparency = 1
                local S = Nested.Holder:FindFirstChildOfClass("UIStroke")
                if S then S.Transparency = 1 end
            end
            table.insert(Box.Elements, Nested)
            task.defer(function()
                Nested:Resize()
                Box:Resize()
            end)
            return Nested
        end
        Box.AddSubGroupbox = Box.AddGroupbox

        function Box:AddDrawnGroupbox(SubInfo: any)
            local Parsed: { [string]: any } = if typeof(SubInfo) == "table" then table.clone(SubInfo) else { Name = tostring(SubInfo or "Section") }
            Parsed.Boxed = true
            return Box:AddGroupbox(Parsed)
        end

        function Box:SetDescription(Text: string?)
            Box.Description = Text
            DescLabel.Text = Text or ""
            DescLabel.Visible = typeof(Text) == "string" and Text ~= ""
        end

        function Box:SetCollapsed(Collapsed: boolean)
            if Config.DisableCollapsing then
                return
            end
            Box.Collapsed = Collapsed == true
            Body.Visible = not Box.Collapsed
            Divider.Visible = not Box.Collapsed
            if CollapseBtn then
                Animator.Tween(CollapseBtn.Icon, { Rotation = if Box.Collapsed then 180 else 0 }, "Fast")
            end
        end

        function Box:ToggleCollapsed()
            Box:SetCollapsed(not Box.Collapsed)
        end

        function Box:SetMaxHeight(Height: number?)
            Box.MaxHeight = Height
            Box:Resize()
        end

        function Box:SetPoppedOut(Value: boolean, FloatPos: UDim2?)
            if not Box.PopOutEnabled or Box.Destroyed then
                return
            end
            local Target = Value == true
            if Box.PoppedOut == Target then
                return
            end

            if Target then
                Screen.Init()
                local Width = Box.PopOutWidth or math.max(240, math.floor(Card.AbsoluteSize.X / Library.DPIScale))
                local AbsPos = Card.AbsolutePosition
                local Inset = Services.GuiService:GetGuiInset()

                local Placeholder = Primitives.Glass({
                    Name = "PopOutPlaceholder",
                    BackgroundColor3 = "PanelColor",
                    BackgroundTransparency = 0.65,
                    Size = UDim2.new(1, 0, 0, 40),
                    ZIndex = Slot.ZIndex + 1,
                    Parent = Slot,
                }, Primitives.Radius.Card)
                Create.Padding(Placeholder, 0, 12, 0, 12)
                New("TextLabel", {
                    Size = UDim2.new(1, -28, 1, 0),
                    Text = Box.Name .. "  <font transparency='0.5'>(popped out)</font>",
                    FontFace = "FontMedium",
                    TextTransparency = 0.35,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = Placeholder.ZIndex + 1,
                    Parent = Placeholder,
                })
                local DockBack = Primitives.IconButton({
                    Icon = "minimize-2",
                    Size = 22,
                    IconSize = 12,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.fromScale(1, 0.5),
                    ZIndex = Placeholder.ZIndex + 2,
                    Parent = Placeholder,
                    Callback = function()
                        Box:SetPoppedOut(false)
                    end,
                })

                local Float = New("Frame", {
                    Name = "PopOut_" .. tostring(Box.Name),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Position = FloatPos or UDim2.fromOffset(AbsPos.X, AbsPos.Y + Inset.Y),
                    Size = UDim2.fromOffset(Width, 0),
                    ZIndex = 5,
                    Parent = Library.Layers.Floats,
                })
                local FloatScale = Screen.AddScale(Float)
                Card.Parent = Float

                if Groupbox.MakeDraggable then
                    Groupbox.MakeDraggable(Float, Header, true)
                end

                Box.PopOutFloat = Float
                Box.PopOutScale = FloatScale
                Box.PopOutPlaceholder = Placeholder
                Box._DockBackBtn = DockBack
                Box.PoppedOut = true
                if PopOutBtn then
                    PopOutBtn:SetIcon("minimize-2")
                end
            else
                Card.Parent = Slot
                if Box._DockBackBtn then
                    Box._DockBackBtn:Destroy()
                    Box._DockBackBtn = nil
                end
                if Box.PopOutPlaceholder then
                    Box.PopOutPlaceholder:Destroy()
                    Box.PopOutPlaceholder = nil
                end
                if Box.PopOutScale then
                    Screen.RemoveScale(Box.PopOutScale)
                    Box.PopOutScale = nil
                end
                if Box.PopOutFloat then
                    Box.PopOutFloat:Destroy()
                    Box.PopOutFloat = nil
                end
                Box.PoppedOut = false
                if PopOutBtn then
                    PopOutBtn:SetIcon("maximize-2")
                end
            end
        end

        function Box:TogglePoppedOut()
            Box:SetPoppedOut(not Box.PoppedOut)
        end

        function Box:SetVisible(Visible: boolean)
            Box.Visible = Visible == true
            Slot.Visible = Box.Visible
            if Box.PopOutFloat then
                Box.PopOutFloat.Visible = Box.Visible
            end
        end

        function Box:Show() Box:SetVisible(true) end
        function Box:Hide() Box:SetVisible(false) end

        function Box:Destroy()
            if Box.Destroyed then
                return
            end
            if Box.PoppedOut then
                Box:SetPoppedOut(false)
            end
            Box.Destroyed = true
            for Index = #Box.Elements, 1, -1 do
                local E = Box.Elements[Index]
                if E and E.Destroy then E:Destroy() end
            end
            table.clear(Box.Elements)
            for Index = #Box.DependencyBoxes, 1, -1 do
                local D = Box.DependencyBoxes[Index]
                if D and D.Destroy then D:Destroy() end
            end
            table.clear(Box.DependencyBoxes)
            Cleanup:Clean()
            Slot:Destroy()
            if Tab and Tab.Groupboxes then
                Tab.Groupboxes[Config.Name] = nil
            end
        end

        if Groupbox.ContainerMeta then
            setmetatable(Box, Groupbox.ContainerMeta)
        end

        if Config.Collapsed and not Config.DisableCollapsing then
            Box:SetCollapsed(true)
        end

        if Tab and Tab.Groupboxes then
            Tab.Groupboxes[Config.Name] = Box
        end

        return Box
    end

    return Groupbox
end

__MODULES["containers/Tabbox"] = function()
    --[[
        containers/Tabbox
        Frosted liquid-glass card with a segmented pill tab header. Each sub-tab
        inherits BaseContainer so it holds any elements.
    ]]

    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Tabbox = {}
    Tabbox.ContainerMeta = nil -- assigned by BaseContainer

    function Tabbox.Create(ParentTab: any, ParentColumn: GuiObject, Info: { [string]: any }?)
        local Config = Util.Validate(Info, {
            Side = 1,
            Name = nil,
            MaxHeight = nil,
        })
        local Cleanup = Maid.new()

        local Card = Primitives.Glass({
            Name = "Tabbox_" .. tostring(Config.Name or "Tabs"),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromScale(1, 0),
            ClipsDescendants = true,
            ZIndex = (ParentColumn.ZIndex or 1) + 1,
            Parent = ParentColumn,
        }, Primitives.Radius.Card)
        Create.List(Card, Enum.FillDirection.Vertical, 0)

        local HeaderBar = New("Frame", {
            Name = "TabHeader",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 38),
            LayoutOrder = 0,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Create.Padding(HeaderBar, 6, 8, 6, 8)
        Create.List(HeaderBar, Enum.FillDirection.Horizontal, 4, {
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })

        New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.6,
            Size = UDim2.new(1, 0, 0, 1),
            LayoutOrder = 1,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })

        local BodyHost = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 2,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })

        local Box = {
            Type = "Tabbox",
            Name = Config.Name,
            Tab = ParentTab,
            BoxHolder = Card,
            Holder = Card,
            ActiveTab = nil,
            MaxHeight = Config.MaxHeight,
            Tabs = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        function Box:Resize()
            if Box.ActiveTab and Box.ActiveTab.Resize then
                Box.ActiveTab:Resize()
            end
        end

        function Box:SetMaxHeight(H: number?)
            Box.MaxHeight = H
            Box:Resize()
        end

        function Box:UpdateCorners() end

        function Box:AddTab(Name: string?, IconName: any?, MaxHeight: number?)
            local TabName = Name or ("Tab " .. tostring(Util.TableSize(Box.Tabs) + 1))
            local SubCleanup = Maid.new()

            local TabBtn = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = HeaderBar.ZIndex + 1,
                Parent = HeaderBar,
            })
            Create.Corner(TabBtn, Primitives.Radius.Small)

            local BtnInner = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(0, 1),
                ZIndex = TabBtn.ZIndex + 1,
                Parent = TabBtn,
            })
            Create.List(BtnInner, Enum.FillDirection.Horizontal, 6, {
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
            })

            local BtnIcon: ImageLabel?
            if IconName then
                BtnIcon = Icons.Create(IconName, {
                    Size = UDim2.fromOffset(14, 14),
                    ImageTransparency = 0.4,
                    ZIndex = TabBtn.ZIndex + 1,
                    Parent = BtnInner,
                })
            end

            local BtnLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.fromScale(0, 1),
                Text = TabName,
                FontFace = "FontSemi",
                TextSize = 12,
                TextTransparency = 0.4,
                Visible = Name ~= nil and Util.Trim(tostring(Name)) ~= "",
                LayoutOrder = 1,
                ZIndex = TabBtn.ZIndex + 1,
                Parent = BtnInner,
            })

            local EffectiveMax = MaxHeight or Box.MaxHeight
            local Body = New("ScrollingFrame", {
                AutomaticSize = if EffectiveMax then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
                AutomaticCanvasSize = if EffectiveMax then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
                CanvasSize = UDim2.new(),
                ScrollingEnabled = EffectiveMax ~= nil,
                ScrollBarThickness = 0,
                Size = UDim2.new(1, 0, 0, EffectiveMax or 0),
                Visible = false,
                ZIndex = BodyHost.ZIndex + 1,
                Parent = BodyHost,
            })
            Create.Padding(Body, 10, 12, 12, 12)
            Create.List(Body, Enum.FillDirection.Vertical, 8)

            local SubTab = {
                Type = "SubTab",
                Name = TabName,
                Tab = ParentTab,
                Tabbox = Box,
                ButtonHolder = TabBtn,
                Container = Body,
                MaxHeight = MaxHeight,
                Elements = {},
                DependencyBoxes = {},
                Destroyed = false,
                Maid = SubCleanup,
            }

            local Hovered = false
            local function PaintButton()
                local Active = Box.ActiveTab == SubTab
                Animator.Tween(TabBtn, {
                    BackgroundTransparency = if Active then 0.25 elseif Hovered then 0.6 else 1,
                }, "Fast")
                Animator.Tween(BtnLabel, {
                    TextTransparency = if Active then 0 elseif Hovered then 0.2 else 0.45,
                }, "Fast")
                if BtnIcon then
                    Animator.Tween(BtnIcon, {
                        ImageTransparency = if Active then 0 elseif Hovered then 0.2 else 0.45,
                        ImageColor3 = if Active then Theme.Get("AccentColor") else Theme.Get("FontColor"),
                    }, "Fast")
                end
            end

            function SubTab:Show()
                if Box.ActiveTab == SubTab then
                    return
                end
                local Prev = Box.ActiveTab
                Box.ActiveTab = SubTab
                if Prev then
                    Prev:Hide()
                end
                Body.Visible = true
                PaintButton()
                SubTab:Resize()
            end

            function SubTab:Hide()
                Body.Visible = false
                PaintButton()
            end

            function SubTab:Resize()
                local Limit = SubTab.MaxHeight or Box.MaxHeight
                if Limit then
                    Body.AutomaticSize = Enum.AutomaticSize.None
                    Body.AutomaticCanvasSize = Enum.AutomaticSize.Y
                    Body.ScrollingEnabled = true
                    Body.ScrollBarThickness = 0
                    Body.Size = UDim2.new(1, 0, 0, Limit)
                else
                    Body.AutomaticSize = Enum.AutomaticSize.Y
                    Body.AutomaticCanvasSize = Enum.AutomaticSize.None
                    Body.ScrollingEnabled = false
                    Body.ScrollBarThickness = 0
                    Body.Size = UDim2.fromScale(1, 0)
                end
            end

            function SubTab:SetMaxHeight(H: number?)
                SubTab.MaxHeight = H
                SubTab:Resize()
            end

            function SubTab:Destroy()
                if SubTab.Destroyed then
                    return
                end
                SubTab.Destroyed = true
                for Index = #SubTab.Elements, 1, -1 do
                    local E = SubTab.Elements[Index]
                    if E and E.Destroy then E:Destroy() end
                end
                SubCleanup:Clean()
                TabBtn:Destroy()
                Body:Destroy()
                Box.Tabs[TabName] = nil
            end

            Input.Track(TabBtn, {
                Hover = function(H)
                    Hovered = H
                    PaintButton()
                end,
                Click = function()
                    SubTab:Show()
                end,
            }, SubCleanup)
            SubCleanup:Give(Theme.OnUpdate(PaintButton))

            if Tabbox.ContainerMeta then
                setmetatable(SubTab, Tabbox.ContainerMeta)
            end

            Box.Tabs[TabName] = SubTab
            if not Box.ActiveTab then
                SubTab:Show()
            else
                PaintButton()
            end

            return SubTab, TabName
        end

        function Box:Destroy()
            if Box.Destroyed then
                return
            end
            Box.Destroyed = true
            for _, Sub in Box.Tabs do
                Sub:Destroy()
            end
            table.clear(Box.Tabs)
            Cleanup:Clean()
            Card:Destroy()
        end

        if ParentTab and ParentTab.Tabboxes then
            if Config.Name then
                ParentTab.Tabboxes[Config.Name] = Box
            else
                table.insert(ParentTab.Tabboxes, Box)
            end
        end

        return Box
    end

    return Tabbox
end

__MODULES["containers/ModuleCard"] = function()
    --[[
        containers/ModuleCard
        Pluto Library v2.0 — Expandable 3-Column Masonry Module Card:
          - Pin-to-top button, quick keybind pill, smooth pill toggle switch,
            expand/collapse settings drawer hosting any BaseContainer control.
          - Registers in Library.Toggles[Idx] & Library.Modules[Idx] for SaveManager.
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")

    local New = Create.New

    local ModuleCard = {}
    ModuleCard.ContainerMeta = nil -- assigned by containers/BaseContainer

    local DefaultInfo = {
        Name = "Module",
        Description = nil,
        Default = false,
        Expanded = false,
        Column = nil,
        Keybind = nil,
        Pinned = false,
        Visible = true,
        Callback = function() end,
    }

    function ModuleCard.Create(Tab: any, ParentCol: GuiObject, Idx: any, Info: { [string]: any }?)
        local Config = Util.Validate(Info, DefaultInfo)
        local Cleanup = Maid.new()

        local BaseOrder = #Tab.Modules + 1
        local Card = Primitives.Glass({
            Name = "Module_" .. tostring(Idx),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromScale(1, 0),
            ClipsDescendants = true,
            Visible = Config.Visible ~= false,
            LayoutOrder = if Config.Pinned then (-1000 + BaseOrder) else BaseOrder,
            ZIndex = (ParentCol.ZIndex or 1) + 1,
            Parent = ParentCol,
        }, Primitives.Radius.Card)
        Create.List(Card, Enum.FillDirection.Vertical, 0)

        local CardStroke = Card:FindFirstChildOfClass("UIStroke")

        -- Top Header Area
        local Header = New("Frame", {
            Name = "Header",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 0,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Create.Padding(Header, 10, 12, 10, 12)
        Create.List(Header, Enum.FillDirection.Vertical, 5)

        local TopRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 22),
            LayoutOrder = 0,
            ZIndex = Header.ZIndex + 1,
            Parent = Header,
        })
        Create.List(TopRow, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local NameBtn = New("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Text = Config.Name,
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 0,
            ZIndex = TopRow.ZIndex + 1,
            Parent = TopRow,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = NameBtn })

        -- Optional quick keybind badge
        local BindBadge: TextLabel? = nil
        if typeof(Config.Keybind) == "string" and Config.Keybind ~= "" and Config.Keybind ~= "None" then
            BindBadge = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "MainColor",
                Size = UDim2.fromOffset(0, 18),
                Text = Config.Keybind,
                FontFace = "FontSemi",
                TextColor3 = "MutedColor",
                TextSize = 10,
                LayoutOrder = 1,
                ZIndex = TopRow.ZIndex + 1,
                Parent = TopRow,
            })
            Create.Corner(BindBadge :: TextLabel, 5)
            Create.Padding(BindBadge :: TextLabel, 0, 6, 0, 6)
        end

        -- Pin button
        local PinBtn = Primitives.IconButton({
            Icon = "pin",
            Size = 20,
            IconSize = 11,
            Filled = false,
            LayoutOrder = 2,
            ZIndex = TopRow.ZIndex + 1,
            Parent = TopRow,
        })
        Cleanup:Give(PinBtn)

        -- Expand Drawer Chevron (visible automatically once child elements are added)
        local ExpandBtn = Primitives.IconButton({
            Icon = "chevron-down",
            Size = 20,
            IconSize = 12,
            Filled = false,
            LayoutOrder = 3,
            ZIndex = TopRow.ZIndex + 1,
            Parent = TopRow,
        })
        ExpandBtn.Button.Visible = false
        Cleanup:Give(ExpandBtn)

        -- Pill Toggle Switch
        local SwitchTrack = New("TextButton", {
            Name = "Switch",
            BackgroundColor3 = "MainColor",
            Size = UDim2.fromOffset(36, 19),
            Text = "",
            LayoutOrder = 4,
            ZIndex = TopRow.ZIndex + 1,
            Parent = TopRow,
        })
        Create.Corner(SwitchTrack, "full")
        local SwitchKnob = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 2, 0.5, 0),
            Size = UDim2.fromOffset(15, 15),
            BackgroundColor3 = "WhiteColor",
            ZIndex = SwitchTrack.ZIndex + 1,
            Parent = SwitchTrack,
        })
        Create.Corner(SwitchKnob, "full")

        local DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Config.Description or "",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = typeof(Config.Description) == "string" and Config.Description ~= "",
            LayoutOrder = 1,
            ZIndex = Header.ZIndex + 1,
            Parent = Header,
        })

        -- Collapsible Settings Drawer
        local Divider = New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.45,
            Size = UDim2.new(1, 0, 0, 1),
            Visible = false,
            LayoutOrder = 1,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })

        local Drawer = New("Frame", {
            Name = "Drawer",
            AutomaticSize = Enum.AutomaticSize.None,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            ClipsDescendants = true,
            Visible = false,
            LayoutOrder = 2,
            ZIndex = Card.ZIndex + 1,
            Parent = Card,
        })
        Create.Padding(Drawer, 8, 12, 12, 12)
        local DrawerList = Create.List(Drawer, Enum.FillDirection.Vertical, 8)

        local Mod = {
            Type = "Toggle",
            IsModule = true,
            Idx = Idx,
            Name = Config.Name,
            Text = Config.Name,
            Description = Config.Description,
            Tab = Tab,
            Holder = Card,
            Container = Drawer,
            Value = Config.Default == true,
            Default = Config.Default == true,
            Expanded = Config.Expanded == true,
            Pinned = Config.Pinned == true,
            Visible = Config.Visible ~= false,
            Elements = {},
            DependencyBoxes = {},
            Callback = Config.Callback,
            Changed = nil :: ((boolean) -> ())?,
            Destroyed = false,
            Maid = Cleanup,
        }

        local function PaintSwitch()
            local On = Mod.Value
            Animator.Tween(SwitchTrack, {
                BackgroundColor3 = if On then Theme.Get("AccentColor") else Theme.Get("MainColor"),
            }, "Fast")
            Animator.Tween(SwitchKnob, {
                Position = UDim2.new(0, if On then 19 else 2, 0.5, 0),
                BackgroundColor3 = if On then Theme.Get("WhiteColor") else Theme.Get("MutedColor"),
            }, "Bounce")
            if CardStroke then
                CardStroke.Transparency = 1
            end
        end

        function Mod:Resize()
            if Mod.Destroyed then return end
            local HasChildren = #Mod.Elements > 0
            ExpandBtn.Button.Visible = HasChildren
            local ShowDrawer = HasChildren and Mod.Expanded
            Divider.Visible = ShowDrawer
            Drawer.Visible = ShowDrawer
            if ShowDrawer then
                local Scale = math.max(0.25, Library.DPIScale)
                local H = DrawerList.AbsoluteContentSize.Y / Scale
                Drawer.Size = UDim2.new(1, 0, 0, if H > 0 then math.ceil(H + 20) else 0)
            else
                Drawer.Size = UDim2.new(1, 0, 0, 0)
            end
        end

        function Mod:SetExpanded(State: boolean)
            Mod.Expanded = State == true
            Animator.Tween(ExpandBtn.Icon, { Rotation = if Mod.Expanded then 180 else 0 }, "Bounce")
            Mod:Resize()
        end

        function Mod:SetPinned(State: boolean)
            Mod.Pinned = State == true
            Card.LayoutOrder = if Mod.Pinned then (-1000 + BaseOrder) else BaseOrder
            PinBtn:SetActive(Mod.Pinned)
        end

        function Mod:SetValue(Val: boolean)
            Mod.Value = Val == true
            PaintSwitch()
            Util.SafeCall(Mod.Callback, Mod.Value)
            if Mod.Changed then Util.SafeCall(Mod.Changed, Mod.Value) end
            Library:UpdateDependencyBoxes()
        end

        function Mod:OnChanged(Cb: (boolean) -> ())
            Mod.Changed = Cb
        end

        function Mod:SetVisible(V: boolean)
            Mod.Visible = V == true
            Card.Visible = Mod.Visible
        end

        function Mod:Destroy()
            if Mod.Destroyed then return end
            Mod.Destroyed = true
            Cleanup:Clean()
            Card:Destroy()
            if Idx ~= nil then
                Library.Toggles[Idx] = nil
                Library.Modules[Idx] = nil
            end
        end

        Cleanup:Give(DrawerList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            Mod:Resize()
        end))
        Cleanup:Give(Drawer.ChildAdded:Connect(function()
            task.defer(function() Mod:Resize() end)
        end))
        Cleanup:Give(SwitchTrack.MouseButton1Click:Connect(function()
            Mod:SetValue(not Mod.Value)
        end))
        Cleanup:Give(NameBtn.MouseButton1Click:Connect(function()
            if #Mod.Elements > 0 then
                Mod:SetExpanded(not Mod.Expanded)
            else
                Mod:SetValue(not Mod.Value)
            end
        end))
        Cleanup:Give(ExpandBtn.Button.Activated:Connect(function()
            Mod:SetExpanded(not Mod.Expanded)
        end))
        Cleanup:Give(PinBtn.Button.Activated:Connect(function()
            Mod:SetPinned(not Mod.Pinned)
        end))
        Cleanup:Give(Theme.OnUpdate(PaintSwitch))

        if ModuleCard.ContainerMeta then
            setmetatable(Mod, ModuleCard.ContainerMeta)
        end

        PaintSwitch()
        if Mod.Expanded then ExpandBtn.Icon.Rotation = 180 end
        if Mod.Pinned then PinBtn:SetActive(true) end

        if Idx ~= nil then
            Library.Toggles[Idx] = Mod
            Library.Modules[Idx] = Mod
        end
        table.insert(Tab.Modules, Mod)
        if Tab.UpdateBadge then Tab:UpdateBadge() end

        local _ = DescLabel
        return Mod
    end

    return ModuleCard
end

__MODULES["containers/Section"] = function()
    --[[
        containers/Section
        Lightweight collapsible section container for Groupboxes & ModuleCards
        (clean alternative to nested groupboxes):
          - Supports Title, Description, Icon, Collapsible (default true), Collapsed
          - Full BaseContainer element builder API (:AddToggle, :AddSlider, :AddDropdown, etc.)
          - Bouncy chevron animation & automatic parent Groupbox height sync
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Animator = __require("anim/Animator")
    local Maid = __require("core/Maid")

    local New = Create.New

    local Section = {}
    Section.ContainerMeta = nil -- assigned by containers/BaseContainer

    function Section.Create(ParentContainer: any, ...: any)
        local First, Second = select(1, ...), select(2, ...)
        local Config: { [string]: any }
        if typeof(First) == "table" then
            Config = First
        else
            Config = {
                Title = tostring(First or "Section"),
                Icon = Second,
            }
        end

        local Title = Config.Title or Config.Name or "Section"
        local Description = Config.Description or Config.Desc
        local Icon = Config.Icon or Config.IconName
        local Collapsible = Config.Collapsible ~= false
        local Collapsed = Config.Collapsed == true
        local Visible = Config.Visible ~= false

        local Cleanup = Maid.new()

        local Wrapper = New("Frame", {
            Name = "Section_" .. tostring(Title),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = 0.48,
            Size = UDim2.fromScale(1, 0),
            Visible = Visible,
            ZIndex = (ParentContainer.Container.ZIndex or 1) + 1,
            Parent = ParentContainer.Container,
        })
        Create.Corner(Wrapper, 8)
        Create.Padding(Wrapper, 8, 10, 8, 10)
        Create.List(Wrapper, Enum.FillDirection.Vertical, 6)

        -- Clickable Header
        local HeaderBtn = New("TextButton", {
            Name = "Header",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Text = "",
            AutoButtonColor = false,
            Active = Collapsible,
            LayoutOrder = 0,
            ZIndex = Wrapper.ZIndex + 1,
            Parent = Wrapper,
        })
        Create.List(HeaderBtn, Enum.FillDirection.Horizontal, 7, { VerticalAlignment = Enum.VerticalAlignment.Center })

        if Icon then
            Icons.Create(Icon, {
                Size = UDim2.fromOffset(14, 14),
                ImageColor3 = "AccentColor",
                LayoutOrder = 0,
                ZIndex = HeaderBtn.ZIndex + 1,
                Parent = HeaderBtn,
            })
        end

        local TextCol = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 1,
            ZIndex = HeaderBtn.ZIndex + 1,
            Parent = HeaderBtn,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TextCol })
        Create.List(TextCol, Enum.FillDirection.Vertical, 1)

        local TitleLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Title,
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = TextCol.ZIndex + 1,
            Parent = TextCol,
        })

        local DescLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Description or "",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = typeof(Description) == "string" and Description ~= "",
            LayoutOrder = 1,
            ZIndex = TextCol.ZIndex + 1,
            Parent = TextCol,
        })

        local Chevron: ImageLabel? = nil
        if Collapsible then
            Chevron = Icons.Create("chevron-down", {
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = "MutedColor",
                Rotation = if Collapsed then -90 else 0,
                LayoutOrder = 2,
                ZIndex = HeaderBtn.ZIndex + 1,
                Parent = HeaderBtn,
            })
        end

        -- Subtle tapered divider under header
        local Rule = New("Frame", {
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 0.72,
            Size = UDim2.new(1, 0, 0, 1),
            Visible = not Collapsed,
            LayoutOrder = 1,
            ZIndex = Wrapper.ZIndex + 1,
            Parent = Wrapper,
        })
        New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.65, 0.45),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = Rule,
        })

        -- Section Body
        local Body = New("Frame", {
            Name = "Body",
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Visible = not Collapsed,
            LayoutOrder = 2,
            ZIndex = Wrapper.ZIndex + 1,
            Parent = Wrapper,
        })
        Create.Padding(Body, 2, 0, 2, 0)
        local BodyList = Create.List(Body, Enum.FillDirection.Vertical, 7)

        local Obj = {
            Type = "Section",
            Name = Title,
            Text = Title,
            Description = Description,
            Tab = ParentContainer.Tab,
            Parent = ParentContainer,
            Holder = Wrapper,
            Container = Body,
            TextLabel = TitleLabel,
            Collapsible = Collapsible,
            Collapsed = Collapsed,
            Visible = Visible,
            Elements = {},
            DependencyBoxes = {},
            Destroyed = false,
            Maid = Cleanup,
        }

        function Obj:Resize()
            if Obj.Destroyed then return end
            if ParentContainer.Resize then
                ParentContainer:Resize()
            end
        end

        function Obj:SetCollapsed(State: boolean)
            if not Obj.Collapsible then return end
            Obj.Collapsed = State == true
            Rule.Visible = not Obj.Collapsed
            Body.Visible = not Obj.Collapsed
            if Chevron then
                Animator.Tween(Chevron, { Rotation = if Obj.Collapsed then -90 else 0 }, "Bounce")
            end
            task.defer(function() Obj:Resize() end)
        end

        function Obj:ToggleCollapsed()
            Obj:SetCollapsed(not Obj.Collapsed)
        end

        function Obj:SetTitle(NewTitle: string)
            Obj.Name = tostring(NewTitle)
            Obj.Text = Obj.Name
            TitleLabel.Text = Obj.Name
        end

        function Obj:SetDescription(NewDesc: string?)
            Obj.Description = NewDesc
            DescLabel.Text = NewDesc or ""
            DescLabel.Visible = typeof(NewDesc) == "string" and NewDesc ~= ""
            task.defer(function() Obj:Resize() end)
        end

        function Obj:SetVisible(V: boolean)
            Obj.Visible = V == true
            Wrapper.Visible = Obj.Visible
            task.defer(function() Obj:Resize() end)
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            Wrapper:Destroy()
            local i = table.find(ParentContainer.Elements, Obj)
            if i then table.remove(ParentContainer.Elements, i) end
            if ParentContainer.Resize then ParentContainer:Resize() end
        end

        if Collapsible then
            Cleanup:Give(HeaderBtn.MouseButton1Click:Connect(function()
                Obj:ToggleCollapsed()
            end))
        end

        Cleanup:Give(BodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            Obj:Resize()
        end))

        if Section.ContainerMeta then
            setmetatable(Obj, Section.ContainerMeta)
        end

        table.insert(ParentContainer.Elements, Obj)
        task.defer(function() Obj:Resize() end)

        local _ = Library
        return Obj
    end

    return Section
end

__MODULES["containers/BaseContainer"] = function()
    --[[
        containers/BaseContainer
        Shared metatable attached to Groupboxes, Tabbox sub-tabs, DependencyBoxes,
        Settings popovers, Dialogs and Loading sidebars. Single source of truth
        for every element builder method.
    ]]

    local Toggle = __require("elements/Toggle")
    local Button = __require("elements/Button")
    local Slider = __require("elements/Slider")
    local Input = __require("elements/Input")
    local Dropdown = __require("elements/Dropdown")
    local Label = __require("elements/Label")
    local Media = __require("elements/Media")
    local ProgressBar = __require("elements/ProgressBar")
    local Segmented = __require("elements/Segmented")
    local List = __require("elements/List")
    local DependencyBox = __require("containers/DependencyBox")
    local Groupbox = __require("containers/Groupbox")
    local Tabbox = __require("containers/Tabbox")
    local ModuleCard = __require("containers/ModuleCard")
    local Section = __require("containers/Section")
    local Settings = __require("elements/Settings")
    local Dialog = __require("overlay/Dialog")
    local Loading = __require("overlay/Loading")

    local Methods = {}

    function Methods:AddToggle(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Toggle.Create(self, Idx, Info)
    end

    function Methods:AddCheckbox(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Toggle.CreateCheckbox(self, Idx, Info)
    end

    function Methods:AddButton(...: any)
        if self.Destroyed then return nil end
        return Button.Create(self, ...)
    end

    function Methods:AddHoldButton(Info: { [string]: any }?)
        if self.Destroyed then return nil end
        local Params = if typeof(Info) == "table" then table.clone(Info) else { Text = tostring(Info or "Hold") }
        if Params.HoldTime == nil then
            Params.HoldTime = tonumber(Params.HoldDuration) or 1.2
        end
        return Button.Create(self, Params)
    end

    function Methods:AddSlider(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Slider.Create(self, Idx, Info)
    end

    function Methods:AddInput(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Input.Create(self, Idx, Info)
    end

    function Methods:AddDropdown(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Dropdown.Create(self, Idx, Info)
    end

    function Methods:AddLabel(...: any)
        if self.Destroyed then return nil end
        return Label.Create(self, ...)
    end

    function Methods:AddParagraph(...: any)
        if self.Destroyed then return nil end
        return Label.CreateParagraph(self, ...)
    end

    function Methods:AddDivider(...: any)
        if self.Destroyed then return nil end
        return Label.CreateDivider(self, ...)
    end

    function Methods:AddViewport(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Media.CreateViewport(self, Idx, Info)
    end

    function Methods:AddImage(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Media.CreateImage(self, Idx, Info)
    end

    function Methods:AddVideo(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Media.CreateVideo(self, Idx, Info)
    end

    function Methods:AddUIPassthrough(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Media.CreatePassthrough(self, Idx, Info)
    end

    function Methods:AddProgressBar(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return ProgressBar.Create(self, Idx, Info)
    end

    function Methods:AddSegmented(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Segmented.Create(self, Idx, Info)
    end

    function Methods:AddList(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return List.Create(self, Idx, Info)
    end

    -- Allow calling :AddKeyPicker / :AddColorPicker directly on ModuleCards & Groupboxes
    function Methods:AddKeyPicker(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        local Params = if typeof(Info) == "table" then table.clone(Info) else {}
        local RowLabel = Label.Create(self, { Text = Params.Text or "Keybind", DoesWrap = false })
        if not RowLabel then return nil end
        if self.IsModule and Params.SyncToggleState then
            local PrevCb = Params.Callback
            Params.SyncToggleState = false
            Params.Callback = function(State)
                if not self.Destroyed and self.SetValue then
                    self:SetValue(State)
                end
                if PrevCb then PrevCb(State) end
            end
        end
        return RowLabel:AddKeyPicker(Idx, Params)
    end

    function Methods:AddColorPicker(Idx: any, Info: { [string]: any }?)
        if self.Destroyed then return nil end
        local Params = if typeof(Info) == "table" then table.clone(Info) else {}
        local RowLabel = Label.Create(self, { Text = Params.Text or "Color", DoesWrap = false })
        if not RowLabel then return nil end
        return RowLabel:AddColorPicker(Idx, Params)
    end

    function Methods:AddDependencyBox()
        if self.Destroyed then return nil end
        return DependencyBox.CreateInline(self)
    end

    function Methods:AddDependencyGroupbox()
        if self.Destroyed then return nil end
        return DependencyBox.CreateGroupbox(self)
    end

    function Methods:AddTabbox(Info: { [string]: any }?)
        if self.Destroyed then return nil end
        return Tabbox.Create(self.Tab, self.Container, Info)
    end

    function Methods:AddSection(...: any)
        if self.Destroyed then return nil end
        return Section.Create(self, ...)
    end

    local Meta = { __index = Methods }

    -- Wire container metatable to all container types
    DependencyBox.ContainerMeta = Meta
    Groupbox.ContainerMeta = Meta
    Tabbox.ContainerMeta = Meta
    ModuleCard.ContainerMeta = Meta
    Section.ContainerMeta = Meta
    Settings.ContainerMeta = Meta
    Dialog.ContainerMeta = Meta
    Loading.ContainerMeta = Meta

    return {
        Meta = Meta,
        Methods = Methods,
    }
end

__MODULES["window/Drag"] = function()
    --[[
        window/Drag
        Dragging (with optional viewport edge/center snapping and accent snap
        guides), resizing with minimum-size clamping, and non-overlapping float
        placement.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Screen = __require("render/Screen")
    local Theme = __require("theme/Theme")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Groupbox = __require("containers/Groupbox")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local Drag = {}
    Library.DraggableElements = Library.DraggableElements or {}
    if Library.ShowDragGuides == nil then
        Library.ShowDragGuides = true
    end

    local function ViewportSize(): Vector2
        local Cam = Services.Workspace.CurrentCamera
        return if Cam then Cam.ViewportSize else Vector2.new(1920, 1080)
    end

    local function SnapAxis(Val: number, ElemSize: number, MinBound: number, MaxBound: number, Margin: number, Distance: number): (number?, number?)
        local Targets = {
            { Val = MinBound + Margin, Guide = MinBound + Margin },
            { Val = MinBound + (MaxBound - MinBound - ElemSize) * 0.5, Guide = MinBound + (MaxBound - MinBound) * 0.5 },
            { Val = MaxBound - ElemSize - Margin, Guide = MaxBound - Margin },
        }
        local BestVal, BestGuide, BestDist = nil, nil, Distance
        for _, T in Targets do
            local D = math.abs(Val - T.Val)
            if D <= BestDist then
                BestDist = D
                BestVal = T.Val
                BestGuide = T.Guide
            end
        end
        return BestVal, BestGuide
    end

    function Drag.MakeDraggable(
        Target: GuiObject,
        Handle: GuiObject,
        IgnoreToggled: boolean?,
        IsMainWindow: boolean?,
        SnapConfig: { Enabled: boolean?, Distance: number?, Margin: number?, AvoidCoreGui: boolean? }?
    )
        local Dragging = false
        local ActiveInput: InputObject? = nil
        local StartMouse = Vector2.zero
        local StartPos = UDim2.new()
        local TargetPos = UDim2.new()
        local EndConn: RBXScriptConnection?
        local SmoothConn: RBXScriptConnection?

        local GuideX: Frame?
        local GuideY: Frame?
        local AxisX: Frame?
        local AxisY: Frame?
        local CenterAxisX: Frame?
        local CenterAxisY: Frame?
        local CoordBadge: TextLabel?

        local function HideGuides()
            if GuideX then GuideX.Visible = false end
            if GuideY then GuideY.Visible = false end
            if AxisX then AxisX.Visible = false end
            if AxisY then AxisY.Visible = false end
            if CenterAxisX then CenterAxisX.Visible = false end
            if CenterAxisY then CenterAxisY.Visible = false end
            if CoordBadge then CoordBadge.Visible = false end
        end

        local function EnsureGuides()
            Screen.Init()
            if not GuideX then
                GuideX = New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0),
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 0.2,
                    Size = UDim2.new(0, 2, 1, 0),
                    Visible = false,
                    ZIndex = 92,
                    Parent = Library.Layers.Tooltips,
                })
            end
            if not GuideY then
                GuideY = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 0.2,
                    Size = UDim2.new(1, 0, 0, 2),
                    Visible = false,
                    ZIndex = 92,
                    Parent = Library.Layers.Tooltips,
                })
            end
            if not CenterAxisX then
                CenterAxisX = New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0),
                    Position = UDim2.fromScale(0.5, 0),
                    BackgroundColor3 = "OutlineColor",
                    BackgroundTransparency = 0.55,
                    Size = UDim2.new(0, 1, 1, 0),
                    Visible = false,
                    ZIndex = 89,
                    Parent = Library.Layers.Tooltips,
                })
            end
            if not CenterAxisY then
                CenterAxisY = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.fromScale(0, 0.5),
                    BackgroundColor3 = "OutlineColor",
                    BackgroundTransparency = 0.55,
                    Size = UDim2.new(1, 0, 0, 1),
                    Visible = false,
                    ZIndex = 89,
                    Parent = Library.Layers.Tooltips,
                })
            end
            if not AxisX then
                AxisX = New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0),
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 0.58,
                    Size = UDim2.new(0, 1, 1, 0),
                    Visible = false,
                    ZIndex = 90,
                    Parent = Library.Layers.Tooltips,
                })
            end
            if not AxisY then
                AxisY = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 0.58,
                    Size = UDim2.new(1, 0, 0, 1),
                    Visible = false,
                    ZIndex = 90,
                    Parent = Library.Layers.Tooltips,
                })
            end
            if not CoordBadge then
                CoordBadge = New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = "BackgroundColor",
                    BackgroundTransparency = 0.08,
                    Size = UDim2.fromOffset(0, 22),
                    Text = "X: 0  Y: 0",
                    FontFace = "FontSemi",
                    TextColor3 = "FontColor",
                    TextSize = 10,
                    Visible = false,
                    ZIndex = 95,
                    Parent = Library.Layers.Tooltips,
                })
                Create.Corner(CoordBadge :: TextLabel, 6)
                Create.Stroke(CoordBadge :: TextLabel, "AccentColor", 0.35, 1)
                Create.Padding(CoordBadge :: TextLabel, 0, 8, 0, 8)
            end
        end

        local function StopDrag()
            if not Dragging then return end
            Dragging = false
            ActiveInput = nil
            HideGuides()
            if EndConn then
                EndConn:Disconnect()
                EndConn = nil
            end
            if SmoothConn then
                SmoothConn:Disconnect()
                SmoothConn = nil
            end
        end

        local BeganConn = Handle.InputBegan:Connect(function(InputObj: InputObject)
            if not Input.IsClick(InputObj) then
                return
            end
            if IsMainWindow and Library.CantDragForced then
                return
            end
            Dragging = true
            ActiveInput = InputObj
            StartMouse = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
            StartPos = Target.Position
            TargetPos = Target.Position

            if EndConn then EndConn:Disconnect() end
            EndConn = InputObj.Changed:Connect(function()
                if InputObj.UserInputState == Enum.UserInputState.End or InputObj.UserInputState == Enum.UserInputState.Cancel then
                    StopDrag()
                end
            end)

            if SmoothConn then SmoothConn:Disconnect() end
            SmoothConn = Services.RunService.RenderStepped:Connect(function(Dt)
                if not Dragging or not Target.Parent then
                    StopDrag()
                    return
                end
                local Cur = Target.Position
                local Alpha = math.clamp(1 - math.exp(-28 * Dt), 0.18, 1)
                local LerpX = Cur.X.Offset + (TargetPos.X.Offset - Cur.X.Offset) * Alpha
                local LerpY = Cur.Y.Offset + (TargetPos.Y.Offset - Cur.Y.Offset) * Alpha
                Target.Position = UDim2.new(TargetPos.X.Scale, LerpX, TargetPos.Y.Scale, LerpY)
            end)
        end)

        local GlobalEndConn = UserInputService.InputEnded:Connect(function(InputObj: InputObject)
            if not Dragging then return end
            if InputObj == ActiveInput or InputObj.UserInputType == Enum.UserInputType.MouseButton1 or InputObj.UserInputType == Enum.UserInputType.Touch then
                StopDrag()
            end
        end)

        local ChangedConn = UserInputService.InputChanged:Connect(function(InputObj: InputObject)
            if not Dragging or not Input.IsMove(InputObj) then
                return
            end
            if (not IgnoreToggled and not Library.Toggled) or (IsMainWindow and Library.CantDragForced) or not Target.Parent then
                StopDrag()
                return
            end

            local VP = ViewportSize()
            local ElemSize = Target.AbsoluteSize
            local Delta = Vector2.new(InputObj.Position.X, InputObj.Position.Y) - StartMouse
            local NewX = StartPos.X.Offset + Delta.X
            local NewY = StartPos.Y.Offset + Delta.Y

            -- Clamp within viewport so window/HUD can never get lost off-screen
            local MinVisible = 64
            local AbsXRaw = StartPos.X.Scale * VP.X + NewX
            local AbsYRaw = StartPos.Y.Scale * VP.Y + NewY
            local ClampedAbsX = math.clamp(AbsXRaw, -ElemSize.X + MinVisible, VP.X - MinVisible)
            local ClampedAbsY = math.clamp(AbsYRaw, 4, VP.Y - 40)
            NewX = ClampedAbsX - StartPos.X.Scale * VP.X
            NewY = ClampedAbsY - StartPos.Y.Scale * VP.Y

            if SnapConfig and SnapConfig.Enabled then
                local TopInset, BotInset = Vector2.zero, Vector2.zero
                if SnapConfig.AvoidCoreGui ~= false then
                    local Ok, TL, BR = pcall(Services.GuiService.GetGuiInset, Services.GuiService)
                    if Ok and TL and BR then
                        TopInset, BotInset = TL, BR
                    end
                end
                local Dist = SnapConfig.Distance or 24
                local Margin = SnapConfig.Margin or 10
                local AbsX = StartPos.X.Scale * VP.X + NewX
                local AbsY = StartPos.Y.Scale * VP.Y + NewY

                local SX, GX = SnapAxis(AbsX, ElemSize.X, TopInset.X, VP.X - BotInset.X, Margin, Dist)
                local SY, GY = SnapAxis(AbsY, ElemSize.Y, TopInset.Y, VP.Y - BotInset.Y, Margin, Dist)

                EnsureGuides()
                if SX and GuideX then
                    NewX = SX - StartPos.X.Scale * VP.X
                    GuideX.Position = UDim2.fromOffset(GX :: number, 0)
                    GuideX.Visible = true
                elseif GuideX then
                    GuideX.Visible = false
                end

                if SY and GuideY then
                    NewY = SY - StartPos.Y.Scale * VP.Y
                    GuideY.Position = UDim2.fromOffset(0, GY :: number)
                    GuideY.Visible = true
                elseif GuideY then
                    GuideY.Visible = false
                end
            end

            TargetPos = UDim2.new(StartPos.X.Scale, NewX, StartPos.Y.Scale, NewY)

            -- Descartes Coordinate Guides & live theme-accented (X, Y) readout
            if Library.ShowDragGuides ~= false then
                EnsureGuides()
                local AbsPos = Vector2.new(StartPos.X.Scale * VP.X + NewX, StartPos.Y.Scale * VP.Y + NewY)
                local CenterX = AbsPos.X + ElemSize.X * 0.5
                local CenterY = AbsPos.Y + ElemSize.Y * 0.5
                local HalfW, HalfH = VP.X * 0.5, VP.Y * 0.5
                local AlignedX = math.abs(CenterX - HalfW) <= 8
                local AlignedY = math.abs(CenterY - HalfH) <= 8

                if CenterAxisX then
                    CenterAxisX.Visible = true
                    CenterAxisX.BackgroundColor3 = if AlignedX then Theme.Get("AccentColor") else Theme.Get("OutlineColor")
                    CenterAxisX.BackgroundTransparency = if AlignedX then 0.15 else 0.7
                end
                if CenterAxisY then
                    CenterAxisY.Visible = true
                    CenterAxisY.BackgroundColor3 = if AlignedY then Theme.Get("AccentColor") else Theme.Get("OutlineColor")
                    CenterAxisY.BackgroundTransparency = if AlignedY then 0.15 else 0.7
                end
                if AxisX then
                    AxisX.Position = UDim2.fromOffset(CenterX, 0)
                    AxisX.Visible = true
                end
                if AxisY then
                    AxisY.Position = UDim2.fromOffset(0, CenterY)
                    AxisY.Visible = true
                end
                if CoordBadge then
                    local AccentHex = "#" .. (Theme.Get("AccentColor") :: Color3):ToHex()
                    local RelX = math.floor(CenterX - HalfW + 0.5)
                    local RelY = math.floor(HalfH - CenterY + 0.5)
                    CoordBadge.Text = string.format(
                        'X: <font color="%s">%d</font>  Y: <font color="%s">%d</font>  <font color="#7E8398">(%d, %d)</font>',
                        AccentHex,
                        math.floor(AbsPos.X + 0.5),
                        AccentHex,
                        math.floor(AbsPos.Y + 0.5),
                        RelX,
                        RelY
                    )
                    CoordBadge.Position = UDim2.fromOffset(math.clamp(AbsPos.X + 8, 8, VP.X - 190), math.max(8, AbsPos.Y - 28))
                    CoordBadge.Visible = true
                end
            end
        end)

        table.insert(Library.Signals, BeganConn)
        table.insert(Library.Signals, ChangedConn)
        table.insert(Library.Signals, GlobalEndConn)

        Target.Destroying:Once(function()
            StopDrag()
            BeganConn:Disconnect()
            ChangedConn:Disconnect()
            GlobalEndConn:Disconnect()
            if GuideX then GuideX:Destroy() end
            if GuideY then GuideY:Destroy() end
            if AxisX then AxisX:Destroy() end
            if AxisY then AxisY:Destroy() end
            if CenterAxisX then CenterAxisX:Destroy() end
            if CenterAxisY then CenterAxisY:Destroy() end
            if CoordBadge then CoordBadge:Destroy() end
        end)
    end

    function Drag.MakeResizable(
        Target: GuiObject,
        Handle: GuiObject,
        OnResize: (() -> ())?,
        EdgeMode: ("Corner" | "BottomRight" | "BottomLeft" | "TopRight" | "TopLeft" | "Right" | "Bottom" | "Left" | "Top")?,
        OnStateChange: ((boolean) -> ())?
    )
        local Mode = if EdgeMode == "Corner" or EdgeMode == nil then "BottomRight" else EdgeMode
        local Dragging = false
        local ActiveInput: InputObject? = nil
        local StartMouse = Vector2.zero
        local StartW = 0
        local StartH = 0
        local StartPos = UDim2.new()
        local EndConn: RBXScriptConnection?

        local function StopResize()
            if not Dragging then return end
            Dragging = false
            ActiveInput = nil
            if OnStateChange then Util.SafeCall(OnStateChange, false) end
            if EndConn then
                EndConn:Disconnect()
                EndConn = nil
            end
        end

        local BeganConn = Handle.InputBegan:Connect(function(InputObj: InputObject)
            if not Input.IsClick(InputObj) then
                return
            end
            Dragging = true
            ActiveInput = InputObj
            local Scale = math.max(0.5, Library.DPIScale)
            StartMouse = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
            StartW = Target.AbsoluteSize.X / Scale
            StartH = Target.AbsoluteSize.Y / Scale
            StartPos = Target.Position
            if OnStateChange then Util.SafeCall(OnStateChange, true) end

            if EndConn then EndConn:Disconnect() end
            EndConn = InputObj.Changed:Connect(function()
                if InputObj.UserInputState == Enum.UserInputState.End or InputObj.UserInputState == Enum.UserInputState.Cancel then
                    StopResize()
                end
            end)
        end)

        local GlobalEndConn = UserInputService.InputEnded:Connect(function(InputObj: InputObject)
            if not Dragging then return end
            if InputObj == ActiveInput or InputObj.UserInputType == Enum.UserInputType.MouseButton1 or InputObj.UserInputType == Enum.UserInputType.Touch then
                StopResize()
            end
        end)

        local ChangedConn = UserInputService.InputChanged:Connect(function(InputObj: InputObject)
            if not Dragging or not Input.IsMove(InputObj) then
                return
            end
            if not Target.Visible or not Target.Parent then
                StopResize()
                return
            end
            local Scale = math.max(0.5, Library.DPIScale)
            local Delta = (Vector2.new(InputObj.Position.X, InputObj.Position.Y) - StartMouse) / Scale
            local VP = ViewportSize() / Scale
            local Min = Library.MinSize
            local MaxW = math.max(Min.X, VP.X - 16)
            local MaxH = math.max(Min.Y, VP.Y - 16)

            local NextW = StartW
            local NextH = StartH
            local OffsetX = 0
            local OffsetY = 0

            local HasRight = Mode == "Right" or Mode == "BottomRight" or Mode == "TopRight"
            local HasLeft = Mode == "Left" or Mode == "BottomLeft" or Mode == "TopLeft"
            local HasBottom = Mode == "Bottom" or Mode == "BottomRight" or Mode == "BottomLeft"
            local HasTop = Mode == "Top" or Mode == "TopRight" or Mode == "TopLeft"

            if HasRight then
                NextW = math.clamp(StartW + Delta.X, Min.X, MaxW)
            elseif HasLeft then
                NextW = math.clamp(StartW - Delta.X, Min.X, MaxW)
                OffsetX = (StartW - NextW) * Scale
            end

            if HasBottom then
                NextH = math.clamp(StartH + Delta.Y, Min.Y, MaxH)
            elseif HasTop then
                NextH = math.clamp(StartH - Delta.Y, Min.Y, MaxH)
                OffsetY = (StartH - NextH) * Scale
            end

            if OffsetX ~= 0 or OffsetY ~= 0 then
                Target.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + OffsetX, StartPos.Y.Scale, StartPos.Y.Offset + OffsetY)
            end
            Target.Size = UDim2.fromOffset(math.floor(NextW + 0.5), math.floor(NextH + 0.5))
            if OnResize then
                Util.SafeCall(OnResize)
            end
        end)

        table.insert(Library.Signals, BeganConn)
        table.insert(Library.Signals, ChangedConn)
        table.insert(Library.Signals, GlobalEndConn)

        Target.Destroying:Once(function()
            StopResize()
            BeganConn:Disconnect()
            ChangedConn:Disconnect()
            GlobalEndConn:Disconnect()
        end)
    end

    function Drag.PlaceNonOverlapping(Target: GuiObject, StartPos: UDim2?)
        local X = if StartPos then StartPos.X.Offset else 14
        local Y = if StartPos then StartPos.Y.Offset else 14
        local StepY = 44
        local VP = ViewportSize()

        for _ = 1, 20 do
            local Overlap = false
            for _, Other in Library.DraggableElements do
                if Other ~= Target and Other.Parent and Other.Visible then
                    local Pos, Size = Other.AbsolutePosition, Other.AbsoluteSize
                    if math.abs(Pos.X - X) < math.max(Size.X, 120) and math.abs(Pos.Y - Y) < math.max(Size.Y, 34) then
                        Overlap = true
                        Y = Pos.Y + math.max(Size.Y, 34) + 10
                        if Y > VP.Y - 80 then
                            Y = 14
                            X += math.max(Size.X, 140) + 12
                        end
                        break
                    end
                end
            end
            if not Overlap then
                break
            end
        end

        Target.Position = UDim2.fromOffset(X, Y)
    end

    -- Wire to Groupbox pop-out & Library helpers
    Groupbox.MakeDraggable = Drag.MakeDraggable
    function Library:MakeDraggable(UI, Handle, IgnoreToggled, IsMain, SnapConfig)
        return Drag.MakeDraggable(UI, Handle, IgnoreToggled, IsMain, SnapConfig)
    end
    function Library:MakeResizable(UI, Handle, Callback)
        return Drag.MakeResizable(UI, Handle, Callback)
    end

    return Drag
end

__MODULES["window/Tab"] = function()
    --[[
        window/Tab
        Pluto Library v2.0 Grouped Sidebar Tabs + Horizontal Page/Category Strip + 1/2/3-Col Layout:
          - Primary Tabs mount in Sidebar sections with icon, label, active indicator & badge pill
          - Horizontal Page Strip (Pages = true / SubTabs = true) with depth shadow,
            gradient active sweep, module counter & Default/IconOnly/TextOnly styles
          - Supports 1/2/3-column Groupboxes AND 3-column Masonry Module Grid (AddModule)
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Tooltip = __require("overlay/Tooltip")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Groupbox = __require("containers/Groupbox")
    local Tabbox = __require("containers/Tabbox")
    local ModuleCard = __require("containers/ModuleCard")
    local BaseContainer = __require("containers/BaseContainer")

    local New = Create.New

    local TabModule = {}

    local SideMap = { left = 1, right = 2 }

    local function ParseTabArgs(...: any): { [string]: any }
        local First = select(1, ...)
        if select("#", ...) == 1 and typeof(First) == "table" then
            return {
                Name = First.Name or "Tab",
                Icon = First.Icon,
                Section = First.Section,
                Badge = First.Badge,
                AutoBadge = First.AutoBadge == true,
                ModuleCount = First.ModuleCount,
                Description = First.Description,
                Tooltip = First.Tooltip,
                Order = First.Order,
                SubTabs = (First.SubTabs == true) or (First.Pages == true),
            }
        end
        local Third = select(3, ...)
        if typeof(Third) == "table" then
            return {
                Name = First or "Tab",
                Icon = select(2, ...) or Third.Icon,
                Section = Third.Section,
                Badge = Third.Badge,
                AutoBadge = Third.AutoBadge == true,
                ModuleCount = Third.ModuleCount,
                Description = Third.Description,
                Tooltip = Third.Tooltip,
                Order = Third.Order or select(4, ...),
                SubTabs = (Third.SubTabs == true) or (Third.Pages == true),
            }
        end
        return {
            Name = First or "Tab",
            Icon = select(2, ...),
            Description = Third,
            Order = select(4, ...),
            SubTabs = false,
        }
    end

    function TabModule.Create(Window: any, ParentTab: any?, Mode: "Standard" | "Key" | "Custom", ...: any)
        local Config = ParseTabArgs(...)
        local Cleanup = Maid.new()

        if Mode == "Key" and not Config.Icon then Config.Icon = "key" end
        local IsSub = ParentTab ~= nil
        if not tonumber(Config.Order) then
            Config.Order = if IsSub then (#ParentTab.SubTabs + 1) else (#Window._Tabs + 1)
        end

        local HasSubTabs = Mode == "Standard" and Config.SubTabs == true and not IsSub

        local NavBtn: TextButton
        local NavIcon: ImageLabel?
        local NavLabel: TextLabel?
        local ActiveBar: Frame?
        local BadgeLbl: TextLabel?
        local PageGrad: UIGradient?

        if IsSub then
            -- Horizontal Page / Category Card inside ParentTab's Page Strip
            local CardSlot = New("Frame", {
                Name = "PageSlot_" .. tostring(Config.Name),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(0, 44),
                LayoutOrder = Config.Order or 0,
                ZIndex = 6,
                Parent = ParentTab._PageStripList,
            })

            NavBtn = New("TextButton", {
                Name = "PageCard_" .. tostring(Config.Name),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = "PanelTransparency",
                Size = UDim2.fromOffset(0, 38),
                Position = UDim2.fromOffset(0, 3),
                ClipsDescendants = true,
                ZIndex = 7,
                Parent = CardSlot,
            })
            Create.Corner(NavBtn, 9)
            Create.Padding(NavBtn, 0, 14, 0, 12)
            Primitives.Shadow(if Primitives.HasNativeUIShadow then NavBtn else CardSlot, 16, 0.56)
            Primitives.Bevel(NavBtn, 0.88)

            PageGrad = New("UIGradient", {
                Rotation = 0,
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 230, 240)),
                }),
                Enabled = false,
                Parent = NavBtn,
            })

            local Row = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(0, 1),
                ZIndex = 8,
                Parent = NavBtn,
            })
            Create.List(Row, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

            if Config.Icon then
                NavIcon = Icons.Create(Config.Icon, {
                    Size = UDim2.fromOffset(15, 15),
                    ImageColor3 = "MutedColor",
                    LayoutOrder = 0,
                    ZIndex = 8,
                    Parent = Row,
                })
            end

            NavLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.fromScale(0, 1),
                Text = Config.Name,
                FontFace = "FontSemi",
                TextColor3 = "MutedColor",
                TextSize = 12,
                LayoutOrder = 1,
                ZIndex = 8,
                Parent = Row,
            })

            if Config.ModuleCount ~= nil then
                BadgeLbl = New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = "MainColor",
                    Size = UDim2.fromOffset(0, 18),
                    Text = tostring(Config.ModuleCount),
                    FontFace = "FontBold",
                    TextColor3 = "MutedColor",
                    TextSize = 10,
                    LayoutOrder = 2,
                    ZIndex = 8,
                    Parent = Row,
                })
                Create.Corner(BadgeLbl :: TextLabel, 5)
                Create.Padding(BadgeLbl :: TextLabel, 0, 6, 0, 6)
            end

            ActiveBar = New("Frame", {
                Name = "ActiveBar",
                AnchorPoint = Vector2.new(0.5, 1),
                Position = UDim2.new(0.5, 0, 1, 0),
                Size = UDim2.new(0.65, 0, 0, 2),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                ZIndex = 9,
                Parent = NavBtn,
            })
            Create.Corner(ActiveBar :: Frame, "full")
        else
            -- Grouped Sidebar Navigation Button
            local SectionHost = Window._EnsureSection(Config.Section)
            NavBtn = New("TextButton", {
                Name = "SideTab_" .. tostring(Config.Name),
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 34),
                LayoutOrder = Config.Order or 0,
                ZIndex = 6,
                Parent = SectionHost,
            })
            Create.Corner(NavBtn, 8)
            Create.Padding(NavBtn, 0, 8, 0, 10)

            ActiveBar = New("Frame", {
                Name = "ActiveBar",
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, -10, 0.5, 0),
                Size = UDim2.fromOffset(3, 18),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                ZIndex = 8,
                Parent = NavBtn,
            })
            Create.Corner(ActiveBar :: Frame, "full")

            local Row = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 7,
                Parent = NavBtn,
            })
            Create.List(Row, Enum.FillDirection.Horizontal, 9, { VerticalAlignment = Enum.VerticalAlignment.Center })

            NavIcon = Icons.Create(Config.Icon or "circle", {
                Size = UDim2.fromOffset(15, 15),
                ImageColor3 = "MutedColor",
                LayoutOrder = 0,
                ZIndex = 7,
                Parent = Row,
            })

            NavLabel = New("TextLabel", {
                Size = UDim2.new(1, 0, 1, 0),
                Text = Config.Name,
                FontFace = "FontMedium",
                TextColor3 = "MutedColor",
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 1,
                ZIndex = 7,
                Parent = Row,
            })
            New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = NavLabel })

            if Config.Badge ~= nil or Config.AutoBadge then
                BadgeLbl = New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = "AccentDim",
                    Size = UDim2.fromOffset(0, 18),
                    Text = tostring(Config.Badge or 0),
                    FontFace = "FontBold",
                    TextColor3 = "AccentColor",
                    TextSize = 10,
                    LayoutOrder = 2,
                    ZIndex = 7,
                    Parent = Row,
                })
                Create.Corner(BadgeLbl :: TextLabel, 5)
                Create.Padding(BadgeLbl :: TextLabel, 0, 6, 0, 6)
            end
        end

        -- Content Page
        local PageParent = if IsSub then ParentTab._SubPageHost else Window._PageHost
        local Page = New("Frame", {
            Name = "Page_" .. tostring(Config.Name),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Visible = false,
            ZIndex = 3,
            Parent = PageParent,
        })

        local PageStripList: ScrollingFrame? = nil
        local SubPageHost: Frame? = nil
        local ColumnsFrame: Frame? = nil
        local Cols: { ScrollingFrame } = {}
        local ActiveColCount = 2
        local KeyScroll: ScrollingFrame? = nil

        if HasSubTabs then
            local StripHolder = New("Frame", {
                Name = "PageStrip",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 50),
                ZIndex = 6,
                Parent = Page,
            })
            Create.Padding(StripHolder, 0, 14, 0, 16)

            PageStripList = New("ScrollingFrame", {
                Name = "PageStripScroll",
                Size = UDim2.fromScale(1, 1),
                ScrollingDirection = Enum.ScrollingDirection.X,
                AutomaticCanvasSize = Enum.AutomaticSize.X,
                ScrollBarThickness = 0,
                ZIndex = 6,
                Parent = StripHolder,
            })
            Create.List(PageStripList :: ScrollingFrame, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

            SubPageHost = New("Frame", {
                Name = "SubPageHost",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 54),
                Size = UDim2.new(1, 0, 1, -54),
                ClipsDescendants = true,
                ZIndex = 3,
                Parent = Page,
            })
        elseif Mode == "Standard" then
            ColumnsFrame = New("Frame", {
                Name = "Columns",
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 3,
                Parent = Page,
            })
            Create.Padding(ColumnsFrame :: Frame, 4, 14, 14, 16)
            Create.List(ColumnsFrame :: Frame, Enum.FillDirection.Horizontal, 12)

            for i = 1, 3 do
                local Col = New("ScrollingFrame", {
                    Name = "Col" .. tostring(i),
                    Size = UDim2.fromScale(1, 1),
                    ScrollBarThickness = 0,
                    Visible = i <= 2,
                    LayoutOrder = i,
                    ZIndex = 3,
                    Parent = ColumnsFrame,
                })
                New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = Col })
                Create.Padding(Col, 2, 2, 12, 2)
                Create.List(Col, Enum.FillDirection.Vertical, 12)
                Cols[i] = Col
            end
        elseif Mode == "Key" then
            KeyScroll = New("ScrollingFrame", { Size = UDim2.fromScale(1, 1), ScrollBarThickness = 0, ZIndex = 3, Parent = Page })
            Create.Padding(KeyScroll :: ScrollingFrame, 24, 36, 24, 36)
            Create.List(KeyScroll :: ScrollingFrame, Enum.FillDirection.Vertical, 10, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
        end

        local Tab = {
            Name = Config.Name,
            Description = Config.Description,
            Icon = Config.Icon,
            Tooltip = Config.Tooltip,
            Window = Window,
            NavBtn = NavBtn,
            ParentTab = ParentTab,
            IsSubTab = IsSub,
            HasSubTabs = HasSubTabs,
            IsKeyTab = Mode == "Key",
            Mode = Mode,
            Page = Page,
            Container = KeyScroll or Page,
            _PageStripList = PageStripList,
            _SubPageHost = SubPageHost,
            Groupboxes = {},
            Tabboxes = {},
            Modules = {},
            Elements = {},
            DependencyBoxes = {},
            SubTabs = {},
            ActiveSubTab = nil,
            AutoBadge = Config.AutoBadge == true,
            Visible = true,
            Destroyed = false,
            Maid = Cleanup,
        }

        local Hovered = false

        local function IsActive(): boolean
            if IsSub then return ParentTab.ActiveSubTab == Tab end
            return Window.ActiveTab == Tab
        end

        local function PaintNav()
            if Tab.Destroyed or Library.Unloaded then return end
            local Active = IsActive()
            if IsSub then
                Animator.Tween(NavBtn, {
                    Position = UDim2.fromOffset(0, if Active or Hovered then 0 else 3),
                    BackgroundColor3 = if Active then Theme.Get("AccentDim") else Theme.Get("PanelColor"),
                    BackgroundTransparency = if Active then 0.08 elseif Hovered then 0.04 else Theme.Get("PanelTransparency"),
                }, "Bounce")
                if PageGrad then PageGrad.Enabled = Active end
                if NavIcon then
                    Animator.Tween(NavIcon, { ImageColor3 = if Active then Theme.Get("AccentColor") elseif Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
                end
                if NavLabel then
                    Animator.Tween(NavLabel, { TextColor3 = if Active or Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
                end
                if ActiveBar then
                    Animator.Tween(ActiveBar, { BackgroundTransparency = if Active then 0 else 1 }, "Fast")
                end
            else
                Animator.Tween(NavBtn, {
                    BackgroundColor3 = if Active then Theme.Get("AccentDim") else Theme.Get("MainColor"),
                    BackgroundTransparency = if Active then 0.25 elseif Hovered then 0.55 else 1,
                }, "Fast")
                if NavIcon then
                    Animator.Tween(NavIcon, { ImageColor3 = if Active then Theme.Get("AccentColor") elseif Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
                end
                if NavLabel then
                    Animator.Tween(NavLabel, { TextColor3 = if Active or Hovered then Theme.Get("FontColor") else Theme.Get("MutedColor") }, "Fast")
                end
                if ActiveBar then
                    Animator.Tween(ActiveBar, { BackgroundTransparency = if Active then 0 else 1 }, "Fast")
                end
            end
        end

        function Tab:UpdateBadge()
            if not BadgeLbl or not Tab.AutoBadge then return end
            local Total = #Tab.Modules
            for _, Sub in Tab.SubTabs do
                Total += #Sub.Modules
            end
            BadgeLbl.Text = tostring(Total)
        end

        function Tab:SetPageStyle(Style: string)
            if IsSub then
                if NavIcon then NavIcon.Visible = Style ~= "TextOnly" end
                if NavLabel then NavLabel.Visible = Style ~= "IconOnly" end
                return
            end
            for _, Sub in Tab.SubTabs do
                Sub:SetPageStyle(Style)
            end
        end

        function Tab:RefreshSides()
            if not ColumnsFrame then return end
            local Used = { false, false, false }
            for _, Box in Tab.Groupboxes do
                if Box.Visible ~= false and Box._ColIndex then Used[Box._ColIndex] = true end
            end
            for _, Box in Tab.Tabboxes do
                if Box.Visible ~= false and Box._ColIndex then Used[Box._ColIndex] = true end
            end
            for _, Mod in Tab.Modules do
                if Mod.Visible ~= false and Mod._ColIndex then Used[Mod._ColIndex] = true end
            end
            local Count = if Used[3] then 3 elseif Used[2] then 2 else 1
            ActiveColCount = Count
            for i = 1, 3 do
                Cols[i].Visible = i <= Count
            end
        end

        function Tab:Resize()
            for _, Box in Tab.Groupboxes do
                if not Box.Destroyed and Box.Resize then Box:Resize() end
            end
            for _, Mod in Tab.Modules do
                if not Mod.Destroyed and Mod.Resize then Mod:Resize() end
            end
        end

        local function ResolveCol(SideOrCol: any): (ScrollingFrame, number)
            local Idx = 1
            if typeof(SideOrCol) == "number" then
                Idx = math.clamp(math.floor(SideOrCol), 1, 3)
            elseif typeof(SideOrCol) == "string" then
                Idx = SideMap[string.lower(SideOrCol)] or 1
            end
            if Idx > ActiveColCount then
                ActiveColCount = Idx
                for i = 1, 3 do Cols[i].Visible = i <= ActiveColCount end
            end
            return Cols[Idx], Idx
        end

        function Tab:AddGroupbox(Info: { [string]: any }?)
            assert(Mode == "Standard" and not HasSubTabs, "AddGroupbox requires a Standard Tab or Page")
            local Params = Info or {}
            local Col, ColIdx = ResolveCol(Params.Column or Params.Side or 1)
            local Box = Groupbox.Create(Tab, Col, Params)
            Box._ColIndex = ColIdx
            Tab.Groupboxes[Box.Name] = Box
            Tab:RefreshSides()
            return Box
        end

        function Tab:AddLeftGroupbox(Name: string, IconName: any?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?)
            return Tab:AddGroupbox({ Side = 1, Name = Name, IconName = IconName, Visible = Visible, Collapsed = Collapsed, DisableCollapsing = DisableCollapsing })
        end
        function Tab:AddRightGroupbox(Name: string, IconName: any?, Visible: boolean?, Collapsed: boolean?, DisableCollapsing: boolean?)
            return Tab:AddGroupbox({ Side = 2, Name = Name, IconName = IconName, Visible = Visible, Collapsed = Collapsed, DisableCollapsing = DisableCollapsing })
        end

        function Tab:AddTabbox(Info: { [string]: any }?)
            assert(Mode == "Standard" and not HasSubTabs, "AddTabbox requires a Standard Tab or Page")
            local Params = Info or {}
            local Col, ColIdx = ResolveCol(Params.Column or Params.Side or 1)
            local Box = Tabbox.Create(Tab, Col, Params)
            Box._ColIndex = ColIdx
            Tab.Tabboxes[Box.Name] = Box
            Tab:RefreshSides()
            return Box
        end
        function Tab:AddLeftTabbox(Name: string?) return Tab:AddTabbox({ Side = 1, Name = Name }) end
        function Tab:AddRightTabbox(Name: string?) return Tab:AddTabbox({ Side = 2, Name = Name }) end

        -- 3-Column Expandable Masonry Module Card
        function Tab:AddModule(Idx: any, Info: { [string]: any }?)
            assert(Mode == "Standard" and not HasSubTabs, "AddModule requires a Standard Tab or Page")
            local Params = if typeof(Info) == "table" then Info else {}
            local DefaultCol = ((#Tab.Modules) % 3) + 1
            local Col, ColIdx = ResolveCol(Params.Column or DefaultCol)
            local Mod = ModuleCard.Create(Tab, Col, Idx, Params)
            Mod._ColIndex = ColIdx
            Tab:RefreshSides()
            if ParentTab and ParentTab.UpdateBadge then ParentTab:UpdateBadge() end
            return Mod
        end

        -- Page / Category / SubTab aliases
        function Tab:AddSubTab(...: any)
            assert(HasSubTabs, "Tab was not created with Pages = true or SubTabs = true")
            local Sub = TabModule.Create(Window, Tab, "Standard", ...)
            Sub:SetPageStyle(Window.PageStyle or "Default")
            if #Tab.SubTabs == 1 then
                Sub:Show(true)
            end
            return Sub
        end
        Tab.AddPage = Tab.AddSubTab
        Tab.AddCategory = Tab.AddSubTab

        function Tab:Show(SkipParent: boolean?)
            if Tab.Destroyed then return end
            if IsSub then
                if ParentTab.ActiveSubTab == Tab then
                    if not SkipParent and Window.ActiveTab ~= ParentTab then ParentTab:Show() end
                    return
                end
                local Prev = ParentTab.ActiveSubTab
                ParentTab.ActiveSubTab = Tab
                if Prev then Prev:Hide() end
                Page.Visible = true
                PaintNav()
                Window:UpdateBreadcrumb(ParentTab, Tab)
                task.defer(function() if not Tab.Destroyed then Tab:Resize() end end)
                if not SkipParent and Window.ActiveTab ~= ParentTab then ParentTab:Show() end
                return
            end

            if Window.ActiveTab == Tab then return end
            local Prev = Window.ActiveTab
            Window.ActiveTab = Tab
            if Prev then Prev:Hide() end
            Page.Visible = true
            if Library.Animations.Enabled then
                Page.Position = UDim2.fromOffset(0, 6)
                Animator.Tween(Page, { Position = UDim2.fromOffset(0, 0) }, "Fast")
            end
            PaintNav()
            task.defer(function()
                if not Tab.Destroyed then
                    Tab:Resize()
                    if Tab.ActiveSubTab and not Tab.ActiveSubTab.Destroyed then Tab.ActiveSubTab:Resize() end
                end
            end)
            Window:_OnTabActivated(Tab)
        end
        Tab.Select = Tab.Show

        function Tab:Hide()
            Page.Visible = false
            PaintNav()
        end

        function Tab:SetVisible(V: boolean) NavBtn.Visible = V == true end
        function Tab:SetOrder(O: number) NavBtn.LayoutOrder = O end
        function Tab:Destroy()
            if Tab.Destroyed then return end
            Tab.Destroyed = true
            Cleanup:Clean()
            NavBtn:Destroy()
            Page:Destroy()
        end

        if Mode == "Key" then setmetatable(Tab, BaseContainer.Meta) end

        Input.Track(NavBtn, {
            Hover = function(V) Hovered = V; PaintNav() end,
            Click = function() Tab:Show() end,
        }, Cleanup)
        Cleanup:Give(Theme.OnUpdate(PaintNav))
        PaintNav()

        if IsSub then
            table.insert(ParentTab.SubTabs, Tab)
        else
            table.insert(Window._Tabs, Tab)
            if #Window._Tabs == 1 then Tab:Show() end
        end

        return Tab
    end

    return TabModule
end

__MODULES["features/SettingsTab"] = function()
    --[[
        features/SettingsTab
        One-line Built-In Settings Tab (Window:AddSettingsTab):
          - Left Column: UI Blur, Blur Strength, Blur Intensity, UI Transparency,
            Corner Radius, Window Shadow, Ambient Glow, Hover Outlines, Descartes
            Drag Guides, Page Strip Style, Floating Toggle Orb, Keybinds HUD,
            Custom Cursor, DPI Scale, and Hold-to-Unload button.
          - Right Column: ThemeManager integration (when passed) or Built-In Quick Themes.
    ]]

    local Library = __require("core/Context")
    local Screen = __require("render/Screen")
    local Cursor = __require("overlay/Cursor")
    local Theme = __require("theme/Theme")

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
end

__MODULES["window/Window"] = function()
    --[[
        window/Window
        Pluto Library v2.0 Main Window:
          - Grouped Left Sidebar (section headers, icon tabs, active pill, badge counters)
          - Smooth curved accent underline under BrandTitle
          - Top Breadcrumb bar (Tab > Page) + Collapsible Search Circle + Avatar Quick-Settings Popover
          - Native UIBlur, CornerRadius, Ambient Glow, Shadow toggle, Descartes Drag Guides
          - Top-Slide Blurred Loading Card integration + Floating Circular Toggle Orb
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Popup = __require("overlay/Popup")
    local Tooltip = __require("overlay/Tooltip")
    local Cursor = __require("overlay/Cursor")
    local Dialog = __require("overlay/Dialog")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Drag = __require("window/Drag")
    local TabModule = __require("window/Tab")
    local MobileToggle = __require("features/MobileToggle")
    local SettingsTab = __require("features/SettingsTab")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local WindowModule = {}

    local DefaultWindow = {
        Title = "Pluto",
        Subtitle = nil,
        Footer = "v2.0.0",
        Icon = "orbit",
        Size = UDim2.fromOffset(920, 610),
        Position = nil,
        Center = true,
        AutoShow = true,
        Resizable = true,
        AlwaysOnTop = false,
        Snapping = false,
        SnapDistance = 24,
        SnapMargin = 10,
        SnapAvoidCoreGui = true,
        DisableSearch = false,
        GlobalSearch = true,
        SearchPlaceholder = "Search...",
        ShowCustomCursor = false,
        UnlockMouseWhileOpen = true,
        ToggleKeybind = Enum.KeyCode.RightControl,
        NotifySide = "Right",
        Font = nil,
        Theme = "Default",
        CornerRadius = 12,
        Blur = false,
        BlurStrength = "Heavy",
        BlurIntensity = 75,
        Glow = true,
        HoverOutline = false,
        ShowShadow = true,
        PageStyle = "Default",
        ShowMobileButtons = true,
        ShowFloatingToggle = true,
        FloatingToggleSide = "Left",
        FloatingToggleIcon = "orbit",
        FloatingToggleEdgeSnap = true,
        Profile = nil,
        Loading = nil,
    }

    function Library:CreateWindow(WindowInfo: { [string]: any }?)
        Screen.Init()
        local Config = Util.Validate(WindowInfo, DefaultWindow)
        local Cleanup = Maid.new()

        if Config.Font then Library:SetFont(Config.Font) end
        if Config.Theme and Theme.Presets[Config.Theme] then Library:SetTheme(Config.Theme) end
        if Config.CornerRadius then Library:SetCornerRadius(Config.CornerRadius) end
        if Config.Glow ~= nil then Library:SetGlow(Config.Glow) end
        if Config.HoverOutline ~= nil then Library:SetHoverOutline(Config.HoverOutline) end
        if Config.ShowShadow == false then Library:SetShadow(false) end
        if Config.Blur then
            Library.BlurStrength = Config.BlurStrength or "Heavy"
            Library.BlurIntensity = Config.BlurIntensity or 75
            Library:SetBlur(true, Config.BlurStrength)
        end

        Library.ToggleKeybind = Config.ToggleKeybind
        Library.ShowCustomCursor = Config.ShowCustomCursor == true
        Library.UnlockMouseWhileOpen = Config.UnlockMouseWhileOpen ~= false
        Library.GlobalSearch = Config.GlobalSearch ~= false
        if Config.NotifySide then Library:SetNotifySide(Config.NotifySide) end

        local StartPos = Config.Position
        if not StartPos then
            if Config.Center then
                local VP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
                local W = math.min(Config.Size.X.Offset, VP.X - 32)
                local H = math.min(Config.Size.Y.Offset, VP.Y - 32)
                StartPos = UDim2.fromOffset(math.floor((VP.X - W) * 0.5), math.floor((VP.Y - H) * 0.5))
            else
                StartPos = UDim2.fromOffset(80, 60)
            end
        end

        local Root = New("Frame", {
            Name = "PlutoWindow",
            BackgroundTransparency = 1,
            Position = StartPos,
            Size = Config.Size,
            Visible = false,
            ZIndex = 2,
            Parent = Library.Layers.Windows,
        })
        local WindowScale = Screen.AddScale(Root)

        local Shell = New("Frame", {
            Name = "PlutoShell",
            BackgroundColor3 = "BackgroundColor",
            BackgroundTransparency = "WindowTransparency",
            Size = UDim2.fromScale(1, 1),
            ClipsDescendants = true,
            ZIndex = 2,
            Parent = Root,
        })
        local ShellCorner = Create.Corner(Shell, Config.CornerRadius or 12)
        table.insert(Library._Corners, { Corner = ShellCorner, Scale = 1 })
        Primitives.Rim(Shell, 0.5)
        Primitives.Shadow(if Primitives.HasNativeUIShadow then Shell else Root, 52, 0.36)
        Primitives.Bevel(Shell, 0.86)
        Theme.RegisterUIBlur(Shell)

        -- Subtle cosmic depth gradient
        New("UIGradient", {
            Rotation = 135,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(228, 232, 244)),
            }),
            Parent = Shell,
        })

        --// LEFT GROUPED SIDEBAR (204px) \\--
        local Sidebar = New("Frame", {
            Name = "Sidebar",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.new(0, 204, 1, 0),
            ZIndex = 4,
            Parent = Shell,
        })
        Create.CornerEx(Sidebar, { TL = Config.CornerRadius or 12, TR = 0, BL = Config.CornerRadius or 12, BR = 0 })

        -- Brand Header with curved accent underline
        local BrandHeader = New("Frame", {
            Name = "BrandHeader",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 56),
            ZIndex = 6,
            Parent = Sidebar,
        })
        Create.Padding(BrandHeader, 12, 14, 6, 16)

        local BrandRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 7,
            Parent = BrandHeader,
        })
        Create.List(BrandRow, Enum.FillDirection.Horizontal, 9, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local HasCustomIcon = (WindowInfo ~= nil and WindowInfo.Icon ~= nil and WindowInfo.Icon ~= "") or Icons.IsImage(Config.Icon)
        local IsImageIcon = Icons.IsImage(Config.Icon)
        local LogoBox = New("Frame", {
            BackgroundColor3 = "AccentDim",
            BackgroundTransparency = if HasCustomIcon then 1 else 0,
            Size = UDim2.fromOffset(34, 34),
            ZIndex = 7,
            Parent = BrandRow,
        })
        Create.Corner(LogoBox, 8)
        Icons.Create(Config.Icon or "orbit", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(if HasCustomIcon then 32 else 22, if HasCustomIcon then 32 else 22),
            ScaleType = Enum.ScaleType.Fit,
            ImageColor3 = if IsImageIcon then Color3.new(1, 1, 1) else "AccentColor",
            ZIndex = 8,
            Parent = LogoBox,
        })

        local TitleWrap = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            ZIndex = 7,
            Parent = BrandRow,
        })
        Create.List(TitleWrap, Enum.FillDirection.Vertical, 2)

        local BrandTitle = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = Config.Title,
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 15,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 8,
            Parent = TitleWrap,
        })

        -- Fixed-width tapered accent underline under BrandTitle (no AutomaticSize feedback loop)
        local BrandUnderline = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromOffset(38, 2),
            LayoutOrder = 1,
            ZIndex = 8,
            Parent = TitleWrap,
        })
        Create.Corner(BrandUnderline, "full")
        New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.7, 0.15),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = BrandUnderline,
        })

        -- Sidebar Tab Scroll Container
        local SidebarScroll = New("ScrollingFrame", {
            Name = "SidebarScroll",
            Position = UDim2.fromOffset(0, 58),
            Size = UDim2.new(1, 0, 1, -66),
            ScrollBarThickness = 0,
            ZIndex = 5,
            Parent = Sidebar,
        })
        Create.Padding(SidebarScroll, 4, 10, 12, 10)
        Create.List(SidebarScroll, Enum.FillDirection.Vertical, 4)

        local Sections: { [string]: { Header: GuiObject, Container: Frame, Handle: any } } = {}
        local SectionOrder = 0

        local function EnsureSection(SectionName: string?, Options: { Collapsible: boolean?, Collapsed: boolean? }?): (Frame, any)
            local Key = if typeof(SectionName) == "string" and SectionName ~= "" then SectionName else "_Default"
            if Sections[Key] then
                return Sections[Key].Container, Sections[Key].Handle
            end
            SectionOrder += 1

            local Opt = Options or {}
            local Collapsible = Opt.Collapsible ~= false
            local Collapsed = Opt.Collapsed == true

            local SecWrap = New("Frame", {
                Name = "Section_" .. Key,
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 0),
                LayoutOrder = SectionOrder,
                ZIndex = 5,
                Parent = SidebarScroll,
            })
            Create.List(SecWrap, Enum.FillDirection.Vertical, 3)

            local ItemsHost = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 0),
                Visible = not Collapsed,
                LayoutOrder = 1,
                ZIndex = 6,
                Parent = SecWrap,
            })
            Create.List(ItemsHost, Enum.FillDirection.Vertical, 2)

            local HeaderObj: GuiObject
            local ChevronImg: ImageLabel? = nil

            local Handle = {
                Name = Key,
                Container = ItemsHost,
                Collapsed = Collapsed,
            }

            function Handle:SetCollapsed(State: boolean)
                if not Collapsible then return end
                Handle.Collapsed = State == true
                ItemsHost.Visible = not Handle.Collapsed
                if ChevronImg then
                    Animator.Tween(ChevronImg, { Rotation = if Handle.Collapsed then -90 else 0 }, "Bounce")
                end
            end

            function Handle:ToggleCollapsed()
                Handle:SetCollapsed(not Handle.Collapsed)
            end

            if Key ~= "_Default" then
                local HeaderBtn = New("TextButton", {
                    Name = "SectionHeader_" .. Key,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 22),
                    Text = "",
                    AutoButtonColor = false,
                    Active = Collapsible,
                    LayoutOrder = 0,
                    ZIndex = 6,
                    Parent = SecWrap,
                })
                Create.Padding(HeaderBtn, 4, 8, 0, 8)

                New("TextLabel", {
                    Size = UDim2.new(1, -18, 1, 0),
                    Text = string.upper(Key),
                    FontFace = "FontBold",
                    TextColor3 = "MutedColor",
                    TextTransparency = 0.22,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 7,
                    Parent = HeaderBtn,
                })

                if Collapsible then
                    ChevronImg = Icons.Create("chevron-down", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, 0, 0.5, 2),
                        Size = UDim2.fromOffset(11, 11),
                        ImageColor3 = "MutedColor",
                        ImageTransparency = 0.25,
                        Rotation = if Collapsed then -90 else 0,
                        ZIndex = 7,
                        Parent = HeaderBtn,
                    })
                    Cleanup:Give(HeaderBtn.MouseButton1Click:Connect(function()
                        Handle:ToggleCollapsed()
                    end))
                end
                HeaderObj = HeaderBtn
            else
                HeaderObj = New("Frame", { Visible = false, Size = UDim2.new(), Parent = SecWrap })
            end

            Sections[Key] = { Header = HeaderObj, Container = ItemsHost, Handle = Handle }
            return ItemsHost, Handle
        end

        --// RIGHT WORKSPACE (Top Breadcrumb Bar + PageHost) \\--
        local RightArea = New("Frame", {
            Name = "RightArea",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(204, 0),
            Size = UDim2.new(1, -204, 1, 0),
            ZIndex = 3,
            Parent = Shell,
        })

        local TopBar = New("Frame", {
            Name = "TopBar",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 52),
            ZIndex = 7,
            Parent = RightArea,
        })
        Create.Padding(TopBar, 0, 14, 0, 16)

        -- Left Breadcrumb Trail ("Modules > Combat")
        local BreadcrumbLbl = New("TextLabel", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.new(1, -280, 0, 24),
            Text = Config.Title,
            FontFace = "FontSemi",
            TextColor3 = "FontColor",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 8,
            Parent = TopBar,
        })

        -- Top-Right Controls: Collapsible Search Circle + Player Avatar Quick-Menu
        local TopRight = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.fromScale(1, 0.5),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 34),
            ZIndex = 8,
            Parent = TopBar,
        })
        Create.List(TopRight, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local SearchOpen = false
        local SearchPill = Primitives.Glass({
            Name = "SearchCircle",
            BackgroundColor3 = "PanelColor",
            Size = UDim2.fromOffset(34, 34),
            ClipsDescendants = true,
            Visible = not Config.DisableSearch,
            LayoutOrder = 0,
            ZIndex = 9,
            Parent = TopRight,
        }, 17)

        local SearchIconBtn = Primitives.IconButton({
            Icon = "search",
            Size = 34,
            IconSize = 14,
            Filled = false,
            ZIndex = 10,
            Parent = SearchPill,
        })
        Cleanup:Give(SearchIconBtn)

        local SearchBox = New("TextBox", {
            Position = UDim2.fromOffset(32, 0),
            Size = UDim2.new(1, -74, 1, 0),
            PlaceholderText = Config.SearchPlaceholder,
            FontFace = "FontRegular",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = false,
            ZIndex = 10,
            Parent = SearchPill,
        })

        local SearchBadgeLabel = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, -26, 0.5, 0),
            Size = UDim2.fromOffset(0, 18),
            Text = "",
            FontFace = "FontBold",
            TextSize = 10,
            Visible = false,
            ZIndex = 10,
            Parent = SearchPill,
        })

        local ClearSearchBtn = Primitives.IconButton({
            Icon = "x",
            Size = 20,
            IconSize = 11,
            Filled = false,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            ZIndex = 10,
            Parent = SearchPill,
            Callback = function() SearchBox.Text = "" end,
        })
        ClearSearchBtn.Button.Visible = false
        Cleanup:Give(ClearSearchBtn)

        -- Top-Right Player Avatar Quick-Menu Button
        local ProfileCfg = if typeof(Config.Profile) == "table" then Config.Profile else {}
        local AnonymousMode = false
        local RealName = ProfileCfg.Name or Services.LocalPlayer.DisplayName
        local RealSub = ProfileCfg.Subtitle or "UID: 1"
        local RealBadge = ProfileCfg.Badge or "Pluto"

        local AvatarBtn = New("TextButton", {
            Name = "AvatarQuickMenu",
            BackgroundColor3 = "PanelColor",
            Size = UDim2.fromOffset(34, 34),
            Text = "",
            LayoutOrder = 1,
            ZIndex = 9,
            Parent = TopRight,
        })
        Create.Corner(AvatarBtn, "full")
        Create.Stroke(AvatarBtn, "AccentColor", 0.45, 1)

        local AvatarImg = Icons.Create(
            string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", Services.LocalPlayer.UserId),
            {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(28, 28),
                ImageColor3 = Color3.new(1, 1, 1),
                ZIndex = 10,
                Parent = AvatarBtn,
            }
        )
        Create.Corner(AvatarImg, "full")
        Cleanup:Give(Tooltip.Attach(AvatarBtn, "Quick Settings & Profile"))

        -- Avatar Quick-Menu Popover
        local QuickPop = Popup.Create({
            Anchor = AvatarBtn,
            Size = UDim2.fromOffset(236, 0),
            Placement = "bottom",
            AutoHeight = true,
            Radius = Primitives.Radius.Card,
        })
        local QuickBody = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 2,
            Parent = QuickPop.Frame,
        })
        Create.Padding(QuickBody, 10, 12, 12, 12)
        Create.List(QuickBody, Enum.FillDirection.Vertical, 8)

        local ProfileHeader = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 3,
            Parent = QuickBody,
        })
        Create.List(ProfileHeader, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })
        local ProfTextCol = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 3,
            Parent = ProfileHeader,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = ProfTextCol })
        Create.List(ProfTextCol, Enum.FillDirection.Vertical, 1)

        local QuickNameLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = RealName,
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = ProfTextCol,
        })
        local QuickSubLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = RealSub,
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = 4,
            Parent = ProfTextCol,
        })
        local BadgePill = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "AccentDim",
            Size = UDim2.fromOffset(0, 18),
            Text = RealBadge,
            FontFace = "FontBold",
            TextColor3 = "AccentColor",
            TextSize = 10,
            LayoutOrder = 1,
            ZIndex = 4,
            Parent = ProfileHeader,
        })
        Create.Corner(BadgePill, 5)
        Create.Padding(BadgePill, 0, 7, 0, 7)

        local function MakeQuickToggle(Caption: string, Init: boolean, OnChange: (boolean) -> ())
            local State = Init
            local Btn = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 0.25,
                Size = UDim2.new(1, 0, 0, 28),
                Text = "",
                ZIndex = 3,
                Parent = QuickBody,
            })
            Create.Corner(Btn, 7)
            Create.Padding(Btn, 0, 8, 0, 10)
            New("TextLabel", {
                Size = UDim2.new(1, -38, 1, 0),
                Text = Caption,
                FontFace = "FontMedium",
                TextColor3 = "FontColor",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 4,
                Parent = Btn,
            })
            local Pill = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(30, 16),
                BackgroundColor3 = if State then "AccentColor" else "BackgroundColor",
                ZIndex = 4,
                Parent = Btn,
            })
            Create.Corner(Pill, "full")
            local Dot = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, if State then 16 else 2, 0.5, 0),
                Size = UDim2.fromOffset(12, 12),
                BackgroundColor3 = "WhiteColor",
                ZIndex = 5,
                Parent = Pill,
            })
            Create.Corner(Dot, "full")
            Btn.MouseButton1Click:Connect(function()
                State = not State
                Animator.Tween(Pill, { BackgroundColor3 = if State then Theme.Get("AccentColor") else Theme.Get("BackgroundColor") }, "Fast")
                Animator.Tween(Dot, { Position = UDim2.new(0, if State then 16 else 2, 0.5, 0) }, "Fast")
                OnChange(State)
            end)
        end

        MakeQuickToggle("Anonymous Mode", false, function(V)
            AnonymousMode = V
            QuickNameLbl.Text = if AnonymousMode then "Anonymous" else RealName
            QuickSubLbl.Text = if AnonymousMode then "UID: ***" else RealSub
            AvatarImg.ImageTransparency = if AnonymousMode then 0.85 else 0
        end)
        MakeQuickToggle("Window UIBlur", Library.BlurEnabled == true, function(V)
            Library:SetBlur(V, Library.BlurStrength)
        end)
        MakeQuickToggle("Window Shadow", Library.ShowShadow ~= false, function(V)
            Library:SetShadow(V)
        end)
        MakeQuickToggle("Descartes Drag Guides", Library.ShowDragGuides ~= false, function(V)
            Library.ShowDragGuides = V
        end)

        -- Main Page Host
        local PageHost = New("Frame", {
            Name = "PageHost",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 52),
            Size = UDim2.new(1, 0, 1, -52),
            ClipsDescendants = true,
            ZIndex = 3,
            Parent = RightArea,
        })

        -- Empty Search State Card
        local EmptySearchCard = Primitives.Glass({
            Name = "EmptySearch",
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(0.5, 0.45),
            Size = UDim2.fromOffset(280, 0),
            Visible = false,
            ZIndex = 8,
            Parent = PageHost,
        }, Primitives.Radius.Card)
        Create.Padding(EmptySearchCard, 18, 20, 18, 20)
        Create.List(EmptySearchCard, Enum.FillDirection.Vertical, 8, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
        Icons.Create("search-x", { Size = UDim2.fromOffset(24, 24), ImageColor3 = "AccentColor", ZIndex = 9, Parent = EmptySearchCard })
        New("TextLabel", { AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0), Text = "No matching results", FontFace = "FontBold", TextSize = 13, ZIndex = 9, Parent = EmptySearchCard })
        local EmptySearchSub = New("TextLabel", { AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0), Text = "", FontFace = "FontRegular", TextColor3 = "MutedColor", TextSize = 11, TextWrapped = true, ZIndex = 9, Parent = EmptySearchCard })
        local ClearEmptyBtn = Primitives.PillButton({ Text = "Clear Search", Icon = "x", Variant = "Primary", Height = 28, ZIndex = 9, Parent = EmptySearchCard, Callback = function() SearchBox.Text = "" end })
        Cleanup:Give(ClearEmptyBtn)

        -- 8-Direction Edge & Corner Resize Handles with subtle accent hover/drag glow strips
        local ResizeHandles: { { Btn: TextButton, Mode: any, Bar: Frame? } } = {}

        local function MakeEdgeHandle(Name: string, Mode: any, Anchor: Vector2, Pos: UDim2, Size: UDim2, BarPos: UDim2?, BarSize: UDim2?, BarAnchor: Vector2?)
            local Btn = New("TextButton", {
                Name = Name,
                AnchorPoint = Anchor,
                Position = Pos,
                Size = Size,
                BackgroundTransparency = 1,
                Text = "",
                Visible = Config.Resizable ~= false,
                ZIndex = 29,
                Parent = Root,
            })
            local GlowBar: Frame? = nil
            if BarPos and BarSize then
                GlowBar = New("Frame", {
                    AnchorPoint = BarAnchor or Vector2.new(0.5, 0.5),
                    Position = BarPos,
                    Size = BarSize,
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 1,
                    ZIndex = 30,
                    Parent = Btn,
                })
                Create.Corner(GlowBar :: Frame, "full")
            end
            table.insert(ResizeHandles, { Btn = Btn, Mode = Mode, Bar = GlowBar })
            return Btn
        end

        -- 4 Edges (10px generous hit strips overhanging 4px outside shell, glowing 2px accent strip on hover/drag)
        MakeEdgeHandle("ResizeRight", "Right", Vector2.new(1, 0), UDim2.new(1, 4, 0, 14), UDim2.new(0, 10, 1, -28), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 2, 0.55, 0))
        MakeEdgeHandle("ResizeLeft", "Left", Vector2.new(0, 0), UDim2.new(0, -4, 0, 14), UDim2.new(0, 10, 1, -28), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 2, 0.55, 0))
        MakeEdgeHandle("ResizeBottom", "Bottom", Vector2.new(0, 1), UDim2.new(0, 14, 1, 4), UDim2.new(1, -28, 0, 10), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.55, 0, 0, 2))
        MakeEdgeHandle("ResizeTop", "Top", Vector2.new(0, 0), UDim2.new(0, 14, 0, -4), UDim2.new(1, -28, 0, 8), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.55, 0, 0, 2))

        -- 4 Corners (20x20 hit zones; Bottom-Right also shows subtle diagonal resize icon)
        MakeEdgeHandle("ResizeTopLeft", "TopLeft", Vector2.new(0, 0), UDim2.new(0, -4, 0, -4), UDim2.fromOffset(18, 18))
        MakeEdgeHandle("ResizeTopRight", "TopRight", Vector2.new(1, 0), UDim2.new(1, 4, 0, -4), UDim2.fromOffset(18, 18))
        MakeEdgeHandle("ResizeBottomLeft", "BottomLeft", Vector2.new(0, 1), UDim2.new(0, -4, 1, 4), UDim2.fromOffset(20, 20))
        local ResizeHandle = MakeEdgeHandle("ResizeBottomRight", "BottomRight", Vector2.new(1, 1), UDim2.new(1, 4, 1, 4), UDim2.fromOffset(24, 24))
        ResizeHandle.ZIndex = 31

        local ResizeIcon = Icons.Create("move-diagonal-2", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, -2, 0.5, -2),
            Size = UDim2.fromOffset(12, 12),
            ImageColor3 = "MutedColor",
            ImageTransparency = 0.45,
            ZIndex = 32,
            Parent = ResizeHandle,
        })
        ResizeHandle.MouseEnter:Connect(function()
            Animator.Tween(ResizeIcon, { ImageColor3 = Theme.Get("AccentColor"), ImageTransparency = 0 }, "Fast")
        end)
        ResizeHandle.MouseLeave:Connect(function()
            Animator.Tween(ResizeIcon, { ImageColor3 = Theme.Get("MutedColor"), ImageTransparency = 0.45 }, "Fast")
        end)

        --// Window Object \\--
        local SnapConfig = {
            Enabled = Config.Snapping == true,
            Distance = Config.SnapDistance,
            Margin = Config.SnapMargin,
            AvoidCoreGui = Config.SnapAvoidCoreGui ~= false,
        }

        local Window = {
            MainFrame = Root,
            Shell = Shell,
            ActiveTab = nil,
            PageStyle = Config.PageStyle or "Default",
            _Tabs = {},
            _EnsureSection = EnsureSection,
            _PageHost = PageHost,
            Maid = Cleanup,
            Destroyed = false,
        }

        local function SetSearchExpanded(Open: boolean)
            SearchOpen = Open
            SearchBox.Visible = Open
            ClearSearchBtn.Button.Visible = Open and SearchBox.Text ~= ""
            SearchBadgeLabel.Visible = Open and SearchBox.Text ~= ""
            Animator.Tween(SearchPill, { Size = UDim2.fromOffset(if Open then 220 else 34, 34) }, "Normal")
            if Open then
                task.defer(function() if SearchBox.Visible then SearchBox:CaptureFocus() end end)
            end
        end

        function Window:UpdateBreadcrumb(Tab: any?, Page: any?)
            local T = Tab or Window.ActiveTab
            if not T then
                BreadcrumbLbl.Text = Config.Title
                return
            end
            local Sub = Page or T.ActiveSubTab
            if Sub and Sub.Name then
                BreadcrumbLbl.Text = string.format('<font color="#7E8398">%s  ›  </font>%s', tostring(T.Name), tostring(Sub.Name))
            else
                BreadcrumbLbl.Text = tostring(T.Name)
            end
        end

        function Window:_OnTabActivated(Tab: any)
            Window:UpdateBreadcrumb(Tab, Tab.ActiveSubTab)
        end

        function Window:_OnSearchUpdated(Query: string, MatchCount: number)
            if Query == "" then
                EmptySearchCard.Visible = false
                SearchBadgeLabel.Visible = false
                ClearSearchBtn.Button.Visible = false
                return
            end
            ClearSearchBtn.Button.Visible = true
            SearchBadgeLabel.Visible = true
            SearchBadgeLabel.Text = tostring(MatchCount)
            SearchBadgeLabel.TextColor3 = if MatchCount == 0 then Theme.Get("RedColor") else Theme.Get("AccentColor")
            EmptySearchCard.Visible = MatchCount == 0
            if MatchCount == 0 then
                EmptySearchSub.Text = string.format('No controls matched "%s".', Query)
            end
        end

        function Window:AddSidebarSection(SectionName: string, Options: { Collapsible: boolean?, Collapsed: boolean? }?)
            local _, Handle = EnsureSection(SectionName, Options)
            return Handle
        end

        function Window:AddTab(...: any)
            local Tab = TabModule.Create(Window, nil, "Standard", ...)
            Library.Tabs[Tab.Name] = Tab
            return Tab
        end
        function Window:AddKeyTab(...: any) return TabModule.Create(Window, nil, "Key", ...) end
        function Window:AddCustomTab(...: any) return TabModule.Create(Window, nil, "Custom", ...) end
        function Window:AddDialog(Idx: any, Info: { [string]: any }?) return Dialog.Create(Idx, Info) end

        function Window:SetPageStyle(Style: string)
            Window.PageStyle = Style or "Default"
            for _, Tab in Window._Tabs do
                if Tab.SetPageStyle then Tab:SetPageStyle(Window.PageStyle) end
            end
        end

        function Window:SetSize(NewSize: UDim2)
            if typeof(NewSize) == "UDim2" then
                Root.Size = NewSize
            end
        end
        function Window:ChangeTitle(Title: string) Config.Title = tostring(Title); BrandTitle.Text = Config.Title end
        function Window:FocusSearch() if not Config.DisableSearch then SetSearchExpanded(true) end end
        function Window:ClearSearch() SearchBox.Text = ""; SetSearchExpanded(false) end
        function Window:SetAlwaysOnTop(Enabled: boolean) Screen.SetAlwaysOnTop(Library.ScreenGui, Enabled == true) end
        function Window:SetSnapping(Enabled: boolean, Distance: number?, Margin: number?, AvoidCoreGui: boolean?)
            SnapConfig.Enabled = Enabled == true
            if Distance ~= nil then SnapConfig.Distance = math.max(0, Distance) end
            if Margin ~= nil then SnapConfig.Margin = math.max(0, Margin) end
            if AvoidCoreGui ~= nil then SnapConfig.AvoidCoreGui = AvoidCoreGui == true end
        end
        function Window:SetAnimations(Enabled: any)
            if typeof(Enabled) == "boolean" then Library.Animations.Enabled = Enabled
            elseif typeof(Enabled) == "table" then Library.Animations.Enabled = Enabled.Enabled ~= false end
        end

        function Window:Toggle(Value: boolean?)
            if Library.ActiveLoading and not Library.ActiveLoading.Destroyed and Value == true then return end
            local Next = if typeof(Value) == "boolean" then Value else not Library.Toggled
            Library.Toggled = Next

            if Next then
                Root.Visible = true
                if Library.Animations.Enabled then
                    local TargetScale = Library.DPIScale
                    WindowScale.Scale = TargetScale * 0.94
                    Animator.Tween(WindowScale, { Scale = TargetScale }, "Spring")
                end
            else
                Popup.CloseAll()
                Tooltip.Hide()
                if Library.Animations.Enabled then
                    Animator.Tween(WindowScale, { Scale = Library.DPIScale * 0.95 }, "Fast")
                    task.delay(0.12, function() if not Library.Toggled then Root.Visible = false end end)
                else
                    Root.Visible = false
                end
            end

            Theme.SyncBlur()
            if Library.UnlockMouseWhileOpen and Library.ModalElement then Library.ModalElement.Modal = Next end
            Cursor.SetEnabled(Next)
            if Window.FloatingToggle then Window.FloatingToggle:Sync() end
        end

        function Library:Toggle(Value: boolean?) return Window:Toggle(Value) end

        -- Wire Events
        SearchIconBtn.Button.Activated:Connect(function() SetSearchExpanded(not SearchOpen) end)
        Cleanup:Connect(SearchBox:GetPropertyChangedSignal("Text"), function()
            if Library.UpdateSearch then Library:UpdateSearch(SearchBox.Text) end
        end)
        Cleanup:Connect(SearchBox.FocusLost, function()
            if SearchBox.Text == "" then SetSearchExpanded(false) end
        end)
        AvatarBtn.Activated:Connect(function()
            QuickPop:Toggle()
        end)

        Drag.MakeDraggable(Root, TopBar, false, true, SnapConfig)
        Drag.MakeDraggable(Root, BrandHeader, false, true, SnapConfig)
        if Config.Resizable ~= false then
            local function OnWindowResized()
                if Window.ActiveTab and Window.ActiveTab.Resize then
                    Window.ActiveTab:Resize()
                end
            end
            for _, H in ResizeHandles do
                local IsHover = false
                local IsDrag = false
                local function PaintBar()
                    if H.Bar then
                        Animator.Tween(H.Bar, {
                            BackgroundTransparency = if IsDrag then 0.08 elseif IsHover then 0.38 else 1,
                        }, "Fast")
                    end
                end
                H.Btn.MouseEnter:Connect(function() IsHover = true; PaintBar() end)
                H.Btn.MouseLeave:Connect(function() IsHover = false; PaintBar() end)
                Drag.MakeResizable(Root, H.Btn, OnWindowResized, H.Mode, function(Active)
                    IsDrag = Active
                    PaintBar()
                end)
            end
        end

        Cleanup:Connect(UserInputService.InputBegan, function(InputObj: InputObject)
            if Library.Unloaded then return end
            if InputObj.KeyCode == Enum.KeyCode.Escape then
                local Focused = UserInputService:GetFocusedTextBox()
                if Focused then Focused:ReleaseFocus(); return end
                if Library.ActiveDialog and Library.ActiveDialog.OutsideClickDismiss ~= false then Library.ActiveDialog:Dismiss(); return end
                if Popup.Current() then Popup.Current():Close(); return end
                if Library.Searching then Window:ClearSearch(); return end
                return
            end
            if UserInputService:GetFocusedTextBox() or Library.IsPicking then return end

            local Ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
            if Library.Toggled and Ctrl and not Config.DisableSearch and InputObj.KeyCode == Enum.KeyCode.K then
                Window:FocusSearch()
                return
            end

            if typeof(Library.ToggleKeybind) == "EnumItem" and InputObj.KeyCode == Library.ToggleKeybind then
                Window:Toggle()
            end
        end)

        -- Floating Circular Toggle Orb
        local WantFloating = if Config.ShowFloatingToggle ~= nil then Config.ShowFloatingToggle == true else true
        Window.FloatingToggle = MobileToggle.Create(Window, {
            Side = Config.FloatingToggleSide,
            Icon = Config.FloatingToggleIcon or Config.Icon or "orbit",
            EdgeSnap = Config.FloatingToggleEdgeSnap ~= false,
            Visible = WantFloating,
        })
        Cleanup:Give(Window.FloatingToggle)

        function Window:SetFloatingToggleVisible(Visible: boolean)
            if Window.FloatingToggle then Window.FloatingToggle:SetVisible(Visible == true) end
        end
        function Library:SetFloatingToggleVisible(Visible: boolean)
            Window:SetFloatingToggleVisible(Visible)
        end

        Window:SetAlwaysOnTop(Config.AlwaysOnTop)
        SettingsTab.Attach(Window)
        Library.Window = Window
        table.insert(Library.Windows, Window)

        -- Optional Top-Slide Blurred Loading Card
        if typeof(Config.Loading) == "table" and Config.Loading.Enabled then
            local LoadCfg = table.clone(Config.Loading)
            LoadCfg.OnComplete = function()
                if not Library.Unloaded and Config.AutoShow then
                    Window:Toggle(true)
                end
            end
            task.defer(function()
                if Library.CreateLoading then
                    Library:CreateLoading(LoadCfg)
                elseif Config.AutoShow then
                    Window:Toggle(true)
                end
            end)
        elseif Config.AutoShow and not Library.ActiveLoading then
            task.defer(function()
                if not Library.Unloaded then Window:Toggle(true) end
            end)
        end

        return Window
    end

    return WindowModule
end

__MODULES["features/Search"] = function()
    --[[
        features/Search
        Enhanced fuzzy search across Tabs, SubTabs, Groupboxes, Tabboxes,
        DependencyBoxes and Dropdown values.
        Features:
          - Live total match counter & per-tab scoring
          - Subtle accent match-bar highlight on direct matches while searching
          - Auto-switches to best-scoring tab (when GlobalSearch is on)
          - Notifies Window:_OnSearchUpdated(query, totalMatches) for match badge
            and empty-state card
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Theme = __require("theme/Theme")
    local Util = __require("core/Util")

    local New = Create.New

    local Search = {}

    local ActiveHighlights: { Frame } = {}
    local HighlightedLabels: { { Label: TextLabel, Original: string } } = {}

    local function ClearHighlights()
        for Index = #ActiveHighlights, 1, -1 do
            local Bar = table.remove(ActiveHighlights, Index)
            if Bar and Bar.Parent then
                Bar:Destroy()
            end
        end
        for Index = #HighlightedLabels, 1, -1 do
            local Entry = table.remove(HighlightedLabels, Index)
            if Entry.Label and Entry.Label.Parent then
                Entry.Label.Text = Entry.Original
            end
        end
    end

    local function ApplyTextHighlight(LabelObj: any, Query: string)
        if typeof(LabelObj) ~= "Instance" or not LabelObj:IsA("TextLabel") or Query == "" then
            return
        end
        local Orig = LabelObj.Text
        -- Avoid double-wrapping RichText tags
        if string.find(Orig, "<font ", 1, true) then
            return
        end
        local LowerOrig = string.lower(Orig)
        local LowerQ = string.lower(Query)
        local S, E = string.find(LowerOrig, LowerQ, 1, true)
        if not S or not E then
            return
        end
        local AccentCol: Color3 = Theme.Get("AccentColor") or Color3.fromRGB(242, 74, 92)
        local Hex = "#" .. AccentCol:ToHex()
        local Highlighted = string.sub(Orig, 1, S - 1)
            .. '<font color="' .. Hex .. '"><b>'
            .. string.sub(Orig, S, E)
            .. "</b></font>"
            .. string.sub(Orig, E + 1)
        table.insert(HighlightedLabels, { Label = LabelObj, Original = Orig })
        LabelObj.RichText = true
        LabelObj.Text = Highlighted
    end

    local function MarkHighlight(Holder: GuiObject?, Elem: any?, Query: string?)
        if not Holder or not Holder.Parent then
            return
        end
        local Bar = New("Frame", {
            Name = "SearchMatchBar",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, -6, 0.5, 0),
            Size = UDim2.new(0, 3, 0.7, 0),
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 0.15,
            ZIndex = (Holder.ZIndex or 1) + 4,
            Parent = Holder,
        })
        Create.Corner(Bar, "full")
        table.insert(ActiveHighlights, Bar)

        if Elem and typeof(Query) == "string" and Query ~= "" then
            if Elem.TextLabel then
                ApplyTextHighlight(Elem.TextLabel, Query)
            else
                for _, Child in Holder:GetDescendants() do
                    if Child:IsA("TextLabel") and Child.Visible and Child.Text ~= "" then
                        if string.find(string.lower(Child.Text), string.lower(Query), 1, true) then
                            ApplyTextHighlight(Child, Query)
                            break
                        end
                    end
                end
            end
        end
    end

    local function MatchesElement(Elem: any, Query: string, Force: boolean?): (boolean, number, boolean)
        if not Elem then
            return false, 0, false
        end

        local Best = 0
        local DirectMatch = false

        for _, Field in { Elem.Text, Elem.Description, Elem.Content, Elem.Tooltip, Elem.DisabledTooltip, Elem.Idx } do
            if typeof(Field) == "string" and Field ~= "" then
                local Ok, Score = Util.Fuzzy(Field, Query)
                if Ok then
                    DirectMatch = true
                    if Score > Best then Best = Score end
                end
            end
        end

        if typeof(Elem.Values) == "table" then
            local Checked = 0
            for K, V in Elem.Values do
                Checked += 1
                if Checked > 150 then break end
                if typeof(V) == "table" and V.DropdownDivider then continue end
                local Ok, Score = Util.Fuzzy(tostring(V), Query)
                if Ok then
                    DirectMatch = true
                    if Score > Best then Best = Score end
                elseif typeof(K) == "string" then
                    local KOk, KScore = Util.Fuzzy(K, Query)
                    if KOk then
                        DirectMatch = true
                        if KScore > Best then Best = KScore end
                    end
                end
            end
        end

        if DirectMatch then
            return true, Best, true
        end
        if Force then
            return true, 40, false
        end
        return false, 0, false
    end

    local function FilterElements(Container: any, Query: string, Force: boolean?): (number, number)
        local VisibleCount = 0
        local BestScore = 0

        for _, Elem in (Container.Elements or {}) do
            if Elem.Type == "Divider" then
                if Elem.Holder then Elem.Holder.Visible = false end
                continue
            end
            if Elem.SubButton then
                local AOk, AScore, ADirect = MatchesElement(Elem, Query, Force)
                local BOk, BScore, BDirect = MatchesElement(Elem.SubButton, Query, Force)
                AOk = AOk and Elem.Visible ~= false
                BOk = BOk and Elem.SubButton.Visible ~= false
                if Elem.Base then Elem.Base.Visible = AOk end
                if Elem.SubButton.Base then Elem.SubButton.Base.Visible = BOk end
                if Elem.Holder then Elem.Holder.Visible = AOk or BOk end
                if AOk or BOk then
                    VisibleCount += 1
                    BestScore = math.max(BestScore, AScore, BScore)
                    if ADirect or BDirect then
                        MarkHighlight(Elem.Holder, Elem, Query)
                    end
                end
                continue
            end

            local Ok, Score, Direct = MatchesElement(Elem, Query, Force)
            local Show = Ok and Elem.Visible ~= false
            if Elem.Holder then
                Elem.Holder.Visible = Show
            end
            if Show then
                VisibleCount += 1
                if Score > BestScore then BestScore = Score end
                if Direct then
                    MarkHighlight(Elem.Holder, Elem, Query)
                end
            end
        end

        for _, Dep in (Container.DependencyBoxes or {}) do
            if not Dep.Visible then
                continue
            end
            local Count, Score = FilterElements(Dep, Query, Force)
            if Dep.Holder then
                Dep.Holder.Visible = Count > 0
            end
            VisibleCount += Count
            if Score > BestScore then BestScore = Score end
        end

        return VisibleCount, BestScore
    end

    local function RestoreElements(Container: any)
        for _, Elem in (Container.Elements or {}) do
            if Elem.Holder then
                Elem.Holder.Visible = Elem.Visible ~= false
            end
            if Elem.SubButton then
                if Elem.Base then Elem.Base.Visible = Elem.Visible ~= false end
                if Elem.SubButton.Base then Elem.SubButton.Base.Visible = Elem.SubButton.Visible ~= false end
            end
        end
        for _, Dep in (Container.DependencyBoxes or {}) do
            RestoreElements(Dep)
            if Dep.Holder then
                Dep.Holder.Visible = Dep.Visible == true
            end
        end
    end

    local function FilterTab(Tab: any, Query: string): (number, number)
        local TabOk, TabScore = Util.Fuzzy(Tab.Name, Query)
        local DescOk, DescScore = Util.Fuzzy(Tab.Description, Query)
        local TabMatch = TabOk or DescOk
        local Best = math.max(TabScore, DescScore)
        local TabMatches = 0

        for _, GB in (Tab.Groupboxes or {}) do
            if GB.Visible == false then continue end
            local GOk, GScore = Util.Fuzzy(GB.Name, Query)
            local DGOk, DGScore = Util.Fuzzy(GB.Description, Query)
            local Force = TabMatch or GOk or DGOk
            local Count, Score = FilterElements(GB, Query, Force)
            if GB.BoxHolder then
                GB.BoxHolder.Visible = Count > 0
            end
            if GB.PopOutFloat then
                GB.PopOutFloat.Visible = Count > 0
            end
            if Count > 0 then
                TabMatches += Count
                Best = math.max(Best, GScore, DGScore, Score)
            end
        end

        for _, TB in (Tab.Tabboxes or {}) do
            local VisibleSubs = 0
            local BestSub: any = nil
            local BestSubScore = -1

            for _, Sub in (TB.Tabs or {}) do
                local SOk, SScore = Util.Fuzzy(Sub.Name, Query)
                local Count, Score = FilterElements(Sub, Query, TabMatch or SOk)
                if Sub.ButtonHolder then
                    Sub.ButtonHolder.Visible = Count > 0
                end
                if Count > 0 then
                    VisibleSubs += 1
                    TabMatches += Count
                    local Combined = math.max(SScore, Score)
                    if Combined > BestSubScore then
                        BestSubScore = Combined
                        BestSub = Sub
                    end
                    Best = math.max(Best, Combined)
                end
            end

            if TB.BoxHolder then
                TB.BoxHolder.Visible = VisibleSubs > 0
            end
            if BestSub and TB.ActiveTab ~= BestSub then
                BestSub:Show()
            end
        end

        return TabMatches, Best
    end

    local function RestoreTab(Tab: any)
        for _, GB in (Tab.Groupboxes or {}) do
            RestoreElements(GB)
            if GB.BoxHolder then
                GB.BoxHolder.Visible = GB.Visible ~= false
            end
            if GB.PopOutFloat then
                GB.PopOutFloat.Visible = GB.Visible ~= false
            end
        end
        for _, TB in (Tab.Tabboxes or {}) do
            for _, Sub in (TB.Tabs or {}) do
                RestoreElements(Sub)
                if Sub.ButtonHolder then
                    Sub.ButtonHolder.Visible = true
                end
            end
            if TB.BoxHolder then
                TB.BoxHolder.Visible = true
            end
        end
    end

    local function CollectSearchableTabs(): { any }
        local List = {}
        local Window = Library.Window
        if not Window then
            return List
        end
        for _, Tab in Window._Tabs do
            if Tab.IsKeyTab or Tab.IsCustomTab then
                continue
            end
            if Tab.HasSubTabs then
                for _, Sub in Tab.SubTabs do
                    table.insert(List, Sub)
                end
            else
                table.insert(List, Tab)
            end
        end
        return List
    end

    function Library:UpdateSearch(RawText: string): number
        ClearHighlights()
        Library.SearchText = tostring(RawText or "")
        local Query = Util.Trim(Library.SearchText)
        local Tabs = CollectSearchableTabs()

        for _, Tab in Tabs do
            RestoreTab(Tab)
        end

        if Query == "" then
            Library.Searching = false
            if Library.Window and Library.Window._OnSearchUpdated then
                Library.Window:_OnSearchUpdated("", -1)
            end
            return 0
        end
        Library.Searching = true

        local TotalMatches = 0
        local BestTab: any = nil
        local BestScore = -1
        local Active = Library.Window and Library.Window.ActiveTab
        local ActiveLeaf = if Active and Active.ActiveSubTab then Active.ActiveSubTab else Active
        local ActiveHas = false
        local ActiveScore = -1

        for _, Tab in Tabs do
            local Count, Score = FilterTab(Tab, Query)
            if Count > 0 then
                TotalMatches += Count
                if Tab == ActiveLeaf then
                    ActiveHas = true
                    ActiveScore = Score
                end
                if Score > BestScore then
                    BestScore = Score
                    BestTab = Tab
                end
            end
        end

        if Library.GlobalSearch and BestTab and not (ActiveHas and ActiveScore >= BestScore) then
            if BestTab ~= ActiveLeaf then
                BestTab:Show(true)
            end
        end

        if Library.Window and Library.Window._OnSearchUpdated then
            Library.Window:_OnSearchUpdated(Query, TotalMatches)
        end

        return TotalMatches
    end

    return Search
end

__MODULES["features/HUD"] = function()
    --[[
        features/HUD
        Pluto Library v2.2 — Bulletproof PC & Mobile Overlay HUD Suite:
          - HUD.CreateSplitCard(Config)   -> Deterministic-height per-edge UICorner split card
          - Library:CreateHUDCard(Config) -> Potions / Events / Server Stats / Staffs cards
          - Library:CreateWatermark(...)  -> Top segmented pill bar (Logo | Name | FPS | MS | Time)
          - Library:CreateTargetHUD(...)  -> Centered combat target pill with HP bar & effect icons
          - Library:CreateMotionHUD(...)  -> Bottom-left live BPS speed & XYZ coordinate pills
          - Library:Alert(Config)         -> Bottom-center crisp Info / Success / Error alert pills
        Zero nested AutomaticSize-collapse bugs: every label uses AutomaticSize.XY (Size 0,0)
        or explicit pixel bounds so text & sizes render reliably on both PC & Mobile at any DPI.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Drag = __require("window/Drag")
    local Maid = __require("core/Maid")

    local New = Create.New
    local RunService = Services.RunService
    local Stats = Services.Stats

    local HUD = {}

    local function SafeTopInset(): number
        local Ok, TL = pcall(Services.GuiService.GetGuiInset, Services.GuiService)
        if Ok and typeof(TL) == "Vector2" then
            return math.max(10, TL.Y + 8)
        end
        return if Library.IsMobile then 46 else 14
    end

    --// 0. Split-Column Card Builder (Keybinds, Potions, Events, Stats, Staffs) \\--
    function HUD.CreateSplitCard(Config: {
        Name: string?,
        Title: string,
        Icon: string?,
        Width: number?,
        Position: UDim2?,
        Visible: boolean?,
        ShowCloseToggle: boolean?,
        EmptyText: string?,
    })
        Screen.Init()
        local Cleanup = Maid.new()

        local CardW = Config.Width or (if Library.IsMobile then 172 else 192)
        local HeaderH = 28
        local GapY = 3
        local RowH = 20
        local RowGap = 2
        local PadV = 6
        local IconColW = 28

        local Root = New("Frame", {
            Name = Config.Name or ("PlutoHUD_" .. tostring(Config.Title)),
            BackgroundTransparency = 1,
            Position = Config.Position or UDim2.fromOffset(18, SafeTopInset() + 54),
            Size = UDim2.fromOffset(CardW, HeaderH),
            Visible = Config.Visible ~= false,
            ZIndex = 12,
            Parent = Library.Layers.Floats,
        })
        Screen.AddScale(Root)

        -- Header Pill (native per-edge UICorner: TL/TR 10px, BL/BR 2px)
        local HeaderCard = New("Frame", {
            Name = "HeaderCard",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, HeaderH),
            ZIndex = 13,
            Parent = Root,
        })
        Create.CornerEx(HeaderCard, { TL = 10, TR = 10, BL = 2, BR = 2 })
        Primitives.Shadow(HeaderCard, 20, 0.45)
        Theme.RegisterUIBlur(HeaderCard)

        -- Top-center crisp white glow bar
        local GlowBar = New("Frame", {
            Name = "TopGlowBar",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 0),
            Size = UDim2.new(0.46, 0, 0, 2),
            BackgroundColor3 = "WhiteColor",
            BackgroundTransparency = 0.08,
            ZIndex = 15,
            Parent = HeaderCard,
        })
        Create.Corner(GlowBar, "full")

        local HeaderTitle = New("TextLabel", {
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -40, 1, 0),
            Text = Config.Title or "HUD",
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 15,
            Parent = HeaderCard,
        })

        local RightBtn: any = nil
        if Config.ShowCloseToggle then
            RightBtn = Primitives.IconButton({
                Icon = "x",
                Size = 20,
                IconSize = 11,
                Filled = false,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -7, 0.5, 0),
                ZIndex = 15,
                Parent = HeaderCard,
            })
            Cleanup:Give(RightBtn)
        elseif Config.Icon then
            Icons.Create(Config.Icon, {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = "AccentColor",
                ZIndex = 15,
                Parent = HeaderCard,
            })
        end

        -- Split Body Container (explicit deterministic height — never collapses!)
        local SplitRow = New("Frame", {
            Name = "SplitBody",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, HeaderH + GapY),
            Size = UDim2.new(1, 0, 0, RowH + PadV * 2),
            ZIndex = 12,
            Parent = Root,
        })

        local IconCol = New("Frame", {
            Name = "IconColumn",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(0, IconColW, 1, 0),
            ZIndex = 13,
            Parent = SplitRow,
        })
        Create.CornerEx(IconCol, { TL = 2, TR = 2, BL = 10, BR = 2 })
        Primitives.Shadow(IconCol, 18, 0.45)
        Theme.RegisterUIBlur(IconCol)

        local IconList = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 14,
            Parent = IconCol,
        })
        Create.Padding(IconList, PadV, 0, PadV, 0)
        Create.List(IconList, Enum.FillDirection.Vertical, RowGap, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

        local DataCol = New("Frame", {
            Name = "DataColumn",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Position = UDim2.fromOffset(IconColW + 3, 0),
            Size = UDim2.new(1, -(IconColW + 3), 1, 0),
            ZIndex = 13,
            Parent = SplitRow,
        })
        Create.CornerEx(DataCol, { TL = 2, TR = 2, BL = 2, BR = 10 })
        Primitives.Shadow(DataCol, 18, 0.45)
        Theme.RegisterUIBlur(DataCol)

        local DataList = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 14,
            Parent = DataCol,
        })
        Create.Padding(DataList, PadV, 10, PadV, 10)
        Create.List(DataList, Enum.FillDirection.Vertical, RowGap)

        Drag.MakeDraggable(Root, HeaderCard, true)
        table.insert(Library.DraggableElements, Root)

        local CurrentRowCount = 0

        local Card = {
            Frame = Root,
            HeaderCard = HeaderCard,
            HeaderTitle = HeaderTitle,
            RightBtn = RightBtn,
            SplitRow = SplitRow,
            IconCol = IconCol,
            IconList = IconList,
            DataCol = DataCol,
            DataList = DataList,
            Collapsed = false,
            Maid = Cleanup,
        }

        local function SyncHeights()
            local Rows = math.max(1, CurrentRowCount)
            local BodyH = Rows * RowH + (Rows - 1) * RowGap + PadV * 2
            SplitRow.Size = UDim2.new(1, 0, 0, BodyH)
            SplitRow.Visible = not Card.Collapsed
            Root.Size = UDim2.fromOffset(CardW, if Card.Collapsed then HeaderH else (HeaderH + GapY + BodyH))
        end

        function Card:ClearRows()
            CurrentRowCount = 0
            for _, C in IconList:GetChildren() do if C:IsA("GuiObject") then C:Destroy() end end
            for _, C in DataList:GetChildren() do if C:IsA("GuiObject") then C:Destroy() end end
        end

        function Card:AddRow(RowInfo: {
            Icon: string?,
            IconColor: any?,
            Text: string,
            Subtext: string?,
            RightText: string?,
            RightColor: any?,
            Active: boolean?,
            OnClick: (() -> ())?,
        })
            CurrentRowCount += 1
            local Order = CurrentRowCount

            local IconSlot = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(22, RowH),
                LayoutOrder = Order,
                ZIndex = 15,
                Parent = IconList,
            })
            Icons.Create(RowInfo.Icon or "zap", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(13, 13),
                ImageColor3 = RowInfo.IconColor or (if RowInfo.Active == false then "MutedColor" else "FontColor"),
                ZIndex = 16,
                Parent = IconSlot,
            })

            local RowBtn = New("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, RowH),
                Text = "",
                LayoutOrder = Order,
                ZIndex = 15,
                Parent = DataList,
            })

            local LeftText = tostring(RowInfo.Text or "")
            if RowInfo.Subtext and RowInfo.Subtext ~= "" then
                LeftText = LeftText .. ' <font color="#7E8398" size="10">' .. tostring(RowInfo.Subtext) .. "</font>"
            end

            local HasRight = typeof(RowInfo.RightText) == "string" and RowInfo.RightText ~= ""
            New("TextLabel", {
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.new(1, if HasRight then -52 else 0, 1, 0),
                Text = LeftText,
                FontFace = if RowInfo.Active == false then "FontRegular" else "FontMedium",
                TextColor3 = if RowInfo.Active == false then "MutedColor" else "FontColor",
                TextSize = 11,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 16,
                Parent = RowBtn,
            })

            if HasRight then
                New("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.fromScale(1, 0),
                    Size = UDim2.new(0, 50, 1, 0),
                    Text = RowInfo.RightText,
                    FontFace = "FontBold",
                    TextColor3 = RowInfo.RightColor or (if RowInfo.Active == false then "MutedColor" else "AccentColor"),
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    ZIndex = 16,
                    Parent = RowBtn,
                })
            end

            if RowInfo.OnClick then
                RowBtn.Activated:Connect(RowInfo.OnClick)
            end
            SyncHeights()
        end

        function Card:SetEmpty(Text: string?)
            CurrentRowCount = 1
            IconCol.Visible = false
            DataCol.Position = UDim2.fromOffset(0, 0)
            DataCol.Size = UDim2.fromScale(1, 1)
            New("TextLabel", {
                Size = UDim2.new(1, 0, 0, RowH),
                Text = Text or Config.EmptyText or "None",
                FontFace = "FontRegular",
                TextColor3 = "MutedColor",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center,
                ZIndex = 15,
                Parent = DataList,
            })
            SyncHeights()
        end

        function Card:SetRows(Rows: { any })
            Card:ClearRows()
            if not Rows or #Rows == 0 then
                Card:SetEmpty()
                return
            end
            IconCol.Visible = true
            DataCol.Position = UDim2.fromOffset(IconColW + 3, 0)
            DataCol.Size = UDim2.new(1, -(IconColW + 3), 1, 0)
            for _, R in Rows do
                Card:AddRow(R)
            end
            SyncHeights()
        end

        function Card:SetTitle(Title: string) HeaderTitle.Text = tostring(Title) end
        function Card:SetCollapsed(State: boolean)
            Card.Collapsed = State == true
            if RightBtn then RightBtn:SetIcon(if Card.Collapsed then "chevron-down" else "x") end
            SyncHeights()
        end
        function Card:SetVisible(Visible: boolean) Root.Visible = Visible == true end
        function Card:Destroy()
            Cleanup:Clean()
            local Idx = table.find(Library.DraggableElements, Root)
            if Idx then table.remove(Library.DraggableElements, Idx) end
            Root:Destroy()
        end

        if RightBtn then
            RightBtn.Button.Activated:Connect(function()
                Card:SetCollapsed(not Card.Collapsed)
            end)
        end

        SyncHeights()
        return Card
    end

    --// 1. Generic Split-Column HUD Card (Potions, Events, Stats, Staffs) \\--
    function Library:CreateHUDCard(Config: { [string]: any })
        local Card = HUD.CreateSplitCard(Config)
        if Config.Rows then
            Card:SetRows(Config.Rows)
        end
        return Card
    end

    --// 2. Top-Left Segmented Watermark Pill Bar \\--
    function Library:CreateWatermark(Config: { Text: string?, Icon: string?, ShowFPS: boolean?, ShowPing: boolean?, ShowTime: boolean?, Position: UDim2?, Visible: boolean? }?)
        Screen.Init()
        local Cfg = Config or {}
        local Cleanup = Maid.new()

        local Root = New("Frame", {
            Name = "PlutoWatermark",
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Position = Cfg.Position or UDim2.fromOffset(14, SafeTopInset()),
            Size = UDim2.fromOffset(0, 26),
            Visible = Cfg.Visible ~= false,
            ZIndex = 14,
            Parent = Library.Layers.Floats,
        })
        Screen.AddScale(Root)
        Create.List(Root, Enum.FillDirection.Horizontal, 4, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local function MakeSegment(IconName: string?, InitialText: string?, Order: number): (Frame, TextLabel?)
            local Seg = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = "PanelTransparency",
                Size = UDim2.fromOffset(0, 26),
                LayoutOrder = Order,
                ZIndex = 15,
                Parent = Root,
            })
            Create.Corner(Seg, 8)
            if Primitives.HasNativeUIShadow then Primitives.Shadow(Seg, 14, 0.48) end
            Theme.RegisterUIBlur(Seg)
            Create.Padding(Seg, 0, 10, 0, 10)
            Create.List(Seg, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

            if IconName then
                Icons.Create(IconName, {
                    Size = UDim2.fromOffset(13, 13),
                    ImageColor3 = if Order == 0 then "AccentColor" else "MutedColor",
                    LayoutOrder = 0,
                    ZIndex = 16,
                    Parent = Seg,
                })
            end
            local Lbl: TextLabel? = nil
            if InitialText ~= nil then
                -- AutomaticSize.XY with Size (0,0) prevents 0px collapse on Mobile & PC!
                Lbl = New("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Size = UDim2.fromOffset(0, 0),
                    Text = InitialText,
                    FontFace = "FontSemi",
                    TextColor3 = "FontColor",
                    TextSize = 11,
                    TextWrapped = false,
                    LayoutOrder = 1,
                    ZIndex = 16,
                    Parent = Seg,
                })
            end
            return Seg, Lbl
        end

        local LogoSeg = MakeSegment(Cfg.Icon or "orbit", nil, 0)
        local _, NameLbl = MakeSegment("user", Cfg.Text or "Pluto", 1)
        local FpsLbl: TextLabel? = nil
        local PingLbl: TextLabel? = nil
        local TimeLbl: TextLabel? = nil
        if Cfg.ShowFPS ~= false then _, FpsLbl = MakeSegment("activity", "60FPS", 2) end
        if Cfg.ShowPing ~= false then _, PingLbl = MakeSegment("wifi", "0MS", 3) end
        if Cfg.ShowTime ~= false then _, TimeLbl = MakeSegment("clock", os.date("%I:%M%p"), 4) end

        Drag.MakeDraggable(Root, LogoSeg, true)
        table.insert(Library.DraggableElements, Root)

        local Frames, Accum = 0, 0
        Cleanup:Give(RunService.RenderStepped:Connect(function(Dt)
            Frames += 1
            Accum += Dt
            if Accum >= 0.5 then
                if FpsLbl then
                    FpsLbl.Text = tostring(math.floor(Frames / Accum + 0.5)) .. "FPS"
                end
                if PingLbl then
                    local Ok, PingVal = pcall(function()
                        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
                    end)
                    PingLbl.Text = tostring(math.floor(if Ok and typeof(PingVal) == "number" then PingVal else 0)) .. "MS"
                end
                if TimeLbl then
                    TimeLbl.Text = os.date("%I:%M%p")
                end
                Frames, Accum = 0, 0
            end
        end))

        local Handle = { Frame = Root, Maid = Cleanup }
        function Handle:SetText(T: string) if NameLbl then NameLbl.Text = tostring(T) end end
        function Handle:SetVisible(V: boolean) Root.Visible = V == true end
        function Handle:Destroy()
            Cleanup:Clean()
            local Idx = table.find(Library.DraggableElements, Root)
            if Idx then table.remove(Library.DraggableElements, Idx) end
            Root:Destroy()
        end
        return Handle
    end

    --// 3. Centered Target HUD \\--
    function Library:CreateTargetHUD(Config: { Name: string?, Health: number?, MaxHealth: number?, Armor: number?, Avatar: string?, Effects: { string }?, Position: UDim2?, Visible: boolean? }?)
        Screen.Init()
        local Cfg = Config or {}
        local Cleanup = Maid.new()

        local HasEffects = typeof(Cfg.Effects) == "table" and #Cfg.Effects > 0
        local RootH = if HasEffects then 66 else 46
        local RootW = if Library.IsMobile then 184 else 204

        local Root = New("Frame", {
            Name = "PlutoTargetHUD",
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = Cfg.Position or UDim2.fromScale(0.5, 0.58),
            Size = UDim2.fromOffset(RootW, RootH),
            Visible = Cfg.Visible ~= false,
            ZIndex = 14,
            Parent = Library.Layers.Floats,
        })
        Screen.AddScale(Root)

        local Pill = New("Frame", {
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, 40),
            ZIndex = 15,
            Parent = Root,
        })
        Create.Corner(Pill, 10)
        Primitives.Shadow(Pill, 22, 0.45)
        Theme.RegisterUIBlur(Pill)
        Create.Padding(Pill, 0, 10, 0, 8)

        local Avatar = Icons.Create(
            Cfg.Avatar or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", Services.LocalPlayer.UserId),
            {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(26, 26),
                ImageColor3 = Color3.new(1, 1, 1),
                ZIndex = 16,
                Parent = Pill,
            }
        )
        Create.Corner(Avatar, "full")

        local NameLbl = New("TextLabel", {
            Position = UDim2.fromOffset(34, 0),
            Size = UDim2.new(1, -104, 1, 0),
            Text = Cfg.Name or Services.LocalPlayer.DisplayName,
            FontFace = "FontSemi",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 16,
            Parent = Pill,
        })

        local InitHpText = string.format("%dhp", math.floor(Cfg.Health or 100))
        if Cfg.Armor and Cfg.Armor > 0 then
            InitHpText = InitHpText .. string.format(' <font color="#F2B84A">%dap</font>', math.floor(Cfg.Armor))
        end
        local StatsLbl = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.new(0, 70, 1, 0),
            Text = InitHpText,
            FontFace = "FontBold",
            TextColor3 = "AccentColor",
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 16,
            Parent = Pill,
        })

        -- Health Bar
        local BarTrack = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 44),
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.15,
            Size = UDim2.new(0.88, 0, 0, 6),
            ClipsDescendants = true,
            ZIndex = 15,
            Parent = Root,
        })
        Create.Corner(BarTrack, "full")
        local BarFill = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromScale(math.clamp((Cfg.Health or 100) / math.max(1, Cfg.MaxHealth or 100), 0, 1), 1),
            ZIndex = 16,
            Parent = BarTrack,
        })
        Create.Corner(BarFill, "full")

        -- Mini Effects Row
        local EffectsRow = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 54),
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            Visible = HasEffects,
            ZIndex = 15,
            Parent = Root,
        })
        Create.List(EffectsRow, Enum.FillDirection.Horizontal, 4, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })

        local function SetEffects(IconsList: { string }?)
            for _, C in EffectsRow:GetChildren() do if C:IsA("GuiObject") then C:Destroy() end end
            local Count = if typeof(IconsList) == "table" then #IconsList else 0
            EffectsRow.Visible = Count > 0
            Root.Size = UDim2.fromOffset(RootW, if Count > 0 then 74 else 52)
            for _, IconName in (IconsList or {}) do
                local Slot = New("Frame", {
                    BackgroundColor3 = "PanelColor",
                    BackgroundTransparency = "PanelTransparency",
                    Size = UDim2.fromOffset(20, 20),
                    ZIndex = 16,
                    Parent = EffectsRow,
                })
                Create.Corner(Slot, 5)
                Icons.Create(IconName, {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(11, 11),
                    ImageColor3 = "AccentColor",
                    ZIndex = 17,
                    Parent = Slot,
                })
            end
        end
        SetEffects(Cfg.Effects)

        Drag.MakeDraggable(Root, Pill, true)
        table.insert(Library.DraggableElements, Root)

        local Handle = { Frame = Root, Maid = Cleanup }
        function Handle:Update(Data: { Name: string?, Health: number?, MaxHealth: number?, Armor: number?, Avatar: string?, Effects: { string }? })
            if Data.Name then NameLbl.Text = tostring(Data.Name) end
            if Data.Avatar then Icons.Apply(Avatar, Data.Avatar) end
            if Data.Health ~= nil or Data.MaxHealth ~= nil then
                local Hp = Data.Health or 0
                local MaxHp = math.max(1, Data.MaxHealth or 100)
                local Text = string.format("%dhp", math.floor(Hp))
                if Data.Armor and Data.Armor > 0 then
                    Text = Text .. string.format(' <font color="#F2B84A">%dap</font>', math.floor(Data.Armor))
                end
                StatsLbl.Text = Text
                Animator.Tween(BarFill, { Size = UDim2.fromScale(math.clamp(Hp / MaxHp, 0, 1), 1) }, "Bounce")
            end
            if Data.Effects then SetEffects(Data.Effects) end
        end
        function Handle:SetVisible(V: boolean) Root.Visible = V == true end
        function Handle:Destroy()
            Cleanup:Clean()
            local Idx = table.find(Library.DraggableElements, Root)
            if Idx then table.remove(Library.DraggableElements, Idx) end
            Root:Destroy()
        end
        return Handle
    end

    --// 4. Bottom-Left Live Speed (BPS) & Coords HUD \\--
    function Library:CreateMotionHUD(Config: { Position: UDim2?, Visible: boolean? }?)
        Screen.Init()
        local Cfg = Config or {}
        local Cleanup = Maid.new()

        local Root = New("Frame", {
            Name = "PlutoMotionHUD",
            AnchorPoint = Vector2.new(0, 1),
            BackgroundTransparency = 1,
            Position = Cfg.Position or UDim2.new(0, 14, 1, -18),
            Size = UDim2.fromOffset(176, 52),
            Visible = Cfg.Visible ~= false,
            ZIndex = 14,
            Parent = Library.Layers.Floats,
        })
        Screen.AddScale(Root)
        Create.List(Root, Enum.FillDirection.Vertical, 4)

        local function MakePill(IconName: string, InitText: string, Order: number): (Frame, TextLabel)
            local Pill = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = "PanelTransparency",
                Size = UDim2.fromOffset(0, 24),
                LayoutOrder = Order,
                ZIndex = 15,
                Parent = Root,
            })
            Create.Corner(Pill, 8)
            if Primitives.HasNativeUIShadow then Primitives.Shadow(Pill, 14, 0.46) end
            Theme.RegisterUIBlur(Pill)
            Create.Padding(Pill, 0, 10, 0, 9)
            Create.List(Pill, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

            Icons.Create(IconName, { Size = UDim2.fromOffset(12, 12), ImageColor3 = "AccentColor", LayoutOrder = 0, ZIndex = 16, Parent = Pill })
            local Lbl = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.XY,
                Size = UDim2.fromOffset(0, 0),
                Text = InitText,
                FontFace = "FontSemi",
                TextColor3 = "FontColor",
                TextSize = 11,
                TextWrapped = false,
                LayoutOrder = 1,
                ZIndex = 16,
                Parent = Pill,
            })
            return Pill, Lbl
        end

        local SpeedPill, SpeedLbl = MakePill("gauge", "0.00 BPS", 0)
        local _, CoordLbl = MakePill("map-pin", "X:0  Y:0  Z:0", 1)

        Drag.MakeDraggable(Root, SpeedPill, true)
        table.insert(Library.DraggableElements, Root)

        local LastPos: Vector3? = nil
        local Accum = 0
        Cleanup:Give(RunService.RenderStepped:Connect(function(Dt)
            Accum += Dt
            if Accum < 0.1 then return end
            local Char = Services.LocalPlayer.Character
            local HRP = Char and Char:FindFirstChild("HumanoidRootPart") :: BasePart?
            if HRP then
                local Pos = HRP.Position
                if LastPos then
                    local Speed = (Vector3.new(Pos.X, 0, Pos.Z) - Vector3.new(LastPos.X, 0, LastPos.Z)).Magnitude / Accum
                    SpeedLbl.Text = string.format("%.2f BPS", Speed)
                end
                CoordLbl.Text = string.format("X:%d  Y:%d  Z:%d", math.floor(Pos.X), math.floor(Pos.Y), math.floor(Pos.Z))
                LastPos = Pos
            end
            Accum = 0
        end))

        local Handle = { Frame = Root, Maid = Cleanup }
        function Handle:SetVisible(V: boolean) Root.Visible = V == true end
        function Handle:Destroy()
            Cleanup:Clean()
            local Idx = table.find(Library.DraggableElements, Root)
            if Idx then table.remove(Library.DraggableElements, Idx) end
            Root:Destroy()
        end
        return Handle
    end

    --// 5. Bottom-Center Alert Pills \\--
    local AlertHost: Frame? = nil
    function Library:Alert(Config: string | { Text: string, Icon: string?, Type: ("Info" | "Error" | "Success")?, Duration: number? })
        Screen.Init()
        if not AlertHost or not AlertHost.Parent then
            AlertHost = New("Frame", {
                Name = "PlutoAlertHost",
                AnchorPoint = Vector2.new(0.5, 1),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Position = UDim2.new(0.5, 0, 1, -24),
                Size = UDim2.new(0.92, 0, 0, 0),
                ZIndex = 25,
                Parent = Library.Layers.Notify,
            })
            Screen.AddScale(AlertHost :: Frame)
            Create.List(AlertHost :: Frame, Enum.FillDirection.Vertical, 6, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
        end

        local Cfg = if typeof(Config) == "string" then { Text = Config } else Config
        local Kind = Cfg.Type or "Info"
        local IsErr = Kind == "Error"
        local IsOk = Kind == "Success"

        local Pill = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = if IsErr then Color3.fromRGB(44, 18, 24) else "PanelColor",
            BackgroundTransparency = 0.06,
            Size = UDim2.fromOffset(0, 30),
            ZIndex = 26,
            Parent = AlertHost,
        })
        Create.Corner(Pill, 9)
        if Primitives.HasNativeUIShadow then Primitives.Shadow(Pill, 18, 0.42) end
        Theme.RegisterUIBlur(Pill)
        Create.Padding(Pill, 0, 14, 0, 11)
        Create.List(Pill, Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local DefaultIcon = if IsErr then "x-circle" elseif IsOk then "check-circle-2" else "bell"
        Icons.Create(Cfg.Icon or DefaultIcon, {
            Size = UDim2.fromOffset(14, 14),
            ImageColor3 = if IsErr then "RedColor" elseif IsOk then "GreenColor" else "AccentColor",
            LayoutOrder = 0,
            ZIndex = 27,
            Parent = Pill,
        })

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = tostring(Cfg.Text or ""),
            FontFace = "FontMedium",
            TextColor3 = if IsErr then "RedColor" else "FontColor",
            TextSize = 12,
            TextWrapped = false,
            LayoutOrder = 1,
            ZIndex = 27,
            Parent = Pill,
        })

        local Duration = Cfg.Duration or 4
        task.delay(Duration, function()
            if Pill and Pill.Parent then
                local T = Animator.Tween(Pill, { BackgroundTransparency = 1 }, "Fast")
                if T then
                    T.Completed:Once(function()
                        if Pill and Pill.Parent then Pill:Destroy() end
                    end)
                else
                    Pill:Destroy()
                end
            end
        end)

        return Pill
    end

    return HUD
end

__MODULES["features/KeybindList"] = function()
    --[[
        features/KeybindList
        Zen Split-Column Floating Keybinds Card (exact Image 2 design):
          - Powered by HUD.CreateSplitCard: rounded outer 4 corners, tight sharp inner gap seams,
            top-center white glow strip, left icon column + right label/keybind column.
    ]]

    local Library = __require("core/Context")
    local HUD = __require("features/HUD")

    local KeybindList = {}

    function KeybindList.Init()
        if Library.KeybindMenu then
            return Library.KeybindMenu
        end

        local Card = HUD.CreateSplitCard({
            Name = "ZenKeybinds",
            Title = "Keybinds",
            Width = 212,
            Position = UDim2.fromOffset(22, 160),
            Visible = Library.ShowKeybindFrame == true,
            ShowCloseToggle = true,
            EmptyText = "No active keybinds",
        })

        local Menu = {
            Frame = Card.Frame,
            Container = Card.DataList,
            Collapsed = false,
            Maid = Card.Maid,
        }

        function Menu:SetCollapsed(State: boolean)
            Menu.Collapsed = State == true
            Card:SetCollapsed(Menu.Collapsed)
        end

        function Menu:ToggleCollapsed()
            Menu:SetCollapsed(not Menu.Collapsed)
        end

        function Menu:SetVisible(Visible: boolean)
            Library.ShowKeybindFrame = Visible == true
            Card:SetVisible(Library.ShowKeybindFrame)
            if Visible then
                Menu:Refresh()
            end
        end

        function Menu:Refresh()
            local Rows = {}
            for _, Picker in Library.KeyPickers do
                if Picker.Destroyed or Picker.NoUI or Picker.MenuVisible == false then continue end
                if Picker.Parent and Picker.Parent.Disabled then continue end

                local Active = Picker:GetState()
                table.insert(Rows, {
                    Icon = Picker.Icon or "zap",
                    Text = Picker.Text or tostring(Picker.Idx),
                    RightText = Picker.DisplayValue or "None",
                    Active = Active,
                    OnClick = function()
                        if Picker.DoClick then
                            Picker:DoClick()
                        end
                    end,
                })
            end
            Card:SetRows(Rows)
        end

        function Menu:Destroy()
            Card:Destroy()
            Library.KeybindFrame = nil
            Library.KeybindContainer = nil
            Library.KeybindMenu = nil
        end

        Library.KeybindFrame = Card.Frame
        Library.KeybindContainer = Card.DataList
        Library.KeybindMenu = Menu
        Menu:Refresh()
        return Menu
    end

    return KeybindList
end

__MODULES["features/PlutoLoading"] = function()
    --[[
        features/PlutoLoading
        Redesigned Top-Slide Frosted Loading Card (Library:CreateLoading):
          - Floating frosted glass hero pill sliding smoothly from top-center
          - Native UIBlur strictly on the card backdrop (Logo / Icon stays razor-sharp)
          - Animated orbital spinning accent ring around the Logo emblem
          - Live step label + percentage readout (0% -> 100%) + gradient progress bar
          - Dual-layer depth shadow + top specular bevel + clean slide-out reveal
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Util = __require("core/Util")

    local New = Create.New
    local RunService = Services.RunService

    local PlutoLoading = {}

    function Library:CreateLoading(Config: {
        Style: ("Card" | "Pop" | "CenterPop" | "Doodle" | "Minimal")?,
        Title: string?,
        Subtitle: string?,
        Text: string?,
        Logo: string?,
        Icon: string?,
        Image: string?,
        IconSize: number?,
        Blur: boolean?,
        BlurStrength: string?,
        Duration: number?,
        Steps: { string }?,
        OnComplete: (() -> ())?,
    }?)
        Screen.Init()
        local Cfg = Config or {}

        local LogoSource = (if typeof(Cfg.Logo) == "string" and Cfg.Logo ~= "" then Cfg.Logo
            elseif typeof(Cfg.Image) == "string" and Cfg.Image ~= "" then Cfg.Image
            elseif typeof(Cfg.Icon) == "string" and Cfg.Icon ~= "" then Cfg.Icon
            else "orbit")

        local StyleKey = string.lower(tostring(Cfg.Style or "card"))
        local IsPopStyle = StyleKey == "pop" or StyleKey == "centerpop" or StyleKey == "center" or StyleKey == "doodle" or StyleKey == "minimal"

        --// VARIANT B: Mid-Screen Doodle Pop-In / Pop-Out Loading \\--
        if IsPopStyle then
            local IconSz = tonumber(Cfg.IconSize) or 78

            local Scrim = New("Frame", {
                Name = "PlutoPopLoading",
                BackgroundColor3 = Color3.fromRGB(6, 7, 10),
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 250,
                Parent = Library.Layers.Dialogs,
            })
            if Cfg.Blur == true then
                Create.Blur(Scrim, { Enabled = true, Strength = Cfg.BlurStrength or "Medium", Transparency = 0 })
            end

            local Center = New("Frame", {
                Name = "DoodleCenter",
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(220, IconSz + 52),
                ZIndex = 251,
                Parent = Scrim,
            })
            local PopScale = New("UIScale", { Scale = 0.01, Parent = Center })

            -- Floating unboxed icon with playful doodle pop & wobble
            local IconHolder = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundTransparency = 1,
                Position = UDim2.new(0.5, 0, 0, 0),
                Size = UDim2.fromOffset(IconSz, IconSz),
                Rotation = -14,
                ZIndex = 252,
                Parent = Center,
            })
            local IconScale = New("UIScale", { Scale = 1, Parent = IconHolder })

            Icons.Create(LogoSource, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(1, 1),
                ScaleType = Enum.ScaleType.Fit,
                ImageColor3 = if Icons.IsImage(LogoSource) then Color3.new(1, 1, 1) else "AccentColor",
                ZIndex = 253,
                Parent = IconHolder,
            })

            -- Subtle loading label underneath
            local BaseText = tostring(Cfg.Text or Cfg.Subtitle or "Loading")
            local StatusLbl = New("TextLabel", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, IconSz + 10),
                Size = UDim2.new(1, 0, 0, 20),
                Text = BaseText .. "...",
                FontFace = "FontSemi",
                TextColor3 = "FontColor",
                TextTransparency = 0.1,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Center,
                ZIndex = 253,
                Parent = Center,
            })

            -- Slim glowing accent underline bar underneath "Loading..."
            local MiniTrack = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, IconSz + 36),
                BackgroundColor3 = "PanelColor",
                BackgroundTransparency = 0.3,
                Size = UDim2.fromOffset(96, 4),
                ClipsDescendants = true,
                ZIndex = 252,
                Parent = Center,
            })
            Create.Corner(MiniTrack, "full")
            local MiniFill = New("Frame", {
                BackgroundColor3 = "AccentColor",
                Size = UDim2.fromScale(0, 1),
                ZIndex = 253,
                Parent = MiniTrack,
            })
            Create.Corner(MiniFill, "full")

            -- Bouncy doodle idle wobble + breathing loop
            local StartT = os.clock()
            local WobbleConn = RunService.RenderStepped:Connect(function()
                local Elapsed = os.clock() - StartT
                if Elapsed > 0.32 then
                    IconHolder.Rotation = math.sin(Elapsed * 4.8) * 6.5
                    IconScale.Scale = 1 + math.sin(Elapsed * 6.4) * 0.055
                end
            end)

            local Handle = { Frame = Scrim, Destroyed = false }
            function Handle:Destroy()
                if Handle.Destroyed then return end
                Handle.Destroyed = true
                if WobbleConn then WobbleConn:Disconnect() end
                if Scrim and Scrim.Parent then Scrim:Destroy() end
            end

            -- Juicy doodle pop-in!
            Animator.Tween(Scrim, { BackgroundTransparency = if Cfg.Blur == true then 0.55 else 0.72 }, "Fast")
            Animator.Tween(PopScale, { Scale = Library.DPIScale }, "Spring")
            Animator.Tween(IconHolder, { Rotation = 0 }, "Spring")

            local Duration = math.max(0.5, tonumber(Cfg.Duration) or 1.8)
            local Steps = if typeof(Cfg.Steps) == "table" and #Cfg.Steps > 0 then Cfg.Steps else nil

            task.spawn(function()
                if Steps then
                    local PerStep = Duration / #Steps
                    for i, StepText in Steps do
                        if Handle.Destroyed or Library.Unloaded then return end
                        StatusLbl.Text = tostring(StepText)
                        Animator.Tween(MiniFill, { Size = UDim2.fromScale(i / #Steps, 1) }, "Bounce")
                        task.wait(PerStep)
                    end
                else
                    local Ticks = math.max(4, math.floor(Duration / 0.28))
                    local PerTick = Duration / Ticks
                    for i = 1, Ticks do
                        if Handle.Destroyed or Library.Unloaded then return end
                        local Dots = string.rep(".", ((i - 1) % 3) + 1)
                        StatusLbl.Text = BaseText .. Dots
                        Animator.Tween(MiniFill, { Size = UDim2.fromScale(i / Ticks, 1) }, "Normal")
                        task.wait(PerTick)
                    end
                end

                if Handle.Destroyed or Library.Unloaded then return end
                if WobbleConn then WobbleConn:Disconnect(); WobbleConn = nil end

                -- Playful pop-out anticipation -> shrink away
                local Bump = Animator.Tween(PopScale, { Scale = Library.DPIScale * 1.14 }, "Fast")
                Animator.Tween(IconHolder, { Rotation = 10 }, "Fast")
                if Bump then Bump.Completed:Wait() end

                if Handle.Destroyed or Library.Unloaded then return end
                Animator.Tween(Scrim, { BackgroundTransparency = 1 }, "Fast")
                Animator.Tween(StatusLbl, { TextTransparency = 1 }, "Fast")
                local Out = Animator.Tween(PopScale, { Scale = 0.01 }, "Fast")
                Animator.Tween(IconHolder, { Rotation = -16 }, "Fast")
                if Out then Out.Completed:Wait() end

                Handle:Destroy()
                if Cfg.OnComplete then
                    Util.SafeCall(Cfg.OnComplete)
                end
            end)

            return Handle
        end

        --// VARIANT A (Default): Top-Slide Frosted Card \\--
        local Wrapper = New("Frame", {
            Name = "PlutoLoadingWrapper",
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 0, -124),
            Size = UDim2.fromOffset(368, 96),
            ZIndex = 250,
            Parent = Library.Layers.Dialogs,
        })
        Screen.AddScale(Wrapper)

        -- Backdrop glass layer (UIBlur lives strictly here so foreground Logo & text stay crystal sharp)
        local Backdrop = New("Frame", {
            Name = "GlassBackdrop",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = if Cfg.Blur ~= false then 0.24 else 0.04,
            Size = UDim2.fromScale(1, 1),
            ClipsDescendants = true,
            ZIndex = 251,
            Parent = Wrapper,
        })
        Create.Corner(Backdrop, 14)
        Create.Stroke(Backdrop, "OutlineColor", 0.14, 1)
        Primitives.Shadow(if Primitives.HasNativeUIShadow then Backdrop else Wrapper, 42, 0.38)
        Primitives.Bevel(Backdrop, 0.86)
        if Cfg.Blur ~= false then
            Create.Blur(Backdrop, {
                Enabled = true,
                Strength = Cfg.BlurStrength or "High",
                Transparency = 0,
            })
        end

        -- Subtle top accent glow bar
        local TopGlow = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 0),
            Size = UDim2.new(0.38, 0, 0, 2),
            BackgroundColor3 = "AccentColor",
            ZIndex = 254,
            Parent = Backdrop,
        })
        Create.Corner(TopGlow, "full")

        -- Unblurred Foreground Content
        local Content = New("Frame", {
            Name = "Content",
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 255,
            Parent = Wrapper,
        })
        Create.Padding(Content, 14, 18, 14, 16)

        local TopRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 44),
            ZIndex = 256,
            Parent = Content,
        })
        Create.List(TopRow, Enum.FillDirection.Horizontal, 13, { VerticalAlignment = Enum.VerticalAlignment.Center })

        -- Emblem with animated spinning orbital accent ring (transparent box when custom logo/image is set)
        local IsCustomLogo = Icons.IsImage(LogoSource) or (typeof(Cfg.Logo) == "string" and Cfg.Logo ~= "") or (typeof(Cfg.Image) == "string" and Cfg.Image ~= "")
        local EmblemWrap = New("Frame", {
            BackgroundColor3 = "AccentDim",
            BackgroundTransparency = if IsCustomLogo then 1 else 0,
            Size = UDim2.fromOffset(44, 44),
            ZIndex = 257,
            Parent = TopRow,
        })
        Create.Corner(EmblemWrap, 11)
        local RingStroke = New("UIStroke", {
            Color = "AccentColor",
            Transparency = if IsCustomLogo then 1 else 0.18,
            Thickness = 1.6,
            Parent = EmblemWrap,
        })
        local RingGrad = New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.45, 0.78),
                NumberSequenceKeypoint.new(1, 0.95),
            }),
            Parent = RingStroke,
        })

        Icons.Create(LogoSource, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(if IsCustomLogo then 38 else 24, if IsCustomLogo then 38 else 24),
            ScaleType = Enum.ScaleType.Fit,
            ImageColor3 = if Icons.IsImage(LogoSource) then Color3.new(1, 1, 1) else "AccentColor",
            ZIndex = 258,
            Parent = EmblemWrap,
        })

        local TextCol = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 1,
            ZIndex = 257,
            Parent = TopRow,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TextCol })
        Create.List(TextCol, Enum.FillDirection.Vertical, 2)

        local TitleRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 257,
            Parent = TextCol,
        })
        New("TextLabel", {
            Size = UDim2.new(1, -48, 1, 0),
            Text = Cfg.Title or "Pluto",
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 258,
            Parent = TitleRow,
        })
        local PctLbl = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.new(0, 48, 1, 0),
            Text = "0%",
            FontFace = "FontBold",
            TextColor3 = "AccentColor",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 258,
            Parent = TitleRow,
        })

        local SubLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromScale(1, 0),
            Text = Cfg.Subtitle or "Initializing Pluto Library...",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = 258,
            Parent = TextCol,
        })

        -- Gradient Progress Bar
        local Track = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            BackgroundColor3 = "MainColor",
            Size = UDim2.new(1, 0, 0, 5),
            ClipsDescendants = true,
            ZIndex = 257,
            Parent = Content,
        })
        Create.Corner(Track, "full")

        local Fill = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromScale(0, 1),
            ZIndex = 258,
            Parent = Track,
        })
        Create.Corner(Fill, "full")
        local Acc: Color3 = Theme.Get("AccentColor")
        New("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Acc:Lerp(Color3.new(0, 0, 0), 0.34)),
                ColorSequenceKeypoint.new(1, Acc:Lerp(Color3.new(1, 1, 1), 0.18)),
            }),
            Parent = Fill,
        })

        local SpinConn = RunService.RenderStepped:Connect(function(Dt)
            RingGrad.Rotation = (RingGrad.Rotation + Dt * 240) % 360
        end)

        local Handle = { Frame = Wrapper, Destroyed = false }
        function Handle:Destroy()
            if Handle.Destroyed then return end
            Handle.Destroyed = true
            if SpinConn then SpinConn:Disconnect() end
            if Wrapper and Wrapper.Parent then Wrapper:Destroy() end
        end

        -- Smooth Spring slide-in from top
        Animator.Tween(Wrapper, { Position = UDim2.new(0.5, 0, 0, 26) }, "Spring")

        local Duration = math.max(0.4, tonumber(Cfg.Duration) or 1.6)
        local Steps = if typeof(Cfg.Steps) == "table" and #Cfg.Steps > 0 then Cfg.Steps else { Cfg.Subtitle or "Loading...", "Ready!" }

        task.spawn(function()
            local PerStep = Duration / #Steps
            for i, StepText in Steps do
                if Handle.Destroyed or Library.Unloaded then return end
                local Ratio = i / #Steps
                SubLbl.Text = tostring(StepText)
                PctLbl.Text = tostring(math.floor(Ratio * 100 + 0.5)) .. "%"
                Animator.Tween(Fill, { Size = UDim2.fromScale(Ratio, 1) }, "Normal")
                task.wait(PerStep)
            end
            if Handle.Destroyed or Library.Unloaded then return end
            task.wait(0.12)
            local OutTween = Animator.Tween(Wrapper, { Position = UDim2.new(0.5, 0, 0, -124) }, "Fast")
            if OutTween then OutTween.Completed:Wait() end
            Handle:Destroy()
            if Cfg.OnComplete then
                Util.SafeCall(Cfg.OnComplete)
            end
        end)

        return Handle
    end

    return PlutoLoading
end

__MODULES["features/DraggableLabel"] = function()
    --[[
        features/DraggableLabel
        Compact Multi-Stat Frosted Draggable HUD Card (Library:AddDraggableLabel):
          - Compact HUD proportions (218px PC / 188px Mobile) with deterministic height
            (zero AutomaticSize + Shadow feedback explosion!)
          - Header collapse chevron (:SetCollapsed / :ToggleCollapsed)
          - Lock toggle (:SetLocked) that blocks dragging & resizing
          - Right / Left / Bottom edge + Bottom-Right corner resizing (double-tap grip to reset)
          - Crisp wrapping stat chips (AddItem / UpdateItem) + optional body text
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Drag = __require("window/Drag")
    local Maid = __require("core/Maid")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local DraggableLabel = {}

    function Library:AddDraggableLabel(First: any, Second: any?)
        Screen.Init()
        local Idx: string
        local Cfg: { [string]: any }
        if typeof(First) == "table" then
            Cfg = First
            Idx = tostring(First.Title or "HUD")
        elseif typeof(Second) == "table" then
            Idx = tostring(First or "HUD")
            Cfg = Second
        else
            Idx = tostring(First or "HUD")
            Cfg = { Title = Idx, Icon = Second }
        end
        local Cleanup = Maid.new()

        local OkInset, TL = pcall(Services.GuiService.GetGuiInset, Services.GuiService)
        local TopY = if OkInset and typeof(TL) == "Vector2" then math.max(10, TL.Y + 6) else (if Library.IsMobile then 42 else 12)

        local DefaultW = if Library.IsMobile then 166 else 196
        local HeaderH = 22
        local PadX = 8
        local PadY = 5

        -- Small compact rectangle in the top-left corner
        local Root = New("Frame", {
            Name = "PlutoHUD_" .. tostring(Idx),
            BackgroundTransparency = 1,
            Position = Cfg.Position or UDim2.fromOffset(14, TopY),
            Size = Cfg.Size or UDim2.fromOffset(DefaultW, HeaderH + 26),
            Visible = Cfg.Visible ~= false,
            ZIndex = 14,
            Parent = Library.Layers.Floats,
        })
        Screen.AddScale(Root)

        local Card = New("Frame", {
            Name = "Card",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = "PanelTransparency",
            Size = UDim2.fromScale(1, 1),
            ClipsDescendants = true,
            ZIndex = 15,
            Parent = Root,
        })
        Create.Corner(Card, 8)
        Primitives.Shadow(if Primitives.HasNativeUIShadow then Card else Root, 22, 0.44)
        Primitives.Bevel(Card, 0.88)
        Theme.RegisterUIBlur(Card)

        -- Header Bar (always visible, fixed height, drag handle)
        local Header = New("TextButton", {
            Name = "Header",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, HeaderH),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 17,
            Parent = Card,
        })
        Create.Padding(Header, 0, 8, 0, PadX)
        Create.List(Header, Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center })

        local HeaderIcon = Icons.Create(Cfg.Icon, {
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "AccentColor",
            Visible = Cfg.Icon ~= nil and Cfg.Icon ~= "",
            LayoutOrder = 0,
            ZIndex = 18,
            Parent = Header,
        })

        local TitleLbl = New("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            Text = Cfg.Title or tostring(Idx),
            FontFace = "FontBold",
            TextColor3 = "FontColor",
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = 18,
            Parent = Header,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = TitleLbl })

        local BadgeWrap = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "AccentDim",
            Size = UDim2.fromOffset(0, 16),
            Visible = typeof(Cfg.Badge) == "string" and Cfg.Badge ~= "",
            LayoutOrder = 2,
            ZIndex = 18,
            Parent = Header,
        })
        Create.Corner(BadgeWrap, 5)
        Create.Padding(BadgeWrap, 0, 5, 0, 5)
        Create.List(BadgeWrap, Enum.FillDirection.Horizontal, 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
        local BadgeLbl = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = Cfg.Badge or "",
            FontFace = "FontBold",
            TextColor3 = "AccentColor",
            TextSize = 9,
            TextWrapped = false,
            ZIndex = 19,
            Parent = BadgeWrap,
        })

        local LockIcon = Icons.Create("lock", {
            Size = UDim2.fromOffset(11, 11),
            ImageColor3 = "MutedColor",
            Visible = Cfg.Locked == true,
            LayoutOrder = 3,
            ZIndex = 18,
            Parent = Header,
        })

        local CollapseBtn = Primitives.IconButton({
            Icon = "chevron-down",
            Size = 18,
            IconSize = 11,
            Filled = false,
            LayoutOrder = 4,
            ZIndex = 18,
            Parent = Header,
        })
        Cleanup:Give(CollapseBtn)

        -- Collapsible Body
        local Body = New("Frame", {
            Name = "Body",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, HeaderH),
            Size = UDim2.new(1, 0, 1, -HeaderH),
            ClipsDescendants = true,
            ZIndex = 16,
            Parent = Card,
        })
        Create.Padding(Body, 1, PadX, PadY, PadX)
        local BodyList = Create.List(Body, Enum.FillDirection.Vertical, 4)

        -- Optional compact single-line subtitle so card stays a clean horizontal rectangle
        local TextLbl = New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 14),
            Text = Cfg.Text or "",
            FontFace = "FontRegular",
            TextColor3 = "MutedColor",
            TextSize = 10,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextWrapped = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = typeof(Cfg.Text) == "string" and Cfg.Text ~= "",
            LayoutOrder = 0,
            ZIndex = 17,
            Parent = Body,
        })

        -- Wrapping Stat Chips
        local ChipsWrap = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            LayoutOrder = 1,
            ZIndex = 17,
            Parent = Body,
        })
        Create.List(ChipsWrap, Enum.FillDirection.Horizontal, 5, { Wraps = true })

        local Locked = Cfg.Locked == true
        local Collapsed = Cfg.Collapsed == true
        local Resizable = Cfg.Resizable ~= false
        local CustomHeight: number? = if Cfg.Size and Cfg.Size.Y.Offset > 0 then Cfg.Size.Y.Offset else nil
        local ItemMap: { [string]: TextLabel } = {}

        local function SyncHeight()
            Body.Visible = not Collapsed
            if Collapsed then
                Root.Size = UDim2.fromOffset(Root.Size.X.Offset, HeaderH)
                return
            end
            if CustomHeight then
                Root.Size = UDim2.fromOffset(Root.Size.X.Offset, math.max(HeaderH + 28, CustomHeight))
                return
            end
            local Scale = math.max(0.25, Library.DPIScale)
            local ContentH = BodyList.AbsoluteContentSize.Y / Scale
            local TargetH = HeaderH + math.ceil(ContentH) + PadY + 2
            Root.Size = UDim2.fromOffset(Root.Size.X.Offset, math.max(HeaderH + 22, TargetH))
        end

        Cleanup:Give(BodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if not CustomHeight and not Collapsed then
                SyncHeight()
            end
        end))

        -- Lock-aware smooth dragging (PC + Touch)
        local Dragging = false
        local ActiveInput: InputObject? = nil
        local StartMouse = Vector2.zero
        local StartPos = UDim2.new()

        Cleanup:Give(Header.InputBegan:Connect(function(I: InputObject)
            if Locked or not Input.IsClick(I) then return end
            Dragging = true
            ActiveInput = I
            StartMouse = Vector2.new(I.Position.X, I.Position.Y)
            StartPos = Root.Position
        end))
        Cleanup:Give(UserInputService.InputChanged:Connect(function(I: InputObject)
            if not Dragging or Locked or not Input.IsMove(I) then return end
            local Delta = Vector2.new(I.Position.X, I.Position.Y) - StartMouse
            Root.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + Delta.X, StartPos.Y.Scale, StartPos.Y.Offset + Delta.Y)
        end))
        Cleanup:Give(UserInputService.InputEnded:Connect(function(I: InputObject)
            if Dragging and (I == ActiveInput or I.UserInputType == Enum.UserInputType.MouseButton1 or I.UserInputType == Enum.UserInputType.Touch) then
                Dragging = false
                ActiveInput = nil
            end
        end))

        -- Compact Edge & Corner Resize Handles (Right, Left, Bottom, BottomRight)
        local EdgeHandles: { TextButton } = {}
        local function AddEdge(Name: string, Mode: any, Anchor: Vector2, Pos: UDim2, Size: UDim2, BarSize: UDim2?)
            local Btn = New("TextButton", {
                Name = Name,
                AnchorPoint = Anchor,
                Position = Pos,
                Size = Size,
                BackgroundTransparency = 1,
                Text = "",
                Visible = Resizable and not Locked,
                ZIndex = 22,
                Parent = Root,
            })
            local Bar: Frame? = nil
            if BarSize then
                Bar = New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = BarSize,
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 1,
                    ZIndex = 23,
                    Parent = Btn,
                })
                Create.Corner(Bar :: Frame, "full")
            end

            local IsHover, IsDrag = false, false
            local function PaintBar()
                if Bar then
                    Animator.Tween(Bar, { BackgroundTransparency = if IsDrag then 0.1 elseif IsHover then 0.4 else 1 }, "Fast")
                end
            end
            Btn.MouseEnter:Connect(function() IsHover = true; PaintBar() end)
            Btn.MouseLeave:Connect(function() IsHover = false; PaintBar() end)

            -- Custom min size clamp for compact HUD card (150x56)
            local SavedMin = Library.MinSize
            Drag.MakeResizable(Root, Btn, function()
                if Mode == "Bottom" or Mode == "BottomRight" then
                    CustomHeight = math.max(HeaderH + 26, Root.Size.Y.Offset)
                end
                if Root.Size.X.Offset < 150 then
                    Root.Size = UDim2.fromOffset(150, Root.Size.Y.Offset)
                end
                if not CustomHeight and not Collapsed then
                    task.defer(SyncHeight)
                end
            end, Mode, function(Active)
                IsDrag = Active
                PaintBar()
                if Active then
                    SavedMin = Library.MinSize
                    Library.MinSize = Vector2.new(150, HeaderH + 26)
                else
                    Library.MinSize = SavedMin
                end
            end)

            table.insert(EdgeHandles, Btn)
            return Btn
        end

        AddEdge("HudRight", "Right", Vector2.new(1, 0), UDim2.new(1, 3, 0, 8), UDim2.new(0, 8, 1, -16), UDim2.new(0, 2, 0.5, 0))
        AddEdge("HudLeft", "Left", Vector2.new(0, 0), UDim2.new(0, -3, 0, 8), UDim2.new(0, 8, 1, -16), UDim2.new(0, 2, 0.5, 0))
        local BotEdge = AddEdge("HudBottom", "Bottom", Vector2.new(0, 1), UDim2.new(0, 8, 1, 3), UDim2.new(1, -16, 0, 8), UDim2.new(0.5, 0, 0, 2))
        AddEdge("HudCorner", "BottomRight", Vector2.new(1, 1), UDim2.new(1, 3, 1, 3), UDim2.fromOffset(14, 14), nil)

        -- Double-tap bottom edge to reset auto-height
        local LastBotTap = 0
        Cleanup:Give(BotEdge.MouseButton1Click:Connect(function()
            local Now = os.clock()
            if Now - LastBotTap < 0.35 then
                CustomHeight = nil
                SyncHeight()
            end
            LastBotTap = Now
        end))

        local Handle = {
            Frame = Root,
            Locked = Locked,
            Collapsed = Collapsed,
            Maid = Cleanup,
        }

        local ItemChips: { [string]: Frame } = {}

        -- Compact Stat Chip (20px tall)
        function Handle:AddItem(Item: { Key: string, Value: string, Icon: string? })
            local Key = tostring(Item.Key)
            if ItemChips[Key] then
                Handle:UpdateItem(Key, tostring(Item.Value or ""))
                return ItemMap[Key]
            end
            local Chip = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = "ControlTransparency",
                Size = UDim2.fromOffset(0, 20),
                ZIndex = 18,
                Parent = ChipsWrap,
            })
            Create.Corner(Chip, 5)
            Create.Padding(Chip, 0, 6, 0, 6)
            Create.List(Chip, Enum.FillDirection.Horizontal, 4, { VerticalAlignment = Enum.VerticalAlignment.Center })

            if Item.Icon then
                Icons.Create(Item.Icon, {
                    Size = UDim2.fromOffset(11, 11),
                    ImageColor3 = "AccentColor",
                    LayoutOrder = 0,
                    ZIndex = 19,
                    Parent = Chip,
                })
            end

            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.XY,
                Size = UDim2.fromOffset(0, 0),
                Text = Key .. ":",
                FontFace = "FontRegular",
                TextColor3 = "MutedColor",
                TextSize = 10,
                TextWrapped = false,
                LayoutOrder = 1,
                ZIndex = 19,
                Parent = Chip,
            })

            local ValLbl = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.XY,
                Size = UDim2.fromOffset(0, 0),
                Text = tostring(Item.Value or ""),
                FontFace = "FontBold",
                TextColor3 = "FontColor",
                TextSize = 10,
                TextWrapped = false,
                LayoutOrder = 2,
                ZIndex = 19,
                Parent = Chip,
            })
            ItemMap[Key] = ValLbl
            ItemChips[Key] = Chip
            task.defer(SyncHeight)
            return ValLbl
        end

        function Handle:UpdateItem(Key: string, Value: any)
            local K = tostring(Key)
            local Lbl = ItemMap[K]
            if Lbl then
                Lbl.Text = tostring(Value)
            else
                Handle:AddItem({ Key = K, Value = tostring(Value) })
            end
        end

        function Handle:RemoveItem(Key: string)
            local K = tostring(Key)
            if ItemChips[K] then
                ItemChips[K]:Destroy()
                ItemChips[K] = nil
            end
            ItemMap[K] = nil
            task.defer(SyncHeight)
        end

        function Handle:ClearItems()
            for _, Chip in ItemChips do
                Chip:Destroy()
            end
            table.clear(ItemChips)
            table.clear(ItemMap)
            task.defer(SyncHeight)
        end

        function Handle:SetItems(Items: { { Key: string, Value: any, Icon: string? } })
            Handle:ClearItems()
            for _, Item in (Items or {}) do
                Handle:AddItem(Item)
            end
        end

        function Handle:SetText(Text: any)
            local Str = if Text ~= nil then tostring(Text) else ""
            TextLbl.Text = Str
            TextLbl.Visible = Str ~= ""
            task.defer(SyncHeight)
        end

        -- Flexible SetValue:
        --   HUD:SetValue("FPS", "144")                  -> updates stat chip
        --   HUD:SetValue({ FPS = "144", Ping = "18ms" }) -> batch-updates chips
        --   HUD:SetValue("Status: Farming")              -> sets body text
        function Handle:SetValue(FirstArg: any, SecondArg: any?)
            if SecondArg ~= nil then
                Handle:UpdateItem(tostring(FirstArg), SecondArg)
            elseif typeof(FirstArg) == "table" then
                for K, V in FirstArg do
                    Handle:UpdateItem(tostring(K), V)
                end
            else
                Handle:SetText(FirstArg)
            end
        end

        function Handle:SetTitle(Title: string)
            TitleLbl.Text = tostring(Title)
        end

        function Handle:SetBadge(Text: string?)
            local Str = if Text ~= nil then tostring(Text) else ""
            BadgeLbl.Text = Str
            BadgeWrap.Visible = Str ~= ""
        end

        function Handle:SetIcon(IconName: any)
            Icons.Apply(HeaderIcon, IconName)
            HeaderIcon.Visible = IconName ~= nil and IconName ~= ""
        end

        function Handle:SetCollapsed(State: boolean)
            Collapsed = State == true
            Handle.Collapsed = Collapsed
            Animator.Tween(CollapseBtn.Icon, { Rotation = if Collapsed then -90 else 0 }, "Bounce")
            SyncHeight()
        end

        function Handle:ToggleCollapsed()
            Handle:SetCollapsed(not Collapsed)
        end

        function Handle:SetVisible(V: boolean)
            Root.Visible = V == true
            if V then task.defer(SyncHeight) end
        end

        function Handle:SetLocked(V: boolean)
            Locked = V == true
            Handle.Locked = Locked
            LockIcon.Visible = Locked
            if Locked then Dragging = false end
            for _, B in EdgeHandles do
                B.Visible = Resizable and not Locked
            end
        end

        function Handle:SetSize(NewSize: UDim2)
            CustomHeight = if NewSize.Y.Offset > 0 then NewSize.Y.Offset else nil
            Root.Size = NewSize
            SyncHeight()
        end

        function Handle:ResetSize()
            CustomHeight = nil
            Root.Size = UDim2.fromOffset(DefaultW, HeaderH + 36)
            SyncHeight()
        end

        function Handle:SetResizable(V: boolean)
            Resizable = V == true
            for _, B in EdgeHandles do
                B.Visible = Resizable and not Locked
            end
        end

        function Handle:Destroy()
            Cleanup:Clean()
            local i = table.find(Library.DraggableElements, Root)
            if i then table.remove(Library.DraggableElements, i) end
            Root:Destroy()
        end

        CollapseBtn.Button.Activated:Connect(function()
            Handle:ToggleCollapsed()
        end)

        for _, Item in (Cfg.Items or {}) do
            Handle:AddItem(Item)
        end

        if Collapsed then CollapseBtn.Icon.Rotation = -90 end
        task.defer(SyncHeight)
        task.delay(0.06, SyncHeight)

        table.insert(Library.DraggableElements, Root)
        return Handle
    end

    return DraggableLabel
end

__MODULES["features/Floats"] = function()
    --[[
        features/Floats
        Floating draggable liquid-glass widgets modeled on the mini floating cards
        in the visual reference:
          - Library:AddDraggableLabel
          - Library:AddDraggableButton
          - Library:AddDraggableImageButton
          - Library:AddDraggableMenu
          - Library:SetWatermark / Library:SetWatermarkVisibility (compat shims)
    ]]

    local Library = __require("core/Context")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local Maid = __require("core/Maid")
    local Drag = __require("window/Drag")

    local New = Create.New

    local Floats = {}

    -- NOTE: Library:AddDraggableLabel is implemented in features/DraggableLabel.lua

    function Library:AddDraggableButton(...: any)
        Screen.Init()
        local First = select(1, ...)
        local Text, Callback, ExcludeScaling, ExcludeDragging
        if typeof(First) == "table" then
            Text = First.Text or "Button"
            Callback = First.Callback or First.Func
            ExcludeScaling = First.ExcludeScaling == true
            ExcludeDragging = First.ExcludeDragging == true
        else
            Text = tostring(First or "Button")
            Callback = select(2, ...)
            ExcludeScaling = select(3, ...) == true
            ExcludeDragging = select(4, ...) == true
        end

        local Cleanup = Maid.new()

        local Btn = New("TextButton", {
            Name = "DraggableButton",
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.1,
            Size = UDim2.fromOffset(0, 0),
            Text = "",
            ZIndex = 3,
            Parent = Library.Layers.Floats,
        })
        Create.Corner(Btn, Primitives.Radius.Card)
        Primitives.Rim(Btn)
        Create.Padding(Btn, 9, 16, 9, 16)
        local Scale = if not ExcludeScaling then Screen.AddScale(Btn) else nil

        local Label = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Text = Text,
            FontFace = "FontSemi",
            TextSize = 13,
            ZIndex = 4,
            Parent = Btn,
        })

        local Obj = { Button = Btn, Destroyed = false, Maid = Cleanup }

        local PressPos: Vector2? = nil
        Cleanup:Connect(Btn.InputBegan, function(InputObj: InputObject)
            if Input.IsClick(InputObj) then
                PressPos = Btn.AbsolutePosition
                Animator.Press(Btn, true, 0.94)
            end
        end)
        Cleanup:Connect(Btn.InputEnded, function(InputObj: InputObject)
            if Input.IsClick(InputObj) then
                Animator.Press(Btn, false)
            end
        end)
        Cleanup:Connect(Btn.Activated, function()
            if PressPos and (Btn.AbsolutePosition - PressPos).Magnitude > 10 then
                return
            end
            Util.SafeCall(Callback, Obj)
        end)

        if not ExcludeDragging then
            Drag.MakeDraggable(Btn, Btn, true)
        end
        table.insert(Library.DraggableElements, Btn)
        Drag.PlaceNonOverlapping(Btn)

        function Obj:SetText(NewText: string)
            Label.Text = tostring(NewText)
        end

        function Obj:SetVisible(Visible: boolean)
            Btn.Visible = Visible == true
        end

        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            if Scale then Screen.RemoveScale(Scale) end
            local Idx = table.find(Library.DraggableElements, Btn)
            if Idx then table.remove(Library.DraggableElements, Idx) end
            Btn:Destroy()
        end

        return Obj
    end

    function Library:AddDraggableImageButton(...: any)
        Screen.Init()
        local First = select(1, ...)
        local Icon, IconSize, Callback, ExcludeScaling, ExcludeDragging
        if typeof(First) == "table" then
            Icon = First.Icon
            IconSize = First.IconSize or 22
            Callback = First.Callback or First.Func
            ExcludeScaling = First.ExcludeScaling == true
            ExcludeDragging = First.ExcludeDragging == true
        else
            Icon = First
            IconSize = select(2, ...) or 22
            Callback = select(3, ...)
            ExcludeScaling = select(4, ...) == true
            ExcludeDragging = select(5, ...) == true
        end

        local Cleanup = Maid.new()

        local Btn = New("TextButton", {
            Name = "DraggableImageButton",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.1,
            Size = UDim2.fromOffset(IconSize + 16, IconSize + 16),
            Text = "",
            ZIndex = 3,
            Parent = Library.Layers.Floats,
        })
        Create.Corner(Btn, Primitives.Radius.Card)
        Primitives.Rim(Btn)
        local Scale = if not ExcludeScaling then Screen.AddScale(Btn) else nil

        local Img = Icons.Create(Icon, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(IconSize, IconSize),
            ZIndex = 4,
            Parent = Btn,
        })

        local Obj = { Button = Btn, Destroyed = false, Maid = Cleanup }

        local PressPos: Vector2? = nil
        Cleanup:Connect(Btn.InputBegan, function(InputObj: InputObject)
            if Input.IsClick(InputObj) then
                PressPos = Btn.AbsolutePosition
                Animator.Press(Btn, true, 0.92)
            end
        end)
        Cleanup:Connect(Btn.InputEnded, function(InputObj: InputObject)
            if Input.IsClick(InputObj) then
                Animator.Press(Btn, false)
            end
        end)
        Cleanup:Connect(Btn.Activated, function()
            if PressPos and (Btn.AbsolutePosition - PressPos).Magnitude > 10 then
                return
            end
            Util.SafeCall(Callback, Obj)
        end)

        if not ExcludeDragging then
            Drag.MakeDraggable(Btn, Btn, true)
        end
        table.insert(Library.DraggableElements, Btn)
        Drag.PlaceNonOverlapping(Btn)

        function Obj:SetIcon(NewIcon: any) Icons.Apply(Img, NewIcon) end
        function Obj:SetIconSize(Size: number)
            Img.Size = UDim2.fromOffset(Size, Size)
            Btn.Size = UDim2.fromOffset(Size + 16, Size + 16)
        end
        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Cleanup:Clean()
            if Scale then Screen.RemoveScale(Scale) end
            local Idx = table.find(Library.DraggableElements, Btn)
            if Idx then table.remove(Library.DraggableElements, Idx) end
            Btn:Destroy()
        end

        return Obj
    end

    function Library:AddDraggableMenu(Name: string)
        Screen.Init()
        local Card = Primitives.Glass({
            Name = "DraggableMenu_" .. tostring(Name),
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.1,
            Size = UDim2.fromOffset(0, 0),
            ZIndex = 3,
            Parent = Library.Layers.Floats,
        }, Primitives.Radius.Card)
        Screen.AddScale(Card)
        Create.List(Card, Enum.FillDirection.Vertical, 0)

        local TitleLabel = New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 32),
            Text = Name,
            FontFace = "FontBold",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
            Parent = Card,
        })
        local TitlePadding = Create.Padding(TitleLabel, 0, 12, 0, 12)

        local Divider = New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.6,
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 4,
            Parent = Card,
        })

        local Body = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 0),
            ZIndex = 4,
            Parent = Card,
        })
        Create.Padding(Body, 8, 10, 10, 10)
        Create.List(Body, Enum.FillDirection.Vertical, 6)

        Drag.MakeDraggable(Card, TitleLabel, true)
        table.insert(Library.DraggableElements, Card)
        Drag.PlaceNonOverlapping(Card)

        return Card, Body, TitleLabel, Divider, TitlePadding
    end

    -- Watermark compatibility shims
    local Watermark: any = nil
    function Library:SetWatermark(Text: string)
        if not Watermark or Watermark.Destroyed then
            Watermark = Library:AddDraggableLabel(Text)
        else
            Watermark:SetText(Text)
        end
    end

    function Library:SetWatermarkVisibility(Visible: boolean)
        if not Watermark or Watermark.Destroyed then
            Watermark = Library:AddDraggableLabel("")
        end
        Watermark:SetVisible(Visible == true)
    end

    return Floats
end

__MODULES["features/MobileToggle"] = function()
    --[[
        features/MobileToggle
        Liquid-glass floating toggle pill/orb designed for mobile (and optionally
        desktop). Features:
          - Frosted glass surface with top-lit rim, soft outer shadow & status dot
          - Tap to toggle the main window
          - Smooth drag anywhere + smart spring edge-snap to left/right viewport edge
          - Mini lock toggle (or long-press) to lock dragging in place
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Icons = __require("render/Icons")
    local Primitives = __require("render/Primitives")
    local Screen = __require("render/Screen")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Maid = __require("core/Maid")

    local New = Create.New
    local UserInputService = Services.UserInputService

    local MobileToggle = {}

    function MobileToggle.Create(Window: any, Options: { [string]: any }?)
        Screen.Init()
        local Opts = Options or {}
        local Cleanup = Maid.new()

        local Side = string.lower(tostring(Opts.Side or "left"))
        local Size = tonumber(Opts.Size) or 46
        local EdgeSnap = Opts.EdgeSnap ~= false
        local Locked = false

        local VP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
        local Margin = 14
        local InitX = if Side == "right" then (VP.X - Size - Margin) else Margin
        local InitY = math.floor(VP.Y * 0.35)

        local Wrapper = New("Frame", {
            Name = "FloatingToggle",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(InitX, InitY),
            Size = UDim2.fromOffset(Size, Size),
            Visible = Opts.Visible ~= false,
            ZIndex = 20,
            Parent = Library.Layers.Floats,
        })
        Primitives.Shadow(Wrapper, 24, 0.45)

        local Orb = New("TextButton", {
            Name = "Orb",
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.08,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            ZIndex = 21,
            Parent = Wrapper,
        })
        Create.Corner(Orb, "full")
        local Rim = Primitives.Rim(Orb, 0.58)
        Library._Rims[Rim] = nil -- the orb already has an accent ring
        Rim.Enabled = false
        Primitives.Sheen(Orb, 0.16)

        local AccentRing = Create.Stroke(Orb, "AccentColor", 0.35, 1.5)

        local OrbIconSource = Opts.Icon or "sparkles"
        local IsCustomImg = Icons.IsImage(OrbIconSource)

        local IconImg = Icons.Create(OrbIconSource, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(math.floor(Size * (if IsCustomImg then 0.72 else 0.56)), math.floor(Size * (if IsCustomImg then 0.72 else 0.56))),
            ScaleType = Enum.ScaleType.Fit,
            ImageColor3 = if IsCustomImg then Color3.new(1, 1, 1) else "AccentColor",
            ZIndex = 22,
            Parent = Orb,
        })

        -- Live open/closed status dot (top-right)
        local StatusDot = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -2, 0, 2),
            Size = UDim2.fromOffset(10, 10),
            BackgroundColor3 = Color3.fromRGB(74, 222, 128),
            ZIndex = 24,
            Parent = Wrapper,
        })
        Create.Corner(StatusDot, "full")
        Create.Stroke(StatusDot, "BackgroundColor", 0, 1.5)

        -- Mini lock badge (bottom-right)
        local LockBadge = New("TextButton", {
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, 2, 1, 2),
            Size = UDim2.fromOffset(18, 18),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.15,
            Text = "",
            ZIndex = 25,
            Parent = Wrapper,
        })
        Create.Corner(LockBadge, "full")
        Create.Stroke(LockBadge, "OutlineColor", 0.3, 1)
        local LockIcon = Icons.Create("unlock", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10),
            ImageTransparency = 0.25,
            ZIndex = 26,
            Parent = LockBadge,
        })

        local Handle = {
            Frame = Wrapper,
            Orb = Orb,
            Locked = false,
            Destroyed = false,
            Maid = Cleanup,
        }

        local function SyncVisuals()
            if Handle.Destroyed then
                return
            end
            local Open = Library.Toggled == true
            Animator.Tween(StatusDot, {
                BackgroundColor3 = if Open then Color3.fromRGB(74, 222, 128) else Color3.fromRGB(160, 160, 172),
            }, "Fast")
            AccentRing.Transparency = if Library.HoverOutline then (if Open then 0.35 else 0.75) else 1
            Animator.Tween(IconImg, {
                ImageColor3 = if IsCustomImg then Color3.new(1, 1, 1) elseif Open then Theme.Get("AccentColor") else Theme.Get("FontColor"),
                ImageTransparency = if Open then 0 else 0.25,
            }, "Fast")
            local _ = Rim
        end

        local function SetLocked(State: boolean)
            Locked = State == true
            Handle.Locked = Locked
            Icons.Apply(LockIcon, if Locked then "lock" else "unlock")
            Animator.Tween(LockBadge, {
                BackgroundColor3 = if Locked then Theme.Get("AccentColor") else Theme.Get("MainColor"),
            }, "Fast")
            Animator.Tween(LockIcon, {
                ImageColor3 = if Locked then Color3.fromRGB(14, 14, 16) else Theme.Get("FontColor"),
            }, "Fast")
        end

        Cleanup:Connect(LockBadge.Activated, function()
            SetLocked(not Locked)
        end)

        -- Drag + tap + edge snap
        local Dragging = false
        local Moved = false
        local StartMouse = Vector2.zero
        local StartPos = Vector2.zero
        local EndConn: RBXScriptConnection?

        local function SnapToEdge()
            if not EdgeSnap then
                return
            end
            local CurVP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
            local Pos = Wrapper.Position
            local CenterX = Pos.X.Offset + Size * 0.5
            local TargetX = if CenterX < CurVP.X * 0.5 then Margin else (CurVP.X - Size - Margin)
            local TargetY = math.clamp(Pos.Y.Offset, 44, math.max(44, CurVP.Y - Size - Margin))
            Animator.Tween(Wrapper, { Position = UDim2.fromOffset(math.floor(TargetX), math.floor(TargetY)) }, "Spring")
        end

        Cleanup:Connect(Orb.InputBegan, function(InputObj: InputObject)
            if not Input.IsClick(InputObj) then
                return
            end
            Dragging = true
            Moved = false
            StartMouse = Vector2.new(InputObj.Position.X, InputObj.Position.Y)
            StartPos = Vector2.new(Wrapper.Position.X.Offset, Wrapper.Position.Y.Offset)
            Animator.Press(Orb, true, 0.9)

            if EndConn then EndConn:Disconnect() end
            EndConn = InputObj.Changed:Connect(function()
                if InputObj.UserInputState == Enum.UserInputState.End then
                    Dragging = false
                    Animator.Press(Orb, false)
                    if EndConn then
                        EndConn:Disconnect()
                        EndConn = nil
                    end
                    if Moved then
                        SnapToEdge()
                    else
                        Window:Toggle()
                        SyncVisuals()
                    end
                end
            end)
        end)

        Cleanup:Connect(UserInputService.InputChanged, function(InputObj: InputObject)
            if not Dragging or Locked or not Input.IsMove(InputObj) then
                return
            end
            local Delta = Vector2.new(InputObj.Position.X, InputObj.Position.Y) - StartMouse
            if Delta.Magnitude > 6 then
                Moved = true
            end
            if Moved then
                local CurVP = if Services.Workspace.CurrentCamera then Services.Workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
                local NextX = math.clamp(StartPos.X + Delta.X, 4, math.max(4, CurVP.X - Size - 4))
                local NextY = math.clamp(StartPos.Y + Delta.Y, 4, math.max(4, CurVP.Y - Size - 4))
                Wrapper.Position = UDim2.fromOffset(math.floor(NextX), math.floor(NextY))
            end
        end)

        Cleanup:Give(Theme.OnUpdate(SyncVisuals))

        function Handle:Sync()
            SyncVisuals()
        end

        function Handle:SetVisible(Visible: boolean)
            Wrapper.Visible = Visible == true
        end

        function Handle:SetIcon(Icon: any)
            Icons.Apply(IconImg, Icon)
        end

        function Handle:SetLocked(State: boolean)
            SetLocked(State)
        end

        function Handle:Destroy()
            if Handle.Destroyed then return end
            Handle.Destroyed = true
            if EndConn then EndConn:Disconnect() end
            Cleanup:Clean()
            Wrapper:Destroy()
        end

        SyncVisuals()
        return Handle
    end

    return MobileToggle
end

__MODULES["features/Config"] = function()
    --[[
        features/Config
        Built-in configuration serialization & reset utilities:
          - Library:ExportConfig()        -> Lua table of all Toggles & Options
          - Library:ImportConfig(data)    -> Applies saved values cleanly
          - Library:ExportJSON()          -> JSON string via HttpService
          - Library:ImportJSON(jsonStr)   -> Parses & imports JSON string
          - Library:ResetAll()            -> Resets every element to its Default
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")

    local Config = {}

    local HttpService = Services.HttpService

    function Library:ExportConfig(): { [string]: any }
        local Data = {
            Toggles = {},
            Options = {},
        }

        for Idx, Toggle in Library.Toggles do
            if typeof(Idx) == "string" and not Toggle.Destroyed then
                Data.Toggles[Idx] = Toggle.Value == true
            end
        end

        for Idx, Opt in Library.Options do
            if typeof(Idx) ~= "string" or Opt.Destroyed then
                continue
            end
            local Type = Opt.Type
            if Type == "Slider" or Type == "Input" or Type == "Segmented" then
                Data.Options[Idx] = { Type = Type, Value = Opt.Value }
            elseif Type == "Dropdown" or Type == "List" then
                if Opt.Multi then
                    local List = {}
                    for K, Active in (Opt.Value or {}) do
                        if Active then table.insert(List, K) end
                    end
                    Data.Options[Idx] = { Type = Type, Multi = true, Value = List }
                else
                    Data.Options[Idx] = { Type = Type, Multi = false, Value = Opt.Value }
                end
            elseif Type == "ColorPicker" then
                Data.Options[Idx] = {
                    Type = Type,
                    Hex = Opt.Value:ToHex(),
                    Transparency = Opt.Transparency or 0,
                }
            elseif Type == "KeyPicker" then
                Data.Options[Idx] = {
                    Type = Type,
                    Key = Opt.Value,
                    Mode = Opt.Mode,
                    Modifiers = table.clone(Opt.Modifiers or {}),
                }
            end
        end

        return Data
    end

    function Library:ImportConfig(Data: { [string]: any })
        if typeof(Data) ~= "table" then
            return false
        end

        if typeof(Data.Toggles) == "table" then
            for Idx, Value in Data.Toggles do
                local Toggle = Library.Toggles[Idx]
                if Toggle and not Toggle.Destroyed and Toggle.SetValue then
                    Toggle:SetValue(Value == true)
                end
            end
        end

        if typeof(Data.Options) == "table" then
            for Idx, Entry in Data.Options do
                local Opt = Library.Options[Idx]
                if not Opt or Opt.Destroyed or typeof(Entry) ~= "table" then
                    continue
                end
                local Type = Opt.Type
                if Type == "Slider" or Type == "Input" or Type == "Segmented" then
                    Opt:SetValue(Entry.Value)
                elseif Type == "Dropdown" or Type == "List" then
                    Opt:SetValue(Entry.Value)
                elseif Type == "ColorPicker" and typeof(Entry.Hex) == "string" then
                    local Ok, Col = pcall(Color3.fromHex, Entry.Hex)
                    if Ok and typeof(Col) == "Color3" then
                        Opt:SetValueRGB(Col, Entry.Transparency)
                    end
                elseif Type == "KeyPicker" then
                    Opt:SetValue({ Entry.Key, Entry.Mode, Entry.Modifiers })
                end
            end
        end

        return true
    end

    function Library:ExportJSON(): string
        return HttpService:JSONEncode(Library:ExportConfig())
    end

    function Library:ImportJSON(JsonStr: string): boolean
        local Ok, Decoded = pcall(function()
            return HttpService:JSONDecode(JsonStr)
        end)
        if not Ok or typeof(Decoded) ~= "table" then
            return false
        end
        return Library:ImportConfig(Decoded)
    end

    function Library:ResetAll()
        for _, Toggle in Library.Toggles do
            if not Toggle.Destroyed and Toggle.SetValue then
                Toggle:SetValue(Toggle.Default == true)
            end
        end
        for _, Opt in Library.Options do
            if Opt.Destroyed or not Opt.SetValue then
                continue
            end
            if Opt.Type == "Slider" or Opt.Type == "Input" or Opt.Type == "Segmented" then
                Opt:SetValue(Opt.Default)
            elseif Opt.Type == "Dropdown" or Opt.Type == "List" then
                Opt:SetValue(Opt.Default)
            elseif Opt.Type == "ColorPicker" and typeof(Opt.Default) == "Color3" then
                Opt:SetValueRGB(Opt.Default, 0)
            elseif Opt.Type == "KeyPicker" then
                Opt:SetValue({ Opt.Default, Opt.Mode, Opt.DefaultModifiers or {} })
            end
        end
        local _ = Services
    end

    return Config
end

__MODULES["features/Presets"] = function()
    --[[
        features/Presets
        Named profile & preset manager for Zen Library:
          - Library:SetPresetFolder(folderPath)
          - Library:SavePreset(name)   -> boolean, string?
          - Library:LoadPreset(name)   -> boolean, string?
          - Library:DeletePreset(name) -> boolean
          - Library:ListPresets()      -> { string }
        Uses executor filesystem APIs (isfolder/makefolder/writefile/readfile/isfile/delfile/listfiles)
        when available, with automatic in-memory fallback when running without FS access.
    ]]

    local Library = __require("core/Context")

    local Presets = {}

    local MemoryStore: { [string]: string } = {}
    local PresetFolder = "ZenLibrary/presets"

    local function SanitizeName(Name: any): string?
        if typeof(Name) ~= "string" then
            return nil
        end
        local Clean = string.gsub(Name, "[^%w%-%_ ]", "")
        Clean = string.gsub(Clean, "^%s+", "")
        Clean = string.gsub(Clean, "%s+$", "")
        if Clean == "" then
            return nil
        end
        return Clean
    end

    local function HasFS(): boolean
        return typeof(writefile) == "function"
            and typeof(readfile) == "function"
            and typeof(isfile) == "function"
    end

    local function EnsureFolder()
        if typeof(makefolder) ~= "function" then
            return
        end
        local Parts = string.split(PresetFolder, "/")
        local Current = ""
        for _, Part in Parts do
            if Part ~= "" then
                Current = Current == "" and Part or (Current .. "/" .. Part)
                local Exists = typeof(isfolder) == "function" and select(2, pcall(isfolder, Current)) == true
                if not Exists then
                    pcall(makefolder, Current)
                end
            end
        end
    end

    local function PathFor(CleanName: string): string
        return PresetFolder .. "/" .. CleanName .. ".json"
    end

    function Library:SetPresetFolder(FolderPath: string)
        if typeof(FolderPath) == "string" and FolderPath ~= "" then
            PresetFolder = string.gsub(FolderPath, "/+$", "")
        end
    end

    function Library:SavePreset(Name: string): (boolean, string?)
        local Clean = SanitizeName(Name)
        if not Clean then
            return false, "Invalid preset name"
        end

        local OkJson, Payload = pcall(function()
            return Library:ExportJSON()
        end)
        if not OkJson or typeof(Payload) ~= "string" then
            return false, "Failed to serialize config"
        end

        MemoryStore[Clean] = Payload

        if HasFS() then
            EnsureFolder()
            local OkWrite, Err = pcall(writefile, PathFor(Clean), Payload)
            if not OkWrite then
                return false, tostring(Err)
            end
        end

        return true, Clean
    end

    function Library:LoadPreset(Name: string): (boolean, string?)
        local Clean = SanitizeName(Name)
        if not Clean then
            return false, "Invalid preset name"
        end

        local Payload: string? = nil

        if HasFS() then
            local FilePath = PathFor(Clean)
            local OkExists, Exists = pcall(isfile, FilePath)
            if OkExists and Exists then
                local OkRead, Content = pcall(readfile, FilePath)
                if OkRead and typeof(Content) == "string" then
                    Payload = Content
                    MemoryStore[Clean] = Content
                end
            end
        end

        if not Payload then
            Payload = MemoryStore[Clean]
        end

        if not Payload then
            return false, "Preset not found"
        end

        local Applied = Library:ImportJSON(Payload)
        if not Applied then
            return false, "Preset JSON is corrupted"
        end

        return true, Clean
    end

    function Library:DeletePreset(Name: string): boolean
        local Clean = SanitizeName(Name)
        if not Clean then
            return false
        end

        local Existed = MemoryStore[Clean] ~= nil
        MemoryStore[Clean] = nil

        if HasFS() and typeof(delfile) == "function" then
            local FilePath = PathFor(Clean)
            local OkExists, Exists = pcall(isfile, FilePath)
            if OkExists and Exists then
                pcall(delfile, FilePath)
                Existed = true
            end
        end

        return Existed
    end

    function Library:ListPresets(): { string }
        local Seen: { [string]: boolean } = {}
        local Out: { string } = {}

        for Name in MemoryStore do
            Seen[Name] = true
            table.insert(Out, Name)
        end

        if HasFS() and typeof(listfiles) == "function" then
            EnsureFolder()
            local OkList, Files = pcall(listfiles, PresetFolder)
            if OkList and typeof(Files) == "table" then
                for _, FilePath in Files do
                    if typeof(FilePath) == "string" then
                        local Base = string.match(FilePath, "([^/\\]+)%.json$")
                        if Base and not Seen[Base] then
                            Seen[Base] = true
                            table.insert(Out, Base)
                        end
                    end
                end
            end
        end

        table.sort(Out)
        return Out
    end

    return Presets
end

__MODULES["render/LiquidGlass"] = function()
    --[[
        render/LiquidGlass
        Software glass renderer: rounded-rect distance field, beveled edge,
        refraction of a generated backdrop, chromatic aberration and merging.

        Adapted from the Roblox port of Rahkeen/MaterialGlass.
        MIT License, Copyright (c) 2026 Rikin Marfatia

        Permission is hereby granted, free of charge, to any person obtaining a copy
        of this software and associated documentation files (the "Software"), to deal
        in the Software without restriction, including without limitation the rights
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
        copies of the Software, and to permit persons to whom the Software is
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
        SOFTWARE.
    ]]

    local AssetService = game:GetService("AssetService")
    local floor, ceil, max, min, sqrt, clamp, abs = math.floor, math.ceil, math.max, math.min, math.sqrt, math.clamp, math.abs

    local Liquid = {}

    Liquid.Supported = pcall(function()
        local Image = AssetService:CreateEditableImage({ Size = Vector2.new(8, 8) })
        Image:WritePixelsBuffer(Vector2.zero, Vector2.new(8, 8), buffer.create(256))
        local Label = Instance.new("ImageLabel")
        Label.ImageContent = Content.fromObject(Image)
        Label:Destroy()
        Image:Destroy()
    end)

    -- signed depth (positive = inside) and outward normal of a rounded rect
    local function Field(px: number, py: number, s: any): (number, number, number)
        local dx, dy = px - s.cx, py - s.cy
        local r = min(s.r, s.hw, s.hh)
        local sx, sy = if dx > 0 then 1 else -1, if dy > 0 then 1 else -1
        local qx, qy = dx * sx - s.hw + r, dy * sy - s.hh + r
        if qx > 0 and qy > 0 then
            local len = sqrt(qx * qx + qy * qy)
            return r - len, -sx * qx / len, -sy * qy / len
        elseif qx > qy then
            return r - qx, -sx, 0
        end
        return r - qy, 0, -sy
    end

    local Tables: { [string]: any } = {}
    local function Bevel(Width: number, Height: number): any
        local Key = Width .. "," .. Height
        local t = Tables[Key]
        if t then return t end
        t = { off = {}, fres = {} }
        local eps = 0.76
        local function H(d: number): number
            local u = clamp(d / Width, 0, 1)
            return Height * sqrt(1 - (1 - u) * (1 - u))
        end
        for k = 0, ceil((Width + eps) * 8) do
            local d = k / 8
            local slope = (H(d + eps) - H(d - eps)) / (2 * eps)
            local len = sqrt(1 + slope * slope)
            local nz, eta = 1 / len, 1 / 1.5
            t.off[k] = (eta * nz + sqrt(1 - eta * eta * (1 - nz * nz))) * slope / len
            t.fres[k] = 1 - nz
        end
        Tables[Key] = t
        return t
    end

    --[[
        Renders shapes { cx, cy, hw, hh, r } into a W x H buffer covering the
        rectangle that starts at (X0, Y0). Options: Color, Alpha, Bevel, Depth,
        Strength, Merge, Backdrop(x, y) -> r, g, b (0..255), Yield.
    ]]
    function Liquid.Render(Shapes: { any }, X0: number, Y0: number, W: number, H: number, Options: { [string]: any }): buffer
        local Out = buffer.create(W * H * 4)
        local BevelW, Depth = Options.Bevel or 14, Options.Depth or 5
        local T = Bevel(BevelW, Depth)
        local Edge = BevelW + 0.76
        local Strength, Split = (Options.Strength or 90) / 2.625, (Options.Split or 24) / 2.625
        local Merge = Options.Merge or 0
        local Backdrop = Options.Backdrop
        local Color: Color3 = Options.Color
        local tr, tg, tb, ta = Color.R * 255, Color.G * 255, Color.B * 255, Options.Alpha or 0.3
        local Clock = os.clock()

        for j = 0, H - 1 do
            if Options.Yield and os.clock() - Clock > 0.005 then
                task.wait()
                Clock = os.clock()
            end
            local py = Y0 + j + 0.5
            for i = 0, W - 1 do
                local px = X0 + i + 0.5
                local d, gx, gy = -1e5, 0, 0
                for _, s in Shapes do
                    local di, ix, iy = Field(px, py, s)
                    if Merge <= 0 or abs(d - di) >= Merge then
                        if di > d then d, gx, gy = di, ix, iy end
                    else
                        local h = 0.5 + 0.5 * (d - di) / Merge
                        d = di + (d - di) * h + Merge * h * (1 - h)
                        gx, gy = ix + (gx - ix) * h, iy + (gy - iy) * h
                    end
                end
                if d <= -0.6 then
                    continue
                end

                local Coverage = 1
                if d < 0.6 then
                    local u = (d + 0.6) / 1.2
                    Coverage = u * u * (3 - 2 * u)
                end
                local m, Rim = 0, 0
                if d < Edge then
                    local k = if d > 0 then (d * 8) // 1 else 0
                    m = T.off[k] or 0
                    local gl = gx * gx + gy * gy
                    local Axis = if gl > 0 then (gx + gy) * (gx + gy) / (2 * gl) else 0
                    Rim = (T.fres[k] or 0) * (0.15 + 0.85 * Axis * Axis)
                end

                local r, g, b, a
                if Backdrop then
                    local sx, sy = px + gx * m * Strength, py + gy * m * Strength
                    r, g, b = Backdrop(sx, sy)
                    if m * Split > 0.1 then
                        local ax, ay = gx * m * Split, gy * m * Split
                        r = Backdrop(sx + ax, sy + ay)
                        local _, _, Blue = Backdrop(sx - ax, sy - ay)
                        b = Blue
                    end
                    local Add = Rim * 255
                    r, g, b = r + (tr - r) * ta + Add, g + (tg - g) * ta + Add, b + (tb - b) * ta + Add
                    a = Coverage * min(1, (Options.Opacity or 1) + Rim)
                else
                    local al = ta + Rim * (1 - ta)
                    local w = if al > 0 then Rim * (1 - ta) / al else 0
                    r, g, b = tr + (255 - tr) * w, tg + (255 - tg) * w, tb + (255 - tb) * w
                    a = al * Coverage
                end
                buffer.writeu32(Out, (j * W + i) * 4,
                    (if r > 255 then 255 else r // 1) + (if g > 255 then 255 else g // 1) * 256
                        + (if b > 255 then 255 else b // 1) * 65536 + (a * 255) // 1 * 16777216)
            end
        end
        return Out
    end

    -- An ImageLabel backed by a reusable EditableImage.
    function Liquid.Surface(Parent: Instance, ZIndex: number): any
        local Label = Instance.new("ImageLabel")
        Label.Name = "LiquidGlass"
        Label.BackgroundTransparency = 1
        Label.BorderSizePixel = 0
        Label.ZIndex = ZIndex
        Label.Visible = false
        Label.Parent = Parent

        local Surface = { Label = Label, Image = nil :: any, Width = 0, Height = 0, Destroyed = false }

        function Surface:Show(Pixels: buffer, W: number, H: number, X: number, Y: number, SizeX: number, SizeY: number)
            if Surface.Destroyed then return end
            if not Surface.Image or W > Surface.Width or H > Surface.Height then
                local NewW = min(1024, ceil(max(W, Surface.Width) / 64) * 64)
                local NewH = min(1024, ceil(max(H, Surface.Height) / 64) * 64)
                local Image = AssetService:CreateEditableImage({ Size = Vector2.new(NewW, NewH) })
                if not Image then return end
                if Surface.Image then Surface.Image:Destroy() end
                Surface.Image, Surface.Width, Surface.Height = Image, NewW, NewH
                Label.ImageContent = Content.fromObject(Image)
            end
            Surface.Image:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), Pixels)
            Label.ImageRectSize = Vector2.new(W, H)
            Label.Position = UDim2.fromOffset(X, Y)
            Label.Size = UDim2.fromOffset(SizeX, SizeY)
            Label.Visible = true
            return true
        end

        function Surface:Destroy()
            Surface.Destroyed = true
            if Surface.Image then Surface.Image:Destroy() end
            Label:Destroy()
        end
        return Surface
    end

    return Liquid
end

__MODULES["features/Extras"] = function()
    --[[
        features/Extras
        Command palette, favorites, right-click / long-press menu, sliding tab
        indicator, floating toolbar, and Graph / Console / Table elements.
    ]]

    local Library = __require("core/Context")
    local Services = __require("core/Services")
    local Create = __require("render/Create")
    local Primitives = __require("render/Primitives")
    local Popup = __require("overlay/Popup")
    local Theme = __require("theme/Theme")
    local Animator = __require("anim/Animator")
    local Input = __require("core/Input")
    local Util = __require("core/Util")
    local BaseContainer = __require("containers/BaseContainer")
    local Liquid = __require("render/LiquidGlass")

    local New = Create.New
    local UserInputService = Services.UserInputService
    local RunService = Services.RunService
    local HttpService = Services.HttpService
    local Methods = BaseContainer.Methods

    Library.PaletteKey = Enum.KeyCode.P -- used together with Ctrl

    local FavoritesFile = "PlutoLibrary_favorites.json"
    local Items: { any } = {} -- controls that support the context menu
    local Favorites: { [string]: boolean } = {}
    local FavoriteBox: any = nil
    local FavoriteTab: any = nil
    local FavoriteRows: { any } = {}
    local BuildingInternal = false

    pcall(function()
        if isfile and readfile and isfile(FavoritesFile) then
            Favorites = HttpService:JSONDecode(readfile(FavoritesFile))
        end
    end)

    local function SaveFavorites()
        pcall(function()
            if writefile then
                writefile(FavoritesFile, HttpService:JSONEncode(Favorites))
            end
        end)
    end

    ----------------------------------------------------------------------------
    -- Shared helpers
    ----------------------------------------------------------------------------
    local function KeyOf(Obj: any): string?
        if typeof(Obj.Idx) == "string" then
            return Obj.Idx
        end
        if typeof(Obj.Text) == "string" and Obj.Text ~= "" then
            return Obj.Type .. ":" .. Obj.Text
        end
        return nil
    end

    local function ValueText(Obj: any): string
        if Obj.Type == "Toggle" then
            return if Obj.Value then "On" else "Off"
        elseif Obj.Type == "ColorPicker" then
            return "#" .. Obj.Value:ToHex()
        elseif typeof(Obj.Value) == "table" then
            local Parts = {}
            for Key, Active in Obj.Value do
                if Active then
                    table.insert(Parts, tostring(Key))
                end
            end
            return table.concat(Parts, ", ")
        elseif Obj.Value ~= nil then
            return tostring(Obj.Value)
        end
        return ""
    end

    local function Describe(Obj: any): string
        local Value = if Obj.Type == "Button" then "Run" else ValueText(Obj)
        return tostring(Obj.Text or Obj.Idx) .. "  ·  " .. Value
    end

    -- Toggle flips, button runs, dropdown cycles, slider steps up and wraps.
    local function Activate(Obj: any)
        if not Obj or Obj.Destroyed or Obj.Disabled then
            return
        end
        if Obj.Type == "Toggle" then
            Obj:SetValue(not Obj.Value)
        elseif Obj.Type == "Button" then
            -- Never skip a confirmation or hold-to-run safeguard.
            if Obj.DoubleClick or (Obj.HoldTime or 0) > 0 then
                Library:Notify({ Title = Obj.Text, Description = "This button needs confirming in the window.", Time = 3 })
            elseif Obj.Trigger then
                Obj:Trigger()
            end
        elseif Obj.Type == "Dropdown" and not Obj.Multi and typeof(Obj.Values) == "table" and #Obj.Values > 0 then
            local Index = table.find(Obj.Values, Obj.Value) or 0
            Obj:SetValue(Obj.Values[(Index % #Obj.Values) + 1])
        elseif Obj.Type == "Slider" then
            local Step = math.max((Obj.Max - Obj.Min) / 10, 10 ^ -(Obj.Rounding or 0))
            local Next = Obj.Value + Step
            Obj:SetValue(if Obj.Value >= Obj.Max then Obj.Min else math.min(Next, Obj.Max))
        end
    end

    local function AllControls(): { any }
        local Out = {}
        local Seen = {}
        for _, Registry in { Library.Toggles, Library.Options, Library.Buttons } do
            for _, Obj in Registry do
                local Kind = Obj.Type
                if not Seen[Obj] and not Obj.Destroyed and not Obj.ExtrasInternal
                    and (Kind == "Toggle" or Kind == "Button" or Kind == "Slider" or Kind == "Dropdown") then
                    Seen[Obj] = true
                    table.insert(Out, Obj)
                end
            end
        end
        table.sort(Out, function(A, B)
            return tostring(A.Text or A.Idx) < tostring(B.Text or B.Idx)
        end)
        return Out
    end

    ----------------------------------------------------------------------------
    -- Favorites
    ----------------------------------------------------------------------------
    local function RebuildFavorites()
        if not FavoriteBox then
            return
        end
        for _, Row in FavoriteRows do
            Row.Button:Destroy()
            local Index = table.find(Library.Buttons, Row.Button)
            if Index then
                table.remove(Library.Buttons, Index)
            end
        end
        table.clear(FavoriteRows)
        BuildingInternal = true
        for _, Obj in AllControls() do
            local Key = KeyOf(Obj)
            if Key and Favorites[Key] then
                local Button = FavoriteBox:AddButton({
                    Text = Describe(Obj),
                    Func = function()
                        Activate(Obj)
                    end,
                })
                Button.ExtrasInternal = true
                table.insert(FavoriteRows, { Button = Button, Target = Obj })
            end
        end
        BuildingInternal = false
    end

    local function ToggleFavorite(Obj: any)
        local Key = KeyOf(Obj)
        if not Key then
            return
        end
        Favorites[Key] = if Favorites[Key] then nil else true
        SaveFavorites()
        RebuildFavorites()
    end

    ----------------------------------------------------------------------------
    -- Right-click (mouse) / long-press (touch) menu
    ----------------------------------------------------------------------------
    local ContextMenu: any = nil

    local function OpenContextMenu(Obj: any)
        if ContextMenu then
            ContextMenu:Destroy()
            ContextMenu = nil
        end
        local Entries = {}
        if Obj.Default ~= nil and not Obj.Disabled then
            table.insert(Entries, { "Reset to default", function()
                if Obj.Type == "ColorPicker" then
                    Obj:SetValueRGB(Obj.Default, 0)
                else
                    Obj:SetValue(Obj.Default)
                end
            end })
        end
        if Obj.Value ~= nil and Services.setclipboard then
            table.insert(Entries, { "Copy value", function()
                Services.setclipboard(ValueText(Obj))
            end })
        end
        if Obj.Type == "Toggle" and Obj.AddKeyPicker then
            local HasPicker = false
            for _, Addon in Obj.Addons or {} do
                HasPicker = HasPicker or Addon.Type == "KeyPicker"
            end
            if not HasPicker then
                table.insert(Entries, { "Add keybind", function()
                    local Was = Obj.Value
                    Obj:AddKeyPicker(tostring(KeyOf(Obj)) .. "_Key", {
                        Default = "None",
                        Mode = "Toggle",
                        SyncToggleState = true,
                        Text = Obj.Text,
                    })
                    -- a new keybind must not switch the toggle off
                    for _, Addon in Obj.Addons do
                        if Addon.Type == "KeyPicker" then
                            Addon.Toggled = Was
                        end
                    end
                    if Obj.Value ~= Was then
                        Obj:SetValue(Was)
                    end
                end })
            end
        end
        if FavoriteBox and (Obj.Type == "Toggle" or Obj.Type == "Button" or Obj.Type == "Slider" or Obj.Type == "Dropdown")
            and (Obj.Idx ~= nil or Obj.Type == "Button") then
            local Key = KeyOf(Obj)
            table.insert(Entries, { if Key and Favorites[Key] then "Remove favorite" else "Add to favorites", function()
                ToggleFavorite(Obj)
            end })
        end
        if #Entries == 0 then
            return
        end

        local Menu = Popup.Create({
            Anchor = Obj.Holder,
            Size = UDim2.fromOffset(170, #Entries * 30 + 8),
            List = true,
            Padding = 2,
        })
        ContextMenu = Menu
        Create.Padding(Menu.Frame, 4, 4, 4, 4)
        for Order, Entry in Entries do
            local Button = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 0.4,
                Text = Entry[1],
                TextSize = 12,
                LayoutOrder = Order,
                ZIndex = Menu.Frame.ZIndex + 2,
                Parent = Menu.Frame,
            })
            Create.Corner(Button, 8)
            Button.Activated:Connect(function()
                Menu:Close()
                Util.SafeCall(Entry[2])
            end)
        end
        Menu:Open()
    end

    local function ControlAt(Point: Vector2): any
        local Current = Popup.Current()
        local Best, BestArea = nil, math.huge
        for Index = #Items, 1, -1 do
            local Obj = Items[Index]
            if Obj.Destroyed or not Obj.Holder or not Obj.Holder.Parent then
                table.remove(Items, Index)
            elseif Input.IsVisible(Obj.Holder) and Input.IsOver(Obj.Holder, Point)
                and (not Current or Obj.Holder:IsDescendantOf(Current.Frame)) then
                local Size = Obj.Holder.AbsoluteSize
                if Size.X * Size.Y < BestArea then
                    Best, BestArea = Obj, Size.X * Size.Y
                end
            end
        end
        return Best
    end

    local function OnInput(InputObject: InputObject)
        if Library.Unloaded then
            return
        end
        local Type = InputObject.UserInputType
        if Type ~= Enum.UserInputType.MouseButton2 and Type ~= Enum.UserInputType.Touch then
            return
        end
        if not Library.Toggled then
            return
        end
        local Start = Vector2.new(InputObject.Position.X, InputObject.Position.Y)
        local Obj = ControlAt(Start)
        if not Obj then
            return
        end
        if Type == Enum.UserInputType.MouseButton2 then
            task.defer(OpenContextMenu, Obj)
            return
        end

        -- Long press: cancelled by lifting or by dragging (scrolling / sliding).
        task.delay(0.5, function()
            local Now = Vector2.new(InputObject.Position.X, InputObject.Position.Y)
            if InputObject.UserInputState == Enum.UserInputState.End
                or InputObject.UserInputState == Enum.UserInputState.Cancel
                or (Now - Start).Magnitude > 10 then
                return
            end
            Input.SuppressUntil = math.huge -- the release must not also click
            local Connection: RBXScriptConnection
            Connection = InputObject.Changed:Connect(function()
                if InputObject.UserInputState == Enum.UserInputState.End
                    or InputObject.UserInputState == Enum.UserInputState.Cancel then
                    Connection:Disconnect()
                    Input.SuppressUntil = os.clock() + 0.15
                    OpenContextMenu(Obj)
                end
            end)
        end)
    end

    -- Register every control as it is built.
    for _, Name in { "AddToggle", "AddCheckbox", "AddButton", "AddSlider", "AddDropdown", "AddInput", "AddSegmented" } do
        local Original = (Methods :: any)[Name]
        ;(Methods :: any)[Name] = function(self: any, ...: any)
            local Obj = Original(self, ...)
            if Obj and Obj.Holder and not BuildingInternal then
                table.insert(Items, Obj)
            end
            return Obj
        end
    end

    ----------------------------------------------------------------------------
    -- Command palette
    ----------------------------------------------------------------------------
    local Palette: any = nil

    local function ClosePalette()
        if Palette then
            Palette.Root:Destroy()
            Palette = nil
        end
    end

    function Library:OpenPalette()
        if Palette then
            ClosePalette()
            return
        end
        Popup.CloseAll()

        local Root = New("TextButton", {
            Name = "Palette",
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.45,
            Size = UDim2.fromScale(1, 1),
            Modal = true,
            Parent = Library.ScreenGui,
            ZIndex = 45,
        })
        local Card = New("TextButton", { -- a button so clicks do not fall through
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0.14, 0),
            Size = UDim2.new(0.9, 0, 0, 330),
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.02,
            ZIndex = 2,
            Parent = Root,
        })
        New("UISizeConstraint", { MaxSize = Vector2.new(440, 330), Parent = Card })
        Create.Corner(Card, 14)
        Primitives.Rim(Card, 0.45)
        if Library.GlassSkin then
            Library.GlassSkin(Card)
        end

        local Box = New("TextBox", {
            Position = UDim2.fromOffset(12, 10),
            Size = UDim2.new(1, -24, 0, 36),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0,
            PlaceholderText = "Type a setting name...",
            TextSize = 14,
            ZIndex = 3,
            Parent = Card,
        })
        Create.Corner(Box, 10)

        local List = New("ScrollingFrame", {
            Position = UDim2.fromOffset(12, 54),
            Size = UDim2.new(1, -24, 1, -64),
            ZIndex = 3,
            Parent = Card,
        })
        Create.List(List, Enum.FillDirection.Vertical, 4)

        local Matches: { any } = {}
        local function Refresh()
            for _, Child in List:GetChildren() do
                if Child:IsA("TextButton") then
                    Child:Destroy()
                end
            end
            table.clear(Matches)
            local Query = Util.Trim(Box.Text)
            for _, Obj in AllControls() do
                if #Matches >= 30 then
                    break
                end
                if Query == "" or Util.Fuzzy(tostring(Obj.Text or Obj.Idx), Query) then
                    table.insert(Matches, Obj)
                    local Row = New("TextButton", {
                        Size = UDim2.new(1, 0, 0, 34),
                        BackgroundColor3 = "MainColor",
                        BackgroundTransparency = 0.35,
                        RichText = false,
                        Text = Describe(Obj),
                        TextSize = 12,
                        LayoutOrder = #Matches,
                        ZIndex = 4,
                        Parent = List,
                    })
                    Create.Corner(Row, 8)
                    Row.Activated:Connect(function()
                        Activate(Obj)
                        Row.Text = Describe(Obj)
                    end)
                end
            end
        end

        Palette = { Root = Root }
        Root.Activated:Connect(ClosePalette)
        Box:GetPropertyChangedSignal("Text"):Connect(Refresh)
        Box.FocusLost:Connect(function(Enter: boolean)
            if Enter and Matches[1] then
                Activate(Matches[1])
                Refresh()
            end
        end)
        Refresh()
        if not Library.IsMobile then
            task.defer(function()
                if Box.Parent then
                    Box:CaptureFocus()
                    Box.Text = ""
                end
            end)
        end
    end

    ----------------------------------------------------------------------------
    -- Sliding tab indicator
    ----------------------------------------------------------------------------
    local function AttachIndicator(Window: any)
        local First = Window._Tabs[1]
        local Scroll = First and First.NavBtn:FindFirstAncestor("SidebarScroll")
        if not Scroll then
            return
        end
        local Sidebar = Scroll.Parent :: GuiObject
        local Bar = New("Frame", {
            Name = "TabIndicator",
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromOffset(3, 18),
            ZIndex = 20,
            Parent = Sidebar,
        })
        Create.Corner(Bar, "full")

        local Y, Velocity = nil :: number?, 0
        Library:GiveSignal(RunService.RenderStepped:Connect(function(Delta: number)
            local Active = Window.ActiveTab
            if not Active or not Bar.Parent or not Library.Toggled then
                return
            end
            for _, Tab in Window._Tabs do
                local Old = Tab.NavBtn:FindFirstChild("ActiveBar")
                if Old then
                    Old.Visible = false
                end
            end
            local Button = Active.NavBtn
            local Scale = math.max(0.01, Library.DPIScale)
            local Center = Button.AbsolutePosition.Y + Button.AbsoluteSize.Y / 2
            local Target = (Center - Sidebar.AbsolutePosition.Y) / Scale
            if not Y or not Library.Animations.Enabled then
                Y, Velocity = Target, 0
            else
                local Step = math.min(Delta, 1 / 30)
                Velocity += ((Target - Y) * 420 - Velocity * 30) * Step
                Y += Velocity * Step
            end
            local Height = 18 + math.min(22, math.abs(Velocity) * 0.03)
            Bar.Size = UDim2.fromOffset(3, Height)
            Bar.Position = UDim2.fromOffset((Button.AbsolutePosition.X - Sidebar.AbsolutePosition.X) / Scale, Y - Height / 2)
            Bar.Visible = Input.IsVisible(Button)
                and Center >= Scroll.AbsolutePosition.Y
                and Center <= Scroll.AbsolutePosition.Y + Scroll.AbsoluteSize.Y
        end))
    end

    ----------------------------------------------------------------------------
    -- Floating toolbar (shown while the window is closed)
    ----------------------------------------------------------------------------
    local function AttachToolbar(Window: any)
        local Bar = New("Frame", {
            Name = "Toolbar",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 58),
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 44),
            BackgroundColor3 = "PanelColor",
            BackgroundTransparency = 0.2,
            Visible = false,
            ZIndex = 12,
            Parent = Library.ScreenGui,
        })
        Create.Corner(Bar, "full")
        Primitives.Rim(Bar, 0.45)
        Create.Padding(Bar, 6, 8, 6, 8)
        Create.List(Bar, Enum.FillDirection.Horizontal, 6)

        local function Add(Text: string, Order: number, Callback: () -> ())
            Primitives.PillButton({ Text = Text, Height = 32, LayoutOrder = Order, ZIndex = 13, Parent = Bar, Callback = Callback })
        end
        Add("Open", 1, function()
            Window:Toggle(true)
        end)
        Add("Search", 2, function()
            Library:OpenPalette()
        end)
        if FavoriteTab then
            Add("Favorites", 3, function()
                Window:Toggle(true)
                FavoriteTab:Show()
            end)
        end

        Window:SetFloatingToggleVisible(false)
        Library:GiveSignal(RunService.Heartbeat:Connect(function()
            local Show = not Library.Toggled and not (Library.ActiveLoading and not Library.ActiveLoading.Destroyed)
            if Bar.Parent and Bar.Visible ~= Show then
                Bar.Visible = Show
            end
        end))
    end

    ----------------------------------------------------------------------------
    -- One call turns everything on. Call it after your tabs are created.
    ----------------------------------------------------------------------------
    local Enabled = false

    function Library:EnableExtras(Window: any, Options: { [string]: any }?)
        if Enabled then
            return
        end
        Enabled = true
        local Opt = Options or {}

        if Opt.Favorites ~= false then
            FavoriteTab = Window:AddTab("Favorites", "star")
            FavoriteBox = FavoriteTab:AddLeftGroupbox("Favorites")
            RebuildFavorites()
            local Elapsed = 0
            Library:GiveSignal(RunService.Heartbeat:Connect(function(Delta: number)
                Elapsed += Delta
                if Elapsed < 0.25 then
                    return
                end
                Elapsed = 0
                for _, Row in FavoriteRows do
                    if not Row.Target.Destroyed then
                        local Text = Describe(Row.Target)
                        if Row.Button.Text ~= Text then
                            Row.Button:SetText(Text)
                        end
                    end
                end
            end))
        end
        if Opt.ContextMenu ~= false then
            Library:GiveSignal(UserInputService.InputBegan:Connect(OnInput))
        end
        if Opt.Palette ~= false then
            Library:GiveSignal(UserInputService.InputBegan:Connect(function(InputObject: InputObject)
                local Ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
                if Ctrl and InputObject.KeyCode == Library.PaletteKey then
                    Library:OpenPalette()
                elseif Palette and InputObject.KeyCode == Enum.KeyCode.Escape then
                    ClosePalette()
                end
            end))
        end
        if Opt.TabIndicator ~= false then
            AttachIndicator(Window)
        end
        if Opt.Toolbar ~= false then
            AttachToolbar(Window)
        end
    end

    function Library:SetAccentGradient(Color: Color3?)
        Library.AccentGradient = Color
        Theme.Refresh()
    end

    ----------------------------------------------------------------------------
    -- Liquid glass surfaces: window sheet, floating panels and the tab blob.
    -- Glass only goes on layers that do not scroll.
    ----------------------------------------------------------------------------
    local Skins: { any } = {}
    local Blob: any = nil
    local BlobConnection: RBXScriptConnection? = nil

    -- Dots and two soft colour pools: something for the glass edge to bend.
    local function MakeBackdrop(W: number, H: number)
        local Base: Color3 = Theme.Get("BackgroundColor")
        local Accent: Color3 = Theme.Get("AccentColor")
        local br, bg, bb = Base.R * 255, Base.G * 255, Base.B * 255
        local dr, dg, db = Accent.R * 255 - br, Accent.G * 255 - bg, Accent.B * 255 - bb
        local Reach = math.max(W, H) * 0.55
        return function(x: number, y: number): (number, number, number)
            local ax, ay = x - W * 0.82, y - H * 0.12
            local cx, cy = x - W * 0.1, y - H * 0.92
            local Glow = math.max(0, 1 - math.sqrt(ax * ax + ay * ay) / Reach)
                + math.max(0, 1 - math.sqrt(cx * cx + cy * cy) / Reach)
            local px, py = x % 24 - 12, y % 24 - 12
            local Dot = math.clamp(2.5 - math.sqrt(px * px + py * py), 0, 1)
            local Mix = math.min(1, Glow * 0.28 + Dot * 0.3)
            return br + dr * Mix, bg + dg * Mix, bb + db * Mix
        end
    end

    -- Draws glass behind `Host`, re-rendering when its size or the theme changes.
    local function AddSkin(Host: GuiObject, Settings: { [string]: any })
        local Parent = if Settings.Sibling then Host.Parent else Host
        local Surface = Liquid.Surface(Parent :: Instance, if Settings.Sibling then Host.ZIndex - 1 else 0)
        local Generation = 0
        local Connections = {}
        local Skin = {}

        local function Draw()
            Generation += 1
            local Mine = Generation
            task.delay(0.12, function() -- settle before doing the work
                if Mine ~= Generation or Surface.Destroyed or not Host.Parent then return end
                local Scale = if Settings.Scaled then math.max(0.01, Library.DPIScale) else 1
                local FullW = math.floor(Host.AbsoluteSize.X / Scale + 0.5)
                local FullH = math.floor(Host.AbsoluteSize.Y / Scale + 0.5)
                if FullW < 8 or FullH < 8 then return end
                -- large windows render below native size and are stretched
                local Res = math.min(1, 1024 / FullW, 1024 / FullH, math.sqrt(300000 / (FullW * FullH)))
                local W, H = math.floor(FullW * Res), math.floor(FullH * Res)
                local Corner = Host:FindFirstChildOfClass("UICorner")
                local Radius = if Corner then math.min(Corner.CornerRadius.Scale * H + Corner.CornerRadius.Offset, H / 2, W / 2) else 16
                local Pattern = if Settings.Backdrop then MakeBackdrop(FullW, FullH) else nil
                local Pixels = Liquid.Render({ { cx = W / 2, cy = H / 2, hw = W / 2, hh = H / 2, r = Radius * Res } }, 0, 0, W, H, {
                    Color = if Settings.Backdrop then Theme.Get("PanelColor") else Theme.Get("WhiteColor"),
                    Alpha = if Settings.Backdrop then 0.12 else 0.06,
                    Opacity = Settings.Opacity,
                    Backdrop = if Pattern then function(x: number, y: number) return Pattern(x / Res, y / Res) end else nil,
                    Bevel = math.clamp(math.floor(math.min(W, H) / 5), 8, 20),
                    Depth = 6,
                    Yield = true,
                })
                if Mine ~= Generation or Surface.Destroyed then return end
                local X, Y = 0, 0
                if Settings.Sibling then
                    local Origin = (Parent :: any).AbsolutePosition or Vector2.zero
                    X, Y = Host.AbsolutePosition.X - Origin.X, Host.AbsolutePosition.Y - Origin.Y
                end
                if not Surface:Show(Pixels, W, H, X, Y, FullW, FullH) then return end
                if not Settings.Sibling then
                    Surface.Label.Size = UDim2.fromScale(1, 1) -- follows live resizing
                end
                Surface.Label.Visible = Host.Visible
                local First = Settings.OnFirstDraw
                Settings.OnFirstDraw = nil
                if First then First() end
            end)
        end

        table.insert(Connections, Host:GetPropertyChangedSignal("AbsoluteSize"):Connect(Draw))
        table.insert(Connections, Host:GetPropertyChangedSignal("Visible"):Connect(function()
            Surface.Label.Visible = Host.Visible
            if Host.Visible then Draw() end
        end))
        local StopTheme = Theme.OnUpdate(Draw)
        Host.Destroying:Once(function()
            Skin:Destroy()
        end)

        function Skin:Destroy()
            Generation += 1
            StopTheme()
            for _, Connection in Connections do Connection:Disconnect() end
            Surface:Destroy()
        end
        Draw()
        table.insert(Skins, Skin)
        return Skin
    end

    -- A droplet that flows between sidebar tabs: one part leads, one lags.
    local function StartBlob(Window: any)
        local First = Window._Tabs[1]
        local Scroll = First and First.NavBtn:FindFirstAncestor("SidebarScroll")
        if not Scroll then return end
        local Sidebar = Scroll.Parent :: GuiObject
        Blob = Liquid.Surface(Sidebar, 4)
        local Lead, LeadV, Lag, LagV = nil :: number?, 0, 0, 0
        local LastKey = ""

        BlobConnection = RunService.RenderStepped:Connect(function(Delta: number)
            local Active = Window.ActiveTab
            if not Blob or not Active or not Library.Toggled then return end
            local Button = Active.NavBtn
            Button.BackgroundTransparency = 1
            local Indicator = Sidebar:FindFirstChild("TabIndicator") :: any
            if Indicator then Indicator.Visible = false end

            local Scale = math.max(0.01, Library.DPIScale)
            local Target = (Button.AbsolutePosition.Y - Sidebar.AbsolutePosition.Y) / Scale
            local Left = (Button.AbsolutePosition.X - Sidebar.AbsolutePosition.X) / Scale
            local W = math.floor(Button.AbsoluteSize.X / Scale + 0.5)
            local Tall = math.floor(Button.AbsoluteSize.Y / Scale + 0.5)
            if W < 4 or Tall < 4 then return end

            if not Lead or not Library.Animations.Enabled then
                Lead, LeadV, Lag, LagV = Target, 0, Target, 0
            else
                local Step = math.min(Delta, 1 / 30) / 4
                for _ = 1, 4 do
                    LeadV += ((Target - Lead) * 520 - LeadV * 32) * Step
                    Lead += LeadV * Step
                    LagV += ((Target - Lag) * 180 - LagV * 21) * Step
                    Lag += LagV * Step
                end
            end

            local Apart = math.abs(Lead - Lag)
            local Accent: Color3 = Theme.Get("AccentColor")
            local Key = string.format("%d,%d,%d,%d,%s", math.floor(Lead * 2), math.floor(Lag * 2), W, Tall, Accent:ToHex())
            Blob.Label.Visible = Button.AbsolutePosition.Y >= Scroll.AbsolutePosition.Y - 2
                and Button.AbsolutePosition.Y + Button.AbsoluteSize.Y <= Scroll.AbsolutePosition.Y + Scroll.AbsoluteSize.Y + 2
                and Input.IsVisible(Button)
            if Key == LastKey then return end
            LastKey = Key

            local Y0 = math.floor(math.min(Lead, Lag)) - 4
            local H = math.min(512, math.ceil(math.max(Lead, Lag) + Tall) + 4 - Y0)
            local Shrink = math.clamp(Apart / 120, 0, 0.35)
            local Shapes = {
                { cx = W / 2, cy = Lead + Tall / 2, hw = W / 2, hh = Tall / 2, r = 12 },
                { cx = W / 2, cy = Lag + Tall / 2, hw = W / 2 * (1 - Shrink), hh = Tall / 2 * (1 - Shrink), r = 12 },
            }
            local Pixels = Liquid.Render(Shapes, 0, Y0, W, H, {
                Color = Accent,
                Alpha = 0.22,
                Bevel = 10,
                Depth = 4,
                Merge = math.min(34, Apart * 0.8), -- gooey in motion, crisp at rest
            })
            Blob:Show(Pixels, W, H, Left, Y0, W, H)
        end)
        Library:GiveSignal(BlobConnection :: RBXScriptConnection)
    end

    local function RemoveLiquid()
        for _, Skin in Skins do Skin:Destroy() end
        table.clear(Skins)
        local Toolbar = Library.ScreenGui and Library.ScreenGui:FindFirstChild("Toolbar")
        if Toolbar then
            (Toolbar :: GuiObject).BackgroundTransparency = 0.2
        end
        if BlobConnection then BlobConnection:Disconnect(); BlobConnection = nil end
        if Blob then Blob:Destroy(); Blob = nil end
        local Window = Library.Window
        if Window and Window._Tabs[1] then
            local Scroll = Window._Tabs[1].NavBtn:FindFirstAncestor("SidebarScroll")
            local Indicator = Scroll and Scroll.Parent and Scroll.Parent:FindFirstChild("TabIndicator")
            if Indicator then (Indicator :: GuiObject).Visible = true end
        end
    end

    ----------------------------------------------------------------------------
    -- Glass: translucent surfaces, lit edges, and a real Glass part behind the
    -- window so the 3D world is seen through it (desktop, high graphics).
    ----------------------------------------------------------------------------
    local Lighting = Services.Lighting
    local GlassOn = false
    local GlassBound = false
    local GlassOptions: { [string]: any } = {}
    local Pane: BasePart? = nil
    local Frost: DepthOfFieldEffect? = nil
    local Sheen: Frame? = nil
    local AddedRims: { UIStroke } = {}
    local Before: { [string]: any } = {}

    local function RemoveWorldGlass()
        if Pane then Pane:Destroy(); Pane = nil end
        if Frost then Frost:Destroy(); Frost = nil end
    end

    local function UpdateWorldGlass()
        local Window = Library.Window
        local Camera = Services.Workspace.CurrentCamera
        if not GlassOn or GlassOptions.Refraction == false or Library.IsMobile
            or not Library.Toggled or not Window or not Camera or not Window.Shell.Visible then
            RemoveWorldGlass()
            return
        end
        if not Pane or Pane.Parent ~= Camera then
            if Pane then Pane:Destroy() end
            local Part = Instance.new("Part")
            Part.Name = "PlutoGlass"
            Part.Material = Enum.Material.Glass
            Part.Transparency = 0.97
            Part.Color = Color3.new(1, 1, 1)
            Part.Anchored = true
            Part.CanCollide = false
            Part.CanQuery = false
            Part.CanTouch = false
            Part.CastShadow = false
            Part.Parent = Camera
            Pane = Part
        end
        if GlassOptions.Frost ~= false and not Frost then
            local Effect = Instance.new("DepthOfFieldEffect")
            Effect.Name = "PlutoFrost"
            Effect.FarIntensity = 0
            Effect.NearIntensity = 1
            Effect.FocusDistance = 3
            Effect.InFocusRadius = 1.5
            Effect.Parent = Lighting
            Frost = Effect
        end

        local Shell = Window.Shell
        local Inset = Services.GuiService:GetGuiInset()
        local Margin = Library.CornerRadius * 0.4 * Library.DPIScale -- stay inside the rounded corners
        local Min = Shell.AbsolutePosition + Inset + Vector2.new(Margin, Margin)
        local Max = Shell.AbsolutePosition + Inset + Shell.AbsoluteSize - Vector2.new(Margin, Margin)
        local View = Camera.CFrame
        local function OnPlane(X: number, Y: number): Vector3
            local Ray = Camera:ViewportPointToRay(X, Y)
            local Distance = (0.6 - (Ray.Origin - View.Position):Dot(View.LookVector)) / Ray.Direction:Dot(View.LookVector)
            return Ray.Origin + Ray.Direction * Distance
        end
        local TopLeft = OnPlane(Min.X, Min.Y)
        local TopRight = OnPlane(Max.X, Min.Y)
        local BottomLeft = OnPlane(Min.X, Max.Y)
        local BottomRight = OnPlane(Max.X, Max.Y)
        local Part = Pane :: BasePart
        Part.Size = Vector3.new((TopRight - TopLeft).Magnitude, (BottomLeft - TopLeft).Magnitude, 0.05)
        Part.CFrame = CFrame.fromMatrix((TopLeft + BottomRight) / 2, View.RightVector, View.UpVector)
    end

    local function AddRims()
        for Object, Properties in Library.Registry do
            local Bound = Properties.BackgroundTransparency
            if (Bound == "PanelTransparency" or Bound == "ControlTransparency")
                and Object:IsA("GuiObject") and Object:FindFirstChildOfClass("UICorner")
                and not Object:GetAttribute("PlutoRim") then
                Object:SetAttribute("PlutoRim", true)
                table.insert(AddedRims, Primitives.Rim(Object, 0.55))
            end
        end
    end

    Library.GlassSkin = function(Host: GuiObject)
        if GlassOn and GlassOptions.Liquid ~= false and Liquid.Supported then
            AddSkin(Host, {})
        end
    end

    local function BindGlass()
        if GlassBound then return end
        GlassBound = true
        local Name = "PlutoGlassUpdate"
        RunService:BindToRenderStep(Name, Enum.RenderPriority.Camera.Value + 1, function()
            UpdateWorldGlass()
            if not GlassOn or not Library.Toggled then return end
            -- the highlight on every edge follows the pointer
            local Mouse = Input.MousePosition()
            for Stroke in Library._Rims do
                local Parent = Stroke.Parent :: any
                local Gradient = Stroke:FindFirstChildOfClass("UIGradient")
                if Gradient and Parent and Parent:IsA("GuiObject") and Parent.Visible then
                    local Offset = Mouse - (Parent.AbsolutePosition + Parent.AbsoluteSize / 2)
                    if Offset.Magnitude > 1 then
                        Gradient.Rotation = math.deg(math.atan2(-Offset.Y, -Offset.X))
                    end
                end
            end
        end)
        Library:OnUnload(function()
            pcall(RunService.UnbindFromRenderStep, RunService, Name)
            RemoveWorldGlass()
            RemoveLiquid()
        end)
    end

    -- Library:SetGlass(true, { Transparency = 0.45, Liquid = true, Backdrop = true, Refraction = true, Frost = true })
    function Library:SetGlass(Enabled: boolean, Options: { [string]: any }?)
        local Window = Library.Window
        assert(Window, "Create the window before calling SetGlass")
        GlassOptions = Options or {}
        local Scheme = Library.Scheme

        if Enabled and not GlassOn then
            Before = {
                Window = Scheme.WindowTransparency,
                Panel = Scheme.PanelTransparency,
                Control = Scheme.ControlTransparency,
                Shadow = Library.ShowShadow,
                Radius = Library.CornerRadius,
            }
        end
        local WasOn = GlassOn
        GlassOn = Enabled == true
        RemoveWorldGlass()
        RemoveLiquid()

        if GlassOn then
            local Amount = math.clamp(GlassOptions.Transparency or 0.45, 0.1, 0.75)
            Scheme.WindowTransparency = Amount
            Scheme.PanelTransparency = math.min(Amount + 0.2, 0.85)
            Scheme.ControlTransparency = math.min(Amount + 0.05, 0.7)
            Library:SetShadow(false) -- a shadow behind clear glass just turns it grey
            Library:SetCornerRadius(20)
            Library:SetLiquidGlass(true)
            AddRims()
            if Sheen then Sheen.Visible = true end
            if not Sheen then
                local Light = New("Frame", {
                    Name = "GlassSheen",
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    Size = UDim2.fromScale(1, 1),
                    Active = false,
                    ZIndex = 1,
                    Parent = Window.Shell,
                })
                Create.Corner(Light, 20)
                New("UIGradient", {
                    Rotation = 65,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0.84),
                        NumberSequenceKeypoint.new(0.3, 0.97),
                        NumberSequenceKeypoint.new(0.75, 1),
                        NumberSequenceKeypoint.new(1, 0.93),
                    }),
                    Parent = Light,
                })
                Sheen = Light
            end
            BindGlass()

            if GlassOptions.Liquid ~= false and Liquid.Supported then
                local Backdrop = GlassOptions.Backdrop ~= false
                AddSkin(Window.Shell, {
                    Scaled = true,
                    Backdrop = Backdrop,
                    Opacity = 1 - Amount * 0.6,
                    -- only hide the old window fill once the glass is really there
                    OnFirstDraw = if Backdrop then function()
                        Scheme.WindowTransparency = 1
                        if Sheen then Sheen.Visible = false end
                        Theme.Refresh()
                    end else nil,
                })
                local Toolbar = Library.ScreenGui:FindFirstChild("Toolbar")
                if Toolbar then
                    (Toolbar :: GuiObject).BackgroundTransparency = 0.7
                    AddSkin(Toolbar :: GuiObject, { Sibling = true })
                end
                StartBlob(Window)
            end
        elseif WasOn then
            Scheme.WindowTransparency = Before.Window
            Scheme.PanelTransparency = Before.Panel
            Scheme.ControlTransparency = Before.Control
            Library:SetShadow(Before.Shadow)
            Library:SetCornerRadius(Before.Radius)
            for _, Stroke in AddedRims do
                if Stroke.Parent then
                    Stroke.Parent:SetAttribute("PlutoRim", nil)
                    Stroke:Destroy()
                end
            end
            table.clear(AddedRims)
            if Sheen then Sheen:Destroy(); Sheen = nil end
        end
        Theme.Refresh()
    end

    ----------------------------------------------------------------------------
    -- Compact mode: tighter gaps and shorter rows. Call after building the UI,
    -- and again after adding more elements.
    ----------------------------------------------------------------------------
    local Originals: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

    local function Tight(Value: UDim, Factor: number): UDim
        return UDim.new(Value.Scale, math.floor(Value.Offset * Factor + 0.5))
    end

    function Library:SetCompact(Enabled: boolean)
        local Window = Library.Window
        assert(Window, "Create the window before calling SetCompact")
        Library.Compact = Enabled == true
        for _, Object in Window.MainFrame:GetDescendants() do
            if Object:IsA("UIListLayout") and Object.FillDirection == Enum.FillDirection.Vertical then
                Originals[Object] = Originals[Object] or { Padding = Object.Padding }
                Object.Padding = if Library.Compact then Tight(Originals[Object].Padding, 0.4) else Originals[Object].Padding
            elseif Object:IsA("UIPadding") then
                Originals[Object] = Originals[Object] or { Top = Object.PaddingTop, Bottom = Object.PaddingBottom }
                local Old = Originals[Object]
                Object.PaddingTop = if Library.Compact then Tight(Old.Top, 0.5) else Old.Top
                Object.PaddingBottom = if Library.Compact then Tight(Old.Bottom, 0.5) else Old.Bottom
            elseif Object:IsA("GuiObject") then
                local Cut = if string.find(Object.Name, "^Toggle_") then 5
                    elseif Object.Name == "ButtonRow" then 6
                    elseif string.find(Object.Name, "^SideTab_") then 6
                    else 0
                if Cut > 0 then
                    Originals[Object] = Originals[Object] or { Size = Object.Size }
                    local Old: UDim2 = Originals[Object].Size
                    Object.Size = if Library.Compact
                        then UDim2.new(Old.X.Scale, Old.X.Offset, Old.Y.Scale, Old.Y.Offset - Cut)
                        else Old
                end
            end
        end
        local function Reflow()
            for _, Tab in Window._Tabs do
                Tab:Resize()
                for _, Sub in Tab.SubTabs do
                    Sub:Resize()
                end
            end
        end
        task.defer(Reflow)
        task.delay(0.05, Reflow)
    end

    ----------------------------------------------------------------------------
    -- Elements: Graph, Console, Table
    ----------------------------------------------------------------------------
    local function Element(Groupbox: any, Kind: string, Text: string, Height: number): (any, Frame)
        local Holder = New("Frame", {
            Name = Kind,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Height + 18),
            ZIndex = (Groupbox.Container.ZIndex or 1) + 1,
            Parent = Groupbox.Container,
        })
        local Title = New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            Text = Text,
            FontFace = "FontSemi",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        local Body = New("Frame", {
            Position = UDim2.fromOffset(0, 18),
            Size = UDim2.new(1, 0, 0, Height),
            BackgroundColor3 = "MainColor",
            BackgroundTransparency = 0.35,
            ClipsDescendants = true,
            ZIndex = Holder.ZIndex + 1,
            Parent = Holder,
        })
        Create.Corner(Body, 8)

        local Obj = { Type = Kind, Text = Text, Holder = Holder, TextLabel = Title, Visible = true, Destroyed = false }
        function Obj:SetVisible(Visible: boolean)
            Obj.Visible = Visible == true
            Holder.Visible = Obj.Visible
            if Groupbox.Resize then Groupbox:Resize() end
        end
        function Obj:Destroy()
            if Obj.Destroyed then return end
            Obj.Destroyed = true
            Holder:Destroy()
            local Index = table.find(Groupbox.Elements, Obj)
            if Index then table.remove(Groupbox.Elements, Index) end
            if Groupbox.Resize then Groupbox:Resize() end
        end
        table.insert(Groupbox.Elements, Obj)
        task.defer(function()
            if not Obj.Destroyed and Groupbox.Resize then Groupbox:Resize() end
        end)
        return Obj, Body
    end

    function Methods:AddGraph(Info: { [string]: any }?)
        local Config = Info or {}
        local Title = Config.Text or "Graph"
        local Obj, Body = Element(self, "Graph", Title, Config.Height or 80)
        local Count = math.clamp(Config.Points or 40, 2, 120)
        local Values: { number } = {}
        local Lines: { Frame } = {}

        local function Draw()
            if Obj.Destroyed then return end
            local Scale = math.max(0.01, Library.DPIScale)
            local Width = Body.AbsoluteSize.X / Scale
            local Height = Body.AbsoluteSize.Y / Scale
            local Low = Config.Min or math.huge
            local High = Config.Max or -math.huge
            for _, Value in Values do
                if not Config.Min then Low = math.min(Low, Value) end
                if not Config.Max then High = math.max(High, Value) end
            end
            local Span = math.max(High - Low, 1e-6)
            local function Point(Index: number): Vector2
                local Ratio = math.clamp((Values[Index] - Low) / Span, 0, 1)
                return Vector2.new((Index - 1) / (Count - 1) * Width, Height - 4 - Ratio * (Height - 8))
            end
            for Index = 1, Count - 1 do
                local Line = Lines[Index]
                if Index < #Values then
                    if not Line then
                        Line = New("Frame", {
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundColor3 = "AccentColor",
                            ZIndex = Body.ZIndex + 1,
                            Parent = Body,
                        })
                        Lines[Index] = Line
                    end
                    local A, B = Point(Index), Point(Index + 1)
                    local Diff = B - A
                    Line.Position = UDim2.fromOffset((A.X + B.X) / 2, (A.Y + B.Y) / 2)
                    Line.Size = UDim2.fromOffset(Diff.Magnitude + 1, 2)
                    Line.Rotation = math.deg(math.atan2(Diff.Y, Diff.X))
                    Line.Visible = true
                elseif Line then
                    Line.Visible = false
                end
            end
        end

        function Obj:Push(Value: number)
            local Number = tonumber(Value)
            if not Number then return end
            table.insert(Values, Number)
            if #Values > Count then table.remove(Values, 1) end
            Obj.TextLabel.Text = Title .. "  " .. tostring(Util.Round(Number, 1)) .. (Config.Suffix or "")
            if Input.IsVisible(Body) then Draw() end
        end

        Body:GetPropertyChangedSignal("AbsoluteSize"):Connect(Draw)

        if typeof(Config.Source) == "function" then
            task.spawn(function()
                while not Obj.Destroyed and not Library.Unloaded do
                    local Ok, Value = pcall(Config.Source)
                    if Ok then Obj:Push(Value) end
                    task.wait(math.max(0.05, Config.Interval or 0.5))
                end
            end)
        end
        return Obj
    end

    function Methods:AddConsole(Info: { [string]: any }?)
        local Config = Info or {}
        local Obj, Body = Element(self, "Console", Config.Text or "Console", Config.Height or 130)
        local Scroll = New("ScrollingFrame", {
            Position = UDim2.fromOffset(6, 4),
            Size = UDim2.new(1, -12, 1, -8),
            ZIndex = Body.ZIndex + 1,
            Parent = Body,
        })
        Create.List(Scroll, Enum.FillDirection.Vertical, 2)

        local Colors = { info = "FontColor", success = "GreenColor", error = "RedColor", accent = "AccentColor" }
        local Lines: { TextLabel } = {}
        local Order = 0

        function Obj:Log(Message: any, Kind: string?)
            if Obj.Destroyed then return end
            Order += 1
            local Line = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.new(1, 0, 0, 0),
                RichText = false,
                Text = os.date("%H:%M:%S") .. "  " .. tostring(Message),
                TextColor3 = Colors[Kind or "info"] or "FontColor",
                TextSize = 11,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = Order,
                ZIndex = Body.ZIndex + 2,
                Parent = Scroll,
            })
            table.insert(Lines, Line)
            if #Lines > (Config.MaxLines or 100) then
                table.remove(Lines, 1):Destroy()
            end
            task.defer(function()
                if Scroll.Parent then
                    Scroll.CanvasPosition = Vector2.new(0, 1e6)
                end
            end)
        end

        function Obj:Clear()
            for _, Line in Lines do
                Line:Destroy()
            end
            table.clear(Lines)
        end
        return Obj
    end

    function Methods:AddTable(Info: { [string]: any }?)
        local Config = Info or {}
        local Columns = Config.Columns or { "Name", "Value" }
        local Obj, Body = Element(self, "Table", Config.Text or "Table", Config.Height or 140)
        local Rows = table.clone(Config.Rows or {})
        local SortColumn: number? = nil
        local Ascending = true
        local Width = 1 / math.max(1, #Columns)

        local Header = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            ZIndex = Body.ZIndex + 1,
            Parent = Body,
        })
        local Scroll = New("ScrollingFrame", {
            Position = UDim2.fromOffset(0, 24),
            Size = UDim2.new(1, 0, 1, -24),
            ZIndex = Body.ZIndex + 1,
            Parent = Body,
        })
        Create.List(Scroll, Enum.FillDirection.Vertical, 0)

        local function Render()
            for _, Child in Scroll:GetChildren() do
                if Child:IsA("Frame") then
                    Child:Destroy()
                end
            end
            local Sorted = table.clone(Rows)
            if SortColumn then
                table.sort(Sorted, function(A, B)
                    local X, Y = A[SortColumn], B[SortColumn]
                    if not Ascending then X, Y = Y, X end
                    if typeof(X) == "number" and typeof(Y) == "number" then
                        return X < Y
                    end
                    return tostring(X) < tostring(Y)
                end)
            end
            for Order, Data in Sorted do
                local Row = New("Frame", {
                    BackgroundColor3 = "PanelColor",
                    BackgroundTransparency = if Order % 2 == 0 then 0.5 else 1,
                    Size = UDim2.new(1, 0, 0, 22),
                    LayoutOrder = Order,
                    ZIndex = Body.ZIndex + 2,
                    Parent = Scroll,
                })
                for Column = 1, #Columns do
                    New("TextLabel", {
                        Position = UDim2.new((Column - 1) * Width, 6, 0, 0),
                        Size = UDim2.new(Width, -8, 1, 0),
                        RichText = false,
                        Text = tostring(if Data[Column] == nil then "" else Data[Column]),
                        TextSize = 11,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = Body.ZIndex + 3,
                        Parent = Row,
                    })
                end
            end
        end

        for Column, Name in Columns do
            local Button = New("TextButton", {
                Position = UDim2.new((Column - 1) * Width, 6, 0, 0),
                Size = UDim2.new(Width, -8, 1, 0),
                Text = tostring(Name),
                FontFace = "FontBold",
                TextColor3 = "MutedColor",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = Body.ZIndex + 2,
                Parent = Header,
            })
            Button.Activated:Connect(function()
                Ascending = if SortColumn == Column then not Ascending else true
                SortColumn = Column
                Render()
            end)
        end

        function Obj:SetRows(NewRows: { { any } })
            Rows = table.clone(NewRows)
            Render()
        end

        Render()
        return Obj
    end

    return {}
end

__MODULES["init"] = function()
    --[[
        Pluto Library v2.0 — Entrypoint
        Modern cosmic-midnight modular Roblox UI library featuring Grouped Sidebar,
        Breadcrumbs, Horizontal Page Strip, 3-Column Expandable Masonry Modules,
        Nested Groupboxes, Icon Grid Dropdowns, Top-Slide Blurred Loading Card,
        Native UIBlur, Split-Column HUD Suite, DraggableLabel HUD, and full
        Obsidian / ThemeManager / SaveManager compatibility.
    ]]

    -- Core
    local Services = __require("core/Services")
    local Library = __require("core/Context")
    local Util = __require("core/Util")

    -- Theme & Animation
    local Theme = __require("theme/Theme")
    __require("anim/Animator")

    -- Rendering & Overlays
    local Screen = __require("render/Screen")
    __require("render/Create")
    __require("render/Icons")
    __require("render/Primitives")
    local Popup = __require("overlay/Popup")
    local Tooltip = __require("overlay/Tooltip")
    local Cursor = __require("overlay/Cursor")
    local Notify = __require("overlay/Notify")
    __require("overlay/Dialog")
    __require("overlay/Loading")

    -- Elements & Containers
    __require("elements/Addons")
    __require("containers/BaseContainer")

    -- Window & Features
    __require("window/Drag")
    __require("window/Tab")
    __require("window/Window")
    __require("features/Search")
    __require("features/HUD")
    local KeybindList = __require("features/KeybindList")
    __require("features/PlutoLoading")
    __require("features/DraggableLabel")
    __require("features/SettingsTab")
    __require("features/Floats")
    __require("features/MobileToggle")
    __require("features/Config")
    __require("features/Presets")
    __require("features/Extras")

    -- Initialize ScreenGui & Split-Column Keybinds HUD
    Screen.Init()
    KeybindList.Init()

    --// Global Library lifecycle helpers \\--
    function Library:GiveSignal(Connection: RBXScriptConnection)
        if typeof(Connection) == "RBXScriptConnection" then
            table.insert(Library.Signals, Connection)
        end
        return Connection
    end

    function Library:OnUnload(Callback: () -> ())
        if typeof(Callback) == "function" then
            table.insert(Library.UnloadSignals, Callback)
        end
    end

    function Library:SafeCallback(Callback: any, ...: any)
        return Util.SafeCall(Callback, ...)
    end

    function Library:SetBackgroundImage(Image: any, Transparency: number?)
        Library.Scheme.BackgroundImage = Image or ""
        if Library.Window and Library.Window.SetBackgroundImage then
            Library.Window:SetBackgroundImage(Image, Transparency)
        end
    end

    function Library:Unload()
        if Library.Unloaded then
            return
        end
        Library.Unloaded = true

        Cursor.SetEnabled(false)
        Popup.CloseAll()
        Tooltip.Hide()
        Notify.ClearAll()

        for Index = #Library.Signals, 1, -1 do
            local Conn = table.remove(Library.Signals, Index)
            if Conn and Conn.Connected then
                Conn:Disconnect()
            end
        end

        for Index = 1, #Library.UnloadSignals do
            local Cb = Library.UnloadSignals[Index]
            if Cb then
                Util.SafeCall(Cb)
            end
        end
        table.clear(Library.UnloadSignals)

        if Library.ActiveLoading and not Library.ActiveLoading.Destroyed then
            Library.ActiveLoading:Destroy()
        end
        if Library.ActiveDialog and not Library.ActiveDialog.Destroyed then
            Library.ActiveDialog:Dismiss()
        end
        if Library.KeybindMenu then
            Library.KeybindMenu:Destroy()
        end
        Theme.DestroyBlur()

        for _, Win in Library.Windows do
            if Win.Maid then
                Win.Maid:Clean()
            end
        end
        if Library.ScreenGui then
            Library.ScreenGui:Destroy()
        end

        table.clear(Library.Registry)
        table.clear(Library.Toggles)
        table.clear(Library.Options)
        table.clear(Library.Labels)
        table.clear(Library.Buttons)
        table.clear(Library.Modules)
        table.clear(Library.Tabs)
        table.clear(Library.KeyPickers)
        table.clear(Library.DependencyBoxes)
        table.clear(Library.Windows)

        Library.ScreenGui = nil
        Library.Window = nil
        Library.Toggle = function() end

        Services.getgenv().Library = nil
    end

    Services.getgenv().Library = Library
    return Library
end

return __require("init")
