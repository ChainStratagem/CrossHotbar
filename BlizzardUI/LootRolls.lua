local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- GroupLootFrame1..4 Adapter (Direct Face Buttons + DPADU/DPADD Item Switch)
-------------------------------------------------------------------------------

local activeRollID = nil

-- begin: LootRolls helpers
-- Used by: LootRolls
local LootRolls = {}

function LootRolls.GetVisibleFrames()
   local frames = {}
   local maxFrames = NUM_GROUP_LOOT_FRAMES or 4
   for i = 1, maxFrames do
      local f = _G["GroupLootFrame" .. i]
      if f and f:IsVisible() and f.rollID then
         table.insert(frames, f)
      end
   end
   -- Sort top-to-bottom visually so DPADU/DPADD match screen order.
   table.sort(frames, function(a, b)
      return (a:GetTop() or 0) > (b:GetTop() or 0)
   end)
   return frames
end

function LootRolls.GetButton(rollFrame, key)
   if not rollFrame then return nil end
   if rollFrame[key] then return rollFrame[key] end
   local container = rollFrame.LootButtonContainer
   if container and container[key] then return container[key] end
   local name = rollFrame.GetName and rollFrame:GetName()
   if name and _G[name .. key] then
      return _G[name .. key]
   end
   return nil
end

function LootRolls.FormatLegendItem(slotKey, enabled, label)
   local icon = addon:GetButtonIcon(slotKey)
   if enabled then
      return icon .. " " .. label
   end
   return "|cff888888" .. icon .. " " .. label .. "|r"
end
-- end: LootRolls helpers

