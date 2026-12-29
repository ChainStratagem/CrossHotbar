local ADDON, addon = ...
local config = addon.Config

local GamePadModifierList = addon.GamePadModifierList
local UnitManager = addon.GroupUnitManager
local Handlers = addon.GroupHandlers
local GroupHighlight = addon.GroupHighlight

-------------------------------------------------------------------------------
-- Config Option Lists
-------------------------------------------------------------------------------

local ActionList = {
   {"UNITNAVUP", true},
   {"UNITNAVDOWN", true},
   {"UNITNAVLEFT", true},
   {"UNITNAVRIGHT", true},
}

addon:ActionListAdd("GamePadActions", "CATEGORY_UNIT_NAVIGATION", ActionList, "NONE")
addon:ActionListAdd("GamePadModifierActions", "CATEGORY_UNIT_NAVIGATION", ActionList, "NONE")
ActionList = addon:ActionListToTable(ActionList)

local PartyOrientationList = {
   {"VERTICAL", true},
   {"HORIZONTAL", true},
}
addon:ActionListAdd("PartyOrientation", "CATEGORY_UNIT_PARTYORIENTATION", PartyOrientationList)

local RaidOrientationList = {
   {"VERTICAL", true},
   {"HORIZONTAL", true},
}
addon:ActionListAdd("RaidOrientation", "CATEGORY_UNIT_RAIDORIENTATION", RaidOrientationList)

local TargetModeList = {
   {"HARD", true},
   {"STICKY", true},
   {"SOFT", true},
}
addon:ActionListAdd("UnitTargetModes", "CATEGORY_UNIT_TARGETMODE", TargetModeList)

local HighlightStyleList = {
   {"BOX", true},
   {"CORNERS", true},
   {"SIDES", true},
   {"MIXED", true},
}
addon:ActionListAdd("UnitTargetStyles", "CATEGORY_UNIT_HIGHLIGHTSTYLE", HighlightStyleList)

-------------------------------------------------------------------------------
-- GroupNavigator Mixin
-------------------------------------------------------------------------------

-- begin: Roster helpers
-- Used by: OnEvent, ApplyConfig
local Roster = {}

function Roster.ClearSoftStateOOC(nav)
   if not InCombatLockdown() then
      nav:Execute([[ self:RunAttribute("SetSoftState", 0, true, true) ]])
   end
end

function Roster.SyncHardTargetOOC(nav)
   if InCombatLockdown() then return end
   local mode = nav:GetAttribute("target_mode") or "HARD"
   if mode == "HARD" or (nav:GetAttribute("soft_state") or 0) > 0 then
      return
   end
   if not (UnitInRaid("player") or UnitInParty("player")) or not UnitExists("target") then
      return
   end
   if not nav.units then return end
   for _, frame in pairs(nav.units) do
      if frame and frame:IsVisible() then
         local u = frame:GetAttribute("unit")
         if u and UnitManager.IsUnit("target", u) then
            SecureHandlerSetFrameRef(nav, "synced_hard_frame", frame)
            nav:Execute([[
               local hf = self:GetFrameRef("synced_hard_frame")
               _hard_frame = hf
               self:SetAttribute("target_frame", hf)
               self:SetAttribute("group_change", true)
            ]])
            nav:SetAttribute("unit", u)
            return
         end
      end
   end
end

function Roster.Update(nav, allowSlowFallback)
   if InCombatLockdown() then return end

   nav:SetAttribute("macrotext1", "/targetenemy 1")
   nav:SetAttribute("macrotext2", "/targetenemy")
   nav:SetAttribute("macrotext4", "/targetfriend")
   nav:SetAttribute("macrotext5", "/targetfriend 1")

   local raidId = UnitInRaid("player")
   if raidId or UnitInParty("player") then
      local mode = nav:GetAttribute("target_mode") or "HARD"
      local navType = (mode == "HARD") and "target" or nil
      nav:SetAttribute("*type1", navType)
      nav:SetAttribute("*type2", navType)
      nav:SetAttribute("*type4", navType)
      nav:SetAttribute("*type5", navType)
      nav:SetAttribute("player_id", raidId and ("raid" .. raidId) or "player")
      nav:SetAttribute("group_change", true)
      UnitManager.Refresh(nav, allowSlowFallback)
   else
      Roster.ClearSoftStateOOC(nav)
      nav:SetAttribute("*type1", "macro")
      nav:SetAttribute("*type2", "macro")
      nav:SetAttribute("*type4", "macro")
      nav:SetAttribute("*type5", "macro")
      nav:SetAttribute("unit", "player")
      nav:SetAttribute("player_id", "player")
      nav:SetAttribute("group_change", true)
      UnitManager.Refresh(nav, false)
      GroupHighlight.Clear(nav.SoftTargetFrame)
   end
