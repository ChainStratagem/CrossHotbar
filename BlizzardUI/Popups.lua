local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- StaticPopup1..4 Adapter (Resurrection / Death / BoP Loot / Invites / Summons)
-------------------------------------------------------------------------------

local ALLOWED_POPUPS = {
   RESURRECT = true,
   RESURRECT_NO_SICKNESS = true,
   RESURRECT_NO_TIMER = true,
   DEATH = true,
   RECOVER_CORPSE = true,
   AREA_SPIRIT_HEAL = true,
   LOOT_BIND = true,
   LOOT_BIND_CONFIRM = true,
   CONFIRM_LOOT_ROLL = true,
   PARTY_INVITE = true,
   PARTY_INVITE_XREALM = true,
   CONFIRM_SUMMON = true,
   CONFIRM_SUMMON_STARTING_AREA = true,
   CONFIRM_SUMMON_SCENARIO = true,
   CONFIRM_LEAVE_INSTANCE_PARTY = true,
   CONFIRM_LEAVE_PARTY = true,
   CONFIRM_LEAVE_BATTLEFIELD = true,
   SELL_ALL_JUNK_ITEMS_CONFIRMATION = true,
   SELL_ALL_JUNK_ITEMS = true,
   CONFIRM_SELL_ALL_JUNK = true,
}

-- begin: StaticPopup helpers
-- Used by: StaticPopup
local function IsAllowedPopup(which)
   if not which then return false end
   if ALLOWED_POPUPS[which] then return true end
   if MerchantFrame and MerchantFrame:IsShown() and type(which) == "string" then
      local upper = which:upper()
      if upper:find("JUNK") or upper:find("SELL")
         or (upper:find("GENERIC") and upper:find("CONFIRM")) then
         return true
      end
   end
   return false
end

local function GetPopupButton(popup, index)
   if not popup then return nil end
   if popup.GetButton then
      local btn = popup:GetButton(index)
      if btn then return btn end
   end
   local btn = popup["button" .. index]
   if btn then return btn end
   local name = popup:GetName()
   return name and _G[name .. "Button" .. index] or nil
end

local function GetActivePopup()
   if StaticPopup_ForEachShownDialog then
      local found = nil
      StaticPopup_ForEachShownDialog(function(popup)
         if not found and popup and popup:IsShown() and IsAllowedPopup(popup.which) then
            found = popup
         end
      end)
      if found then
         return found
      end
   end
   local numDialogs = STATICPOPUP_NUMDIALOGS or 4
   for i = 1, numDialogs do
      local popup = _G["StaticPopup" .. i]
      if popup and popup:IsShown() and IsAllowedPopup(popup.which) then
         return popup
      end
   end
   return nil
end

local function TriggerSelfResurrect()
   if C_DeathInfo and C_DeathInfo.GetSelfResurrectOptions and C_DeathInfo.UseSelfResurrectOption then
      local options = C_DeathInfo.GetSelfResurrectOptions()
      if options then
         for _, opt in ipairs(options) do
            if opt.canUse then
               C_DeathInfo.UseSelfResurrectOption(opt.optionType, opt.id)
               return true
            end
         end
      end
   elseif UseSoulstone then
      UseSoulstone()
      return true
   end
   return false
end

local function ConfirmSummonSafe()
   if C_SummonInfo and C_SummonInfo.ConfirmSummon then
      C_SummonInfo.ConfirmSummon()
      return true
   elseif ConfirmSummon then
      ConfirmSummon()
      return true
   end
   return false
end

local function CancelSummonSafe()
   if C_SummonInfo and C_SummonInfo.CancelSummon then
      C_SummonInfo.CancelSummon()
      return true
   elseif CancelSummon then
      CancelSummon()
      return true
   end
   return false
end
-- end: StaticPopup helpers

