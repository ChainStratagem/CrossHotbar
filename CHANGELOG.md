# CrossHotbar Changelog

## Crosshotbar-1.0.37-release
* Redesigned the party and raid unit highlight with styles and fill options.
   * Uses an even 3px border that does not stretch on wide or tall unit frames.
   * Added Highlight Style: Box, Corner Brackets, Side Brackets, and Dynamic.
   * Dynamic uses Box (Active), Side Brackets (Soft), and Corners (Inactive).
   * Added a background fill behind the unit frame and across padding gaps.
   * Added Fill alpha (%) under Interface settings (defaults to 40%, 0 = off).
* Updated Prompt Navigation (when Gamepad Mode and ConsolePort are off).
   * Added party invites, summons, and leave instance/group confirmations.
   * Added Dungeon Finder, PvP queue-ready, and LFD role-check prompts.
   * Added Loot Roll History window navigation (D-Pad scroll and close).
   * Added books/letters (scroll and page flip), Death Recap, and chat links.
   * Fades the CrossHotbar to 45% alpha while Prompt Navigation holds focus.
   * Added a UI Focus banner over the CrossHotbar with Cycle and Exit hints.
   * Shows a UI Focus button hint on open prompts when not focused.
   * Fixed Ready Check throwing a blocked-action error on Retail.
   * Fixed looting, Clear Target, and D-Pad blocked on dead targets in combat.
   * Fixed battle-rez and release popups while targeting a living enemy.
* Renamed Interface section headers to Blizzard Frames and Unit Targeting.
* Fixed unit highlight not updating after Blizzard Edit Mode layout changes.
* Fixed unit highlight losing custom addon frames on entering combat.

## Crosshotbar-1.0.36-release
* Added Soft and Sticky targeting modes for party and raid navigation.
   * Choose Hard, Sticky, or Soft under Interface settings (defaults to Hard).
   * Route helpful spells to the highlighted ally without changing target.
   * Harmful spells and self-only buffs stay on your hard target or yourself.
   * Soft mimics FFXIV by snapping back after casting a helpful spell.
   * Sticky holds the highlight until confirmed (Interact) or cancelled.
   * Added a Soft highlight color option alongside Active and Inactive.
* Added @chbsoft macro conditional support for Soft and Sticky targeting.
   * Use [@chbsoft,help,nodead][] to target mouseover, Soft/Sticky, or target.
* Added a GamePad Status dialog under Actions settings.
   * Press any button or mapped key to verify what WoW receives.
   * Shows active device info, VID:PID, button style, raw counts, and battery.
   * Displays assigned CrossHotbar buttons and resets on device swaps.
* Added direct support for Ellesmere party frames and its separate self frame.
   * Improved fallback detection to ignore standalone addon Player frames.
* Fixed the GamePad settings Device dropdown showing blank device names.
* Fixed D-Pad and stick bindings overriding Blizzard Radial and UI menus.
* Saved bar position in SavedVariables so disabling the addon won't reset it.
* Fixed several ConsolePort compatibility issues.
   * Prevented ConsolePort from enabling cursor mode in Hotbar Edit Mode.
   * Prevented brief ConsolePort cursor flickers from dropping held triggers.
   * Cleared stick and modifier actions while ConsolePort menus are open.

## Crosshotbar-1.0.35-release
* Fixed ConsolePort overriding CrossHotbar's unmodified gamepad actions.
   * Restores face and menu bindings after login, reload, or zoning.
   * Reapplies bindings when closing ConsolePort's UI cursor or menus.
   * Prevents ConsolePort or WoW default bindings from replacing your preset.

## Crosshotbar-1.0.34-release
* Organized the Hotbar Edit Mode Action Palette into titled subgroups.
   * Spells group by spellbook tab with class/spec/pet tabs before General.
   * Items group into Equipped gear followed by bag item types.
   * Macros split into General and character-specific sections.
   * Added Transmog Outfits under Sets (on clients that support Outfits).
   * Mounts now display Favorites followed by Other Mounts, including indoors.
   * D-Pad Up/Down preserves your column across uneven subgroup rows.
* Pinned modifier tabs and column headers on the Actions settings page.
   * Stay visible while scrolling through button bindings and actions.
* Refined Settings and Edit Mode layout and visual styling.
   * Unified borders, tabs, gold dividers, and column alignment across pages.
   * Reorganized Hotbar settings with a dedicated Action Bar Slots section.
   * Matched compact Edit Hotbar instruction wrapping to the expanded palette.
