local _, addon = ...
local Tests = addon.Tests
if not Tests then return end

-------------------------------------------------------------------------------
-- BlizzardUI Sanity Tests (Frames, Child Keys, and APIs Used by Adapters)
-------------------------------------------------------------------------------

-- begin: RunBlizzardUITests helpers
local function CheckCore(T, ctx)
   local ui = addon.BlizzardUI
   if not ui then
      T.Fail(ctx, "addon.BlizzardUI", "not initialized")
      return
   end
   T.Pass(ctx, "addon.BlizzardUI")

   T.CheckFrame(ctx, "BlizzardUI.BindingsFrame", ui.BindingsFrame, { "GetAttribute" })
   T.CheckFrame(ctx, "BlizzardUI.EventFrame", ui.EventFrame)
   T.CheckFrame(ctx, "BlizzardUI.ActionButton", ui.ActionButton)
   T.CheckFrame(ctx, "BlizzardUI.DirButton", ui.DirButton)
   T.CheckFrame(ctx, "BlizzardUI.FocusButton", ui.FocusButton)

   local adapterCount = ui.adapters and #ui.adapters or 0
   if adapterCount >= 14 then
      T.Pass(ctx, "BlizzardUI adapters registered", tostring(adapterCount))
   else
      T.Fail(ctx, "BlizzardUI adapters registered", "expected >= 14, got " .. adapterCount)
   end
end

local function CheckPopupsAndReadyCheck(T, ctx)
   T.CheckFrame(ctx, "StaticPopup1", StaticPopup1, { "HookScript", "IsShown" })
   T.CheckAny(ctx, "StaticPopup1 button1", {
      { name = "StaticPopup1.GetButton", ok = StaticPopup1 and StaticPopup1.GetButton ~= nil },
      { name = "StaticPopup1.button1", ok = StaticPopup1 and StaticPopup1.button1 ~= nil },
      { name = "StaticPopup1Button1", ok = StaticPopup1Button1 ~= nil },
   })
   T.CheckAny(ctx, "StaticPopup hooks", {
      { name = "StaticPopup_Show", ok = type(StaticPopup_Show) == "function" },
      {
         name = "StaticPopup_ForEachShownDialog",
         ok = type(StaticPopup_ForEachShownDialog) == "function",
      },
   })
   T.CheckFunc(ctx, "AcceptResurrect", _G, "AcceptResurrect")
   T.CheckFunc(ctx, "RepopMe", _G, "RepopMe")
   T.CheckFunc(ctx, "AcceptGroup", _G, "AcceptGroup")
   T.CheckFunc(ctx, "DeclineGroup", _G, "DeclineGroup")

   if LFGDungeonReadyDialog then
      T.CheckFrame(ctx, "LFGDungeonReadyDialog", LFGDungeonReadyDialog, { "HookScript", "IsShown" })
      local enterBtn = LFGDungeonReadyDialogEnterDungeonButton or LFGDungeonReadyDialog.enterButton
      local leaveBtn = LFGDungeonReadyDialogLeaveQueueButton or LFGDungeonReadyDialog.leaveButton
      T.CheckFrame(ctx, "LFGDungeonReady enter button", enterBtn, { "GetName" })
      T.CheckFrame(ctx, "LFGDungeonReady leave button", leaveBtn, { "GetName" })
   else
      T.Skip(ctx, "LFGDungeonReadyDialog", "not present on this client")
   end

   if PVPReadyDialog then
      T.CheckFrame(ctx, "PVPReadyDialog", PVPReadyDialog, { "HookScript", "IsShown" })
      local enterBtn = PVPReadyDialogEnterBattleButton or PVPReadyDialog.enterButton
      local leaveBtn = PVPReadyDialogLeaveQueueButton or PVPReadyDialog.leaveButton
      T.CheckFrame(ctx, "PVPReady enter button", enterBtn, { "GetName" })
      T.CheckFrame(ctx, "PVPReady leave button", leaveBtn, { "GetName" })
   else
      T.Skip(ctx, "PVPReadyDialog", "not present on this client")
   end

   if LFDRoleCheckPopup then
      T.CheckFrame(ctx, "LFDRoleCheckPopup", LFDRoleCheckPopup, { "HookScript", "IsShown" })
      T.CheckFrame(
         ctx, "LFDRoleCheckPopupAcceptButton", LFDRoleCheckPopupAcceptButton, { "GetName" }
      )
      T.CheckFrame(
         ctx, "LFDRoleCheckPopupDeclineButton", LFDRoleCheckPopupDeclineButton, { "GetName" }
      )
   else
      T.Skip(ctx, "LFDRoleCheckPopup", "not present on this client")
   end

   T.CheckFrame(ctx, "ReadyCheckFrame", ReadyCheckFrame, { "HookScript", "IsShown" })
   T.CheckAny(ctx, "ReadyCheck Yes button", {
      { name = "ReadyCheckFrameYesButton", ok = ReadyCheckFrameYesButton ~= nil },
      { name = "ReadyCheckFrame.YesButton", ok = ReadyCheckFrame and ReadyCheckFrame.YesButton },
   })
   T.CheckAny(ctx, "ReadyCheck No button", {
      { name = "ReadyCheckFrameNoButton", ok = ReadyCheckFrameNoButton ~= nil },
      { name = "ReadyCheckFrame.NoButton", ok = ReadyCheckFrame and ReadyCheckFrame.NoButton },
   })
   T.CheckFunc(ctx, "ConfirmReadyCheck", _G, "ConfirmReadyCheck")
