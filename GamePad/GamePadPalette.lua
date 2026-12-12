local ADDON, addon = ...
local locale = addon.Locale

local EditPalette = {
   isOpen = false,
   tabIndex = 1,
   focusIndex = 1,
   items = {},
   cellPool = {},
   tabButtons = {},
   boundKeys = {},
   hotbarButtons = nil,
   flashedButtons = {},
   initialized = false,
}
addon.EditPalette = EditPalette

local COLS = 9
local CELL_SIZE = 44
local CELL_GAP = 5
local CELL_STEP = CELL_SIZE + CELL_GAP
local GRID_PAD_X = 6
local GRID_PAD_Y = 6

local COMPACT_WIDTH = 485
local COMPACT_HEIGHT = 220
local EXPANDED_WIDTH = 520
local EXPANDED_HEIGHT = 538

local RANDOM_FAVORITE_MOUNT_SPELL_ID = 150544
local MAX_FALLBACK_MOUNTS = 64

local TABS = {
   { id = "SPELLS", labelKey = "WXHB_EDIT_PALETTE_SPELLS" },
   { id = "ITEMS",  labelKey = "WXHB_EDIT_PALETTE_ITEMS" },
   { id = "MACROS", labelKey = "WXHB_EDIT_PALETTE_MACROS" },
   { id = "SETS",   labelKey = "WXHB_EDIT_PALETTE_SETS" },
   { id = "MOUNTS", labelKey = "WXHB_EDIT_PALETTE_MOUNTS" },
}

-------------------------------------------------------------------------------
-- Category Collectors (Read-Only, OOC)
-------------------------------------------------------------------------------

local function CollectSpells()
   local list = {}
   local seenSpell = {}

   if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
      local playerBank = Enum.SpellBookSpellBank.Player
      local numLines = C_SpellBook.GetNumSpellBookSkillLines() or 0
      for lineIdx = 1, numLines do
         local line = C_SpellBook.GetSpellBookSkillLineInfo(lineIdx)
         if line and not line.shouldHide and not line.offSpecID then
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
                        table.insert(list, {
                           kind = "SPELLBOOK",
                           slotIndex = slot,
                           spellBank = playerBank,
                           spellID = info.spellID,
                           actionID = info.actionID,
                           isFlyout = isFlyout,
                           name = info.name or "",
                           subName = info.subName or (line.name or ""),
                           icon = info.iconID,
                        })
                     end
                  end
               end
            end
         end
      end

      if C_SpellBook.HasPetSpells and C_SpellBook.HasPetSpells() then
         local petBank = Enum.SpellBookSpellBank.Pet
         local numPet = select(1, C_SpellBook.HasPetSpells()) or 0
         for slot = 1, numPet do
            local info = C_SpellBook.GetSpellBookItemInfo(slot, petBank)
            if info and not info.isPassive and info.itemType == Enum.SpellBookItemType.Spell then
               local key = "pet:" .. tostring(info.spellID or slot)
               if not seenSpell[key] then
                  seenSpell[key] = true
                  table.insert(list, {
                     kind = "SPELLBOOK",
                     slotIndex = slot,
                     spellBank = petBank,
                     spellID = info.spellID,
                     name = info.name or "",
                     subName = info.subName or PET or "Pet",
                     icon = info.iconID,
                  })
               end
            end
         end
      end
   elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
      local numTabs = GetNumSpellTabs() or 0
      for tab = 1, numTabs do
         local tabName, _, offset, numSlots = GetSpellTabInfo(tab)
         for slot = (offset or 0) + 1, (offset or 0) + (numSlots or 0) do
            local itemType, actionID = GetSpellBookItemInfo(slot, "spell")
            if (itemType == "SPELL" or itemType == "FLYOUT") and not IsPassiveSpell(slot, "spell") then
               local name, subName = GetSpellBookItemName(slot, "spell")
               local icon = GetSpellBookItemTexture(slot, "spell")
               local key = tostring(itemType) .. ":" .. tostring(actionID or slot)
               if not seenSpell[key] then
                  seenSpell[key] = true
                  table.insert(list, {
                     kind = "SPELL",
                     spellID = actionID,
                     name = name or "",
                     subName = subName or tabName or "",
                     icon = icon,
                  })
               end
            end
         end
      end
   end

   return list
