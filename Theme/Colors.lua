-- =============================================================================
--  nUI  ·  Theme\Colors.lua
--  Tier 2 – Color registry.
--
--  Provides:
--    • nUI.Colors.palette  – full Tailwind v3 color scale (22 families, 11 shades)
--    • nUI.Colors.class    – canonical Blizzard class colors
--    • nUI.Colors.power    – WoW power-type colors (mapped from palette)
--    • nUI.Colors.reaction – unit reaction colors
--    • nUI.Colors.semantic – named semantic slots (primary, danger, surface, …)
--    • API: :Get, :Semantic, :Unpack, :WithAlpha, :Escape
-- =============================================================================

local _floor    = math.floor
local _format   = string.format
local _sub      = string.sub
local _tonumber = tonumber

local nUI = _G["nUI"]

---@class nUI
---@field Colors nUI.Colors

-- ── Types ─────────────────────────────────────────────────────────────────────

---@class nUI.Color
---@field r number  0–1
---@field g number  0–1
---@field b number  0–1
---@field a number  0–1

-- ── Registry singleton ────────────────────────────────────────────────────────

---@class nUI.Colors
---@field palette  table<string, table<integer, nUI.Color>>
---@field class    table<string, nUI.Color>
---@field power    table<string, nUI.Color>
---@field reaction table<string, nUI.Color>
---@field semantic table<string, nUI.Color>
local Colors = {}
nUI.Colors = Colors

-- ── Internal helpers ──────────────────────────────────────────────────────────

-- Convert "#rrggbb" to an nUI.Color (alpha = 1).  File-local; not exposed.
local function hex(h)
    return {
        r = _tonumber(_sub(h, 2, 3), 16) / 255,
        g = _tonumber(_sub(h, 4, 5), 16) / 255,
        b = _tonumber(_sub(h, 6, 7), 16) / 255,
        a = 1,
    }
end

-- =============================================================================
--  Tailwind v3 palette
--  22 color families × 11 shades (50 … 950).
--  Colors are read-only; mutate via Colors:WithAlpha() to get a new table.
-- =============================================================================