BlizzardUI:RegisterAdapter({
   name = "StaticPopup",
   priority = 10,
   allowInCombatDead = true,
   events = {
      "PLAYER_DEAD",
      "PLAYER_ALIVE",
      "PLAYER_UNGHOST",
      "RESURRECT_REQUEST",
      "PARTY_INVITE_REQUEST",
      "PARTY_INVITE_CANCEL",
      "CONFIRM_SUMMON",
   },
   resetEvents = {
      PARTY_INVITE_REQUEST = true,
      CONFIRM_SUMMON = true,
   },

   hookFrames = function(onShowReset, onHideRefresh)
      local numDialogs = STATICPOPUP_NUMDIALOGS or 4
      for i = 1, numDialogs do
         local popup = _G["StaticPopup" .. i]
         if popup then
            popup:HookScript("OnShow", onShowReset)
            popup:HookScript("OnHide", onHideRefresh)
         end
      end
      if StaticPopup_Show then
         hooksecurefunc("StaticPopup_Show", onShowReset)
      end
      if StaticPopup_Hide then
         hooksecurefunc("StaticPopup_Hide", onHideRefresh)
      end
      if StaticPopup_OnHide then
         hooksecurefunc("StaticPopup_OnHide", onHideRefresh)
      end
   end,

   getContext = function(ui)
      local popup = GetActivePopup()
      if not popup then return nil end

      local entries = {}
      for i = 1, 4 do
         local btn = GetPopupButton(popup, i)
         if ui:IsButtonUsable(btn) then
            table.insert(entries, { frame = btn, slot = i })
         end
      end

      local which = popup.which
      local btn1 = GetPopupButton(popup, 1)
      local btn2 = GetPopupButton(popup, 2)
      -- On DEATH popup, button2 is Use Soulstone / Reincarnate rather than Cancel.
      local cancelBtn = (which ~= "DEATH" and ui:IsButtonUsable(btn2)) and btn2 or nil

      local isResurrect = (which == "RESURRECT"
         or which == "RESURRECT_NO_SICKNESS"
         or which == "RESURRECT_NO_TIMER")
      local isSummon = (which == "CONFIRM_SUMMON"
         or which == "CONFIRM_SUMMON_STARTING_AREA"
         or which == "CONFIRM_SUMMON_SCENARIO")

      return {
         kind = "POPUP",
         key = "POPUP:" .. tostring(which),
         anchorFrame = popup,
         isHorizontal = true,
         items = entries,
         confirmBtn = ui:IsButtonUsable(btn1) and btn1 or nil,
         cancelBtn = cancelBtn,
         getTargetFrame = function(idx)
            local entry = entries[idx]
            return entry and entry.frame or nil
         end,
         getConfirmLabel = function(idx)
            local entry = entries[idx]
            return ui:ButtonLabel((entry and entry.frame) or btn1, ACCEPT or "Accept")
         end,
         cancelLabel = cancelBtn and ui:ButtonLabel(cancelBtn, CANCEL or "Cancel") or nil,
         onConfirm = function(idx)
            local entry = entries[idx] or entries[1]
            local slot = entry and entry.slot or 1
            local btn = (entry and entry.frame) or btn1
            if not ui:IsButtonUsable(btn) then return end

            -- Call direct unprotected APIs for rez/death popups so Blizzard's own
            -- server-event handler closes StaticPopup without tainting it.
            if isResurrect then
               if slot == 1 and AcceptResurrect then
                  AcceptResurrect()
                  return
               elseif slot == 2 and DeclineResurrect then
                  DeclineResurrect()
                  return
               end
            elseif which == "DEATH" then
               if slot == 1 and RepopMe then
                  RepopMe()
                  return
               elseif slot == 2 and TriggerSelfResurrect() then
                  return
               end
            elseif which == "RECOVER_CORPSE" then
               if slot == 1 and RetrieveCorpse then
                  RetrieveCorpse()
                  return
               end
            elseif which == "AREA_SPIRIT_HEAL" then
               if slot == 1 and AcceptAreaSpiritHeal then
                  AcceptAreaSpiritHeal()
                  return
               elseif slot == 2 and CancelAreaSpiritHeal then
                  CancelAreaSpiritHeal()
                  return
               end
            elseif isSummon then
               if slot == 1 and ConfirmSummonSafe() then
                  return
               elseif slot == 2 and CancelSummonSafe() then
                  return
               end
            end

            btn:Click()
         end,
         onCancel = function()
            if isResurrect then
               if DeclineResurrect then
                  DeclineResurrect()
               end
            elseif which == "AREA_SPIRIT_HEAL" then
               if CancelAreaSpiritHeal then
                  CancelAreaSpiritHeal()
               end
            elseif isSummon and CancelSummonSafe() then
               return
            elseif cancelBtn and ui:IsButtonUsable(cancelBtn) then
               cancelBtn:Click()
            end
         end,
      }
   end,
})

