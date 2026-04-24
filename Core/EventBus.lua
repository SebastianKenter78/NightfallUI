-- =============================================================================
--  nUI  ·  Core\EventBus.lua
--  Tier 0 – lightweight pub/sub event bus.
--
--  Two distinct event domains:
--
--  1. WoW game events  (UNIT_HEALTH, COMBAT_LOG_EVENT_UNFILTERED, …)
--     Routed through a single hidden frame. Subscribers register per-event;
--     the frame only calls RegisterEvent when the first subscriber arrives,
--     and UnregisterEvent when the last one leaves.  This keeps the C-side
--     dispatch table as small as possible.
--
--  2. Internal addon events  (strings beginning with "nUI_", e.g.
--     "nUI_CONFIG_CHANGED", "nUI_MODULE_ENABLED")
--     Pure-Lua dispatch – no WoW frame involved, zero overhead.
--
--  API surface
--  ───────────
--    nUI.Events:On(event, callback [, owner])   → handle
--    nUI.Events:Off(handle)
--    nUI.Events:Once(event, callback [, owner]) → handle
--    nUI.Events:Fire(event, ...)               -- internal events only
--
--  `owner` is an optional object reference used for bulk-unsubscribe:
--    nUI.Events:OffAll(owner)
--
--  Handles are small integer IDs; they are safe to store and pass around.
-- =============================================================================

local nUI = _G["nUI"]

-- Declare the field on the nUI class so the LS does not raise inject-field.
---@class nUI
---@field Events EventBus

-- Localise WoW API references used at call-time (avoids per-call global look-up)
local CreateFrame   = CreateFrame
local pairs         = pairs
local ipairs        = ipairs
local type          = type
local select        = select

-- =============================================================================
--  Storage
-- =============================================================================

-- _wowSubs[event][handle] = { cb, owner, once }
local _wowSubs  = {}
-- Count of subscribers per WoW event (drives Register/Unregister)
local _wowCount = {}

-- _intSubs[event][handle] = { cb, owner, once }
local _intSubs  = {}

local _nextHandle = 1
-- handle → { domain, event } for O(1) unsubscription
local _handleMeta = {}

-- =============================================================================
--  Dispatcher frame (WoW events only)
-- =============================================================================

local _frame = CreateFrame("Frame")
_frame:SetScript("OnEvent", function(_, event, ...)
    local subs = _wowSubs[event]
    if not subs then return end
    -- Iterate over a snapshot so that callbacks can safely call :Off()
    local snap = {}
    for h, sub in pairs(subs) do snap[h] = sub end
    for h, sub in pairs(snap) do
        local ok, err = pcall(sub.cb, event, ...)
        if not ok then
            nUI.Error("EventBus WoW handler error [%s]: %s", event, tostring(err))
        end
        if sub.once then
            nUI.Events:Off(h)
        end
    end
end)

-- =============================================================================
--  EventBus object
-- =============================================================================

---@class EventBus
local EventBus = {}
nUI.Events = EventBus

-- ── Internal helper: is this a WoW game event or an internal nUI event? ───────
-- Internal events start with "nUI_" by convention. Everything else is treated
-- as a WoW game event and routed through the dispatcher frame.
local function _isInternal(event)
    return event:sub(1, 4) == "nUI_"
end

-- ── Subscribe ─────────────────────────────────────────────────────────────────

---Subscribe to an event.
---@param event   string   WoW event name or internal "nUI_*" name
---@param cb      function callback(event, ...)
---@param owner   any      optional; used with :OffAll(owner)
---@param once    boolean  internal – set by :Once()
---@return integer handle
function EventBus:On(event, cb, owner, once)
    local handle = _nextHandle
    _nextHandle  = _nextHandle + 1

    if _isInternal(event) then
        if not _intSubs[event] then _intSubs[event] = {} end
        _intSubs[event][handle] = { cb = cb, owner = owner, once = once }
        _handleMeta[handle]     = { domain = "int", event = event }
    else
        if not _wowSubs[event] then
            _wowSubs[event]  = {}
            _wowCount[event] = 0
        end
        _wowSubs[event][handle] = { cb = cb, owner = owner, once = once }
        _wowCount[event]        = _wowCount[event] + 1
        -- Only register the frame once per unique WoW event.
        if _wowCount[event] == 1 then
            _frame:RegisterEvent(event)
        end
        _handleMeta[handle] = { domain = "wow", event = event }
    end

    return handle
end

---Subscribe to an event exactly once; auto-unsubscribes after the first fire.
---@param event string
---@param cb    function
---@param owner any
---@return integer handle
function EventBus:Once(event, cb, owner)
    return self:On(event, cb, owner, true)
end

-- ── Unsubscribe ───────────────────────────────────────────────────────────────

---Unsubscribe using the handle returned by :On() / :Once().
---@param handle integer
function EventBus:Off(handle)
    local meta = _handleMeta[handle]
    if not meta then return end
    _handleMeta[handle] = nil

    if meta.domain == "wow" then
        local event = meta.event
        if _wowSubs[event] then
            _wowSubs[event][handle] = nil
            _wowCount[event]        = (_wowCount[event] or 1) - 1
            -- Unregister the frame when no subscribers remain.
            if _wowCount[event] <= 0 then
                _frame:UnregisterEvent(event)
                _wowSubs[event]  = nil
                _wowCount[event] = nil
            end
        end
    else
        local event = meta.event
        if _intSubs[event] then
            _intSubs[event][handle] = nil
        end
    end
end

---Unsubscribe every callback that was registered with this owner.
---@param owner any
function EventBus:OffAll(owner)
    -- Scan all subscriptions. O(n) but only called during module teardown.
    for handle, meta in pairs(_handleMeta) do
        local subs = meta.domain == "wow" and _wowSubs[meta.event]
                                           or  _intSubs[meta.event]
        if subs and subs[handle] and subs[handle].owner == owner then
            self:Off(handle)
        end
    end
end

-- ── Fire (internal events only) ───────────────────────────────────────────────

---Fire an internal "nUI_*" event.  Forbidden for WoW game events (use
---SendSystemMessage or the appropriate C_ API instead).
---@param event string   must start with "nUI_"
function EventBus:Fire(event, ...)
    if not _isInternal(event) then
        nUI.Error("EventBus:Fire called on WoW event '%s'. Use nUI_ prefix for internal events.", event)
        return
    end
    local subs = _intSubs[event]
    if not subs then return end
    local snap = {}
    for h, sub in pairs(subs) do snap[h] = sub end
    for h, sub in pairs(snap) do
        local ok, err = pcall(sub.cb, event, ...)
        if not ok then
            nUI.Error("EventBus internal handler error [%s]: %s", event, tostring(err))
        end
        if sub.once then
            self:Off(h)
        end
    end
end
