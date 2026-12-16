local ADDON, addon = ...
local locale = addon.Locale

-------------------------------------------------------------------------------
-- Constants & Static Schema
-------------------------------------------------------------------------------

addon.ConfigUpdated = true
addon.ApplyCallbacks = {}
addon.InitializeCallbacks = {}
addon.BindingModules = {}

local Events = CreateFromMixins(CallbackRegistryMixin)
Events:OnLoad()
Events:GenerateCallbackEvents({
   "PAGE_CHANGED",
   "FOCUS_CHANGED",
   "EDIT_MODE_CHANGED",
   "RELOAD_REQUIRED",
   "MODAL_VISIBILITY_CHANGED",
})
addon.Events = Events

addon.GamePadButtonList = {
   "FACER",
   "FACEU",
   "FACED",
   "FACEL",
   "DPADR",
   "DPADU",
   "DPADD",
   "DPADL",
   "STCKL",
   "STCKR",
   "SPADL",
   "SPADR",
   "TRIGL",
   "TRIGR",
   "PPADL",
   "PPADR",
   "TPADL",
   "TPADR",
   "SOCIA",
   "OPTIO",
   "SYSTM"
}

addon.GamePadButtonHotKeys = {
   FACER = {'PAD2', '', ''},
   FACEU = {'PAD4', '', ''},
   FACED = {'PAD1', '', ''},
   FACEL = {'PAD3', '', ''},
   DPADR = {'PADDRIGHT', '', ''},
   DPADU = {'PADDUP', '', ''},
   DPADD = {'PADDDOWN', '', ''},
   DPADL = {'PADDLEFT', '', ''},
   STCKL = {'PADLSTICK', '', ''},
   STCKR = {'PADRSTICK', '', ''},
   SPADL = {'PADLSHOULDER', '', ''},
   SPADR = {'PADRSHOULDER', '', ''},
   TRIGL = {'PADLTRIGGER', '', ''},
   TRIGR = {'PADRTRIGGER', '', ''},
   PPADL = {'PADPADDLE2', '', ''},
   PPADR = {'PADPADDLE1', '', ''},
   TPADL = {'PADBACK', '', ''},
   TPADR = {'PAD6', '', ''},
   SOCIA = {'PADSOCIAL', '', ''},
   OPTIO = {'PADFORWARD', '', ''},
   SYSTM = {'PADSYSTEM', '', ''}
}

addon.ValidActionPages = {
   1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14, 15
}

addon.GamePadModifierList = {
   "SPADL",
   "SPADR",
   "PPADL",
   "PPADR"
}

-- IMPORTANT: Every module caches `local config = addon.Config` at load time.
-- Never reassign `addon.Config = ...` after load; always update it in place
-- via `addon:StorePreset(addon.Config, source)`.
addon.Config = CopyTable(addon.Defaults_DB.Presets[1])
addon.Config.Mutable = true
addon.Config.Name = ""

-------------------------------------------------------------------------------
-- Registries & Lookup Helpers
-------------------------------------------------------------------------------

function addon:ActionListAdd(listname, category, actionlist, defaultvalue)
   if addon[listname] == nil then
      addon[listname] = {{ cat = "", values = {defaultvalue} }}
   end

   local idx = 0
   for i, data in ipairs(addon[listname]) do
      if data.cat == category then
         idx = i
      end
   end
   if idx == 0 then
      table.insert(addon[listname], { cat = category, values = {} })
      idx = #addon[listname]
   end

   for _, action in ipairs(actionlist) do
      table.insert(addon[listname][idx].values, action[1])
   end

   table.sort(addon[listname], function(a, b)
      return (a.cat < b.cat)
   end)
end

function addon:ActionListToTable(actionlist)
   local actiontable = {}
   for _, action in ipairs(actionlist) do
      local key, value = unpack(action)
      actiontable[key] = value
   end
   return actiontable
end

function addon:AddApplyCallback(applyfunc)
   table.insert(self.ApplyCallbacks, applyfunc)
end

function addon:AddInitCallback(initfunc)
   table.insert(self.InitializeCallbacks, initfunc)
