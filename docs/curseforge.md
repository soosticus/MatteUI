# MatteUI

**A flat, matte, customizable UI for the World of Warcraft Forever client.**

MatteUI rearranges and reskins Blizzard's own interface instead of replacing it. A
square minimap sits at the bottom center with your action bars extending to either
side on a single rounded matte panel, and windows, tooltips, bars and buttons are
redrawn in flat colors from a theme you choose.

> **Early release.** MatteUI targets the **WoW Forever** client (interface `16001`).
> Its behavior is covered by automated tests against a mocked game API, but it has
> **not yet been fully verified in game**. Expect rough edges, and please report
> anything that looks wrong.

---

## Features

### Bottom layout

- Square minimap at the bottom center, sized from 120 to 360 UI units.
- Action bars on both sides of the minimap; choose which bar goes in each of the
  eight rows (Action Bars 1–8 or the stance/aura and pet bars).
- One full-width rounded matte panel behind the bars and minimap, with thin dividers
  between the sections.
- Uses Blizzard's own buttons, so keybindings and combat behavior are unchanged.
- Set **Layout** to **Off** to leave the minimap and bars to Blizzard's Edit Mode
  while keeping the skin.
- Chat is never moved or skinned, so chat addons keep full control.

### Themes and colors

- Built-in palettes: **Django-inspired** green (an approximation of the Django Born
  Again look, not an exact copy), **Graphite** and **Midnight**.
- Presets based on every class color.
- Color pickers for background, border and accent, and **Save current colors** to
  keep your own named themes.

### Profiles

- Account-wide profiles for layout, minimap size, action-bar rows and colors; each
  character picks one.
- **Copy current** to branch off a new profile.
- Optional per-character colors that leave the shared profile untouched.

### Minimap

- A title bar on top of the map with tracking, zone name, mail, clock and calendar
  (Blizzard's own controls, so clicks and tooltips work as usual).
- **Minimap button collector:** addon launchers (LibDBIcon and standard minimap
  buttons) are gathered into an icon bar; the overflow opens in a drawer on hover.
  Icons are ranked by favorites, then by how often you click them. Use **Arrange** to
  pick and order favorites. Can be turned off to restore the buttons.
- Optional LayerSwap integration: if LayerSwap is installed,
  its swap button moves into the minimap title bar.

### Bars and indicators

- **Cast bar:** flat accent-colored fill in a matte panel; uninterruptible casts and
  interruptions are colored distinctly.
- **Experience and reputation bars:** flat fills with rested experience, a marker
  showing where your completed quests would take you, a thin pet-experience line,
  and a compact one-line summary on hover.
- **Batch craft bar:** when crafting several items, shows the current craft, progress
  ticks and the remaining and total time.

### Edit Mode integration

- Open Blizzard's **Edit Mode** to preview and drag MatteUI's batch craft bar even
  when you aren't crafting.
- **Right-click** it to change its scale, center it horizontally/vertically, or reset
  its position. Placement is saved in your MatteUI profile.

### Window and frame skinning

- Rounded matte surfaces for action buttons, the bag bar, the micro menu, tooltips
  and Blizzard windows, including windows that load later.
- Inside windows: removed stone/marble art and borders, thin theme-colored outlines,
  matte tabs and side tabs, accent section headers, flat progress bars and scroll
  bars, and a reworked Character window.

### Fonts

- Replace the game font with WoW's built-in fonts, the bundled **Roundex** font
  (default), or any font registered through LibSharedMedia.
- Scale text from 80% to 140%.
- MatteUI registers Roundex with LibSharedMedia so other addons (WeakAuras, Details!,
  Plater, …) can use it too. LibSharedMedia is optional and not bundled.

### Automations

- **Auto-select single dialog option:** picks an NPC's only gossip option when there
  are no quests (never the innkeeper "make this inn your home" option).
- **Sell junk automatically** when you open a vendor and report how many items were
  sold.
- Hold **Shift** to skip either one; both can be turned off in settings.

---

## Commands and settings

| Command | Effect |
| --- | --- |
| `/matte` | Open MatteUI settings |
| `/matte layout` | Re-apply the standard layout (turns it on if it was off) |

All options live in **Settings → AddOns → MatteUI**, grouped into Profiles, Layout,
Colors, Text, Action bar rows, Minimap buttons and title bar, and Automations.

Changing the font requires a `/reload`; combat text and unit names update after a
relog.

## Installation

1. Install with the CurseForge app, **or** download the zip and extract the `MatteUI`
   folder into `World of Warcraft/<client>/Interface/AddOns/`.
2. Restart the game (or `/reload`) and open `/matte`.

Optional: [LibSharedMedia-3.0](https://www.curseforge.com/wow/addons/libsharedmedia-3-0)
(usually provided by another addon) and LayerSwap.

## Compatibility and known limitations

- **Client:** built for **WoW Forever** (interface `16001`). Other clients are not
  supported.
- **Early / unverified:** in-game behavior, combat taint and ultrawide layouts still
  need testing on WoW Forever.
- Disable other addons' action-bar or minimap positioning, minimap-button collectors
  and gossip/junk automation to avoid conflicts.
- Third-party addon windows are not specifically skinned; window art with
  unrecognized textures is left alone.
- Roundex covers Latin characters only. Russian, Korean and Chinese clients keep
  Blizzard's font.
- After turning **Layout** off, `/reload` to return frames to Blizzard's positions.

## Feedback

Bug reports, screenshots and suggestions are welcome on GitHub:
**<https://github.com/soosticus/MatteUI/issues>**

Source code: <https://github.com/soosticus/MatteUI> — MIT License. The bundled
Roundex font by eko bimantara is included under its own license (see
`Media/Fonts/Roundex-LICENSE.txt`).
