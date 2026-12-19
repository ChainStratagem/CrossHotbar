local ADDON, addon = ...
local config = addon.Config

local GamePadButtonList = addon.GamePadButtonList
local GamePadModifierList = addon.GamePadModifierList

local ActionList = {
   {"UNITNAVUP", true},
   {"UNITNAVDOWN", true},
   {"UNITNAVLEFT", true},
   {"UNITNAVRIGHT", true}
}

addon:ActionListAdd("GamePadActions", "CATEGORY_UNIT_NAVIGATION", ActionList, "NONE")
addon:ActionListAdd("GamePadModifierActions", "CATEGORY_UNIT_NAVIGATION", ActionList, "NONE")
ActionList = addon:ActionListToTable(ActionList)

local PartyOrientationList = {
   {"VERTICAL", true},
   {"HORIZONTAL", true}
}

addon:ActionListAdd("PartyOrientation", "CATEGORY_UNIT_PARTYORIENTATION", PartyOrientationList)
PartyOrientationList = addon:ActionListToTable(PartyOrientationList)

local RaidOrientationList = {
   {"VERTICAL", true},
   {"HORIZONTAL", true}
}

addon:ActionListAdd("RaidOrientation", "CATEGORY_UNIT_RAIDORIENTATION", RaidOrientationList)
RaidOrientationList = addon:ActionListToTable(RaidOrientationList)

local function SafeUnitGUID(unit)
   if not unit or not UnitExists(unit) then return nil end
   local guid = UnitGUID(unit)
   if issecretvalue and issecretvalue(guid) then
      return nil
   end
   return guid
end

local function SafeUnitIsUnit(unit1, unit2)
   if not unit1 or not unit2 then return false end
   local isSame = UnitIsUnit(unit1, unit2)
   if issecretvalue and issecretvalue(isSame) then
      return false
   end
   return isSame and true or false
end

local GroupNavigatorMixin = {
   SoftTargetFrame = nil,
   ActiveBindings = {},
   PartyIsVertical = true,
   RaidIsVertical = true
}

function GroupNavigatorMixin:OnLoad()
   self:RegisterForClicks("AnyUp", "AnyDown")
   self:RegisterEvent("GROUP_JOINED")
   self:RegisterEvent("GROUP_LEFT")
   self:RegisterEvent("GROUP_ROSTER_UPDATE")
   self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
   self:RegisterEvent("UNIT_NAME_UPDATE")
   self:RegisterEvent("PLAYER_ROLES_ASSIGNED")
   self:RegisterEvent("PLAYER_ENTERING_WORLD")
   self:RegisterEvent("PLAYER_REGEN_ENABLED")
   self:RegisterEvent("PLAYER_REGEN_DISABLED")
   self:RegisterEvent("PLAYER_TARGET_CHANGED")
   self:WrapOnClick()
   
   addon:AddApplyCallback(GenerateClosure(self.ApplyConfig, self))
end

