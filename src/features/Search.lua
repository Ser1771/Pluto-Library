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

local Library = require("core/Context")
local Create = require("render/Create")
local Theme = require("theme/Theme")
local Util = require("core/Util")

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
