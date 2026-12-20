local ADDON, addon = ...
local config = addon.Config
local locale = addon.Locale

local GamePadModifierList = addon.GamePadModifierList

-------------------------------------------------------------------------------
-- Config Option Lists & Set Mapping
-------------------------------------------------------------------------------

local ActionList = {
   {"HOTBARBTN1", true},
   {"HOTBARBTN2", true},
   {"HOTBARBTN3", true},
   {"HOTBARBTN4", true},
   {"HOTBARBTN5", true},
   {"HOTBARBTN6", true},
   {"HOTBARBTN7", true},
   {"HOTBARBTN8", true},
   {"HOTBARBTN9", true},
   {"HOTBARBTN10", true},
   {"HOTBARBTN11", true},
   {"HOTBARBTN12", true}
}

addon:ActionListAdd("HotbarActions", "CATEGORY_HOTBAR_ACTIONS", ActionList, "NONE")
ActionList = addon:ActionListToTable(ActionList)

local ActionBarHideList = {
   {"HIDEALL", true},
   {"HIDEMAIN", true},
}
if addon:IsForever() then
   table.insert(ActionBarHideList, {"HIDEGAMEPAD", true})
end
table.insert(ActionBarHideList, {"NOHIDE", true})

addon:ActionListAdd("ActionBarHides", "CATEGORY_ACTIONBAR_HIDES", ActionBarHideList)

local VehicleHideList = {
   {"HIDEALL", true},
   {"NOHIDE", true}
}

addon:ActionListAdd("VehicleBarHides", "CATEGORY_VEHICLEBAR_HIDES", VehicleHideList)

local NUM_SETS = 7

local PAGE_PAIRS = {
   { 1, 2 },
   { 3, 4 },
   { 5, 6 },
   { 7, 8 },
   { 9, 10 },
   { 13, 14 },
}

-------------------------------------------------------------------------------
-- CrossHotbar Setup & Lifecycle
-------------------------------------------------------------------------------

CrossHotbarMixin = {}

-- begin: BuildSetMap helpers
local function FormatPairUsageTag(lInfo, rInfo)
   local lKind = lInfo and lInfo.kind or "OPEN"
   local rKind = rInfo and rInfo.kind or "OPEN"

   if lKind == "OPEN" and rKind == "OPEN" then
      return locale.HOTBAR_USAGE_FREE
   elseif lKind == "COND" and rKind == "COND" then
      return locale.HOTBAR_USAGE_COND
   end

   local tags = {}
   local seen = {}
   local function AddTags(info)
      if info and info.tags then
         for _, t in ipairs(info.tags) do
            if not seen[t] then
               seen[t] = true
               table.insert(tags, t)
            end
         end
      end
   end
   AddTags(lInfo)
   AddTags(rInfo)
   return table.concat(tags, "/")
end

local function GetPairBucket(lInfo, rInfo)
   local lKind = lInfo and lInfo.kind or "OPEN"
   local rKind = rInfo and rInfo.kind or "OPEN"
   if lKind == "OPEN" and rKind == "OPEN" then
      return 1
   elseif lKind == "MAIN" or rKind == "MAIN" then
      return 5
   elseif lKind == "OPEN" or rKind == "OPEN" then
      return 2
   elseif lKind == "BACK" or rKind == "BACK" then
      return 3
   else
      return 4
   end
end
-- end: BuildSetMap helpers

function CrossHotbarMixin:BuildSetMap()
   local roles = addon:GetActionPageRoles(config.Hotbar)
   local candidates = {}

   for idx, pair in ipairs(PAGE_PAIRS) do
      local rPage, lPage = pair[1], pair[2]
      local lInfo = roles[lPage]
      local rInfo = roles[rPage]
      table.insert(candidates, {
         rPage  = rPage,
         lPage  = lPage,
         bucket = GetPairBucket(lInfo, rInfo),
         order  = idx,
         tag    = FormatPairUsageTag(lInfo, rInfo),
      })
   end

   table.sort(candidates, function(a, b)
      if a.bucket ~= b.bucket then
         return a.bucket < b.bucket
      end
      return a.order < b.order
   end)

   self.SetConfig = {
      [1] = {
         rPage = config.Hotbar.RPageIndex,
         lPage = config.Hotbar.LPageIndex,
         tag   = locale.HOTBAR_USAGE_MAIN,
         isMain = true,
      },
   }

   for i, entry in ipairs(candidates) do
      local setIdx = i + 1
      self.SetConfig[setIdx] = entry
      if not InCombatLockdown() then
         self:SetAttribute("setR_" .. setIdx, entry.rPage)
         self:SetAttribute("setL_" .. setIdx, entry.lPage)
      end
   end

   if not InCombatLockdown() then
      self:SetAttribute("numSets", NUM_SETS)
   end
