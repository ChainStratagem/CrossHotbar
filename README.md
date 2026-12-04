# CrossHotbar

An FFXIV-style **WXHB Cross Hotbar** action bar and controller navigation addon for World of Warcraft (**Retail** and **Forever**). The default presets mirror FFXIV's controller layout out of the box, while every button, modifier, and bar layout is highly configurable for custom gamepad or keyboard setups.

## Quick Start
1. Install `CrossHotbar` into `Interface/AddOns/` and enable it.
2. Open Settings with `/chb`, `/wxhb`, or a bound `CONFIGURATION` button.
3. Load a preset under **Presets** or customize your bindings under **Actions**.
4. Click the hotbar separator line to move or scale the bar. Drag and drop spells or items onto slots with the mouse, or toggle **Edit Mode** to rearrange and remove actions with your controller.

## Features
- **Cross Hotbars, WXHB & Expanded Hold (40 Instant Slots):** Left and right trigger hotbars (`16` slots), double-tap WXHB expansion (`8` slots with Hide, Fade, or Always Show display), and Expanded Hold `L2→R2` / `R2→L2` back hotbars (`16` slots)—all accessible without switching sets.
- **Highly Configurable Controls & Modifiers:** Default presets mimic FFXIV, but you are not locked to that layout—remap any gamepad or keyboard binding, assign shoulder or back-paddle modifiers to override default actions while held, or bind dedicated hotbar expand buttons.
- **Native Action Bar Slots, Sets & Paging:** Maps directly to WoW's shared action bar slots—keeping slotted spells in sync with your spellbook—with switchable hotbar sets (`SET 1–6`) and WoW macro conditional paging (stances, stealth, combat, vehicles, etc.).
- **Enemy, Party & Raid Targeting:** Cycle enemies with trigger + shoulder combos (like `L2+R1` / `R2+L1` in FFXIV), and navigate 2D party and raid frames with the D-Pad (supports Blizzard frames and popular unit frame addons).
- **Custom Macro Bindings (`CH_MACRO_[1-4]`):** Bind up to 4 custom WoW macros directly to any button or modifier combo (similar to FFXIV's Macro `#98`/`#99` on `L3`/`R3`, without being limited to stick clicks).
- **Controller-Friendly Setup & Edit Mode:** Includes built-in presets, PlayStation shape or ABXY letter icons, two bar layouts, a gamepad-navigable Settings UI, and Hotbar **Edit Mode** to rearrange or remove actions directly with your controller.
- **Camera, Cursor & Mouseover Casting:** Bindable camera-look and cursor controls, including built-in mouseover casting while holding `CAMERALOOKHOLD`.
- **Addon Support:** Supports **Masque** skins, **ExtraQuestButton**, and popular party/raid unit frame addons.
- **Forever GamepadMode Integration:** Integrates with Blizzard's **GamepadMode** in WoW Forever—automatically yields and restores controller focus around GamepadMode menus, lets you bind spells and items from GamepadMode menus directly into CrossHotbar slots, and supports GamepadMode bindings (`OPENRADIAL`, `TOGGLEUIFOCUS`, `TOGGLEPINGSYSTEM`, `INTERACTSOFTTARGET`, and stick targeting modifiers).

## Tips
- **Mouseover Casting (with Gyro):**
  - Bind `CAMERALOOKHOLD` in CrossHotbar to unhide the cursor and enable mouseover casting for hotbar spells and items while held.
  - For gyro aiming, use a third-party mapper like Steam to enable gyro-mouse on that same button.
