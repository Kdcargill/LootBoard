-- LootBoard: the window with every item being rolled on, one part per item.
local _, ns = ...
local Style = ns.Style

local PAD, BAR = 10, 4
local CHOICES = 24           -- the buttons to roll with
local SETTLE = 0.3           -- a button that just moved under the mouse takes no click for this long
local ROW = Style.ROW
local HEAD = 28              -- the title bar

local window
local open = {}    -- { rec, closeAt, part, choosing, turn }, from top to bottom
local parts = {}   -- the frames on the window from top to bottom, also those on their way out
local spare = {}   -- frames to use again
local moving = false
local hover        -- with rolls only under the mouse: the item the mouse is on
local hoverAt      -- how far down it stands
local reveal       -- it just opened: how far the mouse is from its top, to bring what doesn't fit into view
local gap = 0      -- and the empty space above the items, so that this one stays where it is
local Layout, Move
local ask         -- the box above the window that asks if you are sure

local function PlaceWindow()
    window:SetWidth(ns.db.width)
    Style.Place(window, ns.db, 355, 160, window.down)
    if ask then ask.place() end
end
local function Moved(x, y)
    ns.db.x, ns.db.y = x, y
    -- it stays where it was let go, also when it had come down to the item under the mouse
    hover, gap, window.gap, window.down = nil, 0, 0, 0
    PlaceWindow()
    Layout()
end

-- Once closed, later rolls in the same fight don't bring it back.
local function Close(entry)
    entry.rec.show, entry.rec.open = false, nil
    for i, e in ipairs(open) do
        if e == entry then table.remove(open, i) break end
    end
    Layout()
end

function ns.Dismiss(rec)
    for _, e in ipairs(open) do
        if e.rec == rec then return Close(e) end
    end
    rec.show = false
end

-- Does an item show everyone's roll? As the options say, until you click it. With rolls
-- only under the mouse, a click keeps an item open, and another one lets go of it.
local function Expanded(rec)
    if ns.db.hoverRolls then return rec.small == false or (hover ~= nil and hover.rec == rec) end
    if rec.small ~= nil then return not rec.small end
    return ns.db.startAs == "open"
end

-- One item: the same line as in the list of rolls, the time left under it, and
-- everyone's roll when it is expanded.
local function NewPart()
    local part = CreateFrame("Frame", nil, window.items)
    part:EnableMouse(true)
    part:SetClipsChildren(true) -- it grows and shrinks over what is in it
    Style.DragBy(part, window, Moved, true)
    local item = Style.NewItemLine(part, window, Moved, function(_, mouse)
        local rec = part.entry.rec
        if mouse == "RightButton" then -- takes it off the window, but not before you chose
            if not ns.Choosing(rec) or rec.info.fake then Close(part.entry) end
            return
        end
        if ns.db.hoverRolls then rec.small = rec.small == false else rec.small = Expanded(rec) end
        Layout()
    end)
    item:SetPoint("TOPLEFT", PAD, 0)
    item:SetPoint("TOPRIGHT", -PAD, 0)
    part.item = item
    part.time = Style.Text(item, 11)
    part.time:SetPoint("RIGHT", -7, 0)
    item.time = part.time

    -- Time left to roll, under the item: in the item's color, with a bright end.
    part.bar = CreateFrame("StatusBar", nil, part)
    part.bar:SetPoint("TOPLEFT", PAD, -Style.LINE)
    part.bar:SetPoint("TOPRIGHT", -PAD, -Style.LINE)
    part.bar:SetHeight(BAR)
    part.bar:SetMinMaxValues(0, 1)
    part.bar:SetStatusBarTexture(Style.WHITE)
    local back = part.bar:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(1, 1, 1, 0.10)
    part.spark = part.bar:CreateTexture(nil, "OVERLAY")
    part.spark:SetSize(2, BAR)
    part.spark:SetColorTexture(1, 1, 1, 0.9)

    -- Need, Greed and Pass, while you can still choose.
    part.choose = CreateFrame("Frame", nil, part)
    part.choose:SetHeight(CHOICES)
    part.buttons = {}
    for i = 1, 3 do
        part.buttons[i] = Style.NewChoice(part.choose, function(kind)
            if GetTime() - part.movedAt >= SETTLE then ns.Choose(part.entry.rec, kind) end
        end)
        part.buttons[i]:SetHeight(CHOICES)
    end

    part.rows = {}
    return part
end

