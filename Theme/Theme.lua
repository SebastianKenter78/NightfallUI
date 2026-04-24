-- =============================================================================
--  nUI  ·  Theme\Theme.lua
--  Tier 2 – Theme manager.
--
--  A theme definition may override any subset of the semantic color slots,
--  font bindings, and media bindings defined in Colors/Fonts/Textures.  All
--  lookups fall through to the global registries when no override is present,
--  so a minimal theme only needs to supply what it actually changes.
--
--  Consumers should always call nUI.Theme:Color / :Font / :Media rather than
--  reading Colors.semantic directly; this ensures theme switches are respected.
--
--  Internal event: "nUI_THEME_CHANGED" (payload: themeName string)
-- =============================================================================

local type = type

local nUI = _G["nUI"]

---@class nUI
---@field Theme nUI.Theme

-- ── Types ─────────────────────────────────────────────────────────────────────

---@class nUI.ThemeDef
---@field name    string
---@field colors? table<string, nUI.Color>    semantic slot overrides
---@field fonts?  table<string, nUI.FontDef>  semantic slot overrides (direct FontDef)
---@field media?  table<string, string>        logical name → registered media name

-- ── Manager singleton ─────────────────────────────────────────────────────────

---@class nUI.Theme
---@field _registry table<string, nUI.ThemeDef>
---@field _active   string
local Theme = {}
nUI.Theme = Theme

Theme._registry = {}
Theme._active   = "default"

-- =============================================================================
--  Public API
-- =============================================================================

--- Register a theme.  def.name must be a non-empty string.
---@param def nUI.ThemeDef
function Theme:Register(def)
    if type(def.name) ~= "string" or def.name == "" then
        nUI.Error("Theme:Register – def.name must be a non-empty string")
        return
    end
    self._registry[def.name] = def
end

--- Switch the active theme and fire nUI_THEME_CHANGED.
--- Logs a warning and does nothing if the name is not registered.
---@param name string
function Theme:SetActive(name)
    if not self._registry[name] then
        nUI.Warn("Theme:SetActive – unknown theme '%s'", name)
        return
    end
    self._active = name
    nUI.Events:Fire("nUI_THEME_CHANGED", name)
end

--- Return the name of the currently active theme.
---@return string
function Theme:GetActive()
    return self._active
end

--- Return a semantic color from the active theme, falling back to Colors.semantic.
---@param key string  e.g. "primary", "danger", "surface"
---@return nUI.Color?
function Theme:Color(key)
    local def = self._registry[self._active]
    if def and def.colors then
        local override = def.colors[key]
        if override then return override end
    end
    return nUI.Colors:Semantic(key)
end

--- Return a font definition for a semantic key, respecting active theme overrides.
--- Falls back to Fonts.semantic, then Fonts._registry.
---@param key string  e.g. "title", "body", "caption_i"
---@return nUI.FontDef?
function Theme:Font(key)
    local def = self._registry[self._active]
    if def and def.fonts and def.fonts[key] then
        return def.fonts[key]
    end
    return nUI.Fonts:GetSemantic(key) or nUI.Fonts:Get(key)
end

--- Return a media path by logical name, respecting active theme overrides.
---@param name string
---@return string?
function Theme:Media(name)
    local def = self._registry[self._active]
    if def and def.media and def.media[name] then
        return nUI.Media:Get(def.media[name])
    end
    return nUI.Media:Get(name)
end

-- =============================================================================
--  Built-in themes
-- =============================================================================

-- The default theme supplies no overrides — it relies entirely on the defaults
-- baked into Colors.semantic, Fonts._registry, and Media._registry.
Theme:Register({ name = "default" })
