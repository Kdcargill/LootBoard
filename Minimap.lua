-- LootBoard: the dice at the minimap. A plain named button, like ShadyDealer's and
-- Shardwise's, so EllesmereUI's minimap can gather it with the others.
local _, ns = ...

-- The need dice. As a file, not as an atlas: EllesmereUI crops the icons it gathers,
-- which would show the wrong part of an atlas.
ns.LOGO = "Interface\\Buttons\\UI-GroupLoot-Dice-Up"
local button

function ns.MinimapClick(mouse)
    if mouse == "RightButton" then ns.ToggleHistory() else ns.ToggleOptions() end
end

function ns.PlaceMinimapButton()
    if not button then return end
    button:SetShown(ns.db.minimap)
    if button:GetParent() ~= Minimap then return end -- another addon gathered it
    local a = math.rad(ns.db.angle)
    local r = Minimap:GetWidth() / 2 + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function Follow()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    ns.db.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
    ns.PlaceMinimapButton()
end

function ns.CreateMinimapButton()
    if button or not Minimap then return end
    button = CreateFrame("Button", "LootBoardMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ns.LOGO)
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    button.icon = icon
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT")
    button:SetScript("OnClick", function(_, mouse) ns.MinimapClick(mouse) end)
    button:SetScript("OnEnter", function(self)
        ns.Style.Tooltip(self, "LootBoard", { "Left-click: options", "Right-click: the list of rolls", "Drag: move around the minimap" })
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnDragStart", function(self)
        if self:GetParent() == Minimap then self:SetScript("OnUpdate", Follow) end
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    ns.PlaceMinimapButton()
end
