local ADDON, addon = ...
local config = addon.Config
local locale = addon.Locale

-------------------------------------------------------------------------------
-- CrossHotbar Mover (center drag divider)
-------------------------------------------------------------------------------

CrossHotbarMoverMixin = {}

function CrossHotbarMoverMixin:OnLoad()
   self:RegisterForDrag("LeftButton")
   self:RegisterForClicks("LeftButtonUp")
end

function CrossHotbarMoverMixin:Init()
   self.tooltipTitle = locale.WXHB_QUICK_PANEL_TITLE
   self.tooltipHint = locale.WXHB_MOVER_TOOLTIP
   self.tooltipHintLocked = locale.WXHB_MOVER_TOOLTIP_LOCKED
   self:SetLocked(addon:GetConfigDBValue("BarLocked"))
end

function CrossHotbarMoverMixin:SavePosition()
   local point, _, relativePoint, x, y = self:GetPoint(1)
   if type(point) == "string" and type(x) == "number" and type(y) == "number" then
      addon:SetConfigDBValue("BarPosition", {
         point = point,
         relativePoint = relativePoint or point,
         x = x,
         y = y,
      })
   end
end

function CrossHotbarMoverMixin:RestorePosition()
   if InCombatLockdown() then return end
   local pos = addon:GetConfigDBValue("BarPosition")
   if type(pos) == "table"
      and type(pos.point) == "string"
      and type(pos.x) == "number"
      and type(pos.y) == "number"
   then
      self:ClearAllPoints()
      self:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, pos.x, pos.y)
   elseif self:IsUserPlaced() then
      self:SavePosition()
   end
end

function CrossHotbarMoverMixin:SetLocked(locked)
   locked = locked and true or false
   addon:SetConfigDBValue("BarLocked", locked)
   self.barLocked = locked
   self.MoverTexture:SetAlpha(locked and 0.35 or 1.0)
   if CrossHotbarQuickPanel and CrossHotbarQuickPanel.LockBarCheck then
      CrossHotbarQuickPanel.LockBarCheck:SetChecked(locked)
   end
end

function CrossHotbarMoverMixin:OnDragStart()
   if not InCombatLockdown() and not self.barLocked then
      GameTooltip:Hide()
      self.isDragging = true
      self.DragTexture:Show()
      addon.Crosshotbar:ShowGrid(true, true)
      self:StartMoving()
   end
end

function CrossHotbarMoverMixin:OnDragStop()
   if self.isDragging then
      self.isDragging = nil
      if not InCombatLockdown() then
         self:StopMovingOrSizing()
         self:SavePosition()
      end
      if not (CrossHotbarQuickPanel and CrossHotbarQuickPanel:IsShown()) then
         self.DragTexture:Hide()
      end
      if not addon.Crosshotbar:IsGridPinned() then
         addon.Crosshotbar:ShowGrid(false, false)
      end
   end
end

function CrossHotbarMoverMixin:OnClick()
   if InCombatLockdown() then return end
   if CrossHotbarQuickPanel:IsShown() then
      CrossHotbarQuickPanel:Hide()
   else
      CrossHotbarQuickPanel:Show()
   end
end

function CrossHotbarMoverMixin:OnEnter()
   self.MoverTexture:SetWidth(self.barLocked and 4 or 8)
   if not self.isDragging and not InCombatLockdown() then
      GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 6)
      GameTooltip:SetText(self.tooltipTitle or "CrossHotbar", 1, 0.82, 0)
      local hint = self.barLocked and self.tooltipHintLocked or self.tooltipHint
      if hint then
         GameTooltip:AddLine(hint, 0.9, 0.9, 0.9)
      end
      GameTooltip:Show()
   end
end

function CrossHotbarMoverMixin:OnLeave()
   self.MoverTexture:SetWidth(2)
   GameTooltip:Hide()
end

-------------------------------------------------------------------------------
-- CrossHotbar QuickPanel
-------------------------------------------------------------------------------

CrossHotbarQuickPanelMixin = {}

