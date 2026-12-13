local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- MerchantFrame Adapter (Direct Repair / Sell Junk / Guild Repair + Close)
-------------------------------------------------------------------------------

BlizzardUI:RegisterAdapter({
   priority = 50,
   events = { "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED", "UPDATE_INVENTORY_DURABILITY" },
   resetEvents = { MERCHANT_SHOW = true },

   hookFrames = function(onShowReset, onHideRefresh)
      if MerchantFrame then
         MerchantFrame:HookScript("OnShow", onShowReset)
         MerchantFrame:HookScript("OnHide", onHideRefresh)
      end
   end,

   getContext = function(ui)
      if not (MerchantFrame and MerchantFrame:IsShown()) then return nil end

      local repairBtn = MerchantRepairAllButton or MerchantFrame.RepairAllButton
      local junkBtn = MerchantSellAllJunkButton or MerchantFrame.SellAllJunkButton
      local guildBtn = MerchantGuildBankRepairButton or MerchantFrame.GuildBankRepairButton

      local function FormatItem(slotKey, btn, label)
         if not btn or not btn:IsVisible() then return nil end
         local enabled = (not btn.IsEnabled) or btn:IsEnabled()
         local icon = addon:GetButtonIcon(slotKey)
         if enabled then
            return icon .. " " .. label
         end
         return "|cff888888" .. icon .. " " .. label .. "|r"
      end

      local legendItems = {}
      local repairItem = FormatItem("FACED", repairBtn, REPAIR_ITEMS or "Repair")
      if repairItem then table.insert(legendItems, repairItem) end
      local junkItem = FormatItem("FACEL", junkBtn, SELL_ALL_JUNK_ITEMS or "Sell Junk")
      if junkItem then table.insert(legendItems, junkItem) end
      local guildItem = FormatItem("FACEU", guildBtn, GUILD_BANK_REPAIR or "Guild Repair")
      if guildItem then table.insert(legendItems, guildItem) end
      table.insert(legendItems, addon:GetButtonIcon("FACER") .. " " .. (CLOSE or "Close"))

      local usesAux = (junkBtn and junkBtn:IsVisible()) or (guildBtn and guildBtn:IsVisible()) or false

      return {
         kind = "MERCHANT",
         key = "MERCHANT",
         anchorFrame = MerchantFrame,
         bottomTab = MerchantFrameTab1,
         items = {},
         usesAux = usesAux,
         legendItems = legendItems,
         onConfirm = function()
            if ui:IsButtonUsable(repairBtn) then
               repairBtn:Click()
            end
         end,
         onAux1 = function()
            if ui:IsButtonUsable(junkBtn) then
               junkBtn:Click()
            end
         end,
         onAux2 = function()
            if ui:IsButtonUsable(guildBtn) then
               guildBtn:Click()
            end
         end,
         onCancel = function()
            if CloseMerchant then
               CloseMerchant()
            elseif MerchantFrame and MerchantFrame.Hide then
               MerchantFrame:Hide()
            end
         end,
      }
   end,
})