end

local function CollectItems()
   local list = {}
   local seen = {}

   local function TryAddItem(itemID, iconOverride, subLabel)
      if not itemID or seen[itemID] then return end
      local spellName = C_Item and C_Item.GetItemSpell and C_Item.GetItemSpell(itemID)
      if not spellName then return end
      seen[itemID] = true
      local itemName, _, _, _, _, _, _, _, _, itemIcon = C_Item.GetItemInfo(itemID)
      local count = C_Item.GetItemCount and C_Item.GetItemCount(itemID) or 0
      table.insert(list, {
         kind = "ITEM",
         itemID = itemID,
         name = itemName or ("Item " .. itemID),
         subName = subLabel or "",
         icon = iconOverride or itemIcon or 134400,
         count = count,
      })
   end

   -- Equipped on-use gear (trinkets, rings, engineering tinkers, etc.)
   for invSlot = 1, 19 do
      local itemID = GetInventoryItemID and GetInventoryItemID("player", invSlot)
      if itemID then
         local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", invSlot)
         TryAddItem(itemID, tex, EQUIPPED or "Equipped")
      end
   end

   -- Usable bag items
   local maxBag = NUM_BAG_SLOTS or 4
   for bag = 0, maxBag do
      local numSlots = C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag) or 0
      for slot = 1, numSlots do
         local info = C_Container.GetContainerItemInfo(bag, slot)
         if info and info.itemID then
            TryAddItem(info.itemID, info.iconFileID, "")
         end
      end
   end

   return list
end

local function CollectMacros()
   local list = {}
   if not GetNumMacros or not GetMacroInfo then return list end

   local numGlobal, numChar = GetNumMacros()
   local maxGlobal = MAX_ACCOUNT_MACROS or 120

   for i = 1, (numGlobal or 0) do
      local name, icon, body = GetMacroInfo(i)
      if name then
         table.insert(list, {
            kind = "MACRO",
            macroIndex = i,
            name = name,
            subName = GENERAL_MACROS or "General",
            icon = icon or 134400,
            body = body or "",
         })
      end
   end

   for i = maxGlobal + 1, maxGlobal + (numChar or 0) do
      local name, icon, body = GetMacroInfo(i)
      if name then
         table.insert(list, {
            kind = "MACRO",
            macroIndex = i,
            name = name,
            subName = CHARACTER_SPECIFIC_MACROS or "Character",
            icon = icon or 134400,
            body = body or "",
         })
      end
   end

   return list
end

local function CollectEquipmentSets()
   local list = {}
   if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then
      return list
   end
   local ids = C_EquipmentSet.GetEquipmentSetIDs() or {}
   for _, setID in ipairs(ids) do
      local name, icon = C_EquipmentSet.GetEquipmentSetInfo(setID)
      if name then
         table.insert(list, {
            kind = "EQUIP",
            setID = setID,
            name = name,
            subName = EQUIPMENT_MANAGER or "Equipment Set",
            icon = icon or 134400,
         })
      end
   end
   return list
end

