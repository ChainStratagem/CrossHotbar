local ADDON, addon = ...
local locale = addon.Locale
local CoreUI = addon.CoreUI

local ConfigUI = {
   preset = 0,
   ConfigFrame = nil,
   ContentArea = nil,
   category = nil,
   layout = nil,
   pages = {},
   activePageIndex = 1,
   RefreshCallbacks = {}
}

setmetatable(ConfigUI, { __index = CoreUI })

-- AI enters chat
-- I used AI to refactor and add features to the ConfigUI.
-- The Gamepad Mode tainting is pretty hard to workaround
-- and getting interal gamepad navigation is a nice bonus feature.
-- I may breakout things out in the future if its logical.

-------------------------------------------------------------------------------
-- Refresh, Reload & Layout Utilities
-------------------------------------------------------------------------------

function ConfigUI:UpdateFooterLegend()
   if not self.Footer then return end
   self.Footer:SetItems({
      { addon:GetButtonIcon("TRIGL") .. addon:GetButtonIcon("TRIGR"), locale.CONFIG_FOOTER_PAGES },
      { addon:GetButtonIcon("DPADU") .. addon:GetButtonIcon("DPADD"), locale.CONFIG_FOOTER_NAVIGATE },
      { addon:GetButtonIcon("FACED"), locale.CONFIG_FOOTER_SELECT },
      { addon:GetButtonIcon("FACER"), locale.CONFIG_FOOTER_BACK_CLOSE },
      { addon:GetButtonIcon("SPADL") .. addon:GetButtonIcon("SPADR"), locale.CONFIG_FOOTER_ACTION_TABS },
   })
end

function ConfigUI:AddRefreshCallback(frame, func)
   if self.RefreshCallbacks[frame] == nil then
      self.RefreshCallbacks[frame] = {}
   end
   table.insert(self.RefreshCallbacks[frame], func)
end

function ConfigUI:Refresh(updated)
   for frame, callbacks in pairs(self.RefreshCallbacks) do
      if frame:IsVisible() then
         for _, callback in ipairs(callbacks) do
            callback()
         end
      end
   end

   if self.NavLeftHint then
      self.NavLeftHint:SetText(addon:GetButtonIcon("TRIGL"))
   end
   if self.NavRightHint then
      self.NavRightHint:SetText(addon:GetButtonIcon("TRIGR"))
   end

   self:UpdateFooterLegend()

   addon:ApplyConfig(updated)
end

function ConfigUI:OnConfigInit()
   ConfigUI.preset = CrossHotbar_DB.ActivePreset
   self.reloadPending = false
end

function ConfigUI:MarkReloadRequired()
   if SettingsPanel and SettingsPanel:IsShown() then
      self.reloadPending = true
   else
      self:ShowReloadNotice()
   end
end

function ConfigUI:ClearLayout()
   local foundTaint = false
   local layoutInfo = C_EditMode.GetLayouts()
   for _, layout in ipairs(layoutInfo.layouts) do
      for _, system in ipairs(layout.systems) do
         if system.anchorInfo and system.anchorInfo.relativeTo then
            if string.find(string.lower(system.anchorInfo.relativeTo), "crosshotbar") then
               system.anchorInfo.relativeTo = UIParent:GetName()
               foundTaint = true
            end
         end
      end
   end
   if foundTaint then
      print(locale.CHAT_EDITMODE_REMOVED)
      C_EditMode.SaveLayouts(layoutInfo)
   else
      print(locale.CHAT_EDITMODE_NO_TAINT)
   end
end

function ConfigUI:AttachGamepadGrid(panelFrame, scrollFrame, scrollChild, onTabCycle)
   return CoreUI:AttachGamepadGrid(panelFrame, scrollFrame, scrollChild, {
      onTabCycle = onTabCycle,
      onCyclePage = function(step)
         self:CyclePage(step)
      end,
      onBack = function()
         if self.activePageIndex ~= 1 then
            self:SelectPage(1)
            return true
         end
         return false
      end,
   })
end

-------------------------------------------------------------------------------
-- Page Management & Persistent Top Bar
-------------------------------------------------------------------------------

function ConfigUI:RegisterPage(frame, name)
   frame:SetParent(self.ContentArea)
   frame:ClearAllPoints()
   frame:SetAllPoints(self.ContentArea)
   frame:Hide()

   local pageIndex = #self.pages + 1
   local navBtn = self:CreateTabButton(
      self.NavBar, nil, name, 88, nil,
      function()
         self:SelectPage(pageIndex)
      end
   )
   navBtn:SetFrameLevel(self.NavBar:GetFrameLevel() + 5)

   if pageIndex == 1 then
      navBtn:SetPoint(
         "BOTTOMLEFT", self.NavLeftHint, "BOTTOMRIGHT", 4, -3
      )
   else
      navBtn:SetPoint(
         "BOTTOMLEFT", self.pages[pageIndex - 1].button, "BOTTOMRIGHT", 4, 0
      )
   end

   if self.NavRightHint then
      self.NavRightHint:ClearAllPoints()
      self.NavRightHint:SetPoint(
         "BOTTOMLEFT", navBtn, "BOTTOMRIGHT", 4, 3
      )
   end

   table.insert(self.pages, {
      name = name,
      frame = frame,
      button = navBtn,
   })

   if pageIndex == 1 then
      self.activePageIndex = 1
      frame:Show()
      navBtn.isSelected = true
      self:SetTabButtonSelected(navBtn, true)
   end
