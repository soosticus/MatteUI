# MatteUI

An experimental WoW addon for a cohesive matte UI, built for the **WoW Forever** client (interface `16001`). The standard layout puts a square minimap at the bottom center, with action bars extending to either side. It does not move or skin chat, so chat addons such as Chattynator keep control of it. It includes a Django-inspired green palette (an approximation, not the verified Django Born Again palette), Graphite and Midnight themes, class-color presets, plus color pickers for the background, border and accent.

The addon's behavior is covered by mocked tests only; it has not yet been fully verified in game. See the [changelog](CHANGELOG.md) for what each release contains.

## Install

**CurseForge:** install MatteUI with the CurseForge app, or download the zip from the project's Files tab and extract the `MatteUI` folder into `World of Warcraft/<client>/Interface/AddOns`.

**Manually from source:** copy the `MatteUI` folder of this repository into your client's `Interface/AddOns` folder and restart the game. Source checkouts show the version as `@project-version@`; packaged releases replace it with the release tag.

The TOC targets WoW Forever 1.60.1 (interface `16001`). After a game update, the interface number can be checked with `/run print(GetBuildInfo())`; it is the fourth value.

## Usage

Open **Settings → AddOns → MatteUI**, or use `/matte`, for settings grouped into Profiles, Layout, Colors, Text, Action bar rows, Minimap buttons and title bar, and Automations. There you can choose a theme, customize its colors, and set the minimap size from 120 to 360 UI units. The displayed map is limited to the available screen space without changing the saved size. The standard layout positions the Blizzard minimap, action bars, and stance/aura and pet bars (`/matte layout` reapplies it). By default, the left side holds Action Bar 1, Action Bar 2, then the stance/aura and pet bars (bottom to top), and the right side holds Action Bars 3, 4 and 5. A character with both stance and pet bars gets the pet bar above the stance bar. Change the order with the eight row dropdowns in settings; choosing a bar that is already placed swaps the two rows. Bars not assigned to a row, including Action Bar 6 by default, are left where Blizzard's Edit Mode puts them. Minimap size changes apply immediately while the layout is enabled, or after combat if necessary. Enable any additional bars you want to see in Blizzard's action-bar settings.

Under **Profiles**, each character selects a shared profile for layout mode, minimap size, action-bar rows, and its default colors. Click **Copy current** to make and select a named copy. Under **Colors**, leave **Match profile theme** checked to use and edit the selected profile's palette. Turn it off to use and edit colors just for that character. Turning it back on restores the profile colors without losing the character's own palette.

The **Theme** menu includes built-in palettes and presets based on WoW's class colors. **Save current colors** adds a named theme that any character or profile can select. To remove one, select it and click **Delete selected theme**; colors already applied are kept. Older named color profiles become custom themes, and characters that used them keep their colors as personal overrides. Text, minimap button and LayerSwap preferences, and automation settings remain account-wide.

**Font** in settings replaces the game's text font and defaults to the bundled Roundex font (Russian, Korean and Chinese clients keep Blizzard's font, which Roundex cannot replace); each choice is drawn in its own font. The list holds WoW's built-in fonts, the bundled Roundex font, and any registered with LibSharedMedia by your installed addons (WoW does not let addons browse font files). Text in Blizzard's UI and in addons that use Blizzard's fonts follows the choice, including addons installed later; addons that load their own font or have their own font setting do not. `/reload` after changing it, and relog for combat numbers and unit names. **Blizzard default** restores the originals. **Font size** scales the same text from 80% to 140%, with any font including the default; large sizes can crowd fixed-size windows. Roundex covers Latin characters only, so other alphabets (such as Cyrillic or Chinese names) will not display with it. MatteUI also registers its bundled fonts with LibSharedMedia, so addons with their own font setting (such as WeakAuras, Details! or Plater) can offer Roundex too. MatteUI does not include LibSharedMedia itself; the fonts are shared as soon as any installed addon that uses it loads.

**Layout** is **Standard** by default and reapplies on login and display-size changes. Choose **Off** to leave the minimap and bars to Blizzard's Edit Mode; this also removes the action bar panel and grays out minimap size and the bar rows. `/reload` afterwards to return frames to their Blizzard positions. Earlier versions moved and undocked the first two Blizzard chat windows; WoW saved those positions, so restore them manually if you use Blizzard chat.

With the standard layout, a title bar joined to the top of the minimap holds the tracking button, zone name, a slightly smaller mail icon (only when you have mail), a slightly larger clock and the calendar button. They remain Blizzard's own controls, so clicks and tooltips work as usual. Long zone names are truncated on small minimaps; hover for the full name. The addon compartment button and instance difficulty flag move inside the map's left corners, and the day/night indicator is hidden.

