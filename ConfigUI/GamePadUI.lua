local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local GamePadUI = {}

function GamePadUI:CreateFrame()
   self.GamePadFrame = CreateFrame("Frame", ADDON .. "GamePadSettings")
   self.GamePadFrame.name = locale.GAMEPAD_PAGE_TITLE
   self.GamePadFrame:Hide()

   self.GamePadFrame:SetScript("OnShow", function(GamePadFrame)
      local scrollFrame = CreateFrame(
         "ScrollFrame", nil, GamePadFrame, "UIPanelScrollFrameTemplate"
      )
      scrollFrame:SetPoint("TOPLEFT", 3, -4)
      scrollFrame:SetPoint("BOTTOMRIGHT", -27, 4)

      local scrollChild = CreateFrame("Frame", nil, scrollFrame)
      scrollFrame:SetScrollChild(scrollChild)
      scrollChild:SetWidth(GamePadFrame:GetWidth() - cfgUI.Inset)
      scrollChild:SetHeight(1)

      local title = cfgUI:CreatePageHeader(scrollChild, locale.GAMEPAD_SETTINGS_TITLE)

      local statusBtn = CreateFrame(
         "Button", nil, scrollChild, "UIPanelButtonTemplate"
      )
      statusBtn:SetText(locale.GAMEPAD_STATUS_BUTTON)
      statusBtn:SetSize(
         math.max(126, math.ceil(statusBtn:GetTextWidth()) + 24),
         cfgUI.ButtonHeight
      )
      statusBtn:SetPoint(
         "TOPRIGHT", scrollChild, "TOPRIGHT", -cfgUI.Inset, -14
      )
      cfgUI:AddToolTip(statusBtn, locale.GAMEPAD_STATUS_TOOLTIP, true)
      statusBtn:SetScript("OnClick", function()
         if addon.GamePadStatusUI then
            addon.GamePadStatusUI:Show()
         end
      end)

      local nav = cfgUI:AttachGamepadGrid(
         GamePadFrame, scrollFrame, scrollChild
      )
      nav:AddRow(statusBtn)
      self:CreateGamePadSettings(scrollChild, title, nav)

      GamePadFrame:SetScript("OnShow", function()
         cfgUI:Refresh()
         nav:UpdateHighlight()
      end)
      cfgUI:Refresh()
      nav:UpdateHighlight()
   end)

   cfgUI:RegisterPage(self.GamePadFrame, self.GamePadFrame.name)
end