end

local function DescribeChildren(frame)
   if not frame or not frame.GetChildren then return "no GetChildren" end
   local names = {}
   for i = 1, select("#", frame:GetChildren()) do
      local child = select(i, frame:GetChildren())
      local name = (child.GetName and child:GetName())
         or (child.GetDebugName and child:GetDebugName())
         or tostring(child)
      table.insert(names, name)
   end
   return #names > 0 and table.concat(names, ", ") or "0 children"
end

local function CheckLootAndRolls(T, ctx)
   T.CheckFrame(ctx, "LootFrame", LootFrame, { "HookScript", "IsShown" })
   T.CheckAny(ctx, "LootFrame entries", {
      {
         name = "LootFrame.ScrollBox.GetDataProvider",
         ok = LootFrame and LootFrame.ScrollBox
            and type(LootFrame.ScrollBox.GetDataProvider) == "function",
      },
      { name = "LootButton1", ok = LootButton1 ~= nil },
   })
   T.CheckAny(ctx, "LootFrame close button", {
      {
         name = "LootFrame.ClosePanelButton",
         ok = LootFrame and LootFrame.ClosePanelButton ~= nil,
      },
      { name = "LootFrameCloseButton", ok = LootFrameCloseButton ~= nil },
   })

   T.CheckFrame(ctx, "GroupLootFrame1", GroupLootFrame1, { "HookScript", "IsShown" })
   -- Retail uses NeedButton, Classic uses RollButton, Forever nests them in LootButtonContainer.
   local rollContainer = GroupLootFrame1 and GroupLootFrame1.LootButtonContainer
   if not T.CheckAny(ctx, "GroupLootFrame1 Need/Roll button", {
      {
         name = "GroupLootFrame1.NeedButton",
         ok = GroupLootFrame1 and GroupLootFrame1.NeedButton ~= nil,
      },
      {
         name = "GroupLootFrame1.LootButtonContainer.NeedButton",
         ok = rollContainer and rollContainer.NeedButton ~= nil,
      },
      { name = "GroupLootFrame1NeedButton", ok = GroupLootFrame1NeedButton ~= nil },
      {
         name = "GroupLootFrame1.RollButton",
         ok = GroupLootFrame1 and GroupLootFrame1.RollButton ~= nil,
      },
      {
         name = "GroupLootFrame1.LootButtonContainer.RollButton",
         ok = rollContainer and rollContainer.RollButton ~= nil,
      },
      { name = "GroupLootFrame1RollButton", ok = GroupLootFrame1RollButton ~= nil },
   }) and GroupLootFrame1 then
      local target = rollContainer or GroupLootFrame1
      T.Warn(ctx, "GroupLootFrame1 roll container children", DescribeChildren(target))
   end
   T.CheckFunc(ctx, "GetLootRollItemInfo", _G, "GetLootRollItemInfo")
   T.CheckFunc(ctx, "RollOnLoot", _G, "RollOnLoot")

   T.CheckAny(ctx, "Loot roll history frame", {
      {
         name = "GroupLootHistoryFrame",
         ok = GroupLootHistoryFrame ~= nil and GroupLootHistoryFrame.HookScript ~= nil,
      },
      {
         name = "LootHistoryFrame",
         ok = LootHistoryFrame ~= nil and LootHistoryFrame.HookScript ~= nil,
      },
   })
   T.CheckAny(ctx, "Loot roll history scroll widget", {
      {
         name = "GroupLootHistoryFrame.ScrollBox",
         ok = GroupLootHistoryFrame and GroupLootHistoryFrame.ScrollBox ~= nil,
      },
      {
         name = "LootHistoryFrame.ScrollFrame",
         ok = LootHistoryFrame and LootHistoryFrame.ScrollFrame ~= nil,
      },
      { name = "LootHistoryFrameScrollFrame", ok = LootHistoryFrameScrollFrame ~= nil },
   })
