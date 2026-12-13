local _, addon = ...
local BlizzardUI = addon.BlizzardUI

-------------------------------------------------------------------------------
-- Flight Map Adapter (FlightMapFrame & Classic TaxiFrame — 2D Spatial D-Pad)
-------------------------------------------------------------------------------

local hookedFrames = {}
local savedOnShow = nil
local savedOnHide = nil
local emptyRetryDone = false
local highlightedPin = nil
local taxiRouteOverlay = nil
local taxiRouteLines = {}

local function FormatCoinText(copper)
   if not copper or (issecretvalue and issecretvalue(copper)) then
      return nil
   end
   copper = math.floor(copper)
   if copper <= 0 then return nil end
   local gold = math.floor(copper / 10000)
   local silver = math.floor((copper % 10000) / 100)
   local cop = copper % 100
   local parts = {}
   if gold > 0 then
      table.insert(parts, gold .. "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t")
   end
   if silver > 0 or gold > 0 then
      table.insert(parts, silver .. "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t")
   end
   table.insert(parts, cop .. "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t")
   return table.concat(parts, " ")
end

local function ClearTaxiRouteLines()
   for _, line in ipairs(taxiRouteLines) do
      line:Hide()
   end
   if taxiRouteOverlay then
      taxiRouteOverlay:Hide()
   end
end

local function DrawTaxiRouteLines(slot, slotToBtn)
   ClearTaxiRouteLines()
   if not slot or not GetNumRoutes or not (TaxiFrame and TaxiFrame:IsShown()) then
      return
   end
   local numRoutes = GetNumRoutes(slot)
   if not numRoutes or numRoutes <= 0 then return end

   local mapRegion = TaxiRouteMap or TaxiFrame
   if not taxiRouteOverlay then
      taxiRouteOverlay = CreateFrame("Frame", nil, UIParent)
      taxiRouteOverlay:EnableMouse(false)
   end
   taxiRouteOverlay:SetFrameStrata("DIALOG")
   taxiRouteOverlay:SetFrameLevel((TaxiFrame:GetFrameLevel() or 1) + 10)
   taxiRouteOverlay:ClearAllPoints()
   taxiRouteOverlay:SetAllPoints(mapRegion)
   taxiRouteOverlay:Show()

   local w = mapRegion:GetWidth() or 0
   local h = mapRegion:GetHeight() or 0
   local lineIdx = 0

   for r = 1, numRoutes do
      local srcSlot = TaxiGetNodeSlot and TaxiGetNodeSlot(slot, r, true)
      local dstSlot = TaxiGetNodeSlot and TaxiGetNodeSlot(slot, r, false)
      local srcBtn = srcSlot and slotToBtn and slotToBtn[srcSlot]
      local dstBtn = dstSlot and slotToBtn and slotToBtn[dstSlot]

      local sX, sY, dX, dY
      if not (srcBtn and dstBtn) and w > 0 and h > 0 then
         if srcSlot and dstSlot and TaxiNodePosition then
            sX, sY = TaxiNodePosition(srcSlot)
            dX, dY = TaxiNodePosition(dstSlot)
         elseif TaxiGetSrcX and TaxiGetSrcY and TaxiGetDestX and TaxiGetDestY then
            sX, sY = TaxiGetSrcX(slot, r), TaxiGetSrcY(slot, r)
            dX, dY = TaxiGetDestX(slot, r), TaxiGetDestY(slot, r)
         end
      end

      if (srcBtn and dstBtn) or (sX and sY and dX and dY) then
         lineIdx = lineIdx + 1
         local line = taxiRouteLines[lineIdx]
         if not line then
            line = taxiRouteOverlay:CreateLine(nil, "OVERLAY")
            line:SetTexture("Interface\\Buttons\\WHITE8X8")
            line:SetVertexColor(1.0, 0.85, 0.20, 0.95)
            line:SetThickness(4)
            taxiRouteLines[lineIdx] = line
         end
         if srcBtn and dstBtn then
            line:SetStartPoint("CENTER", srcBtn, 0, 0)
            line:SetEndPoint("CENTER", dstBtn, 0, 0)
         else
            line:SetStartPoint("BOTTOMLEFT", mapRegion, sX * w, sY * h)
            line:SetEndPoint("BOTTOMLEFT", mapRegion, dX * w, dY * h)
         end
         line:Show()
      end
   end
end

