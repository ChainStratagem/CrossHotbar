local ADDON, addon = ...
local config = addon.Config

addon.GamePadSyncMixin = {}

local GamePadSyncMixin = addon.GamePadSyncMixin

-------------------------------------------------------------------------------
-- Forever (Camelot) Sync Backend (used by GamePadSyncMixin)
-------------------------------------------------------------------------------

-- begin: ForeverSync
local ForeverSync = {}

local GAMEPAD_MODE_ACTIONS = {}
if addon:IsForever() then
   local GamepadModeActions = {
      {"OPENRADIAL", true},
      {"TOGGLEUIFOCUS", true},
      {"TOGGLEPINGSYSTEM", true},
      {"INTERACTSOFTTARGET", true},
      {"GAMEPADLEFTTARGETMODIFIER", true},
      {"GAMEPADRIGHTTARGETMODIFIER", true},
   }

   addon:ActionListAdd(
      "GamePadActions", "CATEGORY_ACTIONS_GAMEPADMODE", GamepadModeActions, "NONE"
   )
   addon:ActionListAdd(
      "GamePadModifiers", "CATEGORY_ACTIONS_GAMEPADMODE", GamepadModeActions, "NONE"
   )
   GAMEPAD_MODE_ACTIONS = addon:ActionListToTable(GamepadModeActions)
end

local FOREVER_EDIT_HOOKS = {
   { "EnterEditMode",     "EditMode" },
   { "BindItem",          "BindItem" },
   { "BindMacro",         "BindMacro" },
   { "BindSpell",         "BindSpell" },
   { "BindSpellBookItem", "BindSpellBookItem" },
   { "BindEquipmentSet",  "BindEquipmentSet" },
   { "BindOutfit",        "BindOutfit" },
}

-- Forever (Camelot) Context-9 (GamepadModeInGameCore) bindings affected by the
-- ClearOverrideBindings/SetOverrideBinding workaround below.
local CONTEXT9_ACTIONS = {
   OPENRADIAL = true,
   TOGGLEUIFOCUS = true,
   TOGGLEPINGSYSTEM = true,
   GAMEPADLEFTTARGETMODIFIER = true,
   GAMEPADRIGHTTARGETMODIFIER = true,
}

function ForeverSync.IsGamepadModeAction(action)
   return GAMEPAD_MODE_ACTIONS[action] and true or false
end

function ForeverSync.IsActive()
   return addon:IsForever()
      and InputUtil and InputUtil.IsGamepadUIEnabled
      and InputUtil.IsGamepadUIEnabled()
      and true or false
end

function ForeverSync.HasHooks()
   return (addon:IsForever()
      and GamepadSharedUtility
      and GamepadMainActionBarFrame
      and GamepadMainActionBarFrame.UpdateActionBarFocusedState)
      and true or false
end

function ForeverSync.GetEditCancelButton()
   if addon:IsForever() and GAMEPAD_FACE_RIGHT then
      return "InputFunctionBindingButton_" .. GAMEPAD_FACE_RIGHT
   end
   return ""
end

function ForeverSync.IsEditActive()
   return ForeverSync.IsActive()
      and GamepadActionBarEditFrame
      and GamepadActionBarEditFrame.activeMode ~= "INACTIVE"
      and true or false
end

function ForeverSync.RegisterHooks(gp)
   -- Note: InputBindingManager:BindToCoreBindingActive taints; hook
   -- GamepadMainActionBarFrame.UpdateActionBarFocusedState instead.
   hooksecurefunc(
      GamepadMainActionBarFrame,
      "UpdateActionBarFocusedState",
      function(_, ...) gp:UpdateFocusState(...) end
   )
   for _, pair in ipairs(FOREVER_EDIT_HOOKS) do
      local srcMethod, dstMethod = pair[1], pair[2]
      hooksecurefunc(
         GamepadActionBarEditFrame,
         srcMethod,
         function(_, ...) gp[dstMethod](gp, ...) end
      )
   end
end

