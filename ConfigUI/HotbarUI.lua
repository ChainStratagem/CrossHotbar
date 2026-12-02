local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local HotbarUI = {}

function HotbarUI:CreateFrame()
   self.HotbarFrame = CreateFrame("Frame", ADDON .. "HotbarsSettings")
   self.HotbarFrame.name = "Hotbars"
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

      local title = scrollChild:CreateFontString(
         nil, "ARTWORK", "GameFontHighlightHuge"
      )
      title:SetPoint("TOPLEFT", cfgUI.Inset, -cfgUI.Inset)
      title:SetText("Hotbar Settings")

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
         rootDescription:CreateTitle("Action pages")
         for i = 1, 10 do
            rootDescription:CreateRadio(
               "ActionPage " .. i,
               function(p) return config.Hotbar[cfgKey] == p end,
               function(p)
                  config.Hotbar[cfgKey] = p
                  cfgUI:Refresh(true)
               end,
               i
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
               print("Setting conditional: " .. page_prefix)
               config.Hotbar[prefixKey] = page_prefix
               cfgUI:Refresh(true)
            else
               print(
                  "|cffffff00Not setting conditional: "
                  .. expr
                  .. " Returned a non number ["
                  .. tostring(result)
                  .. "] conditional not set.|r"
               )
               self:SetText(config.Hotbar[prefixKey])
            end
         end
      end
   end

   -- Features section
   local featuresHeader = cfgUI:CreateSectionHeader(
      configFrame, "Features", DropDownWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local ddaaSub, DDAADropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Hotbar Layout", DropDownWidth,
      "Layout Types", locale.dadaTypeToolTip,
      ListGenerator(
         addon.HotbarDDAATypes, locale.ddaatypestr, "DDAAType", "DDAAType"
      ),
      "TOPLEFT", featuresHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local _, HKeyDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "HotKey Type", DropDownWidth,
      "Hotkey Type", locale.hotkeyTypeToolTip,
      ListGenerator(
         addon.HotbarHKEYTypes, locale.hkeytypestr, "HKEYType", "HKEYType"
      ),
      "TOPLEFT", ddaaSub, "TOPRIGHT", 0, 0
   )

   local wxhbSub, WXHBDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Expanded Type", DropDownWidth,
      "Expand Types", locale.expandedTypeToolTip,
      ListGenerator(
         addon.HotbarWXHBTypes, locale.wxhbtypestr, "WXHBType", "WXHBType"
      ),
      "TOPLEFT", DDAADropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, DCLKDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Expanded Double Click", DropDownWidth,
      "Expanded Types", locale.dclkTypeToolTip,
      ListGenerator(
         addon.HotbarDCLKTypes, locale.dclktypestr, "DCLKType", "DCLKType"
      ),
      "TOPLEFT", wxhbSub, "TOPRIGHT", 0, 0
   )

   -- ActionPage section
   local pageHeader = cfgUI:CreateSectionHeader(
      configFrame, "ActionPage", DropDownWidth,
      "TOPLEFT", WXHBDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local lpageSub, LPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Left Hotbar ActionPage", DropDownWidth,
      "Action pages", locale.pageIndexToolTip,
      PageGenerator("LPageIndex"),
      "TOPLEFT", pageHeader, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local _, RPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Right Hotbar ActionPage", DropDownWidth,
      "Action pages", locale.pageIndexToolTip,
      PageGenerator("RPageIndex"),
      "TOPLEFT", lpageSub, "TOPRIGHT", 0, 0
   )

   local lrpageSub, LRPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Left Right Hotbar ActionPage", DropDownWidth,
      "Action pages", locale.pageIndexBackbarToolTip,
      PageGenerator("LRPageIndex"),
      "TOPLEFT", LPageDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )

   local _, RLPageDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, "Right Left Hotbar ActionPage", DropDownWidth,
      "Action pages", locale.pageIndexBackbarToolTip,
      PageGenerator("RLPageIndex"),
      "TOPLEFT", lrpageSub, "TOPRIGHT", 0, 0
   )

   -- Conditionals section
   local condHeader = cfgUI:CreateSectionHeader(
      configFrame, "Conditionals", DropDownWidth,
      "TOPLEFT", RLPageDropDown, "BOTTOMLEFT",
      -(DropDownWidth + cfgUI.DropDownSpacing / 2), -cfgUI.ConfigSpacing
   )

   local _, lhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Left hotbar page prefix", DropDownWidth, EditBoxWidth,
      locale.pagePrefixToolTip, false,
      "TOPLEFT", condHeader, "BOTTOMLEFT", cfgUI.Inset, -cfgUI.ConfigSpacing,
      PrefixFocusLost("LPagePrefix", "LPageIndex")
   )

   local _, rhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Right hotbar page prefix", DropDownWidth, EditBoxWidth,
      locale.pagePrefixToolTip, false,
      "TOPLEFT", lhotbareditbox, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing,
      PrefixFocusLost("RPagePrefix", "RPageIndex")
   )

   local _, lrhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Left Right hotbar page prefix",
      DropDownWidth, EditBoxWidth,
      locale.pagePrefixToolTip, false,
      "TOPLEFT", rhotbareditbox, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing,
      PrefixFocusLost("LRPagePrefix", "LRPageIndex")
   )

   local _, rlhotbareditbox = cfgUI:CreateLabeledEditBox(
      configFrame, "Right Left hotbar page prefix",
      DropDownWidth, EditBoxWidth,
      locale.pagePrefixToolTip, false,
      "TOPLEFT", lrhotbareditbox, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing,
      PrefixFocusLost("RLPagePrefix", "RLPageIndex")
   )

   lhotbareditbox:SetText(config.Hotbar.LPagePrefix)
   rhotbareditbox:SetText(config.Hotbar.RPagePrefix)
   lrhotbareditbox:SetText(config.Hotbar.LRPagePrefix)
   rlhotbareditbox:SetText(config.Hotbar.RLPagePrefix)

   nav:AddRow(DDAADropDown, HKeyDropDown)
   nav:AddRow(WXHBDropDown, DCLKDropDown)
   nav:AddRow(LPageDropDown, RPageDropDown)
   nav:AddRow(LRPageDropDown, RLPageDropDown)
   nav:AddRow(lhotbareditbox)
   nav:AddRow(rhotbareditbox)
   nav:AddRow(lrhotbareditbox)
   nav:AddRow(rlhotbareditbox)

   cfgUI:AddRefreshCallback(self.HotbarFrame, function()
      HKeyDropDown:GenerateMenu()
      WXHBDropDown:GenerateMenu()
      DDAADropDown:GenerateMenu()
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