local function CollectMounts()
   local list = {}
   if not (C_MountJournal and C_MountJournal.GetMountIDs) then
      return list
   end

   -- Summon Random Favorite Mount first (if known)
   if C_Spell and C_Spell.GetSpellInfo then
      local rInfo = C_Spell.GetSpellInfo(RANDOM_FAVORITE_MOUNT_SPELL_ID)
      if rInfo then
         table.insert(list, {
            kind = "SPELL",
            spellID = RANDOM_FAVORITE_MOUNT_SPELL_ID,
            isRandomMount = true,
            name = rInfo.name or "Summon Random Favorite Mount",
            subName = FAVORITES or "Favorites",
            icon = rInfo.iconID or 134400,
         })
      end
   end

   local favorites = {}
   local others = {}
   local mountIDs = C_MountJournal.GetMountIDs() or {}
   for _, mountID in ipairs(mountIDs) do
      local name, spellID, icon, _, isUsable, _, isFavorite, _, _, shouldHideOnChar, isCollected =
         C_MountJournal.GetMountInfoByID(mountID)
      if isCollected and not shouldHideOnChar and spellID and name then
         local entry = {
            kind = "SPELL",
            spellID = spellID,
            mountID = mountID,
            name = name,
            subName = isFavorite and (FAVORITES or "Favorite") or (MOUNTS or "Mount"),
            icon = icon or 134400,
         }
         if isFavorite then
            table.insert(favorites, entry)
         elseif #others < MAX_FALLBACK_MOUNTS and isUsable then
            table.insert(others, entry)
         end
      end
   end

   local source = #favorites > 0 and favorites or others
   table.sort(source, function(a, b) return a.name < b.name end)
   for _, entry in ipairs(source) do
      table.insert(list, entry)
   end

   return list
end

local COLLECTORS = {
   SPELLS = CollectSpells,
   ITEMS  = CollectItems,
   MACROS = CollectMacros,
   SETS   = CollectEquipmentSets,
   MOUNTS = CollectMounts,
}

-------------------------------------------------------------------------------
-- Live Action Bar Matching & Button Flash
-------------------------------------------------------------------------------

local MAX_ACTION_SLOTS = 180
local RANDOM_MOUNT_ID = 0xFFFFFFF

local function AddSpellKeys(spellID, out)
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

local function MatchMacroSlotIndices(slot, id, subType, out)
   -- Direct macro index (when GetActionInfo returns macroIndex with no subType)
   if (not subType or subType == "") and type(id) == "number" and GetMacroInfo and GetMacroInfo(id) then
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

   local numGlobal, numChar = GetNumMacros()
   local maxGlobal = MAX_ACCOUNT_MACROS or 120
   local nameMatches = {}

   local function CheckRange(first, last)
      for idx = first, last do
         local name, icon = GetMacroInfo(idx)
         if name == macroName then
            table.insert(nameMatches, { idx = idx, icon = icon })
         end
      end
   end

   CheckRange(1, numGlobal or 0)
   CheckRange(maxGlobal + 1, maxGlobal + (numChar or 0))

   if #nameMatches == 1 then
      out["macroIdx:" .. nameMatches[1].idx] = true
      return
   end
   if #nameMatches == 0 then return end

   local narrowed = {}
   if subType == "spell" and id and GetMacroSpell then
      local targetKeys = {}
      AddSpellKeys(id, targetKeys)
      for _, m in ipairs(nameMatches) do
         local mSpell = GetMacroSpell(m.idx)
         if mSpell then
            local mKeys = {}
            AddSpellKeys(mSpell, mKeys)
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

local function AddSlotActionKeys(slot, out)
   if not slot or not HasAction(slot) then return end
   local actionType, id, subType = GetActionInfo(slot)
   if not actionType then return end

   if actionType == "spell" and id then
      AddSpellKeys(id, out)
      if id == RANDOM_FAVORITE_MOUNT_SPELL_ID then
         out["mount:random"] = true
      end
   elseif actionType == "flyout" and id then
      out["flyout:" .. id] = true
   elseif actionType == "item" and id then
      out["item:" .. id] = true
   elseif actionType == "macro" then
      MatchMacroSlotIndices(slot, id, subType, out)
   elseif actionType == "equipmentset" and id then
      out["equip:" .. tostring(id)] = true
   elseif actionType == "summonmount" and id then
      if id == RANDOM_MOUNT_ID then
         out["mount:random"] = true
         out["spell:" .. RANDOM_FAVORITE_MOUNT_SPELL_ID] = true
      else
         out["mount:" .. id] = true
         if C_MountJournal and C_MountJournal.GetMountInfoByID then
            local _, spellID = C_MountJournal.GetMountInfoByID(id)
            if spellID then
               AddSpellKeys(spellID, out)
            end
         end
      end
   end
