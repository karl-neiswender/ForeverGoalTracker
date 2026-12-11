local ADDON, FGT = ...
-- The goal's banner turns into a map (Karl's idea, 2026-10-15; a test for now).
-- When a goal's next step sends you to a person, the map pin button beside the note icon
-- fades the banner art out and a crop of the game's own map for that zone in, with the
-- parts of the zone this character has discovered drawn over the plain map and a gold pin
-- on the person that pings softly. The pin sits in the art's upper right, the fades on the
-- left and at the bottom match the art's (the same light mask), and the clouds stay as they
-- are. The tiles come from the game (C_Map and C_MapExplorationInfo), so nothing of
-- Blizzard's ships with the addon. /goals map does the same from chat (see HandleMapCommand).
local B = FGT.goalBanner
if not B or not B.panel or not B.art then return end
local panel = B.panel
local C = FGT.MaterialsUI and FGT.MaterialsUI.colors or {}
local TAG = "|cffffd75eForever Goal Tracker:|r "
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local M = {
    mix = 0, target = 0, -- 0 = the art, 1 = the map
    zoomIn = 0,          -- how far in from the widest the map can be (0.5 = 50% in); /goals map zoom N
    peak = 0.40,         -- how strong the map is at its brightest, like the art's 0.18
    dotU = 0.75, dotV = 0.25, -- where the pin sits in the art, from its top left
    FADE_IN = 1.6, FADE_OUT = 1.8, -- seconds
    PERIOD = 3.6,        -- seconds per ping
    t = 0,
    tiles = {},          -- the plain map (below the art's sublevel)
    over = {},           -- the discovered parts, drawn over it
    used = 0, usedOver = 0,
}
FGT.Maplet = M

local function Clamp01(x) return math.max(0, math.min(1, x)) end
local function Smooth(x) x = Clamp01(x); return x * x * (3 - 2 * x) end

-- ------------------------------------------------------------
-- Which NPC, and the game's map for it
-- ------------------------------------------------------------
local function Layers(mapID)
    if not (C_Map and C_Map.GetMapArtLayers and C_Map.GetMapArtLayerTextures) then
        return nil, "this client has no map tile API"
    end
    local ok, layers = pcall(C_Map.GetMapArtLayers, mapID)
    local info = ok and layers and layers[1]
    if not info or not info.layerWidth or not info.tileWidth then return nil, "no map art for map " .. tostring(mapID) end
    local ok2, tex = pcall(C_Map.GetMapArtLayerTextures, mapID, 1)
    if not ok2 or type(tex) ~= "table" or #tex == 0 then return nil, "no map tiles for map " .. tostring(mapID) end
    return info, tex
end

-- The parts of the zone this character has discovered: each is a picture split in 256 pixel
-- tiles, placed by its offset in the map's own pixels (as the game's world map does).
local function Explored(mapID)
    local list = {}
    if not (C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures) then return list end
    local ok, found = pcall(C_MapExplorationInfo.GetExploredMapTextures, mapID)
    if not ok or type(found) ~= "table" then return list end
    for _, e in ipairs(found) do
        if e.fileDataIDs and not e.isShownByMouseOver and e.textureWidth and e.textureWidth > 0
            and e.textureHeight and e.textureHeight > 0 then
            list[#list + 1] = e
        end
    end
    return list
end

-- the first NPC the step names that has a spot on a map
local function NpcInText(text)
    if not (text and FGT.LinkNpcs) then return nil end
    local linked = FGT.LinkNpcs(text)
    for id in linked:gmatch("Hfgtnpc:(%d+)") do
        local n = FGT.NpcById(tonumber(id))
        if n and n.map and n.x and n.y then return n end
    end
end

-- the next step's person, and the zoom that step starts the map at (its mapZoom, a percent in)
local function NextStepNpc(goal)
    if not (goal and FGT.NextStep) then return nil end
    local ok, n, zoom = pcall(function()
        local text, entry = FGT.NextStep(goal)
        return NpcInText(text), type(entry) == "table" and entry.mapZoom or nil
    end)
    if not ok then return nil end
    return n, zoom
end

local function FindNpc(query)
    FGT.NpcById(0) -- (builds the index, which applies Forever's own spots)
    local id = tonumber(query)
    if id then
        local n = FGT.NpcById(id)
        if n and n.map then return n end
        return nil
    end
    query = query:lower()
    for _, entry in ipairs(FGT.NPCS or {}) do
        local n = FGT.NpcById(entry.id)
        if n and n.map and n.x then
            if n.name:lower():find(query, 1, true) then return n end
            for _, a in ipairs(n.alias or {}) do
                if a:lower():find(query, 1, true) then return n end
            end
        end
    end
end

-- ------------------------------------------------------------
-- The map: tiles cropped to the art's rectangle, the pin on the NPC
-- ------------------------------------------------------------
-- the same fades as the art: its left edge, a darker top and the faded bottom
M.mask = panel.CreateMaskTexture and panel:CreateMaskTexture()
if M.mask then
    M.mask:SetTexture(MEDIA .. "light-mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
end

-- BACKGROUND sublevels on the goal panel: the plain map is -4, under the art (-3), and the
-- discovered parts -3, over it. (The clouds, -2, and the shading stay above both.)
local function Tile(pool, i, level)
    local t = pool[i]
    if t then return t end
    t = panel:CreateTexture(nil, "BACKGROUND", nil, level)
    t:SetDesaturated(true)
    t:SetVertexColor(0.92, 0.86, 0.72) -- a warm grey, like the parchment tones of the art
    if M.mask then t:AddMaskTexture(M.mask) end
    t:Hide()
    pool[i] = t
    return t
end

function M:HideTiles()
    for _, t in ipairs(self.tiles) do t:Hide() end
    for _, t in ipairs(self.over) do t:Hide() end
end

function M:TileAlpha()
    return self.peak * Smooth(self.mix)
end

-- Lays the tiles for the art's current size; called again when the window resizes.
function M:Layout()
    local n, info, ids = self.npc, self.info, self.ids
    local aw, ah = B.art:GetWidth(), B.shownArtHeight
    if not (n and info and ids and ah and aw > 20 and ah > 20) then self.viewScale = nil; self:HideTiles(); return end
    local tw, th = info.tileWidth, info.tileHeight or info.tileWidth
    local lw, lh = info.layerWidth, info.layerHeight
    local cols = math.ceil(lw / tw)
    -- The pin always sits in the art's upper right (dotU, dotV), and the zoom follows from that: the
    -- most zoomed out the map can be is with its own bottom edge on the art's bottom edge (so a map
    -- never ends above the bottom), which is a different zoom for every map. Zooming in from there
    -- (zoomIn, 0 = none) keeps the pin where it is. The crop is held inside the map's other edges.
    local px, py = n.x / 100 * lw, n.y / 100 * lh
    local winH = math.min(lh, (lh - py) / (1 - self.dotV))
    winH = math.max(winH / (1 + self.zoomIn), lh * 0.10)
    local winW = winH * aw / ah
    if winW > lw then winW = lw; winH = winW * ah / aw end
    local scale = aw / winW          -- screen units per map pixel
    local left = math.max(0, math.min(lw - winW, px - winW * self.dotU))
    local top = math.max(0, math.min(lh - winH, py - winH * self.dotV))
    self.pinX, self.pinY = (px - left) * scale, (py - top) * scale
    -- kept for the player's marker (PlaceSelf), which moves between layouts
    self.viewLeft, self.viewTop, self.viewW, self.viewH = left, top, winW, winH
    self.viewScale, self.viewLW, self.viewLH = scale, lw, lh
    self.selfT = nil -- (places the marker on the next frame)
    if self.mask then
        self.mask:ClearAllPoints()
        self.mask:SetPoint("TOPLEFT", B.art, "TOPLEFT", 0, 0)
        self.mask:SetSize(aw, ah)
    end
    local alpha = self:TileAlpha()
    -- puts one picture's piece [x0,x1] by [y0,y1] (map pixels, the file covering fileW by fileH of
    -- them from x0, y0) on the art, cropped to the visible part; false when none of it shows
    local function Place(t, id, x0, x1, y0, y1, fileW, fileH)
        local ix0, ix1 = math.max(x0, left), math.min(x1, left + winW)
        local iy0, iy1 = math.max(y0, top), math.min(y1, top + winH)
        if not id or ix1 <= ix0 or iy1 <= iy0 then return false end
        t:SetTexture(id)
        t:SetTexCoord((ix0 - x0) / fileW, (ix1 - x0) / fileW, (iy0 - y0) / fileH, (iy1 - y0) / fileH)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", B.art, "TOPLEFT", (ix0 - left) * scale, -(iy0 - top) * scale)
        t:SetSize((ix1 - ix0) * scale, (iy1 - iy0) * scale)
        t:SetAlpha(alpha)
        t:Show()
        return true
    end

    local used = 0
    local rows = math.ceil(lh / th)
    for r = 0, rows - 1 do
        for c = 0, cols - 1 do
            local t = Tile(self.tiles, used + 1, -4)
            if Place(t, ids[r * cols + c + 1], c * tw, math.min((c + 1) * tw, lw), r * th, math.min((r + 1) * th, lh), tw, th) then
                used = used + 1
            end
        end
    end
    for i = used + 1, #self.tiles do self.tiles[i]:Hide() end
    self.used = used

    -- the discovered parts, in the game's own way: 256 pixel cells, the last of a row or column
    -- cut to what is left and read from a file of the next power of two
    local usedOver = 0
    local function FilePixels(size)
        local px = size % 256
        if px == 0 then return 256, 256 end
        local file = 16
        while file < px do file = file * 2 end
        return px, file
    end
    for _, e in ipairs(self.explored or {}) do
        local numCols, numRows = math.ceil(e.textureWidth / 256), math.ceil(e.textureHeight / 256)
        for j = 0, numRows - 1 do
            local ph, fh
            if j < numRows - 1 then ph, fh = 256, 256 else ph, fh = FilePixels(e.textureHeight) end
            for k = 0, numCols - 1 do
                local pw, fw
                if k < numCols - 1 then pw, fw = 256, 256 else pw, fw = FilePixels(e.textureWidth) end
                local x0, y0 = e.offsetX + k * 256, e.offsetY + j * 256
                local id = e.fileDataIDs[j * numCols + k + 1]
                -- (skipped without making a texture when it's off the visible crop)
                if id and x0 + pw > left and x0 < left + winW and y0 + ph > top and y0 < top + winH then
                    local t = Tile(self.over, usedOver + 1, -3)
                    if Place(t, id, x0, x0 + pw, y0, y0 + ph, fw, fh) then usedOver = usedOver + 1 end
                end
            end
        end
    end
    for i = usedOver + 1, #self.over do self.over[i]:Hide() end
    self.usedOver = usedOver

    self.dot:ClearAllPoints()
    self.dot:SetPoint("CENTER", B.art, "TOPLEFT", self.pinX, -self.pinY)
    if self.PlaceSlider then self:PlaceSlider() end
    self:PaintPin()
end

-- the pin: a gold dot over everything on the page's top right, a ring that pings out of it
local dot = CreateFrame("Frame", nil, panel)
M.dot = dot
dot:SetSize(26, 26)
dot:SetFrameLevel((FGT.detailViewport and FGT.detailViewport.scroll and FGT.detailViewport.scroll:GetFrameLevel() or panel:GetFrameLevel()) + 6)
dot:EnableMouse(true)
dot:Hide()
dot.ring = dot:CreateTexture(nil, "ARTWORK")
dot.ring:SetTexture(MEDIA .. "ring")
dot.ring:SetBlendMode("ADD")
dot.ring:SetPoint("CENTER")
dot.glow = dot:CreateTexture(nil, "ARTWORK")
dot.glow:SetTexture(MEDIA .. "glow")
dot.glow:SetBlendMode("ADD")
dot.glow:SetPoint("CENTER")
dot.glow:SetSize(46, 46)
dot.tex = dot:CreateTexture(nil, "OVERLAY")
dot.tex:SetTexture(MEDIA .. "dot")
dot.tex:SetPoint("CENTER")
dot.tex:SetSize(20, 20)
-- a thin white ring around the gold core (Media/pin-ring, tools/pinring.py), so the pin reads on any map
dot.rim = dot:CreateTexture(nil, "OVERLAY", nil, 2)
dot.rim:SetTexture(MEDIA .. "pin-ring")
dot.rim:SetPoint("CENTER")
dot.rim:SetSize(14, 14)
dot.rim:SetVertexColor(1, 1, 1, 0.65)
local GOLD = C.GOLD2 or { 1, 0.82, 0.3 }
-- A pin is gold; a place that is new in Forever (an entry with bluePin = true, such as the new raids'
-- entrances once their spots are known) gets a Forever blue pin that pings in blue.
local BLUE = C.FOREVER or { 0.25, 0.55, 1 }
function M:PaintPin()
    local c = (self.forceBlue or (self.npc and self.npc.bluePin)) and BLUE or GOLD
    dot.tex:SetVertexColor(c[1], c[2], c[3])
    dot.glow:SetVertexColor(c[1], c[2], c[3])
    dot.ring:SetVertexColor(c[1], c[2], c[3])
end
M:PaintPin()

dot:SetScript("OnEnter", function(self)
    local n = M.npc
    if not n then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(n.name, 0.37, 0.83, 0.74)
    if n.tag then GameTooltip:AddLine("<" .. n.tag .. ">", 0.7, 0.66, 0.58) end
    if n.levels then GameTooltip:AddLine("Level " .. n.levels, 1, 0.9, 0.55) end
    GameTooltip:AddLine((n.zone or "?") .. "  " .. string.format("%.1f, %.1f", n.x, n.y), 1, 0.9, 0.55)
    if n.where then GameTooltip:AddLine(n.where, 0.7, 0.66, 0.58, true) end
        if FGT.isForever and n.unverifiedInForever then GameTooltip:AddLine("Unconfirmed in Forever. Classic reference location.", 0.7, 0.66, 0.58, true) end
    if FGT.NpcNote and FGT.NpcNote(n) then GameTooltip:AddLine(FGT.NpcNote(n), FGT.NpcNoteColor(n)) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(FGT.UseTomTom and FGT.UseTomTom() and "Click: TomTom waypoint" or "Click: show on the map",
        1, 0.82, 0.3)
    GameTooltip:AddLine("Right-click: map and Wowhead", 1, 0.82, 0.3)
    GameTooltip:Show()
end)
dot:SetScript("OnLeave", function() GameTooltip:Hide() end)
dot:SetScript("OnMouseUp", function(_, button)
    local n = M.npc
    if not n then return end
    if button == "RightButton" then
        if n.npcId or type(n.id) == "number" then FGT.OpenWowheadCard("npc", n.npcId or n.id, n.name, nil, n) end
    else
        FGT.ShowNpcOnMap(n.id)
    end
end)

-- ------------------------------------------------------------
-- You: the player's own spot on the map, when they are in the zone it shows
-- ------------------------------------------------------------
-- The game's own minimap arrow, turned to where the player faces and painted silver so it never
-- reads as the gold destination pin. It sits just under the pin and hides when the player is
-- elsewhere, in an instance, or off the part of the map that shows.
local me = CreateFrame("Frame", nil, panel)
M.me = me
me:SetSize(22, 22)
me:SetFrameLevel(dot:GetFrameLevel() - 1)
me:EnableMouse(true)
me:Hide()
me.arrow = me:CreateTexture(nil, "OVERLAY")
me.arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
me.arrow:SetPoint("CENTER")
me.arrow:SetSize(22, 22)
me.arrow:SetDesaturated(true)
me.arrow:SetVertexColor(0.95, 0.96, 0.98)
me:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("You", 0.95, 0.96, 0.98)
    if self.x then GameTooltip:AddLine(string.format("%.1f, %.1f", self.x, self.y), 1, 0.9, 0.55) end
    GameTooltip:Show()
end)
me:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- the spot is read five times a second (the game's position call makes a small table); the
-- arrow turns every frame, which costs nothing
function M:PlaceSelf(dt, appear)
    local n = self.npc
    if not (n and n.map and self.viewScale and appear > 0) then me:Hide(); return end
    self.selfT = (self.selfT or 1) + dt
    if self.selfT >= 0.2 then
        self.selfT = 0
        local pos = C_Map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(n.map, "player")
        local x, y
        if pos then x, y = pos:GetXY() end
        if x and y and (x > 0 or y > 0) and x <= 1 and y <= 1 then
            local mx, my = x * self.viewLW, y * self.viewLH
            local s = self.viewScale
            if mx >= self.viewLeft and mx <= self.viewLeft + self.viewW
                and my >= self.viewTop and my <= self.viewTop + self.viewH then
                me.x, me.y = x * 100, y * 100
                me:ClearAllPoints()
                me:SetPoint("CENTER", B.art, "TOPLEFT", (mx - self.viewLeft) * s, -(my - self.viewTop) * s)
            else
                me.x = nil
            end
        else
            me.x = nil
        end
    end
    if not me.x then me:Hide(); return end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing then me.arrow:SetRotation(facing) end
    me:SetAlpha(appear)
    me:Show()
end

-- the ping: a ring grows out of the dot and fades, then a pause
function M:Ping(dt)
    local appear = Smooth((Smooth(self.mix) - 0.8) / 0.2) -- the pin comes after the map is mostly in
    self:PlaceSelf(dt, appear)
    dot:SetAlpha(appear)
    dot:SetShown(appear > 0)
    if appear <= 0 then return end
    local effects = FGT.EffectsLevel and FGT.EffectsLevel() or "full"
    if effects == "off" then dot.ring:Hide(); return end
    self.t = self.t + dt
    local p = (self.t % self.PERIOD) / self.PERIOD
    local q = p / 0.7
    -- the glow behind the dot breathes a little with it
    dot.glow:SetAlpha(0.35 + 0.15 * math.sin(self.t * 2 * math.pi / self.PERIOD))
    if q >= 1 then dot.ring:Hide(); return end
    local ease = 1 - (1 - q) * (1 - q)
    local size = 14 + 60 * ease
    dot.ring:SetSize(size, size)
    dot.ring:SetAlpha(0.5 * (1 - q) * (1 - q))
    dot.ring:Show()
end

-- ------------------------------------------------------------
-- The map pin button, left of the note icon at the page's top right
-- ------------------------------------------------------------
local btn = CreateFrame("Button", nil, FGT.detailBody or panel)
M.button = btn
btn:SetSize(22, 22)
btn:SetPoint("TOPRIGHT", FGT.detailBody or panel, "TOPRIGHT", -20 - 26 * 2, -22)
FGT.IconButton(btn, "map-location", 16)
-- the icons are painted gold: greyed and tinted to silver here
local SILVER = { 0.86, 0.88, 0.92 }
local function Silver()
    for _, t in ipairs({ btn.icon, btn.glow }) do
        t:SetDesaturated(true)
        t:SetVertexColor(SILVER[1], SILVER[2], SILVER[3])
    end
end
Silver()
btn:Hide()

-- It fades in when a step first has a place to go, and out when it goes (no halo or ping).
local FADE_BTN = 1.2
function btn:StopAttention() end -- (kept: the handlers below call it)

btn:SetScript("OnUpdate", function(self, dt)
    if self.fadeT then
        self.fadeT = self.fadeT + dt
        local p = Smooth(self.fadeT / FADE_BTN)
        self:SetAlpha((self.fadeFrom or 0) + (1 - (self.fadeFrom or 0)) * p)
        if p >= 1 then self.fadeT = nil end
    end
    if self.fadeOutT then
        self.fadeOutT = self.fadeOutT + dt
        local p = Smooth(self.fadeOutT / 0.45)
        self:SetAlpha(self.fadeOutFrom * (1 - p))
        if p >= 1 then self.fadeOutT = nil; self:Hide() end
    end
end)

btn:SetScript("OnEnter", function(self)
    self:StopAttention()
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    local n = M.npc or M.available
    if M.target == 1 then
        GameTooltip:AddLine("Back to the goal art", 1, 0.93, 0.62)
    else
        GameTooltip:AddLine("Show the next step on the map", 1, 0.93, 0.62)
    end
    if n then
        GameTooltip:AddLine(n.name .. ", " .. (n.zone or "?"), 0.7, 0.66, 0.58)
    end
    GameTooltip:Show()
end)
btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
btn:SetScript("OnClick", function(self)
    self:StopAttention()
    GameTooltip:Hide()
    if M.target == 1 then M:Hide() elseif M.available then M:Show(M.available, true, false, M.availableZoom) end
end)

-- Core's layout puts the page's icons in a row from the right (edit, reset, note); the map pin
-- takes the next place along. `taken` is how many places are used.
function FGT.PlaceMapButton(taken)
    btn:ClearAllPoints()
    btn:SetPoint("TOPRIGHT", FGT.detailBody or panel, "TOPRIGHT", -20 - 26 * taken, -((FGT.DETAIL_TOP or 24) - 2))
end

function M:SyncButton()
    -- while the map is on, the pin is slashed: it turns the location off and brings the art back
    local icon = FGT.Icon(self.target == 1 and "map-location-off" or "map-location")
    if btn.shownIcon ~= icon then
        btn.icon:SetTexture(icon)
        btn.glow:SetTexture(icon)
        btn.shownIcon = icon
        Silver()
    end
    btn:RefreshIcon()
    local want = self.target == 1 or self.available ~= nil
    local still = (FGT.Setting("celebrations") or "full") == "off"
    if want and (not btn:IsShown() or btn.fadeOutT) then
        -- it fades in rather than appearing (and does not, with Celebrations off); from where it
        -- was, if it was on its way out
        btn.fadeFrom = btn.fadeOutT and btn:GetAlpha() or 0
        btn.fadeOutT = nil
        if still then
            btn:SetAlpha(1)
        else
            btn:SetAlpha(btn.fadeFrom)
            btn.fadeT = 0
        end
        btn:Show()
    elseif not want and btn:IsShown() and not btn.fadeOutT then
        btn:StopAttention()
        btn.fadeT = nil
        if still then
            btn:Hide()
        else
            btn.fadeOutFrom, btn.fadeOutT = btn:GetAlpha(), 0
        end
    end
end

-- ------------------------------------------------------------
-- Zoom: the mouse wheel over the top of the page, or a quiet slider by the right edge. Zooming in
-- is measured from the widest view (0), always around the pin; right-click the slider to reset.
-- ------------------------------------------------------------
local ZMAX = 4 -- 400% in
local slider = CreateFrame("Frame", nil, panel)
M.slider = slider
slider:SetSize(16, 96)
slider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -16) -- the top right corner, right of the refresh icon
slider:SetFrameLevel(dot:GetFrameLevel())
slider:EnableMouse(true)
slider:EnableMouseWheel(true)
slider:SetAlpha(0)
slider:Hide()
slider.track = slider:CreateTexture(nil, "ARTWORK")
slider.track:SetTexture("Interface\\Buttons\\WHITE8X8")
slider.track:SetWidth(2)
slider.track:SetPoint("TOP", slider, "TOP", 0, 0)
slider.track:SetPoint("BOTTOM", slider, "BOTTOM", 0, 28)
slider.track:SetVertexColor(0.62, 0.62, 0.60, 0.40) -- grey
-- the line's last stretch fades out to nothing
slider.tail = slider:CreateTexture(nil, "ARTWORK")
slider.tail:SetTexture("Interface\\Buttons\\WHITE8X8")
slider.tail:SetSize(2, 28)
slider.tail:SetPoint("BOTTOM", slider, "BOTTOM", 0, 0)
if not (CreateColor and pcall(slider.tail.SetGradient, slider.tail, "VERTICAL",
    CreateColor(0.62, 0.62, 0.60, 0), CreateColor(0.62, 0.62, 0.60, 0.40))) then
    slider.tail:SetVertexColor(0.62, 0.62, 0.60, 0.2) -- (no gradients on this client: half strength)
end
slider.thumb = slider:CreateTexture(nil, "OVERLAY")
slider.thumb:SetTexture("Interface\\Buttons\\WHITE8X8") -- a short crisp bar across the line, so it is never taken for a pin
slider.thumb:SetSize(9, 2)
slider.thumb:SetVertexColor(0.95, 0.96, 0.98) -- a bright silver, so it never competes with the gold pin

-- its top is level with the top of the page's icons (the map button's icon is 3 down in its box)
function M:PlaceSlider()
    local top, panelTop = btn:GetTop(), panel:GetTop()
    local y = (top and panelTop) and (top - panelTop - 3) or -22
    slider:ClearAllPoints()
    slider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, y)