end

function CrossHotbarMixin:SetupCrosshotbar()   
   self.appliedActionBarHide = config.Interface.ActionBarHide
   self.appliedVehicleBarHide = config.Interface.VehicleBarHide
   self:HideActionBars(config.Interface.ActionBarHide)
   self:HideVehicleElements(config.Interface.VehicleBarHide)
   
   self.Hotbars = { self.LHotbar, self.RHotbar, self.LRHotbar, self.RLHotbar }

   SecureHandlerSetFrameRef(self.LHotbar, 'Crosshotbar', self)
   SecureHandlerSetFrameRef(self.RHotbar, 'Crosshotbar', self)

   for i, hotbar in ipairs(self.Hotbars) do
      SecureHandlerSetFrameRef(self, 'Hotbar' .. i, hotbar)
      hotbar:SetupHotbar()
   end

   local HotbarCluster = addon.HotbarCluster
   if HotbarCluster and HotbarCluster.CreateWideHighlight then
      self.WideHighlights = {
         HotbarCluster.CreateWideHighlight(
            self, self.LHotbar.Clusters[1], self.LHotbar.Clusters[2]
         ),
         HotbarCluster.CreateWideHighlight(
            self, self.RHotbar.Clusters[1], self.RHotbar.Clusters[2]
         ),
         HotbarCluster.CreateWideHighlight(
            self, self.LRHotbar.Clusters[1], self.LRHotbar.Clusters[2]
         ),
         HotbarCluster.CreateWideHighlight(
            self, self.RLHotbar.Clusters[1], self.RLHotbar.Clusters[2]
         ),
         HotbarCluster.CreateWideHighlight(
            self, self.LHotbar.Clusters[3], self.LRHotbar.Clusters[3]
         ),
         HotbarCluster.CreateWideHighlight(
            self, self.RHotbar.Clusters[3], self.RLHotbar.Clusters[3]
         ),
      }
   end

   self:BuildSetMap()

   local savedSet = addon:GetConfigDBValue("ActiveSet")
   if not InCombatLockdown() then
      if savedSet and savedSet >= 1 and savedSet <= NUM_SETS then
         self:SetAttribute("activeset", savedSet)
      else
         self:SetAttribute("activeset", 1)
      end
   end

   self:SetupPageStatus()

   if addon.ActionSlots then
      addon.ActionSlots.InitTransitions()
   end

   if CrossHotbarQuickPanel then
      CrossHotbarQuickPanel:Init(self)
   end
   if WXHBCrossHotbarMover then
      WXHBCrossHotbarMover:Init()
   end
end

function CrossHotbarMixin:RegisterHotbarButtons(RegisterFunc)
   for _, hotbar in ipairs(self.Hotbars) do
      hotbar:RegisterHotbarButtons(RegisterFunc)
   end
end

