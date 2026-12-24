local ADDON, addon = ...

local HotbarButton = {}
addon.HotbarButton = HotbarButton

-------------------------------------------------------------------------------
-- Masque Theme Integration
-------------------------------------------------------------------------------

-- begin: RegisterMasqueGroup helpers
local ThemeManager = {
   MasqueCallbacks = {}
}

function ThemeManager.MasqueCallback(self, masqueGroup, option, value)
   if masqueGroup and masqueGroup.Group and
      self.MasqueCallbacks[masqueGroup.Group]
   then
      for _, callback in ipairs(self.MasqueCallbacks[masqueGroup.Group]) do
         callback()
      end
   end
end

function ThemeManager.AddButtons(buttons, groupName, callback)
   local Masque = LibStub("Masque", true)
   if Masque then
      local masqueGroup = Masque:Group(ADDON, groupName)
      if masqueGroup then
         for _, button in ipairs(buttons) do
            masqueGroup:AddButton(button, nil, "Action")
         end

         if ThemeManager.MasqueCallbacks[groupName] == nil then
            ThemeManager.MasqueCallbacks[groupName] = {}
         end

         table.insert(ThemeManager.MasqueCallbacks[groupName], callback)
         masqueGroup:RegisterCallback(ThemeManager.MasqueCallback, ThemeManager)
      end
   end
end
-- end: RegisterMasqueGroup helpers

function HotbarButton.RegisterMasqueGroup(buttons, groupName, callback)
   ThemeManager.AddButtons(buttons, groupName, callback)
end

--[[
   Range overlay mask updates for Masque changes.
   Cooldown pulse/bling is not hidden with SetAlpha; detect Masque group
   pulse enablement so hidden/dimmed buttons can suppress bling cleanly.
--]]
function HotbarButton.SyncMasqueMasks(buttons)
   local pulseEnabled = false
   for _, button in ipairs(buttons) do
      local overlay = button and button.chRangeOverlay
      if not overlay then
         return pulseEnabled
      end

      if overlay.GetNumMaskTextures then
         for idx = overlay:GetNumMaskTextures(), 1, -1 do
            local oldMask = overlay:GetMaskTexture(idx)
            if oldMask then
               overlay:RemoveMaskTexture(oldMask)
            end
         end
      end

      if button.icon and button.icon.GetNumMaskTextures then
         for idx = 1, button.icon:GetNumMaskTextures() do
            local mask = button.icon:GetMaskTexture(idx)
            if mask then
               overlay:AddMaskTexture(mask)
            end
         end
      elseif button.IconMask then
         overlay:AddMaskTexture(button.IconMask)
      end

      if button.cooldown ~= nil and button.cooldown:GetDrawBling() then
         pulseEnabled = true
      end
   end
   return pulseEnabled
end

-------------------------------------------------------------------------------
-- Range Indicator Hook
-------------------------------------------------------------------------------

hooksecurefunc("ActionButton_UpdateRangeIndicator", function(button, checksRange, inRange)
   if button.chHotKey then
      if button.chHotKey:GetText() == RANGE_INDICATOR then
         button.chHotKey:Hide()
      end
   end

   if button.chRangeOverlay then
      if checksRange and not inRange then
         button.chRangeOverlay:Show()
      else
         button.chRangeOverlay:Hide()
      end
   end

   if button.chRangeDot then
      if checksRange then
         button.chRangeDot:Show()
         if inRange == false then
            button.chRangeDot:SetVertexColor(1.0, 0.1, 0.1)
         else
            button.chRangeDot:SetVertexColor(0.6, 0.6, 0.6)
         end
      else
         button.chRangeDot:Hide()
      end
   end
end)

-------------------------------------------------------------------------------
-- Button Factory & Secure Click Wrappers
-------------------------------------------------------------------------------

-- begin: Create helpers
local ON_CLICK_SNIPPET = [[
   if self:GetAttribute("ClickNotifier") ~= nil then
      self:RunAttribute("ClickNotifier", down)
   end
]]