end

function M:SyncSlider()
    local t = math.log(1 + self.zoomIn) / math.log(1 + ZMAX)
    slider.thumb:ClearAllPoints()
    slider.thumb:SetPoint("CENTER", slider, "BOTTOM", 0, 6 + t * (slider:GetHeight() - 12))
end

-- sets the zoom (a share, 0 = widest); smoothly unless `instant`
function M:SetZoom(z, instant)
    z = math.max(0, math.min(ZMAX, z))
    self.zoomTarget = z
    if instant then
        self.zoomIn = z
        self:Layout()
        self:SyncSlider()
    end
end

function M:WheelStep(delta)
    local z = (1 + (self.zoomTarget or self.zoomIn)) * (1.2 ^ delta) - 1
    if math.abs(z) < 0.01 then z = 0 end
    self:SetZoom(z)
end

local function SliderDrag(self)
    local _, cy = GetCursorPosition()
    cy = cy / self:GetEffectiveScale()
    local t = Clamp01((cy - self:GetBottom() - 6) / (self:GetHeight() - 12))
    M:SetZoom(math.exp(t * math.log(1 + ZMAX)) - 1, true)
end
local function SliderPaint()
    slider:SetAlpha(Smooth(M.mix) * (slider.hover and 1 or 0.55))
end
slider:SetScript("OnEnter", function(self)
    self.hover = true
    SliderPaint()
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Zoom", 1, 0.93, 0.62)
    GameTooltip:AddLine(string.format("%d%% in. Drag, or scroll over the top of the page.", math.floor(M.zoomIn * 100 + 0.5)), 0.7, 0.66, 0.58, true)
    GameTooltip:AddLine("Right-click: reset", 0.7, 0.66, 0.58)
    GameTooltip:Show()
end)
slider:SetScript("OnLeave", function(self)
    self.hover = false
    SliderPaint()
    GameTooltip:Hide()
end)
slider:SetScript("OnMouseDown", function(self, button)
    if button == "RightButton" then M:SetZoom(0); return end
    self:SetScript("OnUpdate", SliderDrag)
    SliderDrag(self)
end)
slider:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
slider:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
slider:SetScript("OnMouseWheel", function(_, delta) M:WheelStep(delta) end)

