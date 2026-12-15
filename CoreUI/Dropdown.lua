local ADDON, addon = ...
local CoreUI = addon.CoreUI

-------------------------------------------------------------------------------
-- Single Shared Popup Dropdown Mixin
-------------------------------------------------------------------------------

CrossHotbarDropdownMixin = {}

local sharedPopup = nil

-------------------------------------------------------------------------------
-- Shared Popup Frame (created lazily; used by OpenMenu)
-------------------------------------------------------------------------------

-- begin: Shared Popup
local PopupRow = {}

function PopupRow.ShowTooltip(row)
   if not row then return end
   if row._chbTooltipText then
      GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
      GameTooltip:ClearLines()
      GameTooltip_SetTitle(GameTooltip, row._chbTooltipTitle or "")
      GameTooltip_AddNormalLine(GameTooltip, row._chbTooltipText)
      GameTooltip:Show()
   else
      CoreUI:ShowWidgetTooltip(row)
   end
end

function PopupRow.HeaderOnClick(row)
   if sharedPopup and row._chbCatIndex then
      sharedPopup:ToggleCategory(row._chbCatIndex)
   end
end

function PopupRow.HeaderOnEnter()
   GameTooltip:Hide()
end

function PopupRow.RadioSelect(row)
   local entry = row._chbEntry
   local owner = sharedPopup and sharedPopup.owner
   if not entry or not owner then return end
   owner:SetText(entry.text)
   sharedPopup:Hide()
   if entry.onSelect then
      entry.onSelect(entry.data)
   end
end

function PopupRow.RadioOnEnter(row)
   PopupRow.ShowTooltip(row)
end

function PopupRow.RadioOnLeave()
   GameTooltip:Hide()
end

