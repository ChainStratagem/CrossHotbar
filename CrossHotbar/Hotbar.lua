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

local ButtonLayout = {
   ["DADA"] = {
      Padding = 0.0,
      LHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{4.90, 0.0}, {1.1, 0.0}, {-0.25, 2.5}},
         GrpOff = {{-12.0, 0.0}, {10.0, 0.0}, {0.0, 0.0}},
         SclOff = {{-0.5, 0.5}, {1.5, 0.5}, {-0.5, 0.5}}
      },
      RHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{11.9, 0.0}, {8.05, 0.0}, {12.90, 2.5}},
         GrpOff = {{-12.0, 0.0}, {10.0, 0.0}, {10.0, 0.0}},
         SclOff = {{-2.8, 0.5}, {-0.5, 0.5}, {-1.0, 1.0}}
      },
      RLHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{8.05, 0.0}, {4.90, 0.0}, {12.90, 2.5}},
         GrpOff = {{10.0, 0.0}, {-12.0, 0.0}, {10.0, 0.0}},
         SclOff = {{-0.5, 0.5}, {-0.5, 0.5}, {-1.0, 1.0}}
      },
      LRHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{8.05, 0.0}, {4.90, 0.0}, { -0.25, 2.5}},
         GrpOff = {{10.0, 0.0}, {-12.0, 0.0}, {0.0, 0.0}},
         SclOff = {{-0.5, 0.5}, {-0.5, 0.5}, {-0.5, 0.5}}
      }
   },
   ["DDAA"] = {
      Padding = 0.0,
      LHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{8.05, 0.0}, {1.70, 0.0}, {-0.25, 2.5}},
         GrpOff = {{10.0, 0.0}, {-12.0, 0.0}, {0.0, 0.0}},
         SclOff = {{-0.5, 0.5}, {-0.5, 0.5}, {-0.5, 0.5}}
      },
      RHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{11.30, 0.0}, {4.90, 0.0}, {12.90, 2.5}},
         GrpOff = {{10.0, 0.0}, {-12.0, 0.0}, {10.0, 0.0}},
         SclOff = {{-0.5, 0.5}, {-0.5, 0.5}, {-1.0, 1.0}}
      },
      RLHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{8.05, 0.0}, {4.90, 0.0}, {12.90, 2.5}},
         GrpOff = {{10.0, 0.0}, {-12.0, 0.0}, {10.0, 0.0}},
         SclOff = {{-0.5, 0.5}, {-0.5, 0.5}, {-1.0, 1.0}}
      },
      LRHotbar = {
         BtnPos = {{-1.0, 0.5}, {-1.0, -0.5}, {-2.0, 0}}, 
         BtnOff = {{-6.0, 2.0}, {-6.0, 2.0}, {-6.0, 2.0}},
         GrpPos = {{8.05, 0.0}, {4.90, 0.0}, { -0.25, 2.5}},
         GrpOff = {{10.0, 0.0}, {-12.0, 0.0}, {0.0, 0.0}},
         SclOff = {{-0.5, 0.5}, {-0.5, 0.5}, {-0.5, 0.5}}
      }
   }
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
   Padding = ButtonLayout["DADA"].Padding,
   LHotbar = ButtonLayout["DADA"].LHotbar,
   RHotbar = ButtonLayout["DADA"].RHotbar,
   RLHotbar = ButtonLayout["DADA"].RLHotbar,
   LRHotbar = ButtonLayout["DADA"].LRHotbar,
   PulseEnabled = false
}

function HotbarMixin:SetHotbarLayout(layouttype)
   self.Padding = ButtonLayout[layouttype].Padding
   self.LHotbar = ButtonLayout[layouttype].LHotbar
   self.RHotbar = ButtonLayout[layouttype].RHotbar
   self.RLHotbar = ButtonLayout[layouttype].RLHotbar
   self.LRHotbar = ButtonLayout[layouttype].LRHotbar
end

function HotbarMixin:OnLoad()
   self:RegisterEvent("PLAYER_ENTERING_WORLD")
   self:RegisterEvent("UPDATE_BINDINGS")
   self:RegisterEvent("GAME_PAD_ACTIVE_CHANGED")
end

