local ADDON, addon = ...
local config = addon.Config
local locale = addon.Locale

local BINDTYPE = {
   NONE = 0,
   ITEM = 1,
   SPELL = 2,
   SPELLBOOK = 3,
   EQUIP = 4,
   OUTFIT = 5,
   PICKUP = 6,
   MACRO = 7
}

addon.WXHBCrosshotbarEditBindingInfoMixin = {
}

WXHBCrosshotbarEditBindingInfoMixin = addon.WXHBCrosshotbarEditBindingInfoMixin

function WXHBCrosshotbarEditBindingInfoMixin:OnLoad()
   self.TitleBox.Title = locale.WXHB_EDIT_INFO_FRAME_TITLE
   self.TitleBox.TitleText:SetText(self.TitleBox.Title)

   local width = self.TitleBox.TitleText:GetWidth() + 36
   local height = self.TitleBox.TitleText:GetHeight() + 18
   self.TitleBox:SetSize(width, height)
   
   self.ActionName:SetText(locale.COMMON_EMPTY)   
   self.BindInstructionText:SetText(locale.WXHB_EDIT_SELECT_INFO_FRAME_TITLE)
end

function WXHBCrosshotbarEditBindingInfoMixin:OnHide()
   if not InCombatLockdown() then
      self.dialogFrame:Hide()
      ClearOverrideBindings(self)
   end
   addon.GamePad:EditMode(false)
end

local MODIFIER_ACTION_NAMES = {
   SPADL = "LEFTSHOULDER",
   SPADR = "RIGHTSHOULDER",
   PPADL = "LEFTPADDLE",
   PPADR = "RIGHTPADDLE"
}

local function FindButtonForAction(actionName)
   for _, button in ipairs(addon.GamePadButtonList) do
      local attrs = config.PadActions[button]
      if attrs and attrs.ACTION == actionName then
         return button
      end
   end
   return nil
end

local function FindActionCombo(actionName)
   for _, button in ipairs(addon.GamePadButtonList) do
      local attrs = config.PadActions[button]
      if attrs then
         if attrs.ACTION == actionName then
            return nil, false, button
         end
      end
   end
   for _, button in ipairs(addon.GamePadButtonList) do
      local attrs = config.PadActions[button]
      if attrs then
         if attrs.TRIGACTION == actionName then
            return nil, true, button
         end
      end
   end
   for _, modifier in ipairs(addon.GamePadModifierList) do
      for _, button in ipairs(addon.GamePadButtonList) do
         local attrs = config.PadActions[button]
         if attrs then
            if attrs[modifier .. "ACTION"] == actionName then
               return modifier, false, button
            elseif attrs[modifier .. "TRIGACTION"] == actionName then
               return modifier, true, button
            end
         end
      end
   end
   return nil, false, nil
end

local function FormatModifierPrefix(modifier, useTrig, trigLabel)
   local parts = {}
   if modifier then
      local modBtn = FindButtonForAction(MODIFIER_ACTION_NAMES[modifier]) or modifier
      table.insert(parts, addon:GetButtonIcon(modBtn))
   end
   if useTrig and trigLabel ~= "" then
      table.insert(parts, trigLabel)
   end
   if #parts > 0 then
      return table.concat(parts, "+") .. "+"
   end
   return ""
end