end

local function GetEntryMatchKeys(entry)
   local keys = {}
   if not entry then return keys end

   if entry.kind == "SPELLBOOK" then
      if entry.isFlyout and entry.actionID then
         keys["flyout:" .. entry.actionID] = true
      end
      if entry.spellID then
         AddSpellKeys(entry.spellID, keys)
      end
   elseif entry.kind == "SPELL" then
      if entry.isRandomMount then
         keys["mount:random"] = true
      end
      if entry.mountID then
         keys["mount:" .. entry.mountID] = true
      end
      if entry.spellID then
         AddSpellKeys(entry.spellID, keys)
      end
   elseif entry.kind == "ITEM" and entry.itemID then
      keys["item:" .. entry.itemID] = true
   elseif entry.kind == "MACRO" then
      if entry.macroIndex then
         keys["macroIdx:" .. entry.macroIndex] = true
      end
   elseif entry.kind == "EQUIP" and entry.name then
      keys["equip:" .. entry.name] = true
   end

   return keys
end

local function GetHotbarButtonSlot(button)
   if not button then return nil end
   local slot = button:GetAttribute("action")
   if slot then return slot end
   local page = tonumber(button:GetAttribute("actionpage"))
   local idx = button.slotIndex or tonumber(button:GetAttribute("slotIndex"))
   if page and idx then
      return idx + ((page - 1) * 12)
   end
   return nil
end

function EditPalette:EnsureHotbarButtons()
   if self.hotbarButtons then return end
   self.hotbarButtons = {}
   if addon.Crosshotbar and addon.Crosshotbar.RegisterHotbarButtons then
      addon.Crosshotbar:RegisterHotbarButtons(function(btn)
         table.insert(self.hotbarButtons, btn)
      end)
   end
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

function EditPalette:HideBarFlashes()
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

function EditPalette:UpdateBarFlash(entry)
   self:HideBarFlashes()
   if not self.isOpen or not entry or InCombatLockdown() then
      return
   end

   local entryKeys = GetEntryMatchKeys(entry)
   if not next(entryKeys) then return end

   self:EnsureHotbarButtons()
   local slotKeys = {}

   for _, btn in ipairs(self.hotbarButtons) do
      if btn and btn:IsVisible() then
         local slot = GetHotbarButtonSlot(btn)
         if slot then
            wipe(slotKeys)
            AddSlotActionKeys(slot, slotKeys)
            local matched = false
            for k in pairs(entryKeys) do
               if slotKeys[k] then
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

function EditPalette:RefreshBoundActions()
   wipe(self.boundKeys)
   for slot = 1, MAX_ACTION_SLOTS do
      AddSlotActionKeys(slot, self.boundKeys)
   end
end

function EditPalette:IsEntryBound(entry)
   local keys = GetEntryMatchKeys(entry)
   for k in pairs(keys) do
      if self.boundKeys[k] then
         return true
      end
   end
   return false
end

function EditPalette:UpdateBoundVisuals()
   local count = #self.items
   for i = 1, count do
      local cell = self.cellPool[i]
      local entry = self.items[i]
      if cell and cell.BoundBorder and entry then
         cell.BoundBorder:SetShown(self:IsEntryBound(entry))
      end
   end
end

function EditPalette:ScheduleBoundRefresh()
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
-- UI Construction (Attached to WXHBCrosshotbarBindingInfoFrame)
-------------------------------------------------------------------------------

