-- LootBoard: the look. The same palette, font, thin borders and list shades as ShadyDealer
-- and Shardwise. If EllesmereUI is installed, its accent color and font are used,
-- so all of them match.
local _, ns = ...

local Style = {}
ns.Style = Style

Style.BG = { 0.069, 0.058, 0.047 }
Style.DIM = 0.53
Style.BAD = { 0.95, 0.35, 0.30 }
local BRONZE = { 220 / 255, 167 / 255, 127 / 255 }
local WHITE = "Interface\\Buttons\\WHITE8X8"
Style.WHITE = WHITE

local function FromEUI(method)
    local E = _G.EllesmereUI
    if E and E[method] then
        local ok, a, b, c = pcall(E[method])
        if ok and a then return a, b, c end
    end
end

function Style.Accent()
    local r, g, b = FromEUI("GetAccentColor")
    if r then return r, g, b end
    return BRONZE[1], BRONZE[2], BRONZE[3]
end

function Style.Text(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FromEUI("GetFontPath") or STANDARD_TEXT_FONT, size, "")
    if not fs:GetFont() then fs:SetFont(STANDARD_TEXT_FONT, size, "") end
    fs:SetShadowColor(0, 0, 0, 0.8)
    fs:SetShadowOffset(1, -1)
    fs:SetWordWrap(false)
    fs:SetJustifyH("LEFT")
    fs:SetTextColor(1, 1, 1, 1)
    return fs
end

-- A thin line on every side. Returns a function that changes its color.
function Style.Border(frame, r, g, b, a)
    local edges = {}
    for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = frame:CreateTexture(nil, "OVERLAY", nil, 7)
        t:SetPoint(p[1])
        t:SetPoint(p[2])
        if i <= 2 then t:SetHeight(1) else t:SetWidth(1) end
        edges[i] = t
    end
    local function paint(nr, ng, nb, na)
        for _, t in ipairs(edges) do t:SetColorTexture(nr, ng, nb, na) end
    end
    paint(r, g, b, a)
    return paint
end

function Style.Panel(frame)
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetAllPoints()
    bg:SetColorTexture(Style.BG[1], Style.BG[2], Style.BG[3], 0.96)
    Style.Border(frame, 1, 1, 1, 0.08)
    -- how solid the background is, from the options
    return function() bg:SetColorTexture(Style.BG[1], Style.BG[2], Style.BG[3], ns.db.opacity / 100) end
end

function Style.CloseButton(frame, onClick)
    local close = CreateFrame("Button", nil, frame)
    close:SetSize(16, 16)
    local bg = close:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    local border = Style.Border(close, 1, 1, 1, 1)
    local x = Style.Text(close, 12)
    x:SetPoint("CENTER", 0, 1)
    x:SetText("x")
    -- Looks like the Need, Greed and Pass buttons, and turns red under the mouse.
    local function paint(over)
        if over then
            bg:SetColorTexture(0.50, 0.14, 0.11, 1)
            border(0.72, 0.26, 0.20, 1)
            x:SetTextColor(1, 1, 1, 1)
        else
            bg:SetColorTexture(0.089, 0.080, 0.072, 0.6)
            border(1, 1, 1, 0.3)
            x:SetTextColor(1, 1, 1, 0.75)
        end
    end
    paint(false)
    close:SetScript("OnEnter", function() paint(true) end)
    close:SetScript("OnLeave", function() paint(false) end)
    close:SetScript("OnClick", onClick)
    return close
end

