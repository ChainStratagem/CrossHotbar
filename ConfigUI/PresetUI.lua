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
      local title = cfgUI:CreatePageHeader(PresetFrame, locale.PRESET_PAGE_TITLE)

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
   local fullWidth  = configFrame:GetWidth() - 2 * cfgUI.Inset
   local colWidth   = fullWidth / 2
   local fieldWidth = colWidth - cfgUI.DropDownSpacing
   local btnGap     = 8

   -- Load & Save section
   local manageHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.PRESET_SECTION_MANAGE, fullWidth,
      "TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -cfgUI.ConfigSpacing
   )

   -- Presets dropdown + Load / Delete buttons
   local presetdeletebutton
   local _, PresetsDropDown = cfgUI:CreateLabeledDropdown(
      configFrame, locale.PRESET_DROPDOWN_LABEL, colWidth,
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
      "TOPLEFT", manageHeader, "BOTTOMLEFT", 0, -16
   )

   local presetloadbutton = CreateFrame(
      "Button", nil, configFrame, "UIPanelButtonTemplate"
   )
   presetloadbutton:SetPoint("LEFT", PresetsDropDown, "RIGHT", 16, 0)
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
   presetdeletebutton:SetPoint("LEFT", presetloadbutton, "RIGHT", btnGap, 0)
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

   -- Preset Name EditBox + Save button (InputBoxTemplate border overhangs 5px
   -- on the left, so offset +5 and trim width by 5 to align flush with the
   -- dropdown above and keep Load / Save vertically lined up).
   local inputLeftPad = 5
   local nameSub, presetfileeditbox = cfgUI:CreateLabeledEditBox(
      configFrame, locale.PRESET_NAME_LABEL, colWidth, fieldWidth - inputLeftPad,
      nil, false,
      "TOPLEFT", PresetsDropDown, "BOTTOMLEFT",
      -cfgUI.DropDownSpacing / 2, -cfgUI.ConfigSpacing
   )
   nameSub:SetJustifyH("CENTER")
   presetfileeditbox:ClearAllPoints()
   presetfileeditbox:SetPoint(
      "TOPLEFT", nameSub, "BOTTOMLEFT",
      cfgUI.DropDownSpacing / 2 + inputLeftPad, 0
   )
   presetfileeditbox:SetText(config.Name or "")

   local descriptfileeditbox

   local presetsavebutton = CreateFrame(
      "Button", nil, configFrame, "UIPanelButtonTemplate"
   )
   presetsavebutton:SetPoint("LEFT", presetfileeditbox, "RIGHT", 16, 0)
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
      cfgUI:Refresh(false)
   end)

   local unsavedLabel = configFrame:CreateFontString(
      nil, "ARTWORK", "GameFontNormalSmall"
   )
   unsavedLabel:SetPoint("LEFT", presetsavebutton, "RIGHT", 12, 0)
   unsavedLabel:SetTextColor(1, 0.75, 0.1)
   unsavedLabel:SetText(locale.PRESET_UNSAVED_CHANGES)
   unsavedLabel:Hide()

   -- Description section
   local descriptHeader = cfgUI:CreateSectionHeader(
      configFrame, locale.PRESET_DESCRIPTION_LABEL, fullWidth,
      "TOPLEFT", nameSub, "BOTTOMLEFT",
      0, -(cfgUI.EditBoxHeight + cfgUI.ConfigSpacing + 4)
   )

   local backdropframe = CreateFrame(
      "Frame", nil, configFrame, "CrossHotbarInsetBoxTemplate"
   )
   backdropframe:SetPoint("TOPLEFT", descriptHeader, "BOTTOMLEFT", 0, -12)
   backdropframe:SetSize(fullWidth, 200)

   local scrollFrame = CreateFrame(
      "ScrollFrame", nil, backdropframe, "UIPanelScrollFrameTemplate"
   )
   scrollFrame:SetPoint("TOPLEFT", backdropframe, "TOPLEFT", 12, -10)
   scrollFrame:SetPoint("BOTTOMRIGHT", backdropframe, "BOTTOMRIGHT", -30, 10)

   descriptfileeditbox = CreateFrame("EditBox", nil, scrollFrame)
   descriptfileeditbox:SetMultiLine(true)
   descriptfileeditbox:SetAutoFocus(false)
   descriptfileeditbox:SetFontObject(ChatFontNormal)
   descriptfileeditbox:SetSize(fullWidth - 42, 180)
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
