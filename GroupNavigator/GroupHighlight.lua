local ADDON, addon = ...
local UnitManager = addon.GroupUnitManager

local GroupHighlight = {}
addon.GroupHighlight = GroupHighlight

local BORDER_THICKNESS = 3
local CORNER_ARM = 10
local EDGE_KEYS = { "top", "bottom", "left", "right" }
local CORNER_KEYS = { "tlH", "tlV", "trH", "trV", "blH", "blV", "brH", "brV" }
local MIXED_STATE_SHAPES = {
   ACTIVE = "BOX",
   SOFT = "SIDES",
   INACTIVE = "CORNERS",
}

local activeSoftFrame = nil

-------------------------------------------------------------------------------
-- Highlight Frame Setup & Updates
-------------------------------------------------------------------------------

-- begin: Create helpers
local function MakeClickThrough(frame)
   frame:EnableMouse(false)
   if frame.SetMouseClickEnabled then
      frame:SetMouseClickEnabled(false)
   end
   if frame.SetMouseMotionEnabled then
      frame:SetMouseMotionEnabled(false)
   end
end

local function CreateColorTextures(parentFrame, layer, keys)
   local textures = {}
   for _, key in ipairs(keys) do
      local tex = parentFrame:CreateTexture(nil, layer)
      tex:SetColorTexture(1, 1, 1, 1)
      tex:Hide()
      textures[key] = tex
   end
   return textures
end

local function CreateBackdropFrame(softFrame)
   local backdrop = CreateFrame("Frame", ADDON .. "SoftTargetBackdrop", UIParent)
   MakeClickThrough(backdrop)
   backdrop:SetFrameStrata("LOW")
   backdrop:SetFrameLevel(1)
   backdrop:SetAllPoints(softFrame)

   local fill = backdrop:CreateTexture(nil, "BACKGROUND")
   fill:SetColorTexture(1, 1, 1, 1)
   fill:SetAllPoints(backdrop)
   backdrop.fill = fill

   backdrop:Hide()
   return backdrop
end
-- end: Create helpers

-- begin: Visuals helpers
-- Used by: Create, SetStateEnabled, SetStateColor, ApplyConfig, UpdateHighlight, Clear
local LOWER_STRATA = {
   TOOLTIP = "FULLSCREEN_DIALOG",
   FULLSCREEN_DIALOG = "FULLSCREEN",
   FULLSCREEN = "DIALOG",
   DIALOG = "HIGH",
   HIGH = "MEDIUM",
   MEDIUM = "LOW",
   LOW = "BACKGROUND",
}

local Visuals = {}

function Visuals.HideTextures(textures)
   if not textures then return end
   for _, tex in pairs(textures) do
      tex:Hide()
   end
end

function Visuals.ShowTextures(textures, r, g, b, alpha)
   if not textures then return end
   for _, tex in pairs(textures) do
      tex:SetVertexColor(r, g, b)
      tex:SetAlpha(alpha)
      tex:Show()
   end
end

function Visuals.HideAll(softFrame)
   Visuals.HideTextures(softFrame.allBorderTextures)
   Visuals.HideTextures(softFrame.padStrips)
   if softFrame.backdropFrame then
      softFrame.backdropFrame:Hide()
   end
end

function Visuals.ResolveShape(softFrame)
   local style = softFrame.highlightStyle or "BOX"
   if style == "MIXED" then
      return MIXED_STATE_SHAPES[softFrame.currentState] or "BOX"
   end
   return style
end

function Visuals.SyncBackdropLayer(softFrame)
   local backdrop = softFrame.backdropFrame
   if not backdrop then return end
   local _, anchorFrame = softFrame:GetPoint(1)
   if not anchorFrame or not anchorFrame.GetFrameStrata then return end

   local strata = anchorFrame:GetFrameStrata() or "LOW"
   local lower = LOWER_STRATA[strata]
   if lower then
      backdrop:SetFrameStrata(lower)
      backdrop:SetFrameLevel(100)
   else
      local level = anchorFrame:GetFrameLevel() or 1
      backdrop:SetFrameStrata(strata)
      backdrop:SetFrameLevel(math.max(0, level - 1))
   end
end

