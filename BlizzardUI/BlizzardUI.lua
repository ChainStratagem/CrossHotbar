-------------------------------------------------------------------------------
-- BlizzardUI — Lightweight Gamepad/Keybind Navigation for Core Blizzard Prompts
--
-- Intent & Scope:
--   Provides minimal, taint-free controller/keybind navigation for a small set
--   of frequently used, unprotected Blizzard interaction frames when no
--   external gamepad UI backend (e.g. Forever GamepadMode or ConsolePort) is
--   active. Individual frame adapters live in sibling files registered via
--   BlizzardUI.xml (commenting out any <Script> entry disables that adapter):
--     * Popups.lua       — StaticPopup1..4 (rez/death/BoP/invites), queue pops, ReadyCheck
--     * Loot.lua         — LootFrame
--     * LootRolls.lua    — GroupLootFrame1..4 & GroupLootHistoryFrame/LootHistoryFrame
--     * QuestGossip.lua  — GossipFrame & QuestFrame
--     * Merchant.lua     — MerchantFrame (repair / sell junk + close only)
--     * FlightMap.lua    — FlightMapFrame & TaxiFrame (2D spatial D-Pad)
--     * SimpleFrames.lua — Curated scroll/close prompts (books, death recap, chat links)
--     * Movies.lua       — CinematicFrame & MovieFrame skip dialogs
--
-- Non-Goals:
--   This module is NOT intended to be a full Blizzard UI cursor or navigation
--   framework (such as bags, spellbook, character/talent panels, auction house,
--   or vendor buy/sell grids). Keep additions strictly limited to lightweight,
--   unprotected prompts so it remains simple, combat-safe, and taint-free.
-------------------------------------------------------------------------------

local ADDON, addon = ...
local config = addon.Config

local FocusActionList = {
   { "UIFOCUS", true },
}
addon:ActionListAdd("GamePadActions", "CATEGORY_CROSSHOTBAR", FocusActionList, "NONE")
addon:ActionListAdd("GamePadModifierActions", "CATEGORY_CROSSHOTBAR", FocusActionList, "NONE")
addon:ActionListAdd("GamePadModifiers", "CATEGORY_CROSSHOTBAR", FocusActionList, "NONE")

local BlizzardUI = {
   adapters = {},
   initCallbacks = {},
   focusedAdapterId = nil,
   oocPaused = false,
   combatFocus = false,
   barDimmed = false,
   hasFocusBind = false,
}
addon.BlizzardUI = BlizzardUI

local FOCUS_BAR_ALPHA = 0.45
local PREFERRED_FOCUS_SLOTS = { "TPADL", "SOCIA" }

-------------------------------------------------------------------------------
-- Shared Helpers
-------------------------------------------------------------------------------

function BlizzardUI:SanitizeBind(bind)
   if not bind or bind == "" or bind == "NONE" then
      return ""
   end
   return bind
end

function BlizzardUI:GetSlotBind(slotKey)
   local slot = config.PadActions and config.PadActions[slotKey]
   return self:SanitizeBind(slot and slot.BIND)
end

function BlizzardUI:IsExternalNavActive()
   return addon.GamePad
      and addon.GamePad.HasExternalNav
      and addon.GamePad:HasExternalNav()
      and true or false
end

function BlizzardUI:IsEnabled()
   return (not config.Interface or config.Interface.BlizzardUIEnable ~= false)
      and not self:IsExternalNavActive()
end

function BlizzardUI:IsAutoFocusEnabled()
   return not config.Interface or config.Interface.BlizzardUIAutoFocus ~= false
end

function BlizzardUI:IsButtonUsable(btn)
   if not btn or not btn:IsVisible() then
      return false
   end
   if btn.IsEnabled and not btn:IsEnabled() then
      return false
   end
   return true
end

function BlizzardUI:ButtonLabel(btn, fallback)
   if btn and btn.GetText then
      local txt = btn:GetText()
      if txt and txt ~= "" then
         return txt
      end
   end
   return fallback
end

function BlizzardUI:CanScrollWidget(widget)
   if not widget or not widget:IsVisible() then
      return false
   end
   if widget.HasScrollableExtent then
      return widget:HasScrollableExtent() and true or false
   end
   if widget.GetDerivedScrollRange then
      return (widget:GetDerivedScrollRange() or 0) > 1
   end
   if widget.GetVerticalScrollRange then
      return (widget:GetVerticalScrollRange() or 0) > 1
   end
   return false
end

function BlizzardUI:ScrollWidget(widget, delta, stepPx)
   if not widget then return false end
   if widget.OnMouseWheel and (widget.ScrollInDirection or widget.GetScrollPercentage) then
      widget:OnMouseWheel(-delta)
      return true
   end
   if widget.GetVerticalScroll and widget.SetVerticalScroll then
      local cur = widget:GetVerticalScroll() or 0
      local maxScroll = (widget.GetVerticalScrollRange and widget:GetVerticalScrollRange()) or 0
      local nextScroll = math.max(0, math.min(maxScroll, cur + delta * (stepPx or 60)))
      widget:SetVerticalScroll(nextScroll)
      return true
   end
   return false
end

function BlizzardUI:CloseFrameSafe(frame, closeFn, closeBtn)
   if type(closeFn) == "function" then
      closeFn()
      return
   end
   if frame and frame:IsShown() and frame.Hide then
      frame:Hide()
      return
   end
   if closeBtn and self:IsButtonUsable(closeBtn) and closeBtn.Click then
      closeBtn:Click()
   end
end

-- begin: GamePadState helpers
-- Used by: GetOpenContexts, GetActiveContext, OnFocusPressed, Refresh, ApplyConfig
local GamePadState = {}

