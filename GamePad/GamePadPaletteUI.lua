local ADDON, addon = ...
local locale = addon.Locale

CrossHotbarEditPaletteMixin = {}
local EditPaletteMixin = CrossHotbarEditPaletteMixin

local COLS = 9
local CELL_SIZE = 44
local CELL_GAP = 5
local CELL_STEP = CELL_SIZE + CELL_GAP
local GRID_PAD_X = 6
local GRID_PAD_Y = 6
local HEADER_HEIGHT = 20
local HEADER_GAP = 4
local GROUP_GAP = 10
local CONTENT_WIDTH = COLS * CELL_STEP - CELL_GAP
local TAB_GAP = 4
local DEFAULT_TABBAR_WIDTH = 480
local REPEAT_DELAY = 0.50
local REPEAT_RATE_X = 0.08
local REPEAT_RATE_Y = 0.18

local RANDOM_FAVORITE_MOUNT_SPELL_ID = 150544

local ITEM_CLASS_PRIORITY = {
   [0] = 1,   -- Consumable
   [12] = 2,  -- Quest
   [2] = 3,   -- Weapon
   [4] = 4,   -- Armor
   [15] = 5,  -- Miscellaneous
}

local TABS = {
   { id = "SPELLS", labelKey = "WXHB_EDIT_PALETTE_SPELLS" },
   { id = "ITEMS",  labelKey = "WXHB_EDIT_PALETTE_ITEMS" },
   { id = "MACROS", labelKey = "WXHB_EDIT_PALETTE_MACROS" },
   { id = "SETS",   labelKey = "WXHB_EDIT_PALETTE_SETS" },
   { id = "MOUNTS", labelKey = "WXHB_EDIT_PALETTE_MOUNTS" },
}

-- begin: Macro helpers
-- Used by: Collectors.MACROS, ActionMatch.MatchMacroSlots
local function ForEachMacro(fn)
   if not GetNumMacros or not GetMacroInfo then return end

   local numGlobal, numChar = GetNumMacros()
   local maxGlobal = MAX_ACCOUNT_MACROS or 120

   for i = 1, (numGlobal or 0) do
      local name, icon, body = GetMacroInfo(i)
      if name then
         fn(i, name, icon, body, false)
      end
   end

   for i = maxGlobal + 1, maxGlobal + (numChar or 0) do
      local name, icon, body = GetMacroInfo(i)
      if name then
         fn(i, name, icon, body, true)
      end
   end
end
-- end: Macro helpers

-------------------------------------------------------------------------------
-- Category Collectors (Read-Only, OOC; used by RebuildGrid)
-------------------------------------------------------------------------------

-- begin: Category Collectors
local Collectors = {}

function Collectors.SPELLS()
   local groups = {}
   local seenSpell = {}

   if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
      local playerBank = Enum.SpellBookSpellBank.Player
      local generalIdx = Enum.SpellBookSkillLineIndex
         and Enum.SpellBookSkillLineIndex.General
      local numLines = C_SpellBook.GetNumSpellBookSkillLines() or 0
      local combatLines = {}
      local generalLines = {}

      for lineIdx = 1, numLines do
         local line = C_SpellBook.GetSpellBookSkillLineInfo(lineIdx)
         if line and not line.shouldHide and not line.offSpecID then
            local isGeneral = (generalIdx and lineIdx == generalIdx)
               or line.isGuild
               or (GENERAL and line.name == GENERAL)
               or (not generalIdx and not GENERAL and lineIdx == 1)
            if isGeneral then
               table.insert(generalLines, line)
            else
               table.insert(combatLines, line)
            end
         end
      end

      local function CollectSkillLine(line)
         local entries = {}
         local offset = line.itemIndexOffset or 0
         local count = line.numSpellBookItems or 0
         for slot = offset + 1, offset + count do
            local info = C_SpellBook.GetSpellBookItemInfo(slot, playerBank)
            if info and not info.isPassive and not info.isOffSpec then
               local isSpell = info.itemType == Enum.SpellBookItemType.Spell
               local isFlyout = info.itemType == Enum.SpellBookItemType.Flyout
               if isSpell or isFlyout then
                  local key = isFlyout and ("flyout:" .. tostring(info.actionID or slot))
                     or ("spell:" .. tostring(info.spellID or info.actionID or slot))
                  if not seenSpell[key] then
                     seenSpell[key] = true
                     table.insert(entries, {
                        kind = "SPELLBOOK",
                        slotIndex = slot,
                        spellBank = playerBank,
                        spellID = info.spellID,
                        actionID = info.actionID,
                        isFlyout = isFlyout,
                        name = info.name or "",
                        subName = info.subName or "",
                        icon = info.iconID,
                     })
                  end
               end
            end
         end
         if #entries > 0 then
            table.insert(groups, {
               title = line.name or SPELLS or "Spells",
               entries = entries,
            })
         end
      end

      -- Class / spec / school skill lines first in Blizzard spellbook order
      for _, line in ipairs(combatLines) do
         CollectSkillLine(line)
      end

      -- Pet spells before General
      if C_SpellBook.HasPetSpells and C_SpellBook.HasPetSpells() then
         local petBank = Enum.SpellBookSpellBank.Pet
         local numPet = select(1, C_SpellBook.HasPetSpells()) or 0
         local petEntries = {}
         for slot = 1, numPet do
            local info = C_SpellBook.GetSpellBookItemInfo(slot, petBank)
            if info and not info.isPassive and info.itemType == Enum.SpellBookItemType.Spell then
               local key = "pet:" .. tostring(info.spellID or slot)
               if not seenSpell[key] then
                  seenSpell[key] = true
                  table.insert(petEntries, {
                     kind = "SPELLBOOK",
                     slotIndex = slot,
                     spellBank = petBank,
                     spellID = info.spellID,
                     name = info.name or "",
                     subName = info.subName or "",
                     icon = info.iconID,
                  })
               end
            end
         end
         if #petEntries > 0 then
            table.insert(groups, {
               title = PET or "Pet",
               entries = petEntries,
            })
         end
      end

      -- General / Guild skill lines last
      for _, line in ipairs(generalLines) do
         CollectSkillLine(line)
      end
   elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
      local numTabs = GetNumSpellTabs() or 0
      local combatTabs = {}
      local generalTabs = {}

      for tab = 1, numTabs do
         local tabName, _, offset, numSlots = GetSpellTabInfo(tab)
         if tabName then
            local isGeneral = (GENERAL and tabName == GENERAL)
               or (not GENERAL and tab == 1)
            local tabInfo = {
               name = tabName,
               offset = offset or 0,
               numSlots = numSlots or 0,
            }
            if isGeneral then
               table.insert(generalTabs, tabInfo)
            else
               table.insert(combatTabs, tabInfo)
            end
         end
      end

      local function CollectLegacyTab(tabInfo)
         local entries = {}
         for slot = tabInfo.offset + 1, tabInfo.offset + tabInfo.numSlots do
            local itemType, actionID = GetSpellBookItemInfo(slot, "spell")
            if (itemType == "SPELL" or itemType == "FLYOUT")
               and not IsPassiveSpell(slot, "spell")
            then
               local name, subName = GetSpellBookItemName(slot, "spell")
               local icon = GetSpellBookItemTexture(slot, "spell")
               local key = tostring(itemType) .. ":" .. tostring(actionID or slot)
               if not seenSpell[key] then
                  seenSpell[key] = true
                  table.insert(entries, {
                     kind = "SPELL",
                     spellID = actionID,
                     name = name or "",
                     subName = subName or "",
                     icon = icon,
                  })
               end
            end
         end
         if #entries > 0 then
            table.insert(groups, {
               title = tabInfo.name,
               entries = entries,
            })
         end
      end

      for _, tabInfo in ipairs(combatTabs) do
         CollectLegacyTab(tabInfo)
      end
      for _, tabInfo in ipairs(generalTabs) do
         CollectLegacyTab(tabInfo)
      end
   end

   return groups
