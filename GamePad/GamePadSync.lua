local ADDON, addon = ...
local config = addon.Config

addon.GamePadSyncMixin = {
   GamepadModeActions = {}
}

local GamePadSyncMixin = addon.GamePadSyncMixin

local function IsAddOnLoadedSafe(name)
   if C_AddOns and C_AddOns.IsAddOnLoaded then
      return C_AddOns.IsAddOnLoaded(name) and true or false
   elseif IsAddOnLoaded then
      return IsAddOnLoaded(name) and true or false
   end
   return false
end

-- Forever (Camelot) Context-9 (GamepadModeInGameCore) bindings affected by the
-- ClearOverrideBindings/SetOverrideBinding workaround below.
local Context9Actions = {
   OPENRADIAL = true,
   TOGGLEUIFOCUS = true,
   TOGGLEPINGSYSTEM = true,
   GAMEPADLEFTTARGETMODIFIER = true,
   GAMEPADRIGHTTARGETMODIFIER = true
}

if addon:IsForever() then
   local GamepadModeActions = {
      {"OPENRADIAL", true},
      {"TOGGLEUIFOCUS", true},
      {"TOGGLEPINGSYSTEM", true},
      {"INTERACTSOFTTARGET", true},
      {"GAMEPADLEFTTARGETMODIFIER", true},
      {"GAMEPADRIGHTTARGETMODIFIER", true}
   }

   addon:ActionListAdd("GamePadActions", "CATEGORY_ACTIONS_GAMEPADMODE", GamepadModeActions, "NONE")
   addon:ActionListAdd("GamePadModifiers", "CATEGORY_ACTIONS_GAMEPADMODE", GamepadModeActions, "NONE")
   GamePadSyncMixin.GamepadModeActions = addon:ActionListToTable(GamepadModeActions)
end

