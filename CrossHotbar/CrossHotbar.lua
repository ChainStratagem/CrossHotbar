local ADDON, addon = ...
local config = addon.Config
local locale = addon.Locale

local GamePadModifierList = addon.GamePadModifierList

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
   {"HIDEMAIN", true},
   {"HIDEALL", true},
   {"NOHIDE", true}
}

addon:ActionListAdd("ActionBarHides", "CATEGORY_ACTIONBAR_HIDES", ActionBarHideList)
ActionBarHideList = addon:ActionListToTable(ActionBarHideList)

local VehicleHideList = {
   {"HIDEALL", true},
   {"NOHIDE", true}
}

addon:ActionListAdd("VehicleBarHides", "CATEGORY_VEHICLEBAR_HIDES", VehicleHideList)
VehicleHideList = addon:ActionListToTable(VehicleHideList)

local NUM_SETS = 7

local PAGE_PAIRS = {
   { 1, 2 },
   { 3, 4 },
   { 5, 6 },
   { 7, 8 },
   { 9, 10 },
   { 13, 14 },
}

local PageNames = {
   ["1"] = locale.HOTBAR_PAGE_SET_1,
   ["2"] = locale.HOTBAR_PAGE_SET_2,
   ["3"] = locale.HOTBAR_PAGE_SET_3,
   ["4"] = locale.HOTBAR_PAGE_SET_4,
   ["5"] = locale.HOTBAR_PAGE_SET_5,
   ["6"] = locale.HOTBAR_PAGE_SET_6,
   ["7"] = locale.HOTBAR_PAGE_SET_7,
}

local function ParseConditionalPages(prefix, outTable)
   if type(prefix) ~= "string" or prefix == "" then return end
   for clause in string.gmatch(prefix, "[^;]+") do
      local pageStr = string.match(clause, "%]%s*(%d+)%s*$")
         or string.match(clause, "^%s*(%d+)%s*$")
      if pageStr then
         local num = tonumber(pageStr)
         if num then
            outTable[num] = true
         end
      end
   end
end

function addon:GetActionPageRoles(hotbarCfg)
   local cfg = hotbarCfg or config.Hotbar
   local condPages = {}
   ParseConditionalPages(cfg.LPagePrefix, condPages)
   ParseConditionalPages(cfg.RPagePrefix, condPages)
   ParseConditionalPages(cfg.LRPagePrefix, condPages)
   ParseConditionalPages(cfg.RLPagePrefix, condPages)

   local roles = {}
   for _, p in ipairs(addon.ValidActionPages) do
      local isL    = (cfg.LPageIndex == p)
      local isR    = (cfg.RPageIndex == p)
      local isLR   = (cfg.LRPageIndex == p)
      local isRL   = (cfg.RLPageIndex == p)
      local isCond = (condPages[p] == true)

      local tags = {}
      if isL  then table.insert(tags, locale.HOTBAR_USAGE_LEFT)  end
      if isR  then table.insert(tags, locale.HOTBAR_USAGE_RIGHT) end
      if isLR then table.insert(tags, locale.HOTBAR_USAGE_LR)    end
      if isRL then table.insert(tags, locale.HOTBAR_USAGE_RL)    end
      if isCond then table.insert(tags, locale.HOTBAR_USAGE_COND) end

      local kind = "OPEN"
      if isL or isR then
         kind = "MAIN"
      elseif isLR or isRL then
         kind = "BACK"
      elseif isCond then
         kind = "COND"
      end

      roles[p] = {
         kind   = kind,
         isL    = isL,
         isR    = isR,
         isLR   = isLR,
         isRL   = isRL,
         isCond = isCond,
         tags   = tags,
      }
   end
   return roles
end

function addon:GetActionPageUsageLabel(page, hotbarCfg)
   local roles = self:GetActionPageRoles(hotbarCfg)
   local info = roles[page]
   local base = string.format(locale.HOTBAR_PAGE_OPTION_FORMAT, page)
   if info and #info.tags > 0 then
      return string.format("%s (%s)", base, table.concat(info.tags, "/"))
   end
   return base
end

local function FormatPairUsageTag(lInfo, rInfo)
   local lKind = lInfo and lInfo.kind or "OPEN"
   local rKind = rInfo and rInfo.kind or "OPEN"

   if lKind == "OPEN" and rKind == "OPEN" then
      return ""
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

