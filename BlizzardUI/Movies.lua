local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- Movie & Cinematic Skip Controls (outside external Gamepad UI)
-------------------------------------------------------------------------------

BlizzardUI:RegisterInit(function(ui)
   local function GetConfirmCancelKeys()
      local confirmKey = ui:GetSlotBind("FACED")
      local cancelKey = ui:GetSlotBind("FACER")
      return (confirmKey ~= "" and confirmKey or "PAD1"),
             (cancelKey ~= "" and cancelKey or "PAD2")
   end

   local function GetDialogButtons(dialog, confirmGlobal, resumeGlobal)
      if not dialog then return nil, nil end
      local buttons = dialog.Buttons
      local confirmBtn = dialog.ConfirmButton
         or (buttons and buttons.ConfirmButton)
         or confirmGlobal
      local resumeBtn = dialog.ResumeButton
         or (buttons and buttons.ResumeButton)
         or resumeGlobal
      return confirmBtn, resumeBtn
   end

   local function ApplyDialogLabels(confirmBtn, resumeBtn)
      if resumeBtn then
         resumeBtn:SetText(('%s %s'):format(addon:GetButtonIcon("FACER"), NO))
      end
      if confirmBtn then
         confirmBtn:SetText(('%s %s'):format(addon:GetButtonIcon("FACED"), YES))
      end
   end

   local function WireFrame(hostFrame, getDialog, confirmGlobal, resumeGlobal)
      if not hostFrame then return end
      local openedAt = 0

      local function UpdateLabels()
         if not ui:IsEnabled() then return end
         local dialog = getDialog(hostFrame)
         local confirmBtn, resumeBtn = GetDialogButtons(dialog, confirmGlobal, resumeGlobal)
         ApplyDialogLabels(confirmBtn, resumeBtn)
      end

      local dialog = getDialog(hostFrame)
      if dialog and dialog.HookScript then
         dialog:HookScript("OnShow", function()
            openedAt = GetTime()
            UpdateLabels()
         end)
      end

      local handler = function(frame, button)
         if not ui:IsEnabled() then
            return
         end
         local dlg = getDialog(frame)
         if not dlg then return end
         local confirmBtn, resumeBtn = GetDialogButtons(dlg, confirmGlobal, resumeGlobal)
         local confirmKey, cancelKey = GetConfirmCancelKeys()
         ApplyDialogLabels(confirmBtn, resumeBtn)

         if dlg:IsShown() then
            if (GetTime() - openedAt) < 0.15 then
               return
            end
            if button == cancelKey and resumeBtn then
               resumeBtn:Click()
            elseif button == confirmKey and confirmBtn then
               confirmBtn:Click()
            end
         else
            openedAt = GetTime()
            dlg:Show()
         end
      end

      hostFrame:HookScript("OnGamePadButtonDown", handler)
      hostFrame:HookScript("OnKeyDown", handler)
   end

   WireFrame(
      CinematicFrame,
      function(f) return f.closeDialog end,
      CinematicFrameCloseDialogConfirmButton,
      CinematicFrameCloseDialogResumeButton
   )
   WireFrame(
      MovieFrame,
      function(f) return f.CloseDialog end,
      MovieFrameCloseDialogConfirmButton,
      MovieFrameCloseDialogResumeButton
   )
end)