function GamePadSyncMixin:AddCombatFocusHandler()
   self:SetAttribute("_onstate-combat", [[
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
   RegisterStateDriver(self, "combat", "[combat] 1; 0")
end

function GamePadSyncMixin:CreateSyncBindingsFrame()
   local frame = CreateFrame("Frame", ADDON .. "SyncBindingsFrame", self, "SecureHandlerBaseTemplate")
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
   self.SyncBindingsFrame = frame
   SecureHandlerSetFrameRef(self, "SyncBindingsFrame", frame)
   addon:RegisterBindingModule(frame, 90)
end

function GamePadSyncMixin:ConfigSyncBindings()
   if self.SyncBindingsFrame and not InCombatLockdown() then
      ClearOverrideBindings(self.SyncBindingsFrame)
      self.SyncBindingsFrame:SetAttribute("hasBindings", false)
      self.SyncBindingsFrame:SetAttribute("editCancelKey", config.PadActions.FACER.BIND or "")
      if addon:IsForever() and GAMEPAD_FACE_RIGHT then
         self.SyncBindingsFrame:SetAttribute("editCancelButton", "InputFunctionBindingButton_" .. GAMEPAD_FACE_RIGHT)
      else
         self.SyncBindingsFrame:SetAttribute("editCancelButton", "")
      end
      if self.SyncBindingsFrame:GetAttribute("active") then
         self:Execute([[
            if self:GetAttribute("FocusState") and self:GetAttribute("UpdateModuleBindings") then
               self:RunAttribute("UpdateModuleBindings", true)
            end
         ]])
      end
   end
   self:ConfigNativeBarResync()
   if self.syncBackend == "CONSOLEPORT" then
      C_Timer.After(0, function()
         if self:IsGamePadActive() then
            self:SyncGamePadCVars(true, false)
         end
      end)
   end
end

-------------------------------------------------------------------------------
-- WORKAROUND: Forever (Camelot) Native Center Bar Trigger-Release Resync (PR #4)
--
-- Active only when ActionBarHide == "NOHIDE" (Blizzard's native gamepad bar is
-- shown alongside CrossHotbar). On LT/RT release, securely bounces Blizzard's
-- native ChangePageButton forward and back so PageUnit re-checks physical
-- trigger state after Trigger + Bumper combos (pet panel / target modifiers).
-------------------------------------------------------------------------------
function GamePadSyncMixin:ConfigNativeBarResync()
   if InCombatLockdown() then return end
   if not self.LeftTriggerButton or not self.RightTriggerButton then return end

   local pageUnit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
   local pageButton = pageUnit and pageUnit.PageTracker and pageUnit.PageTracker.ChangePageButton
   local enable = addon:IsForever()
      and config.Interface and (config.Interface.ActionBarHide == "NOHIDE")
      and (pageButton ~= nil)

   if enable then
      if not self.NativeBarResyncButton then
         local resync = CreateFrame("Button", ADDON .. "NativeBarResyncButton", UIParent, "SecureActionButtonTemplate")
         resync:RegisterForClicks("AnyDown", "AnyUp")
         resync:SetAttribute("type", "click")
         resync:SetAttribute("clickbutton", pageButton)
         self.NativeBarResyncButton = resync
      end
      local name = self.NativeBarResyncButton:GetName()
      local macrotext = "/click " .. name .. " LeftButton true\n/click " .. name .. " RightButton true"
      for _, button in ipairs({ self.LeftTriggerButton, self.RightTriggerButton }) do
         button:SetAttribute("useOnKeyDown", false)
         button:SetAttribute("type", "macro")
         button:SetAttribute("macrotext", macrotext)
      end
   else
      for _, button in ipairs({ self.LeftTriggerButton, self.RightTriggerButton }) do
         button:SetAttribute("useOnKeyDown", true)
         button:SetAttribute("type", nil)
         button:SetAttribute("macrotext", nil)
      end
   end
end
-- END WORKAROUND: Forever (Camelot) Native Center Bar Trigger-Release Resync

function GamePadSyncMixin:IsBlizzardGamepadUIActive()
   return addon:IsForever()
      and InputUtil and InputUtil.IsGamepadUIEnabled
      and InputUtil.IsGamepadUIEnabled()
      and true or false
end

function GamePadSyncMixin:IsConsolePortPresent()
   return (ConsolePortCursor ~= nil
      or IsAddOnLoadedSafe("ConsolePort_Cursor")
      or IsAddOnLoadedSafe("ConsolePort"))
      and true or false
end

function GamePadSyncMixin:IsConsolePortActive()
   return self.syncBackend == "CONSOLEPORT"
      and (ConsolePortCursor ~= nil or IsAddOnLoadedSafe("ConsolePort_Cursor"))
      and true or false
end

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

GamePadSyncMixin.ConsolePortFocusFrames = CONSOLEPORT_FOCUS_FRAMES

function GamePadSyncMixin:IsConsolePortCursorShown()
   for _, frameName in ipairs(CONSOLEPORT_FOCUS_FRAMES) do
      local frame = _G[frameName]
      if frame and frame.IsShown and frame:IsShown() then
         return true
      end
   end
   return false
end

-- Returns true when an external gamepad UI navigation backend (Forever's
-- native GamepadMode UI, or ConsolePort_Cursor) owns UI/dialog navigation.
function GamePadSyncMixin:IsExternalGamepadNavActive()
   if self:IsBlizzardGamepadUIActive() then
      return true
   end
   if self:IsConsolePortActive() then
      return true
   end
   return false
end

local function IgnoreFrameInConsolePort(frame)
   if not frame then return end
   frame.ignoreNode = true
   frame.ignoreChildren = true
   if ConsolePort then
      if ConsolePort.RemoveInterfaceCursorFrame then
         pcall(ConsolePort.RemoveInterfaceCursorFrame, ConsolePort, frame)
      end
      if ConsolePort.RemoveFrame then
         pcall(ConsolePort.RemoveFrame, ConsolePort, frame)
      end
      if ConsolePort.IgnoreFrame then
         pcall(ConsolePort.IgnoreFrame, ConsolePort, frame)
      end
   end
   if ConsolePortUIHandle and ConsolePortUIHandle.RemoveFrame then
      pcall(ConsolePortUIHandle.RemoveFrame, ConsolePortUIHandle, frame)
   end
end

function GamePadSyncMixin:HookConsolePortFrames()
   self.cpHookedFrames = self.cpHookedFrames or {}
   local function HookFrame(frame)
      if not frame or self.cpHookedFrames[frame] or not frame.HookScript then
         return
      end
      self.cpHookedFrames[frame] = true
      local onChanged = function()
         if self.syncBackend == "CONSOLEPORT" and not self:IsBlizzardGamepadUIActive() then
            self:UpdateActionBarFocusedState()
         end
      end
      frame:HookScript("OnShow", onChanged)
      frame:HookScript("OnHide", onChanged)
   end

   for _, frameName in ipairs(CONSOLEPORT_FOCUS_FRAMES) do
      HookFrame(_G[frameName])
   end

   -- Keep ConsolePort's UI cursor off CrossHotbar's Edit Mode, Edit Palette,
   -- and Quick Panel frames so opening them doesn't trigger ConsolePortCursor.
   IgnoreFrameInConsolePort(CrossHotbarBindingInfoFrame)
   IgnoreFrameInConsolePort(CrossHotbarBindingDialogFrame)
   IgnoreFrameInConsolePort(CrossHotbarEditPaletteContainer)
   IgnoreFrameInConsolePort(CrossHotbarQuickPanel)
end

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

local function SyncCVarList(self, list, hasFocus, modalOpen)
   if hasFocus then
      for _, entry in ipairs(list) do
         local target = (entry.configKey and self.GamePadEnabled
            and config.GamePad and config.GamePad[entry.configKey]) or "NONE"
         if target == "" then target = "NONE" end
         local cur = GetCVar(entry.cvar)
         if cur and cur ~= "" and cur ~= target then
            self[entry.saveKey] = cur
            SetCVar(entry.cvar, target)
         end
      end
   elseif not modalOpen then
      for _, entry in ipairs(list) do
         local saved = self[entry.saveKey]
         if saved and saved ~= "" and saved ~= "NONE" then
            if GetCVar(entry.cvar) ~= saved then
               SetCVar(entry.cvar, saved)
            end
         end
      end
   end
end

function GamePadSyncMixin:SyncGamePadCVars(hasFocus, modalOpen)
   if self.syncBackend ~= "CONSOLEPORT" or self.configuringGamePad then
      return
   end

   SyncCVarList(self, GAMEPAD_MODIFIER_CVARS, hasFocus, modalOpen)

   if not self.GamePadLookEnabled or self.GamePadMouseMode
      or self.GamePadLookHold or SpellIsTargeting() then
      return
   end

   SyncCVarList(self, GAMEPAD_CLICK_CVARS, hasFocus, modalOpen)
   if hasFocus and not self.CameraLookOff and self.ApplyGamePadCursorControl then
      self:ApplyGamePadCursorControl(false)
   end
end

function GamePadSyncMixin:InitConsolePortSync()
   self:HookConsolePortFrames()

   -- Defer after login/zone-in in case ConsolePort applies click/modifier CVars late.
   local function syncCVars()
      if self.syncBackend == "CONSOLEPORT" and self:IsGamePadActive() then
         self:SyncGamePadCVars(true, false)
      end
   end
   C_Timer.After(0, syncCVars)
   C_Timer.After(1, syncCVars)

   -- ConsolePort modules can load on demand after login, and ConsolePort may
   -- apply click/modifier CVars asynchronously after reload, zoning, or config changes.
   if not self.cpEventFrame then
      local ef = CreateFrame("Frame")
      ef:RegisterEvent("ADDON_LOADED")
      ef:RegisterEvent("CVAR_UPDATE")
      ef:RegisterEvent("PLAYER_ENTERING_WORLD")
      ef:SetScript("OnEvent", function(_, event, arg1)
         if event == "CVAR_UPDATE" then
            if SYNCED_GAMEPAD_CVAR_SET[arg1]
               and self.syncBackend == "CONSOLEPORT"
               and self:IsGamePadActive() then
               self:SyncGamePadCVars(true, false)
            end
            return
         elseif event == "PLAYER_ENTERING_WORLD" then
            syncCVars()
            C_Timer.After(0, syncCVars)
            C_Timer.After(1, syncCVars)
            return
         end
         local loadedName = arg1
         if CONSOLEPORT_ADDONS[loadedName] then
            self:HookConsolePortFrames()
            self:UpdateActionBarFocusedState()
            -- Defer a frame in case ConsolePort builds the frame in its own ADDON_LOADED.
            C_Timer.After(0, function()
               self:HookConsolePortFrames()
               self:UpdateActionBarFocusedState()
            end)
         end
      end)
      self.cpEventFrame = ef
   end
end

function GamePadSyncMixin:SetEditSyncActive(enable)
   if self.SyncBindingsFrame and not InCombatLockdown() then
      local isBlizzardEditActive = enable
         and self:IsBlizzardGamepadUIActive()
         and GamepadActionBarEditFrame
         and GamepadActionBarEditFrame.activeMode ~= "INACTIVE"
      self.SyncBindingsFrame:SetAttribute("active", isBlizzardEditActive and true or false)
      if isBlizzardEditActive then
         self:Execute([[
            if self:GetAttribute("FocusState") and self:GetAttribute("UpdateModuleBindings") then
               self:RunAttribute("UpdateModuleBindings", true)
            end
         ]])
      else
         ClearOverrideBindings(self.SyncBindingsFrame)
         self.SyncBindingsFrame:SetAttribute("hasBindings", false)
      end
   end
end

-------------------------------------------------------------------------------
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
-------------------------------------------------------------------------------

function GamePadSyncMixin:InitGamepadModeBindings()
   self.GamepadModeFrame = CreateFrame("Frame", ADDON .. "GamepadModeFrame", self)
   self.GamepadModeBindings = {}
   self.GamepadModeBindingsInit = false
end

function GamePadSyncMixin:ApplyGamepadModeBindings(newBindings)
   if not self.GamepadModeFrame then return end

   local needsClear = false
   local needsReload = false

   for bind, action in pairs(self.GamepadModeBindings) do
      if newBindings[bind] ~= action then
         needsClear = true
         if Context9Actions[action] then
            needsReload = true
         end
      end
   end

   for bind, action in pairs(newBindings) do
      if self.GamepadModeBindings[bind] ~= action and Context9Actions[action] then
         needsReload = true
      end
   end

   if needsClear then
      ClearOverrideBindings(self.GamepadModeFrame)
      self.GamepadModeBindings = {}
   end

   for bind, action in pairs(newBindings) do
      if self.GamepadModeBindings[bind] ~= action then
         SetOverrideBinding(self.GamepadModeFrame, false, bind, action)
         self.GamepadModeBindings[bind] = action
      end
   end

   if self.GamepadModeBindingsInit then
      if needsReload then
         addon.Events:TriggerEvent("RELOAD_REQUIRED")
      end
   else
      self.GamepadModeBindingsInit = true
   end
end

-- Hidden diagnostic (invoked via "/chb test sync") to check if Blizzard has
-- fixed Forever's Context-9 ClearOverrideBindings / rebind bug on future builds.
function GamePadSyncMixin:TestContext9Bug()
   if not addon:IsForever() then
      print("CrossHotbar: Context-9 sync test only applies to WoW Forever.")
      return
   end
   if InCombatLockdown() then
      print("CrossHotbar: Cannot run sync test in combat.")
      return
   end

   local used = {}
   if config.PadActions then
      for _, attrs in pairs(config.PadActions) do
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

   local fCmd = CreateFrame("Frame")
   local fClk = CreateFrame("Frame")

   -- Check 1: Does ClearOverrideBindings leak/resurrect a Context-9 binding?
   SetOverrideBinding(fCmd, false, testKey, "TOGGLEPINGSYSTEM")
   ClearOverrideBindings(fCmd)
   SetOverrideBinding(fCmd, false, testKey, "INTERACTSOFTTARGET")
   local ghostC9 = GetBindingAction(testKey, true, 9) or ""
   ClearOverrideBindings(fCmd)

   -- Check 2: Does a re-bound non-priority Context-9 override beat a priority Context-0 click?
   SetOverrideBinding(fCmd, false, testKey, "OPENRADIAL")
   SetOverrideBindingClick(fClk, true, testKey, "UIParent", "LeftButton")
   local firstC9 = GetBindingAction(testKey, true, 9) or ""
   ClearOverrideBindings(fClk)
   ClearOverrideBindings(fCmd)

   SetOverrideBinding(fCmd, false, testKey, "OPENRADIAL")
   SetOverrideBindingClick(fClk, true, testKey, "UIParent", "LeftButton")
   local rebindC9 = GetBindingAction(testKey, true, 9) or ""
   ClearOverrideBindings(fClk)
   ClearOverrideBindings(fCmd)

   local hasGhostBug = (ghostC9 == "TOGGLEPINGSYSTEM")
   local hasRebindBug = (rebindC9 == "OPENRADIAL")

   if hasGhostBug or hasRebindBug then
      print(string.format(
         "|cffff5555CrossHotbar: Forever Context-9 bug is STILL PRESENT|r (key=%s, ghost=[%s], first=[%s], rebind=[%s])",
         testKey, ghostC9, firstC9, rebindC9
      ))
   else
      print(string.format(
         "|cff00ff00CrossHotbar: Forever Context-9 bug appears FIXED!|r (key=%s, ghost=[%s], first=[%s], rebind=[%s])",
         testKey, ghostC9, firstC9, rebindC9
      ))
   end
end

-- END WORKAROUND: Forever (Camelot) Context-9 Override Binding Bug
-------------------------------------------------------------------------------

function GamePadSyncMixin:AddSyncHandlers()
   self:InitGamepadModeBindings()
   self:CreateSyncBindingsFrame()
   self:AddCombatFocusHandler()

   local hasBlizzardSync = addon:IsForever()
      and GamepadSharedUtility
      and GamepadMainActionBarFrame
      and GamepadMainActionBarFrame.UpdateActionBarFocusedState

   -- Forever native GamepadMode takes highest priority over ConsolePort.
   if hasBlizzardSync and (self:IsBlizzardGamepadUIActive() or not self:IsConsolePortPresent()) then
      self.syncBackend = "BLIZZARD"
      -- Taints
      -- GamepadSharedUtility.InputBindingManager:BindToCoreBindingActive(function(_, ...) self:UpdateActionBarFocusedState(...) end)

      hooksecurefunc(GamepadMainActionBarFrame, "UpdateActionBarFocusedState", function(_, ...) self:UpdateActionBarFocusedState(...) end)
      hooksecurefunc(GamepadActionBarEditFrame, "EnterEditMode", function(_, ...) self:EditMode(...) end)
      hooksecurefunc(GamepadActionBarEditFrame, "BindItem",  function(_, ...) self:BindItem(...) end)
      hooksecurefunc(GamepadActionBarEditFrame, "BindMacro", function(_, ...) self:BindMacro(...) end)
      hooksecurefunc(GamepadActionBarEditFrame, "BindSpell", function(_, ...) self:BindSpell(...) end)
      hooksecurefunc(GamepadActionBarEditFrame, "BindSpellBookItem", function(_, ...) self:BindSpellBookItem(...) end)
      hooksecurefunc(GamepadActionBarEditFrame, "BindEquipmentSet", function(_, ...) self:BindEquipmentSet(...) end)
      hooksecurefunc(GamepadActionBarEditFrame, "BindOutfit", function(_, ...) self:BindOutfit(...) end)

      -- We want the real enter and exit buttons
      -- Enter GamepadActionBarEditFrameEnterEditMode
      -- Enter GAMEPAD_FACE_TOP  "InputFunctionBindingButton_" .. key
      -- Exit GAMEPAD_FACE_RIGHT "InputFunctionBindingButton_" .. key
   elseif self:IsConsolePortPresent() then
      self.syncBackend = "CONSOLEPORT"
      self:InitConsolePortSync()
   else
      self.syncBackend = "NONE"
   end

   self:UpdateActionBarFocusedState()
end

function GamePadSyncMixin:UpdateActionBarFocusedState(force)
   --print(debugstack())   
   if not InCombatLockdown() then
      local focus = true
      if force ~= nil then
         focus = force
      end
      
      local modalOpen = (CrossHotbarBindingDialogFrame and CrossHotbarBindingDialogFrame:IsShown())
         or (CrossHotbarQuickPanel and CrossHotbarQuickPanel:IsShown())

      if self.syncBackend == "BLIZZARD" then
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
            self:EditMode(false)
         end
      elseif self.syncBackend == "CONSOLEPORT" then
         if force == nil then
            focus = not self:IsConsolePortCursorShown()
         end
         if not focus and not modalOpen then
            self:EditMode(false)
         end
      end
      if focus and not modalOpen then
         self:SetAttribute("FocusState", true)
         self:Execute([[
            if self:GetAttribute('RefreshButtonState') then
               self:RunAttribute('RefreshButtonState')
            end
         ]])
      else
         self:Execute([[
            if self:GetAttribute('ResetButtonState') then
               self:RunAttribute('ResetButtonState')
            end
         ]])
         self:SetAttribute("FocusState", false)
      end
      self:SyncGamePadCVars(focus and not modalOpen, modalOpen)
      addon.Events:TriggerEvent("FOCUS_CHANGED", (focus and not modalOpen) and true or false)
   end
end

function GamePadSyncMixin:IsGamePadActive()
   local focus = self:GetAttribute("FocusState")
   return focus
end
