--[[
    elements/Segmented
    Signature Zen Segmented Mode Selector ("Legit | Rage | Custom").
    Supports optional two-line Description, Disabled state, and instant
    crimson-accent active pill highlighting.
]]

local Library = require("core/Context")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Tooltip = require("overlay/Tooltip")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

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
