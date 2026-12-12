local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- LootFrame Adapter (Retail ScrollBox + Classic LootButton Fallback)
-------------------------------------------------------------------------------

BlizzardUI:RegisterAdapter({
   priority = 20,
   events = { "LOOT_OPENED", "LOOT_READY", "LOOT_SLOT_CLEARED", "LOOT_CLOSED" },
   resetEvents = { LOOT_OPENED = true },

   hookFrames = function(onShowReset, onHideRefresh)
      if LootFrame then
         LootFrame:HookScript("OnShow", onShowReset)
         LootFrame:HookScript("OnHide", onHideRefresh)
      end
   end,

   getContext = function(ui)
      if not (LootFrame and LootFrame:IsShown()) then return nil end

      local entries = {}
      local scrollBox = LootFrame.ScrollBox

      if scrollBox and scrollBox.GetDataProvider then
         local dp = scrollBox:GetDataProvider()
         if dp and dp.GetSize then
            for i = 1, dp:GetSize() do
               local data = dp:Find(i)
               if data and data.slotIndex then
                  local hasItem = (LootSlotHasItem and LootSlotHasItem(data.slotIndex))
                     or (GetLootSlotInfo and GetLootSlotInfo(data.slotIndex) ~= nil)
                  if hasItem then
                     table.insert(entries, {
                        dataIdx = i,
                        data = data,
                        slotIndex = data.slotIndex,
                     })
                  end
               end
            end
         end
      else
         local numBtns = LOOTFRAME_NUMBUTTONS or 4
         for i = 1, numBtns do
            local btn = _G["LootButton" .. i]
            if btn and btn:IsVisible() then
               table.insert(entries, {
                  frame = btn,
                  slotIndex = btn.slot or i,
               })
            end
         end
      end

      local closeBtn = LootFrame.ClosePanelButton or LootFrameCloseButton

      return {
         kind = "LOOT",
         key = "LOOT",
         anchorFrame = LootFrame,
         isList = true,
         items = entries,
         cancelBtn = closeBtn,
         confirmLabel = #entries > 0 and (LOOT or "Loot") or nil,
         cancelLabel = CLOSE or "Close",
         getTargetFrame = function(idx)
            local entry = entries[idx]
            if not entry then return nil end
            if entry.frame then
               return entry.frame
            end
            if scrollBox then
               local frame = scrollBox:FindFrame(entry.data)
               if not frame and scrollBox.ScrollToElementDataIndex then
                  scrollBox:ScrollToElementDataIndex(entry.dataIdx)
                  frame = scrollBox:FindFrame(entry.data)
               end
               return frame
            end
            return nil
         end,
         onHighlight = function(idx, frame)
            local entry = entries[idx]
            if entry and entry.slotIndex and frame and frame:IsVisible() and GameTooltip then
               GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
               GameTooltip:SetLootItem(entry.slotIndex)
               GameTooltip:Show()
               ui.tooltipShown = true
            else
               ui:HideTooltip()
            end
         end,
         onConfirm = function(idx)
            local entry = entries[idx]
            if not entry then return end
            if entry.slotIndex and LootSlot then
               LootSlot(entry.slotIndex)
            elseif entry.frame and entry.frame.Click then
               entry.frame:Click()
            end
         end,
         onCancel = function()
            if CloseLoot then
               CloseLoot()
            end
         end,
      }
   end,
})
