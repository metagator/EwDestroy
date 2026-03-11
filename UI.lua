local ADDON = EwDestroy

local themes = {
    dark = {
        bg = { 0.05, 0.06, 0.08, 0.96 },
        panel = { 0.09, 0.10, 0.13, 0.98 },
        inset = { 0.11, 0.12, 0.16, 0.98 },
        border = { 0.22, 0.24, 0.30, 1 },
        text = { 0.95, 0.96, 0.98, 1 },
        sub = { 0.70, 0.76, 0.84, 1 },
        accent = { 0.20, 0.74, 0.95, 1 },
        button = { 0.40, 0.09, 0.05, 0.95 },
        buttonHover = { 0.56, 0.13, 0.07, 0.98 },
        thumb = { 0.20, 0.22, 0.30, 1 },
    },
    wow = {
        bg = { 0.16, 0.11, 0.05, 0.96 },
        panel = { 0.20, 0.14, 0.07, 0.98 },
        inset = { 0.24, 0.17, 0.08, 0.98 },
        border = { 0.56, 0.42, 0.17, 1 },
        text = { 1.00, 0.92, 0.75, 1 },
        sub = { 0.88, 0.79, 0.58, 1 },
        accent = { 0.95, 0.79, 0.24, 1 },
        button = { 0.46, 0.20, 0.05, 0.95 },
        buttonHover = { 0.62, 0.29, 0.08, 0.98 },
        thumb = { 0.32, 0.20, 0.06, 1 },
    },
}

local VISIBLE_ROWS = 8
local ROW_HEIGHT = 22

local function SetBackdrop(frame, bg, border)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

local function MakeText(parent, template, text, anchor, rel, relPoint, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", template)
    fs:SetPoint(anchor, rel or parent, relPoint or anchor, x or 0, y or 0)
    fs:SetText(text or "")
    return fs
end

local function CreateHeaderButton(parent, label, width)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetWidth(width)
    btn:SetHeight(24)
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints(btn)
    btn.text = MakeText(btn, "GameFontNormalSmall", label, "CENTER", btn, "CENTER", 0, 0)
    btn:SetScript("OnMouseDown", function(self) self.text:SetPoint("CENTER", self, "CENTER", 1, -1) end)
    btn:SetScript("OnMouseUp", function(self) self.text:SetPoint("CENTER", self, "CENTER", 0, 0) end)
    btn:SetScript("OnEnter", function(self)
        if self.hoverColor then
            self.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
            self.bg:SetVertexColor(self.hoverColor[1], self.hoverColor[2], self.hoverColor[3], self.hoverColor[4])
        end
    end)
    btn:SetScript("OnLeave", function(self)
        if self.baseColor then
            self.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
            self.bg:SetVertexColor(self.baseColor[1], self.baseColor[2], self.baseColor[3], self.baseColor[4])
        end
    end)
    return btn
end

local function CreateRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, -24 - ((index - 1) * ROW_HEIGHT))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -26, -24 - ((index - 1) * ROW_HEIGHT))
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints(row)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetWidth(18)
    row.icon:SetHeight(18)
    row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)

    row.name = MakeText(row, "GameFontHighlightSmall", "", "LEFT", row, "LEFT", 30, 0)
    row.name:SetWidth(255)
    row.name:SetJustifyH("LEFT")

    row.mode = MakeText(row, "GameFontNormalSmall", "", "LEFT", row, "LEFT", 296, 0)
    row.mode:SetWidth(92)
    row.mode:SetJustifyH("CENTER")

    row.stack = MakeText(row, "GameFontNormalSmall", "", "LEFT", row, "LEFT", 397, 0)
    row.stack:SetWidth(48)
    row.stack:SetJustifyH("CENTER")

    row.uses = MakeText(row, "GameFontNormalSmall", "", "LEFT", row, "LEFT", 451, 0)
    row.uses:SetWidth(48)
    row.uses:SetJustifyH("CENTER")

    row:SetScript("OnEnter", function(self)
        if not self.itemLink then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.itemLink)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Right-click to ignore", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" and self.itemString then
            ADDON:IgnoreItem(self.itemString)
        end
    end)

    return row
end