Colors.palette = {
    -- ── Neutrals ──────────────────────────────────────────────────────────────
    slate = {
        [50]  = hex("#f8fafc"), [100] = hex("#f1f5f9"), [200] = hex("#e2e8f0"),
        [300] = hex("#cbd5e1"), [400] = hex("#94a3b8"), [500] = hex("#64748b"),
        [600] = hex("#475569"), [700] = hex("#334155"), [800] = hex("#1e293b"),
        [900] = hex("#0f172a"), [950] = hex("#020617"),
    },
    gray = {
        [50]  = hex("#f9fafb"), [100] = hex("#f3f4f6"), [200] = hex("#e5e7eb"),
        [300] = hex("#d1d5db"), [400] = hex("#9ca3af"), [500] = hex("#6b7280"),
        [600] = hex("#4b5563"), [700] = hex("#374151"), [800] = hex("#1f2937"),
        [900] = hex("#111827"), [950] = hex("#030712"),
    },
    zinc = {
        [50]  = hex("#fafafa"), [100] = hex("#f4f4f5"), [200] = hex("#e4e4e7"),
        [300] = hex("#d4d4d8"), [400] = hex("#a1a1aa"), [500] = hex("#71717a"),
        [600] = hex("#52525b"), [700] = hex("#3f3f46"), [800] = hex("#27272a"),
        [900] = hex("#18181b"), [950] = hex("#09090b"),
    },
    neutral = {
        [50]  = hex("#fafafa"), [100] = hex("#f5f5f5"), [200] = hex("#e5e5e5"),
        [300] = hex("#d4d4d4"), [400] = hex("#a3a3a3"), [500] = hex("#737373"),
        [600] = hex("#525252"), [700] = hex("#404040"), [800] = hex("#262626"),
        [900] = hex("#171717"), [950] = hex("#0a0a0a"),
    },
    stone = {
        [50]  = hex("#fafaf9"), [100] = hex("#f5f5f4"), [200] = hex("#e7e5e4"),
        [300] = hex("#d6d3d1"), [400] = hex("#a8a29e"), [500] = hex("#78716c"),
        [600] = hex("#57534e"), [700] = hex("#44403c"), [800] = hex("#292524"),
        [900] = hex("#1c1917"), [950] = hex("#0c0a09"),
    },
    -- ── Warm ──────────────────────────────────────────────────────────────────
    red = {
        [50]  = hex("#fef2f2"), [100] = hex("#fee2e2"), [200] = hex("#fecaca"),
        [300] = hex("#fca5a5"), [400] = hex("#f87171"), [500] = hex("#ef4444"),
        [600] = hex("#dc2626"), [700] = hex("#b91c1c"), [800] = hex("#991b1b"),
        [900] = hex("#7f1d1d"), [950] = hex("#450a0a"),
    },
    orange = {
        [50]  = hex("#fff7ed"), [100] = hex("#ffedd5"), [200] = hex("#fed7aa"),
        [300] = hex("#fdba74"), [400] = hex("#fb923c"), [500] = hex("#f97316"),
        [600] = hex("#ea580c"), [700] = hex("#c2410c"), [800] = hex("#9a3412"),
        [900] = hex("#7c2d12"), [950] = hex("#431407"),
    },
    amber = {
        [50]  = hex("#fffbeb"), [100] = hex("#fef3c7"), [200] = hex("#fde68a"),
        [300] = hex("#fcd34d"), [400] = hex("#fbbf24"), [500] = hex("#f59e0b"),
        [600] = hex("#d97706"), [700] = hex("#b45309"), [800] = hex("#92400e"),
        [900] = hex("#78350f"), [950] = hex("#451a03"),
    },
    yellow = {
        [50]  = hex("#fefce8"), [100] = hex("#fef9c3"), [200] = hex("#fef08a"),
        [300] = hex("#fde047"), [400] = hex("#facc15"), [500] = hex("#eab308"),
        [600] = hex("#ca8a04"), [700] = hex("#a16207"), [800] = hex("#854d0e"),
        [900] = hex("#713f12"), [950] = hex("#422006"),
    },
    lime = {
        [50]  = hex("#f7fee7"), [100] = hex("#ecfccb"), [200] = hex("#d9f99d"),
        [300] = hex("#bef264"), [400] = hex("#a3e635"), [500] = hex("#84cc16"),
        [600] = hex("#65a30d"), [700] = hex("#4d7c0f"), [800] = hex("#3f6212"),
        [900] = hex("#365314"), [950] = hex("#1a2e05"),
    },
    -- ── Cool ──────────────────────────────────────────────────────────────────
    green = {
        [50]  = hex("#f0fdf4"), [100] = hex("#dcfce7"), [200] = hex("#bbf7d0"),
        [300] = hex("#86efac"), [400] = hex("#4ade80"), [500] = hex("#22c55e"),
        [600] = hex("#16a34a"), [700] = hex("#15803d"), [800] = hex("#166534"),
        [900] = hex("#14532d"), [950] = hex("#052e16"),
    },
    emerald = {
        [50]  = hex("#ecfdf5"), [100] = hex("#d1fae5"), [200] = hex("#a7f3d0"),
        [300] = hex("#6ee7b7"), [400] = hex("#34d399"), [500] = hex("#10b981"),
        [600] = hex("#059669"), [700] = hex("#047857"), [800] = hex("#065f46"),
        [900] = hex("#064e3b"), [950] = hex("#022c22"),
    },
    teal = {
        [50]  = hex("#f0fdfa"), [100] = hex("#ccfbf1"), [200] = hex("#99f6e4"),
        [300] = hex("#5eead4"), [400] = hex("#2dd4bf"), [500] = hex("#14b8a6"),
        [600] = hex("#0d9488"), [700] = hex("#0f766e"), [800] = hex("#115e59"),
        [900] = hex("#134e4a"), [950] = hex("#042f2e"),
    },
    cyan = {
        [50]  = hex("#ecfeff"), [100] = hex("#cffafe"), [200] = hex("#a5f3fc"),
        [300] = hex("#67e8f9"), [400] = hex("#22d3ee"), [500] = hex("#06b6d4"),
        [600] = hex("#0891b2"), [700] = hex("#0e7490"), [800] = hex("#155e75"),
        [900] = hex("#164e63"), [950] = hex("#083344"),
    },
    sky = {
        [50]  = hex("#f0f9ff"), [100] = hex("#e0f2fe"), [200] = hex("#bae6fd"),
        [300] = hex("#7dd3fc"), [400] = hex("#38bdf8"), [500] = hex("#0ea5e9"),
        [600] = hex("#0284c7"), [700] = hex("#0369a1"), [800] = hex("#075985"),
        [900] = hex("#0c4a6e"), [950] = hex("#082f49"),
    },
    -- ── Blue / Indigo / Purple / Pink ─────────────────────────────────────────
    blue = {
        [50]  = hex("#eff6ff"), [100] = hex("#dbeafe"), [200] = hex("#bfdbfe"),
        [300] = hex("#93c5fd"), [400] = hex("#60a5fa"), [500] = hex("#3b82f6"),
        [600] = hex("#2563eb"), [700] = hex("#1d4ed8"), [800] = hex("#1e40af"),
        [900] = hex("#1e3a8a"), [950] = hex("#172554"),
    },
    indigo = {
        [50]  = hex("#eef2ff"), [100] = hex("#e0e7ff"), [200] = hex("#c7d2fe"),
        [300] = hex("#a5b4fc"), [400] = hex("#818cf8"), [500] = hex("#6366f1"),
        [600] = hex("#4f46e5"), [700] = hex("#4338ca"), [800] = hex("#3730a3"),
        [900] = hex("#312e81"), [950] = hex("#1e1b4b"),
    },
    violet = {
        [50]  = hex("#f5f3ff"), [100] = hex("#ede9fe"), [200] = hex("#ddd6fe"),
        [300] = hex("#c4b5fd"), [400] = hex("#a78bfa"), [500] = hex("#8b5cf6"),
        [600] = hex("#7c3aed"), [700] = hex("#6d28d9"), [800] = hex("#5b21b6"),
        [900] = hex("#4c1d95"), [950] = hex("#2e1065"),
    },
    purple = {
        [50]  = hex("#faf5ff"), [100] = hex("#f3e8ff"), [200] = hex("#e9d5ff"),
        [300] = hex("#d8b4fe"), [400] = hex("#c084fc"), [500] = hex("#a855f7"),
        [600] = hex("#9333ea"), [700] = hex("#7e22ce"), [800] = hex("#6b21a8"),
        [900] = hex("#581c87"), [950] = hex("#3b0764"),
    },
    fuchsia = {
        [50]  = hex("#fdf4ff"), [100] = hex("#fae8ff"), [200] = hex("#f5d0fe"),
        [300] = hex("#f0abfc"), [400] = hex("#e879f9"), [500] = hex("#d946ef"),
        [600] = hex("#c026d3"), [700] = hex("#a21caf"), [800] = hex("#86198f"),
        [900] = hex("#701a75"), [950] = hex("#4a044e"),
    },
    pink = {
        [50]  = hex("#fdf2f8"), [100] = hex("#fce7f3"), [200] = hex("#fbcfe8"),
        [300] = hex("#f9a8d4"), [400] = hex("#f472b6"), [500] = hex("#ec4899"),
        [600] = hex("#db2777"), [700] = hex("#be185d"), [800] = hex("#9d174d"),
        [900] = hex("#831843"), [950] = hex("#500724"),
    },
    rose = {
        [50]  = hex("#fff1f2"), [100] = hex("#ffe4e6"), [200] = hex("#fecdd3"),
        [300] = hex("#fda4af"), [400] = hex("#fb7185"), [500] = hex("#f43f5e"),
        [600] = hex("#e11d48"), [700] = hex("#be123c"), [800] = hex("#9f1239"),
        [900] = hex("#881337"), [950] = hex("#4c0519"),
    },
}