end

local function CheckQuestAndGossip(T, ctx)
   T.CheckFrame(ctx, "GossipFrame", GossipFrame, { "HookScript", "IsShown" })
   T.CheckAny(ctx, "GossipFrame entries", {
      {
         name = "GossipFrame.GreetingPanel.ScrollBox",
         ok = GossipFrame and GossipFrame.GreetingPanel
            and GossipFrame.GreetingPanel.ScrollBox
            and type(GossipFrame.GreetingPanel.ScrollBox.GetDataProvider) == "function",
      },
      { name = "GossipTitleButton1", ok = GossipTitleButton1 ~= nil },
   })
   T.CheckAny(ctx, "GossipFrame goodbye button", {
      {
         name = "GossipFrame.GreetingPanel.GoodbyeButton",
         ok = GossipFrame and GossipFrame.GreetingPanel
            and GossipFrame.GreetingPanel.GoodbyeButton ~= nil,
      },
      {
         name = "GossipFrameGreetingGoodbyeButton",
         ok = GossipFrameGreetingGoodbyeButton ~= nil,
      },
   })
   T.CheckAny(ctx, "CloseGossip API", {
      {
         name = "C_GossipInfo.CloseGossip",
         ok = C_GossipInfo and type(C_GossipInfo.CloseGossip) == "function",
      },
      { name = "CloseGossip", ok = type(CloseGossip) == "function" },
   })

   T.CheckFrame(ctx, "QuestFrame", QuestFrame, { "HookScript", "IsShown" })
   for _, panelName in ipairs({
      "QuestFrameGreetingPanel",
      "QuestFrameDetailPanel",
      "QuestFrameProgressPanel",
      "QuestFrameRewardPanel",
   }) do
      T.CheckFrame(ctx, panelName, _G[panelName], { "HookScript", "IsShown" })
   end
   for _, btnName in ipairs({
      "QuestFrameAcceptButton",
      "QuestFrameDeclineButton",
      "QuestFrameCompleteButton",
      "QuestFrameGoodbyeButton",
      "QuestFrameCompleteQuestButton",
   }) do
      T.CheckFrame(ctx, btnName, _G[btnName])
   end
   -- Reward panel cancel button is absent on some clients; adapter falls back to CloseQuest().
   T.CheckAny(ctx, "QuestFrameRewardPanel cancel", {
      { name = "QuestFrameCancelButton", ok = QuestFrameCancelButton ~= nil },
      { name = "CloseQuest", ok = type(CloseQuest) == "function" },
   })
   for _, sfName in ipairs({
      "QuestDetailScrollFrame",
      "QuestProgressScrollFrame",
      "QuestRewardScrollFrame",
   }) do
      T.CheckFrame(ctx, sfName, _G[sfName])
   end
   T.CheckFrame(ctx, "QuestInfoRewardsFrame", QuestInfoRewardsFrame)
end

local function CheckMerchantAndMovies(T, ctx)
   T.CheckFrame(ctx, "MerchantFrame", MerchantFrame, { "HookScript", "IsShown" })
   T.CheckFrame(ctx, "MerchantFrameTab1", MerchantFrameTab1)
   T.CheckAny(ctx, "Merchant repair button", {
      { name = "MerchantRepairAllButton", ok = MerchantRepairAllButton ~= nil },
      {
         name = "MerchantFrame.RepairAllButton",
         ok = MerchantFrame and MerchantFrame.RepairAllButton ~= nil,
      },
   })
   T.CheckAny(ctx, "Merchant sell junk button", {
      { name = "MerchantSellAllJunkButton", ok = MerchantSellAllJunkButton ~= nil },
      {
         name = "MerchantFrame.SellAllJunkButton",
         ok = MerchantFrame and MerchantFrame.SellAllJunkButton ~= nil,
      },
   }, true)
   T.CheckFunc(ctx, "CloseMerchant", _G, "CloseMerchant")

   T.CheckFrame(ctx, "CinematicFrame", CinematicFrame, { "HookScript" })
   T.CheckFrame(ctx, "CinematicFrame.closeDialog", CinematicFrame and CinematicFrame.closeDialog)
   T.CheckFrame(ctx, "MovieFrame", MovieFrame, { "HookScript" })
   T.CheckFrame(ctx, "MovieFrame.CloseDialog", MovieFrame and MovieFrame.CloseDialog)