end

function addon:RegisterBindingModule(moduleFrame, priority)
   if not moduleFrame then return end
   priority = priority or 50
   for _, entry in ipairs(self.BindingModules) do
      if entry.frame == moduleFrame then
         entry.priority = priority
         if self.GamePad and self.GamePad.SyncBindingModules then
            self.GamePad:SyncBindingModules()
         end
         return
      end
   end
   table.insert(self.BindingModules, {
      frame = moduleFrame,
      priority = priority,
      order = #self.BindingModules + 1
   })
   if self.GamePad and self.GamePad.SyncBindingModules then
      self.GamePad:SyncBindingModules()
   end
end

function addon:GetButtonIcon(button)
   return addon.GamePadButtonHotKeys[button][2]
end

function addon:GetButtonHotKey(button)
   return addon.GamePadButtonHotKeys[button][3]
end

local function ParseConditionalPages(prefix, outTable)
   if type(prefix) ~= "string" or prefix == "" then return end
   for clause in string.gmatch(prefix, "[^;]+") do
      local pageStr = string.match(clause, "%]%s*(%d+)%s*$")
         or string.match(clause, "^%s*(%d+)%s*$")
      if pageStr then
         local num = tonumber(pageStr)
         if num then
            outTable[num] = true
         end
      end
   end
end

function addon:GetActionPageRoles(hotbarCfg)
   local cfg = hotbarCfg or addon.Config.Hotbar
   local condPages = {}
   ParseConditionalPages(cfg.LPagePrefix, condPages)
   ParseConditionalPages(cfg.RPagePrefix, condPages)
   ParseConditionalPages(cfg.LRPagePrefix, condPages)
   ParseConditionalPages(cfg.RLPagePrefix, condPages)

   local roles = {}
   for _, p in ipairs(addon.ValidActionPages) do
      local isL    = (cfg.LPageIndex == p)
      local isR    = (cfg.RPageIndex == p)
      local isLR   = (cfg.LRPageIndex == p)
      local isRL   = (cfg.RLPageIndex == p)
      local isCond = (condPages[p] == true)

      local tags = {}
      if isL  then table.insert(tags, locale.HOTBAR_USAGE_LEFT)  end
      if isR  then table.insert(tags, locale.HOTBAR_USAGE_RIGHT) end
      if isLR then table.insert(tags, locale.HOTBAR_USAGE_LR)    end
      if isRL then table.insert(tags, locale.HOTBAR_USAGE_RL)    end
      if isCond then table.insert(tags, locale.HOTBAR_USAGE_COND) end

      local kind = "OPEN"
      if isL or isR then
         kind = "MAIN"
      elseif isLR or isRL then
         kind = "BACK"
      elseif isCond then
         kind = "COND"
      end

      roles[p] = {
         kind   = kind,
         isL    = isL,
         isR    = isR,
         isLR   = isLR,
         isRL   = isRL,
         isCond = isCond,
         tags   = tags,
      }
   end
   return roles
end

function addon:GetActionPageUsageLabel(page, hotbarCfg)
   local roles = self:GetActionPageRoles(hotbarCfg)
   local info = roles[page]
   local base = string.format(locale.HOTBAR_PAGE_OPTION_FORMAT, page)
   if info and #info.tags > 0 then
      return string.format("%s (%s)", base, table.concat(info.tags, "/"))
   end
   return base
end

-------------------------------------------------------------------------------
-- SavedVariables & Preset Helpers
-------------------------------------------------------------------------------

-- Top-level scalar/table sections copied and backfilled for every preset
-- (PadActions is handled separately because it is a 2-level button map).
-- Exposed on `addon` so PresetUI's dirty check stays in sync automatically.
local PRESET_SECTIONS = { "Hotbar", "GamePad", "Interface" }
addon.PresetSections = PRESET_SECTIONS

function addon:GetConfigDBValue(name)
   if CrossHotbar_DB and name then
      return CrossHotbar_DB[name]
   end
   return nil
end

function addon:SetConfigDBValue(name, value)
   if CrossHotbar_DB and name and value ~= nil then
      CrossHotbar_DB[name] = value
   end