-- The page's own wheel handler scrolls the page. While the map is on, the wheel over the top of the page
-- (above the "Step by step" row) zooms instead; over the steps it still scrolls them.
do
    local outer = FGT.detailViewport and FGT.detailViewport.scroll
    local original = outer and outer:GetScript("OnMouseWheel")
    if outer then
        outer:SetScript("OnMouseWheel", function(self, delta, ...)
            if M.target == 1 and M.mix > 0.5 and FGT.stepsRow then
                local top = FGT.stepsRow:GetTop()
                local _, cy = GetCursorPosition()
                if top and cy / FGT.stepsRow:GetEffectiveScale() > top then
                    M:WheelStep(delta)
                    return
                end
            end
            if original then original(self, delta, ...) end
        end)
    end
end

-- ------------------------------------------------------------
-- The crossfade
-- ------------------------------------------------------------
function M:Apply()
    local e = Smooth(self.mix)
    B.mapMix = e
    B:SetImageFade(B.imageFade or 1) -- redraws the art and its lights at their share
    local a = self:TileAlpha()
    for i = 1, self.used do self.tiles[i]:SetAlpha(a) end
    for i = 1, self.usedOver do self.over[i]:SetAlpha(a) end
    slider:SetShown(e > 0)
    self:PlaceSlider()
    SliderPaint()
