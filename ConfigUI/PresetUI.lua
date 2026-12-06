local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local cfgUI  = addon.ConfigUI

-- Two preset indices exist on this page; do not conflate them:
-- - CrossHotbar_DB.ActivePreset: preset currently loaded into `addon.Config`
--   (used for the "* Unsaved changes" comparison and QuickPanel).
-- - cfgUI.preset: dropdown selection staged for Load or Delete (reset to
--   ActivePreset whenever this page opens).

local function ConfigDiffersFromPreset(cfg, preset)
   if not cfg or not preset then return false end
   for _, sec in ipairs(addon.PresetSections) do
      if not tCompare(cfg[sec], preset[sec], 3) then
         return true
      end
   end
   if not tCompare(cfg.PadActions, preset.PadActions, 3) then
      return true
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
         cfgUI.preset = CrossHotbar_DB.ActivePreset or 1
         cfgUI:Refresh()
         nav:UpdateHighlight()
      end)
      cfgUI.preset = CrossHotbar_DB.ActivePreset or 1
      cfgUI:Refresh()
      nav:UpdateHighlight()
   end)

   cfgUI:RegisterPage(self.PresetFrame, self.PresetFrame.name)
end

function PresetUI:CreatePresets(configFrame, anchorFrame, nav)
   local DropDownWidth = configFrame:GetWidth() / 2 - 2 * cfgUI.Inset
   local FieldWidth    = DropDownWidth - cfgUI.DropDownSpacing

   -- Presets dropdown + Load / Delete buttons
   local presetdeletebutton
   local _, PresetsDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.PRESET_DROPDOWN_LABEL, DropDownWidth,
      locale.PRESET_DROPDOWN_LABEL, nil,
      function(owner, rootDescription)
         rootDescription:CreateTitle(locale.PRESET_DROPDOWN_TITLE)
         for i, p in ipairs(CrossHotbar_DB.Presets) do
            rootDescription:CreateRadio(
               p.Name,
               function(idx) return cfgUI.preset == idx end,
               function(idx)
                  cfgUI.preset = idx
                  if presetdeletebutton then
                     local selected = CrossHotbar_DB.Presets[idx]
                     presetdeletebutton:SetEnabled(
                        selected and selected.Mutable or false
                     )
                  end
               end,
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
      local target = CrossHotbar_DB.Presets[cfgUI.preset]
      if not target then return end
      CrossHotbar_DB.ActivePreset = cfgUI.preset
      addon:StorePreset(config, target)
      cfgUI:Refresh(true)
   end)

   presetdeletebutton = CreateFrame(
      "Button", nil, configFrame, "UIPanelButtonTemplate"
   )
   presetdeletebutton:SetPoint("TOPLEFT", presetloadbutton, "TOPRIGHT", 0, 0)
   presetdeletebutton:SetSize(cfgUI.ButtonWidth, cfgUI.ButtonHeight)
   presetdeletebutton:SetEnabled(false)
   presetdeletebutton:SetText(locale.COMMON_DELETE)
   presetdeletebutton:SetScript("OnClick", function()
      local deleteIdx = cfgUI.preset
      local targetPreset = CrossHotbar_DB.Presets[deleteIdx]
      if not targetPreset or not targetPreset.Mutable
         or #CrossHotbar_DB.Presets <= 1 then
         return
      end
      cfgUI:ConfirmDialog(
         string.format(locale.PRESET_DELETE_CONFIRM, tostring(targetPreset.Name)),
         function()
            local activeIdx = CrossHotbar_DB.ActivePreset or 1
            table.remove(CrossHotbar_DB.Presets, deleteIdx)
            if deleteIdx == activeIdx then
               -- Active preset was deleted: fall back and load nearest preset.
               local fallback = math.max(
                  1, math.min(deleteIdx, #CrossHotbar_DB.Presets)
               )
               CrossHotbar_DB.ActivePreset = fallback
               cfgUI.preset = fallback
               addon:StorePreset(config, CrossHotbar_DB.Presets[fallback])
               cfgUI:Refresh(true)
            else
               -- Non-active preset was deleted: leave live `config` untouched
               -- and shift ActivePreset down if an earlier index was removed.
               if deleteIdx < activeIdx then
                  CrossHotbar_DB.ActivePreset = activeIdx - 1
               end
               cfgUI.preset = math.max(
                  1, math.min(deleteIdx, #CrossHotbar_DB.Presets)
               )
               cfgUI:Refresh(false)
            end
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
   presetfileeditbox:SetText(config.Name or "")

   local descriptfileeditbox

   local presetsavebutton = CreateFrame(
      "Button", nil, configFrame, "UIPanelButtonTemplate"
   )
   presetsavebutton:SetPoint("LEFT", presetfileeditbox, "RIGHT", 24, 0)
   presetsavebutton:SetSize(cfgUI.ButtonWidth, cfgUI.ButtonHeight)
   presetsavebutton:SetText(locale.PRESET_SAVE_BUTTON)
   presetsavebutton:SetScript("OnClick", function()
      config.Description = descriptfileeditbox:GetText() or ""
      local newName = strtrim(presetfileeditbox:GetText() or "")
      local saved = false
      if newName ~= "" then
         local foundpreset = 0
         for i, p in ipairs(CrossHotbar_DB.Presets) do
            if p.Name == newName then
               foundpreset = i
               break
            end
         end
         -- Always assign `config.Name = newName` BEFORE StorePreset in both
         -- branches: StorePreset copies `from.Name` onto the target preset, so
         -- omitting it on overwrite would blank or rename the saved preset.
         if foundpreset == 0 then
            config.Name = newName
            local newpreset = { Mutable = true }
            addon:StorePreset(newpreset, config)
            table.insert(CrossHotbar_DB.Presets, newpreset)
            cfgUI.preset = #CrossHotbar_DB.Presets
            CrossHotbar_DB.ActivePreset = cfgUI.preset
            saved = true
         elseif CrossHotbar_DB.Presets[foundpreset].Mutable then
            config.Name = newName
            cfgUI.preset = foundpreset
            CrossHotbar_DB.ActivePreset = cfgUI.preset
            addon:StorePreset(CrossHotbar_DB.Presets[cfgUI.preset], config)
            saved = true
         end
      end
      if saved and CrossHotbarQuickPanel and CrossHotbarQuickPanel.PresetDropdown then
         CrossHotbarQuickPanel.PresetDropdown:Update()
      end
      cfgUI:Refresh(false)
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
   descriptfileeditbox:SetText(config.Description or "")
   descriptfileeditbox:SetScript("OnEditFocusLost", function(self)
      config.Description = self:GetText()
   end)
   scrollFrame:SetScrollChild(descriptfileeditbox)

   nav:AddRow(PresetsDropDown, presetloadbutton, presetdeletebutton)
   nav:AddRow(presetfileeditbox, presetsavebutton)
   nav:AddRow(descriptfileeditbox)

   cfgUI:AddRefreshCallback(self.PresetFrame, function()
      if not CrossHotbar_DB.Presets[cfgUI.preset] then
         cfgUI.preset = CrossHotbar_DB.ActivePreset or 1
      end
      PresetsDropDown:GenerateMenu()
      local selectedPreset = CrossHotbar_DB.Presets[cfgUI.preset]
      presetdeletebutton:SetEnabled(
         selectedPreset and selectedPreset.Mutable or false
      )
      presetfileeditbox:SetText(config.Name or "")
      descriptfileeditbox:SetText(config.Description or "")
      local activePreset = CrossHotbar_DB.Presets[CrossHotbar_DB.ActivePreset]
      local isDirty = ConfigDiffersFromPreset(config, activePreset)
      unsavedLabel:SetShown(isDirty)
   end)

   return PresetsDropDown
end

PresetUI:CreateFrame()
addon.PresetUI = PresetUI
