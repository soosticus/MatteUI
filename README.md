# SlateUI

An experimental WoW addon for a cohesive matte UI. The standard layout puts a square minimap at the bottom center, with action bars extending to either side and shallow chat windows above them. It includes a Django-inspired green palette (an approximation, not the verified Django Born Again palette), Graphite and Midnight themes, plus color pickers for the background, border and accent.

## Install

Copy the `SlateUI` folder into your WoW client's `Interface/AddOns` folder and restart the game. The TOC targets WoW Forever 1.60.1 (interface `16001`). After a game update, the interface number can be checked with `/run print(GetBuildInfo())`; it is the fourth value. The addon's in-game behavior has not yet been verified.

### Development install (Linux)

Link the addon into your client's existing `AddOns` directory:

```sh
./scripts/install.sh "/path/to/World of Warcraft/<client>/Interface/AddOns"
```

Edits in this workspace are immediately available through the link; use `/reload` in game or restart the client to load changes. Re-running the script is safe. It refuses to replace an existing addon or a different link; move any old installation yourself before running it. To uninstall the development link, remove only `SlateUI` from the chosen `AddOns` directory.

Use `/slate` to open settings. Click **Apply standard layout** (or use `/slate layout`) to position the Blizzard minimap, six action bars, and first two Blizzard chat windows. Enable any additional bars you want to see in Blizzard's action-bar settings. This is opt-in because it changes your chat positions, undocks those windows if needed, and reapplies the layout on login or display-size changes. Layout changes wait until combat ends. **Stop reapplying** cancels a pending layout and stops applying it on future logins; it does not restore prior positions. Chat positions are saved by WoW and may need to be restored manually.

The layout uses Blizzard's existing minimap and action buttons, including their bindings and combat behavior; it does not create replacement buttons. The square minimap reports its shape to compatible minimap-button addons. Disable other addons' minimap, chat, or action-bar positioning features before testing to avoid competing layouts. Leatrix Plus also provides unrelated features that SlateUI does not replace.

Matte surfaces cover the bottom area, action-button borders, tooltips, common frames, and registered UI panels, including panels loaded later. This is not yet a complete skin of every Blizzard window or its internal controls, and third-party addon windows are not specifically supported. The remaining Blizzard UI, pet and stance bars, ultrawide layout, and actual in-game behavior still need further work and validation.

## Validation

Run `luac -p SlateUI/SlateUI.lua`, `lua tests/slateui_test.lua`, and `./tests/install_test.sh` for syntax and mocked behavior checks. The addon requires a real WoW client for visual, compatibility and combat-taint testing; it has not yet been tested in WoW Forever.