-- Expand all and collapse all, left of a close button that is `edge` from the corner. onClick(small) does it.
-- Returns a function that shows or hides them.
function Style.AllButtons(frame, edge, onClick)
    local function make(sign, title, place, small)
        local btn = CreateFrame("Button", nil, frame)
        btn:SetSize(16, 16)
        btn:SetPoint("TOPRIGHT", -edge - place * 19, -edge)
        Style.Button(btn, "", function() onClick(small) end)
        for i = 1, sign == "+" and 2 or 1 do
            local line = btn:CreateTexture(nil, "ARTWORK")
            line:SetColorTexture(1, 1, 1, 0.75)
            line:SetSize(i == 1 and 8 or 2, i == 1 and 2 or 8)
            line:SetPoint("CENTER")
        end
        local enter, leave = btn:GetScript("OnEnter"), btn:GetScript("OnLeave")
        btn:SetScript("OnEnter", function()
            enter()
            Style.Tooltip(btn, title, {})
        end)
        btn:SetScript("OnLeave", function()
            leave()
            if GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
        end)
        return btn
    end
    frame.collapse = make("-", "Collapse all", 1, true)
    frame.expand = make("+", "Expand all", 2, false)
    return function(shown)
        frame.collapse:SetShown(shown)
        frame.expand:SetShown(shown)
    end
end

-- The shade behind a list row: a tint of the item's quality, every other row a little
-- lighter, stronger for the winner.
local SHADE = { [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 } }
function Style.Shade(tex, quality, index, picked)
    local c = SHADE[quality] or SHADE[2]
    tex:SetColorTexture(c[1], c[2], c[3], picked and 0.24 or index % 2 == 1 and 0.13 or 0.08)
end

function Style.QualityColor(quality)
    local c = ITEM_QUALITY_COLORS[quality] or ITEM_QUALITY_COLORS[1]
    return c.r, c.g, c.b
end

function Style.ClassColor(class)
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

-- A player's name in class color, for use inside a longer text.
function Style.Colored(entry)
    local r, g, b = Style.ClassColor(entry.class)
    return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, entry.name)
end

local function SetClassIcon(tex, class)
    local atlas = class and "classicon-" .. class:lower()
    tex:SetTexCoord(0, 1, 0, 1)
    if atlas and C_Texture.GetAtlasInfo(atlas) then
        tex:SetAtlas(atlas)
    elseif class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then
        tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        tex:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class]))
    else
        tex:SetTexture(134400) -- question mark
    end
end

local ROLL_ART = {
    need     = { "lootroll-icon-need", "Interface\\Buttons\\UI-GroupLoot-Dice-Up" },
    greed    = { "lootroll-icon-greed", "Interface\\Buttons\\UI-GroupLoot-Coin-Up" },
    transmog = { "lootroll-icon-transmog", "Interface\\Buttons\\UI-GroupLoot-DE-Up" },
    pass     = { "lootroll-icon-pass", "Interface\\Buttons\\UI-GroupLoot-Pass-Up" },
}
function Style.SetRollIcon(tex, kind)
    local art = ROLL_ART[kind]
    if C_Texture.GetAtlasInfo(art[1]) then tex:SetAtlas(art[1]) else tex:SetTexture(art[2]) end
end

-- One player's roll: class icon, name in class color, how they rolled, the number.
Style.ROW = 20
-- Movement. Everything that moves covers the same part of what is left in the same
-- time, so it starts quickly and lands softly, at any frame rate.
function Style.Ease(elapsed)
    return ns.db.animate and 1 - math.exp(-14 * elapsed) or 1
end

-- One step from a to b, landing on b once it's that close.
function Style.Near(a, b, k, close)
    a = a + (b - a) * k
    if math.abs(b - a) < (close or 0.4) then return b end
    return a
end

