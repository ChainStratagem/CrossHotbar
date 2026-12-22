local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local HotbarUI = {}

function HotbarUI:CreateFrame()
   self.HotbarFrame = CreateFrame("Frame", ADDON .. "HotbarsSettings")
   self.HotbarFrame.name = locale.HOTBAR_PAGE_TITLE
   self.HotbarFrame:Hide()

   self.HotbarFrame:SetScript("OnShow", function(HotbarFrame)
      local scrollFrame = CreateFrame(
         "ScrollFrame", nil, HotbarFrame, "UIPanelScrollFrameTemplate"
      )
      scrollFrame:SetPoint("TOPLEFT", 3, -4)
      scrollFrame:SetPoint("BOTTOMRIGHT", -27, 4)

      local scrollChild = CreateFrame("Frame", nil, scrollFrame)
      scrollFrame:SetScrollChild(scrollChild)
      scrollChild:SetWidth(HotbarFrame:GetWidth() - cfgUI.Inset)
      scrollChild:SetHeight(1)

      local title = cfgUI:CreatePageHeader(scrollChild, locale.HOTBAR_SETTINGS_TITLE)

      local nav = cfgUI:AttachGamepadGrid(
         HotbarFrame, scrollFrame, scrollChild
      )
      self:CreateHotbarSettings(scrollChild, title, nav)

      HotbarFrame:SetScript("OnShow", function()
         cfgUI:Refresh()
         nav:UpdateHighlight()
      end)
      cfgUI:Refresh()
      nav:UpdateHighlight()
   end)

   cfgUI:RegisterPage(self.HotbarFrame, self.HotbarFrame.name)
end