-- begin: Init helpers
local function IsActionBind(pressedButton, actionName)
   local padActions = addon.Config and addon.Config.PadActions
   if not padActions or not pressedButton then return false end
   for _, attrs in pairs(padActions) do
      if attrs.BIND == pressedButton and attrs.ACTION == actionName then
         return true
      end
   end
   return false
end

local function IsQuickPanelBind(pressedButton, modPrefix, trigHeld)
   local padActions = addon.Config and addon.Config.PadActions
   if not padActions or not pressedButton then return false end
   local field = (modPrefix or "") .. (trigHeld and "TRIGACTION" or "ACTION")
   for _, attrs in pairs(padActions) do
      if attrs.BIND == pressedButton and attrs[field] == "QUICKPANEL" then
         return true
      end
   end
   return false
end
-- end: Init helpers

function CrossHotbarQuickPanelMixin:Init(crosshotbar)
   self.crosshotbar = crosshotbar

   self.TitleText:SetText(locale.WXHB_QUICK_PANEL_TITLE)

   -- Unlike PresetUI (which stages dropdown picks until Load), QuickPanel loads
   -- immediately, so keep ActivePreset and ConfigUI.preset updated together.
   self.PresetLabel:SetText(locale.PRESET_DROPDOWN_LABEL)
   self.PresetDropdown:SetDefaultText(locale.PRESET_DROPDOWN_LABEL)
   self.PresetDropdown:SetupMenu(function(owner, rootDescription)
      rootDescription:CreateTitle(locale.PRESET_DROPDOWN_TITLE)
      for i, p in ipairs(CrossHotbar_DB.Presets) do
         rootDescription:CreateRadio(
            p.Name,
            function(idx) return CrossHotbar_DB.ActivePreset == idx end,
            function(idx)
               local target = CrossHotbar_DB.Presets[idx]
               if not target then return end
               CrossHotbar_DB.ActivePreset = idx
               if addon.ConfigUI then
                  addon.ConfigUI.preset = idx
               end
               addon:StorePreset(config, target)
               if addon.ConfigUI then
                  addon.ConfigUI:Refresh(true)
               else
                  addon:ApplyConfig(true)
               end
               self:UpdateFooterLegend()
            end,
            i
         )
      end
   end)

   self.SetDisplayLabel:SetText(locale.WXHB_QUICK_PANEL_SET_DISPLAY)
   self.SetDisplayDropdown:SetDefaultText(locale.WXHB_QUICK_PANEL_SET_DISPLAY)
   local setDisplayOptions = {
      { mode = "HIDE",  label = locale.WXHB_SET_DISPLAY_HIDE  },
      { mode = "SET",   label = locale.WXHB_SET_DISPLAY_SET   },
      { mode = "ROLE",  label = locale.WXHB_SET_DISPLAY_ROLE  },
      { mode = "PAGES", label = locale.WXHB_SET_DISPLAY_PAGES },
      { mode = "FULL",  label = locale.WXHB_SET_DISPLAY_FULL  },
   }
   self.SetDisplayDropdown:SetupMenu(function(owner, rootDescription)
      rootDescription:CreateTitle(locale.WXHB_QUICK_PANEL_SET_DISPLAY_TITLE)
      for _, opt in ipairs(setDisplayOptions) do
         rootDescription:CreateRadio(
            opt.label,
            function(m) return crosshotbar:GetSetDisplayMode() == m end,
            function(m) crosshotbar:SetSetDisplayMode(m) end,
            opt.mode
         )
      end
   end)

   self.ScaleSlider.titleLabel = locale.WXHB_QUICK_PANEL_SCALE
   self.ScaleSlider.Title:SetText(locale.WXHB_QUICK_PANEL_SCALE)
   self.ScaleSlider._chbOnStep = function(slider, val)
      self:OnScaleSliderChanged(slider, val, true)
   end
   self.LockBarCheck.Label:SetText(locale.WXHB_QUICK_PANEL_LOCK_BAR)
   self.Options:SetText(locale.WXHB_QUICK_PANEL_OPTIONS)

   if self:GetName() and not tContains(UISpecialFrames, self:GetName()) then
      tinsert(UISpecialFrames, self:GetName())
   end

   if addon.CoreUI then
      local function GetActiveModPrefix()
         if self.localModPrefix and self.localModPrefix ~= "" then
            return self.localModPrefix
         end
         if self.localShLeftHeld then return "SPADL" end
         if self.localShRightHeld then return "SPADR" end
         if self.localPadLeftHeld then return "PPADL" end
         if self.localPadRightHeld then return "PPADR" end
         return ""
      end

      addon.CoreUI:RegisterModal(self, false)
      addon.Events:RegisterCallback("PAGE_CHANGED", function(panel, _, fullText)
         if fullText and panel.PageText then
            panel.PageText:SetText(fullText)
         end
      end, self)
      addon.Events:RegisterCallback("EDIT_MODE_CHANGED", function(panel, enabled)
         if enabled and panel:IsShown() then
            panel:Hide()
         end
      end, self)
      addon.Events:RegisterCallback("MODAL_VISIBILITY_CHANGED", function(panel, frame, isShown)
         local cfgFrame = addon.ConfigUI and addon.ConfigUI.ConfigFrame
         if isShown and frame == cfgFrame and panel:IsShown() then
            panel:Hide()
         end
      end, self)
      self.nav = addon.CoreUI:AttachGamepadGrid(self, nil, nil, {
         onBack = function()
            self:Hide()
            return true
         end,
         onButtonDown = function(button)
            if IsActionBind(button, "LEFTHOTBAR") then
               self.localLeftHeld = true
               return true
            elseif IsActionBind(button, "RIGHTHOTBAR") then
               self.localRightHeld = true
               return true
            elseif IsActionBind(button, "LEFTSHOULDER") then
               self.localShLeftHeld = true
               self.localModPrefix = "SPADL"
               return true
            elseif IsActionBind(button, "RIGHTSHOULDER") then
               self.localShRightHeld = true
               self.localModPrefix = "SPADR"
               return true
            elseif IsActionBind(button, "LEFTPADDLE") then
               self.localPadLeftHeld = true
               self.localModPrefix = "PPADL"
               return true
            elseif IsActionBind(button, "RIGHTPADDLE") then
               self.localPadRightHeld = true
               self.localModPrefix = "PPADR"
               return true
            end
            if not addon.CoreUI:IsModalOpen(self) then
               local trigHeld = (self.localLeftHeld or self.localRightHeld) and true or false
               local modPrefix = GetActiveModPrefix()
               if IsQuickPanelBind(button, modPrefix, trigHeld) then
                  self:Hide()
                  return true
               end
            end
            return false
         end,
         onButtonUp = function(button)
            if IsActionBind(button, "LEFTHOTBAR") then
               self.localLeftHeld = false
               self.savedLeftHeld = false
            elseif IsActionBind(button, "RIGHTHOTBAR") then
               self.localRightHeld = false
               self.savedRightHeld = false
            elseif IsActionBind(button, "LEFTSHOULDER") then
               self.localShLeftHeld = false
               self.savedShLeftHeld = false
               if self.localModPrefix == "SPADL" then self.localModPrefix = "" end
            elseif IsActionBind(button, "RIGHTSHOULDER") then
               self.localShRightHeld = false
               self.savedShRightHeld = false
               if self.localModPrefix == "SPADR" then self.localModPrefix = "" end
            elseif IsActionBind(button, "LEFTPADDLE") then
               self.localPadLeftHeld = false
               self.savedPadLeftHeld = false
               if self.localModPrefix == "PPADL" then self.localModPrefix = "" end
            elseif IsActionBind(button, "RIGHTPADDLE") then
               self.localPadRightHeld = false
               self.savedPadRightHeld = false
               if self.localModPrefix == "PPADR" then self.localModPrefix = "" end
            end
         end,
      })
      self.nav:AddRow(self.PrevSetButton, self.NextSetButton)
      self.nav:AddRow(self.PresetDropdown)
      self.nav:AddRow(self.SetDisplayDropdown)
      self.nav:AddRow(self.ScaleSlider)
      self.nav:AddRow(self.LockBarCheck)
      self.nav:AddRow(self.Options)
   end

   self:UpdateFooterLegend()
