-- LootBoard: the options window, laid out like ShadyDealer's: pages at the left,
-- striped rows of two settings at the right. Every change shows at once.
local _, ns = ...
local Style = ns.Style

local WIDTH, HEIGHT, SIDE, PAD, ROW = 660, 440, 130, 18, 32

local window
local pages, tabs = {}, {}
local painters = {}      -- each repaints one control from the settings
local current

local function Set(key, value)
    ns.db[key] = value
    ns.Apply()
end

---------------------------------------------------------------------------
-- What can be set. Two columns: { left, right }.
---------------------------------------------------------------------------
local function Toggle(key, text, tip) return { kind = "toggle", key = key, text = text, tip = tip } end
local function Slider(key, text, min, max, step, tip) return { kind = "slider", key = key, text = text, min = min, max = max, step = step, tip = tip } end
local function Choice(key, text, choices, tip) return { kind = "choice", key = key, text = text, choices = choices, tip = tip } end
local function Button(text, button, onClick, tip) return { kind = "button", text = text, button = button, onClick = onClick, tip = tip } end

local PAGES = {
    { name = "What Shows", about = "Which drops you see. Only items your group can roll on count.",
      { "Roll Window",
        { Toggle("enabled", "Open the roll window", "Off: nothing pops up, and after a /reload you roll in the game's own windows again. The list still keeps every roll."),
          Choice("when", "Show an item", { { "drop", "When it drops" }, { "end", "When it ends" } }, "Right away, to watch the rolls come in, or only for the result.") },
        { Toggle("rollHere", "Roll in this window", "Need, Greed and Pass are in the LootBoard window, and the game's own roll windows stay away. If an item binds to you, the question comes in a small box above the window. After switching it off, type /reload to get those back."),
          Toggle("closeOnPass", "Remove it when I pass", "The item goes away as soon as you pass on it.") } },
      { "Item Quality",
        { Toggle("quality2", "Green items", "Also for the list of rolls."), Toggle("quality3", "Blue items", "Also for the list of rolls.") },
        { Toggle("quality4", "Epic items", "Also for the list of rolls."), Toggle("quality5", "Legendary items", "Also for the list of rolls.") } },
      { "Places",
        { Toggle("inDungeons", "In dungeons"), Toggle("inRaids", "In raids") },
        { Toggle("inWorld", "Everywhere else") } },
    },
    { name = "Roll Window", about = "How the window looks, where it is and how long items stay.",
      { "Size and Place",
        { { kind = "slider", text = "Size in percent", min = 50, max = 200, step = 5, tip = "Also for the list of rolls.",
            get = function() return math.floor(ns.db.scale * 100 + 0.5) end, set = function(v) ns.SetScale(v / 100) end },
          Slider("opacity", "Background", 0, 100, 5, "How solid it is, in percent. Lower: you can see the game through it.") },
        { Slider("width", "Width", 200, 400, 10), Slider("height", "Height", 150, 800, 10, "The window keeps this height. What doesn't fit scrolls.") },
        { Toggle("fit", "Only as tall as the items", "The window grows and shrinks with what is in it, so there is no empty space. Height is then the most it gets, and what doesn't fit scrolls."),
          Toggle("oldestFirst", "Oldest item at the top", "Items stay in the order they dropped, and new ones come in below. Off: what you still have to choose for is at the top, and an item goes to the bottom once you choose.") },
        { Toggle("locked", "Lock in place", "The window and the list can't be dragged by accident."),
          Button("Position", "Put it back", function() ns.ResetPositions() end) } },
      { "How Long",
        { Slider("linger", "Seconds it stays", 1, 60, 1, "How long an item stays after its roll ends. Nothing goes away while your mouse is on the window."),
          Toggle("keepOpen", "Stay until I close it") } },
      { "Shown in the Window",
        { Toggle("showBar", "Time bar"), Choice("barColor", "Time bar color", { { "item", "Item quality" }, { "accent", "Accent color" } }) },
        { Toggle("showPasses", "People who passed"), Toggle("showWaiting", "Who is still choosing", "Their names, when the mouse is on an item's banner.") },
        { Toggle("showClassIcons", "Class icons"), Choice("startAs", "New items start", { { "open", "Expanded" }, { "small", "Small" } }, "Click an item in the window to expand it or make it small.") },
        { Toggle("animate", "Smooth animations", "Items slide, fade and open up instead of jumping. Also in the list of rolls."),
          Toggle("hoverRolls", "Rolls only under the mouse", "An item shows everyone's roll while your mouse is on it, and closes when it leaves. Click an item to keep it open. New items start small.") } },
    },
    { name = "Sounds and More", about = "Sounds, chat messages and the dice at the minimap.",
      { "Sounds",
        { Toggle("soundNew", "When something drops"), Toggle("soundWin", "When I win an item") } },
      { "Chat and Minimap",
        { Toggle("chat", "Write the winner in chat", "Only you see it."),
          Toggle("minimap", "Dice at the minimap", "Without it, type /lootboard options to come back here.") } },
      { "LootBoard",
        { Button("List of rolls", "Open", function() ns.ToggleHistory() end, "Every roll of this session. Also with /lootboard or a right-click on the dice."),
          Button("All options", "Back to default", function()
              ns.FillDefaults(true)
              ns.Apply()
              ns.Say("all options are back to the start.")
          end) } },
    },
}