function HotbarUI:CreateHotbarSettings(configFrame, anchorFrame, nav)
   local DropDownWidth = (configFrame:GetWidth() - 2 * cfgUI.Inset) / 2
   local EditBoxWidth  = 2 * DropDownWidth - cfgUI.DropDownSpacing

   local function ListGenerator(listSource, labelTable, getKey, setKey)
      return function(owner, rootDescription)
         for _, data in ipairs(listSource) do
            if locale:GetText(data.cat) ~= "" then
               rootDescription:CreateTitle(locale:GetText(data.cat))
            end
            for _, val in ipairs(data.values) do
               local radio = rootDescription:CreateRadio(
                  labelTable[val],
                  function(v) return config.Hotbar[getKey] == v end,
                  function(v)
                     config.Hotbar[setKey] = v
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

   local function PageGenerator(cfgKey)
      return function(owner, rootDescription)
         rootDescription:CreateTitle(locale.HOTBAR_PAGE_DROPDOWN_TITLE)
         for _, p in ipairs(addon.ValidActionPages) do
            local label = addon.GetActionPageUsageLabel
               and addon:GetActionPageUsageLabel(p)
               or string.format(locale.HOTBAR_PAGE_OPTION_FORMAT, p)
            rootDescription:CreateRadio(
               label,
               function(val) return config.Hotbar[cfgKey] == val end,
               function(val)
                  config.Hotbar[cfgKey] = val
                  cfgUI:Refresh(true)
               end,
               p
            )
         end
      end
   end

   local function PrefixFocusLost(prefixKey, indexKey)
      return function(self)
         local page_prefix = self:GetText()
         if page_prefix ~= config.Hotbar[prefixKey] then
            local expr = page_prefix .. config.Hotbar[indexKey]
            local result = SecureCmdOptionParse(expr)
            if result ~= nil and tonumber(result) ~= nil then
               print(string.format(locale.CHAT_CONDITIONAL_SET, page_prefix))
               config.Hotbar[prefixKey] = page_prefix
               cfgUI:Refresh(true)
            else
               print(
                  string.format(
                     locale.CHAT_CONDITIONAL_INVALID,
                     expr, tostring(result)
                  )
               )
               self:SetText(config.Hotbar[prefixKey])
            end
         end
      end
   end

   -- Features section
   local featuresHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.HOTBAR_SECTION_FEATURES, DropDownWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local ddaaSub, DDAADropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_LAYOUT_LABEL, DropDownWidth,
      locale.HOTBAR_LAYOUT_DEFAULT, locale.HOTBAR_LAYOUT_TOOLTIP,
      ListGenerator(
         addon.HotbarDDAATypes, locale.HOTBAR_LAYOUT_LABELS, "DDAAType", "DDAAType"
      ),
      "TOPLEFT", featuresHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local _, HKeyDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_HOTKEY_TYPE_LABEL, DropDownWidth,
      locale.HOTBAR_HOTKEY_TYPE_DEFAULT, locale.HOTBAR_HOTKEY_TYPE_TOOLTIP,
      ListGenerator(
         addon.HotbarHKEYTypes, locale.HOTBAR_HOTKEY_TYPE_LABELS, "HKEYType", "HKEYType"
      ),
      "TOPLEFT", ddaaSub, "TOPRIGHT", 0, 0
   )

   local wxhbSub, WXHBDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_EXPANDED_TYPE_LABEL, DropDownWidth,
      locale.HOTBAR_EXPANDED_TYPE_DEFAULT, locale.HOTBAR_EXPANDED_TYPE_TOOLTIP,
      ListGenerator(
         addon.HotbarWXHBTypes, locale.HOTBAR_EXPANDED_TYPE_LABELS, "WXHBType", "WXHBType"
      ),
      "TOPLEFT", DDAADropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, DCLKDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_DOUBLE_CLICK_LABEL, DropDownWidth,
      locale.HOTBAR_DOUBLE_CLICK_DEFAULT, locale.HOTBAR_DOUBLE_CLICK_TOOLTIP,
      ListGenerator(
         addon.HotbarDCLKTypes, locale.HOTBAR_DOUBLE_CLICK_LABELS, "DCLKType", "DCLKType"
      ),
      "TOPLEFT", wxhbSub, "TOPRIGHT", 0, 0
   )

   local condLayoutSub, CondLayoutDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_COND_LAYOUT_LABEL, DropDownWidth,
      locale.HOTBAR_COND_LAYOUT_DEFAULT, locale.HOTBAR_COND_LAYOUT_TOOLTIP,
      ListGenerator(
         addon.HotbarCondLayoutTypes, locale.HOTBAR_COND_LAYOUT_LABELS, "CondLayoutType", "CondLayoutType"
      ),
      "TOPLEFT", WXHBDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, WXHBSizeDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_WXHB_SIZE_LABEL, DropDownWidth,
      locale.HOTBAR_WXHB_SIZE_DEFAULT, locale.HOTBAR_WXHB_SIZE_TOOLTIP,
      ListGenerator(
         addon.HotbarWXHBSizeTypes, locale.HOTBAR_WXHB_SIZE_LABELS, "WXHBSize", "WXHBSize"
      ),
      "TOPLEFT", condLayoutSub, "TOPRIGHT", 0, 0
   )

   -- Action Bar Slots section (global across presets)
   local ActionSlots = addon.ActionSlots
   local SlotBankDropDown
   local pageAnchor = CondLayoutDropDown
   local pageAnchorX = -cfgUI.DropDownSpacing / 2
   local pageAnchorY = -cfgUI.ConfigSpacing
   if ActionSlots and ActionSlots.IsGamepadPoolAvailable() then
      local slotsHeader = cfgUI:CreateSectionHeader(
         configFrame, locale.HOTBAR_SECTION_SLOTS, DropDownWidth,
         "TOPLEFT", CondLayoutDropDown, "BOTTOMLEFT",
         -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
      )

      local function SlotBankGenerator(owner, rootDescription)
         for _, data in ipairs(addon.HotbarSlotBanks) do
            if locale:GetText(data.cat) ~= "" then
               rootDescription:CreateTitle(locale:GetText(data.cat))
            end
            for _, val in ipairs(data.values) do
               local radio = rootDescription:CreateRadio(
                  locale.HOTBAR_SLOT_BANK_LABELS[val],
                  function(v) return ActionSlots.GetMode() == v end,
                  function(v)
                     local curBank = ActionSlots.GetEffectiveBank()
                     local nextBank = ActionSlots.GetEffectiveBank(v)
                     if nextBank ~= curBank
                        and ActionSlots.CountPopulatedActions(nextBank, config.Hotbar) == 0
                     then
                        SlotBankDropDown:GenerateMenu()
                        local msg = (nextBank == ActionSlots.BANK_GAMEPAD)
                           and locale.HOTBAR_SLOT_BANK_CONFIRM_GP
                           or locale.HOTBAR_SLOT_BANK_CONFIRM_MKB
                        addon.CoreUI:ConfirmDialog(msg, function()
                           ActionSlots.SetMode(v)
                        end, locale.COMMON_SWITCH)
                     else
                        ActionSlots.SetMode(v)
                     end
                  end,
                  val
               )
               local tiptext = locale:GetToolTip(data.cat, val)
               if tiptext ~= nil then
                  radio:SetTooltip(function(tooltip, elementDescription)
                     local label = elementDescription
                        and elementDescription.text or locale.HOTBAR_SLOT_BANK_LABELS[val]
                     GameTooltip_SetTitle(tooltip, label)
                     GameTooltip_AddNormalLine(tooltip, tiptext)
                  end)
               end
            end
         end
      end

      _, SlotBankDropDown = cfgUI:CreateLabeledDropdown(
         configFrame, locale.HOTBAR_SLOT_BANK_LABEL, DropDownWidth,
         locale.HOTBAR_SLOT_BANK_DEFAULT, locale.HOTBAR_SLOT_BANK_TOOLTIP,
         SlotBankGenerator,
         "TOPLEFT", slotsHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
      )

      local callout = cfgUI:CreateCalloutBox(
         configFrame, DropDownWidth - cfgUI.DropDownSpacing,
         locale.HOTBAR_SLOT_BANK_NOTE,
         "LEFT", SlotBankDropDown, "RIGHT", 16, 0
      )

      local extraBottom = math.max(0, math.ceil((callout:GetHeight() - 26) / 2))
      pageAnchor = SlotBankDropDown
      pageAnchorX = -cfgUI.DropDownSpacing / 2
      pageAnchorY = -(cfgUI.ConfigSpacing + extraBottom)
   end

   -- Action Pages section
   local pageHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.HOTBAR_SECTION_ACTIONPAGE, DropDownWidth,
      "TOPLEFT", pageAnchor, "BOTTOMLEFT",
      pageAnchorX, pageAnchorY
   )

   local lpageSub, LPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_LEFT_PAGE_LABEL, DropDownWidth,
      locale.HOTBAR_PAGE_DROPDOWN_TITLE, locale.HOTBAR_PAGE_INDEX_TOOLTIP,
      PageGenerator("LPageIndex"),
      "TOPLEFT", pageHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local _, RPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_RIGHT_PAGE_LABEL, DropDownWidth,
      locale.HOTBAR_PAGE_DROPDOWN_TITLE, locale.HOTBAR_PAGE_INDEX_TOOLTIP,
      PageGenerator("RPageIndex"),
      "TOPLEFT", lpageSub, "TOPRIGHT", 0, 0
   )

   local lrpageSub, LRPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_LR_PAGE_LABEL, DropDownWidth,
      locale.HOTBAR_PAGE_DROPDOWN_TITLE, locale.HOTBAR_PAGE_INDEX_BACKBAR_TOOLTIP,
      PageGenerator("LRPageIndex"),
      "TOPLEFT", LPageDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, RLPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.HOTBAR_RL_PAGE_LABEL, DropDownWidth,
      locale.HOTBAR_PAGE_DROPDOWN_TITLE, locale.HOTBAR_PAGE_INDEX_BACKBAR_TOOLTIP,
      PageGenerator("RLPageIndex"),
      "TOPLEFT", lrpageSub, "TOPRIGHT", 0, 0
   )

   -- Conditional Paging section
   local condHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.HOTBAR_SECTION_CONDITIONALS, DropDownWidth,
      "TOPLEFT", LRPageDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, lhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.HOTBAR_LEFT_PREFIX_LABEL, DropDownWidth, EditBoxWidth,
      locale.HOTBAR_PAGE_PREFIX_TOOLTIP, false,
      "TOPLEFT", condHeader, "BOTTOMLEFT", cfgUI.Inset, -cfgUI.ConfigSpacing,
      PrefixFocusLost("LPagePrefix", "LPageIndex")
   )

   local _, rhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.HOTBAR_RIGHT_PREFIX_LABEL, DropDownWidth, EditBoxWidth,
      locale.HOTBAR_PAGE_PREFIX_TOOLTIP, false,
      "TOPLEFT", lhotbareditbox, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing,
      PrefixFocusLost("RPagePrefix", "RPageIndex")
   )

   local _, lrhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.HOTBAR_LR_PREFIX_LABEL,
      DropDownWidth, EditBoxWidth,
      locale.HOTBAR_PAGE_PREFIX_TOOLTIP, false,
      "TOPLEFT", rhotbareditbox, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing,
      PrefixFocusLost("LRPagePrefix", "LRPageIndex")
   )

   local _, rlhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.HOTBAR_RL_PREFIX_LABEL,
      DropDownWidth, EditBoxWidth,
      locale.HOTBAR_PAGE_PREFIX_TOOLTIP, false,
      "TOPLEFT", lrhotbareditbox, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing,
      PrefixFocusLost("RLPagePrefix", "RLPageIndex")
   )

   lhotbareditbox:SetText(config.Hotbar.LPagePrefix)
   rhotbareditbox:SetText(config.Hotbar.RPagePrefix)
   lrhotbareditbox:SetText(config.Hotbar.LRPagePrefix)
   rlhotbareditbox:SetText(config.Hotbar.RLPagePrefix)

   nav:AddRow(DDAADropDown, HKeyDropDown)
   nav:AddRow(WXHBDropDown, DCLKDropDown)
   nav:AddRow(CondLayoutDropDown, WXHBSizeDropDown)
   if SlotBankDropDown then
      nav:AddRow(SlotBankDropDown)
   end
   nav:AddRow(LPageDropDown, RPageDropDown)
   nav:AddRow(LRPageDropDown, RLPageDropDown)
   nav:AddRow(lhotbareditbox)
   nav:AddRow(rhotbareditbox)
   nav:AddRow(lrhotbareditbox)
   nav:AddRow(rlhotbareditbox)

   cfgUI:AddRefreshCallback(self.HotbarFrame, function()
      HKeyDropDown:GenerateMenu()
      WXHBDropDown:GenerateMenu()
      DCLKDropDown:GenerateMenu()
      CondLayoutDropDown:GenerateMenu()
      WXHBSizeDropDown:GenerateMenu()
      DDAADropDown:GenerateMenu()
      if SlotBankDropDown then
         SlotBankDropDown:GenerateMenu()
      end
      LPageDropDown:GenerateMenu()
      RPageDropDown:GenerateMenu()
      LRPageDropDown:GenerateMenu()
      RLPageDropDown:GenerateMenu()
      lhotbareditbox:SetText(config.Hotbar.LPagePrefix)
      rhotbareditbox:SetText(config.Hotbar.RPagePrefix)
      lrhotbareditbox:SetText(config.Hotbar.LRPagePrefix)
      rlhotbareditbox:SetText(config.Hotbar.RLPagePrefix)
   end)

   return rlhotbareditbox
end

HotbarUI:CreateFrame()
addon.HotbarUI = HotbarUI