function HotbarMixin:SetupHotbar()   
   self.AnchorButtons = {}
   self.Highlights = {}
   self:AddActionBar()
   self:AddBindingFunc()
   self:AddPageHandler()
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
   
   for i = 1,12 do
      self.Buttons[i] = CreateFrame("CheckButton", self.BtnPrefix .. i, self, "ActionBarButtonTemplate, SecureActionButtonTemplate")
      
      self.Buttons[i]:SetID(i)
      self.Buttons[i]:SetAttributeNoHandler("actions", i)
      self.Buttons[i]:SetAttribute("checkmouseovercast", true)
      self.Buttons[i]:SetAttribute("useOnKeyDown", true)
      -- Set attribute to tell Consoleport not to manage hotkey text.
      self.Buttons[i]:SetAttribute("ignoregamepadhotkey", true)

      local parentOverlay = self.Buttons[i].HotKey:GetParent()
      -- Custom range indicator
      self.Buttons[i].chRangeDot = parentOverlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
      self.Buttons[i].chRangeDot:SetText(RANGE_INDICATOR)
      self.Buttons[i].chRangeDot:SetSize(self.Buttons[i]:GetWidth(), 16);
      self.Buttons[i].chRangeDot:SetPoint("TOPLEFT", self.Buttons[i], "TOPLEFT");               
      self.Buttons[i].chRangeDot:SetJustifyH("LEFT")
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
      self.Buttons[i].chHotKey:SetSize(self.Buttons[i]:GetWidth(), 16);
      self.Buttons[i].chHotKey:SetPoint("TOPRIGHT", self.Buttons[i], "TOPRIGHT");               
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
               local page = self:GetAttribute("actionpage")
               if page then
                  local slot = self:GetID() + ((page - 1) * 12)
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
   
   for i,button in ipairs(self.Buttons) do
      local index = self.Buttons[i]:GetID()
      SecureHandlerSetFrameRef(self, 'ActionButton'..index, button)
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
      local index = button:GetID()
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
               local nbindings = b:GetAttribute('numbindings')
               if expanded ~= 0 then modifier = nbindings end
               local key = b:GetAttribute('over_key' .. modifier)
               if key then
                  b:SetBindingClick(true, key, b:GetName(), "LeftButton")
               end
            end
         end
      end
      self:CallMethod("UpdateHotkeys")
   ]])
end

function HotbarMixin:AddPageHandler()
   self:SetAttribute("_onstate-page", [[
   if newstate == "possess" or newstate == "11" then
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
   ]])
end

function HotbarMixin:UpdateVisibility(isshown, expanded)
   if isshown then
      for i, button in ipairs(self.Buttons) do
         if expanded == 1 then
            if button:GetID() >= 9 then 
               button:SetAlpha(1.0)
               button.cooldown:SetDrawBling(self.PulseEnabled)
            else
               button:SetAlpha(self.ExpandedAlpha2)
               button.icon:SetDesaturated(self.DesatExpanded)
               button.cooldown:SetDrawBling(false)
            end
         else
            if button:GetID() >= 9 then 
               button:SetAlpha(self.ExpandedAlpha1)
               button.cooldown:SetDrawBling(self.ExpandedAlpha1 ~= 0)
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
            if button:GetID() >= 9 then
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
      local actionbar = self:GetFrameRef('ActionBar')
      local shownstate = self:GetAttribute("shownstate")
      local laststate = self:GetAttribute("currentstate")

      self:SetAttribute("currentstate", newstate)

      if newstate == shownstate then
         self:RunAttribute("SetVisibility", true)
         self:RunAttribute("SetHotbarBindings")
      else
         if laststate == shownstate or laststate == 99 then
            for i = 1, 12 do
               local b = self:GetFrameRef('ActionButton'..i)
               if b then b:ClearBindings() end
            end
            self:RunAttribute("SetVisibility", false)
         end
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
   local type = 0
   if self.Type == "LHotbar" then type = 1 end
   if self.Type == "RHotbar" then type = 2 end

   self:SetAttribute('_onstate-hotbar-expanded', string.format([[
      local activestate = self:GetAttribute("activestate")
      local visibility = self:GetAttribute('visibility')

      local enable = 0
      if newstate ~= 0 and activestate ~= 0 then
         enable = 1
      end 
      self:SetAttribute("expanded", enable)

      if visibility and newstate == %d then
         self:CallMethod("UpdateVisibility", visibility, 1)
         for i = 1, 12 do
            local button = self:GetFrameRef('ActionButton'..i)
            if button:GetID() >= 9 then
               button:Enable()
            else
               button:Disable()
            end
            button:EnableMouse(true)
         end
      end
   ]], type))
end

