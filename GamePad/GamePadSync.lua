local ADDON, addon = ...
local config = addon.Config

if WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then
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
   if addon.GamePadActionsMixin and addon.GamePadActionsMixin.Actions then
      for key, value in pairs(addon:ActionListToTable(GamepadModeActions)) do
         addon.GamePadActionsMixin.Actions[key] = value
      end
   end
end

addon.GamePadSyncMixin = {
}

local GamePadSyncMixin = addon.GamePadSyncMixin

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
      if WOW_PROJECT_ID == WOW_PROJECT_CAMELOT and GAMEPAD_FACE_RIGHT then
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
end

function GamePadSyncMixin:SetEditSyncActive(enable)
   if self.SyncBindingsFrame and not InCombatLockdown() then
      local isBlizzardEditActive = enable
         and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
         and InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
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

function GamePadSyncMixin:AddSyncHandlers()
   self:CreateSyncBindingsFrame()
   self:AddCombatFocusHandler()
   self:UpdateActionBarFocusedState()
   if WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then
      if GamepadSharedUtility and
         GamepadMainActionBarFrame and
         GamepadMainActionBarFrame.UpdateActionBarFocusedState then
         -- Taints
         -- GamepadSharedUtility.InputBindingManager:BindToCoreBindingActive(function(_, ...) self:UpdateActionBarFocusedState(...) end);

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
      end
   end
end

function GamePadSyncMixin:UpdateActionBarFocusedState(force)
   --print(debugstack())   
   if not InCombatLockdown() then
      local focus = true
      if force ~= nil then
         focus = force
      end
      
      if WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then
         if force == nil and GamepadSharedUtility then
            focus = GamepadSharedUtility.InputBindingManager:IsOnlyCoreBindingSetActive()
         end
         if GamepadPersistentInputLegend and not WXHBCrosshotbarBindingDialogFrame:IsShown() then
            if focus then
               GamepadPersistentInputLegend:HideAllGroups()
               GamepadPersistentInputLegend:Hide()
            else
               GamepadPersistentInputLegend:Show()
               GamepadPersistentInputLegend:RefreshVisibility()
            end
         end            
         if not focus and not WXHBCrosshotbarBindingDialogFrame:IsShown() then
            self:EditMode(false)
         end
      end
      if focus and not WXHBCrosshotbarBindingDialogFrame:IsShown() then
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
   end
end

function GamePadSyncMixin:IsGamePadActive()
   local focus = self:GetAttribute("FocusState")
   return focus;
end
