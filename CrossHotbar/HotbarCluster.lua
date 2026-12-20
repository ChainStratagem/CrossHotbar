local ADDON, addon = ...
local HotbarButton = addon.HotbarButton

local HotbarCluster = {}
addon.HotbarCluster = HotbarCluster

-------------------------------------------------------------------------------
-- Cluster Geometry & Layout Definitions
-------------------------------------------------------------------------------

local DIAMOND_OFFSETS = {
   {  1.0,  0.0  }, -- 1: Right
   {  0.0,  0.60 }, -- 2: Top
   {  0.0, -0.60 }, -- 3: Bottom
   { -1.0,  0.0  }, -- 4: Left
}

local RANGEDOT_OFFSETS = {
   {  0.25,  0.0  }, -- 1: Right
   {  0.0,   0.25 }, -- 2: Top
   {  0.0,  -0.25 }, -- 3: Bottom
   { -0.25,  0.0  }, -- 4: Left
}

local CLUSTER_SLOTS = {
   OUTER_L     = { -5.35, 0.0 },
   INNER_L     = { -1.85, 0.0 },
   INNER_R     = {  1.85, 0.0 },
   OUTER_R     = {  5.35, 0.0 },
   EXP_OUTER_L = { -7.10, 2.50 },
   EXP_INNER_L = { -3.60, 2.50 },
   EXP_INNER_R = {  3.60, 2.50 },
   EXP_OUTER_R = {  7.10, 2.50 },
}

local ClusterLayout = {
   ["DADA"] = {
      Padding  = 0.0,
      LHotbar  = { "INNER_L", "OUTER_L", "EXP_OUTER_L" },
      RHotbar  = { "OUTER_R", "INNER_R", "EXP_OUTER_R" },
      LRHotbar = { "INNER_R", "INNER_L", "EXP_OUTER_L" },
      RLHotbar = { "INNER_R", "INNER_L", "EXP_OUTER_R" },
   },
   ["DDAA"] = {
      Padding  = 0.0,
      LHotbar  = { "INNER_R", "OUTER_L", "EXP_OUTER_L" },
      RHotbar  = { "OUTER_R", "INNER_L", "EXP_OUTER_R" },
      LRHotbar = { "INNER_R", "INNER_L", "EXP_OUTER_L" },
      RLHotbar = { "INNER_R", "INNER_L", "EXP_OUTER_R" },
   },
   ["DADA_8BTN"] = {
      Padding  = 0.0,
      LHotbar  = { "INNER_L", "OUTER_L", "EXP_INNER_L" },
      RHotbar  = { "OUTER_R", "INNER_R", "EXP_OUTER_R" },
      LRHotbar = { "INNER_R", "INNER_L", "EXP_OUTER_L" },
      RLHotbar = { "INNER_R", "INNER_L", "EXP_INNER_R" },
   },
   ["DDAA_8BTN"] = {
      Padding  = 0.0,
      LHotbar  = { "INNER_R", "OUTER_L", "EXP_INNER_L" },
      RHotbar  = { "OUTER_R", "INNER_L", "EXP_OUTER_R" },
      LRHotbar = { "INNER_R", "INNER_L", "EXP_OUTER_L" },
      RLHotbar = { "INNER_R", "INNER_L", "EXP_INNER_R" },
   },
}

function HotbarCluster.GetLayout(layoutType, wxhbSize)
   local key = (wxhbSize == "8BTN") and ((layoutType or "DADA") .. "_8BTN") or layoutType
   return ClusterLayout[key] or ClusterLayout[layoutType] or ClusterLayout["DADA"]
end

-------------------------------------------------------------------------------
-- Cluster Mixin & Factory
-------------------------------------------------------------------------------

local ClusterMixin = {}

-- begin: Layout helpers
-- Used by: ClusterMixin:UpdateLayout, WideHighlightMixin:UpdateLayout
local function RoundPixel(x)
   return x >= 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)
end
-- end: Layout helpers

local ACTIVE_CLUSTER_SCALE = 1.10
local WIDE_MAX_DX = 4.0

function ClusterMixin:UpdateLayout(bar, slotKey, mxw, mxh)
   self.slotKey = slotKey
   self.mxw = mxw
   self.mxh = mxh

   local slotPos = CLUSTER_SLOTS[slotKey]
   local anchor = self.anchor
   anchor:ClearAllPoints()
   anchor:SetPoint(
      "CENTER", bar, "CENTER", RoundPixel(slotPos[1] * mxw), RoundPixel(slotPos[2] * mxh)
   )

   self:SetSize(RoundPixel(3.0 * mxw), RoundPixel(2.2 * mxh))
   self:ClearAllPoints()
   self:SetPoint("CENTER", anchor, "CENTER", 0, 0)

   local highlight = self.highlight
   if highlight then
      highlight:SetSize(RoundPixel(4.10 * mxw), RoundPixel(3.08 * mxh))
      highlight:SetFrameStrata("LOW")
      highlight:ClearAllPoints()
      highlight:SetPoint("CENTER", self, "CENTER", 0, 0)
      highlight:SetFrameLevel(0)
   end

   for k = 1, 4 do
      HotbarButton.SetLayout(
         self.buttons[k], self, DIAMOND_OFFSETS[k], RANGEDOT_OFFSETS[k], mxw, mxh, RoundPixel
      )
   end

   if self.wideHighlight then
      self.wideHighlight:UpdateLayout()
   end
end

function ClusterMixin:SyncHighlight()
   if self.wideHighlight then
      self.wideHighlight:Sync()
   elseif self.highlight then
      self.highlight:SetAlpha(self.wantHighlightAlpha or 0.0)
   end