end

-- Copies preset data into `to` in place (preserving table references).
-- Traps to avoid:
-- - Guard `to == from` before wiping, otherwise a self-copy erases `from`.
-- - Wipe sections in place rather than leaving leftover keys; stale keys from
--   older SavedVariables would keep PresetUI's `tCompare` dirty check stuck on.
-- - Deep-copy nested tables (e.g. RGB color arrays) so presets never alias.
-- - Loading an immutable preset clears `to.Name` to "" so the user must enter
--   a custom name rather than attempting to overwrite the built-in default.
--   Callers overwriting a mutable preset MUST set `from.Name` first.
function addon:StorePreset(to, from)
   if not to or not to.Mutable or not from or to == from then return end

   if from.Mutable then
      to.Name = from.Name or ""
   else
      to.Name = ""
   end
   to.Description = from.Description or ""

   for _, sec in ipairs(PRESET_SECTIONS) do
      if to[sec] == nil then
         to[sec] = {}
      else
         wipe(to[sec])
      end
      if from[sec] then
         for key, value in pairs(from[sec]) do
            if type(value) == "table" then
               to[sec][key] = CopyTable(value)
            else
               to[sec][key] = value
            end
         end
      end
   end

   if to.PadActions == nil then
      to.PadActions = {}
   else
      wipe(to.PadActions)
   end
   if from.PadActions then
      for button, attributes in pairs(from.PadActions) do
         if type(attributes) == "table" then
            to.PadActions[button] = {}
            for key, value in pairs(attributes) do
               if type(value) == "table" then
                  to.PadActions[button][key] = CopyTable(value)
               else
                  to.PadActions[button][key] = value
               end
            end
         end
      end
   end
end

-- Fills missing or wrong-typed fields on an existing preset/LastConfig using
-- `defaults` (Presets[1]) without overwriting valid user values.
-- Intentionally additive-only (does not prune unknown/older keys) so user
-- presets are modified as little as possible and schema drift vs updated
-- built-in presets remains visible via "* Unsaved changes".
local function BackfillPresetDefaults(target, defaults)
   if not target or not defaults then return end
   if type(target.Name) ~= "string" then
      target.Name = ""
   end
   if type(target.Description) ~= "string" then
      target.Description = ""
   end
   for _, sec in ipairs(PRESET_SECTIONS) do
      if defaults[sec] then
         if type(target[sec]) ~= "table" then
            target[sec] = {}
         end
         for key, value in pairs(defaults[sec]) do
            if type(value) == "table" then
               local cur = target[sec][key]
               if type(cur) ~= "table" or (#value > 0 and #cur < #value) then
                  target[sec][key] = CopyTable(value)
               end
            elseif target[sec][key] == nil then
               target[sec][key] = value
            end
         end
      end
   end
   if defaults.PadActions then
      if type(target.PadActions) ~= "table" then
         target.PadActions = {}
      end
      for button, attrs in pairs(defaults.PadActions) do
         if type(target.PadActions[button]) ~= "table" then
            target.PadActions[button] = CopyTable(attrs)
         else
            for key, value in pairs(attrs) do
               if target.PadActions[button][key] == nil then
                  target.PadActions[button][key] = value
               end
            end
         end
      end
   end
end

-- Self-healing helper used by ReconcilePresets for three SavedVariables cases:
-- 1) blank preset names, 2) duplicate mutable names (both possible from the
-- pre-1.0.31 Save-overwrite bug), and 3) mutable presets colliding with a
-- built-in immutable default's name. Never triggers on clean, unique names.
local function GetUniquePresetName(baseName, usedNames)
   if not usedNames[baseName] then
      return baseName
   end
   local suffix = 2
   while usedNames[baseName .. " " .. suffix] do
      suffix = suffix + 1
   end
   return baseName .. " " .. suffix
end

