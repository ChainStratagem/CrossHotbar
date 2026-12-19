local ADDON, addon = ...

-------------------------------------------------------------------------------
-- Dev / PTR Sanity Test Runner (excluded from release builds via .pkgmeta)
-------------------------------------------------------------------------------

local Tests = {
   suites = {},
   suiteOrder = {},
}

addon.Tests = Tests

local COLOR_HEADER = "|cff00ccff"
local COLOR_PASS   = "|cff44dd66"
local COLOR_WARN   = "|cffffcc44"
local COLOR_FAIL   = "|cffff5555"
local COLOR_SKIP   = "|cff999999"
local COLOR_RESET  = "|r"

-- begin: TestContext helpers
local TestContext = {}

function TestContext.New(suiteName)
   return {
      name = suiteName,
      passed = 0,
      warned = 0,
      failed = 0,
      skipped = 0,
      entries = {},
   }
end

function TestContext.Record(ctx, status, label, detail)
   if status == "PASS" then
      ctx.passed = ctx.passed + 1
   elseif status == "WARN" then
      ctx.warned = ctx.warned + 1
   elseif status == "FAIL" then
      ctx.failed = ctx.failed + 1
   else
      ctx.skipped = ctx.skipped + 1
   end
   table.insert(ctx.entries, {
      status = status,
      label = label,
      detail = detail,
   })
end

function TestContext.Pass(ctx, label, detail)
   TestContext.Record(ctx, "PASS", label, detail)
end

function TestContext.Warn(ctx, label, detail)
   TestContext.Record(ctx, "WARN", label, detail)
end

function TestContext.Fail(ctx, label, detail)
   TestContext.Record(ctx, "FAIL", label, detail)
end

function TestContext.Skip(ctx, label, detail)
   TestContext.Record(ctx, "SKIP", label, detail)
end

function TestContext.CheckFunc(ctx, label, tbl, key, warnOnly)
   if tbl and type(tbl[key]) == "function" then
      TestContext.Pass(ctx, label)
      return true
   end
   local msg = tbl and ("missing function " .. key) or "parent table missing"
   if warnOnly then
      TestContext.Warn(ctx, label, msg)
   else
      TestContext.Fail(ctx, label, msg)
   end
   return false
end

function TestContext.CheckFrame(ctx, label, frame, requiredKeys, warnOnly)
   if not frame then
      if warnOnly then
         TestContext.Warn(ctx, label, "frame not found")
      else
         TestContext.Fail(ctx, label, "frame not found")
      end
      return false
   end
   if requiredKeys then
      local missing = {}
      for _, key in ipairs(requiredKeys) do
         if frame[key] == nil then
            table.insert(missing, key)
         end
      end
      if #missing > 0 then
         local msg = "missing: " .. table.concat(missing, ", ")
         if warnOnly then
            TestContext.Warn(ctx, label, msg)
         else
            TestContext.Fail(ctx, label, msg)
         end
         return false
      end
   end
   TestContext.Pass(ctx, label)
   return true
end

function TestContext.CheckAny(ctx, label, candidates, warnOnly)
   local names = {}
   for _, cand in ipairs(candidates) do
      table.insert(names, cand.name)
      if cand.ok then
         TestContext.Pass(ctx, label, cand.name)
         return true
      end
   end
   local msg = "none found (" .. table.concat(names, " | ") .. ")"
   if warnOnly then
      TestContext.Warn(ctx, label, msg)
   else
      TestContext.Fail(ctx, label, msg)
   end
   return false
end
-- end: TestContext helpers

function Tests:Register(name, description, fn)
   local key = name:lower()
   if not self.suites[key] then
      table.insert(self.suiteOrder, key)
   end
   self.suites[key] = {
      key = key,
      name = name,
      description = description or "",
      fn = fn,
   }
end

-- begin: OutputFrame helpers
local outputFrame = nil

