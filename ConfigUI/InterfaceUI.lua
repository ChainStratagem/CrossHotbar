local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local InterfaceUI = {}

function InterfaceUI:CreateFrame()
   self.InterfaceFrame = CreateFrame("Frame", ADDON .. "InterfaceSettings")
   self.InterfaceFrame.name = "Interface"
   self.InterfaceFrame:Hide()

   self.InterfaceFrame:SetScript("OnShow", function(InterfaceFrame)
      local title = InterfaceFrame:CreateFontString(
         nil, "ARTWORK", "GameFontHighlightHuge"
      )
      title:SetPoint("TOPLEFT", cfgUI.Inset, -cfgUI.Inset)
      title:SetText("Interface Settings")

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
      configFrame, "Blizzard frames", DropDownWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local abHideSub, ActionBarHideDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Hide ActionBars", DropDownWidth,
      "Layout Types", locale.actionbarhideToolTip,
      ListGenerator(
         addon.ActionBarHides, locale.actionbarhidetypestr, "ActionBarHide"
      ),
      "TOPLEFT", blizHeader, "BOTTOMLEFT", cfgUI.Inset, -cfgUI.ConfigSpacing
   )

   local _, VehicleBarHideDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Hide VehicleBar", DropDownWidth,
      "Layout Types", locale.vehiclebarhideToolTip,
      ListGenerator(
         addon.VehicleBarHides, locale.vehiclebarhidetypestr, "VehicleBarHide"
      ),
      "TOPLEFT", abHideSub, "TOPRIGHT", 0, 0
   )

   -- Unit highlight section
   local unitHeader = cfgUI:CreateSectionHeader(
      configFrame, "Unit highlight", DropDownWidth,
      "TOPLEFT", ActionBarHideDropDown, "BOTTOMLEFT",
      -(cfgUI.Inset + cfgUI.DropDownSpacing / 2), -cfgUI.ConfigSpacing
   )

   local partySub, PartyOrienDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Party Orientation", DropDownWidth,
      "Layout Types", locale.partyorienToolTip,
      ListGenerator(
         addon.PartyOrientation, locale.partyorientypestr,
         "UnitPartyOrientation"
      ),
      "TOPLEFT", unitHeader, "BOTTOMLEFT", cfgUI.Inset, -cfgUI.ConfigSpacing
   )

   local _, RaidOrienDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Raid Orientation", DropDownWidth,
      "Layout Types", locale.raidorienToolTip,
      ListGenerator(
         addon.RaidOrientation, locale.raidorientypestr,
         "UnitRaidOrientation"
      ),
      "TOPLEFT", partySub, "TOPRIGHT", 0, 0
   )

   -- Highlight colors
   local colorSub = configFrame:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   colorSub:SetHeight(cfgUI.ButtonHeight)
   colorSub:SetWidth(DropDownWidth)
   colorSub:SetPoint(
      "TOPLEFT", PartyOrienDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )
   colorSub:SetJustifyH("CENTER")
   colorSub:SetJustifyV("TOP")
   colorSub:SetText("Highlight colors")
   cfgUI:AddToolTip(colorSub, locale.targetcolorToolTip, true)

   local function MakeColorControl(
      labelText, enableKey, colorKey, highlightField,
      point, relTo, relPoint, xOff, yOff
   )
      local lbl = configFrame:CreateFontString(
         nil, "ARTWORK", "GameFontWhite"
      )
      lbl:SetWidth(DropDownWidth / 4 - cfgUI.Inset)
      lbl:SetPoint(point, relTo, relPoint, xOff, yOff)
      lbl:SetJustifyH("RIGHT")
      lbl:SetJustifyV("TOP")
      lbl:SetText(labelText)

      local cb = CreateFrame(
         "CheckButton", nil, configFrame, "ChatConfigCheckButtonTemplate"
      )
      cb:SetPoint("LEFT", lbl, "RIGHT", cfgUI.Inset, 0)
      cb:SetHitRectInsets(0, 0, 0, 0)
      cb:SetChecked(config.Interface[enableKey])

      local swatch = CreateFrame(
         "Button", nil, configFrame, "ColorSwatchTemplate"
      )
      swatch:SetPoint("LEFT", cb, "RIGHT", 0, 0)
      swatch:SetColorRGB(unpack(config.Interface[colorKey]))

      cb:SetScript("OnClick", function(self)
         config.Interface[enableKey] = self:GetChecked()
         if addon.SoftTargetFrame then
            addon.SoftTargetFrame[highlightField].isEnabled =
               config.Interface[enableKey]
         end
      end)

      swatch:SetScript("OnClick", function()
         if cb:GetChecked() then
            local r, g, b = unpack(config.Interface[colorKey])
            cfgUI:OpenColorPicker(r, g, b, function(rgb)
               swatch:SetColorRGB(unpack(rgb))
               config.Interface[colorKey] = rgb
               if addon.SoftTargetFrame then
                  addon.SoftTargetFrame[highlightField]:SetVertexColor(
                     unpack(rgb)
                  )
               end
            end)
         end
      end)

      return cb, swatch
   end

   local ActiveCheckBox, ActiveColorBtn = MakeColorControl(
      "Active", "UnitTargetActiveEnable", "UnitTargetActiveColor",
      "activeHighlight",
      "TOPLEFT", colorSub, "BOTTOMLEFT", cfgUI.Inset, -cfgUI.ConfigSpacing / 2
   )

   local InActiveCheckBox, InActiveColorBtn = MakeColorControl(
      "Inactive", "UnitTargetInActiveEnable", "UnitTargetInActiveColor",
      "inactiveHighlight",
      "LEFT", ActiveColorBtn, "RIGHT", cfgUI.Inset, 0
   )

   -- Highlight padding
   local padSub, HighlightPaddingEditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Highlight padding", DropDownWidth, cfgUI.ButtonWidth / 2,
      locale.highlightpaddingToolTip, true,
      "TOPLEFT", RaidOrienDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing,
      function(self)
         config.Interface.UnitTargetPadding = tonumber(self:GetText())
         cfgUI:Refresh(true)
      end
   )
   padSub:SetJustifyH("CENTER")
   HighlightPaddingEditbox:ClearAllPoints()
   HighlightPaddingEditbox:SetPoint("TOP", padSub, "BOTTOM", 0, 0)
   HighlightPaddingEditbox:SetText(config.Interface.UnitTargetPadding)

   nav:AddRow(ActionBarHideDropDown, VehicleBarHideDropDown)
   nav:AddRow(PartyOrienDropDown, RaidOrienDropDown)
   nav:AddRow(
      ActiveCheckBox, ActiveColorBtn,
      InActiveCheckBox, InActiveColorBtn,
      HighlightPaddingEditbox
   )

   cfgUI:AddRefreshCallback(self.InterfaceFrame, function()
      ActionBarHideDropDown:GenerateMenu()
      VehicleBarHideDropDown:GenerateMenu()
      PartyOrienDropDown:GenerateMenu()
      RaidOrienDropDown:GenerateMenu()
      ActiveCheckBox:SetChecked(config.Interface.UnitTargetActiveEnable)
      ActiveColorBtn:SetColorRGB(unpack(config.Interface.UnitTargetActiveColor))
      InActiveCheckBox:SetChecked(config.Interface.UnitTargetInActiveEnable)
      InActiveColorBtn:SetColorRGB(
         unpack(config.Interface.UnitTargetInActiveColor)
      )
      HighlightPaddingEditbox:SetText(config.Interface.UnitTargetPadding)
   end)
end

InterfaceUI:CreateFrame()
addon.InterfaceUI = InterfaceUI