end

function Collectors.ITEMS()
   local groups = {}
   local equippedEntries = {}
   local bagGroupsByType = {}
   local bagGroups = {}
   local seen = {}

   local function MakeItemEntry(itemID, iconOverride)
      if not itemID or seen[itemID] then return nil end
      local spellName = C_Item and C_Item.GetItemSpell and C_Item.GetItemSpell(itemID)
      if not spellName then return nil end
      seen[itemID] = true

      local itemName, _, _, _, _, itemType, itemSubType, _, _, itemIcon, _, classID =
         C_Item.GetItemInfo(itemID)
      if (not itemType or not classID) and C_Item.GetItemInfoInstant then
         local _, instType, instSubType, _, instIcon, instClassID =
            C_Item.GetItemInfoInstant(itemID)
         itemType = itemType or instType
         itemSubType = itemSubType or instSubType
         itemIcon = itemIcon or instIcon
         classID = classID or instClassID
      end

      local count = C_Item.GetItemCount and C_Item.GetItemCount(itemID) or 0
      local entry = {
         kind = "ITEM",
         itemID = itemID,
         name = itemName or ("Item " .. itemID),
         subName = (itemSubType and itemSubType ~= "" and itemSubType ~= itemType)
            and itemSubType or "",
         icon = iconOverride or itemIcon or 134400,
         count = count,
      }
      return entry, itemType or MISCELLANEOUS or "Miscellaneous", classID
   end

   -- Equipped on-use gear (trinkets, rings, engineering tinkers, etc.)
   for invSlot = 1, 19 do
      local itemID = GetInventoryItemID and GetInventoryItemID("player", invSlot)
      if itemID then
         local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", invSlot)
         local entry = MakeItemEntry(itemID, tex)
         if entry then
            table.insert(equippedEntries, entry)
         end
      end
   end

   if #equippedEntries > 0 then
      table.insert(groups, {
         title = EQUIPPED or "Equipped",
         entries = equippedEntries,
      })
   end

   -- Usable bag items grouped by localized itemType
   local maxBag = NUM_BAG_SLOTS or 4
   local getNumSlots = C_Container and C_Container.GetContainerNumSlots
   for bag = 0, maxBag do
      local numSlots = getNumSlots and getNumSlots(bag) or 0
      for slot = 1, numSlots do
         local info = C_Container.GetContainerItemInfo(bag, slot)
         if info and info.itemID then
            local entry, itemType, classID = MakeItemEntry(info.itemID, info.iconFileID)
            if entry then
               local group = bagGroupsByType[itemType]
               if not group then
                  group = {
                     title = itemType,
                     priority = (classID and ITEM_CLASS_PRIORITY[classID]) or 6,
                     entries = {},
                  }
                  bagGroupsByType[itemType] = group
                  table.insert(bagGroups, group)
               end
               table.insert(group.entries, entry)
            end
         end
      end
   end

   table.sort(bagGroups, function(a, b)
      if a.priority ~= b.priority then
         return a.priority < b.priority
      end
      return a.title < b.title
   end)

   for _, group in ipairs(bagGroups) do
      table.insert(groups, group)
   end

   return groups
end

local function GetCharacterMacroTitle()
   local fmt = CHARACTER_SPECIFIC_MACROS
   if fmt and fmt:find("%%s") then
      local playerName = UnitName and UnitName("player")
      if playerName and playerName ~= "" then
         return string.format(fmt, playerName)
      end
      return locale.WXHB_EDIT_PALETTE_GROUP_CHAR_MACROS or "Character Macros"
   end
   return fmt or locale.WXHB_EDIT_PALETTE_GROUP_CHAR_MACROS or "Character Macros"
end

function Collectors.MACROS()
   local groups = {}
   local generalEntries = {}
   local charEntries = {}

   ForEachMacro(function(i, name, icon, body, isChar)
      local entry = {
         kind = "MACRO",
         macroIndex = i,
         name = name,
         subName = "",
         icon = icon or 134400,
         body = body or "",
      }
      if isChar then
         table.insert(charEntries, entry)
      else
         table.insert(generalEntries, entry)
      end
   end)

   if #generalEntries > 0 then
      table.insert(groups, {
         title = GENERAL_MACROS or "General Macros",
         entries = generalEntries,
      })
   end
   if #charEntries > 0 then
      table.insert(groups, {
         title = GetCharacterMacroTitle(),
         entries = charEntries,
      })
   end

   return groups
