local _, addon = ...

local Handlers = {}
addon.GroupHandlers = Handlers

-------------------------------------------------------------------------------
-- Secure Handler Snippets
-------------------------------------------------------------------------------

-- begin: Install helpers
local SYNC_SOFT_BINDINGS_SNIPPET = [[
   local sb = self:GetFrameRef("SoftBindings")
   if not sb then return end
   sb:ClearBindings()
   local prefix = self:GetAttribute("binding_prefix") or ""
   local state = self:GetAttribute("soft_state") or 0
   if prefix == "" and state > 0 then
      local confirmBind = self:GetAttribute("soft_confirm_bind")
      if confirmBind and confirmBind ~= "" then
         sb:SetBindingClick(true, confirmBind, self:GetName(), "MiddleButton")
      end
      local cancelBind = self:GetAttribute("soft_cancel_bind")
      if cancelBind and cancelBind ~= "" then
         sb:SetBindingClick(true, cancelBind, self:GetName(), "Button6")
      end
   end
]]

local SET_SOFT_STATE_SNIPPET = [[
   local newState, skipHighlight, clearHard = ...
   newState = newState or 0
   if clearHard then
      _hard_frame = nil
   end
   self:SetAttribute("soft_state", newState)
   if newState == 0 then
      local mode = self:GetAttribute("target_mode") or "HARD"
      if mode ~= "HARD" then
         local in_group_target = UnitPlayerOrPetInRaid("target")
            or UnitPlayerOrPetInParty("target")
         local anchor = nil
         if not clearHard and _hard_frame and _hard_frame:IsVisible()
            and (mode == "SOFT" or in_group_target)
         then
            local hardUnit = _hard_frame:GetAttribute("unit")
            if hardUnit and UnitExists(hardUnit) then
               anchor = _hard_frame
            end
         end
         if not anchor and mode == "SOFT" then
            local pf = self:GetFrameRef("player_frame")
            if pf and pf ~= self and pf:IsVisible() then
               anchor = pf
            end
         end
         if anchor then
            local anchorUnit = anchor:GetAttribute("unit") or "player"
            self:SetAttribute("target_frame", anchor)
            self:SetAttribute("unit", anchorUnit)
            self:SetAttribute("group_change", true)
         elseif mode == "SOFT" then
            self:SetAttribute("target_frame", nil)
            self:SetAttribute("unit", "player")
         end
      end
   end
   self:RunAttribute("SyncSoftBindings")
   if not skipHighlight then
      self:CallMethod("UpdateSoftTargetHighlight")
   end
]]

local RESOLVE_SOFT_ACTION_SNIPPET = [[
   local slot, helpful = ...
   local state = self:GetAttribute("soft_state") or 0
   if state == 0 then
      return nil
   end

   local mode = self:GetAttribute("target_mode") or "HARD"
   if mode == "HARD" then
      return nil
   end

   if slot and self:GetAttribute("slot_no_range_" .. slot) then
      return nil
   end

   local softUnit = self:GetAttribute("unit")
   if not softUnit or not UnitExists(softUnit) or not PlayerCanAssist(softUnit) then
      self:RunAttribute("SetSoftState", 0)
      return nil
   end

   if not helpful then
      return nil
   end

   if mode == "SOFT" then
      self:RunAttribute("SetSoftState", 0)
   end
   return softUnit
]]

local SET_ACTION_BINDINGS_SNIPPET = [[
   local prefix = ...
   self:SetAttribute("binding_prefix", prefix or "")
   self:SetAttribute("event-ncount", 0)
   if prefix == "" or prefix == "TRIG" then
      self:ClearBindings()
   end
   local binding = self:GetAttribute(prefix .. "UNITNAVUP")
   if binding and binding ~= "" then
      self:SetBindingClick(true, binding, self:GetName(), "Button4")
   end
   binding = self:GetAttribute(prefix .. "UNITNAVDOWN")
   if binding and binding ~= "" then
      self:SetBindingClick(true, binding, self:GetName(), "Button5")
   end
   binding = self:GetAttribute(prefix .. "UNITNAVLEFT")
   if binding and binding ~= "" then
      self:SetBindingClick(true, binding, self:GetName(), "LeftButton")
   end
   binding = self:GetAttribute(prefix .. "UNITNAVRIGHT")
   if binding and binding ~= "" then
      self:SetBindingClick(true, binding, self:GetName(), "RightButton")
   end
   self:RunAttribute("SyncSoftBindings")
]]

local CLEAR_ACTION_BINDINGS_SNIPPET = [[
   self:SetAttribute("event-ncount", 0)
   self:ClearBindings()
   local sb = self:GetFrameRef("SoftBindings")
   if sb then
      sb:ClearBindings()
   end
]]

