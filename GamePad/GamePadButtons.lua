local ADDON, addon = ...

-- begin: Pair button snippets
-- Used by: CreatePairButton, CreateLeft*/CreateRight*Button
-- Pair states:
--   4 = IDLE
--   6 = L       (pressed from IDLE)
--   7 = R       (pressed from IDLE)
--   3 = LR      (L held, then R)
--   5 = RL      (R held, then L)
--   2 = L_POST  (was RL, then R released; distinct from 6 for dblclick == 2)
--   1 = R_POST  (was LR, then L released; distinct from 7 for dblclick == 2)
local CalculatePairState = [[
   local down, state, button = ...
   local isLeft  = (button == "LeftButton")
   local isRight = (button == "RightButton")
   if not isLeft and not isRight then
      return false, state
   end

   local nextState
   if down then
      if state == 4 then
         nextState = isLeft and 6 or 7
      elseif (state == 6 or state == 2) and isRight then
         nextState = 3
      elseif (state == 7 or state == 1) and isLeft then
         nextState = 5
      end
   else
      if (state == 6 or state == 2) and isLeft then
         nextState = 4
      elseif (state == 7 or state == 1) and isRight then
         nextState = 4
      elseif state == 3 then
         nextState = isLeft and 1 or 6
      elseif state == 5 then
         nextState = isRight and 2 or 7
      end
   end

   if nextState then
      return true, nextState
   end
   return false, state
]]

local SetButtonPairState = [[
   local button, down, pairname = ...

   local GamePad = self:GetFrameRef('GamePad')

   if GamePad ~= nil then
      local state = GamePad:GetAttribute(pairname.."state")
      local found, newstate = self:RunAttribute('CalculatePairState', down, state, button)

      if found then
         GamePad:SetAttribute("state-"..pairname, newstate)
      end
   end
]]

-- Expanded states (GamePad "expandedstate"):
--   0 = OFF
--   1 = LEFT       (double-tap L active, or armed while IDLE in dblclick == 2; clears on release)
--   2 = RIGHT      (double-tap R active, or armed while IDLE in dblclick == 2; clears on release)
--   3 = HOLD       (HOLDEXPANDED from Default ACTION; persists across IDLE until released)
--   4 = LEFT_HOLD  (LEFTEXPANDED standalone held; blocks physical LeftTrigger input)
--   5 = RIGHT_HOLD (RIGHTEXPANDED standalone held; blocks physical RightTrigger input)
--   6 = TRIG_HOLD  (HOLDEXPANDED from TRIG/modifier layer; auto-clears on IDLE)
-- Resolved values passed to Crosshotbar SetTriggerState: 0 = OFF, 1 = LEFT, 2 = RIGHT.
local SetButtonExpanded = [[
   local button = ...
   local GamePad = self:GetFrameRef('GamePad')
   if GamePad == nil then
      return false
   end

   local dblclick = GamePad:GetAttribute("wxhbdclk")
   local state = GamePad:GetAttribute("triggerstate")
   local side = (button == "LeftButton") and 1 or (button == "RightButton" and 2 or 0)
   if side == 0 then
      return false
   end

   if dblclick == 1 then
      if state == 4 then
         self:SetAttribute("event-ncount", 0)
         GamePad:SetAttribute("state-expanded", side)
      end
      return false
   elseif dblclick == 2 then
      local expectedState = (side == 1) and 6 or 7
      if state == expectedState and GamePad:GetAttribute("expandedstate") == 0 then
         self:SetAttribute("event-ncount", 0)
         GamePad:RunAttribute("ArmExpanded", side)
         return true
      end
      return false
   end
   return false
]]
-- end: Pair button snippets

addon.GamePadButtonsMixin = {
   LeftTriggerButton = nil,
   RightTriggerButton = nil,
   LeftShoulderButton = nil,
   RightShoulderButton = nil,
   LeftPaddleButton = nil,
   RightPaddleButton = nil
}

local GamePadButtonsMixin = addon.GamePadButtonsMixin

