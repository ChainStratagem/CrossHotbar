local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- Curated Simple Scroll/Close Frames Adapter
-------------------------------------------------------------------------------

local SIMPLE_FRAMES = {
   {
      key = "ITEM_TEXT",
      frameName = "ItemTextFrame",
      scrollGlobal = "ItemTextScrollFrame",
      prevBtnGlobal = "ItemTextPrevPageButton",
      nextBtnGlobal = "ItemTextNextPageButton",
      prevFn = function()
         if ItemTextPrevPage then
            ItemTextPrevPage()
         end
      end,
      nextFn = function()
         if ItemTextNextPage then
            ItemTextNextPage()
         end
      end,
      closeFn = function()
         if CloseItemText then
            CloseItemText()
         elseif ItemTextFrame and ItemTextFrame.Hide then
            ItemTextFrame:Hide()
         end
      end,
      events = { "ITEM_TEXT_BEGIN", "ITEM_TEXT_READY", "ITEM_TEXT_CLOSED" },
      resetEvents = { ITEM_TEXT_BEGIN = true, ITEM_TEXT_READY = true },
   },
   {
      key = "DEATH_RECAP",
      frameName = "DeathRecapFrame",
      addonName = "Blizzard_DeathRecap",
      scrollKey = "ScrollBox",
      scrollFallbackKey = "ScrollFrame",
      scrollGlobal = "DeathRecapFrameScrollFrame",
   },
   {
      key = "ITEM_REF_TOOLTIP",
      frameName = "ItemRefTooltip",
   },
}

-- begin: SimpleFrames helpers
-- Used by: SimpleFrames
local SimpleFrames = {}
local hookedFrames = {}

function SimpleFrames.HookEntry(entry, onShowReset, onHideRefresh)
   local frame = _G[entry.frameName]
   if not frame or hookedFrames[frame] or not frame.HookScript then
      return false
   end
   hookedFrames[frame] = true
   frame:HookScript("OnShow", onShowReset)
   frame:HookScript("OnHide", onHideRefresh)
   return true
end

function SimpleFrames.CollectEvents()
   local events = {}
   local seen = {}
   local resetEvents = {}
   for _, entry in ipairs(SIMPLE_FRAMES) do
      if entry.events then
         for _, ev in ipairs(entry.events) do
            if not seen[ev] then
               seen[ev] = true
               table.insert(events, ev)
            end
         end
      end
      if entry.resetEvents then
         for ev, flag in pairs(entry.resetEvents) do
            if flag then
               resetEvents[ev] = true
            end
         end
      end
   end
   return events, resetEvents
end

function SimpleFrames.GetScrollWidgets(frame, entry)
   if not frame then return nil, nil end
   local primary = entry.scrollKey and frame[entry.scrollKey]
   if primary then
      if primary.ScrollInDirection or primary.GetScrollPercentage then
         return primary, nil
      end
      return nil, primary
   end
   local fallback = (entry.scrollFallbackKey and frame[entry.scrollFallbackKey])
      or (entry.scrollGlobal and _G[entry.scrollGlobal])
   if fallback then
      if fallback.ScrollInDirection or fallback.GetScrollPercentage then
         return fallback, nil
      end
      return nil, fallback
   end
   return nil, nil
end

function SimpleFrames.GetCloseButton(frame)
   if not frame then return nil end
   local name = frame.GetName and frame:GetName()
   return frame.ClosePanelButton
      or frame.CloseButton
      or (name and _G[name .. "CloseButton"])
      or nil
end
-- end: SimpleFrames helpers

local collectedEvents, collectedResetEvents = SimpleFrames.CollectEvents()

BlizzardUI:RegisterAdapter({
   name = "SimpleFrames",
   priority = 70,
   events = collectedEvents,
   resetEvents = collectedResetEvents,

   hookFrames = function(onShowReset, onHideRefresh)
      for _, entry in ipairs(SIMPLE_FRAMES) do
         SimpleFrames.HookEntry(entry, onShowReset, onHideRefresh)
      end
   end,

   onAddonLoaded = function(loadedName, onShowReset, onHideRefresh)
      local hooked = false
      for _, entry in ipairs(SIMPLE_FRAMES) do
         if entry.addonName and entry.addonName == loadedName then
            if SimpleFrames.HookEntry(entry, onShowReset, onHideRefresh) then
               hooked = true
            end
         end
      end
      return hooked
   end,

   getContext = function(ui)
      for _, entry in ipairs(SIMPLE_FRAMES) do
         local frame = _G[entry.frameName]
         if frame and frame:IsShown() then
            local scrollBox, scrollFrame = SimpleFrames.GetScrollWidgets(frame, entry)
            local scrollWidget = scrollBox or scrollFrame
            local prevBtn = entry.prevBtnGlobal and _G[entry.prevBtnGlobal]
            local nextBtn = entry.nextBtnGlobal and _G[entry.nextBtnGlobal]
            local hasPages = (prevBtn and prevBtn:IsVisible())
               or (nextBtn and nextBtn:IsVisible())
               or false
            local closeBtn = SimpleFrames.GetCloseButton(frame)

            local legendItems = nil
            if hasPages then
               legendItems = {}
               if scrollWidget and ui:CanScrollWidget(scrollWidget) then
                  local scrollIcons = addon:GetButtonIcon("DPADU") .. addon:GetButtonIcon("DPADD")
                  table.insert(
                     legendItems,
                     scrollIcons .. " " .. (addon.Locale.BLIZZARDUI_SCROLL or "Scroll")
                  )
               end
               local pageIcons = addon:GetButtonIcon("DPADL") .. addon:GetButtonIcon("DPADR")
               table.insert(
                  legendItems,
                  pageIcons .. " " .. (addon.Locale.BLIZZARDUI_PAGE or "Page")
               )
               table.insert(
                  legendItems,
                  addon:GetButtonIcon("FACER") .. " " .. (CLOSE or "Close")
               )
            end

            return {
               kind = entry.key,
               key = "SIMPLE:" .. entry.key,
               anchorFrame = frame,
               items = {},
               scrollBox = scrollBox,
               scrollFrame = scrollFrame,
               legendItems = legendItems,
               cancelLabel = CLOSE or "Close",
               onStep = hasPages and function(delta, isVertical)
                  if isVertical then
                     if scrollWidget then
                        ui:ScrollWidget(scrollWidget, delta)
                     end
                  elseif delta < 0 and ui:IsButtonUsable(prevBtn) then
                     if entry.prevFn then
                        entry.prevFn()
                     else
                        prevBtn:Click()
                     end
                  elseif delta > 0 and ui:IsButtonUsable(nextBtn) then
                     if entry.nextFn then
                        entry.nextFn()
                     else
                        nextBtn:Click()
                     end
                  end
                  return true
               end or nil,
               onCancel = function()
                  ui:CloseFrameSafe(frame, entry.closeFn, closeBtn)
               end,
            }
         end
      end
      return nil
   end,
})
