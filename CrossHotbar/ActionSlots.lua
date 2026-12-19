local _, addon = ...

local ActionSlots = {}
addon.ActionSlots = ActionSlots

-------------------------------------------------------------------------------
-- Constants & Gamepad Action Slot Layout
-------------------------------------------------------------------------------

local BANK_AUTO = "AUTO"
local BANK_MKB = "MKB"
local BANK_GAMEPAD = "GAMEPAD"

local VALID_BANKS = {
   [BANK_AUTO] = true,
   [BANK_MKB] = true,
   [BANK_GAMEPAD] = true,
}

local SlotBankList = {
   { BANK_AUTO, true },
   { BANK_MKB, true },
   { BANK_GAMEPAD, true },
}
addon:ActionListAdd("HotbarSlotBanks", "CATEGORY_HOTBAR_SLOT_BANK", SlotBankList)

-- CrossHotbar buttons 1..8 (Face R/T/B/L, D-Pad R/U/D/L) mapped onto Blizzard's
-- 8-slot Gamepad bar order (D-Pad L/U/R/D = +0..+3, Face L/T/R/B = +4..+7).
local GAMEPAD_MAIN_OFFSETS = { 6, 5, 7, 4, 2, 1, 3, 0 }

-- 8 + 4 split relative to C_GamepadUI.GetFirstGamepadActionStorageSlotIndex()
-- (181 on Forever):
--   main: Blizzard 8-slot bar / stance bar offset (buttons 1..8)
--   exp:  Unused tail 305..356 offset (buttons 9..12)
local GAMEPAD_PAGE_OFFSETS = {
   [1]  = { main = 12,  exp = 124 }, -- Page 1 Right (RT):    193-200 + 305-308
   [2]  = { main = 4,   exp = 128 }, -- Page 1 Left (LT):     185-192 + 309-312
   [3]  = { main = 40,  exp = 132 }, -- Page 2 Right (RT):    221-228 + 313-316
   [4]  = { main = 32,  exp = 136 }, -- Page 2 Left (LT):     213-220 + 317-320
   [5]  = { main = 20,  exp = 140 }, -- Page 1 Bottom (LT+RT):201-208 + 321-324
   [6]  = { main = 48,  exp = 144 }, -- Page 2 Bottom (LT+RT):229-236 + 325-328
   [7]  = { main = 84,  exp = 148 }, -- Stance 1 (bonusbar:1):265-272 + 329-332
   [8]  = { main = 92,  exp = 152 }, -- Stance 2 (bonusbar:2):273-280 + 333-336
   [9]  = { main = 100, exp = 156 }, -- Stance 3 (bonusbar:3):281-288 + 337-340
   [10] = { main = 108, exp = 160 }, -- Stance 4 (bonusbar:4):289-296 + 341-344
   [13] = { main = 68,  exp = 164 }, -- Page 3 Right (RT):    249-256 + 345-348
   [14] = { main = 60,  exp = 168 }, -- Page 3 Left (LT):     241-248 + 349-352
   [15] = { main = 76,  exp = 172 }, -- Page 3 Bottom (LT+RT):257-264 + 353-356
}

local POOL_SIZE = 180
local MAX_REQUIRED_OFFSET = 175 -- 172 + 3 (slot 356 when base = 181)

ActionSlots.BANK_AUTO = BANK_AUTO
ActionSlots.BANK_MKB = BANK_MKB
ActionSlots.BANK_GAMEPAD = BANK_GAMEPAD

-------------------------------------------------------------------------------
-- Pool Detection & Mode Resolution
-------------------------------------------------------------------------------

function ActionSlots.GetFirstGamepadSlot()
   if C_GamepadUI and C_GamepadUI.GetFirstGamepadActionStorageSlotIndex then
      return C_GamepadUI.GetFirstGamepadActionStorageSlotIndex()
   end
   return nil
end

