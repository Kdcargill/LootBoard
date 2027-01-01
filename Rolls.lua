-- LootBoard: reads the game's own loot history and turns it into one record per
-- drop. Window.lua draws the records.
local _, ns = ...

local isSecret = issecretvalue or function() return false end

-- v if it is a readable value of this type, else nil. The game can hide some
-- values from addons ("secret" values); comparing one would be an error.
local function Plain(v, kind)
    if v ~= nil and not isSecret(v) and type(v) == kind then return v end
end

-- How someone rolled, by the game's own state numbers.
local KIND = { [0] = "need", [1] = "need", [2] = "transmog", [3] = "greed", [4] = "waiting", [5] = "pass" }
local RANK = { need = 1, transmog = 2, greed = 3, pass = 4 }

ns.records = {}   -- key -> record
ns.recent = {}    -- records in the order they dropped, newest last
local KEEP = 100
local KEEP_FAKE = 10

local function BetterRoll(a, b)
    if a.winner ~= b.winner then return a.winner end
    if RANK[a.kind] ~= RANK[b.kind] then return RANK[a.kind] < RANK[b.kind] end
    if (a.roll or -1) ~= (b.roll or -1) then return (a.roll or -1) > (b.roll or -1) end
    return a.name < b.name
end
ns.BetterRoll = BetterRoll

