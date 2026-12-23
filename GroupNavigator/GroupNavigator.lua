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

-------------------------------------------------------------------------------
-- GroupNavigator Mixin
-------------------------------------------------------------------------------

-- begin: Roster helpers
-- Used by: OnEvent, ApplyConfig
local function UpdateRoster(nav, allowSlowFallback)
   if InCombatLockdown() then return end

   nav:SetAttribute("macrotext1", "/targetenemy 1")
   nav:SetAttribute("macrotext2", "/targetenemy")
   nav:SetAttribute("macrotext4", "/targetfriend")
   nav:SetAttribute("macrotext5", "/targetfriend 1")

   local raidId = UnitInRaid("player")
   if raidId or UnitInParty("player") then
      nav:SetAttribute("*type1", "target")
      nav:SetAttribute("*type2", "target")
      nav:SetAttribute("*type4", "target")
      nav:SetAttribute("*type5", "target")
      nav:SetAttribute("player_id", raidId and ("raid" .. raidId) or "player")
      nav:SetAttribute("group_change", true)
      UnitManager.Refresh(nav, allowSlowFallback)
   else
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
   Handlers.Install(self)

   addon:AddApplyCallback(GenerateClosure(self.ApplyConfig, self))
end

function GroupNavigatorMixin:OnEvent(event, ...)
   if event == "GROUP_JOINED" then
      UpdateRoster(self, true)
   elseif event == "GROUP_LEFT" then
      UpdateRoster(self)
      GroupHighlight.Clear(self.SoftTargetFrame)
   elseif event == "GROUP_ROSTER_UPDATE" then
      UpdateRoster(self, true)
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
      or event == "PLAYER_REGEN_ENABLED"
      or event == "PLAYER_REGEN_DISABLED"
   then
      UpdateRoster(self)
   elseif event == "PLAYER_ENTERING_WORLD" then
      local isInitialLogin, isReloadingUi = ...
      GroupHighlight.Clear(self.SoftTargetFrame)
      if (isInitialLogin or isReloadingUi) and ChatFrame1EditBox then
         ChatFrame1EditBox:SetAltArrowKeyMode(false)
      end
      UpdateRoster(self, true)
      -- Follow-up pass for third-party/compact unit frames that finish layout
      -- asynchronously after PLAYER_ENTERING_WORLD (do not hide SoftTargetFrame
      -- here so early navigation isn't cleared).
      C_Timer.After(1.5, function()
         UpdateRoster(self, true)
      end)
   elseif event == "PLAYER_TARGET_CHANGED" then
      self:UpdateSoftTargetHighlight()
   end
end

-- begin: ApplyConfig helpers
local function ClearConfig(nav)
   for action in pairs(ActionList) do
      nav:SetAttribute(action, "")
      for _, modifier in ipairs(GamePadModifierList) do
         nav:SetAttribute(modifier .. action, "")
      end
   end
end
-- end: ApplyConfig helpers

function GroupNavigatorMixin:ApplyConfig()
   ClearConfig(self)
   for _, attributes in pairs(config.PadActions) do
      if ActionList[attributes.ACTION] then
         self:SetAttribute(attributes.ACTION, attributes.BIND)
      end

      for _, modifier in ipairs(GamePadModifierList) do
         local modAction = attributes[modifier .. "ACTION"]
         if ActionList[modAction] then
            self:SetAttribute(modifier .. modAction, attributes.BIND)
            self:SetAttribute(modifier .. "TRIG" .. modAction, attributes.BIND)
         end
      end
   end
   self:Execute([[ self:ClearBindings(); self:RunAttribute("SetActionBindings", "") ]])

   GroupHighlight.ApplyConfig(self.SoftTargetFrame, config.Interface)

   self.PartyIsVertical = (config.Interface.UnitPartyOrientation == "VERTICAL")
   self.RaidIsVertical = (config.Interface.UnitRaidOrientation == "VERTICAL")

   UpdateRoster(self)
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

   GroupNavigator:HookScript("OnEvent", GroupNavigator.OnEvent)
   GroupNavigator:OnLoad()

   addon.GroupNavigator = GroupNavigator
   addon:RegisterBindingModule(GroupNavigator)
end

addon:AddInitCallback(InitGroupNavigator)