function GamePadButtonsMixin:AddEventHandler(frame)
   frame:SetAttribute("event-ready", 0)
   frame:SetAttribute("event-ncount", 0)
   RegisterAttributeDriver(frame, "event-ready", 1)
   frame:Execute([[ ncount = 0 ]])
   frame:SetAttributeNoHandler("_onattributechanged", [[
        if name == "event-ready" then
           if value == 1 and ncount > 0 then
              ncount = ncount - 1
              if ncount > 0 then
                 self:SetAttribute("event-ready", 0)
              end
           end
        end
        if name == "event-ncount" then
           if value > 0 then
              ncount = value
              self:SetAttribute("event-ready", 0)
           else
              ncount = 0
              self:SetAttribute("event-ready", 1)
           end
        end
    ]])
end

function GamePadButtonsMixin:RegisterClickNotifiers()
   self:Execute([[ LastButtonDown = "" ]])
   self:SetAttribute("SetActionButton", [[
      local name = ...
      if LastButtonDown == 'LeftTrigger' and name ~= 'LeftTrigger' then
         local button = self:GetFrameRef('LeftTriggerButton')
         local ready = button:GetAttribute("event-ready")
         if ready == 0 then
            button:SetAttribute("event-ncount", 0)
         end
      elseif LastButtonDown == 'RightTrigger' and name ~= 'RightTrigger' then
         local button = self:GetFrameRef('RightTriggerButton')
         local ready = button:GetAttribute("event-ready")
         if ready == 0 then
            button:SetAttribute("event-ncount", 0)
         end
      end
      LastButtonDown = name
   ]])

   
   local function RegisterFunc(button)

      SecureHandlerSetFrameRef(button, 'GamePadButtons', self)
      
      local ClickNotifier = [[
         local down = ...
         if down then
            local GamePadButtons = self:GetFrameRef('GamePadButtons')
            GamePadButtons:RunAttribute("SetActionButton", self:GetName())
         end
      ]]
      button:SetAttribute("ClickNotifier", ClickNotifier)

      local PreClickNotifier = [[
         local down, slot = ...
         if not down then
            return false
         end
         local GamePadButtons = self:GetFrameRef('GamePadButtons')
         if not GamePadButtons then
            return false
         end
         if GamePadButtons:GetAttribute("EditMode") then
            if slot then
               GamePadButtons:CallMethod("EditBinding", slot)
            end
            self:SetAttribute("type", nil)
            return false
         end
         if self:GetAttribute("type") == nil or not slot then
            return false
         end
         if GamePadButtons:GetAttribute("Mouseover") and UnitExists("mouseover") then
            local actionType, id = GetActionInfo(slot)
            local helpful, harmful = false, false
            if actionType == "spell" and id then
               helpful = IsSpellHelpful(id)
               harmful = IsSpellHarmful(id)
            elseif actionType == "item" and id then
               helpful = IsHelpfulItem(id)
               harmful = IsHarmfulItem(id)
            end
            if (helpful and PlayerCanAssist("mouseover"))
               or (harmful and PlayerCanAttack("mouseover"))
            then
               self:SetAttribute("unit", "mouseover")
            end
            return true
         end
         return false
      ]]
      button:SetAttribute("PreClickNotifier", PreClickNotifier)
   end
      
   addon.Crosshotbar:RegisterHotbarButtons(RegisterFunc)
end

function GamePadButtonsMixin:CreatePairButton(ButtonName)
   local Button = CreateFrame("Button", ADDON .. ButtonName .. "ButtonFrame",
                              self, "SecureActionButtonTemplate, SecureHandlerAttributeTemplate" )
   Button:SetFrameStrata("BACKGROUND")
   Button:SetPoint("TOP", self, "LEFT", 0, 0)
   Button:RegisterForClicks("AnyDown", "AnyUp")
   Button:SetAttribute("useOnKeyDown", true)
   Button:SetAttribute("CalculatePairState", CalculatePairState)
   Button:Hide()
   
   SecureHandlerSetFrameRef(Button, 'GamePad', addon.GamePad)
   SecureHandlerSetFrameRef(self, ButtonName, Button)
   return Button
