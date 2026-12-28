local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local GamePadButtonList = addon.GamePadButtonList

local GamePadBindingList = {
   { cat = nil, values = { "NONE" } },
   { cat = "CATEGORY_CONTROLLER",
     values = {
        "PAD1", "PAD2", "PAD3", "PAD4", "PAD5", "PAD6",
        "PADDRIGHT", "PADDUP", "PADDDOWN", "PADDLEFT",
        "PADLSTICK", "PADRSTICK",
        "PADLSHOULDER", "PADRSHOULDER",
        "PADLTRIGGER", "PADRTRIGGER",
        "PADFORWARD", "PADBACK", "PADSYSTEM", "PADSOCIAL",
        "PADPADDLE1", "PADPADDLE2", "PADPADDLE3", "PADPADDLE4"
   }},
   { cat = "CATEGORY_KEYBOARD",
     values = {
        "1", "2", "3", "4", "5", "6", "7", "8", "9", "0",
        "-", "=", "[", "]", "\\", "'", ",", ".", ";", "/", "`"
   }}
}

local GamePadActionMap = {
   FACER = addon.GamePadActions, FACEU = addon.GamePadActions,
   FACED = addon.GamePadActions, FACEL = addon.GamePadActions,
   DPADR = addon.GamePadActions, DPADU = addon.GamePadActions,
   DPADD = addon.GamePadActions, DPADL = addon.GamePadActions,
   STCKL = addon.GamePadActions, STCKR = addon.GamePadActions,
   SPADL = addon.GamePadModifiers, SPADR = addon.GamePadModifiers,
   TRIGL = addon.GamePadModifiers, TRIGR = addon.GamePadModifiers,
   PPADL = addon.GamePadModifiers, PPADR = addon.GamePadModifiers,
   TPADL = addon.GamePadActions, TPADR = addon.GamePadActions,
   SOCIA = addon.GamePadActions, OPTIO = addon.GamePadActions,
   SYSTM = addon.GamePadActions
}

local GamePadModifierActionMap = {
   FACER = addon.GamePadModifierActions, FACEU = addon.GamePadModifierActions,
   FACED = addon.GamePadModifierActions, FACEL = addon.GamePadModifierActions,
   DPADR = addon.GamePadModifierActions, DPADU = addon.GamePadModifierActions,
   DPADD = addon.GamePadModifierActions, DPADL = addon.GamePadModifierActions,
   STCKL = addon.GamePadModifierActions, STCKR = addon.GamePadModifierActions,
   SPADL = addon.GamePadModifierActions, SPADR = addon.GamePadModifierActions,
   TRIGL = addon.GamePadModifierActions, TRIGR = addon.GamePadModifierActions,
   PPADL = addon.GamePadModifierActions, PPADR = addon.GamePadModifierActions,
   TPADL = addon.GamePadModifierActions, TPADR = addon.GamePadModifierActions,
   SOCIA = addon.GamePadModifierActions, OPTIO = addon.GamePadModifierActions,
   SYSTM = addon.GamePadModifierActions,
}

local GamePadHotbarMap = {
   FACER = addon.HotbarActions, FACEU = addon.HotbarActions,
   FACED = addon.HotbarActions, FACEL = addon.HotbarActions,
   DPADR = addon.HotbarActions, DPADU = addon.HotbarActions,
   DPADD = addon.HotbarActions, DPADL = addon.HotbarActions,
   STCKL = addon.GamePadModifierActions, STCKR = addon.GamePadModifierActions,
   SPADL = addon.GamePadModifierActions, SPADR = addon.GamePadModifierActions,
   TRIGL = addon.GamePadModifierActions, TRIGR = addon.GamePadModifierActions,
   PPADL = addon.GamePadModifierActions, PPADR = addon.GamePadModifierActions,
   TPADL = addon.GamePadModifierActions, TPADR = addon.GamePadModifierActions,
   SOCIA = addon.GamePadModifierActions, OPTIO = addon.GamePadModifierActions,
   SYSTM = addon.GamePadModifierActions,
}