function GamePadState.RequestBindingRefresh()
   if addon.GamePad and not InCombatLockdown() then
      addon.GamePad:Execute([[
         if self:GetAttribute("FocusState") and self:GetAttribute("UpdateModuleBindings") then
            self:RunAttribute("UpdateModuleBindings", true)
         end
      ]])
   end
end

function GamePadState.IsModalOpen()
   return (CrossHotbarBindingDialogFrame and CrossHotbarBindingDialogFrame:IsShown())
      or (addon.ConfigUI and addon.ConfigUI.ConfigFrame and addon.ConfigUI.ConfigFrame:IsVisible())
      or (addon.CoreUI and addon.CoreUI.IsModalOpen and addon.CoreUI:IsModalOpen())
      or (addon.GamePad and addon.GamePad:GetAttribute("EditMode") and true or false)
      or false
end

function GamePadState.IsFocused()
   if addon.GamePad and addon.GamePad.HasFocus then
      return addon.GamePad:HasFocus() ~= false
   end
   return true
end
-- end: GamePadState helpers

-------------------------------------------------------------------------------
-- Adapter & Lifecycle Registry
-------------------------------------------------------------------------------

function BlizzardUI:RegisterAdapter(spec)
   if not spec then return end
   spec.priority = spec.priority or 50
   spec.order = #self.adapters + 1
   table.insert(self.adapters, spec)
   table.sort(self.adapters, function(a, b)
      if a.priority ~= b.priority then
         return a.priority < b.priority
      end
      return a.order < b.order
   end)
end

function BlizzardUI:RegisterInit(fn)
   if type(fn) == "function" then
      table.insert(self.initCallbacks, fn)
   end
end

-------------------------------------------------------------------------------
-- Visual Indicators (UIParent-owned, never modifying Blizzard frames)
-------------------------------------------------------------------------------

-- begin: CreateVisuals helpers
local function CreatePillBar(name, borderAlpha)
   local bar = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
   bar:SetHeight(30)
   bar:SetFrameStrata("TOOLTIP")
   bar:SetClampedToScreen(true)
   bar:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 12,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
   })
   bar:SetBackdropColor(0.07, 0.08, 0.10, 0.92)
   bar:SetBackdropBorderColor(0.95, 0.80, 0.30, borderAlpha)

   local text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
   text:SetPoint("CENTER", bar, "CENTER", 0, 0)
   text:SetJustifyH("CENTER")
   bar.Text = text

   bar:Hide()
   return bar
end
-- end: CreateVisuals helpers
function BlizzardUI:CreateVisuals()
   local chevron = addon.CoreUI:CreateChevronHighlight(UIParent, "TOOLTIP")
   chevron:Hide()
   self.Chevron = chevron

   self.LegendBar = CreatePillBar(ADDON .. "BlizzardUILegendBar", 0.70)
   self.FocusBar = CreatePillBar(ADDON .. "BlizzardUIFocusBar", 0.85)
end

function BlizzardUI:HideTooltip()
   if self.tooltipShown then
      self.tooltipShown = false
      if GameTooltip then
         GameTooltip:Hide()
      end
   end
end

function BlizzardUI:HideAdapterVisuals(exceptAdapterId)
   for _, adapter in ipairs(self.adapters) do
      local id = adapter.name or tostring(adapter.order)
      if adapter.onHideVisuals and id ~= exceptAdapterId then
         adapter.onHideVisuals(self)
      end
   end
end

function BlizzardUI:IsTriggerModActive()
   local bf = self.BindingsFrame
   local mod = bf and bf:GetAttribute("curMod") or ""
   return mod == "TRIG"
      or mod == "SPADLTRIG"
      or mod == "SPADRTRIG"
      or mod == "PPADLTRIG"
      or mod == "PPADRTRIG"
end

function BlizzardUI:SetBarDimmed(dimmed)
   local want = dimmed and true or false
   if self.barDimmed == want then
      return
   end
   self.barDimmed = want
   if addon.Crosshotbar and addon.Crosshotbar.SetAlpha then
      addon.Crosshotbar:SetAlpha(want and FOCUS_BAR_ALPHA or 1.0)
   end
end

function BlizzardUI:HideVisuals()
   self.focusBarActive = false
   if self.Chevron then
      self.Chevron:Hide()
   end
   if self.LegendBar then
      self.LegendBar:Hide()
   end
   if self.FocusBar then
      self.FocusBar:Hide()
   end
   self:HideTooltip()
   self:HideAdapterVisuals(nil)
   self:SetBarDimmed(false)
end

function BlizzardUI:PlaceLegendBar(anchorFrame, items, bottomTab, placeAbove, compact)
   local bar = self.LegendBar
   if not bar then return end
   if not anchorFrame or not anchorFrame:IsVisible() or not items or #items == 0 then
      bar:Hide()
      return
   end

   local legendText = table.concat(items, "    ")
   bar.Text:SetText(legendText)
   local textWidth = math.ceil(bar.Text:GetStringWidth() or 0) + 28
   if compact then
      bar:SetWidth(math.max(textWidth, 120))
   else
      local frameWidth = math.floor(anchorFrame:GetWidth() or 0)
      bar:SetWidth(math.max(textWidth, math.min(frameWidth, math.max(textWidth, 220))))
   end
   bar:SetFrameStrata("TOOLTIP")
   bar:SetFrameLevel((anchorFrame:GetFrameLevel() or 1) + 15)
   bar:ClearAllPoints()
   if placeAbove then
      bar:SetPoint("BOTTOM", anchorFrame, "TOP", 0, 4)
   else
      local offsetY = -4
      if bottomTab and bottomTab:IsVisible() then
         local frameBottom = anchorFrame:GetBottom()
         local tabBottom = bottomTab:GetBottom()
         if frameBottom and tabBottom and tabBottom < frameBottom then
            offsetY = (tabBottom - frameBottom) - 4
         end
      end
      bar:SetPoint("TOP", anchorFrame, "BOTTOM", 0, offsetY)
   end
   bar:Show()