local function ClearRouteHighlight()
   ClearTaxiRouteLines()
   local prev = highlightedPin
   highlightedPin = nil
   if prev and prev.owner and prev.owner.RemoveRouteToPin then
      pcall(prev.owner.RemoveRouteToPin, prev.owner, prev)
   end
end

local function ApplyRouteHighlight(pin)
   if highlightedPin == pin then return end
   ClearRouteHighlight()
   if pin and pin.owner and pin.owner.HighlightRouteToPin then
      highlightedPin = pin
      pcall(pin.owner.HighlightRouteToPin, pin.owner, pin)
   end
end

local function EnsureFrameHooked(frame)
   if not frame or hookedFrames[frame] or not frame.HookScript then
      return
   end
   hookedFrames[frame] = true
   if savedOnShow then
      frame:HookScript("OnShow", savedOnShow)
      if frame == FlightMapFrame and frame.RefreshAllData then
         hooksecurefunc(frame, "RefreshAllData", savedOnShow)
      end
   end
   if savedOnHide then
      frame:HookScript("OnHide", function()
         emptyRetryDone = false
         ClearRouteHighlight()
         savedOnHide()
      end)
   end
end

local function GetPinCoords(frame)
   if not frame or not frame.GetCenter then return nil, nil end
   local x, y = frame:GetCenter()
   if not x or not y then return nil, nil end
   local scale = frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
   return x * scale, y * scale
end

local function CollectFlightMapPins()
   if not (FlightMapFrame and FlightMapFrame:IsShown()) then
      return nil, nil, nil, nil
   end
   EnsureFrameHooked(FlightMapFrame)

   local reachableState = Enum and Enum.FlightPathState and Enum.FlightPathState.Reachable
   local currentState = Enum and Enum.FlightPathState and Enum.FlightPathState.Current
   local entries = {}
   local curX, curY = nil, nil

   local function CheckPin(pin)
      if not pin or not pin:IsVisible() then return end
      local data = pin.taxiNodeData
      if not data or not data.slotIndex then return end

      local px, py = GetPinCoords(pin)
      if not px or not py then return end

      local isCurrent = (currentState ~= nil and data.state == currentState)
         or (TaxiNodeGetType and TaxiNodeGetType(data.slotIndex) == "CURRENT")
      if isCurrent then
         curX, curY = px, py
         return
      end

      local isReachable = (reachableState ~= nil and data.state == reachableState)
         or (TaxiNodeGetType and TaxiNodeGetType(data.slotIndex) == "REACHABLE")
      if not isReachable then return end

      local name = data.name or (TaxiNodeName and TaxiNodeName(data.slotIndex)) or ""
      table.insert(entries, {
         frame = pin,
         slot = data.slotIndex,
         name = name,
         x = px,
         y = py,
      })
   end

   if FlightMapFrame.EnumerateAllPins then
      for pin in FlightMapFrame:EnumerateAllPins() do
         CheckPin(pin)
      end
   elseif FlightMapFrame.EnumeratePinsByTemplate then
      for pin in FlightMapFrame:EnumeratePinsByTemplate("FlightMap_FlightPointPinTemplate") do
         CheckPin(pin)
      end
   end

   table.sort(entries, function(a, b)
      return (a.slot or 0) < (b.slot or 0)
   end)

   return FlightMapFrame, entries, curX, curY
end

local function CollectTaxiPins()
   if not (TaxiFrame and TaxiFrame:IsShown()) then
      return nil, nil, nil, nil, nil
   end
   EnsureFrameHooked(TaxiFrame)

   local numNodes = NumTaxiNodes and NumTaxiNodes() or 0
   local entries = {}
   local slotToBtn = {}
   local curX, curY = nil, nil

   for i = 1, numNodes do
      local btn = _G["TaxiButton" .. i]
      if btn and btn:IsVisible() then
         local slot = (btn.GetID and btn:GetID()) or i
         slotToBtn[slot] = btn
         local px, py = GetPinCoords(btn)
         if px and py then
            local nodeType = TaxiNodeGetType and TaxiNodeGetType(slot)
            if nodeType == "CURRENT" then
               curX, curY = px, py
            elseif nodeType == "REACHABLE" then
               table.insert(entries, {
                  frame = btn,
                  slot = slot,
                  name = (TaxiNodeName and TaxiNodeName(slot)) or "",
                  x = px,
                  y = py,
               })
            end
         end
      end
   end

   return TaxiFrame, entries, curX, curY, slotToBtn