function GroupNavigatorMixin:OnEvent(event, ...)
   if event == "GROUP_JOINED" then
      self:updateRoster(true)
   elseif event == "GROUP_LEFT" then
      self:updateRoster()
      self.SoftTargetFrame.trackedGUID = nil
      self.SoftTargetFrame:Hide()
   elseif event == "GROUP_ROSTER_UPDATE" then
      self:updateRoster(true)
      if InCombatLockdown() and self.SoftTargetFrame:IsShown() then
         local u = self:GetAttribute("unit")
         local _, anchorFrame = self.SoftTargetFrame:GetPoint(1)
         if not (UnitInRaid("player") or UnitInParty("player")) or not u or not UnitExists(u)
            or (anchorFrame and anchorFrame.IsVisible and not anchorFrame:IsVisible()) then
            self.SoftTargetFrame.trackedGUID = nil
            self.SoftTargetFrame:Hide()
         end
      end
   elseif event == "ZONE_CHANGED_NEW_AREA" then
      self:updateRoster()
   elseif event == "UNIT_NAME_UPDATE" then
      self:updateRoster()
   elseif event == "PLAYER_ROLES_ASSIGNED" then
      self:updateRoster()
   elseif event == "PLAYER_ENTERING_WORLD" then
      local isInitialLogin, isReloadingUi = ...
      self.SoftTargetFrame.trackedGUID = nil
      self.SoftTargetFrame:Hide()
      if (isInitialLogin or isReloadingUi) and ChatFrame1EditBox then
         ChatFrame1EditBox:SetAltArrowKeyMode(false)
      end
      self:updateRoster(true)
      -- Follow-up pass for third-party/compact unit frames that finish layout
      -- asynchronously after PLAYER_ENTERING_WORLD (do not hide SoftTargetFrame
      -- here so early navigation isn't cleared).
      C_Timer.After(1.5, function()
         self:updateRoster(true)
      end)
   elseif event == "PLAYER_REGEN_ENABLED" then
      self:updateRoster()
   elseif event == "PLAYER_REGEN_DISABLED" then
      self:updateRoster()
   elseif event == "PLAYER_TARGET_CHANGED" then
      self:UpdateSoftTargetHighlight()
   end
end

function GroupNavigatorMixin:AddStateHandlers()
   self:SetAttribute("modstate", 0)
   self:SetAttribute("modname", "")
   
   self:SetAttribute("SetActionBindings", [[
      local prefix = ...
      self:SetAttribute("event-ncount", 0)
      if prefix == "" or prefix == "TRIG" then
         self:ClearBindings()
      end
      local binding = self:GetAttribute(prefix .. "UNITNAVUP")
      if binding and binding ~= "" then self:SetBindingClick(true, binding, self:GetName(), "Button4") end
      binding = self:GetAttribute(prefix .. "UNITNAVDOWN")                  
      if binding and binding ~= "" then self:SetBindingClick(true, binding, self:GetName(), "Button5") end
      binding = self:GetAttribute(prefix .. "UNITNAVLEFT")                  
      if binding and binding ~= "" then self:SetBindingClick(true, binding, self:GetName(), "LeftButton") end
      binding = self:GetAttribute(prefix .. "UNITNAVRIGHT")
      if binding and binding ~= "" then self:SetBindingClick(true, binding, self:GetName(), "RightButton") end
    ]])
end

function GroupNavigatorMixin:ClearConfig()
   for action in pairs(ActionList) do
      self:SetAttribute(action, "")
      for i,modifier in ipairs(GamePadModifierList) do
         self:SetAttribute(modifier .. action, "")
      end
   end
end

function GroupNavigatorMixin:ApplyConfig()
   self:ClearConfig()
   self.ActiveBindings = {}
   for button, attributes in pairs(config.PadActions) do
      if ActionList[ attributes.ACTION ] then
         self:SetAttribute(attributes.ACTION, attributes.BIND)
      end
      
      for i,modifier in ipairs(GamePadModifierList) do
         if ActionList[ attributes[modifier .. "ACTION"] ] then
            self:SetAttribute(modifier .. attributes[modifier .. "ACTION"], attributes.BIND)
            self:SetAttribute(modifier .. "TRIG" .. attributes[modifier .. "ACTION"], attributes.BIND)
         end
      end
   end
   self:Execute([[ self:ClearBindings(); self:RunAttribute("SetActionBindings", "") ]])

   self.SoftTargetFrame.activeHighlight:SetVertexColor(unpack(config.Interface.UnitTargetActiveColor))
   self.SoftTargetFrame.activeHighlight.isEnabled = config.Interface.UnitTargetActiveEnable
   self.SoftTargetFrame.inactiveHighlight:SetVertexColor(unpack(config.Interface.UnitTargetInActiveColor))
   self.SoftTargetFrame.inactiveHighlight.isEnabled = config.Interface.UnitTargetInActiveEnable

   local padding = config.Interface.UnitTargetPadding
   self.SoftTargetFrame.activeHighlight:ClearAllPoints()
   self.SoftTargetFrame.activeHighlight:SetPoint("TOPLEFT", self.SoftTargetFrame, "TOPLEFT", -1*padding, padding)
   self.SoftTargetFrame.activeHighlight:SetPoint("BOTTOMRIGHT", self.SoftTargetFrame, "BOTTOMRIGHT", padding, -1*padding)
   self.SoftTargetFrame.inactiveHighlight:ClearAllPoints()
   self.SoftTargetFrame.inactiveHighlight:SetPoint("TOPLEFT", self.SoftTargetFrame, "TOPLEFT", -1*padding, padding)
   self.SoftTargetFrame.inactiveHighlight:SetPoint("BOTTOMRIGHT", self.SoftTargetFrame, "BOTTOMRIGHT", padding, -1*padding)

   self.PartyIsVertical = (config.Interface.UnitPartyOrientation == "VERTICAL")
   self.RaidIsVertical = (config.Interface.UnitRaidOrientation == "VERTICAL")

   self:updateRoster()
end

function GroupNavigatorMixin:updateRoster(allowSlowFallback)
   if not InCombatLockdown() then
      self:SetAttribute("macrotext1", "/targetenemy 1")
      self:SetAttribute("macrotext2", "/targetenemy")
      self:SetAttribute("macrotext4", "/targetfriend")
      self:SetAttribute("macrotext5", "/targetfriend 1")

      local raid_id = UnitInRaid("player")
      if raid_id or UnitInParty("player") then
         self:SetAttribute("*type1", "target")
         self:SetAttribute("*type2", "target")
         self:SetAttribute("*type4", "target")
         self:SetAttribute("*type5", "target")
         self:SetAttribute("player_id", raid_id and ("raid"..raid_id) or "player")
         self:SetAttribute("group_change", true)
         self:AddUnitFrameRefs(allowSlowFallback)
      else
         self:SetAttribute("*type1", "macro")
         self:SetAttribute("*type2", "macro")
         self:SetAttribute("*type4", "macro")
         self:SetAttribute("*type5", "macro")
         self:SetAttribute("unit", "player")
         self:SetAttribute("player_id", "player")
         self:SetAttribute("group_change", true)
         self:AddUnitFrameRefs(false)
         self.SoftTargetFrame:Hide()
      end
   end
end

-- Verify a frame is actually rendered on screen (rejects Blizzard raid frames
-- hidden via tiny scale, e.g. Grid2 setting scale=0.001, where IsVisible() stays true).
local function IsFrameVisibleOnScreen(frame)
   if not frame or not frame:IsVisible() then
      return false
   end
   local w = frame:GetWidth() or 0
   local h = frame:GetHeight() or 0
   local s = frame:GetEffectiveScale() or 1
   return (w * s) >= 2 and (h * s) >= 2
end

function GroupNavigatorMixin:AddUnitFrameRefs(allowSlowFallback)
   if InCombatLockdown() then return end

   self.units = {}
   local inRaid = UnitInRaid("player") ~= nil
   local inParty = (not inRaid) and UnitInParty("player")
   local isSolo = (not inRaid) and (not inParty)

   if inRaid then
      self:SetAttribute("group_vertical", self.RaidIsVertical)
   else
      self:SetAttribute("group_vertical", self.PartyIsVertical)
   end

   local hasUnits = false
   local activeFrames = {}
   local playerFrame = nil

   local function RegisterFrameRef(key, frame)
      self.units[key] = frame
      activeFrames[frame] = true
      SecureHandlerSetFrameRef(self, key, frame)
      if not playerFrame then
         local u = frame:GetAttribute("unit")
         if u and UnitExists(u) and SafeUnitIsUnit(u, "player") then
            playerFrame = frame
            self:SetAttribute("player_id", u)
            SecureHandlerSetFrameRef(self, "player_frame", frame)
         end
      end
   end

   local function GroupCandidatesByCoords(candidates)
      table.sort(candidates, function(a, b)
         if math.abs(a.x - b.x) > 10 then
            return a.x < b.x
         end
         return a.y > b.y
      end)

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

      local max_i = #columns
      local max_j = 0
      for i, col in ipairs(columns) do
         table.sort(col.items, function(a, b) return a.y > b.y end)
         self:SetAttribute("group_count_" .. i, #col.items)
         if #col.items > max_j then
            max_j = #col.items
         end
         for j, item in ipairs(col.items) do
            RegisterFrameRef(i .. "_" .. j, item.frame)
         end
      end
      return max_i, max_j
   end

   -- 1. Blizzard flush raid/party container
   if not isSolo and IsFrameVisibleOnScreen(CompactRaidFrameContainer)
      and CompactRaidFrameContainer.groupMode == "flush"
      and CompactRaidFrameContainer.flowFrames then
      local maxPerLine = CompactRaidFrameContainer.flowMaxPerLine or 5
      local i, j = 1, 1
      local max_i, max_j = 0, 0
      for _, frame in ipairs(CompactRaidFrameContainer.flowFrames) do
         if frame and frame.GetAttribute and (frame.unit or frame:GetAttribute("unit")) then
            if IsFrameVisibleOnScreen(frame) then
               hasUnits = true
            end
            if max_i < i then max_i = i end
            if max_j < j then max_j = j end
            RegisterFrameRef(i .. "_" .. j, frame)
            self:SetAttribute("group_count_" .. i, j)
            j = j + 1
            if j > maxPerLine then
               i = i + 1
               j = 1
            end
         end
      end
      if hasUnits then
         self:SetAttribute("max_group", max_i)
         self:SetAttribute("max_unit", max_j)
      else
         self.units = {}
         activeFrames = {}
      end
   end

   -- 2. Explicit grouped/flat unit frame prefixes
   if not hasUnits then
      if inRaid then
         local raidGroupPrefixes = {
            {"Grid2LayoutHeader", "UnitButton"},
            {"ElvUF_Raid1Group", "UnitButton"},
            {"ElvUF_Raid2Group", "UnitButton"},
            {"ElvUF_Raid3Group", "UnitButton"},
            {"ERFGroupHeader", "UnitButton"},
            {"DandersRaidGroup", "HeaderUnitButton"},
            {"CellRaidFrameHeader", "UnitButton"},
            {"CompactRaidGroup", "Member"}
         }

         for _, prefix in ipairs(raidGroupPrefixes) do
            local foundVisible = false
            for i = 1, 8 do
               for j = 1, 5 do
                  local frame = _G[prefix[1] .. i .. prefix[2] .. j]
                  if IsFrameVisibleOnScreen(frame) and frame:GetAttribute("unit") then
                     foundVisible = true
                     break
                  end
               end
               if foundVisible then break end
            end

            if foundVisible then
               hasUnits = true
               for i = 1, 8 do
                  local colCount = 0
                  for j = 1, 5 do
                     local frame = _G[prefix[1] .. i .. prefix[2] .. j]
                     if frame then
                        colCount = colCount + 1
                        RegisterFrameRef(i .. "_" .. colCount, frame)
                     end
                  end
                  self:SetAttribute("group_count_" .. i, colCount)
               end
               self:SetAttribute("max_group", 8)
               self:SetAttribute("max_unit", 5)
               break
            end
         end

         if not hasUnits then
            local flatRaidPrefixes = {
               "ERFFlatHeaderUnitButton",
               "SUFHeaderraidUnitButton"
            }
            for _, prefix in ipairs(flatRaidPrefixes) do
               local visibleCandidates = {}
               local unpositionedHidden = {}
               for idx = 1, 40 do
                  local frame = _G[prefix .. idx]
                  if frame then
                     local left, top = frame:GetLeft(), frame:GetTop()
                     if IsFrameVisibleOnScreen(frame) and frame:GetAttribute("unit") and left and top then
                        table.insert(visibleCandidates, {
                           frame = frame,
                           x = math.floor(left + 0.5),
                           y = math.floor(top + 0.5)
                        })
                     elseif not frame:IsVisible() then
                        table.insert(unpositionedHidden, frame)
                     end
                  end
               end
               if #visibleCandidates > 0 then
                  hasUnits = true
                  local max_i, max_j = GroupCandidatesByCoords(visibleCandidates)
                  if #unpositionedHidden > 0 then
                     local nextCol = max_i + 1
                     for j, frame in ipairs(unpositionedHidden) do
                        RegisterFrameRef(nextCol .. "_" .. j, frame)
                     end
                     self:SetAttribute("group_count_" .. nextCol, #unpositionedHidden)
                     max_i = nextCol
                     if #unpositionedHidden > max_j then
                        max_j = #unpositionedHidden
                     end
                  end
                  self:SetAttribute("max_group", max_i)
                  self:SetAttribute("max_unit", max_j)
                  break
               end
            end
         end
      else
         local partyPrefixes = {
            "Grid2LayoutHeader1UnitButton",
            "ElvUF_PartyGroup1UnitButton",
            "ERFGroupHeader1UnitButton",
            "ERFFlatHeaderUnitButton",
            "EQOLUFPartyHeaderUnitButton",
            "SUFHeaderpartyUnitButton",
            "CellPartyFrameHeaderUnitButton",
            "CompactPartyFrameMember"
         }

         local chosenPrefix = nil
         local usePartyFrame = false

         if inParty then
            for _, prefix in ipairs(partyPrefixes) do
               for j = 1, 5 do
                  local frame = _G[prefix .. j]
                  if IsFrameVisibleOnScreen(frame) and frame:GetAttribute("unit") then
                     chosenPrefix = prefix
                     break
                  end
               end
               if chosenPrefix then break end
            end

            if not chosenPrefix and IsFrameVisibleOnScreen(PartyFrame) then
               for j = 1, 4 do
                  local memberFrame = PartyFrame["MemberFrame" .. j]
                  if IsFrameVisibleOnScreen(memberFrame) and memberFrame:GetAttribute("unit") then
                     usePartyFrame = true
                     break
                  end
               end
            end
         else
            -- Solo pre-registration so a 5-man created mid-combat is immediately navigable
            for _, prefix in ipairs(partyPrefixes) do
               if prefix ~= "CompactPartyFrameMember" and _G[prefix .. 1] then
                  chosenPrefix = prefix
                  break
               end
            end

            if not chosenPrefix then
               local useCompact = (EditModeManagerFrame and EditModeManagerFrame.UseRaidStylePartyFrames and EditModeManagerFrame:UseRaidStylePartyFrames())
                  or (GetCVarBool and GetCVarBool("useCompactPartyFrames"))
               if useCompact and _G["CompactPartyFrameMember1"] then
                  chosenPrefix = "CompactPartyFrameMember"
               elseif PartyFrame and PartyFrame.MemberFrame1 then
                  usePartyFrame = true
               end
            end
         end

         if chosenPrefix then
            hasUnits = true
            local maxCount = 0
            for j = 1, 5 do
               local frame = _G[chosenPrefix .. j]
               if frame then
                  maxCount = maxCount + 1
                  RegisterFrameRef("1_" .. maxCount, frame)
               end
            end
            self:SetAttribute("group_count_1", maxCount)
            self:SetAttribute("max_group", maxCount > 0 and 1 or 0)
            self:SetAttribute("max_unit", maxCount)
         elseif usePartyFrame then
            hasUnits = true
            local maxCount = 0
            for j = 1, 4 do
               local memberFrame = PartyFrame["MemberFrame" .. j]
               if memberFrame then
                  maxCount = maxCount + 1
                  RegisterFrameRef("1_" .. maxCount, memberFrame)
               end
            end
            self:SetAttribute("group_count_1", maxCount)
            self:SetAttribute("max_group", maxCount > 0 and 1 or 0)
            self:SetAttribute("max_unit", maxCount)
         end
      end
   end

   -- 3. Fallback for unknown unit frame addons when in group
   if not hasUnits and not isSolo then
      local candidates = {}
      local seenFrames = {}
      local seenUnits = {}

      local function CheckFallbackFrame(frame)
         if not frame or seenFrames[frame] then return end
         seenFrames[frame] = true
         if not frame.GetAttribute or not IsFrameVisibleOnScreen(frame) then return end

         local unit = frame:GetAttribute("unit")
         if not unit or not (unit == "player" or unit:match("^party%d+$") or unit:match("^raid%d+$")) then
            return
         end

         local name = frame:GetName() or ""
         if name:find("NamePlate") or name:find("Target") or name:find("Focus")
            or name:find("Tank") or name:find("Assist") or name:find("PlayerFrame") then
            return
         end

         local left, top = frame:GetLeft(), frame:GetTop()
         if left and top and frame:GetWidth() > 0 and frame:GetHeight() > 0 then
            if seenUnits[unit] then return end
            seenUnits[unit] = true
            table.insert(candidates, {
               frame = frame,
               x = math.floor(left + 0.5),
               y = math.floor(top + 0.5)
            })
         end
      end

      if ClickCastFrames then
         for frame, enabled in pairs(ClickCastFrames) do
            if enabled then
               CheckFallbackFrame(frame)
            end
         end
      end

      if #candidates == 0 and allowSlowFallback then
         local frame = EnumerateFrames()
         while frame do
            if frame:IsProtected() and frame:IsObjectType("Button") then
               CheckFallbackFrame(frame)
            end
            frame = EnumerateFrames(frame)
         end
      end

      if #candidates > 0 then
         hasUnits = true
         local max_i, max_j = GroupCandidatesByCoords(candidates)
         self:SetAttribute("max_group", max_i)
         self:SetAttribute("max_unit", max_j)
      end
   end

   if not playerFrame then
      SecureHandlerSetFrameRef(self, "player_frame", self)
   end

   if not hasUnits then
      self:SetAttribute("max_group", 0)
      self:SetAttribute("max_unit", 0)
   end

   -- Sync SoftTargetFrame out of combat (follow swapped player by GUID, else keep slot if occupied)
   if isSolo then
      self.SoftTargetFrame.trackedGUID = nil
      self:SetAttribute("target_frame", nil)
      self.SoftTargetFrame:Hide()
   elseif self.SoftTargetFrame:IsShown() then
      local trackedGUID = self.SoftTargetFrame.trackedGUID
      local movedFrame = nil
      local movedUnit = nil
      if trackedGUID then
         for _, frame in pairs(self.units) do
            if frame and frame:IsVisible() then
               local u = frame:GetAttribute("unit")
               local guid = SafeUnitGUID(u)
               if guid and guid == trackedGUID then
                  movedFrame = frame
                  movedUnit = u
                  break
               end
            end
         end
      end

      if movedFrame then
         self.SoftTargetFrame:ClearAllPoints()
         self.SoftTargetFrame:SetPoint("TOPLEFT", movedFrame, "TOPLEFT", 0, 0)
         self.SoftTargetFrame:SetPoint("BOTTOMRIGHT", movedFrame, "BOTTOMRIGHT", 0, 0)
         -- Store target_frame as a restricted FrameHandle (raw frames written via
         -- SetAttribute are returned as nil by HANDLE:GetAttribute in snippets).
         SecureHandlerSetFrameRef(self, "synced_target_frame", movedFrame)
         self:Execute([[ self:SetAttribute("target_frame", self:GetFrameRef("synced_target_frame")) ]])
         self:SetAttribute("unit", movedUnit)
         self:UpdateSoftTargetHighlight(true)
      else
         local _, anchorFrame = self.SoftTargetFrame:GetPoint(1)
         if not anchorFrame or not activeFrames[anchorFrame] or not anchorFrame:IsVisible() then
            self.SoftTargetFrame.trackedGUID = nil
            self:SetAttribute("target_frame", nil)
            self.SoftTargetFrame:Hide()
         else
            local u = anchorFrame:GetAttribute("unit")
            if not u or not UnitExists(u) then
               self.SoftTargetFrame.trackedGUID = nil
               self:SetAttribute("target_frame", nil)
               self.SoftTargetFrame:Hide()
            else
               self:SetAttribute("unit", u)
               self:UpdateSoftTargetHighlight(true)
            end
         end
      end
   end
end

function GroupNavigatorMixin:UpdateSoftTargetHighlight(updateGUID)
   if (UnitInRaid("player") or UnitInParty("player")) and self.SoftTargetFrame:IsShown() then
      local softUnit = self:GetAttribute("unit")
      if updateGUID then
         self.SoftTargetFrame.trackedGUID = SafeUnitGUID(softUnit)
      end
      if softUnit and UnitExists("target") and SafeUnitIsUnit("target", softUnit) then
         self.SoftTargetFrame.activeHighlight:SetShown(self.SoftTargetFrame.activeHighlight.isEnabled)
         self.SoftTargetFrame.inactiveHighlight:Hide()
         return
      end
   end
   self.SoftTargetFrame.activeHighlight:Hide()
   self.SoftTargetFrame.inactiveHighlight:SetShown(self.SoftTargetFrame.inactiveHighlight.isEnabled)
end

function GroupNavigatorMixin:UpdateSoftTarget(key)
   local frame = key and self.units and self.units[key]
   if frame then
      self.SoftTargetFrame:ClearAllPoints()
      self.SoftTargetFrame:SetAllPoints(frame)
      if not self.SoftTargetFrame:IsShown() then
         self.SoftTargetFrame:Show()
      end
      self:UpdateSoftTargetHighlight(true)
      return
   end

   self.SoftTargetFrame.trackedGUID = nil
   if self.SoftTargetFrame:IsShown() then
      self.SoftTargetFrame:Hide()
   end
end

function GroupNavigatorMixin:WrapOnClick()
   self:SetAttribute("event-ready", 0)
   self:SetAttribute("event-ncount", 0)
   RegisterAttributeDriver(self, "event-ready", 1)
   self:Execute([[ _ncount = 0;  _button = nil;  _stuck_frame = nil ]])
   self:SetAttributeNoHandler("_onattributechanged", [[
        if name == "event-ready" then
           if value == 1 and _ncount > 0 then
              _ncount = _ncount - 1
              -- Note: SecureStateDriverManager re-evaluates on PLAYER_TARGET_CHANGED
              -- (consuming 100->99 immediately on target change), so auto-advance begins
              -- on the next 0.2s tick (0-200ms). If taps double-advance, arm _ncount=100
              -- and event-ready=0 in SecureHandlerWrapScript's postBody (return nil,"arm"
              -- from preBody) so our own target change finishes first (consistent 200-400ms).
              if _ncount < 99 then
                 self:RunAttribute('processGroups', _button, true)
              end
              self:SetAttribute("event-ready", 0)
           end
        elseif name == "event-ncount" then
           if value > 0 then
              _ncount = value
              self:SetAttribute("event-ready", 0)
           else
              _ncount = 0
              self:SetAttribute("event-ready", 1)
           end
        end
    ]])
   SecureHandlerUnwrapScript(self, "OnClick")
   SecureHandlerWrapScript(self, "OnClick", self, [[
      _button = button
      if PlayerInGroup() then
         if down then
            _ncount = 100
            self:SetAttribute("useOnKeyDown", true)
            self:SetAttribute("event-ready", 0)
            self:RunAttribute('processGroups', _button, true)
            return nil, "check"
         else
            _ncount = 0
            self:SetAttribute("useOnKeyDown", false)
            self:SetAttribute("event-ready", 1)
            return nil, "check"
         end
      else
         _ncount = 0
         _stuck_frame = nil
         self:SetAttribute("useOnKeyDown", false)
         self:SetAttribute("*type1", "macro")
         self:SetAttribute("*type2", "macro")
         if UnitExists("target") and PlayerCanAssist("target") then
            self:SetAttribute("*type4", "macro")
            self:SetAttribute("*type5", "macro")
         else
            self:SetAttribute("*type4", "target")
            self:SetAttribute("*type5", "target")
         end
         self:SetAttribute("unit", "player")
         self:SetAttribute("target_frame", nil)
         self:CallMethod("UpdateSoftTarget", nil)
      end
   ]], [[
      if message == "check" then
         if UnitPlayerOrPetInRaid("target") or UnitPlayerOrPetInParty("target") then
            _stuck_frame = nil
         else
            _stuck_frame = self:GetAttribute("target_frame")
         end
      end
   ]])
   self:SetAttributeNoHandler('processGroups', [[
      local button, down = ...
      if not down then return end

      if not lastunit then lastunit = 1 end
      if not lastgroup then lastgroup = 1 end
      if not _player_unit then _player_unit = 1 end
      if not _player_group then _player_group = 1 end

      local max_group = self:GetAttribute("max_group") or 0
      local max_unit = self:GetAttribute("max_unit") or 0
      local group_vertical = self:GetAttribute("group_vertical")
      local player_id = self:GetAttribute("player_id")
      local player_frame = self:GetFrameRef("player_frame")

      if not group_units then group_units = table.new() end
      if not hidden_units then hidden_units = table.new() end
      if not frame_keys then frame_keys = table.new() end

      local recalc = self:GetAttribute("group_change")

      if not recalc then
         for _, frame in ipairs(hidden_units) do
            if frame and frame:IsVisible() then
               recalc = true
               break
            end
         end
      end

      if not recalc then
         for _, grp in ipairs(group_units) do
            for _, frame in ipairs(grp) do
               if not frame or not frame:IsVisible() then
                  recalc = true
                  break
               end
            end
            if recalc then break end
         end
      end

      if recalc then
         group_units = table.new()
         hidden_units = table.new()
         frame_keys = table.new()
         _player_group = 1
         _player_unit = 1

         local target_frame = self:GetAttribute("target_frame")

         for x = 1, max_group do
            local col = nil
            local col_max = self:GetAttribute("group_count_" .. x) or max_unit
            for y = 1, col_max do
               local key = x .. "_" .. y
               local frame = self:GetFrameRef(key)
               if frame then
                  if frame:IsVisible() then
                     if not col then
                        col = table.new()
                        table.insert(group_units, col)
                     end
                     table.insert(col, frame)
                     frame_keys[frame] = key

                     local u = frame:GetAttribute("unit")
                     if (player_frame and frame == player_frame)
                        or (u and (u == "player" or (player_id and u == player_id))) then
                        _player_group = #group_units
                        _player_unit = #col
                     end

                     if target_frame and frame == target_frame then
                        lastgroup = #group_units
                        lastunit = #col
                     end
                  else
                     table.insert(hidden_units, frame)
                  end
               end
            end
         end

         self:SetAttribute("group_change", false)
      end

      local num_groups = #group_units
      if num_groups == 0 or (PlayerInGroup() ~= "party" and PlayerInGroup() ~= "raid") then
         self:SetAttribute("*type1", "macro")
         self:SetAttribute("*type2", "macro")
         if UnitExists("target") and PlayerCanAssist("target") then
            self:SetAttribute("*type4", "macro")
            self:SetAttribute("*type5", "macro")
         else
            self:SetAttribute("*type4", "target")
            self:SetAttribute("*type5", "target")
         end
         self:SetAttribute("unit", "player")
         self:SetAttribute("target_frame", nil)
         self:CallMethod("UpdateSoftTarget", nil)
         return
      end

      self:SetAttribute("*type1", "target")
      self:SetAttribute("*type2", "target")
      self:SetAttribute("*type4", "target")
      self:SetAttribute("*type5", "target")

      if lastgroup < 1 or lastgroup > num_groups then
         lastgroup = math.min(_player_group, num_groups)
      end

      local num_units = #(group_units[lastgroup])
      if num_units == 0 then
         self:SetAttribute("unit", "player")
         self:SetAttribute("target_frame", nil)
         self:CallMethod("UpdateSoftTarget", nil)
         return
      end

      if lastunit < 1 or lastunit > num_units then
         lastunit = math.min(_player_unit, num_units)
      end

      local unitfound = false
      local frame = group_units[lastgroup][lastunit]
      if frame and frame:IsVisible() then
         local target_frame = self:GetAttribute("target_frame")
         if target_frame == frame then
            unitfound = true
         end
      end

      local advanced_from_stuck = false
      if not unitfound then
         _stuck_frame = nil
         lastgroup = math.min(_player_group, num_groups)
         num_units = #(group_units[lastgroup])
         lastunit = math.min(_player_unit, num_units)
      else
         local in_group_target = UnitPlayerOrPetInRaid("target") or UnitPlayerOrPetInParty("target")
         if in_group_target or (_stuck_frame and _stuck_frame == frame) then
            advanced_from_stuck = not in_group_target
            local step_unit = 0
            local step_group = 0

            if group_vertical then
               if button == "Button4" then step_unit = -1
               elseif button == "Button5" then step_unit = 1
               elseif button == "LeftButton" then step_group = -1
               elseif button == "RightButton" then step_group = 1
               end
            else
               if button == "LeftButton" then step_unit = -1
               elseif button == "RightButton" then step_unit = 1
               elseif button == "Button4" then step_group = -1
               elseif button == "Button5" then step_group = 1
               end
            end

            if step_group ~= 0 then
               lastgroup = ((lastgroup - 1 + step_group) % num_groups) + 1
               num_units = #(group_units[lastgroup])
               if lastunit > num_units then
                  lastunit = num_units
               end
            elseif step_unit ~= 0 then
               lastunit = ((lastunit - 1 + step_unit) % num_units) + 1
            end
         end
      end

      frame = group_units[lastgroup] and group_units[lastgroup][lastunit]
      if frame and frame:IsVisible() then
         local newunit = frame:GetAttribute("unit") or "player"
         self:SetAttribute("unit", newunit)
         self:SetAttribute("target_frame", frame)
         if advanced_from_stuck then
            _stuck_frame = frame
         end
         self:CallMethod("UpdateSoftTarget", frame_keys[frame])
      else
         _stuck_frame = nil
         self:SetAttribute("unit", "player")
         self:SetAttribute("target_frame", nil)
         self:SetAttribute("group_change", true)
         self:CallMethod("UpdateSoftTarget", nil)
      end
   ]])
end

local InitGroupNavigator = function()
   local parent = addon.parentFrame
   local SoftTargetFrame = CreateFrame("Frame", ADDON .. "SoftTarget", UIParent)
   SoftTargetFrame:SetFrameStrata("MEDIUM")
   SoftTargetFrame:EnableMouse(false)
   SoftTargetFrame:SetFrameLevel(50)
   SoftTargetFrame:SetPoint("TOP", UIParent, "LEFT", 0, 0)
   
   SoftTargetFrame.activeHighlight = SoftTargetFrame:CreateTexture(nil, "OVERLAY")
   SoftTargetFrame.activeHighlight:SetTexture("Interface\\RaidFrame\\Raid-FrameHighlights")
   SoftTargetFrame.activeHighlight:SetTexCoord(0.00781250, 0.55468750, 0.28906250, 0.55468750 )
   SoftTargetFrame.activeHighlight:SetPoint("TOPLEFT", SoftTargetFrame, "TOPLEFT", -5, 5)
   SoftTargetFrame.activeHighlight:SetPoint("BOTTOMRIGHT", SoftTargetFrame, "BOTTOMRIGHT", 5, -5)
   SoftTargetFrame.activeHighlight:SetVertexColor(1.0, 1.0, 1.0)
   SoftTargetFrame.activeHighlight.isEnabled = true
   SoftTargetFrame.activeHighlight:Hide()
   
   SoftTargetFrame.inactiveHighlight = SoftTargetFrame:CreateTexture(nil, "OVERLAY")
   SoftTargetFrame.inactiveHighlight:SetTexture("Interface\\RaidFrame\\Raid-FrameHighlights")
   SoftTargetFrame.inactiveHighlight:SetTexCoord(0.00781250, 0.55468750, 0.28906250, 0.55468750 )
   SoftTargetFrame.inactiveHighlight:SetPoint("TOPLEFT", SoftTargetFrame, "TOPLEFT", -5, 5)
   SoftTargetFrame.inactiveHighlight:SetPoint("BOTTOMRIGHT", SoftTargetFrame, "BOTTOMRIGHT", 5, -5)
   SoftTargetFrame.inactiveHighlight:SetVertexColor(0.2, 1.0, 0.6)
   SoftTargetFrame.inactiveHighlight.isEnabled = true
   SoftTargetFrame.inactiveHighlight:Hide()
   
   SoftTargetFrame:Hide()   

   local GroupNavigator = CreateFrame("Button", ADDON .. "GroupNavigator", parent,
                                      "SecureActionButtonTemplate, SecureHandlerStateTemplate, SecureHandlerAttributeTemplate")

   Mixin(GroupNavigator, GroupNavigatorMixin)

   GroupNavigator.SoftTargetFrame = SoftTargetFrame
   addon.SoftTargetFrame = SoftTargetFrame
   
   GroupNavigator:SetFrameStrata("BACKGROUND")
   GroupNavigator:SetPoint("TOP", parent, "LEFT", 0, 0)
   GroupNavigator:Hide()

   GroupNavigator:SetAttribute("*type1", "macro")
   GroupNavigator:SetAttribute("*type2", "macro")
   GroupNavigator:SetAttribute("*type3", "macro")
   GroupNavigator:SetAttribute("*type4", "macro")
   GroupNavigator:SetAttribute("*type5", "macro")
   GroupNavigator:SetAttribute("macrotext1", "/targetenemy 1")
   GroupNavigator:SetAttribute("macrotext2", "/targetenemy")
   GroupNavigator:SetAttribute("macrotext4", "/targetfriend")
   GroupNavigator:SetAttribute("macrotext5", "/targetfriend 1")
   GroupNavigator:SetAttribute("unit", "player")
   GroupNavigator:SetAttribute("group_change", true)
   GroupNavigator:SetAttribute("max_group", 1)
   GroupNavigator:SetAttribute("max_unit", 5)
   GroupNavigator:SetAttribute("group_vertical", true)
   GroupNavigator:SetAttribute("useOnKeyDown", false)

   GroupNavigator:AddStateHandlers()

   GroupNavigator:HookScript("OnEvent", GroupNavigator.OnEvent)
   GroupNavigator:OnLoad()

   addon.GroupNavigator = GroupNavigator
   addon:RegisterBindingModule(GroupNavigator)
end

addon:AddInitCallback(InitGroupNavigator)
