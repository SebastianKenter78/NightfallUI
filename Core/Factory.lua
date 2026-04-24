-- =============================================================================
--  nUI  ·  Core\Factory.lua
--  Tier 0 – factory registry and base factory class.
--
--  What is a factory here?
--  ────────────────────────
--  A factory knows how to build a specific *kind* of thing (e.g. a unit-frame
--  layout, an aura icon variant, a nameplate style).  Factories are registered
--  by name so that module code can request products without knowing the
--  concrete builder:
--
--    local frame = nUI.Factories:Build("UnitFrame", "player", config)
--
--  This lets themes or plugins swap out the concrete builder for a given type
--  without touching the module that consumes it.
--
--  Pattern
--  ────────
--    1. Define a factory class extending nUI.Factory.
--    2. Override :Build(...) with product-specific logic.
--    3. Register with nUI.Factories:Register("TypeName", MyFactory:New()).
--    4. Consumers call nUI.Factories:Build("TypeName", ...).
-- =============================================================================

local nUI = _G["nUI"]

local pairs = pairs

-- Tell the Lua LS that nUI carries these two fields so it doesn't raise
-- inject-field warnings when we assign them below.
---@class nUI
---@field Factory      Factory
---@field Factories    FactoryRegistry

-- =============================================================================
--  Base Factory
-- =============================================================================

---@class Factory : Class
---@field _name string   set by the registry at registration time
local Factory = nUI.Class:Extend()
nUI.Factory = Factory

---Called when the factory is first initialised.  Override in subclasses to
---set up any cached data (e.g. shared textures, font objects).
function Factory:Init()
    -- base: nothing
end

---Produce a product.  Subclasses MUST override this.
---The vararg is intentionally forwarded to concrete implementations; the
---base raises an error so missing overrides are caught early.
---@return any
function Factory:Build(...)
    -- Store args so the vararg is not "unused" from the LS perspective,
    -- then discard – concrete subclasses will use them.
    local _args = { ... }   ---@diagnostic disable-line: unused-local
    error(("Factory '%s' has no :Build() implementation"):format(
        tostring(self._name or "?")))
end

-- =============================================================================
--  Factory Registry
-- =============================================================================

---@class FactoryRegistry
local FactoryRegistry = {}
nUI.Factories = FactoryRegistry

-- Internal table: name → factory instance
local _registry = {}

---Register a factory under a unique name.
---@param name    string     identifier used in :Build() calls
---@param factory Factory    a factory instance (already :New()'d)
function FactoryRegistry:Register(name, factory)
    if _registry[name] then
        nUI.Warn("Factory '%s' is being overwritten.", name)
    end
    factory._name   = name
    _registry[name] = factory
    nUI.Debug("Factory registered: %s", name)
end

---Build a product using the named factory, forwarding all extra arguments.
---@param name string
---@return any
function FactoryRegistry:Build(name, ...)
    local factory = _registry[name]
    if not factory then
        nUI.Error("No factory registered for '%s'", name)
        return nil
    end
    return factory:Build(...)
end

---Return the factory instance for inspection or method calls.
---@param name string
---@return Factory?
function FactoryRegistry:Get(name)
    return _registry[name]
end

---Iterate over all registered factories.
---Mirrors the two-value signature of pairs(): iterator function + backing table.
---Usage:  for name, factory in nUI.Factories:Iter() do … end
---@return fun(t: table<string, Factory>, k?: string): string, Factory
---@return table<string, Factory>
function FactoryRegistry:Iter()
    return pairs(_registry)
end
