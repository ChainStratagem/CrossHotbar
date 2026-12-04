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

local PageNames = {
   ["1"] = locale.HOTBAR_PAGE_SET_1,
   ["2"] = locale.HOTBAR_PAGE_SET_2,
   ["3"] = locale.HOTBAR_PAGE_SET_3,
   ["4"] = locale.HOTBAR_PAGE_SET_4,
   ["5"] = locale.HOTBAR_PAGE_SET_5,
   ["6"] = locale.HOTBAR_PAGE_SET_6
}

--[[
local PageNames = {
   ["1"] = " Main ",
   ["2"] = " [2:1]",
   ["3"] = " [4:3]",
   ["4"] = " [6:5]",
   ["5"] = " [8:7]",
   ["6"] = "[10:9]"
}

local PageNames = {
   ["1"] = "SET 1   [Main]",
   ["2"] = "SET 2   [2:1] ",
   ["3"] = "SET 3   [4:3] ",
   ["4"] = "SET 4   [6:5] ",
   ["5"] = "SET 5   [8:7] ",
   ["6"] = "SET 6   [10:9]"
}
--]]


CrossHotbarMixin = {
}

function CrossHotbarMixin:SetupCrosshotbar()   
   self:HideActionBars(config.Interface.ActionBarHide)
   self:HideVehicleElements(config.Interface.VehicleBarHide)
   
   self.LHotbar = { WXHBLHotbar1, WXHBLHotbar2, WXHBLHotbar3 }
   self.RHotbar = { WXHBRHotbar1, WXHBRHotbar2, WXHBRHotbar3 }
   self.MHotbar = { WXHBLRHotbar1, WXHBRLHotbar1 }
   
   SecureHandlerSetFrameRef(self, 'Hotbar1', WXHBLHotbar1)
   SecureHandlerSetFrameRef(self, 'Hotbar2', WXHBLHotbar2)
   SecureHandlerSetFrameRef(self, 'Hotbar3', WXHBLHotbar3)
   SecureHandlerSetFrameRef(self, 'Hotbar4', WXHBRHotbar1)
   SecureHandlerSetFrameRef(self, 'Hotbar5', WXHBRHotbar2)
   SecureHandlerSetFrameRef(self, 'Hotbar6', WXHBRHotbar3)
   SecureHandlerSetFrameRef(self, 'Hotbar7', WXHBLRHotbar1)
   SecureHandlerSetFrameRef(self, 'Hotbar8', WXHBRLHotbar1)

   for k,hotbar in pairs(self.LHotbar) do
      hotbar:SetupHotbar()
   end
   for k,hotbar in pairs(self.RHotbar) do
      hotbar:SetupHotbar()
   end
   for k,hotbar in pairs(self.MHotbar) do
      hotbar:SetupHotbar()
   end

   self:SetupPageStatus()

   if WXHBDialog then
      WXHBDialog.TitleContainer.TitleText:SetText(locale.WXHB_DIALOG_TITLE)
      WXHBDialog.LayoutFrame.ScaleSlider.Title:SetText(locale.WXHB_DIALOG_SCALE)
      WXHBDialog.LayoutFrame.Options:SetText(locale.WXHB_DIALOG_OPTIONS)
   end
end

