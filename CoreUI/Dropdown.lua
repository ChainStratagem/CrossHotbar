local ADDON, addon = ...
local CoreUI = addon.CoreUI

-------------------------------------------------------------------------------
-- Single Shared Popup Dropdown Mixin
-------------------------------------------------------------------------------

CrossHotbarDropdownMixin = {}

local sharedPopup = nil

local function GetSharedPopup()
   if sharedPopup then
      return sharedPopup
   end

   local popup = CreateFrame("Frame", ADDON .. "DropdownPopupFrame", UIParent, "CrossHotbarDialogTemplate")
   popup:SetFrameStrata("FULLSCREEN_DIALOG")
   CoreUI:RegisterModal(popup, true)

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

   function popup:SyncGamepadNav()
      local useNav = CoreUI:IsGamepadNavEnabled()
      self:EnableGamePadButton(useNav)
      if not InCombatLockdown() then
         self:SetPropagateKeyboardInput(not useNav)
      end
      if not useNav then
         self.heldDir = nil
      end
      if self:IsShown() then
         self:UpdateHighlight()
      end
   end

   function popup:UpdateHighlight()
      local useNav = CoreUI:IsGamepadNavEnabled()
      for idx, rowBtn in ipairs(self.selectableRows) do
         if useNav and idx == self.selectedIndex then
            rowBtn:LockHighlight()
            CoreUI:ShowWidgetTooltip(rowBtn)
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
      p:SyncGamepadNav()
   end)
   popup:SetScript("OnHide", function(p)
      p.heldDir = nil
      p.owner = nil
      p:UnregisterEvent("GLOBAL_MOUSE_DOWN")
      GameTooltip:Hide()
   end)
   popup:HookScript("OnEvent", function(p, event)
      if event == "GLOBAL_MOUSE_DOWN" then
         local overOwner = p.owner and p.owner:IsMouseOver()
         if not p:IsMouseOver() and not overOwner then
            p:Hide()
         end
      end
   end)

   popup:SyncGamepadNav()
   CoreUI:RegisterNavSyncCallback(function()
      popup:SyncGamepadNav()
   end)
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
      if not CoreUI:IsGamepadNavEnabled() then
         return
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
               CoreUI:ShowWidgetTooltip(r)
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
   CoreUI.ActivePopup = popup
   popup:Show()
   popup:ScrollToSelected(true)
   popup:UpdateHighlight()
end