end

function CrossHotbarQuickPanelMixin:UpdateFooterLegend()
   if not self.Footer then return end
   local navIcons = addon:GetButtonIcon("DPADU") .. addon:GetButtonIcon("DPADD")
   self.Footer:SetItems({
      { navIcons, locale.CONFIG_FOOTER_NAVIGATE },
      { addon:GetButtonIcon("FACED"), locale.CONFIG_FOOTER_SELECT },
      { addon:GetButtonIcon("FACER"), locale.COMMON_CLOSE },
   })
end

-- begin: OnShow helpers
local MODIFIER_RELEASE_HOOKS = {
   { key = "LeftTriggerButton",   saved = "savedLeftHeld",     loc = "localLeftHeld" },
   { key = "RightTriggerButton",  saved = "savedRightHeld",    loc = "localRightHeld" },
   { key = "LeftShoulderButton",  saved = "savedShLeftHeld",   loc = "localShLeftHeld",   prefix = "SPADL" },
   { key = "RightShoulderButton", saved = "savedShRightHeld",  loc = "localShRightHeld",  prefix = "SPADR" },
   { key = "LeftPaddleButton",    saved = "savedPadLeftHeld",  loc = "localPadLeftHeld",  prefix = "PPADL" },
   { key = "RightPaddleButton",   saved = "savedPadRightHeld", loc = "localPadRightHeld", prefix = "PPADR" },
}