local function GetSharedPopup()
   if sharedPopup then
      return sharedPopup
   end

   local popup = CreateFrame(
      "Frame", ADDON .. "DropdownPopupFrame", UIParent, "CrossHotbarDialogTemplate"
   )
   popup:SetFrameStrata("FULLSCREEN_DIALOG")

   popup.owner = nil
   popup.rows = {}
   popup.selectableRows = {}
   popup.selectedIndex = 1
   popup.heldDir = nil
   popup.repeatTimer = 0
   popup.accordionMode = false
   popup.expandedCat = nil
   popup.cachedEntries = nil
   popup.cachedMaxHeight = 240

   local measureLabel = popup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
   measureLabel:SetAlpha(0)
   popup.measureLabel = measureLabel

   local scrollFrame = CreateFrame(
      "ScrollFrame", nil, popup, "UIPanelScrollFrameTemplate"
   )
   scrollFrame:SetPoint("TOPLEFT", 8, -8)
   scrollFrame:SetPoint("BOTTOMRIGHT", -28, 8)
   popup.scrollFrame = scrollFrame

   local scrollChild = CreateFrame("Frame", nil, scrollFrame)
   scrollFrame:SetScrollChild(scrollChild)
   popup.scrollChild = scrollChild

   function popup:UpdateHighlight()
      for idx, rowBtn in ipairs(self.selectableRows) do
         if idx == self.selectedIndex then
            rowBtn:LockHighlight()
            PopupRow.ShowTooltip(rowBtn)
         else
            rowBtn:UnlockHighlight()
         end
      end
   end

   function popup:ScrollToSelected(center)
      local sf = self.scrollFrame
      local rowBtn = self.selectableRows[self.selectedIndex]
      if not rowBtn then return end
      local rowY = rowBtn._chbOffsetY or 0
      local rowH = rowBtn:GetHeight() or 22
      local viewH = math.max(rowH, (self:GetHeight() or 0) - 16)
      local totalH = self.scrollChild:GetHeight() or 0
      local maxScroll = math.max(0, totalH - viewH)
      sf:UpdateScrollChildRect()
      if center then
         local target = rowY - (viewH - rowH) * 0.5
         sf:SetVerticalScroll(math.max(0, math.min(maxScroll, target)))
      else
         local cur = sf:GetVerticalScroll()
         if rowY + rowH > cur + viewH then
            sf:SetVerticalScroll(math.min(maxScroll, rowY + rowH - viewH))
         elseif rowY < cur then
            sf:SetVerticalScroll(math.max(0, rowY))
         end
      end
   end

   function popup:ScrollToCategory(catIndex)
      local sf = self.scrollFrame
      local rowBtn = self.selectableRows[self.selectedIndex]
      if not rowBtn then return end
      local headerY = rowBtn._chbOffsetY or 0
      local rowH = rowBtn:GetHeight() or 22
      local childCount = 0
      if self.cachedEntries then
         for _, entry in ipairs(self.cachedEntries) do
            if not entry.isTitle and entry.catIndex == catIndex then
               childCount = childCount + 1
            end
         end
      end
      local sectionH = (1 + childCount) * rowH
      local viewH = math.max(rowH, (self:GetHeight() or 0) - 16)
      local totalH = self.scrollChild:GetHeight() or 0
      local maxScroll = math.max(0, totalH - viewH)
      sf:UpdateScrollChildRect()
      local cur = sf:GetVerticalScroll()
      if headerY < cur then
         sf:SetVerticalScroll(math.max(0, math.min(maxScroll, headerY)))
      elseif headerY + sectionH > cur + viewH then
         local target = math.min(headerY, headerY + sectionH - viewH)
         sf:SetVerticalScroll(math.max(0, math.min(maxScroll, target)))
      end
   end

   function popup:ToggleCategory(catIndex)
      if not self.accordionMode or not self.owner or not self.cachedEntries then
         return
      end
      local expanding = (self.expandedCat ~= catIndex)
      self.expandedCat = expanding and catIndex or 0
      self:Render({ catIndex = catIndex })
      if expanding then
         self:ScrollToCategory(catIndex)
      else
         self:ScrollToSelected(false)
      end
      self:UpdateHighlight()
   end

   function popup:Render(focusTarget)
      local owner = self.owner
      local entries = self.cachedEntries
      if not owner or not entries then return end

      local maxHeight = self.cachedMaxHeight or 240
      local accordionMode = self.accordionMode
      local rowH = 22
      local innerW = math.max(owner:GetWidth(), 160)
      local scrollChild = self.scrollChild

      local selectedCatIndex = 0
      local measure = self.measureLabel
      for _, entry in ipairs(entries) do
         if not entry.isTitle and entry.isSelected and entry.isSelected(entry.data) then
            selectedCatIndex = entry.catIndex or 0
         end
         measure:SetText(tostring(entry.text or ""))
         local textW = math.ceil(measure:GetUnboundedStringWidth() or 0)
         local pad = entry.isTitle and (accordionMode and 42 or 16)
            or ((accordionMode and (entry.catIndex or 0) > 0) and 40 or 30)
         innerW = math.max(innerW, textW + pad)
      end

      if accordionMode and self.expandedCat == nil then
         self.expandedCat = (selectedCatIndex > 0) and selectedCatIndex or 0
      end

      local visibleEntries = {}
      for _, entry in ipairs(entries) do
         if not accordionMode
            or entry.isTitle
            or (entry.catIndex or 0) == 0
            or entry.catIndex == self.expandedCat
         then
            table.insert(visibleEntries, entry)
         end
      end

      wipe(self.selectableRows)
      self.selectedIndex = 1

      for idx, entry in ipairs(visibleEntries) do
         local row = self.rows[idx]
         if not row then
            row = CreateFrame("Button", nil, scrollChild)
            row:SetHeight(rowH)
            row:SetHighlightTexture(
               "Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD"
            )
            row.headerBg = row:CreateTexture(nil, "BACKGROUND")
            row.headerBg:SetTexture("Interface\\Buttons\\WHITE8X8")
            row.headerBg:SetPoint("TOPLEFT", 1, -1)
            row.headerBg:SetPoint("BOTTOMRIGHT", -1, 1)
            row.headerBg:Hide()

            row.arrow = row:CreateTexture(nil, "OVERLAY")
            row.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
            row.arrow:SetSize(12, 12)
            row.arrow:SetPoint("LEFT", 5, 0)
            row.arrow:Hide()

            row.bullet = row:CreateFontString(
               nil, "OVERLAY", "GameFontHighlightLarge"
            )
            row.bullet:SetPoint("LEFT", 6, 0)
            row.bullet:SetWidth(12)
            row.bullet:SetJustifyH("CENTER")
            row.label = row:CreateFontString(
               nil, "OVERLAY", "GameFontHighlightSmall"
            )
            row.label:SetPoint("LEFT", 20, 0)
            row.label:SetPoint("RIGHT", -6, 0)
            row.label:SetJustifyH("LEFT")
            row.label:SetWordWrap(false)
            self.rows[idx] = row
         end

         row._chbOffsetY = (idx - 1) * rowH
         row._chbIsHeader = (accordionMode and entry.isTitle) or false
         row._chbCatIndex = entry.catIndex or 0
         row:ClearAllPoints()
         row:SetPoint("TOPLEFT", 0, -row._chbOffsetY)

         if entry.isTitle and accordionMode then
            local catIndex = entry.catIndex or 0
            local isExpanded = (self.expandedCat == catIndex)
            row.headerBg:Show()
            if isExpanded then
               row.headerBg:SetVertexColor(0.22, 0.21, 0.16, 0.85)
               row.arrow:SetRotation(-math.pi / 2)
               row.arrow:SetVertexColor(1, 0.88, 0.45, 1)
            else
               row.headerBg:SetVertexColor(0.15, 0.16, 0.20, 0.70)
               row.arrow:SetRotation(0)
               row.arrow:SetVertexColor(0.90, 0.76, 0.32, 0.85)
            end
            row.arrow:Show()
            row.bullet:SetText("")
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", 20, 0)
            row.label:SetPoint("RIGHT", -6, 0)
            row.label:SetFontObject("GameFontNormalSmall")
            local suffix = (not isExpanded and selectedCatIndex == catIndex)
               and " |cff00ff00•|r" or ""
            row.label:SetText(tostring(entry.text) .. suffix)
            row:Enable()
            table.insert(self.selectableRows, row)
            if focusTarget and focusTarget.catIndex == catIndex then
               self.selectedIndex = #self.selectableRows
            end

            row._chbEntry = nil
            row:SetScript("OnMouseDown", nil)
            row:SetScript("OnClick", PopupRow.HeaderOnClick)
            if entry.tooltipText or entry.tooltipFunc then
               row._chbTooltipTitle = entry.text
               row._chbTooltipText = entry.tooltipText
               row._chbTooltipFunc = entry.tooltipFunc
               row:SetScript("OnEnter", PopupRow.RadioOnEnter)
               row:SetScript("OnLeave", PopupRow.RadioOnLeave)
            else
               row._chbTooltipTitle = nil
               row._chbTooltipFunc = nil
               row._chbTooltipText = nil
               row:SetScript("OnEnter", PopupRow.HeaderOnEnter)
               row:SetScript("OnLeave", nil)
            end
         elseif entry.isTitle then
            row.headerBg:Hide()
            row.arrow:Hide()
            row.bullet:SetText("")
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", 6, 0)
            row.label:SetPoint("RIGHT", -6, 0)
            row.label:SetFontObject("GameFontNormalSmall")
            row.label:SetText(entry.text)
            row:Disable()
            row._chbEntry = nil
            row._chbTooltipTitle = nil
            row._chbTooltipFunc = nil
            row._chbTooltipText = nil
            row:SetScript("OnMouseDown", nil)
            row:SetScript("OnClick", nil)
            row:SetScript("OnEnter", nil)
            row:SetScript("OnLeave", nil)
         else
            local indent = (accordionMode and (entry.catIndex or 0) > 0) and 10 or 0
            local checked = entry.isSelected and entry.isSelected(entry.data)
            row.headerBg:Hide()
            row.arrow:Hide()
            row.bullet:ClearAllPoints()
            row.bullet:SetPoint("LEFT", 6 + indent, 0)
            row.bullet:SetText(checked and "|cff00ff00•|r" or "")
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", 20 + indent, 0)
            row.label:SetPoint("RIGHT", -6, 0)
            row.label:SetFontObject("GameFontHighlightSmall")
            row.label:SetText(tostring(entry.text))
            row:Enable()
            table.insert(self.selectableRows, row)
            if not focusTarget and checked then
               self.selectedIndex = #self.selectableRows
            end

            row._chbEntry = entry
            row:SetScript("OnMouseDown", PopupRow.RadioSelect)
            row:SetScript("OnClick", PopupRow.RadioSelect)

            if entry.tooltipText or entry.tooltipFunc then
               row._chbTooltipTitle = entry.text
               row._chbTooltipText = entry.tooltipText
               row._chbTooltipFunc = entry.tooltipFunc
               row:SetScript("OnEnter", PopupRow.RadioOnEnter)
               row:SetScript("OnLeave", PopupRow.RadioOnLeave)
            else
               row._chbTooltipTitle = nil
               row._chbTooltipText = nil
               row._chbTooltipFunc = nil
               row:SetScript("OnEnter", nil)
               row:SetScript("OnLeave", nil)
            end
         end
         row:Show()
      end

      scrollChild:SetWidth(innerW)
      for idx = 1, #visibleEntries do
         self.rows[idx]:SetWidth(innerW)
      end

      for idx = #visibleEntries + 1, #self.rows do
         self.rows[idx]:Hide()
      end

      local totalH = math.max(rowH, #visibleEntries * rowH)
      scrollChild:SetHeight(totalH)
      local popupH = math.min(maxHeight, totalH + 16)
      self:SetSize(innerW + 36, popupH)

      local viewH = math.max(rowH, popupH - 16)
      local maxScroll = math.max(0, totalH - viewH)
      self.scrollFrame:UpdateScrollChildRect()
      if self.scrollFrame:GetVerticalScroll() > maxScroll then
         self.scrollFrame:SetVerticalScroll(maxScroll)
      end
   end

   function popup:Step(dirSlot)
      local count = #self.selectableRows
      if count == 0 then return end

      if dirSlot == "DPADD" then
         self.selectedIndex = (self.selectedIndex % count) + 1
      elseif dirSlot == "DPADU" then
         self.selectedIndex = ((self.selectedIndex - 2) % count) + 1
      else
         return
      end

      self:UpdateHighlight()
      self:ScrollToSelected(false)
   end

   popup:SetScript("OnShow", function(p)
      p:RegisterEvent("GLOBAL_MOUSE_DOWN")
   end)
   popup:SetScript("OnHide", function(p)
      p.heldDir = nil
      p.owner = nil
      p.accordionMode = false
      p.expandedCat = nil
      p.cachedEntries = nil
      for _, row in ipairs(p.rows) do
         row._chbEntry = nil
         row._chbTooltipFunc = nil
         row._chbTooltipText = nil
      end
      p:UnregisterEvent("GLOBAL_MOUSE_DOWN")
      GameTooltip:Hide()
   end)
   CoreUI:RegisterModal(popup, true)
   popup:HookScript("OnEvent", function(p, event)
      if event == "GLOBAL_MOUSE_DOWN" then
         local overOwner = p.owner and p.owner:IsMouseOver()
         if not p:IsMouseOver() and not overOwner then
            p:Hide()
         end
      end
   end)

   popup:EnableGamePadButton(true)
   if not InCombatLockdown() then
      popup:SetPropagateKeyboardInput(false)
   end
   popup:SetScript("OnUpdate", function(p, elapsed)
      if not p.heldDir or not p:IsVisible() then
         p.heldDir = nil
         return
      end
      p.repeatTimer = p.repeatTimer - elapsed
      if p.repeatTimer <= 0 then
         p:Step(p.heldDir)
         p.repeatTimer = 0.08
      end
   end)
   popup:SetScript("OnGamePadButtonUp", function(p, button)
      if (p.heldDir == "DPADD" and CoreUI:IsPadBind(button, "DPADD", "PADDDOWN"))
         or (p.heldDir == "DPADU" and CoreUI:IsPadBind(button, "DPADU", "PADDUP"))
      then
         p.heldDir = nil
      end
   end)
   popup:SetScript("OnGamePadButtonDown", function(p, button)
      if not CoreUI:IsPadBind(button, "FACER", "PAD2") and CoreUI:IsGameMenuBind(button) then
         p.heldDir = nil
         if not InCombatLockdown() then
            p:SetPropagateKeyboardInput(true)
         end
         return
      end
      if not InCombatLockdown() then
         p:SetPropagateKeyboardInput(false)
      end
      if #p.selectableRows == 0 then
         p:Hide()
         return
      end
      if CoreUI:IsPadBind(button, "DPADD", "PADDDOWN") then
         p:Step("DPADD")
         p.heldDir = "DPADD"
         p.repeatTimer = 0.35
      elseif CoreUI:IsPadBind(button, "DPADU", "PADDUP") then
         p:Step("DPADU")
         p.heldDir = "DPADU"
         p.repeatTimer = 0.35
      elseif CoreUI:IsPadBind(button, "DPADR", "PADDRIGHT") then
         p.heldDir = nil
         if p.accordionMode then
            local rowBtn = p.selectableRows[p.selectedIndex]
            if rowBtn and rowBtn._chbIsHeader then
               if p.expandedCat ~= rowBtn._chbCatIndex then
                  p:ToggleCategory(rowBtn._chbCatIndex)
               elseif p.selectedIndex < #p.selectableRows then
                  p:Step("DPADD")
               end
            end
         end
      elseif CoreUI:IsPadBind(button, "DPADL", "PADDLEFT") then
         p.heldDir = nil
         if p.accordionMode then
            local rowBtn = p.selectableRows[p.selectedIndex]
            if rowBtn and rowBtn._chbIsHeader then
               if p.expandedCat == rowBtn._chbCatIndex then
                  p:ToggleCategory(rowBtn._chbCatIndex)
               end
            elseif rowBtn and (rowBtn._chbCatIndex or 0) > 0 then
               p:ToggleCategory(rowBtn._chbCatIndex)
            end
         end
      elseif CoreUI:IsPadBind(button, "FACED", "PAD1") then
         p.heldDir = nil
         local rowBtn = p.selectableRows[p.selectedIndex]
         if rowBtn then rowBtn:Click() end
      elseif CoreUI:IsPadBind(button, "FACER", "PAD2") then
         p.heldDir = nil
         p:Hide()
      end
   end)

   sharedPopup = popup
   return popup
end
-- end: Shared Popup

-------------------------------------------------------------------------------
-- CrossHotbarDropdownMixin
-------------------------------------------------------------------------------

function CrossHotbarDropdownMixin:OnLoad()
   self.defaultText = ""
   self.generator = nil
   self.lastToggleTime = 0

   -- Outer 1px dark bronze hairline border
   self:SetBackdrop({
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
   })
   self:SetBackdropBorderColor(0.48, 0.34, 0.16, 1)

   local function ApplyBevel(raised)
      if not self.BevelTop then return end
      if raised then
         -- Light grey top edge; darker grey left, right, and bottom edges
         self.BevelTop:SetColorTexture(0.58, 0.59, 0.62, 1)
         self.BevelLeft:SetColorTexture(0.10, 0.10, 0.11, 1)
         self.BevelRight:SetColorTexture(0.10, 0.10, 0.11, 1)
         self.BevelBottom:SetColorTexture(0.08, 0.08, 0.09, 1)
      else
         -- Sunken bevel when pressed
         self.BevelTop:SetColorTexture(0.08, 0.08, 0.09, 1)
         self.BevelLeft:SetColorTexture(0.10, 0.10, 0.11, 1)
         self.BevelRight:SetColorTexture(0.10, 0.10, 0.11, 1)
         self.BevelBottom:SetColorTexture(0.52, 0.53, 0.56, 1)
      end
   end

   local function ApplyGradient(topVal, botVal, alpha)
      if self.GradBg then
         self.GradBg:SetVertexColor(1, 1, 1, 1)
         self.GradBg:SetGradient(
            "VERTICAL",
            CreateColor(botVal, botVal, botVal, alpha),
            CreateColor(topVal, topVal, topVal, alpha)
         )
      end
   end

   ApplyGradient(0.24, 0.10, 0.96)
   ApplyBevel(true)

   self:SetScript("OnEnter", function(btn)
      if btn:IsEnabled() then
         btn:SetBackdropBorderColor(0.68, 0.49, 0.24, 1)
      end
   end)
   self:SetScript("OnLeave", function(btn)
      if btn:IsEnabled() then
         btn:SetBackdropBorderColor(0.48, 0.34, 0.16, 1)
      end
   end)
   self:SetScript("OnMouseDown", function(btn)
      if btn:IsEnabled() then
         ApplyGradient(0.10, 0.18, 1)
         ApplyBevel(false)
         btn:OpenMenu()
      end
   end)
   self:SetScript("OnMouseUp", function(btn)
      if btn:IsEnabled() then
         ApplyGradient(0.24, 0.10, 0.96)
         ApplyBevel(true)
      end
   end)
   self:SetScript("OnDisable", function(btn)
      ApplyGradient(0.12, 0.07, 0.6)
      ApplyBevel(false)
      btn:SetBackdropBorderColor(0.28, 0.21, 0.12, 0.6)
      if btn.Text then btn.Text:SetTextColor(0.5, 0.5, 0.5) end
   end)
   self:SetScript("OnEnable", function(btn)
      ApplyGradient(0.24, 0.10, 0.96)
      ApplyBevel(true)
      btn:SetBackdropBorderColor(0.48, 0.34, 0.16, 1)
      if btn.Text then btn.Text:SetTextColor(1, 0.82, 0) end
   end)
end

function CrossHotbarDropdownMixin:OnHide()
   if sharedPopup and sharedPopup.owner == self then
      sharedPopup:Hide()
   end
end

function CrossHotbarDropdownMixin:SetDefaultText(text)
   self.defaultText = text or ""
   if self:GetText() == nil or self:GetText() == "" then
      self:SetText(self.defaultText)
   end
end

function CrossHotbarDropdownMixin:SetSelectedTextGetter(getterFunc)
   self.selectedTextGetter = getterFunc
end

function CrossHotbarDropdownMixin:SetupMenu(generatorFunc)
   self.generator = generatorFunc
   self:GenerateMenu()
end

function CrossHotbarDropdownMixin:Update()
   self:GenerateMenu()
end

-- begin: BuildEntries helpers
local buildEntries, buildMaxHeight, buildAccordion, buildCatIndex, buildLastEntry
local buildRadioHandle = {
   SetTooltip = function(_, tipFunc)
      if buildLastEntry then
         buildLastEntry.tooltipFunc = tipFunc
      end
   end,
   SetTooltipText = function(_, tipText)
      if buildLastEntry then
         buildLastEntry.tooltipText = tipText
      end
   end,
}

local buildRootDescription = {
   SetScrollMode = function(_, height)
      if height and height > 60 then
         buildMaxHeight = math.min(320, height)
      end
   end,
   SetAccordion = function(_, enabled)
      buildAccordion = enabled and true or false
   end,
   CreateTitle = function(_, text)
      buildCatIndex = buildCatIndex + 1
      local entry = {
         isTitle = true,
         text = text,
         tooltipFunc = nil,
         tooltipText = nil,
         catIndex = buildCatIndex,
      }
      buildLastEntry = entry
      table.insert(buildEntries, entry)
      return buildRadioHandle
   end,
   CreateRadio = function(_, text, isSelectedFunc, onSelectFunc, data)
      local entry = {
         isTitle = false,
         text = text,
         isSelected = isSelectedFunc,
         onSelect = onSelectFunc,
         data = data,
         tooltipFunc = nil,
         tooltipText = nil,
         catIndex = buildCatIndex,
      }
      buildLastEntry = entry
      table.insert(buildEntries, entry)
      return buildRadioHandle
   end,
}
-- end: BuildEntries helpers

function CrossHotbarDropdownMixin:BuildEntries()
   if not self.generator then
      return {}, 240, false
   end

   buildEntries = {}
   buildMaxHeight = 240
   buildAccordion = false
   buildCatIndex = 0
   buildLastEntry = nil

   self.generator(self, buildRootDescription)

   local entries = buildEntries
   local maxHeight = buildMaxHeight
   local accordionMode = buildAccordion and (buildCatIndex >= 2)
   buildEntries = nil
   buildLastEntry = nil
   return entries, maxHeight, accordionMode
end

-- begin: GenerateMenu helpers
local noopRadioHandle = {
   SetTooltip = function() end,
   SetTooltipText = function() end,
}

local probeFoundText = nil
local probeRootDescription = {
   SetScrollMode = function() end,
   SetAccordion = function() end,
   CreateTitle = function()
      return noopRadioHandle
   end,
   CreateRadio = function(_, text, isSelectedFunc, _, data)
      if not probeFoundText and isSelectedFunc and isSelectedFunc(data) then
         probeFoundText = text
      end
      return noopRadioHandle
   end,
}
-- end: GenerateMenu helpers

function CrossHotbarDropdownMixin:GenerateMenu()
   if not self.generator then return end

   local isOpen = (sharedPopup and sharedPopup.owner == self)
   if not isOpen then
      if self.selectedTextGetter then
         self:SetText(self.selectedTextGetter() or self.defaultText)
         return
      end
      probeFoundText = nil
      self.generator(self, probeRootDescription)
      local found = probeFoundText
      probeFoundText = nil
      self:SetText(found or self.defaultText)
      return
   end

   local entries, maxHeight, accordionMode = self:BuildEntries()
   local foundSelectedText = nil
   for _, entry in ipairs(entries) do
      if not entry.isTitle and entry.isSelected then
         if entry.isSelected(entry.data) then
            foundSelectedText = entry.text
            break
         end
      end
   end
   self:SetText(foundSelectedText or self.defaultText)

   sharedPopup.cachedEntries = entries
   sharedPopup.cachedMaxHeight = maxHeight
   sharedPopup.accordionMode = accordionMode
   sharedPopup:Render(nil)
end

function CrossHotbarDropdownMixin:OpenMenu()
   local now = GetTime()
   if now - self.lastToggleTime < 0.15 then
      return
   end
   self.lastToggleTime = now

   local popup = GetSharedPopup()
   if popup:IsShown() and popup.owner == self then
      popup:Hide()
      return
   end

   popup:Hide()
   popup.owner = self
   popup.expandedCat = nil
   popup.scrollFrame:SetVerticalScroll(0)
   self:GenerateMenu()

   popup:ClearAllPoints()
   popup:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
   CoreUI.ActivePopup = popup
   popup:Show()
   popup:ScrollToSelected(true)
   popup:UpdateHighlight()
end