function EditPalette:EnsureUI()
   if self.initialized then return true end
   local infoFrame = WXHBCrosshotbarBindingInfoFrame
   if not infoFrame then return false end
   self.infoFrame = infoFrame

   local container = CreateFrame("Frame", ADDON .. "EditPaletteContainer", infoFrame)
   container:SetPoint("TOPLEFT", infoFrame, "TOPLEFT", 16, -172)
   container:SetPoint("BOTTOMRIGHT", infoFrame, "BOTTOMRIGHT", -16, 42)
   container:Hide()
   self.container = container

   local topDiv = CreateFrame("Frame", nil, container, "CrossHotbarDividerTemplate")
   topDiv:SetPoint("TOPLEFT", container, "TOPLEFT", 4, 0)
   topDiv:SetPoint("TOPRIGHT", container, "TOPRIGHT", -4, 0)

   -- Category tab bar
   local tabBar = CreateFrame("Frame", nil, container)
   tabBar:SetHeight(26)
   tabBar:SetPoint("TOPLEFT", container, "TOPLEFT", 4, -6)
   tabBar:SetPoint("TOPRIGHT", container, "TOPRIGHT", -4, -6)
   self.tabBar = tabBar

   local tabWidth = math.floor((EXPANDED_WIDTH - 40 - ((#TABS - 1) * 4)) / #TABS)
   for idx, tab in ipairs(TABS) do
      local btn = CreateFrame("Button", nil, tabBar, "BackdropTemplate")
      btn:SetSize(tabWidth, 24)
      if idx == 1 then
         btn:SetPoint("LEFT", tabBar, "LEFT", 0, 0)
      else
         btn:SetPoint("LEFT", self.tabButtons[idx - 1], "RIGHT", 4, 0)
      end
      btn:SetBackdrop({
         bgFile = "Interface\\Buttons\\WHITE8X8",
         edgeFile = "Interface\\Buttons\\WHITE8X8",
         edgeSize = 1,
      })
      btn:SetBackdropColor(0.11, 0.12, 0.15, 0.90)
      btn:SetBackdropBorderColor(0.30, 0.32, 0.38, 0.65)

      local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      label:SetPoint("CENTER")
      label:SetText(locale[tab.labelKey] or tab.id)
      btn.Label = label

      local underline = btn:CreateTexture(nil, "OVERLAY")
      underline:SetHeight(2)
      underline:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
      underline:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
      underline:SetColorTexture(0.95, 0.80, 0.30, 1)
      underline:Hide()
      btn.Underline = underline

      btn:SetScript("OnClick", function()
         self:SelectTab(idx)
      end)
      self.tabButtons[idx] = btn
   end

   -- Scrollable icon grid
   local gridBg = CreateFrame("Frame", nil, container, "BackdropTemplate")
   gridBg:SetPoint("TOPLEFT", tabBar, "BOTTOMLEFT", 0, -6)
   gridBg:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -4, 24)
   gridBg:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
   })
   gridBg:SetBackdropColor(0.05, 0.06, 0.08, 0.85)
   gridBg:SetBackdropBorderColor(0.28, 0.30, 0.36, 0.60)
   self.gridBg = gridBg

   local scrollFrame = CreateFrame("ScrollFrame", ADDON .. "EditPaletteScrollFrame", gridBg, "UIPanelScrollFrameTemplate")
   scrollFrame:SetPoint("TOPLEFT", gridBg, "TOPLEFT", 4, -4)
   scrollFrame:SetPoint("BOTTOMRIGHT", gridBg, "BOTTOMRIGHT", -26, 4)
   self.scrollFrame = scrollFrame

   local scrollChild = CreateFrame("Frame", nil, scrollFrame)
   scrollChild:SetWidth(COLS * CELL_STEP + GRID_PAD_X * 2)
   scrollChild:SetHeight(100)
   scrollFrame:SetScrollChild(scrollChild)
   self.scrollChild = scrollChild

   local emptyText = gridBg:CreateFontString(nil, "OVERLAY", "GameFontDisable")
   emptyText:SetPoint("CENTER")
   emptyText:SetText(locale.WXHB_EDIT_PALETTE_EMPTY)
   emptyText:Hide()
   self.emptyText = emptyText

   -- Focused cell highlight frame (warm gold border matching CrossHotbar style)
   local focusFrame = CreateFrame("Frame", nil, scrollChild, "BackdropTemplate")
   focusFrame:SetSize(CELL_SIZE + 4, CELL_SIZE + 4)
   focusFrame:SetFrameLevel(scrollChild:GetFrameLevel() + 10)
   focusFrame:SetBackdrop({
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 2,
   })
   focusFrame:SetBackdropBorderColor(0.95, 0.80, 0.30, 1)
   local glow = focusFrame:CreateTexture(nil, "OVERLAY")
   glow:SetAllPoints(focusFrame)
   glow:SetColorTexture(0.95, 0.80, 0.30, 0.14)
   focusFrame:Hide()
   self.focusFrame = focusFrame

   -- Selected item name bar at bottom of palette
   local statusText = container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
   statusText:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 6, 4)
   statusText:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -6, 4)
   statusText:SetJustifyH("LEFT")
   statusText:SetWordWrap(false)
   self.statusText = statusText

   -- Event frame active only while palette is open (keeps bound outlines & flashes live)
   local eventFrame = CreateFrame("Frame", ADDON .. "EditPaletteEventFrame", UIParent)
   eventFrame:SetScript("OnEvent", function(_, event)
      if event == "PLAYER_REGEN_DISABLED" then
         self:HideBarFlashes()
      else
         self:ScheduleBoundRefresh()
      end
   end)
   self.eventFrame = eventFrame

   if addon.Crosshotbar and addon.Crosshotbar.UpdatePageStatus then
      hooksecurefunc(addon.Crosshotbar, "UpdatePageStatus", function()
         if self.isOpen then
            self:ScheduleBoundRefresh()
         end
      end)
   end

   self.initialized = true
   return true