-- One drop from the loot history as a plain table of our own.
local function ReadDrop(drop)
    local link = Plain(drop.itemHyperlink, "string")
    local list = Plain(drop.lootListKey, "number") or Plain(drop.lootListID, "number")
    if not (link and list) then return end
    local winner = Plain(drop.winner, "table")
    local winnerGUID = winner and Plain(winner.playerGUID, "string")
    local info = {
        list = list, link = link, id = tonumber(link:match("item:(%d+)")) or 0,
        start = Plain(drop.startTime, "number") or 0, duration = Plain(drop.duration, "number") or 0,
        allPassed = Plain(drop.allPassed, "boolean") or false,
        rolls = {}, waiting = {},
    }
    info.done = winner ~= nil or info.allPassed
    for _, r in ipairs(Plain(drop.rollInfos, "table") or {}) do
        local name = Plain(r.playerName, "string")
        local kind = KIND[Plain(r.state, "number") or -1]
        if name and kind then
            local guid = Plain(r.playerGUID, "string")
            local entry = {
                name = Ambiguate and Ambiguate(name, "short") or name,
                class = Plain(r.playerClass, "string"),
                kind = kind, roll = Plain(r.roll, "number"),
                me = Plain(r.isSelf, "boolean") or false,
                winner = Plain(r.isWinner, "boolean") or (guid ~= nil and guid == winnerGUID),
            }
            local to = kind == "waiting" and info.waiting or info.rolls
            to[#to + 1] = entry
        end
    end
    table.sort(info.rolls, BetterRoll)
    return info
end

-- Seconds left to roll and the part of the time that is left (0 to 1).
-- nil if the game gave no time. The history's clock is only ever compared with
-- itself; a length over 1000 can only be milliseconds.
function ns.TimeLeft(info)
    local roll = info.roll -- a roll of ours: the game told us its length itself
    if roll then
        local left = roll.ends - GetTime()
        return left, math.max(0, math.min(1, left / roll.total))
    end
    if info.duration <= 0 then return end
    local now = info.fake and GetTime() or C_LootHistory.GetLootHistoryTime()
    now = Plain(now, "number")
    if not now then return end
    local left = info.start + info.duration - now
    local seconds = info.duration > 1000 and left / 1000 or left
    return seconds, math.max(0, math.min(1, left / info.duration))
end

-- Calls fn once the item's quality is known.
local function WithQuality(rec, fn)
    if rec.quality then return fn() end
    local function read()
        local _, _, quality, _, _, _, _, _, _, icon = C_Item.GetItemInfo(rec.info.link)
        if quality then rec.quality, rec.icon = quality, icon end
        return quality
    end
    if read() then return fn() end
    if rec.loading then return end
    rec.loading = true
    local item = Item:CreateFromItemLink(rec.info.link)
    if item:IsItemEmpty() then return end
    item:ContinueOnItemLoad(function()
        rec.loading = nil
        if read() then fn() end
    end)
end
ns.WithQuality = WithQuality

function ns.Remember(rec)
    local recent = ns.recent
    if rec.info.fake then -- test mode can run for long: keep its latest few, so it never pushes out real rolls
        local fakes = 0
        for i = #recent, 1, -1 do
            if recent[i].info.fake then
                fakes = fakes + 1
                if fakes >= KEEP_FAKE then table.remove(recent, i) end
            end
        end
        recent[#recent + 1] = rec
        return
    end
    recent[#recent + 1] = rec
    if #recent > KEEP then table.remove(recent, 1) end
end

-- Is this drop, seen for the first time, worth a window? Anything whose time ran
-- out a while ago is old history the game is telling us again.
local function IsCurrent(info)
    local left = ns.TimeLeft(info)
    if not left then return not info.done end
    return left > (info.done and -30 or 0)
end

-- Is this drop waiting for your own Need, Greed or Pass?
function ns.Choosing(rec)
    local roll = rec.roll
    return roll ~= nil and roll.open and not rec.info.done and not rec.lost and roll.ends > GetTime()
end

-- Only what the group can roll on. The loot rules decide that: with master loot, free for
-- all, or an item below the group's threshold, the game lists nobody to roll.
function ns.Counts(rec)
    local info = rec.info
    if ns.Choosing(rec) then return true end
    return rec.quality ~= nil and ns.db["quality" .. rec.quality] == true
        and (#info.rolls > 0 or #info.waiting > 0 or info.allPassed)
end

-- Where a drop fell: each place has its own switch in the options.
local function Place()
    local inside, kind = IsInInstance()
    if inside and kind == "raid" then return "inRaids" end
    if inside and kind == "party" then return "inDungeons" end
    return "inWorld"
end

local function Mine(rec)
    for _, r in ipairs(rec.info.rolls) do if r.me then return r end end
end

-- Opens or updates a drop's window, as far as the options allow it.
function ns.Offer(rec)
    local db = ns.db
    if not rec.show then return end
    -- What you can still roll on always shows, whatever the options leave out:
    -- the game's own popup for it is off.
    if ns.Choosing(rec) then return ns.Show(rec) end
    if rec.provisional then return ns.RefreshWindow() end
    if not ns.Counts(rec) or (rec.roll and not (rec.info.fake or (db.enabled and db[rec.place]))) then
        if rec.open then ns.Dismiss(rec) end
        return
    end
    if db.closeOnPass and not rec.info.done then
        local mine = Mine(rec)
        if mine and mine.kind == "pass" then return ns.Dismiss(rec) end
    end
    if rec.open or ((rec.info.fake or (db.enabled and db[rec.place]))
        and (db.when == "drop" or rec.info.done)) then
        ns.Show(rec)
    end
end

-- Once per drop, when its roll has ended.
function ns.Announce(rec)
    if rec.announced or not rec.info.done or not ns.Counts(rec) then return end
    rec.announced = true
    local best = rec.info.rolls[1]
    local won = best and best.winner
    if won and best.me and ns.db.soundWin then PlaySound(SOUNDKIT.UI_EPICLOOT_TOAST) end
    if ns.db.chat then
        local _, link = C_Item.GetItemInfo(rec.info.link)
        link = link or rec.info.link
        local test = rec.info.fake and " (test)" or ""
        if won then
            local how = best.kind:gsub("^%l", string.upper)
            ns.Say(("%s won %s (%s%s)"):format(ns.Style.Colored(best), link, how, best.roll and " " .. best.roll or "") .. test)
        else
            ns.Say(("everyone passed on %s"):format(link) .. test)
        end
    end
end

-- Reads every drop of one encounter. Trash and world drops come in the same way,
-- and two different drops can share one list key there, so a drop is known by
-- encounter, list key and item, plus a number for a second copy.
-- quiet: at login, take over what is already finished without showing it.
function ns.Scan(encounterID, quiet)
    local drops = C_LootHistory.GetSortedDropsForEncounter(encounterID)
    if not drops then return end
    local infos = {}
    for i, drop in ipairs(drops) do
        local info = ReadDrop(drop)
        if info then info.i = i; infos[#infos + 1] = info end
    end
    table.sort(infos, function(a, b)
        if a.start ~= b.start then return a.start < b.start end
        return a.i < b.i
    end)
    local copies = {}
    for _, info in ipairs(infos) do
        local key = encounterID .. ":" .. info.list .. ":" .. info.id
        copies[key] = (copies[key] or 0) + 1
        key = key .. ":" .. copies[key]
        local rec = ns.records[key]
        -- the same boss again later: same key, but a new roll
        if rec and rec.info.done and rec.info.start ~= info.start then rec = nil end
        if not rec then
            rec = ns.Adopt(info)
            ns.records[key] = rec
        end
        if not rec then
            rec = { info = info, show = IsCurrent(info) and not (quiet and info.done), place = Place() }
            rec.announced = info.done and not rec.show -- old news
            ns.records[key] = rec
            ns.Remember(rec)
        end
        rec.info = info
        if rec.roll then
            info.roll = rec.roll
            if Mine(rec) then rec.roll.open = false end
        end
        rec.changed = GetTime()
        WithQuality(rec, function()
            ns.Offer(rec)
            ns.Announce(rec)
            ns.RefreshHistory()
        end)
    end
end

---------------------------------------------------------------------------
-- Your own choice. The game announces each roll you can take part in with an
-- id of its own, apart from the loot history, so the two are matched by item.
---------------------------------------------------------------------------
local ROLL_TYPE = { pass = 0, need = 1, greed = 2, transmog = 4 }
local rolls = {}      -- the game's roll id -> record
local ended = {}      -- roll id -> when it ended, in case another addon rolled before we heard of it
local routeClosed, confirmClosed = false, false

function ns.Choose(rec, kind)
    if not ns.Choosing(rec) then return end
    if rec.choose then return rec.choose(kind) end -- test mode
    -- For an item that binds the game asks first; the roll stays open until then.
    RollOnLoot(rec.roll.id, ROLL_TYPE[kind])
end

-- A drop in the history that belongs to a roll we already show.
function ns.Adopt(info)
    for _, rec in ipairs(ns.recent) do
        if rec.provisional and rec.info.id == info.id then
            rec.provisional, rec.lost = nil, nil
            return rec
        end
    end
end

local function AddRoll(id, length)
    if rolls[id] or ended[id] == GetTime() then return true end
    local icon, name, _, quality, _, canNeed, canGreed, _, whyNeed, whyGreed, _, _, canTransmog = GetLootRollItemInfo(id)
    if not name then return true end -- already over
    local link = GetLootRollItemLink(id)
    if not link then return false end
    local item = tonumber(link:match("item:(%d+)")) or 0
    local total = (length or 0) / 1000
    local left = (GetLootRollTimeLeft(id) or 0) / 1000
    if total <= 0 then total = left end
    if left <= 0 or left > total then left = total end
    local roll = { id = id, ends = GetTime() + left, total = math.max(total, 1), open = true,
        canNeed = canNeed, canGreed = canGreed, canTransmog = canTransmog,
        whyNeed = whyNeed and _G["LOOT_ROLL_INELIGIBLE_REASON" .. whyNeed], whyGreed = whyGreed and _G["LOOT_ROLL_INELIGIBLE_REASON" .. whyGreed] }
    local rec
    for _, r in ipairs(ns.recent) do -- the oldest drop of this item without a roll
        if not (r.info.fake or r.roll or r.info.done or r.lost) and r.info.id == item then rec = r break end
    end
    if not rec then
        rec = { provisional = true, place = Place(),
            info = { list = 0, id = item, link = link, start = 0, duration = 0, rolls = {}, waiting = {}, done = false, allPassed = false } }
        ns.Remember(rec)
    end
    rolls[id] = rec
    rec.roll, rec.info.roll, rec.show, rec.changed = roll, roll, true, GetTime()
    rec.quality, rec.icon = quality, icon
    ns.Offer(rec)
    ns.RefreshHistory()
    return true
end

-- Your part of a roll is over: you chose, or the time ran out.
local function EndRoll(id)
    ended[id] = GetTime()
    local rec = rolls[id]
    if not rec then return end
    -- the game's "this item will bind" question has nothing left to ask
    if StaticPopup_Hide then StaticPopup_Hide("CONFIRM_LOOT_ROLL", id) end
    rolls[id] = nil
    rec.roll.open = false
    ns.Offer(rec)
    if rec.provisional then -- the history normally has it by now
        C_Timer.After(3, function()
            if rec.provisional then
                rec.lost = true
                ns.RefreshWindow()
            end
        end)
    end
end

-- If anything goes wrong here you could not roll at all, so then the game's own popup opens.
local function StartRoll(id, length)
    if not routeClosed then return end
    local fine, added = pcall(AddRoll, id, length)
    if fine and added then return end
    if GroupLootContainer_AddRoll then GroupLootContainer_AddRoll(id, length) end
    if not fine then geterrorhandler()(added) end
end

-- You chose Need or Greed for an item that binds, and the game wants to hear it twice. The
-- question stands above our window; if that fails, the game asks it in its own way.
local function ConfirmRoll(id, kind)
    if not confirmClosed then return end
    local eui = _G.EllesmereUI and _G.EllesmereUI._LootRolls
    if eui and eui.AutoConfirmActive and eui.AutoConfirmActive() then return end -- it asks or answers itself
    local rec = rolls[id]
    local fine, asked = pcall(ns.Ask, rec, function() ConfirmLootRoll(id, kind) end)
    if fine and asked then return end
    if ConfirmLootRollDialog_Show then ConfirmLootRollDialog_Show(id, kind) end
    if not fine then geterrorhandler()(asked) end
end

-- Rolling happens in our window, so the game's own popups stay shut. They open from one
-- event in the game's event list; taking it out leaves the popups themselves alone.
-- Opening it again from an addon could break them, so that waits for a /reload.
function ns.TakeOver()
    if routeClosed or not (ns.db.enabled and ns.db.rollHere) then return end
    if not (GameEvent and GameEvent.UnregisterInternalEvent and RollOnLoot and GetLootRollItemInfo) then return end
    if InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() then return end
    GameEvent.UnregisterInternalEvent("START_LOOT_ROLL")
    routeClosed = true
    if ConfirmLootRoll then
        GameEvent.UnregisterInternalEvent("CONFIRM_LOOT_ROLL")
        confirmClosed = true
    end
end

-- Updates come in bursts, so each encounter is read once shortly after.
local dirty, waiting = {}, false
local function Flush()
    waiting = false
    local list = dirty
    dirty = {}
    for encounterID in pairs(list) do ns.Scan(encounterID) end
end

local DEFAULTS = {
    -- what opens a window
    enabled = true, animate = true, rollHere = true, when = "drop", closeOnPass = false,
    quality2 = true, quality3 = true, quality4 = true, quality5 = true,
    inDungeons = true, inRaids = true, inWorld = true,
    -- how the windows look and behave
    scale = 1, width = 250, height = 370, fit = false, oldestFirst = false, opacity = 95,
    linger = 10, keepOpen = false, locked = false,
    startAs = "open", hoverRolls = false, showBar = true, barColor = "item", showPasses = true, showWaiting = true, showClassIcons = true,
    -- the rest
    soundNew = false, soundWin = false, chat = false, minimap = true, angle = 200,
}

-- Fills in what is missing or broken. all: back to the start.
function ns.FillDefaults(all)
    if all then wipe(ns.db) end
    for k, v in pairs(DEFAULTS) do
        if type(ns.db[k]) ~= type(v) then ns.db[k] = v end
    end
end

local events = CreateFrame("Frame")
ns.events = events
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, encounterID, length)
    if event == "PLAYER_LOGIN" then
        LootBoardDB = type(LootBoardDB) == "table" and LootBoardDB or {}
        ns.db = LootBoardDB
        if ns.db.grow == "up" then ns.db.x, ns.db.y = nil, nil end -- that spot was the bottom corner
        ns.db.grow = nil
        ns.FillDefaults()
        ns.CreateMinimapButton()
        ns.TakeOver()
        events:RegisterEvent("START_LOOT_ROLL")
        events:RegisterEvent("CONFIRM_LOOT_ROLL")
        events:RegisterEvent("CANCEL_LOOT_ROLL")
        events:RegisterEvent("CANCEL_ALL_LOOT_ROLLS")
        if not (C_LootHistory and C_LootHistory.GetSortedDropsForEncounter) then return end
        events:RegisterEvent("LOOT_HISTORY_UPDATE_DROP")
        events:RegisterEvent("LOOT_HISTORY_UPDATE_ENCOUNTER")
        events:RegisterEvent("LOOT_HISTORY_CLEAR_HISTORY")
        -- after a /reload the game still has this session's rolls
        for _, enc in ipairs(C_LootHistory.GetAllEncounterInfos() or {}) do
            local id = Plain(enc.encounterID, "number")
            if id then ns.Scan(id, true) end
        end
        -- the encounters come in any order; the list wants oldest to newest
        for i, rec in ipairs(ns.recent) do rec.order = i end
        table.sort(ns.recent, function(x, y)
            if x.info.start ~= y.info.start then return x.info.start < y.info.start end
            return x.order < y.order
        end)
        -- and the rolls still waiting for you
        for _, id in ipairs(GetActiveLootRollIDs and GetActiveLootRollIDs() or {}) do
            StartRoll(id, C_Loot and C_Loot.GetLootRollDuration and C_Loot.GetLootRollDuration(id))
        end
    elseif event == "START_LOOT_ROLL" then
        StartRoll(encounterID, length)
    elseif event == "CONFIRM_LOOT_ROLL" then
        ConfirmRoll(encounterID, length)
    elseif event == "CANCEL_LOOT_ROLL" then
        if encounterID then EndRoll(encounterID) end
    elseif event == "CANCEL_ALL_LOOT_ROLLS" then
        local ids = {}
        for id in pairs(rolls) do ids[#ids + 1] = id end
        for _, id in ipairs(ids) do EndRoll(id) end
    elseif event == "LOOT_HISTORY_CLEAR_HISTORY" then
        for _, rec in pairs(ns.records) do rec.lost = true end
        ns.records = {}
        dirty = {}
    else
        encounterID = Plain(encounterID, "number")
        if not encounterID then return end
        dirty[encounterID] = true
        if not waiting then
            waiting = true
            C_Timer.After(0.1, Flush)
        end
    end
end)