function CrossHotbarMixin:ApplyConfig()
   local bindings = {}
   local nbindings = #GamePadModifierList + 1
   for action in pairs(ActionList) do
      bindings[action] = {}
      for i = 1, nbindings do
         table.insert(bindings[action], {"", ""})
      end
   end

   for button, attributes in pairs(config.PadActions) do
      if ActionList[attributes.TRIGACTION] then
         bindings[attributes.TRIGACTION][1][1] = attributes.BIND
         bindings[attributes.TRIGACTION][1][2] = addon:GetButtonHotKey(button)
      end
   end

   for i,modifier in ipairs(GamePadModifierList) do
      for button, attributes in pairs(config.PadActions) do
         if ActionList[ attributes[modifier .. "TRIGACTION"] ] then
            bindings[ attributes[modifier .. "TRIGACTION"] ][1+i][1] = attributes.BIND
            bindings[ attributes[modifier .. "TRIGACTION"] ][1+i][2] = addon:GetButtonHotKey(button)
         end
      end
   end

   if config.Hotbar.WXHBSize == "8BTN" then
      -- In 8-button WXHB mode, copy all ActionUI modifier layers (Default,
      -- SPADL, SPADR, PPADL, PPADR) of HOTBARBTN1..8 onto the front expanded
      -- clusters (1..4 on L/R, 5..8 on LR/RL). Leave LR/RL non-expanded
      -- slots 9..12 empty so they never conflict with L/R modifier layers.
      local frontExpBindings = {
         HOTBARBTN9  = bindings["HOTBARBTN1"],
         HOTBARBTN10 = bindings["HOTBARBTN2"],
         HOTBARBTN11 = bindings["HOTBARBTN3"],
         HOTBARBTN12 = bindings["HOTBARBTN4"],
      }
      self.LHotbar:AddOverrideKeyBindings(bindings, frontExpBindings)
      self.RHotbar:AddOverrideKeyBindings(bindings, frontExpBindings)

      local backBindings = {}
      for action, list in pairs(bindings) do
         backBindings[action] = list
      end
      local emptySlots = {}
      for j = 1, nbindings do
         emptySlots[j] = { "", "" }
      end
      for k = 9, 12 do
         backBindings["HOTBARBTN" .. k] = emptySlots
      end
      local backExpBindings = {
         HOTBARBTN9  = bindings["HOTBARBTN5"],
         HOTBARBTN10 = bindings["HOTBARBTN6"],
         HOTBARBTN11 = bindings["HOTBARBTN7"],
         HOTBARBTN12 = bindings["HOTBARBTN8"],
      }
      self.LRHotbar:AddOverrideKeyBindings(backBindings, backExpBindings)
      self.RLHotbar:AddOverrideKeyBindings(backBindings, backExpBindings)
   else
      -- In 4-button WXHB mode, keep the default layer [1] of HOTBARBTN1..4
      -- across all modifier indices (matching legacy 4-button behavior).
      local exp4Bindings = {}
      for k = 1, 4 do
         local list = {}
         for j = 1, nbindings do
            list[j] = bindings["HOTBARBTN" .. k][1]
         end
         exp4Bindings["HOTBARBTN" .. (8 + k)] = list
      end
      self.LHotbar:AddOverrideKeyBindings(bindings, exp4Bindings)
      self.RHotbar:AddOverrideKeyBindings(bindings, exp4Bindings)
      self.LRHotbar:AddOverrideKeyBindings(bindings, exp4Bindings)
      self.RLHotbar:AddOverrideKeyBindings(bindings, exp4Bindings)
   end

   self:BuildSetMap()

   local condCluster = (addon.HotbarCondLayoutClusterMap
      and addon.HotbarCondLayoutClusterMap[config.Hotbar.CondLayoutType]) or 0
   self:SetAttribute("condLayoutCluster", condCluster)

   for _, hotbar in ipairs(self.Hotbars) do
      hotbar:ApplyConfig()
   end

   local activeset = self:GetAttribute("activeset")
   if not activeset then
      activeset = addon:GetConfigDBValue("ActiveSet") or 1
   end
   if activeset < 1 or activeset > NUM_SETS then
      activeset = 1
   end
   self:SetAttribute("activeset", activeset)
   self:Execute([[
      local activeset = self:GetAttribute("activeset") or 1
      self:RunAttribute("ApplyPageState", activeset)
   ]])
   
   self:UpdateCrosshotbar()
   self:ScaleCrosshotbar()

   if self:IsGridPinned() then
      self:ShowGrid(true, true)
   end

   if self.appliedActionBarHide ~= nil
      and config.Interface.ActionBarHide ~= self.appliedActionBarHide
   then
      self.appliedActionBarHide = config.Interface.ActionBarHide
      addon.Events:TriggerEvent("RELOAD_REQUIRED")
   end
   if self.appliedVehicleBarHide ~= nil
      and config.Interface.VehicleBarHide ~= self.appliedVehicleBarHide
   then
      self.appliedVehicleBarHide = config.Interface.VehicleBarHide
      addon.Events:TriggerEvent("RELOAD_REQUIRED")
   end
end

function CrossHotbarMixin:OnLoad()
   self:SetAttribute("hotbarModifier", 0)
   self:AddTriggerHandler()
   self:AddShoulderHandler()
   self:AddPaddleHandler()
   self:AddCondLayoutHandler()
   self:AddPageHandler()
   
   addon.Crosshotbar = self

   self:RegisterEvent("PLAYER_ENTERING_WORLD")
   self:RegisterEvent("PLAYER_REGEN_DISABLED")
   self:RegisterEvent("PLAYER_REGEN_ENABLED")
   self:RegisterEvent("PLAYER_LOGOUT")
   self:RegisterEvent("ACTIONBAR_SHOWGRID")
   self:RegisterEvent("ACTIONBAR_HIDEGRID")
   
   addon:AddInitCallback(GenerateClosure(self.SetupCrosshotbar, self))
   addon:AddApplyCallback(GenerateClosure(self.ApplyConfig, self)) 
