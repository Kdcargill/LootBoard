-- LootBoard: the list of this session's rolls (/lootboard). Click an item to see everyone's roll.
local _, ns = ...
local Style = ns.Style

local WIDTH, PAD, HEAD, LINE, ROW = 290, 10, 35, Style.LINE + 2, Style.ROW
local TOP = HEAD + 8
local MAX_HEIGHT = 400       -- of the list; longer ones scroll

local window
local list = {}              -- every item, newest first: { rec, index, full }
local blocks, spare = {}, {} -- rec -> the frame it is drawn in, and frames to use again
local heights = {}           -- rec -> how high it is right now
local offset, at = 0, 0      -- how far it should be scrolled, and how far it is
local total = 0              -- how high all items are together
local moving, closing = false, false
local Draw, Move

local function Saved()
    if type(ns.db.history) ~= "table" then ns.db.history = {} end
    return ns.db.history
end
local function Place() Style.Place(window, Saved(), -635, 200) end
local function Moved(x, y)
    ns.db.history = { x = x, y = y }
    Place()
end

local function Toggle(line)
    line.rec.expanded = not line.rec.expanded or nil
    Draw()
end

local function Build()
    window = CreateFrame("Frame", "LootBoardHistory", UIParent)
    window:SetSize(WIDTH, 100)
    window:Hide()
    Style.Movable(window)
    window:EnableMouse(true)
    window:EnableMouseWheel(true)
    window.paint = Style.Panel(window)
    Style.DragBy(window, window, Moved, true)
    Place()
    table.insert(UISpecialFrames, "LootBoardHistory") -- Escape closes it
    local title = Style.Text(window, 14)
    title:SetPoint("TOPLEFT", 14, -11)
    title:SetText("LootBoard")
    window.title = title
    local rule = window:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(1, 1, 1, 0.06)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 1, -HEAD + 1)
    rule:SetPoint("TOPRIGHT", -1, -HEAD + 1)
    window.close = Style.CloseButton(window, function() ns.ToggleHistory() end)
    window.close:SetPoint("TOPRIGHT", -9, -9)
    window.showAll = Style.AllButtons(window, 9, function(small)
        for _, item in ipairs(list) do item.rec.expanded = not small or nil end
        Draw()
    end)
    window.empty = Style.Text(window, 12)
    window.empty:SetPoint("TOPLEFT", 14, -HEAD - 12)
    window.empty:SetTextColor(1, 1, 1, Style.DIM)
    window.empty:SetText("No rolls yet this session.")
    window.thumb = window:CreateTexture(nil, "OVERLAY")
    window.thumb:SetWidth(3)
    window.thumb:SetColorTexture(1, 1, 1, 0.3)
    window:SetScript("OnMouseWheel", function(_, delta)
        offset = math.max(0, math.min(total - MAX_HEIGHT, offset - delta * 1.5 * LINE))
        moving = true
        if not ns.db.animate then Move(1) end
    end)
    -- What doesn't fit is cut off here.
    window.view = CreateFrame("Frame", nil, window)
    window.view:SetPoint("TOPLEFT", 0, -TOP)
    window.view:SetPoint("TOPRIGHT", 0, -TOP)
    window.view:SetClipsChildren(true)
    window.alpha = 0
    window:SetScript("OnUpdate", function(_, elapsed)
        if moving then Move(Style.Ease(elapsed)) end
    end)
    window:SetScript("OnHide", function() closing = false end)
end

-- One item: its line, and everyone's roll under it when it is expanded.
local function NewBlock()
    local block = CreateFrame("Frame", nil, window.view)
    block:SetClipsChildren(true)
    block.line = Style.NewItemLine(block, window, Moved, Toggle)
    block.line:SetPoint("TOPLEFT", PAD, 0)
    block.line:SetPoint("TOPRIGHT", -PAD, 0)
    block.rolls = {}
    return block
end

local function Fill(block, item)
    local rec = item.rec
    Style.FillItemLine(block.line, rec, item.index, rec.expanded)
    if rec.info.fake then block.line.name:SetText(block.line.name:GetText() .. " |cff999999(test)|r") end
    -- made small: the names stay until the item has closed over them
    if not rec.expanded and heights[rec] > item.full then return end
    local rolls = rec.expanded and ns.ShownRolls(rec) or {}
    block.rolls = Style.MatchRows(block.rolls, rolls, block)
    for i, roll in ipairs(rolls) do
        local row = block.rolls[i]
        Style.FillRollRow(row, roll, rec.quality, i, WIDTH - 2 * PAD - Style.INDENT)
        row.to = LINE + (i - 1) * ROW
        row:Show()
    end