The layout uses Blizzard's existing minimap and action buttons, including their bindings and combat behavior; it does not create replacement buttons. The square minimap reports its shape to compatible minimap-button addons. Disable other addons' minimap or action-bar positioning features before testing to avoid competing layouts. Leatrix Plus also provides unrelated features that MatteUI does not replace.

If the optional LayerSwap addon is loaded, its swap button sits between tracking and the zone name on the left of the title bar. The button is coloured for hosting or swapping and turns into a stop button during a swap. Click to swap, Shift-click for LayerSwap's panel, right-click for its menu, and hover to see your layer, its number and the status. Its floating bar is hidden; turn off **LayerSwap in the minimap title bar** to get it back. MatteUI only forwards clicks to LayerSwap, so all of LayerSwap's limits still apply. Without LayerSwap, none of this appears.

**Auto-select single dialog option** is on by default: when an NPC such as a banker or vendor offers exactly one dialog option and no quests, MatteUI chooses it. Hold Shift while talking to read the dialog instead, or turn the setting off. Locked options and innkeepers' "make this inn your home" option are left alone, and purchase confirmations still appear. Disable other addons' gossip automation to avoid conflicts.

**Sell junk automatically** is also on by default: opening a vendor sells everything Blizzard counts as junk (the same items as the merchant's **Sell All Junk** button) and prints how many items were sold. Hold Shift while opening the vendor to keep your junk this time. Both automations can be turned off in the **Automations** section of settings.

When crafting or enchanting more than one item at a time, the batch indicator shows the current craft number, estimated time left, and estimated total time. It fills as the current craft progresses, with tick marks for individual crafts. Large batches show fewer marks to keep them distinct. The indicator appears above the minimap stack in the Standard layout and hides when the batch finishes or stops. The estimates use the current cast duration and may change between crafts.

Open Blizzard's **Edit Mode** to preview and drag the batch indicator even when you aren't crafting. Right-click it to change its scale, center it on one or both axes, or restore its automatic position. MatteUI saves position and scale immediately in the selected layout profile, not in Blizzard's layout or its export.

At a flight master, hover a destination to see its estimated travel time. During a flight, a separate bar shows the destination and an approximate countdown, or elapsed time if no estimate is available. Estimates use bundled [InFlight](https://github.com/LudiusMaximus/InFlight) player measurements for Classic Era and Forever, with Forever-specific data taking precedence. MatteUI remembers your own route times account-wide and uses them in preference to the bundled estimates. Not every route is covered, and Classic estimates may differ in Forever. A loading screen, death or summon prompt discards the current measurement; reloading during a flight stops the timer. The flight bar can also be moved and scaled in Edit Mode.

New movable MatteUI elements can register with `addon.EditMode.Register` using a stable element ID, a frame factory, and a default anchor. The optional Edit Mode callback controls the element's preview; the shared editor handles dragging, menus, and the saved placement.

Addon minimap launchers are collected by default into a bar between the map and its title bar (under the map when the layout is off). The bar shows as many as fit, and its last position is the **...** button. Hover over (or click) it to open a drawer with the rest; the drawer closes after the mouse leaves it (2 seconds by default, adjustable from 0.5 to 10 with **Button drawer close delay** in settings), and page controls appear when needed.

Icons are ordered with favorites first, then by how often you have clicked them, then alphabetically. Icons do not move while the mouse is over the bar or drawer. To manage favorites, open the drawer and press **Arrange**: click an icon to favorite or unfavorite it (favorites are outlined), and drag icons to set the favorite order. Dragging an icon onto a favorite makes it a favorite in that position. Press **Done** to finish.

The original buttons retain their addon-defined click and tooltip behavior. The collector supports LibDBIcon launchers and standalone buttons named as minimap buttons on the minimap, its backdrop, or its container, while leaving map pins, Blizzard controls, protected buttons, and buttons already managed elsewhere alone. Buttons hidden by their addon remain hidden. Turn off **Collect minimap buttons** in MatteUI settings to return collected buttons to their previous parents and positions and restore their original artwork. Collection and restoration wait until combat ends. Disable competing minimap-button collectors to avoid conflicts.

A full-width matte panel behind the action bars is as tall as the taller bar side. A matching padded backing extends behind the minimap, icon bar and title bar where they rise above the panel. Thin dividers separate the three sections without adding an outer border.

Rounded matte surfaces also cover action-button borders, the bag bar, the system menu bar, tooltips, common frames, and registered UI panels, including panels loaded later. The player cast bar (and the bar that replaces it in vehicles) sits in a matte panel with a flat fill in the theme's accent color: uninterruptible casts use the border color and interruptions turn red. Its glows and particles are removed; Blizzard still positions it, so move it with Edit Mode as usual. The experience and reputation bars get the same matte panel with flat fills: experience uses the accent color with your rested amount shown as a faded accent, reputation uses its standing color, and the segment marks become thin lines. A gold region past your current experience shows where turning in your completed quests would take the bar. When your pet earns experience, a thick line along the bottom of the experience bar shows its progress, and hovering the experience bar replaces its tooltip with one line of text on the bar: experience, rested amount and bonus, completed-quest experience, and pet experience. Inside windows, the template art is swapped for flat palette colors: frame borders, stone and marble backgrounds, portraits, title streaks and the race and class backdrops on the Character window are removed. Thin outlines in the theme's border color take the place of the old borders: inset panels and inner panes get a rounded outline, and dividers and scroll-list separators become 1px lines. Section headers and alternating rows become faint fills, window tabs become single rounded matte shapes that open toward the window, with the selected tab brighter and outlined in the accent color, side tabs (such as the Character window's mode tabs) are fitted to their buttons as rounded shapes with a thin outline, the selected one in the accent color, the Character window's stat tabs get rounded outlines, the rock strip behind the level and class line becomes a faint flat accent band with an accent-tinted pane toggle arrow, the model zoom and rotate buttons become rounded matte buttons with accent icons, expandable section headers (reputation, skills) become rounded accent bars with accent-tinted expand icons, reputation and skill progress bars get a matte rounded track with a flat fill (skills in the accent color, reputation in its standing color), scroll bars become flat tracks and thumbs, the close button becomes a plain "x", and equipment and bag slots match the action buttons. Rows in scrolling lists are skinned as they appear, and windows are re-checked each time they open. Window art that uses unrecognized textures is left alone, and third-party addon windows are not specifically supported. The remaining Blizzard UI, ultrawide layout, and actual in-game behavior still need further work and validation. The rounded textures in `MatteUI/Media/Textures` are generated by `python3 scripts/make_textures.py`, and the addon icon (`MatteUI/Media/Icon.tga`, plus the CurseForge avatar `docs/icon.png`) by `python3 scripts/make_icon.py`, which needs Pillow.

## Development

### Development install (Linux)

Link the addon into your client's existing `AddOns` directory:

```sh
./scripts/install.sh "/path/to/World of Warcraft/<client>/Interface/AddOns"
```

Edits in this workspace are immediately available through the link; use `/reload` in game or restart the client to load changes. Re-running the script is safe. It refuses to replace an existing addon or a different link; move any old installation yourself before running it. To uninstall the development link, remove only `MatteUI` from the chosen `AddOns` directory.

### Validation

Run the syntax check and the mocked tests from the repository root (GitHub Actions runs the same checks on every push and pull request):

```sh
for f in MatteUI/*.lua; do luac5.1 -p "$f"; done
for t in tests/*_test.lua; do lua5.1 "$t"; done
./tests/install_test.sh
```

The bundled flight times can be regenerated with `python3 scripts/import_flight_times.py /path/to/Defaults.lua` using [the pinned InFlight revision](https://github.com/LudiusMaximus/InFlight/blob/09fec90da3816500b732ab6c6dcf994e389663c7/Defaults.lua). The importer verifies the source blob before combining its Classic and Forever measurements.

The addon requires a real WoW client for visual, compatibility and combat-taint testing; it has not yet been tested in WoW Forever.

### Releasing

Releases are packaged by the [BigWigs packager](https://github.com/BigWigsMods/packager) when a `v*` tag is pushed. See [docs/RELEASING.md](docs/RELEASING.md) for the one-time CurseForge setup and the release steps, and [docs/curseforge.md](docs/curseforge.md) for the CurseForge project description.

## Feedback

Report bugs and suggestions at <https://github.com/soosticus/MatteUI/issues>.

## License

Released under the [MIT License](LICENSE).

The bundled [Roundex](https://www.fontspace.com/roundex-font-f173256) font by eko bimantara is **not** covered by the MIT License. It is included unmodified under [the designer's terms](MatteUI/Media/Fonts/Roundex-LICENSE.txt): free for personal and commercial use, but it may not be sold, modified, or used to make another font.

The bundled flight-time measurements are derived from InFlight and are covered by [its MIT license](MatteUI/LICENSE-InFlight.txt).
