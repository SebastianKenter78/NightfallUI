# nUI

A complete UI overhaul addon for **World of Warcraft — Midnight (12.0.0+)**.

---

## Requirements

| Requirement | Value |
|-------------|-------|
| WoW patch | 12.0.0+ (Midnight) |
| Interface version | `120000` |
| Lua version | 5.1 |

---

## Installation

1. Download or clone this repository into your `Interface\AddOns\` folder.
2. Rename the folder to `nUI` if it isn't already.
3. Launch WoW and enable **nUI** in the AddOns list on the character select screen.

```
World of Warcraft/
  _retail_/
    Interface/
      AddOns/
        nUI/          ← this repository
          nUI.toc
```

---

## Architecture

nUI is structured into six load-ordered tiers. Higher tiers may depend on lower ones — never the reverse.

| Tier | Folder | Purpose |
|------|--------|---------|
| 0 | `Core\` | Namespace bootstrap, OOP class system, EventBus, FramePool, Factory, Util |
| 1 | `Config\` | SavedVariables persistence, defaults, schema migration |
| 2 | `Theme\` | Color palettes, font definitions, texture registry, theme manager |
| 3 | `Widgets\` | Reusable frame building-blocks (StatusBar, Icon, Text, Button) |
| 4 | `Modules\` | Gameplay UI modules (UnitFrames, Nameplates, ActionBars, Minimap, CastBar) |
| 5 | `ConfigUI\` | In-game settings panel with per-module config pages |

### Saved Variables

| Variable | Scope |
|----------|-------|
| `nUI_Config` | Account-wide |
| `nUI_CharConfig` | Per-character |

---

## Manifest Hierarchy

The TOC lists only top-level XML manifests. Each manifest owns its folder's files and any nested sub-manifests. **Never add individual `.lua` paths to `nUI.toc`.**

```
nUI.toc
  Core\Core.xml           → Core\*.lua
  Config\Config.xml       → Config\*.lua
  Theme\Theme.xml         → Theme\*.lua
  Widgets\Widgets.xml     → Widgets\*.lua
  Modules\Modules.xml     → Modules\Module.lua
                            Modules\<Name>\<Name>.xml  (one per module)
  ConfigUI\ConfigUI.xml   → ConfigUI\*.lua
                            ConfigUI\Pages\Pages.xml
```

To add a new Lua file, edit the XML manifest nearest to it. To add a new module, create the folder + `.lua` + `.xml`, then add one `<Include>` line to `Modules\Modules.xml`.

---

## Adding a Module

```lua
-- Modules\MyModule\MyModule.lua
local nUI = _G["nUI"]

---@class MyModule : Module
local MyModule = nUI.Module:Extend() --[[@as MyModule]]

MyModule.NAME = "MyModule"

function MyModule:Init()
    -- one-time setup; no frames here
end

function MyModule:Enable()
    -- create frames, register events
end

function MyModule:Disable()
    -- release frames back to pool, unregister events
    nUI.Events:OffAll(self)
end

nUI.Module:Register(MyModule)
```

```xml
<!-- Modules\MyModule\MyModule.xml -->
<Ui xmlns="http://www.blizzard.com/wow/ui/"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xsi:schemaLocation="http://www.blizzard.com/wow/ui/ ..\..\FrameXML\UI.xsd">
    <Script file="MyModule.lua"/>
</Ui>
```

Then add one line to `Modules\Modules.xml`:

```xml
<Include file="MyModule\MyModule.xml"/>
```

---

## Adding a Config Page

```lua
-- ConfigUI\Pages\MyModule.lua
local nUI = _G["nUI"]

nUI.ConfigUI:RegisterPage({
    id       = "MyModule",
    label    = "My Module",
    moduleId = "MyModule",
    Build    = function(parent)
        -- build controls using nUI.Controls helpers
    end,
})
```

Then add `<Script file="MyModule.lua"/>` to `ConfigUI\Pages\Pages.xml`.

---

## Key Development Rules

- **Lua 5.1 only** — no `table.unpack`, no `goto`, no `//` floor-division.
- **Localise every global** at the top of each file (`local pairs = pairs`, `local CreateFrame = CreateFrame`, etc.).
- **No frame creation at file scope** — create frames inside `nUI.OnInit` or `nUI.OnReady` callbacks.
- **Pool frames** via `nUI.FramePool` for any frame type created and destroyed repeatedly.
- **Combat safety** — check `InCombatLockdown()` before attribute or position changes on protected frames; defer blocked work to `PLAYER_REGEN_ENABLED`.
- **Single global** — only the `nUI` table is written to `_G`.
- All code must be warning-free under lua-language-server.

See [CLAUDE.md](CLAUDE.md) for the full coding standard, OOP pattern, and annotation rules.

---

## License

© Sebastian Kenter. All rights reserved.
