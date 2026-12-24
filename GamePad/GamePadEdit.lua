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

addon.GamePadEditMixin = {
   editBinding = nil
}

local GamePadEditMixin = addon.GamePadEditMixin

local function SanitizeEditBind(slotKey)
   local slot = config.PadActions and config.PadActions[slotKey]
   local bind = slot and slot.BIND
   if not bind or bind == "" or bind == "NONE" then
      return ""
   end
   return bind
end

function GamePadEditMixin:ConfigEditMode()
   if self.EditCancelFrame and not InCombatLockdown() then
      ClearOverrideBindings(self.EditCancelFrame)
      self.EditCancelFrame:SetAttribute("hasBindings", false)
      self.EditCancelFrame:SetAttribute("cancelKey", SanitizeEditBind("FACER"))
      self.EditCancelFrame:SetAttribute("toggleKey", SanitizeEditBind("FACEU"))
      self.EditCancelFrame:SetAttribute("pickKey",   SanitizeEditBind("FACED"))
      self.EditCancelFrame:SetAttribute("tabKey",    SanitizeEditBind("FACEL"))
      self.EditCancelFrame:SetAttribute("upKey",     SanitizeEditBind("DPADU"))
      self.EditCancelFrame:SetAttribute("downKey",   SanitizeEditBind("DPADD"))
      self.EditCancelFrame:SetAttribute("leftKey",   SanitizeEditBind("DPADL"))
      self.EditCancelFrame:SetAttribute("rightKey",  SanitizeEditBind("DPADR"))
      if self.EditCancelFrame:GetAttribute("active") then
         self:Execute([[
            if self:GetAttribute("FocusState") and self:GetAttribute("UpdateModuleBindings") then
               self:RunAttribute("UpdateModuleBindings", true)
            end
         ]])
      end
   end
   if CrossHotbarBindingInfoFrame then
      CrossHotbarBindingInfoFrame:UpdateFooterLegend()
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

   local toggleBtn = CreateFrame("Button", ADDON .. "EditPaletteToggleButton", self)
   toggleBtn:RegisterForClicks("AnyDown")
   toggleBtn:SetScript("OnClick", function()
      if addon.EditPalette then
         addon.EditPalette:Toggle()
      end
   end)
   toggleBtn:Hide()
   self.EditPaletteToggleButton = toggleBtn

   local paletteActionBtn = CreateFrame("Button", ADDON .. "EditPaletteActionButton", self)
   paletteActionBtn:RegisterForClicks("AnyDown")
   paletteActionBtn:SetScript("OnClick", function(_, mouseBtn)
      if not addon.EditPalette then return end
      if mouseBtn == "LeftButton" then
         addon.EditPalette:PickFocused()
      elseif mouseBtn == "RightButton" then
         addon.EditPalette:CycleTab(1)
      end
   end)
   paletteActionBtn:Hide()
   self.EditPaletteActionButton = paletteActionBtn

   -- Use a dedicated Button per direction so rocking across two D-Pad directions
   -- cannot share a single Button's pushed state and drop an AnyUp release event.
   local function CreatePaletteDirButton(suffix, dx, dy)
      local btn = CreateFrame("Button", ADDON .. "EditPalette" .. suffix .. "Button", self)
      btn:RegisterForClicks("AnyDown", "AnyUp")
      btn:SetScript("OnClick", function(_, _, down)
         if not addon.EditPalette then return end
         if down then
            addon.EditPalette:Move(dx, dy)
            addon.EditPalette:StartMoveRepeat(dx, dy)
         else
            addon.EditPalette:StopMoveRepeat(dx, dy)
         end
      end)
      btn:Hide()
      return btn
   end

   local paletteUpBtn    = CreatePaletteDirButton("Up",     0, -1)
   local paletteDownBtn  = CreatePaletteDirButton("Down",   0,  1)
   local paletteLeftBtn  = CreatePaletteDirButton("Left",  -1,  0)
   local paletteRightBtn = CreatePaletteDirButton("Right",  1,  0)
   self.EditPaletteDirButtons = {
      up = paletteUpBtn,
      down = paletteDownBtn,
      left = paletteLeftBtn,
      right = paletteRightBtn,
   }

   local frame = CreateFrame("Frame", ADDON .. "EditCancelBindingsFrame", self, "SecureHandlerStateTemplate")
   frame:SetAttribute("active", false)
   frame:SetAttribute("paletteOpen", false)
   frame:SetAttribute("paletteAllowed", false)
   frame:SetAttribute("hasBindings", false)
   frame:SetAttribute("cancelKey", "")
   frame:SetAttribute("toggleKey", "")
   frame:SetAttribute("pickKey", "")
   frame:SetAttribute("tabKey", "")
   frame:SetAttribute("upKey", "")
   frame:SetAttribute("downKey", "")
   frame:SetAttribute("leftKey", "")
   frame:SetAttribute("rightKey", "")
   frame:SetAttribute("cancelButton", cancelBtn:GetName())
   frame:SetAttribute("toggleButton", toggleBtn:GetName())
   frame:SetAttribute("paletteActionButton", paletteActionBtn:GetName())
   frame:SetAttribute("paletteUpButton",     paletteUpBtn:GetName())
   frame:SetAttribute("paletteDownButton",   paletteDownBtn:GetName())
   frame:SetAttribute("paletteLeftButton",   paletteLeftBtn:GetName())
   frame:SetAttribute("paletteRightButton",  paletteRightBtn:GetName())
   frame:SetAttribute("SetActionBindings", [[
      local modname = ...
      local active = self:GetAttribute("active")
      local hasBindings = self:GetAttribute("hasBindings")
      if hasBindings then
         self:ClearBindings()
         self:SetAttribute("hasBindings", false)
      end
      if active and modname == "" and not PlayerInCombat() then
         local bound = false
         local key = self:GetAttribute("cancelKey")
         local buttonName = self:GetAttribute("cancelButton")
         if key and key ~= "" and buttonName and buttonName ~= "" then
            self:SetBindingClick(true, key, buttonName, "LeftButton")
            bound = true
         end
         if self:GetAttribute("paletteAllowed") then
            local toggleKey = self:GetAttribute("toggleKey")
            local toggleBtn = self:GetAttribute("toggleButton")
            if toggleKey and toggleKey ~= "" and toggleBtn and toggleBtn ~= "" then
               self:SetBindingClick(true, toggleKey, toggleBtn, "LeftButton")
               bound = true
            end
            if self:GetAttribute("paletteOpen") then
               local actionBtn = self:GetAttribute("paletteActionButton")
               local upBtn     = self:GetAttribute("paletteUpButton")
               local downBtn   = self:GetAttribute("paletteDownButton")
               local leftBtn   = self:GetAttribute("paletteLeftButton")
               local rightBtn  = self:GetAttribute("paletteRightButton")
               local pickKey = self:GetAttribute("pickKey")
               local tabKey = self:GetAttribute("tabKey")
               local upKey = self:GetAttribute("upKey")
               local downKey = self:GetAttribute("downKey")
               local leftKey = self:GetAttribute("leftKey")
               local rightKey = self:GetAttribute("rightKey")
               if actionBtn and actionBtn ~= "" then
                  if pickKey and pickKey ~= "" then self:SetBindingClick(true, pickKey, actionBtn, "LeftButton");  bound = true end
                  if tabKey  and tabKey  ~= "" then self:SetBindingClick(true, tabKey,  actionBtn, "RightButton"); bound = true end
               end
               if upKey    and upKey    ~= "" and upBtn    and upBtn    ~= "" then self:SetBindingClick(true, upKey,    upBtn,    "LeftButton"); bound = true end
               if downKey  and downKey  ~= "" and downBtn  and downBtn  ~= "" then self:SetBindingClick(true, downKey,  downBtn,  "LeftButton"); bound = true end
               if leftKey  and leftKey  ~= "" and leftBtn  and leftBtn  ~= "" then self:SetBindingClick(true, leftKey,  leftBtn,  "LeftButton"); bound = true end
               if rightKey and rightKey ~= "" and rightBtn and rightBtn ~= "" then self:SetBindingClick(true, rightKey, rightBtn, "LeftButton"); bound = true end
            end
         end
         self:SetAttribute("hasBindings", bound)
      end
   ]])
   frame:SetAttribute("_onstate-combat", [[
      if newstate == 1 then
         self:SetAttribute("active", false)
         self:SetAttribute("paletteOpen", false)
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

function GamePadEditMixin:SetEditCancelActive(enable, paletteAllowed, paletteOpen)
   if self.EditCancelFrame and not InCombatLockdown() then
      local active = enable and true or false
      local allowPalette = (active and paletteAllowed) and true or false
      local openPalette = (allowPalette and paletteOpen) and true or false
      if self.EditCancelFrame:GetAttribute("active") == active
         and self.EditCancelFrame:GetAttribute("paletteAllowed") == allowPalette
         and self.EditCancelFrame:GetAttribute("paletteOpen") == openPalette
      then
         return
      end
      self.EditCancelFrame:SetAttribute("active", active)
      self.EditCancelFrame:SetAttribute("paletteAllowed", allowPalette)
      self.EditCancelFrame:SetAttribute("paletteOpen", openPalette)
      ClearOverrideBindings(self.EditCancelFrame)
      self.EditCancelFrame:SetAttribute("hasBindings", false)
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
      isPickup = self.editBinding ~= nil
         and (self.editBinding.bindType == BINDTYPE.PICKUP or self.editBinding.isDisplaced)
   end
   local isBlizzardBind = self:IsEditSyncActive()
   local paletteAllowed = inEditMode and not isBlizzardBind
   local paletteOpen = paletteAllowed and addon.EditPalette and addon.EditPalette:IsOpen()
   self:SetEditCancelActive(
      inEditMode and (isPickup or not isBlizzardBind), paletteAllowed, paletteOpen
   )
end

function GamePadEditMixin:CancelEditPickup()
   if InCombatLockdown() then
      return
   end
   if self.editBinding ~= nil then
      ClearCursor()
      self.editBinding = nil
      self:GPPlaySound(851)
      self:SetEditIcon(nil)
      if addon.EditPalette and addon.EditPalette:IsOpen() then
         addon.EditPalette:UpdateFocus()
      end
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
         addon.Events:TriggerEvent("EDIT_MODE_CHANGED", true)
         self:SetEditSyncActive(true)
         self:UpdateEditCancelActive()
         CrossHotbarBindingInfoFrame:UpdateActionDisplay()
         CrossHotbarBindingInfoFrame:UpdateFooterLegend()
         CrossHotbarBindingInfoFrame:Show()
         
      else
         if addon.EditPalette then
            addon.EditPalette:SetOpen(false, true)
         end
         self:SetAttribute("EditMode", false)
         self.editBinding = nil
         self:SetEditCancelActive(false)
         self:SetEditSyncActive(false)
         CrossHotbarBindingInfoFrame:UpdateActionDisplay()
         CrossHotbarBindingInfoFrame:Hide()
         addon.Crosshotbar:SetEditMode(false)
         ClearCursor()
         addon.Events:TriggerEvent("EDIT_MODE_CHANGED", false)
      end
   end
end

function GamePadEditMixin:SetEditIcon(bindingInfo)
   local isPickup = bindingInfo ~= nil
      and (bindingInfo.bindType == BINDTYPE.PICKUP or bindingInfo.isDisplaced)
   self:UpdateEditCancelActive(isPickup)
   if bindingInfo then
      if bindingInfo.bindType == BINDTYPE.ITEM then
         local itemActionName, _, _, _, _, _, _, _, _, itemActionTexture = C_Item.GetItemInfo(bindingInfo.itemID)
         CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                             itemActionName,
                                                             nil,
                                                             itemActionTexture,
                                                             GameTooltip.SetItemByID,
                                                             bindingInfo.itemID)
      elseif bindingInfo.bindType == BINDTYPE.MACRO then
         local macroName, macroActionTexture = GetMacroInfo(bindingInfo.macroIndex)
         CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                             macroName,
                                                             nil,
                                                             macroActionTexture)
      elseif bindingInfo.bindType == BINDTYPE.SPELL then
         local spellInfo = C_Spell.GetSpellInfo(bindingInfo.spellID)
         local subname = C_Spell.GetSpellSubtext(bindingInfo.spellID)
         CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                             spellInfo.name,
                                                             subname,
                                                             spellInfo.iconID,
                                                             GameTooltip.SetSpellByID,
                                                             bindingInfo.spellID)
      elseif bindingInfo.bindType == BINDTYPE.SPELLBOOK then
         local spellBookItemInfo = C_SpellBook.GetSpellBookItemInfo(bindingInfo.slotIndex, bindingInfo.spellBank)
         CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                             spellBookItemInfo.name,
                                                             spellBookItemInfo.subName,
                                                             spellBookItemInfo.iconID,
                                                             GameTooltip.SetSpellBookItem,
                                                             bindingInfo.slotIndex,
                                                             bindingInfo.spellBank)
      elseif bindingInfo.bindType == BINDTYPE.EQUIP then
         local name, iconID = C_EquipmentSet.GetEquipmentSetInfo(bindingInfo.setID)
         CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                             name,
                                                             nil,
                                                             iconID,
                                                             GameTooltip.SetEquipmentSet,
                                                             bindingInfo.setID)
      elseif bindingInfo.bindType == BINDTYPE.OUTFIT then
         if bindingInfo.outfitID == 0 then
            local spellInfo = C_Spell.GetSpellInfo(Constants.TransmogOutfitDataConsts.CLEAR_TRANSMOG_OUTFIT_MANUAL_SPELL_ID)
            CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
                                                                spellInfo.name,
                                                                nil,
                                                                spellInfo.iconID,
                                                                GameTooltip.SetOutfit,
                                                                bindingInfo.outfitID)
         else
            local outfitInfo = C_TransmogOutfitInfo.GetOutfitInfo(bindingInfo.outfitID)
            CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_ASSIGN_INFO_FRAME_TITLE,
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
         elseif actionType == "outfit" then
            tooltipFunc = GameTooltip.SetOutfit
            if id == 0 then
               local clearID = Constants
                  and Constants.TransmogOutfitDataConsts
                  and Constants.TransmogOutfitDataConsts.CLEAR_TRANSMOG_OUTFIT_MANUAL_SPELL_ID
               local spellInfo = clearID and C_Spell and C_Spell.GetSpellInfo
                  and C_Spell.GetSpellInfo(clearID)
               name = spellInfo and spellInfo.name or nil
            elseif C_TransmogOutfitInfo and C_TransmogOutfitInfo.GetOutfitInfo then
               local outfitInfo = C_TransmogOutfitInfo.GetOutfitInfo(id)
               name = outfitInfo and outfitInfo.name or nil
            end
         end

         self:GPPlaySound(1186)
         CrossHotbarBindingInfoFrame:UpdateActionDisplay(locale.WXHB_EDIT_PICKUP_INFO_FRAME_TITLE,
                                                             name, subname, icon, tooltipFunc, id)
      else
         CrossHotbarBindingInfoFrame:UpdateActionDisplay()
      end
   else
      CrossHotbarBindingInfoFrame:UpdateActionDisplay()
      if addon.EditPalette and addon.EditPalette:IsOpen() then
         addon.EditPalette:UpdateFocus()
      end
   end
   CrossHotbarBindingInfoFrame:UpdateFooterLegend(bindingInfo ~= nil)
