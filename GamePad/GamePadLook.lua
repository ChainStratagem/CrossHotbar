local ADDON, addon = ...
local config = addon.Config

addon.GamePadLookMixin = {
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
   SpellTargetingUpdate = false
}

local GamePadLookMixin = addon.GamePadLookMixin

function GamePadLookMixin:SetMouseLook(enable)
   self.MouseLookState = enable
   if enable then
      MouselookStart()
   else
      MouselookStop()
   end
end
   
function GamePadLookMixin:IsGamePadCursorActive()
   if IsGamePadCursorControlEnabled then
      return IsGamePadCursorControlEnabled() and true or false
   end
   return self.GamePadCursorEnabled and true or false
end

function GamePadLookMixin:CanAutoSetGamePadCursorControl(enable)
   local cursorActive = self:IsGamePadCursorActive()
   return (enable and true or false) ~= cursorActive
end

function GamePadLookMixin:ApplyGamePadCursorControl(enable)
   local target = enable and true or false
   if self:CanAutoSetGamePadCursorControl(target) then
      SetGamePadCursorControl(target)
   else
      local cursorActive = self:IsGamePadCursorActive()
      if self.GamePadCursorEnabled ~= cursorActive then
         self:SetGamePadCursorControl(cursorActive)
      end
   end
end

function GamePadLookMixin:SetGamePadCursorControl(enable)
   local active = enable and true or false
   if active and not self.suppressingCursor
      and self:GetAttribute("EditMode") and self:HasFocus()
      and not self.GamePadMouseMode and not self.GamePadLookHold
      and not self.CameraLookOff and not SpellIsTargeting()
   then
      self.suppressingCursor = true
      SetGamePadCursorControl(false)
      self.suppressingCursor = false
      return
   end

   self.GamePadCursorEnabled = active
   if not self.MouseStatusFrame or (not self.GamePadLookEnabled and not self.GamePadEnabled) then
      return
   end
   if self.GamePadCursorEnabled then
      if self.GamePadMouseMode then
         self.MouseStatusFrame.pointtex:Hide()
         self.MouseStatusFrame.mousetex:Show()
      else
         self.MouseStatusFrame.pointtex:Show()
         self.MouseStatusFrame.mousetex:Hide()
      end
      self.MouseStatusFrame:Show()
   else
      if not self.GamePadMouseMode then
         self.MouseStatusFrame.pointtex:Hide()
         self.MouseStatusFrame.mousetex:Hide()
         self.MouseStatusFrame:Hide()
      end
   end
end

function GamePadLookMixin:ToggleCameraLook()
   self:HoldCameraLook(not self.GamePadLookHold)
end

function GamePadLookMixin:HoldCameraLook(isheld)
   local held = isheld and true or false
   local baseCursor = (self.GamePadMouseMode or self.CameraLookOff) and true or false
   local wantCursor = held and (not baseCursor) or baseCursor
   if self.MouseLookEnabled then
      self:SetMouseLook(not wantCursor)
   end
   if self.GamePadLookEnabled then
      if held then self.GamePadLookHold = true end
      if not SpellIsTargeting() and not self.GamePadMouseMode then
         if held then
            if not self.GamePadClickCached then
               self.GamePadLeftClickCache = GetCVar('GamePadCursorLeftClick')
               self.GamePadRightClickCache = GetCVar('GamePadCursorRightClick')
               self.GamePadClickCached = true
            end
            SetCVar('GamePadCursorLeftClick', 'NONE')
            SetCVar('GamePadCursorRightClick', 'NONE')
         elseif self.GamePadClickCached then
            SetCVar('GamePadCursorLeftClick', self.GamePadLeftClickCache)
            SetCVar('GamePadCursorRightClick', self.GamePadRightClickCache)
            self.GamePadClickCached = false
         end
      end
      self:ApplyGamePadCursorControl(wantCursor)
      if not held then self.GamePadLookHold = false end
   end
end

function GamePadLookMixin:SetCameraLook(enable)
   local cursorOn = enable and true or false
   self.CameraLookOff = cursorOn
   if self.MouseLookEnabled then
      self:SetMouseLook(not cursorOn)
   end
   if self.GamePadLookEnabled then
      self:ApplyGamePadCursorControl(cursorOn)
   end
end