end

function GamePadButtonsMixin:CreateLeftTriggerButton()
   self.LeftTriggerButton = self:CreatePairButton("LeftTrigger")
   self.LeftTriggerButton:SetAttribute("SetButtonPairState", SetButtonPairState)
   self.LeftTriggerButton:SetAttribute("SetButtonExpanded", SetButtonExpanded)
   self:AddEventHandler(self.LeftTriggerButton)
   SecureHandlerWrapScript(self.LeftTriggerButton, "OnClick", self.LeftTriggerButton, [[
      local GamePad = self:GetFrameRef('GamePad')
      if GamePad ~= nil then
         local expandedstate = GamePad:GetAttribute("expandedstate")
         local dblclick = GamePad:GetAttribute("wxhbdclk")
         local handled = false

         if (down and dblclick == 1) or (not down and dblclick == 2) then
            if expandedstate ~= 4 then
               GamePad:RunAttribute("SetActionButton", "LeftTrigger")
            end

            local ready = self:GetAttribute("event-ready")
            if ready == 0 then
               handled = self:RunAttribute("SetButtonExpanded", "LeftButton")
            elseif dblclick == 1 or expandedstate == 0 then
               self:SetAttribute("event-ncount", 2)
            end
         end

         if not handled and expandedstate ~= 4 then
            self:RunAttribute("SetButtonPairState", "LeftButton", down, "trigger")
         end
      end
   ]])
end

function GamePadButtonsMixin:CreateRightTriggerButton()
   self.RightTriggerButton = self:CreatePairButton("RightTrigger")
   self.RightTriggerButton:SetAttribute("SetButtonPairState", SetButtonPairState)
   self.RightTriggerButton:SetAttribute("SetButtonExpanded", SetButtonExpanded)
   self:AddEventHandler(self.RightTriggerButton)
   SecureHandlerWrapScript(self.RightTriggerButton, "OnClick", self.RightTriggerButton, [[
      local GamePad = self:GetFrameRef('GamePad')
      if GamePad ~= nil then
         local expandedstate = GamePad:GetAttribute("expandedstate")
         local dblclick = GamePad:GetAttribute("wxhbdclk")
         local handled = false

         if (down and dblclick == 1) or (not down and dblclick == 2) then
            if expandedstate ~= 5 then
               GamePad:RunAttribute("SetActionButton", "RightTrigger")
            end

            local ready = self:GetAttribute("event-ready")
            if ready == 0 then
               handled = self:RunAttribute("SetButtonExpanded", "RightButton")
            elseif dblclick == 1 or expandedstate == 0 then
               self:SetAttribute("event-ncount", 2)
            end
         end

         if not handled and expandedstate ~= 5 then
            self:RunAttribute("SetButtonPairState", "RightButton", down, "trigger")
         end
      end
   ]])
end

function GamePadButtonsMixin:CreateLeftShoulderButton()
   self.LeftShoulderButton = self:CreatePairButton("LeftShoulder")
   self.LeftShoulderButton:SetAttribute("SetButtonPairState", SetButtonPairState)
   SecureHandlerWrapScript(self.LeftShoulderButton, "OnClick", self.LeftShoulderButton,
      [[self:RunAttribute("SetButtonPairState", "LeftButton", down, "shoulder")]])
end

function GamePadButtonsMixin:CreateRightShoulderButton()
   self.RightShoulderButton = self:CreatePairButton("RightShoulder")
   self.RightShoulderButton:SetAttribute("SetButtonPairState", SetButtonPairState)
   SecureHandlerWrapScript(self.RightShoulderButton, "OnClick", self.RightShoulderButton,
      [[self:RunAttribute("SetButtonPairState", "RightButton", down, "shoulder")]])
end

function GamePadButtonsMixin:CreateLeftPaddleButton()
   self.LeftPaddleButton = self:CreatePairButton("LeftPaddle")
   self.LeftPaddleButton:SetAttribute("SetButtonPairState", SetButtonPairState)
   SecureHandlerWrapScript(self.LeftPaddleButton, "OnClick", self.LeftPaddleButton,
      [[self:RunAttribute("SetButtonPairState", "LeftButton", down, "paddle")]])
