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

-- begin: UpdateLayout helpers
local function RoundPixel(x)
   return x >= 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)
end
-- end: UpdateLayout helpers

function ClusterMixin:UpdateLayout(bar, slotKey, mxw, mxh)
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

   if not visible and self.highlight then
      self.highlight:SetAlpha(0.0)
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

   if self.highlight then
      self.highlight:SetAlpha((active and anyBound) and highlightAlpha or 0.0)
   end
end

function HotbarCluster.Create(bar, clusterIndex, btnPrefix)
   local barName = bar:GetName()
   local anchorName = barName and (barName .. "Anchor" .. clusterIndex) or nil
   local clusterName = barName and (barName .. "Cluster" .. clusterIndex) or nil
   local highlightName = barName and (barName .. "Highlight" .. clusterIndex) or nil

   local anchor = CreateFrame("Frame", anchorName, bar)
   anchor:SetSize(1, 1)

   local cluster = CreateFrame("Frame", clusterName, anchor, "SecureHandlerBaseTemplate")
   cluster:SetPoint("CENTER", anchor, "CENTER", 0, 0)

   local highlight = CreateFrame("Frame", highlightName, cluster)
   local tex = highlight:CreateTexture(nil, "BACKGROUND")
   tex:SetAllPoints()
   tex:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Textures\\ClusterGlow.tga")
   tex:SetVertexColor(0.94, 0.91, 0.78, 0.68)
   highlight:SetFrameStrata("LOW")
   highlight:SetPoint("CENTER", cluster, "CENTER", 0, 0)
   highlight:SetFrameLevel(0)
   highlight:SetAlpha(0.0)

   cluster.anchor = anchor
   cluster.highlight = highlight
   cluster.buttons = {}

   for k = 1, 4 do
      local slotIndex = (clusterIndex - 1) * 4 + k
      cluster.buttons[k] = HotbarButton.Create(btnPrefix .. slotIndex, cluster, slotIndex)
   end

   Mixin(cluster, ClusterMixin)
   return cluster
end