function GamePadLookMixin:SetGamePadMouse(enable)
   if not SpellIsTargeting() and not self.GamePadLookHold then
      if enable == nil then
         enable = not self.GamePadMouseMode
      end
      self.CameraLookOff = false
      self.GamePadClickCached = false
      if self.MouseLookEnabled then
         if enable then
            self:SetMouseLook(false)
         else
            self:SetMouseLook(true)
         end
      end
      if self.GamePadLookEnabled then
         if enable then
            self.GamePadMouseMode = true
            SetCVar('GamePadCursorAutoEnable', 0)
            SetCVar('GamePadCursorAutoDisableSticks', 0)
            SetCVar('GamePadCursorAutoDisableJump', 0)
            SetCVar('GamePadCursorLeftClick', self.GamePadLeftClick)
            SetCVar('GamePadCursorRightClick', self.GamePadRightClick)
            SetGamePadCursorControl(true)
            self:GPPlaySound(100)
         else
            self.GamePadMouseMode = false
            SetCVar('GamePadCursorAutoEnable', self.GamePadAutoEnable)
            SetCVar('GamePadCursorAutoDisableSticks', self.GamePadAutoDisableSticks)
            SetCVar('GamePadCursorAutoDisableJump', self.GamePadAutoDisableJump)
            SetCVar('GamePadCursorLeftClick', 'NONE')
            SetCVar('GamePadCursorRightClick', 'NONE')
            SetGamePadCursorControl(false)
            self:GPPlaySound(100)
         end
      end
   end
end

function GamePadLookMixin:OnSpellTarget()
   if SpellIsTargeting() then
      if self.MouseLookEnabled then
         if IsMouselooking() then
            MouselookStop()
         end
      end
      self.SpellTargetingStarted = true
      if self.GamePadLookEnabled and not self.GamePadMouseMode then
         if config.GamePad.GPCenterCursor == 0 then
            SetCVar('GamePadCursorCentering', true)
         end
         if config.GamePad.GPCenterEmu == 0 then
            SetCVar('GamePadCursorCenteredEmulation', true)
         end
         if not self.GamePadLookHold and not self.GamePadClickCached then
            self.GamePadLeftClickCache = GetCVar('GamePadCursorLeftClick')
            self.GamePadRightClickCache = GetCVar('GamePadCursorRightClick')
            self.GamePadClickCached = true
         end
         SetCVar('GamePadCursorLeftClick', self.SpellTargetConfirmButton)
         SetCVar('GamePadCursorRightClick', self.SpellTargetCancelButton)
         if GetCVar('GamePadCursorForTargeting') == "1" then
            SetGamePadCursorControl(true)
         end
      end
   elseif self.SpellTargetingStarted then
      if self.GamePadLookEnabled and not self.GamePadMouseMode then
         local function togglecvar()
            -- Abort if a new ground-targeted spell started before release.
            if SpellIsTargeting() then return end
            -- We need to wait for the click to finish.
            -- 11.0.2 was interacting with the world
            -- while left mouse was down and errored
            -- on cvar changes.
            if not IsMouseButtonDown() then
               if not self.GamePadLookHold then
                  if self.GamePadClickCached then
                     SetCVar('GamePadCursorLeftClick', self.GamePadLeftClickCache)
                     SetCVar('GamePadCursorRightClick', self.GamePadRightClickCache)
                     self.GamePadClickCached = false
                  end
                  if GetCVar('GamePadCursorForTargeting') == "1" then
                     SetGamePadCursorControl(false)
                  end
               end
               if config.GamePad.GPCenterCursor == 0 then
                  SetCVar('GamePadCursorCentering', false)
               end
               if config.GamePad.GPCenterEmu == 0 then
                  SetCVar('GamePadCursorCenteredEmulation', false)
               end
            else
               C_Timer.After(0.025, togglecvar)
            end
         end
         C_Timer.After(0.0, togglecvar)
      end
      self.SpellTargetingStarted = false
   end
end

function GamePadLookMixin:CreateLookStatusFrame()
   self.MouseStatusFrame = CreateFrame("Frame")
   self.MouseStatusFrame:SetPoint("CENTER", addon.Crosshotbar, "TOP", 0, 4)
   self.MouseStatusFrame.backgtex = self.MouseStatusFrame:CreateTexture(nil,"BACKGROUND")
   self.MouseStatusFrame.backgtex:SetAtlas("CircleMaskScalable", true)
   self.MouseStatusFrame.backgtex:SetVertexColor(0,0,0,1)
   self.MouseStatusFrame.backgtex:SetPoint("CENTER")
   self.MouseStatusFrame.backgtex:SetSize(20, 20)
   self.MouseStatusFrame.backgtex:Show()
   self.MouseStatusFrame.mousetex = self.MouseStatusFrame:CreateTexture()
   self.MouseStatusFrame.mousetex:SetAtlas("ClickCast-Icon-Mouse", true)
   self.MouseStatusFrame.mousetex:SetPoint("CENTER")
   self.MouseStatusFrame.mousetex:SetSize(20, 20)
   self.MouseStatusFrame.mousetex:Hide()
   self.MouseStatusFrame.pointtex = self.MouseStatusFrame:CreateTexture()
   self.MouseStatusFrame.pointtex:SetAtlas("Cursor_cast_32", true)
   self.MouseStatusFrame.pointtex:SetPoint("CENTER", 2, -2)
   self.MouseStatusFrame.pointtex:SetSize(14, 14)
   self.MouseStatusFrame.pointtex:SetAlpha(0.9)
   self.MouseStatusFrame.pointtex:Hide()
   self.MouseStatusFrame:SetSize(20, 20)
   self.MouseStatusFrame:Hide()
   SecureHandlerSetFrameRef(self, "MouseStatusFrame", self.MouseStatusFrame)