end

local function FindClosestToPoint(entries, refX, refY)
   if not refX or not refY or #entries == 0 then
      return 1
   end
   local bestIdx = 1
   local bestDistSq = math.huge
   for i, entry in ipairs(entries) do
      local dx = entry.x - refX
      local dy = entry.y - refY
      local distSq = dx * dx + dy * dy
      if distSq < bestDistSq then
         bestDistSq = distSq
         bestIdx = i
      end
   end
   return bestIdx
end

local function FindSpatialNeighbor(entries, curIdx, dirX, dirY)
   local cur = entries[curIdx]
   if not cur or #entries < 2 then return nil end

   -- Re-read live screen coordinates in case the map zoomed or shifted.
   local cx, cy = GetPinCoords(cur.frame)
   cx = cx or cur.x
   cy = cy or cur.y

   local bestConeIdx, bestConeScore = nil, math.huge
   local bestWideIdx, bestWideScore = nil, math.huge

   for i, entry in ipairs(entries) do
      if i ~= curIdx then
         local px, py = GetPinCoords(entry.frame)
         px = px or entry.x
         py = py or entry.y
         local dx = px - cx
         local dy = py - cy
         local forward = dx * dirX + dy * dirY
         if forward > 4 then
            local perp = math.abs(dx * dirY - dy * dirX)
            if perp <= forward * 1.25 then
               local score = forward + perp * 2.2
               if score < bestConeScore then
                  bestConeScore = score
                  bestConeIdx = i
               end
            else
               local score = forward + perp * 3.0
               if score < bestWideScore then
                  bestWideScore = score
                  bestWideIdx = i
               end
            end
         end
      end
   end

   return bestConeIdx or bestWideIdx
end

BlizzardUI:RegisterAdapter({
   name = "FlightMap",
   priority = 55,
   events = { "TAXIMAP_OPENED", "TAXIMAP_CLOSED" },
   resetEvents = { TAXIMAP_OPENED = true },
   onHideVisuals = ClearRouteHighlight,

   hookFrames = function(onShowReset, onHideRefresh)
      savedOnShow = onShowReset
      savedOnHide = onHideRefresh
      EnsureFrameHooked(FlightMapFrame)
      EnsureFrameHooked(TaxiFrame)
   end,

   getContext = function(ui)
      local hostFrame, entries, curX, curY = CollectFlightMapPins()
      local slotToBtn = nil
      local kind = "FLIGHTMAP"
      if not hostFrame then
         hostFrame, entries, curX, curY, slotToBtn = CollectTaxiPins()
         kind = "TAXIMAP"
      end
      if not hostFrame then return nil end

      if #entries > 0 then
         emptyRetryDone = false
      elseif kind == "FLIGHTMAP" and not emptyRetryDone and savedOnShow then
         emptyRetryDone = true
         C_Timer.After(0.15, function()
            if FlightMapFrame and FlightMapFrame:IsShown() then
               savedOnShow()
            end
         end)
      end

      local initialIndex = FindClosestToPoint(entries, curX, curY)

      local ctx
      ctx = {
         kind = kind,
         key = kind .. ":" .. #entries,
         anchorFrame = hostFrame,
         isList = true,
         items = entries,
         initialIndex = initialIndex,
         getTargetFrame = function(idx)
            local entry = entries[idx]
            return entry and entry.frame or nil
         end,
         getLegendItems = function(idx)
            local items = {}
            if #entries > 1 then
               local dpad = addon:GetButtonIcon("DPADU")
                  .. addon:GetButtonIcon("DPADD")
                  .. addon:GetButtonIcon("DPADL")
                  .. addon:GetButtonIcon("DPADR")
               table.insert(items, dpad .. " " .. (addon.Locale.CONFIG_FOOTER_NAVIGATE or "Navigate"))
            end
            local entry = entries[idx]
            if entry then
               local flyLbl = (entry.name and entry.name ~= "") and entry.name or (ACCEPT or "Fly")
               table.insert(items, addon:GetButtonIcon("FACED") .. " " .. flyLbl)
            end
            table.insert(items, addon:GetButtonIcon("FACER") .. " " .. (CLOSE or "Close"))
            return items
         end,
         onHighlight = function(idx, target)
            local entry = entries[idx]
            if entry and target and target:IsVisible() then
               if entry.slot and GetNumRoutes then
                  pcall(GetNumRoutes, entry.slot)
               end
               if kind == "FLIGHTMAP" then
                  ApplyRouteHighlight(target)
               elseif kind == "TAXIMAP" then
                  DrawTaxiRouteLines(entry.slot, slotToBtn)
               end
               if GameTooltip then
                  GameTooltip:SetOwner(target, "ANCHOR_RIGHT")
                  GameTooltip:ClearLines()
                  GameTooltip:SetText(entry.name or "", 1, 1, 1)
                  if TaxiNodeCost and entry.slot then
                     local costText = FormatCoinText(TaxiNodeCost(entry.slot))
                     if costText then
                        GameTooltip:AddLine(costText, 1, 1, 1)
                     end
                  end
                  GameTooltip:Show()
                  ui.tooltipShown = true
               end
            else
               ClearRouteHighlight()
               ui:HideTooltip()
            end
         end,
         onStep = function(delta, isVertical)
            if #entries < 2 then return true end
            local dirX, dirY
            if isVertical then
               dirX = 0
               dirY = (delta < 0) and 1 or -1
            else
               dirX = (delta > 0) and 1 or -1
               dirY = 0
            end
            local cur = ui.navIndex or initialIndex or 1
            local nextIdx = FindSpatialNeighbor(entries, cur, dirX, dirY)
            if nextIdx then
               ui.navIndex = nextIdx
               ui:UpdateVisuals(ctx)
            end
            return true
         end,
         onConfirm = function(idx)
            local entry = entries[idx]
            if entry and entry.slot and TakeTaxiNode then
               if GetNumRoutes then
                  pcall(GetNumRoutes, entry.slot)
               end
               ClearRouteHighlight()
               TakeTaxiNode(entry.slot)
            end
         end,
         onCancel = function()
            ClearRouteHighlight()
            if CloseTaxiMap then
               CloseTaxiMap()
            elseif HideUIPanel and hostFrame then
               HideUIPanel(hostFrame)
            elseif hostFrame and hostFrame.Hide then
               hostFrame:Hide()
            end
         end,
      }
      return ctx
   end,
})

