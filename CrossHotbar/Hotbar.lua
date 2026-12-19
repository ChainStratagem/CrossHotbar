local ADDON, addon = ...
local config = addon.Config
local HotbarButton = addon.HotbarButton
local HotbarCluster = addon.HotbarCluster

-------------------------------------------------------------------------------
-- Hotbar Config Option Lists
-------------------------------------------------------------------------------

local HKEYList = {
   {"_SHP", true},
   {"_LTR", true},
}
addon:ActionListAdd("HotbarHKEYTypes", "CATEGORY_HOTBAR_KEY", HKEYList)

local WXHBList = {
   {"HIDE", true},
   {"FADE", true},
   {"SHOW", true}
}
addon:ActionListAdd("HotbarWXHBTypes", "CATEGORY_HOTBAR_WXHB", WXHBList)

local WXHBSizeList = {
   {"4BTN", true},
   {"8BTN", true},
}
addon:ActionListAdd("HotbarWXHBSizeTypes", "CATEGORY_HOTBAR_WXHB_SIZE", WXHBSizeList)

local DDAAList = {
   {"DADA", true},
   {"DDAA", true},
}
addon:ActionListAdd("HotbarDDAATypes", "CATEGORY_HOTBAR_DDAA", DDAAList)

local CondLayoutList = {
   {"EXPANDED", 0},
   {"FACE", 1},
   {"DPAD", 2}
}
addon:ActionListAdd("HotbarCondLayoutTypes", "CATEGORY_HOTBAR_COND_LAYOUT", CondLayoutList)
addon.HotbarCondLayoutClusterMap = addon:ActionListToTable(CondLayoutList)

local CROSSHOTBAR_SHOW_GRID_REASON = 256

-------------------------------------------------------------------------------
-- Hotbar Mixin Setup & Structure
-------------------------------------------------------------------------------

local defaultLayout = HotbarCluster.GetLayout("DADA")

HotbarMixin = {
   Padding = defaultLayout.Padding,
   LHotbar = defaultLayout.LHotbar,
   RHotbar = defaultLayout.RHotbar,
   RLHotbar = defaultLayout.RLHotbar,
   LRHotbar = defaultLayout.LRHotbar,
   PulseEnabled = false
}

function HotbarMixin:SetHotbarLayout(layouttype, wxhbsize)
   local layout = HotbarCluster.GetLayout(layouttype, wxhbsize)
   self.Padding = layout.Padding
   self.LHotbar = layout.LHotbar
   self.RHotbar = layout.RHotbar
   self.RLHotbar = layout.RLHotbar
   self.LRHotbar = layout.LRHotbar
end

function HotbarMixin:OnLoad()
   self:RegisterEvent("PLAYER_ENTERING_WORLD")
   self:RegisterEvent("UPDATE_BINDINGS")
   self:RegisterEvent("GAME_PAD_ACTIVE_CHANGED")
end

function HotbarMixin:SetupHotbar()
   self.Anchors = {}
   self.Clusters = {}
   self.Highlights = {}
   self:SetAttribute("expActive", self:GetAttribute("activestate"))
   self:SetAttribute("expDim", self:GetAttribute("dimstate"))
   self:SetAttribute("expIdle", self:GetAttribute("idlestate"))
   local expType = 0
   if self.Type == "LHotbar" then expType = 1
   elseif self.Type == "RHotbar" then expType = 2 end
   self:SetAttribute("expType", expType)
   self:SetAttribute("expAlwaysVisible", false)
   self:SetAttribute("isPossess", false)

   self:AddActionBar()
   self:AddBindingFunc()
   self:AddPageHandler()
   self:AddCondLayoutHandler()
   self:AddVisibilityHandler()
   self:AddModHandler()

   if addon.ActionSlots then
      addon.ActionSlots.ApplyBarAttributes(self)
   end

   local pageindex = self:GetAttribute("pageindex")
   local pageprefix = self:GetAttribute("pageprefix")

   UnregisterStateDriver(self, 'page')
   RegisterStateDriver(self, 'page', pageprefix .. pageindex)
