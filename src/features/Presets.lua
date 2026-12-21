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

local Library = require("core/Context")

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