end

local function CheckFlightMap(T, ctx, opts)
   if not FlightMapFrame and not TaxiFrame and opts and opts.loadLoD then
      if C_AddOns and C_AddOns.LoadAddOn and not InCombatLockdown() then
         pcall(C_AddOns.LoadAddOn, "Blizzard_FlightMap")
      end
   end

   if FlightMapFrame then
      T.CheckFrame(ctx, "FlightMapFrame", FlightMapFrame, { "HookScript", "IsShown" })
      T.CheckAny(ctx, "FlightMapFrame pin enumeration", {
         {
            name = "FlightMapFrame.EnumerateAllPins",
            ok = type(FlightMapFrame.EnumerateAllPins) == "function",
         },
         {
            name = "FlightMapFrame.EnumeratePinsByTemplate",
            ok = type(FlightMapFrame.EnumeratePinsByTemplate) == "function",
         },
      })
      T.CheckFunc(ctx, "FlightMapFrame.RefreshAllData", FlightMapFrame, "RefreshAllData", true)
   elseif TaxiFrame then
      T.CheckFrame(ctx, "TaxiFrame", TaxiFrame, { "HookScript", "IsShown" })
      T.CheckFunc(ctx, "NumTaxiNodes", _G, "NumTaxiNodes")
      T.CheckFunc(ctx, "TaxiNodeGetType", _G, "TaxiNodeGetType")
      T.CheckFunc(ctx, "TakeTaxiNode", _G, "TakeTaxiNode")
   else
      T.Skip(
         ctx,
         "FlightMapFrame / TaxiFrame",
         "LoD not loaded yet (run '/chb test blizzardui lod' or visit a flight master)"
      )
   end
end

local function CheckSimpleFrames(T, ctx, opts)
   T.CheckFrame(ctx, "ItemTextFrame", ItemTextFrame, { "HookScript", "IsShown" })
   T.CheckFrame(ctx, "ItemTextScrollFrame", ItemTextScrollFrame)
   T.CheckFunc(ctx, "CloseItemText", _G, "CloseItemText")
   T.CheckFunc(ctx, "ItemTextPrevPage", _G, "ItemTextPrevPage")
   T.CheckFunc(ctx, "ItemTextNextPage", _G, "ItemTextNextPage")
   T.CheckFrame(ctx, "ItemRefTooltip", ItemRefTooltip, { "HookScript", "IsShown" })

   if not DeathRecapFrame and opts and opts.loadLoD then
      if C_AddOns and C_AddOns.LoadAddOn and not InCombatLockdown() then
         pcall(C_AddOns.LoadAddOn, "Blizzard_DeathRecap")
      end
   end
   if DeathRecapFrame then
      T.CheckFrame(ctx, "DeathRecapFrame", DeathRecapFrame, { "HookScript", "IsShown" })
      T.CheckAny(ctx, "DeathRecapFrame scroll widget", {
         { name = "DeathRecapFrame.ScrollBox", ok = DeathRecapFrame.ScrollBox ~= nil },
         { name = "DeathRecapFrame.ScrollFrame", ok = DeathRecapFrame.ScrollFrame ~= nil },
         { name = "DeathRecapFrameScrollFrame", ok = DeathRecapFrameScrollFrame ~= nil },
      }, true)
   else
      T.Skip(
         ctx,
         "DeathRecapFrame",
         "LoD not loaded yet (run '/chb test blizzardui lod' or open Death Recap)"
      )
   end
end
-- end: RunBlizzardUITests helpers

local function RunBlizzardUITests(T, ctx, opts)
   CheckCore(T, ctx)
   CheckPopupsAndReadyCheck(T, ctx)
   CheckLootAndRolls(T, ctx)
   CheckQuestAndGossip(T, ctx)
   CheckMerchantAndMovies(T, ctx)
   CheckFlightMap(T, ctx, opts)
   CheckSimpleFrames(T, ctx, opts)
end

Tests:Register(
   "BlizzardUI",
   "Verify BlizzardUI adapter frames, child keys, and Blizzard APIs",
   RunBlizzardUITests
)
