local _, addon = ...
local Tests = addon.Tests
if not Tests then return end

-------------------------------------------------------------------------------
-- ActionSlots Sanity Tests
-------------------------------------------------------------------------------

local REQUIRED_METHODS = {
   "GetFirstGamepadSlot",
   "IsGamepadPoolAvailable",
   "IsBlizzardGamepadUIEnabled",
   "GetMode",
   "SetMode",
   "GetEffectiveBank",
   "IsUsingGamepadSlots",
   "GetActiveSlotRange",
   "ResolveSlot",
   "CountPopulatedActions",
   "ApplyBarAttributes",
   "InitTransitions",
}

-- begin: RunActionSlotsTests helpers
local function CheckCoreWiring(T, ctx)
   local slots = addon.ActionSlots
   if not slots then
      T.Fail(ctx, "addon.ActionSlots", "module missing")
      return nil
   end
   T.Pass(ctx, "addon.ActionSlots")

   for _, method in ipairs(REQUIRED_METHODS) do
      T.CheckFunc(ctx, "ActionSlots." .. method, slots, method)
   end

   local mode = slots.GetMode()
   if mode == "AUTO" or mode == "MKB" or mode == "GAMEPAD" then
      T.Pass(ctx, "ActionSlots.GetMode()", mode)
   else
      T.Fail(ctx, "ActionSlots.GetMode()", "unexpected mode: " .. tostring(mode))
   end

   local bank = slots.GetEffectiveBank()
   if bank == "MKB" or bank == "GAMEPAD" then
      T.Pass(ctx, "ActionSlots.GetEffectiveBank()", bank)
   else
      T.Fail(ctx, "ActionSlots.GetEffectiveBank()", "unexpected bank: " .. tostring(bank))
   end

   return slots
end

local function CheckMkbAndPossessMath(T, ctx, slots)
   local badMkb = nil
   for _, page in ipairs(addon.ValidActionPages) do
      for i = 1, 12 do
         local expected = (page - 1) * 12 + i
         local actual = slots.ResolveSlot(page, i, slots.BANK_MKB, false)
         if actual ~= expected then
            badMkb = string.format("p=%d i=%d got=%s exp=%d", page, i, tostring(actual), expected)
            break
         end
      end
      if badMkb then break end
   end
   if badMkb then
      T.Fail(ctx, "MKB slot math (13 pages x 12)", badMkb)
   else
      T.Pass(ctx, "MKB slot math (13 pages x 12)", "156 slots match (page-1)*12+i")
   end

   local mkbFirst, mkbLast = slots.GetActiveSlotRange(slots.BANK_MKB)
   if mkbFirst == 1 and mkbLast == 180 then
      T.Pass(ctx, "GetActiveSlotRange(MKB)", "1..180")
   else
      T.Fail(ctx, "GetActiveSlotRange(MKB)", tostring(mkbFirst) .. ".." .. tostring(mkbLast))
   end

   local possessPages = { 11, 12, 31, 32, 33 }
   local badPossess = nil
   for _, page in ipairs(possessPages) do
      local expected = (page - 1) * 12 + 1
      local actual = slots.ResolveSlot(page, 1, slots.BANK_GAMEPAD, true)
      if actual ~= expected then
         badPossess = string.format("p=%d got=%s exp=%d", page, tostring(actual), expected)
         break
      end
   end
   if badPossess then
      T.Fail(ctx, "Possess/vehicle bypass in Gamepad bank", badPossess)
   else
      T.Pass(ctx, "Possess/vehicle bypass in Gamepad bank", "uses raw MKB formula")
   end
end