local BINDING_COL_RATIO = 0.30
local PANEL_TOP_OFFSET = 76
local PANEL_BOTTOM_PAD = 6
local PANEL_GAP = 6
local SCROLLBAR_GUTTER = 28
local HEADER_STRIP_HEIGHT = 30
local TAB_HEIGHT = 26
local TAB_SELECTED_HEIGHT = 29
local ROW_PAD_Y = 6
local ROW_HEIGHT = 32
local BIND_PAD_X = 8
local BIND_ICON_GAP = 6
local ACTION_PAD_X = 12
local ACTION_COL_GAP = 12

local TAB_SPECS = {
   { text = locale.ACTION_TAB_DEFAULT, prefix = "",      tip = locale.ACTION_TAB_DEFAULT_TOOLTIP },
   { text = locale.ACTION_TAB_SPADL,   prefix = "SPADL", tip = locale.ACTION_TAB_SPADL_TOOLTIP },
   { text = locale.ACTION_TAB_SPADR,   prefix = "SPADR", tip = locale.ACTION_TAB_SPADR_TOOLTIP },
   { text = locale.ACTION_TAB_PPADL,   prefix = "PPADL", tip = locale.ACTION_TAB_PPADL_TOOLTIP },
   { text = locale.ACTION_TAB_PPADR,   prefix = "PPADR", tip = locale.ACTION_TAB_PPADR_TOOLTIP },
}

local COLOR_MODIFIER = "|cff80d0ff"
local COLOR_MUTED    = "|cff808080"

local MODIFIER_ACTIONS = {
   LEFTHOTBAR    = true,
   RIGHTHOTBAR   = true,
   LEFTSHOULDER  = true,
   RIGHTSHOULDER = true,
   LEFTPADDLE    = true,
   RIGHTPADDLE   = true,
}

local LAYER_MODIFIER_ACTIONS = {
   LEFTSHOULDER  = true,
   RIGHTSHOULDER = true,
   LEFTPADDLE    = true,
   RIGHTPADDLE   = true,
}

local MODIFIER_TAB_ACTION = {
   SPADL = "LEFTSHOULDER",
   SPADR = "RIGHTSHOULDER",
   PPADL = "LEFTPADDLE",
   PPADR = "RIGHTPADDLE",
}

local function ActionsAvailable(button, prefix, ActionType)
   if prefix .. ActionType ~= "ACTION" then
      local act = config.PadActions[button]["ACTION"]
      if prefix ~= "" and MODIFIER_TAB_ACTION[prefix] == act then
         return false
      end
      if act == "LEFTHOTBAR" or act == "RIGHTHOTBAR" or
         act == "HOLDEXPANDED" or act == "LEFTEXPANDED" or
         act == "RIGHTEXPANDED" then
         return false
      end
   end
   return true
end

local function FormatActionLabel(button, prefix, keySuffix, value)
   if not ActionsAvailable(button, prefix, keySuffix) then
      return COLOR_MUTED .. "NONE|r"
   end
   if prefix == "" and keySuffix == "TRIGACTION" and value == "NONE" then
      local baseAction = config.PadActions[button].ACTION
      if LAYER_MODIFIER_ACTIONS[baseAction] then
         return COLOR_MODIFIER .. "MODIFIER|r"
      end
   end
   if MODIFIER_ACTIONS[value] then
      return COLOR_MODIFIER .. value .. "|r"
   end
   return value
end

local function GetSlotTooltip(button, prefix, keySuffix, value)
   if not ActionsAvailable(button, prefix, keySuffix) then
      return locale.ACTION_INACTIVE_SLOT_TOOLTIP
   end
   if prefix == "" and keySuffix == "TRIGACTION" and value == "NONE" then
      local baseAction = config.PadActions[button].ACTION
      if LAYER_MODIFIER_ACTIONS[baseAction] then
         return locale.ACTION_MODIFIER_PASSTHROUGH_TOOLTIP
      end
   end
   return nil
