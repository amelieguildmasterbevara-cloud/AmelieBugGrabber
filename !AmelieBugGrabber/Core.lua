local ADDON_NAME = ...
AmelieBugGrabberDB = AmelieBugGrabberDB or { errors = {}, warCrateHistory = {}, sessionCount = 0, nextId = 1 }

-- Must match SECRET_TOKEN in MyPrivateVault.lua
local LOG_SPAM_TOKEN = "AmelieLogToken_99482"
local MAX_WARCRATE_HISTORY = 750

-- 10.2.5_Magic_Arcane_Revamp_Cast_Large_Stereo
local ALERT_SOUND_FILE_ID = 5520041
local hasPlayedSound = false
local pendingAlertSound = false

local function PlayAlertSoundNow()
    if hasPlayedSound then return end
    hasPlayedSound = true
    pendingAlertSound = false
    local played = PlaySoundFile(ALERT_SOUND_FILE_ID, "Master")
    if not played then
        PlaySound(8959, "Master") -- Fallback to Raid Warning sound if FileDataID is blocked/missing
    end
end

local function TriggerAlertSound()
    if hasPlayedSound then return end
    if IsLoggedIn() then
        PlayAlertSoundNow()
    else
        pendingAlertSound = true
    end
end

local errorLookup = {}
local recentLogs = {}
local watchedGetters = {}
local currentViewIndex = 0 -- 0 = AI Report, -1 = Permanent War Crate History, 1..N = Individual Bug
local currentSession = 1

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
initFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        AmelieBugGrabberDB = AmelieBugGrabberDB or {}
        -- Auto-clear old bugs on every fresh game launch or /reload (dungeon zone-ins do not fire ADDON_LOADED)
        AmelieBugGrabberDB.errors = {}
        AmelieBugGrabberDB.warCrateHistory = AmelieBugGrabberDB.warCrateHistory or {}
        AmelieBugGrabberDB.sessionCount = 1
        AmelieBugGrabberDB.nextId = 1
        currentSession = 1
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        if pendingAlertSound and not hasPlayedSound then
            C_Timer.After(1.0, PlayAlertSoundNow)
        end
    end
end)

-- Helpers & Normalization
local function GetSafeSpecInfo()
    local specIndex = nil
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecialization then
        specIndex = C_SpecializationInfo.GetSpecialization()
    elseif GetSpecialization then
        specIndex = GetSpecialization()
    end

    if not specIndex then
        return "None"
    end

    if C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
        local _, specName = C_SpecializationInfo.GetSpecializationInfo(specIndex)
        return specName or tostring(specIndex)
    elseif GetSpecializationInfo then
        local _, specName = GetSpecializationInfo(specIndex)
        return specName or tostring(specIndex)
    end

    return tostring(specIndex)
end

local function NormalizeError(msg)
    return tostring(msg)
        :gsub("0x%x+", "0xADDR")
        :gsub(": [0-9A-Fa-f]+", ": ADDR")
end

local function ExtractSource(msg)
    return msg:match("Interface\\AddOns\\([^:%s]+)")
        or msg:match("([%w_]+%.lua:%d+)")
        or "Blizzard / Unknown"
end