function ADDON:UpdateScrollBar(total)
    local frame = self.mainFrame
    if not frame then return end
    local maxOffset = math.max(0, (total or 0) - VISIBLE_ROWS)
    local offset = math.max(0, math.min(self.db.scrollOffset or 0, maxOffset))
    self.db.scrollOffset = offset

    frame.scrollUp:Enable()
    frame.scrollDown:Enable()
    if offset <= 0 then frame.scrollUp:Disable() end
    if offset >= maxOffset then frame.scrollDown:Disable() end

    local trackHeight = frame.scrollTrack:GetHeight() or 1
    local thumbHeight
    if total <= 0 then
        thumbHeight = trackHeight
    else
        thumbHeight = math.max(24, math.floor(trackHeight * math.min(1, VISIBLE_ROWS / total)))
    end
    frame.scrollThumb:SetHeight(thumbHeight)

    local range = math.max(0, trackHeight - thumbHeight)
    local y = 0
    if maxOffset > 0 and range > 0 then
        y = -math.floor((offset / maxOffset) * range + 0.5)
    end
    frame.scrollThumb:ClearAllPoints()
    frame.scrollThumb:SetPoint("TOP", frame.scrollTrack, "TOP", 0, y)
end

function ADDON:ScrollList(delta)
    local total = #(self.lastList or {})
    local maxOffset = math.max(0, total - VISIBLE_ROWS)
    self.db.scrollOffset = math.max(0, math.min((self.db.scrollOffset or 0) + delta, maxOffset))
    self:RefreshUI(false)
end

function ADDON:ApplyTheme()
    local frame = self.mainFrame
    if not frame then return end
    local theme = themes[self.db.theme] or themes.dark

    SetBackdrop(frame, theme.bg, theme.border)
    SetBackdrop(frame.header, theme.panel, theme.border)
    SetBackdrop(frame.listFrame, theme.inset, theme.border)
    SetBackdrop(frame.footer, theme.panel, theme.border)
    SetBackdrop(frame.scrollTrack, theme.inset, theme.border)
    SetBackdrop(frame.scrollThumb, theme.thumb, theme.border)

    frame.title:SetTextColor(theme.text[1], theme.text[2], theme.text[3], theme.text[4])
    frame.subtitle:SetTextColor(theme.accent[1], theme.accent[2], theme.accent[3], theme.accent[4])
    frame.note:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])
    frame.countText:SetTextColor(theme.text[1], theme.text[2], theme.text[3], theme.text[4])
    frame.helpText:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])
    frame.headItem:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])
    frame.headMode:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])
    frame.headStack:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])
    frame.headUses:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])

    for _, btn in ipairs({ frame.themeButton, frame.closeButton, frame.scrollUp, frame.scrollDown, frame.refreshButton, frame.destroyButton }) do
        btn.baseColor = theme.button
        btn.hoverColor = theme.buttonHover
        if btn.bg then
            btn.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
            btn.bg:SetVertexColor(theme.button[1], theme.button[2], theme.button[3], theme.button[4])
        end
        if btn.text then
            btn.text:SetTextColor(theme.text[1], theme.text[2], theme.text[3], theme.text[4])
        end
    end

    for _, row in ipairs(frame.rows) do
        row.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        row.bg:SetVertexColor(theme.panel[1], theme.panel[2], theme.panel[3], 0.70)
        row.name:SetTextColor(theme.text[1], theme.text[2], theme.text[3], theme.text[4])
        row.mode:SetTextColor(theme.accent[1], theme.accent[2], theme.accent[3], theme.accent[4])
        row.stack:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])
        row.uses:SetTextColor(theme.sub[1], theme.sub[2], theme.sub[3], theme.sub[4])
    end
end