function ActionSlots.IsGamepadPoolAvailable()
   local base = ActionSlots.GetFirstGamepadSlot()
   if not base or not C_GamepadUI.IsValidGamepadActionStorageSlotIndex then
      return false
   end
   return C_GamepadUI.IsValidGamepadActionStorageSlotIndex(base)
      and C_GamepadUI.IsValidGamepadActionStorageSlotIndex(base + MAX_REQUIRED_OFFSET)
      and true or false
end

function ActionSlots.IsBlizzardGamepadUIEnabled()
   return InputUtil and InputUtil.IsGamepadUIEnabled
      and InputUtil.IsGamepadUIEnabled()
      and true or false
end

function ActionSlots.GetMode()
   local mode = addon:GetConfigDBValue("ActionSlotBank")
   if mode and VALID_BANKS[mode] then
      return mode
   end
   return BANK_MKB
end

function ActionSlots.GetEffectiveBank(modeOverride)
   if not ActionSlots.IsGamepadPoolAvailable() then
      return BANK_MKB
   end
   local mode = modeOverride or ActionSlots.GetMode()
   if mode == BANK_GAMEPAD then
      return BANK_GAMEPAD
   elseif mode == BANK_AUTO then
      return ActionSlots.IsBlizzardGamepadUIEnabled() and BANK_GAMEPAD or BANK_MKB
   end
   return BANK_MKB
end

function ActionSlots.IsUsingGamepadSlots(modeOverride)
   return ActionSlots.GetEffectiveBank(modeOverride) == BANK_GAMEPAD
end

function ActionSlots.HasSpellbookMismatch(modeOverride)
   if not ActionSlots.IsGamepadPoolAvailable() then
      return false
   end
   local effective = ActionSlots.GetEffectiveBank(modeOverride)
   local gpUI = ActionSlots.IsBlizzardGamepadUIEnabled()
   return (effective == BANK_GAMEPAD and not gpUI)
      or (effective == BANK_MKB and gpUI)
end

-------------------------------------------------------------------------------
-- Slot Mapping & Occupancy Helpers
-------------------------------------------------------------------------------

function ActionSlots.GetActiveSlotRange(bankOverride)
   local bank = bankOverride or ActionSlots.GetEffectiveBank()
   if bank == BANK_GAMEPAD then
      local base = ActionSlots.GetFirstGamepadSlot()
      if base then
         return base, base + POOL_SIZE - 1
      end
   end
   return 1, POOL_SIZE
end

function ActionSlots.ResolveSlot(page, logicalIndex, bankOverride, isPossess)
   local p = tonumber(page) or 1
   local idx = tonumber(logicalIndex) or 1
   local bank = bankOverride or ActionSlots.GetEffectiveBank()
   if bank == BANK_GAMEPAD and not isPossess then
      local base = ActionSlots.GetFirstGamepadSlot()
      local entry = base and GAMEPAD_PAGE_OFFSETS[p]
      if entry then
         if idx >= 1 and idx <= 8 then
            local off = GAMEPAD_MAIN_OFFSETS[idx]
            if off ~= nil then
               return base + entry.main + off
            end
         elseif idx >= 9 and idx <= 12 then
            return base + entry.exp + (idx - 9)
         end
      end
   end
   return (p - 1) * 12 + idx
end

function ActionSlots.CountPopulatedActions(bank, hotbarCfg)
   local cfg = hotbarCfg or (addon.Config and addon.Config.Hotbar)
   if not cfg or not HasAction then
      return 0
   end
   local seenPages = {}
   local pages = { cfg.RPageIndex, cfg.LPageIndex, cfg.RLPageIndex, cfg.LRPageIndex }
   local count = 0
   for _, p in ipairs(pages) do
      if p and not seenPages[p] then
         seenPages[p] = true
         for i = 1, 12 do
            local slot = ActionSlots.ResolveSlot(p, i, bank, false)
            if HasAction(slot) then
               count = count + 1
            end
         end
      end
   end
   return count