local function SerializeValue(val, depth)
    depth = depth or 0
    local t = type(val)
    if t == "string" then
        return string.format("%q", #val > 120 and (val:sub(1, 120) .. "...") or val)
    elseif t == "number" or t == "boolean" or t == "nil" then
        return tostring(val)
    elseif t == "table" then
        if depth >= 2 then return "{...}" end
        local parts = {}
        local count = 0
        for k, v in pairs(val) do
            count = count + 1
            if count > 8 then
                table.insert(parts, "...")
                break
            end
            table.insert(parts, tostring(k) .. "=" .. SerializeValue(v, depth + 1))
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    else
        return "<" .. t .. ">"
    end
end

local function GetLoadedAddonsList()
    local loaded = {}
    local numAddons = C_AddOns and C_AddOns.GetNumAddOns() or (GetNumAddOns and GetNumAddOns() or 0)
    for i = 1, numAddons do
        local name = (C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo)(i)
        local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded(i) or (IsAddOnLoaded and IsAddOnLoaded(i))
        if isLoaded and name then
            local ver = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(i, "Version")
            if ver and ver ~= "" then
                table.insert(loaded, string.format("%s (%s)", name, ver))
            else
                table.insert(loaded, name)
            end
        end
    end
    return (#loaded > 0) and table.concat(loaded, ", ") or "None"
end

-- Public API for Your Addons (AmelieLog & AmelieWatch)
function AmelieLog(tag, msg, token)
    -- Firewall: Allow internal calls from AmelieBugGrabber or external calls with valid token
    local stack = debugstack(2, 3, 0) or ""
    local isInternal = stack:find("AmelieBugGrabber", 1, true) ~= nil
    if not isInternal and token ~= LOG_SPAM_TOKEN then
        local caller = stack:match("AddOns\\([^\\]+)") or stack:match("AddOns/([^/]+)") or "Unknown"
        print("|cffff3333[Amelie Firewall]|r Blocked unauthorized write attempt from: " .. caller)
        return
    end

    if not msg then
        msg = tag
        tag = "LOG"
    end
    local tagStr = tostring(tag)
    local msgStr = tostring(msg)
    local entry = string.format("[%s] [%s] %s", date("%H:%M:%S"), tagStr, msgStr)
    table.insert(recentLogs, entry)
    if #recentLogs > 30 then
        table.remove(recentLogs, 1)
    end

    -- Store War Crate logs in SavedVariables (capped to prevent unbounded file growth)
    local upperTag = tagStr:upper()
    if upperTag:find("WARCRATE", 1, true) or upperTag:find("VIG_", 1, true) or upperTag:find("CRATE", 1, true) then
        AmelieBugGrabberDB = AmelieBugGrabberDB or {}
        AmelieBugGrabberDB.warCrateHistory = AmelieBugGrabberDB.warCrateHistory or {}
        local fullEntry = string.format("[%s] [S%d] [%s] %s", date("%Y-%m-%d %H:%M:%S"), currentSession, tagStr, msgStr)
        local lastSaved = AmelieBugGrabberDB.warCrateHistory[#AmelieBugGrabberDB.warCrateHistory]
        -- Deduplicate identical back-to-back plane pings within the same second
        if lastSaved ~= fullEntry then
            table.insert(AmelieBugGrabberDB.warCrateHistory, fullEntry)
            while #AmelieBugGrabberDB.warCrateHistory > MAX_WARCRATE_HISTORY do
                table.remove(AmelieBugGrabberDB.warCrateHistory, 1)
            end
        end
    end
end

function AmelieWatch(label, getterFn)
    if type(label) == "string" and type(getterFn) == "function" then
        watchedGetters[label] = getterFn
    end
end

local function TakeStateSnapshot()
    local snap = {}
    local _, classFile = UnitClass("player")
    table.insert(snap, string.format("Zone: %s | Combat: %s | Class: %s (Lvl %d) | Spec: %s",
        tostring(GetRealZoneText()),
        tostring(InCombatLockdown()),
        tostring(classFile or "Unknown"),
        UnitLevel("player") or 0,
        GetSafeSpecInfo()
    ))

    for label, fn in pairs(watchedGetters) do
        local ok, result = pcall(fn)
        if ok then
            table.insert(snap, string.format("%s = %s", label, SerializeValue(result)))
        else
            table.insert(snap, string.format("%s = <watcher error: %s>", label, tostring(result)))
        end
    end
    return snap
end

-- Core Error & Taint Capture
local copyFrame

local function CaptureError(errMsg, errType)
    if not errMsg then return end
    errType = errType or "LUA_ERROR"
    local fullStack = tostring(errMsg)

    if fullStack:find("stack traceback:") == nil and debugstack then
        fullStack = fullStack .. "\nstack traceback:\n" .. debugstack(3)
    end

    AmelieBugGrabberDB.errors = AmelieBugGrabberDB.errors or {}
    local cleanSig = errType .. "::" .. NormalizeError(fullStack)
    local existing = errorLookup[cleanSig]

    if not existing then
        for _, saved in ipairs(AmelieBugGrabberDB.errors) do
            if saved.sig == cleanSig then
                existing = saved
                errorLookup[cleanSig] = saved
                break
            end
        end
    end

    if existing then
        existing.count = existing.count + 1
        existing.lastSeen = date("%H:%M:%S")
        existing.session = currentSession
    else
        local logSnapshot = {}
        local startIdx = math.max(1, #recentLogs - 7)
        for i = startIdx, #recentLogs do
            table.insert(logSnapshot, recentLogs[i])
        end

        local localsText = (debuglocals and debuglocals(3)) or nil
        if localsText and #localsText > 1200 then
            localsText = localsText:sub(1, 1200) .. "\n... [Locals trimmed]"
        end

        while #AmelieBugGrabberDB.errors >= 50 do
            local removed = table.remove(AmelieBugGrabberDB.errors, 1)
            if removed and removed.sig then
                errorLookup[removed.sig] = nil
            end
        end

        local newId = AmelieBugGrabberDB.nextId or (#AmelieBugGrabberDB.errors + 1)
        AmelieBugGrabberDB.nextId = newId + 1

        local entry = {
            id = newId,
            sig = cleanSig,
            session = currentSession,
            errType = errType,
            source = ExtractSource(fullStack),
            message = fullStack,
            locals = localsText,
            count = 1,
            firstSeen = date("%H:%M:%S"),
            lastSeen = date("%H:%M:%S"),
            breadcrumbs = logSnapshot,
            state = TakeStateSnapshot(),
        }
        table.insert(AmelieBugGrabberDB.errors, entry)
        errorLookup[cleanSig] = entry

         TriggerAlertSound()
    end
end

seterrorhandler(function(msg)
    pcall(CaptureError, msg, "LUA_ERROR")
end)

UIParent:UnregisterEvent("ADDON_ACTION_BLOCKED")
UIParent:UnregisterEvent("ADDON_ACTION_FORBIDDEN")
UIParent:UnregisterEvent("LUA_WARNING")

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_ACTION_BLOCKED")
eventFrame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
eventFrame:RegisterEvent("LUA_WARNING")
eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "LUA_WARNING" then
        CaptureError(tostring(arg2 or arg1), "LUA_WARNING")
    else
        local msg = string.format("[%s] Addon '%s' tried to call protected function '%s'",
            event, tostring(arg1), tostring(arg2))
        CaptureError(msg, "TAINT_BLOCK")
    end
end)
-- Report Formatting (AI-Ready Context + War Crate History)
local function FormatSingleBug(err, maxMsgLen)
local cleanMsg = err.message
if maxMsgLen and #cleanMsg > maxMsgLen then
cleanMsg = cleanMsg:sub(1, maxMsgLen) .. "\n... [Trace trimmed for length]"
end
local sections = {}
table.insert(sections, string.format(
"=== BUG #%d [Session #%s | %s] (Count: %dx | Source: %s | First: %s | Last: %s) ===",
err.id, tostring(err.session or "?"), err.errType or "LUA_ERROR", err.count, err.source, err.firstSeen, err.lastSeen
))
if err.state and #err.state > 0 then
table.insert(sections, "State Snapshot:\n  " .. table.concat(err.state, "\n  "))
end
if err.breadcrumbs and #err.breadcrumbs > 0 then
table.insert(sections, "Recent Breadcrumbs:\n  " .. table.concat(err.breadcrumbs, "\n  "))
end
if err.locals and err.locals ~= "" then
table.insert(sections, "Locals:\n  " .. err.locals:gsub("\n", "\n  "))
end
table.insert(sections, "Traceback:\n" .. cleanMsg .. "\n")
return table.concat(sections, "\n")
end
local function BuildWarCrateHistoryText()
local history = AmelieBugGrabberDB.warCrateHistory or {}
if #history == 0 then
return "No War Crates logged yet! Every War Crate sighting will be saved here (up to " .. MAX_WARCRATE_HISTORY .. " entries)."
end
local lines = {}
table.insert(lines, string.format("=== War Crate Sighting Log (%d / %d max entries) ===", #history, MAX_WARCRATE_HISTORY))
table.insert(lines, "Note: Stored across reloads and Clear Bugs.\n")
local totalChars = 0
local MAX_SAFE_CHARS = 28000
-- Show newest entries first so the most recent sightings are always at the top
for i = #history, 1, -1 do
local line = history[i]
if (totalChars + #line + 1) > MAX_SAFE_CHARS then
table.insert(lines, string.format("\n... [%d older entries stored in SavedVariables]", i))
break
end
table.insert(lines, line)
totalChars = totalChars + #line + 1
end
return table.concat(lines, "\n")
end
local function BuildReportText()
if currentViewIndex == -1 then
return BuildWarCrateHistoryText()
end
local activeList = AmelieBugGrabberDB.errors or {}
if #activeList == 0 then
return "No Lua errors or taint blocks captured! Everything is running clean."
end
if currentViewIndex > 0 and activeList[currentViewIndex] then
return FormatSingleBug(activeList[currentViewIndex], nil)
end
local sorted = {}
for _, err in ipairs(activeList) do
table.insert(sorted, err)
end
-- Strict weak ordering: sort by newest session first, then highest count, then earliest ID
table.sort(sorted, function(a, b)
if a.session ~= b.session then
return (a.session or 0) > (b.session or 0)
end
if a.count ~= b.count then
return (a.count or 0) > (b.count or 0)
end
return (a.id or 0) < (b.id or 0)
end)
local version, build, buildDate, tocVersion = GetBuildInfo()
local lines = {}
table.insert(lines, "=== WoW Lua Bug Report (AI Debug Context) ===")
table.insert(lines, string.format("Client: %s (Build %s, %s) | Interface: %s | Locale: %s",
tostring(version), tostring(build), tostring(buildDate), tostring(tocVersion), tostring(GetLocale())))
table.insert(lines, string.format("Current Session: #%d | Total Saved Bugs: %d | War Crates Logged: %d",
currentSession, #activeList, #(AmelieBugGrabberDB.warCrateHistory or {})))
table.insert(lines, "Loaded AddOns: " .. GetLoadedAddonsList())
table.insert(lines, "=============================================\n")
local totalChars = 0
for _, line in ipairs(lines) do
totalChars = totalChars + #line + 1
end
local MAX_SAFE_CHARS = 28000
for i, err in ipairs(sorted) do
local block = FormatSingleBug(err, 3500)
if (totalChars + #block) > MAX_SAFE_CHARS then
table.insert(lines, string.format("\n... [%d older/lower-priority issues omitted to fit clipboard]", #sorted - i + 1))
break
end
table.insert(lines, block)
totalChars = totalChars + #block
end
return table.concat(lines, "\n")
end
-- On-Demand Copy Window (Auto-closes on Ctrl+C)
local function RefreshWindowText()
if not copyFrame or not copyFrame:IsShown() then return end
local activeList = AmelieBugGrabberDB.errors or {}
local total = #activeList
local crateCount = #(AmelieBugGrabberDB.warCrateHistory or {})
if currentViewIndex > total then currentViewIndex = 0 end
if currentViewIndex == -1 then
copyFrame.modeLabel:SetText(string.format("War Crates (%d) - Ctrl+C", crateCount))
elseif currentViewIndex == 0 then
copyFrame.modeLabel:SetText(string.format("AI Report (%d bugs) - Ctrl+C", total))
else
copyFrame.modeLabel:SetText(string.format("Bug #%d of %d - Ctrl+C", currentViewIndex, total))
end
local rawReport = BuildReportText()
local safeReport = tostring(rawReport or ""):gsub("%z", "")
local ok = pcall(copyFrame.editBox.SetText, copyFrame.editBox, safeReport)
if not ok then
    copyFrame.editBox:SetText(safeReport:gsub("[^\32-\126\n\r\t]", "?"))
end
copyFrame.editBox:SetFocus()
copyFrame.editBox:HighlightText()
end
local function ClearAllBugs()
wipe(errorLookup)
wipe(recentLogs)
wipe(AmelieBugGrabberDB.errors)
AmelieBugGrabberDB.sessionCount = 1
AmelieBugGrabberDB.nextId = 1
currentSession = 1
if currentViewIndex > 0 then currentViewIndex = 0 end
hasPlayedSound = false
    pendingAlertSound = false
print("|cff00ff00[AmelieBugGrabber]|r Bugs cleared (War Crate history preserved).")
if copyFrame and copyFrame:IsShown() then
RefreshWindowText()
end
end
local function ShowCopyWindow()
if not copyFrame then
copyFrame = CreateFrame("Frame", "AmelieBugCopyFrame", UIParent, "BasicFrameTemplateWithInset")
tinsert(UISpecialFrames, "AmelieBugCopyFrame")
copyFrame:SetSize(740, 480)
copyFrame:SetPoint("CENTER")
copyFrame:SetFrameStrata("DIALOG")
copyFrame:SetMovable(true)
copyFrame:EnableMouse(true)
copyFrame:RegisterForDrag("LeftButton")
copyFrame:SetScript("OnDragStart", copyFrame.StartMoving)
copyFrame:SetScript("OnDragStop", copyFrame.StopMovingOrSizing)
copyFrame.TitleText:SetText("AmelieBugGrabber - Press Ctrl+C to Copy & Close")
local scrollFrame = CreateFrame("ScrollFrame", nil, copyFrame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 14, -34)
scrollFrame:SetPoint("BOTTOMRIGHT", -32, 44)
local editBox = CreateFrame("EditBox", nil, scrollFrame)
editBox:SetMultiLine(true)
editBox:SetFontObject(ChatFontNormal)
editBox:SetWidth(675)
editBox:SetAutoFocus(true)
local downX, downY = 0, 0
local dragSeq = 0
editBox:SetScript("OnMouseDown", function()
    downX, downY = GetCursorPosition()
    dragSeq = dragSeq + 1
end)
editBox:SetScript("OnMouseUp", function(self)
    local upX, upY = GetCursorPosition()
    local isDrag = math.abs(upX - downX) >= 4 or math.abs(upY - downY) >= 4
    local mySeq = dragSeq
    -- If you dragged: hold your selection for 2.0s so you can press Ctrl+C, then auto-snap back to HighlightText()
    -- If you clicked (or didn't drag): immediately auto-highlight everything on the next frame
    local delay = isDrag and 2.0 or 0
    C_Timer.After(delay, function()
        if self:IsVisible() and dragSeq == mySeq and not IsMouseButtonDown("LeftButton") then
            self:SetFocus()
            self:HighlightText()
        end
    end)
end)
editBox:SetScript("OnEscapePressed", function() copyFrame:Hide() end)
editBox:SetScript("OnKeyDown", function(_, key)
if key == "C" and (IsControlKeyDown() or IsMetaKeyDown()) then
C_Timer.After(0.05, function()
copyFrame:Hide()
print("|cff00ff00[AmelieBugGrabber]|r Copied to clipboard!")
end)
end
end)
scrollFrame:SetScrollChild(editBox)
copyFrame.editBox = editBox
-- Bottom Toolbar
local clearBtn = CreateFrame("Button", nil, copyFrame, "UIPanelButtonTemplate")
clearBtn:SetSize(85, 24)
clearBtn:SetPoint("BOTTOMLEFT", 12, 10)
clearBtn:SetText("Clear Bugs")
clearBtn:SetScript("OnClick", ClearAllBugs)
local aiViewBtn = CreateFrame("Button", nil, copyFrame, "UIPanelButtonTemplate")
aiViewBtn:SetSize(128, 24)
aiViewBtn:SetPoint("LEFT", clearBtn, "RIGHT", 5, 0)
aiViewBtn:SetText("Home + AI Report")
aiViewBtn:SetScript("OnClick", function()
    currentViewIndex = 0
    RefreshWindowText()
end)
local crateViewBtn = CreateFrame("Button", nil, copyFrame, "UIPanelButtonTemplate")
crateViewBtn:SetSize(90, 24)
crateViewBtn:SetPoint("LEFT", aiViewBtn, "RIGHT", 5, 0)
crateViewBtn:SetText("War Crates")
crateViewBtn:SetScript("OnClick", function()
    currentViewIndex = -1
    RefreshWindowText()
end)
local prevBtn = CreateFrame("Button", nil, copyFrame, "UIPanelButtonTemplate")
prevBtn:SetSize(64, 24)
prevBtn:SetPoint("LEFT", crateViewBtn, "RIGHT", 5, 0)
prevBtn:SetText("< Prev")
prevBtn:SetScript("OnClick", function()
local total = #(AmelieBugGrabberDB.errors or {})
if total == 0 then return end
currentViewIndex = (currentViewIndex <= 1) and total or (currentViewIndex - 1)
RefreshWindowText()
end)
local nextBtn = CreateFrame("Button", nil, copyFrame, "UIPanelButtonTemplate")
nextBtn:SetSize(64, 24)
nextBtn:SetPoint("LEFT", prevBtn, "RIGHT", 4, 0)
nextBtn:SetText("Next >")
nextBtn:SetScript("OnClick", function()
local total = #(AmelieBugGrabberDB.errors or {})
if total == 0 then return end
currentViewIndex = (currentViewIndex >= total) and 1 or (currentViewIndex + 1)
RefreshWindowText()
end)
local testBtn = CreateFrame("Button", nil, copyFrame, "UIPanelButtonTemplate")
testBtn:SetSize(88, 24)
testBtn:SetPoint("BOTTOMRIGHT", -12, 10)
testBtn:SetText("Test Sound")
testBtn:SetScript("OnClick", function()
AmelieLog("TEST", "Triggered manual test error")
PlaySoundFile(ALERT_SOUND_FILE_ID, "Master")
CaptureError("Interface\\AddOns\\MyAddon\\Core.lua:42: attempt to index nil value (local 'playerData')", "TEST")
currentViewIndex = 0
RefreshWindowText()
end)

local modeLabel = copyFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
modeLabel:SetPoint("RIGHT", testBtn, "LEFT", -10, 0)
copyFrame.modeLabel = modeLabel
end
if AmelieOptionsFrame and AmelieOptionsFrame:IsShown() then
        AmelieOptionsFrame:Hide()
    end
    if AmelieFramesPanel and AmelieFramesPanel:IsShown() then
        AmelieFramesPanel:Hide()
    end

    RefreshWindowText()
    copyFrame:Show()
end
-- In-Game Addon Security / Antivirus Scanner
local function RunAmelieSecurityScan(silentIfClean)
local findings = {}
local checks = {
{ name = "SendMail", fn = SendMail },
{ name = "AcceptTrade", fn = AcceptTrade },
{ name = "SetTradeMoney", fn = SetTradeMoney },
{ name = "RunScript", fn = RunScript },
{ name = "loadstring", fn = loadstring },
{ name = "C_AuctionHouse.PlaceBid", fn = C_AuctionHouse and C_AuctionHouse.PlaceBid },
{ name = "C_AuctionHouse.StartCommoditiesPurchase", fn = C_AuctionHouse and C_AuctionHouse.StartCommoditiesPurchase },
}
for _, item in ipairs(checks) do
if type(item.fn) == "function" then
local isSecure, taintAddon = issecurevariable(_G, item.name)
if not isSecure and not item.name:find("%.") then
table.insert(findings, string.format("[WARNING] %s was hooked/tainted by: %s", item.name, tostring(taintAddon or "Unknown Addon")))
end
end
end
if MailFrame and not issecurevariable(MailFrame, "Show") then
local _, addon = issecurevariable(MailFrame, "Show")
table.insert(findings, "[WARNING] MailFrame:Show hooked by: " .. tostring(addon or "Unknown"))
end
if TradeFrame and not issecurevariable(TradeFrame, "Show") then
local _, addon = issecurevariable(TradeFrame, "Show")
table.insert(findings, "[WARNING] TradeFrame:Show hooked by: " .. tostring(addon or "Unknown"))
end
if #findings == 0 then
if not silentIfClean then
print("|cff00ff00[Amelie Antivirus]|r All clear! No gold, mail, trade, or script hooks detected.")
end
else
for _, warn in ipairs(findings) do
print("|cffff3333[Amelie Antivirus]|r " .. warn)
AmelieLog("SECURITY", warn)
end
end
end
-- Two-step confirmation for /clearwarcratesareyousure
local pendingCrateWipeUntil = 0
SLASH_CLEARWARCRATES1 = "/clearwarcratesareyousure"
SlashCmdList["CLEARWARCRATES"] = function()
local now = GetTime()
if now > pendingCrateWipeUntil then
pendingCrateWipeUntil = now + 15
print("|cffffaa00[Amelie]|r WARNING: This will permanently erase ALL stored War Crate sightings! Type |cffffffff/clearwarcratesareyousure|r again within 15 seconds to confirm.")
else
pendingCrateWipeUntil = 0
if AmelieBugGrabberDB and AmelieBugGrabberDB.warCrateHistory then
wipe(AmelieBugGrabberDB.warCrateHistory)
end
print("|cff00ff00[Amelie]|r Permanent War Crate log has been wiped.")
if copyFrame and copyFrame:IsShown() then
RefreshWindowText()
end
end
end
-- Strict War Supply Crate logger: only saves verified landed/looted War Supply Crates (deduplicated & ready to export)
local crateCaptureFrame = CreateFrame("Frame")
crateCaptureFrame:RegisterEvent("LOOT_OPENED")
crateCaptureFrame:RegisterEvent("VIGNETTE_MINIMAP_UPDATED")
local lastLoggedDropByZone = {}

local STRICT_CRATE_VIGNETTE_IDS = {
    [2967] = true,
    [6066] = true,
    [6067] = true,
    [6068] = true,
}

local function IsStrictWarCrateName(name)
    if type(name) ~= "string" or (issecretvalue and issecretvalue(name)) then return false end
    local lower = name:lower()
    return lower:find("war supply crate", 1, true) ~= nil
end

local function IsDuplicateCoord(mapID, x, y)
    if not AmelieBugGrabberDB or not AmelieBugGrabberDB.warCrateHistory then return false end
    local tag = string.format("[mapID:%d]", mapID or 0)
    for _, line in ipairs(AmelieBugGrabberDB.warCrateHistory) do
        if line:find(tag, 1, true) then
            local sx, sy = line:match("{%s*(0%.%d+)%s*,%s*(0%.%d+)%s*}")
            sx, sy = tonumber(sx), tonumber(sy)
            if sx and sy and math.abs(sx - x) < 0.012 and math.abs(sy - y) < 0.012 then
                return true
            end
        end
    end
    return false
end

local function SaveWarCrateRecord(action, crateName, mapID, x, y)
    if not mapID or not x or not y or x <= 0.01 or y <= 0.01 or x >= 0.99 or y >= 0.99 then return end

    AmelieBugGrabberDB = AmelieBugGrabberDB or {}
    AmelieBugGrabberDB.warCrateHistory = AmelieBugGrabberDB.warCrateHistory or {}

    if action ~= "CAPTURED" and IsDuplicateCoord(mapID, x, y) then
        return
    end

    local zone = GetRealZoneText() or "Unknown"
    local entry = string.format(
        "[%s] [%s] %s | %s [mapID:%d] | (%.1f, %.1f) | Lua: { %.3f, %.3f },",
        date("%Y-%m-%d %H:%M:%S"),
        action,
        crateName,
        zone,
        mapID,
        x * 100,
        y * 100,
        x,
        y
    )

    if action == "CAPTURED" then
        local tag = string.format("[mapID:%d]", mapID)
        for i = #AmelieBugGrabberDB.warCrateHistory, 1, -1 do
            local line = AmelieBugGrabberDB.warCrateHistory[i]
            if line:find("[LANDED]", 1, true) and line:find(tag, 1, true) then
                local sx, sy = line:match("{%s*(0%.%d+)%s*,%s*(0%.%d+)%s*}")
                sx, sy = tonumber(sx), tonumber(sy)
                if sx and sy and math.abs(sx - x) < 0.015 and math.abs(sy - y) < 0.015 then
                    table.remove(AmelieBugGrabberDB.warCrateHistory, i)
                end
            end
        end
    end

    table.insert(AmelieBugGrabberDB.warCrateHistory, entry)
    while #AmelieBugGrabberDB.warCrateHistory > MAX_WARCRATE_HISTORY do
        table.remove(AmelieBugGrabberDB.warCrateHistory, 1)
    end

    -- Bridge directly into Amelie (the main addon) if loaded
    if _G.Amelie_ImportWarCrateCoord then
        pcall(_G.Amelie_ImportWarCrateCoord, mapID, x, y, zone)
    end
end

crateCaptureFrame:SetScript("OnEvent", function(_, event)
    local now = GetTime()
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not mapID then return end

    if event == "VIGNETTE_MINIMAP_UPDATED" then
        if lastLoggedDropByZone[mapID] and (now - lastLoggedDropByZone[mapID]) < 180 then return end
        if C_VignetteInfo and C_VignetteInfo.GetVignettes then
            for _, guid in ipairs(C_VignetteInfo.GetVignettes()) do
                local info = C_VignetteInfo.GetVignetteInfo(guid)
                if info and info.vignetteID ~= 3689 then
                    local vid = info.vignetteID
                    local vName = (type(info.name) == "string" and (not issecretvalue or not issecretvalue(info.name))) and info.name or ""
                    if STRICT_CRATE_VIGNETTE_IDS[vid] or IsStrictWarCrateName(vName) then
                        local pos = C_VignetteInfo.GetVignettePosition and C_VignetteInfo.GetVignettePosition(guid, mapID)
                        if pos and pos.x and pos.y and pos.x > 0 and pos.y > 0 then
                            lastLoggedDropByZone[mapID] = now
                            SaveWarCrateRecord("LANDED", vName ~= "" and vName or "War Supply Crate", mapID, pos.x, pos.y)
                            break
                        end
                    end
                end
            end
        end
        return
    end

    -- LOOT_OPENED: verify strict War Supply Crate match
    local isStrictCrate = IsStrictWarCrateName(UnitName("target")) or IsStrictWarCrateName(UnitName("npc"))
    local crateName, crateX, crateY = "War Supply Crate", nil, nil

    if C_VignetteInfo and C_VignetteInfo.GetVignettes then
        for _, guid in ipairs(C_VignetteInfo.GetVignettes()) do
            local info = C_VignetteInfo.GetVignetteInfo(guid)
            if info and info.vignetteID ~= 3689 then
                local vid = info.vignetteID
                local vName = (type(info.name) == "string" and (not issecretvalue or not issecretvalue(info.name))) and info.name or ""
                if STRICT_CRATE_VIGNETTE_IDS[vid] or IsStrictWarCrateName(vName) then
                    isStrictCrate = true
                    if vName ~= "" then crateName = vName end
                    local pos = C_VignetteInfo.GetVignettePosition and C_VignetteInfo.GetVignettePosition(guid, mapID)
                    if pos and pos.x and pos.y then
                        crateX, crateY = pos.x, pos.y
                    end
                    break
                end
            end
        end
    end

    if isStrictCrate then
        lastLoggedDropByZone[mapID] = now
        if (not crateX or not crateY) and C_Map.GetPlayerMapPosition then
            local pPos = C_Map.GetPlayerMapPosition(mapID, "player")
            if pPos then
                crateX, crateY = pPos.x, pPos.y
            end
        end
        SaveWarCrateRecord("CAPTURED", crateName, mapID, crateX, crateY)
    end
end)

SLASH_AMELIEBUG1 = "/amelie"
SlashCmdList["AMELIEBUG"] = function(msg)
    msg = strtrim(msg or ""):lower()
    if msg == "clear" then
        ClearAllBugs()
    elseif msg == "clearcrates" then
        if AmelieBugGrabberDB and AmelieBugGrabberDB.warCrateHistory then
            wipe(AmelieBugGrabberDB.warCrateHistory)
            print("|cff20e0b0[AmelieBugGrabber]|r Captured War Crate log cleared.")
            RefreshWindowText()
        end

    elseif msg == "scan" or msg == "av" or msg == "antivirus" then
        print("|cff20e0b0[Amelie Antivirus]|r Scanning sensitive gold/trade/script APIs...")
        RunAmelieSecurityScan(false)
    elseif msg == "crates" or msg == "warcrate" or msg == "warcrates" then
        currentViewIndex = -1
        ShowCopyWindow()
    else
        currentViewIndex = 0
        ShowCopyWindow()
    end
end

-- Renamed from /clear to /clearbugs so WoW's default chat /clear command still works
SLASH_AMELIECLEAR1 = "/clearbugs"
SlashCmdList["AMELIECLEAR"] = ClearAllBugs