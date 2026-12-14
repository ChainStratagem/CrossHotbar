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
   if addon.EditPalette then
      addon.EditPalette:SetOpen(false, true)
   end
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

   local paletteOpen = addon.EditPalette and addon.EditPalette:IsOpen()
   local isBlizzardBind = addon.GamePad
      and addon.GamePad.SyncBindingsFrame
      and addon.GamePad.SyncBindingsFrame:GetAttribute("active")
   local hasFaceR = config.PadActions
      and config.PadActions.FACER
      and config.PadActions.FACER.BIND
      and config.PadActions.FACER.BIND ~= ""
   local hasFaceU = config.PadActions
      and config.PadActions.FACEU
      and config.PadActions.FACEU.BIND
      and config.PadActions.FACEU.BIND ~= ""

   if paletteOpen then
      table.insert(items, addon:GetButtonIcon("FACED") .. " " .. locale.WXHB_EDIT_FOOTER_PICK)
      table.insert(items, addon:GetButtonIcon("FACEL") .. " " .. locale.WXHB_EDIT_FOOTER_CATEGORY)
      if hasFaceU then
         table.insert(items, addon:GetButtonIcon("FACEU") .. " " .. locale.WXHB_EDIT_FOOTER_HIDE_PALETTE)
      end
   elseif not isBlizzardBind and hasFaceU then
      table.insert(items, addon:GetButtonIcon("FACEU") .. " " .. locale.WXHB_EDIT_FOOTER_PALETTE)
   end

   if isPickup == nil then
      isPickup = addon.GamePad and addon.GamePad.editBinding ~= nil
   end

   -- Cancel / Back / Exit binding
   if isPickup and not isBlizzardBind and hasFaceR then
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

local COMPACT_WIDTH = 485
local COMPACT_HEIGHT = 220
local EXPANDED_WIDTH = 520
local EXPANDED_HEIGHT = 538

function WXHBCrosshotbarEditBindingInfoMixin:SetPaletteExpanded(expanded)
   self.paletteOpen = expanded and true or false
   self:ClearAllPoints()
   if self.paletteOpen then
      self:SetSize(EXPANDED_WIDTH, EXPANDED_HEIGHT)
      self:SetPoint("CENTER", 0, 95)

      self.BindInstructionText:SetFontObject(GameFontNormalLarge)
      self.BindInstructionText:SetTextColor(1, 1, 1)
      self.BindInstructionText:SetWordWrap(true)
      self.BindInstructionText:SetMaxLines(2)
      self.BindInstructionText:ClearAllPoints()
      self.BindInstructionText:SetPoint("TOPLEFT", self, "TOPLEFT", 22, -48)
      self.BindInstructionText:SetPoint("TOPRIGHT", self, "TOPRIGHT", -22, -48)
      self.BindInstructionText:SetJustifyH("CENTER")
      local curText = self.BindInstructionText:GetText()
      if curText and curText ~= "" then
         self.BindInstructionText:SetText(curText:gsub("\n", " "))
      end

      self.ActionName:SetFontObject(GameFontNormalLarge2)
      self.ActionName:SetWordWrap(false)
      self.ActionName:SetMaxLines(1)
      self.ActionName:ClearAllPoints()
      self.ActionName:SetPoint("TOPLEFT", self, "TOPLEFT", 22, -90)
      self.ActionName:SetPoint("TOPRIGHT", self, "TOPRIGHT", -22, -90)
      self.ActionName:SetJustifyH("CENTER")

      self.ActionIcon:SetSize(44, 44)
      self.ActionIcon:ClearAllPoints()
      self.ActionIcon:SetPoint("TOP", self.ActionName, "BOTTOM", 0, -6)
   else
      self:SetSize(COMPACT_WIDTH, COMPACT_HEIGHT)
      self:SetPoint("CENTER", 0, 75)

      self.BindInstructionText:SetFontObject(GameFontNormalLarge)
      self.BindInstructionText:SetTextColor(1, 1, 1)
      self.BindInstructionText:SetWordWrap(true)
      self.BindInstructionText:SetMaxLines(0)
      self.BindInstructionText:ClearAllPoints()
      self.BindInstructionText:SetPoint("TOP", self, "TOP", 0, -50)
      self.BindInstructionText:SetJustifyH("CENTER")

      self.ActionName:SetFontObject(GameFontNormalLarge2)
      self.ActionName:SetWordWrap(true)
      self.ActionName:SetMaxLines(0)
      self.ActionName:ClearAllPoints()
      self.ActionName:SetPoint("CENTER", self, "CENTER", 0, 8)
      self.ActionName:SetJustifyH("CENTER")

      self.ActionIcon:SetSize(40, 40)
      self.ActionIcon:ClearAllPoints()
      self.ActionIcon:SetPoint("TOP", self.ActionName, "BOTTOM", 0, -8)
   end
end

function WXHBCrosshotbarEditBindingInfoMixin:PositionActionTooltip()
   local tooltip = self.ActionTooltip
   if not tooltip then return end
   tooltip:Show()
   tooltip:ClearAllPoints()
   if self.paletteOpen then
      tooltip:SetPoint("TOPLEFT", self, "TOPRIGHT", 10, -40)
   else
      tooltip:SetPoint("TOP", self, "BOTTOM", 5, -15)
   end
end

