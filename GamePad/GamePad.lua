local ADDON, addon = ...
local config = addon.Config

local GamePadButtonList = addon.GamePadButtonList
local GamePadModifierList = addon.GamePadModifierList

local DCLKList = {
   {"DISABLE", 0},
   {"ENABLE", 1},
   {"VISUAL", 2}
}
addon:ActionListAdd("HotbarDCLKTypes", "CATEGORY_HOTBAR_DCLK", DCLKList)
DCLKList = addon:ActionListToTable(DCLKList)

addon.GamePadMixin = {
   -- GamePadActionsMixin
   Actions = nil,
   Modifiers = nil,
   ModifierActions = nil,
   EnableSounds = false,
   -- GamePadLookMixin
   MouseLookEnabled = true,
   GamePadLookEnabled = true,
   GamePadLookHold = false,
   GamePadMouseMode = false,
   GamePadCursorEnabled = false,
   CameraLookOff = false,
   GamePadClickCached = false,
   MouseLookState = false,
   MouseStatusFrame = nil,
   GamePadLeftClickCache = "PADLTRIGGER",
   GamePadRightClickCache = "PADRTRIGGER",
   SpellTargetConfirmButton = "PAD1",
   SpellTargetCancelButton = "PAD3",
   SpellTargetingStarted = false,
   SpellTargetingUpdate = false,
   -- GamePadButtonsMixin
   LeftTriggerButton = nil,
   RightTriggerButton = nil,
   LeftShoulderButton = nil,
   RightShoulderButton = nil,
   LeftPaddleButton = nil,
   RightPaddleButton = nil,
   -- GamePadMixin
   GamePadEnabled = true,
   GamePadLeftClick = "PADLTRIGGER",
   GamePadRightClick = "PADRTRIGGER",
   GamePadAutoDisableSticks = 0,
   GamePadAutoDisableJump = 0,
   GamePadAutoEnable = 0
}

local GamePadMixin = addon.GamePadMixin

function GamePadMixin:OnLoad()
   self:SetAttribute("modname", "")
   self:SetAttribute("modtype", "")
   self:SetAttribute("wxhbdclk", 0)

   self:RegisterEvent("PLAYER_REGEN_ENABLED")
   self:RegisterEvent("PLAYER_REGEN_DISABLED")
   self:RegisterEvent("CURRENT_SPELL_CAST_CHANGED")

   self:SetupGamePad()
   
   addon:AddApplyCallback(GenerateClosure(self.ApplyConfig, self))
end

function GamePadMixin:SetupGamePad()
   -- Sync mode flags from loaded config before installing hooks (ConfigGamePad
   -- runs later during ApplyConfig at PLAYER_ENTERING_WORLD).
   self.MouseLookEnabled = config.GamePad.MouseLook
   self.GamePadLookEnabled = config.GamePad.GamePadLook
   self.GamePadEnabled = config.GamePad.CVSetup

   SecureHandlerSetFrameRef(self, 'GamePad', addon.GamePad)
   SecureHandlerSetFrameRef(self, 'Crosshotbar', addon.Crosshotbar)

   self:AddSyncHandlers()
   self:AddEditHandlers()
   self:SyncBindingModules()
   self:AddStateHandlers()
   self:CreateLeftTriggerButton()
   self:CreateRightTriggerButton()
   self:CreateLeftShoulderButton()
   self:CreateRightShoulderButton()
   self:CreateLeftPaddleButton()
   self:CreateRightPaddleButton()

   for i,button in ipairs(GamePadButtonList) do
      self:CreateModifierButton(button)
      SecureHandlerSetFrameRef(self, "ModifierButton"..i, self[button.."Button"])
   end
   self:SetAttribute("NumModifierButtons", #GamePadButtonList)
   
   self:CreateLookStatusFrame()
   self:CreateLookUpdateHooks()
   self:AddMovieLookHandlers()

   SecureHandlerSetFrameRef(self, 'LeftTriggerButton', self.LeftTriggerButton)
   SecureHandlerSetFrameRef(self, 'RightTriggerButton', self.RightTriggerButton)

   self:RegisterClickNotifiers()

   self:CreateNativeBarResync()
end

-- WoW Forever's native gamepad bar picks its LT/RT set by reading the physical
-- trigger (IsKeyDown on the key bound to GAMEPADLEFTMOD / GAMEPADRIGHTMOD), but
-- only when an event asks it to re-check. CrossHotbar's override on the trigger
-- takes the trigger's press and release, so after T + B (pet panel, target
-- modifier) the bar re-checks while T is held and never re-checks after T is
-- released: it stays stuck on the LT/RT set.
--
-- The engine-owned GAMEPADxMOD binding can't be changed from Lua, and calling
-- the bar's refresh from addon code is blocked in combat. Instead, on trigger
-- release, securely click the native page button forward and back: each page
-- change runs the bar's own re-check, which now sees the trigger released.
function GamePadMixin:CreateNativeBarResync()
   local pageUnit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
   local pageButton = pageUnit and pageUnit.PageTracker and pageUnit.PageTracker.ChangePageButton
   if not pageButton then
      return
   end

   local resync = CreateFrame("Button", ADDON .. "NativeBarResyncButton", UIParent, "SecureActionButtonTemplate")
   resync:RegisterForClicks("AnyDown", "AnyUp")
   resync:SetAttribute("type", "click")
   resync:SetAttribute("clickbutton", pageButton)

   local name = resync:GetName()
   local macrotext = "/click " .. name .. " LeftButton true\n/click " .. name .. " RightButton true"

   for _, button in ipairs({ self.LeftTriggerButton, self.RightTriggerButton }) do
      -- The trigger buttons have no secure action of their own (their logic
      -- lives in the wrapped OnClick), so running the action on key up only
      -- affects this macro.
      button:SetAttribute("useOnKeyDown", false)
      button:SetAttribute("type", "macro")
      button:SetAttribute("macrotext", macrotext)
   end
