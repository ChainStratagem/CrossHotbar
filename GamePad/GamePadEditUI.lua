local ADDON, addon = ...
local config = addon.Config
local locale = addon.Locale

-------------------------------------------------------------------------------
-- Edit Mode Binding Info Frame Mixin
-------------------------------------------------------------------------------

addon.CrossHotbarEditBindingInfoMixin = {}

CrossHotbarEditBindingInfoMixin = addon.CrossHotbarEditBindingInfoMixin

function CrossHotbarEditBindingInfoMixin:OnLoad()
   self.TitleBox.Title = locale.WXHB_EDIT_INFO_FRAME_TITLE
   self.TitleBox.TitleText:SetText(self.TitleBox.Title)

   local width = self.TitleBox.TitleText:GetWidth() + 36
   local height = self.TitleBox.TitleText:GetHeight() + 18
   self.TitleBox:SetSize(width, height)

   self.ActionName:SetText(locale.COMMON_EMPTY)
   self.BindInstructionText:SetText(locale.WXHB_EDIT_SELECT_INFO_FRAME_TITLE)
end

function CrossHotbarEditBindingInfoMixin:OnHide()
   if addon.EditPalette then
      addon.EditPalette:SetOpen(false, true)
   end
   if not InCombatLockdown() then
      self.dialogFrame:Hide()
      ClearOverrideBindings(self)
   end
   addon.GamePad:EditMode(false)
end

-- begin: UpdateFooterLegend helpers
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
-- end: UpdateFooterLegend helpers

function CrossHotbarEditBindingInfoMixin:UpdateFooterLegend(isPickup)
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
         local icons = prefix .. addon:GetButtonIcon(nextBtn) .. addon:GetButtonIcon(prevBtn)
         table.insert(items, icons .. " " .. locale.WXHB_EDIT_FOOTER_PAGE)
      else
         local pageParts = {}
         if nextBtn then
            local prefix = FormatModifierPrefix(nextMod, nextTrig, trigLabel)
            table.insert(pageParts, prefix .. addon:GetButtonIcon(nextBtn))
         end
         if prevBtn then
            local prefix = FormatModifierPrefix(prevMod, prevTrig, trigLabel)
            table.insert(pageParts, prefix .. addon:GetButtonIcon(prevBtn))
         end
         table.insert(items, table.concat(pageParts, "/") .. " " .. locale.WXHB_EDIT_FOOTER_PAGE)
      end
   else
      local pageActions = {
         "PAGEONE", "PAGETWO", "PAGETHREE", "PAGEFOUR", "PAGEFIVE", "PAGESIX", "PAGESEVEN"
      }
      for _, act in ipairs(pageActions) do
         local pMod, pTrig, pBtn = FindActionCombo(act)
         if pBtn then
            local prefix = FormatModifierPrefix(pMod, pTrig, trigLabel)
            local icon = prefix .. addon:GetButtonIcon(pBtn)
            table.insert(items, icon .. " " .. locale.WXHB_EDIT_FOOTER_PAGE)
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
         local hideLabel = locale.WXHB_EDIT_FOOTER_HIDE_PALETTE
         table.insert(items, addon:GetButtonIcon("FACEU") .. " " .. hideLabel)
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
         local icon = prefix .. addon:GetButtonIcon(exitBtn)
         table.insert(items, icon .. " " .. locale.WXHB_EDIT_FOOTER_EXIT)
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

function CrossHotbarEditBindingInfoMixin:SetPaletteExpanded(expanded)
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

function CrossHotbarEditBindingInfoMixin:PositionActionTooltip()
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

function CrossHotbarEditBindingInfoMixin:HideActionTooltip()
   if self.ActionTooltip then
      self.ActionTooltip:Hide()
   end
end

function CrossHotbarEditBindingInfoMixin:UpdateActionDisplay(
   text, name, subname, iconTexture, tooltipSetterFunc, ...
)
   if name ~= nil and iconTexture ~= nil then
      local actionName = name
      if subname then
         actionName = actionName .. " " .. subname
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
      if tooltipSetterFunc then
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

-------------------------------------------------------------------------------
-- Edit Mode Binding Confirmation Dialog Mixin
-------------------------------------------------------------------------------

CrossHotbarBindingDialogMixin = {}

function CrossHotbarBindingDialogMixin:OnShow()
   if not self.regenCleanupHooked then
      self.regenCleanupHooked = true
      self:RegisterEvent("PLAYER_REGEN_ENABLED")
      self:SetScript("OnEvent", function(dlg, event)
         if event == "PLAYER_REGEN_ENABLED"
            and dlg.pendingClearBindings
            and not dlg:IsShown()
         then
            dlg.pendingClearBindings = nil
            ClearOverrideBindings(dlg)
         end
      end)
   end
   self.pendingClearBindings = nil
   if not InCombatLockdown() then
      addon.GamePad:UpdateActionBarFocusedState(false)
      local padActions = config.PadActions
      local kConfirm = padActions and padActions.FACED and padActions.FACED.BIND
      local kCancel  = padActions and padActions.FACER and padActions.FACER.BIND
      if kConfirm and kConfirm ~= "" and kConfirm ~= "NONE" then
         SetOverrideBindingClick(self, true, kConfirm, self.btn1:GetName())
      end
      if kCancel and kCancel ~= "" and kCancel ~= "NONE" then
         SetOverrideBindingClick(self, true, kCancel, self.btn2:GetName())
      end
   end
end

function CrossHotbarBindingDialogMixin:OnHide()
   if InCombatLockdown() then
      self.pendingClearBindings = true
   else
      self.pendingClearBindings = nil
      addon.GamePad:UpdateActionBarFocusedState()
      ClearOverrideBindings(self)
   end
end
