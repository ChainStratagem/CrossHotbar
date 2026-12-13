local ADDON, addon = ...
local locale = addon.Locale
local CoreUI = addon.CoreUI

-------------------------------------------------------------------------------
-- Color Picker Dialog
-------------------------------------------------------------------------------

local colorPickerPopup = nil

local PRESET_COLORS = {
   { 1.0, 1.0, 1.0 },   -- White
   { 0.2, 1.0, 0.6 },   -- Mint Green
   { 1.0, 0.82, 0.0 },  -- Gold
   { 0.0, 0.9, 1.0 },   -- Cyan
   { 0.25, 0.55, 1.0 }, -- Sky Blue
   { 1.0, 0.45, 0.1 },  -- Orange
   { 1.0, 0.15, 0.15 }, -- Red
   { 0.8, 0.3, 1.0 },   -- Violet
}

function CoreUI:OpenColorPicker(initR, initG, initB, onChanged)
   self:CloseActiveMenus()

   if not colorPickerPopup then
      local cp = CreateFrame("Frame", ADDON .. "ColorPickerFrame", UIParent, "CrossHotbarTitledDialogTemplate")
      cp:SetSize(280, 250)
      cp:SetPoint("CENTER")
      cp:SetFrameStrata("FULLSCREEN_DIALOG")
      cp.TitleText:SetText(locale.CONFIG_COLOR_PICKER_TITLE)
      cp.CloseButton:SetScript("OnClick", function()
         cp.cancelBtn:Click()
      end)
      CoreUI:RegisterModal(cp, true)

      -- Live New vs Original swatch preview
      local newSwatch = cp:CreateTexture(nil, "ARTWORK")
      newSwatch:SetSize(36, 22)
      newSwatch:SetPoint("TOPLEFT", 16, -48)
      cp.newSwatch = newSwatch

      local oldSwatch = cp:CreateTexture(nil, "ARTWORK")
      oldSwatch:SetSize(36, 22)
      oldSwatch:SetPoint("LEFT", newSwatch, "RIGHT", 2, 0)
      cp.oldSwatch = oldSwatch

      local previewLbl = cp:CreateFontString(
         nil, "OVERLAY", "GameFontHighlightSmall"
      )
      previewLbl:SetPoint("LEFT", oldSwatch, "RIGHT", 8, 0)
      previewLbl:SetText(locale.CONFIG_COLOR_PICKER_PREVIEW)

      -- Row 1: 8 Preset Color Buttons
      cp.presetBtns = {}
      cp.presetIdx = 1
      for i, rgb in ipairs(PRESET_COLORS) do
         local btn = CreateFrame("Button", nil, cp, "BackdropTemplate")
         btn:SetSize(26, 20)
         if i == 1 then
            btn:SetPoint("TOPLEFT", newSwatch, "BOTTOMLEFT", 0, -10)
         else
            btn:SetPoint("LEFT", cp.presetBtns[i - 1], "RIGHT", 5, 0)
         end
         btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
         })
         btn:SetBackdropColor(rgb[1], rgb[2], rgb[3], 1)
         btn:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
         btn:SetScript("OnClick", function()
            cp.presetIdx = i
            cp:SetRGB(rgb[1], rgb[2], rgb[3])
         end)
         cp.presetBtns[i] = btn
      end

      -- Rows 2-4: R, G, B Sliders
      cp.sliders = {}
      local channels = {
         { name = locale.CONFIG_COLOR_RED,   color = { 1, 0.3, 0.3 } },
         { name = locale.CONFIG_COLOR_GREEN, color = { 0.3, 1, 0.3 } },
         { name = locale.CONFIG_COLOR_BLUE,  color = { 0.4, 0.6, 1 } },
      }

      for idx, ch in ipairs(channels) do
         local rowY = -114 - (idx - 1) * 28
         local lbl = cp:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
         lbl:SetPoint("TOPLEFT", 16, rowY)
         lbl:SetWidth(42)
         lbl:SetJustifyH("LEFT")
         lbl:SetTextColor(unpack(ch.color))
         lbl:SetText(ch.name)

         local slider = CreateFrame(
            "Slider", nil, cp, "OptionsSliderTemplate"
         )
         slider:SetPoint("LEFT", lbl, "RIGHT", 6, 0)
         slider:SetWidth(155)
         slider:SetMinMaxValues(0, 100)
         slider:SetValueStep(1)
         slider:SetObeyStepOnDrag(true)
         if slider.Low then slider.Low:SetText("") end
         if slider.High then slider.High:SetText("") end
         if slider.Text then slider.Text:SetText("") end

         local valText = cp:CreateFontString(
            nil, "OVERLAY", "GameFontHighlightSmall"
         )
         valText:SetPoint("LEFT", slider, "RIGHT", 8, 0)
         valText:SetWidth(36)
         valText:SetJustifyH("RIGHT")
         slider.valText = valText

         slider:SetScript("OnValueChanged", function(s, val)
            val = math.floor(val + 0.5)
            s.valText:SetText(val .. "%")
            if not cp.updating then
               cp:ApplyFromSliders()
            end
         end)

         cp.sliders[idx] = slider
      end

      -- Row 5: Okay / Cancel Buttons
      local okBtn = CreateFrame("Button", nil, cp, "UIPanelButtonTemplate")
      okBtn:SetSize(90, 24)
      okBtn:SetPoint("BOTTOMLEFT", 32, 12)
      okBtn:SetText(locale.COMMON_OKAY)
      okBtn:SetScript("OnClick", function()
         cp:Hide()
      end)
      cp.okBtn = okBtn

      local cancelBtn = CreateFrame("Button", nil, cp, "UIPanelButtonTemplate")
      cancelBtn:SetSize(90, 24)
      cancelBtn:SetPoint("BOTTOMRIGHT", -32, 12)
      cancelBtn:SetText(locale.COMMON_CANCEL)
      cancelBtn:SetScript("OnClick", function()
         if cp.callback and cp.origRGB then
            cp.callback(cp.origRGB)
         end
         cp:Hide()
      end)
      cp.cancelBtn = cancelBtn

      -- Focus cursor bar for active row (1=Presets, 2=R, 3=G, 4=B, 5=Buttons)
      local cpHighlight = self:CreateChevronHighlight(cp)
      cp.highlight = cpHighlight
      cp.focusRow = 1
      cp.focusBtnCol = 1
      cp.heldDir = nil
      cp.repeatTimer = 0

      function cp:UpdateRowFocus()
         for i, b in ipairs(self.presetBtns) do
            if self.focusRow == 1 and i == self.presetIdx then
               b:SetBackdropBorderColor(0.85, 0.85, 0.85, 1)
            else
               b:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
            end
         end

         local anchorWidget
         if self.focusRow == 1 then
            anchorWidget = self.presetBtns[self.presetIdx] or self.presetBtns[1]
         elseif self.focusRow >= 2 and self.focusRow <= 4 then
            anchorWidget = self.sliders[self.focusRow - 1]
         else
            anchorWidget = (self.focusBtnCol == 1)
               and self.okBtn or self.cancelBtn
         end

         cpHighlight:SetFrameStrata("FULLSCREEN_DIALOG")
         cpHighlight:SetFrameLevel(anchorWidget:GetFrameLevel() + 10)
         cpHighlight:ClearAllPoints()
         cpHighlight:SetPoint("RIGHT", anchorWidget, "LEFT", -2, 0)
         cpHighlight:Show()
      end

      function cp:SetRGB(r, g, b)
         self.updating = true
         self.curRGB = { r, g, b }
         self.newSwatch:SetColorTexture(r, g, b, 1)
         self.sliders[1]:SetValue(math.floor(r * 100 + 0.5))
         self.sliders[2]:SetValue(math.floor(g * 100 + 0.5))
         self.sliders[3]:SetValue(math.floor(b * 100 + 0.5))
         self.updating = false
         if self.callback then
            self.callback({ r, g, b })
         end
      end

      function cp:ApplyFromSliders()
         local r = self.sliders[1]:GetValue() / 100
         local g = self.sliders[2]:GetValue() / 100
         local b = self.sliders[3]:GetValue() / 100
         self.curRGB = { r, g, b }
         self.newSwatch:SetColorTexture(r, g, b, 1)
         if self.callback then
            self.callback({ r, g, b })
         end
      end

      function cp:StepNav(dirSlot)
         if dirSlot == "DPADU" then
            self.focusRow = ((self.focusRow - 2) % 5) + 1
            self:UpdateRowFocus()
         elseif dirSlot == "DPADD" then
            self.focusRow = (self.focusRow % 5) + 1
            self:UpdateRowFocus()
         elseif dirSlot == "DPADL" or dirSlot == "DPADR" then
            local delta = (dirSlot == "DPADR") and 1 or -1
            if self.focusRow == 1 then
               self.presetIdx = ((self.presetIdx - 1 + delta) % #self.presetBtns) + 1
               local rgb = PRESET_COLORS[self.presetIdx]
               self:SetRGB(rgb[1], rgb[2], rgb[3])
               self:UpdateRowFocus()
            elseif self.focusRow >= 2 and self.focusRow <= 4 then
               local sl = self.sliders[self.focusRow - 1]
               sl:SetValue(math.max(0, math.min(100, sl:GetValue() + delta * 5)))
            else
               self.focusBtnCol = (self.focusBtnCol == 1) and 2 or 1
               self:UpdateRowFocus()
            end
         end
      end

      cp:EnableGamePadButton(true)
      cp:EnableGamePadStick(true)
      if not InCombatLockdown() then
         cp:SetPropagateKeyboardInput(false)
      end
      cp:SetScript("OnUpdate", function(selfCp, elapsed)
         if not selfCp.heldDir or not selfCp:IsVisible() then
            selfCp.heldDir = nil
            return
         end
         selfCp.repeatTimer = selfCp.repeatTimer - elapsed
         if selfCp.repeatTimer <= 0 then
            selfCp:StepNav(selfCp.heldDir)
            selfCp.repeatTimer = 0.08
         end
      end)

      cp:SetScript("OnGamePadStick", function(selfCp, stick, x, y, len)
         if stick == "Left" and len and len > 0.2 then
            if selfCp.focusRow >= 2 and selfCp.focusRow <= 4 then
               local sl = selfCp.sliders[selfCp.focusRow - 1]
               sl:SetValue(math.max(0, math.min(100, sl:GetValue() + x * 2.5)))
            end
         end
      end)

      cp:SetScript("OnGamePadButtonUp", function(selfCp, button)
         if not selfCp.heldDir then return end
         if (selfCp.heldDir == "DPADD" and CoreUI:IsPadBind(button, "DPADD", "PADDDOWN"))
            or (selfCp.heldDir == "DPADU" and CoreUI:IsPadBind(button, "DPADU", "PADDUP"))
            or (selfCp.heldDir == "DPADR" and CoreUI:IsPadBind(button, "DPADR", "PADDRIGHT"))
            or (selfCp.heldDir == "DPADL" and CoreUI:IsPadBind(button, "DPADL", "PADDLEFT"))
         then
            selfCp.heldDir = nil
         end
      end)

      cp:SetScript("OnGamePadButtonDown", function(selfCp, button)
         if not CoreUI:IsPadBind(button, "FACER", "PAD2") and CoreUI:IsGameMenuBind(button) then
            selfCp.heldDir = nil
            if not InCombatLockdown() then
               selfCp:SetPropagateKeyboardInput(true)
            end
            return
         end
         if not InCombatLockdown() then
            selfCp:SetPropagateKeyboardInput(false)
         end
         if CoreUI:IsPadBind(button, "DPADD", "PADDDOWN") then
            selfCp:StepNav("DPADD")
            selfCp.heldDir = "DPADD"
            selfCp.repeatTimer = 0.35
         elseif CoreUI:IsPadBind(button, "DPADU", "PADDUP") then
            selfCp:StepNav("DPADU")
            selfCp.heldDir = "DPADU"
            selfCp.repeatTimer = 0.35
         elseif CoreUI:IsPadBind(button, "DPADR", "PADDRIGHT") then
            selfCp:StepNav("DPADR")
            selfCp.heldDir = "DPADR"
            selfCp.repeatTimer = 0.35
         elseif CoreUI:IsPadBind(button, "DPADL", "PADDLEFT") then
            selfCp:StepNav("DPADL")
            selfCp.heldDir = "DPADL"
            selfCp.repeatTimer = 0.35
         elseif CoreUI:IsPadBind(button, "FACED", "PAD1") then
            selfCp.heldDir = nil
            if selfCp.focusRow == 5 then
               local btn = (selfCp.focusBtnCol == 1)
                  and selfCp.okBtn or selfCp.cancelBtn
               btn:Click()
            else
               selfCp.okBtn:Click()
            end
         elseif CoreUI:IsPadBind(button, "FACER", "PAD2") then
            selfCp.heldDir = nil
            selfCp.cancelBtn:Click()
         end
      end)

      cp:SetScript("OnHide", function(selfCp)
         selfCp.heldDir = nil
      end)

      colorPickerPopup = cp
   end

   colorPickerPopup.origRGB = { initR, initG, initB }
   colorPickerPopup.callback = onChanged
   colorPickerPopup.oldSwatch:SetColorTexture(initR, initG, initB, 1)
   colorPickerPopup.focusRow = 1
   colorPickerPopup.focusBtnCol = 1
   colorPickerPopup:SetRGB(initR, initG, initB)
   colorPickerPopup:UpdateRowFocus()
   colorPickerPopup:Show()
end

-------------------------------------------------------------------------------
-- Confirm Dialog
-------------------------------------------------------------------------------

local confirmPopup = nil

function CoreUI:ConfirmDialog(message, onConfirm)
   self:CloseActiveMenus()

   if not confirmPopup then
      local dlg = CreateFrame("Frame", ADDON .. "ConfirmDialogFrame", UIParent, "CrossHotbarDialogTemplate")
      dlg:SetSize(300, 120)
      dlg:SetPoint("CENTER")
      dlg:SetFrameStrata("FULLSCREEN_DIALOG")
      CoreUI:RegisterModal(dlg, true)

      local msgText = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      msgText:SetPoint("TOPLEFT", 18, -18)
      msgText:SetPoint("TOPRIGHT", -18, -18)
      msgText:SetJustifyH("CENTER")
      dlg.msgText = msgText

      local yesBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
      yesBtn:SetSize(96, 24)
      yesBtn:SetPoint("BOTTOMLEFT", 34, 16)
      yesBtn:SetText(locale.COMMON_DELETE)
      yesBtn:SetScript("OnClick", function()
         local cb = dlg.onConfirm
         dlg:Hide()
         if cb then cb() end
      end)
      dlg.yesBtn = yesBtn

      local noBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
      noBtn:SetSize(96, 24)
      noBtn:SetPoint("BOTTOMRIGHT", -34, 16)
      noBtn:SetText(locale.COMMON_CANCEL)
      noBtn:SetScript("OnClick", function()
         dlg:Hide()
      end)
      dlg.noBtn = noBtn

      local chevron = self:CreateChevronHighlight(dlg)
      dlg.col = 2 -- Default focus on Cancel for safety

      function dlg:UpdateFocus()
         local target = (self.col == 1) and self.yesBtn or self.noBtn
         chevron:SetFrameStrata("FULLSCREEN_DIALOG")
         chevron:SetFrameLevel(target:GetFrameLevel() + 10)
         chevron:ClearAllPoints()
         chevron:SetPoint("RIGHT", target, "LEFT", -2, 0)
         chevron:Show()
      end

      yesBtn:HookScript("OnMouseDown", function()
         dlg.col = 1
         dlg:UpdateFocus()
      end)
      noBtn:HookScript("OnMouseDown", function()
         dlg.col = 2
         dlg:UpdateFocus()
      end)

      dlg:EnableGamePadButton(true)
      if not InCombatLockdown() then
         dlg:SetPropagateKeyboardInput(false)
      end

      dlg:SetScript("OnGamePadButtonDown", function(selfDlg, button)
         if not CoreUI:IsPadBind(button, "FACER", "PAD2") and CoreUI:IsGameMenuBind(button) then
            if not InCombatLockdown() then
               selfDlg:SetPropagateKeyboardInput(true)
            end
            return
         end
         if not InCombatLockdown() then
            selfDlg:SetPropagateKeyboardInput(false)
         end
         if CoreUI:IsPadBind(button, "DPADL", "PADDLEFT")
            or CoreUI:IsPadBind(button, "DPADR", "PADDRIGHT")
         then
            selfDlg.col = (selfDlg.col == 1) and 2 or 1
            selfDlg:UpdateFocus()
         elseif CoreUI:IsPadBind(button, "FACED", "PAD1") then
            local btn = (selfDlg.col == 1) and selfDlg.yesBtn or selfDlg.noBtn
            btn:Click()
         elseif CoreUI:IsPadBind(button, "FACER", "PAD2") then
            selfDlg:Hide()
         end
      end)

      confirmPopup = dlg
   end

   confirmPopup.msgText:SetText(message)
   confirmPopup.onConfirm = onConfirm
   confirmPopup.col = 2
   confirmPopup:UpdateFocus()
   confirmPopup:Show()
end

-------------------------------------------------------------------------------
-- Reload Notice Dialog
-------------------------------------------------------------------------------

local reloadPopup = nil

function CoreUI:ShowReloadNotice()
   if InCombatLockdown() then return end

   if not reloadPopup then
      local dlg = CreateFrame("Frame", ADDON .. "ReloadNoticeFrame", UIParent, "CrossHotbarDialogTemplate")
      dlg:SetSize(360, 128)
      dlg:SetPoint("CENTER")
      dlg:SetFrameStrata("FULLSCREEN_DIALOG")
      tinsert(UISpecialFrames, dlg:GetName())
      CoreUI:RegisterModal(dlg, false)

      local msgText = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      msgText:SetPoint("TOPLEFT", 20, -20)
      msgText:SetPoint("TOPRIGHT", -20, -20)
      msgText:SetJustifyH("CENTER")
      dlg.msgText = msgText

      local okBtn = CreateFrame("Button", ADDON .. "ReloadNoticeOkayButton", dlg, "UIPanelButtonTemplate")
      okBtn:SetSize(100, 24)
      okBtn:SetPoint("BOTTOM", 0, 16)
      okBtn:SetText(locale.COMMON_OKAY)
      okBtn:SetScript("OnClick", function()
         dlg:Hide()
      end)
      dlg.okBtn = okBtn

      dlg:EnableGamePadButton(true)
      if not InCombatLockdown() then
         dlg:SetPropagateKeyboardInput(false)
      end
      dlg:SetScript("OnGamePadButtonDown", function(selfDlg, button)
         if not CoreUI:IsPadBind(button, "FACER", "PAD2") and CoreUI:IsGameMenuBind(button) then
            if not InCombatLockdown() then
               selfDlg:SetPropagateKeyboardInput(true)
            end
            return
         end
         if not InCombatLockdown() then
            selfDlg:SetPropagateKeyboardInput(false)
         end
         if CoreUI:IsPadBind(button, "FACED", "PAD1")
            or CoreUI:IsPadBind(button, "FACER", "PAD2")
         then
            selfDlg.okBtn:Click()
         end
      end)

      dlg:RegisterEvent("PLAYER_REGEN_ENABLED")
      dlg:HookScript("OnEvent", function(selfDlg, event)
         if event == "PLAYER_REGEN_ENABLED" and selfDlg.pendingClearBindings and not selfDlg:IsShown() then
            selfDlg.pendingClearBindings = nil
            ClearOverrideBindings(selfDlg)
         end
      end)

      dlg:SetScript("OnShow", function(selfDlg)
         selfDlg.pendingClearBindings = nil
         if addon.GamePad and addon.GamePad.UpdateMouseLookForMenus then
            addon.GamePad:UpdateMouseLookForMenus()
         end
         if not InCombatLockdown() then
            selfDlg:SetPropagateKeyboardInput(false)
            local padActions = addon.Config and addon.Config.PadActions
            local faced = padActions and padActions.FACED and padActions.FACED.BIND
            local facer = padActions and padActions.FACER and padActions.FACER.BIND
            if not faced or faced == "" or faced == "NONE" then faced = "PAD1" end
            if not facer or facer == "" or facer == "NONE" then facer = "PAD2" end
            SetOverrideBindingClick(selfDlg, true, faced, selfDlg.okBtn:GetName())
            SetOverrideBindingClick(selfDlg, true, facer, selfDlg.okBtn:GetName())
         end
      end)

      dlg:SetScript("OnHide", function(selfDlg)
         if InCombatLockdown() then
            selfDlg.pendingClearBindings = true
         else
            selfDlg.pendingClearBindings = nil
            ClearOverrideBindings(selfDlg)
         end
         if addon.GamePad and addon.GamePad.UpdateMouseLookForMenus then
            addon.GamePad:UpdateMouseLookForMenus()
         end
      end)

      reloadPopup = dlg
   end

   reloadPopup.msgText:SetText(locale.CONFIG_RELOAD_REQUIRED)
   reloadPopup:SetHeight(math.max(120, reloadPopup.msgText:GetStringHeight() + 72))
   reloadPopup:Show()
end
