local ADDON, addon = ...

local config = addon.Config
local locale = addon.Locale
local CoreUI = addon.CoreUI

local DIALOG_W = 540
local DIALOG_H = 524
local PAD_X = 16
local TABLE_ROWS = 12
local ROW_HEIGHT = 24
local HEADER_HEIGHT = 22

local PAD_BINDING_COLUMNS = {
   {
      "PAD1", "PAD2", "PAD3", "PAD4", "PAD5", "PAD6",
      "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT",
      "PADLSTICK", "PADRSTICK",
   },
   {
      "PADLSHOULDER", "PADRSHOULDER", "PADLTRIGGER", "PADRTRIGGER",
      "PADFORWARD", "PADBACK", "PADSOCIAL", "PADSYSTEM",
      "PADPADDLE1", "PADPADDLE2", "PADPADDLE3", "PADPADDLE4",
   },
}

local GAMEPAD_EVENTS = {
   "GAME_PAD_ACTIVE_CHANGED",
   "GAME_PAD_CONNECTED",
   "GAME_PAD_DISCONNECTED",
   "GAME_PAD_CONFIGS_CHANGED",
}

local COLOR_GOLD  = "|cffffd100"
local COLOR_GREEN = "|cff40ff60"
local COLOR_CYAN  = "|cff80d0ff"
local COLOR_RED   = "|cffff5050"
local COLOR_MUTED = "|cff808590"

-------------------------------------------------------------------------------
-- Device Inspection Helpers
-------------------------------------------------------------------------------

-- begin: DeviceInfo
local DeviceInfo = {}

function DeviceInfo.FormatPowerLevel(level)
   local powerEnum = Enum and Enum.GamePadPowerLevel
   if not powerEnum or level == nil then
      return nil
   end
   if level == powerEnum.Wired then
      return "|cff80d0ff" .. locale.GAMEPAD_STATUS_POWER_WIRED .. "|r"
   elseif level == powerEnum.Full then
      return COLOR_GREEN .. locale.GAMEPAD_STATUS_POWER_FULL .. "|r"
   elseif level == powerEnum.Medium then
      return COLOR_GOLD .. locale.GAMEPAD_STATUS_POWER_MEDIUM .. "|r"
   elseif level == powerEnum.Low then
      return "|cffffa040" .. locale.GAMEPAD_STATUS_POWER_LOW .. "|r"
   elseif level == powerEnum.Critical then
      return COLOR_RED .. locale.GAMEPAD_STATUS_POWER_CRITICAL .. "|r"
   elseif level == powerEnum.Empty then
      return COLOR_RED .. locale.GAMEPAD_STATUS_POWER_EMPTY .. "|r"
   end
   return nil
end

function DeviceInfo.Collect()
   local info = {
      enabled = C_GamePad and C_GamePad.IsEnabled and C_GamePad.IsEnabled() or false,
      activeID = C_GamePad and C_GamePad.GetActiveDeviceID and C_GamePad.GetActiveDeviceID(),
      combinedID = C_GamePad and C_GamePad.GetCombinedDeviceID
         and C_GamePad.GetCombinedDeviceID(),
      devices = {},
      primary = nil,
   }

   if not C_GamePad or not C_GamePad.GetAllDeviceIDs then
      return info
   end

   for _, id in ipairs(C_GamePad.GetAllDeviceIDs()) do
      if id ~= info.combinedID then
         local raw = C_GamePad.GetDeviceRawState and C_GamePad.GetDeviceRawState(id)
         local mapped = C_GamePad.GetDeviceMappedState
            and C_GamePad.GetDeviceMappedState(id)
         local power = C_GamePad.GetPowerLevel and C_GamePad.GetPowerLevel(id)
         local entry = {
            id = id,
            name = (raw and raw.name) or (mapped and mapped.name) or ("Device " .. tostring(id)),
            vendorID = raw and raw.vendorID,
            productID = raw and raw.productID,
            rawButtonCount = raw and raw.rawButtons and #raw.rawButtons or nil,
            rawAxisCount = raw and raw.rawAxes and #raw.rawAxes or nil,
            labelStyle = mapped and mapped.labelStyle or nil,
            powerText = DeviceInfo.FormatPowerLevel(power),
            isActive = (id == info.activeID),
         }
         table.insert(info.devices, entry)
         if entry.isActive then
            info.primary = entry
         end
      end
   end

   if not info.primary and #info.devices > 0 then
      info.primary = info.devices[1]
   end

   if not info.primary and info.activeID and C_GamePad.GetDeviceMappedState then
      local mapped = C_GamePad.GetDeviceMappedState(info.activeID)
      if mapped and mapped.name and mapped.name ~= "" then
         info.primary = {
            id = info.activeID,
            name = mapped.name,
            labelStyle = mapped.labelStyle,
         }
      end
   end

   return info