end

function BlizzardUI:PlaceChevron(target, xOff)
   local chevron = self.Chevron
   if not chevron then return end
   if target and target:IsVisible() then
      chevron:SetFrameStrata("TOOLTIP")
      chevron:SetFrameLevel((target:GetFrameLevel() or 1) + 15)
      chevron:ClearAllPoints()
      chevron:SetPoint("RIGHT", target, "LEFT", xOff or -2, 0)
      chevron:Show()
   else
      chevron:Hide()
   end
end

function BlizzardUI:GetHotbarModifierIcons()
   local leftSlot, rightSlot
   if config.PadActions then
      for slotKey, attrs in pairs(config.PadActions) do
         if attrs.ACTION == "LEFTHOTBAR" and not leftSlot then
            leftSlot = slotKey
         elseif attrs.ACTION == "RIGHTHOTBAR" and not rightSlot then
            rightSlot = slotKey
         end
      end
   end
   local leftIcon  = addon:GetButtonIcon(leftSlot  or "TRIGL")
   local rightIcon = addon:GetButtonIcon(rightSlot or "TRIGR")
   return leftIcon .. rightIcon
end

function BlizzardUI:GetFocusButtonIcon()
   local slotKey = nil
   if config.PadActions then
      for _, preferred in ipairs(PREFERRED_FOCUS_SLOTS) do
         local attrs = config.PadActions[preferred]
         if attrs and attrs.ACTION == "UIFOCUS" then
            slotKey = preferred
            break
         end
      end
      if not slotKey then
         for key, attrs in pairs(config.PadActions) do
            if attrs.ACTION == "UIFOCUS" then
               slotKey = key
               break
            end
         end
      end
   end
   return addon:GetButtonIcon(slotKey or "TPADL")
end

function BlizzardUI:UpdateFocusBar(show, isCombat)
   local bar = self.FocusBar
   if not bar then return end
   self.focusBarActive = show and true or false
   self.focusBarCombat = isCombat and true or false

   if not show or (not isCombat and self:IsTriggerModActive()) then
      bar:Hide()
      if show then
         self:SetBarDimmed(false)
      end
      return
   end

   local title = (addon.Locale and addon.Locale.BLIZZARDUI_COMBAT_FOCUS) or "UI Focus"
   local cycleLbl = (addon.Locale and addon.Locale.BLIZZARDUI_CYCLE_FOCUS) or "Cycle"
   local focusIcon = self:GetFocusButtonIcon()
   local text = "|cffffd100" .. title .. "|r    " .. focusIcon .. " " .. cycleLbl
   if isCombat then
      local exitLbl = (addon.Locale and addon.Locale.BLIZZARDUI_EXIT_FOCUS) or "Exit"
      local trigIcons = self:GetHotbarModifierIcons()
      text = text .. "    " .. trigIcons .. " " .. exitLbl
   end
   bar.Text:SetText(text)
   local textWidth = math.ceil(bar.Text:GetStringWidth() or 0) + 28
   bar:SetWidth(math.max(textWidth, isCombat and 220 or 180))
   bar:SetFrameStrata("TOOLTIP")
   bar:SetFrameLevel(50)
   bar:ClearAllPoints()
   if addon.Crosshotbar and addon.Crosshotbar:IsVisible() then
      bar:SetPoint("CENTER", addon.Crosshotbar, "CENTER", 0, 0)
   else
      bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 210)
   end
   bar:Show()
   self:SetBarDimmed(not self:IsTriggerModActive())
end

function BlizzardUI:ShowFocusHint()
   if not self.hasFocusBind then
      return
   end
   local open = self:GetOpenContexts(true)
   local hintCtx = open[1]
   if not hintCtx or not hintCtx.anchorFrame then
      return
   end

   local title = (addon.Locale and addon.Locale.BLIZZARDUI_COMBAT_FOCUS) or "UI Focus"
   local hintText = self:GetFocusButtonIcon() .. " " .. title
   self:PlaceLegendBar(
      hintCtx.anchorFrame, { hintText }, hintCtx.bottomTab, hintCtx.legendAbove, true
   )
end

-------------------------------------------------------------------------------
-- Context Resolution, Dispatch & Visual Sync
-------------------------------------------------------------------------------

function BlizzardUI:IsCombatFocusActive()
   if not InCombatLockdown() then
      return false
   end
   if self.BindingsFrame and self.BindingsFrame:GetAttribute("combatFocus") then
      return true
   end
   return self.combatFocus and true or false
end

function BlizzardUI:GetOpenContexts(includeAllInCombat)
   local open = {}
   if not self:IsEnabled() or GamePadState.IsModalOpen() then
      return open
   end

   local inCombat = InCombatLockdown()
   local isDead = UnitIsDeadOrGhost("player")

   for _, adapter in ipairs(self.adapters) do
      local eligible = (not inCombat)
         or includeAllInCombat
         or (isDead and adapter.allowInCombatDead)
      if eligible and adapter.getContext then
         local ctx = adapter.getContext(self)
         if ctx then
            ctx.adapterId = adapter.name or tostring(adapter.order)
            table.insert(open, ctx)
         end
      end
   end

   return open