CrossHotbarMixin = {
}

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
   
   self.LHotbar = { WXHBLHotbar1 }
   self.RHotbar = { WXHBRHotbar1 }
   self.MHotbar = { WXHBLRHotbar1, WXHBRLHotbar1 }
   
   SecureHandlerSetFrameRef(self, 'Hotbar1', WXHBLHotbar1)
   SecureHandlerSetFrameRef(self, 'Hotbar2', WXHBRHotbar1)
   SecureHandlerSetFrameRef(self, 'Hotbar3', WXHBLRHotbar1)
   SecureHandlerSetFrameRef(self, 'Hotbar4', WXHBRLHotbar1)

   SecureHandlerSetFrameRef(WXHBLHotbar1, 'Crosshotbar', self)
   SecureHandlerSetFrameRef(WXHBRHotbar1, 'Crosshotbar', self)

   for k,hotbar in pairs(self.LHotbar) do
      hotbar:SetupHotbar()
   end
   for k,hotbar in pairs(self.RHotbar) do
      hotbar:SetupHotbar()
   end
   for k,hotbar in pairs(self.MHotbar) do
      hotbar:SetupHotbar()
   end

   self:BuildSetMap()
   self:SetupPageStatus()

   if CrossHotbarQuickPanel then
      CrossHotbarQuickPanel.TitleText:SetText(locale.WXHB_QUICK_PANEL_TITLE)
      CrossHotbarQuickPanel.PresetLabel:SetText(locale.PRESET_DROPDOWN_LABEL)
      CrossHotbarQuickPanel.PresetDropdown:SetDefaultText(locale.PRESET_DROPDOWN_LABEL)
      CrossHotbarQuickPanel.PresetDropdown:SetupMenu(function(owner, rootDescription)
         rootDescription:CreateTitle(locale.PRESET_DROPDOWN_TITLE)
         for i, p in ipairs(CrossHotbar_DB.Presets) do
            rootDescription:CreateRadio(
               p.Name,
               function(idx) return CrossHotbar_DB.ActivePreset == idx end,
               function(idx)
                  CrossHotbar_DB.ActivePreset = idx
                  if addon.ConfigUI then
                     addon.ConfigUI.preset = idx
                  end
                  addon:StorePreset(config, CrossHotbar_DB.Presets[idx])
                  if addon.ConfigUI then
                     addon.ConfigUI:Refresh(true)
                  else
                     addon:ApplyConfig(true)
                  end
               end,
               i
            )
         end
      end)
      CrossHotbarQuickPanel.ScaleSlider.titleLabel = locale.WXHB_QUICK_PANEL_SCALE
      CrossHotbarQuickPanel.ScaleSlider.Title:SetText(locale.WXHB_QUICK_PANEL_SCALE)
      CrossHotbarQuickPanel.LockBarCheck.Label:SetText(locale.WXHB_QUICK_PANEL_LOCK_BAR)
      CrossHotbarQuickPanel.Options:SetText(locale.WXHB_QUICK_PANEL_OPTIONS)
   end
   if WXHBCrossHotbarMover then
      WXHBCrossHotbarMover.tooltipTitle = locale.WXHB_QUICK_PANEL_TITLE
      WXHBCrossHotbarMover.tooltipHint = locale.WXHB_MOVER_TOOLTIP
      WXHBCrossHotbarMover.tooltipHintLocked = locale.WXHB_MOVER_TOOLTIP_LOCKED
   end
   self:SetBarLocked(addon:GetConfigDBValue("BarLocked"))
end