local ON_ATTRIBUTE_CHANGED_SNIPPET = [[
   if name == "event-ready" then
      if value == 1 and _ncount > 0 then
         _ncount = _ncount - 1
         -- Note: SecureStateDriverManager re-evaluates on PLAYER_TARGET_CHANGED
         -- (consuming 100->99 immediately on target change), so auto-advance begins
         -- on the next 0.2s tick (0-200ms). If taps double-advance, arm _ncount=100
         -- and event-ready=0 in SecureHandlerWrapScript's postBody (return nil,"arm"
         -- from preBody) so our own target change finishes first (consistent 200-400ms).
         if _ncount < 99 then
            self:RunAttribute("processGroups", _button, true)
         end
         self:SetAttribute("event-ready", 0)
      end
   elseif name == "event-ncount" then
      if value > 0 then
         _ncount = value
         self:SetAttribute("event-ready", 0)
      else
         _ncount = 0
         self:SetAttribute("event-ready", 1)
      end
   end
]]

local ON_CLICK_PRE_SNIPPET = [[
   if button == "MiddleButton" or button == "Button6" then
      _ncount = 0
      if down then
         self:SetAttribute("useOnKeyDown", true)
         return nil, (button == "MiddleButton") and "confirm" or "cancel"
      else
         self:SetAttribute("useOnKeyDown", false)
         return false
      end
   end

   _button = button
   if PlayerInGroup() then
      if down then
         _ncount = 100
         self:SetAttribute("useOnKeyDown", true)
         self:SetAttribute("event-ready", 0)
         self:RunAttribute("processGroups", _button, true)
         return nil, "check"
      else
         _ncount = 0
         self:SetAttribute("useOnKeyDown", false)
         self:SetAttribute("event-ready", 1)
         return nil, "check"
      end
   else
      _ncount = 0
      _stuck_frame = nil
      self:SetAttribute("useOnKeyDown", false)
      self:RunAttribute("ApplySoloFallback")
   end
]]

local ON_CLICK_POST_SNIPPET = [[
   if message == "confirm" then
      _hard_frame = self:GetAttribute("target_frame")
      self:RunAttribute("SetSoftState", 0)
   elseif message == "cancel" then
      self:RunAttribute("SetSoftState", 0)
   elseif message == "check" then
      local mode = self:GetAttribute("target_mode") or "HARD"
      if mode ~= "HARD" then
         _stuck_frame = nil
      elseif UnitPlayerOrPetInRaid("target") or UnitPlayerOrPetInParty("target") then
         _stuck_frame = nil
      else
         _stuck_frame = self:GetAttribute("target_frame")
      end
   end
]]

local APPLY_SOLO_FALLBACK_SNIPPET = [[
   self:RunAttribute("SetSoftState", 0, true, true)
   self:SetAttribute("*type1", "macro")
   self:SetAttribute("*type2", "macro")
   if UnitExists("target") and PlayerCanAssist("target") then
      self:SetAttribute("*type4", "macro")
      self:SetAttribute("*type5", "macro")
   else
      self:SetAttribute("*type4", "target")
      self:SetAttribute("*type5", "target")
   end
   self:SetAttribute("unit", "player")
   self:SetAttribute("target_frame", nil)
   self:CallMethod("UpdateSoftTarget", nil)
]]

local REBUILD_GROUP_GRID_SNIPPET = [[
   if not group_units then group_units = table.new() end
   if not hidden_units then hidden_units = table.new() end
   if not frame_keys then frame_keys = table.new() end
   if not _player_unit then _player_unit = 1 end
   if not _player_group then _player_group = 1 end

   local recalc = self:GetAttribute("group_change")

   if not recalc then
      for _, frame in ipairs(hidden_units) do
         if frame and frame:IsVisible() then
            recalc = true
            break
         end
      end
   end

   if not recalc then
      for _, grp in ipairs(group_units) do
         for _, frame in ipairs(grp) do
            if not frame or not frame:IsVisible() then
               recalc = true
               break
            end
         end
         if recalc then break end
      end
   end

   if not recalc then
      return
   end

   local max_group = self:GetAttribute("max_group") or 0
   local max_unit = self:GetAttribute("max_unit") or 0
   local player_id = self:GetAttribute("player_id")
   local player_frame = self:GetFrameRef("player_frame")
   local target_frame = self:GetAttribute("target_frame")

   group_units = table.new()
   hidden_units = table.new()
   frame_keys = table.new()
   _player_group = 1
   _player_unit = 1

   for x = 1, max_group do
      local col = nil
      local col_max = self:GetAttribute("group_count_" .. x) or max_unit
      for y = 1, col_max do
         local key = x .. "_" .. y
         local frame = self:GetFrameRef(key)
         if frame then
            if frame:IsVisible() then
               if not col then
                  col = table.new()
                  table.insert(group_units, col)
               end
               table.insert(col, frame)
               frame_keys[frame] = key

               local u = frame:GetAttribute("unit")
               if (player_frame and frame == player_frame)
                  or (u and (u == "player" or (player_id and u == player_id)))
               then
                  _player_group = #group_units
                  _player_unit = #col
               end

               if target_frame and frame == target_frame then
                  lastgroup = #group_units
                  lastunit = #col
               end
            else
               table.insert(hidden_units, frame)
            end
         end
      end
   end

   self:SetAttribute("group_change", false)
]]