function WXHBCrosshotbarEditBindingInfoMixin:UpdateFooterLegend(isPickup)
   if not self.Footer then return end

   local items = {}

   -- Hotbar trigger buttons
   local leftHotbarBtn = FindButtonForAction("LEFTHOTBAR")
   local rightHotbarBtn = FindButtonForAction("RIGHTHOTBAR")
   local leftHotbarIcon = leftHotbarBtn and addon:GetButtonIcon(leftHotbarBtn) or ""
   local rightHotbarIcon = rightHotbarBtn and addon:GetButtonIcon(rightHotbarBtn) or ""
   local hotbarIcons = leftHotbarIcon .. rightHotbarIcon
   local trigLabel = ""
   if leftHotbarIcon ~= "" and rightHotbarIcon ~= "" then
      trigLabel = leftHotbarIcon .. "/" .. rightHotbarIcon
   else
      trigLabel = hotbarIcons
   end
   if hotbarIcons ~= "" then
      table.insert(items, hotbarIcons .. " " .. locale.WXHB_EDIT_FOOTER_HOTBARS)
   end

   -- Page switching (prefer NEXTPAGE/PREVPAGE, fall back to PAGEONE..PAGESIX)
   local nextMod, nextTrig, nextBtn = FindActionCombo("NEXTPAGE")
   local prevMod, prevTrig, prevBtn = FindActionCombo("PREVPAGE")
   if nextBtn or prevBtn then
      if nextBtn and prevBtn and nextMod == prevMod and nextTrig == prevTrig then
         local prefix = FormatModifierPrefix(nextMod, nextTrig, trigLabel)
         table.insert(items, prefix .. addon:GetButtonIcon(nextBtn) .. addon:GetButtonIcon(prevBtn) .. " " .. locale.WXHB_EDIT_FOOTER_PAGE)
      else
         local pageParts = {}
         if nextBtn then
            table.insert(pageParts, FormatModifierPrefix(nextMod, nextTrig, trigLabel) .. addon:GetButtonIcon(nextBtn))
         end
         if prevBtn then
            table.insert(pageParts, FormatModifierPrefix(prevMod, prevTrig, trigLabel) .. addon:GetButtonIcon(prevBtn))
         end
         table.insert(items, table.concat(pageParts, "/") .. " " .. locale.WXHB_EDIT_FOOTER_PAGE)
      end
   else
      local pageActions = { "PAGEONE", "PAGETWO", "PAGETHREE", "PAGEFOUR", "PAGEFIVE", "PAGESIX", "PAGESEVEN" }
      for _, act in ipairs(pageActions) do
         local pMod, pTrig, pBtn = FindActionCombo(act)
         if pBtn then
            local prefix = FormatModifierPrefix(pMod, pTrig, trigLabel)
            table.insert(items, prefix .. addon:GetButtonIcon(pBtn) .. " " .. locale.WXHB_EDIT_FOOTER_PAGE)
            break
         end
      end
   end

   if isPickup == nil then
      isPickup = addon.GamePad
         and addon.GamePad.editBinding ~= nil
         and addon.GamePad.editBinding.bindType == BINDTYPE.PICKUP
   end
   local isBlizzardBind = addon.GamePad
      and addon.GamePad.SyncBindingsFrame
      and addon.GamePad.SyncBindingsFrame:GetAttribute("active")
   local hasFaceR = config.PadActions
      and config.PadActions.FACER
      and config.PadActions.FACER.BIND
      and config.PadActions.FACER.BIND ~= ""

   -- Cancel / Back / Exit binding
   if isPickup and hasFaceR then
      table.insert(items, addon:GetButtonIcon("FACER") .. " " .. locale.COMMON_CANCEL)
   elseif isBlizzardBind then
      table.insert(items, addon:GetButtonIcon("FACER") .. " " .. locale.WXHB_EDIT_FOOTER_BACK)
   elseif hasFaceR then
      table.insert(items, addon:GetButtonIcon("FACER") .. " " .. locale.WXHB_EDIT_FOOTER_EXIT)
   else
      local exitMod, exitTrig, exitBtn = FindActionCombo("EDITMODE")
      if not exitBtn then
         exitMod, exitTrig, exitBtn = FindActionCombo("TOGGLEGAMEMENU")
      end
      if exitBtn then
         local prefix = FormatModifierPrefix(exitMod, exitTrig, trigLabel)
         table.insert(items, prefix .. addon:GetButtonIcon(exitBtn) .. " " .. locale.WXHB_EDIT_FOOTER_EXIT)
      else
         table.insert(items, "ESC " .. locale.WXHB_EDIT_FOOTER_EXIT)
      end
   end

   self.Footer:SetItems(items)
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
      self.ActionName:SetText(locale.COMMON_EMPTY)
      self.ActionIcon:SetTexCoord(0.15, 0.85, 0.15, 0.85)
      self.ActionIcon:SetTexture("Interface\\Buttons\\UI-EmptySlot")
      self.BindInstructionText:SetText(locale.WXHB_EDIT_SELECT_INFO_FRAME_TITLE)
      local tooltip = self.ActionTooltip
      tooltip:Hide()
   end