end

function DeviceInfo.BuildSlotLookup()
   local lookup = {}
   local padActions = config and config.PadActions
   if not padActions then
      return lookup
   end
   for _, slot in ipairs(addon.GamePadButtonList) do
      local attrs = padActions[slot]
      if attrs and attrs.BIND and attrs.BIND ~= "" and attrs.BIND ~= "NONE" then
         lookup[attrs.BIND] = {
            slot = slot,
            icon = addon:GetButtonIcon(slot) or "",
            action = attrs.ACTION or "NONE",
         }
      end
   end
   return lookup
end
-- end: DeviceInfo

-------------------------------------------------------------------------------
-- GamePad Status Dialog
-------------------------------------------------------------------------------

local GamePadStatusUI = {
   dialog = nil,
}

function GamePadStatusUI:UpdateCellVisual(cell)
   local binding = cell.binding
   local isHeld = self.heldButtons[binding] and true or false
   local isDetected = self.detectedButtons[binding] and true or false
   local slotInfo = self.slotLookup[binding]

   if isHeld then
      cell.bg:SetColorTexture(0.32, 0.25, 0.06, 0.90)
      cell.dot:SetColorTexture(1.0, 0.85, 0.20, 1)
      cell.bindText:SetTextColor(1.0, 0.90, 0.35)
   elseif isDetected then
      cell.bg:SetColorTexture(0.08, 0.20, 0.11, 0.72)
      cell.dot:SetColorTexture(0.25, 0.95, 0.40, 1)
      cell.bindText:SetTextColor(0.92, 0.96, 0.92)
   else
      local alpha = (cell.rowIdx % 2 == 0) and 0.32 or 0.12
      cell.bg:SetColorTexture(0.10, 0.11, 0.14, alpha)
      cell.dot:SetColorTexture(0.32, 0.34, 0.40, 0.75)
      cell.bindText:SetTextColor(0.62, 0.65, 0.70)
   end

   if slotInfo and slotInfo.icon ~= "" then
      cell.slotText:SetText(slotInfo.icon)
   else
      cell.slotText:SetText(COLOR_MUTED .. "-|r")
   end
end

function GamePadStatusUI:UpdateLastPressed()
   local dlg = self.dialog
   if not dlg then return end

   local last = self.lastPressed
   if not last then
      dlg.lastValueText:SetText(COLOR_MUTED .. locale.GAMEPAD_STATUS_PRESS_PROMPT .. "|r")
      dlg.lastSlotText:SetText("")
      return
   end

   local suffix = ""
   if self.lastPressedIsKey then
      suffix = " " .. COLOR_CYAN .. locale.GAMEPAD_STATUS_KEY_TAG .. "|r"
      if self.heldKeys[last] then
         suffix = suffix .. " " .. COLOR_GREEN .. locale.GAMEPAD_STATUS_HELD_TAG .. "|r"
      end
   else
      if self.heldButtons[last] then
         suffix = " " .. COLOR_GREEN .. locale.GAMEPAD_STATUS_HELD_TAG .. "|r"
      end
      if not dlg.cells[last] then
         suffix = suffix .. " " .. COLOR_MUTED .. locale.GAMEPAD_STATUS_EXTRA_TAG .. "|r"
      end
   end
   dlg.lastValueText:SetText(COLOR_GOLD .. last .. "|r" .. suffix)

   local slotInfo = self.slotLookup[last]
   if slotInfo and slotInfo.icon ~= "" then
      dlg.lastSlotText:SetText(
         COLOR_MUTED .. locale.GAMEPAD_STATUS_BOUND_TO .. "|r " .. slotInfo.icon
      )
   else
      dlg.lastSlotText:SetText(
         COLOR_MUTED .. locale.GAMEPAD_STATUS_BOUND_TO .. " "
            .. locale.GAMEPAD_STATUS_UNASSIGNED .. "|r"
      )
   end