-- Puts roll rows in the order of rolls, so that a player keeps their row and it can
-- slide to its new place.
function Style.MatchRows(rows, rolls, parent)
    local byName, spare, list = {}, {}, {}
    for _, row in ipairs(rows) do
        if row.who and not byName[row.who] then byName[row.who] = row else spare[#spare + 1] = row end
    end
    for i, roll in ipairs(rolls) do
        list[i] = byName[roll.name]
        byName[roll.name] = nil
    end
    for _, row in pairs(byName) do spare[#spare + 1] = row end
    for i, roll in ipairs(rolls) do
        if not list[i] then
            list[i] = table.remove(spare) or Style.NewRollRow(parent)
            list[i].at = nil
        end
        list[i].who = roll.name
    end
    for _, row in ipairs(spare) do
        row.who, row.at = nil, nil
        row:Hide()
        list[#list + 1] = row
    end
    return list
end

-- Moves rows towards where they belong (row.to). True while one is on its way.
function Style.MoveRows(rows, k, left, right)
    local moving = false
    for _, row in ipairs(rows) do
        if row.who then
            local at = Style.Near(row.at or row.to, row.to, k)
            if at ~= row.to then moving = true end
            if at ~= row.at then
                row.at = at
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", left, -at)
                row:SetPoint("TOPRIGHT", -right, -at)
            end
        end
    end
    return moving
end

-- The mark of a winner.
function Style.Check(parent, size)
    local tex = parent:CreateTexture(nil, "OVERLAY")
    tex:SetSize(size, size)
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("common-icon-checkmark") then
        tex:SetAtlas("common-icon-checkmark")
    else
        tex:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    end
    return tex
end

function Style.NewRollRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(Style.ROW)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.edge = row:CreateTexture(nil, "BORDER")
    row.edge:SetPoint("TOPLEFT")
    row.edge:SetPoint("BOTTOMLEFT")
    row.edge:SetWidth(2)
    row.class = row:CreateTexture(nil, "ARTWORK")
    row.class:SetSize(15, 15)
    row.class:SetPoint("LEFT", 7, 0)
    row.class:SetBlendMode("ADD") -- the class icons are painted on black, and adding black shows nothing
    row.number = Style.Text(row, 12)
    row.number:SetPoint("RIGHT", -7, 0)
    row.number:SetWidth(26)
    row.number:SetJustifyH("RIGHT")
    row.roll = row:CreateTexture(nil, "ARTWORK")
    row.roll:SetSize(15, 15)
    row.roll:SetPoint("RIGHT", -38, 0)
    row.name = Style.Text(row, 12)
    row.check = Style.Check(row, 12)
    return row
end

-- width: how wide the row is, to keep the winner's check mark right behind the name.
function Style.FillRollRow(row, entry, quality, index, width)
    local r, g, b = Style.Accent()
    Style.Shade(row.bg, quality, index, entry.winner)
    row.edge:SetColorTexture(r, g, b, 1)
    row.edge:SetShown(entry.winner)
    SetClassIcon(row.class, entry.class)
    row.class:SetShown(ns.db.showClassIcons)
    row.name:ClearAllPoints()
    local left = ns.db.showClassIcons and 28 or 8
    row.name:SetPoint("LEFT", left, 0)
    row.name:SetText(entry.name)
    Style.SetRollIcon(row.roll, entry.kind)
    local check = entry.winner and 16 or 0
    local wide = math.min(math.ceil(row.name:GetStringWidth()), width - left - 58 - check)
    row.name:SetPoint("RIGHT", -58 - check, 0) -- after measuring, which needs the full width
    row.check:SetShown(entry.winner or false)
    row.check:ClearAllPoints()
    row.check:SetPoint("LEFT", left + wide + 4, 0)
    row.name:SetTextColor(Style.ClassColor(entry.class))
    row.number:SetText(entry.roll and tostring(entry.roll) or "")
    if entry.winner then row.number:SetTextColor(r, g, b) else row.number:SetTextColor(1, 1, 1) end
    row:SetAlpha(entry.kind == "pass" and 0.5 or 1)
end

-- One of the buttons to roll with. button.paint(kind, allowed, why) sets it up.
local CHOICE = { need = "Need", greed = "Greed", transmog = "Transmog", pass = "Pass" }
function Style.NewChoice(parent, onClick)
    local btn = CreateFrame("Button", nil, parent)
    Style.Button(btn, "", function() if btn.allowed then onClick(btn.kind) end end)
    btn.label:ClearAllPoints()
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetSize(15, 15)
    btn.icon:SetPoint("LEFT", btn, "CENTER", -24, 0)
    btn.label:SetPoint("LEFT", btn, "CENTER", -5, 0)
    local enter, leave = btn:GetScript("OnEnter"), btn:GetScript("OnLeave")
    btn:SetScript("OnEnter", function()
        if btn.allowed then return enter() end
        Style.Tooltip(btn, CHOICE[btn.kind], { btn.why or "You can't choose this for this item." })
    end)
    btn:SetScript("OnLeave", function()
        leave()
        if GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
    end)
    function btn.paint(kind, allowed, why)
        btn.kind, btn.allowed, btn.why = kind, allowed and true or false, why
        btn.label:SetText(CHOICE[kind])
        Style.SetRollIcon(btn.icon, kind)
        btn:SetAlpha(allowed and 1 or 0.35)
    end
    return btn
end

-- An item's icon with a thin border in its quality color.
function Style.ItemIcon(parent, size)
    local icon = CreateFrame("Frame", nil, parent)
    icon:SetSize(size, size)
    icon.tex = icon:CreateTexture(nil, "ARTWORK")
    icon.tex:SetPoint("TOPLEFT", 1, -1)
    icon.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    icon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon.paint = Style.Border(icon, 1, 1, 1, 1)
    return icon
end

function Style.FillItem(rec, icon, name)
    local r, g, b = Style.QualityColor(rec.quality)
    icon.tex:SetTexture(rec.icon or 134400)
    icon.paint(r, g, b, 0.9)
    name:SetText((C_Item.GetItemInfo(rec.info.link)) or rec.info.link:match("%[(.-)%]") or "Item")
    name:SetTextColor(r, g, b)
end

-- Makes a button show an item's stats. getRecord(button) gives the drop.
function Style.ItemButton(button, getRecord)
    local function show()
        local rec = getRecord(button)
        if not rec then return end
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(rec.info.link)
        if IsModifiedClick("COMPAREITEMS") and GameTooltip_ShowCompareItem then GameTooltip_ShowCompareItem() end
        GameTooltip:Show()
    end
    button.UpdateTooltip = show
    button:SetScript("OnEnter", show)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Positions are saved as the window's top left corner, in its own scale.
-- down: how far under its place it stands for now.
function Style.Place(frame, saved, x, y, down)
    down = down or 0
    frame:SetScale(ns.db.scale)
    frame:ClearAllPoints()
    if saved.x and saved.y then
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", saved.x, saved.y - down)
    else
        frame:SetPoint("TOPLEFT", UIParent, "CENTER", x, y - down)
    end
end

-- Lets a frame (or a button on it) drag the window it belongs to.
-- lockable: not while the options lock the windows in place. Test mode is there to move them.
function Style.DragBy(child, window, onMoved, lockable)
    child:RegisterForDrag("LeftButton")
    child:SetScript("OnDragStart", function()
        if not (lockable and ns.db.locked and not ns.testing) then window:StartMoving() end
    end)
    child:SetScript("OnDragStop", function()
        window:StopMovingOrSizing()
        onMoved(window:GetLeft(), window:GetTop())
    end)
end

function Style.Movable(frame)
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:SetDontSavePosition(true)
end

function Style.Tooltip(owner, title, lines)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, Style.Accent())
    for _, line in ipairs(lines) do GameTooltip:AddLine(line, 1, 1, 1, true) end
    GameTooltip:Show()
end

function Style.Button(btn, text, onClick)
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.089, 0.080, 0.072, 0.6)
    local border = Style.Border(btn, 1, 1, 1, 0.3)
    btn.label = Style.Text(btn, 11)
    btn.label:SetPoint("CENTER")
    btn.label:SetText(text)
    btn:SetScript("OnEnter", function()
        local r, g, b = Style.Accent()
        border(r, g, b, 0.9)
    end)
    btn:SetScript("OnLeave", function() border(1, 1, 1, 0.3) end)
    btn:SetScript("OnClick", onClick)
end

-- Who has not chosen yet, one name per line. In a big raid they share lines.
local function ShowWaiting(line)
    local rec = line.rec
    local waiting = rec and rec.info.waiting
    if not (ns.db.showWaiting and waiting and #waiting > 0) or rec.info.done or rec.lost then
        if GameTooltip:IsOwned(line) then GameTooltip:Hide() end -- the last one just chose
        return
    end
    local names = {}
    for i, w in ipairs(waiting) do names[i] = Style.Colored(w) end
    if #names > 15 then names = { table.concat(names, ", ") } end
    Style.Tooltip(line, "Still choosing", names)
end

-- An item in a list: + or -, icon, name, who won with what. Click it for everyone's roll.
Style.LINE, Style.INDENT = 24, 22
-- Dragging it moves the window it is in.
function Style.NewItemLine(parent, window, onMoved, onClick)
    local line = CreateFrame("Button", nil, parent)
    line:SetHeight(Style.LINE)
    line.bg = line:CreateTexture(nil, "BACKGROUND")
    line.bg:SetAllPoints()
    local hot = line:CreateTexture(nil, "HIGHLIGHT")
    hot:SetAllPoints()
    hot:SetColorTexture(1, 1, 1, 0.06)
    line.sign = Style.Text(line, 14)
    line.sign:SetPoint("LEFT", 7, 0)
    line.sign:SetWidth(12)
    line.icon = Style.ItemIcon(line, 20)
    line.icon:SetPoint("LEFT", 22, 0)
    line.name = Style.Text(line, 12)
    -- at the right end: how the roll stands
    line.check = Style.Check(line, 12)
    line.check:SetPoint("RIGHT", -7, 0)
    line.status = Style.Text(line, 11)
    line.status:SetJustifyH("RIGHT")
    local function click(_, mouse) -- shift-click links it in chat, ctrl-click tries it on
        if IsModifiedClick() then HandleModifiedItemClick(line.rec.info.link) else onClick(line, mouse) end
    end
    line:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    line:SetScript("OnClick", click)
    -- The mouse on the line shows who is still choosing, on the icon the item's stats.
    line.UpdateTooltip = ShowWaiting
    line:SetScript("OnEnter", ShowWaiting)
    line:SetScript("OnLeave", function() GameTooltip:Hide() end)
    line.hover = CreateFrame("Button", nil, line)
    line.hover:SetAllPoints(line.icon)
    line.hover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    line.hover:SetScript("OnClick", click)
    Style.ItemButton(line.hover, function() return line.rec end)
    Style.DragBy(line, window, onMoved, true)
    Style.DragBy(line.hover, window, onMoved, true)
    return line
end

function Style.FillItemLine(line, rec, index, expanded)
    line.rec = rec
    Style.Shade(line.bg, rec.quality, index, expanded)
    line.sign:SetText(expanded and "-" or "+")
    line.sign:SetTextColor(Style.Accent())
    Style.FillItem(rec, line.icon, line.name)
    -- The winner has a check mark in the names. Only a small item, without its names, says who won.
    local info = rec.info
    local best = info.done and info.rolls[1]
    local won = best and best.winner or false
    local text, right = "", 7
    if won then
        if not expanded then text, right = best.name, 22 end
    elseif info.done or rec.lost or not line.time then
        text = ns.StatusText(rec)
    else
        right = 36 -- the time left stands here
    end
    line.check:SetShown(won and not expanded)
    line.status:SetText(text)
    if won then line.status:SetTextColor(Style.ClassColor(best.class)) else line.status:SetTextColor(1, 1, 1, Style.DIM) end
    line.status:ClearAllPoints()
    line.status:SetPoint("RIGHT", -right, 0)
    if text ~= "" then right = right + math.ceil(line.status:GetStringWidth()) + 6 end
    line.name:ClearAllPoints()
    line.name:SetPoint("LEFT", 48, 0)
    line.name:SetPoint("RIGHT", -right, 0)
end
