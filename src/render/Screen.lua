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

local Library = require("core/Context")
local Services = require("core/Services")
local Create = require("render/Create")
local Theme = require("theme/Theme")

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