end

-------------------------------------------------------------------------------
-- Hotbar Application & Mode Switching
-------------------------------------------------------------------------------

-- begin: ApplyBarAttributes helpers
local MKB_MAIN_OFFSETS = { 0, 1, 2, 3, 4, 5, 6, 7 }

local function BuildSlotMapSnippet(useGamepad, base)
   local offsets = useGamepad and GAMEPAD_MAIN_OFFSETS or MKB_MAIN_OFFSETS
   local lines = {
      "slotOff = slotOff or newtable()",
      "slotMain = slotMain or newtable()",
      "slotExp = slotExp or newtable()",
   }
   for i, off in ipairs(offsets) do
      table.insert(lines, string.format("slotOff[%d] = %d", i, off))
   end
   for _, page in ipairs(addon.ValidActionPages) do
      local mainBase, expBase
      if useGamepad then
         local entry = GAMEPAD_PAGE_OFFSETS[page]
         mainBase = base + entry.main
         expBase = base + entry.exp
      else
         mainBase = (page - 1) * 12 + 1
         expBase = (page - 1) * 12 + 9
      end
      table.insert(lines, string.format("slotMain[%d] = %d", page, mainBase))
      table.insert(lines, string.format("slotExp[%d] = %d", page, expBase))
   end
   return table.concat(lines, "\n")
end
-- end: ApplyBarAttributes helpers

function ActionSlots.ApplyBarAttributes(hotbar)
   if not hotbar or InCombatLockdown() then return end

   local useGamepad = ActionSlots.IsUsingGamepadSlots()
   local base = useGamepad and ActionSlots.GetFirstGamepadSlot() or nil
   if not base then
      useGamepad = false
   end

   local bankKey = useGamepad and (BANK_GAMEPAD .. ":" .. base) or BANK_MKB
   if hotbar.chSlotBankKey ~= bankKey then
      hotbar:Execute(BuildSlotMapSnippet(useGamepad, base))
      hotbar.chSlotBankKey = bankKey
      hotbar.chSlotBank = useGamepad and BANK_GAMEPAD or BANK_MKB
   end
end

-- begin: Bank refresh helper
-- Used by: SetMode, InitTransitions
local function RefreshAfterBankChange(exitEditMode)
   if exitEditMode and addon.GamePad and addon.GamePad.EditMode
      and not InCombatLockdown()
   then
      addon.GamePad:EditMode(false)
   end

   if addon.ConfigUI and addon.ConfigUI.Refresh then
      addon.ConfigUI:Refresh(true)
   else
      addon:ApplyConfig(true)
   end
end
-- end: Bank refresh helper

function ActionSlots.SetMode(mode)
   if not VALID_BANKS[mode] then return end
   local prevBank = ActionSlots.GetEffectiveBank()
   addon:SetConfigDBValue("ActionSlotBank", mode)
   local nextBank = ActionSlots.GetEffectiveBank()

   RefreshAfterBankChange(prevBank ~= nextBank)
end

-- begin: InitTransitions helpers
local transitionsRegistered = false
local transitionOwner = {}

local function OnInterfaceTransition()
   if ActionSlots.GetMode() == BANK_AUTO then
      RefreshAfterBankChange(true)
   end
end
-- end: InitTransitions helpers

function ActionSlots.InitTransitions()
   if transitionsRegistered then return end
   if not ActionSlots.IsGamepadPoolAvailable() then return end
   if InputUtil and InputUtil.RegisterForInterfaceTransitions then
      transitionsRegistered = true
      InputUtil.RegisterForInterfaceTransitions(transitionOwner)
      if InputUtil.RegisterGamepadInit then
         InputUtil.RegisterGamepadInit(transitionOwner, OnInterfaceTransition)
      end
      if InputUtil.RegisterMKBInit then
         InputUtil.RegisterMKBInit(transitionOwner, OnInterfaceTransition)
      end
   end
end