-- Block action for drag and drop, and resolve mouseover / soft-target casting.
local PRE_CLICK_SNIPPET = [[
   local dragBlock = down and IsShiftKeyDown() and self:IsUnderMouse(false)
   if dragBlock then
      self:SetAttribute("type", nil)
   elseif self:GetAttribute("type") ~= "action" then
      self:SetAttribute("type", "action")
   end
   if self:GetAttribute("macrotext") ~= nil then
      self:SetAttribute("macrotext", nil)
   end

   local unit = nil
   if down and not dragBlock then
      local GamePad = self:GetFrameRef('GamePadButtons')
      local editMode = GamePad and GamePad:GetAttribute("EditMode")
      if not editMode then
         local GroupNav = self:GetFrameRef('GroupNavigator')
         local hasMouseover = GamePad and GamePad:GetAttribute("Mouseover")
            and UnitExists("mouseover")
         local hasSoft = GroupNav and (GroupNav:GetAttribute("soft_state") or 0) > 0

         local slot = self:GetAttribute("action")
         if not slot then
            local page = self:GetAttribute("actionpage")
            local idx = self:GetAttribute("slotIndex")
            if page and idx then
               slot = idx + ((page - 1) * 12)
            end
         end

         local softMacro = slot and GroupNav
            and GroupNav:GetAttribute("slot_soft_macro_" .. slot)

         if softMacro then
            local macroTarget = "target"
            if hasMouseover and PlayerCanAssist("mouseover") then
               macroTarget = "mouseover"
            elseif hasSoft then
               local resolved = GroupNav:RunAttribute("ResolveSoftAction", slot, true)
               if resolved then
                  macroTarget = resolved
               end
            end
            self:SetAttribute("type", "macro")
            self:SetAttribute("macrotext", gsub(softMacro, "@CHBSOFT", "@" .. macroTarget))
         elseif (hasMouseover or hasSoft) and slot then
            local actionType, id = GetActionInfo(slot)
            local helpful, harmful = false, false
            if actionType == "spell" and id then
               helpful = IsSpellHelpful(id)
               harmful = IsSpellHarmful(id)
            elseif actionType == "item" and id then
               helpful = IsHelpfulItem(id)
               harmful = IsHarmfulItem(id)
            end

            if hasMouseover and ((helpful and PlayerCanAssist("mouseover"))
               or (harmful and PlayerCanAttack("mouseover")))
            then
               unit = "mouseover"
            elseif hasSoft then
               unit = GroupNav:RunAttribute("ResolveSoftAction", slot, helpful)
            end
         end
      end
   end
   self:SetAttribute("unit", unit)

   if self:GetAttribute("PreClickNotifier") ~= nil then
      self:RunAttribute("PreClickNotifier", down)
   end
]]
-- end: Create helpers

function HotbarButton.Create(name, cluster, slotIndex)
   local button = CreateFrame(
      "CheckButton", name, cluster, "ActionBarButtonTemplate, SecureActionButtonTemplate"
   )

   button:SetID(0)
   button.slotIndex = slotIndex
   button:SetAttribute("slotIndex", slotIndex)
   button:SetAttribute("action", slotIndex)
   button:SetAttributeNoHandler("actions", slotIndex)
   button:SetAttribute("checkmouseovercast", true)
   button:SetAttribute("useOnKeyDown", true)
   -- Set attribute to tell ConsolePort not to manage hotkey text.
   button:SetAttribute("ignoregamepadhotkey", true)

   local parentOverlay = button.HotKey:GetParent()

   -- Custom range indicator dot
   button.chRangeDot = parentOverlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
   button.chRangeDot:SetText(RANGE_INDICATOR)
   button.chRangeDot:SetSize(button:GetWidth(), 16)
   button.chRangeDot:SetPoint("TOPLEFT", button, "TOPLEFT")
   button.chRangeDot:SetJustifyH("CENTER")
   button.chRangeDot:Hide()

   -- Custom range tint overlay
   button.chRangeOverlay = button:CreateTexture(nil, "ARTWORK", nil, 1)
   button.chRangeOverlay:SetAllPoints(button.icon)
   button.chRangeOverlay:SetColorTexture(0, 0, 0, 0.5)
   if button.IconMask then
      button.chRangeOverlay:AddMaskTexture(button.IconMask)
   end
   button.chRangeOverlay:Hide()

   -- Custom centered cluster hotkey label
   button.chHotKey = parentOverlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
   button.chHotKey:SetText(RANGE_INDICATOR)
   button.chHotKey:SetSize(button:GetWidth(), 16)
   button.chHotKey:SetPoint("CENTER", cluster, "CENTER")
   button.chHotKey:SetJustifyH("CENTER")
   button.chHotKey:SetJustifyV("MIDDLE")
   button.chHotKey:SetDrawLayer("OVERLAY", 6)
   button.chHotKey:Hide()

   -- "Hide" native hotkey
   button.HotKey:SetAlpha(0)

   button.Name:ClearAllPoints()
   button.Name:SetPoint("TOP", button, "TOP", 0, -5)
   button.Name:SetJustifyV("TOP")
   button.Name:SetDrawLayer("OVERLAY", 1)

   SecureHandlerWrapScript(button, "OnClick", button, ON_CLICK_SNIPPET)
   SecureHandlerWrapScript(button, "PreClick", button, PRE_CLICK_SNIPPET)

   return button