-- Rebuilds `db.Presets` safely across new installs, upgrades, and edited DBs.
-- Invariants / traps to avoid:
-- - NEVER overwrite `db.Presets[1]` / `[2]` by hardcoded index: a user who
--   deleted immutable defaults in an older version or SavedVariables may have
--   custom presets shifted into `[1]` / `[2]`. Match built-ins by Name instead.
-- - NEVER gate starter-sample seeding on "has any mutable preset": deleting
--   both starter examples intentionally leaves zero mutable presets. Only pass
--   `seedSamples = true` for a brand-new DB or an empty Presets table.
-- - Track `activePreset` by table identity before rebuilding so `ActivePreset`
--   follows the user's preset if indices shift, and clamp invalid indices to 1.
local function ReconcilePresets(db, seedSamples)
   local oldPresets = db.Presets
   local activePreset = (type(db.ActivePreset) == "number")
      and oldPresets[db.ActivePreset] or nil

   -- Collect existing presets in numeric key order, compacting any sparse gaps
   -- so `ipairs` in dropdowns never stops early and hides later presets.
   local existingKeys = {}
   for k, p in pairs(oldPresets) do
      if type(k) == "number" and type(p) == "table" then
         table.insert(existingKeys, k)
      end
   end
   table.sort(existingKeys)

   local newPresets = {}
   local immutableByName = {}
   local reservedNames = {}
   local assignedNames = {}
   local newActiveIdx = nil

   -- Always place fresh copies of immutable defaults first.
   for _, default in ipairs(addon.Defaults_DB.Presets) do
      if not default.Mutable then
         table.insert(newPresets, CopyTable(default))
         immutableByName[default.Name] = #newPresets
         reservedNames[default.Name] = true
         assignedNames[default.Name] = true
      end
   end

   if activePreset and not activePreset.Mutable and immutableByName[activePreset.Name] then
      newActiveIdx = immutableByName[activePreset.Name]
   end

   if seedSamples then
      -- Brand-new DB or empty preset list: seed mutable example presets once.
      for _, default in ipairs(addon.Defaults_DB.Presets) do
         if default.Mutable then
            table.insert(newPresets, CopyTable(default))
            reservedNames[default.Name] = true
            assignedNames[default.Name] = true
         end
      end
   else
      -- Pre-collect existing names so generated fallback/dedup names cannot
      -- collide with a preset appearing later in the list.
      for _, k in ipairs(existingKeys) do
         local p = oldPresets[k]
         if type(p.Name) == "string" then
            local trimmed = strtrim(p.Name)
            if trimmed ~= "" then
               reservedNames[trimmed] = true
            end
         end
      end

      -- Existing DB: preserve every user/mutable preset without overwriting by index.
      -- Built-in immutables (Mutable == false) are always rebuilt from Defaults_DB
      -- above, so stale/client-gated immutables do not linger as non-deletable orphans.
      for _, k in ipairs(existingKeys) do
         local p = oldPresets[k]
         local isBuiltInImmutable = (p.Mutable == false)
         if not isBuiltInImmutable then
            local name = (type(p.Name) == "string") and strtrim(p.Name) or ""
            if name == "" then
               p.Name = GetUniquePresetName(locale.PRESET_CUSTOM_NAME, reservedNames)
            elseif immutableByName[name] then
               p.Name = GetUniquePresetName(
                  name .. " (" .. locale.PRESET_CUSTOM_NAME .. ")", reservedNames
               )
            elseif assignedNames[name] then
               p.Name = GetUniquePresetName(name, reservedNames)
            else
               p.Name = name
            end
            reservedNames[p.Name] = true
            assignedNames[p.Name] = true
            table.insert(newPresets, p)
            if p == activePreset then
               newActiveIdx = #newPresets
            end
         end
      end
   end

   db.Presets = newPresets
   if newActiveIdx and newPresets[newActiveIdx] then
      db.ActivePreset = newActiveIdx
   elseif type(db.ActivePreset) ~= "number" or not newPresets[db.ActivePreset] then
      db.ActivePreset = 1
   end
end

-------------------------------------------------------------------------------
-- Lifecycle & Events
-------------------------------------------------------------------------------