* Unified active hotbar highlight across adjacent paired clusters.
   * Shows a seamless glow on DADA front bars, backbars, and 8-Button expanded.
   * Falls back to single-cluster highlights when one cluster has no bindings.
   * Nudged the SET indicator slightly lower below the active highlight.
* Improved Quick Settings positioning and default bar placement.
   * Opens Quick Settings clear of the hotbar instead of covering screen center.
   * Fresh installs now start with the CrossHotbar lower on the screen.
* Fixed trigger-bound Quick Settings losing trigger state after closing Options.
* Prevented ConsolePort's UI cursor from snapping inside CrossHotbar Settings.

## Crosshotbar-1.0.33-release
* Added Action Bar Slots option under Hotbar settings.
   * Switch between Auto, Keyboard Action Slots, and Gamepad Action Slots.
   * Applies globally across presets and switches without a reload.
   * Use Gamepad Action Slots to keep separate bars for controller vs. KB/M.
   * Both slot types use 12-slot paging and stay aligned if disabled.
   * Gamepad slots align buttons 1-8 and stances with native Gamepad bars.
   * Auto matches Blizzard's UI mode to keep spell/item slotted status in sync.
   * Existing installs stay on Keyboard; new installs default to Auto.
* Added Hide Gamepad ActionBar option under Interface settings.
   * Hides Blizzard's Gamepad bars while leaving keyboard bars untouched.
   * Blizzard_Gamepad_Preset now defaults to Hide Gamepad ActionBar.
* Added TOGGLEQUESTLOG action binding under Interface & Menus.
   * Opens the windowed world map and quest log together.
* Updated Blizzard_Gamepad_Preset to bind FACEL (Square/X) to TOGGLEQUESTLOG.
   * TOGGLEWORLDMAP appears to expose a Blizzard Gamepad Mode focus bug.
   * TOGGLEQUESTLOG avoids this and better matches the Radial wheel map.
   * Saved presets must be updated manually if you want this change.
* Improved Settings navigation and Actions tab readability.
   * Settings now opens on Presets first (About moved to the last tab).
   * D-Pad Left/Right switches pages from the About tab.
   * Highlighted modifiers in blue and labeled pass-through slots MODIFIER.
   * Dimmed unavailable NONE slots with tooltips explaining why.
* Added hold-to-repeat D-Pad navigation in the Hotbar Edit Mode Action Palette.
* Fixed HOLDEXPANDED when used with a trigger or bound to a hotbar slot.
   * Now releases cleanly regardless of button release order.
* Fixed Loot Roll Need button navigation in WoW Forever.
* Fixed raid highlight attaching to hidden Blizzard frames over raid addons.
* Improved ConsolePort focus and camera look compatibility.
   * Yields focus for ConsolePort menus, loot, and virtual keyboard overlays.
   * Isolates ConsolePort mouse clicks and Shift/Ctrl/Alt modifiers in play.
   * Fixed CAMERALOOKHOLD inverting if cursor state changes externally.
* Refined active cluster highlight sizing to reduce overlap.

## Crosshotbar-1.0.32-release
* Added basic controller navigation for core Blizzard prompt windows.
   * Covers Popups, Loot, Loot Rolls, Quest/Gossip, Flight Maps, and Movies.
   * Covers basic actions only (e.g., Merchant repair/sell, not item grids).
   * Steps aside when Blizzard's Gamepad Mode or ConsolePort is active.
   * Added UIFOCUS binding to cycle open prompts and toggle combat focus.
   * Added Prompt Navigation and Auto-Focus toggles under Interface settings.
* Added ConsolePort detection and basic focus handling.
   * Yields action bar focus while ConsolePort cursor or config is open.
   * Blizzard's Gamepad Mode takes priority when both are present.
* Added a built-in Action Palette to Hotbar Edit Mode.
   * Browse and assign Spells, Items, Macros, Equipment Sets, and Mounts.
* Added Blizzard_Gamepad_Preset for Blizzard's Gamepad Mode (Forever).
   * Uses Soft-Target Interact, Radial Menu, and Blizzard UI Focus.
* Updated default gamepad presets and descriptions to better mirror FFXIV.
   * Start/Options opens Game Menu (Quick Panel on triggers).
   * Select/Touchpad cycles UI Focus (Edit Mode on triggers).
   * L1 + R3 toggles GamePad Mouse; PADBACK mirrors Select for Xbox/Steam.
