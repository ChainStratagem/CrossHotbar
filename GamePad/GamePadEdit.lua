local ADDON, addon = ...
local config = addon.Config
local locale = addon.Locale

local BINDTYPE = {
   NONE = 0,
   ITEM = 1,
   SPELL = 2,
   SPELLBOOK = 3,
   EQUIPMENT = 4,
   OUTFIT = 5,
   PICKUP = 6
}

addon.WXHBCrosshotbarEditBindingInfoMixin = {
}

WXHBCrosshotbarEditBindingInfoMixin = addon.WXHBCrosshotbarEditBindingInfoMixin

function WXHBCrosshotbarEditBindingInfoMixin:OnLoad()
   self.TitleBox.Title = locale.WXHB_EDIT_INFO_FRAME_TITLE
   self.TitleBox.TitleText:SetText(self.TitleBox.Title)

   local width = self.TitleBox.TitleText:GetWidth() + 60
   local height = self.TitleBox.TitleText:GetHeight() + 34
   self.TitleBox:SetSize(width, height)
   
   self.ActionName:SetText("Empty")   
   self.BindInstructionText:SetText(locale.WXHB_EDIT_SELECT_INFO_FRAME_TITLE)

   tinsert(UISpecialFrames, self:GetName())
   self:RegisterEvent("PLAYER_REGEN_DISABLED")
end

function WXHBCrosshotbarEditBindingInfoMixin:OnHide()
   if not InCombatLockdown() then
      self.dialogFrame:Hide()
      ClearOverrideBindings(self)
   end
   addon.GamePad:EditMode(false)
end

function WXHBCrosshotbarEditBindingInfoMixin:OnEvent()
   if event == "PLAYER_REGEN_DISABLED" and self:IsShown() then
      self:Hide()
   end
end

function WXHBCrosshotbarEditBindingInfoMixin:UpdateActionDisplay(text, name, subname, iconTexture, tooltipSetterFunc, ...)
   if name ~= nil and iconTexture ~= nil then
      local actionName = name
      if subname then
         actionName =  actionName .. " " .. subname
      end
      
      self.BindInstructionText:SetText(text)
      
      self.ActionName:SetText(actionName)
      self.ActionIcon:SetTexCoord(0, 1, 0, 1) 
      self.ActionIcon:SetTexture(iconTexture)
      
      local tooltip = self.ActionTooltip
      tooltip:SetOwner(self, "ANCHOR_NONE")
      tooltip:ClearLines()
      if (tooltipSetterFunc) then
         tooltipSetterFunc(tooltip, ...)
         tooltip:Show()
         tooltip:ClearAllPoints()
         tooltip:SetPoint("TOP", self, "BOTTOM", 5, -15)
      else
         tooltip:Hide()
      end    
   else
      self.ActionName:SetText("Empty")
      self.ActionIcon:SetTexCoord(0.15, 0.85, 0.15, 0.85)
      self.ActionIcon:SetTexture("Interface\\Buttons\\UI-EmptySlot")
      self.BindInstructionText:SetText(locale.WXHB_EDIT_SELECT_INFO_FRAME_TITLE)
      local tooltip = self.ActionTooltip
      tooltip:Hide()
   end
end

WXHBCrosshotbarBindingDialogMixin = {}

function WXHBCrosshotbarBindingDialogMixin:OnLoad()
   self:OnBackdropLoaded()
   tinsert(UISpecialFrames, self:GetName())
   self:RegisterEvent("PLAYER_REGEN_DISABLED")
end

function WXHBCrosshotbarBindingDialogMixin:OnShow()
   if not InCombatLockdown() then
      addon.GamePad:UpdateActionBarFocusedState(false)
      SetOverrideBindingClick(self, true, config.PadActions.FACED.BIND, self.btn1:GetName())
      SetOverrideBindingClick(self, true, config.PadActions.FACER.BIND, self.btn2:GetName())
   end
end

function WXHBCrosshotbarBindingDialogMixin:OnHide()
   if not InCombatLockdown() then
      addon.GamePad:UpdateActionBarFocusedState(true)
      ClearOverrideBindings(self)
   end