end

function Collectors.SETS()
   local groups = {}

   if C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs then
      local equipEntries = {}
      local ids = C_EquipmentSet.GetEquipmentSetIDs() or {}
      for _, setID in ipairs(ids) do
         local name, icon = C_EquipmentSet.GetEquipmentSetInfo(setID)
         if name then
            table.insert(equipEntries, {
               kind = "EQUIP",
               setID = setID,
               name = name,
               subName = "",
               icon = icon or 134400,
            })
         end
      end
      if #equipEntries > 0 then
         table.insert(groups, {
            title = locale.WXHB_EDIT_PALETTE_GROUP_EQUIP_SETS
               or EQUIPMENT_MANAGER
               or "Equipment Sets",
            entries = equipEntries,
         })
      end
   end

   if C_TransmogOutfitInfo
      and C_TransmogOutfitInfo.GetOutfitsInfo
      and C_TransmogOutfitInfo.PickupOutfit
   then
      local outfitEntries = {}
      local outfits = C_TransmogOutfitInfo.GetOutfitsInfo() or {}
      for _, info in ipairs(outfits) do
         if info and info.outfitID ~= nil and info.name and info.name ~= "" then
            table.insert(outfitEntries, {
               kind = "OUTFIT",
               outfitID = info.outfitID,
               name = info.name,
               subName = "",
               icon = info.icon or 134400,
            })
         end
      end
      if #outfitEntries > 0 then
         table.insert(groups, {
            title = locale.WXHB_EDIT_PALETTE_GROUP_OUTFITS or "Outfits",
            entries = outfitEntries,
         })
      end
   end

   return groups
end

local function CompareByName(a, b)
   return a.name < b.name
end

function Collectors.MOUNTS()
   local groups = {}
   if not (C_MountJournal and C_MountJournal.GetMountIDs) then
      return groups
   end

   local favEntries = {}
   local favorites = {}
   local others = {}

   -- Summon Random Favorite Mount first in Favorites (if known)
   if C_Spell and C_Spell.GetSpellInfo then
      local rInfo = C_Spell.GetSpellInfo(RANDOM_FAVORITE_MOUNT_SPELL_ID)
      if rInfo then
         table.insert(favEntries, {
            kind = "SPELL",
            spellID = RANDOM_FAVORITE_MOUNT_SPELL_ID,
            isRandomMount = true,
            name = rInfo.name or "Summon Random Favorite Mount",
            subName = "",
            icon = rInfo.iconID or 134400,
         })
      end
   end

   local playerFaction = UnitFactionGroup and UnitFactionGroup("player")
   local playerFactionID = (playerFaction == "Horde" and 0)
      or (playerFaction == "Alliance" and 1)
      or nil

   local mountIDs = C_MountJournal.GetMountIDs() or {}
   for _, mountID in ipairs(mountIDs) do
      local name, spellID, icon, _, _, _, isFavorite, isFactionSpecific, faction,
         shouldHideOnChar, isCollected = C_MountJournal.GetMountInfoByID(mountID)
      local factionOk = not isFactionSpecific or faction == playerFactionID
      if isCollected and not shouldHideOnChar and factionOk and spellID and name then
         local entry = {
            kind = "SPELL",
            spellID = spellID,
            mountID = mountID,
            name = name,
            subName = "",
            icon = icon or 134400,
         }
         if isFavorite then
            table.insert(favorites, entry)
         else
            table.insert(others, entry)
         end
      end
   end

   table.sort(favorites, CompareByName)
   for _, entry in ipairs(favorites) do
      table.insert(favEntries, entry)
   end
   if #favEntries > 0 then
      table.insert(groups, {
         title = FAVORITES or "Favorites",
         entries = favEntries,
      })
   end

   if #others > 0 then
      table.sort(others, CompareByName)
      table.insert(groups, {
         title = locale.WXHB_EDIT_PALETTE_GROUP_OTHER_MOUNTS or "Other Mounts",
         entries = others,
      })
   end

   return groups
end
-- end: Category Collectors

-------------------------------------------------------------------------------
-- Live Action Bar Matching & Button Flash
-------------------------------------------------------------------------------

local MAX_ACTION_SLOTS = 180
local RANDOM_MOUNT_ID = 0xFFFFFFF

function EditPaletteMixin:EnsureHotbarButtons()
   if self.hotbarButtons then return end
   self.hotbarButtons = {}
   if addon.Crosshotbar and addon.Crosshotbar.RegisterHotbarButtons then
      addon.Crosshotbar:RegisterHotbarButtons(function(btn)
         table.insert(self.hotbarButtons, btn)
      end)
   end
end

function EditPaletteMixin:HideBarFlashes()
   for _, btn in ipairs(self.flashedButtons) do
      local tex = btn and btn.chPaletteFlash
      if tex then
         if tex.animGroup then
            tex.animGroup:Stop()
         end
         tex:Hide()
      end
   end
   wipe(self.flashedButtons)
end

-- begin: ActionMatch helpers
-- Used by: UpdateBarFlash, RefreshBoundActions, IsEntryBound
local ActionMatch = {}

function ActionMatch.AddSpellKeys(spellID, out)
   if not spellID then return end
   out["spell:" .. spellID] = true
   if C_Spell and C_Spell.GetOverrideSpell then
      local overrideID = C_Spell.GetOverrideSpell(spellID)
      if overrideID and overrideID ~= spellID then
         out["spell:" .. overrideID] = true
      end
   end
   if FindBaseSpellByID then
      local baseID = FindBaseSpellByID(spellID)
      if baseID and baseID ~= spellID then
         out["spell:" .. baseID] = true
      end
   end
end

