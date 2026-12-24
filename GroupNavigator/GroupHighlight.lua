local ADDON, addon = ...
local UnitManager = addon.GroupUnitManager

local GroupHighlight = {}
addon.GroupHighlight = GroupHighlight

-------------------------------------------------------------------------------
-- Highlight Frame Setup & Updates
-------------------------------------------------------------------------------

-- begin: Create helpers
local function CreateHighlightTexture(parentFrame, r, g, b)
   local tex = parentFrame:CreateTexture(nil, "OVERLAY")
   tex:SetTexture("Interface\\RaidFrame\\Raid-FrameHighlights")
   tex:SetTexCoord(0.00781250, 0.55468750, 0.28906250, 0.55468750)
   tex:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", -5, 5)
   tex:SetPoint("BOTTOMRIGHT", parentFrame, "BOTTOMRIGHT", 5, -5)
   tex:SetVertexColor(r, g, b)
   tex.isEnabled = true
   tex:Hide()
   return tex
end
-- end: Create helpers

function GroupHighlight.Create()
   local softFrame = CreateFrame("Frame", ADDON .. "SoftTarget", UIParent)
   softFrame:SetFrameStrata("MEDIUM")
   softFrame:EnableMouse(false)
   softFrame:SetFrameLevel(50)
   softFrame:SetPoint("TOP", UIParent, "LEFT", 0, 0)

   softFrame.activeHighlight = CreateHighlightTexture(softFrame, 1.0, 1.0, 1.0)
   softFrame.softHighlight = CreateHighlightTexture(softFrame, 1.0, 0.82, 0.2)
   softFrame.inactiveHighlight = CreateHighlightTexture(softFrame, 0.2, 1.0, 0.6)
   softFrame:Hide()
   return softFrame
end

-- begin: ApplyConfig helpers
local function SetHighlightPadding(texture, anchor, padding)
   texture:ClearAllPoints()
   texture:SetPoint("TOPLEFT", anchor, "TOPLEFT", -padding, padding)
   texture:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", padding, -padding)
end
-- end: ApplyConfig helpers

function GroupHighlight.ApplyConfig(softFrame, interfaceConfig)
   softFrame.activeHighlight:SetVertexColor(unpack(interfaceConfig.UnitTargetActiveColor))
   softFrame.activeHighlight.isEnabled = interfaceConfig.UnitTargetActiveEnable
   softFrame.softHighlight:SetVertexColor(unpack(interfaceConfig.UnitTargetSoftColor))
   softFrame.softHighlight.isEnabled = interfaceConfig.UnitTargetSoftEnable
   softFrame.inactiveHighlight:SetVertexColor(unpack(interfaceConfig.UnitTargetInActiveColor))
   softFrame.inactiveHighlight.isEnabled = interfaceConfig.UnitTargetInActiveEnable

   local padding = interfaceConfig.UnitTargetPadding
   SetHighlightPadding(softFrame.activeHighlight, softFrame, padding)
   SetHighlightPadding(softFrame.softHighlight, softFrame, padding)
   SetHighlightPadding(softFrame.inactiveHighlight, softFrame, padding)
end

-- begin: UpdateHighlight helpers
local function ShowHighlightState(softFrame, state)
   softFrame.activeHighlight:SetShown(state == "ACTIVE" and softFrame.activeHighlight.isEnabled)
   softFrame.softHighlight:SetShown(state == "SOFT" and softFrame.softHighlight.isEnabled)
   softFrame.inactiveHighlight:SetShown(
      state == "INACTIVE" and softFrame.inactiveHighlight.isEnabled
   )
end

local function SnapFrameToUnit(nav, softFrame, targetUnit)
   local _, anchorFrame = softFrame:GetPoint(1)
   local anchorUnit = anchorFrame and anchorFrame.GetAttribute
      and anchorFrame:GetAttribute("unit")
   if anchorUnit and UnitManager.IsUnit(targetUnit, anchorUnit) then
      return true
   end

   if not nav.units then
      return false
   end
   for _, frame in pairs(nav.units) do
      if frame and frame:IsVisible() then
         local u = frame:GetAttribute("unit")
         if u and UnitManager.IsUnit(targetUnit, u) then
            softFrame:ClearAllPoints()
            softFrame:SetAllPoints(frame)
            softFrame.trackedGUID = UnitManager.GetUnitGUID(u)
            return true
         end
      end
   end
   return false
end
-- end: UpdateHighlight helpers

function GroupHighlight.UpdateHighlight(nav, updateGUID)
   local softFrame = nav.SoftTargetFrame
   if (UnitInRaid("player") or UnitInParty("player")) and softFrame:IsShown() then
      local softUnit = nav:GetAttribute("unit")
      if updateGUID then
         softFrame.trackedGUID = UnitManager.GetUnitGUID(softUnit)
      end

      if (nav:GetAttribute("soft_state") or 0) > 0 then
         ShowHighlightState(softFrame, "SOFT")
         return
      end

      local mode = nav:GetAttribute("target_mode") or "HARD"
      if UnitExists("target") then
         if mode ~= "HARD" then
            if SnapFrameToUnit(nav, softFrame, "target") then
               ShowHighlightState(softFrame, "ACTIVE")
               return
            end
         elseif softUnit and UnitManager.IsUnit("target", softUnit) then
            ShowHighlightState(softFrame, "ACTIVE")
            return
         end
      end

      if mode == "SOFT" then
         SnapFrameToUnit(nav, softFrame, softUnit or "player")
      end
   end

   ShowHighlightState(softFrame, "INACTIVE")
end

function GroupHighlight.ShowOnFrame(nav, frame)
   local softFrame = nav.SoftTargetFrame
   softFrame:ClearAllPoints()
   softFrame:SetAllPoints(frame)
   if not softFrame:IsShown() then
      softFrame:Show()
   end
   GroupHighlight.UpdateHighlight(nav, true)
end

function GroupHighlight.Clear(softFrame)
   softFrame.trackedGUID = nil
   if softFrame:IsShown() then
      softFrame:Hide()
   end
end