end

function GamePadStatusUI:UpdateDeviceInfo()
   local dlg = self.dialog
   if not dlg then return end

   local info = DeviceInfo.Collect()
   self.deviceInfo = info

   local deviceKey = (info.primary and info.primary.vendorID and info.primary.productID)
      and string.format("%04X:%04X", info.primary.vendorID, info.primary.productID)
      or nil
   local deviceChanged = false
   if deviceKey then
      if self.lastDeviceKey and self.lastDeviceKey ~= deviceKey then
         wipe(self.detectedButtons)
         wipe(self.heldButtons)
         wipe(self.heldKeys)
         self.lastPressed = nil
         self.lastPressedIsKey = false
         deviceChanged = true
      end
      self.lastDeviceKey = deviceKey
   end

   if info.primary then
      local nameStr = "|cffffffff" .. info.primary.name .. "|r"
      if info.combinedID and info.activeID == info.combinedID then
         nameStr = nameStr .. " " .. COLOR_MUTED .. locale.GAMEPAD_STATUS_COMBINED_TAG .. "|r"
      end
      if #info.devices > 1 then
         nameStr = nameStr .. " " .. COLOR_MUTED
            .. string.format(locale.GAMEPAD_STATUS_MORE_DEVICES, #info.devices - 1) .. "|r"
      end
      if not info.enabled then
         nameStr = nameStr .. " " .. COLOR_RED .. "["
            .. locale.GAMEPAD_STATUS_GAMEPAD_DISABLED .. "]|r"
      end
      dlg.deviceNameText:SetText(
         COLOR_GOLD .. locale.GAMEPAD_STATUS_DEVICE_LABEL .. "|r " .. nameStr
      )

      if info.primary.powerText then
         dlg.devicePowerText:SetText(
            COLOR_MUTED .. string.format(locale.GAMEPAD_STATUS_BATTERY, info.primary.powerText)
               .. "|r"
         )
      else
         dlg.devicePowerText:SetText("")
      end

      local details = {}
      if info.primary.vendorID and info.primary.productID then
         table.insert(
            details,
            string.format(
               locale.GAMEPAD_STATUS_VID_PID,
               info.primary.vendorID, info.primary.productID
            )
         )
      end
      if info.primary.labelStyle and info.primary.labelStyle ~= "" then
         table.insert(
            details,
            string.format(locale.GAMEPAD_STATUS_STYLE, info.primary.labelStyle)
         )
      end
      if info.primary.rawButtonCount and info.primary.rawAxisCount then
         table.insert(
            details,
            string.format(
               locale.GAMEPAD_STATUS_RAW_COUNTS,
               info.primary.rawButtonCount, info.primary.rawAxisCount
            )
         )
      end
      dlg.deviceDetailsText:SetText(COLOR_MUTED .. table.concat(details, "   |   ") .. "|r")
   else
      local statusTag = (not info.enabled)
         and (" " .. COLOR_RED .. "[" .. locale.GAMEPAD_STATUS_GAMEPAD_DISABLED .. "]|r")
         or ""
      dlg.deviceNameText:SetText(
         COLOR_GOLD .. locale.GAMEPAD_STATUS_DEVICE_LABEL .. "|r "
            .. "|cffffa040" .. locale.GAMEPAD_STATUS_NO_DEVICE .. "|r" .. statusTag
      )
      dlg.devicePowerText:SetText("")
      dlg.deviceDetailsText:SetText("")
   end

   return deviceChanged
end

function GamePadStatusUI:UpdateHint()
   local dlg = self.dialog
   if not dlg or not dlg.hintText then return end

   local l1 = addon:GetButtonIcon("SPADL")
   local circle = addon:GetButtonIcon("FACER")
   local triangle = addon:GetButtonIcon("FACEU")
   if l1 == "" then l1 = "L1" end
   if circle == "" then circle = "B" end
   if triangle == "" then triangle = "Y" end

   dlg.hintText:SetText(
      string.format(locale.GAMEPAD_STATUS_HINT_FMT, l1, circle, l1, triangle)
   )
end

function GamePadStatusUI:IsChordHeld(slotA, fallbackA, slotB, fallbackB)
   local hasA, hasB = false, false
   for btn in pairs(self.heldButtons) do
      if CoreUI:IsPadBind(btn, slotA, fallbackA) or btn == fallbackA then
         hasA = true
      end
      if CoreUI:IsPadBind(btn, slotB, fallbackB) or btn == fallbackB then
         hasB = true
      end
   end
   return hasA and hasB
end

function GamePadStatusUI:Refresh()
   local dlg = self.dialog
   if not dlg then return end

   self.slotLookup = DeviceInfo.BuildSlotLookup()
   self:UpdateDeviceInfo()
   self:UpdateLastPressed()
   self:UpdateHint()

   for _, cell in pairs(dlg.cells) do
      self:UpdateCellVisual(cell)
   end
end

function GamePadStatusUI:ResetDetected()
   wipe(self.detectedButtons)
   wipe(self.heldButtons)
   wipe(self.heldKeys)
   self.lastPressed = nil
   self.lastPressedIsKey = false
   self:Refresh()
end

function GamePadStatusUI:CreateDialog()
   local dlg = CreateFrame(
      "Frame", ADDON .. "GamePadStatusFrame", UIParent, "CrossHotbarTitledDialogTemplate"
   )
   dlg:SetSize(DIALOG_W, DIALOG_H)
   dlg:SetPoint("CENTER")
   dlg:SetFrameStrata("FULLSCREEN_DIALOG")
   dlg.TitleText:SetText(locale.GAMEPAD_STATUS_TITLE)

   self.dialog = dlg
   self.detectedButtons = {}
   self.heldButtons = {}
   self.heldKeys = {}
   self.slotLookup = {}
   self.lastPressed = nil
   self.lastPressedIsKey = false
   self.lastDeviceKey = nil
   dlg.cells = {}

   local innerW = DIALOG_W - PAD_X * 2

   -- 1. Device summary box
   local deviceBox = CreateFrame(
      "Frame", nil, dlg, "CrossHotbarInsetBoxTemplate"
   )
   deviceBox:SetSize(innerW, 56)
   deviceBox:SetPoint("TOPLEFT", dlg, "TOPLEFT", PAD_X, -48)
   deviceBox:EnableMouse(true)
   deviceBox:SetScript("OnEnter", function(box)
      local info = self.deviceInfo
      if not info or #info.devices <= 1 then return end
      GameTooltip:SetOwner(box, "ANCHOR_TOP")
      GameTooltip:ClearLines()
      GameTooltip:AddLine(locale.GAMEPAD_DEVICE_TITLE, 1, 0.82, 0)
      for _, dev in ipairs(info.devices) do
         local vidPid = (dev.vendorID and dev.productID)
            and string.format(" (%04X:%04X)", dev.vendorID, dev.productID) or ""
         local counts = (dev.rawButtonCount and dev.rawAxisCount)
            and string.format(" - %d btns, %d axes", dev.rawButtonCount, dev.rawAxisCount) or ""
         GameTooltip:AddLine(
            string.format("ID %s: %s%s%s", tostring(dev.id), dev.name, vidPid, counts),
            1, 1, 1
         )
      end
      GameTooltip:Show()
   end)
   deviceBox:SetScript("OnLeave", function()
      GameTooltip:Hide()
   end)

   local deviceNameText = deviceBox:CreateFontString(
      nil, "OVERLAY", "GameFontHighlight"
   )
   deviceNameText:SetPoint("TOPLEFT", deviceBox, "TOPLEFT", 10, -10)
   deviceNameText:SetPoint("TOPRIGHT", deviceBox, "TOPRIGHT", -115, -10)
   deviceNameText:SetJustifyH("LEFT")
   deviceNameText:SetWordWrap(false)
   dlg.deviceNameText = deviceNameText

   local devicePowerText = deviceBox:CreateFontString(
      nil, "OVERLAY", "GameFontHighlightSmall"
   )
   devicePowerText:SetPoint("TOPRIGHT", deviceBox, "TOPRIGHT", -10, -11)
   devicePowerText:SetJustifyH("RIGHT")
   dlg.devicePowerText = devicePowerText

   local deviceDetailsText = deviceBox:CreateFontString(
      nil, "OVERLAY", "GameFontHighlightSmall"
   )
   deviceDetailsText:SetPoint("BOTTOMLEFT", deviceBox, "BOTTOMLEFT", 10, 10)
   deviceDetailsText:SetPoint("BOTTOMRIGHT", deviceBox, "BOTTOMRIGHT", -10, 10)
   deviceDetailsText:SetJustifyH("LEFT")
   deviceDetailsText:SetWordWrap(false)
   dlg.deviceDetailsText = deviceDetailsText

   -- 2. Live Last Pressed strip
   local liveBox = CreateFrame(
      "Frame", nil, dlg, "CrossHotbarInsetBoxTemplate"
   )
   liveBox:SetSize(innerW, 38)
   liveBox:SetPoint("TOPLEFT", deviceBox, "BOTTOMLEFT", 0, -8)
   liveBox:SetBackdropBorderColor(0.95, 0.80, 0.30, 0.75)
   liveBox:SetBackdropColor(0.09, 0.08, 0.06, 0.94)

   local lastLabel = liveBox:CreateFontString(
      nil, "OVERLAY", "GameFontNormal"
   )
   lastLabel:SetPoint("LEFT", liveBox, "LEFT", 10, 0)
   lastLabel:SetText(locale.GAMEPAD_STATUS_LAST_PRESSED)

   local lastValueText = liveBox:CreateFontString(
      nil, "OVERLAY", "GameFontHighlight"
   )
   lastValueText:SetPoint("LEFT", lastLabel, "RIGHT", 8, 0)
   lastValueText:SetJustifyH("LEFT")
   dlg.lastValueText = lastValueText

   local lastSlotText = liveBox:CreateFontString(
      nil, "OVERLAY", "GameFontHighlightSmall"
   )
   lastSlotText:SetPoint("RIGHT", liveBox, "RIGHT", -10, 0)
   lastSlotText:SetJustifyH("RIGHT")
   dlg.lastSlotText = lastSlotText

   -- 3. 2-column PAD* table
   local tableH = HEADER_HEIGHT + TABLE_ROWS * ROW_HEIGHT + 4
   local tableBox = CreateFrame(
      "Frame", nil, dlg, "CrossHotbarInsetBoxTemplate"
   )
   tableBox:SetSize(innerW, tableH)
   tableBox:SetPoint("TOPLEFT", liveBox, "BOTTOMLEFT", 0, -8)

   local headerBg = tableBox:CreateTexture(nil, "BACKGROUND", nil, 1)
   headerBg:SetColorTexture(0.09, 0.10, 0.13, 0.95)
   headerBg:SetPoint("TOPLEFT", tableBox, "TOPLEFT", 1, -1)
   headerBg:SetPoint("TOPRIGHT", tableBox, "TOPRIGHT", -1, -1)
   headerBg:SetHeight(HEADER_HEIGHT - 1)

   local headerLine = tableBox:CreateTexture(nil, "BORDER")
   headerLine:SetColorTexture(0.32, 0.34, 0.40, 0.65)
   headerLine:SetHeight(1)
   headerLine:SetPoint("TOPLEFT", tableBox, "TOPLEFT", 1, -HEADER_HEIGHT)
   headerLine:SetPoint("TOPRIGHT", tableBox, "TOPRIGHT", -1, -HEADER_HEIGHT)

   local colW = math.floor((innerW - 3) / 2)

   local midLine = tableBox:CreateTexture(nil, "BORDER")
   midLine:SetColorTexture(0.32, 0.34, 0.40, 0.65)
   midLine:SetWidth(1)
   midLine:SetPoint("TOPLEFT", tableBox, "TOPLEFT", colW + 1, -1)
   midLine:SetPoint("BOTTOMLEFT", tableBox, "BOTTOMLEFT", colW + 1, 1)

   for colIdx = 1, 2 do
      local colX = (colIdx == 1) and 1 or (colW + 2)
      local thisColW = (colIdx == 1) and colW or (innerW - colW - 3)

      local bindHdr = tableBox:CreateFontString(
         nil, "OVERLAY", "GameFontNormalSmall"
      )
      bindHdr:SetPoint("LEFT", tableBox, "TOPLEFT", colX + 24, -HEADER_HEIGHT / 2)
      bindHdr:SetText(locale.GAMEPAD_STATUS_COL_BINDING)

      local slotHdr = tableBox:CreateFontString(
         nil, "OVERLAY", "GameFontNormalSmall"
      )
      slotHdr:SetWidth(48)
      slotHdr:SetPoint("RIGHT", tableBox, "TOPLEFT", colX + thisColW - 8, -HEADER_HEIGHT / 2)
      slotHdr:SetJustifyH("CENTER")
      slotHdr:SetText(locale.GAMEPAD_STATUS_COL_SLOT)

      for rowIdx, binding in ipairs(PAD_BINDING_COLUMNS[colIdx]) do
         local cell = CreateFrame("Frame", nil, tableBox)
         cell:SetSize(thisColW, ROW_HEIGHT)
         cell:SetPoint(
            "TOPLEFT", tableBox, "TOPLEFT",
            colX, -(HEADER_HEIGHT + 2 + (rowIdx - 1) * ROW_HEIGHT)
         )
         cell:EnableMouse(true)
         cell.binding = binding
         cell.rowIdx = rowIdx

         local bg = cell:CreateTexture(nil, "BACKGROUND")
         bg:SetAllPoints(cell)
         cell.bg = bg

         local dot = cell:CreateTexture(nil, "ARTWORK")
         dot:SetSize(8, 8)
         dot:SetPoint("LEFT", cell, "LEFT", 9, 0)
         cell.dot = dot

         local bindText = cell:CreateFontString(
            nil, "OVERLAY", "GameFontHighlightSmall"
         )
         bindText:SetPoint("LEFT", dot, "RIGHT", 7, 0)
         bindText:SetJustifyH("LEFT")
         bindText:SetText(binding)
         cell.bindText = bindText

         local slotText = cell:CreateFontString(
            nil, "OVERLAY", "GameFontHighlightSmall"
         )
         slotText:SetWidth(48)
         slotText:SetPoint("RIGHT", cell, "RIGHT", -8, 0)
         slotText:SetJustifyH("CENTER")
         cell.slotText = slotText

         cell:SetScript("OnEnter", function(c)
            GameTooltip:SetOwner(c, "ANCHOR_RIGHT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine(c.binding, 1, 0.82, 0)
            local stateLabel
            if self.heldButtons[c.binding] then
               stateLabel = COLOR_GOLD .. locale.GAMEPAD_STATUS_STATE_HELD .. "|r"
            elseif self.detectedButtons[c.binding] then
               stateLabel = COLOR_GREEN .. locale.GAMEPAD_STATUS_STATE_DETECTED .. "|r"
            else
               stateLabel = COLOR_MUTED .. locale.GAMEPAD_STATUS_STATE_UNTESTED .. "|r"
            end
            GameTooltip:AddLine(
               string.format(locale.GAMEPAD_STATUS_TIP_STATUS, stateLabel), 1, 1, 1
            )
            local slotInfo = self.slotLookup[c.binding]
            if slotInfo and slotInfo.icon ~= "" then
               GameTooltip:AddLine(
                  string.format(locale.GAMEPAD_STATUS_TIP_SLOT, slotInfo.icon),
                  1, 1, 1
               )
               GameTooltip:AddLine(
                  string.format(locale.GAMEPAD_STATUS_TIP_ACTION, slotInfo.action),
                  0.8, 0.8, 0.8
               )
            else
               GameTooltip:AddLine(
                  string.format(
                     locale.GAMEPAD_STATUS_TIP_SLOT,
                     COLOR_MUTED .. locale.GAMEPAD_STATUS_UNASSIGNED .. "|r"
                  ),
                  1, 1, 1
               )
            end
            GameTooltip:Show()
         end)
         cell:SetScript("OnLeave", function()
            GameTooltip:Hide()
         end)

         dlg.cells[binding] = cell
      end
   end

   -- 4. Footer hint & buttons
   local hintText = dlg:CreateFontString(
      nil, "OVERLAY", "GameFontHighlightSmall"
   )
   hintText:SetPoint("BOTTOMLEFT", dlg, "BOTTOMLEFT", PAD_X, 20)
   dlg.hintText = hintText

   local closeBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
   closeBtn:SetSize(88, 24)
   closeBtn:SetPoint("BOTTOMRIGHT", dlg, "BOTTOMRIGHT", -PAD_X, 14)
   closeBtn:SetText(locale.COMMON_CLOSE)
   closeBtn:SetScript("OnClick", function()
      dlg:Hide()
   end)

   local resetBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
   resetBtn:SetSize(88, 24)
   resetBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
   resetBtn:SetText(locale.COMMON_RESET)
   resetBtn:SetScript("OnClick", function()
      self:ResetDetected()
   end)

   -- Gamepad capture: swallow all gamepad buttons while open so every button
   -- (including PAD2 / PADFORWARD / TOGGLEGAMEMENU) can be tested safely.
   dlg:EnableGamePadButton(true)
   dlg:SetScript("OnGamePadButtonDown", function(selfDlg, button)
      if not InCombatLockdown() then
         selfDlg:SetPropagateKeyboardInput(false)
      end
      if not button then return end
      self.heldButtons[button] = true
      if self:IsChordHeld("SPADL", "PADLSHOULDER", "FACER", "PAD2") then
         selfDlg:Hide()
         return
      end
      if self:IsChordHeld("SPADL", "PADLSHOULDER", "FACEU", "PAD4") then
         self:ResetDetected()
         return
      end
      self.detectedButtons[button] = true
      self.lastPressed = button
      self.lastPressedIsKey = false
      local cell = selfDlg.cells[button]
      if cell then
         self:UpdateCellVisual(cell)
      end
      self:UpdateLastPressed()
   end)

   dlg:SetScript("OnGamePadButtonUp", function(selfDlg, button)
      if not button then return end
      self.heldButtons[button] = nil
      local cell = selfDlg.cells[button]
      if cell then
         self:UpdateCellVisual(cell)
      end
      if not self.lastPressedIsKey and self.lastPressed == button then
         self:UpdateLastPressed()
      end
   end)

   -- Keyboard capture: display mapped keys (e.g. Steam Input paddles) in the
   -- Last Pressed strip without altering the 24-row native PAD* table.
   dlg:EnableKeyboard(true)
   dlg:SetScript("OnKeyDown", function(selfDlg, key)
      if not InCombatLockdown() then
         selfDlg:SetPropagateKeyboardInput(false)
      end
      if not key or key == "" then return end
      if key == "ESCAPE" then
         selfDlg:Hide()
         return
      end
      self.heldKeys[key] = true
      self.lastPressed = key
      self.lastPressedIsKey = true
      self:UpdateLastPressed()
   end)

   dlg:SetScript("OnKeyUp", function(selfDlg, key)
      if not key or key == "" then return end
      self.heldKeys[key] = nil
      if self.lastPressedIsKey and self.lastPressed == key then
         self:UpdateLastPressed()
      end
   end)

   dlg:HookScript("OnEvent", function(selfDlg, event)
      if not selfDlg:IsShown() then return end
      for _, gpEvent in ipairs(GAMEPAD_EVENTS) do
         if event == gpEvent then
            if self:UpdateDeviceInfo() then
               self:UpdateLastPressed()
               for _, cell in pairs(selfDlg.cells) do
                  self:UpdateCellVisual(cell)
               end
            end
            return
         end
      end
   end)

   dlg:SetScript("OnShow", function(selfDlg)
      if not InCombatLockdown() then
         selfDlg:SetPropagateKeyboardInput(false)
      end
      for _, gpEvent in ipairs(GAMEPAD_EVENTS) do
         selfDlg:RegisterEvent(gpEvent)
      end
      self:Refresh()
   end)

   dlg:SetScript("OnHide", function(selfDlg)
      for _, gpEvent in ipairs(GAMEPAD_EVENTS) do
         selfDlg:UnregisterEvent(gpEvent)
      end
      wipe(self.heldButtons)
      wipe(self.heldKeys)
      GameTooltip:Hide()
   end)

   CoreUI:RegisterModal(dlg, true)
   return dlg
end

function GamePadStatusUI:Show()
   if InCombatLockdown() then return end
   CoreUI:CloseActiveMenus()
   if not self.dialog then
      self:CreateDialog()
   end
   self.dialog:Show()
   self:Refresh()
end

addon.GamePadStatusUI = GamePadStatusUI