end

function GamePadButtonsMixin:CreateRightPaddleButton()
   self.RightPaddleButton = self:CreatePairButton("RightPaddle")
   self.RightPaddleButton:SetAttribute("SetButtonPairState", SetButtonPairState)
   SecureHandlerWrapScript(self.RightPaddleButton, "OnClick", self.RightPaddleButton,
      [[self:RunAttribute("SetButtonPairState", "RightButton", down, "paddle")]])
end

function GamePadButtonsMixin:CreateModifierButton(Name)
   self[Name.."Button"] = CreateFrame("Button", ADDON .. Name .. "ButtonFrame",
      self, "SecureActionButtonTemplate, SecureHandlerStateTemplate")
   self[Name.."Button"]:SetFrameStrata("BACKGROUND")
   self[Name.."Button"]:SetPoint("TOP", self, "LEFT", 0, 0)
   self[Name.."Button"]:RegisterForClicks("AnyDown", "AnyUp")
   self[Name.."Button"]:SetAttribute("useOnKeyDown", true)
   self[Name.."Button"]:Hide()
   
   SecureHandlerSetFrameRef(self[Name.."Button"], 'GamePad', addon.GamePad)
   SecureHandlerSetFrameRef(self[Name.."Button"], 'Crosshotbar', addon.Crosshotbar)
   
   self[Name.."Button"]:SetAttribute("*type1", "macro")
   self[Name.."Button"]:SetAttribute("macrotext1", "")
   self[Name.."Button"]:SetAttribute("modstate", 0)
   self[Name.."Button"]:SetAttribute("modname", "")
   self[Name.."Button"]:SetAttribute("trigstate", 4)
   self[Name.."Button"]:SetAttribute("hasBindings", false)
   self[Name.."Button"]:SetAttribute("SetActionBindings", [[
      local modname = ...
      if modname == "" and self:GetAttribute("hasBindings") then
         self:ClearBindings()
         self:SetAttribute("macrotext1", "")
         self:SetAttribute("hasBindings", false)
      end
      local binding = self:GetAttribute(modname .. "BINDING")
      if modname == "" and binding ~= nil and binding ~= "" then
         local GamePad = self:GetFrameRef("GamePad")
         if GamePad and GamePad:GetAttribute("IsSyncReservedKey")
            and GamePad:RunAttribute("IsSyncReservedKey", binding)
         then
            binding = nil
         end
      end
      if binding ~= nil and binding ~= "" then
         local action = self:GetAttribute(modname .. "ACTION")
         self:SetAttribute("ACTIVE", action)
         self:SetBindingClick(true, binding, self:GetName(), "LeftButton")
         self:SetAttribute("hasBindings", true)
      end
   ]])
   SecureHandlerWrapScript(self[Name.."Button"], "OnClick", self[Name.."Button"], [[
      if self:GetAttribute("ACTIVE")  then
         self:RunAttribute("ACTIVE", down)
      end
   ]])
end

function GamePadButtonsMixin:AddUpdateModifierName()
self:SetAttribute("UpdateModifierName", [[
   local type = ...
   local trig = ""
   local mod  = ""

   if type == "trigger" then
      type = self:GetAttribute("modtype")
   end

   local triggerstate = self:GetAttribute("triggerstate")
   if triggerstate ~= 0 and triggerstate ~= 4 then
      trig = "TRIG"
   end

   if type == "shoulder" then
      local shoulderstate = self:GetAttribute("shoulderstate")
      self:SetAttribute("modtype", type)
      if shoulderstate == 6 or shoulderstate == 3 or shoulderstate == 2 then
         mod = "SPADL"
      end
      if shoulderstate == 7 or shoulderstate == 5 or shoulderstate == 1 then
         mod = "SPADR"
      end
   end

   if type == "paddle"  then
      local paddlestate = self:GetAttribute("paddlestate")
      self:SetAttribute("modtype", type)
      if paddlestate == 6 or paddlestate == 3 or paddlestate == 2 then
         mod = "PPADL"
      end
      if paddlestate == 7 or paddlestate == 5 or paddlestate == 1 then
         mod = "PPADR"
      end
   end

   self:SetAttribute("modname", mod .. trig)
   -- print("[" .. mod .. trig .. "]")
]])
end