end

local function IsMouseUnlockPanelOpen()
   return (GameMenuFrame and GameMenuFrame:IsShown())
      or (SettingsPanel and SettingsPanel:IsShown())
      or (CrossHotbarQuickPanel and CrossHotbarQuickPanel:IsShown())
      or (CrossHotbarReloadNoticeFrame and CrossHotbarReloadNoticeFrame:IsShown())
      or false
end

function GamePadLookMixin:UpdateMouseLookForMenus()
   if not self.MouseLookEnabled then
      self.mouseLookSuspended = false
      self.savedMouseLookState = false
      return
   end

   if IsMouseUnlockPanelOpen() then
      if not self.mouseLookSuspended then
         self.savedMouseLookState = self.MouseLookState and true or false
         self.mouseLookSuspended = true
         if self.MouseLookState then
            self:SetMouseLook(false)
         end
      end
   elseif self.mouseLookSuspended then
      local restore = self.savedMouseLookState
      self.mouseLookSuspended = false
      self.savedMouseLookState = false
      if restore then
         self:SetMouseLook(true)
      end
   end
end

function GamePadLookMixin:CreateLookUpdateHooks()
   self.MouseLookState = IsMouselooking()
   self.mouseLookSuspended = false
   self.savedMouseLookState = false
   self.MouseOnUpdateFrame = CreateFrame("Frame", ADDON .. "OnUpdateFrame")
   
   function self.MouseOnUpdateFrame:onUpdate(...)
      if addon.GamePad.MouseLookEnabled then
         if addon.GamePad.MouseLookState then
            if IsMouselooking() ~= addon.GamePad.MouseLookState then
               addon.GamePad:SetMouseLook(addon.GamePad.MouseLookState)
            end
         end
      end
   end

   self.MouseOnUpdateFrame:SetScript("OnUpdate", self.MouseOnUpdateFrame.onUpdate)
   self.MouseOnUpdateFrame:Hide()

   if SetGamePadCursorControl then
      hooksecurefunc('SetGamePadCursorControl', GenerateClosure(self.SetGamePadCursorControl, self))
   end

   local syncMenus = GenerateClosure(self.UpdateMouseLookForMenus, self)
   if GameMenuFrame then
      GameMenuFrame:HookScript("OnShow", syncMenus)
      GameMenuFrame:HookScript("OnHide", syncMenus)
   end
   if SettingsPanel then
      SettingsPanel:HookScript("OnShow", syncMenus)
      SettingsPanel:HookScript("OnHide", syncMenus)
   end
   addon.Events:RegisterCallback("MODAL_VISIBILITY_CHANGED", self.UpdateMouseLookForMenus, self)
end

function GamePadLookMixin:AddMovieLookHandlers()
   local mouselookhandlerstate = false
   local gamepadlookhandlerstate = false

   local createmousehandler = function(start)
      return function(frame)
         if addon.GamePad:HasExternalNav() then return end
         if addon.GamePad.MouseLookEnabled then
            if IsMouselooking() then
               addon.GamePad:SetMouseLook(not start)
               mouselookhandlerstate = start
            end
         end
         if addon.GamePad.GamePadLookEnabled then
            addon.GamePad:SetGamePadMouse(start)
            gamepadlookhandlerstate = start
         end
      end
   end
   
   local mousehandlerstart = createmousehandler(true)
   local mousehandlerstop = createmousehandler(false)

   -- Hook unconditionally; createmousehandler checks MouseLookEnabled and
   -- GamePadLookEnabled live so toggling either option works without reload.
   CinematicFrameCloseDialog:HookScript("OnShow", mousehandlerstart)
   CinematicFrameCloseDialog:HookScript("OnHide", mousehandlerstop)
   MovieFrame.CloseDialog:HookScript("OnShow", mousehandlerstart)
   MovieFrame.CloseDialog:HookScript("OnHide", mousehandlerstop)
end