end

function HotbarMixin:AddActionBar()
   self.Buttons = {}
   local barName = self:GetName()
   if not self.BtnPrefix or self.BtnPrefix == "" then
      self.BtnPrefix = (barName or ("WXHB" .. (self.Type or "Hotbar"))) .. "Button"
   end

   for c = 1, 3 do
      local cluster = HotbarCluster.Create(self, c, self.BtnPrefix)
      self.Anchors[c] = cluster.anchor
      self.Clusters[c] = cluster
      self.Highlights[c] = cluster.highlight
      SecureHandlerSetFrameRef(self, "Cluster" .. c, cluster)

      for k = 1, 4 do
         local i = (c - 1) * 4 + k
         self.Buttons[i] = cluster.buttons[k]
      end
   end

   for i, button in ipairs(self.Buttons) do
      SecureHandlerSetFrameRef(self, 'ActionButton' .. i, button)
   end
   SecureHandlerSetFrameRef(self, 'ActionBar', self)
end

function HotbarMixin:RegisterHotbarButtons(RegisterFunc)
   for _, button in ipairs(self.Buttons) do
      RegisterFunc(button)
   end
end

function HotbarMixin:AddOverrideKeyBindings(ConfigBindings, ExpBindings)
   for i, button in ipairs(self.Buttons) do
      local index = button.slotIndex or i
      local keyName = "HOTBARBTN" .. index
      local list = ConfigBindings[keyName]
      local expList = ExpBindings and ExpBindings[keyName] or nil
      HotbarButton.SetOverrideBindings(button, list, expList)
   end
end

-------------------------------------------------------------------------------
-- Secure Handlers
-------------------------------------------------------------------------------

function HotbarMixin:AddBindingFunc()
   self:SetAttribute('SetHotbarBindings', [[
      local currentstate = self:GetAttribute("currentstate")
      local activestate  = self:GetAttribute("activestate")
      local expActive    = self:GetAttribute("expActive")
      local expanded     = self:GetAttribute("expanded") or 0
      local modifier     = self:GetAttribute("modifier")

      local mainActive  = (currentstate ~= 0 and currentstate == activestate)
      local expIsActive = (currentstate ~= 0 and currentstate == expActive)

      if mainActive then
         local mainExpanded = (expanded ~= 0 and activestate == expActive)
         for i = 1, 8 do
            local b = self:GetFrameRef('ActionButton' .. i)
            if b then
               b:ClearBindings()
               if not mainExpanded then
                  local key = b:GetAttribute('over_key' .. modifier)
                  if key and key ~= "" then
                     b:SetBindingClick(true, key, b:GetName(), "LeftButton")
                  end
               end
            end
         end
      end

      if expIsActive then
         local prefix = (expanded ~= 0) and 'exp_key' or 'over_key'
         for i = 9, 12 do
            local b = self:GetFrameRef('ActionButton' .. i)
            if b then
               b:ClearBindings()
               local key = b:GetAttribute(prefix .. modifier)
               if key and key ~= "" then
                  b:SetBindingClick(true, key, b:GetName(), "LeftButton")
               end
            end
         end
      end

      self:CallMethod("UpdateHotkeys")
   ]])
end

