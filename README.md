# SlateUI

An experimental WoW addon for a cohesive matte UI. The standard layout puts a square minimap at the bottom center, with action bars extending to either side. It does not move or skin chat, so chat addons such as Chattynator keep control of it. It includes a Django-inspired green palette (an approximation, not the verified Django Born Again palette), Graphite and Midnight themes, plus color pickers for the background, border and accent.

## Install

Copy the `SlateUI` folder into your WoW client's `Interface/AddOns` folder and restart the game. The TOC targets WoW Forever 1.60.1 (interface `16001`). After a game update, the interface number can be checked with `/run print(GetBuildInfo())`; it is the fourth value. The addon's in-game behavior has not yet been verified.

### Development install (Linux)

Link the addon into your client's existing `AddOns` directory:

```sh
./scripts/install.sh "/path/to/World of Warcraft/<client>/Interface/AddOns"
```

Edits in this workspace are immediately available through the link; use `/reload` in game or restart the client to load changes. Re-running the script is safe. It refuses to replace an existing addon or a different link; move any old installation yourself before running it. To uninstall the development link, remove only `SlateUI` from the chosen `AddOns` directory.

Open **Settings → AddOns → SlateUI**, or use `/slate`, to choose a theme, customize its colors, and set the minimap size from 120 to 360 UI units. The displayed map is limited to the available screen space without changing the saved size. Enable **Standard layout** (or use `/slate layout`) to position the Blizzard minimap, action bars, and stance/aura and pet bars. By default, the left side holds Action Bar 1, Action Bar 2, then the stance/aura and pet bars (bottom to top), and the right side holds Action Bars 3, 4 and 5. A character with both stance and pet bars gets the pet bar above the stance bar. Change the order with the eight row dropdowns in settings; choosing a bar that is already placed swaps the two rows. Bars not assigned to a row, including Action Bar 6 by default, are left where Blizzard's Edit Mode puts them. Minimap size changes apply immediately while the layout is enabled, or after combat if necessary. Enable any additional bars you want to see in Blizzard's action-bar settings.

The layout is opt-in because it moves Blizzard frames and reapplies on login or display-size changes. Disabling **Standard layout** cancels pending changes and stops reapplying it; it does not restore prior positions. Earlier versions moved and undocked the first two Blizzard chat windows; WoW saved those positions, so restore them manually if you use Blizzard chat.

With the standard layout enabled, a title bar joined to the top of the minimap holds the tracking button, zone name, mail icon (only when you have mail), clock and calendar button. They remain Blizzard's own controls, so clicks and tooltips work as usual. Long zone names are truncated on small minimaps; hover for the full name. The addon compartment button and instance difficulty flag move inside the map's left corners, and the day/night indicator is hidden.

The layout uses Blizzard's existing minimap and action buttons, including their bindings and combat behavior; it does not create replacement buttons. The square minimap reports its shape to compatible minimap-button addons. Disable other addons' minimap or action-bar positioning features before testing to avoid competing layouts. Leatrix Plus also provides unrelated features that SlateUI does not replace.

If the LayerSwap addon is loaded (it is optional), the title bar also has a swap button, coloured for hosting or swapping, which turns into a stop button during a swap. Click to swap, Shift-click for LayerSwap's panel, right-click for its menu, and hover to see your layer, its number and the status. Its floating bar is hidden; turn off **LayerSwap in the minimap title bar** to get it back. SlateUI only forwards clicks to LayerSwap, so all of LayerSwap's limits still apply. Without LayerSwap, none of this appears.

**Auto-select single dialog option** is on by default: when an NPC such as a banker or vendor offers exactly one dialog option and no quests, SlateUI chooses it. Hold Shift while talking to read the dialog instead, or turn the setting off. Locked options and innkeepers' "make this inn your home" option are left alone, and purchase confirmations still appear. Disable other addons' gossip automation to avoid conflicts.

Addon minimap launchers are collected by default into a bar between the map and its title bar (under the map when the standard layout has not been applied). The bar shows as many as fit, and its last position is the **...** button. Hover over (or click) it to open a drawer with the rest; the drawer closes after the mouse leaves it (2 seconds by default, adjustable from 0.5 to 10 with **Button drawer close delay** in settings), and page controls appear when needed.

Icons are ordered with favorites first, then by how often you have clicked them, then alphabetically. Icons do not move while the mouse is over the bar or drawer. To manage favorites, open the drawer and press **Arrange**: click an icon to favorite or unfavorite it (favorites are outlined), and drag icons to set the favorite order. Dragging an icon onto a favorite makes it a favorite in that position. Press **Done** to finish.

The original buttons retain their addon-defined click and tooltip behavior. The collector supports LibDBIcon launchers and standalone buttons named as minimap buttons on the minimap, its backdrop, or its container, while leaving map pins, Blizzard controls, protected buttons, and buttons already managed elsewhere alone. Buttons hidden by their addon remain hidden. Turn off **Collect minimap buttons** in SlateUI settings to return collected buttons to their previous parents and positions and restore their original artwork. Collection and restoration wait until combat ends. Disable competing minimap-button collectors to avoid conflicts.

Matte surfaces cover the bottom area, action-button borders, tooltips, common frames, and registered UI panels, including panels loaded later. This is not yet a complete skin of every Blizzard window or its internal controls, and third-party addon windows are not specifically supported. The remaining Blizzard UI, ultrawide layout, and actual in-game behavior still need further work and validation.

## Validation

Run `luac -p` on each Lua file in `SlateUI`, `lua tests/minimap_buttons_test.lua`, `lua tests/gossip_test.lua`, `lua tests/layerswap_test.lua`, `lua tests/slateui_test.lua`, and `./tests/install_test.sh` for syntax and mocked behavior checks. The addon requires a real WoW client for visual, compatibility and combat-taint testing; it has not yet been tested in WoW Forever.

## License

Released under the [MIT License](LICENSE).
