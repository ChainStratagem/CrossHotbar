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
   {  1.0,  0.0 }, -- 1: Right
   {  0.0,  0.5 }, -- 2: Top
   {  0.0, -0.5 }, -- 3: Bottom
   { -1.0,  0.0 }, -- 4: Left
}

local HOTKEY_OFFSETS = {
   {  0.0,      0.0     }, -- 1: Right
   { -1.0 / 3,  0.5 / 3 }, -- 2: Top
   { -1.0 / 3, -0.5 / 3 }, -- 3: Bottom
   { -2.0 / 3,  0.0     }, -- 4: Left
}

local RANGEDOT_OFFSETS = {
   {  0.25,  0.0  }, -- 1: Right
   {  0.0,   0.25 }, -- 2: Top
   {  0.0,  -0.25 }, -- 3: Bottom
   { -0.25,  0.0  }, -- 4: Left
}

local CLUSTER_SLOTS = {
   OUTER_L = { -5.35, 0.0 },
   INNER_L = { -1.80, 0.0 },
   INNER_R = {  1.80, 0.0 },
   OUTER_R = {  5.35, 0.0 },
   EXP_L   = { -6.65, 2.5 },
   EXP_R   = {  6.65, 2.5 },
}

local ClusterLayout = {
   ["DADA"] = {
      Padding  = 0.0,
      LHotbar  = { "INNER_L", "OUTER_L", "EXP_L" },
      RHotbar  = { "OUTER_R", "INNER_R", "EXP_R" },
      LRHotbar = { "INNER_R", "INNER_L", "EXP_L" },
      RLHotbar = { "INNER_R", "INNER_L", "EXP_R" },
   },
   ["DDAA"] = {
      Padding  = 0.0,
      LHotbar  = { "INNER_R", "OUTER_L", "EXP_L" },
      RHotbar  = { "OUTER_R", "INNER_L", "EXP_R" },
      LRHotbar = { "INNER_R", "INNER_L", "EXP_L" },
      RLHotbar = { "INNER_R", "INNER_L", "EXP_R" },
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

function HotbarMixin:SetHotbarLayout(layouttype)
   local layout = ClusterLayout[layouttype] or ClusterLayout["DADA"]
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

function HotbarMixin:AddOverrideKeyBindings(ConfigBindings)
   for i,button in ipairs(self.Buttons) do
      local index = button.slotIndex or i
      for j, key in ipairs(ConfigBindings["HOTBARBTN"..index]) do
         button:SetAttribute('over_key'..j, key[1])
         button:SetAttribute('over_hotkey'..j, key[2])
      end
      button:SetAttribute("numbindings", #ConfigBindings["HOTBARBTN"..index])
      button.chHotKey:SetText(RANGE_INDICATOR)
      button.chHotKey:Hide()
   end
end

function HotbarMixin:AddBindingFunc()
   self:SetAttribute('SetHotbarBindings', [[
      local currentstate = self:GetAttribute("currentstate")
      local activestate = self:GetAttribute("activestate")
      local expanded = self:GetAttribute("expanded")
      local modifier = self:GetAttribute("modifier")
      if currentstate ~= 0 and currentstate == activestate then
         for i = 1, 12 do
            local b = self:GetFrameRef('ActionButton'..i)
            if b then
               b:ClearBindings()
               local nbindings = b:GetAttribute('numbindings')
               local idx = modifier
               if expanded ~= 0 then idx = nbindings end
               local key = b:GetAttribute('over_key' .. idx)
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

function HotbarMixin:UpdateVisibility(isshown, expanded)
   if isshown then
      for i, button in ipairs(self.Buttons) do
         if expanded == 1 then
            if i >= 9 then 
               button:SetAlpha(1.0)
               button.cooldown:SetDrawBling(self.PulseEnabled)
            else
               button:SetAlpha(self.ExpandedAlpha2)
               button.icon:SetDesaturated(self.DesatExpanded)
               button.cooldown:SetDrawBling(false)
               ClearButtonPushed(button)
            end
         else
            if i >= 9 then 
               button:SetAlpha(self.ExpandedAlpha1)
               button.cooldown:SetDrawBling(self.ExpandedAlpha1 ~= 0)
               ClearButtonPushed(button)
            else
               button:SetAlpha(1.0)
               button.icon:SetDesaturated(false)
               button.cooldown:SetDrawBling(self.PulseEnabled)
            end
         end
      end
   else
      for i, button in ipairs(self.Buttons) do
         button:SetAlpha(0)
         button.cooldown:SetDrawBling(false)
         ClearButtonPushed(button)
      end
      for _, highlight in ipairs(self.Highlights) do
         highlight:SetAlpha(0.0)
      end
   end
end

function HotbarMixin:AddVisibilityHandler()
   --[[
      Changes for Midnight are removing the spell alert when hidding buttons.
      To workaround this issue the following function will change the Alpha
      and MouseEnable to simulate a hide until a better solution is found.
   --]]
   self:SetAttribute('SetVisibility', [[
      local newstate = ...
      local wxhbtype = self:GetAttribute("wxhbtype")
      local expanded = self:GetAttribute('expanded')
      local exphide = wxhbtype ~= "HIDE" or expanded == 1

      self:CallMethod("UpdateVisibility", newstate, expanded)

      if newstate then
         for i = 1, 12 do
            local button = self:GetFrameRef('ActionButton'..i)
            if i >= 9 then
               if exphide then
                 button:Enable()
               else
                 button:Disable()
               end
               button:EnableMouse(exphide)
            else
               if expanded == 1 then
                 button:Disable()
               else
                 button:Enable()
               end
               button:EnableMouse(true)
            end
         end
      else   
         for i = 1, 12 do
            local button = self:GetFrameRef('ActionButton'..i)
            button:EnableMouse(false)
            button:Disable()
         end
      end

      self:SetAttribute('visibility', newstate)
   ]])
   self:SetAttribute('_onstate-hotbar-visibility', [[
      local activestate = self:GetAttribute("activestate")
      local dimstate    = self:GetAttribute("dimstate")
      local idlestate   = self:GetAttribute("idlestate")
      local laststate   = self:GetAttribute("currentstate")

      self:SetAttribute("currentstate", newstate)

      local isActive  = (newstate == activestate)
      local isVisible = isActive or (newstate == idlestate) or (newstate == dimstate)

      if not isActive and (laststate == activestate or laststate == 99) then
         for i = 1, 12 do
            local b = self:GetFrameRef('ActionButton'..i)
            if b then b:ClearBindings() end
         end
      end

      if isVisible then
         local scale = 1.00
         if isActive then
            scale = 1.15
         elseif newstate == dimstate then
            scale = 0.85
         end
         for c = 1, 3 do
            local cluster = self:GetFrameRef('Cluster'..c)
            if cluster then
               cluster:SetScale(scale)
            end
         end
         self:RunAttribute("SetVisibility", true)
         if isActive then
            self:RunAttribute("SetHotbarBindings")
         else
            self:CallMethod("UpdateHotkeys")
         end
      else
         self:RunAttribute("SetVisibility", false)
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
   local expandType = 0
   if self.Type == "LHotbar" then expandType = 1 end
   if self.Type == "RHotbar" then expandType = 2 end

   self:SetAttribute('_onstate-hotbar-expanded', string.format([[
      local visibility = self:GetAttribute('visibility')
      local expandType = %d

      local enable = 0
      if newstate ~= 0 then
         if expandType == 0 or newstate == expandType then
            enable = 1
         end
      end
      self:SetAttribute("expanded", enable)

      if visibility then
         if enable == 1 then
            self:CallMethod("UpdateVisibility", true, 1)
            for i = 1, 12 do
               local button = self:GetFrameRef('ActionButton'..i)
               if i >= 9 then
                  button:Enable()
               else
                  button:Disable()
               end
               button:EnableMouse(true)
            end
         else
            self:RunAttribute("SetVisibility", true)
         end
      end
   ]], expandType))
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
      anchor:SetPoint("CENTER", self, "CENTER", slotPos[1] * mxw, slotPos[2] * mxh)

      cluster:SetSize(3.0 * mxw, 2.0 * mxh)
      cluster:ClearAllPoints()
      cluster:SetPoint("CENTER", anchor, "CENTER", 0, 0)

      local highlight = self.Highlights[c]
      if highlight then
         highlight:SetSize(5.0 * mxw, 3.5 * mxh)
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
         button:SetPoint("CENTER", cluster, "CENTER", dOff[1] * mxw, dOff[2] * mxh)

         button.chHotKey:ClearAllPoints()
         button.chHotKey:SetPoint("CENTER", cluster, "CENTER", hOff[1] * mxw, hOff[2] * mxh)

         button.chRangeDot:SetJustifyH("CENTER")
         button.chRangeDot:ClearAllPoints()
         button.chRangeDot:SetPoint("CENTER", button, "CENTER", rOff[1] * mxw, rOff[2] * mxh)
      end
   end
end

function HotbarMixin:getGroupAnchors()
   return self.Clusters
end

function HotbarMixin:UpdateHotkeys()
   local visibility   = self:GetAttribute('visibility')
   local currentstate = self:GetAttribute("currentstate")
   local activestate  = self:GetAttribute("activestate")
   local expanded     = self:GetAttribute("expanded")
   local modifier     = self:GetAttribute("modifier")

   local isActive = visibility and currentstate ~= 0 and currentstate == activestate
   local highlights = { false, false, false }

   for i, button in ipairs(self.Buttons) do
      if isActive then
         local nbindings = button:GetAttribute('numbindings')
         local idx = modifier
         if expanded ~= 0 then idx = nbindings end
         local key = button:GetAttribute('over_hotkey' .. idx)
         if key and key ~= "" then
            button.chHotKey:Show()
            button.chHotKey:SetText(key)
            if i < 5 then
               highlights[1] = true
            elseif i < 9 then
               highlights[2] = true
            elseif i < 13 then
               highlights[3] = true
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

   for i, highlight in ipairs(self.Highlights) do
      if isActive and highlights[i] then
         if i == 3 and expanded == 0 then
            highlight:SetAlpha(self.ExpandedAlpha1 or 0.0)
         else
            highlight:SetAlpha(1.0)
         end
      else
         highlight:SetAlpha(0.0)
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
   
   self:SetHotbarLayout(config.Hotbar.DDAAType)
   self:SetAttribute("wxhbtype", config.Hotbar.WXHBType)
   self:SetAttribute("state-hotbar-visibility", currentstate)
   self:UpdateHotkeys()
end
