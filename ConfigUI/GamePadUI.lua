local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local GamePadUI = {}

function GamePadUI:CreateFrame()
   self.GamePadFrame = CreateFrame("Frame", ADDON .. "GamePadSettings")
   self.GamePadFrame.name = "GamePad"
   self.GamePadFrame:Hide()

   self.GamePadFrame:SetScript("OnShow", function(GamePadFrame)
      local title = GamePadFrame:CreateFontString(
         nil, "ARTWORK", "GameFontHighlightHuge"
      )
      title:SetPoint("TOPLEFT", cfgUI.Inset, -cfgUI.Inset)
      title:SetText("GamePad Settings")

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
      configFrame, "Controls", OptionWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local gpEnableSub, gamepadenablebutton = cfgUI:CreateLabeledButton(
      configFrame, "GamePadEnable", OptionWidth, locale.enabeGamePadToolTip,
      "TOPLEFT", controlHeader, "BOTTOMLEFT",
      cfgUI.Inset, -cfgUI.ConfigSpacing,
      function()
         config.GamePad.GPEnable = (config.GamePad.GPEnable == 1) and 0 or 1
         cfgUI:Refresh(true)
      end
   )

   local cvarEnableSub, cvarenablebutton = cfgUI:CreateLabeledButton(
      configFrame, "CVars & Hooks", OptionWidth, locale.enabeCVarToolTip,
      "TOPLEFT", gpEnableSub, "TOPRIGHT", 0, 0,
      function()
         config.GamePad.CVSetup = not config.GamePad.CVSetup
         cfgUI:Refresh(true)
      end
   )

   local gpLookSub, gamepadlookbutton = cfgUI:CreateLabeledButton(
      configFrame, "GamePadLook", OptionWidth, locale.gamepadLookToolTip,
      "TOPLEFT", cvarEnableSub, "TOPRIGHT", 0, 0,
      function()
         config.GamePad.GamePadLook = not config.GamePad.GamePadLook
         cfgUI:Refresh(true)
      end
   )

   local _, mouselookbutton = cfgUI:CreateLabeledButton(
      configFrame, "MouseLook", OptionWidth, locale.mouseLookToolTip,
      "TOPLEFT", gpLookSub, "TOPRIGHT", 0, 0,
      function()
         config.GamePad.MouseLook = not config.GamePad.MouseLook
         cfgUI:Refresh(true)
      end
   )

   -- CVars section
   local cvarHeader = cfgUI:CreateSectionHeader(
      configFrame, "CVars", OptionWidth,
      "TOPLEFT", gamepadenablebutton, "BOTTOMLEFT",
      -cfgUI.Inset, -cfgUI.ConfigSpacing
   )

   local deviceSub, DeviceDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Device", DropDownWidth,
      "No devices found", locale.deviceToolTip,
      function(owner, rootDescription)
         rootDescription:CreateTitle("Devices")
         for i, device in ipairs(C_GamePad.GetAllDeviceIDs()) do
            local state = C_GamePad.GetDeviceRawState(i - 1)
            local name = state and state.name or ""
            if device == C_GamePad.GetCombinedDeviceID() then
               name = "Combined"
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
         rootDescription:CreateTitle("Bindings")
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
      configFrame, "Left Click", DropDownWidth,
      "None", locale.leftclickToolTip,
      ClickBindingGenerator("GPLeftClick", "GPRightClick"),
      "TOPLEFT", deviceSub, "TOPRIGHT", 0, 0
   )

   local _, RClickDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Right Click", DropDownWidth,
      "None", locale.rightclickToolTip,
      ClickBindingGenerator("GPRightClick", "GPLeftClick"),
      "TOPLEFT", lclickSub, "TOPRIGHT", 0, 0
   )

   -- Camera / Mouse numeric inputs
   local function NumericFocusLost(cfgKey)
      return function(self)
         config.GamePad[cfgKey] = self:GetText()
         cfgUI:Refresh(true)
      end
   end

   local yawSub, yaweditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Camera yaw speed", EditBoxWidth, EditBoxWidth,
      nil, true,
      "TOPLEFT", DeviceDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2 + cfgUI.Inset, -cfgUI.ConfigSpacing,
      NumericFocusLost("GPYawSpeed")
   )

   local pitchSub, pitcheditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Camera pitch speed", EditBoxWidth, EditBoxWidth,
      nil, true,
      "TOPLEFT", yawSub, "TOPRIGHT", 2 * cfgUI.Inset, 0,
      NumericFocusLost("GPPitchSpeed")
   )

   local _, overlapmouseeditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Overlap Mouse (ms)", EditBoxWidth, EditBoxWidth,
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
         config.GamePad.GPEnable == 0 and "Enable" or "Disable"
      )
      gamepadlookbutton:SetText(
         config.GamePad.GamePadLook and "Disable" or "Enable"
      )
      mouselookbutton:SetText(
         config.GamePad.MouseLook and "Disable" or "Enable"
      )
      cvarenablebutton:SetText(
         config.GamePad.CVSetup and "Disable" or "Enable"
      )
      if C_GamePad.GetDeviceRawState(config.GamePad.GPDeviceID - 1) then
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