end

local driver = CreateFrame("Frame", nil, panel)
M.driver = driver
driver:Hide()
driver:SetScript("OnUpdate", function(f, dt)
    -- a different goal opened: back to its art at once
    if M.goalId and B.goal and B.goal.id ~= M.goalId and M.target == 1 then
        M.target, M.fast = 0, true -- the map fades out quickly while the new goal's art fades in
        M:SyncButton()
    end
    if M.mix ~= M.target then
        if (FGT.Setting("celebrations") or "full") == "off" then
            M.mix = M.target
        elseif M.target > M.mix then
            M.mix = math.min(M.target, M.mix + dt / M.FADE_IN)
        else
            M.mix = math.max(M.target, M.mix - dt / (M.fast and 0.45 or M.FADE_OUT))
        end
        M:Apply()
    end
    if M.zoomTarget and M.zoomIn ~= M.zoomTarget then
        -- eases toward where the wheel or slider asked
        local d = M.zoomTarget - M.zoomIn
        M.zoomIn = math.abs(d) < 0.002 and M.zoomTarget or M.zoomIn + d * math.min(1, dt * 9)
        M:Layout()
        M:SyncSlider()
    end
    M:Ping(dt)
    if M.mix == 0 and M.target == 0 then M:Release() end
end)

function M:Release()
    self.npc, self.info, self.ids, self.explored, self.goalId = nil, nil, nil, nil, nil
    self.manual, self.fast = false, false
    self.used, self.usedOver = 0, 0
    self:HideTiles()
    dot:Hide()
    self.me:Hide()
    self.me.x, self.viewScale = nil, nil
    slider:Hide()
    self.zoomIn, self.zoomTarget = 0, 0
    driver:Hide()
    self:SyncButton()
