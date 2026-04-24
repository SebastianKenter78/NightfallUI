# nUI — Development Rules & Constraints

Complete UI overhaul addon for World of Warcraft — Midnight (12.0.0+).  
Author: Sebastian Kenter.

---

## Environment

| Key | Value |
|-----|-------|
| WoW patch | 12.0.0+ (Midnight) — `## Interface: 120000` in the TOC |
| Lua version | **5.1 only** — no `table.unpack`, no goto, no `//` floor-division |
| Lua LS | lua-language-server (VS Code extension) — all code must be warning-free |

---

## File & Folder Structure

### Manifest hierarchy — never touch the TOC for individual files

```
nUI.toc                     ← lists only top-level folder XML manifests
Core\Core.xml               ← lists Core\*.lua, no sub-folders
Config\Config.xml
Theme\Theme.xml
Widgets\Widgets.xml
Modules\Modules.xml         ← lists Modules\Module.lua then <Include>s sub-manifests
  Modules\<Name>\<Name>.xml ← one per concrete module
ConfigUI\ConfigUI.xml       ← lists ConfigUI\*.lua then <Include>s Pages\Pages.xml
  ConfigUI\Pages\Pages.xml
```

**Rule:** To add a Lua file, edit the XML manifest nearest to it.  
**Rule:** To add a new module, create the folder + `.lua` + one-file `.xml`, then add one `<Include>` to `Modules\Modules.xml`.  
**Rule:** Never list individual `.lua` paths in `nUI.toc`.

### XML manifest template

```xml
<Ui xmlns="http://www.blizzard.com/wow/ui/"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xsi:schemaLocation="http://www.blizzard.com/wow/ui/ ..\FrameXML\UI.xsd">
    <Script file="MyFile.lua"/>
    <Include file="SubFolder\SubFolder.xml"/>
</Ui>
```

The `xsi:schemaLocation` path is relative to the XML file's own location.
Sub-folder manifests use `..\..\` etc. to reach `FrameXML\UI.xsd`.

---

## Architecture Tiers (load order)

| Tier | Folder | Purpose |
|------|--------|---------|
| 0 | `Core\` | Namespace bootstrap, OOP primitives, EventBus, Pool, Factory, Util |
| 1 | `Config\` | SavedVariables persistence, defaults, migration |
| 2 | `Theme\` | Colors, Fonts, Textures, Theme manager |
| 3 | `Widgets\` | Reusable frame building-blocks |
| 4 | `Modules\` | Gameplay UI modules |
| 5 | `ConfigUI\` | Settings panel (depends on all tiers above) |

Higher tiers may depend on lower tiers. Lower tiers must never reference higher tiers.

---

## Lua Code Style

### Localise globals at the top of every file

```lua
local pairs       = pairs
local ipairs      = ipairs
local type        = type
local tostring    = tostring
local setmetatable = setmetatable
local CreateFrame = CreateFrame   -- WoW API
```

Every WoW API function and every Lua standard library function used in a file
must be localised at the file's top. This avoids per-call global look-ups and
reduces GC pressure.

### Comments

- Comment the **why**, not the what. Well-named identifiers explain the what.
- No multi-line block comments for routine code.
- Section headers use the `-- ===…===` style already present in the codebase.
- Every public function gets a lua-language-server annotation block.

### No unused locals

The LS treats unused locals as hints/warnings. Remove them or consume them
with `local _ = expr` (prefix-underscore suppresses the hint).

---

## OOP Pattern

```lua
---@class MyClass : ParentClass
---@field myField string
local MyClass = ParentClass:Extend() --[[@as MyClass]]  -- cast required; Extend() returns Class

function MyClass:Init(arg)   -- constructor; called automatically by :New()
    self.myField = arg
end

function MyClass:DoThing()
    self.super.DoThing(self)  -- call parent implementation explicitly
end

