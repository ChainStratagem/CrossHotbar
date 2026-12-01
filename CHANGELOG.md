# CrossHotbar Changelog

## Crosshotbar-1.0.29-release
* Added OFL Font Michroma for bar text.
* Added TOGGLEAUTORUN action binding.
* Added Hotbar edit feature to edit the hotbars.
   * The default buttons are updated to trigger/start button with binding action EDITMODE.
      * This feature allows the controller to reposition hotbar buttons like FFXIV.
      * Saved configs will need to add EDITMODE manually to there configs as the addon does not try to override users saves.
* Range indictation changes.
   * Change range indiction to dim out of range buttons.
   * Modified Hotkey positioning to a center cluster mirroring FFXIV positioning.
   * Added reddot range indicator on the oposition position from the Hotkey.
* Forever changes.
   * Mouseover behavior workarounds.
      * NOTE Forever and Retail handle mouseover differently.
         * In Retail the "Options->Combat-Mouseover cast" will only cast when the gamepad cursor is visible.
         * In Forever this option always passes the cast to the cursor hidden or not.
            * Normally CAMERALOOKHOLD toggles the cursor visibliy/control state and this is enough to mouseover casts.
            * Since Forever casts on the hidden cursor a workaround was added to enable mouseover casting when CAMERALOOKHOLD is held.
            * Forever users should have "Options->Combat-Mouseover cast" disabled to prevent casting when cursor is hidden.
               * This issue is a general issue and not an addon issue.
   * Blizzard's Gamepadmode.
      * Added sync commands for new hotbar EDTMODE to work with the bind options for other menus like bags, spellbooks, ...
      * NOTE Gamepad mode is currently buggy with addons and we need changes from Blizzard. Below are some notable ones.
         * Many UI widgets cause taint and block addon execution.
            * If you interact with the Crosshotbar settings UI in GamePadMode you need to /reload.
            * Controller navigation of the configuration UI does not work and a mouse is needed for configuration.
         * Gamepadmode ignores the ground/retical targeting gamepad CVARs so position with the stick or mouse/gyro is locked out.
            * We are stuck with GamepadModes retical targeting when Gamepadmode is enabled.
   
## Crosshotbar-1.0.28-release
* Updated toc to include forever beta.
* Basic minimal support for forever GamepadMode (Alpha)
   * Added ability to hide MainActionBar under GamepadMode.
   * GamepadMode bindings OPENRADIAL and TOGGLEUIFOCUS.
* Changed unit binding UNITNAVUP, UNITNAVDOWN outside of party/raid.
   * Will now cycle nearest and prev friendly target instead of player.
* Changed unit binding UNITNAVLEFT, UNITNAVRIGHT outside of party/raid.
   * Will now cycle nearest and prev enemy target instead of player.
* Added auto advance when holding the UNITNAV buttons down.
* When using mouselook the mouse will unlock when the gamemenu is activated.
   * Failsafe incase cameralook binding is missing.

## Crosshotbar-1.0.27-release
* Improvements to double click hotbar expand.
   * Added Expand on down presses with attribute driver.
      * Triple clicking the trigger no longer required.
      * Options changed to "Enable on press" and "Enable on release".
         * "Enable on press" for new behavior.
         * "Enable on release" for old behavior.
      * Defaults changed to "Enable on press".
         * Exisiting saves must be modified manually.
* Improvements to moving abilities on the bar.
   * Fixed issue with drag & drop of actions.
      * Holding shift and left clicking on a button no longer activates the button.
   * Added feature to move to next/prev action SET when left/right clicking on SET text.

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
   * May add UI options to select behavior in future releases.

## Crosshotbar-1.0.23-release
* Added Action binding support for addon ExtraQuestButton.
   * Requires addon ExtraQuestButton.
   * Allows Crosshotbar to use quest items easly.
   * A new action binding named "EXTRAQUESTBUTTON1" is available.
   * The binding will first call EXTRACTIONBUTTON1 if visable and EXTRAQUESTBUTTON if not.
* Fix issue where ending a drag action would rehide buttons even when mover is activated.
   * SHOWGRID events are not processed when mover is active.
* Removing Crosshotbar from UISpecialFrames.
   * Auto closing the "edit mode" was inconsitant.
* Fixed logic with HOLDEXPAND.
   * Disabled expanding when on the backbar.

## Crosshotbar-1.0.22-release
* Fixed issue were spell alerts were removed when activiting hotbars.
* Fixed issue were certain events changed hotkey text.
* Fixed issue were cooldown pulse was visible for invisible buttons.
   * Primarly seen when using Masque skins with pulse enabled.
* Initial refactor to breakout larger files into smaller files.
* Added OnClick function to mover.
   * Enables move activation.
   * Unhides hidden buttons and raises strata.
   * Shows settings panel.
* Added settings panel to mover.
   * Slider to change the Crosshotbar's scale.
   * Button to open the options panel.

