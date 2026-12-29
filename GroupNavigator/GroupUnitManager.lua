local _, addon = ...

local UnitManager = {}
addon.GroupUnitManager = UnitManager

-------------------------------------------------------------------------------
-- Safe Unit Helpers
-------------------------------------------------------------------------------

function UnitManager.GetUnitGUID(unit)
   if not unit or not UnitExists(unit) then return nil end
   local guid = UnitGUID(unit)
   if issecretvalue and issecretvalue(guid) then
      return nil
   end
   return guid
end

function UnitManager.IsUnit(unit1, unit2)
   if not unit1 or not unit2 then return false end
   local isSame = UnitIsUnit(unit1, unit2)
   if issecretvalue and issecretvalue(isSame) then
      return false
   end
   return isSame and true or false
end

-------------------------------------------------------------------------------
-- Unit Frame Collectors (OOC; used by Refresh)
-------------------------------------------------------------------------------

-- begin: Collectors
local RAID_GROUP_PREFIXES = {
   {"Grid2LayoutHeader", "UnitButton"},
   {"ElvUF_Raid1Group", "UnitButton"},
   {"ElvUF_Raid2Group", "UnitButton"},
   {"ElvUF_Raid3Group", "UnitButton"},
   {"ERFGroupHeader", "UnitButton"},
   {"DandersRaidGroup", "HeaderUnitButton"},
   {"CellRaidFrameHeader", "UnitButton"},
   {"CompactRaidGroup", "Member"},
}

local FLAT_RAID_PREFIXES = {
   "ERFFlatHeaderUnitButton",
   "SUFHeaderraidUnitButton",
}

local PARTY_PREFIXES = {
   "Grid2LayoutHeader1UnitButton",
   "ElvUF_PartyGroup1UnitButton",
   "ERFPartyHeaderUnitButton",
   "ERFGroupHeader1UnitButton",
   "ERFFlatHeaderUnitButton",
   "EQOLUFPartyHeaderUnitButton",
   "SUFHeaderpartyUnitButton",
   "CellPartyFrameHeaderUnitButton",
   "CompactPartyFrameMember",
}

local PARTY_SELF_FRAMES = {
   ERFPartyHeaderUnitButton = "ERFPartySelfButton",
}

local function CompareByCoords(a, b)
   if math.abs(a.x - b.x) > 10 then
      return a.x < b.x
   end
   return a.y > b.y
end

local function CompareByYDesc(a, b)
   return a.y > b.y
end

local Collectors = {}

-- Verify a frame is actually rendered on screen (rejects Blizzard raid frames
-- hidden via tiny scale, e.g. Grid2 setting scale=0.001, where IsVisible() stays true).
function Collectors.IsVisibleOnScreen(frame)
   if not frame or not frame:IsVisible() then
      return false
   end
   local w = frame:GetWidth() or 0
   local h = frame:GetHeight() or 0
   local s = frame:GetEffectiveScale() or 1
   return (w * s) >= 2 and (h * s) >= 2
end

function Collectors.RegisterFrameRef(ctx, key, frame)
   ctx.units[key] = frame
   ctx.activeFrames[frame] = true
   SecureHandlerSetFrameRef(ctx.nav, key, frame)
   if not ctx.playerFrame then
      local u = frame:GetAttribute("unit")
      if u and UnitExists(u) and UnitManager.IsUnit(u, "player") then
         ctx.playerFrame = frame
         ctx.nav:SetAttribute("player_id", u)
         SecureHandlerSetFrameRef(ctx.nav, "player_frame", frame)
      end
   end
end

