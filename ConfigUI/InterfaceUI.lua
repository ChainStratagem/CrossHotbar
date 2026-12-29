local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local InterfaceUI = {}

function InterfaceUI:CreateFrame()
   self.InterfaceFrame = CreateFrame("Frame", ADDON .. "InterfaceSettings")
   self.InterfaceFrame.name = locale.INTERFACE_PAGE_TITLE
   self.InterfaceFrame:Hide()

   self.InterfaceFrame:SetScript("OnShow", function(InterfaceFrame)
      local title = cfgUI:CreatePageHeader(
         InterfaceFrame, locale.INTERFACE_SETTINGS_TITLE
      )

      local nav = cfgUI:AttachGamepadGrid(
         InterfaceFrame, nil, InterfaceFrame
      )
      self:CreateInterfaceSettings(InterfaceFrame, title, nav)

      InterfaceFrame:SetScript("OnShow", function()
         cfgUI:Refresh()
         nav:UpdateHighlight()
      end)
      cfgUI:Refresh()
      nav:UpdateHighlight()
   end)

   cfgUI:RegisterPage(self.InterfaceFrame, self.InterfaceFrame.name)
end

function InterfaceUI:CreateInterfaceSettings(configFrame, anchorFrame, nav)
   local DropDownWidth = (configFrame:GetWidth() - 2 * cfgUI.Inset) / 2

   local function ListGenerator(listSource, labelTable, cfgKey)
      return function(owner, rootDescription)
         for _, data in ipairs(listSource) do
            if locale:GetText(data.cat) ~= "" then
               rootDescription:CreateTitle(locale:GetText(data.cat))
            end
            for _, val in ipairs(data.values) do
               local radio = rootDescription:CreateRadio(
                  labelTable[val],
                  function(v) return config.Interface[cfgKey] == v end,
                  function(v)
                     config.Interface[cfgKey] = v
                     cfgUI:Refresh(true)
                  end,
                  val
               )
               local tiptext = locale:GetToolTip(data.cat, val)
               if tiptext ~= nil then
                  radio:SetTooltip(function(tooltip, elementDescription)
                     local label = elementDescription
                        and elementDescription.text or labelTable[val]
                     GameTooltip_SetTitle(tooltip, label)
                     GameTooltip_AddNormalLine(tooltip, tiptext)
                  end)
               end
            end
         end
      end
   end

   -- Blizzard frames section
   local blizHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.INTERFACE_SECTION_BLIZZARD, DropDownWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local abHideSub, ActionBarHideDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_ACTIONBAR_HIDE_LABEL, DropDownWidth,
      locale.INTERFACE_ACTIONBAR_HIDE_DEFAULT, locale.INTERFACE_ACTIONBAR_HIDE_TOOLTIP,
      ListGenerator(
         addon.ActionBarHides, locale.INTERFACE_ACTIONBAR_HIDE_LABELS, "ActionBarHide"
      ),
      "TOPLEFT", blizHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local _, VehicleBarHideDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_VEHICLEBAR_HIDE_LABEL, DropDownWidth,
      locale.INTERFACE_VEHICLEBAR_HIDE_DEFAULT, locale.INTERFACE_VEHICLEBAR_HIDE_TOOLTIP,
      ListGenerator(
         addon.VehicleBarHides, locale.INTERFACE_VEHICLEBAR_HIDE_LABELS, "VehicleBarHide"
      ),
      "TOPLEFT", abHideSub, "TOPRIGHT", 0, 0
   )

   local function BoolGenerator(titleText, cfgKey, onTooltip, offTooltip)
      local options = {
         { label = locale.INTERFACE_OPT_ENABLED,  value = true,  tooltip = onTooltip },
         { label = locale.INTERFACE_OPT_DISABLED, value = false, tooltip = offTooltip },
      }
      return function(owner, rootDescription)
         rootDescription:CreateTitle(titleText)
         for _, opt in ipairs(options) do
            local radio = rootDescription:CreateRadio(
               opt.label,
               function(v) return (config.Interface[cfgKey] ~= false) == v end,
               function(v)
                  config.Interface[cfgKey] = v
                  cfgUI:Refresh(true)
               end,
               opt.value
            )
            if opt.tooltip then
               radio:SetTooltipText(opt.tooltip)
            end
         end
      end
   end

   local blizNavSub, BlizzardUIEnableDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_BLIZZARDUI_ENABLE_LABEL, DropDownWidth,
      locale.INTERFACE_OPT_ENABLED, locale.INTERFACE_BLIZZARDUI_ENABLE_TOOLTIP,
      BoolGenerator(
         locale.INTERFACE_BLIZZARDUI_ENABLE_LABEL, "BlizzardUIEnable",
         locale.INTERFACE_BLIZZARDUI_ENABLE_ON_TOOLTIP,
         locale.INTERFACE_BLIZZARDUI_ENABLE_OFF_TOOLTIP
      ),
      "TOPLEFT", ActionBarHideDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, BlizzardUIAutoFocusDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_BLIZZARDUI_AUTOFOCUS_LABEL, DropDownWidth,
      locale.INTERFACE_OPT_ENABLED, locale.INTERFACE_BLIZZARDUI_AUTOFOCUS_TOOLTIP,
      BoolGenerator(
         locale.INTERFACE_BLIZZARDUI_AUTOFOCUS_LABEL, "BlizzardUIAutoFocus",
         locale.INTERFACE_BLIZZARDUI_AUTOFOCUS_ON_TOOLTIP,
         locale.INTERFACE_BLIZZARDUI_AUTOFOCUS_OFF_TOOLTIP
      ),
      "TOPLEFT", blizNavSub, "TOPRIGHT", 0, 0
   )

   -- Unit highlight section
   local unitHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.INTERFACE_SECTION_HIGHLIGHT, DropDownWidth,
      "TOPLEFT", BlizzardUIEnableDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local targetModeSub, TargetModeDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_TARGET_MODE_LABEL, DropDownWidth,
      locale.INTERFACE_TARGET_MODE_DEFAULT, locale.INTERFACE_TARGET_MODE_TOOLTIP,
      ListGenerator(
         addon.UnitTargetModes, locale.INTERFACE_TARGET_MODE_LABELS,
         "UnitTargetMode"
      ),
      "TOPLEFT", unitHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local _, HighlightStyleDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_HIGHLIGHT_STYLE_LABEL, DropDownWidth,
      locale.INTERFACE_HIGHLIGHT_STYLE_DEFAULT, locale.INTERFACE_HIGHLIGHT_STYLE_TOOLTIP,
      ListGenerator(
         addon.UnitTargetStyles, locale.INTERFACE_HIGHLIGHT_STYLE_LABELS,
         "UnitTargetStyle"
      ),
      "TOPLEFT", targetModeSub, "TOPRIGHT", 0, 0
   )

   local partySub, PartyOrienDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_PARTY_ORIENTATION_LABEL, DropDownWidth,
      locale.INTERFACE_ORIENTATION_DEFAULT, locale.INTERFACE_PARTY_ORIENTATION_TOOLTIP,
      ListGenerator(
         addon.PartyOrientation, locale.INTERFACE_PARTY_ORIENTATION_LABELS,
         "UnitPartyOrientation"
      ),
      "TOPLEFT", TargetModeDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, RaidOrienDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.INTERFACE_RAID_ORIENTATION_LABEL, DropDownWidth,
      locale.INTERFACE_ORIENTATION_DEFAULT, locale.INTERFACE_RAID_ORIENTATION_TOOLTIP,
      ListGenerator(
         addon.RaidOrientation, locale.INTERFACE_RAID_ORIENTATION_LABELS,
         "UnitRaidOrientation"
      ),
      "TOPLEFT", partySub, "TOPRIGHT", 0, 0
   )

   -- Highlight colors
   local colorSub = configFrame:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   colorSub:SetHeight(cfgUI.TextHeight)
   colorSub:SetWidth(DropDownWidth)
   colorSub:SetPoint(
      "TOPLEFT", PartyOrienDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )
   colorSub:SetJustifyH("CENTER")
   colorSub:SetJustifyV("TOP")
   colorSub:SetText(locale.INTERFACE_HIGHLIGHT_COLORS_LABEL)
   cfgUI:AddToolTip(colorSub, locale.INTERFACE_TARGET_COLOR_TOOLTIP, true)

   local colorRow = CreateFrame("Frame", nil, configFrame)
   colorRow:SetHeight(cfgUI.EditBoxHeight)
   colorRow:SetPoint("TOP", colorSub, "BOTTOM", 0, 0)

   local COLOR_CONTROL_GAP = 12
   local function MakeColorControl(
      labelText, enableKey, colorKey, stateName,
      point, relTo, relPoint, xOff, yOff
   )
      local lbl = colorRow:CreateFontString(
         nil, "ARTWORK", "GameFontWhite"
      )
      lbl:SetPoint(point, relTo, relPoint, xOff, yOff)
      lbl:SetJustifyH("RIGHT")
      lbl:SetJustifyV("MIDDLE")
      lbl:SetText(labelText)

      local cb = CreateFrame(
         "CheckButton", nil, colorRow, "ChatConfigCheckButtonTemplate"
      )
      cb:SetPoint("LEFT", lbl, "RIGHT", 4, 0)
      cb:SetHitRectInsets(0, 0, 0, 0)
      cb:SetChecked(config.Interface[enableKey])

      local swatch = CreateFrame(
         "Button", nil, colorRow, "ColorSwatchTemplate"
      )
      swatch:SetPoint("LEFT", cb, "RIGHT", 0, 0)
      swatch:SetColorRGB(unpack(config.Interface[colorKey]))

      cb:SetScript("OnClick", function(self)
         config.Interface[enableKey] = self:GetChecked()
         if addon.GroupHighlight then
            addon.GroupHighlight.SetStateEnabled(stateName, config.Interface[enableKey])
         end
         cfgUI:Refresh(true)
      end)

      swatch:SetScript("OnClick", function()
         if cb:GetChecked() then
            local r, g, b = unpack(config.Interface[colorKey])
            cfgUI:OpenColorPicker(r, g, b, function(rgb)
               swatch:SetColorRGB(unpack(rgb))
               config.Interface[colorKey] = rgb
               if addon.GroupHighlight then
                  addon.GroupHighlight.SetStateColor(stateName, rgb)
               end
            end)
         end
      end)

      local width = math.ceil(lbl:GetStringWidth() or 0)
         + 4 + (cb:GetWidth() or 24) + (swatch:GetWidth() or 16)
      return cb, swatch, width
   end

   local ActiveCheckBox, ActiveColorBtn, activeW = MakeColorControl(
      locale.INTERFACE_ACTIVE_LABEL, "UnitTargetActiveEnable", "UnitTargetActiveColor",
      "ACTIVE",
      "LEFT", colorRow, "LEFT", 0, 0
   )

   local SoftCheckBox, SoftColorBtn, softW = MakeColorControl(
      locale.INTERFACE_SOFT_LABEL, "UnitTargetSoftEnable", "UnitTargetSoftColor",
      "SOFT",
      "LEFT", ActiveColorBtn, "RIGHT", COLOR_CONTROL_GAP, 0
   )

   local InActiveCheckBox, InActiveColorBtn, inactiveW = MakeColorControl(
      locale.INTERFACE_INACTIVE_LABEL, "UnitTargetInActiveEnable", "UnitTargetInActiveColor",
      "INACTIVE",
      "LEFT", SoftColorBtn, "RIGHT", COLOR_CONTROL_GAP, 0
   )

   colorRow:SetWidth(activeW + softW + inactiveW + COLOR_CONTROL_GAP * 2)

   -- Highlight padding & fill alpha
   local halfWidth = DropDownWidth / 2
   local padSub, HighlightPaddingEditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.INTERFACE_HIGHLIGHT_PADDING_LABEL, halfWidth, cfgUI.ButtonWidth / 2,
      locale.INTERFACE_HIGHLIGHT_PADDING_TOOLTIP, true,
      "TOPLEFT", RaidOrienDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing,
      function(self)
         local val = tonumber(self:GetText())
         if val ~= nil then
            config.Interface.UnitTargetPadding = val
            cfgUI:Refresh(true)
         else
            self:SetText(config.Interface.UnitTargetPadding)
         end
      end
   )
   padSub:SetJustifyH("CENTER")
   HighlightPaddingEditbox:ClearAllPoints()
   HighlightPaddingEditbox:SetPoint("TOP", padSub, "BOTTOM", 2, 0)
   HighlightPaddingEditbox:SetText(config.Interface.UnitTargetPadding)

   local fillSub, HighlightFillAlphaEditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.INTERFACE_HIGHLIGHT_FILL_ALPHA_LABEL, halfWidth, cfgUI.ButtonWidth / 2,
      locale.INTERFACE_HIGHLIGHT_FILL_ALPHA_TOOLTIP, true,
      "TOPLEFT", padSub, "TOPRIGHT", 0, 0,
      function(self)
         local val = tonumber(self:GetText())
         if val ~= nil then
            val = math.max(0, math.min(100, math.floor(val + 0.5)))
            config.Interface.UnitTargetFillAlpha = val
            self:SetText(val)
            cfgUI:Refresh(true)
         else
            self:SetText(config.Interface.UnitTargetFillAlpha)
         end
      end
   )
   fillSub:SetJustifyH("CENTER")
   HighlightFillAlphaEditbox:ClearAllPoints()
   HighlightFillAlphaEditbox:SetPoint("TOP", fillSub, "BOTTOM", 2, 0)
   HighlightFillAlphaEditbox:SetMaxLetters(3)
   HighlightFillAlphaEditbox:SetText(config.Interface.UnitTargetFillAlpha)

   nav:AddRow(ActionBarHideDropDown, VehicleBarHideDropDown)
   nav:AddRow(BlizzardUIEnableDropDown, BlizzardUIAutoFocusDropDown)
   nav:AddRow(TargetModeDropDown, HighlightStyleDropDown)
   nav:AddRow(PartyOrienDropDown, RaidOrienDropDown)
   nav:AddRow(
      ActiveCheckBox, ActiveColorBtn,
      SoftCheckBox, SoftColorBtn,
      InActiveCheckBox, InActiveColorBtn,
      HighlightPaddingEditbox, HighlightFillAlphaEditbox
   )

   cfgUI:AddRefreshCallback(self.InterfaceFrame, function()
      ActionBarHideDropDown:GenerateMenu()
      VehicleBarHideDropDown:GenerateMenu()
      BlizzardUIEnableDropDown:GenerateMenu()
      BlizzardUIAutoFocusDropDown:GenerateMenu()
      PartyOrienDropDown:GenerateMenu()
      RaidOrienDropDown:GenerateMenu()
      TargetModeDropDown:GenerateMenu()
      HighlightStyleDropDown:GenerateMenu()
      ActiveCheckBox:SetChecked(config.Interface.UnitTargetActiveEnable)
      ActiveColorBtn:SetColorRGB(unpack(config.Interface.UnitTargetActiveColor))
      SoftCheckBox:SetChecked(config.Interface.UnitTargetSoftEnable)
      SoftColorBtn:SetColorRGB(unpack(config.Interface.UnitTargetSoftColor))
      InActiveCheckBox:SetChecked(config.Interface.UnitTargetInActiveEnable)
      InActiveColorBtn:SetColorRGB(
         unpack(config.Interface.UnitTargetInActiveColor)
      )
      HighlightPaddingEditbox:SetText(config.Interface.UnitTargetPadding)
      HighlightFillAlphaEditbox:SetText(config.Interface.UnitTargetFillAlpha)
   end)
end

InterfaceUI:CreateFrame()
addon.InterfaceUI = InterfaceUI
