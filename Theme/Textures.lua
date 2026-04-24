-- =============================================================================
--  nUI  ·  Theme\Textures.lua
--  Tier 2 – Media (texture path) registry.
--
--  Maps logical media names to WoW texture paths.  Only paths that ship with
--  the base client are registered here.  Addons like LibSharedMedia can add
--  entries at runtime via Media:Register().
-- =============================================================================

local nUI = _G["nUI"]

---@class nUI
---@field Media nUI.Media

-- ── Registry singleton ────────────────────────────────────────────────────────

---@class nUI.Media
---@field _registry table<string, string>
local Media = {}
nUI.Media = Media

Media._registry = {}

-- =============================================================================
--  Public API
-- =============================================================================

--- Register a named media path.
---@param name string  logical key
---@param path string  WoW texture path or atlas name
function Media:Register(name, path)
    self._registry[name] = path
end

--- Return the path for a registered name, or nil.
---@param name string
---@return string?
function Media:Get(name)
    return self._registry[name]
end

--- Set the texture on a Texture region using a registered name.
---@param region Texture
---@param name   string
function Media:SetTexture(region, name)
    local path = self._registry[name]
    if not path then
        nUI.Warn("Media:SetTexture – unknown media '%s'", name)
        return
    end
    region:SetTexture(path)
end

--- Set the status-bar texture on a StatusBar using a registered name.
---@param bar  StatusBar
---@param name string
function Media:SetStatusBar(bar, name)
    local path = self._registry[name]
    if not path then
        nUI.Warn("Media:SetStatusBar – unknown media '%s'", name)
        return
    end
    bar:SetStatusBarTexture(path)
end

-- =============================================================================
--  Built-in registrations
-- =============================================================================

-- ── Status bars ───────────────────────────────────────────────────────────────
-- "solid" uses a plain white square colored via SetVertexColor / SetStatusBarColor.
Media:Register("statusbar.solid",   "Interface\\Buttons\\WHITE8x8")
Media:Register("statusbar.default", "Interface\\TargetingFrame\\UI-StatusBar")
Media:Register("statusbar.skills",  "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")

-- ── Backgrounds ───────────────────────────────────────────────────────────────
Media:Register("background.solid",   "Interface\\Buttons\\WHITE8x8")
Media:Register("background.chat",    "Interface\\ChatFrame\\ChatFrameBackground")
Media:Register("background.tooltip", "Interface\\Tooltips\\UI-Tooltip-Background")
Media:Register("background.dialog",  "Interface\\DialogFrame\\UI-DialogBox-Background")

-- ── Borders ───────────────────────────────────────────────────────────────────
Media:Register("border.tooltip", "Interface\\Tooltips\\UI-Tooltip-Border")
Media:Register("border.dialog",  "Interface\\DialogFrame\\UI-DialogBox-Border")
Media:Register("border.thin",    "Interface\\Buttons\\WHITE8x8")

-- ── Highlight / overlay ───────────────────────────────────────────────────────
Media:Register("highlight.button",  "Interface\\Buttons\\ButtonHilight-Square")
Media:Register("highlight.listrow", "Interface\\FriendsFrame\\UI-FriendsFrame-HighLight")

-- ── Arrows ────────────────────────────────────────────────────────────────────
Media:Register("arrow.up",    "Interface\\Buttons\\Arrow-Up-Up")
Media:Register("arrow.down",  "Interface\\Buttons\\Arrow-Down-Up")
Media:Register("arrow.left",  "Interface\\Buttons\\Arrow-Left-Up")
Media:Register("arrow.right", "Interface\\Buttons\\Arrow-Right-Up")

-- ── Fallback ──────────────────────────────────────────────────────────────────
Media:Register("icon.blank",  "Interface\\Icons\\INV_Misc_QuestionMark")