local function GetOutputFrame()
   if outputFrame then
      return outputFrame
   end

   local frame = CreateFrame(
      "Frame", ADDON .. "TestOutputFrame", UIParent, "CrossHotbarTitledDialogTemplate"
   )
   frame:SetSize(580, 400)
   frame:SetPoint("CENTER")
   frame:SetFrameStrata("FULLSCREEN_DIALOG")
   frame.TitleText:SetText("CrossHotbar Sanity Tests")
   tinsert(UISpecialFrames, frame:GetName())

   local scrollBg = CreateFrame("Frame", nil, frame, "BackdropTemplate")
   scrollBg:SetPoint("TOPLEFT", 16, -46)
   scrollBg:SetPoint("BOTTOMRIGHT", -16, 46)
   scrollBg:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
   })
   scrollBg:SetBackdropColor(0.04, 0.05, 0.07, 0.92)
   scrollBg:SetBackdropBorderColor(0.30, 0.32, 0.38, 0.80)

   local scrollFrame = CreateFrame(
      "ScrollFrame", ADDON .. "TestOutputScrollFrame", scrollBg, "UIPanelScrollFrameTemplate"
   )
   scrollFrame:SetPoint("TOPLEFT", 8, -8)
   scrollFrame:SetPoint("BOTTOMRIGHT", -28, 8)

   local editBox = CreateFrame("EditBox", nil, scrollFrame)
   editBox:SetMultiLine(true)
   editBox:SetAutoFocus(false)
   editBox:SetFontObject("ChatFontNormal")
   editBox:SetWidth(504)
   editBox:SetScript("OnEscapePressed", function()
      frame:Hide()
   end)
   editBox:SetScript("OnTextChanged", function(eb, isUserInput)
      if isUserInput then
         eb:SetText(frame.plainText or "")
         eb:HighlightText()
      end
   end)
   scrollFrame:SetScrollChild(editBox)
   frame.scrollFrame = scrollFrame
   frame.editBox = editBox

   local selectBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
   selectBtn:SetSize(100, 24)
   selectBtn:SetPoint("BOTTOMLEFT", 16, 14)
   selectBtn:SetText("Select All")
   selectBtn:SetScript("OnClick", function()
      editBox:SetFocus()
      editBox:HighlightText()
   end)

   local closeBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
   closeBtn:SetSize(100, 24)
   closeBtn:SetPoint("BOTTOMRIGHT", -16, 14)
   closeBtn:SetText(CLOSE or "Close")
   closeBtn:SetScript("OnClick", function()
      frame:Hide()
   end)

   outputFrame = frame
   return frame
end

local function ShowOutputFrame(lines)
   local frame = GetOutputFrame()
   frame.plainText = table.concat(lines, "\n")
   frame.editBox:SetText(frame.plainText)
   frame.editBox:SetCursorPosition(0)
   frame.scrollFrame:UpdateScrollChildRect()
   frame.scrollFrame:SetVerticalScroll(0)
   frame:Show()
   frame.editBox:SetFocus()
   frame.editBox:HighlightText()
end
-- end: OutputFrame helpers

-- begin: Run helpers
local function FormatStatusTag(status)
   if status == "PASS" then return COLOR_PASS .. "[PASS]" .. COLOR_RESET end
   if status == "WARN" then return COLOR_WARN .. "[WARN]" .. COLOR_RESET end
   if status == "FAIL" then return COLOR_FAIL .. "[FAIL]" .. COLOR_RESET end
   return COLOR_SKIP .. "[SKIP]" .. COLOR_RESET
end

