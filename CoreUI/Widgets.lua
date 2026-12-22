local ADDON, addon = ...
local CoreUI = addon.CoreUI

-------------------------------------------------------------------------------
-- Reusable UI Builders
-------------------------------------------------------------------------------

function CoreUI:CreatePageHeader(parent, text)
   local title = parent:CreateFontString(
      nil, "ARTWORK", "GameFontHighlightHuge"
   )
   title:SetPoint("TOPLEFT", parent, "TOPLEFT", self.Inset, -self.Inset)
   title:SetText(text)
   return title
end

function CoreUI:CreateSectionHeader(
   parent, text, width, point, relTo, relPoint, xOff, yOff
)
   local fullWidth = (parent:GetWidth() or 0) - 2 * self.Inset
   local headerW = math.max(width or 0, fullWidth)
   local header = CreateFrame(
      "Frame", nil, parent, "CrossHotbarSectionHeaderTemplate"
   )
   header:SetSize(headerW, self.TextHeight)
   header:SetPoint(point, relTo, relPoint, xOff or 0, yOff or 0)
   header.Label:SetFontObject("GameFontHighlightLarge")
   header.Label:SetTextColor(1, 1, 1)
   header.Label:ClearAllPoints()
   header.Label:SetPoint("LEFT", header, "LEFT", 0, 0)
   header.Label:SetText(text)
   header.Line:ClearAllPoints()
   header.Line:SetPoint("LEFT", header.Label, "RIGHT", 10, -1)
   header.Line:SetPoint("RIGHT", header, "RIGHT", 0, -1)
   return header
end

function CoreUI:CreateCalloutBox(
   parent, width, text, point, relTo, relPoint, xOff, yOff
)
   local padX = 10
   local padY = 8

   local box = CreateFrame(
      "Frame", nil, parent, "CrossHotbarCalloutBoxTemplate"
   )
   box:SetPoint(point, relTo, relPoint, xOff or 0, yOff or 0)
   box.Label:SetWidth(width - padX * 2)
   box.Label:SetText(text)

   local height = math.max(48, math.ceil(box.Label:GetStringHeight()) + padY * 2)
   box:SetSize(width, height)
   return box
end

function CoreUI:CreateLabeledDropdown(
   parent, label, width, defaultText, tooltip, generatorFunc,
   point, relTo, relPoint, xOff, yOff
)
   local subtitle = parent:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   subtitle:SetHeight(self.TextHeight)
   subtitle:SetWidth(width)
   subtitle:SetPoint(point, relTo, relPoint, xOff or 0, yOff or 0)
   subtitle:SetNonSpaceWrap(true)
   subtitle:SetJustifyH("CENTER")
   subtitle:SetJustifyV("TOP")
   subtitle:SetText(label)
   self:AddToolTip(subtitle, tooltip, true)

   local dd = CreateFrame(
      "DropdownButton", nil, parent, "CrossHotbarDropdownTemplate"
   )
   dd:SetDefaultText(defaultText)
   dd:SetPoint("TOP", subtitle, "BOTTOM", 0, 0)
   dd:SetWidth(width - self.DropDownSpacing)
   if generatorFunc then
      dd:SetupMenu(generatorFunc)
   end

   return subtitle, dd
end

function CoreUI:CreateLabeledEditBox(
   parent, label, labelWidth, boxWidth, tooltip, numeric,
   point, relTo, relPoint, xOff, yOff, onFocusLost
)
   local subtitle = parent:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   subtitle:SetHeight(self.TextHeight)
   subtitle:SetWidth(labelWidth)
   subtitle:SetPoint(point, relTo, relPoint, xOff or 0, yOff or 0)
   subtitle:SetNonSpaceWrap(true)
   subtitle:SetJustifyH("LEFT")
   subtitle:SetJustifyV("TOP")
   subtitle:SetText(label)
   self:AddToolTip(subtitle, tooltip, true)

   local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
   eb:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, 0)
   eb:SetWidth(boxWidth)
   eb:SetHeight(self.EditBoxHeight)
   eb:SetMovable(false)
   eb:SetAutoFocus(false)
   eb:EnableMouse(true)
   if numeric then
      eb:SetNumeric(true)
      eb:SetJustifyH("CENTER")
   end
   if onFocusLost then
      eb:SetScript("OnEditFocusLost", onFocusLost)
   end

   return subtitle, eb
end

function CoreUI:CreateLabeledButton(
   parent, label, width, tooltip,
   point, relTo, relPoint, xOff, yOff, onClick
)
   local subtitle = parent:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   subtitle:SetHeight(self.ButtonHeight)
   subtitle:SetWidth(width)
   subtitle:SetPoint(point, relTo, relPoint, xOff or 0, yOff or 0)
   subtitle:SetNonSpaceWrap(true)
   subtitle:SetJustifyH("CENTER")
   subtitle:SetJustifyV("TOP")
   subtitle:SetText(label)
   self:AddToolTip(subtitle, tooltip, true)

   local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
   btn:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, 0)
   btn:SetHeight(self.ButtonHeight)
   btn:SetWidth(width)
   btn._chbTooltipText = tooltip
   btn._chbTooltipWrap = true
   if onClick then
      btn:SetScript("OnClick", onClick)
   end

   return subtitle, btn
end

function CoreUI:SetTabButtonSelected(btn, isSelected)
   btn:SetSelected(isSelected)
end

function CoreUI:CreateTabButton(parent, name, text, width, tooltip, onClick)
   local btn = CreateFrame("Button", name, parent, "CrossHotbarTabTemplate")
   btn.tabStyle = "underline"
   btn.baseHeight = 25
   btn.selectedHeight = 28
   btn:SetSize(width, btn.baseHeight)
   btn.Label:SetText(text)
   self:AddToolTip(btn, tooltip, true)
   if onClick then
      btn:SetScript("OnClick", onClick)
   end
   btn:SetSelected(false)
   return btn
end