function Visuals.Sync(softFrame)
   local stateCfg = softFrame.currentState and softFrame.states[softFrame.currentState]
   if not softFrame:IsShown() or not stateCfg or not stateCfg.enabled then
      Visuals.HideAll(softFrame)
      return
   end

   local r, g, b = unpack(stateCfg.color)
   Visuals.HideTextures(softFrame.allBorderTextures)
   local shape = Visuals.ResolveShape(softFrame)
   local shapeTextures = softFrame.styleShapes[shape] or softFrame.styleShapes.BOX
   Visuals.ShowTextures(shapeTextures, r, g, b, 1)

   local alpha = softFrame.fillAlpha or 0
   if alpha <= 0 then
      Visuals.HideTextures(softFrame.padStrips)
      if softFrame.backdropFrame then
         softFrame.backdropFrame:Hide()
      end
      return
   end

   if softFrame.backdropFrame then
      Visuals.SyncBackdropLayer(softFrame)
      softFrame.backdropFrame.fill:SetVertexColor(r, g, b)
      softFrame.backdropFrame.fill:SetAlpha(alpha)
      softFrame.backdropFrame:Show()
   end

   if (softFrame.stripPad or 0) > 0 then
      Visuals.ShowTextures(softFrame.padStrips, r, g, b, alpha)
   else
      Visuals.HideTextures(softFrame.padStrips)
   end
end
-- end: Visuals helpers

function GroupHighlight.Create()
   local softFrame = CreateFrame("Frame", ADDON .. "SoftTarget", UIParent)
   MakeClickThrough(softFrame)
   softFrame:SetFrameStrata("MEDIUM")
   softFrame:SetFrameLevel(50)
   softFrame:SetPoint("TOP", UIParent, "LEFT", 0, 0)

   softFrame.states = {
      ACTIVE = { enabled = true, color = { 1.0, 1.0, 1.0 } },
      SOFT = { enabled = true, color = { 1.0, 0.82, 0.2 } },
      INACTIVE = { enabled = true, color = { 0.2, 1.0, 0.6 } },
   }
   local borderEdges = CreateColorTextures(softFrame, "OVERLAY", EDGE_KEYS)
   local cornerEdges = CreateColorTextures(softFrame, "OVERLAY", CORNER_KEYS)
   softFrame.borderEdges = borderEdges
   softFrame.cornerEdges = cornerEdges
   softFrame.allBorderTextures = {
      borderEdges.top, borderEdges.bottom, borderEdges.left, borderEdges.right,
      cornerEdges.tlH, cornerEdges.tlV, cornerEdges.trH, cornerEdges.trV,
      cornerEdges.blH, cornerEdges.blV, cornerEdges.brH, cornerEdges.brV,
   }
   softFrame.styleShapes = {
      BOX = {
         borderEdges.top, borderEdges.bottom, borderEdges.left, borderEdges.right,
      },
      CORNERS = {
         cornerEdges.tlH, cornerEdges.tlV, cornerEdges.trH, cornerEdges.trV,
         cornerEdges.blH, cornerEdges.blV, cornerEdges.brH, cornerEdges.brV,
      },
      SIDES = {
         borderEdges.left, borderEdges.right,
         cornerEdges.tlH, cornerEdges.trH, cornerEdges.blH, cornerEdges.brH,
      },
   }

   softFrame.padStrips = CreateColorTextures(softFrame, "BACKGROUND", EDGE_KEYS)
   softFrame.backdropFrame = CreateBackdropFrame(softFrame)
   softFrame.highlightStyle = "BOX"
   softFrame.fillAlpha = 0.4
   softFrame.stripPad = 0
   softFrame.currentState = nil

   softFrame:HookScript("OnHide", function(self)
      Visuals.HideAll(self)
   end)

   softFrame:Hide()
   activeSoftFrame = softFrame
   return softFrame
end

function GroupHighlight.SetStateEnabled(state, enabled)
   local softFrame = activeSoftFrame
   local stateCfg = softFrame and softFrame.states[state]
   if not stateCfg then return end
   stateCfg.enabled = enabled and true or false
   if softFrame.currentState == state then
      Visuals.Sync(softFrame)
   end
end

function GroupHighlight.SetStateColor(state, rgb)
   local softFrame = activeSoftFrame
   local stateCfg = softFrame and softFrame.states[state]
   if not stateCfg or not rgb then return end
   stateCfg.color = rgb
   if softFrame.currentState == state then
      Visuals.Sync(softFrame)
   end
end