end

function CrossHotbarMixin:StepSet(delta)
   if InCombatLockdown() then return end
   local numSets = self:GetAttribute("numSets") or NUM_SETS
   local cur = self:GetAttribute("activeset") or 1
   local newset = ((cur - 1 + delta) % numSets) + 1
   self:SetAttribute("state-page", newset)
end

function CrossHotbarMixin:SetBarLocked(locked)
   if WXHBCrossHotbarMover then
      WXHBCrossHotbarMover:SetLocked(locked)
   end
end

function CrossHotbarMixin:OnEvent(event, ...)
   if ( event == "PLAYER_ENTERING_WORLD" ) then
      local isInitialLogin, isReloadingUi = ...
      if not InCombatLockdown() then
         if isInitialLogin or isReloadingUi then
            self:ScaleCrosshotbar()
         else
            self:UpdateCrosshotbar()
            self:Execute([[
               local activeset = self:GetAttribute("activeset") or 1
               self:RunAttribute("ApplyPageState", activeset)
            ]])
         end
         if self:GetSetDisplayMode() ~= "HIDE" then
            self.PageStatusFrame:Show()
         end
      end
   elseif ( event == "PLAYER_REGEN_DISABLED" ) then
      if WXHBCrossHotbarMover then
         WXHBCrossHotbarMover.isDragging = nil
         WXHBCrossHotbarMover.DragTexture:Hide()
      end
      if CrossHotbarQuickPanel and CrossHotbarQuickPanel:IsShown() then
         CrossHotbarQuickPanel:Hide()
      end
      self:ShowGrid(false, false)
   elseif ( event == "PLAYER_REGEN_ENABLED" ) then
      if self.gridShown and not self:IsGridPinned() then
         self:ShowGrid(false, false)
      end
   elseif ( event == "ACTIONBAR_SHOWGRID" ) then
      if not InCombatLockdown() and
         not self:IsGridPinned() then 
         self:ShowGrid(true, false)
      end
   elseif ( event == "ACTIONBAR_HIDEGRID" ) then
      if not InCombatLockdown() and
         not self:IsGridPinned() then 
         self:ShowGrid(false, false)
      end
   elseif ( event == "PLAYER_LOGOUT" ) then
      local activeset = self:GetAttribute("activeset")
      addon:SetConfigDBValue("ActiveSet", activeset)
   end
end

-------------------------------------------------------------------------------
-- Secure Handlers
-------------------------------------------------------------------------------

function CrossHotbarMixin:AddTriggerHandler()
   self:SetAttribute('SetTriggerState', [[
      local triggerstate, expanded = ...
      self:SetAttribute("triggerstate", triggerstate)
      self:SetAttribute("expanded", expanded)

      local state = 0
      if triggerstate == 6 or triggerstate == 2 then
         state = 1
      elseif triggerstate == 7 or triggerstate == 1 then
         state = 2
      elseif triggerstate == 3 then
         state = 3
      elseif triggerstate == 5 then
         state = 4
      end

      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar' .. i)
         hotbar:RunAttribute("SetTriggerState", state, expanded)
      end
   ]])
end

function CrossHotbarMixin:AddShoulderHandler()
   self:SetAttribute('_onstate-shoulder', [[
      local index = 0
      if newstate == 6 or newstate == 3 or newstate == 2 then
         index = 1
      elseif newstate == 7 or newstate == 5 or newstate == 1 then
         index = 2
      end
      if self:GetAttribute("hotbarModifier") == index then
         return
      end
      self:SetAttribute("hotbarModifier", index)
      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar' .. i)
         hotbar:SetAttribute("state-hotbar-modifier", index)
      end
   ]])
end

function CrossHotbarMixin:AddPaddleHandler()
   self:SetAttribute('_onstate-paddle', [[
      local index = 0
      if newstate == 6 or newstate == 3 or newstate == 2 then
         index = 3
      elseif newstate == 7 or newstate == 5 or newstate == 1 then
         index = 4
      end
      if self:GetAttribute("hotbarModifier") == index then
         return
      end
      self:SetAttribute("hotbarModifier", index)
      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar' .. i)
         hotbar:SetAttribute("state-hotbar-modifier", index)
      end
   ]])
end