function ADDON:CreateMainFrame()
    local frame = CreateFrame("Frame", "EwDestroyMainFrame", UIParent)
    self.mainFrame = frame
    frame:SetWidth(540)
    frame:SetHeight(372)
    frame:SetPoint(self.db.point, UIParent, self.db.point, self.db.x, self.db.y)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("HIGH")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, _, x, y = self:GetPoint(1)
        ADDON.db.point, ADDON.db.x, ADDON.db.y = point, math.floor(x), math.floor(y)
    end)

    frame.header = CreateFrame("Frame", nil, frame)
    frame.header:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -8)
    frame.header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -8)
    frame.header:SetHeight(76)

    frame.title = MakeText(frame.header, "GameFontHighlightLarge", "EwDestroy", "TOPLEFT", frame.header, "TOPLEFT", 12, -10)
    frame.subtitle = MakeText(frame.header, "GameFontNormal", "Disenchanting, milling, prospecting", "TOPLEFT", frame.header, "TOPLEFT", 12, -30)
    frame.note = MakeText(frame.header, "GameFontNormalSmall", "Right-click any row to ignore it.", "TOPLEFT", frame.header, "TOPLEFT", 12, -52)

    frame.closeButton = CreateHeaderButton(frame.header, "X", 24)
    frame.closeButton:SetPoint("TOPRIGHT", frame.header, "TOPRIGHT", -8, -8)
    frame.closeButton:SetScript("OnClick", function() ADDON.db.hidden = true frame:Hide() end)

    frame.themeButton = CreateHeaderButton(frame.header, "Theme", 58)
    frame.themeButton:SetPoint("RIGHT", frame.closeButton, "LEFT", -6, 0)
    frame.themeButton:SetScript("OnClick", function() ADDON:ToggleTheme() end)

    frame.listFrame = CreateFrame("Frame", nil, frame)
    frame.listFrame:SetPoint("TOPLEFT", frame.header, "BOTTOMLEFT", 0, -8)
    frame.listFrame:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -92)
    frame.listFrame:EnableMouseWheel(true)
    frame.listFrame:SetScript("OnMouseWheel", function(_, delta)
        if delta > 0 then ADDON:ScrollList(-1) else ADDON:ScrollList(1) end
    end)

    frame.headItem = MakeText(frame.listFrame, "GameFontNormalSmall", "Item", "TOPLEFT", frame.listFrame, "TOPLEFT", 8, -6)
    frame.headMode = MakeText(frame.listFrame, "GameFontNormalSmall", "Method", "TOPLEFT", frame.listFrame, "TOPLEFT", 304, -6)
    frame.headStack = MakeText(frame.listFrame, "GameFontNormalSmall", "Stack", "TOPLEFT", frame.listFrame, "TOPLEFT", 405, -6)
    frame.headUses = MakeText(frame.listFrame, "GameFontNormalSmall", "Uses", "TOPLEFT", frame.listFrame, "TOPLEFT", 458, -6)

    frame.rows = {}
    for i = 1, VISIBLE_ROWS do
        frame.rows[i] = CreateRow(frame.listFrame, i)
    end

    frame.scrollColumn = CreateFrame("Frame", nil, frame.listFrame)
    frame.scrollColumn:SetPoint("TOPRIGHT", frame.listFrame, "TOPRIGHT", -6, -26)
    frame.scrollColumn:SetPoint("BOTTOMRIGHT", frame.listFrame, "BOTTOMRIGHT", -6, 6)
    frame.scrollColumn:SetWidth(18)

    frame.scrollUp = CreateHeaderButton(frame.scrollColumn, "^", 18)
    frame.scrollUp:SetPoint("TOP", frame.scrollColumn, "TOP", 0, 0)
    frame.scrollUp:SetScript("OnClick", function() ADDON:ScrollList(-1) end)

    frame.scrollDown = CreateHeaderButton(frame.scrollColumn, "v", 18)
    frame.scrollDown:SetPoint("BOTTOM", frame.scrollColumn, "BOTTOM", 0, 0)
    frame.scrollDown:SetScript("OnClick", function() ADDON:ScrollList(1) end)

    frame.scrollTrack = CreateFrame("Frame", nil, frame.scrollColumn)
    frame.scrollTrack:SetPoint("TOP", frame.scrollUp, "BOTTOM", 0, -6)
    frame.scrollTrack:SetPoint("BOTTOM", frame.scrollDown, "TOP", 0, 6)
    frame.scrollTrack:SetWidth(10)

    frame.scrollThumb = CreateFrame("Button", nil, frame.scrollTrack)
    frame.scrollThumb:SetWidth(10)
    frame.scrollThumb:SetMovable(true)
    frame.scrollThumb:RegisterForDrag("LeftButton")
    frame.scrollThumb:EnableMouse(true)
    frame.scrollThumb:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        self:SetScript("OnUpdate", function(thumb)
            local _, y = GetCursorPosition()
            local scale = UIParent:GetScale() or 1
            y = y / scale
            local top = frame.scrollTrack:GetTop() or 0
            local bottom = frame.scrollTrack:GetBottom() or 0
            local thumbHeight = thumb:GetHeight() or 1
            local clamped = math.min(top, math.max(bottom + thumbHeight, y))
            local trackHeight = frame.scrollTrack:GetHeight() or 1
            local range = math.max(0, trackHeight - thumbHeight)
            local rel = math.max(0, math.min(range, top - clamped))
            local total = #(ADDON.lastList or {})
            local maxOffset = math.max(0, total - VISIBLE_ROWS)
            if maxOffset > 0 and range > 0 then
                ADDON.db.scrollOffset = math.floor((rel / range) * maxOffset + 0.5)
            else
                ADDON.db.scrollOffset = 0
            end
            ADDON:RefreshUI(false)
        end)
    end)
    frame.scrollThumb:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
    end)

    frame.footer = CreateFrame("Frame", nil, frame)
    frame.footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 8)
    frame.footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 8)
    frame.footer:SetHeight(64)

    frame.listFrame:SetPoint("BOTTOMLEFT", frame.footer, "TOPLEFT", 0, 8)
    frame.listFrame:SetPoint("BOTTOMRIGHT", frame.footer, "TOPRIGHT", 0, 8)

    frame.countText = MakeText(frame.footer, "GameFontNormalSmall", "Showing 0-0 of 0", "TOPLEFT", frame.footer, "TOPLEFT", 10, -12)
    frame.helpText = MakeText(frame.footer, "GameFontNormalSmall", "Use /ewd commands for help. /ewd clearignore clears ignored.", "TOPLEFT", frame.footer, "TOPLEFT", 10, -34)
    frame.helpText:SetWidth(300)
    frame.helpText:SetJustifyH("LEFT")

    frame.refreshButton = CreateHeaderButton(frame.footer, "Refresh", 62)
    frame.refreshButton:SetPoint("RIGHT", frame.footer, "RIGHT", -146, 2)
    frame.refreshButton:SetScript("OnClick", function() ADDON:RefreshUI(true) end)

    frame.destroyButton = CreateFrame("Button", "EwDestroyDestroyButton", frame.footer, "SecureActionButtonTemplate")
    frame.destroyButton:SetWidth(70)
    frame.destroyButton:SetHeight(24)
    frame.destroyButton.bg = frame.destroyButton:CreateTexture(nil, "BACKGROUND")
    frame.destroyButton.bg:SetAllPoints(frame.destroyButton)
    frame.destroyButton.text = MakeText(frame.destroyButton, "GameFontNormalSmall", "Destroy", "CENTER", frame.destroyButton, "CENTER", 0, 0)
    frame.destroyButton:SetPoint("RIGHT", frame.footer, "RIGHT", -70, 2)
    frame.destroyButton:SetAttribute("type1", "macro")
    frame.destroyButton:SetAttribute("macrotext1", "")
    frame.destroyButton:SetScript("PreClick", function(self)
        local macro = ADDON:PrepareNextDestroyMacro()
        self:SetAttribute("macrotext1", macro or "")
    end)
    frame.destroyButton:SetScript("OnEnter", frame.refreshButton:GetScript("OnEnter"))
    frame.destroyButton:SetScript("OnLeave", frame.refreshButton:GetScript("OnLeave"))
    frame.destroyButton:SetScript("OnMouseDown", frame.refreshButton:GetScript("OnMouseDown"))
    frame.destroyButton:SetScript("OnMouseUp", frame.refreshButton:GetScript("OnMouseUp"))

    frame:Hide()
    self:ApplyTheme()