function HotbarMixin:AddPageHandler()
   self:SetAttribute("UpdateButtonActions", [[
      local page = tonumber(self:GetAttribute("actionpage")) or 1
      local basePage = tonumber(self:GetAttribute("pageindex")) or page
      local condCluster = self:GetAttribute("condCluster") or 0
      local condPage = self:GetAttribute("condPage") or 0
      local condOut = self:GetAttribute("condOut")
      local condStart = (condCluster - 1) * 4 + 1
      local condEnd = condStart + 3
      local isPossess = self:GetAttribute("isPossess")
      for i = 1, 12 do
         local b = self:GetFrameRef("ActionButton" .. i)
         if b then
            local targetPage, logicalIdx
            if condCluster > 0 and condPage > 0 and i >= condStart and i <= condEnd then
               targetPage = condPage
               logicalIdx = 9 + (i - condStart)
            elseif condOut and i >= 9 then
               targetPage = basePage
               logicalIdx = i
            else
               targetPage = page
               logicalIdx = i
            end
            local slot
            if slotMain and not isPossess then
               if logicalIdx <= 8 then
                  local m = slotMain[targetPage]
                  if m then
                     slot = m + slotOff[logicalIdx]
                  end
               else
                  local e = slotExp[targetPage]
                  if e then
                     slot = e + (logicalIdx - 9)
                  end
               end
            end
            if not slot then
               slot = (targetPage - 1) * 12 + logicalIdx
            end
            b:SetAttribute("action", slot)
         end
      end
   ]])
   self:SetAttribute("_onstate-page", [[
      local isPossess = (newstate == "possess" or newstate == "11")
      if isPossess then
         if HasVehicleActionBar() then
            newstate = GetVehicleBarIndex()
         elseif HasOverrideActionBar() then
            newstate = GetOverrideBarIndex()
         elseif HasTempShapeshiftActionBar() then
            newstate = GetTempShapeshiftBarIndex()
         elseif HasBonusActionBar() then
            newstate = GetBonusBarIndex()
         else
            newstate = nil
         end
         if not newstate then
            print("Unknown page state")
            newstate = 12
         end
      end
      for i = 1, 12 do
         local button = self:GetFrameRef('ActionButton' .. i)
         button:SetAttribute('actionpage', newstate)
      end

      self:SetAttribute('actionpage', newstate)
      self:SetAttribute('isPossess', isPossess)
      self:RunAttribute("UpdateButtonActions")

      local numPage = tonumber(newstate) or 0
      local basePage = tonumber(self:GetAttribute("pageindex")) or 0
      local isShift = (not isPossess) and (numPage > 0) and (numPage ~= basePage)
      self:SetAttribute("isConditionalShift", isShift)
      self:SetAttribute("shiftedPage", isShift and numPage or 0)

      local chb = self:GetFrameRef("Crosshotbar")
      if chb and chb:GetAttribute("UpdateCondLayout") then
         chb:RunAttribute("UpdateCondLayout")
      end
   ]])
end

function HotbarMixin:AddCondLayoutHandler()
   self:SetAttribute("SetCondLayout", [[
      local targetCluster, page, placedOut = ...
      placedOut = placedOut and true or false
      local prevCluster = self:GetAttribute("condCluster") or 0
      local prevPage = self:GetAttribute("condPage") or 0
      local prevOut = self:GetAttribute("condOut") and true or false
      if prevCluster == targetCluster and prevPage == page and prevOut == placedOut then
         return
      end
      self:SetAttribute("condCluster", targetCluster)
      self:SetAttribute("condPage", page)
      self:SetAttribute("condOut", placedOut)
      self:RunAttribute("UpdateButtonActions")
   ]])
end