function GamePadButtonsMixin:SyncBindingModules()
   if InCombatLockdown() then return end
   local sorted = {}
   for i, entry in ipairs(addon.BindingModules) do
      sorted[i] = entry
   end
   table.sort(sorted, function(a, b)
      if a.priority ~= b.priority then
         return a.priority < b.priority
      end
      return a.order < b.order
   end)
   for i, entry in ipairs(sorted) do
      SecureHandlerSetFrameRef(self, "BindingModule" .. i, entry.frame)
   end
   self:SetAttribute("NumBindingModules", #sorted)
end

function GamePadButtonsMixin:AddUpdateModuleBindings()
   self:SetAttribute("lastModName", nil)
   self:SetAttribute("UpdateModuleBindings", [[
      local force = ...
      local modname = self:GetAttribute("modname") or ""
      local lastModName = self:GetAttribute("lastModName")
      if not force and modname == lastModName then
         return
      end
      self:SetAttribute("lastModName", modname)

      local nbuttons = self:GetAttribute("NumModifierButtons") or 0
      for i = 1, nbuttons do
         local button = self:GetFrameRef("ModifierButton" .. i)
         if button ~= nil then
            button:RunAttribute("SetActionBindings", modname)
         end
      end

      local nmodules = self:GetAttribute("NumBindingModules") or 0
      for i = 1, nmodules do
         local module = self:GetFrameRef("BindingModule" .. i)
         if module ~= nil then
            module:RunAttribute("SetActionBindings", modname)
         end
      end
   ]])
end

function GamePadButtonsMixin:AddTriggerHandler()
   self:SetAttribute("triggerstate", 4)
   self:SetAttribute("_onstate-trigger", [[
      self:SetAttribute("triggerstate", newstate)

      self:RunAttribute("UpdateModifierName", "trigger")

      local focus = self:GetAttribute("FocusState")
      if focus then
         self:RunAttribute("UpdateModuleBindings")

         local Crosshotbar = self:GetFrameRef('Crosshotbar')
         if Crosshotbar ~= nil then

            local hotbar_expanded = self:GetAttribute("expandedstate")

            if hotbar_expanded >= 3 then
               if hotbar_expanded == 6 and newstate == 4 then
                  self:SetAttribute("expandedstate", 0)
               end
               hotbar_expanded = 0
               if (newstate == 6 or newstate == 3 or newstate == 2) then hotbar_expanded = 1 end
               if (newstate == 7 or newstate == 5 or newstate == 1) then hotbar_expanded = 2 end
            else
               if not ((hotbar_expanded == 1 and (newstate == 6 or newstate == 3)) or
                       (hotbar_expanded == 2 and (newstate == 7 or newstate == 5))) then
                  hotbar_expanded = 0
                  self:SetAttribute("expandedstate", 0)
               end
            end

            Crosshotbar:RunAttribute("SetTriggerState", newstate, hotbar_expanded)
         end
      end
   ]])
end

function GamePadButtonsMixin:AddShoulderHandler()
   self:SetAttribute("shoulderstate", 4)
   self:SetAttribute("_onstate-shoulder", [[
      self:SetAttribute("shoulderstate", newstate)

      self:RunAttribute("UpdateModifierName", "shoulder")

      local focus = self:GetAttribute("FocusState")
      if focus then
         self:RunAttribute("UpdateModuleBindings")

         local Crosshotbar = self:GetFrameRef('Crosshotbar')
         if Crosshotbar ~= nil then
            Crosshotbar:SetAttribute("state-shoulder", newstate)
         end
      end
   ]])
end

function GamePadButtonsMixin:AddPaddleHandler()
   self:SetAttribute("paddlestate", 4)
   self:SetAttribute("_onstate-paddle", [[
      self:SetAttribute("paddlestate", newstate)

      self:RunAttribute("UpdateModifierName", "paddle")

      local focus = self:GetAttribute("FocusState")
      if focus then
         self:RunAttribute("UpdateModuleBindings")

         local Crosshotbar = self:GetFrameRef('Crosshotbar')
         if Crosshotbar ~= nil then
            Crosshotbar:SetAttribute("state-paddle", newstate)
         end
      end
   ]])
end

function GamePadButtonsMixin:AddExpandedHandler()
   self:SetAttribute("expandedstate", 0)
   self:SetAttribute("_onstate-expanded", [[
      self:SetAttribute("expandedstate", newstate)
   ]])
   self:SetAttribute("ArmExpanded", [[
      local side = ...
      self:SetAttribute("triggerstate", 4)
      self:SetAttribute("expandedstate", side)
      self:RunAttribute("UpdateModifierName", "trigger")

      local focus = self:GetAttribute("FocusState")
      if focus then
         self:RunAttribute("UpdateModuleBindings")
         local Crosshotbar = self:GetFrameRef('Crosshotbar')
         if Crosshotbar ~= nil then
            Crosshotbar:RunAttribute("SetTriggerState", 4, side)
         end
      end
   ]])
end

function GamePadButtonsMixin:AddRefreshButtonState()
   self:SetAttribute("RefreshButtonState", [[
      local triggerstate = self:GetAttribute("triggerstate")
      local shoulderstate = self:GetAttribute("shoulderstate")
      local paddlestate = self:GetAttribute("paddlestate")
      local expandedstate = self:GetAttribute("expandedstate")

      self:SetAttribute("lastModName", nil)
      if triggerstate == 4 and (expandedstate == 1 or expandedstate == 2) then
         self:RunAttribute("ArmExpanded", expandedstate)
      else
         self:SetAttribute("state-trigger", triggerstate)
      end
      self:SetAttribute("state-shoulder", shoulderstate)
      self:SetAttribute("state-paddle", paddlestate)
   ]])
end

function GamePadButtonsMixin:AddResetButtonState()
   self:SetAttribute("ResetButtonState", [[
      self:SetAttribute("lastModName", nil)
      self:SetAttribute("Mouseover", false)
      self:SetAttribute("state-expanded", 0)
      self:SetAttribute("state-trigger", 4)
      self:SetAttribute("state-shoulder", 4)
      self:SetAttribute("state-paddle", 4)

      local Crosshotbar = self:GetFrameRef('Crosshotbar')
      if Crosshotbar ~= nil then
         Crosshotbar:RunAttribute("SetTriggerState", 4, 0)
         Crosshotbar:SetAttribute("state-shoulder", 4)
         Crosshotbar:SetAttribute("state-paddle", 4)
      end

      local nbuttons = self:GetAttribute("NumModifierButtons") or 0
      for i = 1, nbuttons do
         local button = self:GetFrameRef("ModifierButton" .. i)
         if button ~= nil and button:GetAttribute("hasBindings") then
            button:ClearBindings()
            button:SetAttribute("macrotext1", "")
            button:SetAttribute("hasBindings", false)
         end
      end

      local nmodules = self:GetAttribute("NumBindingModules") or 0
      for i = 1, nmodules do
         local module = self:GetFrameRef("BindingModule" .. i)
         if module ~= nil then
            if module:GetAttribute("ClearActionBindings") then
               module:RunAttribute("ClearActionBindings")
            elseif module:GetAttribute("hasBindings") then
               module:ClearBindings()
               module:SetAttribute("hasBindings", false)
            end
         end
      end
   ]])
end

function GamePadButtonsMixin:AddStateHandlers()
   self:SetAttribute("Mouseover", false)
   self:AddUpdateModifierName()
   self:AddUpdateModuleBindings()
   self:AddTriggerHandler()
   self:AddShoulderHandler()
   self:AddPaddleHandler()
   self:AddExpandedHandler()
   self:AddRefreshButtonState()
   self:AddResetButtonState()
end
