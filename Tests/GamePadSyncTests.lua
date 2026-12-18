local _, addon = ...
local Tests = addon.Tests
if not Tests then return end

-------------------------------------------------------------------------------
-- GamePadSync Sanity Tests
-------------------------------------------------------------------------------

local REQUIRED_SYNC_METHODS = {
   "AddSyncHandlers",
   "ConfigSyncBindings",
   "ConfigNativeBarResync",
   "UpdateActionBarFocusedState",
   "SyncGamePadCVars",
   "IsBlizzardGamepadUIActive",
   "IsConsolePortPresent",
   "IsConsolePortActive",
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
   if not gp or not gp:IsConsolePortPresent() then
      T.Skip(ctx, "ConsolePort contracts", "ConsolePort not loaded")
      return
   end

   local focusFrames = gp.ConsolePortFocusFrames
   if not focusFrames or #focusFrames == 0 then
      T.Fail(ctx, "GamePad.ConsolePortFocusFrames", "table missing or empty")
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
-- end: RunGamePadSyncTests helpers

local function RunGamePadSyncTests(T, ctx, opts)
   local gp = CheckInternalWiring(T, ctx)
   CheckForeverContracts(T, ctx)
   CheckConsolePortContracts(T, ctx, gp, opts)
end

Tests:Register(
   "GamePadSync",
   "Verify GamePadSync wiring, Forever GamepadMode hooks, and ConsolePort frames",
   RunGamePadSyncTests
)