function CrossHotbarMixin:SetupPageStatus()
   self.PageStatusFrame = CreateFrame("Button", nil, self:GetParent(), "SecureHandlerClickTemplate")
   self.PageStatusFrame.frameText = self.PageStatusFrame:CreateFontString(nil, "BACKGROUND", "GameFontNormal")
   self.PageStatusFrame.frameText:SetPoint("LEFT", self.PageStatusFrame, "CENTER", 0, 0)
   self.PageStatusFrame.frameText:SetJustifyH("LEFT") 
   self.PageStatusFrame.frameText:SetTextColor(1.0, 1.0, 0.8, 1.0)
   self.PageStatusFrame.frameText:SetFont("Interface\\AddOns\\" .. ADDON .. "\\Fonts\\Michroma\\Michroma-Regular.ttf", 14, "")
   self.PageStatusFrame.frameText:SetText(PageNames["1"])
   self.PageStatusFrame:SetSize(self.PageStatusFrame.frameText:GetWidth(),
                                self.PageStatusFrame.frameText:GetHeight())
   self.PageStatusFrame:SetPoint("TOP", self, "BOTTOM", -self.PageStatusFrame:GetWidth()/2, 0)
   
   self.PageStatusFrame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
   SecureHandlerSetFrameRef(self.PageStatusFrame, 'Crosshotbar', addon.Crosshotbar)
   SecureHandlerWrapScript(self.PageStatusFrame, "OnClick", self.PageStatusFrame, [[
     local Crosshotbar = self:GetFrameRef('Crosshotbar')
     if button == "LeftButton" then
        local newset = abs(Crosshotbar:GetAttribute("activeset") + 1)%6
        if newset == 0 then newset = 6 end
        Crosshotbar:SetAttribute("state-page", newset)
     elseif button == "RightButton" then
        local newset = abs(Crosshotbar:GetAttribute("activeset") + 5)%6
        if newset == 0 then newset = 6 end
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

   for k,hotbar in pairs(self.LHotbar) do
      hotbar:ApplyConfig()
   end
   for k,hotbar in pairs(self.RHotbar) do
      hotbar:ApplyConfig()
   end
   for k,hotbar in pairs(self.MHotbar) do
      hotbar:ApplyConfig()
   end 
   
   self:UpdateCrosshotbar()
end

function CrossHotbarMixin:OnLoad()
   self:AddTriggerHandler()
   self:AddShoulderHandler()
   self:AddPaddleHandler()
   self:AddExpandHandler()
   self:AddPageHandler()
   
   addon.Crosshotbar = self

   self:RegisterEvent("PLAYER_ENTERING_WORLD")
   self:RegisterEvent("PLAYER_REGEN_DISABLED")
   self:RegisterEvent("PLAYER_LOGOUT")
   self:RegisterEvent("ACTIONBAR_SHOWGRID")
   self:RegisterEvent("ACTIONBAR_HIDEGRID")
   
   addon:AddInitCallback(GenerateClosure(self.SetupCrosshotbar, self))
   addon:AddApplyCallback(GenerateClosure(self.ApplyConfig, self)) 
end

function CrossHotbarMixin:UpdatePageStatus()
   local activeset = self:GetAttribute("activeset")
   if activeset then
      local key = tostring(activeset)
      self.PageStatusFrame.frameText:SetText(PageNames[key])
   end
end

function CrossHotbarMixin:OnEvent(event, ...)
   if ( event == "PLAYER_ENTERING_WORLD" ) then
      local isInitialLogin, isReloadingUi = ...
      self:UpdateCrosshotbar()
      
      local activeset = self:GetAttribute("activeset")
      
      if isInitialLogin or isReloadingUi then    
         local configset = addon:GetConfigDBValue("ActiveSet")
         if configset and configset >= 1 and configset <= 6  then
            activeset = configset
         end
         self:ScaleCrosshotbar()
      end     
      
      self:SetAttribute("state-page", activeset)
      self.PageStatusFrame:Show()
   elseif ( event == "PLAYER_REGEN_DISABLED" ) then
         self:ShowGrid(false)
   elseif ( event == "ACTIONBAR_SHOWGRID" ) then
      if not InCombatLockdown() and
         not self.editMode then 
         self:ShowGrid(true)
      end
   elseif ( event == "ACTIONBAR_HIDEGRID" ) then
      if not InCombatLockdown() and
         not self.editMode then 
         self:ShowGrid(false)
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

      for i=1,8 do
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
      for i=1,8 do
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
      for i=1,8 do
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
      for i=1,8 do
         local hotbar = self:GetFrameRef('Hotbar'..i)
         hotbar:SetAttribute("state-hotbar-expanded", expanded)
      end
  ]])
end

function CrossHotbarMixin:AddPageHandler()
   self:SetAttribute('_onstate-page', [[
      self:SetAttribute("activeset", newstate)

      local pageindex = 1

      if newstate == 3 then pageindex = 3 end
      if newstate == 4 then pageindex = 5 end
      if newstate == 5 then pageindex = 7 end
      if newstate == 6 then pageindex = 9 end

      for i=1,8 do
         local hotbar = self:GetFrameRef('Hotbar'..i)

         local pageprefix = ""
         if newstate == 1 or i > 6 then
            pageindex = hotbar:GetAttribute("pageindex")
            pageprefix = hotbar:GetAttribute("pageprefix")
            RegisterStateDriver(hotbar, 'page', pageprefix .. pageindex)
         else
            if i <= 3 then
               RegisterStateDriver(hotbar, 'page', pageprefix .. (pageindex + 1))
            else 
               RegisterStateDriver(hotbar, 'page', pageprefix .. pageindex)
            end
         end
         hotbar:CallMethod("UpdateHotkeys")
      end

      self:CallMethod("UpdatePageStatus")
  ]])
end


function CrossHotbarMixin:SetEditMode(enable)
   self.editMode = enable
   self:ShowGrid(enable)
end

function CrossHotbarMixin:ShowGrid(enable)
   if not InCombatLockdown() then 
      if enable then
         self:SetFrameStrata("HIGH")
      else
         self:SetFrameStrata("MEDIUM")
      end
      for k,hotbar in pairs(self.LHotbar) do            
         hotbar:ShowGrid(enable)
      end
      for k,hotbar in pairs(self.RHotbar) do        
         hotbar:ShowGrid(enable)
      end
      for k,hotbar in pairs(self.MHotbar) do        
         hotbar:ShowGrid(enable)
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
   
   self.PageStatusFrame:SetSize(self.PageStatusFrame.frameText:GetWidth(),
                                self.PageStatusFrame.frameText:GetHeight())
   self.PageStatusFrame:SetPoint("TOP", self, "BOTTOM", -self.PageStatusFrame:GetWidth()/2, 0)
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
      WXHBCrossHotbarMover_Texture:SetHeight(self:GetHeight()*0.6*scale)
      WXHBCrossHotbarDrag_Texture:SetWidth(self:GetWidth()*scale)
      WXHBCrossHotbarDrag_Texture:SetHeight(self:GetHeight()*scale)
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