local function SplitPairState(s)
   return (s == 6 or s == 3 or s == 2 or s == 5),
          (s == 7 or s == 5 or s == 1 or s == 3)
end
-- end: OnShow helpers

-- begin: QuickPanel positioning helpers
local MIN_PANEL_GAP = 16
local SCREEN_MARGIN = 16

local function Clamp(val, lo, hi)
   if hi < lo then return lo end
   if val < lo then return lo end
   if val > hi then return hi end
   return val
end

local function FitGap(avail, size, desiredGap)
   local extra = avail - size
   if extra < MIN_PANEL_GAP then return nil end
   return math.min(desiredGap, extra)
end

local function PositionQuickPanelNearBar(panel, chb)
   if not chb or not chb:GetLeft() then
      panel:ClearAllPoints()
      panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
      return
   end

   local uiW, uiH = UIParent:GetWidth(), UIParent:GetHeight()
   local uiScale = UIParent:GetEffectiveScale()
   local chbScale = chb:GetEffectiveScale() / uiScale
   local panelW, panelH = panel:GetWidth(), panel:GetHeight()
   local moverH = WXHBCrossHotbarMover and WXHBCrossHotbarMover:GetHeight() or 79
   local desiredGap = math.max(MIN_PANEL_GAP, moverH)

   local left   = chb:GetLeft()   * chbScale
   local right  = chb:GetRight()  * chbScale
   local top    = chb:GetTop()    * chbScale
   local bottom = chb:GetBottom() * chbScale

   local ps = chb.PageStatusFrame
   if ps and ps:IsVisible() and ps:GetBottom() then
      local psScale = ps:GetEffectiveScale() / uiScale
      bottom = math.min(bottom, ps:GetBottom() * psScale)
   end

   local centerX = (left + right) * 0.5
   local centerY = (top + bottom) * 0.5
   local xCentered = Clamp(centerX - panelW * 0.5, SCREEN_MARGIN, uiW - panelW - SCREEN_MARGIN)

   local aboveTop = top
   if config.Hotbar and config.Hotbar.WXHBType ~= "HIDE" and chb.Hotbars then
      for _, bar in ipairs(chb.Hotbars) do
         local c3 = bar.Clusters and bar.Clusters[3]
         if c3 and c3:GetLeft() then
            local cScale = c3:GetEffectiveScale() / uiScale
            local cLeft  = c3:GetLeft()  * cScale
            local cRight = c3:GetRight() * cScale
            local cTop   = c3:GetTop()   * cScale
            if cRight > xCentered and cLeft < (xCentered + panelW) then
               aboveTop = math.max(aboveTop, cTop)
            end
         end
      end
   end

   local x, y
   local gap = FitGap((uiH - SCREEN_MARGIN) - aboveTop, panelH, desiredGap)
   if gap then
      x, y = xCentered, aboveTop + gap
   else
      gap = aboveTop > top and FitGap((uiH - SCREEN_MARGIN) - top, panelH, desiredGap) or nil
      if gap then
         x, y = xCentered, top + gap
      else
         gap = FitGap(bottom - SCREEN_MARGIN, panelH, desiredGap)
         if gap then
            x, y = xCentered, bottom - gap - panelH
         else
            local availRight = (uiW - SCREEN_MARGIN) - right
            local availLeft  = left - SCREEN_MARGIN
            gap = FitGap(math.max(availRight, availLeft), panelW, desiredGap)
            if gap then
               x = (availRight >= availLeft) and (right + gap) or (left - gap - panelW)
               y = Clamp(centerY - panelH * 0.5, SCREEN_MARGIN, uiH - panelH - SCREEN_MARGIN)
            else
               x = xCentered
               if (uiH - top) >= bottom then
                  y = uiH - SCREEN_MARGIN - panelH
               else
                  y = SCREEN_MARGIN
               end
            end
         end
      end
   end

   panel:ClearAllPoints()
   panel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", math.floor(x + 0.5), math.floor(y + 0.5))