end

WXHBCrosshotbarBindingDialogMixin = {}

function WXHBCrosshotbarBindingDialogMixin:OnShow()
   if not self.regenCleanupHooked then
      self.regenCleanupHooked = true
      self:RegisterEvent("PLAYER_REGEN_ENABLED")
      self:SetScript("OnEvent", function(dlg, event)
         if event == "PLAYER_REGEN_ENABLED" and dlg.pendingClearBindings and not dlg:IsShown() then
            dlg.pendingClearBindings = nil
            ClearOverrideBindings(dlg)
         end
      end)
   end
   self.pendingClearBindings = nil
   if not InCombatLockdown() then
      addon.GamePad:UpdateActionBarFocusedState(false)
      SetOverrideBindingClick(self, true, config.PadActions.FACED.BIND, self.btn1:GetName())
      SetOverrideBindingClick(self, true, config.PadActions.FACER.BIND, self.btn2:GetName())
   end
end

function WXHBCrosshotbarBindingDialogMixin:OnHide()
   if InCombatLockdown() then
      self.pendingClearBindings = true
   else
      self.pendingClearBindings = nil
      addon.GamePad:UpdateActionBarFocusedState()
      ClearOverrideBindings(self)
   end
end

addon.GamePadEditMixin = {
   editBinding = nil
}

local GamePadEditMixin = addon.GamePadEditMixin

function GamePadEditMixin:ConfigEditMode()
   if self.EditCancelFrame and not InCombatLockdown() then
      ClearOverrideBindings(self.EditCancelFrame)
      self.EditCancelFrame:SetAttribute("hasBindings", false)
      self.EditCancelFrame:SetAttribute("cancelKey", config.PadActions.FACER.BIND or "")
      if self.EditCancelFrame:GetAttribute("active") then
         self:Execute([[
            if self:GetAttribute("FocusState") and self:GetAttribute("UpdateModuleBindings") then
               self:RunAttribute("UpdateModuleBindings", true)
            end
         ]])
      end
   end
   if WXHBCrosshotbarBindingInfoFrame then
      WXHBCrosshotbarBindingInfoFrame:UpdateFooterLegend()
   end
end