function CrossHotbarMixin:AddCondLayoutHandler()
   self:SetAttribute("condLayoutCluster", 0)
   self:SetAttribute("UpdateCondLayout", [[
      local condCluster = self:GetAttribute("condLayoutCluster") or 0
      local activeset = self:GetAttribute("activeset") or 1
      local lBar = self:GetFrameRef("Hotbar1")
      local rBar = self:GetFrameRef("Hotbar2")
      if not lBar or not rBar then return end

      local lPage = 0
      local rPage = 0
      if condCluster > 0 and activeset == 1 then
         local lShift = lBar:GetAttribute("isConditionalShift")
         local rShift = rBar:GetAttribute("isConditionalShift")
         if rShift and not lShift then
            lPage = rBar:GetAttribute("shiftedPage") or 0
         elseif lShift and not rShift then
            rPage = lBar:GetAttribute("shiftedPage") or 0
         end
      end

      if lBar:GetAttribute("SetCondLayout") then
         lBar:RunAttribute("SetCondLayout", condCluster, lPage, rPage > 0)
      end
      if rBar:GetAttribute("SetCondLayout") then
         rBar:RunAttribute("SetCondLayout", condCluster, rPage, lPage > 0)
      end
   ]])
end

function CrossHotbarMixin:AddPageHandler()
   self:SetAttribute("ApplyPageState", [[
      local newstate = ...
      self:SetAttribute("activeset", newstate)

      local rpage = self:GetAttribute("setR_" .. newstate) or 1
      local lpage = self:GetAttribute("setL_" .. newstate) or 2

      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar'..i)

         if newstate == 1 or i > 2 then
            local pageindex = hotbar:GetAttribute("pageindex")
            local pageprefix = hotbar:GetAttribute("pageprefix")
            RegisterStateDriver(hotbar, 'page', pageprefix .. pageindex)
         elseif i == 1 then
            RegisterStateDriver(hotbar, 'page', tostring(lpage))
         else
            RegisterStateDriver(hotbar, 'page', tostring(rpage))
         end
         hotbar:CallMethod("UpdateHotkeys")
      end

      self:RunAttribute("UpdateCondLayout")
      self:CallMethod("UpdatePageStatus")
   ]])
   self:SetAttribute('_onstate-page', [[
      self:RunAttribute("ApplyPageState", newstate)
   ]])
end


-------------------------------------------------------------------------------
-- Grid, Layout & Scaling
-------------------------------------------------------------------------------

function CrossHotbarMixin:IsGridPinned()
   return self.editMode
      or (CrossHotbarQuickPanel and CrossHotbarQuickPanel:IsShown())
      or (WXHBCrossHotbarMover and WXHBCrossHotbarMover.isDragging)
      or false
end

function CrossHotbarMixin:SetEditMode(enable)
   self.editMode = enable
   local pinned = self:IsGridPinned()
   self:ShowGrid(enable or pinned, pinned)
end

function CrossHotbarMixin:ShowGrid(enable, pinButtons)
   if not InCombatLockdown() then 
      if pinButtons == nil then
         pinButtons = self:IsGridPinned()
      end
      self.gridShown = enable and true or false
      if enable then
         self:SetFrameStrata("HIGH")
      else
         self:SetFrameStrata("MEDIUM")
      end
      for _, hotbar in ipairs(self.Hotbars) do
         hotbar:ShowGrid(enable, pinButtons)
      end
   end
end

function CrossHotbarMixin:UpdateCrosshotbar()
   for _, hotbar in ipairs(self.Hotbars) do
      hotbar:UpdateHotbar()
   end
   
   if self.PageStatusFrame and not InCombatLockdown() then
      self:UpdatePageStatus()
   end
end

function CrossHotbarMixin:ScaleCrosshotbar(scale)
   if not InCombatLockdown() then 
      if scale == nil then
         scale = addon:GetConfigDBValue("CrosshotbarScale")
         if scale == nil then
            scale = 1.0
         end
      else
         if scale < 0.5 or scale > 1.5 then
            scale = 1.0
         end
         addon:SetConfigDBValue("CrosshotbarScale", scale)
      end
      self:SetScale(scale)
      self.PageStatusFrame:SetScale(scale)
      local moverHeight = self:GetHeight() * 0.6 * scale
      WXHBCrossHotbarMover:SetHeight(math.max(36, moverHeight + 16))
      WXHBCrossHotbarMover.MoverTexture:SetHeight(moverHeight)
      WXHBCrossHotbarMover.DragTexture:SetWidth(self:GetWidth() * scale)
      WXHBCrossHotbarMover.DragTexture:SetHeight(self:GetHeight() * scale)
   end
end