---------------------------------------------------------------------------
-- Controls
---------------------------------------------------------------------------
local function Getter(o) return o.get or function() return ns.db[o.key] end end
local function Setter(o) return o.set or function(v) Set(o.key, v) end end

local Make = {}

function Make.toggle(half, o)
    local get, set = Getter(o), Setter(o)
    local b = CreateFrame("Button", nil, half)
    b:SetSize(30, 16)
    b:SetPoint("RIGHT", -10, 0)
    local track = b:CreateTexture(nil, "ARTWORK")
    track:SetAllPoints()
    local knob = b:CreateTexture(nil, "OVERLAY")
    knob:SetSize(10, 10)
    knob:SetColorTexture(1, 1, 1, 1)
    b:SetScript("OnClick", function() set(not get()) end)
    half.control = b
    return function()
        knob:ClearAllPoints()
        if get() then
            local r, g, bl = Style.Accent()
            track:SetColorTexture(r, g, bl, 0.75)
            knob:SetPoint("RIGHT", -3, 0)
        else
            track:SetColorTexture(0.267, 0.267, 0.267, 0.65)
            knob:SetPoint("LEFT", 3, 0)
        end
    end
end

function Make.slider(half, o)
    local get, set = Getter(o), Setter(o)
    local W = 80
    local s = CreateFrame("Slider", nil, half)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(W, 14)
    s:SetPoint("RIGHT", -44, 0)
    s:SetMinMaxValues(o.min, o.max)
    s:SetValueStep(o.step)
    s:SetObeyStepOnDrag(true)
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetColorTexture(1, 1, 1, 0.16)
    track:SetHeight(4)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    local fill = s:CreateTexture(nil, "ARTWORK")
    fill:SetHeight(4)
    fill:SetPoint("LEFT")
    s:SetThumbTexture(Style.WHITE)
    s:GetThumbTexture():SetSize(6, 12)
    local number = Style.Text(half, 12)
    number:SetPoint("RIGHT", -10, 0)
    number:SetWidth(28)
    number:SetJustifyH("RIGHT")
    local quiet
    s:SetScript("OnValueChanged", function(_, v)
        if quiet then return end
        v = math.floor(v / o.step + 0.5) * o.step
        if v ~= get() then set(v) end
    end)
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel", function(_, delta) set(math.max(o.min, math.min(o.max, get() + delta * o.step))) end)
    half.control = s
    return function()
        local v = get()
        local r, g, b = Style.Accent()
        fill:SetColorTexture(r, g, b, 0.75)
        fill:SetWidth(math.max(1, W * math.max(0, math.min(1, (v - o.min) / (o.max - o.min)))))
        number:SetText(tostring(v))
        quiet = true
        s:SetValue(v)
        quiet = false
    end
end

function Make.button(half, o)
    local b = CreateFrame("Button", nil, half)
    b:SetSize(112, 22)
    b:SetPoint("RIGHT", -10, 0)
    Style.Button(b, o.button, o.onClick)
    half.control = b
end