end

local function Release(rec)
    local block = blocks[rec]
    blocks[rec] = nil
    if GameTooltip:IsOwned(block.line) or GameTooltip:IsOwned(block.line.hover) then GameTooltip:Hide() end
    for _, row in ipairs(block.rolls) do row.who, row.at = nil, nil row:Hide() end
    block.at = nil
    block:Hide()
    spare[#spare + 1] = block
end

-- Brings everything k of the way to where it belongs. Only items in sight have a frame.
function Move(k)
    moving = false
    local Near = Style.Near
    local alpha = closing and 0 or 1
    window.alpha = Near(window.alpha, alpha, k, 0.02)
    window:SetAlpha(window.alpha)
    if window.alpha ~= alpha then moving = true elseif closing then return window:Hide() end

    at = Near(at, offset, k)
    if at ~= offset then moving = true end
    local y, seen = -at, {}
    for _, item in ipairs(list) do
        local rec = item.rec
        local height = Near(heights[rec], item.full, k)
        heights[rec] = height
        if height ~= item.full then moving = true end
        if y + height > 0 and y < MAX_HEIGHT then
            seen[rec] = true
            local block = blocks[rec]
            if not block then
                block = table.remove(spare) or NewBlock()
                blocks[rec] = block
                Fill(block, item)
                block:Show()
            end
            if Style.MoveRows(block.rolls, k, PAD + Style.INDENT, PAD) then moving = true end
            if not rec.expanded and height == item.full and block.rolls[1] and block.rolls[1].who then Fill(block, item) end
            block:SetHeight(math.max(1, height))
            if block.at ~= y then
                block.at = y
                block:ClearAllPoints()
                block:SetPoint("TOPLEFT", 0, -y)
                block:SetPoint("TOPRIGHT", 0, -y)
            end
        end
        y = y + height
    end
    for rec in pairs(blocks) do if not seen[rec] then Release(rec) end end

    local now = math.min(MAX_HEIGHT, y + at)
    window.view:SetHeight(math.max(1, now))
    window:SetHeight(TOP + now + (#list == 0 and 32 or 0) + 6)
    local most = total - MAX_HEIGHT
    window.thumb:SetShown(most > 0)
    if most > 0 then
        local size = math.max(20, MAX_HEIGHT * MAX_HEIGHT / total)
        window.thumb:SetHeight(size)
        window.thumb:ClearAllPoints()
        window.thumb:SetPoint("TOPRIGHT", -3, -TOP - (MAX_HEIGHT - size) * math.min(1, at / most))
    end
end

function Draw()
    local fresh = not window:IsShown() -- then everything is in its place and only fades in
    local old = heights
    list, heights, total = {}, {}, 0
    for i = #ns.recent, 1, -1 do
        local rec = ns.recent[i]
        if ns.Counts(rec) then
            local rolls = rec.expanded and #ns.ShownRolls(rec) or 0
            local full = LINE + (rolls > 0 and rolls * ROW + 4 or 0)
            list[#list + 1] = { rec = rec, index = #list + 1, full = full }
            heights[rec] = fresh and full or old[rec] or 0
            total = total + full
        end
    end
    for rec in pairs(blocks) do if not heights[rec] then Release(rec) end end
    for _, item in ipairs(list) do
        if blocks[item.rec] then Fill(blocks[item.rec], item) end
    end
    offset = math.max(0, math.min(offset, total - MAX_HEIGHT))
    if fresh then window.alpha, at = 0, offset end
    window.title:SetTextColor(Style.Accent())
    window.paint()
    window.empty:SetShown(#list == 0)
    window.showAll(#list > 0)
    Move(ns.db.animate and 0 or 1)
end

function ns.RefreshHistory()
    if window and window:IsShown() then Draw() end
end

function ns.PlaceHistory()
    if window then Place() end
end

function ns.ToggleHistory()
    if not window then Build() end
    if window:IsShown() and not closing then
        closing = true
        return Move(ns.db.animate and 0 or 1)
    end
    closing = false
    if not window:IsShown() then offset = 0 end
    Draw()
    window:Show()
end