* Reorganized Action dropdowns into collapsible categories with tooltips.
* Added opt-in GamePad CVar overrides under GamePad settings.
   * Supports Invert Pitch/Yaw, Turn With Camera, and Face Move Angle.
   * Supports Touchpad Cursor and Virtual Cursor Speed (Default = WoW).
   * Device, Camera Speed, and Overlap Mouse also default to WoW's settings.
* Centered hotkey icons symmetrically within each hotbar cluster.
* Fixed a login Lua error with Masque when used with other Masque addons.
* Fixed party/raid navigation occasionally resetting to your own frame.
* Fixed party/raid navigation getting stuck on out-of-range or phased members.

## Crosshotbar-1.0.31-release
* Added Quick Settings panel replacing the old scale popup.
   * Click the center bar or bind the new QUICKPANEL action to open it.
   * Switch SETs, load presets, change SET display, scale, or lock bar.
   * Includes full gamepad navigation and a controller button legend.
* Expanded hotbar paging to 7 SETs and added Action Pages 13-15.
   * Dynamically orders free page pairs first and labels page assignments.
      * Keeps free bars on lower SETs for easy customization.
      * Moves conditional, backbar, and main pages to higher SETs.
   * Updated SET indicator with display options in Quick Settings.
   * Added PAGESEVEN action binding.
* Added Expanded Size option under Hotbar settings.
   * Choose 4-Button (Front + Back) or 8-Button (Front Only).
   * 8-Button moves backbar slots 9-12 to the front expanded D-Pad.
   * Supports shoulder/paddle layer swaps and stays visible on the backbar.
   * Refined cluster button spacing and active/inactive scaling.
* Added Conditional Layout option under Hotbar settings.
   * Places slots 9-12 of a shifted bar on Expanded, Opposite Face, or D-Pad.
* Hotbar Edit Mode updates.
   * Restyled the Edit Hotbar window and made FACER the default cancel/exit.
* Reduced hotbar memory usage.
* Unified UI reload prompt for settings that require /reload.
* Known Issue (Forever / GamepadMode):
   * Changing or removing a GamepadMode binding requires /reload to clear.
   * Added a workaround so unrelated settings changes do not trigger it.

## Crosshotbar-1.0.30-release
* Added built-in mouseover casting while holding CAMERALOOKHOLD.
   * Hotbar spells and items cast on the cursor target while held.
   * No longer requires a Mouseover Cast modifier key in WoW options.
* Raid and Party frame navigation updates.
   * Solo UNITNAVUP and UNITNAVDOWN now target yourself first.
      * Cycles friendly targets once a friendly target is selected.
   * Various fixes and improvements.
* Blizzard's GamepadMode (Forever) updates.
   * Added new GamepadMode bindings.
      * TOGGLEPINGSYSTEM: Opens the ping wheel while held.
      * INTERACTSOFTTARGET: Interacts with soft targets (no auto-attack).
      * GAMEPADLEFTTARGETMODIFIER / GAMEPADRIGHTTARGETMODIFIER:
         * Enables GamepadMode stick targeting (friendly/hostile).
   * Improved combat recovery and Edit Mode sync with GamepadMode.
   * Improved hiding of Blizzard's GamepadMode action bars.
* Hotbar Edit Mode improvements.
   * Added a button legend footer for Hotbar, Page, and Back/Exit binds.
   * Fixed equipment set display and closing Edit Mode on combat.
* Configuration UI and localization updates.

## Crosshotbar-1.0.29-release
* Added the OFL font Michroma for bar text.
* Added TOGGLEAUTORUN action binding.
* Added Hotbar edit feature to edit the hotbars.
   * The default binding is updated to trigger + start button with the EDITMODE binding action.
      * This feature allows the controller to reposition hotbar buttons like FFXIV.
      * Saved configs will need to add EDITMODE manually, as the addon does not override user saves.
* Range indication changes.
   * Changed range indication to dim out-of-range buttons.
   * Modified Hotkey positioning to a center cluster mirroring FFXIV positioning.
   * Added a red dot range indicator in the opposite position from the Hotkey.
* Reworked configuration UI to avoid taint in Forever's GamepadMode (AI helped in the refactor).
  * Added gamepad navigation to the configuration UI.
     * For gamepad bindings only.
     * Works in Retail and Forever, and is not dependent on GamepadMode.
     * Added CONFIGURATION action binding to open the configuration UI.
        * Unbound by default.
* Blizzard's GamepadMode.
  * Added sync hooks for the new hotbar EDITMODE to work with bind options for other menus like bags, spellbooks, etc.
