local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

local function ConfigDiffersFromPreset(cfg, preset)
   if not cfg or not preset then return false end
   local sections = { "Hotbar", "GamePad", "Interface", "PadActions" }
   for _, sec in ipairs(sections) do
      if not tCompare(cfg[sec], preset[sec], 3) then
         return true
      end
   end
   return false
end

local PresetUI = {}

function PresetUI:CreateFrame()
   self.PresetFrame = CreateFrame("Frame", ADDON .. "PresetsSettings")
   self.PresetFrame.name = locale.PRESET_PAGE_TITLE
   self.PresetFrame:Hide()

   self.PresetFrame:SetScript("OnShow", function(PresetFrame)
      local title = PresetFrame:CreateFontString(
         nil, "ARTWORK", "GameFontHighlightHuge"
      )
      title:SetPoint("TOPLEFT", cfgUI.Inset, -cfgUI.Inset)
      title:SetText(locale.PRESET_PAGE_TITLE)

      local nav = cfgUI:AttachGamepadGrid(
         PresetFrame, nil, PresetFrame
      )
      PresetUI:CreatePresets(PresetFrame, title, nav)

      PresetFrame:SetScript("OnShow", function()
         cfgUI:Refresh()
         nav:UpdateHighlight()
      end)
      cfgUI:Refresh()
      nav:UpdateHighlight()
   end)

   cfgUI:RegisterPage(self.PresetFrame, self.PresetFrame.name)
end