end

function EditPalette:AcquireCell(index)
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

   cell:SetScript("OnEnter", function(btn)
      if btn.paletteIdx then
         self.focusIndex = btn.paletteIdx
         self:UpdateFocus()
      end
   end)
   cell:SetScript("OnClick", function(btn)
      if btn.paletteIdx then
         self.focusIndex = btn.paletteIdx
         self:UpdateFocus()
         self:PickFocused()
      end
   end)

   self.cellPool[index] = cell
   return cell
end

-------------------------------------------------------------------------------
-- Layout & Panel Expansion
-------------------------------------------------------------------------------

function EditPalette:ApplyPanelLayout(expanded)
   local infoFrame = self.infoFrame or WXHBCrosshotbarBindingInfoFrame
   if not infoFrame then return end

   infoFrame.paletteOpen = expanded and true or false
   infoFrame:ClearAllPoints()
   if expanded then
      infoFrame:SetSize(EXPANDED_WIDTH, EXPANDED_HEIGHT)
      infoFrame:SetPoint("CENTER", 0, 95)

      infoFrame.BindInstructionText:SetFontObject(GameFontNormalLarge)
      infoFrame.BindInstructionText:SetTextColor(1, 1, 1)
      infoFrame.BindInstructionText:SetWordWrap(true)
      infoFrame.BindInstructionText:SetMaxLines(2)
      infoFrame.BindInstructionText:ClearAllPoints()
      infoFrame.BindInstructionText:SetPoint("TOPLEFT", infoFrame, "TOPLEFT", 22, -48)
      infoFrame.BindInstructionText:SetPoint("TOPRIGHT", infoFrame, "TOPRIGHT", -22, -48)
      infoFrame.BindInstructionText:SetJustifyH("CENTER")
      local curText = infoFrame.BindInstructionText:GetText()
      if curText and curText ~= "" then
         infoFrame.BindInstructionText:SetText(curText:gsub("\n", " "))
      end

      infoFrame.ActionName:SetFontObject(GameFontNormalLarge2)
      infoFrame.ActionName:SetWordWrap(false)
      infoFrame.ActionName:SetMaxLines(1)
      infoFrame.ActionName:ClearAllPoints()
      infoFrame.ActionName:SetPoint("TOPLEFT", infoFrame, "TOPLEFT", 22, -90)
      infoFrame.ActionName:SetPoint("TOPRIGHT", infoFrame, "TOPRIGHT", -22, -90)
      infoFrame.ActionName:SetJustifyH("CENTER")

      infoFrame.ActionIcon:SetSize(CELL_SIZE, CELL_SIZE)
      infoFrame.ActionIcon:ClearAllPoints()
      infoFrame.ActionIcon:SetPoint("TOP", infoFrame.ActionName, "BOTTOM", 0, -6)
   else
      infoFrame:SetSize(COMPACT_WIDTH, COMPACT_HEIGHT)
      infoFrame:SetPoint("CENTER", 0, 75)

      infoFrame.BindInstructionText:SetFontObject(GameFontNormalLarge)
      infoFrame.BindInstructionText:SetTextColor(1, 1, 1)
      infoFrame.BindInstructionText:SetWordWrap(true)
      infoFrame.BindInstructionText:SetMaxLines(0)
      infoFrame.BindInstructionText:ClearAllPoints()
      infoFrame.BindInstructionText:SetPoint("TOP", infoFrame, "TOP", 0, -50)
      infoFrame.BindInstructionText:SetJustifyH("CENTER")

      infoFrame.ActionName:SetFontObject(GameFontNormalLarge2)
      infoFrame.ActionName:SetWordWrap(true)
      infoFrame.ActionName:SetMaxLines(0)
      infoFrame.ActionName:ClearAllPoints()
      infoFrame.ActionName:SetPoint("CENTER", infoFrame, "CENTER", 0, 8)
      infoFrame.ActionName:SetJustifyH("CENTER")

      infoFrame.ActionIcon:SetSize(40, 40)
      infoFrame.ActionIcon:ClearAllPoints()
      infoFrame.ActionIcon:SetPoint("TOP", infoFrame.ActionName, "BOTTOM", 0, -8)
   end
