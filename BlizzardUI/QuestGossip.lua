local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- GossipFrame & QuestFrame Adapters
-------------------------------------------------------------------------------

local function CloseGossipSafe()
   if C_GossipInfo and C_GossipInfo.CloseGossip then
      C_GossipInfo.CloseGossip()
   elseif CloseGossip then
      CloseGossip()
   end
end

local function IsClickableGossipType(buttonType)
   if not buttonType then return false end
   return buttonType == GOSSIP_BUTTON_TYPE_OPTION
      or buttonType == GOSSIP_BUTTON_TYPE_AVAILABLE_QUEST
      or buttonType == GOSSIP_BUTTON_TYPE_ACTIVE_QUEST
end

BlizzardUI:RegisterAdapter({
   priority = 30,
   events = { "GOSSIP_SHOW", "GOSSIP_CLOSED" },
   resetEvents = { GOSSIP_SHOW = true },

   hookFrames = function(onShowReset, onHideRefresh)
      if GossipFrame then
         GossipFrame:HookScript("OnShow", onShowReset)
         GossipFrame:HookScript("OnHide", onHideRefresh)
      end
   end,

   getContext = function(ui)
      if not (GossipFrame and GossipFrame:IsShown()) then return nil end

      local entries = {}
      local scrollBox = GossipFrame.GreetingPanel and GossipFrame.GreetingPanel.ScrollBox

      if scrollBox and scrollBox.GetDataProvider then
         local dp = scrollBox:GetDataProvider()
         if dp and dp.GetSize then
            for i = 1, dp:GetSize() do
               local data = dp:Find(i)
               if data and IsClickableGossipType(data.buttonType) then
                  table.insert(entries, {
                     dataIdx = i,
                     data = data,
                  })
               end
            end
         end
      else
         local numBtns = NUMGOSSIPBUTTONS or 32
         for i = 1, numBtns do
            local btn = _G["GossipTitleButton" .. i]
            if btn and btn:IsVisible() then
               table.insert(entries, { frame = btn })
            end
         end
      end

      local closeBtn = (GossipFrame.GreetingPanel and GossipFrame.GreetingPanel.GoodbyeButton)
         or GossipFrameGreetingGoodbyeButton

      return {
         kind = "GOSSIP",
         key = "GOSSIP",
         anchorFrame = GossipFrame,
         isList = true,
         items = entries,
         cancelBtn = closeBtn,
         confirmLabel = #entries > 0 and (addon.Locale.CONFIG_FOOTER_SELECT or "Select") or nil,
         cancelLabel = ui:ButtonLabel(closeBtn, CLOSE or "Close"),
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
         onConfirm = function(idx)
            local entry = entries[idx]
            if not entry then return end
            local frame = entry.frame or (scrollBox and scrollBox:FindFrame(entry.data))
            if frame and frame:IsVisible() and frame.Click then
               frame:Click()
               return
            end
            local data = entry.data
            local info = data and data.info
            if not info or not C_GossipInfo then return end
            if data.buttonType == GOSSIP_BUTTON_TYPE_OPTION and info.gossipOptionID then
               C_GossipInfo.SelectOption(info.gossipOptionID)
            elseif data.buttonType == GOSSIP_BUTTON_TYPE_AVAILABLE_QUEST and info.questID then
               C_GossipInfo.SelectAvailableQuest(info.questID)
            elseif data.buttonType == GOSSIP_BUTTON_TYPE_ACTIVE_QUEST and info.questID then
               C_GossipInfo.SelectActiveQuest(info.questID)
            end
         end,
         onCancel = function()
            CloseGossipSafe()
         end,
      }
   end,
})