-------------------------------------------------------------------------------
-- Queue Pop & Role Check Adapters (Direct Secure Click Targets)
-------------------------------------------------------------------------------

-- begin: DirectPrompt helpers
-- Used by: LFGDungeonReady, PVPReady, LFDRoleCheck
local DirectPrompt = {}

function DirectPrompt.ResolveButton(frame, globalName, childKey)
   if globalName and _G[globalName] then
      return _G[globalName]
   end
   if frame and childKey and frame[childKey] then
      return frame[childKey]
   end
   return nil
end

function DirectPrompt.GetClickName(btn)
   if btn and btn.GetName then
      return btn:GetName()
   end
   return nil
end

function DirectPrompt.Register(spec)
   BlizzardUI:RegisterAdapter({
      name = spec.name,
      priority = spec.priority,
      events = spec.events,
      resetEvents = spec.resetEvents,

      hookFrames = function(onShowReset, onHideRefresh)
         local frame = _G[spec.frameName]
         if not frame then return end
         frame:HookScript("OnShow", onShowReset)
         frame:HookScript("OnHide", onHideRefresh)
      end,

      getContext = function(ui)
         if spec.requireDirectClick and InCombatLockdown() then
            return nil
         end
         local frame = _G[spec.frameName]
         if not (frame and frame:IsShown()) then
            return nil
         end

         local confirmBtn = DirectPrompt.ResolveButton(
            frame, spec.confirmGlobal, spec.confirmKey
         )
         local cancelBtn = DirectPrompt.ResolveButton(
            frame, spec.cancelGlobal, spec.cancelKey
         )
         local confirmName = DirectPrompt.GetClickName(confirmBtn)
         local cancelName = DirectPrompt.GetClickName(cancelBtn)
         local confirmUsable = ui:IsButtonUsable(confirmBtn)
            and (not spec.requireDirectClick or confirmName ~= nil)
         local cancelUsable = ui:IsButtonUsable(cancelBtn)
            and (not spec.requireDirectClick or cancelName ~= nil)
         if not confirmUsable and not cancelUsable then
            return nil
         end

         local confirmTarget = confirmUsable and confirmName or nil
         local cancelTarget = cancelUsable and cancelName or nil

         return {
            kind = spec.kind,
            key = spec.kind,
            anchorFrame = frame,
            items = {},
            confirmClickTarget = confirmTarget,
            cancelClickTarget = cancelTarget,
            confirmLabel = confirmUsable
               and ui:ButtonLabel(confirmBtn, spec.confirmFallback) or nil,
            cancelLabel = cancelUsable
               and ui:ButtonLabel(cancelBtn, spec.cancelFallback) or nil,
            onConfirm = function()
               if not spec.requireDirectClick and not confirmTarget
                  and ui:IsButtonUsable(confirmBtn) then
                  confirmBtn:Click()
               end
            end,
            onCancel = function()
               if not spec.requireDirectClick and not cancelTarget
                  and ui:IsButtonUsable(cancelBtn) then
                  cancelBtn:Click()
               end
            end,
         }
      end,
   })
end
-- end: DirectPrompt helpers

DirectPrompt.Register({
   name = "LFGDungeonReady",
   kind = "LFG_READY",
   priority = 12,
   requireDirectClick = true,
   frameName = "LFGDungeonReadyDialog",
   confirmGlobal = "LFGDungeonReadyDialogEnterDungeonButton",
   confirmKey = "enterButton",
   confirmFallback = ENTER_DUNGEON or ACCEPT or "Enter Dungeon",
   cancelGlobal = "LFGDungeonReadyDialogLeaveQueueButton",
   cancelKey = "leaveButton",
   cancelFallback = LEAVE_QUEUE or DECLINE or "Leave Queue",
   events = {
      "LFG_PROPOSAL_SHOW",
      "LFG_PROPOSAL_SUCCEEDED",
      "LFG_PROPOSAL_FAILED",
      "LFG_PROPOSAL_DONE",
      "LFG_PROPOSAL_UPDATE",
   },
   resetEvents = { LFG_PROPOSAL_SHOW = true },
})