local STEP_GROUP_GRID_SNIPPET = [[
   local button = ...
   local num_groups = #group_units
   local group_vertical = self:GetAttribute("group_vertical")

   if lastgroup < 1 or lastgroup > num_groups then
      lastgroup = math.min(_player_group, num_groups)
   end

   local num_units = #(group_units[lastgroup])
   if num_units == 0 then
      return false, false
   end

   if lastunit < 1 or lastunit > num_units then
      lastunit = math.min(_player_unit, num_units)
   end

   local mode = self:GetAttribute("target_mode") or "HARD"
   local in_group_target = UnitPlayerOrPetInRaid("target")
      or UnitPlayerOrPetInParty("target")
   local is_soft_active = (mode ~= "HARD")
      and ((self:GetAttribute("soft_state") or 0) > 0)

   local unitfound = false
   local frame = group_units[lastgroup][lastunit]
   if frame and frame:IsVisible() then
      local target_frame = self:GetAttribute("target_frame")
      if target_frame == frame then
         unitfound = true
      end
   end

   local advanced_from_stuck = false
   if not unitfound then
      _stuck_frame = nil
      lastgroup = math.min(_player_group, num_groups)
      num_units = #(group_units[lastgroup])
      lastunit = math.min(_player_unit, num_units)
   else
      local can_step = in_group_target or is_soft_active
         or (mode == "HARD" and _stuck_frame and _stuck_frame == frame)
      if can_step then
         advanced_from_stuck = (mode == "HARD") and (not in_group_target)
         local step_unit = 0
         local step_group = 0

         if group_vertical then
            if button == "Button4" then step_unit = -1
            elseif button == "Button5" then step_unit = 1
            elseif button == "LeftButton" then step_group = -1
            elseif button == "RightButton" then step_group = 1
            end
         else
            if button == "LeftButton" then step_unit = -1
            elseif button == "RightButton" then step_unit = 1
            elseif button == "Button4" then step_group = -1
            elseif button == "Button5" then step_group = 1
            end
         end

         if step_group ~= 0 then
            lastgroup = ((lastgroup - 1 + step_group) % num_groups) + 1
            num_units = #(group_units[lastgroup])
            if lastunit > num_units then
               lastunit = num_units
            end
         elseif step_unit ~= 0 then
            lastunit = ((lastunit - 1 + step_unit) % num_units) + 1
         end
      end
   end

   return true, advanced_from_stuck
]]

local APPLY_TARGET_FRAME_SNIPPET = [[
   local advanced_from_stuck = ...
   local mode = self:GetAttribute("target_mode") or "HARD"
   local frame = group_units[lastgroup] and group_units[lastgroup][lastunit]
   if frame and frame:IsVisible() then
      local newunit = frame:GetAttribute("unit") or "player"
      self:SetAttribute("unit", newunit)
      self:SetAttribute("target_frame", frame)
      if mode == "HARD" then
         if advanced_from_stuck then
            _stuck_frame = frame
         end
      else
         _stuck_frame = nil
         self:RunAttribute("SetSoftState", 1, true)
      end
      self:CallMethod("UpdateSoftTarget", frame_keys[frame])
   else
      _stuck_frame = nil
      self:SetAttribute("unit", "player")
      self:SetAttribute("target_frame", nil)
      self:SetAttribute("group_change", true)
      if mode ~= "HARD" then
         self:RunAttribute("SetSoftState", 0, true, true)
      end
      self:CallMethod("UpdateSoftTarget", nil)
   end
]]

local PROCESS_GROUPS_SNIPPET = [[
   local button, down = ...
   if not down then return end

   if not lastunit then lastunit = 1 end
   if not lastgroup then lastgroup = 1 end

   self:RunAttribute("RebuildGroupGrid")

   local num_groups = #group_units
   if num_groups == 0 or (PlayerInGroup() ~= "party" and PlayerInGroup() ~= "raid") then
      self:RunAttribute("ApplySoloFallback")
      return
   end

   local mode = self:GetAttribute("target_mode") or "HARD"
   if mode == "HARD" then
      self:SetAttribute("*type1", "target")
      self:SetAttribute("*type2", "target")
      self:SetAttribute("*type4", "target")
      self:SetAttribute("*type5", "target")
   else
      self:SetAttribute("*type1", nil)
      self:SetAttribute("*type2", nil)
      self:SetAttribute("*type4", nil)
      self:SetAttribute("*type5", nil)
   end

   local ok, advanced_from_stuck = self:RunAttribute("StepGroupGrid", button)
   if not ok then
      if mode ~= "HARD" then
         self:RunAttribute("SetSoftState", 0, true, true)
      end
      self:SetAttribute("unit", "player")
      self:SetAttribute("target_frame", nil)
      self:CallMethod("UpdateSoftTarget", nil)
      return
   end

   self:RunAttribute("ApplyTargetFrame", advanced_from_stuck)
]]
-- end: Install helpers