* Notable changes.
  * Blizzard seems to have changed mouseover casting so that hidden cursors now receive the mouseover cast.
  * If you want mouseover casting, use a modifier setting in Options -> Combat -> Mouseover Cast.
     * You should still use CAMERALOOKHOLD to unhide the cursor, but you also need to add a modifier key such as Shift.
     * If mouseover casting is enabled with no modifier ("NONE"), the cast now goes through the hidden cursor.
     * I preferred the old behavior since it did not require configuring the controller (Steam) to send Shift.
     * In general, mouseover casting works best with a gyro, which currently requires Steam or another third-party tool.
     * I am still looking to see if there is a new CVar/API to better control this.

## Crosshotbar-1.0.28-release
* Updated TOC to include Forever Beta.
* Basic minimal support for Forever GamepadMode (Alpha).
   * Added ability to hide MainActionBar under GamepadMode.
   * GamepadMode bindings OPENRADIAL and TOGGLEUIFOCUS.
* Changed unit bindings UNITNAVUP and UNITNAVDOWN outside of a party/raid.
   * Will now cycle nearest and previous friendly targets instead of player.
* Changed unit bindings UNITNAVLEFT and UNITNAVRIGHT outside of a party/raid.
   * Will now cycle nearest and previous enemy targets instead of player.
* Added auto-advance when holding the UNITNAV buttons down.
* When using mouselook, the mouse will unlock when the Game Menu is activated.
   * Failsafe in case the cameralook binding is missing.

## Crosshotbar-1.0.27-release
* Improvements to double-click hotbar expand.
   * Added expand on down presses with an attribute driver.
      * Triple-clicking the trigger is no longer required.
      * Options changed to "Enable on press" and "Enable on release".
         * "Enable on press" for new behavior.
         * "Enable on release" for old behavior.
      * Defaults changed to "Enable on press".
         * Existing saves must be modified manually.
* Improvements to moving abilities on the bar.
   * Fixed issue with drag & drop of actions.
      * Holding Shift and left-clicking on a button no longer activates the button.
   * Added feature to move to the next/previous action SET when left/right-clicking on the SET text.

## Crosshotbar-1.0.26-release
* Updated TOC for 12.1 and 12.0.7.
* Added EQOL Unit Frame support for navigation.

## Crosshotbar-1.0.25-release
* Updated TOC for 12.0.5.
* Fixed issue with group navigation when reloading in a dungeon while in combat.
* Tooltip corrections.
   * Used "extra actions" instead of "expanded actions".

## Crosshotbar-1.0.24-release
* Fixed issue where actions were only issued on release presses.
   * Changed default behavior to activate on initial button press.
   * Issue appears to have been introduced with changes to support Midnight.
   * May add UI options to select the behavior in future releases.

## Crosshotbar-1.0.23-release
* Added action binding support for the ExtraQuestButton addon.
   * Requires the ExtraQuestButton addon.
   * Allows CrossHotbar to use quest items easily.
   * A new action binding named "EXTRAQUESTBUTTON1" is available.
   * The binding will first call EXTRAACTIONBUTTON1 if visible and EXTRAQUESTBUTTON if not.
* Fixed issue where ending a drag action would rehide buttons even when the mover is active.
   * SHOWGRID events are not processed when the mover is active.
* Removed Crosshotbar from UISpecialFrames.
   * Auto-closing "edit mode" was inconsistent.
* Fixed logic with HOLDEXPAND.
   * Disabled expanding when on the backbar.

## Crosshotbar-1.0.22-release
* Fixed issue where spell alerts were removed when activating hotbars.
* Fixed issue where certain events changed hotkey text.
* Fixed issue where cooldown pulse was visible for invisible buttons.
   * Primarily seen when using Masque skins with pulse enabled.
* Initial refactor to break out larger files into smaller files.
* Added OnClick function to mover.
   * Enables move activation.
   * Unhides hidden buttons and raises strata.
   * Shows settings panel.
* Added settings panel to mover.
   * Slider to change the Crosshotbar's scale.
   * Button to open the options panel.

## Crosshotbar-1.0.21-release
* Added Masque support.
* Changed fade and strata when dragging actions or items.
* Disabled fade for expanded buttons when "double click with visual" is used.
* Fixed issue with target highlight not updating on party/raid roster change.
* Fixed issue where dragged collection items could not be dropped when using mouselook.
* Fixed issue where SET text was shown during movie playback.
* Fixed issue with incorrect paging when changing sets.

