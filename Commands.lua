-- LootBoard: the test mode, the /lootboard command and the addon menu button.
local _, ns = ...

function ns.Say(text)
    local r, g, b = ns.Style.Accent()
    print(("|cff%02x%02x%02xLootBoard:|r %s"):format(r * 255, g * 255, b * 255, text))
end
local Say = ns.Say

---------------------------------------------------------------------------
-- Test mode: made-up rolls that keep coming, to place the window and try the
-- options without a group. It ends when it is switched off, when the window is
-- closed, at a /reload, or when real loot comes.
---------------------------------------------------------------------------
-- The first three are always the same. You roll with the buttons, so your own pick here
-- is only the number you get. Numbers only come for the best kind of roll.
local FIRST = {
    { item = 2140, quality = 2, length = 14, picks = {
        { "You", nil, nil, 47 }, { "Brannoc", "WARRIOR", "greed", 88 }, { "Sylwen", "PRIEST", "pass" },
        { "Tarquin", "MAGE", "greed", 12 }, { "Oakheart", "DRUID", "greed", 63 } } },
    { item = 12940, quality = 3, length = 18, picks = {
        { "You", nil, nil, 91 }, { "Brannoc", "WARRIOR", "need", 74 }, { "Sylwen", "PRIEST", "pass" },
        { "Tarquin", "MAGE", "greed" }, { "Oakheart", "DRUID", "pass" } } },
    { item = 12640, quality = 4, length = 22, noNeed = true, picks = {
        { "You", nil, nil, 36 }, { "Brannoc", "WARRIOR", "need", 98 }, { "Sylwen", "PRIEST", "pass" },
        { "Tarquin", "MAGE", "pass" }, { "Oakheart", "DRUID", "greed" } } },
}
-- After that anything goes. These items ship with the client, so they show at once.
local ITEMS = {
    { 864, 2 }, { 1893, 2 }, { 1566, 2 }, { 7961, 3 }, { 6975, 3 }, { 7960, 3 }, { 8345, 3 },
    { 12640, 4 }, { 14152, 4 }, { 14146, 4 }, { 19019, 5 }, { 17182, 5 },
}
local PEOPLE = {
    { "Brannoc", "WARRIOR" }, { "Sylwen", "PRIEST" }, { "Tarquin", "MAGE" }, { "Oakheart", "DRUID" },
    { "Kessara", "HUNTER" }, { "Dorgrim", "PALADIN" }, { "Mokrah", "SHAMAN" }, { "Velisse", "WARLOCK" }, { "Nimble", "ROGUE" },
}
local CHOICES = { "need", "greed", "greed", "pass" }
local EVERY, ROLLING, MOST = 4, 3, 5 -- seconds between new items, rolls going at once, items in the window

local run = 0        -- goes up at each start and stop, so timers of an older run do nothing
local ends = {}      -- when each made-up roll ends

local function Wanted(quality) return ns.db["quality" .. quality] end