end

function WXHBCrosshotbarBindingDialogMixin:OnEvent()
   if event == "PLAYER_REGEN_DISABLED" and self:IsShown() then
      self:Hide()
   end
end

addon.GamePadEditMixin = {
   editBinding = nil
}

local GamePadEditMixin = addon.GamePadEditMixin

function GamePadEditMixin:ConfigEditMode()
   self:SetAttribute("CH_EDITMODECANCEL", config.PadActions.FACER.BIND)
end

function GamePadEditMixin:AddEditHandlers()
   self:SetAttribute("EditMode", false)
end

function GamePadEditMixin:EditMode(enable)
   if not InCombatLockdown() then
      if enable == nil then
         enable = not self:GetAttribute("EditMode")         
      end
      if enable then
         self:SetAttribute("EditMode", true)
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
         WXHBCrosshotbarBindingInfoFrame:Show()
         addon.Crosshotbar:SetEditMode(true)
         
      else
         self:SetAttribute("EditMode", false)
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
         WXHBCrosshotbarBindingInfoFrame:Hide()
         addon.Crosshotbar:SetEditMode(false)
         self.editBinding = nil
         ClearCursor()
      end
   end
end

function GamePadEditMixin:SetEditIcon(bindingInfo)
   if bindingInfo then
      if bindingInfo.bindType == BINDTYPE.ITEM then
         local itemActionName, _, _, _, _, _, _, _, _, itemActionTexture = C_Item.GetItemInfo(bindingInfo.itemID)
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                             itemActionName,
                                                             nil,
                                                             itemActionTexture,
                                                             GameTooltip.SetItemByID,
                                                             bindingInfo.itemID)
      elseif bindingInfo.bindType == BINDTYPE.MACRO then
	local macroName, macroActionTexture = GetMacroInfo(bindingInfo.macroIndex)
        WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                            macroName,
                                                            nil,
                                                            macroActionTexture)  
      elseif bindingInfo.bindType == BINDTYPE.SPELL then
	local spellInfo = C_Spell.GetSpellInfo(bindingInfo.spellID)
        local subname = C_Spell.GetSpellSubtext(bindingInfo.spellID)
        WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                            spellInfo.name,
                                                            subname,
                                                            spellInfo.iconID,
                                                            GameTooltip.SetSpellByID,
                                                            bindingInfo.spellID)
      elseif bindingInfo.bindType == BINDTYPE.SPELLBOOK then
         local spellBookItemInfo = C_SpellBook.GetSpellBookItemInfo(bindingInfo.slotIndex, bindingInfo.spellBank)
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                             spellBookItemInfo.name,
                                                             spellBookItemInfo.subName,
                                                             spellBookItemInfo.iconID,
                                                             GameTooltip.SetSpellBookItem,
                                                             bindingInfo.slotIndex,
                                                             bindingInfo.spellBank)
      elseif bindingInfo.bindType == BINDTYPE.EQUIP then
	local name, iconID = C_EquipmentSet.GetEquipmentSetInfo(bindingInfo.setID)
	self:UpdateActionDisplay(name, iconFileID, GameTooltip.SetEquipmentSet, bindingInfo.setID)
        WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                            name,
                                                            nil,
                                                            iconID,
                                                            GameTooltip.SetEquipmentSet,
                                                            bindingInfo.setID)
      elseif bindingInfo.bindType == BINDTYPE.OUTFIT then
         if bindingInfo.outfitID == 0 then
            local spellInfo = C_Spell.GetSpellInfo(Constants.TransmogOutfitDataConsts.CLEAR_TRANSMOG_OUTFIT_MANUAL_SPELL_ID)
            WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                                spellInfo.name,
                                                                nil,
                                                                spellInfo.iconID,
                                                                GameTooltip.SetOutfit,
                                                                bindingInfo.outfitID)
         else
            local outfitInfo = C_TransmogOutfitInfo.GetOutfitInfo(bindingInfo.outfitID)
            WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                                outfitInfo.name,
                                                                nil,
                                                                outfitInfo.icon,
                                                                GameTooltip.SetOutfit,
                                                                bindingInfo.outfitID)
         end
      elseif bindingInfo.bindType == BINDTYPE.PICKUP then
         local icon = C_ActionBar.GetActionTexture(bindingInfo.slotIndex)
         local actionType, id, subType = GetActionInfo(bindingInfo.slotIndex)
         
         local name = nil
         local subname = nil
         local tooltipFunc = nil
         
         if actionType == "spell" then
            tooltipFunc = GameTooltip.SetSpellByID
            local spellInfo = C_Spell.GetSpellInfo(id)
            if spellInfo then
               name = spellInfo.name
               subname = C_Spell.GetSpellSubtext(id)
            end
         elseif actionType == "macro" then
            name = GetActionText(bindingInfo.slotIndex)
         elseif actionType == "item" then
            tooltipFunc = GameTooltip.SetItemByID
            name = C_Item.GetItemInfo(id)
         elseif actionType == "equipmentset" then
            tooltipFunc = GameTooltip.SetEquipmentSet
            name = id 
         end

         self:GPPlaySound(1186)
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_PICKUP_INFO_FRAME_TITLE,
                                                             name, subname, icon, tooltipFunc, id)
      else
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
      end
   else
      WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
   end
