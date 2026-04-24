-- =============================================================================
--  nUI  ·  Theme\Fonts.lua
--  Tier 2 – Font registry and semantic font table.
--
--  The UI is rendered entirely in Nunito (bundled in Media\Fonts\).  Weight
--  and size vary per semantic role; the italic variant of every slot is the
--  same key with an "_i" suffix.
--
--  _registry   – all available fonts (Nunito weights + known WoW client fonts)
--                exposed for user selection in the ConfigUI font picker
--  semantic    – the slots the UI actually uses; always Nunito unless a theme
--                overrides the entry via nUI.ThemeDef.fonts
--
--  API
--  :Register(name, path, size, flags?)        add to registry
--  :Get(name)                                 fetch registry entry
--  :GetSemantic(key)                          fetch semantic entry
--  :Apply(fontString, name, size?, flags?)    apply registry entry
--  :ApplySemantic(fontString, key, size?, flags?)
-- =============================================================================

local type = type

local nUI = _G["nUI"]

---@class nUI
---@field Fonts nUI.Fonts

-- ── Types ─────────────────────────────────────────────────────────────────────

---@class nUI.FontDef
---@field path  string  absolute font file path
---@field size  number  default point size
---@field flags string  "" | "OUTLINE" | "THICKOUTLINE" | "MONOCHROME"

-- ── Singleton ─────────────────────────────────────────────────────────────────

---@class nUI.Fonts
---@field _registry table<string, nUI.FontDef>
---@field semantic  table<string, nUI.FontDef>
local Fonts = {}
nUI.Fonts = Fonts

Fonts._registry = {}
Fonts.semantic  = {}

-- =============================================================================
--  Public API
-- =============================================================================

--- Add an entry to the font registry.
---@param name   string
---@param path   string
---@param size   number
---@param flags? string  defaults to ""
function Fonts:Register(name, path, size, flags)
    self._registry[name] = { path = path, size = size, flags = flags or "" }
end

--- Return a registry font definition, or nil.
---@param name string
---@return nUI.FontDef?
function Fonts:Get(name)
    return self._registry[name]
end

--- Return a semantic font definition, or nil.
---@param key string  e.g. "title", "body", "caption_i"
---@return nUI.FontDef?
function Fonts:GetSemantic(key)
    return self.semantic[key]
end

--- Apply a registry font to a FontString.
---@param fontString     FontString
---@param name           string
---@param sizeOverride?  number
---@param flagsOverride? string
function Fonts:Apply(fontString, name, sizeOverride, flagsOverride)
    local def = self._registry[name]
    if not def then
        nUI.Warn("Fonts:Apply – unknown font '%s'", name)
        return
    end
    fontString:SetFont(def.path, sizeOverride or def.size, flagsOverride or def.flags)
end

--- Apply a semantic font to a FontString.
---@param fontString     FontString
---@param key            string
---@param sizeOverride?  number
---@param flagsOverride? string
function Fonts:ApplySemantic(fontString, key, sizeOverride, flagsOverride)
    local def = self.semantic[key]
    if not def then
        nUI.Warn("Fonts:ApplySemantic – unknown semantic '%s'", key)
        return
    end
    fontString:SetFont(def.path, sizeOverride or def.size, flagsOverride or def.flags)
end

-- =============================================================================
--  Nunito — the addon's primary typeface
--  All 8 weights + italic variants, bundled in Interface\AddOns\nUI\Media\Fonts\
--  Registered at a neutral size 12 / no flags; semantic slots specify real sizes.
-- =============================================================================

local N = "Interface\\AddOns\\nUI\\Media\\Fonts\\Nunito-"

Fonts:Register("nunito.extralight",    N .. "ExtraLight.ttf",       12, "")
Fonts:Register("nunito.extralight_i",  N .. "ExtraLightItalic.ttf", 12, "")
Fonts:Register("nunito.light",         N .. "Light.ttf",            12, "")
Fonts:Register("nunito.light_i",       N .. "LightItalic.ttf",      12, "")
Fonts:Register("nunito.regular",       N .. "Regular.ttf",          12, "")
Fonts:Register("nunito.regular_i",     N .. "Italic.ttf",           12, "")
Fonts:Register("nunito.medium",        N .. "Medium.ttf",           12, "")
Fonts:Register("nunito.medium_i",      N .. "MediumItalic.ttf",     12, "")
Fonts:Register("nunito.semibold",      N .. "SemiBold.ttf",         12, "")
Fonts:Register("nunito.semibold_i",    N .. "SemiBoldItalic.ttf",   12, "")
Fonts:Register("nunito.bold",          N .. "Bold.ttf",             12, "")
Fonts:Register("nunito.bold_i",        N .. "BoldItalic.ttf",       12, "")
Fonts:Register("nunito.extrabold",     N .. "ExtraBold.ttf",        12, "")
Fonts:Register("nunito.extrabold_i",   N .. "ExtraBoldItalic.ttf",  12, "")
Fonts:Register("nunito.black",         N .. "Black.ttf",            12, "")
Fonts:Register("nunito.black_i",       N .. "BlackItalic.ttf",      12, "")