function CrossHotbarMixin:SetupPageStatus()
   self.PageStatusFrame = CreateFrame("Button", nil, self:GetParent(), "SecureHandlerClickTemplate")
   self.PageStatusFrame.frameText = self.PageStatusFrame:CreateFontString(nil, "BACKGROUND", "GameFontNormal")
   self.PageStatusFrame.frameText:SetPoint("CENTER", self.PageStatusFrame, "CENTER", 0, 0)
   self.PageStatusFrame.frameText:SetJustifyH("CENTER") 
   self.PageStatusFrame.frameText:SetTextColor(1.0, 1.0, 0.8, 1.0)
   self.PageStatusFrame.frameText:SetFont("Interface\\AddOns\\" .. ADDON .. "\\Fonts\\Michroma\\Michroma-Regular.ttf", 14, "")
   self.PageStatusFrame.frameText:SetText(PageNames["1"])
   self.PageStatusFrame:SetSize(math.max(60, self.PageStatusFrame.frameText:GetWidth() + 8),
                                self.PageStatusFrame.frameText:GetHeight() + 4)
   self.PageStatusFrame:SetPoint("TOP", self, "BOTTOM", 0, -2)
   
   self.PageStatusFrame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
   SecureHandlerSetFrameRef(self.PageStatusFrame, 'Crosshotbar', addon.Crosshotbar)
   SecureHandlerWrapScript(self.PageStatusFrame, "OnClick", self.PageStatusFrame, [[
     local Crosshotbar = self:GetFrameRef('Crosshotbar')
     local numSets = Crosshotbar:GetAttribute("numSets") or 7
     local cur = Crosshotbar:GetAttribute("activeset") or 1
     if button == "LeftButton" then
        local newset = (cur % numSets) + 1
        Crosshotbar:SetAttribute("state-page", newset)
     elseif button == "RightButton" then
        local newset = ((cur - 2) % numSets) + 1
        Crosshotbar:SetAttribute("state-page", newset)
     end
   ]])
   
   self:UpdatePageStatus()
   self.PageStatusFrame:Hide()
end

function CrossHotbarMixin:RegisterHotbarButtons(RegisterFunc)
   WXHBLHotbar1:RegisterHotbarButtons(RegisterFunc)
   WXHBRHotbar1:RegisterHotbarButtons(RegisterFunc)
   WXHBLRHotbar1:RegisterHotbarButtons(RegisterFunc)
   WXHBRLHotbar1:RegisterHotbarButtons(RegisterFunc)
end

function CrossHotbarMixin:ApplyConfig()
   local bindings = {}
   local nbindings = #GamePadModifierList + 2
   for action,value in pairs(ActionList) do
      bindings[action] = {}
      for i = 1,nbindings do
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

   bindings["HOTBARBTN9"][nbindings] = bindings["HOTBARBTN1"][1]
   bindings["HOTBARBTN10"][nbindings] = bindings["HOTBARBTN2"][1]
   bindings["HOTBARBTN11"][nbindings] = bindings["HOTBARBTN3"][1]
   bindings["HOTBARBTN12"][nbindings] = bindings["HOTBARBTN4"][1]
   
   WXHBLHotbar1:AddOverrideKeyBindings(bindings)
   WXHBRHotbar1:AddOverrideKeyBindings(bindings)
   WXHBLRHotbar1:AddOverrideKeyBindings(bindings)
   WXHBRLHotbar1:AddOverrideKeyBindings(bindings)

   self:BuildSetMap()

   local condCluster = (addon.HotbarCondLayoutClusterMap
      and addon.HotbarCondLayoutClusterMap[config.Hotbar.CondLayoutType]) or 0
   self:SetAttribute("condLayoutCluster", condCluster)

   for k,hotbar in pairs(self.LHotbar) do
      hotbar:ApplyConfig()
   end
   for k,hotbar in pairs(self.RHotbar) do
      hotbar:ApplyConfig()
   end
   for k,hotbar in pairs(self.MHotbar) do
      hotbar:ApplyConfig()
   end 

   local activeset = self:GetAttribute("activeset") or 1
   if activeset < 1 or activeset > NUM_SETS then
      activeset = 1
   end
   self:SetAttribute("activeset", activeset)
   self:Execute([[
      local activeset = self:GetAttribute("activeset") or 1
      self:RunAttribute("ApplyPageState", activeset)
   ]])
   
   self:UpdateCrosshotbar()

   if self:IsGridPinned() then
      self:ShowGrid(true, true)
   end

   if CrossHotbarQuickPanel and CrossHotbarQuickPanel.PresetDropdown then
      CrossHotbarQuickPanel.PresetDropdown:Update()
   end

   if self.appliedActionBarHide ~= nil and config.Interface.ActionBarHide ~= self.appliedActionBarHide then
      self.appliedActionBarHide = config.Interface.ActionBarHide
      if addon.ConfigUI and addon.ConfigUI.MarkReloadRequired then
         addon.ConfigUI:MarkReloadRequired()
      end
   end
   if self.appliedVehicleBarHide ~= nil and config.Interface.VehicleBarHide ~= self.appliedVehicleBarHide then
      self.appliedVehicleBarHide = config.Interface.VehicleBarHide
      if addon.ConfigUI and addon.ConfigUI.MarkReloadRequired then
         addon.ConfigUI:MarkReloadRequired()
      end
   end