function WXHBCrosshotbarEditBindingInfoMixin:HideActionTooltip()
   if self.ActionTooltip then
      self.ActionTooltip:Hide()
   end
end

function WXHBCrosshotbarEditBindingInfoMixin:UpdateActionDisplay(text, name, subname, iconTexture, tooltipSetterFunc, ...)
   if name ~= nil and iconTexture ~= nil then
      local actionName = name
      if subname then
         actionName =  actionName .. " " .. subname
      end

      local displayText = text or ""
      if self.paletteOpen then
         displayText = displayText:gsub("\n", " ")
      end
      self.BindInstructionText:SetText(displayText)
      
      self.ActionName:SetText(actionName)
      self.ActionIcon:SetTexCoord(0, 1, 0, 1) 
      self.ActionIcon:SetTexture(iconTexture)
      
      local tooltip = self.ActionTooltip
      tooltip:SetOwner(self, "ANCHOR_NONE")
      tooltip:ClearLines()
      if (tooltipSetterFunc) then
         tooltipSetterFunc(tooltip, ...)
         self:PositionActionTooltip()
      else
         self:HideActionTooltip()
      end    
   else
      self.ActionName:SetText(locale.COMMON_EMPTY)
      self.ActionIcon:SetTexCoord(0.15, 0.85, 0.15, 0.85)
      self.ActionIcon:SetTexture("Interface\\Buttons\\UI-EmptySlot")
      local emptyPrompt = locale.WXHB_EDIT_SELECT_INFO_FRAME_TITLE
      if self.paletteOpen then
         emptyPrompt = emptyPrompt:gsub("\n", " ")
      end
      self.BindInstructionText:SetText(emptyPrompt)
      self:HideActionTooltip()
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
      local kConfirm = config.PadActions and config.PadActions.FACED and config.PadActions.FACED.BIND
      local kCancel  = config.PadActions and config.PadActions.FACER and config.PadActions.FACER.BIND
      if kConfirm and kConfirm ~= "" and kConfirm ~= "NONE" then
         SetOverrideBindingClick(self, true, kConfirm, self.btn1:GetName())
      end
      if kCancel and kCancel ~= "" and kCancel ~= "NONE" then
         SetOverrideBindingClick(self, true, kCancel, self.btn2:GetName())
      end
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

   local paletteDirBtn = CreateFrame("Button", ADDON .. "EditPaletteDirButton", self)
   paletteDirBtn:RegisterForClicks("AnyDown")
   paletteDirBtn:SetScript("OnClick", function(_, mouseBtn)
      if not addon.EditPalette then return end
      if mouseBtn == "Button4" then
         addon.EditPalette:Move(0, -1)
      elseif mouseBtn == "Button5" then
         addon.EditPalette:Move(0, 1)
      elseif mouseBtn == "LeftButton" then
         addon.EditPalette:Move(-1, 0)
      elseif mouseBtn == "RightButton" then
         addon.EditPalette:Move(1, 0)
      end
   end)
   paletteDirBtn:Hide()
   self.EditPaletteDirButton = paletteDirBtn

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
   frame:SetAttribute("paletteDirButton", paletteDirBtn:GetName())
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
               local dirBtn = self:GetAttribute("paletteDirButton")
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
               if dirBtn and dirBtn ~= "" then
                  if upKey    and upKey    ~= "" then self:SetBindingClick(true, upKey,    dirBtn, "Button4");     bound = true end
                  if downKey  and downKey  ~= "" then self:SetBindingClick(true, downKey,  dirBtn, "Button5");     bound = true end
                  if leftKey  and leftKey  ~= "" then self:SetBindingClick(true, leftKey,  dirBtn, "LeftButton");  bound = true end
                  if rightKey and rightKey ~= "" then self:SetBindingClick(true, rightKey, dirBtn, "RightButton"); bound = true end
               end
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
      isPickup = self.editBinding ~= nil and self.editBinding.bindType == BINDTYPE.PICKUP
   end
   local isBlizzardBind = self.SyncBindingsFrame and self.SyncBindingsFrame:GetAttribute("active")
   local paletteAllowed = inEditMode and not isBlizzardBind
   local paletteOpen = paletteAllowed and addon.EditPalette and addon.EditPalette:IsOpen()
   self:SetEditCancelActive(inEditMode and (isPickup or not isBlizzardBind), paletteAllowed, paletteOpen)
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
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
         WXHBCrosshotbarBindingInfoFrame:UpdateFooterLegend()
         WXHBCrosshotbarBindingInfoFrame:Show()
         
      else
         if addon.EditPalette then
            addon.EditPalette:SetOpen(false, true)
         end
         self:SetAttribute("EditMode", false)
         self.editBinding = nil
         self:SetEditCancelActive(false)
         self:SetEditSyncActive(false)
         WXHBCrosshotbarBindingInfoFrame:UpdateActionDisplay()
         WXHBCrosshotbarBindingInfoFrame:Hide()
         addon.Crosshotbar:SetEditMode(false)
         ClearCursor()
         addon.Events:TriggerEvent("EDIT_MODE_CHANGED", false)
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
      if addon.EditPalette and addon.EditPalette:IsOpen() then
         addon.EditPalette:UpdateFocus()
      end
   end
   WXHBCrosshotbarBindingInfoFrame:UpdateFooterLegend(bindingInfo ~= nil)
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