local function CheckGamepadPoolMap(T, ctx, slots)
   if not slots.IsGamepadPoolAvailable() then
      T.Skip(ctx, "Gamepad action slot map", "C_GamepadUI pool not available on this client")
      return
   end

   local base = slots.GetFirstGamepadSlot()
   T.Pass(ctx, "C_GamepadUI.GetFirstGamepadActionStorageSlotIndex()", tostring(base))

   local gpFirst, gpLast = slots.GetActiveSlotRange(slots.BANK_GAMEPAD)
   if gpFirst == base and gpLast == base + 179 then
      T.Pass(ctx, "GetActiveSlotRange(GAMEPAD)", gpFirst .. ".." .. gpLast)
   else
      T.Fail(ctx, "GetActiveSlotRange(GAMEPAD)", tostring(gpFirst) .. ".." .. tostring(gpLast))
   end

   -- Verify all 156 mapped slots are unique, valid, and skip reserved Blizzard regions.
   local seen = {}
   local total = 0
   local badSlot = nil
   for _, page in ipairs(addon.ValidActionPages) do
      for i = 1, 12 do
         local s = slots.ResolveSlot(page, i, slots.BANK_GAMEPAD, false)
         if not C_GamepadUI.IsValidGamepadActionStorageSlotIndex(s) then
            badSlot = string.format("p=%d i=%d slot=%d invalid", page, i, s)
            break
         end
         if seen[s] then
            badSlot = string.format("duplicate slot %d (%s vs p=%d i=%d)", s, seen[s], page, i)
            break
         end
         seen[s] = string.format("p=%d i=%d", page, i)
         total = total + 1
      end
      if badSlot then break end
   end
   if badSlot then
      T.Fail(ctx, "Gamepad 156-slot uniqueness & validity", badSlot)
   else
      T.Pass(ctx, "Gamepad 156-slot uniqueness & validity", total .. " unique valid slots")
   end

   -- Confirm Blizzard's Top D-pads, Stance 5, and final 4 spare slots are untouched.
   local reservedOffsets = {
      0, 1, 2, 3,          -- Page 1 Top D-pad (181-184)
      28, 29, 30, 31,      -- Page 2 Top D-pad (209-212)
      56, 57, 58, 59,      -- Page 3 Top D-pad (237-240)
      116, 117, 118, 119,  -- Stance 5 (297-304)
      120, 121, 122, 123,
      176, 177, 178, 179,  -- Spare tail (357-360)
   }
   local touched = nil
   for _, off in ipairs(reservedOffsets) do
      if seen[base + off] then
         touched = string.format("slot %d used by %s", base + off, seen[base + off])
         break
      end
   end
   if touched then
      T.Fail(ctx, "Blizzard Top D-pad / Stance 5 untouched", touched)
   else
      T.Pass(ctx, "Blizzard Top D-pad / Stance 5 untouched", "24 slots preserved")
   end

   -- Spot-check exact diamond alignment against Blizzard native bars & stances.
   local checks = {
      { label = "P1 Face Right (1) -> Blizz P1 Right +6",  p = 1,  i = 1, exp = base + 12 + 6 },
      { label = "P1 D-Pad Left (8) -> Blizz P1 Right +0",  p = 1,  i = 8, exp = base + 12 + 0 },
      { label = "P1 Expanded (9) -> Tail 305",             p = 1,  i = 9, exp = base + 124 },
      { label = "P2 D-Pad Left (8) -> Blizz P1 Left +0",   p = 2,  i = 8, exp = base + 4 + 0 },
      { label = "P5 D-Pad Left (8) -> Blizz P1 Bottom +0", p = 5,  i = 8, exp = base + 20 + 0 },
      { label = "P7 D-Pad Left (8) -> Blizz Stance 1 +0",  p = 7,  i = 8, exp = base + 84 + 0 },
      { label = "P9 D-Pad Left (8) -> Blizz Stance 3 +0",  p = 9,  i = 8, exp = base + 100 + 0 },
      { label = "P10 Face Bottom (3) -> Stance 4 +7",      p = 10, i = 3, exp = base + 108 + 7 },
   }
   local mismatch = nil
   for _, c in ipairs(checks) do
      local got = slots.ResolveSlot(c.p, c.i, slots.BANK_GAMEPAD, false)
      if got ~= c.exp then
         mismatch = string.format("%s (got %s, exp %d)", c.label, tostring(got), c.exp)
         break
      end
   end
   if mismatch then
      T.Fail(ctx, "Exact diamond & stance alignment", mismatch)
   else
      T.Pass(ctx, "Exact diamond & stance alignment", #checks .. " checks matched")
   end
end

local function CheckLiveHotbarSync(T, ctx, slots)
   local chb = addon.Crosshotbar
   if not chb or not chb.Hotbars then
      T.Fail(ctx, "Live hotbar slot sync", "addon.Crosshotbar.Hotbars missing")
      return
   end

   local wantBank = slots.GetEffectiveBank()
   local wantKey = (wantBank == slots.BANK_GAMEPAD)
      and (wantBank .. ":" .. tostring(slots.GetFirstGamepadSlot()))
      or wantBank
   local badBar = nil
   for _, bar in ipairs(chb.Hotbars) do
      if bar.chSlotBankKey ~= wantKey then
         badBar = string.format("%s chSlotBankKey=%s exp=%s",
            tostring(bar.Type), tostring(bar.chSlotBankKey), tostring(wantKey))
         break
      end
   end
   if badBar then
      T.Fail(ctx, "Hotbar slot table bank sync", badBar)
   else
      T.Pass(ctx, "Hotbar slot table bank sync", "all 4 bars = " .. tostring(wantKey))
   end
end
-- end: RunActionSlotsTests helpers

local function RunActionSlotsTests(T, ctx)
   local slots = CheckCoreWiring(T, ctx)
   if not slots then return end
   CheckMkbAndPossessMath(T, ctx, slots)
   CheckGamepadPoolMap(T, ctx, slots)
   CheckLiveHotbarSync(T, ctx, slots)
end

Tests:Register(
   "ActionSlots",
   "Verify Gamepad action slot bank, diamond mapping, and possess bypass",
   RunActionSlotsTests
)