end

local ActionUI = {
   currentPrefix = "",
}

function ActionUI:CreateFrame()
   self.ActionFrame = CreateFrame("Frame", ADDON .. "ActionsSettings")
   self.ActionFrame.name = locale.ACTION_PAGE_TITLE
   self.ActionFrame:Hide()

   self.ActionFrame:SetScript("OnShow", function(ActionFrame)
      local leftX = cfgUI.Inset
      local totalPanelsW = ActionFrame:GetWidth() - leftX - SCROLLBAR_GUTTER
      local bindW = math.floor((totalPanelsW - PANEL_GAP) * BINDING_COL_RATIO)
      local actionW = totalPanelsW - PANEL_GAP - bindW

      cfgUI:CreatePageHeader(ActionFrame, locale.ACTION_SETTINGS_TITLE)

      local bindingRows = {}
      local actionRows  = {}
      local activeTab   = 1
      local nav
      local tabButtons

      local function OnTabChanged(tabIdx, prefix, silent)
         activeTab = tabIdx
         self.currentPrefix = prefix
         if silent then return end
         cfgUI:CloseActiveMenus()
         cfgUI:Refresh()
         if nav then
            nav:UpdateHighlight()
         end
      end

      -- Unified outer panels (fixed header strip + full-height modern border)
      local bindingOuter = self:CreateBindingPanel(ActionFrame, leftX, bindW)
      local actionOuter
      actionOuter, tabButtons = self:CreateActionPanel(
         ActionFrame, bindingOuter, actionW, OnTabChanged
      )

      local statusBtn = CreateFrame(
         "Button", nil, ActionFrame, "UIPanelButtonTemplate"
      )
      statusBtn:SetHeight(cfgUI.ButtonHeight)
      statusBtn:SetPoint("BOTTOMLEFT", bindingOuter, "TOPLEFT", 0, 3)
      statusBtn:SetPoint("BOTTOMRIGHT", bindingOuter, "TOPRIGHT", 0, 3)
      statusBtn:SetText(locale.GAMEPAD_STATUS_BUTTON)
      cfgUI:AddToolTip(statusBtn, locale.GAMEPAD_STATUS_TOOLTIP, true)
      statusBtn:SetScript("OnClick", function()
         if addon.GamePadStatusUI then
            addon.GamePadStatusUI:Show()
         end
      end)

      -- Scrollable row viewport seamlessly inside the panels below the header strip
      local scrollFrame = CreateFrame(
         "ScrollFrame", nil, ActionFrame, "UIPanelScrollFrameTemplate"
      )
      scrollFrame:SetPoint(
         "TOPLEFT", bindingOuter, "TOPLEFT", 0, -(HEADER_STRIP_HEIGHT + 1)
      )
      scrollFrame:SetPoint("BOTTOMRIGHT", actionOuter, "BOTTOMRIGHT", 0, 2)
      scrollFrame:SetFrameLevel(
         math.max(bindingOuter:GetFrameLevel(), actionOuter:GetFrameLevel()) + 2
      )

      local scrollChild = CreateFrame("Frame", nil, scrollFrame)
      scrollFrame:SetScrollChild(scrollChild)
      scrollChild:SetWidth(totalPanelsW)

      nav = cfgUI:AttachGamepadGrid(
         ActionFrame, scrollFrame, scrollChild,
         function(step)
            if not tabButtons then return end
            for offset = 1, #TAB_SPECS do
               local nextTab = ((activeTab - 1 + step * offset) % #TAB_SPECS) + 1
               if tabButtons[nextTab] and tabButtons[nextTab]:IsEnabled() then
                  tabButtons[nextTab]:Click()
                  break
               end
            end
         end
      )

      local bodyHeight = #GamePadButtonList * ROW_HEIGHT + ROW_PAD_Y * 2
      scrollChild:SetHeight(bodyHeight)

      self:CreatePadBindings(scrollChild, bindW, bindingRows)
      self:CreatePadActions(scrollChild, bindW + PANEL_GAP, actionW, actionRows)

      -- Build the navigation grid once (header status button + 3-column rows)
      nav:AddRow(statusBtn)
      for r = 1, #bindingRows do
         local pair = actionRows[r]
         if pair then
            nav:AddRow(bindingRows[r], pair[1], pair[2])
         else
            nav:AddRow(bindingRows[r])
         end
      end

      cfgUI:AddRefreshCallback(self.ActionFrame, function()
         local spadl, spadr, ppadl, ppadr = false, false, false, false
         for _, button in ipairs(GamePadButtonList) do
            local act = config.PadActions[button].ACTION
            if act == "LEFTSHOULDER"  then spadl = true end
            if act == "RIGHTSHOULDER" then spadr = true end
            if act == "LEFTPADDLE"    then ppadl = true end
            if act == "RIGHTPADDLE"   then ppadr = true end
         end

         tabButtons[2]:SetEnabled(spadl)
         tabButtons[3]:SetEnabled(spadr)
         tabButtons[4]:SetEnabled(ppadl)
         tabButtons[5]:SetEnabled(ppadr)

         if actionOuter.leftHint then
            actionOuter.leftHint:SetText(addon:GetButtonIcon("SPADL"))
         end
         if actionOuter.rightHint then
            actionOuter.rightHint:SetText(addon:GetButtonIcon("SPADR"))
         end

         -- Fall back to DEFAULT tab if the active modifier tab became disabled
         if activeTab > 1 and not tabButtons[activeTab]:IsEnabled() then
            tabButtons[1]:Click()
            return
         end

         nav:UpdateHighlight()
      end)

      ActionFrame:SetScript("OnShow", function()
         cfgUI:Refresh()
         nav:UpdateHighlight()
      end)
      cfgUI:Refresh()
      nav:UpdateHighlight()
   end)

   cfgUI:RegisterPage(self.ActionFrame, self.ActionFrame.name)
end

function ActionUI:CreateBindingPanel(parentFrame, leftX, frameWidth)
   local dropDownW = frameWidth - BIND_PAD_X * 2 - cfgUI.SymbolWidth - BIND_ICON_GAP
   local dropLeftX = BIND_PAD_X + cfgUI.SymbolWidth + BIND_ICON_GAP

   local panel = CreateFrame(
      "Frame", nil, parentFrame, "CrossHotbarInsetBoxTemplate"
   )
   panel:EnableMouse(true)
   panel:SetWidth(frameWidth)
   panel:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", leftX, -PANEL_TOP_OFFSET)
   panel:SetPoint("BOTTOMLEFT", parentFrame, "BOTTOMLEFT", leftX, PANEL_BOTTOM_PAD)

   local headerBg = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
   headerBg:SetColorTexture(0.09, 0.10, 0.13, 0.95)
   headerBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
   headerBg:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -1)
   headerBg:SetHeight(HEADER_STRIP_HEIGHT - 1)

   local headerLine = panel:CreateTexture(nil, "BORDER")
   headerLine:SetColorTexture(0.32, 0.34, 0.40, 0.65)
   headerLine:SetHeight(1)
   headerLine:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -HEADER_STRIP_HEIGHT)
   headerLine:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -HEADER_STRIP_HEIGHT)

   local buttonsubtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
   buttonsubtitle:SetPoint(
      "CENTER", panel, "TOPLEFT",
      BIND_PAD_X + cfgUI.SymbolWidth / 2, -HEADER_STRIP_HEIGHT / 2
   )
   buttonsubtitle:SetJustifyH("CENTER")
   buttonsubtitle:SetJustifyV("MIDDLE")
   buttonsubtitle:SetText(locale.ACTION_BUTTON_HEADER)

   local bindingsubtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
   bindingsubtitle:SetSize(dropDownW, HEADER_STRIP_HEIGHT)
   bindingsubtitle:SetPoint("TOPLEFT", panel, "TOPLEFT", dropLeftX, 0)
   bindingsubtitle:SetJustifyH("CENTER")
   bindingsubtitle:SetJustifyV("MIDDLE")
   bindingsubtitle:SetText(locale.ACTION_BINDING_HEADER)
   cfgUI:AddToolTip(bindingsubtitle, locale.ACTION_BINDING_TOOLTIP, true)

   return panel