end

function GamePadMixin:OnEvent(event, ...)
   if event == 'PLAYER_REGEN_ENABLED' then
      self:UpdateActionBarFocusedState()
   elseif event == 'PLAYER_REGEN_DISABLED' then
      self:UpdateActionBarFocusedState(true)
      self:SyncGamePadCVars(true, false)
      self:EditMode(false)
   elseif event == 'CURRENT_SPELL_CAST_CHANGED' then
      self:OnSpellTarget()
   end
end

function GamePadMixin:ApplyConfig()
   self:GamePadActionsInit()
   self:ConfigGamePad()
   self:ClearActions()
   self:ConfigActions()
   self:ConfigEditMode()
   self:ConfigSyncBindings()
end

function GamePadMixin:ConfigGamePad()
   self.configuringGamePad = true
   self.EnableSounds = false
   self.MouseLookEnabled = config.GamePad.MouseLook
   self.GamePadLookEnabled = config.GamePad.GamePadLook
   self.GamePadEnabled = config.GamePad.CVSetup

   if self.appliedCVSetup == nil then
      self.appliedCVSetup = config.GamePad.CVSetup
   elseif config.GamePad.CVSetup ~= self.appliedCVSetup then
      local wasEnabled = self.appliedCVSetup
      self.appliedCVSetup = config.GamePad.CVSetup
      if wasEnabled and not config.GamePad.CVSetup then
         addon.Events:TriggerEvent("RELOAD_REQUIRED")
      end
   end

   if self.GamePadEnabled then
      if self.MouseLookEnabled then
         SetCVar("cameraYawMoveSpeed", 40)
         SetCVar("cameraPitchMoveSpeed", 20)
         SetCVar("enableMouseSpeed", 0)
      end

      SetCVar('GamePadEnable', config.GamePad.GPEnable)
      SetCVar('GamePadEmulateShift', config.GamePad.GPShift)
      SetCVar('GamePadEmulateCtrl', config.GamePad.GPCtrl)
      SetCVar('GamePadEmulateAlt', config.GamePad.GPAlt)
      SetCVar('GamePadCursorLeftClick', config.GamePad.GPLeftClick)
      SetCVar('GamePadCursorRightClick', config.GamePad.GPRightClick)
      SetCVar('GamePadCursorForTargeting', config.GamePad.GPTargetCursor)
      SetCVar('GamePadCursorAutoEnable', config.GamePad.GPAutoCursor)
      SetCVar('GamePadCursorAutoDisableSticks', config.GamePad.GPAutoSticks)
      SetCVar('GamePadCursorAutoDisableJump', config.GamePad.GPAutoJump)
      SetCVar('GamePadCursorCentering', config.GamePad.GPCenterCursor)
      SetCVar('GamePadCursorCenteredEmulation', config.GamePad.GPCenterEmu)

      local function SetOptionalCVar(cvar, val)
         if val ~= nil and val ~= "DEFAULT"
            and C_CVar and C_CVar.GetCVarInfo(cvar) ~= nil
         then
            SetCVar(cvar, val)
         end
      end

      SetOptionalCVar('GamePadSingleActiveID', config.GamePad.GPDeviceID)
      SetOptionalCVar('GamePadCameraYawSpeed', config.GamePad.GPYawSpeed)
      SetOptionalCVar('GamePadCameraPitchSpeed', config.GamePad.GPPitchSpeed)
      SetOptionalCVar('GamePadOverlapMouseMs', config.GamePad.GPOverlapMouse)
      SetOptionalCVar('gamepadInvertPitch', config.GamePad.GPInvertPitch)
      SetOptionalCVar('gamepadInvertYaw', config.GamePad.GPInvertYaw)
      SetOptionalCVar('GamePadTurnWithCamera', config.GamePad.GPTurnWithCamera)
      SetOptionalCVar('GamePadFaceMovementMaxAngle', config.GamePad.GPFaceMoveAngle)
      SetOptionalCVar('GamePadFaceMovementMaxAngleCombat', config.GamePad.GPFaceMoveAngleCombat)
      SetOptionalCVar('GamePadCursorSpeedStart', config.GamePad.GPCursorSpeedStart)
      SetOptionalCVar('GamePadCursorSpeedAccel', config.GamePad.GPCursorSpeedAccel)
      SetOptionalCVar('GamePadCursorSpeedMax', config.GamePad.GPCursorSpeedMax)
      SetOptionalCVar('GamePadTouchCursorEnable', config.GamePad.GPTouchCursor)
   end

   self.GamePadLeftClick = GetCVar('GamePadCursorLeftClick')
   self.GamePadRightClick = GetCVar('GamePadCursorRightClick')
   self.GamePadAutoDisableSticks = GetCVar('GamePadCursorAutoDisableSticks')
   self.GamePadAutoDisableJump = GetCVar('GamePadCursorAutoDisableJump')
   self.GamePadAutoEnable = GetCVar('GamePadCursorAutoEnable')

   if self.MouseLookEnabled then
      self.MouseLookState = IsMouselooking()
      self.MouseOnUpdateFrame:Show()
   else
      if self.MouseLookState or IsMouselooking() then
         self:SetMouseLook(false)
      end
      if self.MouseOnUpdateFrame then
         self.MouseOnUpdateFrame:Hide()
      end
   end
   if self.UpdateMouseLookForMenus then
      self:UpdateMouseLookForMenus()
   end
   
   if self.GamePadLookEnabled then
      self:SetGamePadMouse(self.GamePadMouseMode)
   end
   self.configuringGamePad = false
   self.EnableSounds = true