end
-- end: QuickPanel positioning helpers

function CrossHotbarQuickPanelMixin:OnShow()
   local chb = self.crosshotbar or addon.Crosshotbar
   PositionQuickPanelNearBar(self, chb)
   WXHBCrossHotbarMover.DragTexture:Show()
   chb:ShowGrid(true, true)
   if CrossHotbarBindingInfoFrame and CrossHotbarBindingInfoFrame:IsShown() then
      CrossHotbarBindingInfoFrame:Hide()
   end
   if addon.GamePad and addon.GamePad.UpdateFocusState and not InCombatLockdown() then
      if not self.modifierReleaseHooked then
         local gp = addon.GamePad
         if gp.LeftTriggerButton then
            self.modifierReleaseHooked = true
            for _, h in ipairs(MODIFIER_RELEASE_HOOKS) do
               local btn = gp[h.key]
               if btn and btn.HookScript then
                  btn:HookScript("PostClick", function(_, _, down)
                     if not down then
                        self[h.saved] = false
                        self[h.loc] = false
                        if h.prefix and self.localModPrefix == h.prefix then
                           self.localModPrefix = ""
                        end
                     end
                  end)
               end
            end
         end
      end
      local ts = addon.GamePad:GetAttribute("triggerstate") or 4
      local ss = addon.GamePad:GetAttribute("shoulderstate") or 4
      local ps = addon.GamePad:GetAttribute("paddlestate") or 4
      self.savedTriggerState  = ts
      self.savedShoulderState = ss
      self.savedPaddleState   = ps
      self.savedLeftHeld, self.savedRightHeld       = SplitPairState(ts)
      self.savedShLeftHeld, self.savedShRightHeld   = SplitPairState(ss)
      self.savedPadLeftHeld, self.savedPadRightHeld = SplitPairState(ps)
      self.localLeftHeld     = self.savedLeftHeld
      self.localRightHeld    = self.savedRightHeld
      self.localShLeftHeld   = self.savedShLeftHeld
      self.localShRightHeld  = self.savedShRightHeld
      self.localPadLeftHeld  = self.savedPadLeftHeld
      self.localPadRightHeld = self.savedPadRightHeld
      local curMod = addon.GamePad:GetAttribute("modname") or ""
      self.localModPrefix = curMod:gsub("TRIG$", "")
      addon.GamePad:UpdateFocusState(false)
   end
   if self.PageText then
      self.PageText:SetText(chb:GetSetStatusText(nil, "FULL"))
   end
   if self.PresetDropdown then
      self.PresetDropdown:Update()
   end
   if self.SetDisplayDropdown then
      self.SetDisplayDropdown:Update()
   end
   if self.LockBarCheck then
      self.LockBarCheck:SetChecked(WXHBCrossHotbarMover.barLocked and true or false)
   end
   self:UpdateFooterLegend()
   if self.nav then
      self.nav:UpdateHighlight()
   end