DirectPrompt.Register({
   name = "PVPReady",
   kind = "PVP_READY",
   priority = 13,
   requireDirectClick = true,
   frameName = "PVPReadyDialog",
   confirmGlobal = "PVPReadyDialogEnterBattleButton",
   confirmKey = "enterButton",
   confirmFallback = ENTER_BATTLE or ACCEPT or "Enter Battle",
   cancelGlobal = "PVPReadyDialogLeaveQueueButton",
   cancelKey = "leaveButton",
   cancelFallback = LEAVE_QUEUE or DECLINE or "Leave Queue",
   events = { "UPDATE_BATTLEFIELD_STATUS" },
})

DirectPrompt.Register({
   name = "LFDRoleCheck",
   kind = "LFD_ROLE_CHECK",
   priority = 14,
   frameName = "LFDRoleCheckPopup",
   confirmGlobal = "LFDRoleCheckPopupAcceptButton",
   confirmKey = "acceptButton",
   confirmFallback = ACCEPT or "Accept",
   cancelGlobal = "LFDRoleCheckPopupDeclineButton",
   cancelKey = "declineButton",
   cancelFallback = DECLINE or "Decline",
   events = { "LFG_ROLE_CHECK_SHOW", "LFG_ROLE_CHECK_HIDE", "LFG_ROLE_CHECK_UPDATE" },
   resetEvents = { LFG_ROLE_CHECK_SHOW = true },
})

-------------------------------------------------------------------------------
-- ReadyCheckFrame Adapter (Ready / Not Ready)
-------------------------------------------------------------------------------

BlizzardUI:RegisterAdapter({
   name = "ReadyCheck",
   priority = 15,
   events = { "READY_CHECK", "READY_CHECK_FINISHED" },
   resetEvents = { READY_CHECK = true },

   hookFrames = function(onShowReset, onHideRefresh)
      if ReadyCheckFrame then
         ReadyCheckFrame:HookScript("OnShow", onShowReset)
         ReadyCheckFrame:HookScript("OnHide", onHideRefresh)
      end
   end,

   getContext = function(ui)
      if not (ReadyCheckFrame and ReadyCheckFrame:IsShown()) then
         return nil
      end

      local yesBtn = ReadyCheckFrameYesButton or ReadyCheckFrame.YesButton
      local noBtn = ReadyCheckFrameNoButton or ReadyCheckFrame.NoButton
      local entries = {}
      if ui:IsButtonUsable(yesBtn) then
         table.insert(entries, { frame = yesBtn, isReady = true })
      end
      if ui:IsButtonUsable(noBtn) then
         table.insert(entries, { frame = noBtn, isReady = false })
      end
      if #entries == 0 then return nil end

      local function Respond(isReady, fallbackBtn)
         if ConfirmReadyCheck then
            ConfirmReadyCheck(isReady)
            if ReadyCheckFrame and ReadyCheckFrame:IsShown() then
               ReadyCheckFrame:Hide()
            end
         elseif fallbackBtn and ui:IsButtonUsable(fallbackBtn) then
            fallbackBtn:Click()
         end
      end

      return {
         kind = "READY_CHECK",
         key = "READY_CHECK",
         anchorFrame = ReadyCheckFrame,
         isHorizontal = true,
         items = entries,
         getTargetFrame = function(idx)
            local entry = entries[idx]
            return entry and entry.frame or nil
         end,
         getConfirmLabel = function(idx)
            local entry = entries[idx] or entries[1]
            local fallback = (entry and entry.isReady) and (READY or "Ready") or (NOT_READY or "Not Ready")
            return ui:ButtonLabel(entry and entry.frame, fallback)
         end,
         cancelLabel = ui:IsButtonUsable(noBtn) and ui:ButtonLabel(noBtn, NOT_READY or "Not Ready") or nil,
         onConfirm = function(idx)
            local entry = entries[idx] or entries[1]
            if not entry then return end
            Respond(entry.isReady, entry.frame)
         end,
         onCancel = function()
            if ui:IsButtonUsable(noBtn) then
               Respond(false, noBtn)
            end
         end,
      }
   end,
})