end

function M:Reset()
    self.mix, self.target = 0, 0
    B.mapMix = 0
    B:SetImageFade(B.imageFade or 1)
    self:Release()
end

-- loads a map for the NPC; false (and a line in chat) when the client can't give it
function M:Load(n)
    local info, ids = Layers(n.map)
    if not info then
        print(TAG .. "Can't draw the map for " .. n.name .. ": " .. tostring(ids) .. ".")
        return false
    end
    self.npc, self.info, self.ids, self.explored = n, info, ids, Explored(n.map)
    return true
end

function M:Show(n, quiet, manual, zoom)
    if not (B:IsShown() and B.shownArtHeight and B.art:GetWidth() > 20) then
        print(TAG .. "Open a goal with banner artwork first.")
        return false
    end
    if not self:Load(n) then return false end
    self.zoomIn, self.zoomTarget = math.max(0, math.min(ZMAX, (zoom or 0) / 100)), nil -- (a step's own starting zoom)
    self.goalId = B.goal and B.goal.id
    self.target = 1
    self.fast = false
    self.manual = manual and true or false -- picked by name or from a step: the next step doesn't move it
    self:Layout()
    driver:Show()
    self:SyncButton()
    if not quiet then
        print(string.format("%s%s, %s %.1f, %.1f (map %d, %dx%d, %d tiles, %d drawn, %d discovered areas, %d drawn).", TAG,
            n.name, n.zone or "?", n.x, n.y, n.map, self.info.layerWidth, self.info.layerHeight, #self.ids,
            self.used, #self.explored, self.usedOver))
    end
    return true
end

function M:Hide()
    if self.target == 0 then return end
    self.target = 0
    self.fast = false
    self.manual = false
    driver:Show()
    self:SyncButton()
end

-- the banner's own layout calls keep the tiles in step with the art
local fit = B.Fit
function B:Fit()
    fit(self)
    if M.npc then M:Layout() end
end
B:HookScript("OnHide", function() if M.mix > 0 or M.target > 0 then M:Reset() end end)

-- Twice a second, while the goal page is up: does the next step send you to someone? The button
-- shows only then (or while the map is on). When a step is ticked and the next person is somewhere
-- else, the map moves to them; when no one is left, it fades back to the art.
local watch = CreateFrame("Frame", nil, panel)
watch.t = 0
watch:SetScript("OnUpdate", function(f, dt)
    f.t = f.t + dt
    if f.t < 0.5 then return end
    f.t = 0
    local n, zoom
    if B:IsShown() and B.goal then n, zoom = NextStepNpc(B.goal) end
    M.available, M.availableZoom = n, zoom
    if M.target == 1 and not M.manual then
        if not n then
            M:Hide()
        elseif n ~= M.npc and M:Load(n) then
            M.zoomIn, M.zoomTarget = math.max(0, math.min(ZMAX, (zoom or 0) / 100)), nil
            M:Layout()
            M:SyncSlider()
        end
    end
    M:SyncButton()
end)

-- The gallery's map scene (Core.lua, demo scene 12): the open goal's next step's map, at once and
-- with no fade, so a screenshot can be taken a moment later.
-- `zoomOverride` (a percent) replaces the step's own starting zoom: the Dreadsteed's step starts at 199%, a close-up
-- of Flame Crest that reads as a dark texture in the gallery, so that scene asks for the whole zone.
function FGT.ShowMapForDemo(zoomOverride)
    local n, zoom = NextStepNpc(B.goal)
    if n and M:Show(n, true, false, zoomOverride or zoom) then
        M.mix = 1
        M:Apply()
        M:Layout()
    end
end

-- ------------------------------------------------------------
-- /goals map ...
-- ------------------------------------------------------------
function FGT.HandleMapCommand(msg)
    local cmd = strtrim(msg or ""):lower()
    -- /goals ejprobe: dev tool (2026-10-23, last Forever beta day). Asks the client's Encounter
    -- Journal for every tier, instance, boss and loot item and saves the answers in
    -- ForeverGoalTrackerDB.devCapture (written to disk on /reload), to learn whether Forever
    -- can supply boss drop sources at runtime. Read-only: it changes nothing a player sees.
    -- /goals gearprobe: dev tool (2026-10-23). Forever sends some items (e.g. 288924 Seal of the
    -- Archmagus) only from the server, so the client tables that build GearData.lua lack them.
    -- Saves every worn or bagged weapon/armor item the planner database lacks, with the game's
    -- own info and tooltip lines, in ForeverGoalTrackerDB.devCapture (written on /reload).
    if cmd == "gearprobe" then
        local DB, Cat = ForeverGoalTrackerDB, FGT.GearCatalog
        if type(DB) ~= "table" or not Cat then print(TAG .. "saves or planner not loaded yet."); return true end
        DB.devCapture = DB.devCapture or {}
        local out, seen, found = DB.devCapture, {}, 0
        out[#out + 1] = "gearprobe " .. date("%Y-%m-%d %H:%M") .. " " .. tostring(UnitName("player")) .. " " .. tostring((select(2, UnitClass("player"))))
        local function Record(id, where)
            if not id or seen[id] then return end
            seen[id] = true
            if Cat.Get(id) then return end
            local name, _, q, ilvl, req, _, _, _, loc, icon, _, classID, subID, bind, _, setID = FGT.ItemInfo(id)
            if classID ~= 2 and classID ~= 4 and classID ~= 6 and classID ~= 11 then return end
            local lines = {}
            if C_TooltipInfo and C_TooltipInfo.GetItemByID then
                local ok, data = pcall(C_TooltipInfo.GetItemByID, id)
                for _, l in ipairs(ok and type(data) == "table" and data.lines or {}) do
                    if l.leftText and l.leftText ~= "" then lines[#lines + 1] = l.leftText .. (l.rightText and l.rightText ~= "" and (" [" .. l.rightText .. "]") or "") end
                end
            end
            found = found + 1
            out[#out + 1] = table.concat({ id, tostring(q), tostring(ilvl), tostring(req), tostring(loc), tostring(classID),
                tostring(subID), tostring(icon), tostring(setID), tostring(bind), where, tostring(name) }, "|")
                .. " :: " .. table.concat(lines, " / ")
        end
        for slot = 0, 19 do Record(GetInventoryItemID("player", slot), "worn" .. slot) end
        for _, inv in ipairs(FGT.BagSlots()) do Record(GetInventoryItemID("player", inv), "bagslot" .. inv) end
        local numSlots = (C_Container and C_Container.GetContainerNumSlots) or rawget(_G, "GetContainerNumSlots")
        local itemID = (C_Container and C_Container.GetContainerItemID) or rawget(_G, "GetContainerItemID")
        for bag = 0, 4 do
            for s = 1, (numSlots and numSlots(bag) or 0) do
                Record(itemID and itemID(bag, s), "bag" .. bag)
            end
        end
        print(string.format("%s%d gear items not in the planner database saved. /reload to write them to disk.", TAG, found))
        return true
    end
    if cmd == "ejprobe" then
        local DB = ForeverGoalTrackerDB
        if type(DB) ~= "table" then print(TAG .. "saves not loaded yet."); return true end
        DB.devCapture = DB.devCapture or {}
        local out = DB.devCapture
        local function Add(s) out[#out + 1] = s end
        local function Try(f, ...)
            if type(f) ~= "function" then return false end
            return pcall(f, ...)
        end
        Add("ejprobe " .. date("%Y-%m-%d %H:%M") .. " build " .. tostring((select(1, GetBuildInfo()))) .. " " .. tostring((select(4, GetBuildInfo()))))
        local CEJ = C_EncounterJournal or {}
        Add(string.format("api tiers=%s selTier=%s inst=%s selInst=%s enc=%s selEnc=%s numLoot=%s lootInfo=%s diff=%s",
            type(EJ_GetNumTiers), type(EJ_SelectTier), type(EJ_GetInstanceByIndex), type(EJ_SelectInstance),
            type(EJ_GetEncounterInfoByIndex), type(EJ_SelectEncounter), type(EJ_GetNumLoot),
            type(CEJ.GetLootInfoByIndex), type(EJ_GetDifficulty)))
        local okT, nTiers = Try(EJ_GetNumTiers)
        nTiers = okT and tonumber(nTiers) or 1
        Add("tiers " .. tostring(nTiers))
        local instances, bosses, items = 0, 0, 0
        for tier = 1, math.max(1, nTiers) do
            Try(EJ_SelectTier, tier)
            for _, isRaid in ipairs({ false, true }) do
                for i = 1, 200 do
                    local ok, instID, instName = Try(EJ_GetInstanceByIndex, i, isRaid)
                    if not ok or not instID then
                        if i == 1 then Add(string.format("tier %d %s: none (%s)", tier, isRaid and "raids" or "dungeons", ok and "nil" or "error")) end
                        break
                    end
                    instances = instances + 1
                    Try(EJ_SelectInstance, instID)
                    Try(EJ_ResetLootFilter)
                    if CEJ.ResetSlotFilter then pcall(CEJ.ResetSlotFilter) end
                    local okD, diff = Try(EJ_GetDifficulty)
                    Add(string.format("T%d %s %d %s diff=%s", tier, isRaid and "raid" or "dungeon", instID, tostring(instName), okD and tostring(diff) or "?"))
                    for j = 1, 60 do
                        local okE, encName, _, encID = Try(EJ_GetEncounterInfoByIndex, j, instID)
                        if not okE or not encName then break end
                        bosses = bosses + 1
                        Try(EJ_SelectEncounter, encID)
                        local okN, nLoot = Try(EJ_GetNumLoot)
                        nLoot = okN and tonumber(nLoot) or 0
                        local ids = {}
                        for k = 1, nLoot do
                            local okL, info = false, nil
                            if CEJ.GetLootInfoByIndex then okL, info = pcall(CEJ.GetLootInfoByIndex, k) end
                            if okL and type(info) == "table" and info.itemID then ids[#ids + 1] = info.itemID end
                        end
                        items = items + #ids
                        Add(string.format("  boss %s %s loot=%d: %s", tostring(encID), tostring(encName), nLoot, table.concat(ids, ",")))
                    end
                end
            end
        end
        Add(string.format("total instances=%d bosses=%d items=%d", instances, bosses, items))
        print(string.format("%sEncounter Journal: %d instances, %d bosses, %d loot items saved. /reload to write them to disk.", TAG, instances, bosses, items))
        return true
    end
    -- /goals entrances: every dungeon and raid entrance the game itself lists on its zone maps (name,
    -- zone, spot), to read a raid's entrance off the game's own data. Classic Era may have them where
    -- Forever's client lists none.
    if cmd == "entrances" then
        if not (C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap and C_Map and C_Map.GetMapInfo) then
            print(TAG .. "this client has no dungeon entrance data (C_EncounterJournal.GetDungeonEntrancesForMap).")
            return true
        end
        local zones, seen = {}, {}
        for _, continent in ipairs({ 1414, 1415 }) do -- Kalimdor, Eastern Kingdoms
            local ok, kids = pcall(C_Map.GetMapChildrenInfo, continent, 3, true)
            for _, z in ipairs(ok and type(kids) == "table" and kids or {}) do
                if z.mapID and not seen[z.mapID] then seen[z.mapID] = true; zones[#zones + 1] = z end
            end
        end
        if #zones == 0 then -- the continents gave no zones: walk the map ids
            for id = 1, 3000 do
                local ok, info = pcall(C_Map.GetMapInfo, id)
                if ok and info and info.mapType == 3 then zones[#zones + 1] = { mapID = id, name = info.name } end
            end
        end
        local found = 0
        for _, z in ipairs(zones) do
            local ok, list = pcall(C_EncounterJournal.GetDungeonEntrancesForMap, z.mapID)
            for _, e in ipairs(ok and type(list) == "table" and list or {}) do
                found = found + 1
                print(string.format("%s%s: %s %.1f, %.1f (map %d)", TAG, tostring(e.name), z.name or "?",
                    e.position and e.position.x * 100 or -1, e.position and e.position.y * 100 or -1, z.mapID))
            end
        end
        print(string.format("%ssearched %d zone maps and found %d entrances.", TAG, #zones, found))
        return true
    end
    -- /goals here: where you stand on the map, to write a spot down exactly
    if cmd == "here" then
        -- where you stand, to write a map spot down exactly (stand at a raid entrance and type it)
        local id = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local pos = id and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(id, "player")
        local x, y
        if pos and pos.GetXY then x, y = pos:GetXY() end
        local info = id and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
        if x and y then
            print(string.format("%syou are at %s %.1f, %.1f (map %d)", TAG, info and info.name or "?", x * 100, y * 100, id))
        else
            print(TAG .. "the game gives no position here (inside an instance, or the map has none).")
        end
        return true
    end
    -- /goals map status: what the map layer is doing right now, for finding out why a map does not show
    -- (the gallery's map shot came out without the zone map twice, 2026-10-24).
    if cmd == "map status" then
        local say = function(t) print(TAG .. t) end
        local n = M.npc
        say(string.format("map: npc %s, map id %s, goal %s (page shows %s), mix %.2f, target %s, peak %.2f, tile alpha %.2f",
            n and n.name or "none", n and tostring(n.map) or "-", tostring(M.goalId), tostring(B.goal and B.goal.id),
            M.mix or 0, tostring(M.target), M.peak or 0, M:TileAlpha()))
        say(string.format("art: %.0f x %s, banner map mix %.2f, art alpha %.2f, page shown %s",
            B.art:GetWidth() or 0, tostring(B.shownArtHeight), B.mapMix or 0, B.art:GetAlpha() or 0, tostring(B:IsShown())))
        say(string.format("tiles: %d from the game, %d placed, %d discovered areas placed; layer %s x %s",
            M.ids and #M.ids or 0, M.used or 0, M.usedOver or 0, M.info and tostring(M.info.layerWidth) or "-",
            M.info and tostring(M.info.layerHeight) or "-"))
        local shown = 0
        for i = 1, M.used or 0 do
            local t = M.tiles[i]
            if t and t:IsShown() then
                shown = shown + 1
                if shown <= 3 then
                    say(string.format("  tile %d: texture %s, alpha %.2f, %.0f x %.0f, drawn %s", i, tostring(t:GetTexture()),
                        t:GetAlpha() or 0, t:GetWidth() or 0, t:GetHeight() or 0, tostring(t:IsVisible())))
                end
            end
        end
        say(string.format("tiles shown: %d. The game has the map art: %s", shown,
            tostring(C_Map and C_Map.GetMapArtLayers ~= nil)))
        return true
    end
    local rest = cmd == "map" and "" or cmd:match("^map%s+(.*)$")
    if not rest then return false end
    local percent = tonumber(rest:match("^zoom%s+(%d+)$") or "")
    if percent then
        M:SetZoom(percent / 100, true)
        print(TAG .. "map zoomed in " .. math.floor(M.zoomIn * 100 + 0.5) .. "% from its widest (the map's bottom on the art's bottom).")
        return true
    end
    percent = tonumber(rest:match("^alpha%s+(%d+)$") or "")
    if percent then
        M.peak = Clamp01(percent / 100)
        M:Apply()
        print(TAG .. "map strength: " .. math.floor(M.peak * 100 + 0.5) .. "%.")
        return true
    end
    local u, v = rest:match("^dot%s+(%d+)%s+(%d+)$")
    if u then
        M.dotU, M.dotV = Clamp01(tonumber(u) / 100), Clamp01(tonumber(v) / 100)
        M:Layout()
        print(TAG .. "pin at " .. u .. "% across, " .. v .. "% down.")
        return true
    end
    if rest == "debug" then
        local aw, ah = B.art:GetWidth(), B.shownArtHeight or 0
        print(string.format("%smix %.2f target %d, zoom in %.0f%%, tiles %d + %d, art %.0fx%.0f, mapMix %.2f, tile alpha %.2f, pin %s",
            TAG, M.mix, M.target, M.zoomIn * 100, M.used, M.usedOver, aw, ah,
            B.mapMix or 0, M:TileAlpha(), M.dot:IsShown() and "shown" or "hidden"))
        return true
    end
    if rest == "blue" then
        -- a preview of the Forever blue pin on whatever map is showing
        M.forceBlue = not M.forceBlue
        M:PaintPin()
        print(TAG .. "Forever blue pin preview " .. (M.forceBlue and "on" or "off") .. ".")
        return true
    end
    if rest == "off" then M:Hide(); return true end
    if rest == "" then
        if M.target == 1 then M:Hide(); return true end
        local n = NextStepNpc(B.goal)
        if n then
            M:Show(n, false, true)
        else
            print(TAG .. "This goal's next step doesn't name anyone with a map spot. Try /goals map vartrus (a name or an NPC id), "
                .. "or /goals map off.")
        end
        return true
    end
    local n = FindNpc(rest)
    if not n then
        print(TAG .. "No NPC with a map spot matches '" .. rest .. "'.")
        return true
    end
    M:Show(n, false, true)
    return true
end

-- ------------------------------------------------------------
-- "Show on map" after a step that names someone with a map spot: a link in the step text that does
-- what the pin button does, for that person (Core.lua draws the step text; this adds the tail).
-- ------------------------------------------------------------
local LINK_HEX = "c9b37a"


function FGT.LocationTag(id, label)
    return "|cff" .. LINK_HEX .. "|Hfgtentrance:" .. id:gsub("^dungeon:", "") .. "|h|T" .. FGT.Icon("map-location")
        .. ":15:15:0:-5|t" .. label .. "|h|r"
end

-- Link outdoor dungeon approaches through the existing banner map and fallback map route.
do
    local names
    function FGT.LinkDungeons(text)
        if not names then
            names = {}
            for _, n in ipairs(FGT.DUNGEONS or {}) do
                if not n.manual and (not n.forever or FGT.isForever) then
                    names[#names + 1] = { n.name, n.id }
                    for _, alias in ipairs(n.alias or {}) do names[#names + 1] = { alias, n.id } end
                end
            end
            table.sort(names, function(a, b) return #a[1] > #b[1] end)
        end
        -- Work only on plain spans. Existing item, quest, goal and NPC links stay intact.
        local function Plain(span)
            local parts, from = {}, 1
            while from <= #span do
                local bestFirst, bestLast, best
                for _, entry in ipairs(names) do
                    local search = from
                    while true do
                        local first, last = span:find(entry[1], search, true)
                        if not first then break end
                        local before, after = span:sub(first - 1, first - 1), span:sub(last + 1, last + 1)
                        if not before:find("[%w]") and not after:find("[%w]")
                            and not (entry[1] == "Gnomeregan" and span:sub(last + 1):match("^ Exiles")) then
                            if not bestFirst or first < bestFirst then bestFirst, bestLast, best = first, last, entry end
                            break
                        end
                        search = last + 1
                    end
                end
                if not best then parts[#parts + 1] = span:sub(from); break end
                parts[#parts + 1] = span:sub(from, bestFirst - 1)
                parts[#parts + 1] = FGT.LocationTag(best[2], best[1])
                from = bestLast + 1
            end
            return table.concat(parts)
        end
        local out, from = {}, 1
        while true do
            local first, last = text:find("|H.-|h.-|h", from)
            if not first then out[#out + 1] = Plain(text:sub(from)); break end
            out[#out + 1] = Plain(text:sub(from, first - 1))
            out[#out + 1] = text:sub(first, last)
            from = last + 1
        end
        return table.concat(out)
    end
end

local function NpcInLinkedText(text)
    for id in text:gmatch("Hfgtnpc:(%d+)") do
        local n = FGT.NpcById(tonumber(id))
        if n and n.map and n.x and n.y then return n end
    end
end

-- inPlace (gear set steps): the pin goes on the person's zone where the step names it, as
-- dungeon steps pin theirs ("from Gearcutter Cogspinner in [pin]Dun Morogh, or buy it"), so it
-- stays with its own line and never trails a "buy it" or a recipe line. Otherwise, or when the
-- zone isn't named right after them, "Show on map" follows the step.
function FGT.MapLinkText(text, done, skip, zoom, inPlace)
    if done or skip or type(text) ~= "string" or not C_Map then return text end
    -- A named location link already opens the map; avoid a second map action.
    if text:find("|Hfgtentrance:", 1, true) or text:find("|Hfgtmap:", 1, true) then return text end
    local n = NpcInLinkedText(text)
    if not n then return text end
    -- the icon is set like the quest "!" (15 px, 5 down: its point on the baseline) and touches its text
    local open = "|cff" .. LINK_HEX .. "|Hfgtmap:" .. n.id .. (zoom and (":" .. zoom) or "") .. "|h|T" .. FGT.Icon("map-location")
        .. ":15:15:0:-5|t"
    if inPlace and n.zone then
        local at = text:find("|Hfgtnpc:" .. n.id .. "|h", 1, true)
        local first, last
        if at then first, last = text:find("|h|r in " .. n.zone, at, true) end
        if first and not text:sub(last + 1, last + 1):find("[%w']") then
            local zoneAt = first + #"|h|r in "
            return text:sub(1, zoneAt - 1) .. open .. n.zone .. "|h|r" .. text:sub(last + 1)
        end
    end
    return text .. " " .. open .. "Show on map|h|r"
end

function FGT.ShowMapLinkTip(owner, id)
    local n = FGT.NpcById(id)
    if not n then return end
    GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
    GameTooltip:AddLine("Show on the map", 1, 0.93, 0.62) -- (only the pin button at the top turns the map off)
    GameTooltip:AddLine(n.name .. ", " .. (n.zone or "?"), 0.7, 0.66, 0.58)
    if type(id) == "string" and id:match("^dungeon:") then
        GameTooltip:AddLine("Dungeon entrance", 0.79, 0.70, 0.48)
        if n.levels then GameTooltip:AddLine("Level " .. n.levels, 0.7, 0.66, 0.58) end
        if n.where then GameTooltip:AddLine(n.where, 0.7, 0.66, 0.58, true) end
        if FGT.isForever and n.unverifiedInForever then GameTooltip:AddLine("Unconfirmed in Forever. Classic reference location.", 0.7, 0.66, 0.58, true) end
        GameTooltip:AddLine("Click: Show on map", 0.79, 0.70, 0.48)
    elseif FGT.NpcNote and FGT.NpcNote(n) then
        GameTooltip:AddLine(FGT.NpcNote(n), FGT.NpcNoteColor(n))
    end
    GameTooltip:Show()
end

function FGT.MapLinkClick(id, zoom)
    local n = FGT.NpcById(id)
    if not n then return end
    zoom = zoom or n.mapZoom
    if M.target == 1 and M.npc == n then
        return -- already showing: only the pin button at the top turns the map off
    elseif B:IsShown() and B.shownArtHeight then
        M:Show(n, true, true, zoom)
    else
        FGT.ShowNpcOnMap(id) -- no banner to draw on (the pop-out alone): the game's own map
    end
end

-- ------------------------------------------------------------
-- "Show on map" beside the chips on an Exalted reputation goal: the faction's main hub (Npcs.lua
-- FGT.HUBS). Set like the step link: the pin, then the words, in the same soft gold-grey.
-- ------------------------------------------------------------
do
    local chip = CreateFrame("Button", nil, FGT.detailBody)
    FGT.detailMapChip = chip
    chip:SetHeight(22)
    chip:Hide()
    chip.icon = chip:CreateTexture(nil, "ARTWORK")
    chip.icon:SetTexture(FGT.Icon("map-location"))
    chip.icon:SetSize(15, 15)
    chip.icon:SetPoint("LEFT", chip, "LEFT", 4, -1)
    chip.text = chip:CreateFontString(nil, "OVERLAY")
    FGT.RegisterFont(chip.text, "body", 11, "")
    chip.text:SetPoint("LEFT", chip.icon, "RIGHT", 0, 1)
    chip.text:SetText("Show on map")
    local function Paint(on)
        if on then chip.text:SetTextColor(1, 0.93, 0.62) else chip.text:SetTextColor(0.79, 0.70, 0.48) end
    end
    Paint(false)
    chip:SetScript("OnEnter", function(self)
        Paint(true)
        if self.hubId then FGT.ShowMapLinkTip(self, self.hubId) end
    end)
    chip:SetScript("OnLeave", function() Paint(false); GameTooltip:Hide() end)
    chip:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        if self.hubId then FGT.MapLinkClick(self.hubId) end
    end)

    -- called while the goal page is laid out (Core.lua, with the chips)
    function FGT.UpdateMapChip(goal)
        FGT.NpcById(0) -- (builds the index, which holds the hubs)
        local hub = goal and ((FGT.HUBS and FGT.HUBS[goal.id]))
        if hub and hub.map and hub.x and hub.y and C_Map then
            chip.hubId = hub.id
            chip:SetWidth(4 + 15 + math.ceil(chip.text:GetStringWidth()) + 6)
            chip:Show()
        else
            chip.hubId = nil
            chip:Hide()
        end
    end
end
