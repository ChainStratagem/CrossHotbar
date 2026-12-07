local ADDON, addon = ...
local config = addon.Config

local HKEYList = {
   {"_SHP", true},
   {"_LTR", true},
}
addon:ActionListAdd("HotbarHKEYTypes", "CATEGORY_HOTBAR_KEY", HKEYList)
HKEYList = addon:ActionListToTable(HKEYList)

local WXHBList = {
   {"HIDE", true},
   {"FADE", true},
   {"SHOW", true}
}
addon:ActionListAdd("HotbarWXHBTypes", "CATEGORY_HOTBAR_WXHB", WXHBList)
WXHBList = addon:ActionListToTable(WXHBList)

local WXHBSizeList = {
   {"4BTN", true},
   {"8BTN", true},
}
addon:ActionListAdd("HotbarWXHBSizeTypes", "CATEGORY_HOTBAR_WXHB_SIZE", WXHBSizeList)
WXHBSizeList = addon:ActionListToTable(WXHBSizeList)

local DDAAList = {
   {"DADA", true},
   {"DDAA", true},
}
addon:ActionListAdd("HotbarDDAATypes", "CATEGORY_HOTBAR_DDAA", DDAAList)
DDAAList = addon:ActionListToTable(DDAAList)

local CondLayoutList = {
   {"EXPANDED", 0},
   {"FACE", 1},
   {"DPAD", 2}
}
addon:ActionListAdd("HotbarCondLayoutTypes", "CATEGORY_HOTBAR_COND_LAYOUT", CondLayoutList)
CondLayoutList = addon:ActionListToTable(CondLayoutList)
addon.HotbarCondLayoutClusterMap = CondLayoutList

local DIAMOND_OFFSETS = {
   {  1.0,  0.0  }, -- 1: Right
   {  0.0,  0.60 }, -- 2: Top
   {  0.0, -0.60 }, -- 3: Bottom
   { -1.0,  0.0  }, -- 4: Left
}