function ActionMatch.MatchMacroSlots(slot, id, subType, out)
   -- Direct macro index (when GetActionInfo returns macroIndex with no subType)
   if (not subType or subType == "")
      and type(id) == "number"
      and GetMacroInfo
      and GetMacroInfo(id)
   then
      out["macroIdx:" .. id] = true
      return
   end

   local macroName = GetActionText and GetActionText(slot)
   if not macroName or macroName == "" or not GetNumMacros or not GetMacroInfo then
      if type(id) == "number" then
         out["macroIdx:" .. id] = true
      end
      return
   end

   local nameMatches = {}
   ForEachMacro(function(idx, name, icon)
      if name == macroName then
         table.insert(nameMatches, { idx = idx, icon = icon })
      end
   end)

   if #nameMatches == 1 then
      out["macroIdx:" .. nameMatches[1].idx] = true
      return
   end
   if #nameMatches == 0 then return end

   local narrowed = {}
   if subType == "spell" and id and GetMacroSpell then
      local targetKeys = {}
      ActionMatch.AddSpellKeys(id, targetKeys)
      for _, m in ipairs(nameMatches) do
         local mSpell = GetMacroSpell(m.idx)
         if mSpell then
            local mKeys = {}
            ActionMatch.AddSpellKeys(mSpell, mKeys)
            for k in pairs(mKeys) do
               if targetKeys[k] then
                  table.insert(narrowed, m)
                  break
               end
            end
         end
      end
   elseif subType == "item" and id and GetMacroItem then
      for _, m in ipairs(nameMatches) do
         local _, itemLink = GetMacroItem(m.idx)
         if itemLink and C_Item and C_Item.GetItemInfoInstant then
            local itemID = C_Item.GetItemInfoInstant(itemLink)
            if itemID == id then
               table.insert(narrowed, m)
            end
         end
      end
   end

   local pool = (#narrowed > 0) and narrowed or nameMatches
   if #pool > 1 and GetActionTexture then
      local slotTex = GetActionTexture(slot)
      if slotTex then
         local texMatches = {}
         for _, m in ipairs(pool) do
            if m.icon == slotTex then
               table.insert(texMatches, m)
            end
         end
         if #texMatches > 0 then
            pool = texMatches
         end
      end
   end

   for _, m in ipairs(pool) do
      out["macroIdx:" .. m.idx] = true
   end
end

function ActionMatch.AddSlotKeys(slot, out)
   if not slot or not HasAction(slot) then return end
   local actionType, id, subType = GetActionInfo(slot)
   if not actionType then return end

   if actionType == "spell" and id then
      ActionMatch.AddSpellKeys(id, out)
      if id == RANDOM_FAVORITE_MOUNT_SPELL_ID then
         out["mount:random"] = true
      end
   elseif actionType == "flyout" and id then
      out["flyout:" .. id] = true
   elseif actionType == "item" and id then
      out["item:" .. id] = true
   elseif actionType == "macro" then
      ActionMatch.MatchMacroSlots(slot, id, subType, out)
   elseif actionType == "equipmentset" and id then
      out["equip:" .. tostring(id)] = true
   elseif actionType == "outfit" and id ~= nil then
      out["outfit:" .. tostring(id)] = true
   elseif actionType == "summonmount" and id then
      if id == RANDOM_MOUNT_ID then
         out["mount:random"] = true
         out["spell:" .. RANDOM_FAVORITE_MOUNT_SPELL_ID] = true
      else
         out["mount:" .. id] = true
         if C_MountJournal and C_MountJournal.GetMountInfoByID then
            local _, spellID = C_MountJournal.GetMountInfoByID(id)
            if spellID then
               ActionMatch.AddSpellKeys(spellID, out)
            end
         end
      end
   end
end

function ActionMatch.GetEntryKeys(entry, out)
   local keys = out or {}
   if out then
      wipe(keys)
   end
   if not entry then return keys end

   if entry.kind == "SPELLBOOK" then
      if entry.isFlyout and entry.actionID then
         keys["flyout:" .. entry.actionID] = true
      end
      if entry.spellID then
         ActionMatch.AddSpellKeys(entry.spellID, keys)
      end
   elseif entry.kind == "SPELL" then
      if entry.isRandomMount then
         keys["mount:random"] = true
      end
      if entry.mountID then
         keys["mount:" .. entry.mountID] = true
      end
      if entry.spellID then
         ActionMatch.AddSpellKeys(entry.spellID, keys)
      end
   elseif entry.kind == "ITEM" and entry.itemID then
      keys["item:" .. entry.itemID] = true
   elseif entry.kind == "MACRO" then
      if entry.macroIndex then
         keys["macroIdx:" .. entry.macroIndex] = true
      end
   elseif entry.kind == "EQUIP" and entry.name then
      keys["equip:" .. entry.name] = true
   elseif entry.kind == "OUTFIT" and entry.outfitID ~= nil then
      keys["outfit:" .. tostring(entry.outfitID)] = true
   end

   return keys
end
-- end: ActionMatch helpers

-- begin: UpdateBarFlash helpers
local flashEntryKeys = {}
local flashSlotKeys = {}
local function GetHotbarButtonSlot(button)
   if not button then return nil end
   local slot = button:GetAttribute("action")
   if slot then return slot end
   local page = tonumber(button:GetAttribute("actionpage"))
   local idx = button.slotIndex or tonumber(button:GetAttribute("slotIndex"))
   if page and idx then
      if addon.ActionSlots and addon.ActionSlots.ResolveSlot then
         return addon.ActionSlots.ResolveSlot(page, idx)
      end
      return idx + ((page - 1) * 12)
   end
   return nil
end

local function GetButtonFlash(btn)
   if btn.chPaletteFlash then
      return btn.chPaletteFlash
   end

   local anchor = btn.icon or btn
   local holder = CreateFrame("Frame", nil, btn, "BackdropTemplate")
   holder:SetPoint("TOPLEFT", anchor, "TOPLEFT", -1, 1)
   holder:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 1, -1)
   holder:SetFrameLevel((btn:GetFrameLevel() or 1) + 8)
   holder:SetBackdrop({
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 2,
   })
   holder:SetBackdropBorderColor(0.25, 1.0, 0.45, 0.90)

   local fill = holder:CreateTexture(nil, "OVERLAY", nil, 6)
   fill:SetBlendMode("ADD")
   fill:SetColorTexture(0.25, 1.0, 0.45, 0.16)
   fill:SetAllPoints(anchor)
   if btn.IconMask and fill.AddMaskTexture then
      fill:AddMaskTexture(btn.IconMask)
   end

   local ag = holder:CreateAnimationGroup()
   ag:SetLooping("BOUNCE")
   local fade = ag:CreateAnimation("Alpha")
   fade:SetFromAlpha(0.90)
   fade:SetToAlpha(0.20)
   fade:SetDuration(0.48)
   fade:SetSmoothing("IN_OUT")
   holder.animGroup = ag

   holder:Hide()
   btn.chPaletteFlash = holder
   return holder