local obj = MyClass:New("hello")
```

**Rule:** Every `:Extend()` call must be followed by `--[[@as ConcreteClass]]`.  
Without the cast the LS types the variable as `Class` (the base), causing
false `return-type-mismatch` errors downstream.

---

## Lua LS Annotation Rules

### inject-field — declare nUI fields in the file that assigns them

Every file that assigns a field on the `nUI` global must include an augmentation
block **in that same file** so the LS knows the field is intentional:

```lua
---@class nUI
---@field MyThing MyClass
```

Put this block immediately after `local nUI = _G["nUI"]`. One block per file,
declaring only the fields assigned in that file.

### Nullable returns — use `?` not `|nil`

```lua
---@return MyClass?      -- correct
---@return MyClass|nil   -- triggers redundant-return-value warning
```

### Returning pairs() through a wrapper

```lua
---@return fun(t: table<string, Factory>, k?: string): string, Factory
---@return table<string, Factory>
function Registry:Iter()
    return pairs(_registry)
end
```

Declare both return values (iterator function + backing table) to match the
two-value signature the LS assigns to `pairs()`.

### Optional class fields

```lua
---@class Class
---@field Init? fun(self: table, ...)   -- optional; subclasses define it
```

Use `?` suffix on the field name for anything that may or may not exist at runtime.

---

## Performance Principles

- **Pool frames.** Use `nUI.FramePool` for any frame type that is created and
  destroyed repeatedly (nameplates, aura icons, buff bars). Never create frames
  in a loop without a pool.
- **Single global.** Only `nUI` is written to `_G`. Everything else is a field
  on that table or a file-local upvalue.
- **Minimal event registration.** `nUI.Events` registers a WoW event on the
  dispatcher frame only when the first subscriber arrives, and unregisters it
  when the last one leaves. Never register a WoW event at file scope unless it
  must live for the entire session.
- **Snapshot before iterating subscribers.** The EventBus copies the subscriber
  table before dispatching so callbacks can safely call `:Off()` mid-loop.
- **No frame creation at file scope.** Frames are created inside `nUI.OnInit`
  or `nUI.OnReady` callbacks, never at the top level of a file.

---

## Combat Safety

WoW's secure execution model forbids many operations while
`InCombatLockdown()` returns true.

- Before any frame attribute change, size/position change on a protected frame,
  or action-bar manipulation, call `nUI.AssertOutOfCombat(context)`.
- For frames that need to change visibility in combat, use
  `SecureHandlerStateTemplate` with `RegisterStateDriver` rather than calling
  `:Show()`/`:Hide()` directly.
- Subscribe to `"PLAYER_REGEN_ENABLED"` via `nUI.Events:On()` to flush a
  deferred work queue for anything that was blocked by combat.
- Never call `SetScript` on a protected frame during combat.

---

## Module Pattern

```lua
-- Modules\MyModule\MyModule.lua
local nUI = _G["nUI"]

---@class MyModule : Module
local MyModule = nUI.Module:Extend() --[[@as MyModule]]

MyModule.NAME = "MyModule"

function MyModule:Init()
    -- one-time setup; no frames yet
end

function MyModule:Enable()
    -- create frames, register events
end

function MyModule:Disable()
    -- release frames, unregister events
    nUI.Events:OffAll(self)
end

nUI.Module:Register(MyModule)
```

Modules must implement `Init`, `Enable`, and `Disable`.  
`Enable`/`Disable` may be called more than once over a session (e.g. user
toggles the module off and on in the config UI).

---

## ConfigUI Page Pattern

```lua
-- ConfigUI\Pages\MyModule.lua
local nUI = _G["nUI"]

nUI.ConfigUI:RegisterPage({
    id       = "MyModule",
    label    = "My Module",
    moduleId = "MyModule",   -- links Enable/Disable toggle to the module
    Build    = function(parent)
        -- create controls using nUI.Controls helpers
    end,
})
```

Then add `<Script file="MyModule.lua"/>` to `ConfigUI\Pages\Pages.xml`.  
The TOC never changes.