-- begin: ApplyConfig helpers
local function SetEdgeBandPoints(edges, anchor, outerPad, innerPad)
   if not edges or outerPad <= innerPad then
      return
   end
   edges.top:ClearAllPoints()
   edges.top:SetPoint("TOPLEFT", anchor, "TOPLEFT", -outerPad, outerPad)
   edges.top:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", outerPad, innerPad)

   edges.bottom:ClearAllPoints()
   edges.bottom:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -outerPad, -innerPad)
   edges.bottom:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", outerPad, -outerPad)

   edges.left:ClearAllPoints()
   edges.left:SetPoint("TOPLEFT", anchor, "TOPLEFT", -outerPad, innerPad)
   edges.left:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMLEFT", -innerPad, -innerPad)

   edges.right:ClearAllPoints()
   edges.right:SetPoint("TOPLEFT", anchor, "TOPRIGHT", innerPad, innerPad)
   edges.right:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", outerPad, -innerPad)
end

local function SetCornerPoints(corners, anchor, outerPad, innerPad)
   if not corners then return end
   local vertArm = CORNER_ARM - BORDER_THICKNESS

   corners.tlH:ClearAllPoints()
   corners.tlH:SetPoint("TOPLEFT", anchor, "TOPLEFT", -outerPad, outerPad)
   corners.tlH:SetSize(CORNER_ARM, BORDER_THICKNESS)
   corners.tlV:ClearAllPoints()
   corners.tlV:SetPoint("TOPLEFT", anchor, "TOPLEFT", -outerPad, innerPad)
   corners.tlV:SetSize(BORDER_THICKNESS, vertArm)

   corners.trH:ClearAllPoints()
   corners.trH:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", outerPad, outerPad)
   corners.trH:SetSize(CORNER_ARM, BORDER_THICKNESS)
   corners.trV:ClearAllPoints()
   corners.trV:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", outerPad, innerPad)
   corners.trV:SetSize(BORDER_THICKNESS, vertArm)

   corners.blH:ClearAllPoints()
   corners.blH:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", -outerPad, -outerPad)
   corners.blH:SetSize(CORNER_ARM, BORDER_THICKNESS)
   corners.blV:ClearAllPoints()
   corners.blV:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", -outerPad, -innerPad)
   corners.blV:SetSize(BORDER_THICKNESS, vertArm)

   corners.brH:ClearAllPoints()
   corners.brH:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", outerPad, -outerPad)
   corners.brH:SetSize(CORNER_ARM, BORDER_THICKNESS)
   corners.brV:ClearAllPoints()
   corners.brV:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", outerPad, -innerPad)
   corners.brV:SetSize(BORDER_THICKNESS, vertArm)
end
-- end: ApplyConfig helpers

function GroupHighlight.ApplyConfig(softFrame, interfaceConfig)
   softFrame.states.ACTIVE.color = interfaceConfig.UnitTargetActiveColor
   softFrame.states.ACTIVE.enabled = interfaceConfig.UnitTargetActiveEnable
   softFrame.states.SOFT.color = interfaceConfig.UnitTargetSoftColor
   softFrame.states.SOFT.enabled = interfaceConfig.UnitTargetSoftEnable
   softFrame.states.INACTIVE.color = interfaceConfig.UnitTargetInActiveColor
   softFrame.states.INACTIVE.enabled = interfaceConfig.UnitTargetInActiveEnable
   softFrame.highlightStyle = interfaceConfig.UnitTargetStyle or "BOX"

   local padding = tonumber(interfaceConfig.UnitTargetPadding) or 0
   local innerBorderPad = padding - BORDER_THICKNESS
   SetEdgeBandPoints(softFrame.borderEdges, softFrame, padding, innerBorderPad)
   SetCornerPoints(softFrame.cornerEdges, softFrame, padding, innerBorderPad)

   local stripPad = math.max(0, innerBorderPad)
   softFrame.stripPad = stripPad
   SetEdgeBandPoints(softFrame.padStrips, softFrame, stripPad, 0)

   if softFrame.backdropFrame then
      local inset = math.min(padding, 0)
      softFrame.backdropFrame:ClearAllPoints()
      softFrame.backdropFrame:SetPoint("TOPLEFT", softFrame, "TOPLEFT", -inset, inset)
      softFrame.backdropFrame:SetPoint("BOTTOMRIGHT", softFrame, "BOTTOMRIGHT", inset, -inset)
   end

   local fillPct = tonumber(interfaceConfig.UnitTargetFillAlpha)
   if fillPct == nil then
      fillPct = 40
   end
   fillPct = math.max(0, math.min(100, fillPct))
   softFrame.fillAlpha = fillPct / 100

   Visuals.Sync(softFrame)
end

-- begin: UpdateHighlight helpers
local function ShowHighlightState(softFrame, state)
   softFrame.currentState = state
   Visuals.Sync(softFrame)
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
   softFrame.currentState = nil
   Visuals.HideAll(softFrame)
   if softFrame:IsShown() then
      softFrame:Hide()
   end
end