end

function GamePadEditMixin:BindItem(itemID)
   if not InCombatLockdown() then
      self:EditMode(true)
      self.editBinding = {
         bindType = BINDTYPE.ITEM,
         itemID = itemID,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindMacro(macroIndex)
   if not InCombatLockdown() then
      self:EditMode(true)
      self.editBinding = {
         bindType = BINDTYPE.MACRO,
         macroIndex = macroIndex,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindSpell(spellID)
   if not InCombatLockdown() then
      self:EditMode(true)
      self.editBinding = {
         bindType = BINDTYPE.SPELL,
         spellID = spellID,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindSpellBookItem(slotIndex, spellBank)
   if not InCombatLockdown() then
      self:EditMode(true)
      self.editBinding = {
         bindType = BINDTYPE.SPELLBOOK,
         slotIndex = slotIndex,
         spellBank = spellBank
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindEquipmentSet(setID)
   if not InCombatLockdown() then
      self:EditMode(true)
      self.editBinding = {
         bindType = BINDTYPE.EQUIP,
         setID = setID,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindOutfit(outfitID)
   if not InCombatLockdown() then
      self:EditMode(true)
      self.editBinding = {
         bindType = BINDTYPE.OUTFIT,
         outfitID = outfitID,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:ConfirmDialog(message, confirmText, onConfirm, cancelText, onCancel)
   if InCombatLockdown() then
      return
   end

   local dialog = WXHBCrosshotbarBindingDialogFrame
   
   local text1 = string.format('%s %s', GetBindingText(config.PadActions.FACED.BIND .. addon.Config.Hotbar.HKEYType, 'KEY_ABBR_'), confirmText or YES)
   local text2 = string.format('%s %s', GetBindingText(config.PadActions.FACER.BIND .. addon.Config.Hotbar.HKEYType, 'KEY_ABBR_'), cancelText or CANCEL)

   dialog.text:SetText(message)
   dialog.btn1:SetText(text1)
   dialog.btn2:SetText(text2)

   dialog.btn1:SetScript("OnClick", function()
      dialog:Hide()
      if onConfirm then
         onConfirm()
      end
   end)

   dialog.btn2:SetScript("OnClick", function()
      dialog:Hide()
      if onCancel then
         onCancel()
      end
   end)

   if not WXHBCrosshotbarBindingInfoFrame:IsShown() then
      WXHBCrosshotbarBindingInfoFrame:Show()
   end
   dialog:Show()
   self:GPPlaySound(850)
end

function GamePadEditMixin:EditBinding(slotID)
   if not InCombatLockdown() then
      if self.editBinding then
         if self.editBinding.bindType == BINDTYPE.ITEM then
            C_Item.PickupItem(self.editBinding.itemID)
            if HasAction(slotID) then
               self.editBinding = {
                  bindType = BINDTYPE.PICKUP,
                  slotIndex = slotID
               }
               self:SetEditIcon(self.editBinding)
            else
               self.editBinding = nil
               self:SetEditIcon(nil)
            end
            PlaceAction(slotID)
         elseif self.editBinding.bindType == BINDTYPE.MACRO then
            PickupMacro(self.editBinding.macroIndex)
            if HasAction(slotID) then
               self.editBinding = {
                  bindType = BINDTYPE.PICKUP,
                  slotIndex = slotID
               }
               self:SetEditIcon(self.editBinding)
            else
               self.editBinding = nil
               self:SetEditIcon(nil)
            end
            PlaceAction(slotID)
         elseif self.editBinding.bindType == BINDTYPE.SPELL then
            C_Spell.PickupSpell(self.editBinding.spellID)
            if HasAction(slotID) then
               self.editBinding = {
                  bindType = BINDTYPE.PICKUP,
                  slotIndex = slotID
               }
               self:SetEditIcon(self.editBinding)
            else
               self.editBinding = nil
               self:SetEditIcon(nil)
            end
            PlaceAction(slotID)
         elseif self.editBinding.bindType == BINDTYPE.SPELLBOOK then
            C_SpellBook.PickupSpellBookItem(self.editBinding.slotIndex, self.editBinding.spellBank)
            if HasAction(slotID) then
               self.editBinding = {
                  bindType = BINDTYPE.PICKUP,
                  slotIndex = slotID
               }
               self:SetEditIcon(self.editBinding)
            else
               self.editBinding = nil
               self:SetEditIcon(nil)
            end
            PlaceAction(slotID)
         elseif self.editBinding.bindType == BINDTYPE.EQUIP then
            C_EquipmentSet.PickupEquipmentSet(self.editBinding.setID)
            if HasAction(slotID) then
               self.editBinding = {
                  bindType = BINDTYPE.PICKUP,
                  slotIndex = slotID
               }
               self:SetEditIcon(self.editBinding)
            else
               self.editBinding = nil
               self:SetEditIcon(nil)
            end
            PlaceAction(slotID)
         elseif self.editBinding.bindType == BINDTYPE.OUTFIT then
            C_TransmogOutfitInfo.PickupOutfit(self.editBinding.outfitID)
            if HasAction(slotID) then
               self.editBinding = {
                  bindType = BINDTYPE.PICKUP,
                  slotIndex = slotID
               }
               self:SetEditIcon(self.editBinding)
            else
               self.editBinding = nil
               self:SetEditIcon(nil)
            end
            PlaceAction(slotID)
         elseif self.editBinding.bindType == BINDTYPE.PICKUP then
            if HasAction(slotID) then
               if GetCursorInfo() then
                  self.editBinding.slotIndex = slotID
                  self:SetEditIcon(self.editBinding)
                  PlaceAction(slotID)
               else
                  if slotID ~= self.editBinding.slotIndex then
                     PickupAction(self.editBinding.slotIndex)
                     PlaceAction(slotID)
                     PlaceAction(self.editBinding.slotIndex)
                     ClearCursor()
                     self:SetEditIcon(nil)
                     self.editBinding = nil
                  else                     
                     self:ConfirmDialog (
                        "Delete the selected action?",
                        "Delete",
                        function()
                           PickupAction(slotID)
                           ClearCursor()
                           self:SetEditIcon(nil)
                           self.editBinding = nil
                        end,
                        "Cancel",
                        function()
                           ClearCursor()
                           self:SetEditIcon(nil)
                           self.editBinding = nil
                        end
                     )
                     
                  end
               end
            else
               if GetCursorInfo() then
                  PlaceAction(slotID)
                  ClearCursor()
                  self:SetEditIcon(nil)
                  self.editBinding = nil
               else
                  PickupAction(self.editBinding.slotIndex)
                  PlaceAction(slotID)
                  ClearCursor()
                  self:SetEditIcon(nil)
                  self.editBinding = nil
               end
            end
         end
      else 
         if HasAction(slotID) then
            self.editBinding = {
               bindType = BINDTYPE.PICKUP,
               slotIndex = slotID
            }
            self:SetEditIcon(self.editBinding)
         end
      end
   end
end