-- =============================================================================
--  WoW-specific color tables
-- =============================================================================

-- Canonical Blizzard class colors (hex-exact, matching RAID_CLASS_COLORS).
Colors.class = {
    DEATHKNIGHT = hex("#C41E3A"),
    DEMONHUNTER = hex("#A330C9"),
    DRUID       = hex("#FF7C0A"),
    EVOKER      = hex("#33937F"),
    HUNTER      = hex("#AAD372"),
    MAGE        = hex("#3FC7EB"),
    MONK        = hex("#00FF98"),
    PALADIN     = hex("#F48CBA"),
    PRIEST      = hex("#FFFFFF"),
    ROGUE       = hex("#FFF468"),
    SHAMAN      = hex("#0070DD"),
    WARLOCK     = hex("#8788EE"),
    WARRIOR     = hex("#C69B3A"),
}

-- Power-type colors referencing the palette so themes can substitute the palette
-- and get consistent power colors automatically.
local p = Colors.palette

Colors.power = {
    mana          = p.blue[500],
    rage          = p.red[500],
    focus         = p.orange[400],
    energy        = p.yellow[400],
    comboPoints   = p.yellow[400],
    runes         = p.slate[400],
    runicPower    = p.sky[400],
    soulShards    = p.violet[400],
    lunarPower    = p.blue[300],
    holyPower     = p.yellow[300],
    maelstrom     = p.blue[400],
    insanity      = p.violet[600],
    chi           = p.teal[400],
    arcaneCharges = p.blue[300],
    fury          = p.orange[500],
    pain          = p.orange[400],
    essence       = p.teal[400],
}

