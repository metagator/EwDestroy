local ADDON = EwDestroy

local function CreateSectionTitle(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

local function CreateLabel(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

local ewCheckboxIndex = 0

local function CreateCheckbox(parent, label, x, y, getter, setter)
    ewCheckboxIndex = ewCheckboxIndex + 1
    local cbName = "EwDestroyOptionCheckbox" .. ewCheckboxIndex
    local cb = CreateFrame("CheckButton", cbName, parent, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", x, y)
    local textRegion = cb.Text or _G[cbName .. "Text"]
    if textRegion then
        textRegion:SetText(label)
    end
    cb:SetChecked(getter())
    cb:SetScript("OnClick", function(self)
        setter(self:GetChecked() and true or false)
        ADDON:RefreshAll()
    end)
    cb.RefreshValue = function(self)
        self:SetChecked(getter())
    end
    return cb
end

local function CreateButton(parent, width, height, text, x, y, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height)
    btn:SetPoint("TOPLEFT", x, y)
    btn:SetText(text)
    btn:SetScript("OnClick", onClick)
    return btn
end

local function CreateDropdown(parent, labelText, x, y, items, getter, setter)
    local label = CreateLabel(parent, labelText, x, y)
    local frame = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    frame:SetPoint("TOPLEFT", x - 16, y - 18)

    UIDropDownMenu_SetWidth(frame, 160)
    UIDropDownMenu_Initialize(frame, function(self, level)
        for _, infoData in ipairs(items) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = infoData.text
            info.checked = getter() == infoData.value
            info.func = function()
                setter(infoData.value)
                UIDropDownMenu_SetSelectedValue(frame, infoData.value)
                UIDropDownMenu_SetText(frame, infoData.text)
                ADDON:RefreshAll()
            end
            info.value = infoData.value
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    frame.RefreshValue = function(self)
        local current = getter()
        for _, infoData in ipairs(items) do
            if infoData.value == current then
                UIDropDownMenu_SetSelectedValue(frame, current)
                UIDropDownMenu_SetText(frame, infoData.text)
                break
            end
        end
    end

    frame:RefreshValue()
    return frame, label
end

function ADDON:CreateOptionsPanel()
    local panel = CreateFrame("Frame", "EwDestroyOptionsPanel", InterfaceOptionsFramePanelContainer)
    self.optionsPanel = panel
    panel.name = "EwDestroy"

    panel.title = CreateSectionTitle(panel, "EwDestroy", 16, -16)
    panel.subtitle = CreateLabel(panel, "Self-branded 3.3.5 destroy helper for disenchanting, milling, and prospecting.", 16, -44)

    panel.displayTitle = CreateSectionTitle(panel, "Display", 16, -82)
    panel.behaviorTitle = CreateSectionTitle(panel, "Behavior", 16, -220)
    panel.utilityTitle = CreateSectionTitle(panel, "Utility", 16, -356)

    panel.controls = {}

    local themeDrop = CreateDropdown(panel, "Theme", 16, -108, {
        { text = "Black ElvUI Style", value = "dark" },
        { text = "WoW UI Gold", value = "wow" },
    }, function() return ADDON.db.theme end, function(value) ADDON.db.theme = value end)
    table.insert(panel.controls, themeDrop)

    local scaleSlider = CreateFrame("Slider", "EwDestroyScaleSlider", panel, "OptionsSliderTemplate")
    scaleSlider:SetPoint("TOPLEFT", 16, -152)
    scaleSlider:SetWidth(220)
    scaleSlider:SetMinMaxValues(0.8, 1.4)
    scaleSlider:SetValueStep(0.05)
    if scaleSlider.SetObeyStepOnDrag then scaleSlider:SetObeyStepOnDrag(true) end
    _G[scaleSlider:GetName() .. "Low"]:SetText("0.8")
    _G[scaleSlider:GetName() .. "High"]:SetText("1.4")
    scaleSlider:SetScript("OnValueChanged", function(self, value)
        value = math.floor((value / 0.05) + 0.5) * 0.05
        ADDON.db.scale = value
        _G[self:GetName() .. "Text"]:SetText(string.format("Window Scale: %.2f", value))
        ADDON:RefreshAll()
    end)
    scaleSlider.RefreshValue = function(self)
        self:SetValue(ADDON.db.scale)
        _G[self:GetName() .. "Text"]:SetText(string.format("Window Scale: %.2f", ADDON.db.scale))
    end
    table.insert(panel.controls, scaleSlider)

    local rowsSlider = CreateFrame("Slider", "EwDestroyRowsSlider", panel, "OptionsSliderTemplate")
    rowsSlider:SetPoint("TOPLEFT", 270, -152)
    rowsSlider:SetWidth(220)
    rowsSlider:SetMinMaxValues(5, 14)
    rowsSlider:SetValueStep(1)
    if rowsSlider.SetObeyStepOnDrag then rowsSlider:SetObeyStepOnDrag(true) end
    _G[rowsSlider:GetName() .. "Low"]:SetText("5")
    _G[rowsSlider:GetName() .. "High"]:SetText("14")
    rowsSlider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value + 0.5)
        ADDON.db.rows = value
        _G[self:GetName() .. "Text"]:SetText("Visible Rows: " .. value)
        ADDON:RefreshAll()
    end)
    rowsSlider.RefreshValue = function(self)
        self:SetValue(ADDON.db.rows)
        _G[self:GetName() .. "Text"]:SetText("Visible Rows: " .. ADDON.db.rows)
    end
    table.insert(panel.controls, rowsSlider)

    table.insert(panel.controls, CreateCheckbox(panel, "Auto show window when destroyable items are found", 16, -248,
        function() return ADDON.db.autoShow end,
        function(value) ADDON.db.autoShow = value end))

    table.insert(panel.controls, CreateCheckbox(panel, "Auto combine partial 5-stacks before scanning", 16, -278,
        function() return ADDON.db.autoStack end,
        function(value) ADDON.db.autoStack = value end))

    table.insert(panel.controls, CreateCheckbox(panel, "Include soulbound items in scan", 16, -308,
        function() return ADDON.db.includeSoulbound end,
        function(value) ADDON.db.includeSoulbound = value end))

    local qualityDrop = CreateDropdown(panel, "Max disenchant quality", 270, -248, {
        { text = "Uncommon", value = 2 },
        { text = "Rare", value = 3 },
        { text = "Epic", value = 4 },
    }, function() return ADDON.db.deMaxQuality end, function(value) ADDON.db.deMaxQuality = value end)
    table.insert(panel.controls, qualityDrop)

    local historySlider = CreateFrame("Slider", "EwDestroyHistorySlider", panel, "OptionsSliderTemplate")
    historySlider:SetPoint("TOPLEFT", 270, -304)
    historySlider:SetWidth(220)
    historySlider:SetMinMaxValues(1, 14)
    historySlider:SetValueStep(1)
    if historySlider.SetObeyStepOnDrag then historySlider:SetObeyStepOnDrag(true) end
    _G[historySlider:GetName() .. "Low"]:SetText("1")
    _G[historySlider:GetName() .. "High"]:SetText("14")
    historySlider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value + 0.5)
        ADDON.db.historyDays = value
        _G[self:GetName() .. "Text"]:SetText("Keep history for days: " .. value)
        ADDON:RefreshAll()
    end)
    historySlider.RefreshValue = function(self)
        self:SetValue(ADDON.db.historyDays)
        _G[self:GetName() .. "Text"]:SetText("Keep history for days: " .. ADDON.db.historyDays)
    end
    table.insert(panel.controls, historySlider)

    panel.resetButton = CreateButton(panel, 140, 24, "Reset Window Position", 16, -388, function()
        ADDON:ResetPosition()
        ADDON:RefreshAll(true)
    end)
    panel.clearIgnoreButton = CreateButton(panel, 140, 24, "Clear Ignored Items", 166, -388, function()
        ADDON:UnignoreAll()
    end)
    panel.openButton = CreateButton(panel, 140, 24, "Open EwDestroy", 316, -388, function()
        ADDON:ToggleMainFrame(true)
    end)

    panel:SetScript("OnShow", function(self)
        for _, control in ipairs(self.controls) do
            if control.RefreshValue then
                control:RefreshValue()
            end
        end
    end)

    InterfaceOptions_AddCategory(panel)
end

function ADDON:RefreshOptionsFrame()
    if self.optionsPanel and self.optionsPanel:IsShown() and self.optionsPanel:GetScript("OnShow") then
        self.optionsPanel:GetScript("OnShow")(self.optionsPanel)
    end
end