end

function GamePadMixin:ClearActions()
   for button, attributes in pairs(config.PadActions) do
      self:SetAttribute(button, "")
   end

   ClearOverrideBindings(self)
   
   ClearOverrideBindings(self.LeftTriggerButton)
   ClearOverrideBindings(self.RightTriggerButton)
   ClearOverrideBindings(self.LeftShoulderButton)
   ClearOverrideBindings(self.RightShoulderButton)
   ClearOverrideBindings(self.LeftPaddleButton)
   ClearOverrideBindings(self.RightPaddleButton)

   self:SetAttribute("lastModName", nil)
   for i,button in ipairs(GamePadButtonList) do
      if self[button.."Button"] ~= nil then
         ClearOverrideBindings(self[button.."Button"])
         self[button.."Button"]:SetAttribute("hasBindings", false)
         self[button.."Button"]:SetAttribute("BINDING", "")
         self[button.."Button"]:SetAttribute("ACTION", "")
         self[button.."Button"]:SetAttribute("TRIGBINDING", "")
         self[button.."Button"]:SetAttribute("TRIGACTION", "")
         
         for i,modifier in ipairs(GamePadModifierList) do
            self[button.."Button"]:SetAttribute(modifier .. "BINDING", "")
            self[button.."Button"]:SetAttribute(modifier .. "ACTION", "")
            self[button.."Button"]:SetAttribute(modifier .. "TRIGBINDING", "")
            self[button.."Button"]:SetAttribute(modifier .. "TRIGACTION", "")
         end
      end
   end
end