end

function CrossHotbarMixin:OnLoad()
   self:AddTriggerHandler()
   self:AddShoulderHandler()
   self:AddPaddleHandler()
   self:AddExpandHandler()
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

function CrossHotbarMixin:GetSetStatusText(setIdx)
   local idx = setIdx or self:GetAttribute("activeset") or 1
   local baseName = PageNames[tostring(idx)] or ("SET " .. tostring(idx))
   local info = self.SetConfig and self.SetConfig[idx]
   if not info then
      return baseName
   end
   if info.isMain then
      return string.format("%s  [%s]", baseName, info.tag)
   end
   if info.tag and info.tag ~= "" then
      return string.format("%s  [%d:%d %s]", baseName, info.lPage, info.rPage, info.tag)
   end
   return string.format("%s  [%d:%d]", baseName, info.lPage, info.rPage)
end

function CrossHotbarMixin:StepSet(delta)
   if InCombatLockdown() then return end
   local numSets = self:GetAttribute("numSets") or NUM_SETS
   local cur = self:GetAttribute("activeset") or 1
   local newset = ((cur - 1 + delta) % numSets) + 1
   self:SetAttribute("state-page", newset)
end

function CrossHotbarMixin:SetBarLocked(locked)
   locked = locked and true or false
   addon:SetConfigDBValue("BarLocked", locked)
   if WXHBCrossHotbarMover then
      WXHBCrossHotbarMover.barLocked = locked
      WXHBCrossHotbarMover.MoverTexture:SetAlpha(locked and 0.35 or 1.0)
   end
   if CrossHotbarQuickPanel and CrossHotbarQuickPanel.LockBarCheck then
      CrossHotbarQuickPanel.LockBarCheck:SetChecked(locked)
   end
end

function CrossHotbarMixin:UpdatePageStatus()
   local activeset = self:GetAttribute("activeset")
   local statusText = activeset and self:GetSetStatusText(activeset)
   if statusText and self.PageStatusFrame then
      self.PageStatusFrame.frameText:SetText(statusText)
      if not InCombatLockdown() then
         self.PageStatusFrame:SetSize(
            math.max(60, self.PageStatusFrame.frameText:GetStringWidth() + 8),
            self.PageStatusFrame.frameText:GetStringHeight() + 4
         )
      end
   end
   if statusText and CrossHotbarQuickPanel and CrossHotbarQuickPanel.PageText then
      CrossHotbarQuickPanel.PageText:SetText(statusText)
   end
end

function CrossHotbarMixin:OnEvent(event, ...)
   if ( event == "PLAYER_ENTERING_WORLD" ) then
      local isInitialLogin, isReloadingUi = ...
      self:UpdateCrosshotbar()
      
      local activeset = self:GetAttribute("activeset")
      
      if isInitialLogin or isReloadingUi then    
         local configset = addon:GetConfigDBValue("ActiveSet")
         if configset and configset >= 1 and configset <= NUM_SETS then
            activeset = configset
         end
         self:ScaleCrosshotbar()
      end     
      
      self:SetAttribute("activeset", activeset)
      self:Execute([[
         local activeset = self:GetAttribute("activeset") or 1
         self:RunAttribute("ApplyPageState", activeset)
      ]])
      self.PageStatusFrame:Show()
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

function CrossHotbarMixin:AddTriggerHandler()
   self:SetAttribute('_onstate-trigger', [[
      self:SetAttribute("triggerstate", newstate)
      local expanded = self:GetAttribute("expanded")

      local state = 0
      if newstate == 6 or newstate == 2 then state = 1 end
      if newstate == 7 or newstate == 1 then state = 2 end
      if newstate == 3 then state = 3 end
      if newstate == 5 then state = 4 end

      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar'..i)
         hotbar:SetAttribute("state-hotbar-expanded", expanded)
         hotbar:SetAttribute("state-hotbar-visibility", state)
      end
  ]])
end