end

function ClusterMixin:SetVisualState(visible, alpha, drawBling, clearPushed, desat)
   local btnAlpha = visible and alpha or 0
   local btnBling = visible and drawBling or false
   local btnClear = (not visible) or clearPushed
   local btnDesat = nil
   if visible then
      btnDesat = desat
   end

   for k = 1, 4 do
      HotbarButton.ApplyVisualState(self.buttons[k], btnAlpha, btnBling, btnClear, btnDesat)
   end

   if not visible then
      self.wantHighlightAlpha = 0.0
      self:SyncHighlight()
   end
end

function ClusterMixin:UpdateHotkeys(active, keyPrefix, modifier, highlightAlpha)
   local attrName = active and (keyPrefix .. modifier) or nil
   local anyBound = false
   for k = 1, 4 do
      if HotbarButton.UpdateHotkey(self.buttons[k], active, attrName) then
         anyBound = true
      end
   end

   self.wantHighlightAlpha = (active and anyBound) and (highlightAlpha or 0.0) or 0.0
   self:SyncHighlight()
end

-- begin: Glow helpers
-- Used by: HotbarCluster.Create, HotbarCluster.CreateWideHighlight
local function CreateGlowFrame(parent, name, textureFile)
   local glow = CreateFrame("Frame", name, parent)
   local tex = glow:CreateTexture(nil, "BACKGROUND")
   tex:SetAllPoints()
   tex:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Textures\\" .. textureFile)
   tex:SetVertexColor(0.94, 0.91, 0.78, 0.68)
   glow:SetFrameStrata("LOW")
   glow:SetFrameLevel(0)
   glow:SetAlpha(0.0)
   return glow
end
-- end: Glow helpers

function HotbarCluster.Create(bar, clusterIndex, btnPrefix)
   local barName = bar:GetName()
   local anchorName = barName and (barName .. "Anchor" .. clusterIndex) or nil
   local clusterName = barName and (barName .. "Cluster" .. clusterIndex) or nil
   local highlightName = barName and (barName .. "Highlight" .. clusterIndex) or nil

   local anchor = CreateFrame("Frame", anchorName, bar)
   anchor:SetSize(1, 1)

   local cluster = CreateFrame("Frame", clusterName, anchor, "SecureHandlerBaseTemplate")
   cluster:SetPoint("CENTER", anchor, "CENTER", 0, 0)

   local highlight = CreateGlowFrame(cluster, highlightName, "ClusterGlow.tga")
   highlight:SetPoint("CENTER", cluster, "CENTER", 0, 0)

   cluster.anchor = anchor
   cluster.highlight = highlight
   cluster.wantHighlightAlpha = 0.0
   cluster.buttons = {}

   for k = 1, 4 do
      local slotIndex = (clusterIndex - 1) * 4 + k
      cluster.buttons[k] = HotbarButton.Create(btnPrefix .. slotIndex, cluster, slotIndex)
   end

   Mixin(cluster, ClusterMixin)
   return cluster
end

-------------------------------------------------------------------------------
-- Two-Cluster Unified Wide Highlight
-------------------------------------------------------------------------------

local WideHighlightMixin = {}

function WideHighlightMixin:UpdateLayout()
   local a = self.clusterA
   local b = self.clusterB
   local posA = a and a.slotKey and CLUSTER_SLOTS[a.slotKey]
   local posB = b and b.slotKey and CLUSTER_SLOTS[b.slotKey]
   local mxw = a and a.mxw
   local mxh = a and a.mxh

   if not (posA and posB and mxw and mxh) then
      self.enabled = false
      self:Sync()
      return
   end

   local sameRow = math.abs(posA[2] - posB[2]) < 0.01
   local dx = math.abs(posB[1] - posA[1])
   self.enabled = sameRow and dx > 0 and dx <= WIDE_MAX_DX

   if self.enabled then
      local midX = (posA[1] + posB[1]) * 0.5
      local midY = posA[2]
      local w = RoundPixel((dx + 4.10 * ACTIVE_CLUSTER_SCALE) * mxw)
      local h = RoundPixel((3.08 * ACTIVE_CLUSTER_SCALE) * mxh)
      self:SetSize(w, h)
      self:SetFrameStrata("LOW")
      self:SetFrameLevel(0)
      self:ClearAllPoints()
      self:SetPoint(
         "CENTER", self.parentFrame, "CENTER",
         RoundPixel(midX * mxw), RoundPixel(midY * mxh)
      )
   end

   self:Sync()
end

function WideHighlightMixin:Sync()
   local a = self.clusterA
   local b = self.clusterB
   local alphaA = a and a.wantHighlightAlpha or 0.0
   local alphaB = b and b.wantHighlightAlpha or 0.0

   if self.enabled and alphaA > 0 and alphaB > 0 then
      self:SetAlpha(math.min(alphaA, alphaB))
      if a.highlight then a.highlight:SetAlpha(0.0) end
      if b.highlight then b.highlight:SetAlpha(0.0) end
   else
      self:SetAlpha(0.0)
      if a and a.highlight then a.highlight:SetAlpha(alphaA) end
      if b and b.highlight then b.highlight:SetAlpha(alphaB) end
   end
end

function HotbarCluster.CreateWideHighlight(parentFrame, clusterA, clusterB)
   local wide = CreateGlowFrame(parentFrame, nil, "ClusterGlowWide.tga")

   wide.parentFrame = parentFrame
   wide.clusterA = clusterA
   wide.clusterB = clusterB
   wide.enabled = false

   Mixin(wide, WideHighlightMixin)
   clusterA.wideHighlight = wide
   clusterB.wideHighlight = wide
   return wide
end