end
-- end: Roster helpers

-- begin: SlotCache helpers
-- Used by: OnEvent, ApplyConfig
local SlotCache = {}

local SOFT_MACRO_MARKER = "@CHBSOFT"

local function IsNoRangeActionSlot(slot, actionType, id)
   if (actionType == "spell" or actionType == "item") and id then
      return not ActionHasRange(slot)
   end
   return false
end

local function CompileSoftMacro(slot, actionType, id, subType)
   if actionType ~= "macro" then
      return nil
   end

   local body = nil
   if (not subType or subType == "") and type(id) == "number" and id > 0 then
      local _, _, macroBody = GetMacroInfo(id)
      body = macroBody
   end
   if not body and GetActionText then
      local macroName = GetActionText(slot)
      if macroName and macroName ~= "" then
         local macroIndex = GetMacroIndexByName and GetMacroIndexByName(macroName)
         if macroIndex and macroIndex > 0 then
            local _, _, macroBody = GetMacroInfo(macroIndex)
            body = macroBody
         else
            local _, _, macroBody = GetMacroInfo(macroName)
            body = macroBody
         end
      end
   end

   if not body or body == "" or not body:lower():find("@chbsoft", 1, true) then
      return nil
   end

   local replaced = 0
   local invalid = false
   local normalized = body:gsub("%[([^%]]*)%]", function(inner)
      if inner:find("%[", 1, true) then
         if inner:lower():find("@chbsoft", 1, true) then
            invalid = true
         end
         return "[" .. inner .. "]"
      end

      local innerReplaced = 0
      local padded = inner .. " "
      local out = padded:gsub("@[Cc][Hh][Bb][Ss][Oo][Ff][Tt]([^%a_])", function(trail)
         innerReplaced = innerReplaced + 1
         return SOFT_MACRO_MARKER .. trail
      end)
      out = out:sub(1, -2)

      if innerReplaced > 0 then
         local testExpr = "[" .. out:gsub(SOFT_MACRO_MARKER, "@player") .. "]1;0"
         local ok, parsed = pcall(SecureCmdOptionParse, testExpr)
         if not ok or (parsed ~= "1" and parsed ~= "0") then
            invalid = true
         end
         replaced = replaced + innerReplaced
      end
      return "[" .. out .. "]"
   end)

   if invalid or replaced == 0 then
      return nil
   end
   return normalized
end

function SlotCache.UpdateSlot(nav, slot)
   if InCombatLockdown() or not slot or slot <= 0 then return end
   if not nav.slotNoRange then
      nav.slotNoRange = {}
   end
   if not nav.slotSoftMacro then
      nav.slotSoftMacro = {}
   end

   local noRange = false
   local softMacro = nil
   if HasAction(slot) then
      local actionType, id, subType = GetActionInfo(slot)
      noRange = IsNoRangeActionSlot(slot, actionType, id)
      softMacro = CompileSoftMacro(slot, actionType, id, subType)
   end

   if nav.slotNoRange[slot] ~= noRange then
      nav.slotNoRange[slot] = noRange
      nav:SetAttribute("slot_no_range_" .. slot, noRange or nil)
   end

   if nav.slotSoftMacro[slot] ~= softMacro then
      nav.slotSoftMacro[slot] = softMacro
      nav:SetAttribute("slot_soft_macro_" .. slot, softMacro)
   end
end

function SlotCache.RefreshAll(nav)
   if InCombatLockdown() then return end
   local maxSlot = addon:IsForever() and 360 or 180
   for slot = 1, maxSlot do
      SlotCache.UpdateSlot(nav, slot)
   end
end
-- end: SlotCache helpers