-- A click goes to the next choice.
function Make.choice(half, o)
    local get, set = Getter(o), Setter(o)
    local function index()
        for i, c in ipairs(o.choices) do if c[1] == get() then return i end end
        return 1
    end
    Make.button(half, { button = "", onClick = function() set(o.choices[index() % #o.choices + 1][1]) end })
    return function() half.control.label:SetText(o.choices[index()][2]) end
end

local function AddHalf(row, o, side)
    if not o then return end
    local half = CreateFrame("Frame", nil, row)
    local w = row:GetWidth() / 2
    half:SetSize(w, ROW)
    half:SetPoint("LEFT", side * w, 0)
    half.option = o
    local label = Style.Text(half, 12)
    label:SetPoint("LEFT", 10, 0)
    label:SetPoint("RIGHT", o.kind == "toggle" and -46 or -128, 0)
    label:SetText(o.text)
    if o.tip then
        half:EnableMouse(true)
        half:SetScript("OnEnter", function() Style.Tooltip(half, o.text, { o.tip }) end)
        half:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    local paint = Make[o.kind](half, o)
    if paint then painters[#painters + 1] = paint end
end

local function BuildPage(page)
    local f = CreateFrame("Frame", nil, window)
    f:SetSize(WIDTH - SIDE, HEIGHT)
    f:SetPoint("TOPLEFT", SIDE, 0)
    local width = WIDTH - SIDE - 2 * PAD
    local title = Style.Text(f, 16)
    title:SetPoint("TOPLEFT", PAD, -14)
    title:SetText(page.name)
    local about = Style.Text(f, 11)
    about:SetPoint("TOPLEFT", PAD, -36)
    about:SetText(page.about)
    about:SetTextColor(1, 1, 1, Style.DIM)
    local y = 58
    for _, section in ipairs(page) do
        local head = Style.Text(f, 10)
        head:SetPoint("TOPLEFT", PAD, -y - 6)
        head:SetText(section[1]:upper())
        head:SetTextColor(1, 1, 1, 0.41)
        y = y + 24
        for i = 2, #section do
            local row = CreateFrame("Frame", nil, f)
            row:SetSize(width, ROW)
            row:SetPoint("TOPLEFT", PAD, -y)
            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.03 or 0.05)
            AddHalf(row, section[i][1], 0)
            AddHalf(row, section[i][2], 1)
            y = y + ROW
        end
    end
    return f
end

local function Select(n)
    current = n
    for i, f in ipairs(pages) do f:SetShown(i == n) end
    ns.RefreshOptions()
end

local function Build()
    window = CreateFrame("Frame", "LootBoardOptions", UIParent)
    window:SetSize(WIDTH, HEIGHT)
    window:SetPoint("CENTER")
    window:Hide()
    Style.Movable(window)
    window:EnableMouse(true)
    Style.Panel(window)
    Style.DragBy(window, window, function() end)
    table.insert(UISpecialFrames, "LootBoardOptions") -- Escape closes it
    local side = window:CreateTexture(nil, "BACKGROUND", nil, -7)
    side:SetPoint("TOPLEFT", 1, -1)
    side:SetPoint("BOTTOMLEFT", 1, 1)
    side:SetWidth(SIDE - 1)
    side:SetColorTexture(0, 0, 0, 0.35)
    window.title = Style.Text(window, 15)
    window.title:SetPoint("TOPLEFT", 14, -14)
    window.title:SetText("LootBoard")
    for i, page in ipairs(PAGES) do
        local tab = CreateFrame("Button", nil, window)
        tab:SetSize(SIDE - 1, 28)
        tab:SetPoint("TOPLEFT", 1, -48 - (i - 1) * 28)
        tab.bg = tab:CreateTexture(nil, "BORDER")
        tab.bg:SetAllPoints()
        tab.bg:SetColorTexture(1, 1, 1, 0.05)
        tab.edge = tab:CreateTexture(nil, "ARTWORK")
        tab.edge:SetPoint("TOPLEFT")
        tab.edge:SetPoint("BOTTOMLEFT")
        tab.edge:SetWidth(2)
        tab.label = Style.Text(tab, 12)
        tab.label:SetPoint("LEFT", 13, 0)
        tab.label:SetText(page.name)
        tab:SetScript("OnClick", function() Select(i) end)
        tabs[i] = tab
        pages[i] = BuildPage(page)
    end
    -- test mode is always at hand, to see what a setting does
    local try = CreateFrame("Button", nil, window)
    try:SetSize(SIDE - 28, 24)
    try:SetPoint("BOTTOMLEFT", 14, 14)
    Style.Button(try, "Start test mode", function() ns.ToggleTest() end)
    window.try = try
    window.close = Style.CloseButton(window, function() window:Hide() end)
    window.close:SetPoint("TOPRIGHT", -10, -10)
    window.close:SetFrameLevel(window:GetFrameLevel() + 20)
    Select(1)
end

function ns.RefreshOptions()
    if not window then return end
    local r, g, b = Style.Accent()
    window.title:SetTextColor(r, g, b)
    for i, tab in ipairs(tabs) do
        tab.bg:SetShown(i == current)
        tab.edge:SetShown(i == current)
        tab.edge:SetColorTexture(r, g, b, 1)
        tab.label:SetTextColor(1, 1, 1, i == current and 1 or Style.DIM)
    end
    window.try.label:SetText(ns.testing and "Stop test mode" or "Start test mode")
    for _, paint in ipairs(painters) do paint() end
end

function ns.ToggleOptions()
    if not window then Build() end
    if window:IsShown() then return window:Hide() end
    ns.RefreshOptions()
    window:Show()
end
