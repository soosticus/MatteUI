# Changelog

All notable changes to MatteUI are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Flight-master tooltip estimates and a movable flight countdown, using bundled
  InFlight measurements and learned route times.

### Fixed

- Scrollbar resize errors caused by replacing the thumb's atlas.

## [0.1.0] - 2026-12-30

First public alpha for the WoW Forever client (interface `16001`). Behavior has
been checked with mocked unit tests only; in-game testing on WoW Forever is
still pending.

### Added

- Flat matte theme with the Django-inspired, Graphite and Midnight palettes,
  class-color presets, custom background/border/accent colors and named custom
  themes.
- Standard bottom layout: square minimap at the bottom center with action bars
  on either side, a full-width rounded matte panel and configurable action bar
  rows (stance and pet bars included). The layout can be turned off to leave
  frames to Blizzard's Edit Mode.
- Account-wide layout and color profiles, selected per character, with
  "Copy current" and an option for per-character colors.
- Settings in **Settings → AddOns → MatteUI**, grouped into sections, plus the
  `/matte` and `/matte layout` slash commands.
- Minimap title bar combining tracking, zone name, mail, clock and calendar.
- Minimap button collector: a ranked icon bar with favorites, a hover drawer
  with paging and an adjustable close delay.
- Optional LayerSwap integration: its button sits in the minimap title bar.
- Font selection and scaling with the bundled Roundex font as the default;
  bundled fonts are registered with LibSharedMedia when it is available.
- Batch craft bar showing current craft, progress ticks and remaining/total
  time, movable and scalable in Edit Mode with a right-click menu.
- Shared Edit Mode support for MatteUI elements (`addon.EditMode.Register`).
- Themed player cast bar.
- Themed experience and reputation bars with rested and completed-quest
  experience, a pet experience line and a one-line hover summary.
- Automations: auto-select single NPC dialog options and auto-sell junk at
  vendors (both skippable by holding Shift).
- Skinning of action buttons, bag bar, system menu bar, tooltips and Blizzard
  windows (borders, tabs, side tabs, section headers, progress bars, scroll
  bars and the Character window).
- Development installer script for Linux (`scripts/install.sh`).

[Unreleased]: https://github.com/soosticus/MatteUI/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/soosticus/MatteUI/releases/tag/v0.1.0