function GamePadEditMixin:CreateEditCancelFrame()
   local cancelBtn = CreateFrame("Button", ADDON .. "EditCancelPickupButton", self)
   cancelBtn:RegisterForClicks("LeftButtonUp")
   cancelBtn:SetScript("OnClick", function()
      self:CancelEditPickup()
   end)
   cancelBtn:Hide()
   self.EditCancelButton = cancelBtn

   local frame = CreateFrame("Frame", ADDON .. "EditCancelBindingsFrame", self, "SecureHandlerStateTemplate")
   frame:SetAttribute("active", false)
   frame:SetAttribute("hasBindings", false)
   frame:SetAttribute("cancelKey", "")
   frame:SetAttribute("cancelButton", cancelBtn:GetName())
   frame:SetAttribute("SetActionBindings", [[
      local modname = ...
      local active = self:GetAttribute("active")
      local hasBindings = self:GetAttribute("hasBindings")
      if active and modname == "" and not PlayerInCombat() then
         local key = self:GetAttribute("cancelKey")
         local buttonName = self:GetAttribute("cancelButton")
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
   frame:SetAttribute("_onstate-combat", [[
      if newstate == 1 then
         self:SetAttribute("active", false)
         if self:GetAttribute("hasBindings") then
            self:ClearBindings()
            self:SetAttribute("hasBindings", false)
         end
      end
   ]])
   RegisterStateDriver(frame, "combat", "[combat] 1; 0")

   self.EditCancelFrame = frame
   SecureHandlerSetFrameRef(self, "EditCancelFrame", frame)
   addon:RegisterBindingModule(frame, 95)
end

function GamePadEditMixin:SetEditCancelActive(enable)
   if self.EditCancelFrame and not InCombatLockdown() then
      local active = enable and true or false
      if self.EditCancelFrame:GetAttribute("active") == active then
         return
      end
      self.EditCancelFrame:SetAttribute("active", active)
      if not active then
         ClearOverrideBindings(self.EditCancelFrame)
         self.EditCancelFrame:SetAttribute("hasBindings", false)
      end
      self:Execute([[
         if self:GetAttribute("FocusState") and self:GetAttribute("UpdateModuleBindings") then
            self:RunAttribute("UpdateModuleBindings", true)
         end
      ]])
   end
end

function GamePadEditMixin:UpdateEditCancelActive(isPickup)
   local inEditMode = self:GetAttribute("EditMode") and true or false
   if isPickup == nil then
      isPickup = self.editBinding ~= nil and self.editBinding.bindType == BINDTYPE.PICKUP
   end
   local isBlizzardBind = self.SyncBindingsFrame and self.SyncBindingsFrame:GetAttribute("active")
   self:SetEditCancelActive(inEditMode and (isPickup or not isBlizzardBind))
end

function GamePadEditMixin:CancelEditPickup()
   if InCombatLockdown() then
      return
   end
   if self.editBinding and self.editBinding.bindType == BINDTYPE.PICKUP then
      ClearCursor()
      self.editBinding = nil
      self:GPPlaySound(851)
      self:SetEditIcon(nil)
   elseif self:GetAttribute("EditMode") then
      self:GPPlaySound(851)
      self:EditMode(false)
   end
end

function GamePadEditMixin:AddEditHandlers()
   self:SetAttribute("EditMode", false)
   self:CreateEditCancelFrame()
end

function GamePadEditMixin:EditMode(enable)
   if not InCombatLockdown() then
      if enable == nil then
         enable = not self:GetAttribute("EditMode")         
      end
      if enable then
         self:SetAttribute("EditMode", true)
         self.editBinding = nil
         addon.Crosshotbar:SetEditMode(true)
         if CrossHotbarQuickPanel and CrossHotbarQuickPanel:IsShown() then
            CrossHotbarQuickPanel:Hide()
         end
         self:SetEditSyncActive(true)
         self:UpdateEditCancelActive()
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
         WXHBCrosshotbarBindingInfoFrame:UpdateFooterLegend()
         WXHBCrosshotbarBindingInfoFrame:Show()
         
      else
         self:SetAttribute("EditMode", false)
         self.editBinding = nil
         self:SetEditCancelActive(false)
         self:SetEditSyncActive(false)
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
         WXHBCrosshotbarBindingInfoFrame:Hide()
         addon.Crosshotbar:SetEditMode(false)
         ClearCursor()
      end
   end
end

function GamePadEditMixin:SetEditIcon(bindingInfo)
   local isPickup = bindingInfo ~= nil and bindingInfo.bindType == BINDTYPE.PICKUP
   self:UpdateEditCancelActive(isPickup)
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
   WXHBCrosshotbarBindingInfoFrame:UpdateFooterLegend(isPickup)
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
                     self.editBinding = nil
                     self:SetEditIcon(nil)
                  else                     
                     self:ConfirmDialog (
                        locale.WXHB_EDIT_DELETE_CONFIRM,
                        locale.COMMON_DELETE,
                        function()
                           PickupAction(slotID)
                           ClearCursor()
                           self.editBinding = nil
                           self:SetEditIcon(nil)
                        end,
                        locale.COMMON_CANCEL,
                        function()
                           ClearCursor()
                           self.editBinding = nil
                           self:SetEditIcon(nil)
                        end
                     )
                     
                  end
               end
            else
               if GetCursorInfo() then
                  PlaceAction(slotID)
                  ClearCursor()
                  self.editBinding = nil
                  self:SetEditIcon(nil)
               else
                  PickupAction(self.editBinding.slotIndex)
                  PlaceAction(slotID)
                  ClearCursor()
                  self.editBinding = nil
                  self:SetEditIcon(nil)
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

