-- =============================================================================
--  nUI  ·  Core.lua
--  Tier 0 – the single source of truth for the addon namespace and the OOP
--  primitives that every other system builds on.
--
--  Design goals
--  ────────────
--  • One global: "nUI".  Everything else hangs off that table.
--  • Zero upvalues to global functions – all WoW API calls are localised at
--    the top of every file (see the pattern below) to avoid repeated global
--    look-ups and to minimise GC pressure.
--  • Class system is intentionally minimal: __index-based prototype chain,
--    explicit :New() constructor, :Extend() for sub-classing.  No magic that
--    would confuse Lua tooling.
--  • Combat safety: Core itself does nothing in-combat; it only provides
--    helpers that callers must use safely.
-- =============================================================================

-- ── Localise frequently used globals ─────────────────────────────────────────
local type        = type
local setmetatable = setmetatable
local rawget      = rawget
local rawset      = rawset
local pairs       = pairs
local ipairs      = ipairs
local tostring    = tostring
local select      = select

-- ── Namespace bootstrap ───────────────────────────────────────────────────────
-- nUI is the ONLY global written by this addon. Every subsystem is stored
-- inside it so that addon-reload (/reload) leaves the game namespace clean.

---@class nUI
local nUI = {}
nUI.__index = nUI
_G["nUI"] = nUI

-- Addon metadata (mirrors the .toc; useful for log prefixes, UI labels, etc.)
nUI.NAME    = "nUI"
nUI.VERSION = "1.0.0"
-- Interface version decoded as major*10000 + minor*100 + patch
nUI.PATCH   = 120000

-- Sub-system registries – filled by the files that follow in load order.
nUI.modules  = {}   -- Module instances, keyed by module name
nUI.widgets  = {}   -- Widget class definitions
nUI.themes   = {}   -- Theme definitions
nUI.pools    = {}   -- Frame pool registry
nUI.factories = {}  -- Factory registry

-- =============================================================================
--  Class system
--  ─────────────
--  Usage pattern:
--
--    local MyClass = nUI.Class:Extend()
--
--    function MyClass:Init(arg)   -- constructor body
--        self.value = arg
--    end
--
--    function MyClass:DoThing()
--        ...
--    end
--
--    local obj = MyClass:New(42)
-- =============================================================================

---@class Class
---@field Init? fun(self: table, ...)  -- optional constructor; defined by subclasses, called by :New()
local Class = {}
Class.__index = Class

-- Create a new instance of this class.
-- Calls :Init(...) on the fresh object if the method is defined.
function Class:New(...)
    local obj = setmetatable({}, self)
    obj.__index = obj
    if obj.Init then
        obj:Init(...)
    end
    return obj
end

-- Create a child class that inherits from the current class.
-- The child's __index falls back to the parent, giving full prototype-chain
-- lookup without copying method tables.
function Class:Extend()
    local cls = {}
    cls.__index = cls
    -- super lets child code call parent methods explicitly:
    --   self.super.MethodName(self, ...)
    cls.super = self
    setmetatable(cls, { __index = self })
    return cls
end

-- Expose the base Class on the namespace.
nUI.Class = Class

-- =============================================================================
--  Debug / logging helpers
--  ─────────────────────────
--  nUI.Log(level, fmt, ...) writes to the default chat frame.
--  Levels: "INFO", "WARN", "ERROR", "DEBUG"
--  DEBUG output is suppressed unless nUI.debug is true.
-- =============================================================================

nUI.debug = false   -- toggled by /nui debug

local LOG_COLORS = {
    INFO  = "|cff88aaff",
    WARN  = "|cffffaa00",
    ERROR = "|cffff4444",
    DEBUG = "|cff888888",
}
local LOG_RESET = "|r"
local PREFIX    = "|cff4499ffnUI|r "

local _format = string.format

function nUI.Log(level, fmt, ...)
    if level == "DEBUG" and not nUI.debug then return end
    local color = LOG_COLORS[level] or ""
    local msg   = _format(fmt, ...)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. color .. "[" .. level .. "] " .. msg .. LOG_RESET)