local GroupNavigatorMixin = {
   SoftTargetFrame = nil,
   PartyIsVertical = true,
   RaidIsVertical = true,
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
   self:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
   self:RegisterEvent("SPELLS_CHANGED")
   self:RegisterEvent("UPDATE_MACROS")
   if EditModeManagerFrame then
      self:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
   end
   if EventRegistry then
      EventRegistry:RegisterCallback("EditMode.Exit", function()
         C_Timer.After(0, function()
            Roster.Update(self, true)
         end)
      end, self)
   end
   Handlers.Install(self)

   addon:AddApplyCallback(GenerateClosure(self.ApplyConfig, self))
end

function GroupNavigatorMixin:OnEvent(event, ...)
   if event == "GROUP_JOINED" then
      Roster.Update(self, true)
   elseif event == "GROUP_LEFT" then
      Roster.ClearSoftStateOOC(self)
      Roster.Update(self)
      GroupHighlight.Clear(self.SoftTargetFrame)
   elseif event == "GROUP_ROSTER_UPDATE" then
      Roster.Update(self, true)
      if InCombatLockdown() and self.SoftTargetFrame:IsShown() then
         local u = self:GetAttribute("unit")
         local _, anchorFrame = self.SoftTargetFrame:GetPoint(1)
         if not (UnitInRaid("player") or UnitInParty("player"))
            or not u or not UnitExists(u)
            or (anchorFrame and anchorFrame.IsVisible and not anchorFrame:IsVisible())
         then
            GroupHighlight.Clear(self.SoftTargetFrame)
         end
      end
   elseif event == "ZONE_CHANGED_NEW_AREA"
      or event == "UNIT_NAME_UPDATE"
      or event == "PLAYER_ROLES_ASSIGNED"
      or event == "PLAYER_REGEN_DISABLED"
   then
      Roster.Update(self)
   elseif event == "PLAYER_REGEN_ENABLED" then
      Roster.Update(self)
      SlotCache.RefreshAll(self)
   elseif event == "ACTIONBAR_SLOT_CHANGED" then
      local slot = ...
      if slot and slot > 0 then
         SlotCache.UpdateSlot(self, slot)
      else
         SlotCache.RefreshAll(self)
      end
   elseif event == "SPELLS_CHANGED" or event == "UPDATE_MACROS" then
      SlotCache.RefreshAll(self)
   elseif event == "PLAYER_ENTERING_WORLD" then
      local isInitialLogin, isReloadingUi = ...
      Roster.ClearSoftStateOOC(self)
      GroupHighlight.Clear(self.SoftTargetFrame)
      if (isInitialLogin or isReloadingUi) and ChatFrame1EditBox then
         ChatFrame1EditBox:SetAltArrowKeyMode(false)
      end
      Roster.Update(self, true)
      SlotCache.RefreshAll(self)
      -- Follow-up pass for third-party/compact unit frames that finish layout
      -- asynchronously after PLAYER_ENTERING_WORLD (do not hide SoftTargetFrame
      -- here so early navigation isn't cleared).
      C_Timer.After(1.5, function()
         Roster.Update(self, true)
      end)
   elseif event == "EDIT_MODE_LAYOUTS_UPDATED" then
      C_Timer.After(0, function()
         Roster.Update(self, true)
      end)
   elseif event == "PLAYER_TARGET_CHANGED" then
      Roster.SyncHardTargetOOC(self)
      self:UpdateSoftTargetHighlight()
   end
end

-- begin: ApplyConfig helpers
local function ClearConfig(nav)
   for action in pairs(ActionList) do
      nav:SetAttribute(action, "")
      for _, modifier in ipairs(GamePadModifierList) do
         nav:SetAttribute(modifier .. action, "")
         nav:SetAttribute(modifier .. "TRIG" .. action, "")
      end
   end
end

local function ResolveSoftBinds(padActions, navBinds)
   local confirmBind = ""
   local cancelBind = ""
   for _, attributes in pairs(padActions) do
      local bind = attributes.BIND
      if bind and bind ~= "" and not navBinds[bind] then
         if attributes.ACTION == "INTERACTTARGET"
            or attributes.ACTION == "INTERACTSOFTTARGET"
         then
            confirmBind = bind
         elseif attributes.ACTION == "CLEARTARGETING" then
            cancelBind = bind
         end
      end
   end

   if confirmBind == "" and padActions.FACED then
      local bind = padActions.FACED.BIND or ""
      if bind ~= "" and not navBinds[bind] and bind ~= cancelBind then
         confirmBind = bind
      end
   end

   if cancelBind == "" and padActions.FACER then
      local bind = padActions.FACER.BIND or ""
      if bind ~= "" and not navBinds[bind] and bind ~= confirmBind then
         cancelBind = bind
      end
   end

   if cancelBind == confirmBind then
      cancelBind = ""
   end
   return confirmBind, cancelBind
end
-- end: ApplyConfig helpers

function GroupNavigatorMixin:ApplyConfig()
   ClearConfig(self)

   local navBinds = {}
   for _, attributes in pairs(config.PadActions) do
      if ActionList[attributes.ACTION] then
         self:SetAttribute(attributes.ACTION, attributes.BIND)
         if attributes.BIND and attributes.BIND ~= "" then
            navBinds[attributes.BIND] = true
         end
      end

      for _, modifier in ipairs(GamePadModifierList) do
         local modAction = attributes[modifier .. "ACTION"]
         if ActionList[modAction] then
            self:SetAttribute(modifier .. modAction, attributes.BIND)
            self:SetAttribute(modifier .. "TRIG" .. modAction, attributes.BIND)
         end
      end
   end

   local confirmBind, cancelBind = ResolveSoftBinds(config.PadActions, navBinds)

   local mode = config.Interface.UnitTargetMode or "HARD"
   self:SetAttribute("target_mode", mode)
   self:SetAttribute("soft_confirm_bind", confirmBind)
   self:SetAttribute("soft_cancel_bind", cancelBind)

   if mode == "HARD" then
      Roster.ClearSoftStateOOC(self)
   end
   if not addon.GamePad or addon.GamePad:HasFocus() then
      self:Execute([[ self:ClearBindings(); self:RunAttribute("SetActionBindings", "") ]])
   end

   GroupHighlight.ApplyConfig(self.SoftTargetFrame, config.Interface)

   self.PartyIsVertical = (config.Interface.UnitPartyOrientation == "VERTICAL")
   self.RaidIsVertical = (config.Interface.UnitRaidOrientation == "VERTICAL")

   Roster.Update(self)
   SlotCache.RefreshAll(self)
   self:UpdateSoftTargetHighlight()
end

function GroupNavigatorMixin:UpdateSoftTargetHighlight(updateGUID)
   GroupHighlight.UpdateHighlight(self, updateGUID)
end

function GroupNavigatorMixin:UpdateSoftTarget(key)
   local frame = key and self.units and self.units[key]
   if frame then
      GroupHighlight.ShowOnFrame(self, frame)
      return
   end

   GroupHighlight.Clear(self.SoftTargetFrame)
end

-------------------------------------------------------------------------------
-- Initialization
-------------------------------------------------------------------------------

local function InitGroupNavigator()
   local parent = addon.parentFrame
   local SoftTargetFrame = GroupHighlight.Create()

   local GroupNavigator = CreateFrame(
      "Button",
      ADDON .. "GroupNavigator",
      parent,
      "SecureActionButtonTemplate, SecureHandlerStateTemplate, SecureHandlerAttributeTemplate"
   )

   Mixin(GroupNavigator, GroupNavigatorMixin)

   GroupNavigator.SoftTargetFrame = SoftTargetFrame

   GroupNavigator:SetFrameStrata("BACKGROUND")
   GroupNavigator:SetPoint("TOP", parent, "LEFT", 0, 0)
   GroupNavigator:Hide()

   GroupNavigator:SetAttribute("*type1", "macro")
   GroupNavigator:SetAttribute("*type2", "macro")
   GroupNavigator:SetAttribute("*type3", "target")
   GroupNavigator:SetAttribute("*type4", "macro")
   GroupNavigator:SetAttribute("*type5", "macro")
   GroupNavigator:SetAttribute("*type6", "macro")
   GroupNavigator:SetAttribute("macrotext1", "/targetenemy 1")
   GroupNavigator:SetAttribute("macrotext2", "/targetenemy")
   GroupNavigator:SetAttribute("macrotext4", "/targetfriend")
   GroupNavigator:SetAttribute("macrotext5", "/targetfriend 1")
   GroupNavigator:SetAttribute("macrotext6", "/stopspelltarget")
   GroupNavigator:SetAttribute("unit", "player")
   GroupNavigator:SetAttribute("group_change", true)
   GroupNavigator:SetAttribute("max_group", 1)
   GroupNavigator:SetAttribute("max_unit", 5)
   GroupNavigator:SetAttribute("group_vertical", true)
   GroupNavigator:SetAttribute("useOnKeyDown", false)

   GroupNavigator:HookScript("OnEvent", GroupNavigator.OnEvent)
   GroupNavigator:OnLoad()

   addon.GroupNavigator = GroupNavigator
   addon:RegisterBindingModule(GroupNavigator)

   if addon.Crosshotbar and addon.Crosshotbar.RegisterHotbarButtons then
      addon.Crosshotbar:RegisterHotbarButtons(function(button)
         Handlers.RegisterHotbarButton(GroupNavigator, button)
      end)
   end
end

addon:AddInitCallback(InitGroupNavigator)