function CrossHotbarMixin:AddShoulderHandler()
   self:SetAttribute('_onstate-shoulder', [[
      local index = 0
      if newstate == 6 or newstate == 3 or newstate == 2 then
         index = 1
      end
      if newstate == 7 or newstate == 5 or newstate == 1 then
         index = 2
      end
      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar'..i)
         hotbar:SetAttribute("state-hotbar-modifier", index)
      end
   ]])
end

function CrossHotbarMixin:AddPaddleHandler()
   self:SetAttribute('_onstate-paddle', [[
      local index = 0
      if newstate == 6 or newstate == 3 or newstate == 2 then
         index = 3
      end
      if newstate == 7 or newstate == 5 or newstate == 1 then
         index = 4
      end
      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar'..i)
         hotbar:SetAttribute("state-hotbar-modifier", index)
      end
   ]])
end

function CrossHotbarMixin:AddExpandHandler()
   self:SetAttribute('_onstate-expanded', [[
      self:SetAttribute("expanded", newstate)
  ]])
   self:SetAttribute('update-expanded', [[
      local expanded = self:GetAttribute("expanded")
      for i = 1, 4 do
         local hotbar = self:GetFrameRef('Hotbar'..i)
         hotbar:SetAttribute("state-hotbar-expanded", expanded)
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
      for k,hotbar in pairs(self.LHotbar) do            
         hotbar:ShowGrid(enable, pinButtons)
      end
      for k,hotbar in pairs(self.RHotbar) do        
         hotbar:ShowGrid(enable, pinButtons)
      end
      for k,hotbar in pairs(self.MHotbar) do        
         hotbar:ShowGrid(enable, pinButtons)
      end
   end                           
end

function CrossHotbarMixin:UpdateCrosshotbar()
   for k,hotbar in pairs(self.LHotbar) do
      hotbar:UpdateHotbar()
   end
   for k,hotbar in pairs(self.RHotbar) do
      hotbar:UpdateHotbar()
   end
   for k,hotbar in pairs(self.MHotbar) do
      hotbar:UpdateHotbar()
   end
   
   if self.PageStatusFrame and not InCombatLockdown() then
      self.PageStatusFrame:SetSize(
         math.max(60, self.PageStatusFrame.frameText:GetStringWidth() + 8),
         self.PageStatusFrame.frameText:GetStringHeight() + 4
      )
      self.PageStatusFrame:ClearAllPoints()
      self.PageStatusFrame:SetPoint("TOP", self, "BOTTOM", 0, -2)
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

function CrossHotbarMixin:HideActionBar(actionbar)
   if actionbar then
      if actionbar.EndCaps then
         actionbar.EndCaps.LeftEndCap:SetShown(false)
         actionbar.EndCaps.RightEndCap:SetShown(false)
      end
      if actionbar.BorderArt then
         actionbar.BorderArt:SetTexture(nil)
      end
      if actionbar.Background then
         actionbar.Background:SetShown(false)
      end
      if actionbar.ActionBarPageNumber then
         actionbar.ActionBarPageNumber:SetShown(false)
         actionbar.ActionBarPageNumber.Text:SetShown(false)
      end
      
      if actionbar.system then
         actionbar["isShownExternal"] = nil
         local c = 42
         repeat
            if actionbar[c]  == nil then
               actionbar[c]  = nil
            end
            c = c + 1
         until issecurevariable(actionbar, "isShownExternal")
      end
      if actionbar.HideBase then
         actionbar:HideBase()
      else
         actionbar:Hide()
      end
      actionbar:ClearAllPoints()
      actionbar:SetParent(addon.UIHider)
      
      actionbar:UnregisterEvent("PLAYER_REGEN_ENABLED")
      actionbar:UnregisterEvent("PLAYER_REGEN_DISABLED")
      actionbar:UnregisterEvent("ACTIONBAR_SHOWGRID")
      actionbar:UnregisterEvent("ACTIONBAR_HIDEGRID")
      
      local containers = { actionbar:GetChildren() }
      for i,container in ipairs(containers) do
         local buttons = { container:GetChildren() }
         for j,button in ipairs(buttons) do
            button:Hide()
            button:UnregisterAllEvents()
            button:SetAttribute("statehidden", true)
         end
      end
   end
end

function CrossHotbarMixin:HideActionBars(hide)
   if hide == "HIDEALL" or
      hide == "HIDEMAIN" then
      local mainbarnames = {
         "MainMenuBar",
         "MainActionBar"
      }
      
      for _,barname in ipairs(mainbarnames) do
         self:HideActionBar(_G[barname])
      end
      
      local gamepadnames = {
         "GamepadMainActionBarFrame",
     --    "GamepadPersistentInputLegend",
         "GamepadActionBarEditFrame"
      }
      
      for _,barname in ipairs(gamepadnames) do
         self:HideGamepadBar(_G[barname])
      end
      
   end

   if hide == "HIDEALL" then
      local multibarnames = {
         "MultiBarLeft",
         "MultiBar5",
         "MultiBarBottomLeft",
         "MultiBarRight",
         "MultiBar6",
         "MultiBarBottomRight",
         "MultiBar7"
      }
      
      for _,barname in ipairs(multibarnames) do
         self:HideActionBar(_G[barname])
      end
   end
end

local hiddenGamepadBars = {}

local function ApplyHideGamepadBar(gamepadbar)
   if GamepadMode and gamepadbar then
      if not InCombatLockdown() or not gamepadbar:IsProtected() then
         if gamepadbar.HideBase then
            gamepadbar:HideBase()
         else
            gamepadbar:Hide()
         end
         gamepadbar:ClearAllPoints()
         gamepadbar:SetParent(addon.UIHider)
      end
      GamepadMode.UnregisterTargetModifierChanged(gamepadbar)
      GamepadMode.UnregisterInputModifierStateChangeCallback(gamepadbar)
      GamepadMode.UnregisterTargetModifierVisualStateChanged(gamepadbar)
      gamepadbar:UnregisterEvent("PLAYER_ENTERING_WORLD")
      gamepadbar:UnregisterEvent("PLAYER_ENTER_COMBAT")
      gamepadbar:UnregisterEvent("PLAYER_LEAVE_COMBAT")
      gamepadbar:UnregisterEvent("UPDATE_BINDINGS")
      gamepadbar:UnregisterEvent("UNIT_PET")
   end
end

function CrossHotbarMixin:HideGamepadBar(gamepadbar)
   if GamepadMode and gamepadbar then
      ApplyHideGamepadBar(gamepadbar)
      if not hiddenGamepadBars[gamepadbar] then
         local owner = {}
         hiddenGamepadBars[gamepadbar] = owner
         if EventUtil and EventUtil.ContinueOnVariablesLoaded then
            EventUtil.ContinueOnVariablesLoaded(function()
               ApplyHideGamepadBar(gamepadbar)
            end)
         end
         if InputUtil and InputUtil.RegisterForInterfaceTransitions and InputUtil.RegisterGamepadInit then
            InputUtil.RegisterForInterfaceTransitions(owner)
            InputUtil.RegisterGamepadInit(owner, function()
               RunNextFrame(function()
                  ApplyHideGamepadBar(gamepadbar)
               end)
            end)
         end
      end
   end
end

function CrossHotbarMixin:HideVehicleElements(hide)
   if "HIDEALL" == hide then
      OverrideActionBar:Hide()
      OverrideActionBar:SetParent(addon.UIHider)

      local function ShouldVehicleButtonBeShown()
         if not CanExitVehicle then
            return UnitOnTaxi("player")
         else
            return CanExitVehicle()
         end
      end

      function MainMenuBarVehicleLeaveButton_Update()
         if ShouldVehicleButtonBeShown() then
            MainMenuBarVehicleLeaveButton:Show()
            MainMenuBarVehicleLeaveButton:Enable()
         else
            MainMenuBarVehicleLeaveButton:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
            MainMenuBarVehicleLeaveButton:UnlockHighlight()
            MainMenuBarVehicleLeaveButton:Hide()
         end
      end
      
      hooksecurefunc(MainMenuBarVehicleLeaveButton, "Update", MainMenuBarVehicleLeaveButton_Update)
      
      -- remove EditMode hooks
      MainMenuBarVehicleLeaveButton.ClearAllPoints = nil
      MainMenuBarVehicleLeaveButton.SetPoint = nil
      MainMenuBarVehicleLeaveButton.SetScale = nil
      
      MainMenuBarVehicleLeaveButton:SetParent(self)
      MainMenuBarVehicleLeaveButton:SetScript("OnShow", nil)
      MainMenuBarVehicleLeaveButton:SetScript("OnHide", nil)
   end
end