end

function ConfigUI:SelectPage(index)
   if not self.pages[index] then return end
   self:CloseActiveMenus()
   self.activePageIndex = index

   for i, page in ipairs(self.pages) do
      local selected = (i == index)
      page.button.isSelected = selected
      self:SetTabButtonSelected(page.button, selected)
      page.frame:SetShown(selected)
   end
   if self.ConfigFrame and self.ConfigFrame:IsVisible() then
      self:Refresh()
   end
end

function ConfigUI:CyclePage(step)
   if #self.pages == 0 then return end
   local nextIndex = ((self.activePageIndex - 1 + step) % #self.pages) + 1
   self:SelectPage(nextIndex)
end

-------------------------------------------------------------------------------
-- Main Settings Shell
-------------------------------------------------------------------------------

function ConfigUI:CreateFrame()
   self.ConfigFrame = CreateFrame("Frame", ADDON .. "ConfigFrame")
   self.ConfigFrame.name = ADDON
   self.ConfigFrame:Hide()

   self.NavBar = CreateFrame("Frame", nil, self.ConfigFrame)
   self.NavBar:SetPoint("TOPLEFT", self.ConfigFrame, "TOPLEFT", self.Inset, -10)
   self.NavBar:SetPoint("TOPRIGHT", self.ConfigFrame, "TOPRIGHT", -self.Inset, -10)
   self.NavBar:SetHeight(28)

   self.NavLeftHint = self.NavBar:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   self.NavLeftHint:SetHeight(24)
   self.NavLeftHint:SetPoint("BOTTOMLEFT", self.NavBar, "BOTTOMLEFT", 0, -2)
   self.NavLeftHint:SetJustifyH("CENTER")
   self.NavLeftHint:SetJustifyV("MIDDLE")

   self.NavRightHint = self.NavBar:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   self.NavRightHint:SetHeight(24)
   self.NavRightHint:SetJustifyH("CENTER")
   self.NavRightHint:SetJustifyV("MIDDLE")

   local divider = CreateFrame(
      "Frame", nil, self.ConfigFrame, "CrossHotbarDividerTemplate"
   )
   divider:SetPoint("TOPLEFT", self.NavBar, "BOTTOMLEFT", 0, -4)
   divider:SetPoint("TOPRIGHT", self.NavBar, "BOTTOMRIGHT", 0, -4)

   -- Persistent bottom footer bar
   self.Footer = CreateFrame(
      "Frame", nil, self.ConfigFrame, "CrossHotbarFooterTemplate"
   )
   self.Footer:SetPoint(
      "BOTTOMLEFT", self.ConfigFrame, "BOTTOMLEFT", self.Inset, 0
   )
   self.Footer:SetPoint(
      "BOTTOMRIGHT", self.ConfigFrame, "BOTTOMRIGHT", -self.Inset, 0
   )

   -- Content container sandwiched between top nav bar and bottom footer
   self.ContentArea = CreateFrame("Frame", nil, self.ConfigFrame)
   self.ContentArea:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", -self.Inset, -4)
   self.ContentArea:SetPoint(
      "BOTTOMRIGHT", self.Footer, "TOPRIGHT", self.Inset, 4
   )

   addon:AddInitCallback(GenerateClosure(self.OnConfigInit, self))
   addon.Events:RegisterCallback("RELOAD_REQUIRED", self.MarkReloadRequired, self)

   self.ConfigFrame:SetScript("OnShow", function(frame)
      addon.Events:TriggerEvent("MODAL_VISIBILITY_CHANGED", frame, true)
      self:SelectPage(self.activePageIndex or 1)
   end)
   self.ConfigFrame:SetScript("OnHide", function(frame)
      addon.Events:TriggerEvent("MODAL_VISIBILITY_CHANGED", frame, false)
   end)

   self.category, self.layout = Settings.RegisterCanvasLayoutCategory(
      self.ConfigFrame, self.ConfigFrame.name
   )
   Settings.RegisterAddOnCategory(self.category)

   if SettingsPanel then
      SettingsPanel:HookScript("OnHide", function()
         ConfigUI:CloseActiveMenus()
         if ConfigUI.reloadPending then
            ConfigUI.reloadPending = false
            RunNextFrame(function()
               ConfigUI:ShowReloadNotice()
            end)
         end
      end)
   end

   SLASH_CROSSHOTBAR1, SLASH_CROSSHOTBAR2 = '/chb', '/wxhb'
   local function slashcmd(msg)
      if InCombatLockdown() then
         print(locale.CHAT_COMBAT_SETTINGS_BLOCKED)
         return
      end
      local cmd = msg and msg:match("^%s*(.-)%s*$") or ""
      if cmd == "clear layout" then
         self:ClearLayout()
      elseif cmd == "test sync" then
         if addon.GamePad and addon.GamePad.TestContext9Bug then
            addon.GamePad:TestContext9Bug()
         end
      elseif cmd == "test" or cmd:sub(1, 5) == "test " then
         if addon.Tests and addon.Tests.Run then
            addon.Tests:Run(cmd:sub(6))
         else
            print("CrossHotbar: Dev test suite is not loaded in release builds.")
         end
      else
         Settings.OpenToCategory(self.category:GetID())
         if SettingsTooltip then
            SettingsTooltip:Hide()
         end
      end
   end
   SlashCmdList["CROSSHOTBAR"] = slashcmd
end

ConfigUI:CreateFrame()
addon.ConfigUI = ConfigUI
