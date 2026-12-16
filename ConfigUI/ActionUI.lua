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
      local scrollFrame = CreateFrame(
         "ScrollFrame", nil, ActionFrame, "UIPanelScrollFrameTemplate"
      )
      scrollFrame:SetPoint("TOPLEFT", 3, -4)
      scrollFrame:SetPoint("BOTTOMRIGHT", -27, 4)

      local scrollChild = CreateFrame("Frame", nil, scrollFrame)
      scrollFrame:SetScrollChild(scrollChild)
      scrollChild:SetWidth(ActionFrame:GetWidth() - cfgUI.Inset)
      scrollChild:SetHeight(1)

      local title = scrollChild:CreateFontString(
         nil, "ARTWORK", "GameFontHighlightHuge"
      )
      title:SetPoint("TOPLEFT", cfgUI.Inset, -cfgUI.Inset)
      title:SetText(locale.ACTION_SETTINGS_TITLE)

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

      local anchor = self:CreatePadBindings(scrollChild, title, bindingRows)

      local tabframe
      tabframe, tabButtons = self:CreateTabFrame(
         scrollChild, anchor, OnTabChanged
      )

      -- Single shared set of 42 action dropdowns reused across all 5 tabs
      self:CreatePadActions(tabframe, tabframe, actionRows)

      -- Build the 3-column navigation grid once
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
         
         if tabframe.leftHint then
            tabframe.leftHint:SetText(addon:GetButtonIcon("SPADL"))
         end
         if tabframe.rightHint then
            tabframe.rightHint:SetText(addon:GetButtonIcon("SPADR"))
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

