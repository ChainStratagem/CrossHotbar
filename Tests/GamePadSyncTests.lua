local _, addon = ...
local Tests = addon.Tests
if not Tests then return end

-------------------------------------------------------------------------------
-- GamePadSync Sanity Tests
-------------------------------------------------------------------------------

local REQUIRED_SYNC_METHODS = {
   "AddSyncHandlers",
   "ConfigSyncBindings",
   "UpdateActionBarFocusedState",
   "SyncGamePadCVars",
   "IsExternalGamepadNavActive",
   "SetEditSyncActive",
   "ApplyGamepadModeBindings",
   "IsGamePadActive",
   "IsGamePadCursorActive",
   "ApplyGamePadCursorControl",
}

local FOREVER_EDIT_HOOKS = {
   "EnterEditMode",
   "BindItem",
   "BindMacro",
   "BindSpell",
   "BindSpellBookItem",
   "BindEquipmentSet",
   "BindOutfit",
}

local IGNORED_CROSSHOTBAR_FRAMES = {
   "CrossHotbarBindingInfoFrame",
   "CrossHotbarBindingDialogFrame",
   "CrossHotbarEditPaletteContainer",
   "CrossHotbarQuickPanel",
   "CrossHotbarConfigFrame",
}

-- begin: RunGamePadSyncTests helpers
local function CheckInternalWiring(T, ctx)
   local gp = addon.GamePad
   if not gp then
      T.Fail(ctx, "addon.GamePad", "not initialized")
      return nil
   end
   T.Pass(ctx, "addon.GamePad")

   local backend = gp.syncBackend
   if backend == "BLIZZARD" or backend == "CONSOLEPORT" or backend == "NONE" then
      T.Pass(ctx, "syncBackend", backend)
   else
      T.Fail(ctx, "syncBackend", "unexpected value: " .. tostring(backend))
   end

   for _, method in ipairs(REQUIRED_SYNC_METHODS) do
      T.CheckFunc(ctx, "GamePad:" .. method, gp, method)
   end

   T.CheckFrame(ctx, "SyncBindingsFrame", gp.SyncBindingsFrame, { "GetAttribute" })
   T.CheckFrame(ctx, "GamepadModeFrame", gp.GamepadModeFrame)

   local ref = gp.GetAttribute
      and (gp:GetAttribute("frameref-syncbindingsframe")
         or gp:GetAttribute("frameref-SyncBindingsFrame"))
   if ref ~= nil then
      T.Pass(ctx, "GamePad FrameRef SyncBindingsFrame", type(ref))
   else
      T.Fail(ctx, "GamePad FrameRef SyncBindingsFrame", "frameref attribute missing")
   end

   for _, frameName in ipairs(IGNORED_CROSSHOTBAR_FRAMES) do
      T.CheckFrame(ctx, frameName, _G[frameName])
   end

   return gp
end

local function CheckForeverContracts(T, ctx)
   if not addon:IsForever() then
      T.Skip(ctx, "Forever (Camelot) GamepadMode contracts", "not running on Camelot")
      return
   end

   T.CheckFunc(ctx, "InputUtil.IsGamepadUIEnabled", InputUtil, "IsGamepadUIEnabled")

   local ibm = GamepadSharedUtility and GamepadSharedUtility.InputBindingManager
   T.CheckFunc(
      ctx,
      "GamepadSharedUtility.InputBindingManager.IsOnlyCoreBindingSetActive",
      ibm,
      "IsOnlyCoreBindingSetActive"
   )

   T.CheckFrame(
      ctx,
      "GamepadMainActionBarFrame",
      GamepadMainActionBarFrame,
      { "UpdateActionBarFocusedState" }
   )

   local pageUnit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
   local changeBtn = pageUnit and pageUnit.PageTracker and pageUnit.PageTracker.ChangePageButton
   T.CheckFrame(
      ctx,
      "GamepadMainActionBarFrame.PageUnit.PageTracker.ChangePageButton",
      changeBtn,
      nil,
      true
   )

   T.CheckFrame(
      ctx,
      "GamepadActionBarEditFrame",
      GamepadActionBarEditFrame,
      FOREVER_EDIT_HOOKS
   )

   T.CheckFrame(
      ctx,
      "GamepadPersistentInputLegend",
      GamepadPersistentInputLegend,
      { "HideAllGroups", "Hide", "Show", "RefreshVisibility" }
   )

   if GAMEPAD_FACE_RIGHT then
      local btnName = "InputFunctionBindingButton_" .. GAMEPAD_FACE_RIGHT
      T.CheckFrame(ctx, btnName, _G[btnName], nil, true)
   else
      T.Fail(ctx, "GAMEPAD_FACE_RIGHT", "global missing")
   end
end

