local ADDON, addon = ...

local CoreUI = {
   Inset = 16,
   ConfigSpacing = 20,
   TextHeight = 20,
   SymbolHeight = 32,
   SymbolWidth = 32,
   ButtonWidth = 80,
   ButtonHeight = 24,
   TabWidth = 64,
   TabHeight = 32,
   DropDownSpacing = 20,
   EditBoxHeight = 30,
   EditBoxSpacing = 30,
   ActivePopup = nil,
   modals = {},
   navs = {},
   navSyncCallbacks = {},
}

addon.CoreUI = CoreUI

-------------------------------------------------------------------------------
-- Gamepad Navigation State
-------------------------------------------------------------------------------

function CoreUI:IsGamepadNavEnabled()
   return not (addon.Config and addon.Config.GamePad and addon.Config.GamePad.MouseLook)
end

function CoreUI:RegisterNav(nav)
   if not nav then return end
   for _, existing in ipairs(CoreUI.navs) do
      if existing == nav then return end
   end
   table.insert(CoreUI.navs, nav)
end

function CoreUI:RegisterNavSyncCallback(func)
   if type(func) ~= "function" then return end
   table.insert(CoreUI.navSyncCallbacks, func)
end

function CoreUI:SyncGamepadNav()
   local enabled = self:IsGamepadNavEnabled()
   for _, nav in ipairs(CoreUI.navs) do
      if nav.SetEnabled then
         nav:SetEnabled(enabled)
      end
   end
   for _, cb in ipairs(CoreUI.navSyncCallbacks) do
      cb(enabled)
   end
end

-------------------------------------------------------------------------------
-- Dynamic PadActions Binding Lookup
-------------------------------------------------------------------------------

function CoreUI:IsPadBind(pressedButton, slotKey, fallbackPad)
   local padActions = addon.Config and addon.Config.PadActions
   local slot = padActions and padActions[slotKey]
   local bound = slot and slot.BIND
   if bound and bound ~= "" and bound ~= "NONE" and bound:sub(1, 3) == "PAD" then
      return pressedButton == bound
   end
   return pressedButton == fallbackPad
end

-------------------------------------------------------------------------------
-- Modal Registry
-------------------------------------------------------------------------------

function CoreUI:RegisterModal(frame, closeWithMenus, isActiveFunc)
   if not frame then return end
   for _, entry in ipairs(CoreUI.modals) do
      if entry.frame == frame then
         entry.closeWithMenus = closeWithMenus and true or false
         entry.isActive = isActiveFunc
         return
      end
   end
   table.insert(CoreUI.modals, {
      frame = frame,
      closeWithMenus = closeWithMenus and true or false,
      isActive = isActiveFunc,
   })
end

function CoreUI:IsModalOpen(excludeFrame)
   for _, entry in ipairs(CoreUI.modals) do
      if entry.frame and entry.frame ~= excludeFrame and entry.frame:IsShown() then
         if not entry.isActive or entry.isActive() then
            return true
         end
      end
   end
   return false
end

function CoreUI:CloseActiveMenus()
   for _, entry in ipairs(CoreUI.modals) do
      if entry.closeWithMenus and entry.frame and entry.frame:IsShown() then
         entry.frame:Hide()
      end
   end
   CoreUI.ActivePopup = nil
end

-------------------------------------------------------------------------------
-- Tooltips
-------------------------------------------------------------------------------

function CoreUI:ShowWidgetTooltip(frame)
   if not frame then return end
   if frame._chbTooltipFunc then
      GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
      GameTooltip:ClearLines()
      frame._chbTooltipFunc(GameTooltip, { text = frame._chbTooltipTitle or "" })
      GameTooltip:Show()
   elseif frame._chbTooltipText then
      GameTooltip:SetOwner(frame, "ANCHOR_TOP")
      GameTooltip:ClearLines()
      GameTooltip:SetText(frame._chbTooltipText, 1, 1, 1, 1, frame._chbTooltipWrap)
      GameTooltip:Show()
   else
      GameTooltip:Hide()
   end
end

function CoreUI:AddToolTip(frame, text, wrap)
   if not text then return end
   frame._chbTooltipText = text
   frame._chbTooltipWrap = wrap
   frame:SetScript("OnEnter", function(selfFrame)
      CoreUI:ShowWidgetTooltip(selfFrame)
   end)
   frame:SetScript("OnLeave", function()
      GameTooltip:Hide()
   end)
end

-------------------------------------------------------------------------------
-- Animated Focus Chevron Highlight
-------------------------------------------------------------------------------

function CoreUI:CreateChevronHighlight(parent, strata)
   local highlight = CreateFrame("Frame", nil, parent)
   highlight:SetSize(24, 24)
   highlight:SetFrameStrata(strata or "FULLSCREEN_DIALOG")

   local chevron = highlight:CreateTexture(nil, "OVERLAY")
   chevron:SetAllPoints(highlight)

   if C_Texture and C_Texture.GetAtlasInfo then
      if C_Texture.GetAtlasInfo("Gamepad-Focus-Arrow") then
         chevron:SetAtlas("Gamepad-Focus-Arrow", false)
      elseif C_Texture.GetAtlasInfo("common-icon-forwardarrow") then
         chevron:SetAtlas("common-icon-forwardarrow", false)
         chevron:SetVertexColor(1, 0.85, 0.1, 1)
      else
         chevron:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
         chevron:SetVertexColor(1, 1, 0, 1)
      end
   else
      chevron:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
      chevron:SetVertexColor(1, 1, 0, 1)
   end

   highlight:Hide()

   local animGroup = chevron:CreateAnimationGroup()
   animGroup:SetLooping("REPEAT")

   local moveOut = animGroup:CreateAnimation("Translation")
   moveOut:SetOrder(1)
   moveOut:SetOffset(-4, 0)
   moveOut:SetDuration(0.40)
   moveOut:SetSmoothing("IN_OUT")

   local moveBack = animGroup:CreateAnimation("Translation")
   moveBack:SetOrder(2)
   moveBack:SetOffset(4, 0)
   moveBack:SetDuration(0.40)
   moveBack:SetSmoothing("IN_OUT")

   highlight:SetScript("OnShow", function()
      if not animGroup:IsPlaying() then
         animGroup:Play()
      end
   end)
   highlight:SetScript("OnHide", function()
      animGroup:Stop()
   end)

   return highlight
end

-------------------------------------------------------------------------------
-- Shared Footer Mixin (CrossHotbarFooterTemplate)
-------------------------------------------------------------------------------

CrossHotbarFooterMixin = {}
addon.CrossHotbarFooterMixin = CrossHotbarFooterMixin

function CrossHotbarFooterMixin:SetText(text)
   if self.Legend then
      self.Legend:SetText(text or "")
   end
end

function CrossHotbarFooterMixin:SetItems(items)
   if not self.Legend then return end
   if not items or #items == 0 then
      self.Legend:SetText("")
      return
   end
   local formatted = {}
   for _, item in ipairs(items) do
      if type(item) == "table" then
         local icons = item[1] or ""
         local label = item[2] or ""
         if icons ~= "" and label ~= "" then
            table.insert(formatted, icons .. " " .. label)
         elseif label ~= "" then
            table.insert(formatted, label)
         elseif icons ~= "" then
            table.insert(formatted, icons)
         end
      elseif item ~= "" then
         table.insert(formatted, item)
      end
   end
   self.Legend:SetText(table.concat(formatted, "    "))
end