-- =============================================================================
--  Known WoW client fonts
--  Registered so the ConfigUI font picker can list them as user alternatives.
--  The UI itself never references these for its own rendering.
-- =============================================================================

Fonts:Register("client.frizquadrata",   "Fonts\\FRIZQT__.TTF",       12, "")
Fonts:Register("client.arialnarrow",    "Fonts\\ARIALN.TTF",         12, "")
Fonts:Register("client.morpheus",       "Fonts\\MORPHEUS.TTF",       12, "")
Fonts:Register("client.skurri",         "Fonts\\SKURRI.TTF",         12, "")
Fonts:Register("client.blizzardglobal", "Fonts\\BLIZZARDGLOBAL.TTF", 12, "")

-- =============================================================================
--  Semantic font table
--
--  All slots use Nunito.  Every slot has a paired "_i" italic variant.
--  Themes may replace individual entries in this table to swap one role at a
--  time without rebuilding the entire table.
--
--  Role          Weight      Size   Notes
--  ──────────────────────────────────────────────────────────────────────────
--  title         Bold        18     Frame / window titles
--  subtitle      SemiBold    15     Section headings
--  header        SemiBold    13     Sub-section headings
--  body          Regular     12     General content text (default for all roles
--                                   not listed here unless stated otherwise)
--  label         Regular     12     Input labels, stat names, column headers
--  caption       Regular     10     Timestamps, secondary / helper text
--  tooltip       Regular     11     Tooltip body lines
--  tooltipHeader SemiBold    12     Tooltip first line (item / unit name)
--  combat        ExtraBold   18     OUTLINE  Floating combat text
--  damage        ExtraBold   24     OUTLINE  Large damage / heal crits
-- =============================================================================

Fonts.semantic = {
    -- Frame / window titles
    title        = { path = N .. "Bold.ttf",              size = 18, flags = "" },
    title_i      = { path = N .. "BoldItalic.ttf",        size = 18, flags = "" },

    -- Section headings
    subtitle     = { path = N .. "SemiBold.ttf",          size = 15, flags = "" },
    subtitle_i   = { path = N .. "SemiBoldItalic.ttf",    size = 15, flags = "" },

    -- Sub-section headings
    header       = { path = N .. "SemiBold.ttf",          size = 13, flags = "" },
    header_i     = { path = N .. "SemiBoldItalic.ttf",    size = 13, flags = "" },

    -- General content text
    body         = { path = N .. "Regular.ttf",           size = 12, flags = "" },
    body_i       = { path = N .. "Italic.ttf",            size = 12, flags = "" },

    -- UI labels, stat names, column headers
    label        = { path = N .. "Regular.ttf",           size = 12, flags = "" },
    label_i      = { path = N .. "Italic.ttf",            size = 12, flags = "" },

    -- Small helper / secondary text
    caption      = { path = N .. "Regular.ttf",           size = 10, flags = "" },
    caption_i    = { path = N .. "Italic.ttf",            size = 10, flags = "" },

    -- Tooltip body
    tooltip      = { path = N .. "Regular.ttf",           size = 11, flags = "" },
    tooltip_i    = { path = N .. "Italic.ttf",            size = 11, flags = "" },

    -- Tooltip first line
    tooltipHeader   = { path = N .. "SemiBold.ttf",       size = 12, flags = "" },
    tooltipHeader_i = { path = N .. "SemiBoldItalic.ttf", size = 12, flags = "" },

    -- Floating combat text
    combat       = { path = N .. "ExtraBold.ttf",         size = 18, flags = "OUTLINE" },
    combat_i     = { path = N .. "ExtraBoldItalic.ttf",   size = 18, flags = "OUTLINE" },

    -- Large damage / heal crits
    damage       = { path = N .. "ExtraBold.ttf",         size = 24, flags = "OUTLINE" },
    damage_i     = { path = N .. "ExtraBoldItalic.ttf",   size = 24, flags = "OUTLINE" },
}