end

function ADDON:RefreshUI(forceShow)
    if not self.mainFrame then return end
    local frame = self.mainFrame
    local list = self:BuildBagSummary()
    self.lastList = list

    local total = #list
    local maxOffset = math.max(0, total - VISIBLE_ROWS)
    local offset = math.max(0, math.min(self.db.scrollOffset or 0, maxOffset))
    self.db.scrollOffset = offset

    local shown = 0
    for i = 1, #frame.rows do
        local row = frame.rows[i]
        local item = list[i + offset]
        if item then
            shown = shown + 1
            row.itemString = item.itemString
            row.itemLink = item.itemLink
            row.icon:SetTexture(GetItemIcon(item.itemLink))
            row.name:SetText(item.itemLink)
            row.mode:SetText(item.mode)
            row.stack:SetText(item.count)
            row.uses:SetText(item.destroys)
            row:Show()
        else
            row.itemString = nil
            row.itemLink = nil
            row.icon:SetTexture(nil)
            row.name:SetText("")
            row.mode:SetText("")
            row.stack:SetText("")
            row.uses:SetText("")
            row:Hide()
        end
    end

    if total == 0 then
        frame.countText:SetText("Showing 0-0 of 0")
    else
        frame.countText:SetText(string.format("Showing %d-%d of %d", offset + 1, offset + shown, total))
    end

    frame.destroyButton:SetAlpha(total > 0 and 1 or 0.5)
    if total == 0 then
        frame.destroyButton:Disable()
        if forceShow then
            self:Print("Nothing destroyable found in your bags.")
        end
        if self.db.hidden then
            frame:Hide()
        elseif forceShow then
            frame:Show()
        end
    else
        frame.destroyButton:Enable()
        if forceShow and not self.db.hidden then
            frame:Show()
        end
    end

    self:UpdateScrollBar(total)
    self:ApplyTheme()
end