end

-- begin: OnHide helpers
local function ResolvePairState(leftHeld, rightHeld, saved)
   if leftHeld and rightHeld then
      return (saved == 3 or saved == 5) and saved or 3
   elseif leftHeld then
      return 6
   elseif rightHeld then
      return 7
   end
   return 4
end
-- end: OnHide helpers

function CrossHotbarQuickPanelMixin:OnHide()
   local chb = self.crosshotbar or addon.Crosshotbar
   if self.PresetDropdown then
      self.PresetDropdown:OnHide()
   end
   if self.SetDisplayDropdown then
      self.SetDisplayDropdown:OnHide()
   end
   if not WXHBCrossHotbarMover.isDragging then
      WXHBCrossHotbarMover.DragTexture:Hide()
   end
   if not chb:IsGridPinned() then
      chb:ShowGrid(false, false)
   end
   if addon.GamePad and addon.GamePad.UpdateFocusState and not InCombatLockdown() then
      addon.GamePad:UpdateFocusState()
      local cfgFrame = addon.ConfigUI and addon.ConfigUI.ConfigFrame
      local openingSettings = (SettingsPanel and SettingsPanel:IsShown())
         or (cfgFrame and cfgFrame:IsVisible())
      -- Only restore modifiers that were already held before QuickPanel opened
      -- (saved*Held). A modifier pressed fresh while QuickPanel had focus did
      -- not trigger a keydown on the secure binding button, so WoW will not
      -- deliver its keyup to that button and restoring it would stick active.
      if not openingSettings then
         local rSh = ResolvePairState(
            self.savedShLeftHeld, self.savedShRightHeld, self.savedShoulderState
         )
         local rPad = ResolvePairState(
            self.savedPadLeftHeld, self.savedPadRightHeld, self.savedPaddleState
         )
         local rTrg = ResolvePairState(
            self.savedLeftHeld, self.savedRightHeld, self.savedTriggerState
         )
         if rSh  ~= 4 then addon.GamePad:SetAttribute("state-shoulder", rSh)  end
         if rPad ~= 4 then addon.GamePad:SetAttribute("state-paddle",   rPad) end
         if rTrg ~= 4 then addon.GamePad:SetAttribute("state-trigger",  rTrg) end
      end
   end
   self.savedTriggerState  = 4
   self.savedShoulderState = 4
   self.savedPaddleState   = 4
   self.savedLeftHeld, self.savedRightHeld       = false, false
   self.savedShLeftHeld, self.savedShRightHeld   = false, false
   self.savedPadLeftHeld, self.savedPadRightHeld = false, false
   self.localLeftHeld, self.localRightHeld       = false, false
   self.localShLeftHeld, self.localShRightHeld   = false, false
   self.localPadLeftHeld, self.localPadRightHeld = false, false
   self.localModPrefix = ""
end

function CrossHotbarQuickPanelMixin:OnPrevSetClick()
   (self.crosshotbar or addon.Crosshotbar):StepSet(-1)
end

function CrossHotbarQuickPanelMixin:OnNextSetClick()
   (self.crosshotbar or addon.Crosshotbar):StepSet(1)
end

function CrossHotbarQuickPanelMixin:OnLockBarClick(checked)
   WXHBCrossHotbarMover:SetLocked(checked)
end