end

-- Convenience wrappers
function nUI.Info(fmt, ...)  nUI.Log("INFO",  fmt, ...) end
function nUI.Warn(fmt, ...)  nUI.Log("WARN",  fmt, ...) end
function nUI.Error(fmt, ...) nUI.Log("ERROR", fmt, ...) end
function nUI.Debug(fmt, ...) nUI.Log("DEBUG", fmt, ...) end

-- =============================================================================
--  Combat-safety guard
--  ────────────────────
--  Many WoW operations are forbidden while the player is in lockdown
--  (InCombatLockdown()). Wrap risky calls with this guard so that failures are
--  surfaced clearly rather than silently dropped.
--
--  Usage:
--    nUI.AssertOutOfCombat("resizing the player frame")
--
--  Callers that can queue work for post-combat should use nUI.EventBus to
--  listen for "PLAYER_REGEN_ENABLED" instead.
-- =============================================================================

function nUI.AssertOutOfCombat(context)
    if InCombatLockdown() then
        nUI.Error("Attempted to perform a restricted operation in combat: %s", context or "?")
        return false
    end
    return true
end

-- =============================================================================
--  Mixin helper
--  ─────────────
--  Copy methods from one or more source tables into a target without
--  overwriting existing keys.  Used to bolt mixins onto class definitions.
--
--  nUI.Mixin(MyClass, HealthMixin, AuraMixin)
-- =============================================================================

function nUI.Mixin(target, ...)
    for i = 1, select("#", ...) do
        local src = select(i, ...)
        if type(src) == "table" then
            for k, v in pairs(src) do
                if rawget(target, k) == nil then
                    rawset(target, k, v)
                end
            end
        end
    end
    return target
end

-- =============================================================================
--  Addon loaded / init gate
--  ──────────────────────────
--  We cannot rely on top-level code running at the right time for systems that
--  need SavedVariables (they are not populated until ADDON_LOADED fires).
--  Core provides a thin bootstrap frame whose ADDON_LOADED handler cascades
--  through the ordered init sequence.
--
--  Other subsystems append to nUI._initQueue to participate.
-- =============================================================================

nUI._initQueue   = {}   -- { name, fn } pairs, executed on ADDON_LOADED
nUI._readyQueue  = {}   -- fn pairs, executed after all inits complete
nUI._initialized = false

-- Register a callback to run during the ADDON_LOADED phase.
-- `name`  is a human-readable label used in error messages.
-- `fn`    receives no arguments; it should use upvalues / nUI fields.
function nUI.OnInit(name, fn)
    nUI._initQueue[#nUI._initQueue + 1] = { name = name, fn = fn }
end

-- Register a callback to run after every OnInit has completed.
function nUI.OnReady(fn)
    nUI._readyQueue[#nUI._readyQueue + 1] = fn
end

-- Internal: the bootstrap frame that drives the init sequence.
local _bootstrap = CreateFrame("Frame")

_bootstrap:RegisterEvent("ADDON_LOADED")
_bootstrap:RegisterEvent("PLAYER_LOGIN")

_bootstrap:SetScript("OnEvent", function(self, event, addonName)
    if event == "ADDON_LOADED" and addonName == nUI.NAME then
        -- Run all registered init callbacks in order.
        for _, entry in ipairs(nUI._initQueue) do
            local ok, err = pcall(entry.fn)
            if not ok then
                nUI.Error("Init error in '%s': %s", entry.name, tostring(err))
            end
        end
        self:UnregisterEvent("ADDON_LOADED")

    elseif event == "PLAYER_LOGIN" then
        -- All addons loaded; fire the ready queue once.
        nUI._initialized = true
        for _, fn in ipairs(nUI._readyQueue) do
            local ok, err = pcall(fn)
            if not ok then
                nUI.Error("Ready error: %s", tostring(err))
            end
        end
        self:UnregisterEvent("PLAYER_LOGIN")
    end
end)