end

function BlizzardUI:GetActiveContext()
   if not self:IsEnabled() or GamePadState.IsModalOpen() then
      return nil
   end

   local inCombat = InCombatLockdown()
   local isDead = UnitIsDeadOrGhost("player")
   local combatFocus = inCombat and self:IsCombatFocusActive()

   if inCombat and not combatFocus and not (isDead and self:IsAutoFocusEnabled()) then
      return nil
   end
   if not inCombat and self.oocPaused then
      return nil
   end

   local open = self:GetOpenContexts(combatFocus)
   if #open == 0 then
      self.focusedAdapterId = nil
      return nil
   end

   if self.focusedAdapterId then
      for _, ctx in ipairs(open) do
         if ctx.adapterId == self.focusedAdapterId then
            return ctx
         end
      end
   end

   -- Auto-fallover to the highest-priority remaining open window
   self.focusedAdapterId = open[1].adapterId
   return open[1]
end

function BlizzardUI:ReleaseFocus()
   self.focusedAdapterId = nil
   if not InCombatLockdown() then
      self.oocPaused = true
   end
   self:Refresh(false)
end

function BlizzardUI:OnFocusPressed()
   if not self:IsEnabled() or GamePadState.IsModalOpen() then
      return
   end

   if InCombatLockdown() then
      local wasFocused = self.combatFocus
      self.combatFocus = true
      local open = self:GetOpenContexts(true)
      if #open == 0 then
         self.focusedAdapterId = nil
         self:Refresh(false)
         return
      end

      if not wasFocused then
         self.focusedAdapterId = open[1].adapterId
      else
         local curIdx = 1
         if self.focusedAdapterId then
            for i, ctx in ipairs(open) do
               if ctx.adapterId == self.focusedAdapterId then
                  curIdx = i
                  break
               end
            end
         end
         local nextIdx = (curIdx % #open) + 1
         self.focusedAdapterId = open[nextIdx].adapterId
      end
      self:Refresh(true, true)
      return
   end

   -- Out of combat: cycle across open windows, then pause focus on wrap
   local open = self:GetOpenContexts(false)
   if #open == 0 then
      self.oocPaused = false
      self.focusedAdapterId = nil
      self:Refresh(false)
      return
   end

   if self.oocPaused then
      self.oocPaused = false
      self.focusedAdapterId = open[1].adapterId
      self:Refresh(true, true)
      return
   end

   local curIdx = 1
   if self.focusedAdapterId then
      for i, ctx in ipairs(open) do
         if ctx.adapterId == self.focusedAdapterId then
            curIdx = i
            break
         end
      end
   end

   if curIdx < #open then
      self.focusedAdapterId = open[curIdx + 1].adapterId
      self:Refresh(true, true)
   else
      self.oocPaused = true
      self.focusedAdapterId = nil
      self:Refresh(false)
   end
end

function BlizzardUI:OnCombatFocusCleared()
   self.combatFocus = false
   self.focusedAdapterId = nil
   self:UpdateFocusBar(false)
   self:SetBarDimmed(false)
   self:ScheduleRefresh(false)
end

function BlizzardUI:OnTriggerModChanged()
   local oocActive = self.BindingsFrame and self.BindingsFrame:GetAttribute("oocActive")
   if self.barDimmed or oocActive or self.focusBarActive then
      local trigActive = self:IsTriggerModActive()
      self:SetBarDimmed((oocActive and true or false) and not trigActive)
      if oocActive and self.focusBarActive and not self.focusBarCombat then
         self:UpdateFocusBar(true, false)
      end
   end
end

function BlizzardUI:UpdateVisuals(ctx)
   ctx = ctx or self:GetActiveContext()
   if not ctx then
      self:HideVisuals()
      return
   end

   self:SetBarDimmed(not self:IsTriggerModActive())
   self:HideAdapterVisuals(ctx.adapterId)

   local count = #ctx.items
   local showChevron = count > 0 and (ctx.isList or count > 1)
   if count > 0 then
      self.navIndex = math.max(1, math.min(count, self.navIndex or 1))
      local target = ctx.getTargetFrame
         and ctx.getTargetFrame(self.navIndex)
         or ctx.items[self.navIndex]
      local chevronTarget = ctx.chevronTarget or target
      if showChevron then
         self:PlaceChevron(chevronTarget, -2)
      elseif self.Chevron then
         self.Chevron:Hide()
      end
      if ctx.onHighlight then
         ctx.onHighlight(self.navIndex, target)
      else
         self:HideTooltip()
      end
   else
      if self.Chevron then
         self.Chevron:Hide()
      end
      self:HideTooltip()
   end

   local legendItems = ctx.getLegendItems
      and ctx.getLegendItems(self.navIndex or 1)
      or ctx.legendItems
   if not legendItems then
      legendItems = {}
      if count > 1 then
         local navIcons = ctx.isHorizontal
            and (addon:GetButtonIcon("DPADL") .. addon:GetButtonIcon("DPADR"))
            or (addon:GetButtonIcon("DPADU") .. addon:GetButtonIcon("DPADD"))
         local navLabel = addon.Locale.CONFIG_FOOTER_NAVIGATE or "Navigate"
         table.insert(legendItems, navIcons .. " " .. navLabel)
      elseif (ctx.scrollBox or ctx.scrollFrame)
         and self:CanScrollWidget(ctx.scrollBox or ctx.scrollFrame) then
         local scrollIcons = addon:GetButtonIcon("DPADU") .. addon:GetButtonIcon("DPADD")
         local scrollLabel = addon.Locale.BLIZZARDUI_SCROLL or "Scroll"
         table.insert(legendItems, scrollIcons .. " " .. scrollLabel)
      end

      local confirmLabel = ctx.getConfirmLabel
         and ctx.getConfirmLabel(self.navIndex or 1)
         or ctx.confirmLabel
      if confirmLabel and confirmLabel ~= "" then
         table.insert(legendItems, addon:GetButtonIcon("FACED") .. " " .. confirmLabel)
      end

      if ctx.cancelLabel and ctx.cancelLabel ~= "" then
         table.insert(legendItems, addon:GetButtonIcon("FACER") .. " " .. ctx.cancelLabel)
      end
   end

   self:PlaceLegendBar(ctx.anchorFrame, legendItems, ctx.bottomTab, ctx.legendAbove)
end

function BlizzardUI:Step(delta, isVertical)
   if not self:IsEnabled() then
      self:HideVisuals()
      return
   end

   local ctx = self:GetActiveContext()
   if not ctx then return end

   if ctx.onStep and ctx.onStep(delta, isVertical) then
      return
   end

   local count = #ctx.items
   if count > 1 then
      local cur = self.navIndex or 1
      self.navIndex = ((cur - 1 + delta) % count) + 1
      self:UpdateVisuals(ctx)
   elseif isVertical and (ctx.scrollBox or ctx.scrollFrame) then
      self:ScrollWidget(ctx.scrollBox or ctx.scrollFrame, delta)
   else
      self:UpdateVisuals(ctx)
   end
end

function BlizzardUI:HandleAction(action)
   if not self:IsEnabled() then
      self:HideVisuals()
      return
   end

   local ctx = self:GetActiveContext()
   if not ctx then return end

   if action == "CONFIRM" then
      if ctx.onConfirm then
         ctx.onConfirm(self.navIndex or 1)
      end
   elseif action == "CANCEL" then
      if ctx.onCancel then
         ctx.onCancel()
      end
   elseif action == "AUX1" then
      if ctx.onAux1 then
         ctx.onAux1()
      end
   elseif action == "AUX2" then
      if ctx.onAux2 then
         ctx.onAux2()
      end
   end

   C_Timer.After(0, function()
      self:Refresh()
   end)
end

function BlizzardUI:Refresh(resetIndex, preserveFocus)
   local navEnabled = self:IsEnabled()
   local autoFocus = self:IsAutoFocusEnabled()
   local modalBlocked = GamePadState.IsModalOpen() or not GamePadState.IsFocused()
   if resetIndex and not preserveFocus then
      self.focusedAdapterId = nil
   end
   local inCombat = InCombatLockdown()
   if not inCombat then
      self.combatFocus = false
      if not autoFocus then
         if #self:GetOpenContexts(false) == 0 then
            self.oocPaused = true
            self.focusedAdapterId = nil
         end
      elseif resetIndex then
         self.oocPaused = false
      elseif self.oocPaused and #self:GetOpenContexts(false) == 0 then
         self.oocPaused = false
      end
   end

   local ctx = (navEnabled and not modalBlocked) and self:GetActiveContext() or nil
   local active = navEnabled and not modalBlocked and (ctx ~= nil)
   local showCombatBar = navEnabled and not modalBlocked
      and inCombat and self:IsCombatFocusActive()
   local showFocusBar = showCombatBar or (not inCombat and active)

   if not active then
      self.activeKey = nil
      self.navIndex = 1
      if showCombatBar then
         if self.Chevron then
            self.Chevron:Hide()
         end
         if self.LegendBar then
            self.LegendBar:Hide()
         end
         self:HideTooltip()
         self:HideAdapterVisuals(nil)
         self:UpdateFocusBar(true, true)
      else
         self:HideVisuals()
         if navEnabled and not modalBlocked then
            self:ShowFocusHint()
         end
      end
   else
      if resetIndex or ctx.key ~= self.activeKey then
         self.activeKey = ctx.key
         self.navIndex = ctx.initialIndex or 1
      end
      self:UpdateVisuals(ctx)
      self:UpdateFocusBar(showFocusBar, showCombatBar)
   end

   local frame = self.BindingsFrame
   if frame and not inCombat then
      local wantAux = (active and ctx and ctx.usesAux) and true or false
      local confirmTarget = (active and ctx and ctx.confirmClickTarget) or ""
      local cancelTarget = (active and ctx and ctx.cancelClickTarget) or ""
      local prevEnabled = frame:GetAttribute("enabled") and true or false
      local prevAutoFocus = frame:GetAttribute("autoFocus") and true or false
      local prevModal = frame:GetAttribute("oocModal") and true or false
      local prevActive = frame:GetAttribute("oocActive") and true or false
      local prevAux = frame:GetAttribute("oocAux") and true or false
      local prevConfirmTarget = frame:GetAttribute("oocConfirmTarget") or ""
      local prevCancelTarget = frame:GetAttribute("oocCancelTarget") or ""
      if prevEnabled ~= navEnabled or prevAutoFocus ~= autoFocus
         or prevModal ~= modalBlocked
         or prevActive ~= active or prevAux ~= wantAux
         or prevConfirmTarget ~= confirmTarget or prevCancelTarget ~= cancelTarget then
         frame:SetAttribute("enabled", navEnabled)
         frame:SetAttribute("autoFocus", autoFocus)
         frame:SetAttribute("oocModal", modalBlocked)
         frame:SetAttribute("oocActive", active)
         frame:SetAttribute("oocAux", wantAux)
         frame:SetAttribute("oocConfirmTarget", confirmTarget)
         frame:SetAttribute("oocCancelTarget", cancelTarget)
         local hadBindings = frame:GetAttribute("hasBindings") and true or false
         if (not navEnabled or modalBlocked or not active) and hadBindings then
            ClearOverrideBindings(frame)
            frame:SetAttribute("hasBindings", false)
         end
         if navEnabled or prevEnabled or hadBindings then
            GamePadState.RequestBindingRefresh()
         end
      end
   end
end

function BlizzardUI:ScheduleRefresh(resetIndex)
   if resetIndex then
      self.pendingReset = true
   end
   if self.refreshQueued then return end
   self.refreshQueued = true
   C_Timer.After(0, function()
      self.refreshQueued = false
      local doReset = self.pendingReset
      self.pendingReset = false
      self:Refresh(doReset)
   end)
end

-------------------------------------------------------------------------------
-- Secure Binding Module Setup & Config
-------------------------------------------------------------------------------

function BlizzardUI:CreateBindingsFrame()
   local actionBtn = CreateFrame("Button", ADDON .. "BlizzardUIActionButton", UIParent)
   actionBtn:RegisterForClicks("AnyDown")
   actionBtn:SetScript("OnClick", function(_, mouseBtn)
      if mouseBtn == "LeftButton" then
         self:HandleAction("CONFIRM")
      elseif mouseBtn == "RightButton" then
         self:HandleAction("CANCEL")
      elseif mouseBtn == "Button4" then
         self:HandleAction("AUX1")
      elseif mouseBtn == "Button5" then
         self:HandleAction("AUX2")
      end
   end)
   actionBtn:Hide()
   self.ActionButton = actionBtn

   local dirBtn = CreateFrame("Button", ADDON .. "BlizzardUIDirButton", UIParent)
   dirBtn:RegisterForClicks("AnyDown")
   dirBtn:SetScript("OnClick", function(_, mouseBtn)
      if mouseBtn == "Button4" then
         self:Step(-1, true)
      elseif mouseBtn == "Button5" then
         self:Step(1, true)
      elseif mouseBtn == "LeftButton" then
         self:Step(-1, false)
      elseif mouseBtn == "RightButton" then
         self:Step(1, false)
      end
   end)
   dirBtn:Hide()
   self.DirButton = dirBtn

   local focusBtn = CreateFrame(
      "Button",
      ADDON .. "BlizzardUIFocusButton",
      UIParent,
      "SecureActionButtonTemplate, SecureHandlerAttributeTemplate"
   )
   focusBtn:RegisterForClicks("AnyDown")
   focusBtn:SetAttribute("useOnKeyDown", true)
   focusBtn:SetScript("PostClick", function()
      self:OnFocusPressed()
   end)
   focusBtn:Hide()
   self.FocusButton = focusBtn

   local parent = addon.parentFrame or UIParent
   local frame = CreateFrame(
      "Frame", ADDON .. "BlizzardUIBindingsFrame", parent, "SecureHandlerStateTemplate"
   )
   frame:SetAttribute("enabled", self:IsEnabled())
   frame:SetAttribute("autoFocus", self:IsAutoFocusEnabled())
   frame:SetAttribute("oocModal", false)
   frame:SetAttribute("oocActive", false)
   frame:SetAttribute("oocAux", false)
   frame:SetAttribute("oocConfirmTarget", "")
   frame:SetAttribute("oocCancelTarget", "")
   frame:SetAttribute("combatFocus", false)
   frame:SetAttribute("inCombat", 0)
   frame:SetAttribute("isDead", 0)
   frame:SetAttribute("hasBindings", false)
   frame:SetAttribute("curMod", "")
   frame:SetAttribute("actionBtn", actionBtn:GetName())
   frame:SetAttribute("dirBtn", dirBtn:GetName())
   frame:SetAttribute("focusBtn", focusBtn:GetName())
   frame.OnCombatFocusCleared = function()
      self:OnCombatFocusCleared()
   end
   frame.OnTriggerModChanged = function()
      self:OnTriggerModChanged()
   end

   SecureHandlerSetFrameRef(focusBtn, "BindingsFrame", frame)
   SecureHandlerWrapScript(focusBtn, "OnClick", focusBtn, [[
      local bf = self:GetFrameRef("BindingsFrame")
      if not bf or not bf:GetAttribute("enabled") then
         return
      end
      local inCombat = PlayerInCombat() or (bf:GetAttribute("inCombat") == 1)
      if inCombat then
         bf:SetAttribute("combatFocus", true)
         bf:RunAttribute("ApplyNavBindings")
      end
   ]])

   frame:SetAttribute("ApplyNavBindings", [[
      local modname = self:GetAttribute("curMod") or ""
      local enabled = self:GetAttribute("enabled")
      local inCombat = PlayerInCombat() or (self:GetAttribute("inCombat") == 1)
      local isDead = (self:GetAttribute("isDead") == 1)
      local oocActive = self:GetAttribute("oocActive")
      local combatFocus = self:GetAttribute("combatFocus")

      if self:GetAttribute("hasBindings") then
         self:ClearBindings()
         self:SetAttribute("hasBindings", false)
      end

      if not enabled or (not inCombat and self:GetAttribute("oocModal")) then
         return
      end

      local bound = false

      if modname == "" then
         local actionBtn = self:GetAttribute("actionBtn")
         local dirBtn = self:GetAttribute("dirBtn")
         if actionBtn and dirBtn then
            if (not inCombat and oocActive) or (inCombat and combatFocus) then
               local kConfirm = self:GetAttribute("keyConfirm")
               local kCancel  = self:GetAttribute("keyCancel")
               local kUp      = self:GetAttribute("keyUp")
               local kDown    = self:GetAttribute("keyDown")
               local kLeft    = self:GetAttribute("keyLeft")
               local kRight   = self:GetAttribute("keyRight")
               local confirmTarget, cancelTarget
               if not inCombat and oocActive then
                  confirmTarget = self:GetAttribute("oocConfirmTarget")
                  cancelTarget  = self:GetAttribute("oocCancelTarget")
               end
               if kConfirm and kConfirm ~= "" then
                  if confirmTarget and confirmTarget ~= "" then
                     self:SetBindingClick(true, kConfirm, confirmTarget, "LeftButton")
                  else
                     self:SetBindingClick(true, kConfirm, actionBtn, "LeftButton")
                  end
                  bound = true
               end
               if kCancel and kCancel ~= "" then
                  if cancelTarget and cancelTarget ~= "" then
                     self:SetBindingClick(true, kCancel, cancelTarget, "LeftButton")
                  else
                     self:SetBindingClick(true, kCancel, actionBtn, "RightButton")
                  end
                  bound = true
               end
               if kUp and kUp ~= "" then
                  self:SetBindingClick(true, kUp, dirBtn, "Button4")
                  bound = true
               end
               if kDown and kDown ~= "" then
                  self:SetBindingClick(true, kDown, dirBtn, "Button5")
                  bound = true
               end
               if kLeft and kLeft ~= "" then
                  self:SetBindingClick(true, kLeft, dirBtn, "LeftButton")
                  bound = true
               end
               if kRight and kRight ~= "" then
                  self:SetBindingClick(true, kRight, dirBtn, "RightButton")
                  bound = true
               end
               if (not inCombat and self:GetAttribute("oocAux")) or (inCombat and combatFocus) then
                  local kAux1 = self:GetAttribute("keyAux1")
                  local kAux2 = self:GetAttribute("keyAux2")
                  if kAux1 and kAux1 ~= "" then
                     self:SetBindingClick(true, kAux1, actionBtn, "Button4")
                     bound = true
                  end
                  if kAux2 and kAux2 ~= "" then
                     self:SetBindingClick(true, kAux2, actionBtn, "Button5")
                     bound = true
                  end
               end
            elseif inCombat and isDead and self:GetAttribute("autoFocus") then
               local kConfirm = self:GetAttribute("keyConfirm")
               local kCancel  = self:GetAttribute("keyCancel")
               local kLeft    = self:GetAttribute("keyLeft")
               local kRight   = self:GetAttribute("keyRight")
               if kConfirm and kConfirm ~= "" then
                  self:SetBindingClick(true, kConfirm, actionBtn, "LeftButton")
                  bound = true
               end
               if kCancel and kCancel ~= "" then
                  self:SetBindingClick(true, kCancel, actionBtn, "RightButton")
                  bound = true
               end
               if kLeft and kLeft ~= "" then
                  self:SetBindingClick(true, kLeft, dirBtn, "LeftButton")
                  bound = true
               end
               if kRight and kRight ~= "" then
                  self:SetBindingClick(true, kRight, dirBtn, "RightButton")
                  bound = true
               end
            end
         end
      end

      local focusBtn = self:GetAttribute("focusBtn")
      if focusBtn then
         local focusCount = self:GetAttribute("focusKeyCount_" .. modname) or 0
         for i = 1, focusCount do
            local focusKey = self:GetAttribute("focusKey_" .. modname .. "_" .. i)
            if focusKey and focusKey ~= "" then
               self:SetBindingClick(true, focusKey, focusBtn, "LeftButton")
               bound = true
            end
         end
      end

      self:SetAttribute("hasBindings", bound)
   ]])

   frame:SetAttribute("SetActionBindings", [[
      local modname = ...
      modname = modname or ""
      self:SetAttribute("curMod", modname)
      local isTrig = (modname == "TRIG"
         or modname == "SPADLTRIG"
         or modname == "SPADRTRIG"
         or modname == "PPADLTRIG"
         or modname == "PPADRTRIG")
      if isTrig and self:GetAttribute("combatFocus") then
         self:SetAttribute("combatFocus", false)
         self:CallMethod("OnCombatFocusCleared")
      elseif not (PlayerInCombat() or self:GetAttribute("inCombat") == 1)
         and self:GetAttribute("oocActive") then
         self:CallMethod("OnTriggerModChanged")
      end
      self:RunAttribute("ApplyNavBindings")
   ]])

   frame:SetAttribute("_onstate-combat", [[
      self:SetAttribute("inCombat", newstate)
      if newstate == 1 then
         self:SetAttribute("oocModal", false)
         self:SetAttribute("oocActive", false)
         self:SetAttribute("oocAux", false)
         self:SetAttribute("oocConfirmTarget", "")
         self:SetAttribute("oocCancelTarget", "")
         self:SetAttribute("combatFocus", false)
      else
         if self:GetAttribute("combatFocus") then
            self:SetAttribute("combatFocus", false)
            self:CallMethod("OnCombatFocusCleared")
         end
      end
      self:RunAttribute("ApplyNavBindings")
   ]])

   frame:SetAttribute("_onstate-dead", [[
      self:SetAttribute("isDead", newstate)
      self:RunAttribute("ApplyNavBindings")
   ]])

   RegisterStateDriver(frame, "combat", "[combat] 1; 0")
   RegisterStateDriver(frame, "dead", "[@player,dead] 1; 0")

   self.BindingsFrame = frame
   addon:RegisterBindingModule(frame, 80)
end

function BlizzardUI:ApplyConfig()
   local frame = self.BindingsFrame
   if not frame or InCombatLockdown() then return end

   local autoFocus = self:IsAutoFocusEnabled()
   if not autoFocus then
      self.oocPaused = true
      self.focusedAdapterId = nil
   else
      self.oocPaused = false
   end

   ClearOverrideBindings(frame)
   frame:SetAttribute("hasBindings", false)
   frame:SetAttribute("enabled", self:IsEnabled())
   frame:SetAttribute("autoFocus", autoFocus)
   frame:SetAttribute("oocModal", GamePadState.IsModalOpen() or not GamePadState.IsFocused())

   frame:SetAttribute("keyConfirm", self:GetSlotBind("FACED"))
   frame:SetAttribute("keyCancel",  self:GetSlotBind("FACER"))
   frame:SetAttribute("keyAux1",    self:GetSlotBind("FACEL"))
   frame:SetAttribute("keyAux2",    self:GetSlotBind("FACEU"))
   frame:SetAttribute("keyUp",      self:GetSlotBind("DPADU"))
   frame:SetAttribute("keyDown",    self:GetSlotBind("DPADD"))
   frame:SetAttribute("keyLeft",    self:GetSlotBind("DPADL"))
   frame:SetAttribute("keyRight",   self:GetSlotBind("DPADR"))

   local focusByMod = { [""] = {}, ["TRIG"] = {} }
   local modifiers = addon.GamePadModifierList or {}
   for _, mod in ipairs(modifiers) do
      focusByMod[mod] = {}
      focusByMod[mod .. "TRIG"] = {}
   end
   local function AddFocusKey(modKey, bind)
      local list = focusByMod[modKey]
      if not list then return end
      for _, existing in ipairs(list) do
         if existing == bind then return end
      end
      table.insert(list, bind)
   end
   if config.PadActions then
      for _, attributes in pairs(config.PadActions) do
         local bind = self:SanitizeBind(attributes.BIND)
         if bind ~= "" then
            if attributes.ACTION == "UIFOCUS" then
               AddFocusKey("", bind)
            end
            if attributes.TRIGACTION == "UIFOCUS" then
               AddFocusKey("TRIG", bind)
            end
            for _, mod in ipairs(modifiers) do
               if attributes[mod .. "ACTION"] == "UIFOCUS" then
                  AddFocusKey(mod, bind)
               end
               if attributes[mod .. "TRIGACTION"] == "UIFOCUS" then
                  AddFocusKey(mod .. "TRIG", bind)
               end
            end
         end
      end
   end
   local hasFocusBind = false
   for modKey, list in pairs(focusByMod) do
      if #list > 0 then
         hasFocusBind = true
      end
      frame:SetAttribute("focusKeyCount_" .. modKey, #list)
      for i, bind in ipairs(list) do
         frame:SetAttribute("focusKey_" .. modKey .. "_" .. i, bind)
      end
   end
   self.hasFocusBind = hasFocusBind

   self:Refresh()
   GamePadState.RequestBindingRefresh()
end

-------------------------------------------------------------------------------
-- Frame & Event Wiring
-------------------------------------------------------------------------------

function BlizzardUI:HookFrames()
   local onShowReset = function() self:ScheduleRefresh(true) end
   local onHideRefresh = function() self:ScheduleRefresh(false) end

   addon.Events:RegisterCallback("FOCUS_CHANGED", onHideRefresh, self)
   addon.Events:RegisterCallback("EDIT_MODE_CHANGED", onHideRefresh, self)
   addon.Events:RegisterCallback("MODAL_VISIBILITY_CHANGED", onHideRefresh, self)

   local eventFrame = CreateFrame("Frame", ADDON .. "BlizzardUIEventFrame", UIParent)
   eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
   eventFrame:RegisterEvent("ADDON_LOADED")
   eventFrame:RegisterEvent("CVAR_UPDATE")
   eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
   eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
   pcall(eventFrame.RegisterEvent, eventFrame, "GAME_PAD_ACTIVE_CHANGED")
   pcall(eventFrame.RegisterEvent, eventFrame, "GAMEPAD_UI_ENABLED_CHANGED")

   local resetEvents = {}
   for _, adapter in ipairs(self.adapters) do
      if adapter.hookFrames then
         adapter.hookFrames(onShowReset, onHideRefresh)
      end
      if adapter.events then
         for _, ev in ipairs(adapter.events) do
            pcall(eventFrame.RegisterEvent, eventFrame, ev)
         end
      end
      if adapter.resetEvents then
         for ev, flag in pairs(adapter.resetEvents) do
            if flag then
               resetEvents[ev] = true
            end
         end
      end
   end

   eventFrame:SetScript("OnEvent", function(_, event, ...)
      if event == "ADDON_LOADED" then
         local loadedName = ...
         local hooked = false
         for _, adapter in ipairs(self.adapters) do
            if adapter.onAddonLoaded
               and adapter.onAddonLoaded(loadedName, onShowReset, onHideRefresh) then
               hooked = true
            end
         end
         if hooked then
            self:ScheduleRefresh(false)
         end
         return
      end
      self:ScheduleRefresh(resetEvents[event] and true or false)
   end)
   self.EventFrame = eventFrame
end

-------------------------------------------------------------------------------
-- Lifecycle Registration
-------------------------------------------------------------------------------

local function InitBlizzardUI()
   BlizzardUI:CreateVisuals()
   BlizzardUI:CreateBindingsFrame()
   BlizzardUI:HookFrames()
   for _, fn in ipairs(BlizzardUI.initCallbacks) do
      fn(BlizzardUI)
   end
   addon:AddApplyCallback(GenerateClosure(BlizzardUI.ApplyConfig, BlizzardUI))
end

addon:AddInitCallback(InitBlizzardUI)
