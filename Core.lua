local addonName = ...

EwDestroy = CreateFrame("Frame", "EwDestroyFrameRoot", UIParent)
local ADDON = EwDestroy

ADDON.spells = {
    disenchant = 13262,
    milling = 51005,
    prospecting = 31252,
}

ADDON.defaults = {
    point = "CENTER",
    x = 260,
    y = 0,
    theme = "dark",
    autoShow = false,
    autoStack = true,
    includeSoulbound = false,
    deMaxQuality = 4,
    hidden = true,
    scrollOffset = 0,
    ignored = {},
}

local qualityHex = {
    [0] = "9d9d9d",
    [1] = "ffffff",
    [2] = "1eff00",
    [3] = "0070dd",
    [4] = "a335ee",
    [5] = "ff8000",
    [6] = "e6cc80",
}

local scanTooltip
local mergeFrame = CreateFrame("Frame")
mergeFrame:Hide()

local function CopyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function GetDB()
    if type(EwDestroyDB) ~= "table" then EwDestroyDB = {} end
    CopyDefaults(EwDestroyDB, ADDON.defaults)
    return EwDestroyDB
end

function ADDON:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00c0ffEwDestroy|r: " .. tostring(msg))
end

local function CreateScanTooltip()
    if not scanTooltip then
        scanTooltip = CreateFrame("GameTooltip", "EwDestroyScanTooltip", UIParent, "GameTooltipTemplate")
        scanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    end
    return scanTooltip
end

local function HasTooltipText(bag, slot, targetText)
    local tip = CreateScanTooltip()
    tip:ClearLines()
    tip:SetBagItem(bag, slot)
    for i = 1, tip:NumLines() do
        local line = _G["EwDestroyScanTooltipTextLeft" .. i]
        if line and line:GetText() == targetText then
            return true
        end
    end
    return false
end

local function IsSoulbound(bag, slot)
    local tip = CreateScanTooltip()
    tip:ClearLines()
    tip:SetBagItem(bag, slot)
    for i = 1, tip:NumLines() do
        local line = _G["EwDestroyScanTooltipTextLeft" .. i]
        if line and line:GetText() == ITEM_SOULBOUND then
            return true
        end
    end
    return false
end

local function KnowsSpell(spellID)
    return IsSpellKnown and IsSpellKnown(spellID)
end

local function CanDE(itemID)
    if not itemID then return false end
    local _, _, q = GetItemInfo(itemID)
    if itemID and IsEquippableItem(itemID) and q and q >= 2 and q <= (ADDON.db.deMaxQuality or 4) then
        return true
    end
    return false
end

function ADDON:IsDestroyable(bag, slot, action)
    -- exact TSM-style tooltip scan for prospect/mill
    if action == "Prospectable" then
        return HasTooltipText(bag, slot, ITEM_PROSPECTABLE)
    elseif action == "Millable" then
        return HasTooltipText(bag, slot, ITEM_MILLABLE)
    end
    return false
end