end

function ActionUI:CreateActionPanel(parentFrame, anchorFrame, frameWidth, onTabChanged)
   local panel = CreateFrame(
      "Frame", ADDON .. "ActionTabFrame", parentFrame, "CrossHotbarInsetBoxTemplate"
   )
   panel:EnableMouse(true)
   panel:SetWidth(frameWidth)
   panel:SetPoint("TOPLEFT", anchorFrame, "TOPRIGHT", PANEL_GAP, 0)
   panel:SetPoint("BOTTOMLEFT", anchorFrame, "BOTTOMRIGHT", PANEL_GAP, 0)
   panel:SetBackdropBorderColor(0.95, 0.80, 0.30, 0.70)

   local headerBg = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
   headerBg:SetColorTexture(0.11, 0.10, 0.08, 0.95)
   headerBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
   headerBg:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -1)
   headerBg:SetHeight(HEADER_STRIP_HEIGHT - 1)

   local headerLine = panel:CreateTexture(nil, "BORDER")
   headerLine:SetColorTexture(0.95, 0.80, 0.30, 0.40)
   headerLine:SetHeight(1)
   headerLine:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -HEADER_STRIP_HEIGHT)
   headerLine:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -HEADER_STRIP_HEIGHT)

   local dropW = math.floor((frameWidth - ACTION_PAD_X * 2 - ACTION_COL_GAP) / 2)
   local col1LeftX = ACTION_PAD_X
   local col2LeftX = ACTION_PAD_X + dropW + ACTION_COL_GAP

   local actionsubtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
   actionsubtitle:SetSize(dropW, HEADER_STRIP_HEIGHT)
   actionsubtitle:SetPoint("TOPLEFT", panel, "TOPLEFT", col1LeftX, 0)
   actionsubtitle:SetJustifyH("CENTER")
   actionsubtitle:SetJustifyV("MIDDLE")
   actionsubtitle:SetText(locale.ACTION_ACTION_HEADER)
   cfgUI:AddToolTip(actionsubtitle, locale.ACTION_ACTION_TOOLTIP, true)

   local hotbarsubtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
   hotbarsubtitle:SetSize(dropW, HEADER_STRIP_HEIGHT)
   hotbarsubtitle:SetPoint("TOPLEFT", panel, "TOPLEFT", col2LeftX, 0)
   hotbarsubtitle:SetJustifyH("CENTER")
   hotbarsubtitle:SetJustifyV("MIDDLE")
   hotbarsubtitle:SetText(locale.ACTION_HOTBAR_HEADER)
   cfgUI:AddToolTip(hotbarsubtitle, locale.ACTION_HOTBAR_ACTION_TOOLTIP, true)

   local tabButtons = {}

   local function SelectTab(idx, silent)
      local spec = TAB_SPECS[idx]
      if not spec then return end
      for i, b in ipairs(tabButtons) do
         b:SetSelected(i == idx)
      end
      if onTabChanged then
         onTabChanged(idx, spec.prefix, silent)
      end
   end

   local leftShoulderHint = panel:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   leftShoulderHint:SetHeight(TAB_HEIGHT)
   leftShoulderHint:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 2, 1)
   leftShoulderHint:SetJustifyH("CENTER")
   leftShoulderHint:SetJustifyV("MIDDLE")
   leftShoulderHint:SetText(addon:GetButtonIcon("SPADL"))
   panel.leftHint = leftShoulderHint

   local tabWidths = {}
   local totalTabW = 0
   for idx, spec in ipairs(TAB_SPECS) do
      local btn = CreateFrame(
         "Button", panel:GetName() .. "Tab" .. idx, panel, "CrossHotbarTabTemplate"
      )
      btn.tabStyle = "attached"
      btn.baseHeight = TAB_HEIGHT
      btn.selectedHeight = TAB_SELECTED_HEIGHT
      btn:SetHeight(TAB_HEIGHT)
      btn.Label:SetText(spec.text)
      cfgUI:AddToolTip(btn, spec.tip, true)
      btn:SetScript("OnClick", function()
         SelectTab(idx)
      end)
      btn:SetFrameLevel(panel:GetFrameLevel() + 5)
      btn:SetID(idx)
      tabButtons[idx] = btn
      local naturalW = math.max(58, math.ceil(btn.Label:GetStringWidth()) + 18)
      tabWidths[idx] = naturalW
      totalTabW = totalTabW + naturalW
   end

   local tabGap = 3
   local maxTabW = frameWidth - 60 - (#TAB_SPECS - 1) * tabGap
   local scale = (totalTabW > maxTabW and totalTabW > 0) and (maxTabW / totalTabW) or 1
   for idx, btn in ipairs(tabButtons) do
      btn:SetWidth(math.floor(tabWidths[idx] * scale))
      if idx == 1 then
         btn:SetPoint("BOTTOMLEFT", leftShoulderHint, "BOTTOMRIGHT", 4, -1)
      else
         btn:SetPoint("BOTTOMLEFT", tabButtons[idx - 1], "BOTTOMRIGHT", tabGap, 0)
      end
   end

   local rightShoulderHint = panel:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   rightShoulderHint:SetHeight(TAB_HEIGHT)
   rightShoulderHint:SetPoint(
      "BOTTOMLEFT", tabButtons[#TAB_SPECS], "BOTTOMRIGHT", 4, 1
   )
   rightShoulderHint:SetJustifyH("CENTER")
   rightShoulderHint:SetJustifyV("MIDDLE")
   rightShoulderHint:SetText(addon:GetButtonIcon("SPADR"))
   panel.rightHint = rightShoulderHint

   panel:SetScript("OnShow", function()
      SelectTab(1, true)
   end)

   SelectTab(1, true)

   return panel, tabButtons
end

function ActionUI:CreatePadBindings(scrollChild, frameWidth, bindingRows)
   local DropDownWidth = frameWidth - BIND_PAD_X * 2 - cfgUI.SymbolWidth - BIND_ICON_GAP
   local dropLeftX = BIND_PAD_X + cfgUI.SymbolWidth + BIND_ICON_GAP

   local function IsBindingSelected(data)
      local button, binding = unpack(data)
      return config.PadActions[button].BIND == binding
   end

   local function SetBindingSelected(data)
      local button, binding = unpack(data)
      if binding ~= "NONE" then
         for btn, attributes in pairs(config.PadActions) do
            if btn ~= button and attributes.BIND == binding then
               config.PadActions[btn].BIND = "NONE"
               break
            end
         end
      end
      config.PadActions[button].BIND = binding
      cfgUI:Refresh(true)
   end

   local bindinganchor = nil
   for _, button in ipairs(GamePadButtonList) do
      if config.PadActions[button] then
         local function GeneratorFunction(owner, rootDescription)
            rootDescription:SetScrollMode(math.max(300, scrollChild:GetHeight() * 0.65))
            rootDescription:SetAccordion(true)
            for _, data in ipairs(GamePadBindingList) do
               if data.cat and locale:GetText(data.cat) ~= "" then
                  local title = rootDescription:CreateTitle(locale:GetText(data.cat))
                  local tiptext = locale:GetToolTip(data.cat)
                  if tiptext ~= nil then
                     title:SetTooltipText(tiptext)
                  end
               end
               for _, binding in ipairs(data.values) do
                  rootDescription:CreateRadio(
                     binding, IsBindingSelected, SetBindingSelected,
                     { button, binding }
                  )
               end
            end
         end

         local BindingDropDown = CreateFrame(
            "DropdownButton", nil, scrollChild, "CrossHotbarDropdownTemplate"
         )
         BindingDropDown:SetDefaultText("NONE")
         BindingDropDown:SetSelectedTextGetter(function()
            return config.PadActions[button].BIND
         end)
         if bindinganchor then
            BindingDropDown:SetPoint("TOP", bindinganchor, "BOTTOM", 0, 0)
         else
            BindingDropDown:SetPoint(
               "TOPLEFT", scrollChild, "TOPLEFT", dropLeftX, -ROW_PAD_Y
            )
         end
         BindingDropDown:SetSize(DropDownWidth, ROW_HEIGHT)
         BindingDropDown:SetupMenu(GeneratorFunction)

         local iconLabel = scrollChild:CreateFontString(
            nil, "ARTWORK", "GameFontNormal"
         )
         iconLabel:SetSize(cfgUI.SymbolWidth, ROW_HEIGHT)
         iconLabel:SetPoint(
            "RIGHT", BindingDropDown, "LEFT", -BIND_ICON_GAP, 0
         )
         iconLabel:SetJustifyH("CENTER")
         iconLabel:SetJustifyV("MIDDLE")
         iconLabel:SetText(addon:GetButtonIcon(button))
         iconLabel:SetScript("OnShow", function()
            iconLabel:SetText(addon:GetButtonIcon(button))
         end)

         if bindingRows then
            table.insert(bindingRows, BindingDropDown)
         end

         cfgUI:AddRefreshCallback(self.ActionFrame, function()
            BindingDropDown:GenerateMenu()
         end)

         bindinganchor = BindingDropDown
      end
   end
end

function ActionUI:CreatePadActions(scrollChild, actionOffsetX, frameWidth, actionRows)
   local dropW = math.floor((frameWidth - ACTION_PAD_X * 2 - ACTION_COL_GAP) / 2)
   local actionLeftX = actionOffsetX + ACTION_PAD_X
   local hotbarLeftX = actionOffsetX + ACTION_PAD_X + dropW + ACTION_COL_GAP

   local function MakeSelectionFuncs(keySuffix)
      local function IsSelected(data)
         local button, action = unpack(data)
         local fullKey = self.currentPrefix .. keySuffix
         return config.PadActions[button][fullKey] == action
      end
      local function SetSelected(data)
         local button, action = unpack(data)
         local fullKey = self.currentPrefix .. keySuffix
         if action ~= "NONE" then
            for btn, attributes in pairs(config.PadActions) do
               if btn ~= button and attributes[fullKey] == action then
                  config.PadActions[btn][fullKey] = "NONE"
                  break
               end
            end
         end
         config.PadActions[button][fullKey] = action
         cfgUI:Refresh(true)
      end
      return IsSelected, SetSelected
   end

   local IsActionSelected, SetActionSelected = MakeSelectionFuncs("ACTION")
   local IsHotbarSelected, SetHotbarSelected = MakeSelectionFuncs("TRIGACTION")

   local function BuildActionGenerator(button, keySuffix, isSel, setSel)
      return function(owner, rootDescription)
         local prefix = self.currentPrefix
         local mapTable
         if keySuffix == "ACTION" then
            mapTable = (prefix == "")
               and GamePadActionMap or GamePadModifierActionMap
         else
            mapTable = GamePadHotbarMap
         end

         rootDescription:SetScrollMode(math.max(300, scrollChild:GetHeight() * 0.65))
         rootDescription:SetAccordion(true)
         local lists = {{ cat = "", values = { "NONE" } }}
         if ActionsAvailable(button, prefix, keySuffix) then
            lists = mapTable[button]
         end
         for _, data in ipairs(lists) do
            if data.cat and data.cat ~= "" and locale:GetText(data.cat) ~= "" then
               local title = rootDescription:CreateTitle(locale:GetText(data.cat))
               local tiptext = locale:GetToolTip(data.cat)
               if tiptext ~= nil then
                  title:SetTooltipText(tiptext)
               end
            end
            for _, action in ipairs(data.values) do
               local label = FormatActionLabel(button, prefix, keySuffix, action)
               local radio = rootDescription:CreateRadio(
                  label, isSel, setSel, { button, action }
               )
               local tiptext = GetSlotTooltip(button, prefix, keySuffix, action)
                  or locale:GetToolTip(data.cat, action)
               if tiptext ~= nil then
                  radio:SetTooltipText(tiptext)
               end
            end
         end
      end
   end

   local actionanchor = nil
   local hotbaranchor = nil
   for _, button in ipairs(GamePadButtonList) do
      if config.PadActions[button] then
         local ActionDropDown = CreateFrame(
            "DropdownButton", nil, scrollChild, "CrossHotbarDropdownTemplate"
         )
         ActionDropDown:SetDefaultText("NONE")
         ActionDropDown:SetSelectedTextGetter(function()
            local prefix = self.currentPrefix
            local val = config.PadActions[button][prefix .. "ACTION"]
            return FormatActionLabel(button, prefix, "ACTION", val)
         end)
         if actionanchor then
            ActionDropDown:SetPoint("TOP", actionanchor, "BOTTOM", 0, 0)
         else
            ActionDropDown:SetPoint(
               "TOPLEFT", scrollChild, "TOPLEFT", actionLeftX, -ROW_PAD_Y
            )
         end
         ActionDropDown:SetSize(dropW, ROW_HEIGHT)
         ActionDropDown:SetupMenu(
            BuildActionGenerator(
               button, "ACTION", IsActionSelected, SetActionSelected
            )
         )

         local HotbarActionDropDown = CreateFrame(
            "DropdownButton", nil, scrollChild, "CrossHotbarDropdownTemplate"
         )
         HotbarActionDropDown:SetDefaultText("NONE")
         HotbarActionDropDown:SetSelectedTextGetter(function()
            local prefix = self.currentPrefix
            local val = config.PadActions[button][prefix .. "TRIGACTION"]
            return FormatActionLabel(button, prefix, "TRIGACTION", val)
         end)
         if hotbaranchor then
            HotbarActionDropDown:SetPoint("TOP", hotbaranchor, "BOTTOM", 0, 0)
         else
            HotbarActionDropDown:SetPoint(
               "TOPLEFT", scrollChild, "TOPLEFT", hotbarLeftX, -ROW_PAD_Y
            )
         end
         HotbarActionDropDown:SetSize(dropW, ROW_HEIGHT)
         HotbarActionDropDown:SetupMenu(
            BuildActionGenerator(
               button, "TRIGACTION", IsHotbarSelected, SetHotbarSelected
            )
         )

         if actionRows then
            table.insert(actionRows, { ActionDropDown, HotbarActionDropDown })
         end

         cfgUI:AddRefreshCallback(self.ActionFrame, function()
            local prefix = self.currentPrefix
            if not ActionsAvailable(button, prefix, "ACTION") then
               config.PadActions[button][prefix .. "ACTION"] = "NONE"
            end
            if not ActionsAvailable(button, prefix, "TRIGACTION") then
               config.PadActions[button][prefix .. "TRIGACTION"] = "NONE"
            end
            ActionDropDown:GenerateMenu()
            HotbarActionDropDown:GenerateMenu()
         end)

         actionanchor = ActionDropDown
         hotbaranchor = HotbarActionDropDown
      end
   end
end

ActionUI:CreateFrame()
addon.ActionUI = ActionUI
