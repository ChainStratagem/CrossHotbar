local ADDON, addon = ...
local CoreUI = addon.CoreUI

-------------------------------------------------------------------------------
-- 2D Gamepad Grid Navigator
-------------------------------------------------------------------------------

function CoreUI:AttachGamepadGrid(panelFrame, scrollFrame, scrollChild, opts)
   local onTabCycle, onCyclePage, onBack, onButtonDown, onButtonUp
   if type(opts) == "function" then
      onTabCycle = opts
   elseif type(opts) == "table" then
      onTabCycle = opts.onTabCycle
      onCyclePage = opts.onCyclePage
      onBack = opts.onBack
      onButtonDown = opts.onButtonDown
      onButtonUp = opts.onButtonUp
   end

   local grid = {}
   local navRow, navCol = 1, 1
   local highlightParent = scrollChild or panelFrame

   local heldDir = nil
   local repeatTimer = 0
   local INITIAL_DELAY = 0.35
   local REPEAT_RATE = 0.08

   local highlight = self:CreateChevronHighlight(highlightParent, "DIALOG")
   local nav = {}

   -- Follow mouse pointer
   local function BindMouseSync(w)
      if not w or w._chbMouseSynced then return end
      w._chbMouseSynced = true

      local function SyncToWidget()
         -- Re-locate widget in current grid in case rows changed dynamically
         for rowIdx, row in ipairs(grid) do
            for colIdx, cell in ipairs(row) do
               if cell == w then
                  navRow = rowIdx
                  navCol = colIdx
                  nav:UpdateHighlight()
                  return
               end
            end
         end
      end

      if w:HasScript("OnMouseDown") then
         w:HookScript("OnMouseDown", SyncToWidget)
      elseif w:HasScript("OnClick") then
         w:HookScript("OnClick", SyncToWidget)
      end

      if w:IsObjectType("EditBox") and w:HasScript("OnEditFocusGained") then
         w:HookScript("OnEditFocusGained", SyncToWidget)
      end
   end

   function nav:Clear()
      wipe(grid)
      navRow, navCol = 1, 1
      highlight:Hide()
   end

   function nav:AddRow(...)
      local row = {}
      for i = 1, select("#", ...) do
         local w = select(i, ...)
         if w then
            table.insert(row, w)
            BindMouseSync(w)
         end
      end
      if #row > 0 then
         table.insert(grid, row)
      end
   end

   function nav:SetRows(rowList)
      grid = rowList or {}
      for _, row in ipairs(grid) do
         for _, w in ipairs(row) do
            BindMouseSync(w)
         end
      end
      nav:UpdateHighlight()
   end

   function nav:UpdateHighlight()
      if #grid == 0 then
         highlight:Hide()
         GameTooltip:Hide()
         return
      end
      navRow = math.max(1, math.min(#grid, navRow))
      navCol = math.max(1, math.min(#grid[navRow], navCol))

      local target = grid[navRow][navCol]
      if target and target:IsVisible() then
         local targetParent = (scrollChild and target:GetParent() == scrollChild)
            and scrollChild or panelFrame
         if highlight:GetParent() ~= targetParent then
            highlight:SetParent(targetParent)
         end
         highlight:SetFrameStrata("DIALOG")
         highlight:SetFrameLevel(target:GetFrameLevel() + 10)
         highlight:ClearAllPoints()
         highlight:SetPoint("RIGHT", target, "LEFT", -2, 0)
         highlight:Show()
         CoreUI:ShowWidgetTooltip(target)

         if scrollFrame and scrollChild then
            if target:GetParent() ~= scrollChild then
               if navRow == 1 then
                  scrollFrame:SetVerticalScroll(0)
               end
            elseif navRow == 1 then
               scrollFrame:SetVerticalScroll(0)
            elseif navRow == #grid then
               scrollFrame:SetVerticalScroll(scrollFrame:GetVerticalScrollRange())
            else
               local topOffset = (scrollChild:GetTop() or 0) - (target:GetTop() or 0)
               local currentScroll = scrollFrame:GetVerticalScroll()
               local viewHeight = scrollFrame:GetHeight() - 80
               if topOffset < currentScroll + 60 then
                  scrollFrame:SetVerticalScroll(math.max(0, topOffset - 60))
               elseif topOffset > currentScroll + viewHeight then
                  scrollFrame:SetVerticalScroll(
                     math.min(scrollFrame:GetVerticalScrollRange(), topOffset - viewHeight)
                  )
               end
            end
         end
      else
         highlight:Hide()
      end
   end

   local function StepDirection(dirSlot)
      if #grid == 0 then return end
      local target = grid[navRow] and grid[navRow][navCol]
      if target and target:IsObjectType("Slider")
         and (dirSlot == "DPADL" or dirSlot == "DPADR")
      then
         if target:IsEnabled() then
            local minVal, maxVal = target:GetMinMaxValues()
            local step = target:GetValueStep()
            if not step or step <= 0 then step = 1 end
            local delta = (dirSlot == "DPADR") and step or -step
            local nextVal = math.max(minVal, math.min(maxVal, target:GetValue() + delta))
            target:SetValue(nextVal)
            if target._chbOnStep then
               target:_chbOnStep(nextVal)
            end
         end
         return
      end
      if dirSlot == "DPADD" then
         navRow = (navRow % #grid) + 1
         nav:UpdateHighlight()
      elseif dirSlot == "DPADU" then
         navRow = ((navRow - 2) % #grid) + 1
         nav:UpdateHighlight()
      elseif dirSlot == "DPADR" then
         navCol = (navCol % #grid[navRow]) + 1
         nav:UpdateHighlight()
      elseif dirSlot == "DPADL" then
         navCol = ((navCol - 2) % #grid[navRow]) + 1
         nav:UpdateHighlight()
      end
   end

   panelFrame:EnableGamePadButton(true)
   if not InCombatLockdown() then
      panelFrame:SetPropagateKeyboardInput(false)
   end

   panelFrame:SetScript("OnUpdate", function(selfFrame, elapsed)
      if not heldDir or not selfFrame:IsVisible() or CoreUI:IsModalOpen(panelFrame) then
         heldDir = nil
         return
      end
      repeatTimer = repeatTimer - elapsed
      if repeatTimer <= 0 then
         StepDirection(heldDir)
         repeatTimer = REPEAT_RATE
      end
   end)

   panelFrame:SetScript("OnGamePadButtonUp", function(_, button)
      if onButtonUp then
         onButtonUp(button)
      end
      if not heldDir then return end
      if (heldDir == "DPADD" and CoreUI:IsPadBind(button, "DPADD", "PADDDOWN"))
         or (heldDir == "DPADU" and CoreUI:IsPadBind(button, "DPADU", "PADDUP"))
         or (heldDir == "DPADR" and CoreUI:IsPadBind(button, "DPADR", "PADDRIGHT"))
         or (heldDir == "DPADL" and CoreUI:IsPadBind(button, "DPADL", "PADDLEFT"))
      then
         heldDir = nil
      end
   end)

   panelFrame:SetScript("OnGamePadButtonDown", function(selfFrame, button)
      if onButtonDown and onButtonDown(button) then
         heldDir = nil
         if not InCombatLockdown() then
            selfFrame:SetPropagateKeyboardInput(false)
         end
         return
      end

      if not CoreUI:IsPadBind(button, "FACER", "PAD2") and CoreUI:IsGameMenuBind(button) then
         heldDir = nil
         if not InCombatLockdown() then
            selfFrame:SetPropagateKeyboardInput(true)
         end
         return
      end

      if CoreUI:IsModalOpen(panelFrame) then
         if not InCombatLockdown() then
            selfFrame:SetPropagateKeyboardInput(false)
         end
         return
      end

      if CoreUI:IsPadBind(button, "FACER", "PAD2") then
         heldDir = nil
         local handled = onBack and onBack() or false
         if not InCombatLockdown() then
            selfFrame:SetPropagateKeyboardInput(not handled)
         end
         return
      else
         if not InCombatLockdown() then
            selfFrame:SetPropagateKeyboardInput(false)
         end
      end

      if onCyclePage then
         if CoreUI:IsPadBind(button, "TRIGR", "PADRTRIGGER") then
            heldDir = nil
            onCyclePage(1)
            return
         elseif CoreUI:IsPadBind(button, "TRIGL", "PADLTRIGGER") then
            heldDir = nil
            onCyclePage(-1)
            return
         end
      end

      if #grid == 0 then
         if onCyclePage then
            if CoreUI:IsPadBind(button, "DPADR", "PADDRIGHT") then
               heldDir = nil
               onCyclePage(1)
            elseif CoreUI:IsPadBind(button, "DPADL", "PADDLEFT") then
               heldDir = nil
               onCyclePage(-1)
            end
         end
         return
      end

      if CoreUI:IsPadBind(button, "DPADD", "PADDDOWN") then
         StepDirection("DPADD")
         heldDir = "DPADD"
         repeatTimer = INITIAL_DELAY
      elseif CoreUI:IsPadBind(button, "DPADU", "PADDUP") then
         StepDirection("DPADU")
         heldDir = "DPADU"
         repeatTimer = INITIAL_DELAY
      elseif CoreUI:IsPadBind(button, "DPADR", "PADDRIGHT") then
         StepDirection("DPADR")
         heldDir = "DPADR"
         repeatTimer = INITIAL_DELAY
      elseif CoreUI:IsPadBind(button, "DPADL", "PADDLEFT") then
         StepDirection("DPADL")
         heldDir = "DPADL"
         repeatTimer = INITIAL_DELAY
      elseif onTabCycle and (
         CoreUI:IsPadBind(button, "SPADR", "PADRSHOULDER")
         or CoreUI:IsPadBind(button, "SPADL", "PADLSHOULDER")
      ) then
         heldDir = nil
         local step = CoreUI:IsPadBind(button, "SPADR", "PADRSHOULDER") and 1 or -1
         onTabCycle(step)
         nav:UpdateHighlight()
      elseif CoreUI:IsPadBind(button, "FACED", "PAD1") then
         heldDir = nil
         local target = grid[navRow][navCol]
         if target and target:IsEnabled() then
            if target.OpenMenu then
               target:OpenMenu()
            elseif target.Click then
               target:Click()
            elseif target.SetFocus then
               target:SetFocus()
            end
         end
      end
   end)

   panelFrame:HookScript("OnHide", function()
      heldDir = nil
      highlight:Hide()
      GameTooltip:Hide()
      CoreUI:CloseActiveMenus()
   end)

   return nav
end