function ADDON:BuildBagSummary()
    local results = {}
    local totals = {}

    for bag = 0, 4 do
        for slot = 1, GetContainerNumSlots(bag) do
            local itemID = GetContainerItemID(bag, slot)
            local itemLink = GetContainerItemLink(bag, slot)
            local _, count, locked = GetContainerItemInfo(bag, slot)
            if itemID and itemLink and count and count > 0 and not locked then
                local itemString = string.match(itemLink, "item[%-?%d:]+")
                if itemString and not self.db.ignored[itemString] then
                    local sb = IsSoulbound(bag, slot)
                    if not (sb and not self.db.includeSoulbound) then
                        if CanDE(itemID) and KnowsSpell(self.spells.disenchant) then
                            totals[itemString] = totals[itemString] or {
                                itemString = itemString,
                                itemLink = itemLink,
                                count = 0,
                                mode = "Disenchant",
                                perDestroy = 1,
                                spell = GetSpellInfo(self.spells.disenchant),
                                quality = select(3, GetItemInfo(itemID)) or 1,
                            }
                            totals[itemString].count = totals[itemString].count + count
                        elseif self:IsDestroyable(bag, slot, "Millable") and KnowsSpell(self.spells.milling) then
                            totals[itemString] = totals[itemString] or {
                                itemString = itemString,
                                itemLink = itemLink,
                                count = 0,
                                mode = "Mill",
                                perDestroy = 5,
                                spell = GetSpellInfo(self.spells.milling),
                                quality = select(3, GetItemInfo(itemID)) or 1,
                            }
                            totals[itemString].count = totals[itemString].count + count
                        elseif self:IsDestroyable(bag, slot, "Prospectable") and KnowsSpell(self.spells.prospecting) then
                            totals[itemString] = totals[itemString] or {
                                itemString = itemString,
                                itemLink = itemLink,
                                count = 0,
                                mode = "Prospect",
                                perDestroy = 5,
                                spell = GetSpellInfo(self.spells.prospecting),
                                quality = select(3, GetItemInfo(itemID)) or 1,
                            }
                            totals[itemString].count = totals[itemString].count + count
                        end
                    end
                end
            end
        end
    end

    for _, data in pairs(totals) do
        data.destroys = math.floor(data.count / data.perDestroy)
        if data.destroys > 0 then
            table.insert(results, data)
        end
    end

    table.sort(results, function(a, b)
        if a.mode ~= b.mode then return a.mode < b.mode end
        if a.quality ~= b.quality then return (a.quality or 0) > (b.quality or 0) end
        return tostring(a.itemLink) < tostring(b.itemLink)
    end)

    return results
end