function Collectors.GroupByCoords(ctx, candidates)
   table.sort(candidates, CompareByCoords)

   local columns = {}
   for _, item in ipairs(candidates) do
      local placed = false
      for _, col in ipairs(columns) do
         if math.abs(col.x - item.x) <= 10 then
            table.insert(col.items, item)
            placed = true
            break
         end
      end
      if not placed then
         table.insert(columns, { x = item.x, items = { item } })
      end
   end

   local maxI = #columns
   local maxJ = 0
   for i, col in ipairs(columns) do
      table.sort(col.items, CompareByYDesc)
      ctx.nav:SetAttribute("group_count_" .. i, #col.items)
      if #col.items > maxJ then
         maxJ = #col.items
      end
      for j, item in ipairs(col.items) do
         Collectors.RegisterFrameRef(ctx, i .. "_" .. j, item.frame)
      end
   end
   return maxI, maxJ
end

function Collectors.CollectFlushFrames(ctx)
   if not Collectors.IsVisibleOnScreen(CompactRaidFrameContainer)
      or CompactRaidFrameContainer.groupMode ~= "flush"
      or not CompactRaidFrameContainer.flowFrames
   then
      return false
   end

   local hasUnits = false
   local maxPerLine = CompactRaidFrameContainer.flowMaxPerLine or 5
   local i, j = 1, 1
   local maxI, maxJ = 0, 0
   for _, frame in ipairs(CompactRaidFrameContainer.flowFrames) do
      if frame and frame.GetAttribute and (frame.unit or frame:GetAttribute("unit")) then
         if Collectors.IsVisibleOnScreen(frame) then
            hasUnits = true
         end
         if maxI < i then maxI = i end
         if maxJ < j then maxJ = j end
         Collectors.RegisterFrameRef(ctx, i .. "_" .. j, frame)
         ctx.nav:SetAttribute("group_count_" .. i, j)
         j = j + 1
         if j > maxPerLine then
            i = i + 1
            j = 1
         end
      end
   end

   if hasUnits then
      ctx.nav:SetAttribute("max_group", maxI)
      ctx.nav:SetAttribute("max_unit", maxJ)
      return true
   end

   ctx.units = {}
   ctx.nav.units = ctx.units
   ctx.activeFrames = {}
   return false
end

function Collectors.CollectRaidFrames(ctx)
   for _, prefix in ipairs(RAID_GROUP_PREFIXES) do
      local foundVisible = false
      for i = 1, 8 do
         for j = 1, 5 do
            local frame = _G[prefix[1] .. i .. prefix[2] .. j]
            if Collectors.IsVisibleOnScreen(frame) and frame:GetAttribute("unit") then
               foundVisible = true
               break
            end
         end
         if foundVisible then break end
      end

      if foundVisible then
         for i = 1, 8 do
            local colCount = 0
            for j = 1, 5 do
               local frame = _G[prefix[1] .. i .. prefix[2] .. j]
               if frame then
                  colCount = colCount + 1
                  Collectors.RegisterFrameRef(ctx, i .. "_" .. colCount, frame)
               end
            end
            ctx.nav:SetAttribute("group_count_" .. i, colCount)
         end
         ctx.nav:SetAttribute("max_group", 8)
         ctx.nav:SetAttribute("max_unit", 5)
         return true
      end
   end

   for _, prefix in ipairs(FLAT_RAID_PREFIXES) do
      local visibleCandidates = {}
      local unpositionedHidden = {}
      for idx = 1, 40 do
         local frame = _G[prefix .. idx]
         if frame then
            local left, top = frame:GetLeft(), frame:GetTop()
            if Collectors.IsVisibleOnScreen(frame) and frame:GetAttribute("unit")
               and left and top
            then
               table.insert(visibleCandidates, {
                  frame = frame,
                  x = math.floor(left + 0.5),
                  y = math.floor(top + 0.5),
               })
            elseif not frame:IsVisible() then
               table.insert(unpositionedHidden, frame)
            end
         end
      end
      if #visibleCandidates > 0 then
         local maxI, maxJ = Collectors.GroupByCoords(ctx, visibleCandidates)
         if #unpositionedHidden > 0 then
            local nextCol = maxI + 1
            for j, frame in ipairs(unpositionedHidden) do
               Collectors.RegisterFrameRef(ctx, nextCol .. "_" .. j, frame)
            end
            ctx.nav:SetAttribute("group_count_" .. nextCol, #unpositionedHidden)
            maxI = nextCol
            if #unpositionedHidden > maxJ then
               maxJ = #unpositionedHidden
            end
         end
         ctx.nav:SetAttribute("max_group", maxI)
         ctx.nav:SetAttribute("max_unit", maxJ)
         return true
      end
   end

   return false
end

function Collectors.CollectPartyFrames(ctx, inParty)
   local chosenPrefix = nil
   local usePartyFrame = false

   if inParty then
      for _, prefix in ipairs(PARTY_PREFIXES) do
         local selfName = PARTY_SELF_FRAMES[prefix]
         local selfFrame = selfName and _G[selfName]
         if Collectors.IsVisibleOnScreen(selfFrame) and selfFrame:GetAttribute("unit") then
            chosenPrefix = prefix
            break
         end
         for j = 1, 5 do
            local frame = _G[prefix .. j]
            if Collectors.IsVisibleOnScreen(frame) and frame:GetAttribute("unit") then
               chosenPrefix = prefix
               break
            end
         end
         if chosenPrefix then break end
      end

      if not chosenPrefix and Collectors.IsVisibleOnScreen(PartyFrame) then
         for j = 1, 4 do
            local memberFrame = PartyFrame["MemberFrame" .. j]
            if Collectors.IsVisibleOnScreen(memberFrame)
               and memberFrame:GetAttribute("unit")
            then
               usePartyFrame = true
               break
            end
         end
      end
   else
      -- Solo pre-registration so a 5-man created mid-combat is immediately navigable
      for _, prefix in ipairs(PARTY_PREFIXES) do
         local selfName = PARTY_SELF_FRAMES[prefix]
         if prefix ~= "CompactPartyFrameMember"
            and (_G[prefix .. 1] or (selfName and _G[selfName]))
         then
            chosenPrefix = prefix
            break
         end
      end

      if not chosenPrefix then
         local useCompact = (
            EditModeManagerFrame
            and EditModeManagerFrame.UseRaidStylePartyFrames
            and EditModeManagerFrame:UseRaidStylePartyFrames()
         ) or (GetCVarBool and GetCVarBool("useCompactPartyFrames"))
         if useCompact and _G["CompactPartyFrameMember1"] then
            chosenPrefix = "CompactPartyFrameMember"
         elseif PartyFrame and PartyFrame.MemberFrame1 then
            usePartyFrame = true
         end
      end
   end

   if chosenPrefix then
      local selfName = PARTY_SELF_FRAMES[chosenPrefix]
      local selfFrame = selfName and _G[selfName]
      local maxCount = 0
      if selfFrame then
         local visible = {}
         local hidden = {}
         local function addPartyCandidate(frame)
            if not frame then return end
            local left, top = frame:GetLeft(), frame:GetTop()
            if Collectors.IsVisibleOnScreen(frame) and left and top then
               table.insert(visible, {
                  frame = frame,
                  x = math.floor(left + 0.5),
                  y = math.floor(top + 0.5),
               })
            else
               table.insert(hidden, frame)
            end
         end
         addPartyCandidate(selfFrame)
         for j = 1, 5 do
            addPartyCandidate(_G[chosenPrefix .. j])
         end
         table.sort(visible, CompareByCoords)
         for _, item in ipairs(visible) do
            maxCount = maxCount + 1
            Collectors.RegisterFrameRef(ctx, "1_" .. maxCount, item.frame)
         end
         for _, frame in ipairs(hidden) do
            maxCount = maxCount + 1
            Collectors.RegisterFrameRef(ctx, "1_" .. maxCount, frame)
         end
      else
         for j = 1, 5 do
            local frame = _G[chosenPrefix .. j]
            if frame then
               maxCount = maxCount + 1
               Collectors.RegisterFrameRef(ctx, "1_" .. maxCount, frame)
            end
         end
      end
      ctx.nav:SetAttribute("group_count_1", maxCount)
      ctx.nav:SetAttribute("max_group", maxCount > 0 and 1 or 0)
      ctx.nav:SetAttribute("max_unit", maxCount)
      return true
   elseif usePartyFrame then
      local maxCount = 0
      for j = 1, 4 do
         local memberFrame = PartyFrame["MemberFrame" .. j]
         if memberFrame then
            maxCount = maxCount + 1
            Collectors.RegisterFrameRef(ctx, "1_" .. maxCount, memberFrame)
         end
      end
      ctx.nav:SetAttribute("group_count_1", maxCount)
      ctx.nav:SetAttribute("max_group", maxCount > 0 and 1 or 0)
      ctx.nav:SetAttribute("max_unit", maxCount)
      return true
   end

   return false
end

function Collectors.CheckFallbackFrame(frame, candidates, seenFrames, seenUnits)
   if not frame or seenFrames[frame] then return end
   seenFrames[frame] = true
   if not frame.GetAttribute or not Collectors.IsVisibleOnScreen(frame) then
      return
   end

   local unit = frame:GetAttribute("unit")
   if not unit
      or not (unit == "player" or unit:match("^party%d+$") or unit:match("^raid%d+$"))
   then
      return
   end

   local name = frame:GetName() or ""
   local lowerName = name:lower()
   if name:find("NamePlate") or name:find("Target") or name:find("Focus")
      or name:find("Tank") or name:find("Assist")
      or (lowerName:find("player")
         and not (lowerName:find("party") or lowerName:find("raid") or lowerName:find("group")))
   then
      return
   end

   local left, top = frame:GetLeft(), frame:GetTop()
   if left and top and frame:GetWidth() > 0 and frame:GetHeight() > 0 then
      if seenUnits[unit] then return end
      seenUnits[unit] = true
      table.insert(candidates, {
         frame = frame,
         x = math.floor(left + 0.5),
         y = math.floor(top + 0.5),
      })
   end
end

function Collectors.CollectFallbackFrames(ctx, allowSlowFallback)
   local candidates = {}
   local seenFrames = {}
   local seenUnits = {}

   if ClickCastFrames then
      for frame, enabled in pairs(ClickCastFrames) do
         if enabled then
            Collectors.CheckFallbackFrame(frame, candidates, seenFrames, seenUnits)
         end
      end
   end

   if #candidates == 0 then
      if allowSlowFallback then
         local frame = EnumerateFrames()
         while frame do
            if frame:IsProtected() and frame:IsObjectType("Button") then
               Collectors.CheckFallbackFrame(frame, candidates, seenFrames, seenUnits)
            end
            frame = EnumerateFrames(frame)
         end
         if #candidates > 0 then
            local discovered = {}
            for i, item in ipairs(candidates) do
               discovered[i] = item.frame
            end
            ctx.nav.discoveredFrames = discovered
         end
      elseif ctx.nav.discoveredFrames then
         for _, frame in ipairs(ctx.nav.discoveredFrames) do
            Collectors.CheckFallbackFrame(frame, candidates, seenFrames, seenUnits)
         end
      end
   end

   if #candidates > 0 then
      local maxI, maxJ = Collectors.GroupByCoords(ctx, candidates)
      ctx.nav:SetAttribute("max_group", maxI)
      ctx.nav:SetAttribute("max_unit", maxJ)
      return true
   end

   return false
end
-- end: Collectors

-------------------------------------------------------------------------------
-- Public Refresh Entry Point
-------------------------------------------------------------------------------

-- begin: Refresh helpers
local function SyncSoftTargetFrame(nav, isSolo, activeFrames)
   local softFrame = nav.SoftTargetFrame
   if isSolo then
      softFrame.trackedGUID = nil
      nav:SetAttribute("target_frame", nil)
      softFrame:Hide()
      return
   end

   if not softFrame:IsShown() then
      return
   end

   local trackedGUID = softFrame.trackedGUID
   local curUnit = nav:GetAttribute("unit")
   local movedFrame = nil
   local movedUnit = nil
   if trackedGUID then
      for _, frame in pairs(nav.units) do
         if frame and frame:IsVisible() then
            local u = frame:GetAttribute("unit")
            local guid = UnitManager.GetUnitGUID(u)
            if guid and guid == trackedGUID then
               movedFrame = frame
               movedUnit = u
               break
            end
         end
      end
   elseif curUnit and UnitExists(curUnit) then
      for _, frame in pairs(nav.units) do
         if frame and frame:IsVisible() then
            local u = frame:GetAttribute("unit")
            if u and UnitManager.IsUnit(curUnit, u) then
               movedFrame = frame
               movedUnit = u
               break
            end
         end
      end
   end

   if movedFrame then
      softFrame:ClearAllPoints()
      softFrame:SetPoint("TOPLEFT", movedFrame, "TOPLEFT", 0, 0)
      softFrame:SetPoint("BOTTOMRIGHT", movedFrame, "BOTTOMRIGHT", 0, 0)
      -- Store target_frame as a restricted FrameHandle (raw frames written via
      -- SetAttribute are returned as nil by HANDLE:GetAttribute in snippets).
      SecureHandlerSetFrameRef(nav, "synced_target_frame", movedFrame)
      nav:Execute([[
         local oldTarget = self:GetAttribute("target_frame")
         local newTarget = self:GetFrameRef("synced_target_frame")
         self:SetAttribute("target_frame", newTarget)
         if _hard_frame and _hard_frame == oldTarget then
            _hard_frame = newTarget
         end
      ]])
      nav:SetAttribute("unit", movedUnit)
      nav:UpdateSoftTargetHighlight(true)
      return
   end

   local _, anchorFrame = softFrame:GetPoint(1)
   if not anchorFrame or not activeFrames[anchorFrame] or not anchorFrame:IsVisible() then
      softFrame.trackedGUID = nil
      nav:SetAttribute("target_frame", nil)
      softFrame:Hide()
   else
      local u = anchorFrame:GetAttribute("unit")
      if not u or not UnitExists(u) then
         softFrame.trackedGUID = nil
         nav:SetAttribute("target_frame", nil)
         softFrame:Hide()
      else
         nav:SetAttribute("unit", u)
         nav:UpdateSoftTargetHighlight(true)
      end
   end
end
-- end: Refresh helpers

function UnitManager.Refresh(nav, allowSlowFallback)
   if InCombatLockdown() then return end

   nav.units = {}
   local inRaid = UnitInRaid("player") ~= nil
   local inParty = (not inRaid) and UnitInParty("player")
   local isSolo = (not inRaid) and (not inParty)

   if inRaid then
      nav:SetAttribute("group_vertical", nav.RaidIsVertical)
   else
      nav:SetAttribute("group_vertical", nav.PartyIsVertical)
   end

   local ctx = {
      nav = nav,
      units = nav.units,
      activeFrames = {},
      playerFrame = nil,
   }

   -- 1. Blizzard flush raid/party container
   local hasUnits = false
   if not isSolo then
      hasUnits = Collectors.CollectFlushFrames(ctx)
   end

   -- 2. Explicit grouped/flat unit frame prefixes
   if not hasUnits then
      if inRaid then
         hasUnits = Collectors.CollectRaidFrames(ctx)
      else
         hasUnits = Collectors.CollectPartyFrames(ctx, inParty)
      end
   end

   -- 3. Fallback for unknown unit frame addons when in group
   if not hasUnits and not isSolo then
      hasUnits = Collectors.CollectFallbackFrames(ctx, allowSlowFallback)
   end

   if not ctx.playerFrame then
      SecureHandlerSetFrameRef(nav, "player_frame", nav)
   end

   if not hasUnits then
      nav:SetAttribute("max_group", 0)
      nav:SetAttribute("max_unit", 0)
   end

   -- Sync SoftTargetFrame out of combat (follow swapped player by GUID, else keep slot if occupied)
   SyncSoftTargetFrame(nav, isSolo, ctx.activeFrames)
end