end

-------------------------------------------------------------------------------
-- Per-Button State & Layout Helpers
-------------------------------------------------------------------------------

function HotbarButton.ClearPushed(button)
   if button.SetButtonState and button:GetButtonState() == "PUSHED" then
      button:SetButtonState("NORMAL")
   end
   if button.PushedTexture then
      button.PushedTexture:Hide()
   end
   local pt = button.GetPushedTexture and button:GetPushedTexture()
   if pt and pt ~= button.PushedTexture then
      pt:Hide()
   end
end

function HotbarButton.ApplyVisualState(button, alpha, drawBling, clearPushed, desat)
   button:SetAlpha(alpha)
   if desat ~= nil then
      button.icon:SetDesaturated(desat)
   end
   button.cooldown:SetDrawBling(drawBling)
   if clearPushed then
      HotbarButton.ClearPushed(button)
   end
end

function HotbarButton.UpdateHotkey(button, active, attrName)
   if active then
      local key = button:GetAttribute(attrName)
      if key and key ~= "" then
         button.chHotKey:Show()
         button.chHotKey:SetText(key)
         return true
      end
   end
   button.chHotKey:Hide()
   HotbarButton.ClearPushed(button)
   return false
end

function HotbarButton.SetOverrideBindings(button, list, expList)
   for j, key in ipairs(list) do
      button:SetAttribute("over_key" .. j, key[1])
      button:SetAttribute("over_hotkey" .. j, key[2])
   end
   if expList then
      for j, key in ipairs(expList) do
         button:SetAttribute("exp_key" .. j, key[1])
         button:SetAttribute("exp_hotkey" .. j, key[2])
      end
   end
   button.chHotKey:SetText(RANGE_INDICATOR)
   button.chHotKey:Hide()
end

function HotbarButton.SetLayout(button, cluster, dOff, rOff, mxw, mxh, roundPixel)
   button:SetScale(1.0)
   button:ClearAllPoints()
   button:SetPoint(
      "CENTER", cluster, "CENTER", roundPixel(dOff[1] * mxw), roundPixel(dOff[2] * mxh)
   )

   button.chHotKey:SetJustifyH("CENTER")
   button.chHotKey:SetJustifyV("MIDDLE")
   button.chHotKey:ClearAllPoints()
   button.chHotKey:SetPoint(
      "CENTER", cluster, "CENTER", roundPixel(dOff[1] * mxw / 3), roundPixel(dOff[2] * mxh / 3)
   )

   button.chRangeDot:SetJustifyH("CENTER")
   button.chRangeDot:ClearAllPoints()
   button.chRangeDot:SetPoint(
      "CENTER", button, "CENTER", roundPixel(rOff[1] * mxw), roundPixel(rOff[2] * mxh)
   )
end
