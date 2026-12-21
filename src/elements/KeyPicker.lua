--[[
    elements/KeyPicker
    Keybind addon attachable to Toggles, Labels and Buttons.
    Supports keyboard keys, mouse buttons (MB1/MB2/MB3), modifier combos,
    whitelist/blacklist filters, modes (Toggle / Hold / Always / Press),
    SyncToggleState, right-click mode menu and live KeybindList sync.
]]

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Primitives = require("render/Primitives")
local Popup = require("overlay/Popup")
local Theme = require("theme/Theme")
local Animator = require("anim/Animator")
local Input = require("core/Input")
local Util = require("core/Util")
local Maid = require("core/Maid")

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
