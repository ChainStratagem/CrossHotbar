local ADDON, addon = ...
local CoreUI = addon.CoreUI

-------------------------------------------------------------------------------
-- Reusable UI Builders
-------------------------------------------------------------------------------

function CoreUI:CreateSectionHeader(
   parent, text, width, point, relTo, relPoint, xOff, yOff
)
   local header = parent:CreateFontString(
      nil, "ARTWORK", "GameFontHighlightLarge"
   )
   header:SetHeight(self.TextHeight)
   header:SetWidth(width)
   header:SetPoint(point, relTo, relPoint, xOff or 0, yOff or 0)
   header:SetJustifyH("LEFT")
   header:SetJustifyV("TOP")
   header:SetText(text)
   return header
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
   if not btn:IsEnabled() then
      btn:SetBackdropColor(0.08, 0.08, 0.08, 0.7)
      btn:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.6)
      btn.label:SetTextColor(0.45, 0.45, 0.45)
      btn:SetHeight(24)
   elseif isSelected then
      btn:SetBackdropColor(0.16, 0.14, 0.08, 1)
      btn:SetBackdropBorderColor(1, 0.82, 0, 1)
      btn.label:SetTextColor(1, 0.85, 0.1)
      btn:SetHeight(28)
   else
      btn:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
      btn:SetBackdropBorderColor(0.55, 0.55, 0.55, 0.9)
      btn.label:SetTextColor(0.8, 0.8, 0.8)
      btn:SetHeight(24)
   end
end

function CoreUI:CreateTabButton(parent, name, text, width, tooltip, onClick)
   local btn = CreateFrame("Button", name, parent, "BackdropTemplate")
   btn:SetSize(width, 24)
   btn:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 12,
      insets = { left = 2, right = 2, top = 2, bottom = 0 }
   })

   local bottomCover = btn:CreateTexture(nil, "OVERLAY")
   bottomCover:SetColorTexture(0.12, 0.11, 0.08, 1)
   bottomCover:SetHeight(4)
   bottomCover:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 3, 0)
   bottomCover:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 0)

   local label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
   label:SetPoint("CENTER", 0, 1)
   label:SetText(text)
   btn.label = label

   btn:SetHighlightTexture(
      "Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD"
   )
   self:AddToolTip(btn, tooltip, true)

   if onClick then
      btn:SetScript("OnClick", onClick)
   end
   btn:HookScript("OnEnable", function(selfBtn)
      CoreUI:SetTabButtonSelected(selfBtn, selfBtn.isSelected)
   end)
   btn:HookScript("OnDisable", function(selfBtn)
      CoreUI:SetTabButtonSelected(selfBtn, false)
   end)

   self:SetTabButtonSelected(btn, false)
   return btn
end