end
-- end: UpdateBarFlash helpers

function EditPaletteMixin:UpdateBarFlash(entry)
   self:HideBarFlashes()
   if not self.isOpen or not entry or InCombatLockdown() then
      return
   end

   local entryKeys = ActionMatch.GetEntryKeys(entry, flashEntryKeys)
   if not next(entryKeys) then return end

   self:EnsureHotbarButtons()

   for _, btn in ipairs(self.hotbarButtons) do
      if btn and btn:IsVisible() then
         local slot = GetHotbarButtonSlot(btn)
         if slot then
            wipe(flashSlotKeys)
            ActionMatch.AddSlotKeys(slot, flashSlotKeys)
            local matched = false
            for k in pairs(entryKeys) do
               if flashSlotKeys[k] then
                  matched = true
                  break
               end
            end
            if matched then
               local tex = GetButtonFlash(btn)
               tex:Show()
               if tex.animGroup and not tex.animGroup:IsPlaying() then
                  tex.animGroup:Play()
               end
               table.insert(self.flashedButtons, btn)
            end
         end
      end
   end
end

function EditPaletteMixin:RefreshBoundActions()
   wipe(self.boundKeys)
   local firstSlot, lastSlot = 1, MAX_ACTION_SLOTS
   if addon.ActionSlots and addon.ActionSlots.GetActiveSlotRange then
      firstSlot, lastSlot = addon.ActionSlots.GetActiveSlotRange()
   end
   for slot = firstSlot, lastSlot do
      ActionMatch.AddSlotKeys(slot, self.boundKeys)
   end
end

-- begin: IsEntryBound helpers
local boundEntryKeys = {}
-- end: IsEntryBound helpers

function EditPaletteMixin:IsEntryBound(entry)
   local keys = ActionMatch.GetEntryKeys(entry, boundEntryKeys)
   for k in pairs(keys) do
      if self.boundKeys[k] then
         return true
      end
   end
   return false
end

function EditPaletteMixin:UpdateBoundVisuals()
   local count = #self.items
   for i = 1, count do
      local cell = self.cellPool[i]
      local entry = self.items[i]
      if cell and cell.BoundBorder and entry then
         cell.BoundBorder:SetShown(self:IsEntryBound(entry))
      end
   end
end

function EditPaletteMixin:ScheduleBoundRefresh()
   if not self.isOpen or self.boundRefreshQueued then return end
   self.boundRefreshQueued = true
   C_Timer.After(0, function()
      self.boundRefreshQueued = false
      if not self.isOpen then return end
      self:RefreshBoundActions()
      self:UpdateBoundVisuals()
      self:UpdateBarFlash(self.items[self.focusIndex])
   end)
end

-------------------------------------------------------------------------------
-- Frame Lifecycle & UI Setup (CrossHotbarEditPaletteContainer in GamePad.xml)
-------------------------------------------------------------------------------