## Crosshotbar-1.0.21-release
* Added Masque support.
* Changed Fade and Strata when dragging actions or items.
* Disabled fade for expanded buttons when "double click with visual" is used.
* Fixed issue with target highlight not updating on party/raid roster change.
* Fixed issue when dragging collection items could not be dropped when using mouselook.
* Fixed issue when SET text was shown during movie playback.
* Fixed issue with incorrect paging when changing sets.

## Crosshotbar-1.0.20-release
* Updated Addon SaveVariables.
   * The session configuration is maintained between logins without saving.
   * Default button assignments of PAGEONE and PAGETWO were switched.
      * Exisiting saved profiles will not get the new default.
   * Configuration presets have new fields to support the new options.
      * Exisiting saved presets should be resaved to store the new field defaults.
* Added Interface UI to configure interfacing features.
   * Blizzard ActionBar and VehicleBar Hides.
   * Party and Raid orientation menus for unit frame traversal (left, right, up, down).
   * Unit highlight color settings for active and inactive party/raid frame targets.
   * Unit highlight size padding.
* Changed action lists for menus to retain order.
* Added SET identifier text at the bottom of the CrossHotbar.
   * Conditional paging was changed to apply to only SET 1 to mimic the MainActonBar behavior.
   * SET 1 contains the pages set in the Hotbar UI with conditionals applied.
   * SETs [2-6] now have a fixed assignment and not calculated from SET 1 assignments.
   * SETs [2-6] starts pages [1,2] and ends with pages [11,12].
* Updated behavor of LEFTEXPANDED, RIGHTEXPANDED to act as HOLDEXPANDED when the hotbar is active.

## Crosshotbar-1.0.19-release
* Change unit soft targeting highlight to unprotected frame and remove set parent call to unit frame.
   * This fixes an issue with secret values in Midnight PTR.

## Crosshotbar-1.0.18-release
* Updated toc for ptr 120000
* Added 3 additional action bindings HOLDEXPANDED, LEFTEXPANDED, RIGHTEXPANDED.
   * HOLDEXPANDED and be used with steam as a method to control double click timing.
*Added option to control double click behavior for expanded hotbars.

## Crosshotbar-1.0.17-release
* Removed LibUIDropDownMenu and replaced with Blizzard Menu API.
* Reorganized action menus and tooltips.
* Added action categories.
* Removed external dependencies that were no longer used.
* Fixed possible tainting issues.

## Crosshotbar-1.0.16-release
* Changes to support Midnight beta.
* Removing libActionButton dependencies and using native Blizzard button templates.
* libActionButton option description has been changed to "Create Hotbars internally".

## Crosshotbar-1.0.15-release
* TOC Version and ID updates.

## Crosshotbar-1.0.14-release
* Version toc updates for 11.1.

## Crosshotbar-1.0.13-release
* Toc changes for 11.0.5

## Crosshotbar-1.0.12-release
* Added back the visual desaturation when the expanded Crosshotbar is initially activated.
* Registered both up and down pressed for unit navigation to avoid CVAR setting dependency. Only executing on down presses.

## Crosshotbar-1.0.11-release
* Fixed issue where unit navigation would not work for some CVAR settings.
* Added ElvUI Unit Frames.

## Crosshotbar-1.0.10-release
* Improved performance of the unit frame navigator.
* Added support for Cell and Grid2 traversal.

## Crosshotbar-1.0.9-release
* Fix to previous hotbar binding were cycling was being prevented.
* Change to only update visible Hotbars to avoid unnecessary updates.

## Crosshotbar-1.0.8-release
* Creating release package for Crosshotbar.

## Crosshotbar-1.0.8-beta
* Added attribute to allow Consoleport to skip managing Crosshotbar's hotkey text.
* Updated spell cast reticle event to wait for mouse release prior to updating cvars to avoid error.
* Minor change to default controller config.

## Crosshotbar-1.0.7-beta
* Workaround for leftclick cancel override for spell targeting causing execution of protected code. Defaulting to ClearTarget binding to clear spelltarget.

## Crosshotbar-1.0.6-beta
* Changed fade a desaturation behavior on the main hotbars for better cool down visibility until a UI control can be added.
* Corrected multi-modifier action behavior were a mismatch of hotbar and gamepad actions was seen when hold multiple modifier combinations together.
* Added additional mouse look control when using mouse import. Mostly used for keyboard and mouse configurations.

## Crosshotbar-1.0.5-beta
* Changes for 110000 WoW 11.0.2
* Fixes errors within the configuration UI which prevented Crosshotbar from loading.

## Crosshotbar-1.0.4-beta
* Configuration and usability updates.

## Crosshotbar-1.0.3-beta
* Enabled preset storage and mouse mode indicator.

## Crosshotbar-1.0.2-beta
* Support for 10.2.5

## CrossHotbar-1.0.1-beta
* Initial Beta release.