function ForeverSync.ResolveFocus(gp, focus, force, modalOpen)
   if force == nil and GamepadSharedUtility then
      focus = GamepadSharedUtility.InputBindingManager:IsOnlyCoreBindingSetActive()
   end
   if GamepadPersistentInputLegend and not modalOpen then
      if focus then
         GamepadPersistentInputLegend:HideAllGroups()
         GamepadPersistentInputLegend:Hide()
      else
         GamepadPersistentInputLegend:Show()
         GamepadPersistentInputLegend:RefreshVisibility()
      end
   end
   if not focus and not modalOpen then
      gp:EditMode(false)
   end
   return focus
end

-- WORKAROUND: Forever (Camelot) Native Center Bar Trigger-Release Resync (PR #4)
--
-- Active only when ActionBarHide == "NOHIDE" (Blizzard's native gamepad bar is
-- shown alongside CrossHotbar). On LT/RT release, securely bounces Blizzard's
-- native ChangePageButton forward and back so PageUnit re-checks physical
-- trigger state after Trigger + Bumper combos (pet panel / target modifiers).
function ForeverSync.ConfigNativeBarResync(gp)
   if InCombatLockdown() then return end
   if not gp.LeftTriggerButton or not gp.RightTriggerButton then return end

   local pageUnit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
   local pageButton = pageUnit and pageUnit.PageTracker and pageUnit.PageTracker.ChangePageButton
   local enable = addon:IsForever()
      and config.Interface and (config.Interface.ActionBarHide == "NOHIDE")
      and (pageButton ~= nil)

   if enable then
      if not gp.NativeBarResyncButton then
         local resync = CreateFrame(
            "Button", ADDON .. "NativeBarResyncButton", UIParent, "SecureActionButtonTemplate"
         )
         resync:RegisterForClicks("AnyDown", "AnyUp")
         resync:SetAttribute("type", "click")
         resync:SetAttribute("clickbutton", pageButton)
         gp.NativeBarResyncButton = resync
      end
      local name = gp.NativeBarResyncButton:GetName()
      local macrotext = "/click " .. name .. " LeftButton true\n"
         .. "/click " .. name .. " RightButton true"
      for _, button in ipairs({ gp.LeftTriggerButton, gp.RightTriggerButton }) do
         button:SetAttribute("useOnKeyDown", false)
         button:SetAttribute("type", "macro")
         button:SetAttribute("macrotext", macrotext)
      end
   else
      for _, button in ipairs({ gp.LeftTriggerButton, gp.RightTriggerButton }) do
         button:SetAttribute("useOnKeyDown", true)
         button:SetAttribute("type", nil)
         button:SetAttribute("macrotext", nil)
      end
   end
end

-- WORKAROUND: Forever (Camelot) Context-9 Override Binding Bug
--
-- In Forever, Context-9 GamepadMode actions (OPENRADIAL, TOGGLEUIFOCUS,
-- TOGGLEPINGSYSTEM, GAMEPADLEFTTARGETMODIFIER, GAMEPADRIGHTTARGETMODIFIER)
-- are not cleanly purged by ClearOverrideBindings() or SetOverrideBinding(nil):
-- re-binding the same key in-session resurrects stale Context-9 overrides so
-- they win over Context-0 priority click overrides until /reload.
--
-- Mitigation:
--   1. Isolate GamepadModeActions on a dedicated frame (GamepadModeFrame) with
--      priority=false so priority=true trigger/modifier clicks win cleanly.
--   2. Diff bindings per key so unrelated config changes (HotbarUI, etc.) never
--      clear or re-bind GamepadModeFrame.
--   3. Show a non-blocking /reload notice only when a Context-9 binding itself
--      is added, changed, or removed after initial load.
--
-- Remove this workaround section if Blizzard fixes Context-9 override clearing.
function ForeverSync.InitBindings(gp)
   gp.GamepadModeFrame = CreateFrame("Frame", ADDON .. "GamepadModeFrame", gp)
   gp.GamepadModeBindings = {}
   gp.GamepadModeBindingsInit = false
end

function ForeverSync.ApplyBindings(gp, newBindings)
   if not gp.GamepadModeFrame then return end

   local needsClear = false
   local needsReload = false

   for bind, action in pairs(gp.GamepadModeBindings) do
      if newBindings[bind] ~= action then
         needsClear = true
         if CONTEXT9_ACTIONS[action] then
            needsReload = true
         end
      end
   end

   for bind, action in pairs(newBindings) do
      if gp.GamepadModeBindings[bind] ~= action and CONTEXT9_ACTIONS[action] then
         needsReload = true
      end
   end

   if needsClear then
      ClearOverrideBindings(gp.GamepadModeFrame)
      gp.GamepadModeBindings = {}
   end

   for bind, action in pairs(newBindings) do
      if gp.GamepadModeBindings[bind] ~= action then
         SetOverrideBinding(gp.GamepadModeFrame, false, bind, action)
         gp.GamepadModeBindings[bind] = action
      end
   end

   if gp.GamepadModeBindingsInit then
      if needsReload then
         addon.Events:TriggerEvent("RELOAD_REQUIRED")
      end
   else
      gp.GamepadModeBindingsInit = true
   end
end
-- end: ForeverSync

-------------------------------------------------------------------------------
-- ConsolePort Sync Backend (used by GamePadSyncMixin)
-------------------------------------------------------------------------------

-- begin: ConsolePortSync
local ConsolePortSync = {}

-- ConsolePort modal/menu/cursor frames that should yield CrossHotbar focus
-- while shown. Keep gameplay/combat overlays (RaidCursor, UtilityToggle,
-- TargetRing, PetRing, TempAbilityFrame) out of this list.
local CONSOLEPORT_FOCUS_FRAMES = {
   "ConsolePortCursor",
   "ConsolePortSecureCursor",
   "ConsolePortConfig",
   "ConsolePortUnitMenu",
   "ConsolePortItemMenu",
   "ConsolePortSpellMenu",
   "ConsolePortQuickMenu",
   "ConsolePortMenu",
   "ConsolePortMenuRing",
   "ConsolePortKeyboard",
   "ConsolePortLootFrame",
}

local CONSOLEPORT_ADDONS = {
   ConsolePort_Cursor = true,
   ConsolePort_Config = true,
   ConsolePort_Menu = true,
   ConsolePort_Keyboard = true,
   ConsolePort_World = true,
}

local GAMEPAD_MODIFIER_CVARS = {
   { cvar = "GamePadEmulateShift", configKey = "GPShift", saveKey = "extShift" },
   { cvar = "GamePadEmulateCtrl",  configKey = "GPCtrl",  saveKey = "extCtrl" },
   { cvar = "GamePadEmulateAlt",   configKey = "GPAlt",   saveKey = "extAlt" },
}

local GAMEPAD_CLICK_CVARS = {
   { cvar = "GamePadCursorLeftClick",  saveKey = "extLeftClick" },
   { cvar = "GamePadCursorRightClick", saveKey = "extRightClick" },
}

local SYNCED_GAMEPAD_CVAR_SET = {
   GamePadEmulateShift = true,
   GamePadEmulateCtrl = true,
   GamePadEmulateAlt = true,
   GamePadCursorLeftClick = true,
   GamePadCursorRightClick = true,
}

local function IsAddOnLoadedSafe(name)
   if C_AddOns and C_AddOns.IsAddOnLoaded then
      return C_AddOns.IsAddOnLoaded(name) and true or false
   elseif IsAddOnLoaded then
      return IsAddOnLoaded(name) and true or false
   end
   return false
end

local function IgnoreFrameInConsolePort(frame, nodesOnly)
   if not frame then return end
   if frame.SetAttribute and not InCombatLockdown() then
      frame:SetAttribute("nodeignore", true)
   end
   if nodesOnly then return end
   if ConsolePort and ConsolePort.RemoveInterfaceCursorFrame then
      pcall(ConsolePort.RemoveInterfaceCursorFrame, ConsolePort, frame)
   end
end

-- ConsolePort frames (notably ConsolePortCursor and ConsolePortKeyboard) can
-- briefly call Show() and immediately Hide() in the same frame while scanning
-- for navigable UI nodes (e.g. right after combat ends or chat/LFG updates).
-- Calling UpdateFocusState() synchronously in OnShow would run ResetButtonState
-- and drop any physically held trigger to idle (triggerstate = 4). Coalesce
-- OnShow/OnHide onto the next frame and skip the update if focus didn't change.
local function ScheduleFocusUpdate(gp)
   if gp.cpFocusUpdatePending then
      return
   end
   gp.cpFocusUpdatePending = true
   C_Timer.After(0, function()
      gp.cpFocusUpdatePending = nil
      if ForeverSync.IsActive() or InCombatLockdown() then
         return
      end
      local wantFocus = not ConsolePortSync.IsCursorShown()
      if wantFocus == (gp:HasFocus() and true or false) then
         return
      end
      gp:UpdateFocusState()
   end)
end

local function HookFocusFrame(gp, frame)
   if not frame or gp.cpHookedFrames[frame] or not frame.HookScript then
      return
   end
   gp.cpHookedFrames[frame] = true
   local onChanged = function()
      if not ForeverSync.IsActive() then
         ScheduleFocusUpdate(gp)
      end
   end
   frame:HookScript("OnShow", onChanged)
   frame:HookScript("OnHide", onChanged)
end

local function SyncCVarList(gp, list, hasFocus, modalOpen)
   if hasFocus then
      for _, entry in ipairs(list) do
         local target = (entry.configKey and gp.GamePadEnabled
            and config.GamePad and config.GamePad[entry.configKey]) or "NONE"
         if target == "" then target = "NONE" end
         local cur = GetCVar(entry.cvar)
         if cur and cur ~= "" and cur ~= target then
            gp[entry.saveKey] = cur
            SetCVar(entry.cvar, target)
         end
      end
   elseif not modalOpen then
      for _, entry in ipairs(list) do
         local saved = gp[entry.saveKey]
         if saved and saved ~= "" and saved ~= "NONE" then
            if GetCVar(entry.cvar) ~= saved then
               SetCVar(entry.cvar, saved)
            end
         end
      end
   end
end

function ConsolePortSync.IsPresent()
   return (ConsolePortCursor ~= nil
      or IsAddOnLoadedSafe("ConsolePort_Cursor")
      or IsAddOnLoadedSafe("ConsolePort"))
      and true or false
end

function ConsolePortSync.IsActive()
   return (ConsolePortCursor ~= nil or IsAddOnLoadedSafe("ConsolePort_Cursor"))
      and true or false
end

function ConsolePortSync.IsCursorShown()
   for _, frameName in ipairs(CONSOLEPORT_FOCUS_FRAMES) do
      local frame = _G[frameName]
      if frame and frame.IsShown and frame:IsShown() then
         return true
      end
   end
   return false
end

function ConsolePortSync.HookFrames(gp)
   gp.cpHookedFrames = gp.cpHookedFrames or {}
   for _, frameName in ipairs(CONSOLEPORT_FOCUS_FRAMES) do
      HookFocusFrame(gp, _G[frameName])
   end

   -- Keep ConsolePort's UI cursor off CrossHotbar's Edit Mode, Edit Palette,
   -- and Quick Panel frames so opening them doesn't trigger ConsolePortCursor.
   IgnoreFrameInConsolePort(CrossHotbarBindingInfoFrame)
   IgnoreFrameInConsolePort(CrossHotbarBindingDialogFrame)
   IgnoreFrameInConsolePort(CrossHotbarEditPaletteContainer)
   IgnoreFrameInConsolePort(CrossHotbarQuickPanel)
   -- Embedded inside Blizzard's SettingsPanel: skip inner controls only so
   -- ConsolePort's cursor stays on SettingsPanel's sidebar.
   IgnoreFrameInConsolePort(addon.ConfigUI and addon.ConfigUI.ConfigFrame, true)
end

function ConsolePortSync.SyncCVars(gp, hasFocus, modalOpen)
   if gp.configuringGamePad then
      return
   end

   SyncCVarList(gp, GAMEPAD_MODIFIER_CVARS, hasFocus, modalOpen)

   if not gp.GamePadLookEnabled or gp.GamePadMouseMode
      or gp.GamePadLookHold or SpellIsTargeting() then
      return
   end

   SyncCVarList(gp, GAMEPAD_CLICK_CVARS, hasFocus, modalOpen)
   if hasFocus and not gp.CameraLookOff and gp.ApplyGamePadCursorControl then
      gp:ApplyGamePadCursorControl(false)
   end
end

-- WORKAROUND: ConsolePort Layers LEVEL_BASE Override Conflict
--
-- ConsolePort's Controller/Layers.lua mirrors WoW's saved gamepad bindings at
-- LEVEL_BASE (priority = false). Because equal-priority overrides resolve
-- last-applied-wins, ConsolePort overwrites CrossHotbar's priority = false
-- base actions on delayed login/reload and when ConsolePortCursor closes
-- (Layers:ReleaseAll).
--
-- Mitigation:
--   Mirror CrossHotbar's base unmodified actions on a dedicated frame
--   (CPBaseFrame) at priority = true at the bottom of the priority = true
--   stack. Because it is only updated on config changes (deferred until
--   focus returns if applied while a ConsolePort menu is open), ConsolePort's
--   NAV/MODAL layers (priority = true) cleanly stack on top when they open,
--   unclaimed keys like PADFORWARD (TOGGLEGAMEMENU) keep working to close
--   menus, and CrossHotbar's own priority = true layers stack on top via
--   UpdateModuleBindings/RefreshButtonState.
--
-- Remove this workaround section if ConsolePort adds a LEVEL_BASE opt-out.
local function FlushCPBaseBindings(gp)
   if not gp.cpBaseFrame or InCombatLockdown() then
      return
   end
   gp.cpBaseDirty = nil
   ClearOverrideBindings(gp.cpBaseFrame)
   if gp.cpBaseBindings then
      for bind, action in pairs(gp.cpBaseBindings) do
         SetOverrideBinding(gp.cpBaseFrame, true, bind, action)
      end
   end
end

function ConsolePortSync.ApplyBaseBindings(gp, baseBindings)
   gp.cpBaseBindings = baseBindings
   if gp:HasFocus() then
      FlushCPBaseBindings(gp)
   else
      gp.cpBaseDirty = true
   end
end

function ConsolePortSync.FlushPendingBaseBindings(gp)
   if gp.cpBaseDirty then
      FlushCPBaseBindings(gp)
   end
end

function ConsolePortSync.DeferCVarSync(gp)
   C_Timer.After(0, function()
      if gp:HasFocus() then
         ConsolePortSync.SyncCVars(gp, true, false)
      end
   end)
end

function ConsolePortSync.Init(gp)
   if not gp.cpBaseFrame then
      gp.cpBaseFrame = CreateFrame("Frame", ADDON .. "CPBaseFrame", gp)
   end
   ConsolePortSync.HookFrames(gp)

   -- ConsolePort modules can load on demand after login, and ConsolePort may
   -- update click/modifier CVars on zone-in or after config changes.
   if not gp.cpEventFrame then
      local ef = CreateFrame("Frame")
      ef:RegisterEvent("ADDON_LOADED")
      ef:RegisterEvent("CVAR_UPDATE")
      ef:RegisterEvent("PLAYER_ENTERING_WORLD")
      ef:SetScript("OnEvent", function(_, event, arg1)
         if event == "CVAR_UPDATE" then
            if SYNCED_GAMEPAD_CVAR_SET[arg1] and gp:HasFocus() then
               ConsolePortSync.SyncCVars(gp, true, false)
            end
            return
         elseif event == "PLAYER_ENTERING_WORLD" then
            if gp:HasFocus() then
               ConsolePortSync.SyncCVars(gp, true, false)
            end
            return
         end
         local loadedName = arg1
         if CONSOLEPORT_ADDONS[loadedName] then
            ConsolePortSync.HookFrames(gp)
            gp:UpdateFocusState()
            -- Defer a frame in case ConsolePort builds the frame in its own ADDON_LOADED.
            C_Timer.After(0, function()
               ConsolePortSync.HookFrames(gp)
               gp:UpdateFocusState()
            end)
         end
      end)
      gp.cpEventFrame = ef
   end
end

function ConsolePortSync.ResolveFocus(gp, focus, force, modalOpen)
   if force == nil then
      focus = not ConsolePortSync.IsCursorShown()
   end
   if not focus and not modalOpen then
      gp:EditMode(false)
   end
   return focus
end
-- end: ConsolePortSync

--@debug@
addon.TestExports = addon.TestExports or {}
addon.TestExports.GamePadSync = {
   ConsolePortPresent = ConsolePortSync.IsPresent,
   ConsolePortFocusFrames = CONSOLEPORT_FOCUS_FRAMES,
}
--@end-debug@

-------------------------------------------------------------------------------
-- Backend-Agnostic GamePadSyncMixin
-------------------------------------------------------------------------------

-- begin: AddSyncHandlers helpers
local function AddCombatFocusHandler(gp)
   gp:SetAttribute("_onstate-combat", [[
      if newstate == 1 then
         local syncFrame = self:GetFrameRef("SyncBindingsFrame")
         if syncFrame and syncFrame:GetAttribute("active") then
            syncFrame:SetAttribute("active", false)
            if syncFrame:GetAttribute("hasBindings") then
               syncFrame:ClearBindings()
               syncFrame:SetAttribute("hasBindings", false)
            end
         end
         if not self:GetAttribute("FocusState") then
            self:SetAttribute("FocusState", true)
            if self:GetAttribute("RefreshButtonState") then
               self:RunAttribute("RefreshButtonState")
            end
         end
      end
   ]])
   RegisterStateDriver(gp, "combat", "[combat] 1; 0")
end

local function CreateSyncBindingsFrame(gp)
   local frame = CreateFrame(
      "Frame", ADDON .. "SyncBindingsFrame", gp, "SecureHandlerBaseTemplate"
   )
   frame:SetAttribute("active", false)
   frame:SetAttribute("hasBindings", false)
   frame:SetAttribute("editCancelKey", "")
   frame:SetAttribute("editCancelButton", "")
   frame:SetAttribute("SetActionBindings", [[
      local modname = ...
      local active = self:GetAttribute("active")
      local hasBindings = self:GetAttribute("hasBindings")
      if active and modname == "" then
         local key = self:GetAttribute("editCancelKey")
         local buttonName = self:GetAttribute("editCancelButton")
         if key and key ~= "" and buttonName and buttonName ~= "" then
            self:SetBindingClick(true, key, buttonName, "LeftButton")
            self:SetAttribute("hasBindings", true)
            return
         end
      end
      if hasBindings then
         self:ClearBindings()
         self:SetAttribute("hasBindings", false)
      end
   ]])
   gp.SyncBindingsFrame = frame
   SecureHandlerSetFrameRef(gp, "SyncBindingsFrame", frame)
   addon:RegisterBindingModule(frame, 90)
end
-- end: AddSyncHandlers helpers

function GamePadSyncMixin:AddSyncHandlers()
   ForeverSync.InitBindings(self)
   CreateSyncBindingsFrame(self)
   AddCombatFocusHandler(self)

   -- Forever native GamepadMode takes highest priority over ConsolePort.
   if ForeverSync.HasHooks()
      and (ForeverSync.IsActive() or not ConsolePortSync.IsPresent())
   then
      self.syncBackend = "BLIZZARD"
      ForeverSync.RegisterHooks(self)
   elseif ConsolePortSync.IsPresent() then
      self.syncBackend = "CONSOLEPORT"
      ConsolePortSync.Init(self)
   else
      self.syncBackend = "NONE"
   end

   self:UpdateFocusState()
end

-- begin: ModuleBindings helpers
-- Used by: ConfigSyncBindings, SetEditSyncActive
local function RefreshModuleBindings(gp)
   gp:Execute([[
      if self:GetAttribute("FocusState") and self:GetAttribute("UpdateModuleBindings") then
         self:RunAttribute("UpdateModuleBindings", true)
      end
   ]])
end
-- end: ModuleBindings helpers

-- begin: ConfigSyncBindings helpers
local function RefreshButtonState(gp)
   gp:Execute([[
      if self:GetAttribute("FocusState") and self:GetAttribute("RefreshButtonState") then
         self:RunAttribute("RefreshButtonState")
      end
   ]])
end

local function CollectSyncBaseBindings(gp)
   local gamepadModeBindings = {}
   local baseActionBindings = {}
   if not gp.Actions or not config.PadActions then
      return gamepadModeBindings, baseActionBindings
   end
   for _, attributes in pairs(config.PadActions) do
      local bind = attributes.BIND
      local action = attributes.ACTION
      if bind and bind ~= "" and bind ~= "NONE" then
         if ForeverSync.IsGamepadModeAction(action) then
            gamepadModeBindings[bind] = action
         elseif gp.Actions[action] then
            baseActionBindings[bind] = action
         end
      end
   end
   return gamepadModeBindings, baseActionBindings
end
-- end: ConfigSyncBindings helpers

function GamePadSyncMixin:ConfigSyncBindings()
   local gamepadModeBindings, baseActionBindings = CollectSyncBaseBindings(self)
   ForeverSync.ApplyBindings(self, gamepadModeBindings)

   local needsModuleRefresh = false
   local needsButtonRefresh = false
   if self.SyncBindingsFrame and not InCombatLockdown() then
      ClearOverrideBindings(self.SyncBindingsFrame)
      self.SyncBindingsFrame:SetAttribute("hasBindings", false)
      self.SyncBindingsFrame:SetAttribute("editCancelKey", config.PadActions.FACER.BIND or "")
      self.SyncBindingsFrame:SetAttribute(
         "editCancelButton", ForeverSync.GetEditCancelButton()
      )
      if self.SyncBindingsFrame:GetAttribute("active") then
         needsModuleRefresh = true
      end
   end

   if self.syncBackend == "BLIZZARD" then
      ForeverSync.ConfigNativeBarResync(self)
   elseif self.syncBackend == "CONSOLEPORT" then
      ConsolePortSync.ApplyBaseBindings(self, baseActionBindings)
      ConsolePortSync.DeferCVarSync(self)
      if self:HasFocus() then
         needsButtonRefresh = true
      end
   end

   if not InCombatLockdown() then
      if needsButtonRefresh then
         RefreshButtonState(self)
      elseif needsModuleRefresh then
         RefreshModuleBindings(self)
      end
   end
end

function GamePadSyncMixin:SetEditSyncActive(enable)
   if self.SyncBindingsFrame and not InCombatLockdown() then
      local isEditActive = enable
         and self.syncBackend == "BLIZZARD"
         and ForeverSync.IsEditActive()
      self.SyncBindingsFrame:SetAttribute("active", isEditActive and true or false)
      if isEditActive then
         RefreshModuleBindings(self)
      elseif self.SyncBindingsFrame:GetAttribute("hasBindings") then
         ClearOverrideBindings(self.SyncBindingsFrame)
         self.SyncBindingsFrame:SetAttribute("hasBindings", false)
      end
   end
end

function GamePadSyncMixin:IsEditSyncActive()
   return self.SyncBindingsFrame
      and self.SyncBindingsFrame:GetAttribute("active")
      and true or false
end

-- Returns true when an external gamepad UI navigation backend (Forever's
-- native GamepadMode UI, or ConsolePort_Cursor) owns UI/dialog navigation.
function GamePadSyncMixin:HasExternalNav()
   if self.syncBackend == "BLIZZARD" then
      return ForeverSync.IsActive()
   elseif self.syncBackend == "CONSOLEPORT" then
      return ConsolePortSync.IsActive()
   end
   return false
end

function GamePadSyncMixin:UpdateFocusState(force)
   if InCombatLockdown() then
      if force == true and self.syncBackend == "CONSOLEPORT" then
         ConsolePortSync.SyncCVars(self, true, false)
      end
      return
   end

   local focus = true
   if force ~= nil then
      focus = force
   end

   local modalOpen = (CrossHotbarBindingDialogFrame and CrossHotbarBindingDialogFrame:IsShown())
      or (CrossHotbarQuickPanel and CrossHotbarQuickPanel:IsShown())

   if self.syncBackend == "BLIZZARD" then
      focus = ForeverSync.ResolveFocus(self, focus, force, modalOpen)
   elseif self.syncBackend == "CONSOLEPORT" then
      focus = ConsolePortSync.ResolveFocus(self, focus, force, modalOpen)
   end

   local activeFocus = (focus and not modalOpen) and true or false
   if activeFocus and self.syncBackend == "CONSOLEPORT" then
      ConsolePortSync.FlushPendingBaseBindings(self)
   end
   if activeFocus then
      self:SetAttribute("FocusState", true)
      self:Execute([[
         if self:GetAttribute('RefreshButtonState') then
            self:RunAttribute('RefreshButtonState')
         end
      ]])
   else
      self:SetAttribute("FocusState", false)
      self:Execute([[
         if self:GetAttribute('ResetButtonState') then
            self:RunAttribute('ResetButtonState')
         end
      ]])
   end
   if self.syncBackend == "CONSOLEPORT" then
      ConsolePortSync.SyncCVars(self, activeFocus, modalOpen)
   end
   addon.Events:TriggerEvent("FOCUS_CHANGED", activeFocus)
end

function GamePadSyncMixin:HasFocus()
   local focus = self:GetAttribute("FocusState")
   return focus
end
