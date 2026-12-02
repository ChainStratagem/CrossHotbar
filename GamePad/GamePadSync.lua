local ADDON, addon = ...
local config = addon.Config

addon.GamePadSyncMixin = {
}

local GamePadSyncMixin = addon.GamePadSyncMixin

function GamePadSyncMixin:AddSyncHandlers()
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
         if GamepadSharedUtility then
            focus = GamepadSharedUtility.InputBindingManager:IsOnlyCoreBindingSetActive()
         end
         if GamepadPersistentInputLegend then
            if focus then
               GamepadPersistentInputLegend:HideAllGroups()
               GamepadPersistentInputLegend:Hide()
            else
               GamepadPersistentInputLegend:Show()
               GamepadPersistentInputLegend:RefreshVisibility()
            end
         end            
         if not focus then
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