local HOTKEY_OFFSETS = {
   {  0.0,       0.0      }, -- 1: Right
   { -1.0 / 3,   0.60 / 3 }, -- 2: Top
   { -1.0 / 3,  -0.60 / 3 }, -- 3: Bottom
   { -2.0 / 3,   0.0      }, -- 4: Left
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

local ThemeManager = {
   MasqueCallbacks = {}
}

function ThemeManager:MasqueCallback(masqueGroup, option, value)
   if masqueGroup and masqueGroup.Group and
      self.MasqueCallbacks[masqueGroup.Group] then
      for _,callback in ipairs(self.MasqueCallbacks[masqueGroup.Group]) do
         callback()
      end
   end
end

function ThemeManager:addButtons(buttons , groupName, callback)
   local Masque, MSQ_Version = LibStub('Masque', true)
   if Masque then
      local masqueGroup = Masque:Group(ADDON, groupName)      
      if masqueGroup then
         for i, button in ipairs(buttons) do
            masqueGroup:AddButton(button, nil, "Action")
         end        
         
         if self.MasqueCallbacks[groupName] == nil then
            self.MasqueCallbacks[groupName] = {}
         end
         
         table.insert(self.MasqueCallbacks[groupName], callback) 
         masqueGroup:RegisterCallback(self.MasqueCallback, self)
      end
   end
end

hooksecurefunc("ActionButton_UpdateRangeIndicator", function(button, checksRange, inRange)
   if button.chHotKey then
      if button.chHotKey:GetText() == RANGE_INDICATOR then      
         button.chHotKey:Hide()
      end
   end

   if button.chRangeOverlay then
      if checksRange and not inRange then
         button.chRangeOverlay:Show()
      elseif button.chRangeOverlay then
         button.chRangeOverlay:Hide()
      end
   end
      
   if button.chRangeDot then
      if checksRange then
         button.chRangeDot:Show()
         if inRange == false then
            button.chRangeDot:SetVertexColor(1.0, 0.1, 0.1)
         else
            button.chRangeDot:SetVertexColor(0.6, 0.6, 0.6)
         end
      else
         button.chRangeDot:Hide()
      end
   end
end)

HotbarMixin = {
   Padding = ClusterLayout["DADA"].Padding,
   LHotbar = ClusterLayout["DADA"].LHotbar,
   RHotbar = ClusterLayout["DADA"].RHotbar,
   RLHotbar = ClusterLayout["DADA"].RLHotbar,
   LRHotbar = ClusterLayout["DADA"].LRHotbar,
   PulseEnabled = false
}

function HotbarMixin:SetHotbarLayout(layouttype, wxhbsize)
   local key = (wxhbsize == "8BTN") and ((layouttype or "DADA") .. "_8BTN") or layouttype
   local layout = ClusterLayout[key] or ClusterLayout[layouttype] or ClusterLayout["DADA"]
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
   self:AddActionBar()
   self:AddBindingFunc()
   self:AddPageHandler()
   self:AddCondLayoutHandler()
   self:AddVisibilityHandler()
   self:AddModHandler()
   self:AddExpandHandler()
   
   local pageindex = self:GetAttribute("pageindex")
   local pageprefix = self:GetAttribute("pageprefix")
   
   UnregisterStateDriver(self, 'page')
   RegisterStateDriver(self, 'page', pageprefix .. pageindex)
end
      
function HotbarMixin:AddActionBar()
   self.Buttons = {}
   self.BtnPrefix = self:GetName() .. "Button"
   
   for c = 1, 3 do
      local anchor = CreateFrame("Frame", self:GetName() .. "Anchor" .. c, self)
      anchor:SetSize(1, 1)
      self.Anchors[c] = anchor

      local cluster = CreateFrame("Frame", self:GetName() .. "Cluster" .. c, anchor, "SecureHandlerBaseTemplate")
      cluster:SetPoint("CENTER", anchor, "CENTER", 0, 0)
      self.Clusters[c] = cluster
      SecureHandlerSetFrameRef(self, "Cluster" .. c, cluster)

      local highlight = CreateFrame("Frame", self:GetName() .. "Highlight" .. c, cluster, "SecureHandlerBaseTemplate")
      local tex = highlight:CreateTexture(nil, "BACKGROUND")
      tex:SetAllPoints()
      tex:SetAtlas("AftLevelup-WhiteIconGlow")
      tex:SetVertexColor(0.88, 0.78, 0.68, 0.58)
      highlight:SetFrameStrata("LOW")
      highlight:SetPoint("CENTER", cluster, "CENTER", 0, 0)
      highlight:SetFrameLevel(0)
      highlight:SetAlpha(0.0)
      self.Highlights[c] = highlight

      for k = 1, 4 do
         local i = (c - 1) * 4 + k
         self.Buttons[i] = CreateFrame("CheckButton", self.BtnPrefix .. i, cluster, "ActionBarButtonTemplate, SecureActionButtonTemplate")
         
         self.Buttons[i]:SetID(0)
         self.Buttons[i].slotIndex = i
         self.Buttons[i]:SetAttribute("slotIndex", i)
         self.Buttons[i]:SetAttribute("action", i)
         self.Buttons[i]:SetAttributeNoHandler("actions", i)
         self.Buttons[i]:SetAttribute("checkmouseovercast", true)
         self.Buttons[i]:SetAttribute("useOnKeyDown", true)
         -- Set attribute to tell Consoleport not to manage hotkey text.
         self.Buttons[i]:SetAttribute("ignoregamepadhotkey", true)

         local parentOverlay = self.Buttons[i].HotKey:GetParent()
         -- Custom range indicator
         self.Buttons[i].chRangeDot = parentOverlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
         self.Buttons[i].chRangeDot:SetText(RANGE_INDICATOR)
         self.Buttons[i].chRangeDot:SetSize(self.Buttons[i]:GetWidth(), 16)
         self.Buttons[i].chRangeDot:SetPoint("TOPLEFT", self.Buttons[i], "TOPLEFT")
         self.Buttons[i].chRangeDot:SetJustifyH("CENTER")
         self.Buttons[i].chRangeDot:Hide()
         -- Custom range overlay
         self.Buttons[i].chRangeOverlay = self.Buttons[i]:CreateTexture(nil, "ARTWORK", nil, 1)
         self.Buttons[i].chRangeOverlay:SetAllPoints(self.Buttons[i].icon)
         self.Buttons[i].chRangeOverlay:SetColorTexture(0, 0, 0, 0.5)
         if self.Buttons[i].IconMask then
            self.Buttons[i].chRangeOverlay:AddMaskTexture(self.Buttons[i].IconMask)
         end
         self.Buttons[i].chRangeOverlay:Hide()
         
         -- Custom hotkey
         self.Buttons[i].chHotKey = parentOverlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
         self.Buttons[i].chHotKey:SetText(RANGE_INDICATOR)
         self.Buttons[i].chHotKey:SetSize(self.Buttons[i]:GetWidth(), 16)
         self.Buttons[i].chHotKey:SetPoint("TOPRIGHT", self.Buttons[i], "TOPRIGHT")
         self.Buttons[i].chHotKey:SetJustifyH("RIGHT")
         self.Buttons[i].chHotKey:SetDrawLayer("OVERLAY", 6)
         self.Buttons[i].chHotKey:Hide()

         -- "Hide" native hotkey
         self.Buttons[i].HotKey:SetAlpha(0)
               
         self.Buttons[i].Name:ClearAllPoints()
         self.Buttons[i].Name:SetPoint("TOP", self.Buttons[i], "TOP", 0, -5)
         self.Buttons[i].Name:SetJustifyV("TOP")
         self.Buttons[i].Name:SetDrawLayer("OVERLAY", 1)
         
         -- Run click notifiers
         SecureHandlerWrapScript(self.Buttons[i], "OnClick", self.Buttons[i], [[
            if self:GetAttribute("ClickNotifier") ~= nil then
               self:RunAttribute("ClickNotifier", down)
            end
         ]])
         
         -- Block action for drag and drop, and resolve CAMERALOOKHOLD mouseover casting.
         SecureHandlerWrapScript(self.Buttons[i], "PreClick", self.Buttons[i], [[
            if down and IsShiftKeyDown() and self:IsUnderMouse(false) then
               self:SetAttribute("type", nil)
            elseif self:GetAttribute("type") == nil then
               self:SetAttribute("type", "action")
            end

            local unit = nil
            if down then
               local GamePad = self:GetFrameRef('GamePadButtons')
               if GamePad and GamePad:GetAttribute("Mouseover") and UnitExists("mouseover") then
                  local slot = self:GetAttribute("action")
                  if not slot then
                     local page = self:GetAttribute("actionpage")
                     local idx = self:GetAttribute("slotIndex")
                     if page and idx then
                        slot = idx + ((page - 1) * 12)
                     end
                  end
                  if slot then
                     local actionType, id = GetActionInfo(slot)
                     local helpful, harmful = false, false
                     if actionType == "spell" and id then
                        helpful = IsSpellHelpful(id)
                        harmful = IsSpellHarmful(id)
                     elseif actionType == "item" and id then
                        helpful = IsHelpfulItem(id)
                        harmful = IsHarmfulItem(id)
                     end
                     if (helpful and PlayerCanAssist("mouseover")) or (harmful and PlayerCanAttack("mouseover")) then
                        unit = "mouseover"
                     end
                  end
               end
            end
            self:SetAttribute("unit", unit)

            if self:GetAttribute("PreClickNotifier") ~= nil then
               self:RunAttribute("PreClickNotifier", down)
            end
         ]])
      end
   end
   
   for i,button in ipairs(self.Buttons) do
      SecureHandlerSetFrameRef(self, 'ActionButton'..i, button)
   end
   SecureHandlerSetFrameRef(self, 'ActionBar', self)
end

function HotbarMixin:RegisterHotbarButtons(RegisterFunc)
   for i,button in ipairs(self.Buttons) do
      RegisterFunc(button)
   end
end

function HotbarMixin:AddOverrideKeyBindings(ConfigBindings, ExpBindings)
   for i,button in ipairs(self.Buttons) do
      local index = button.slotIndex or i
      local list = ConfigBindings["HOTBARBTN"..index]
      for j, key in ipairs(list) do
         button:SetAttribute('over_key'..j, key[1])
         button:SetAttribute('over_hotkey'..j, key[2])
      end
      if ExpBindings and ExpBindings["HOTBARBTN"..index] then
         for j, key in ipairs(ExpBindings["HOTBARBTN"..index]) do
            button:SetAttribute('exp_key'..j, key[1])
            button:SetAttribute('exp_hotkey'..j, key[2])
         end
      end
      button:SetAttribute("numbindings", #list)
      button.chHotKey:SetText(RANGE_INDICATOR)
      button.chHotKey:Hide()
   end
end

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
            local b = self:GetFrameRef('ActionButton'..i)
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
            local b = self:GetFrameRef('ActionButton'..i)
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
      for i = 1, 12 do
         local b = self:GetFrameRef("ActionButton" .. i)
         if b then
            local slot
            if condCluster > 0 and condPage > 0 and i >= condStart and i <= condEnd then
               slot = (condPage - 1) * 12 + 9 + (i - condStart)
            elseif condOut and i >= 9 then
               slot = (basePage - 1) * 12 + i
            else
               slot = (page - 1) * 12 + i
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
      local button = self:GetFrameRef('ActionButton'..i)
      button:SetAttribute('actionpage', newstate)
   end
   
   self:SetAttribute('actionpage', newstate)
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

local function ClearButtonPushed(button)
   if button.SetButtonState and button:GetButtonState() == "PUSHED" then
      button:SetButtonState("NORMAL")
   end
   if button.PushedTexture then
      button.PushedTexture:Hide()
   end
   local pt = button.GetPushedTexture and button:GetPushedTexture()
   if pt and pt ~= button.PushedTexture then
      pt:Hide()
   end
end

function HotbarMixin:UpdateVisibility(mainVisible, expVisible, mainExpanded, expExpanded)
   for i = 1, 8 do
      local button = self.Buttons[i]
      if mainVisible then
         if mainExpanded == 1 then
            button:SetAlpha(self.ExpandedAlpha2)
            button.icon:SetDesaturated(self.DesatExpanded)
            button.cooldown:SetDrawBling(false)
            ClearButtonPushed(button)
         else
            button:SetAlpha(1.0)
            button.icon:SetDesaturated(false)
            button.cooldown:SetDrawBling(self.PulseEnabled)
         end
      else
         button:SetAlpha(0)
         button.cooldown:SetDrawBling(false)
         ClearButtonPushed(button)
      end
   end

   for i = 9, 12 do
      local button = self.Buttons[i]
      if expVisible then
         if expExpanded == 1 then
            button:SetAlpha(1.0)
            button.cooldown:SetDrawBling(self.PulseEnabled)
         else
            button:SetAlpha(self.ExpandedAlpha1)
            button.cooldown:SetDrawBling(self.ExpandedAlpha1 ~= 0)
            ClearButtonPushed(button)
         end
      else
         button:SetAlpha(0)
         button.cooldown:SetDrawBling(false)
         ClearButtonPushed(button)
      end
   end

   if not mainVisible then
      if self.Highlights[1] then self.Highlights[1]:SetAlpha(0.0) end
      if self.Highlights[2] then self.Highlights[2]:SetAlpha(0.0) end
   end
   if not expVisible then
      if self.Highlights[3] then self.Highlights[3]:SetAlpha(0.0) end
   end
end

function HotbarMixin:AddVisibilityHandler()
   --[[
      Changes for Midnight are removing the spell alert when hidding buttons.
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
            local cluster = self:GetFrameRef('Cluster'..c)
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
         local button = self:GetFrameRef('ActionButton'..i)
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
         local button = self:GetFrameRef('ActionButton'..i)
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
   self:SetAttribute('_onstate-hotbar-visibility', [[
      local activestate = self:GetAttribute("activestate")
      local dimstate    = self:GetAttribute("dimstate")
      local idlestate   = self:GetAttribute("idlestate")
      local expActive   = self:GetAttribute("expActive")
      local expDim      = self:GetAttribute("expDim")
      local expIdle     = self:GetAttribute("expIdle")
      local expAlways   = self:GetAttribute("expAlwaysVisible")
      local laststate   = self:GetAttribute("currentstate")

      self:SetAttribute("currentstate", newstate)

      local mainActive  = (newstate == activestate)
      local mainVisible = mainActive or (newstate == idlestate) or (newstate == dimstate)
      local expIsActive = (newstate == expActive)
      local expVisible  = expAlways or expIsActive or (newstate == expIdle) or (newstate == expDim)

      if not mainActive and (laststate == activestate or laststate == 99) then
         for i = 1, 8 do
            local b = self:GetFrameRef('ActionButton'..i)
            if b then b:ClearBindings() end
         end
      end
      if not expIsActive and (laststate == expActive or laststate == 99) then
         for i = 9, 12 do
            local b = self:GetFrameRef('ActionButton'..i)
            if b then b:ClearBindings() end
         end
      end

      self:RunAttribute("SetVisibility", mainVisible, expVisible)
      if mainActive or expIsActive then
         self:RunAttribute("SetHotbarBindings")
      else
         self:CallMethod("UpdateHotkeys")
      end
   ]])
end

function HotbarMixin:AddModHandler()
   self:SetAttribute('_onstate-hotbar-modifier', [[
      self:SetAttribute("modifier", 1+newstate)
      self:RunAttribute("SetHotbarBindings")
   ]])
end

function HotbarMixin:AddExpandHandler()
   self:SetAttribute('_onstate-hotbar-expanded', [[
      local mainVisible = self:GetAttribute('visibility')
      local expVisible  = self:GetAttribute('expVisibility')
      local expType     = self:GetAttribute('expType') or 0

      local enable = 0
      if newstate ~= 0 then
         if expType == 0 or newstate == expType then
            enable = 1
         end
      end
      self:SetAttribute("expanded", enable)

      if mainVisible or expVisible then
         self:RunAttribute("SetVisibility", mainVisible, expVisible)
      end
   ]])
end

local function RoundPixel(x)
   return x >= 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)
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
      local slotPos = CLUSTER_SLOTS[slotKeys[c]]
      local anchor  = self.Anchors[c]
      local cluster = self.Clusters[c]
      anchor:ClearAllPoints()
      anchor:SetPoint("CENTER", self, "CENTER", RoundPixel(slotPos[1] * mxw), RoundPixel(slotPos[2] * mxh))

      cluster:SetSize(RoundPixel(3.0 * mxw), RoundPixel(2.2 * mxh))
      cluster:ClearAllPoints()
      cluster:SetPoint("CENTER", anchor, "CENTER", 0, 0)

      local highlight = self.Highlights[c]
      if highlight then
         highlight:SetSize(RoundPixel(5.0 * mxw), RoundPixel(3.5 * mxh))
         highlight:SetFrameStrata("LOW")
         highlight:ClearAllPoints()
         highlight:SetPoint("CENTER", cluster, "CENTER", 0, 0)
         highlight:SetFrameLevel(0)
      end

      for k = 1, 4 do
         local i = (c - 1) * 4 + k
         local button = self.Buttons[i]
         local dOff = DIAMOND_OFFSETS[k]
         local hOff = HOTKEY_OFFSETS[k]
         local rOff = RANGEDOT_OFFSETS[k]

         button:SetScale(1.0)
         button:ClearAllPoints()
         button:SetPoint("CENTER", cluster, "CENTER", RoundPixel(dOff[1] * mxw), RoundPixel(dOff[2] * mxh))

         button.chHotKey:ClearAllPoints()
         button.chHotKey:SetPoint("CENTER", cluster, "CENTER", RoundPixel(hOff[1] * mxw), RoundPixel(hOff[2] * mxh))

         button.chRangeDot:SetJustifyH("CENTER")
         button.chRangeDot:ClearAllPoints()
         button.chRangeDot:SetPoint("CENTER", button, "CENTER", RoundPixel(rOff[1] * mxw), RoundPixel(rOff[2] * mxh))
      end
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
   local highlights   = { false, false, false }

   for i = 1, 8 do
      local button = self.Buttons[i]
      if mainIsActive and not mainExpanded then
         local key = button:GetAttribute('over_hotkey' .. modifier)
         if key and key ~= "" then
            button.chHotKey:Show()
            button.chHotKey:SetText(key)
            if i < 5 then
               highlights[1] = true
            else
               highlights[2] = true
            end
         else
            button.chHotKey:Hide()
            ClearButtonPushed(button)
         end
      else
         button.chHotKey:Hide()
         ClearButtonPushed(button)
      end
   end

   local expPrefix = (expanded ~= 0) and 'exp_hotkey' or 'over_hotkey'
   for i = 9, 12 do
      local button = self.Buttons[i]
      if expIsActive then
         local key = button:GetAttribute(expPrefix .. modifier)
         if key and key ~= "" then
            button.chHotKey:Show()
            button.chHotKey:SetText(key)
            highlights[3] = true
         else
            button.chHotKey:Hide()
            ClearButtonPushed(button)
         end
      else
         button.chHotKey:Hide()
         ClearButtonPushed(button)
      end
   end

   for i = 1, 2 do
      local highlight = self.Highlights[i]
      if highlight then
         highlight:SetAlpha((mainIsActive and highlights[i]) and 1.0 or 0.0)
      end
   end
   if self.Highlights[3] then
      if expIsActive and highlights[3] then
         if expanded == 0 then
            self.Highlights[3]:SetAlpha(self.ExpandedAlpha1 or 0.0)
         else
            self.Highlights[3]:SetAlpha(1.0)
         end
      else
         self.Highlights[3]:SetAlpha(0.0)
      end
   end
end

local CROSSHOTBAR_SHOW_GRID_REASON = 256

function HotbarMixin:ShowGrid(enable, pinButtons)
   local currentstate = self:GetAttribute("currentstate")

   if enable then
      self.ExpandedAlpha1 = 1.0
      self:SetAttribute("wxhbtype", "SHOW")
      self:SetAttribute("state-hotbar-visibility", currentstate)
      self:UpdateHotkeys()
   else
      if config.Hotbar.WXHBType == "HIDE" then
         self.ExpandedAlpha1 = 0.0
      end

      if config.Hotbar.WXHBType == "FADE" then
         self.ExpandedAlpha1 = 0.5
      end

      if config.Hotbar.WXHBType == "SHOW" then
         self.ExpandedAlpha1 = 1.0
      end
      self:SetAttribute("wxhbtype", config.Hotbar.WXHBType)
      self:SetAttribute("state-hotbar-visibility", currentstate)
      self:UpdateHotkeys()
   end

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

         --[[
            Range overlay mask updates for Masque changes.
            Cooldown pulse/bling is not hidden with SetAlpha
            The following callbacks attempt to detect and handle
            changes to button pulse enablement in a Masque group.
         --]]
         
         local function handleMasqueUpdates()
            self.PulseEnabled = false
            local buttons = self.Buttons
            for i, button in ipairs(buttons) do
               local overlay = button and button.chRangeOverlay
               if not overlay then return end

               if overlay.GetNumMaskTextures then
                  for i = overlay:GetNumMaskTextures(), 1, -1 do
                     local oldMask = overlay:GetMaskTexture(i)
                     if oldMask then
                        overlay:RemoveMaskTexture(oldMask)
                     end
                  end
               end

               if button.icon and button.icon.GetNumMaskTextures then
                  for i = 1, button.icon:GetNumMaskTextures() do
                     local mask = button.icon:GetMaskTexture(i)
                     if mask then
                        overlay:AddMaskTexture(mask)
                     end
                  end
               elseif button.IconMask then
                  overlay:AddMaskTexture(button.IconMask)
               end
               
               if button.cooldown ~= nil then
                  if button.cooldown:GetDrawBling() then
                     self.PulseEnabled = true
                  end
               end
            end
            local visibility = self:GetAttribute("visibility")
         end
         
         ThemeManager:addButtons(self.Buttons, self.Type, handleMasqueUpdates)
         handleMasqueUpdates()
         -- Re-measure after Masque skins buttons in case button size changed.
         self:UpdateHotbar()
      end
   elseif (event == "UPDATE_BINDINGS" or
           event == "GAME_PAD_ACTIVE_CHANGED") then
      self:UpdateHotkeys()
   end
end

function HotbarMixin:ApplyConfig()
   local pageprefix = config.Hotbar[string.gsub(self.Type, 'Hotbar', 'PagePrefix')]
   local pageindex = config.Hotbar[string.gsub(self.Type, 'Hotbar', 'PageIndex')]
   local currentstate = self:GetAttribute("currentstate")
   
   self:SetAttribute('pageprefix', pageprefix)
   self:SetAttribute('pageindex', pageindex)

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

   self:AddModHandler()

   self.ExpandedAlpha1 = 0.5 
   if config.Hotbar.WXHBType == "HIDE" then
      self.ExpandedAlpha1 = 0.0
   end

   if config.Hotbar.WXHBType == "FADE" then
      self.ExpandedAlpha1 = 0.5
   end

   if config.Hotbar.WXHBType == "SHOW" then
      self.ExpandedAlpha1 = 1.0
   end
   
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
   self:UpdateHotkeys()
end