end

-------------------------------------------------------------------------------
-- Tab / Grid Refresh & Navigation
-------------------------------------------------------------------------------

function EditPalette:UpdateTabVisuals()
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

function EditPalette:ShowEntryTooltip(entry)
   local infoFrame = self.infoFrame or WXHBCrosshotbarBindingInfoFrame
   local tooltip = infoFrame and infoFrame.ActionTooltip
   if not tooltip then return end

   if not entry then
      tooltip:Hide()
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
   elseif entry.kind == "MACRO" then
      tooltip:SetText(entry.name or "", 1, 0.82, 0)
      if entry.body and entry.body ~= "" then
         tooltip:AddLine(entry.body, 0.85, 0.85, 0.85, true)
      end
   else
      tooltip:SetText(entry.name or "", 1, 1, 1)
   end

   tooltip:Show()
   tooltip:ClearAllPoints()
   tooltip:SetPoint("TOPLEFT", infoFrame, "TOPRIGHT", 10, -40)
end

function EditPalette:UpdateFocus()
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

   -- Auto-scroll ScrollFrame to keep focused row visible
   local rowIdx = math.floor((self.focusIndex - 1) / COLS)
   local rowTop = GRID_PAD_Y + rowIdx * CELL_STEP
   local rowBottom = rowTop + CELL_SIZE
   local curScroll = self.scrollFrame:GetVerticalScroll() or 0
   local viewHeight = self.scrollFrame:GetHeight() or 200
   local maxScroll = self.scrollFrame:GetVerticalScrollRange() or 0

   if rowTop < curScroll + GRID_PAD_Y then
      self.scrollFrame:SetVerticalScroll(math.max(0, rowTop - GRID_PAD_Y))
   elseif rowBottom > curScroll + viewHeight - GRID_PAD_Y then
      self.scrollFrame:SetVerticalScroll(math.min(maxScroll, rowBottom - viewHeight + GRID_PAD_Y))
   end

   local nameStr = "|cffffd200" .. (entry.name or "") .. "|r"
   if entry.subName and entry.subName ~= "" then
      nameStr = nameStr .. "  |cff999999(" .. entry.subName .. ")|r"
   end
   self.statusText:SetText(nameStr)
   self:ShowEntryTooltip(entry)
   self:UpdateBarFlash(entry)