local function CheckConsolePortContracts(T, ctx, gp, opts)
   local cpSync = addon.GamePadSyncBackends and addon.GamePadSyncBackends.ConsolePort
   if not gp or not cpSync or not cpSync.IsPresent() then
      T.Skip(ctx, "ConsolePort contracts", "ConsolePort not loaded")
      return
   end

   local focusFrames = cpSync.FocusFrames
   if not focusFrames or #focusFrames == 0 then
      T.Fail(ctx, "ConsolePortSync.FocusFrames", "table missing or empty")
      return
   end

   for _, frameName in ipairs(focusFrames) do
      local frame = _G[frameName]
      local ok = false
      if frameName == "ConsolePortCursor" then
         ok = T.CheckFrame(ctx, frameName, frame, { "HookScript", "IsShown" }, true)
      elseif frame and frame.HookScript then
         ok = T.CheckFrame(ctx, frameName, frame, { "HookScript", "IsShown" })
      else
         T.Skip(ctx, frameName, "frame not loaded/instantiated yet")
      end
      if ok and gp.syncBackend == "CONSOLEPORT" then
         if gp.cpHookedFrames and gp.cpHookedFrames[frame] then
            T.Pass(ctx, frameName .. " hooked")
         else
            T.Warn(ctx, frameName .. " hooked", "frame exists but is not hooked yet")
         end
      end
   end

   T.CheckAny(ctx, "ConsolePort ignore API", {
      {
         name = "ConsolePort.RemoveInterfaceCursorFrame",
         ok = ConsolePort and type(ConsolePort.RemoveInterfaceCursorFrame) == "function",
      },
      {
         name = "ConsolePort.RemoveFrame",
         ok = ConsolePort and type(ConsolePort.RemoveFrame) == "function",
      },
      {
         name = "ConsolePort.IgnoreFrame",
         ok = ConsolePort and type(ConsolePort.IgnoreFrame) == "function",
      },
      {
         name = "ConsolePortUIHandle.RemoveFrame",
         ok = ConsolePortUIHandle and type(ConsolePortUIHandle.RemoveFrame) == "function",
      },
   }, true)
end

local context9CmdFrame = nil
local context9ClkFrame = nil

-- Probes Forever's Context-9 ClearOverrideBindings / rebind priority bug on an
-- unused key to track whether Blizzard has fixed it on future builds.
local function CheckForeverContext9Bug(T, ctx)
   if not addon:IsForever() then
      T.Skip(ctx, "Forever Context-9 override bug probe", "not running on Camelot")
      return
   end
   if InCombatLockdown() then
      T.Skip(ctx, "Forever Context-9 override bug probe", "cannot probe in combat")
      return
   end

   local used = {}
   local padActions = addon.Config and addon.Config.PadActions
   if padActions then
      for _, attrs in pairs(padActions) do
         if attrs.BIND and attrs.BIND ~= "" and attrs.BIND ~= "NONE" then
            used[attrs.BIND] = true
         end
      end
   end

   local testKey = nil
   for _, key in ipairs({ "PADPADDLE4", "PADPADDLE3", "PAD6", "PAD5" }) do
      if not used[key]
         and GetBindingAction(key, true, 0) == ""
         and GetBindingAction(key, true, 9) == "" then
         testKey = key
         break
      end
   end
   testKey = testKey or "PADPADDLE4"

   context9CmdFrame = context9CmdFrame or CreateFrame("Frame")
   context9ClkFrame = context9ClkFrame or CreateFrame("Frame")

   -- Check 1: Does ClearOverrideBindings leak/resurrect a Context-9 binding?
   SetOverrideBinding(context9CmdFrame, false, testKey, "TOGGLEPINGSYSTEM")
   ClearOverrideBindings(context9CmdFrame)
   SetOverrideBinding(context9CmdFrame, false, testKey, "INTERACTSOFTTARGET")
   local ghostC9 = GetBindingAction(testKey, true, 9) or ""
   ClearOverrideBindings(context9CmdFrame)

   -- Check 2: Does a re-bound non-priority Context-9 override beat a priority Context-0 click?
   SetOverrideBinding(context9CmdFrame, false, testKey, "OPENRADIAL")
   SetOverrideBindingClick(context9ClkFrame, true, testKey, "UIParent", "LeftButton")
   local firstC9 = GetBindingAction(testKey, true, 9) or ""
   ClearOverrideBindings(context9ClkFrame)
   ClearOverrideBindings(context9CmdFrame)

   SetOverrideBinding(context9CmdFrame, false, testKey, "OPENRADIAL")
   SetOverrideBindingClick(context9ClkFrame, true, testKey, "UIParent", "LeftButton")
   local rebindC9 = GetBindingAction(testKey, true, 9) or ""
   ClearOverrideBindings(context9ClkFrame)
   ClearOverrideBindings(context9CmdFrame)

   local hasGhostBug = (ghostC9 == "TOGGLEPINGSYSTEM")
   local hasRebindBug = (rebindC9 == "OPENRADIAL")
   local detail = string.format(
      "key=%s, ghost=[%s], first=[%s], rebind=[%s]",
      testKey, ghostC9, firstC9, rebindC9
   )

   if hasGhostBug or hasRebindBug then
      T.Pass(ctx, "Forever Context-9 override bug probe", "bug still present (" .. detail .. ")")
   else
      T.Warn(
         ctx,
         "Forever Context-9 override bug probe",
         "bug appears FIXED — workaround can be reviewed (" .. detail .. ")"
      )
   end
end
-- end: RunGamePadSyncTests helpers

local function RunGamePadSyncTests(T, ctx, opts)
   local gp = CheckInternalWiring(T, ctx)
   CheckForeverContracts(T, ctx)
   CheckForeverContext9Bug(T, ctx)
   CheckConsolePortContracts(T, ctx, gp, opts)
end

Tests:Register(
   "GamePadSync",
   "Verify GamePadSync wiring, Forever GamepadMode/Context-9, and ConsolePort frames",
   RunGamePadSyncTests
)