function GamePadUI:CreateGamePadSettings(configFrame, anchorFrame, nav)
   local FullWidth     = configFrame:GetWidth() - 2 * cfgUI.Inset
   local BtnGap        = 12
   local OptionWidth   = (FullWidth - 3 * BtnGap) / 4
   local DropDownWidth = FullWidth / 3
   local EditBoxWidth  = DropDownWidth - cfgUI.DropDownSpacing
   local InputLeftPad  = 5

   local bindings = {
      "NONE", "PAD1", "PAD2", "PAD3", "PAD4", "PAD5", "PAD6",
      "PADDRIGHT", "PADDUP", "PADDDOWN", "PADDLEFT",
      "PADLSTICK", "PADRSTICK",
      "PADLSHOULDER", "PADRSHOULDER",
      "PADLTRIGGER", "PADRTRIGGER",
      "PADFORWARD", "PADBACK",
      "PADPADDLE1", "PADPADDLE2", "PADPADDLE3", "PADPADDLE4"
   }

   -- Controls section
   local controlHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.GAMEPAD_SECTION_CONTROLS, FullWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local gpEnableSub, gamepadenablebutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_ENABLE_LABEL, OptionWidth, locale.GAMEPAD_ENABLE_TOOLTIP,
      "TOPLEFT", controlHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing,
      function()
         config.GamePad.GPEnable = (config.GamePad.GPEnable == 1) and 0 or 1
         cfgUI:Refresh(true)
      end
   )

   local cvarEnableSub, cvarenablebutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_CVAR_SETUP_LABEL, OptionWidth, locale.GAMEPAD_CVAR_SETUP_TOOLTIP,
      "TOPLEFT", gpEnableSub, "TOPRIGHT", BtnGap, 0,
      function()
         config.GamePad.CVSetup = not config.GamePad.CVSetup
         cfgUI:Refresh(true)
      end
   )

   local gpLookSub, gamepadlookbutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_LOOK_LABEL, OptionWidth, locale.GAMEPAD_LOOK_TOOLTIP,
      "TOPLEFT", cvarEnableSub, "TOPRIGHT", BtnGap, 0,
      function()
         config.GamePad.GamePadLook = not config.GamePad.GamePadLook
         cfgUI:Refresh(true)
      end
   )

   local _, mouselookbutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_MOUSE_LOOK_LABEL, OptionWidth, locale.GAMEPAD_MOUSE_LOOK_TOOLTIP,
      "TOPLEFT", gpLookSub, "TOPRIGHT", BtnGap, 0,
      function()
         config.GamePad.MouseLook = not config.GamePad.MouseLook
         cfgUI:Refresh(true)
      end
   )

   -- CVars section
   local cvarHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.GAMEPAD_SECTION_CVARS, FullWidth,
      "TOPLEFT", gamepadenablebutton, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local deviceSub, DeviceDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_DEVICE_LABEL, DropDownWidth,
      locale.GAMEPAD_OPT_DEFAULT, locale.GAMEPAD_DEVICE_TOOLTIP,
      function(owner, rootDescription)
         rootDescription:CreateTitle(locale.GAMEPAD_DEVICE_TITLE)
         rootDescription:CreateRadio(
            locale.GAMEPAD_OPT_DEFAULT,
            function(id) return config.GamePad.GPDeviceID == id end,
            function(id)
               config.GamePad.GPDeviceID = id
               cfgUI:Refresh(true)
            end,
            "DEFAULT"
         )
         for _, device in ipairs(C_GamePad.GetAllDeviceIDs()) do
            local state = C_GamePad.GetDeviceRawState(device)
            local name = state and state.name or ""
            if device == C_GamePad.GetCombinedDeviceID() then
               name = locale.GAMEPAD_DEVICE_COMBINED
            end
            rootDescription:CreateRadio(
               name,
               function(id) return config.GamePad.GPDeviceID == id end,
               function(id)
                  config.GamePad.GPDeviceID = id
                  cfgUI:Refresh(true)
               end,
               device
            )
         end
      end,
      "TOPLEFT", cvarHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local function ClickBindingGenerator(cfgKey, otherKey)
      return function(owner, rootDescription)
         rootDescription:CreateTitle(locale.GAMEPAD_BINDINGS_TITLE)
         for _, binding in ipairs(bindings) do
            rootDescription:CreateRadio(
               binding,
               function(b) return config.GamePad[cfgKey] == b end,
               function(b)
                  config.GamePad[cfgKey] = b
                  if config.GamePad[otherKey] == b then
                     config.GamePad[otherKey] = "NONE"
                  end
                  cfgUI:Refresh(true)
               end,
               binding
            )
         end
      end
   end

   local lclickSub, LClickDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_LEFT_CLICK_LABEL, DropDownWidth,
      locale.COMMON_NONE, locale.GAMEPAD_LEFT_CLICK_TOOLTIP,
      ClickBindingGenerator("GPLeftClick", "GPRightClick"),
      "TOPLEFT", deviceSub, "TOPRIGHT", 0, 0
   )

   local _, RClickDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_RIGHT_CLICK_LABEL, DropDownWidth,
      locale.COMMON_NONE, locale.GAMEPAD_RIGHT_CLICK_TOOLTIP,
      ClickBindingGenerator("GPRightClick", "GPLeftClick"),
      "TOPLEFT", lclickSub, "TOPRIGHT", 0, 0
   )

   -- Optional numeric editbox helper (blank / "DEFAULT" leaves WoW's CVar untouched)
   local function CreateOptionalNumericBox(
      label, tooltip, cfgKey, minVal, maxVal,
      point, relTo, relPoint, xOff, yOff
   )
      local function SyncBoxText(eb)
         local cur = config.GamePad[cfgKey]
         if cur == nil or cur == "DEFAULT" then
            eb:SetText("")
         else
            eb:SetText(tostring(cur))
         end
         if eb.placeholder then
            eb.placeholder:SetShown(eb:GetText() == "" and not eb:HasFocus())
         end
      end

      local sub, eb = cfgUI:CreateLabeledEditBox(
         configFrame, label, DropDownWidth, EditBoxWidth - InputLeftPad,
         tooltip, false,
         point, relTo, relPoint, xOff, yOff,
         function(self)
            local text = strtrim(self:GetText() or "")
            if text == "" or text:lower() == "default" then
               config.GamePad[cfgKey] = "DEFAULT"
               SyncBoxText(self)
               cfgUI:Refresh(true)
               return
            end
            local val = tonumber(text)
            if val ~= nil
               and (not minVal or val >= minVal)
               and (not maxVal or val <= maxVal)
            then
               config.GamePad[cfgKey] = val
               SyncBoxText(self)
               cfgUI:Refresh(true)
            else
               SyncBoxText(self)
            end
         end
      )
      sub:SetJustifyH("CENTER")
      eb:ClearAllPoints()
      eb:SetPoint(
         "TOPLEFT", sub, "BOTTOMLEFT",
         cfgUI.DropDownSpacing / 2 + InputLeftPad, 0
      )
      eb:SetJustifyH("CENTER")
      local ph = eb:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
      ph:SetPoint("CENTER", eb, "CENTER", 0, 0)
      ph:SetText(locale.GAMEPAD_OPT_DEFAULT)
      eb.placeholder = ph
      eb:SetScript("OnEditFocusGained", function(self)
         if self.placeholder then self.placeholder:Hide() end
      end)
      eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
      eb:SetScript("OnEscapePressed", function(self)
         SyncBoxText(self)
         self:ClearFocus()
      end)
      eb.SyncValue = SyncBoxText
      return sub, eb
   end

   -- Camera / Mouse numeric inputs
   local yawSub, yaweditbox = CreateOptionalNumericBox(
      locale.GAMEPAD_YAW_SPEED_LABEL, locale.GAMEPAD_YAW_SPEED_TOOLTIP,
      "GPYawSpeed", 0, nil,
      "TOPLEFT", DeviceDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local pitchSub, pitcheditbox = CreateOptionalNumericBox(
      locale.GAMEPAD_PITCH_SPEED_LABEL, locale.GAMEPAD_PITCH_SPEED_TOOLTIP,
      "GPPitchSpeed", nil, nil,
      "TOPLEFT", yawSub, "TOPRIGHT", 0, 0
   )

   local _, overlapmouseeditbox = CreateOptionalNumericBox(
      locale.GAMEPAD_OVERLAP_MOUSE_LABEL, locale.GAMEPAD_OVERLAP_MOUSE_TOOLTIP,
      "GPOverlapMouse", 0, nil,
      "TOPLEFT", pitchSub, "TOPRIGHT", 0, 0
   )

   -- Optional CVars section ("DEFAULT" leaves WoW's CVar untouched)
   local optHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.GAMEPAD_SECTION_OPTIONAL_CVARS, FullWidth,
      "TOPLEFT", yawSub, "BOTTOMLEFT",
      0, -(cfgUI.EditBoxHeight + cfgUI.ConfigSpacing)
   )

   local function OptionalEnumGenerator(titleText, cfgKey, options)
      return function(owner, rootDescription)
         rootDescription:CreateTitle(titleText)
         for _, opt in ipairs(options) do
            rootDescription:CreateRadio(
               opt.label,
               function(v) return config.GamePad[cfgKey] == v end,
               function(v)
                  config.GamePad[cfgKey] = v
                  cfgUI:Refresh(true)
               end,
               opt.value
            )
         end
      end
   end

   local invertOptions = {
      { label = locale.GAMEPAD_OPT_DEFAULT, value = "DEFAULT" },
      { label = locale.GAMEPAD_OPT_OFF,     value = 0 },
      { label = locale.GAMEPAD_OPT_ON,      value = 1 },
   }

   local turnOptions = {
      { label = locale.GAMEPAD_OPT_DEFAULT, value = "DEFAULT" },
      { label = locale.GAMEPAD_TURN_NEVER,  value = 0 },
      { label = locale.GAMEPAD_TURN_COMBAT, value = 1 },
      { label = locale.GAMEPAD_TURN_ALWAYS, value = 2 },
   }

   local touchOptions = {
      { label = locale.GAMEPAD_OPT_DEFAULT,       value = "DEFAULT" },
      { label = locale.GAMEPAD_OPT_OFF,           value = 0 },
      { label = locale.GAMEPAD_TOUCH_ALWAYS,      value = 1 },
      { label = locale.GAMEPAD_TOUCH_CURSOR_ONLY, value = 2 },
   }

   local invertPitchSub, InvertPitchDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_INVERT_PITCH_LABEL, DropDownWidth,
      locale.GAMEPAD_OPT_DEFAULT, locale.GAMEPAD_INVERT_PITCH_TOOLTIP,
      OptionalEnumGenerator(locale.GAMEPAD_INVERT_PITCH_LABEL, "GPInvertPitch", invertOptions),
      "TOPLEFT", optHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local invertYawSub, InvertYawDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_INVERT_YAW_LABEL, DropDownWidth,
      locale.GAMEPAD_OPT_DEFAULT, locale.GAMEPAD_INVERT_YAW_TOOLTIP,
      OptionalEnumGenerator(locale.GAMEPAD_INVERT_YAW_LABEL, "GPInvertYaw", invertOptions),
      "TOPLEFT", invertPitchSub, "TOPRIGHT", 0, 0
   )

   local _, TurnWithCameraDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_TURN_CAMERA_LABEL, DropDownWidth,
      locale.GAMEPAD_OPT_DEFAULT, locale.GAMEPAD_TURN_CAMERA_TOOLTIP,
      OptionalEnumGenerator(locale.GAMEPAD_TURN_CAMERA_LABEL, "GPTurnWithCamera", turnOptions),
      "TOPLEFT", invertYawSub, "TOPRIGHT", 0, 0
   )

   local touchSub, TouchCursorDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_TOUCH_CURSOR_LABEL, DropDownWidth,
      locale.GAMEPAD_OPT_DEFAULT, locale.GAMEPAD_TOUCH_CURSOR_TOOLTIP,
      OptionalEnumGenerator(locale.GAMEPAD_TOUCH_CURSOR_LABEL, "GPTouchCursor", touchOptions),
      "TOPLEFT", InvertPitchDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local faceAngleSub, faceAngleEditBox = CreateOptionalNumericBox(
      locale.GAMEPAD_FACE_ANGLE_LABEL, locale.GAMEPAD_FACE_ANGLE_TOOLTIP,
      "GPFaceMoveAngle", 0, 180,
      "TOPLEFT", touchSub, "TOPRIGHT", 0, 0
   )

   local _, faceAngleCombatEditBox = CreateOptionalNumericBox(
      locale.GAMEPAD_FACE_ANGLE_COMBAT_LABEL, locale.GAMEPAD_FACE_ANGLE_COMBAT_TOOLTIP,
      "GPFaceMoveAngleCombat", 0, 180,
      "TOPLEFT", faceAngleSub, "TOPRIGHT", 0, 0
   )

   local curStartSub, curStartEditBox = CreateOptionalNumericBox(
      locale.GAMEPAD_CURSOR_SPEED_START_LABEL, locale.GAMEPAD_CURSOR_SPEED_START_TOOLTIP,
      "GPCursorSpeedStart", 0, nil,
      "TOPLEFT", TouchCursorDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local curAccelSub, curAccelEditBox = CreateOptionalNumericBox(
      locale.GAMEPAD_CURSOR_SPEED_ACCEL_LABEL, locale.GAMEPAD_CURSOR_SPEED_ACCEL_TOOLTIP,
      "GPCursorSpeedAccel", 0, nil,
      "TOPLEFT", curStartSub, "TOPRIGHT", 0, 0
   )

   local _, curMaxEditBox = CreateOptionalNumericBox(
      locale.GAMEPAD_CURSOR_SPEED_MAX_LABEL, locale.GAMEPAD_CURSOR_SPEED_MAX_TOOLTIP,
      "GPCursorSpeedMax", 0, nil,
      "TOPLEFT", curAccelSub, "TOPRIGHT", 0, 0
   )

   nav:AddRow(
      gamepadenablebutton, cvarenablebutton,
      gamepadlookbutton, mouselookbutton
   )
   nav:AddRow(DeviceDropDown, LClickDropDown, RClickDropDown)
   nav:AddRow(yaweditbox, pitcheditbox, overlapmouseeditbox)
   nav:AddRow(InvertPitchDropDown, InvertYawDropDown, TurnWithCameraDropDown)
   nav:AddRow(TouchCursorDropDown, faceAngleEditBox, faceAngleCombatEditBox)
   nav:AddRow(curStartEditBox, curAccelEditBox, curMaxEditBox)

   cfgUI:AddRefreshCallback(self.GamePadFrame, function()
      gamepadenablebutton:SetText(
         config.GamePad.GPEnable == 0 and locale.COMMON_ENABLE or locale.COMMON_DISABLE
      )
      gamepadlookbutton:SetText(
         config.GamePad.GamePadLook and locale.COMMON_DISABLE or locale.COMMON_ENABLE
      )
      mouselookbutton:SetText(
         config.GamePad.MouseLook and locale.COMMON_DISABLE or locale.COMMON_ENABLE
      )
      cvarenablebutton:SetText(
         config.GamePad.CVSetup and locale.COMMON_DISABLE or locale.COMMON_ENABLE
      )
      DeviceDropDown:GenerateMenu()
      LClickDropDown:GenerateMenu()
      RClickDropDown:GenerateMenu()
      yaweditbox:SyncValue()
      pitcheditbox:SyncValue()
      overlapmouseeditbox:SyncValue()
      InvertPitchDropDown:GenerateMenu()
      InvertYawDropDown:GenerateMenu()
      TurnWithCameraDropDown:GenerateMenu()
      TouchCursorDropDown:GenerateMenu()
      faceAngleEditBox:SyncValue()
      faceAngleCombatEditBox:SyncValue()
      curStartEditBox:SyncValue()
      curAccelEditBox:SyncValue()
      curMaxEditBox:SyncValue()
   end)
end

GamePadUI:CreateFrame()
addon.GamePadUI = GamePadUI