Colors.reaction = {
    friendly = p.green[500],
    neutral  = p.yellow[500],
    hostile  = p.red[500],
    tapped   = p.gray[500],
    dead     = p.gray[700],
}

-- =============================================================================
--  Semantic slots
--  Widgets and modules must reference these names, not raw palette coordinates,
--  so themes can remap them without touching widget code.
-- =============================================================================

Colors.semantic = {
    -- Surface hierarchy (darkest → lightest on a dark theme)
    background  = p.zinc[950],
    surface     = p.zinc[900],
    surfaceAlt  = p.zinc[800],
    overlay     = p.zinc[700],

    -- Text
    textDefault   = p.slate[100],
    textSecondary = p.slate[400],
    textMuted     = p.slate[600],
    textLink      = p.blue[400],
    textHighlight = p.yellow[300],

    -- Borders
    border       = p.zinc[700],
    borderSubtle = p.zinc[800],
    borderFocus  = p.blue[500],

    -- Status
    success = p.green[500],
    warning = p.amber[500],
    danger  = p.red[500],
    info    = p.blue[500],

    -- Accent
    primary   = p.blue[500],
    secondary = p.slate[500],
    accent    = p.violet[500],

    -- Unit resources
    health = p.green[500],
    shield = p.sky[300],
}

-- =============================================================================
--  Public API
-- =============================================================================

--- Return a raw palette color, or nil if the family/shade doesn't exist.
---@param family string   e.g. "blue"
---@param shade  integer  e.g. 500
---@return nUI.Color?
function Colors:Get(family, shade)
    local fam = self.palette[family]
    if not fam then return nil end
    return fam[shade]
end

--- Return a semantic color by name, or nil if the key is unknown.
---@param key string  e.g. "primary", "danger", "surface"
---@return nUI.Color?
function Colors:Semantic(key)
    return self.semantic[key]
end

--- Unpack a color into (r, g, b, a) for direct WoW API calls.
---@param color nUI.Color
---@return number, number, number, number
function Colors:Unpack(color)
    return color.r, color.g, color.b, color.a
end

--- Return a new color with alpha replaced.  Does NOT mutate the source.
---@param color nUI.Color
---@param a     number    0–1
---@return nUI.Color
function Colors:WithAlpha(color, a)
    return { r = color.r, g = color.g, b = color.b, a = a }
end

--- Return a WoW chat/UI color-escape string "|cffrrggbb".
---@param color nUI.Color
---@return string
function Colors:Escape(color)
    local r = _floor(color.r * 255 + 0.5)
    local g = _floor(color.g * 255 + 0.5)
    local b = _floor(color.b * 255 + 0.5)
    return _format("|cff%02x%02x%02x", r, g, b)
end