function ADDON:FindDestroyTarget(entry, previous)
    if not entry then return nil end
    if entry.mode == "Disenchant" then
        for bag = 0, 4 do
            for slot = 1, GetContainerNumSlots(bag) do
                local itemID = GetContainerItemID(bag, slot)
                local itemLink = GetContainerItemLink(bag, slot)
                if itemID and itemLink then
                    local itemString = string.match(itemLink, "item[%-?%d:]+")
                    if itemString == entry.itemString and CanDE(itemID) then
                        if not previous or bag ~= previous.bag or slot ~= previous.slot then
                            return { bag = bag, slot = slot }
                        end
                    end
                end
            end
        end
        return nil
    end

    -- exact TSM-style search path for mill/prospect, favor full stacks and collect partials
    local partials = {}
    for bag = 0, 4 do
        for slot = 1, GetContainerNumSlots(bag) do
            local itemID = GetContainerItemID(bag, slot)
            local itemLink = GetContainerItemLink(bag, slot)
            local _, stackSize = GetContainerItemInfo(bag, slot)
            if itemID and itemLink and stackSize and stackSize > 0 then
                local itemString = string.match(itemLink, "item[%-?%d:]+")
                if itemString == entry.itemString then
                    local matched = false
                    if entry.mode == "Mill" then
                        matched = self:IsDestroyable(bag, slot, "Millable")
                    elseif entry.mode == "Prospect" then
                        matched = self:IsDestroyable(bag, slot, "Prospectable")
                    end
                    if matched and (not previous or bag ~= previous.bag or slot ~= previous.slot) then
                        if stackSize >= 5 then
                            return { bag = bag, slot = slot }
                        else
                            partials[#partials + 1] = { bag = bag, slot = slot, num = stackSize }
                        end
                    end
                end
            end
        end
    end

    if #partials >= 2 and self.db.autoStack then
        self.pendingMerge = partials
        mergeFrame:Show()
    end

    return nil
end

mergeFrame:SetScript("OnUpdate", function(self)
    if not ADDON.pendingMerge or #ADDON.pendingMerge < 2 then
        self:Hide()
        return
    end
    local list = ADDON.pendingMerge
    local last = list[#list]
    local prev = list[#list - 1]
    if last and prev then
        PickupContainerItem(last.bag, last.slot)
        PickupContainerItem(prev.bag, prev.slot)
        ClearCursor()
        table.remove(list)
        table.remove(list)
    end
    if #list < 2 then
        ADDON.pendingMerge = nil
        self:Hide()
        ADDON:ScheduleRefresh()
    end
end)

function ADDON:PrepareNextDestroyMacro()
    local list = self:BuildBagSummary()
    self.lastList = list
    local entry = list[1]
    if not entry then return "" end
    local target = self:FindDestroyTarget(entry, self.lastTarget)
    if not target then
        self.lastTarget = nil
        return ""
    end
    self.lastTarget = { bag = target.bag, slot = target.slot }
    self.pendingEntry = entry
    return string.format("/cast %s\n/use %d %d", entry.spell, target.bag, target.slot)
end

function ADDON:IgnoreItem(itemString)
    if not itemString then return end
    self.db.ignored[itemString] = true
    self.db.scrollOffset = 0
    self:Print("Ignored item.")
    self:RefreshUI(true)
end

function ADDON:ToggleTheme()
    self.db.theme = (self.db.theme == "dark") and "wow" or "dark"
    self:ApplyTheme()
end

function ADDON:SlashCommand(msg)
    msg = string.lower(msg or "")
    if msg == "" or msg == "show" then
        self.db.hidden = false
        self:RefreshUI(true)
        if self.mainFrame then self.mainFrame:Show() end
    elseif msg == "hide" then
        self.db.hidden = true
        if self.mainFrame then self.mainFrame:Hide() end
    elseif msg == "theme" then
        self:ToggleTheme()
    elseif msg == "debug" then
        self:Print(string.format("Spells: DE=%s Mill=%s Prospect=%s", tostring(KnowsSpell(self.spells.disenchant)), tostring(KnowsSpell(self.spells.milling)), tostring(KnowsSpell(self.spells.prospecting))))
        local list = self:BuildBagSummary()
        self:Print("Destroyable entries: " .. #list)
        for i = 1, math.min(#list, 10) do
            local v = list[i]
            self:Print(string.format("%s | %s | count=%d | uses=%d", tostring(v.itemLink), tostring(v.mode), tonumber(v.count) or 0, tonumber(v.destroys) or 0))
        end
    elseif msg == "clearignore" then
        self.db.ignored = {}
        self.db.scrollOffset = 0
        self:Print("Cleared ignored items.")
        self:RefreshUI(true)
    else
        self:Print("Commands: /ewd, /ewd hide, /ewd theme, /ewd debug, /ewd clearignore")
    end
end

SLASH_EWDESTROY1 = "/ewdestroy"
SLASH_EWDESTROY2 = "/ewd"
SlashCmdList.EWDESTROY = function(msg) ADDON:SlashCommand(msg) end

function ADDON:ScheduleRefresh()
    if not self.refreshFrame then
        self.refreshFrame = CreateFrame("Frame")
    end
    self.refreshFrame.elapsed = 0
    self.refreshFrame:SetScript("OnUpdate", function(frame, elapsed)
        frame.elapsed = frame.elapsed + elapsed
        if frame.elapsed >= 0.25 then
            frame:SetScript("OnUpdate", nil)
            ADDON:RefreshUI()
        end
    end)
end

function ADDON:ADDON_LOADED(name)
    if name ~= addonName then return end
    self.db = GetDB()
    self:CreateMainFrame()
    self:RefreshUI()
    if self.mainFrame then
        self.mainFrame:Hide()
    end
end

function ADDON:PLAYER_LOGIN()
    self:Print("To open EwDestroy type /ewd")
end

function ADDON:BAG_UPDATE()
    self:ScheduleRefresh()
end

function ADDON:LOOT_OPENED()
    self:ScheduleRefresh()
end

function ADDON:LOOT_CLOSED()
    self.lastTarget = nil
    self:ScheduleRefresh()
end

ADDON:SetScript("OnEvent", function(self, event, ...)
    if self[event] then
        self[event](self, ...)
    end
end)
ADDON:RegisterEvent("ADDON_LOADED")
ADDON:RegisterEvent("BAG_UPDATE")
ADDON:RegisterEvent("LOOT_OPENED")
ADDON:RegisterEvent("LOOT_CLOSED")
ADDON:RegisterEvent("PLAYER_LOGIN")
