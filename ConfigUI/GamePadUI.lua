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
      local title = GamePadFrame:CreateFontString(
         nil, "ARTWORK", "GameFontHighlightHuge"
      )
      title:SetPoint("TOPLEFT", cfgUI.Inset, -cfgUI.Inset)
      title:SetText(locale.GAMEPAD_SETTINGS_TITLE)

      local nav = cfgUI:AttachGamepadGrid(
         GamePadFrame, nil, GamePadFrame
      )
      self:CreateGamePadSettings(GamePadFrame, title, nav)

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
   local OptionWidth = configFrame:GetWidth() / 4 - 2 * cfgUI.Inset
   local DropDownWidth = configFrame:GetWidth() / 3 - 2 * cfgUI.Inset
   local EditBoxWidth = DropDownWidth - 2 * cfgUI.Inset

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
      configFrame, locale.GAMEPAD_SECTION_CONTROLS, OptionWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local gpEnableSub, gamepadenablebutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_ENABLE_LABEL, OptionWidth, locale.GAMEPAD_ENABLE_TOOLTIP,
      "TOPLEFT", controlHeader, "BOTTOMLEFT",
      cfgUI.Inset, -cfgUI.ConfigSpacing,
      function()
         config.GamePad.GPEnable = (config.GamePad.GPEnable == 1) and 0 or 1
         cfgUI:Refresh(true)
      end
   )

   local cvarEnableSub, cvarenablebutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_CVAR_SETUP_LABEL, OptionWidth, locale.GAMEPAD_CVAR_SETUP_TOOLTIP,
      "TOPLEFT", gpEnableSub, "TOPRIGHT", 0, 0,
      function()
         config.GamePad.CVSetup = not config.GamePad.CVSetup
         cfgUI:Refresh(true)
      end
   )

   local gpLookSub, gamepadlookbutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_LOOK_LABEL, OptionWidth, locale.GAMEPAD_LOOK_TOOLTIP,
      "TOPLEFT", cvarEnableSub, "TOPRIGHT", 0, 0,
      function()
         config.GamePad.GamePadLook = not config.GamePad.GamePadLook
         cfgUI:Refresh(true)
      end
   )

   local _, mouselookbutton = cfgUI:CreateLabeledButton(
      configFrame, locale.GAMEPAD_MOUSE_LOOK_LABEL, OptionWidth, locale.GAMEPAD_MOUSE_LOOK_TOOLTIP,
      "TOPLEFT", gpLookSub, "TOPRIGHT", 0, 0,
      function()
         config.GamePad.MouseLook = not config.GamePad.MouseLook
         cfgUI:Refresh(true)
      end
   )

   -- CVars section
   local cvarHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.GAMEPAD_SECTION_CVARS, OptionWidth,
      "TOPLEFT", gamepadenablebutton, "BOTTOMLEFT",
      -cfgUI.Inset, -cfgUI.ConfigSpacing
   )

   local deviceSub, DeviceDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.GAMEPAD_DEVICE_LABEL, DropDownWidth,
      locale.GAMEPAD_DEVICE_NONE, locale.GAMEPAD_DEVICE_TOOLTIP,
      function(owner, rootDescription)
         rootDescription:CreateTitle(locale.GAMEPAD_DEVICE_TITLE)
         for i, device in ipairs(C_GamePad.GetAllDeviceIDs()) do
            local state = C_GamePad.GetDeviceRawState(i - 1)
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

   -- Camera / Mouse numeric inputs
   local function NumericFocusLost(cfgKey)
      return function(self)
         local val = tonumber(self:GetText())
         if val ~= nil then
            config.GamePad[cfgKey] = val
            cfgUI:Refresh(true)
         else
            self:SetText(config.GamePad[cfgKey])
         end
      end
   end

   local yawSub, yaweditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.GAMEPAD_YAW_SPEED_LABEL, EditBoxWidth, EditBoxWidth,
      nil, true,
      "TOPLEFT", DeviceDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2 + cfgUI.Inset, -cfgUI.ConfigSpacing,
      NumericFocusLost("GPYawSpeed")
   )

   local pitchSub, pitcheditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.GAMEPAD_PITCH_SPEED_LABEL, EditBoxWidth, EditBoxWidth,
      nil, true,
      "TOPLEFT", yawSub, "TOPRIGHT", 2 * cfgUI.Inset, 0,
      NumericFocusLost("GPPitchSpeed")
   )

   local _, overlapmouseeditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.GAMEPAD_OVERLAP_MOUSE_LABEL, EditBoxWidth, EditBoxWidth,
      nil, true,
      "TOPLEFT", pitchSub, "TOPRIGHT", 2 * cfgUI.Inset, 0,
      NumericFocusLost("GPOverlapMouse")
   )

   nav:AddRow(
      gamepadenablebutton, cvarenablebutton,
      gamepadlookbutton, mouselookbutton
   )
   nav:AddRow(DeviceDropDown, LClickDropDown, RClickDropDown)
   nav:AddRow(yaweditbox, pitcheditbox, overlapmouseeditbox)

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
      if #C_GamePad.GetAllDeviceIDs() > 0 then
         DeviceDropDown:GenerateMenu()
      end
      LClickDropDown:GenerateMenu()
      RClickDropDown:GenerateMenu()
      yaweditbox:SetText(config.GamePad.GPYawSpeed)
      pitcheditbox:SetText(config.GamePad.GPPitchSpeed)
      overlapmouseeditbox:SetText(config.GamePad.GPOverlapMouse)
   end)
end

GamePadUI:CreateFrame()
addon.GamePadUI = GamePadUI
