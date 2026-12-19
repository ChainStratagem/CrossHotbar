local ADDON, addon = ...

CrossHotbarBlizzardBarsMixin = {}

local BlizzardBarsMixin = CrossHotbarBlizzardBarsMixin
local hiddenGamepadBars = {}

function BlizzardBarsMixin:HideActionBar(actionbar)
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
            if actionbar[c] == nil then
               actionbar[c] = nil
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
      for _, container in ipairs(containers) do
         local buttons = { container:GetChildren() }
         for _, button in ipairs(buttons) do
            button:Hide()
            button:UnregisterAllEvents()
            button:SetAttribute("statehidden", true)
         end
      end
   end
end

function BlizzardBarsMixin:HideActionBars(hide)
   if hide == "HIDEALL" or hide == "HIDEMAIN" then
      local mainbarnames = {
         "MainMenuBar",
         "MainActionBar"
      }

      for _, barname in ipairs(mainbarnames) do
         self:HideActionBar(_G[barname])
      end
   end

   if hide == "HIDEALL" or hide == "HIDEMAIN" or hide == "HIDEGAMEPAD" then
      local gamepadnames = {
         "GamepadMainActionBarFrame",
      -- "GamepadPersistentInputLegend",
         "GamepadActionBarEditFrame"
      }

      for _, barname in ipairs(gamepadnames) do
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

      for _, barname in ipairs(multibarnames) do
         self:HideActionBar(_G[barname])
      end
   end
end

-- begin: HideGamepadBar helpers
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
-- end: HideGamepadBar helpers

function BlizzardBarsMixin:HideGamepadBar(gamepadbar)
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
         if InputUtil
            and InputUtil.RegisterForInterfaceTransitions
            and InputUtil.RegisterGamepadInit
         then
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

-- begin: HideVehicleElements helpers
local function ShouldVehicleButtonBeShown()
   if not CanExitVehicle then
      return UnitOnTaxi("player")
   end
   return CanExitVehicle()
end

local function UpdateVehicleLeaveButton()
   if ShouldVehicleButtonBeShown() then
      MainMenuBarVehicleLeaveButton:Show()
      MainMenuBarVehicleLeaveButton:Enable()
   else
      MainMenuBarVehicleLeaveButton:SetHighlightTexture(
         [[Interface\Buttons\ButtonHilight-Square]], "ADD"
      )
      MainMenuBarVehicleLeaveButton:UnlockHighlight()
      MainMenuBarVehicleLeaveButton:Hide()
   end
end
-- end: HideVehicleElements helpers

function BlizzardBarsMixin:HideVehicleElements(hide)
   if "HIDEALL" == hide then
      OverrideActionBar:Hide()
      OverrideActionBar:SetParent(addon.UIHider)

      hooksecurefunc(MainMenuBarVehicleLeaveButton, "Update", UpdateVehicleLeaveButton)

      -- remove EditMode hooks
      MainMenuBarVehicleLeaveButton.ClearAllPoints = nil
      MainMenuBarVehicleLeaveButton.SetPoint = nil
      MainMenuBarVehicleLeaveButton.SetScale = nil

      MainMenuBarVehicleLeaveButton:SetParent(self)
      MainMenuBarVehicleLeaveButton:SetScript("OnShow", nil)
      MainMenuBarVehicleLeaveButton:SetScript("OnHide", nil)
   end
end