function HotbarMixin:UpdateHotbar()
   local bar = self[self.Type]
   if bar then
      local mxw = 0
      local mxh = 0
      
      local buttons = self.Buttons
      for i, button in ipairs(buttons) do
         if string.find(button:GetName(), self.BtnPrefix) then
            local width = math.ceil(button:GetWidth()+0.5)
            width = width + width%2
            local height = math.ceil(button:GetHeight()+0.5)
            height = height + height%2
            if mxw < width then mxw = width end
            if mxh < height then mxh = height end
         end
      end
      
      local mxw = mxw+self.Padding
      local mxh = mxh+self.Padding
      
      self:SetSize(mxw*12-4, mxh)
      
      local CHBar = {{0, 0}, {0, 0}, { 0, 0}}
      
      for i=1,3 do
         CHBar[i][1] = (bar.GrpPos[i][1]*mxw + bar.BtnOff[i][1]*self.Padding + bar.GrpOff[i][1] + 
                        (1.0 - self.Scaling)*bar.SclOff[i][1]*mxw)/self.Scaling
         CHBar[i][2] = (bar.GrpPos[i][2]*mxh + bar.BtnOff[i][2]*self.Padding + bar.GrpOff[i][2] +
                        (1.0 - self.Scaling)*bar.SclOff[i][2]*mxh)/self.Scaling
      end
      
      local anchor = nil
      local anchorIdx = 0
      local bIdx = 0
      
      local idx = 0
      self.AnchorButtons = {}
      for i, button in ipairs(buttons) do
         if string.find(button:GetName(), self.BtnPrefix) then
            if idx%4 == 0 then
               anchorIdx = idx
               anchor = button
               button:SetScale(self.Scaling)
               button:ClearAllPoints()
               button:SetPoint("BOTTOMLEFT", self, CHBar[(idx+4)/4][1], CHBar[(idx+4)/4][2])              
               button.chHotKey:ClearAllPoints()
               button.chHotKey:SetPoint("CENTER", button, "CENTER", -mxw, 0);                              
               table.insert(self.AnchorButtons, button)
            else
               bIdx = idx-anchorIdx
               button:SetScale(self.Scaling)
               button:ClearAllPoints()
               button:SetPoint("CENTER", anchor, "CENTER", bar.BtnPos[bIdx][1]*mxw, bar.BtnPos[bIdx][2]*mxh)

               button.chHotKey:ClearAllPoints()
               button.chHotKey:SetPoint("CENTER", anchor, "CENTER", bar.BtnPos[bIdx][1]*mxw/3-mxw, bar.BtnPos[bIdx][2]*mxh/3);
               
               button.chRangeDot:ClearAllPoints()
               button.chRangeDot:SetPoint("CENTER", anchor, "CENTER", bar.BtnPos[bIdx][1]*mxw - mxw/4, bar.BtnPos[bIdx][2]*mxh);              

            end
            
            button.chRangeDot:SetJustifyH("CENTER")
            button.chRangeDot:ClearAllPoints()
            if idx%4 == 0 then
               button.chRangeDot:SetPoint("CENTER", button, "CENTER", mxw/4, 0);
            elseif idx%4 == 1 then               
               button.chRangeDot:SetPoint("CENTER", anchor, "CENTER", bar.BtnPos[bIdx][1]*mxw, bar.BtnPos[bIdx][2]*mxh + mxh/4); 
            elseif idx%4 == 2 then
               button.chRangeDot:SetPoint("CENTER", anchor, "CENTER", bar.BtnPos[bIdx][1]*mxw, bar.BtnPos[bIdx][2]*mxh - mxh/4); 
            else
               button.chRangeDot:SetPoint("CENTER", anchor, "CENTER", bar.BtnPos[bIdx][1]*mxw - mxw/4, bar.BtnPos[bIdx][2]*mxh); 
            end
            
            idx = idx+1
         end
      end
      
      if self.hasHighlights then
         if #self.Highlights == 0 then
            for i,anchor in ipairs(self.AnchorButtons) do
               local highlight = CreateFrame("Frame", self:GetName() .. "Highlight" .. i, anchor, "SecureHandlerBaseTemplate")
               local tex = highlight:CreateTexture(nil, "BACKGROUND")
               tex:SetAllPoints()
               tex:SetAtlas("AftLevelup-WhiteIconGlow")
               tex:SetVertexColor(0.88, 0.78, 0.68, 0.58)
               highlight:SetSize(5.0*mxw,3.5*mxh)
               highlight:SetFrameStrata("LOW")
               highlight:SetPoint("CENTER", anchor, "CENTER", -1*mxw, 0)
               highlight:SetFrameLevel(0) 
               table.insert(self.Highlights, highlight)
            end
         else
            for i,anchor in ipairs(self.AnchorButtons) do
               local highlight = self.Highlights[i]
               highlight:SetSize(5.0*mxw,3.5*mxh)
               highlight:SetFrameStrata("LOW")
               highlight:SetPoint("CENTER", anchor, "CENTER", -1*mxw, 0)
               highlight:SetFrameLevel(0) 
            end
         end
      end
   end
end

function HotbarMixin:getGroupAnchors()
   local bar = self[self.Type]
   if bar then
      return  self.AnchorButtons
   end
end

function HotbarMixin:UpdateHotkeys()   
   local visibility = self:GetAttribute('visibility')
   if visibility then 
      local currentstate = self:GetAttribute("currentstate")
      local activestate = self:GetAttribute("activestate")
      local expanded = self:GetAttribute("expanded")
      local modifier = self:GetAttribute("modifier")
      
      local highlights = {}
      highlights[1] = false
      highlights[2] = false
      highlights[3] = false
      
      for i, button in ipairs(self.Buttons) do
         if currentstate ~= 0 and
            currentstate == activestate then
            local nbindings = button:GetAttribute('numbindings')
            if expanded ~= 0 then modifier = nbindings end
            local key = button:GetAttribute('over_hotkey' .. modifier)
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
            end
         else
            button.chHotKey:Hide()
         end
      end
      for i,highlight in ipairs(self.Highlights) do
         if highlights[i] then
            highlight:SetAlpha(1.0)
         else
            highlight:SetAlpha(0.0)
         end
      end
   end
end

function HotbarMixin:ShowGrid(enable)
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
end

function HotbarMixin:OnEvent(event, ...)
   if event == "PLAYER_ENTERING_WORLD" then
      local isInitialLogin, isReloadingUi = ...
      self:UpdateHotbar()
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
