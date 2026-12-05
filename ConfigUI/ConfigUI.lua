local ADDON, addon = ...
local locale = addon.Locale

local ConfigUI = {
   preset = 0,
   Inset = 16,
   ConfigSpacing = 20,
   TextHeight = 20,
   SymbolHeight = 32,
   SymbolWidth = 32,
   ButtonWidth = 80,
   ButtonHeight = 24,
   TabWidth = 64,
   TabHeight = 32,
   DropDownSpacing = 20,
   EditBoxHeight = 30,
   EditBoxSpacing = 30,
   ConfigFrame = nil,
   ContentArea = nil,
   category = nil,
   layout = nil,
   pages = {},
   activePageIndex = 1,
   RefreshCallbacks = {}
}


-- AI enters chat 
-- I used AI to refactor and add features to the ConfigUI.
-- The Gamepad Mode tainting is pretty hard to workaround
-- and getting interal gamepad navigation is a nice bonus feature.
-- I may breakout things out in the future if its logical.

-------------------------------------------------------------------------------
-- Dynamic PadActions Binding Lookup
-------------------------------------------------------------------------------

local function IsPadBind(pressedButton, slotKey, fallbackPad)
   local padActions = addon.Config and addon.Config.PadActions
   local slot = padActions and padActions[slotKey]
   local bound = slot and slot.BIND
   if bound and bound ~= "" and bound ~= "NONE" and bound:sub(1, 3) == "PAD" then
      return pressedButton == bound
   end
   return pressedButton == fallbackPad
end

-------------------------------------------------------------------------------
-- Single Shared Popup Dropdown Mixin
-------------------------------------------------------------------------------

CrossHotbarDropdownMixin = {}

local sharedPopup = nil

local function GetSharedPopup()
   if sharedPopup then
      return sharedPopup
   end

   local popup = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
   popup:SetFrameStrata("FULLSCREEN_DIALOG")
   popup:SetToplevel(true)
   popup:EnableMouse(true)
   popup:SetClampedToScreen(true)
   popup:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 16, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 }
   })
   popup:Hide()

   popup.owner = nil
   popup.rows = {}
   popup.selectableRows = {}
   popup.selectedIndex = 1
   popup.heldDir = nil
   popup.repeatTimer = 0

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
            ConfigUI:ShowWidgetTooltip(rowBtn)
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
      local viewH = sf:GetHeight()
      if not viewH or viewH <= 0 then
         viewH = math.max(rowH, (self:GetHeight() or 0) - 16)
      end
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
      p:UnregisterEvent("GLOBAL_MOUSE_DOWN")
      GameTooltip:Hide()
   end)
   popup:SetScript("OnEvent", function(p, event)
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
      if (p.heldDir == "DPADD" and IsPadBind(button, "DPADD", "PADDDOWN"))
         or (p.heldDir == "DPADU" and IsPadBind(button, "DPADU", "PADDUP"))
      then
         p.heldDir = nil
      end
   end)
   popup:SetScript("OnGamePadButtonDown", function(p, button)
      if #p.selectableRows == 0 then
         p:Hide()
         return
      end
      if IsPadBind(button, "DPADD", "PADDDOWN") then
         p:Step("DPADD")
         p.heldDir = "DPADD"
         p.repeatTimer = 0.35
      elseif IsPadBind(button, "DPADU", "PADDUP") then
         p:Step("DPADU")
         p.heldDir = "DPADU"
         p.repeatTimer = 0.35
      elseif IsPadBind(button, "FACED", "PAD1") then
         p.heldDir = nil
         local rowBtn = p.selectableRows[p.selectedIndex]
         if rowBtn then rowBtn:Click() end
      elseif IsPadBind(button, "FACER", "PAD2") then
         p.heldDir = nil
         p:Hide()
      end
   end)

   sharedPopup = popup
   return popup
end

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

function CrossHotbarDropdownMixin:SetupMenu(generatorFunc)
   self.generator = generatorFunc
   self:GenerateMenu()
end

function CrossHotbarDropdownMixin:Update()
   self:GenerateMenu()
end

function CrossHotbarDropdownMixin:BuildEntries()
   local entries = {}
   local maxHeight = 240
   if not self.generator then
      return entries, maxHeight
   end

   local rootDescription = {
      SetScrollMode = function(_, height)
         if height and height > 60 then
            maxHeight = math.min(320, height)
         end
      end,
      CreateTitle = function(_, text)
         table.insert(entries, { isTitle = true, text = text })
      end,
      CreateRadio = function(_, text, isSelectedFunc, onSelectFunc, data)
         local entry = {
            isTitle = false,
            text = text,
            isSelected = isSelectedFunc,
            onSelect = onSelectFunc,
            data = data,
            tooltipFunc = nil,
         }
         table.insert(entries, entry)
         return {
            SetTooltip = function(_, tipFunc)
               entry.tooltipFunc = tipFunc
            end
         }
      end,
   }

   self.generator(self, rootDescription)
   return entries, maxHeight
end