function CrossHotbarQuickPanelMixin:OnOptionsClick()
   SlashCmdList["CROSSHOTBAR"]()
   self:Hide()
end

function CrossHotbarQuickPanelMixin:OnScaleSliderLoad(slider)
   slider:SetValueStep(10)
   slider:SetMinMaxValues(50, 150)
   if slider.Low then slider.Low:SetText("50%") end
   if slider.High then slider.High:SetText("150%") end
end

function CrossHotbarQuickPanelMixin:OnScaleSliderShow(slider)
   local chb = self.crosshotbar or addon.Crosshotbar
   local pct = math.floor(chb:GetScale() * 100 + 0.5)
   slider:SetValue(pct)
   slider.Title:SetText(string.format("%s: %d%%", slider.titleLabel or "Scale", pct))
end

function CrossHotbarQuickPanelMixin:OnScaleSliderChanged(slider, value, userInput)
   local chb = self.crosshotbar or addon.Crosshotbar
   local pct = math.floor(value + 0.5)
   slider.Title:SetText(string.format("%s: %d%%", slider.titleLabel or "Scale", pct))
   if userInput and not InCombatLockdown() then
      local newScale = pct / 100
      if math.abs(chb:GetScale() - newScale) > 0.001 then
         chb:ScaleCrosshotbar(newScale)
      end
   end
end

-------------------------------------------------------------------------------
-- CrossHotbar Page / SET Status Label
-------------------------------------------------------------------------------

local PageNames = {
   ["1"] = locale.HOTBAR_PAGE_SET_1,
   ["2"] = locale.HOTBAR_PAGE_SET_2,
   ["3"] = locale.HOTBAR_PAGE_SET_3,
   ["4"] = locale.HOTBAR_PAGE_SET_4,
   ["5"] = locale.HOTBAR_PAGE_SET_5,
   ["6"] = locale.HOTBAR_PAGE_SET_6,
   ["7"] = locale.HOTBAR_PAGE_SET_7,
}

local VALID_SET_DISPLAY_MODES = {
   HIDE = true,
   SET = true,
   ROLE = true,
   PAGES = true,
   FULL = true,
}

local PAGE_STATUS_FONT = "Interface\\AddOns\\" .. ADDON
   .. "\\Fonts\\Michroma\\Michroma-Regular.ttf"

CrossHotbarPageStatusMixin = {}

function CrossHotbarPageStatusMixin:SetupPageStatus()
   local statusFrame = self:GetParent().PageStatusFrame
   self.PageStatusFrame = statusFrame

   statusFrame.frameText:SetFont(PAGE_STATUS_FONT, 14, "")
   statusFrame.frameText:SetText(PageNames["1"])
   statusFrame.detailText:SetFont(PAGE_STATUS_FONT, 14, "")
   statusFrame.detailText:SetText("")
   statusFrame.detailText:Hide()

   statusFrame:SetSize(
      math.max(60, statusFrame.frameText:GetWidth() + 8),
      statusFrame.frameText:GetHeight() + 4
   )
   statusFrame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
   SecureHandlerSetFrameRef(statusFrame, 'Crosshotbar', addon.Crosshotbar)
   SecureHandlerWrapScript(self.PageStatusFrame, "OnClick", self.PageStatusFrame, [[
     local Crosshotbar = self:GetFrameRef('Crosshotbar')
     local numSets = Crosshotbar:GetAttribute("numSets") or 7
     local cur = Crosshotbar:GetAttribute("activeset") or 1
     if button == "LeftButton" then
        local newset = (cur % numSets) + 1
        Crosshotbar:SetAttribute("state-page", newset)
     elseif button == "RightButton" then
        local newset = ((cur - 2) % numSets) + 1
        Crosshotbar:SetAttribute("state-page", newset)
     end
   ]])

   self:UpdatePageStatus()
   self.PageStatusFrame:Hide()
end

function CrossHotbarPageStatusMixin:GetSetDisplayMode()
   local mode = addon:GetConfigDBValue("SetDisplayMode")
   if mode and VALID_SET_DISPLAY_MODES[mode] then
      return mode
   end
   return "ROLE"