## Crosshotbar-1.0.20-release
* Updated addon SavedVariables.
   * The session configuration is maintained between logins without saving.
   * Default button assignments of PAGEONE and PAGETWO were switched.
      * Existing saved profiles will not get the new default.
   * Configuration presets have new fields to support the new options.
      * Existing saved presets should be re-saved to store the new field defaults.
* Added Interface UI to configure interfacing features.
   * Blizzard ActionBar and VehicleBar hide options.
   * Party and Raid orientation menus for unit frame traversal (left, right, up, down).
   * Unit highlight color settings for active and inactive party/raid frame targets.
   * Unit highlight size padding.
* Changed action lists for menus to retain order.
* Added SET identifier text at the bottom of the CrossHotbar.
   * Conditional paging was changed to apply only to SET 1 to mimic MainActionBar behavior.
   * SET 1 contains the pages set in the Hotbar UI with conditionals applied.
   * SETs [2-6] now have fixed assignments and are not calculated from SET 1 assignments.
   * SETs [2-6] start with pages [1,2] and end with pages [11,12].
* Updated behavior of LEFTEXPANDED and RIGHTEXPANDED to act as HOLDEXPANDED when the hotbar is active.

## Crosshotbar-1.0.19-release
* Changed unit soft targeting highlight to an unprotected frame and removed SetParent calls on unit frames.
   * This fixes an issue with secret values in Midnight PTR.

## Crosshotbar-1.0.18-release
* Updated TOC for PTR 120000.
* Added 3 additional action bindings: HOLDEXPANDED, LEFTEXPANDED, and RIGHTEXPANDED.
   * HOLDEXPANDED can be used with Steam as a method to control double-click timing.
* Added option to control double-click behavior for expanded hotbars.

## Crosshotbar-1.0.17-release
* Removed LibUIDropDownMenu and replaced it with the Blizzard Menu API.
* Reorganized action menus and tooltips.
* Added action categories.
* Removed external dependencies that were no longer used.
* Fixed possible tainting issues.

## Crosshotbar-1.0.16-release
* Changes to support Midnight beta.
* Removed LibActionButton dependencies and switched to native Blizzard button templates.
* LibActionButton option description has been changed to "Create Hotbars internally".

## Crosshotbar-1.0.15-release
* TOC Version and ID updates.

## Crosshotbar-1.0.14-release
* Version TOC updates for 11.1.

## Crosshotbar-1.0.13-release
* TOC changes for 11.0.5.

## Crosshotbar-1.0.12-release
* Added back the visual desaturation when the expanded Crosshotbar is initially activated.
* Registered both up and down presses for unit navigation to avoid CVar setting dependency. Only executes on down presses.

## Crosshotbar-1.0.11-release
* Fixed issue where unit navigation would not work for some CVar settings.
* Added ElvUI Unit Frames.

## Crosshotbar-1.0.10-release
* Improved performance of the unit frame navigator.
* Added support for Cell and Grid2 traversal.

## Crosshotbar-1.0.9-release
* Fixed previous hotbar binding where cycling was being prevented.
* Changed to only update visible Hotbars to avoid unnecessary updates.

## Crosshotbar-1.0.8-release
* Created release package for Crosshotbar.

## Crosshotbar-1.0.8-beta
* Added attribute to allow ConsolePort to skip managing CrossHotbar's hotkey text.
* Updated spell cast reticle event to wait for mouse release prior to updating CVars to avoid errors.
* Minor change to default controller config.

## Crosshotbar-1.0.7-beta
* Workaround for left-click cancel override during spell targeting causing execution of protected code. Defaults to the ClearTarget binding to clear spell targets.

## Crosshotbar-1.0.6-beta
* Changed fade and desaturation behavior on the main hotbars for better cooldown visibility until a UI control can be added.
* Corrected multi-modifier action behavior where a mismatch of hotbar and gamepad actions was seen when holding multiple modifier combinations together.
* Added additional mouselook control when using mouse input. Mostly used for keyboard and mouse configurations.

## Crosshotbar-1.0.5-beta
* Changes for 110000 WoW 11.0.2.
* Fixed errors within the configuration UI that prevented Crosshotbar from loading.

## Crosshotbar-1.0.4-beta
* Configuration and usability updates.

## Crosshotbar-1.0.3-beta
* Enabled preset storage and mouse mode indicator.

## Crosshotbar-1.0.2-beta
* Support for 10.2.5

## CrossHotbar-1.0.1-beta
* Initial Beta release.
