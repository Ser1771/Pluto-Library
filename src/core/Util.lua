--[[
    core/Util
    Pure helpers: validation, math, text, search matching, colours.
]]

local Library = require("core/Context")
local Services = require("core/Services")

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
