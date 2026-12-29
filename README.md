# CrossHotbar

A WXHB Cross Hotbar action bar and controller navigation addon inspired by Final Fantasy XIV (FFXIV) for World of Warcraft (**Retail** and **Forever**). The default presets mirror FFXIV's controller layout out of the box, while every button, modifier, and bar layout is highly configurable for custom gamepad or keyboard setups.

## Quick Start
1. Install `CrossHotbar` into `Interface/AddOns/` and enable it.
2. Open Settings with `/chb`, `/wxhb`, or a bound `CONFIGURATION` button (or click the center bar / press `QUICKPANEL` for Quick Settings).
3. Load a preset under **Presets** or customize your bindings under **Actions**.
4. Drag the center separator line to move the bar, or toggle **Edit Mode** to assign, rearrange, and remove abilities directly with your controller.

## Features
- **Cross Hotbars, WXHB & Expanded Hold (Up to 48 Instant Slots):** Left and right trigger hotbars (`16` slots), Expanded Hold `L2→R2` / `R2→L2` back hotbars (`16` slots), and double-tap WXHB expansion with both **4-Button** (`40` slots) and **8-Button** (`48` slots) modes—plus Hide, Fade, or Always Show display—all accessible without switching sets.
- **Highly Configurable Controls & Modifiers:** Default presets mimic FFXIV, but you are not locked to that layout—remap any gamepad or keyboard binding, assign shoulder or back-paddle modifiers to override actions while held (for example, shifting D-Pad hotbar slots onto the Face buttons so you can cast while moving), or bind dedicated hotbar expand buttons.
- **Native Action Bar Slots, 7 SETs & Conditional Layout:** Maps directly to WoW's native action bar slots (including **Action Pages 13–15**) with switchable **Auto**, **Keyboard**, or **Gamepad Action Slots**—stay in sync with your spellbook or keep separate bars for controller vs. KB/M—plus **7 hotbar sets** (`SET 1–7`), automatic free-page ordering, WoW macro conditional paging (stances, stealth, combat, vehicles), and a **Conditional Layout** option to place overflow slots `9–12` on Expanded, Opposite Face, or Opposite D-Pad.
- **Hotbar Edit Mode & Built-In Action Palette:** Rearrange, swap, or remove slotted actions with your controller, or open the built-in **Action Palette** right inside Edit Mode to browse organized groups of Spells, Items, Macros, Equipment Sets, Outfits, and Mounts without using a mouse.
- **Quick Settings & Controller-Navigable Options:** Open the **Quick Settings** panel (click the center bar or bind `QUICKPANEL`) to switch SETs, load presets, change the SET display, scale the bar, or lock its position. The full Settings UI supports controller navigation, collapsible action categories with tooltips, built-in presets, a live **GamePad Status** button tester, PlayStation shape or ABXY letter icons, and two bar layouts.
- **Enemy, Party & Raid Targeting (Hard, Sticky & Soft Modes):** Cycle enemies with trigger + shoulder combos (like `L2+R1` / `R2+L1` in FFXIV), and navigate 2D party and raid frames with the D-Pad in **Hard**, **Sticky**, or **Soft** targeting modes—route helpful spells (and `@chbsoft` macros) to a highlighted ally while keeping your boss or tank hard-targeted, with customizable highlight styles (Box, Corner/Side Brackets, or Dynamic per state), colors, padding, and fill opacity (supports Blizzard frames and popular unit frame addons).
- **Basic Blizzard Prompt Navigation:** Built-in controller navigation for core Blizzard windows—Popups, Loot, Loot Rolls, Quest/Gossip dialogs, Flight Maps, Movie skip prompts, and basic Merchant actions (repair/sell)—with a `UIFOCUS` binding and toggles under Interface settings. Automatically steps aside when Blizzard's Gamepad Mode or ConsolePort is active.
- **Custom Macro Bindings (`CH_MACRO_[1-4]`):** Bind up to 4 custom WoW macros directly to any button or modifier combo (similar to FFXIV's Macro `#98`/`#99` on `L3`/`R3`, without being limited to stick clicks).
- **Camera, Cursor, Mouseover Casting & Opt-In CVars:** Bindable camera-look, mouse-look, and cursor controls with built-in mouseover casting while holding `CAMERALOOKHOLD`, plus opt-in GamePad CVar overrides (Invert Pitch/Yaw, Turn With Camera, Face Move Angle, Touchpad Cursor, Virtual Cursor Speed) that default cleanly to WoW's own settings.
- **Addon Support:** Supports **Masque** skins, **ExtraQuestButton**, popular party/raid unit frame addons, and **ConsolePort** interface navigation.
- **Forever GamepadMode Integration:** Integrates with Blizzard's **GamepadMode** in WoW Forever—includes `Blizzard_Gamepad_Preset`, automatically yields and restores controller focus around GamepadMode menus, lets you bind spells and items from GamepadMode menus directly into CrossHotbar slots, and supports GamepadMode bindings (`OPENRADIAL`, `TOGGLEUIFOCUS`, `TOGGLEPINGSYSTEM`, `INTERACTSOFTTARGET`, and stick targeting modifiers).

## Tips
- **Mouseover Casting (with Gyro):**
  - Bind `CAMERALOOKHOLD` in CrossHotbar to unhide the cursor and enable mouseover casting for hotbar spells and items while held.
  - For gyro aiming, use a third-party mapper like Steam to enable gyro-mouse on that same button.
- **Soft/Sticky Targeting Macros (`@chbsoft`):**
  - Use `[@chbsoft,help,nodead][]` in macros (for example, `/cast [@chbsoft,help,nodead][] Regrowth`) to route casts to `CAMERALOOKHOLD` mouseover, your active Soft/Sticky target, or your hard target.
- **Back Paddles & Steam Input:**
  - With native controller drivers (without Steam Input), supported controllers expose back paddles directly to WoW as `PADPADDLE1`–`PADPADDLE4`.
  - With **Steam Input** enabled, Steam emulates a standard XInput gamepad and cannot pass back paddles through as `PADPADDLE*`. Instead, map the paddles in Steam Input to unused keyboard keys (such as `[` and `]`, or `-` and `=`) and assign those same keys under **Actions → Binding** in CrossHotbar.
  - Use **Actions → GamePad Status** to press buttons or mapped keys on your controller and verify what WoW receives under your current driver or Steam Input profile.