function ActionUI:CreateTabFrame(configFrame, anchorFrame, onTabChanged)
   local tabframe = CreateFrame(
      "Frame", ADDON .. "ActionTabFrame", configFrame, "BackdropTemplate"
   )
   tabframe:EnableMouse(true)
   tabframe:SetHeight(anchorFrame:GetHeight())
   tabframe:SetWidth((configFrame:GetWidth() - 2 * cfgUI.Inset) * (1 - BINDING_COL_RATIO))
   tabframe:SetPoint("TOPLEFT", anchorFrame, "TOPRIGHT", 0, 0)
   tabframe:SetBackdrop({
      bgFile = "Interface/DialogFrame/UI-DialogBox-Background",
      edgeFile = "Interface/DialogFrame/UI-DialogBox-Gold-Border",
      tile = false, tileEdge = false, tileSize = 0, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 }
   })

   local tabButtons = {}

   local function SelectTab(idx, silent)
      local spec = TAB_SPECS[idx]
      if not spec then return end
      for i, b in ipairs(tabButtons) do
         local selected = (i == idx)
         b.isSelected = selected
         cfgUI:SetTabButtonSelected(b, selected)
      end
      if onTabChanged then
         onTabChanged(idx, spec.prefix, silent)
      end
   end

   local leftShoulderHint = tabframe:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   leftShoulderHint:SetHeight(24)
   leftShoulderHint:SetPoint("BOTTOMLEFT", tabframe, "TOPLEFT", 4, 0)
   leftShoulderHint:SetJustifyH("CENTER")
   leftShoulderHint:SetJustifyV("MIDDLE")
   leftShoulderHint:SetText(addon:GetButtonIcon("SPADL"))
   tabframe.leftHint = leftShoulderHint

   local tabWidths = {}
   local totalTabW = 0
   for idx, spec in ipairs(TAB_SPECS) do
      local btn = cfgUI:CreateTabButton(
         tabframe, tabframe:GetName() .. "Tab" .. idx,
         spec.text, cfgUI.TabWidth, spec.tip,
         function()
            SelectTab(idx)
         end
      )
      btn:SetFrameLevel(tabframe:GetFrameLevel() + 5)
      btn:SetID(idx)
      tabButtons[idx] = btn
      local naturalW = math.max(52, math.ceil(btn.label:GetStringWidth()) + 14)
      tabWidths[idx] = naturalW
      totalTabW = totalTabW + naturalW
   end

   local tabGap = 1
   local maxTabW = tabframe:GetWidth() - 56 - (#TAB_SPECS - 1) * tabGap
   local scale = (totalTabW > maxTabW and totalTabW > 0) and (maxTabW / totalTabW) or 1
   for idx, btn in ipairs(tabButtons) do
      btn:SetWidth(math.floor(tabWidths[idx] * scale))
      if idx == 1 then
         btn:SetPoint(
            "BOTTOMLEFT", leftShoulderHint, "BOTTOMRIGHT", 2, -3
         )
      else
         btn:SetPoint("BOTTOMLEFT", tabButtons[idx - 1], "BOTTOMRIGHT", tabGap, 0)
      end
   end

   local rightShoulderHint = tabframe:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   rightShoulderHint:SetHeight(24)
   rightShoulderHint:SetPoint(
      "BOTTOMLEFT", tabButtons[#TAB_SPECS], "BOTTOMRIGHT", 2, 3
   )
   rightShoulderHint:SetJustifyH("CENTER")
   rightShoulderHint:SetJustifyV("MIDDLE")
   rightShoulderHint:SetText(addon:GetButtonIcon("SPADR"))
   tabframe.rightHint = rightShoulderHint

   tabframe:SetScript("OnShow", function()
      SelectTab(1, true)
   end)

   SelectTab(1, true)

   return tabframe, tabButtons
end

function ActionUI:CreatePadBindings(configFrame, anchorFrame, bindingRows)
   local frameWidth = (configFrame:GetWidth() - 2 * cfgUI.Inset) * BINDING_COL_RATIO
   local iconGap = 6
   local DropDownWidth = frameWidth - cfgUI.SymbolWidth - iconGap - 2 * cfgUI.Inset

   local bindingframe = CreateFrame(
      "Frame", nil, configFrame, "BackdropTemplate"
   )
   bindingframe:EnableMouse(true)
   bindingframe:SetHeight(
      #GamePadButtonList * 32 + 2 * cfgUI.TextHeight + cfgUI.ConfigSpacing
   )
   bindingframe:SetWidth(frameWidth)
   bindingframe:SetBackdropColor(0, 0, 1, .5)
   bindingframe:SetPoint(
      "TOPLEFT", anchorFrame, "BOTTOMLEFT",
      0, -cfgUI.ConfigSpacing - anchorFrame:GetHeight()
   )
   bindingframe:SetBackdrop({
      bgFile = "Interface/DialogFrame/UI-DialogBox-Background",
      edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
      tile = false, tileEdge = false, tileSize = 0, edgeSize = 16,
      insets = { left = 0, right = 0, top = 0, bottom = 0 }
   })

   local buttonsubtitle = bindingframe:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   buttonsubtitle:SetSize(
      cfgUI.SymbolWidth + cfgUI.Inset, cfgUI.TextHeight
   )
   buttonsubtitle:SetPoint(
      "TOPLEFT", bindingframe, "TOPLEFT", cfgUI.Inset / 2, -cfgUI.ConfigSpacing
   )
   buttonsubtitle:SetJustifyH("CENTER")
   buttonsubtitle:SetJustifyV("TOP")
   buttonsubtitle:SetText(locale.ACTION_BUTTON_HEADER)

   local bindingsubtitle = bindingframe:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   bindingsubtitle:SetSize(DropDownWidth, cfgUI.TextHeight)
   bindingsubtitle:SetPoint(
      "TOPLEFT", bindingframe, "TOPLEFT",
      cfgUI.Inset + cfgUI.SymbolWidth + iconGap, -cfgUI.ConfigSpacing
   )
   bindingsubtitle:SetJustifyH("CENTER")
   bindingsubtitle:SetJustifyV("TOP")
   bindingsubtitle:SetText(locale.ACTION_BINDING_HEADER)
   cfgUI:AddToolTip(bindingsubtitle, locale.ACTION_BINDING_TOOLTIP, true)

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

   local buttoninset = cfgUI.Inset
   local buttonanchor = buttonsubtitle
   local bindinganchor = bindingsubtitle
   for _, button in ipairs(GamePadButtonList) do
      if config.PadActions[button] then
         local function GeneratorFunction(owner, rootDescription)
            rootDescription:SetScrollMode(bindingframe:GetHeight() * 0.75)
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
            "DropdownButton", nil, bindingframe, "CrossHotbarDropdownTemplate"
         )
         BindingDropDown:SetDefaultText("NONE")
         BindingDropDown:SetSelectedTextGetter(function()
            return config.PadActions[button].BIND
         end)
         BindingDropDown:SetPoint("TOP", bindinganchor, "BOTTOM", 0, 0)
         BindingDropDown:SetSize(DropDownWidth, 32)
         BindingDropDown:SetupMenu(GeneratorFunction)

         local iconLabel = bindingframe:CreateFontString(
            nil, "ARTWORK", "GameFontNormal"
         )
         iconLabel:SetSize(cfgUI.SymbolWidth, 32)
         iconLabel:SetPoint(
            "RIGHT", BindingDropDown, "LEFT", -iconGap, 0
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

   return bindingframe
end

function ActionUI:CreatePadActions(configFrame, anchorFrame, actionRows)
   local DropDownWidth = configFrame:GetWidth() / 2 - cfgUI.DropDownSpacing

   local actionsubtitle = configFrame:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   actionsubtitle:SetSize(DropDownWidth, cfgUI.TextHeight)
   actionsubtitle:SetPoint(
      "TOPLEFT", anchorFrame, "TOPLEFT", cfgUI.Inset, -cfgUI.ConfigSpacing
   )
   actionsubtitle:SetJustifyH("CENTER")
   actionsubtitle:SetJustifyV("TOP")
   actionsubtitle:SetText(locale.ACTION_ACTION_HEADER)
   cfgUI:AddToolTip(actionsubtitle, locale.ACTION_ACTION_TOOLTIP, true)

   local hotbarsubtitle = configFrame:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   hotbarsubtitle:SetSize(DropDownWidth, cfgUI.TextHeight)
   hotbarsubtitle:SetPoint("TOPLEFT", actionsubtitle, "TOPRIGHT", 0, 0)
   hotbarsubtitle:SetJustifyH("CENTER")
   hotbarsubtitle:SetJustifyV("TOP")
   hotbarsubtitle:SetText(locale.ACTION_HOTBAR_HEADER)
   cfgUI:AddToolTip(hotbarsubtitle, locale.ACTION_HOTBAR_ACTION_TOOLTIP, true)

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

         rootDescription:SetScrollMode(configFrame:GetHeight() * 0.75)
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

   local actionanchor = actionsubtitle
   local hotbaranchor = hotbarsubtitle
   for _, button in ipairs(GamePadButtonList) do
      if config.PadActions[button] then
         local ActionDropDown = CreateFrame(
            "DropdownButton", nil, configFrame, "CrossHotbarDropdownTemplate"
         )
         ActionDropDown:SetDefaultText("NONE")
         ActionDropDown:SetSelectedTextGetter(function()
            local prefix = self.currentPrefix
            local val = config.PadActions[button][prefix .. "ACTION"]
            return FormatActionLabel(button, prefix, "ACTION", val)
         end)
         ActionDropDown:SetPoint("TOP", actionanchor, "BOTTOM", 0, 0)
         ActionDropDown:SetSize(DropDownWidth - cfgUI.DropDownSpacing, 32)
         ActionDropDown:SetupMenu(
            BuildActionGenerator(
               button, "ACTION", IsActionSelected, SetActionSelected
            )
         )

         local HotbarActionDropDown = CreateFrame(
            "DropdownButton", nil, configFrame, "CrossHotbarDropdownTemplate"
         )
         HotbarActionDropDown:SetDefaultText("NONE")
         HotbarActionDropDown:SetSelectedTextGetter(function()
            local prefix = self.currentPrefix
            local val = config.PadActions[button][prefix .. "TRIGACTION"]
            return FormatActionLabel(button, prefix, "TRIGACTION", val)
         end)
         HotbarActionDropDown:SetPoint("TOP", hotbaranchor, "BOTTOM", 0, 0)
         HotbarActionDropDown:SetSize(
            DropDownWidth - cfgUI.DropDownSpacing, 32
         )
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