local function Over(rec) return rec.info.done or rec.lost or false end

-- How a roll without a winner stands, in a word or two.
function ns.StatusText(rec)
    local info = rec.info
    if info.allPassed then return "All passed" end
    if info.done then return "Finished" end
    if rec.lost then return "Ended" end
    local total = #info.rolls + #info.waiting
    if total == 0 then return "Rolling" end
    return ("%d of %d"):format(#info.rolls, total)
end

local function UpdateBar(part, k)
    local rec = part.entry.rec
    local seconds, left = ns.TimeLeft(rec.info)
    if Over(rec) or not seconds then
        part.bar:Hide()
        part.time:SetText("")
        return
    end
    part.bar:SetShown(ns.db.showBar)
    left = Style.Near(part.left or left, left, k or 1, 0.0005)
    part.left = left
    part.bar:SetValue(left)
    part.spark:ClearAllPoints()
    part.spark:SetPoint("LEFT", math.max(0, left * (ns.db.width - 2 * PAD) - 2), 0)
    seconds = math.max(0, math.ceil(seconds))
    part.time:SetText(("%d:%02d"):format(math.floor(seconds / 60), seconds % 60))
    if seconds <= 10 then part.time:SetTextColor(unpack(Style.BAD)) else part.time:SetTextColor(1, 1, 1, 0.8) end
end

-- The rolls to list: people who passed can be left out in the options.
function ns.ShownRolls(rec)
    if ns.db.showPasses then return rec.info.rolls end
    local list = {}
    for _, r in ipairs(rec.info.rolls) do if r.kind ~= "pass" then list[#list + 1] = r end end
    return list
end

local function Fill(part, entry, index)
    part.entry = entry
    local rec, db = entry.rec, ns.db
    local expanded = Expanded(rec)
    part:SetWidth(db.width)
    Style.FillItemLine(part.item, rec, index, expanded)
    if db.barColor == "accent" then part.bar:SetStatusBarColor(Style.Accent())
    else part.bar:SetStatusBarColor(Style.QualityColor(rec.quality)) end

    -- From the item's top to the first name. The bar's strip stays when the
    -- bar goes, so the list doesn't jump.
    local height = Style.LINE + (db.showBar and BAR or 0) + 2
    local choosing = ns.Choosing(rec)
    if choosing ~= part.choosing then part.movedAt = GetTime() end
    part.choosing = choosing
    part.choose:SetShown(choosing)
    if choosing then
        local roll, wide = rec.roll, (db.width - 2 * PAD - 8) / 3
        part.choose:ClearAllPoints()
        part.choose:SetPoint("TOPLEFT", PAD, -height)
        part.choose:SetPoint("TOPRIGHT", -PAD, -height)
        for i, b in ipairs(part.buttons) do
            b:SetWidth(wide)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", (i - 1) * (wide + 4), 0)
        end
        part.buttons[1].paint("need", roll.canNeed, roll.whyNeed)
        if roll.canTransmog then part.buttons[2].paint("transmog", true)
        else part.buttons[2].paint("greed", roll.canGreed, roll.whyGreed) end
        part.buttons[3].paint("pass", true)
        height = height + CHOICES + 2
    end
    local left = PAD + Style.INDENT
    part.rowsLeft = left
    local rolls = expanded and ns.ShownRolls(rec) or {}
    -- made small: the names stay until the item has closed over them
    part.closing = not expanded and part.tall and ns.db.animate or false
    if not part.closing then
        part.rows = Style.MatchRows(part.rows, rolls, part)
        for i, roll in ipairs(rolls) do
            local row = part.rows[i]
            Style.FillRollRow(row, roll, rec.quality, i, db.width - left - PAD)
            row.to = height
            row:Show()
            height = height + ROW
        end
    end

    if #rolls > 0 then height = height + 4 end
    part.full = height
    UpdateBar(part)
end

-- Scrolls to a height, as far as there is something to see. It gets there in Move.
local function Room() return ns.db.height - HEAD - 1 end
local function Most() return math.max(0, math.ceil(window.full - Room())) end
local function ScrollTo(value)
    window.scrolled = math.max(0, math.min(Most(), value))
    moving = true
end

local function ShowView()
    local most, at = Most(), window.scrollAt
    -- Fitted to the items, the window ends where they do, and the empty space above them
    -- is left out too: its top comes down. The items stay where they are on the screen.
    local top, bottom = 0, Room()
    if ns.db.fit then
        top = math.floor(math.max(0, window.gap - at))
        bottom = math.max(top + 32, math.min(bottom, math.ceil(window.ends + 4 - at)))
    end
    window.view:SetSize(ns.db.width, bottom - top)
    window:SetHeight(HEAD + 1 + bottom - top)
    if window.down ~= top then
        window.down = top
        PlaceWindow()
    end
    window.view:SetVerticalScroll(at + top)
    local bar = window.bar
    bar:SetShown(most > 0)
    if most > 0 then
        local view = window.view:GetHeight()
        bar:GetThumbTexture():SetSize(4, math.max(24, view * view / (view + most)))
        window.quiet = true
        bar:SetMinMaxValues(0, most)
        bar:SetValue(math.min(most, at))
        window.quiet = false
    end
end

local function HideTooltip(part)
    if GameTooltip:IsOwned(part.item) or GameTooltip:IsOwned(part.item.hover) then GameTooltip:Hide() end
end

local function Release(part)
    part:Hide()
    part.entry, part.leaving, part.tall, part.y, part.left, part.choosing, part.closing = nil, nil, nil, nil, nil, nil, nil
    for _, row in ipairs(part.rows) do row.who, row.at = nil, nil row:Hide() end
    spare[#spare + 1] = part
end

-- Brings everything k of the way to where it belongs (1: all the way). Only the heights
-- of the items change; each one stands right under the one above it, so they never overlap.
function Move(k)
    moving = false
    local Near = Style.Near
    local closing = window.target == 0
    window.alpha = Near(window.alpha, window.target, k, 0.02)
    window:SetAlpha(window.alpha)
    if window.alpha ~= window.target then
        moving = true
    elseif closing then
        for _, part in ipairs(parts) do Release(part) end
        wipe(parts)
        window:Hide()
        return
    end
    if closing then return end -- the whole window fades as it is

    window.gap = Near(window.gap, gap, k)
    if window.gap ~= gap then moving = true end
    local y = 8 + window.gap
    for i = #parts, 1, -1 do
        local part = parts[i]
        if part.leaving and (k == 1 or part.tall < 1) then
            table.remove(parts, i)
            Release(part)
        end
    end
    for _, part in ipairs(parts) do
        local height, alpha = part.leaving and 0 or part.full, part.leaving and 0 or 1
        part.tall = Near(part.tall, height, k)
        part.alpha = Near(part.alpha, alpha, k, 0.02)
        if part.tall ~= height or part.alpha ~= alpha or part.leaving then moving = true end
        if Style.MoveRows(part.rows, k, part.rowsLeft, PAD) then moving = true end
        if part.closing and part.tall == part.full then
            part.closing = false
            part.rows = Style.MatchRows(part.rows, {}, part)
        end
        part:SetHeight(math.max(1, part.tall))
        part:SetAlpha(part.alpha)
        if part.at ~= y then
            part.at = y
            part:ClearAllPoints()
            part:SetPoint("TOPLEFT", 0, -y)
        end
        y = y + part.tall
    end
    window.items:SetSize(ns.db.width, math.max(window.full, y + 4))
    window.scrollAt = Near(window.scrollAt, window.scrolled, k)
    if window.scrollAt ~= window.scrolled then moving = true end
    window.ends = y
    ShowView()
end

-- What still needs your choice stands at the top, oldest first. Once you chose, an item
-- goes to the bottom: it closes where it was and opens up there. With the option Oldest item
-- at the top, every item keeps the place it got when it dropped.
local turns, drops = 0, 0
local function Sort()
    local was = {}
    for i, e in ipairs(open) do
        local choosing = ns.Choosing(e.rec) and true or false
        if e.choosing ~= choosing then
            turns = turns + 1
            e.choosing, e.turn, was[e] = choosing, turns, i
        end
    end
    table.sort(open, function(a, b)
        if ns.db.oldestFirst then return a.drop < b.drop end
        if a.choosing ~= b.choosing then return a.choosing end
        return a.turn < b.turn
    end)
    for i, e in ipairs(open) do
        if was[e] and was[e] ~= i and e.part then
            HideTooltip(e.part)
            e.part.leaving, e.part = true, nil
            if hover == e then hover = nil end
        end
    end
end

-- Puts the frames in the order of the items. One on its way out stays behind the one it followed.
local function SortParts()
    local sorted, behind, last = {}, {}, nil
    for _, part in ipairs(parts) do
        if not part.leaving then
            last = part
        elseif last then
            behind[last] = behind[last] or {}
            table.insert(behind[last], part)
        else
            sorted[#sorted + 1] = part
        end
    end
    for _, e in ipairs(open) do
        sorted[#sorted + 1] = e.part
        for _, part in ipairs(behind[e.part] or {}) do sorted[#sorted + 1] = part end
    end
    parts = sorted
end

-- "Looting this will bind it to you", in a small box right above the window, or under it
-- when there is no room above.
local function CreateAsk()
    ask = CreateFrame("Frame", "LootBoardConfirm", window)
    ask:EnableMouse(true)
    ask.paint = Style.Panel(ask)
    ask.text = Style.Text(ask, 12)
    ask.text:SetPoint("TOPLEFT", PAD, -9)
    ask.text:SetWordWrap(true)
    ask.text:SetJustifyH("CENTER")
    local function button(label, onClick)
        local btn = CreateFrame("Button", nil, ask)
        Style.Button(btn, label, onClick)
        return btn
    end
    ask.okay = button(OKAY, function()
        local answer = ask.answer
        ask:Hide()
        if answer then answer() end
    end)
    ask.cancel = button(CANCEL, function() ask:Hide() end)
    ask:SetScript("OnHide", function()
        ask.rec, ask.answer = nil, nil
        ask:Hide() -- also when the window under it went
    end)
    function ask.place()
        local width = ns.db.width
        local wide = (width - 2 * PAD - 4) / 2
        ask.text:SetWidth(width - 2 * PAD)
        local height = 9 + math.ceil(ask.text:GetStringHeight()) + 8
        for i, btn in ipairs({ ask.okay, ask.cancel }) do
            btn:SetSize(wide, CHOICES - 2)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", PAD + (i - 1) * (wide + 4), -height)
        end
        height = height + CHOICES - 2 + PAD
        ask:SetSize(width, height)
        ask:ClearAllPoints()
        local top = window:GetTop()
        if top and (top + 4 + height) * ns.db.scale > UIParent:GetHeight() then
            ask:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 0, -4)
        else
            ask:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 0, 4)
        end
    end
    table.insert(UISpecialFrames, "LootBoardConfirm") -- Escape is Cancel
end

-- Asks if you are sure about an item that binds. answer runs on Okay. A new question takes
-- the place of the last one, as in the game. Says if it could ask.
function ns.Ask(rec, answer)
    if not (window and window:IsShown() and rec and rec.open and ns.Choosing(rec)) then return false end
    if not ask then CreateAsk() end
    local r, g, b = Style.QualityColor(rec.quality)
    local name = C_Item.GetItemInfo(rec.info.link) or rec.info.link:match("%[(.-)%]") or "Item"
    ask.text:SetText(LOOT_NO_DROP:format(("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, name)))
    ask.rec, ask.answer = rec, answer
    ask.paint()
    ask.place()
    ask:Show()
    return true
end

function Layout()
    if not window then return end
    -- chosen another way, or too late: nothing left to ask
    if ask and ask.rec and not (ask.rec.open and ns.Choosing(ask.rec)) then ask:Hide() end
    local hovering = ns.db.hoverRolls
    if window.hovering ~= hovering then -- just switched: what was clicked before doesn't count
        window.hovering = hovering
        for _, e in ipairs(open) do e.rec.small = nil end
    end
    Sort()
    local show = #open > 0 or ns.testing == true -- in test mode it stays, to be placed
    local fresh = not window:IsShown()
    if show and fresh then window.alpha = 0 end
    window.target = show and 1 or 0

    local stays = {}
    for _, e in ipairs(open) do stays[e] = true end
    if not hovering or not stays[hover or 0] then hover = nil end
    for _, part in ipairs(parts) do
        if not part.leaving and not stays[part.entry] then
            HideTooltip(part)
            part.leaving = true
        end
    end
    local y, choices = 8, 0
    local over -- how far down the item under the mouse comes on its own
    for i, e in ipairs(open) do
        local part = e.part
        if not part then
            part = table.remove(spare) or NewPart()
            e.part, part.entry = part, e
            parts[#parts + 1] = part
        end
        Fill(part, e, i)
        if not part.tall then -- new: it opens up, or comes in with the window
            part.tall, part.alpha, part.at = fresh and part.full or 0, fresh and 1 or 0, nil
        end
        if part.choosing then choices = choices + 1 end
        if e == hover then over = y end
        y = y + part.full
        part:Show()
        for _, f in ipairs({ part.item, part.item.hover }) do
            if GameTooltip:IsOwned(f) then f:UpdateTooltip() end
        end
    end
    -- An item above it that closes leaves its room at the top, so nothing moves away from the mouse.
    if not hovering then gap = 0 elseif over then
        hoverAt = hoverAt or hover.part.at or over
        gap = math.max(0, hoverAt - over)
    end
    -- What of its rolls doesn't fit comes up, with the line of the next item, into that room first. Never so
    -- far that the mouse is off it, and never from under its buttons.
    local up = 0
    if reveal and over and not hover.part.choosing then
        local part = hover.part
        local below = open[#open] ~= hover and Style.LINE or 0
        up = over + gap + part.full + 4 + below - window.scrolled - Room()
        up = math.max(0, math.min(up, part.full - reveal - 5, over + gap - window.scrolled))
        local room = math.min(gap, up)
        gap, hoverAt, up = gap - room, hoverAt - room, up - room
    end
    reveal = nil
    y = 8 + gap
    for _, e in ipairs(open) do
        local part = e.part
        if part.y ~= y then part.movedAt = GetTime() end
        part.y = y
        y = y + part.full
    end
    SortParts()
    window.full = y + 4
    ScrollTo(window.scrolled + up)
    if choices > 0 then
        window.count:SetText(choices .. " to choose")
        window.count:SetTextColor(Style.Accent())
    elseif show then
        window.count:SetText(#open == 1 and "1 item" or #open .. " items")
        window.count:SetTextColor(1, 1, 1, Style.DIM)
    end
    window.count:SetShown(ns.db.width >= 230) -- no room for it beside the name in a narrow window
    window.title:SetTextColor(Style.Accent())
    window.paint()
    if show then
        window.title:SetText(ns.testing and "Test mode" or "LootBoard")
        window.showAll(#open > 0)
        window.empty:SetShown(#open == 0)
        window:Show()
    end
    -- the first step: a new window has everything in its place and only fades in
    Move(ns.db.animate and 0 or 1)
end

-- Rolls only under the mouse: opens the item it is on and closes the last one.
local function Hover()
    if not ns.db.hoverRolls then return end
    local inside, over = window.view:IsMouseOver(), nil
    if inside then
        for _, e in ipairs(open) do
            if e.part and e.part:IsMouseOver() then over = e break end
        end
    end
    if over == hover and (inside or gap == 0) then return end
    hover, hoverAt, reveal = over, nil, nil
    if over then
        local part, _, mouse = over.part, GetCursorPosition()
        hoverAt = part.at
        reveal = math.max(0, math.min(part.tall, part:GetTop() - mouse / part:GetEffectiveScale()))
    end
    if not inside then gap = 0 end
    Layout()
end

-- Moves the bars and takes finished items off. Runs only while the window is open.
local function Tick()
    local now = GetTime()
    -- The mouse anywhere on the window holds all of it, so nothing moves away under it.
    local hold = ns.db.keepOpen or window:IsMouseOver()
    local closing
    for _, e in ipairs(open) do
        local part = e.part
        if part then
            local rec = e.rec
            if part.choosing and not ns.Choosing(rec) then return ns.Offer(rec) end -- too late to choose
            if not Over(rec) then
                -- no result came: the time ran out, or we left the group
                local left = ns.TimeLeft(rec.info)
                if (left and left < -30) or (not left and now - rec.changed > 330) then
                    rec.lost = true
                    Layout()
                    return
                end
            elseif hold then
                e.closeAt = nil
            else
                e.closeAt = e.closeAt or now + ns.db.linger
                if e.closeAt <= now then closing = e end
            end
        end
    end
    if closing then Close(closing) end
end

local function CreateWindow()
    if window then return end
    window = CreateFrame("Frame", "LootBoardFrame", UIParent)
    Style.Movable(window)
    window:EnableMouse(true)
    window.paint = Style.Panel(window)
    Style.DragBy(window, window, Moved, true)
    window.title = Style.Text(window, 13)
    window.title:SetPoint("TOPLEFT", PAD + 21, -8)
    window.logo = window:CreateTexture(nil, "ARTWORK")
    window.logo:SetTexture(ns.LOGO)
    window.logo:SetSize(16, 16)
    window.logo:SetPoint("TOPLEFT", PAD, -7)
    window.title:SetText("LootBoard")
    window.close = Style.CloseButton(window, function()
        if ns.testing then return ns.StopTest() end
        if ns.CloseAll(true) then ns.Say("choose Need, Greed or Pass first; the rest is closed.") end
    end)
    window.close:SetPoint("TOPRIGHT", -6, -6)
    window.showAll = Style.AllButtons(window, 6, function(small)
        for _, e in ipairs(open) do e.rec.small = small end
        Layout()
    end)
    window.count = Style.Text(window, 11)
    window.count:SetPoint("TOPRIGHT", -66, -9)
    window.count:SetTextColor(1, 1, 1, Style.DIM)
    window.empty = Style.Text(window, 11)
    window.empty:SetPoint("CENTER", window, "CENTER", 0, -HEAD / 2)
    window.empty:SetText("Waiting for a roll")
    window.empty:SetTextColor(1, 1, 1, Style.DIM)
    local rule = window:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", 1, -HEAD + 1)
    rule:SetPoint("TOPRIGHT", -1, -HEAD + 1)
    rule:SetHeight(1)
    rule:SetColorTexture(1, 1, 1, 0.08)
    -- The items scroll inside the window, which keeps its size.
    window.view = CreateFrame("ScrollFrame", nil, window)
    window.view:SetPoint("TOPLEFT", 0, -HEAD)
    window.items = CreateFrame("Frame", nil, window.view)
    window.items:SetSize(1, 1)
    window.view:SetScrollChild(window.items)
    window.scrolled, window.scrollAt, window.full, window.alpha, window.target = 0, 0, 0, 0, 0
    window.gap, window.hovering = 0, ns.db.hoverRolls
    window.down, window.ends = 0, 8
    window:SetHeight(ns.db.height)
    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel", function(_, delta)
        ScrollTo(window.scrolled - delta * 40)
        if not ns.db.animate then Move(1) end
    end)
    local bar = CreateFrame("Slider", nil, window)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(4)
    bar:SetPoint("TOPRIGHT", -3, -HEAD - 3)
    bar:SetPoint("BOTTOMRIGHT", -3, 4)
    bar:SetMinMaxValues(0, 0)
    bar:SetThumbTexture(Style.WHITE)
    bar:GetThumbTexture():SetVertexColor(1, 1, 1, 0.35)
    bar:SetScript("OnValueChanged", function(_, value)
        if window.quiet then return end -- not dragged, only following
        window.scrolled, window.scrollAt = value, value
        ShowView()
    end)
    window.bar = bar
    PlaceWindow()
    window:Hide()
    local wait = 0
    window:SetScript("OnUpdate", function(_, elapsed)
        local k = Style.Ease(elapsed)
        for _, e in ipairs(open) do if e.part then UpdateBar(e.part, k) end end
        if moving then Move(k) end
        wait = wait + elapsed
        if wait < 0.05 then return end
        wait = 0
        Hover()
        Tick()
    end)
end

local lastSound = -10
-- Puts a drop on the window, or updates it if it is already there.
function ns.Show(rec)
    if ns.testing and not rec.info.fake then ns.StopTest("real loot dropped, so test mode is off.") end
    CreateWindow()
    for _, e in ipairs(open) do
        if e.rec == rec then return Layout() end
    end
    if #open == 0 then window.scrolled, window.scrollAt = 0, 0 end
    drops = drops + 1
    open[#open + 1] = { rec = rec, drop = drops }
    rec.open = true
    -- one sound for drops that come together
    if ns.db.soundNew and GetTime() - lastSound > 1 then
        lastSound = GetTime()
        PlaySound(SOUNDKIT.UI_BONUS_LOOT_ROLL_END)
    end
    Layout()
end

function ns.OpenWindow()
    CreateWindow()
    Layout()
end

function ns.OpenCount() return #open end

-- Is the group still rolling on something in the window?
function ns.RealRolling()
    for _, e in ipairs(open) do
        if not e.rec.info.fake and not Over(e.rec) then return true end
    end
    return false
end

-- careful: keep what still waits for your choice. Says if there was any.
function ns.CloseAll(careful)
    local kept = {}
    for _, e in ipairs(open) do
        if careful and ns.Choosing(e.rec) then kept[#kept + 1] = e else e.rec.show, e.rec.open = false, nil end
    end
    open = kept
    Layout()
    return #kept > 0
end

-- After a setting changed.
function ns.RefreshWindow()
    if not window then return end
    PlaceWindow()
    Layout()
end