function Handlers.Install(nav)
   local softBindings = CreateFrame("Frame", nil, nav, "SecureHandlerBaseTemplate")
   SecureHandlerSetFrameRef(nav, "SoftBindings", softBindings)

   nav:SetAttribute("modstate", 0)
   nav:SetAttribute("modname", "")
   nav:SetAttribute("binding_prefix", "")
   nav:SetAttribute("target_mode", "HARD")
   nav:SetAttribute("soft_state", 0)
   nav:SetAttribute("soft_confirm_bind", "")
   nav:SetAttribute("soft_cancel_bind", "")

   nav:SetAttributeNoHandler("SyncSoftBindings", SYNC_SOFT_BINDINGS_SNIPPET)
   nav:SetAttributeNoHandler("SetSoftState", SET_SOFT_STATE_SNIPPET)
   nav:SetAttributeNoHandler("ResolveSoftAction", RESOLVE_SOFT_ACTION_SNIPPET)
   nav:SetAttribute("SetActionBindings", SET_ACTION_BINDINGS_SNIPPET)
   nav:SetAttribute("ClearActionBindings", CLEAR_ACTION_BINDINGS_SNIPPET)

   nav:SetAttribute("event-ready", 0)
   nav:SetAttribute("event-ncount", 0)
   RegisterAttributeDriver(nav, "event-ready", 1)
   nav:Execute([[ _ncount = 0; _button = nil; _stuck_frame = nil; _hard_frame = nil ]])
   nav:SetAttributeNoHandler("_onattributechanged", ON_ATTRIBUTE_CHANGED_SNIPPET)
   SecureHandlerUnwrapScript(nav, "OnClick")
   SecureHandlerWrapScript(nav, "OnClick", nav, ON_CLICK_PRE_SNIPPET, ON_CLICK_POST_SNIPPET)
   nav:SetAttributeNoHandler("ApplySoloFallback", APPLY_SOLO_FALLBACK_SNIPPET)
   nav:SetAttributeNoHandler("RebuildGroupGrid", REBUILD_GROUP_GRID_SNIPPET)
   nav:SetAttributeNoHandler("StepGroupGrid", STEP_GROUP_GRID_SNIPPET)
   nav:SetAttributeNoHandler("ApplyTargetFrame", APPLY_TARGET_FRAME_SNIPPET)
   nav:SetAttributeNoHandler("processGroups", PROCESS_GROUPS_SNIPPET)
end

-- begin: RegisterHotbarButton helpers
local SOFT_TARGET_NOTIFIER_SNIPPET = [[
   local slot, hasMouseover = ...
   local GroupNav = self:GetFrameRef("GroupNavigator")
   if not GroupNav then
      return
   end

   local hasSoft = (GroupNav:GetAttribute("soft_state") or 0) > 0
   local softMacro = GroupNav:GetAttribute("slot_soft_macro_" .. slot)

   if softMacro then
      local macroTarget = "target"
      if hasMouseover and PlayerCanAssist("mouseover") then
         macroTarget = "mouseover"
      elseif hasSoft then
         local resolved = GroupNav:RunAttribute("ResolveSoftAction", slot, true)
         if resolved then
            macroTarget = resolved
         end
      end
      self:SetAttribute("type", "macro")
      self:SetAttribute("macrotext", gsub(softMacro, "@CHBSOFT", "@" .. macroTarget))
   elseif hasSoft then
      local actionType, id = GetActionInfo(slot)
      local helpful = false
      if actionType == "spell" and id then
         helpful = IsSpellHelpful(id)
      elseif actionType == "item" and id then
         helpful = IsHelpfulItem(id)
      end

      local unit = GroupNav:RunAttribute("ResolveSoftAction", slot, helpful)
      if unit then
         self:SetAttribute("unit", unit)
      end
   end
]]
-- end: RegisterHotbarButton helpers

function Handlers.RegisterHotbarButton(nav, button)
   SecureHandlerSetFrameRef(button, "GroupNavigator", nav)
   button:SetAttribute("SoftTargetNotifier", SOFT_TARGET_NOTIFIER_SNIPPET)
end