end

function GamePadEditMixin:BindItem(itemID)
   if not InCombatLockdown() then
      ClearCursor()
      if not self:GetAttribute("EditMode") then
         self:EditMode(true)
      end
      self.editBinding = {
         bindType = BINDTYPE.ITEM,
         itemID = itemID,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindMacro(macroIndex)
   if not InCombatLockdown() then
      ClearCursor()
      if not self:GetAttribute("EditMode") then
         self:EditMode(true)
      end
      self.editBinding = {
         bindType = BINDTYPE.MACRO,
         macroIndex = macroIndex,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindSpell(spellID)
   if not InCombatLockdown() then
      ClearCursor()
      if not self:GetAttribute("EditMode") then
         self:EditMode(true)
      end
      self.editBinding = {
         bindType = BINDTYPE.SPELL,
         spellID = spellID,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindSpellBookItem(slotIndex, spellBank)
   if not InCombatLockdown() then
      ClearCursor()
      if not self:GetAttribute("EditMode") then
         self:EditMode(true)
      end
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
      ClearCursor()
      if not self:GetAttribute("EditMode") then
         self:EditMode(true)
      end
      self.editBinding = {
         bindType = BINDTYPE.EQUIP,
         setID = setID,
      }
      self:SetEditIcon(self.editBinding)
   end
end

function GamePadEditMixin:BindOutfit(outfitID)
   if not InCombatLockdown() then
      ClearCursor()
      if not self:GetAttribute("EditMode") then
         self:EditMode(true)
      end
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

   local dialog = CrossHotbarBindingDialogFrame
   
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

   if not CrossHotbarBindingInfoFrame:IsShown() then
      CrossHotbarBindingInfoFrame:Show()
   end
   dialog:Show()
   self:GPPlaySound(850)
end

-- begin: EditBinding helpers
local EditOps = {}

function EditOps.PickupBinding(binding)
   local bt = binding.bindType
   if bt == BINDTYPE.ITEM then
      C_Item.PickupItem(binding.itemID)
      return true
   elseif bt == BINDTYPE.MACRO then
      PickupMacro(binding.macroIndex)
      return true
   elseif bt == BINDTYPE.SPELL then
      C_Spell.PickupSpell(binding.spellID)
      return true
   elseif bt == BINDTYPE.SPELLBOOK then
      C_SpellBook.PickupSpellBookItem(binding.slotIndex, binding.spellBank)
      return true
   elseif bt == BINDTYPE.EQUIP then
      C_EquipmentSet.PickupEquipmentSet(binding.setID)
      return true
   elseif bt == BINDTYPE.OUTFIT then
      C_TransmogOutfitInfo.PickupOutfit(binding.outfitID)
      return true
   end
   return false
end

function EditOps.CaptureSlot(slotID)
   local actionType, id, subType = GetActionInfo(slotID)
   if actionType == "spell" and id then
      return { bindType = BINDTYPE.SPELL, spellID = id, isDisplaced = true }
   elseif actionType == "item" and id then
      return { bindType = BINDTYPE.ITEM, itemID = id, isDisplaced = true }
   elseif actionType == "macro" then
      local macroIndex = nil
      if not subType or subType == "" then
         macroIndex = id
      else
         local macroName = GetActionText(slotID)
         if macroName and macroName ~= "" then
            macroIndex = GetMacroIndexByName(macroName)
         end
      end
      if macroIndex and macroIndex > 0 then
         return { bindType = BINDTYPE.MACRO, macroIndex = macroIndex, isDisplaced = true }
      end
   elseif actionType == "equipmentset" and id then
      local setID = C_EquipmentSet and C_EquipmentSet.GetEquipmentSetID
         and C_EquipmentSet.GetEquipmentSetID(id)
      if setID then
         return { bindType = BINDTYPE.EQUIP, setID = setID, isDisplaced = true }
      end
   elseif actionType == "outfit" and id ~= nil then
      return { bindType = BINDTYPE.OUTFIT, outfitID = id, isDisplaced = true }
   end
   return nil
end

function EditOps.RestoreCursor(gp, wasCursor)
   if wasCursor or not gp.ApplyGamePadCursorControl then
      return
   end
   local function syncOff()
      if not gp.GamePadMouseMode and not gp.GamePadLookHold
         and not gp.CameraLookOff and not SpellIsTargeting()
      then
         gp:ApplyGamePadCursorControl(false)
      end
   end
   syncOff()
   C_Timer.After(0, function()
      if gp:GetAttribute("EditMode") then
         syncOff()
      end
   end)
end
-- end: EditBinding helpers

function GamePadEditMixin:EditBinding(slotID)
   if InCombatLockdown() then
      return
   end

   local wasCursor = self.IsGamePadCursorActive and self:IsGamePadCursorActive() or false

   if self.editBinding then
      if self.editBinding.bindType ~= BINDTYPE.PICKUP then
         local occupied = HasAction(slotID)
         local captured = occupied and EditOps.CaptureSlot(slotID) or nil

         if EditOps.PickupBinding(self.editBinding) then
            if occupied and not captured then
               -- Exotic slot (flyout/mount/pet): read icon before PlaceAction overwrites it
               -- and keep the displaced action on WoW's cursor until placed or cancelled.
               self.editBinding = {
                  bindType = BINDTYPE.PICKUP,
                  slotIndex = slotID
               }
               self:SetEditIcon(self.editBinding)
               PlaceAction(slotID)
            else
               PlaceAction(slotID)
               ClearCursor()
               if captured then
                  self.editBinding = captured
                  self:GPPlaySound(1186)
                  self:SetEditIcon(self.editBinding)
               else
                  self.editBinding = nil
                  self:SetEditIcon(nil)
               end
            end
            EditOps.RestoreCursor(self, wasCursor)
         end
      else
         if HasAction(slotID) then
            if GetCursorInfo() then
               self.editBinding.slotIndex = slotID
               self:SetEditIcon(self.editBinding)
               PlaceAction(slotID)
               EditOps.RestoreCursor(self, wasCursor)
            else
               if slotID ~= self.editBinding.slotIndex then
                  PickupAction(self.editBinding.slotIndex)
                  PlaceAction(slotID)
                  PlaceAction(self.editBinding.slotIndex)
                  ClearCursor()
                  self.editBinding = nil
                  self:SetEditIcon(nil)
                  EditOps.RestoreCursor(self, wasCursor)
               else
                  self:ConfirmDialog(
                     locale.WXHB_EDIT_DELETE_CONFIRM,
                     locale.COMMON_DELETE,
                     function()
                        PickupAction(slotID)
                        ClearCursor()
                        self.editBinding = nil
                        self:SetEditIcon(nil)
                        EditOps.RestoreCursor(self, wasCursor)
                     end,
                     locale.COMMON_CANCEL,
                     function()
                        ClearCursor()
                        self.editBinding = nil
                        self:SetEditIcon(nil)
                        EditOps.RestoreCursor(self, wasCursor)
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
            EditOps.RestoreCursor(self, wasCursor)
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

