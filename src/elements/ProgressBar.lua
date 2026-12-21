--[[
    elements/ProgressBar
    Frosted liquid-glass progress / telemetry bar with smooth animated fill,
    percentage or custom value caption, optional custom color and live updates.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Util = require("core/Util")
local Maid = require("core/Maid")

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