local function Shuffle(list)
    for i = #list, 2, -1 do
        local j = math.random(i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

local function RandomDrop()
    local items = {}
    for _, it in ipairs(ITEMS) do if Wanted(it[2]) then items[#items + 1] = it end end
    if #items == 0 then return end
    local people = {}
    for i, p in ipairs(PEOPLE) do people[i] = p end
    Shuffle(people)
    local picks = { { "You" } }
    for i = 1, 4 do picks[i + 1] = { people[i][1], people[i][2], CHOICES[math.random(#CHOICES)] } end
    return { item = items[math.random(#items)][1], length = math.random(12, 22), picks = Shuffle(picks), noNeed = math.random(4) == 1 }
end

local function Play(drop)
    local mine = run
    local info = { fake = true, id = drop.item, link = "item:" .. drop.item, start = GetTime(), duration = drop.length,
        rolls = {}, waiting = {}, done = false, allPassed = false }
    local rec = { info = info, changed = GetTime(), show = true }
    ns.Remember(rec)
    ends[#ends + 1] = GetTime() + drop.length
    local entries = {}
    for i, p in ipairs(drop.picks) do
        local name, class = p[1], p[2]
        if name == "You" then name, class = UnitName("player"), select(2, UnitClass("player")) end
        entries[i] = { name = name, class = class, kind = "waiting", winner = false, me = p[1] == "You" }
        info.waiting[i] = entries[i]
    end
    local function update()
        table.sort(info.rolls, ns.BetterRoll)
        ns.Offer(rec)
        ns.Announce(rec)
        ns.RefreshHistory()
    end
    local function pick(entry, kind)
        entry.kind = kind
        for j, w in ipairs(info.waiting) do if w == entry then table.remove(info.waiting, j) break end end
        info.rolls[#info.rolls + 1] = entry
    end
    ns.WithQuality(rec, function()
        if mine ~= run then return end
        info.start = GetTime()
        rec.roll = { ends = info.start + drop.length, total = drop.length, open = true, canNeed = not drop.noNeed, canGreed = true,
            whyNeed = "Made up for the test: your class can't need this." }
        for i, p in ipairs(drop.picks) do
            local entry = entries[i]
            if entry.me then
                local function choose(kind)
                    if mine ~= run or not rec.roll.open then return end
                    rec.roll.open = false
                    pick(entry, kind)
                    update()
                end
                rec.choose = function(kind)
                    -- an epic binds here, to show the question that comes with it
                    if kind ~= "pass" and rec.quality == 4 and ns.Ask(rec, function() choose(kind) end) then return end
                    choose(kind)
                end
            else
                C_Timer.After(i * drop.length / 7, function()
                    if mine ~= run then return end
                    pick(entry, p[3])
                    update()
                end)
            end
        end
        update()
        C_Timer.After(drop.length, function()
            if mine ~= run then return end
            rec.choose("pass") -- like the game, when you don't choose in time
            local kinds, used, best = {}, {}, nil
            for _, e in ipairs(entries) do kinds[e.kind] = true end
            local top = kinds.need and "need" or kinds.greed and "greed"
            for i, p in ipairs(drop.picks) do
                local e = entries[i]
                if e.kind == top then
                    local n = p[4]
                    while not n or used[n] do n = math.random(100) end -- no ties
                    used[n], e.roll = true, n
                    if not best or n > best.roll then best = e end
                end
            end
            if best then best.winner = true else info.allPassed = true end
            info.done = true
            update()
        end)
    end)
end

local function KeepComing(mine)
    C_Timer.After(EVERY, function()
        if mine ~= run then return end
        for i = #ends, 1, -1 do if ends[i] <= GetTime() then table.remove(ends, i) end end
        if #ends < ROLLING and ns.OpenCount() < MOST then
            local drop = RandomDrop()
            if drop then Play(drop) end
        end
        KeepComing(mine)
    end)
end

function ns.StartTest()
    if ns.testing then return end
    if ns.RealRolling() then return Say("your group is rolling on real loot. Try test mode again after that.") end
    ns.CloseAll()
    run = run + 1
    ns.testing = true
    wipe(ends)
    ns.OpenWindow()
    for _, drop in ipairs(FIRST) do if Wanted(drop.quality) then Play(drop) end end
    KeepComing(run)
    ns.RefreshHistory()
    ns.RefreshOptions()
    Say("test mode is on, with made-up rolls. Try Need, Greed and Pass, and drag the window where you want it. The x or /lootboard test ends it.")
end

function ns.StopTest(why)
    if not ns.testing then return end
    run = run + 1
    ns.testing = false
    ns.CloseAll()
    for i = #ns.recent, 1, -1 do if ns.recent[i].info.fake then table.remove(ns.recent, i) end end
    ns.RefreshHistory()
    ns.RefreshOptions()
    Say(why or "test mode is off.")
end

function ns.ToggleTest()
    if ns.testing then ns.StopTest() else ns.StartTest() end
end

local HELP = {
    "/lootboard options: all settings, also under the dice at the minimap",
    "/lootboard: the list of this session's rolls",
    "/lootboard test: test mode on or off, with made-up rolls",
    "/lootboard time 10: seconds a finished roll stays",
    "/lootboard size 100: window size in percent",
    "/lootboard reset: back to the first position and size",
}

-- After any setting changed.
function ns.Apply()
    ns.TakeOver()
    ns.RefreshWindow()
    ns.PlaceHistory()
    ns.RefreshHistory()
    ns.RefreshOptions()
    ns.PlaceMinimapButton()
end

-- Saved spots are measured in the window's own scale.
local function Rescale(saved, ratio)
    if saved and saved.x and saved.y then saved.x, saved.y = saved.x * ratio, saved.y * ratio end
end

function ns.SetScale(scale)
    local db = ns.db
    Rescale(db, db.scale / scale)
    Rescale(db.history, db.scale / scale)
    db.scale = scale
    ns.Apply()
end

function ns.ResetPositions()
    local db = ns.db
    db.x, db.y, db.history = nil, nil, nil
    ns.Apply()
end

SLASH_LOOTBOARD1 = "/lootboard"
SlashCmdList.LOOTBOARD = function(msg)
    local db = ns.db
    local word, value = (msg or ""):lower():match("^%s*(%S*)%s*(%S*)")
    value = tonumber(value)
    if word == "" then
        ns.ToggleHistory()
    elseif word == "test" then
        ns.ToggleTest()
    elseif word == "options" or word == "config" then
        ns.ToggleOptions()
    elseif word == "time" and value and value >= 1 and value <= 120 then
        db.linger = value
        ns.Apply()
        Say(("finished rolls stay for %d seconds."):format(value))
    elseif word == "size" and value and value >= 50 and value <= 200 then
        ns.SetScale(value / 100)
        Say(("size %d%%."):format(value))
    elseif word == "reset" then
        db.scale = 1
        ns.ResetPositions()
        Say("positions and size are back to the start.")
    else
        for _, line in ipairs(HELP) do Say(line) end
    end
end

-- The dice in the minimap's addon menu, the same as the minimap button.
function LootBoard_OnAddonCompartmentClick(_, button)
    ns.MinimapClick(button)
end