BlizzardUI:RegisterAdapter({
   name = "LootRolls",
   priority = 25,
   events = {
      "START_LOOT_ROLL",
      "CANCEL_LOOT_ROLL",
      "CANCEL_ALL_LOOT_ROLLS",
      "LOOT_ROLLS_COMPLETE",
   },

   hookFrames = function(onShowReset, onHideRefresh)
      local maxFrames = NUM_GROUP_LOOT_FRAMES or 4
      for i = 1, maxFrames do
         local f = _G["GroupLootFrame" .. i]
         if f then
            f:HookScript("OnShow", onShowReset)
            f:HookScript("OnHide", onHideRefresh)
         end
      end
   end,

   getContext = function(ui)
      local frames = LootRolls.GetVisibleFrames()
      if #frames == 0 then
         activeRollID = nil
         return nil
      end

      local frameIdx = 1
      if activeRollID then
         for i, f in ipairs(frames) do
            if f.rollID == activeRollID then
               frameIdx = i
               break
            end
         end
      end
      local rollFrame = frames[frameIdx]
      activeRollID = rollFrame.rollID

      -- Anchor legend bar above the top-most visible roll frame so it stays clear of CrossHotbar.
      local topFrame = frames[1]

      local canNeed, canGreed, canDisenchant, canTransmog
      if rollFrame.rollID and GetLootRollItemInfo then
         local _, _, _, _, _, cNeed, cGreed, cDE, _, _, _, _, cTmog =
            GetLootRollItemInfo(rollFrame.rollID)
         canNeed = cNeed and true or false
         canGreed = cGreed and true or false
         canDisenchant = cDE and true or false
         canTransmog = cTmog and true or false
      end

      -- Retail uses NeedButton; Classic / Forever use RollButton.
      local needBtn = LootRolls.GetButton(rollFrame, "NeedButton")
         or LootRolls.GetButton(rollFrame, "RollButton")
      local greedBtn = LootRolls.GetButton(rollFrame, "GreedButton")
      local transmogBtn = LootRolls.GetButton(rollFrame, "TransmogButton")
      local disenchantBtn = LootRolls.GetButton(rollFrame, "DisenchantButton")
      local passBtn = LootRolls.GetButton(rollFrame, "PassButton")

      local needUsable = (needBtn and ui:IsButtonUsable(needBtn))
         or (not needBtn and canNeed)
         or false
      local greedUsable = (greedBtn and ui:IsButtonUsable(greedBtn))
         or (not greedBtn and canGreed)
         or false
      local passUsable = (passBtn and ui:IsButtonUsable(passBtn))
         or (not passBtn and rollFrame.rollID ~= nil)
         or false

      local aux2Btn, aux2Type, aux2Label, aux2Usable = nil, nil, nil, false
      if transmogBtn and transmogBtn:IsVisible() then
         aux2Btn = transmogBtn
         aux2Type = 4
         aux2Label = TRANSMOGRIFY or "Transmog"
         aux2Usable = ui:IsButtonUsable(transmogBtn)
      elseif disenchantBtn and disenchantBtn:IsVisible() then
         aux2Btn = disenchantBtn
         aux2Type = 3
         aux2Label = ROLL_DISENCHANT or "Disenchant"
         aux2Usable = ui:IsButtonUsable(disenchantBtn)
      elseif not transmogBtn and canTransmog then
         aux2Type = 4
         aux2Label = TRANSMOGRIFY or "Transmog"
         aux2Usable = true
      elseif not disenchantBtn and canDisenchant then
         aux2Type = 3
         aux2Label = ROLL_DISENCHANT or "Disenchant"
         aux2Usable = true
      end

      local legendItems = {}
      if #frames > 1 then
         local itemLabel = string.format("%s (%d/%d)", ITEMS or "Item", frameIdx, #frames)
         local navIcons = addon:GetButtonIcon("DPADU") .. addon:GetButtonIcon("DPADD")
         table.insert(legendItems, navIcons .. " " .. itemLabel)
      end
      if (needBtn and needBtn:IsVisible()) or (not needBtn and canNeed ~= nil) then
         table.insert(legendItems, LootRolls.FormatLegendItem("FACED", needUsable, NEED or "Need"))
      end
      if (greedBtn and greedBtn:IsVisible()) or (not greedBtn and canGreed ~= nil) then
         table.insert(
            legendItems, LootRolls.FormatLegendItem("FACEL", greedUsable, GREED or "Greed")
         )
      end
      if aux2Label then
         table.insert(legendItems, LootRolls.FormatLegendItem("FACEU", aux2Usable, aux2Label))
      end
      if (passBtn and passBtn:IsVisible()) or (not passBtn and rollFrame.rollID ~= nil) then
         table.insert(legendItems, LootRolls.FormatLegendItem("FACER", passUsable, PASS or "Pass"))
      end

      local function DoRoll(btn, usable, rollType)
         if not usable then return end
         if rollFrame.rollID and RollOnLoot then
            RollOnLoot(rollFrame.rollID, rollType)
         elseif btn and ui:IsButtonUsable(btn) then
            btn:Click()
         end
      end

      return {
         kind = "LOOT_ROLL",
         key = "LOOT_ROLL:" .. tostring(rollFrame.rollID),
         anchorFrame = topFrame,
         legendAbove = true,
         chevronTarget = rollFrame,
         isList = true,
         items = { rollFrame },
         usesAux = true,
         legendItems = legendItems,
         onStep = function(delta, isVertical)
            if isVertical and #frames > 1 then
               local nextFrameIdx = ((frameIdx - 1 + delta) % #frames) + 1
               activeRollID = frames[nextFrameIdx].rollID
               ui:Refresh(true, true)
            end
            return true
         end,
         onHighlight = function()
            if rollFrame.rollID and rollFrame:IsVisible() and GameTooltip then
               GameTooltip:SetOwner(rollFrame, "ANCHOR_RIGHT")
               GameTooltip:SetLootRollItem(rollFrame.rollID)
               GameTooltip:Show()
               ui.tooltipShown = true
            else
               ui:HideTooltip()
            end
         end,
         onConfirm = function() DoRoll(needBtn, needUsable, 1) end,
         onAux1    = function() DoRoll(greedBtn, greedUsable, 2) end,
         onAux2    = function() if aux2Type then DoRoll(aux2Btn, aux2Usable, aux2Type) end end,
         onCancel  = function() DoRoll(passBtn, passUsable, 0) end,
      }
   end,
})

-------------------------------------------------------------------------------
-- GroupLootHistoryFrame / LootHistoryFrame Adapter (Scroll + Close)
-------------------------------------------------------------------------------

-- begin: LootHistory helpers
-- Used by: LootHistory
local LootHistory = {}

function LootHistory.GetActiveFrame()
   if GroupLootHistoryFrame and GroupLootHistoryFrame:IsShown() then
      return GroupLootHistoryFrame
   end
   if LootHistoryFrame and LootHistoryFrame:IsShown() then
      return LootHistoryFrame
   end
   return nil
end

function LootHistory.GetScrollWidgets(frame)
   if not frame then return nil, nil end
   if frame.ScrollBox then
      return frame.ScrollBox, nil
   end
   local sf = frame.ScrollFrame or LootHistoryFrameScrollFrame
   return nil, sf
end
-- end: LootHistory helpers

BlizzardUI:RegisterAdapter({
   name = "LootHistory",
   priority = 65,
   events = {
      "LOOT_HISTORY_UPDATE_DROP",
      "LOOT_HISTORY_UPDATE_ENCOUNTER",
      "LOOT_HISTORY_FULL_UPDATE",
      "LOOT_HISTORY_AUTO_SHOW",
      "LOOT_HISTORY_ROLL_CHANGED",
      "LOOT_HISTORY_ROLL_COMPLETE",
   },

   hookFrames = function(onShowReset, onHideRefresh)
      for _, frameName in ipairs({ "GroupLootHistoryFrame", "LootHistoryFrame" }) do
         local frame = _G[frameName]
         if frame and frame.HookScript then
            frame:HookScript("OnShow", onShowReset)
            frame:HookScript("OnHide", onHideRefresh)
         end
      end
   end,

   getContext = function(ui)
      local frame = LootHistory.GetActiveFrame()
      if not frame then return nil end

      local scrollBox, scrollFrame = LootHistory.GetScrollWidgets(frame)
      local closeBtn = frame.ClosePanelButton
         or frame.CloseButton
         or LootHistoryFrameCloseButton

      return {
         kind = "LOOT_HISTORY",
         key = "LOOT_HISTORY",
         anchorFrame = frame,
         items = {},
         scrollBox = scrollBox,
         scrollFrame = scrollFrame,
         cancelLabel = CLOSE or "Close",
         onCancel = function()
            ui:CloseFrameSafe(frame, nil, closeBtn)
         end,
      }
   end,
})