function CrossHotbarDropdownMixin:GenerateMenu()
   if not self.generator then return end

   local entries, maxHeight = self:BuildEntries()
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

   -- Only populate popup rows if this dropdown is currently open
   if not (sharedPopup and sharedPopup.owner == self) then
      return
   end

   local popup = sharedPopup
   wipe(popup.selectableRows)
   popup.selectedIndex = 1
   local rowH = 22
   local innerW = math.max(self:GetWidth(), 160)
   local scrollChild = popup.scrollChild

   for idx, entry in ipairs(entries) do
      local row = popup.rows[idx]
      if not row then
         row = CreateFrame("Button", nil, scrollChild)
         row:SetHeight(rowH)
         row:SetHighlightTexture(
            "Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD"
         )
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
         popup.rows[idx] = row
      end

      row._chbOffsetY = (idx - 1) * rowH
      row:SetPoint("TOPLEFT", 0, -row._chbOffsetY)

      if entry.isTitle then
         row.bullet:SetText("")
         row.label:ClearAllPoints()
         row.label:SetPoint("LEFT", 6, 0)
         row.label:SetPoint("RIGHT", -6, 0)
         row.label:SetFontObject("GameFontNormalSmall")
         row.label:SetText(entry.text)
         innerW = math.max(innerW, math.ceil(row.label:GetUnboundedStringWidth()) + 16)
         row:Disable()
         row:SetScript("OnMouseDown", nil)
         row:SetScript("OnClick", nil)
         row:SetScript("OnEnter", nil)
         row:SetScript("OnLeave", nil)
      else
         local checked = entry.isSelected and entry.isSelected(entry.data)
         row.bullet:SetText(checked and "|cff00ff00•|r" or "")
         row.label:ClearAllPoints()
         row.label:SetPoint("LEFT", 20, 0)
         row.label:SetPoint("RIGHT", -6, 0)
         row.label:SetFontObject("GameFontHighlightSmall")
         row.label:SetText(tostring(entry.text))
         innerW = math.max(innerW, math.ceil(row.label:GetUnboundedStringWidth()) + 30)
         row:Enable()
         table.insert(popup.selectableRows, row)
         if checked then
            popup.selectedIndex = #popup.selectableRows
         end

         local function SelectThisItem()
            self:SetText(entry.text)
            popup:Hide()
            if entry.onSelect then
               entry.onSelect(entry.data)
            end
         end

         row:SetScript("OnMouseDown", SelectThisItem)
         row:SetScript("OnClick", SelectThisItem)

         if entry.tooltipFunc then
            row._chbTooltipTitle = entry.text
            row._chbTooltipFunc = entry.tooltipFunc
            row:SetScript("OnEnter", function(r)
                             ConfigUI:ShowWidgetTooltip(r)
            end)
            row:SetScript("OnLeave", function()
                             GameTooltip:Hide()
            end)
         else
            row._chbTooltipTitle = nil
            row._chbTooltipFunc = nil
            row:SetScript("OnEnter", nil)
            row:SetScript("OnLeave", nil)
         end
      end
      row:Show()
   end

   scrollChild:SetWidth(innerW)
   for idx = 1, #entries do
      popup.rows[idx]:SetWidth(innerW)
   end

   for idx = #entries + 1, #popup.rows do
      popup.rows[idx]:Hide()
   end

   local totalH = math.max(rowH, #entries * rowH)
   scrollChild:SetHeight(totalH)
   popup:SetSize(innerW + 36, math.min(maxHeight, totalH + 16))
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
   popup.scrollFrame:SetVerticalScroll(0)
   self:GenerateMenu()

   popup:ClearAllPoints()
   popup:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
   ConfigUI.ActivePopup = popup
   popup:Show()
   popup:ScrollToSelected(true)
   popup:UpdateHighlight()
end

-------------------------------------------------------------------------------
-- Core Utilities & Refresh
-------------------------------------------------------------------------------

function ConfigUI:UpdateFooterLegend()
   if not self.FooterLegend then return end
   local trigL = addon:GetButtonIcon("TRIGL")
   local trigR = addon:GetButtonIcon("TRIGR")
   local dpadU = addon:GetButtonIcon("DPADU")
   local dpadD = addon:GetButtonIcon("DPADD")
   local faceD = addon:GetButtonIcon("FACED")
   local faceR = addon:GetButtonIcon("FACER")
   local spadL = addon:GetButtonIcon("SPADL")
   local spadR = addon:GetButtonIcon("SPADR")

   self.FooterLegend:SetText(
      trigL .. trigR .. " " .. locale.CONFIG_FOOTER_PAGES .. "    "
      .. dpadU .. dpadD .. " " .. locale.CONFIG_FOOTER_NAVIGATE .. "    "
      .. faceD .. " " .. locale.CONFIG_FOOTER_SELECT .. "    "
      .. faceR .. " " .. locale.CONFIG_FOOTER_BACK_CLOSE .. "    "
      .. spadL .. spadR .. " " .. locale.CONFIG_FOOTER_ACTION_TABS
   )
end

function ConfigUI:ShowWidgetTooltip(frame)
   if not frame then return end
   if frame._chbTooltipFunc then
      GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
      GameTooltip:ClearLines()
      frame._chbTooltipFunc(GameTooltip, { text = frame._chbTooltipTitle or "" })
      GameTooltip:Show()
   elseif frame._chbTooltipText then
      GameTooltip:SetOwner(frame, "ANCHOR_TOP")
      GameTooltip:ClearLines()
      GameTooltip:SetText(frame._chbTooltipText, 1, 1, 1, 1, frame._chbTooltipWrap)
      GameTooltip:Show()
   else
      GameTooltip:Hide()
   end
end

function ConfigUI:AddToolTip(frame, text, wrap)
   if not text then return end
   frame._chbTooltipText = text
   frame._chbTooltipWrap = wrap
   frame:SetScript("OnEnter", function(self)
      ConfigUI:ShowWidgetTooltip(self)
   end)
   frame:SetScript("OnLeave", function()
      GameTooltip:Hide()
   end)
end

function ConfigUI:AddRefreshCallback(frame, func)
   if self.RefreshCallbacks[frame] == nil then
      self.RefreshCallbacks[frame] = {}
   end
   table.insert(self.RefreshCallbacks[frame], func)
end

function ConfigUI:Refresh(updated)
   for frame, callbacks in pairs(self.RefreshCallbacks) do
      if frame:IsVisible() then
         for _, callback in ipairs(callbacks) do
            callback()
         end
      end
   end

   if self.NavLeftHint then
      self.NavLeftHint:SetText(addon:GetButtonIcon("TRIGL"))
   end
   if self.NavRightHint then
      self.NavRightHint:SetText(addon:GetButtonIcon("TRIGR"))
   end
   
   self:UpdateFooterLegend()

   addon:ApplyConfig(updated)
end

function ConfigUI:OnConfigInit()
   ConfigUI.preset = CrossHotbar_DB.ActivePreset
   self.reloadPending = false
end

function ConfigUI:MarkReloadRequired()
   if SettingsPanel and SettingsPanel:IsShown() then
      self.reloadPending = true
   else
      self:ShowReloadNotice()
   end
end

function ConfigUI:ClearLayout()
   local foundTaint = false
   local layoutInfo = C_EditMode.GetLayouts()
   for _, layout in ipairs(layoutInfo.layouts) do
      for _, system in ipairs(layout.systems) do
         if system.anchorInfo and system.anchorInfo.relativeTo then
            if string.find(system.anchorInfo.relativeTo, "Crosshotbar") then
               system.anchorInfo.relativeTo = UIParent:GetName()
               foundTaint = true
            end
         end
      end
   end
   if foundTaint then
      print(locale.CHAT_EDITMODE_REMOVED)
      C_EditMode.SaveLayouts(layoutInfo)
   else
      print(locale.CHAT_EDITMODE_NO_TAINT)
   end
end

function ConfigUI:CloseActiveMenus()
   if sharedPopup and sharedPopup:IsShown() then
      sharedPopup:Hide()
   end
   if colorPickerPopup and colorPickerPopup:IsShown() then
      colorPickerPopup:Hide()
   end
   self.ActivePopup = nil
end

function ConfigUI:CreateChevronHighlight(parent)
   local highlight = CreateFrame("Frame", nil, parent)
   highlight:SetSize(24, 24)
   highlight:SetFrameStrata("FULLSCREEN_DIALOG")

   local chevron = highlight:CreateTexture(nil, "OVERLAY")
   chevron:SetAllPoints(highlight)

   if C_Texture and C_Texture.GetAtlasInfo then
      if C_Texture.GetAtlasInfo("Gamepad-Focus-Arrow") then
         chevron:SetAtlas("Gamepad-Focus-Arrow", false)
      elseif C_Texture.GetAtlasInfo("common-icon-forwardarrow") then
         chevron:SetAtlas("common-icon-forwardarrow", false)
         chevron:SetVertexColor(1, 0.85, 0.1, 1)
      else
         chevron:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
         chevron:SetVertexColor(1, 1, 0, 1)
      end
   else
      chevron:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
      chevron:SetVertexColor(1, 1, 0, 1)
   end

   highlight:Hide()

   local animGroup = chevron:CreateAnimationGroup()
   animGroup:SetLooping("REPEAT")

   local moveOut = animGroup:CreateAnimation("Translation")
   moveOut:SetOrder(1)
   moveOut:SetOffset(-4, 0)
   moveOut:SetDuration(0.40)
   moveOut:SetSmoothing("IN_OUT")

   local moveBack = animGroup:CreateAnimation("Translation")
   moveBack:SetOrder(2)
   moveBack:SetOffset(4, 0)
   moveBack:SetDuration(0.40)
   moveBack:SetSmoothing("IN_OUT")

   highlight:SetScript("OnShow", function()
      if not animGroup:IsPlaying() then
         animGroup:Play()
      end
   end)
   highlight:SetScript("OnHide", function()
      animGroup:Stop()
   end)

   return highlight
end

local colorPickerPopup = nil

local PRESET_COLORS = {
   { 1.0, 1.0, 1.0 }, -- White
   { 0.2, 1.0, 0.6 }, -- Mint Green
   { 1.0, 0.82, 0.0 }, -- Gold
   { 0.0, 0.9, 1.0 }, -- Cyan
   { 0.25, 0.55, 1.0 }, -- Sky Blue
   { 1.0, 0.45, 0.1 }, -- Orange
   { 1.0, 0.15, 0.15 }, -- Red
   { 0.8, 0.3, 1.0 }, -- Violet
}

function ConfigUI:OpenColorPicker(initR, initG, initB, onChanged)
   self:CloseActiveMenus()

   if not colorPickerPopup then
      local cp = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
      cp:SetSize(280, 230)
      cp:SetPoint("CENTER")
      cp:SetFrameStrata("FULLSCREEN_DIALOG")
      cp:SetToplevel(true)
      cp:EnableMouse(true)
      cp:SetMovable(true)
      cp:RegisterForDrag("LeftButton")
      cp:SetScript("OnDragStart", cp.StartMoving)
      cp:SetScript("OnDragStop", cp.StopMovingOrSizing)
      cp:SetClampedToScreen(true)
      cp:SetBackdrop({
         bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
         edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
         tile = true, tileSize = 16, edgeSize = 16,
         insets = { left = 4, right = 4, top = 4, bottom = 4 }
      })

      local title = cp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      title:SetPoint("TOP", 0, -12)
      title:SetText(locale.CONFIG_COLOR_PICKER_TITLE)

      -- Live New vs Original swatch preview
      local newSwatch = cp:CreateTexture(nil, "ARTWORK")
      newSwatch:SetSize(36, 22)
      newSwatch:SetPoint("TOPLEFT", 16, -34)
      cp.newSwatch = newSwatch

      local oldSwatch = cp:CreateTexture(nil, "ARTWORK")
      oldSwatch:SetSize(36, 22)
      oldSwatch:SetPoint("LEFT", newSwatch, "RIGHT", 2, 0)
      cp.oldSwatch = oldSwatch

      local previewLbl = cp:CreateFontString(
         nil, "OVERLAY", "GameFontHighlightSmall"
      )
      previewLbl:SetPoint("LEFT", oldSwatch, "RIGHT", 8, 0)
      previewLbl:SetText(locale.CONFIG_COLOR_PICKER_PREVIEW)

      -- Row 1: 8 Preset Color Buttons
      cp.presetBtns = {}
      cp.presetIdx = 1
      for i, rgb in ipairs(PRESET_COLORS) do
         local btn = CreateFrame("Button", nil, cp, "BackdropTemplate")
         btn:SetSize(26, 20)
         if i == 1 then
            btn:SetPoint("TOPLEFT", newSwatch, "BOTTOMLEFT", 0, -10)
         else
            btn:SetPoint("LEFT", cp.presetBtns[i - 1], "RIGHT", 5, 0)
         end
         btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
         })
         btn:SetBackdropColor(rgb[1], rgb[2], rgb[3], 1)
         btn:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
         btn:SetScript("OnClick", function()
            cp.presetIdx = i
            cp:SetRGB(rgb[1], rgb[2], rgb[3])
         end)
         cp.presetBtns[i] = btn
      end

      -- Rows 2-4: R, G, B Sliders
      cp.sliders = {}
      local channels = {
         { name = locale.CONFIG_COLOR_RED,   color = { 1, 0.3, 0.3 } },
         { name = locale.CONFIG_COLOR_GREEN, color = { 0.3, 1, 0.3 } },
         { name = locale.CONFIG_COLOR_BLUE,  color = { 0.4, 0.6, 1 } },
      }

      for idx, ch in ipairs(channels) do
         local rowY = -98 - (idx - 1) * 28
         local lbl = cp:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
         lbl:SetPoint("TOPLEFT", 16, rowY)
         lbl:SetWidth(42)
         lbl:SetJustifyH("LEFT")
         lbl:SetTextColor(unpack(ch.color))
         lbl:SetText(ch.name)

         local slider = CreateFrame(
            "Slider", nil, cp, "OptionsSliderTemplate"
         )
         slider:SetPoint("LEFT", lbl, "RIGHT", 6, 0)
         slider:SetWidth(155)
         slider:SetMinMaxValues(0, 100)
         slider:SetValueStep(1)
         slider:SetObeyStepOnDrag(true)
         if slider.Low then slider.Low:SetText("") end
         if slider.High then slider.High:SetText("") end
         if slider.Text then slider.Text:SetText("") end

         local valText = cp:CreateFontString(
            nil, "OVERLAY", "GameFontHighlightSmall"
         )
         valText:SetPoint("LEFT", slider, "RIGHT", 8, 0)
         valText:SetWidth(36)
         valText:SetJustifyH("RIGHT")
         slider.valText = valText

         slider:SetScript("OnValueChanged", function(s, val)
            val = math.floor(val + 0.5)
            s.valText:SetText(val .. "%")
            if not cp.updating then
               cp:ApplyFromSliders()
            end
         end)

         cp.sliders[idx] = slider
      end

      -- Row 5: Okay / Cancel Buttons
      local okBtn = CreateFrame("Button", nil, cp, "UIPanelButtonTemplate")
      okBtn:SetSize(90, 24)
      okBtn:SetPoint("BOTTOMLEFT", 32, 12)
      okBtn:SetText(locale.COMMON_OKAY)
      okBtn:SetScript("OnClick", function()
         cp:Hide()
      end)
      cp.okBtn = okBtn

      local cancelBtn = CreateFrame("Button", nil, cp, "UIPanelButtonTemplate")
      cancelBtn:SetSize(90, 24)
      cancelBtn:SetPoint("BOTTOMRIGHT", -32, 12)
      cancelBtn:SetText(locale.COMMON_CANCEL)
      cancelBtn:SetScript("OnClick", function()
         if cp.callback and cp.origRGB then
            cp.callback(cp.origRGB)
         end
         cp:Hide()
      end)
      cp.cancelBtn = cancelBtn

      -- Focus cursor bar for active row (1=Presets, 2=R, 3=G, 4=B, 5=Buttons)
      local cpHighlight = self:CreateChevronHighlight(cp)
      cp.highlight = cpHighlight
      cp.focusRow = 1
      cp.focusBtnCol = 1
      cp.heldDir = nil
      cp.repeatTimer = 0

      function cp:UpdateRowFocus()
         for i, b in ipairs(self.presetBtns) do
            if self.focusRow == 1 and i == self.presetIdx then
               b:SetBackdropBorderColor(0.85, 0.85, 0.85, 1)
            else
               b:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
            end
         end

         local anchorWidget
         if self.focusRow == 1 then
            anchorWidget = self.presetBtns[self.presetIdx] or self.presetBtns[1]
         elseif self.focusRow >= 2 and self.focusRow <= 4 then
            anchorWidget = self.sliders[self.focusRow - 1]
         else
            anchorWidget = (self.focusBtnCol == 1)
               and self.okBtn or self.cancelBtn
         end

         cpHighlight:SetFrameStrata("FULLSCREEN_DIALOG")
         cpHighlight:SetFrameLevel(anchorWidget:GetFrameLevel() + 10)
         cpHighlight:ClearAllPoints()
         cpHighlight:SetPoint("RIGHT", anchorWidget, "LEFT", -2, 0)
         cpHighlight:Show()
      end

      function cp:SetRGB(r, g, b)
         self.updating = true
         self.curRGB = { r, g, b }
         self.newSwatch:SetColorTexture(r, g, b, 1)
         self.sliders[1]:SetValue(math.floor(r * 100 + 0.5))
         self.sliders[2]:SetValue(math.floor(g * 100 + 0.5))
         self.sliders[3]:SetValue(math.floor(b * 100 + 0.5))
         self.updating = false
         if self.callback then
            self.callback({ r, g, b })
         end
      end

      function cp:ApplyFromSliders()
         local r = self.sliders[1]:GetValue() / 100
         local g = self.sliders[2]:GetValue() / 100
         local b = self.sliders[3]:GetValue() / 100
         self.curRGB = { r, g, b }
         self.newSwatch:SetColorTexture(r, g, b, 1)
         if self.callback then
            self.callback({ r, g, b })
         end
      end

      function cp:StepNav(dirSlot)
         if dirSlot == "DPADU" then
            self.focusRow = ((self.focusRow - 2) % 5) + 1
            self:UpdateRowFocus()
         elseif dirSlot == "DPADD" then
            self.focusRow = (self.focusRow % 5) + 1
            self:UpdateRowFocus()
         elseif dirSlot == "DPADL" or dirSlot == "DPADR" then
            local delta = (dirSlot == "DPADR") and 1 or -1
            if self.focusRow == 1 then
               self.presetIdx = ((self.presetIdx - 1 + delta) % #self.presetBtns) + 1
               local rgb = PRESET_COLORS[self.presetIdx]
               self:SetRGB(rgb[1], rgb[2], rgb[3])
               self:UpdateRowFocus()
            elseif self.focusRow >= 2 and self.focusRow <= 4 then
               local sl = self.sliders[self.focusRow - 1]
               sl:SetValue(math.max(0, math.min(100, sl:GetValue() + delta * 5)))
            else
               self.focusBtnCol = (self.focusBtnCol == 1) and 2 or 1
               self:UpdateRowFocus()
            end
         end
      end

      cp:EnableGamePadButton(true)
      cp:EnableGamePadStick(true)
      if not InCombatLockdown() then
         cp:SetPropagateKeyboardInput(false)
      end
      cp:SetScript("OnUpdate", function(selfCp, elapsed)
         if not selfCp.heldDir or not selfCp:IsVisible() then
            selfCp.heldDir = nil
            return
         end
         selfCp.repeatTimer = selfCp.repeatTimer - elapsed
         if selfCp.repeatTimer <= 0 then
            selfCp:StepNav(selfCp.heldDir)
            selfCp.repeatTimer = 0.08
         end
      end)

      cp:SetScript("OnGamePadStick", function(selfCp, stick, x, y, len)
         if stick == "Left" and len and len > 0.2 then
            if selfCp.focusRow >= 2 and selfCp.focusRow <= 4 then
               local sl = selfCp.sliders[selfCp.focusRow - 1]
               sl:SetValue(math.max(0, math.min(100, sl:GetValue() + x * 2.5)))
            end
         end
      end)

      cp:SetScript("OnGamePadButtonUp", function(selfCp, button)
         if not selfCp.heldDir then return end
         if (selfCp.heldDir == "DPADD" and IsPadBind(button, "DPADD", "PADDDOWN"))
            or (selfCp.heldDir == "DPADU" and IsPadBind(button, "DPADU", "PADDUP"))
            or (selfCp.heldDir == "DPADR" and IsPadBind(button, "DPADR", "PADDRIGHT"))
            or (selfCp.heldDir == "DPADL" and IsPadBind(button, "DPADL", "PADDLEFT"))
         then
            selfCp.heldDir = nil
         end
      end)

      cp:SetScript("OnGamePadButtonDown", function(selfCp, button)
         if IsPadBind(button, "DPADD", "PADDDOWN") then
            selfCp:StepNav("DPADD")
            selfCp.heldDir = "DPADD"
            selfCp.repeatTimer = 0.35
         elseif IsPadBind(button, "DPADU", "PADDUP") then
            selfCp:StepNav("DPADU")
            selfCp.heldDir = "DPADU"
            selfCp.repeatTimer = 0.35
         elseif IsPadBind(button, "DPADR", "PADDRIGHT") then
            selfCp:StepNav("DPADR")
            selfCp.heldDir = "DPADR"
            selfCp.repeatTimer = 0.35
         elseif IsPadBind(button, "DPADL", "PADDLEFT") then
            selfCp:StepNav("DPADL")
            selfCp.heldDir = "DPADL"
            selfCp.repeatTimer = 0.35
         elseif IsPadBind(button, "FACED", "PAD1") then
            selfCp.heldDir = nil
            if selfCp.focusRow == 5 then
               local btn = (selfCp.focusBtnCol == 1)
                  and selfCp.okBtn or selfCp.cancelBtn
               btn:Click()
            else
               selfCp.okBtn:Click()
            end
         elseif IsPadBind(button, "FACER", "PAD2") then
            selfCp.heldDir = nil
            selfCp.cancelBtn:Click()
         end
      end)

      cp:SetScript("OnHide", function(selfCp)
         selfCp.heldDir = nil
      end)

      colorPickerPopup = cp
   end

   colorPickerPopup.origRGB = { initR, initG, initB }
   colorPickerPopup.callback = onChanged
   colorPickerPopup.oldSwatch:SetColorTexture(initR, initG, initB, 1)
   colorPickerPopup.focusRow = 1
   colorPickerPopup.focusBtnCol = 1
   colorPickerPopup:SetRGB(initR, initG, initB)
   colorPickerPopup:UpdateRowFocus()
   colorPickerPopup:Show()
end

local confirmPopup = nil

function ConfigUI:ConfirmDialog(message, onConfirm)
   self:CloseActiveMenus()

   if not confirmPopup then
      local dlg = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
      dlg:SetSize(300, 120)
      dlg:SetPoint("CENTER")
      dlg:SetFrameStrata("FULLSCREEN_DIALOG")
      dlg:SetToplevel(true)
      dlg:EnableMouse(true)
      dlg:SetClampedToScreen(true)
      dlg:SetBackdrop({
         bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
         edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
         tile = true, tileSize = 16, edgeSize = 16,
         insets = { left = 4, right = 4, top = 4, bottom = 4 }
      })

      local msgText = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      msgText:SetPoint("TOPLEFT", 18, -18)
      msgText:SetPoint("TOPRIGHT", -18, -18)
      msgText:SetJustifyH("CENTER")
      dlg.msgText = msgText

      local yesBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
      yesBtn:SetSize(96, 24)
      yesBtn:SetPoint("BOTTOMLEFT", 34, 16)
      yesBtn:SetText(locale.COMMON_DELETE)
      yesBtn:SetScript("OnClick", function()
         local cb = dlg.onConfirm
         dlg:Hide()
         if cb then cb() end
      end)
      dlg.yesBtn = yesBtn

      local noBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
      noBtn:SetSize(96, 24)
      noBtn:SetPoint("BOTTOMRIGHT", -34, 16)
      noBtn:SetText(locale.COMMON_CANCEL)
      noBtn:SetScript("OnClick", function()
         dlg:Hide()
      end)
      dlg.noBtn = noBtn

      local chevron = self:CreateChevronHighlight(dlg)
      dlg.col = 2 -- Default focus on Cancel for safety

      function dlg:UpdateFocus()
         local target = (self.col == 1) and self.yesBtn or self.noBtn
         chevron:SetFrameStrata("FULLSCREEN_DIALOG")
         chevron:SetFrameLevel(target:GetFrameLevel() + 10)
         chevron:ClearAllPoints()
         chevron:SetPoint("RIGHT", target, "LEFT", -2, 0)
         chevron:Show()
      end

      yesBtn:HookScript("OnMouseDown", function()
         dlg.col = 1
         dlg:UpdateFocus()
      end)
      noBtn:HookScript("OnMouseDown", function()
         dlg.col = 2
         dlg:UpdateFocus()
      end)

      dlg:EnableGamePadButton(true)
      
      if not InCombatLockdown() then
         dlg:SetPropagateKeyboardInput(false)
      end
      
      dlg:SetScript("OnGamePadButtonDown", function(selfDlg, button)
         if IsPadBind(button, "DPADL", "PADDLEFT")
            or IsPadBind(button, "DPADR", "PADDRIGHT")
         then
            selfDlg.col = (selfDlg.col == 1) and 2 or 1
            selfDlg:UpdateFocus()
         elseif IsPadBind(button, "FACED", "PAD1") then
            local btn = (selfDlg.col == 1) and selfDlg.yesBtn or selfDlg.noBtn
            btn:Click()
         elseif IsPadBind(button, "FACER", "PAD2") then
            selfDlg:Hide()
         end
      end)

      confirmPopup = dlg
   end

   confirmPopup.msgText:SetText(message)
   confirmPopup.onConfirm = onConfirm
   confirmPopup.col = 2
   confirmPopup:UpdateFocus()
   confirmPopup:Show()
end

local reloadPopup = nil

function ConfigUI:ShowReloadNotice()
   if InCombatLockdown() then return end

   if not reloadPopup then
      local dlg = CreateFrame("Frame", ADDON .. "ReloadNoticeFrame", UIParent, "BackdropTemplate")
      dlg:SetSize(360, 128)
      dlg:SetPoint("CENTER")
      dlg:SetFrameStrata("FULLSCREEN_DIALOG")
      dlg:SetToplevel(true)
      dlg:EnableMouse(true)
      dlg:SetClampedToScreen(true)
      dlg:SetBackdrop({
         bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
         edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
         tile = true, tileSize = 16, edgeSize = 16,
         insets = { left = 4, right = 4, top = 4, bottom = 4 }
      })

      local msgText = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      msgText:SetPoint("TOPLEFT", 20, -20)
      msgText:SetPoint("TOPRIGHT", -20, -20)
      msgText:SetJustifyH("CENTER")
      dlg.msgText = msgText

      local okBtn = CreateFrame("Button", ADDON .. "ReloadNoticeOkayButton", dlg, "UIPanelButtonTemplate")
      okBtn:SetSize(100, 24)
      okBtn:SetPoint("BOTTOM", 0, 16)
      okBtn:SetText(locale.COMMON_OKAY)
      okBtn:SetScript("OnClick", function()
         dlg:Hide()
      end)
      dlg.okBtn = okBtn

      dlg:SetScript("OnShow", function(selfDlg)
         if not InCombatLockdown() then
            local padActions = addon.Config and addon.Config.PadActions
            local faced = (padActions and padActions.FACED and padActions.FACED.BIND) or "PAD1"
            local facer = (padActions and padActions.FACER and padActions.FACER.BIND) or "PAD2"
            if faced ~= "" and faced ~= "NONE" then
               SetOverrideBindingClick(selfDlg, true, faced, selfDlg.okBtn:GetName())
            end
            if facer ~= "" and facer ~= "NONE" then
               SetOverrideBindingClick(selfDlg, true, facer, selfDlg.okBtn:GetName())
            end
         end
      end)

      dlg:SetScript("OnHide", function(selfDlg)
         if not InCombatLockdown() then
            ClearOverrideBindings(selfDlg)
         end
      end)

      dlg:RegisterEvent("PLAYER_REGEN_DISABLED")
      dlg:SetScript("OnEvent", function(selfDlg)
         selfDlg:Hide()
      end)

      tinsert(UISpecialFrames, dlg:GetName())
      reloadPopup = dlg
   end

   reloadPopup.msgText:SetText(locale.CONFIG_RELOAD_REQUIRED)
   reloadPopup:SetHeight(math.max(120, reloadPopup.msgText:GetStringHeight() + 72))
   reloadPopup:Show()
end

-------------------------------------------------------------------------------
-- Reusable UI Builders
-------------------------------------------------------------------------------

function ConfigUI:CreateSectionHeader(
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

function ConfigUI:CreateLabeledDropdown(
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
   -- We don't want tooltips on the dropdowns themselves.
   -- dd._chbTooltipText = tooltip
   -- dd._chbTooltipWrap = true
   if generatorFunc then
      dd:SetupMenu(generatorFunc)
   end

   return subtitle, dd
end

function ConfigUI:CreateLabeledEditBox(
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
   -- We don't need tooltips here.
   -- eb._chbTooltipText = tooltip
   -- eb._chbTooltipWrap = true
   if numeric then
      eb:SetNumeric(true)
      eb:SetJustifyH("CENTER")
   end
   if onFocusLost then
      eb:SetScript("OnEditFocusLost", onFocusLost)
   end

   return subtitle, eb
end

function ConfigUI:CreateLabeledButton(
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

function ConfigUI:SetTabButtonSelected(btn, isSelected)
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

function ConfigUI:CreateTabButton(parent, name, text, width, tooltip, onClick)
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
      ConfigUI:SetTabButtonSelected(selfBtn, selfBtn.isSelected)
   end)
   btn:HookScript("OnDisable", function(selfBtn)
      ConfigUI:SetTabButtonSelected(selfBtn, false)
   end)

   self:SetTabButtonSelected(btn, false)
   return btn
end

-------------------------------------------------------------------------------
-- Page Management & Persistent Top Bar
-------------------------------------------------------------------------------

function ConfigUI:RegisterPage(frame, name)
   frame:SetParent(self.ContentArea)
   frame:ClearAllPoints()
   frame:SetAllPoints(self.ContentArea)
   frame:Hide()

   local pageIndex = #self.pages + 1
   local navBtn = self:CreateTabButton(
      self.NavBar, nil, name, 88, nil,
      function()
         self:SelectPage(pageIndex)
      end
   )
   navBtn:SetFrameLevel(self.NavBar:GetFrameLevel() + 5)

   if pageIndex == 1 then
      navBtn:SetPoint(
         "BOTTOMLEFT", self.NavLeftHint, "BOTTOMRIGHT", 4, -3
      )
   else
      navBtn:SetPoint(
         "BOTTOMLEFT", self.pages[pageIndex - 1].button, "BOTTOMRIGHT", 4, 0
      )
   end

   if self.NavRightHint then
      self.NavRightHint:ClearAllPoints()
      self.NavRightHint:SetPoint(
         "BOTTOMLEFT", navBtn, "BOTTOMRIGHT", 4, 3
      )
   end
   
   table.insert(self.pages, {
      name = name,
      frame = frame,
      button = navBtn,
   })

   if pageIndex == 1 then
      self.activePageIndex = 1
      frame:Show()
      navBtn.isSelected = true
      self:SetTabButtonSelected(navBtn, true)
   end
end

function ConfigUI:SelectPage(index)
   if not self.pages[index] then return end
   self:CloseActiveMenus()
   self.activePageIndex = index

   for i, page in ipairs(self.pages) do
      local selected = (i == index)
      page.button.isSelected = selected
      self:SetTabButtonSelected(page.button, selected)
      page.frame:SetShown(selected)
   end
   if self.ConfigFrame and self.ConfigFrame:IsVisible() then
      self:Refresh()
   end
end

function ConfigUI:CyclePage(step)
   if #self.pages == 0 then return end
   local nextIndex = ((self.activePageIndex - 1 + step) % #self.pages) + 1
   self:SelectPage(nextIndex)
end

-------------------------------------------------------------------------------
-- 2D Gamepad Grid Navigator
-------------------------------------------------------------------------------

function ConfigUI:AttachGamepadGrid(panelFrame, scrollFrame, scrollChild, onTabCycle)
   local grid = {}
   local navRow, navCol = 1, 1
   local highlightParent = scrollChild or panelFrame

   local heldDir = nil
   local repeatTimer = 0
   local INITIAL_DELAY = 0.35
   local REPEAT_RATE = 0.08

   local highlight = CreateFrame("Frame", nil, highlightParent)
   highlight:SetSize(24, 24)
   highlight:SetFrameStrata("DIALOG")

   local chevron = highlight:CreateTexture(nil, "OVERLAY")
   chevron:SetAllPoints(highlight)

   if C_Texture and C_Texture.GetAtlasInfo then
      if C_Texture.GetAtlasInfo("Gamepad-Focus-Arrow") then
         chevron:SetAtlas("Gamepad-Focus-Arrow", false)
      elseif C_Texture.GetAtlasInfo("common-icon-forwardarrow") then
         chevron:SetAtlas("common-icon-forwardarrow", false)
         chevron:SetVertexColor(1, 0.85, 0.1, 1)
      else
         chevron:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
         chevron:SetVertexColor(1, 1, 0, 1)
      end
   else
      chevron:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
      chevron:SetVertexColor(1, 1, 0, 1)
   end

   highlight:Hide()

   local animGroup = chevron:CreateAnimationGroup()
   animGroup:SetLooping("REPEAT")

   local moveOut = animGroup:CreateAnimation("Translation")
   moveOut:SetOrder(1)
   moveOut:SetOffset(-4, 0)
   moveOut:SetDuration(0.40)
   moveOut:SetSmoothing("IN_OUT")

   local moveBack = animGroup:CreateAnimation("Translation")
   moveBack:SetOrder(2)
   moveBack:SetOffset(4, 0)
   moveBack:SetDuration(0.40)
   moveBack:SetSmoothing("IN_OUT")

   highlight:SetScript("OnShow", function()
      if not animGroup:IsPlaying() then
         animGroup:Play()
      end
   end)
   highlight:SetScript("OnHide", function()
      animGroup:Stop()
   end)

   local nav = {}
   
   local function IsModalOpen()
   return (sharedPopup and sharedPopup:IsShown())
      or (colorPickerPopup and colorPickerPopup:IsShown())
      or (confirmPopup and confirmPopup:IsShown())
   end
   
   -- Follow mouse pointer.
   local function BindMouseSync(w, r, c)
      if not w or w._chbMouseSynced then return end
      w._chbMouseSynced = true

      local function SyncToWidget()
         -- Re-locate widget in current grid in case rows changed dynamically
         for rowIdx, row in ipairs(grid) do
            for colIdx, cell in ipairs(row) do
               if cell == w then
                  navRow = rowIdx
                  navCol = colIdx
                  nav:UpdateHighlight()
                  return
               end
            end
         end
      end

      if w:HasScript("OnMouseDown") then
         w:HookScript("OnMouseDown", SyncToWidget)
      elseif w:HasScript("OnClick") then
         w:HookScript("OnClick", SyncToWidget)
      end

      if w:IsObjectType("EditBox") and w:HasScript("OnEditFocusGained") then
         w:HookScript("OnEditFocusGained", SyncToWidget)
      end
   end

   function nav:Clear()
      wipe(grid)
      navRow, navCol = 1, 1
      highlight:Hide()
   end

   function nav:AddRow(...)
      local row = {}
      for i = 1, select("#", ...) do
         local w = select(i, ...)
         if w then
            table.insert(row, w)
            BindMouseSync(w)
         end
      end
      if #row > 0 then
         table.insert(grid, row)
      end
   end

   function nav:SetRows(rowList)
      grid = rowList or {}
      for _, row in ipairs(grid) do
         for _, w in ipairs(row) do
            BindMouseSync(w)
         end
      end
      nav:UpdateHighlight()
   end

   function nav:UpdateHighlight()
      if #grid == 0 then
         highlight:Hide()
         return
      end
      navRow = math.max(1, math.min(#grid, navRow))
      navCol = math.max(1, math.min(#grid[navRow], navCol))

      local target = grid[navRow][navCol]
      if target and target:IsVisible() then
         highlight:SetFrameStrata("DIALOG")
         highlight:SetFrameLevel(target:GetFrameLevel() + 10)
         highlight:ClearAllPoints()
         highlight:SetPoint("RIGHT", target, "LEFT", -2, 0)
         highlight:Show()
         ConfigUI:ShowWidgetTooltip(target)

         if scrollFrame and scrollChild then
            if navRow == 1 then
               scrollFrame:SetVerticalScroll(0)
            elseif navRow == #grid then
               scrollFrame:SetVerticalScroll(scrollFrame:GetVerticalScrollRange())
            else
               local topOffset = (scrollChild:GetTop() or 0) - (target:GetTop() or 0)
               local currentScroll = scrollFrame:GetVerticalScroll()
               local viewHeight = scrollFrame:GetHeight() - 80
               if topOffset < currentScroll + 60 then
                  scrollFrame:SetVerticalScroll(math.max(0, topOffset - 60))
               elseif topOffset > currentScroll + viewHeight then
                  scrollFrame:SetVerticalScroll(
                     math.min(scrollFrame:GetVerticalScrollRange(), topOffset - viewHeight)
                  )
               end
            end
         end
      else
         highlight:Hide()
      end
   end

   local function StepDirection(dirSlot)
      if #grid == 0 then return end
      if dirSlot == "DPADD" then
         navRow = (navRow % #grid) + 1
         nav:UpdateHighlight()
      elseif dirSlot == "DPADU" then
         navRow = ((navRow - 2) % #grid) + 1
         nav:UpdateHighlight()
      elseif dirSlot == "DPADR" then
         navCol = (navCol % #grid[navRow]) + 1
         nav:UpdateHighlight()
      elseif dirSlot == "DPADL" then
         navCol = ((navCol - 2) % #grid[navRow]) + 1
         nav:UpdateHighlight()
      end
   end

   panelFrame:EnableGamePadButton(true)
   
   if not InCombatLockdown() then
      panelFrame:SetPropagateKeyboardInput(false)
   end
   
   panelFrame:SetScript("OnUpdate", function(self, elapsed)
      if not heldDir or not self:IsVisible() or IsModalOpen() then
         heldDir = nil
         return
      end
      if sharedPopup and sharedPopup:IsShown() then
         heldDir = nil
         return
      end
      repeatTimer = repeatTimer - elapsed
      if repeatTimer <= 0 then
         StepDirection(heldDir)
         repeatTimer = REPEAT_RATE
      end
   end)

   panelFrame:SetScript("OnGamePadButtonUp", function(_, button)
      if not heldDir then return end
      if (heldDir == "DPADD" and IsPadBind(button, "DPADD", "PADDDOWN"))
         or (heldDir == "DPADU" and IsPadBind(button, "DPADU", "PADDUP"))
         or (heldDir == "DPADR" and IsPadBind(button, "DPADR", "PADDRIGHT"))
         or (heldDir == "DPADL" and IsPadBind(button, "DPADL", "PADDLEFT"))
      then
         heldDir = nil
      end
   end)

   panelFrame:SetScript("OnGamePadButtonDown", function(self, button)
      if IsModalOpen() then
         return
      end
      if sharedPopup and sharedPopup:IsShown() then
         return
      end

      if IsPadBind(button, "FACER", "PAD2") then
         heldDir = nil
         if ConfigUI.activePageIndex ~= 1 then            
            if not InCombatLockdown() then
               self:SetPropagateKeyboardInput(false)
            end
            ConfigUI:SelectPage(1)
         else
            if not InCombatLockdown() then
               self:SetPropagateKeyboardInput(true)
            end
         end
         return
      else
         if not InCombatLockdown() then
            self:SetPropagateKeyboardInput(false)
         end
      end

      if IsPadBind(button, "TRIGR", "PADRTRIGGER") then
         heldDir = nil
         ConfigUI:CyclePage(1)
         return
      elseif IsPadBind(button, "TRIGL", "PADLTRIGGER") then
         heldDir = nil
         ConfigUI:CyclePage(-1)
         return
      end

      if #grid == 0 then return end

      if IsPadBind(button, "DPADD", "PADDDOWN") then
         StepDirection("DPADD")
         heldDir = "DPADD"
         repeatTimer = INITIAL_DELAY
      elseif IsPadBind(button, "DPADU", "PADDUP") then
         StepDirection("DPADU")
         heldDir = "DPADU"
         repeatTimer = INITIAL_DELAY
      elseif IsPadBind(button, "DPADR", "PADDRIGHT") then
         StepDirection("DPADR")
         heldDir = "DPADR"
         repeatTimer = INITIAL_DELAY
      elseif IsPadBind(button, "DPADL", "PADDLEFT") then
         StepDirection("DPADL")
         heldDir = "DPADL"
         repeatTimer = INITIAL_DELAY
      elseif onTabCycle and (
         IsPadBind(button, "SPADR", "PADRSHOULDER")
         or IsPadBind(button, "SPADL", "PADLSHOULDER")
      ) then
         heldDir = nil
         local step = IsPadBind(button, "SPADR", "PADRSHOULDER") and 1 or -1
         onTabCycle(step)
         nav:UpdateHighlight()
      elseif IsPadBind(button, "FACED", "PAD1") then
         heldDir = nil
         local target = grid[navRow][navCol]
         if target and target:IsEnabled() then
            if target.OpenMenu then
               target:OpenMenu()
            elseif target.Click then
               target:Click()
            elseif target.SetFocus then
               target:SetFocus()
            end
         end
      end
   end)

   panelFrame:HookScript("OnHide", function()
      heldDir = nil
      highlight:Hide()
      ConfigUI:CloseActiveMenus()
   end)

   return nav
end

-------------------------------------------------------------------------------
-- Main Settings Shell
-------------------------------------------------------------------------------

function ConfigUI:CreateFrame()
   self.ConfigFrame = CreateFrame("Frame", ADDON .. "ConfigFrame")
   self.ConfigFrame.name = ADDON
   self.ConfigFrame:Hide()

   self.NavBar = CreateFrame("Frame", nil, self.ConfigFrame)
   self.NavBar:SetPoint("TOPLEFT", self.ConfigFrame, "TOPLEFT", self.Inset, -10)
   self.NavBar:SetPoint("TOPRIGHT", self.ConfigFrame, "TOPRIGHT", -self.Inset, -10)
   self.NavBar:SetHeight(28)

   self.NavLeftHint = self.NavBar:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   self.NavLeftHint:SetHeight(24)
   self.NavLeftHint:SetPoint("BOTTOMLEFT", self.NavBar, "BOTTOMLEFT", 0, -2)
   self.NavLeftHint:SetJustifyH("CENTER")
   self.NavLeftHint:SetJustifyV("MIDDLE")

   self.NavRightHint = self.NavBar:CreateFontString(
      nil, "ARTWORK", "GameFontNormal"
   )
   self.NavRightHint:SetHeight(24)
   self.NavRightHint:SetJustifyH("CENTER")
   self.NavRightHint:SetJustifyV("MIDDLE")
   
   local divider = self.ConfigFrame:CreateTexture(nil, "ARTWORK")
   divider:SetColorTexture(0.5, 0.5, 0.5, 0.4)
   divider:SetHeight(1)
   divider:SetPoint("TOPLEFT", self.NavBar, "BOTTOMLEFT", 0, -4)
   divider:SetPoint("TOPRIGHT", self.NavBar, "BOTTOMRIGHT", 0, -4)

   -- Persistent bottom footer bar
   local footerDivider = self.ConfigFrame:CreateTexture(nil, "ARTWORK")
   footerDivider:SetColorTexture(0.5, 0.5, 0.5, 0.4)
   footerDivider:SetHeight(1)
   footerDivider:SetPoint(
      "BOTTOMLEFT", self.ConfigFrame, "BOTTOMLEFT", self.Inset, 34
   )
   footerDivider:SetPoint(
      "BOTTOMRIGHT", self.ConfigFrame, "BOTTOMRIGHT", -self.Inset, 34
   )

   self.FooterLegend = self.ConfigFrame:CreateFontString(
      nil, "ARTWORK", "GameFontHighlightSmall"
   )
   self.FooterLegend:SetPoint(
      "TOPLEFT", footerDivider, "BOTTOMLEFT", 4, -6
   )
   self.FooterLegend:SetPoint(
      "TOPRIGHT", footerDivider, "BOTTOMRIGHT", -4, -6
   )
   self.FooterLegend:SetJustifyH("CENTER")

   -- Content container sandwiched between top nav bar and bottom footer
   self.ContentArea = CreateFrame("Frame", nil, self.ConfigFrame)
   self.ContentArea:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", -self.Inset, -4)
   self.ContentArea:SetPoint(
      "BOTTOMRIGHT", footerDivider, "TOPRIGHT", self.Inset, 4
   )

   addon:AddInitCallback(GenerateClosure(self.OnConfigInit, self))

   self.ConfigFrame:SetScript("OnShow", function()
      self:SelectPage(self.activePageIndex or 1)
   end)

   self.category, self.layout = Settings.RegisterCanvasLayoutCategory(
      self.ConfigFrame, self.ConfigFrame.name
   )
   Settings.RegisterAddOnCategory(self.category)

   if SettingsPanel then
      SettingsPanel:HookScript("OnHide", function()
         ConfigUI:CloseActiveMenus()
         if ConfigUI.reloadPending then
            ConfigUI.reloadPending = false
            RunNextFrame(function()
               ConfigUI:ShowReloadNotice()
            end)
         end
      end)
   end

   SLASH_CROSSHOTBAR1, SLASH_CROSSHOTBAR2 = '/chb', '/wxhb'
   local function slashcmd(msg)
      if InCombatLockdown() then
         print(locale.CHAT_COMBAT_SETTINGS_BLOCKED)
         return
      end
      if msg == "clear layout" then
         self:ClearLayout()
      elseif msg == "test sync" then
         if addon.GamePad and addon.GamePad.TestContext9Bug then
            addon.GamePad:TestContext9Bug()
         end
      else
         Settings.OpenToCategory(self.category:GetID())         
         if SettingsTooltip then
            SettingsTooltip:Hide()
         end
      end
   end
   SlashCmdList["CROSSHOTBAR"] = slashcmd
end

ConfigUI:CreateFrame()
addon.ConfigUI = ConfigUI