function GamePadMixin:ConfigActions()
   local newGamepadModeBindings = {}
   for button, attributes in pairs(config.PadActions) do
      if button == "FACED" then
         self.SpellTargetConfirmButton = attributes.BIND
      end
      if button == "FACER" then
         self.SpellTargetCancelButton = attributes.BIND
      end
      if self.GamepadModeActions and self.GamepadModeActions[attributes.ACTION] then
         if attributes.BIND and attributes.BIND ~= "" and attributes.BIND ~= "NONE" then
            newGamepadModeBindings[attributes.BIND] = attributes.ACTION
         end
      elseif self.Actions[attributes.ACTION] then
         -- Use standard override priority (false) so temporary priority layers
         -- (Hotbar, ModifierButtons, GroupNavigator, BlizzardUI, EditMode)
         -- always win over base unmodified actions without tie-break conflicts.
         SetOverrideBinding(self, false, attributes.BIND, attributes.ACTION)
      elseif self.Modifiers[attributes.ACTION] then
         if attributes.ACTION == "LEFTHOTBAR" then
            SetOverrideBindingClick(self.LeftTriggerButton, true, attributes.BIND,
                                    self.LeftTriggerButton:GetName(), "LeftButton")            
         end
         if attributes.ACTION == "RIGHTHOTBAR" then
            SetOverrideBindingClick(self.RightTriggerButton, true, attributes.BIND,
                                    self.RightTriggerButton:GetName(), "LeftButton")
         end
         if attributes.ACTION == "LEFTSHOULDER" then
            SetOverrideBindingClick(self.LeftShoulderButton, true, attributes.BIND,
                                    self.LeftShoulderButton:GetName(), "LeftButton")
         end
         if attributes.ACTION == "RIGHTSHOULDER" then
            SetOverrideBindingClick(self.RightShoulderButton, true, attributes.BIND,
                                    self.RightShoulderButton:GetName(), "LeftButton")
         end
         if attributes.ACTION == "LEFTPADDLE" then
            SetOverrideBindingClick(self.LeftPaddleButton, true, attributes.BIND,
                                    self.LeftPaddleButton:GetName(), "LeftButton")
         end
         if attributes.ACTION == "RIGHTPADDLE" then
            SetOverrideBindingClick(self.RightPaddleButton, true, attributes.BIND,
                                    self.RightPaddleButton:GetName(), "LeftButton")
         end
         
      elseif self.ModifierActions[ attributes["ACTION"] ] then
         if self[button.."Button"] ~= nil then
            self[button.."Button"]:SetAttribute("BINDING", attributes.BIND)
            self[button.."Button"]:SetAttribute(
               "ACTION", self.ModifierActions[ attributes["ACTION"] ])
         end
      end

      for i,modifier in ipairs(GamePadModifierList) do
         if self.ModifierActions[ attributes[modifier .. "ACTION"] ] then
            if self[button.."Button"] ~= nil then
               self[button.."Button"]:SetAttribute(modifier .. "BINDING", attributes.BIND)
               self[button.."Button"]:SetAttribute(
                  modifier .. "ACTION",
                  self.ModifierActions[ attributes[modifier .. "ACTION"] ])
            end
         end
         if self.ModifierActions[ attributes[modifier .. "TRIGACTION"] ] then
            if self[button.."Button"] ~= nil then
               self[button.."Button"]:SetAttribute(modifier .. "TRIGBINDING", attributes.BIND)
               self[button.."Button"]:SetAttribute(
                  modifier .. "TRIGACTION",
                  self.ModifierActions[ attributes[modifier .. "TRIGACTION"] ])
            end
         end
      end
      
      if self.ModifierActions[attributes.TRIGACTION] then
         if self[button.."Button"] ~= nil then
            self[button.."Button"]:SetAttribute("TRIGBINDING", attributes.BIND)
            self[button.."Button"]:SetAttribute(
               "TRIGACTION", self.ModifierActions[attributes.TRIGACTION])
         end
      end
      self:SetAttribute(button, attributes.BIND)
   end

   self:ApplyGamepadModeBindings(newGamepadModeBindings)

   if DCLKList[config.Hotbar.DCLKType] ~= nil  then
      self:SetAttribute("wxhbdclk", DCLKList[config.Hotbar.DCLKType])
   end
   
   self:Execute([[
         local triggerstate = self:GetAttribute("triggerstate")
         self:SetAttribute("state-trigger", triggerstate)
   ]])

end

local InitGamePad = function()
   local parent = addon.parentFrame
   local GamePad = CreateFrame("Frame", ADDON .. "GamePadFrame",
                                      parent, "SecureHandlerStateTemplate" )
   Mixin(GamePad, addon.GamePadMixin, addon.GamePadButtonsMixin,
         addon.GamePadLookMixin, addon.GamePadActionsMixin,
         addon.GamePadEditMixin, addon.GamePadSyncMixin)
   addon.GamePad = GamePad
   
   GamePad:SetFrameStrata("BACKGROUND")
   GamePad:SetPoint("TOP", parent, "LEFT", 0, 0)
   GamePad:HookScript("OnEvent", GamePad.OnEvent)
   GamePad:Hide()
   GamePad:OnLoad()
end

addon:AddInitCallback(InitGamePad)