function HotbarMixin:AddVisibilityHandler()
   --[[
      Changes for Midnight are removing the spell alert when hiding buttons.
      To workaround this issue the following function will change the Alpha
      and MouseEnable to simulate a hide until a better solution is found.
   --]]
   self:SetAttribute('SetVisibility', [[
      local mainVisible, expVisible = ...
      local wxhbtype     = self:GetAttribute("wxhbtype")
      local currentstate = self:GetAttribute("currentstate") or 0
      local expanded     = self:GetAttribute("expanded") or 0
      local activestate  = self:GetAttribute("activestate")
      local expActive    = self:GetAttribute("expActive")
      local mainActive   = (currentstate ~= 0 and currentstate == activestate)
      local expIsActive  = (currentstate ~= 0 and currentstate == expActive)
      local mainExpanded = (expanded == 1 and activestate == expActive) and 1 or 0
      local expShow      = (wxhbtype ~= "HIDE") or (expanded == 1)

      if mainVisible then
         local scale = 1.00
         if currentstate ~= 0 then
            scale = (mainActive and mainExpanded == 0) and 1.10 or 0.90
         end
         for c = 1, 2 do
            local cluster = self:GetFrameRef('Cluster' .. c)
            if cluster then
               cluster:SetScale(scale)
            end
         end
      end

      if expVisible then
         local scale = (expIsActive and expanded == 1) and 1.10 or 1.00
         local cluster = self:GetFrameRef('Cluster3')
         if cluster then
            cluster:SetScale(scale)
         end
      end

      self:CallMethod("UpdateVisibility", mainVisible, expVisible, mainExpanded, expanded)

      for i = 1, 8 do
         local button = self:GetFrameRef('ActionButton' .. i)
         if mainVisible then
            if mainExpanded == 1 then
               button:Disable()
            else
               button:Enable()
            end
            button:EnableMouse(true)
         else
            button:EnableMouse(false)
            button:Disable()
         end
      end

      for i = 9, 12 do
         local button = self:GetFrameRef('ActionButton' .. i)
         if expVisible then
            if expShow then
               button:Enable()
            else
               button:Disable()
            end
            button:EnableMouse(expShow)
         else
            button:EnableMouse(false)
            button:Disable()
         end
      end

      self:SetAttribute('visibility', mainVisible)
      self:SetAttribute('expVisibility', expVisible)
   ]])

   self:SetAttribute('SetTriggerState', [[
      local newstate, rawExpanded, forceRefresh = ...
      local activestate = self:GetAttribute("activestate")
      local dimstate    = self:GetAttribute("dimstate")
      local idlestate   = self:GetAttribute("idlestate")
      local expActive   = self:GetAttribute("expActive")
      local expDim      = self:GetAttribute("expDim")
      local expIdle     = self:GetAttribute("expIdle")
      local expAlways   = self:GetAttribute("expAlwaysVisible")
      local laststate   = self:GetAttribute("currentstate")
      local prevVis     = self:GetAttribute("visibility")
      local prevExpVis  = self:GetAttribute("expVisibility")
      local prevExp     = self:GetAttribute("expanded") or 0

      local enable = prevExp
      if rawExpanded ~= nil then
         local expType = self:GetAttribute("expType") or 0
         enable = 0
         if rawExpanded ~= 0 and (expType == 0 or rawExpanded == expType) then
            enable = 1
         end
         self:SetAttribute("expanded", enable)
      end

      self:SetAttribute("currentstate", newstate)

      local mainActive  = (newstate == activestate)
      local mainVisible = mainActive or (newstate == idlestate) or (newstate == dimstate)
      local expIsActive = (newstate == expActive)
      local expVisible  = expAlways or expIsActive or (newstate == expIdle) or (newstate == expDim)

      local wasMainActive = (laststate == activestate or laststate == 99)
      local wasExpActive  = (laststate == expActive or laststate == 99)

      if not forceRefresh and laststate ~= 99
         and not mainVisible and not expVisible
         and not prevVis and not prevExpVis
         and not wasMainActive and not wasExpActive
      then
         return
      end

      if not mainActive and wasMainActive then
         for i = 1, 8 do
            local b = self:GetFrameRef('ActionButton' .. i)
            if b then b:ClearBindings() end
         end
      end
      if not expIsActive and wasExpActive then
         for i = 9, 12 do
            local b = self:GetFrameRef('ActionButton' .. i)
            if b then b:ClearBindings() end
         end
      end

      self:RunAttribute("SetVisibility", mainVisible, expVisible)
      if mainActive or expIsActive then
         self:RunAttribute("SetHotbarBindings")
      elseif forceRefresh or wasMainActive or wasExpActive or (enable ~= prevExp) then
         self:CallMethod("UpdateHotkeys")
      end
   ]])

   self:SetAttribute('_onstate-hotbar-visibility', [[
      self:RunAttribute("SetTriggerState", newstate, nil, true)
   ]])
end

