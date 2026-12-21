--[[
    render/Icons
    Resolves icon names (lucide via an online module), asset ids, rbxthumb and
    rbxasset urls into image data. Falls back to a text glyph when the icon
    module is unavailable so core chrome is never blank.
]]

local Library = require("core/Context")
local Create = require("render/Create")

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
