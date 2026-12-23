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
   softFrame.inactiveHighlight:SetVertexColor(unpack(interfaceConfig.UnitTargetInActiveColor))
   softFrame.inactiveHighlight.isEnabled = interfaceConfig.UnitTargetInActiveEnable

   local padding = interfaceConfig.UnitTargetPadding
   SetHighlightPadding(softFrame.activeHighlight, softFrame, padding)
   SetHighlightPadding(softFrame.inactiveHighlight, softFrame, padding)
end

function GroupHighlight.UpdateHighlight(nav, updateGUID)
   local softFrame = nav.SoftTargetFrame
   if (UnitInRaid("player") or UnitInParty("player")) and softFrame:IsShown() then
      local softUnit = nav:GetAttribute("unit")
      if updateGUID then
         softFrame.trackedGUID = UnitManager.GetUnitGUID(softUnit)
      end
      if softUnit and UnitExists("target") and UnitManager.IsUnit("target", softUnit) then
         softFrame.activeHighlight:SetShown(softFrame.activeHighlight.isEnabled)
         softFrame.inactiveHighlight:Hide()
         return
      end
   end
   softFrame.activeHighlight:Hide()
   softFrame.inactiveHighlight:SetShown(softFrame.inactiveHighlight.isEnabled)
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