function addon:ApplyConfig(updated)
   if updated then
      addon.ConfigUpdated = true
   end
   if addon.ConfigUpdated then
      for key, button in pairs(addon.GamePadButtonHotKeys) do
         local text = button[1] .. addon.Config.Hotbar.HKEYType
         button[2] = GetBindingText(text)
         if button[2] == text then
            button[2] = GetBindingText(button[1])
         end
         button[3] = GetBindingText(text, 'KEY_ABBR_')
         if button[3] == text then
            button[3] = GetBindingText(button[1], 'KEY_ABBR_')
         end
         addon.GamePadButtonHotKeys[key][2] = button[2]
         addon.GamePadButtonHotKeys[key][3] = button[3]
      end
      if not InCombatLockdown() then
         for _, callback in ipairs(addon.ApplyCallbacks) do
            callback()
         end
         addon.ConfigUpdated = false
      end
   end
end

function addon:LoadConfig(isInitialLogin, isReloadingUi)
   addon:ApplyConfig(isInitialLogin or isReloadingUi)
end

function addon:InitConfig(addonName)
   if addonName == ADDON then
      EventRegistry:UnregisterFrameEventAndCallback("ADDON_LOADED", ADDON)

      local isNewDB = (CrossHotbar_DB == nil)
      if isNewDB then
         local defaultSlotBank = addon:IsForever() and "AUTO" or "MKB"
         CrossHotbar_DB = {
            Version = "v1.0.0",
            ActivePreset = 1,
            ActiveSet = 1,
            ActionSlotBank = defaultSlotBank,
            Presets = {}
         }
      elseif CrossHotbar_DB.ActionSlotBank == nil then
         -- Preserve existing users' MKB slot assignments on upgrade.
         CrossHotbar_DB.ActionSlotBank = "MKB"
      end

      -- Order matters: ensure Presets exists -> reconcile & clamp ActivePreset ->
      -- backfill missing keys -> load addon.Config -> run InitializeCallbacks.
      if type(CrossHotbar_DB.Presets) ~= "table" then
         CrossHotbar_DB.Presets = {}
      end

      local seedSamples = isNewDB or (next(CrossHotbar_DB.Presets) == nil)
      ReconcilePresets(CrossHotbar_DB, seedSamples)

      for k, default in pairs(addon.Defaults_DB) do
         if CrossHotbar_DB[k] == nil then
            if type(default) == "table" then
               CrossHotbar_DB[k] = CopyTable(default)
            else
               CrossHotbar_DB[k] = default
            end
         end
      end

      local defaultTemplate = addon.Defaults_DB.Presets[1]
      for _, p in ipairs(CrossHotbar_DB.Presets) do
         BackfillPresetDefaults(p, defaultTemplate)
      end
      if type(CrossHotbar_DB.LastConfig) == "table" then
         BackfillPresetDefaults(CrossHotbar_DB.LastConfig, defaultTemplate)
         addon:StorePreset(addon.Config, CrossHotbar_DB.LastConfig)
      else
         addon:StorePreset(
            addon.Config, CrossHotbar_DB.Presets[CrossHotbar_DB.ActivePreset]
         )
      end

      addon.parentFrame = addon.Crosshotbar
      for _, callback in ipairs(addon.InitializeCallbacks) do
         callback()
      end
   end
end

function addon:StoreConfig()
   if not CrossHotbar_DB then return end
   CrossHotbar_DB.LastConfig = { Mutable = true, Name = "" }
   addon:StorePreset(CrossHotbar_DB.LastConfig, addon.Config)
end

EventRegistry:RegisterFrameEventAndCallback("PLAYER_ENTERING_WORLD", addon.LoadConfig, ADDON)
EventRegistry:RegisterFrameEventAndCallback("PLAYER_REGEN_ENABLED", addon.LoadConfig, ADDON)
EventRegistry:RegisterFrameEventAndCallback("PLAYER_LOGOUT", addon.StoreConfig, ADDON)
EventRegistry:RegisterFrameEventAndCallback("ADDON_LOADED", addon.InitConfig, ADDON)

addon.UIHider = CreateFrame("Frame", nil, UIParent)
addon.UIHider:SetAllPoints(UIParent)
addon.UIHider:Hide()