function HotbarMixin:AddModHandler()
   self:SetAttribute('_onstate-hotbar-modifier', [[
      local nextMod = 1 + newstate
      if self:GetAttribute("modifier") == nextMod then
         return
      end
      self:SetAttribute("modifier", nextMod)

      local currentstate = self:GetAttribute("currentstate") or 0
      local activestate  = self:GetAttribute("activestate")
      local expActive    = self:GetAttribute("expActive")
      if currentstate ~= 0 and (currentstate == activestate or currentstate == expActive) then
         self:RunAttribute("SetHotbarBindings")
      end
   ]])
end

-------------------------------------------------------------------------------
-- Visuals, Layout & Config
-------------------------------------------------------------------------------

function HotbarMixin:UpdateVisibility(mainVisible, expVisible, mainExpanded, expExpanded)
   local mainAlpha = (mainExpanded == 1) and self.ExpandedAlpha2 or 1.0
   local mainBling = (mainExpanded ~= 1) and self.PulseEnabled or false
   local mainClear = (mainExpanded == 1)
   local mainDesat = (mainExpanded == 1) and self.DesatExpanded or false

   for c = 1, 2 do
      self.Clusters[c]:SetVisualState(mainVisible, mainAlpha, mainBling, mainClear, mainDesat)
   end

   local expAlpha = (expExpanded == 1) and 1.0 or self.ExpandedAlpha1
   local expBling
   if expExpanded == 1 then
      expBling = self.PulseEnabled
   else
      expBling = (self.ExpandedAlpha1 ~= 0)
   end
   local expClear = (expExpanded ~= 1)
   self.Clusters[3]:SetVisualState(expVisible, expAlpha, expBling, expClear, nil)
end

function HotbarMixin:UpdateHotbar()
   if InCombatLockdown() then return end
   local slotKeys = self[self.Type]
   if not slotKeys then return end

   local mxw = 0
   local mxh = 0
   for _, button in ipairs(self.Buttons) do
      local width = math.ceil(button:GetWidth() + 0.5)
      width = width + width % 2
      local height = math.ceil(button:GetHeight() + 0.5)
      height = height + height % 2
      if mxw < width then mxw = width end
      if mxh < height then mxh = height end
   end

   mxw = mxw + self.Padding
   mxh = mxh + self.Padding

   self:SetSize(mxw * 12 - 4, mxh)

   for c = 1, 3 do
      self.Clusters[c]:UpdateLayout(self, slotKeys[c], mxw, mxh)
   end
end

function HotbarMixin:getGroupAnchors()
   return self.Clusters
end

function HotbarMixin:UpdateHotkeys()
   local mainVisible  = self:GetAttribute('visibility')
   local expVisible   = self:GetAttribute('expVisibility')
   local currentstate = self:GetAttribute("currentstate")
   local activestate  = self:GetAttribute("activestate")
   local expActive    = self:GetAttribute("expActive")
   local expanded     = self:GetAttribute("expanded") or 0
   local modifier     = self:GetAttribute("modifier")

   local mainIsActive = mainVisible and currentstate ~= 0 and currentstate == activestate
   local expIsActive  = expVisible and currentstate ~= 0 and currentstate == expActive
   local mainExpanded = (expanded ~= 0 and activestate == expActive)

   local showMainKeys = mainIsActive and not mainExpanded
   for c = 1, 2 do
      self.Clusters[c]:UpdateHotkeys(showMainKeys, 'over_hotkey', modifier, 1.0)
   end

   local expPrefix = (expanded ~= 0) and 'exp_hotkey' or 'over_hotkey'
   local expHLAlpha = (expanded == 0) and (self.ExpandedAlpha1 or 0.0) or 1.0
   self.Clusters[3]:UpdateHotkeys(expIsActive, expPrefix, modifier, expHLAlpha)
end

-- begin: Expanded alpha helpers
-- Used by: ShowGrid, ApplyConfig
local EXPANDED_ALPHA_MAP = {
   HIDE = 0.0,
   FADE = 0.5,
   SHOW = 1.0,
}

local function GetExpandedAlpha(wxhbType)
   return EXPANDED_ALPHA_MAP[wxhbType] or 0.5