end

function CrossHotbarPageStatusMixin:SetSetDisplayMode(mode)
   if not mode or not VALID_SET_DISPLAY_MODES[mode] then
      mode = "ROLE"
   end
   addon:SetConfigDBValue("SetDisplayMode", mode)
   self:UpdatePageStatus()
   if CrossHotbarQuickPanel and CrossHotbarQuickPanel.SetDisplayDropdown then
      CrossHotbarQuickPanel.SetDisplayDropdown:Update()
   end
end

function CrossHotbarPageStatusMixin:GetSetStatusParts(setIdx, modeOverride)
   local idx = setIdx or self:GetAttribute("activeset") or 1
   local baseName = PageNames[tostring(idx)] or ("SET " .. tostring(idx))
   local mode = modeOverride or self:GetSetDisplayMode()
   if mode == "SET" then
      return baseName, ""
   end
   local info = self.SetConfig and self.SetConfig[idx]
   if not info then
      return baseName, ""
   end
   if info.isMain then
      return baseName, string.format("[%s]", info.tag)
   end
   if mode == "PAGES" then
      return baseName, string.format("[%d:%d]", info.lPage, info.rPage)
   end
   if mode == "ROLE" then
      if info.tag and info.tag ~= "" then
         return baseName, string.format("[%s]", info.tag)
      end
      return baseName, ""
   end
   if info.tag and info.tag ~= "" then
      return baseName, string.format("[%d:%d %s]", info.lPage, info.rPage, info.tag)
   end
   return baseName, string.format("[%d:%d]", info.lPage, info.rPage)
end

function CrossHotbarPageStatusMixin:GetSetStatusText(setIdx, modeOverride)
   local baseName, detail = self:GetSetStatusParts(setIdx, modeOverride)
   if detail ~= "" then
      return baseName .. "  " .. detail
   end
   return baseName
end

function CrossHotbarPageStatusMixin:UpdatePageStatus()
   local activeset = self:GetAttribute("activeset")
   local mode = self:GetSetDisplayMode()
   if self.PageStatusFrame then
      if mode == "HIDE" then
         if not InCombatLockdown() then
            self.PageStatusFrame:Hide()
         end
      elseif activeset then
         local baseName, detail = self:GetSetStatusParts(activeset, mode)
         local setFS = self.PageStatusFrame.frameText
         local detailFS = self.PageStatusFrame.detailText
         setFS:SetText(baseName)
         if mode == "SET" then
            setFS:ClearAllPoints()
            setFS:SetPoint("CENTER", self.PageStatusFrame, "CENTER", 0, 0)
            setFS:SetJustifyH("CENTER")
            if detailFS then
               detailFS:SetText("")
               detailFS:Hide()
            end
         else
            setFS:ClearAllPoints()
            setFS:SetPoint("RIGHT", self.PageStatusFrame, "CENTER", -6, 0)
            setFS:SetJustifyH("RIGHT")
            if detailFS then
               detailFS:ClearAllPoints()
               detailFS:SetPoint("LEFT", self.PageStatusFrame, "CENTER", 6, 0)
               detailFS:SetJustifyH("LEFT")
               detailFS:SetText(detail)
               detailFS:Show()
            end
         end
         if not InCombatLockdown() then
            local setW = setFS:GetStringWidth()
            local detailW = (detailFS and detailFS:IsShown()) and detailFS:GetStringWidth() or 0
            local width
            if mode == "SET" then
               width = math.max(60, setW + 8)
            else
               width = math.max(200, 2 * math.max(setW, detailW) + 20)
            end
            self.PageStatusFrame:SetSize(width, setFS:GetStringHeight() + 4)
            if self:IsShown() then
               self.PageStatusFrame:Show()
            end
         end
      end
   end
   local fullText = activeset and self:GetSetStatusText(activeset, "FULL")
   addon.Events:TriggerEvent("PAGE_CHANGED", activeset, fullText)
end