end

function EditPalette:RebuildGrid()
   local tab = TABS[self.tabIndex] or TABS[1]
   local collector = COLLECTORS[tab.id]
   self.items = collector and collector() or {}
   self:RefreshBoundActions()

   local count = #self.items
   for i = 1, count do
      local entry = self.items[i]
      local cell = self:AcquireCell(i)
      local row = math.floor((i - 1) / COLS)
      local col = (i - 1) % COLS
      cell:ClearAllPoints()
      cell:SetPoint("TOPLEFT", self.scrollChild, "TOPLEFT", GRID_PAD_X + col * CELL_STEP, -(GRID_PAD_Y + row * CELL_STEP))
      cell.paletteIdx = i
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

   for i = count + 1, #self.cellPool do
      self.cellPool[i].paletteIdx = nil
      self.cellPool[i].BoundBorder:Hide()
      self.cellPool[i]:Hide()
   end

   local rows = math.max(1, math.ceil(count / COLS))
   self.scrollChild:SetHeight(GRID_PAD_Y * 2 + rows * CELL_STEP)
   self.scrollFrame:SetVerticalScroll(0)
   self.emptyText:SetShown(count == 0)

   self.focusIndex = 1
   self:UpdateTabVisuals()
   self:UpdateFocus()
end

function EditPalette:SelectTab(idx)
   self.tabIndex = ((idx - 1) % #TABS) + 1
   if self.isOpen then
      if addon.GamePad and addon.GamePad.GPPlaySound then
         addon.GamePad:GPPlaySound(1115)
      end
      self:RebuildGrid()
   end
end

function EditPalette:CycleTab(delta)
   self:SelectTab((self.tabIndex or 1) + (delta or 1))
end

function EditPalette:Move(dx, dy)
   if not self.isOpen then return end
   local count = #self.items
   if count == 0 then return end

   local idx = self.focusIndex or 1
   local row = math.floor((idx - 1) / COLS)
   local col = (idx - 1) % COLS
   local totalRows = math.ceil(count / COLS)

   if dy ~= 0 then
      row = (row + dy) % totalRows
      local nextIdx = row * COLS + col + 1
      if nextIdx > count then
         nextIdx = count
      end
      self.focusIndex = nextIdx
   elseif dx ~= 0 then
      local nextIdx = idx + dx
      if nextIdx < 1 then
         nextIdx = count
      elseif nextIdx > count then
         nextIdx = 1
      end
      self.focusIndex = nextIdx
   end

   self:UpdateFocus()
end

function EditPalette:PickFocused()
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
   end
end

-------------------------------------------------------------------------------
-- Open / Close / Toggle
-------------------------------------------------------------------------------

function EditPalette:SetOpen(open, silent)
   open = open and true or false
   if open then
      if InCombatLockdown() then return end
      if not (addon.GamePad and addon.GamePad:GetAttribute("EditMode")) then
         return
      end
   end

   if not self:EnsureUI() then return end
   if self.isOpen == open then return end

   self.isOpen = open
   self:ApplyPanelLayout(open)

   if open then
      if self.eventFrame then
         self.eventFrame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
         self.eventFrame:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
         self.eventFrame:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
         self.eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
      end
      self.container:Show()
      self:RebuildGrid()
      if not silent and addon.GamePad and addon.GamePad.GPPlaySound then
         addon.GamePad:GPPlaySound(1115)
      end
   else
      if self.eventFrame then
         self.eventFrame:UnregisterAllEvents()
      end
      self:HideBarFlashes()
      self.container:Hide()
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
      if WXHBCrosshotbarBindingInfoFrame then
         WXHBCrosshotbarBindingInfoFrame:UpdateFooterLegend()
      end
   end
end

function EditPalette:Toggle()
   self:SetOpen(not self.isOpen)
end

function EditPalette:IsOpen()
   return self.isOpen and true or false
end