end
-- end: Expanded alpha helpers

function HotbarMixin:ShowGrid(enable, pinButtons)
   local currentstate = self:GetAttribute("currentstate")

   if enable then
      self.ExpandedAlpha1 = 1.0
      self:SetAttribute("wxhbtype", "SHOW")
   else
      self.ExpandedAlpha1 = GetExpandedAlpha(config.Hotbar.WXHBType)
      self:SetAttribute("wxhbtype", config.Hotbar.WXHBType)
   end
   self:SetAttribute("state-hotbar-visibility", currentstate)

   local showButtonGrid = (enable and pinButtons) and true or false
   if self.Buttons then
      for _, button in ipairs(self.Buttons) do
         if button.SetShowGrid then
            button:SetShowGrid(showButtonGrid, CROSSHOTBAR_SHOW_GRID_REASON)
         end
      end
   end
end

function HotbarMixin:OnEvent(event, ...)
   if event == "PLAYER_ENTERING_WORLD" then
      local isInitialLogin, isReloadingUi = ...
      if isInitialLogin or isReloadingUi then
         local function HandleMasqueUpdates()
            self.PulseEnabled = HotbarButton.SyncMasqueMasks(self.Buttons)
         end

         HotbarButton.RegisterMasqueGroup(self.Buttons, self.Type, HandleMasqueUpdates)
         HandleMasqueUpdates()
         -- Re-measure after Masque skins buttons in case button size changed.
         self:UpdateHotbar()
      end
   elseif event == "UPDATE_BINDINGS" or event == "GAME_PAD_ACTIVE_CHANGED" then
      self:UpdateHotkeys()
   end
end

function HotbarMixin:ApplyConfig()
   local pageprefix = config.Hotbar[string.gsub(self.Type, 'Hotbar', 'PagePrefix')]
   local pageindex = config.Hotbar[string.gsub(self.Type, 'Hotbar', 'PageIndex')]
   local currentstate = self:GetAttribute("currentstate")

   self:SetAttribute('pageprefix', pageprefix)
   self:SetAttribute('pageindex', pageindex)
   if addon.ActionSlots then
      addon.ActionSlots.ApplyBarAttributes(self)
   end

   local curPage = tonumber(self:GetAttribute("actionpage")) or 0
   if curPage == pageindex then
      self:SetAttribute("isConditionalShift", false)
      self:SetAttribute("shiftedPage", 0)
   end
   self:Execute([[
      if self:GetAttribute("UpdateButtonActions") then
         self:RunAttribute("UpdateButtonActions")
      end
   ]])

   self.ExpandedAlpha1 = GetExpandedAlpha(config.Hotbar.WXHBType)

   local is8Btn = (config.Hotbar.WXHBSize == "8BTN")
   self:SetAttribute("expAlwaysVisible", is8Btn)
   if is8Btn and self.Type == "LRHotbar" then
      self:SetAttribute("expActive", 1)
      self:SetAttribute("expDim", 2)
      self:SetAttribute("expIdle", 0)
      self:SetAttribute("expType", 1)
   elseif is8Btn and self.Type == "RLHotbar" then
      self:SetAttribute("expActive", 2)
      self:SetAttribute("expDim", 1)
      self:SetAttribute("expIdle", 0)
      self:SetAttribute("expType", 2)
   else
      self:SetAttribute("expActive", self:GetAttribute("activestate"))
      self:SetAttribute("expDim", self:GetAttribute("dimstate"))
      self:SetAttribute("expIdle", self:GetAttribute("idlestate"))
      local expType = 0
      if self.Type == "LHotbar" then expType = 1
      elseif self.Type == "RHotbar" then expType = 2 end
      self:SetAttribute("expType", expType)
   end

   self:SetHotbarLayout(config.Hotbar.DDAAType, config.Hotbar.WXHBSize)
   self:SetAttribute("wxhbtype", config.Hotbar.WXHBType)
   self:SetAttribute("state-hotbar-visibility", currentstate)
end
