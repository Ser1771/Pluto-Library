--[[
    features/KeybindList
    Zen Split-Column Floating Keybinds Card (exact Image 2 design):
      - Powered by HUD.CreateSplitCard: rounded outer 4 corners, tight sharp inner gap seams,
        top-center white glow strip, left icon column + right label/keybind column.
]]

local Library = require("core/Context")
local HUD = require("features/HUD")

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