function EditPaletteMixin:UpdateTabLayout()
   local barWidth = self.tabBar and self.tabBar:GetWidth() or 0
   if barWidth <= 0 then
      barWidth = DEFAULT_TABBAR_WIDTH
   end
   local tabWidth = math.floor((barWidth - ((#TABS - 1) * TAB_GAP)) / #TABS)
   for _, btn in ipairs(self.tabButtons) do
      btn:SetWidth(tabWidth)
   end
end

function EditPaletteMixin:OnLoad()
   addon.EditPalette = self

   self.isOpen = false
   self.tabIndex = 1
   self.focusIndex = 1
   self.preferredCol = 1
   self.items = {}
   self.rows = {}
   self.entryLayout = {}
   self.cellPool = {}
   self.headerPool = {}
   self.tabButtons = {}
   self.boundKeys = {}
   self.hotbarButtons = nil
   self.flashedButtons = {}

   self.infoFrame = self:GetParent()
   self.tabBar = self.TabBar
   self.gridBg = self.GridBg
   self.scrollFrame = self.GridBg.ScrollFrame
   self.scrollChild = self.scrollFrame:GetScrollChild()
   self.emptyText = self.GridBg.EmptyText
   self.focusFrame = self.scrollChild.FocusFrame
   self.statusText = self.StatusText

   local tabWidth = math.floor((DEFAULT_TABBAR_WIDTH - ((#TABS - 1) * TAB_GAP)) / #TABS)
   for idx, tab in ipairs(TABS) do
      local btn = CreateFrame("Button", nil, self.tabBar, "CrossHotbarEditPaletteTabTemplate")
      btn:SetSize(tabWidth, 24)
      if idx == 1 then
         btn:SetPoint("LEFT", self.tabBar, "LEFT", 0, 0)
      else
         btn:SetPoint("LEFT", self.tabButtons[idx - 1], "RIGHT", TAB_GAP, 0)
      end
      btn:SetBackdrop({
         bgFile = "Interface\\Buttons\\WHITE8X8",
         edgeFile = "Interface\\Buttons\\WHITE8X8",
         edgeSize = 1,
      })
      btn:SetBackdropColor(0.11, 0.12, 0.15, 0.90)
      btn:SetBackdropBorderColor(0.30, 0.32, 0.38, 0.65)
      btn.Label:SetText(locale[tab.labelKey] or tab.id)
      btn:SetScript("OnClick", function()
         self:SelectTab(idx)
      end)
      self.tabButtons[idx] = btn
   end

   self.gridBg:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
   })
   self.gridBg:SetBackdropColor(0.05, 0.06, 0.08, 0.85)
   self.gridBg:SetBackdropBorderColor(0.28, 0.30, 0.36, 0.60)

   self.scrollChild:SetWidth(COLS * CELL_STEP + GRID_PAD_X * 2)
   self.scrollChild:SetHeight(100)
   self.emptyText:SetText(locale.WXHB_EDIT_PALETTE_EMPTY)

   self.focusFrame:SetSize(CELL_SIZE + 4, CELL_SIZE + 4)
   self.focusFrame:SetFrameLevel(self.scrollChild:GetFrameLevel() + 10)
   self.focusFrame:SetBackdrop({
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 2,
   })
   self.focusFrame:SetBackdropBorderColor(0.95, 0.80, 0.30, 1)

   addon.Events:RegisterCallback("PAGE_CHANGED", function(palette)
      if palette.isOpen then
         palette:ScheduleBoundRefresh()
      end
   end, self)
end

function EditPaletteMixin:OnEvent(event)
   if event == "PLAYER_REGEN_DISABLED" then
      self:HideBarFlashes()
   else
      self:ScheduleBoundRefresh()
   end
end

-- begin: AcquireCell helpers
local function FocusCellFromMouse(btn)
   local palette = btn.palette
   if not palette or not btn.paletteIdx then return false end
   palette.focusIndex = btn.paletteIdx
   local layout = palette.entryLayout[btn.paletteIdx]
   if layout then
      palette.preferredCol = layout.col
   end
   palette:UpdateFocus()
   return true
end

local function CellOnEnter(btn)
   FocusCellFromMouse(btn)
end

local function CellOnClick(btn)
   if FocusCellFromMouse(btn) then
      btn.palette:PickFocused()
   end
end
-- end: AcquireCell helpers

function EditPaletteMixin:AcquireCell(index)
   local cell = self.cellPool[index]
   if cell then return cell end

   cell = CreateFrame("Button", nil, self.scrollChild, "BackdropTemplate")
   cell:SetSize(CELL_SIZE, CELL_SIZE)
   cell:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
   })
   cell:SetBackdropColor(0.11, 0.12, 0.15, 0.90)
   cell:SetBackdropBorderColor(0.30, 0.32, 0.38, 0.70)

   local icon = cell:CreateTexture(nil, "ARTWORK")
   icon:SetPoint("TOPLEFT", 3, -3)
   icon:SetPoint("BOTTOMRIGHT", -3, 3)
   icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
   cell.Icon = icon

   local boundBorder = CreateFrame("Frame", nil, cell, "BackdropTemplate")
   boundBorder:SetAllPoints(cell)
   boundBorder:SetFrameLevel(cell:GetFrameLevel() + 2)
   boundBorder:SetBackdrop({
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
   })
   boundBorder:SetBackdropBorderColor(0.20, 0.92, 0.38, 0.95)
   boundBorder:Hide()
   cell.BoundBorder = boundBorder

   local count = cell:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
   count:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -3, 3)
   count:SetJustifyH("RIGHT")
   cell.Count = count

   local label = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
   label:SetPoint("BOTTOMLEFT", cell, "BOTTOMLEFT", 2, 2)
   label:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 2)
   label:SetJustifyH("CENTER")
   label:SetWordWrap(false)
   cell.MacroLabel = label

   local flyoutMark = cell:CreateTexture(nil, "OVERLAY")
   flyoutMark:SetSize(10, 10)
   flyoutMark:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -2, -2)
   flyoutMark:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
   flyoutMark:SetVertexColor(0.95, 0.80, 0.30, 1)
   flyoutMark:Hide()
   cell.FlyoutMark = flyoutMark

   cell.palette = self
   cell:SetScript("OnEnter", CellOnEnter)
   cell:SetScript("OnClick", CellOnClick)

   self.cellPool[index] = cell
   return cell
end

function EditPaletteMixin:AcquireHeader(index)
   local header = self.headerPool[index]
   if header then return header end

   header = CreateFrame("Frame", nil, self.scrollChild, "CrossHotbarSectionHeaderTemplate")
   header:SetSize(CONTENT_WIDTH, HEADER_HEIGHT)

   self.headerPool[index] = header
   return header
end

-------------------------------------------------------------------------------
-- Tab / Grid Refresh & Navigation
-------------------------------------------------------------------------------

function EditPaletteMixin:UpdateTabVisuals()
   for idx, btn in ipairs(self.tabButtons) do
      local selected = (idx == self.tabIndex)
      if selected then
         btn:SetBackdropColor(0.20, 0.19, 0.14, 0.95)
         btn:SetBackdropBorderColor(0.95, 0.80, 0.30, 0.95)
         btn.Label:SetTextColor(1, 0.85, 0.30)
         btn.Underline:Show()
      else
         btn:SetBackdropColor(0.11, 0.12, 0.15, 0.90)
         btn:SetBackdropBorderColor(0.30, 0.32, 0.38, 0.65)
         btn.Label:SetTextColor(0.80, 0.80, 0.80)
         btn.Underline:Hide()
      end
   end
end

function EditPaletteMixin:ShowEntryTooltip(entry)
   local infoFrame = self.infoFrame or CrossHotbarBindingInfoFrame
   local tooltip = infoFrame and infoFrame.ActionTooltip
   if not tooltip then return end

   if not entry then
      infoFrame:HideActionTooltip()
      return
   end

   tooltip:SetOwner(infoFrame, "ANCHOR_NONE")
   tooltip:ClearLines()

   if entry.kind == "SPELLBOOK" and tooltip.SetSpellBookItem then
      tooltip:SetSpellBookItem(entry.slotIndex, entry.spellBank)
   elseif entry.kind == "SPELL" and entry.spellID and tooltip.SetSpellByID then
      tooltip:SetSpellByID(entry.spellID)
   elseif entry.kind == "ITEM" and entry.itemID and tooltip.SetItemByID then
      tooltip:SetItemByID(entry.itemID)
   elseif entry.kind == "EQUIP" and entry.setID and tooltip.SetEquipmentSet then
      tooltip:SetEquipmentSet(entry.setID)
   elseif entry.kind == "OUTFIT" and entry.outfitID ~= nil and tooltip.SetOutfit then
      tooltip:SetOutfit(entry.outfitID)
   elseif entry.kind == "MACRO" then
      tooltip:SetText(entry.name or "", 1, 0.82, 0)
      if entry.body and entry.body ~= "" then
         tooltip:AddLine(entry.body, 0.85, 0.85, 0.85, true)
      end
   else
      tooltip:SetText(entry.name or "", 1, 1, 1)
   end

   infoFrame:PositionActionTooltip()
end

function EditPaletteMixin:UpdateFocus()
   local count = #self.items
   if count == 0 then
      self.focusFrame:Hide()
      self.statusText:SetText("")
      self:ShowEntryTooltip(nil)
      self:HideBarFlashes()
      return
   end

   self.focusIndex = math.max(1, math.min(count, self.focusIndex or 1))
   local cell = self.cellPool[self.focusIndex]
   local entry = self.items[self.focusIndex]
   if not cell or not entry then return end

   self.focusFrame:ClearAllPoints()
   self.focusFrame:SetPoint("CENTER", cell, "CENTER", 0, 0)
   self.focusFrame:Show()

   -- Auto-scroll ScrollFrame to keep focused row (and subgroup header on first row) visible
   local layout = self.entryLayout[self.focusIndex]
   local row = layout and self.rows[layout.row]
   if row then
      local curScroll = self.scrollFrame:GetVerticalScroll() or 0
      local viewHeight = self.scrollFrame:GetHeight() or 200
      local maxScroll = self.scrollFrame:GetVerticalScrollRange() or 0

      if row.scrollTop < curScroll + GRID_PAD_Y then
         self.scrollFrame:SetVerticalScroll(math.max(0, row.scrollTop - GRID_PAD_Y))
      elseif row.bottom > curScroll + viewHeight - GRID_PAD_Y then
         self.scrollFrame:SetVerticalScroll(
            math.min(maxScroll, row.bottom - viewHeight + GRID_PAD_Y)
         )
      end
   end

   local nameStr = "|cffffd200" .. (entry.name or "") .. "|r"
   if entry.subName and entry.subName ~= "" then
      nameStr = nameStr .. "  |cff999999(" .. entry.subName .. ")|r"
   end
   self.statusText:SetText(nameStr)
   self:ShowEntryTooltip(entry)
   self:UpdateBarFlash(entry)
end

function EditPaletteMixin:RebuildGrid()
   local tab = TABS[self.tabIndex] or TABS[1]
   local collector = Collectors[tab.id]
   local groups = collector and collector() or {}

   wipe(self.items)
   wipe(self.rows)
   wipe(self.entryLayout)
   self:RefreshBoundActions()

   local y = GRID_PAD_Y
   local headerCount = 0
   local cellCount = 0

   for _, group in ipairs(groups) do
      local groupCount = group.entries and #group.entries or 0
      if groupCount > 0 then
         if headerCount > 0 then
            y = y + GROUP_GAP
         end

         headerCount = headerCount + 1
         local headerY = y
         local header = self:AcquireHeader(headerCount)
         header:ClearAllPoints()
         header:SetPoint("TOPLEFT", self.scrollChild, "TOPLEFT", GRID_PAD_X, -headerY)
         header.Label:SetText(group.title .. "  |cff7a7d85(" .. groupCount .. ")|r")
         header:Show()

         y = y + HEADER_HEIGHT + HEADER_GAP

         local groupRows = math.ceil(groupCount / COLS)
         for r = 1, groupRows do
            local rowTop = y
            local scrollTop = (r == 1) and headerY or rowTop
            local rowEntries = {}
            local rowNum = #self.rows + 1

            for c = 0, COLS - 1 do
               local localIdx = (r - 1) * COLS + c + 1
               if localIdx > groupCount then break end

               local entry = group.entries[localIdx]
               cellCount = cellCount + 1
               self.items[cellCount] = entry
               self.entryLayout[cellCount] = {
                  row = rowNum,
                  col = c + 1,
               }
               rowEntries[c + 1] = cellCount

               local cell = self:AcquireCell(cellCount)
               local x = GRID_PAD_X + c * CELL_STEP
               cell:ClearAllPoints()
               cell:SetPoint("TOPLEFT", self.scrollChild, "TOPLEFT", x, -rowTop)
               cell.paletteIdx = cellCount
               cell.Icon:SetTexture(entry.icon or 134400)

               if entry.kind == "ITEM" and entry.count and entry.count > 1 then
                  cell.Count:SetText(entry.count)
                  cell.Count:Show()
               else
                  cell.Count:Hide()
               end

               if entry.kind == "MACRO" then
                  cell.MacroLabel:SetText(entry.name or "")
                  cell.MacroLabel:Show()
               else
                  cell.MacroLabel:Hide()
               end

               cell.FlyoutMark:SetShown(entry.isFlyout and true or false)
               cell.BoundBorder:SetShown(self:IsEntryBound(entry))
               cell:Show()
            end

            self.rows[rowNum] = {
               top = rowTop,
               bottom = rowTop + CELL_SIZE,
               scrollTop = scrollTop,
               entries = rowEntries,
            }
            y = y + ((r < groupRows) and CELL_STEP or CELL_SIZE)
         end
      end
   end

   for i = headerCount + 1, #self.headerPool do
      self.headerPool[i]:Hide()
   end
   for i = cellCount + 1, #self.cellPool do
      self.cellPool[i].paletteIdx = nil
      self.cellPool[i].BoundBorder:Hide()
      self.cellPool[i]:Hide()
   end

   local totalHeight = math.max(100, y + GRID_PAD_Y)
   self.scrollChild:SetHeight(totalHeight)
   if self.scrollFrame.UpdateScrollChildRect then
      self.scrollFrame:UpdateScrollChildRect()
   end
   self.scrollFrame:SetVerticalScroll(0)
   self.emptyText:SetShown(cellCount == 0)

   self.focusIndex = 1
   self.preferredCol = 1
   self:UpdateTabVisuals()
   self:UpdateFocus()
end

function EditPaletteMixin:SelectTab(idx)
   self:StopMoveRepeat()
   self.tabIndex = ((idx - 1) % #TABS) + 1
   if self.isOpen then
      if addon.GamePad and addon.GamePad.GPPlaySound then
         addon.GamePad:GPPlaySound(1115)
      end
      self:RebuildGrid()
   end
end

function EditPaletteMixin:CycleTab(delta)
   self:SelectTab((self.tabIndex or 1) + (delta or 1))
end

function EditPaletteMixin:Move(dx, dy)
   if not self.isOpen then return end
   local count = #self.items
   if count == 0 then return end

   local idx = self.focusIndex or 1

   if dy ~= 0 then
      local totalRows = #self.rows
      if totalRows == 0 then return end
      local layout = self.entryLayout[idx]
      local curRow = layout and layout.row or 1
      local curCol = self.preferredCol or (layout and layout.col) or 1
      local targetRowNum = ((curRow - 1 + dy) % totalRows) + 1
      local targetRow = self.rows[targetRowNum]
      local targetCol = math.min(curCol, #targetRow.entries)
      self.focusIndex = targetRow.entries[targetCol]
   elseif dx ~= 0 then
      local nextIdx = idx + dx
      if nextIdx < 1 then
         nextIdx = count
      elseif nextIdx > count then
         nextIdx = 1
      end
      self.focusIndex = nextIdx
      local layout = self.entryLayout[nextIdx]
      if layout then
         self.preferredCol = layout.col
      end
   end

   self:UpdateFocus()
end

function EditPaletteMixin:StopMoveRepeat(dx, dy)
   if dx ~= nil and dy ~= nil then
      if self.repeatDX ~= dx or self.repeatDY ~= dy then
         return
      end
   end
   if self.repeatTimer then
      self.repeatTimer:Cancel()
      self.repeatTimer = nil
   end
   self.repeatDX = nil
   self.repeatDY = nil
end

function EditPaletteMixin:StartMoveRepeat(dx, dy)
   self:StopMoveRepeat()
   if not self.isOpen or InCombatLockdown() or #self.items == 0 then
      return
   end
   self.repeatDX = dx
   self.repeatDY = dy
   local function canRepeat()
      if not self.isOpen or not self:IsVisible() or InCombatLockdown() then
         return false
      end
      if addon.GamePad and (addon.GamePad:GetAttribute("modname") or "") ~= "" then
         return false
      end
      return true
   end
   self.repeatTimer = C_Timer.NewTimer(REPEAT_DELAY, function()
      self.repeatTimer = nil
      if not canRepeat() then
         self:StopMoveRepeat()
         return
      end
      self:Move(dx, dy)
      local rate = (dy ~= 0) and REPEAT_RATE_Y or REPEAT_RATE_X
      self.repeatTimer = C_Timer.NewTicker(rate, function()
         if not canRepeat() then
            self:StopMoveRepeat()
            return
         end
         self:Move(dx, dy)
      end)
   end)
end

function EditPaletteMixin:PickFocused()
   self:StopMoveRepeat()
   if not self.isOpen or InCombatLockdown() then return end
   local entry = self.items[self.focusIndex]
   if not entry or not addon.GamePad then return end

   ClearCursor()
   addon.GamePad.editBinding = nil

   if addon.GamePad.GPPlaySound then
      addon.GamePad:GPPlaySound(1186)
   end

   if entry.kind == "SPELLBOOK" then
      addon.GamePad:BindSpellBookItem(entry.slotIndex, entry.spellBank)
   elseif entry.kind == "SPELL" then
      addon.GamePad:BindSpell(entry.spellID)
   elseif entry.kind == "ITEM" then
      addon.GamePad:BindItem(entry.itemID)
   elseif entry.kind == "MACRO" then
      addon.GamePad:BindMacro(entry.macroIndex)
   elseif entry.kind == "EQUIP" then
      addon.GamePad:BindEquipmentSet(entry.setID)
   elseif entry.kind == "OUTFIT" and addon.GamePad.BindOutfit then
      addon.GamePad:BindOutfit(entry.outfitID)
   end
end

-------------------------------------------------------------------------------
-- Open / Close / Toggle
-------------------------------------------------------------------------------

function EditPaletteMixin:SetOpen(open, silent)
   open = open and true or false
   if open then
      if InCombatLockdown() then return end
      if not (addon.GamePad and addon.GamePad:GetAttribute("EditMode")) then
         return
      end
   end

   if self.isOpen == open then return end

   self.isOpen = open
   local infoFrame = self.infoFrame or CrossHotbarBindingInfoFrame
   if infoFrame then
      infoFrame:SetPaletteExpanded(open)
   end

   if open then
      self:UpdateTabLayout()
      self:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
      self:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
      self:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
      self:RegisterEvent("PLAYER_REGEN_DISABLED")
      self:Show()
      self:RebuildGrid()
      if not silent and addon.GamePad and addon.GamePad.GPPlaySound then
         addon.GamePad:GPPlaySound(1115)
      end
   else
      self:StopMoveRepeat()
      self:UnregisterAllEvents()
      self:HideBarFlashes()
      self:Hide()
      if not silent and addon.GamePad and addon.GamePad.GPPlaySound then
         addon.GamePad:GPPlaySound(851)
      end
      if addon.GamePad and not InCombatLockdown() then
         addon.GamePad:SetEditIcon(addon.GamePad.editBinding)
      end
   end

   if not InCombatLockdown() then
      if addon.GamePad and addon.GamePad.UpdateEditCancelActive then
         addon.GamePad:UpdateEditCancelActive()
      end
      if infoFrame then
         infoFrame:UpdateFooterLegend()
      end
   end
end

function EditPaletteMixin:Toggle()
   self:SetOpen(not self.isOpen)
end

function EditPaletteMixin:IsOpen()
   return self.isOpen and true or false
end
