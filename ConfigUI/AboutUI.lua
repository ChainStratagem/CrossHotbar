local ADDON, addon = ...

local cfgUI = addon.ConfigUI

local AboutUI = {}

local function CreateCard(
   parent, width, height, point, relTo, relPoint, xOff, yOff
)
   local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
   card:SetSize(width, height)
   card:SetPoint(point, relTo, relPoint, xOff or 0, yOff or 0)
   card:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 12,
      insets = { left = 3, right = 3, top = 3, bottom = 3 }
   })
   card:SetBackdropColor(0.08, 0.09, 0.11, 0.85)
   card:SetBackdropBorderColor(0.48, 0.34, 0.16, 0.9)
   return card
end

local function PopulateBullets(card, headerText, items)
   local header = card:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
   header:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -12)
   header:SetText(headerText)

   local line = card:CreateTexture(nil, "ARTWORK")
   line:SetColorTexture(0.48, 0.34, 0.16, 0.5)
   line:SetHeight(1)
   line:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -5)
   line:SetPoint("RIGHT", card, "RIGHT", -14, 0)

   local anchor = line
   for _, text in ipairs(items) do
      local row = card:CreateFontString(
         nil, "ARTWORK", "GameFontHighlight"
      )
      row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -9)
      row:SetWidth(card:GetWidth() - 28)
      row:SetJustifyH("LEFT")
      row:SetSpacing(2)
      row:SetText("|cffffd100•|r " .. text)
      anchor = row
   end
end

function AboutUI:CreateFrame()
   self.AboutFrame = CreateFrame("Frame", ADDON .. "AboutPage")
   self.AboutFrame.name = "About"
   self.AboutFrame:Hide()

   self.AboutFrame:SetScript("OnShow", function(page)
      local fullW = page:GetWidth() - 2 * cfgUI.Inset

      -- 1. Hero Header Card
      local heroCard = CreateCard(
         page, fullW, 70,
         "TOPLEFT", page, "TOPLEFT", cfgUI.Inset, -cfgUI.Inset
      )

      local title = heroCard:CreateFontString(
         nil, "ARTWORK", "GameFontHighlightHuge"
      )
      title:SetPoint("TOPLEFT", heroCard, "TOPLEFT", 14, -12)
      title:SetText("CrossHotbar")

      local subtitle = heroCard:CreateFontString(
         nil, "ARTWORK", "GameFontHighlight"
      )
      subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
      subtitle:SetTextColor(0.85, 0.85, 0.85)
      subtitle:SetText(
         "FFXIV-style WXHB CrossHotbar action bars and controller controls."
      )

      local authorLabel = heroCard:CreateFontString(
         nil, "ARTWORK", "GameFontNormal"
      )
      authorLabel:SetPoint("TOPRIGHT", heroCard, "TOPRIGHT", -14, -14)
      authorLabel:SetText("Author")

      local authorVal = heroCard:CreateFontString(
         nil, "ARTWORK", "GameFontHighlight"
      )
      authorVal:SetPoint("TOPRIGHT", authorLabel, "BOTTOMRIGHT", 0, -5)
      authorVal:SetText("ChainStratagem (phodoe)")

      -- 2. Single-Column Features Card
      local featuresCard = CreateCard(
         page, fullW, 274,
         "TOPLEFT", heroCard, "BOTTOMLEFT", 0, -12
      )
      PopulateBullets(featuresCard, "Features", {
         "Left and right hotbar selection with extended RL and LR back bars.",
         "Double-click expands hotbar and maps buttons [9-12] onto face buttons.",
         "Reconfigurable modifier buttons to override default action settings.",
         "Target traversal with trigger and shoulder pad combinations.",
         "Unit raid and party navigation actions for D-Pad party traversal.",
         "Cursor and camera look support through bindable actions.",
         "Actions to execute user macros named CH_MACRO_[1-4].",
         "Drag bar unlocked by clicking on the hotbar separator line.",
         "Hotbar action edit mode with gamepad support.",
      })
      local nav = cfgUI:AttachGamepadGrid(page, nil, page)

      page:SetScript("OnShow", function()
         cfgUI:Refresh()
         nav:UpdateHighlight()
      end)
      cfgUI:Refresh()
      nav:UpdateHighlight()

   end)

   cfgUI:RegisterPage(self.AboutFrame, self.AboutFrame.name)
end

AboutUI:CreateFrame()
addon.AboutUI = AboutUI