local function CollectSuiteOutput(ctx, verbose, plainLines)
   local badgePlain = (ctx.failed > 0 and "FAIL")
      or (ctx.warned > 0 and "WARN")
      or "PASS"
   local badgeColor = (ctx.failed > 0 and COLOR_FAIL)
      or (ctx.warned > 0 and COLOR_WARN)
      or COLOR_PASS

   local summaryTail = string.format(
      "(%d pass, %d warn, %d fail, %d skip)",
      ctx.passed, ctx.warned, ctx.failed, ctx.skipped
   )
   print(string.format(
      "%sCrossHotbar Test [%s]:%s %s%s%s %s",
      COLOR_HEADER, ctx.name, COLOR_RESET,
      badgeColor, badgePlain, COLOR_RESET, summaryTail
   ))
   table.insert(plainLines, "")
   table.insert(plainLines, string.format("[%s] %s %s", ctx.name, badgePlain, summaryTail))

   for _, entry in ipairs(ctx.entries) do
      if verbose or entry.status ~= "PASS" then
         local suffix = entry.detail and (" - " .. entry.detail) or ""
         print("  " .. FormatStatusTag(entry.status) .. " " .. entry.label .. suffix)
         table.insert(plainLines, string.format("  [%s] %s%s", entry.status, entry.label, suffix))
      end
   end
end

local function ParseArgs(argStr)
   local target = nil
   local opts = { verbose = false, loadLoD = false, chatOnly = false }
   if argStr and argStr ~= "" then
      for token in argStr:gmatch("%S+") do
         local low = token:lower()
         if low == "verbose" or low == "-v" then
            opts.verbose = true
         elseif low == "lod" or low == "-lod" then
            opts.loadLoD = true
         elseif low == "chat" then
            opts.chatOnly = true
         elseif not target then
            target = low
         end
      end
   end
   return target or "all", opts
end
-- end: Run helpers

function Tests:PrintUsage()
   print(COLOR_HEADER .. "CrossHotbar Dev Tests:" .. COLOR_RESET)
   print("  /chb test [suite|all] [lod] [verbose] [chat]")
   print("  /chb test sync  - Forever Context-9 override binding check")
   for _, key in ipairs(self.suiteOrder) do
      local suite = self.suites[key]
      print(string.format("  /chb test %s - %s", suite.key, suite.description))
   end
end

function Tests:Run(argStr)
   local target, opts = ParseArgs(argStr)
   if target == "help" or target == "list" then
      self:PrintUsage()
      return
   end

   local toRun = {}
   if target == "all" then
      for _, key in ipairs(self.suiteOrder) do
         table.insert(toRun, self.suites[key])
      end
   elseif self.suites[target] then
      table.insert(toRun, self.suites[target])
   else
      print(COLOR_FAIL .. "CrossHotbar: Unknown test suite '" .. target .. "'." .. COLOR_RESET)
      self:PrintUsage()
      return
   end

   local version, build = GetBuildInfo()
   local backend = addon.GamePad and addon.GamePad.syncBackend or "UNKNOWN"
   local headerInfo = string.format(
      "(WoW %s.%s, project=%s, sync=%s)",
      tostring(version or "?"), tostring(build or "?"),
      tostring(WOW_PROJECT_ID or "?"), tostring(backend)
   )
   print(COLOR_HEADER .. "CrossHotbar Sanity Tests" .. COLOR_RESET .. " " .. headerInfo)

   local plainLines = { "CrossHotbar Sanity Tests " .. headerInfo }
   local totalPass, totalWarn, totalFail, totalSkip = 0, 0, 0, 0
   for _, suite in ipairs(toRun) do
      local ctx = TestContext.New(suite.name)
      local ok, err = pcall(suite.fn, TestContext, ctx, opts)
      if not ok then
         TestContext.Fail(ctx, "suite runtime error", tostring(err))
      end
      CollectSuiteOutput(ctx, opts.verbose, plainLines)
      totalPass = totalPass + ctx.passed
      totalWarn = totalWarn + ctx.warned
      totalFail = totalFail + ctx.failed
      totalSkip = totalSkip + ctx.skipped
   end

   if #toRun > 1 then
      local totalLine = string.format(
         "Total: %d pass, %d warn, %d fail, %d skip",
         totalPass, totalWarn, totalFail, totalSkip
      )
      print(COLOR_HEADER .. totalLine .. COLOR_RESET)
      table.insert(plainLines, "")
      table.insert(plainLines, totalLine)
   end

   if not opts.chatOnly then
      ShowOutputFrame(plainLines)
   end
end
