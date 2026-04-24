-- =============================================================================
--  nUI  ·  Core\Pool.lua
--  Tier 0 – generic object / frame pool.
--
--  Why pooling?
--  ─────────────
--  Creating and destroying WoW frames is expensive: every CreateFrame call
--  allocates C-side memory that is never truly freed until the session ends.
--  Repeatedly creating and hiding frames (e.g. nameplates, aura icons, buff
--  bars) causes the frame heap to grow monotonically.  A pool recycles frames
--  by hiding them when "released" and returning them when "acquired" so the
--  peak frame count stays bounded.
--
--  Two pool flavours
--  ──────────────────
--  nUI.Pool        – Generic pool for any Lua object.  The caller supplies
--                    a constructor function and an optional reset function.
--
--  nUI.FramePool   – Specialisation for WoW frames.  Hides released frames,
--                    shows acquired ones, and resets their state.
--
--  Usage (FramePool)
--  ──────────────────
--    local pool = nUI.FramePool:New("Button", "BackdropTemplate", parent, resetFn)
--    local frame = pool:Acquire()   -- get a frame (shown automatically)
--    pool:Release(frame)            -- return it (hidden automatically)
--    pool:ReleaseAll()              -- return every active frame at once
-- =============================================================================

local nUI = _G["nUI"]

local CreateFrame = CreateFrame
local pairs       = pairs

-- Tell the Lua LS that nUI carries these fields so assignments below do not
-- raise inject-field warnings.
---@class nUI
---@field Pool             Pool
---@field FramePool        FramePool
---@field RegisterFramePool fun(key:string, frameType:string, template:string|nil, parent:Frame|nil, resetFn:function|nil):FramePool

-- =============================================================================
--  Generic Pool
-- =============================================================================

-- The --[[@as Pool]] cast is required because Class:Extend() is typed as
-- returning `Class`; the LS cannot infer the concrete subtype from the OOP
-- pattern alone.
---@class Pool : Class
local Pool = nUI.Class:Extend() --[[@as Pool]]
nUI.Pool = Pool

---@param ctorFn  function()→any   creates a new object
---@param resetFn function(obj)    called when an object is released (optional)
function Pool:Init(ctorFn, resetFn)
    self._ctor    = ctorFn
    self._reset   = resetFn
    self._free    = {}   -- stack of available objects
    self._active  = {}   -- set of currently acquired objects (obj → true)
    self._size    = 0    -- total objects ever created
end

---Acquire an object from the pool, creating one if none are free.
---@return any
function Pool:Acquire()
    local obj = self._free[#self._free]
    if obj then
        self._free[#self._free] = nil
    else
        obj = self._ctor()
        self._size = self._size + 1
    end
    self._active[obj] = true
    return obj
end

---Return an object to the pool.
---@param obj any
function Pool:Release(obj)
    if not self._active[obj] then return end
    self._active[obj] = nil
    if self._reset then self._reset(obj) end
    self._free[#self._free + 1] = obj
end

---Return all currently active objects at once.
function Pool:ReleaseAll()
    -- collect first to avoid mutating while iterating
    local toRelease = {}
    for obj in pairs(self._active) do
        toRelease[#toRelease + 1] = obj
    end
    for _, obj in pairs(toRelease) do
        self:Release(obj)
    end
end

---Current number of active (acquired) objects.
---@return integer
function Pool:ActiveCount()
    local n = 0
    for _ in pairs(self._active) do n = n + 1 end
    return n
end

---Total pool capacity (active + free).
---@return integer
function Pool:TotalSize()
    return self._size
end

-- =============================================================================
--  Frame Pool
-- =============================================================================

---@class FramePool : Pool
local FramePool = Pool:Extend() --[[@as FramePool]]
nUI.FramePool = FramePool

-- Internal frame counter – ensures unique frame names.
local _frameIndex = 0

---@param frameType   string  e.g. "Frame", "Button", "StatusBar"
---@param template    string  template name or nil
---@param parent      Frame   parent frame or nil (defaults to UIParent)
---@param resetFn     function(frame) additional reset logic or nil
---@param named       boolean if true, frames get unique names (required by some
---                           templates that use GetName() internally)
function FramePool:Init(frameType, template, parent, resetFn, named)
    self._frameType = frameType or "Frame"
    self._template  = template
    self._parent    = parent or UIParent
    self._named     = named
    self._userReset = resetFn

    -- Provide the base Pool with our ctor and reset wrappers.
    Pool.Init(self,
        function()
            _frameIndex = _frameIndex + 1
            local name  = named and ("nUIPool" .. _frameIndex) or nil
            local frame = CreateFrame(self._frameType, name, self._parent, self._template)
            frame:Hide()
            return frame
        end,
        function(frame)
            -- Built-in reset: hide and detach scripts that callers may have set.
            frame:Hide()
            frame:ClearAllPoints()
            -- If the caller supplied extra teardown, run it.
            if self._userReset then self._userReset(frame) end
        end
    )
end

---Acquire a frame, show it, and return it.
---@return Frame
function FramePool:Acquire()
    local frame = Pool.Acquire(self)
    frame:Show()
    return frame
end

-- Release is inherited from Pool (hides the frame via the reset wrapper).

-- =============================================================================
--  Pool registry helpers
-- =============================================================================

---Create and register a named FramePool on nUI.pools.
---@param key       string  registry key (e.g. "Nameplates")
---@param frameType string
---@param template  string|nil
---@param parent    Frame|nil
---@param resetFn   function|nil
---@return FramePool
function nUI.RegisterFramePool(key, frameType, template, parent, resetFn)
    -- Cast required: inherited Class:New() is typed as `Class` by the LS.
    local pool = FramePool:New(frameType, template, parent, resetFn) --[[@as FramePool]]
    nUI.pools[key] = pool
    return pool
end