BlizzardUI:RegisterAdapter({
   priority = 40,
   events = { "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED" },
   resetEvents = {
      QUEST_GREETING = true,
      QUEST_DETAIL = true,
      QUEST_PROGRESS = true,
      QUEST_COMPLETE = true,
   },

   hookFrames = function(onShowReset, onHideRefresh)
      if QuestFrame then
         QuestFrame:HookScript("OnShow", onShowReset)
         QuestFrame:HookScript("OnHide", onHideRefresh)
      end
      for _, panelName in ipairs({
         "QuestFrameGreetingPanel",
         "QuestFrameDetailPanel",
         "QuestFrameProgressPanel",
         "QuestFrameRewardPanel",
      }) do
         local subPanel = _G[panelName]
         if subPanel then
            subPanel:HookScript("OnShow", onShowReset)
         end
      end
   end,

   getContext = function(ui)
      if not (QuestFrame and QuestFrame:IsShown()) then return nil end

      if QuestFrameGreetingPanel and QuestFrameGreetingPanel:IsShown() then
         local buttons = {}
         if QuestFrameGreetingPanel.titleButtonPool then
            for btn in QuestFrameGreetingPanel.titleButtonPool:EnumerateActive() do
               if btn and btn:IsVisible() then
                  table.insert(buttons, btn)
               end
            end
         else
            for i = 1, 32 do
               local btn = _G["QuestTitleButton" .. i]
               if btn and btn:IsVisible() then
                  table.insert(buttons, btn)
               end
            end
         end
         table.sort(buttons, function(a, b)
            return (a:GetTop() or 0) > (b:GetTop() or 0)
         end)

         local closeBtn = QuestFrameGreetingGoodbyeButton

         return {
            kind = "QUEST_GREETING",
            key = "QUEST_GREETING",
            anchorFrame = QuestFrame,
            isList = true,
            items = buttons,
            cancelBtn = closeBtn,
            confirmLabel = #buttons > 0 and (addon.Locale.CONFIG_FOOTER_SELECT or "Select") or nil,
            cancelLabel = ui:ButtonLabel(closeBtn, CLOSE or "Close"),
            onConfirm = function(idx)
               local btn = buttons[idx]
               if ui:IsButtonUsable(btn) then
                  btn:Click()
               end
            end,
            onCancel = function()
               if CloseQuest then CloseQuest() end
            end,
         }
      end

      if QuestFrameDetailPanel and QuestFrameDetailPanel:IsShown() then
         local acceptBtn = QuestFrameAcceptButton
         local declineBtn = QuestFrameDeclineButton
         local usableAccept = ui:IsButtonUsable(acceptBtn)
         return {
            kind = "QUEST_DETAIL",
            key = "QUEST_DETAIL",
            anchorFrame = QuestFrame,
            items = usableAccept and { acceptBtn } or {},
            confirmBtn = usableAccept and acceptBtn or nil,
            cancelBtn = ui:IsButtonUsable(declineBtn) and declineBtn or nil,
            confirmLabel = usableAccept and ui:ButtonLabel(acceptBtn, ACCEPT or "Accept") or nil,
            cancelLabel = ui:ButtonLabel(declineBtn, DECLINE or "Decline"),
            scrollFrame = QuestDetailScrollFrame,
            onConfirm = function()
               if ui:IsButtonUsable(acceptBtn) then
                  acceptBtn:Click()
               end
            end,
            onCancel = function()
               if ui:IsButtonUsable(declineBtn) then
                  declineBtn:Click()
               elseif CloseQuest then
                  CloseQuest()
               end
            end,
         }
      end

      if QuestFrameProgressPanel and QuestFrameProgressPanel:IsShown() then
         local completeBtn = QuestFrameCompleteButton
         local cancelBtn = QuestFrameGoodbyeButton
         local usableComplete = ui:IsButtonUsable(completeBtn)
         local usableCancel = ui:IsButtonUsable(cancelBtn)
         return {
            kind = "QUEST_PROGRESS",
            key = "QUEST_PROGRESS",
            anchorFrame = QuestFrame,
            items = usableComplete and { completeBtn } or (usableCancel and { cancelBtn } or {}),
            confirmBtn = usableComplete and completeBtn or nil,
            cancelBtn = usableCancel and cancelBtn or nil,
            confirmLabel = usableComplete and ui:ButtonLabel(completeBtn, CONTINUE or "Continue") or nil,
            cancelLabel = ui:ButtonLabel(cancelBtn, CANCEL or "Cancel"),
            scrollFrame = QuestProgressScrollFrame,
            onConfirm = function()
               if ui:IsButtonUsable(completeBtn) then
                  completeBtn:Click()
               end
            end,
            onCancel = function()
               if ui:IsButtonUsable(cancelBtn) then
                  cancelBtn:Click()
               elseif CloseQuest then
                  CloseQuest()
               end
            end,
         }
      end

      if QuestFrameRewardPanel and QuestFrameRewardPanel:IsShown() then
         local completeBtn = QuestFrameCompleteQuestButton
         local cancelBtn = QuestFrameCancelButton
         local choiceButtons = {}
         local numChoices = GetNumQuestChoices and GetNumQuestChoices() or 0
         if numChoices > 1 and QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons then
            for _, btn in pairs(QuestInfoRewardsFrame.RewardButtons) do
               if btn and btn:IsVisible() and btn.type == "choice" then
                  table.insert(choiceButtons, btn)
               end
            end
            table.sort(choiceButtons, function(a, b)
               local ay, by = a:GetTop() or 0, b:GetTop() or 0
               if math.abs(ay - by) > 10 then
                  return ay > by
               end
               return (a:GetLeft() or 0) < (b:GetLeft() or 0)
            end)
         end

         local hasChoices = #choiceButtons > 1
         local items = {}
         if hasChoices then
            for _, btn in ipairs(choiceButtons) do
               table.insert(items, btn)
            end
         end
         if ui:IsButtonUsable(completeBtn) then
            table.insert(items, completeBtn)
         end

         return {
            kind = "QUEST_REWARD",
            key = "QUEST_REWARD",
            anchorFrame = QuestFrame,
            items = items,
            choiceCount = hasChoices and #choiceButtons or 0,
            confirmBtn = ui:IsButtonUsable(completeBtn) and completeBtn or nil,
            cancelBtn = ui:IsButtonUsable(cancelBtn) and cancelBtn or nil,
            getConfirmLabel = function(idx)
               if hasChoices and idx <= #choiceButtons then
                  return addon.Locale.CONFIG_FOOTER_SELECT or "Select"
               end
               return ui:IsButtonUsable(completeBtn)
                  and ui:ButtonLabel(completeBtn, COMPLETE_QUEST or "Complete")
                  or nil
            end,
            cancelLabel = ui:ButtonLabel(cancelBtn, CANCEL or "Cancel"),
            scrollFrame = QuestRewardScrollFrame,
            onHighlight = function(idx, frame)
               if hasChoices and idx <= #choiceButtons and frame and frame:IsVisible() and GameTooltip then
                  GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
                  if frame.objectType == "currency" and GameTooltip.SetQuestCurrency then
                     GameTooltip:SetQuestCurrency("choice", frame:GetID())
                  else
                     GameTooltip:SetQuestItem("choice", frame:GetID())
                  end
                  GameTooltip:Show()
                  ui.tooltipShown = true
               else
                  ui:HideTooltip()
               end
            end,
            onConfirm = function(idx)
               if hasChoices and idx <= #choiceButtons then
                  local choiceBtn = choiceButtons[idx]
                  if choiceBtn and choiceBtn.Click then
                     choiceBtn:Click()
                  end
                  -- Move focus to Complete Quest so a second confirm turns it in.
                  if ui:IsButtonUsable(completeBtn) then
                     ui.navIndex = #items
                     ui:UpdateVisuals()
                  end
                  return
               end
               if ui:IsButtonUsable(completeBtn) then
                  local picked = QuestInfoFrame and QuestInfoFrame.itemChoice or 0
                  if hasChoices and picked == 0 and choiceButtons[1] and choiceButtons[1].Click then
                     choiceButtons[1]:Click()
                     return
                  end
                  completeBtn:Click()
               end
            end,
            onCancel = function()
               if ui:IsButtonUsable(cancelBtn) then
                  cancelBtn:Click()
               elseif CloseQuest then
                  CloseQuest()
               end
            end,
         }
      end

      return nil
   end,
})