function PresetUI:CreatePresets(configFrame, anchorFrame, nav)
   local DropDownWidth = configFrame:GetWidth() / 2 - 2 * cfgUI.Inset
   local FieldWidth    = DropDownWidth - cfgUI.DropDownSpacing

   -- Presets dropdown + Load / Delete buttons
   local _, PresetsDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.PRESET_DROPDOWN_LABEL, DropDownWidth,
      locale.PRESET_DROPDOWN_LABEL, nil,
      function(owner, rootDescription)
         rootDescription:CreateTitle(locale.PRESET_DROPDOWN_TITLE)
         for i, p in ipairs(CrossHotbar_DB.Presets) do
            rootDescription:CreateRadio(
               p.Name,
               function(idx) return cfgUI.preset == idx end,
               function(idx) cfgUI.preset = idx end,
               i
            )
         end
      end,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   local presetloadbutton = CreateFrame(
      "Button", nil, configFrame, "UIPanelButtonTemplate"
   )
   presetloadbutton:SetPoint("TOPLEFT", PresetsDropDown, "TOPRIGHT", 24, 0)
   presetloadbutton:SetSize(cfgUI.ButtonWidth, cfgUI.ButtonHeight)
   presetloadbutton:SetText(locale.PRESET_LOAD_BUTTON)
   presetloadbutton:SetScript("OnClick", function()
      CrossHotbar_DB.ActivePreset = cfgUI.preset
      addon:StorePreset(config, CrossHotbar_DB.Presets[cfgUI.preset])
      cfgUI:Refresh(true)
   end)

   local presetdeletebutton = CreateFrame(
      "Button", nil, configFrame, "UIPanelButtonTemplate"
   )
   presetdeletebutton:SetPoint("TOPLEFT", presetloadbutton, "TOPRIGHT", 0, 0)
   presetdeletebutton:SetSize(cfgUI.ButtonWidth, cfgUI.ButtonHeight)
   presetdeletebutton:SetEnabled(false)
   presetdeletebutton:SetText(locale.COMMON_DELETE)
   presetdeletebutton:SetScript("OnClick", function()
      local targetPreset = CrossHotbar_DB.Presets[cfgUI.preset]
      if not targetPreset or not targetPreset.Mutable then return end
      cfgUI:ConfirmDialog(
         string.format(locale.PRESET_DELETE_CONFIRM, tostring(targetPreset.Name)),
         function()
            table.remove(CrossHotbar_DB.Presets, cfgUI.preset)
            cfgUI.preset = math.min(cfgUI.preset, #CrossHotbar_DB.Presets)
            CrossHotbar_DB.ActivePreset = cfgUI.preset
            config.Name = locale.PRESET_CUSTOM_NAME
            addon:StorePreset(config, CrossHotbar_DB.Presets[cfgUI.preset])
            cfgUI:Refresh(true)
         end
      )
   end)

   -- Preset Name EditBox + Save button
   local nameSub, presetfileeditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.PRESET_NAME_LABEL, DropDownWidth, FieldWidth,
      nil, false,
      "TOPLEFT", PresetsDropDown, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )
   nameSub:SetJustifyH("CENTER")
   presetfileeditbox:SetText(config.Name)

   local descriptfileeditbox

   local presetsavebutton = CreateFrame(
      "Button", nil, configFrame, "UIPanelButtonTemplate"
   )
   presetsavebutton:SetPoint("LEFT", presetfileeditbox, "RIGHT", 24, 0)
   presetsavebutton:SetSize(cfgUI.ButtonWidth, cfgUI.ButtonHeight)
   presetsavebutton:SetText(locale.PRESET_SAVE_BUTTON)
   presetsavebutton:SetScript("OnClick", function()
      config.Description = descriptfileeditbox:GetText()
      local newName = presetfileeditbox:GetText()
      if newName ~= "" then
         local foundpreset = 0
         for i, p in ipairs(CrossHotbar_DB.Presets) do
            if p.Name == newName then
               foundpreset = i
            end
         end
         if foundpreset == 0 then
            config.Name = newName
            local newpreset = { Mutable = true }
            addon:StorePreset(newpreset, config)
            table.insert(CrossHotbar_DB.Presets, newpreset)
            cfgUI.preset = #CrossHotbar_DB.Presets
            CrossHotbar_DB.ActivePreset = cfgUI.preset
         elseif CrossHotbar_DB.Presets[foundpreset].Mutable then
            cfgUI.preset = foundpreset
            CrossHotbar_DB.ActivePreset = cfgUI.preset
            addon:StorePreset(CrossHotbar_DB.Presets[cfgUI.preset], config)
         end
      end
      cfgUI:Refresh(true)
   end)
   
   local unsavedLabel = configFrame:CreateFontString(
      nil, "ARTWORK", "GameFontNormalSmall"
   )
   unsavedLabel:SetPoint("LEFT", presetsavebutton, "RIGHT", 12, 0)
   unsavedLabel:SetTextColor(1, 0.75, 0.1)
   unsavedLabel:SetText(locale.PRESET_UNSAVED_CHANGES)
   unsavedLabel:Hide()

   -- Description multi-line box
   local descripttitle = configFrame:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   descripttitle:SetPoint(
      "TOPLEFT", presetfileeditbox, "BOTTOMLEFT", 0, -4 * cfgUI.ConfigSpacing
   )
   descripttitle:SetWidth(2 * DropDownWidth - cfgUI.DropDownSpacing)
   descripttitle:SetJustifyH("CENTER")
   descripttitle:SetJustifyV("TOP")
   descripttitle:SetText(locale.PRESET_DESCRIPTION_LABEL)

   local backdropframe = CreateFrame(
      "Frame", nil, configFrame, "BackdropTemplate"
   )
   backdropframe:SetBackdrop({
      bgFile = "Interface/DialogFrame/UI-DialogBox-Background",
      edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
      tile = false, tileEdge = false, tileSize = 0, edgeSize = 8,
      insets = { left = 0, right = 0, top = 0, bottom = 0 }
   })
   backdropframe:SetPoint(
      "TOPLEFT", descripttitle, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )
   backdropframe:SetSize(2 * DropDownWidth - cfgUI.DropDownSpacing, 200)

   local scrollFrame = CreateFrame(
      "ScrollFrame", nil, backdropframe, "UIPanelScrollFrameTemplate"
   )
   scrollFrame:SetSize(
      backdropframe:GetWidth() - 40, backdropframe:GetHeight() - 20
   )
   scrollFrame:SetPoint("TOPLEFT", backdropframe, "TOPLEFT", 10, -10)

   descriptfileeditbox = CreateFrame("EditBox", nil, scrollFrame)
   descriptfileeditbox:SetMultiLine(true)
   descriptfileeditbox:SetAutoFocus(false)
   descriptfileeditbox:SetFontObject(ChatFontNormal)
   descriptfileeditbox:SetSize(
      backdropframe:GetWidth() - 40, backdropframe:GetHeight() - 20
   )
   descriptfileeditbox:SetText(config.Description)
   descriptfileeditbox:SetScript("OnEditFocusLost", function(self)
      config.Description = self:GetText()
   end)
   scrollFrame:SetScrollChild(descriptfileeditbox)

   nav:AddRow(PresetsDropDown, presetloadbutton, presetdeletebutton)
   nav:AddRow(presetfileeditbox, presetsavebutton)
   nav:AddRow(descriptfileeditbox)

   cfgUI:AddRefreshCallback(self.PresetFrame, function()
      PresetsDropDown:GenerateMenu()
      local activePreset = CrossHotbar_DB.Presets[cfgUI.preset]
      presetdeletebutton:SetEnabled(
         activePreset and activePreset.Mutable or false
      )
      presetfileeditbox:SetText(config.Name)
      descriptfileeditbox:SetText(config.Description)
      local isDirty = ConfigDiffersFromPreset(config, activePreset)
      unsavedLabel:SetShown(isDirty)
   end)

   return PresetsDropDown
end

PresetUI:CreateFrame()
addon.PresetUI = PresetUI