-------------------------------------------------------------------------------
-- Request Stop Button Adapter (Flight Path Early Landing)
-------------------------------------------------------------------------------

local function GetActiveTaxiStopButton()
   if not (UnitOnTaxi and UnitOnTaxi("player")) then
      return nil
   end
   if MainMenuBarVehicleLeaveButton and MainMenuBarVehicleLeaveButton:IsVisible() then
      return MainMenuBarVehicleLeaveButton
   end
   if OverrideActionBarLeaveFrameLeaveButton and OverrideActionBarLeaveFrameLeaveButton:IsVisible() then
      return OverrideActionBarLeaveFrameLeaveButton
   end
   return nil
end

BlizzardUI:RegisterAdapter({
   name = "RequestStop",
   priority = 60,
   events = { "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "UPDATE_BONUS_ACTIONBAR", "VEHICLE_UPDATE" },

   hookFrames = function(onShowReset, onHideRefresh)
      if MainMenuBarVehicleLeaveButton and MainMenuBarVehicleLeaveButton.HookScript then
         MainMenuBarVehicleLeaveButton:HookScript("OnShow", onShowReset)
         MainMenuBarVehicleLeaveButton:HookScript("OnHide", onHideRefresh)
      end
      if OverrideActionBarLeaveFrameLeaveButton and OverrideActionBarLeaveFrameLeaveButton.HookScript then
         OverrideActionBarLeaveFrameLeaveButton:HookScript("OnShow", onShowReset)
         OverrideActionBarLeaveFrameLeaveButton:HookScript("OnHide", onHideRefresh)
      end
   end,

   getContext = function(ui)
      local btn = GetActiveTaxiStopButton()
      if not btn then return nil end

      return {
         kind = "REQUEST_STOP",
         key = "REQUEST_STOP",
         anchorFrame = btn,
         legendAbove = true,
         chevronTarget = btn,
         isList = true,
         items = { btn },
         confirmLabel = TAXI_CANCEL or "Request Stop",
         cancelLabel = CANCEL or "Cancel",
         onConfirm = function()
            if TaxiRequestEarlyLanding then
               TaxiRequestEarlyLanding()
            elseif ui:IsButtonUsable(btn) then
               btn:Click()
            end
            ui:ReleaseFocus()
         end,
         onCancel = function()
            ui:ReleaseFocus()
         end,
      }
   end,
})
