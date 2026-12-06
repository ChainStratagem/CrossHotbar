local ADDON, addon = ...
local locale = addon.Locale

addon.ConfigUpdated = true
addon.ApplyCallbacks = {}
addon.InitializeCallbacks = {}
addon.BindingModules = {}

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

addon.Defaults_DB = {
   Presets = {
      [1] = {
         Mutable = false,
         Name = "Gamepad_Preset",
         Description = locale.PRESET_DESC_GAMEPAD,
         Hotbar = {
            WXHBType = "HIDE",
            DCLKType = "ENABLE",
            DDAAType = "DADA",
            HKEYType = "_SHP",
            CondLayoutType = "EXPANDED",
            LPagePrefix = "",
            RPagePrefix = "[overridebar][possessbar][shapeshift][bonusbar:5]possess;[bonusbar:3]9;[bonusbar:1,stealth:1]8;[bonusbar:1]7;[bonusbar:4]10;",
            LRPagePrefix = "",
            RLPagePrefix = "",
            LPageIndex = 2,
            RPageIndex = 1,
            LRPageIndex = 6,
            RLPageIndex = 5
         },
         GamePad = {
            CVSetup = true,
            MouseLook = false,
            GamePadLook = true,
            GPEnable = 1,
            GPAutoCursor = 0,
            GPAutoSticks = 0,
            GPAutoJump = 0,
            GPTargetCursor = 1,
            GPCenterCursor = 0,
            GPCenterEmu = 1,
            GPDeviceID = 1,
            GPYawSpeed = 3,
            GPPitchSpeed = 3,
            GPShift = "NONE",
            GPCtrl = "NONE",
            GPAlt = "NONE",
            GPLeftClick = "PADLTRIGGER",
            GPRightClick = "PADRTRIGGER",
            GPOverlapMouse = 2000
         },
         Interface = {
            ActionBarHide = "HIDEALL",
            VehicleBarHide = "HIDEALL",
            UnitRaidOrientation = "VERTICAL",
            UnitPartyOrientation = "VERTICAL",
            UnitTargetActiveEnable = true,
            UnitTargetActiveColor = {1.0, 1.0, 1.0},
            UnitTargetInActiveEnable = true,
            UnitTargetInActiveColor = {0.2, 1.0, 0.6},
            UnitTargetPadding = 3
         },
         PadActions = {
            FACER = {BIND="PAD2",         ACTION="CLEARTARGETING",   TRIGACTION="HOTBARBTN1",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGETWO",      SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVRIGHT",        PPADLTRIGACTION="HOTBARBTN5",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACEU = {BIND="PAD4",         ACTION="JUMP",             TRIGACTION="HOTBARBTN2",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGEONE",      SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVUP",           PPADLTRIGACTION="HOTBARBTN6",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACED = {BIND="PAD1",         ACTION="INTERACTTARGET",   TRIGACTION="HOTBARBTN3",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGETHREE",    SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVDOWN",         PPADLTRIGACTION="HOTBARBTN7",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACEL = {BIND="PAD3" ,        ACTION="TOGGLEWORLDMAP",   TRIGACTION="HOTBARBTN4",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGEFOUR",     SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVLEFT",         PPADLTRIGACTION="HOTBARBTN8",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADR = {BIND="PADDRIGHT",    ACTION="UNITNAVRIGHT",     TRIGACTION="HOTBARBTN5",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN9",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADU = {BIND="PADDUP",       ACTION="UNITNAVUP",        TRIGACTION="HOTBARBTN6",          SPADLACTION="ZOOMIN",        SPADLTRIGACTION="NONE",     SPADRACTION="NEXTPAGE",     SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN10",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADD = {BIND="PADDDOWN",     ACTION="UNITNAVDOWN",      TRIGACTION="HOTBARBTN7",          SPADLACTION="ZOOMOUT",       SPADLTRIGACTION="NONE",     SPADRACTION="PREVPAGE",     SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN11",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADL = {BIND="PADDLEFT",     ACTION="UNITNAVLEFT",      TRIGACTION="HOTBARBTN8",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN12",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            STCKL = {BIND="PADLSTICK",    ACTION="MACRO CH_MACRO_1", TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            STCKR = {BIND="PADRSTICK",    ACTION="TOGGLESHEATH",     TRIGACTION="EXTRAACTIONBUTTON1",  SPADLACTION="GAMEPADMOUSE",  SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SPADL = {BIND="PADLSHOULDER", ACTION="LEFTSHOULDER",     TRIGACTION="TARGETPREVIOUSENEMY", SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="TARGETLASTHOSTILE",   PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SPADR = {BIND="PADRSHOULDER", ACTION="RIGHTSHOULDER",    TRIGACTION="TARGETNEARESTENEMY",  SPADLACTION="TOGGLESHEATH",  SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="ASSISTTARGET",        PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TRIGL = {BIND="PADLTRIGGER",  ACTION="LEFTHOTBAR",       TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TRIGR = {BIND="PADRTRIGGER",  ACTION="RIGHTHOTBAR",      TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            PPADL = {BIND="PADPADDLE2",   ACTION="LEFTPADDLE",       TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            PPADR = {BIND="PADPADDLE1",   ACTION="RIGHTPADDLE",      TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TPADL = {BIND="PADBACK",      ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TPADR = {BIND="PAD6",         ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SOCIA = {BIND="PADSOCIAL",    ACTION="TOGGLEGAMEMENU",   TRIGACTION="EDITMODE",            SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            OPTIO = {BIND="PADFORWARD",   ACTION="GAMEPADMOUSE",     TRIGACTION="CAMERALOOKTOGGLE",    SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SYSTM = {BIND="PADSYSTEM",    ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}
         }
      },
      [2] = {
         Mutable = false,
         Name = "Keyboard_Preset",
         Description = locale.PRESET_DESC_KEYBOARD,
         Hotbar = {
            WXHBType = "HIDE",
            DCLKType = "ENABLE",
            DDAAType = "DADA",
            HKEYType = "_LTR",
            CondLayoutType = "EXPANDED",
            LPagePrefix = "",
            RPagePrefix = "[overridebar][possessbar][shapeshift][bonusbar:5]possess;[bonusbar:3]9;[bonusbar:1,stealth:1]8;[bonusbar:1]7;[bonusbar:4]10;",
            LRPagePrefix = "",
            RLPagePrefix = "",
            LPageIndex = 2,
            RPageIndex = 1,
            LRPageIndex = 6,
            RLPageIndex = 5
         },
         GamePad = {
            CVSetup = true,
            MouseLook = true,
            GamePadLook = false,
            GPEnable = 1,
            GPAutoCursor = 0,
            GPAutoSticks = 0,
            GPAutoJump = 0,
            GPTargetCursor = 1,
            GPCenterCursor = 0,
            GPCenterEmu = 1,
            GPDeviceID = 1,
            GPYawSpeed = 3,
            GPPitchSpeed = 3,
            GPShift = "NONE",
            GPCtrl = "NONE",
            GPAlt = "NONE",
            GPLeftClick = "PADLTRIGGER",
            GPRightClick = "PADRTRIGGER",
            GPOverlapMouse = 2000
         },
         Interface = {
            ActionBarHide = "HIDEALL",
            VehicleBarHide = "HIDEALL",
            UnitRaidOrientation = "VERTICAL",
            UnitPartyOrientation = "VERTICAL",
            UnitTargetActiveEnable = true,
            UnitTargetActiveColor = {1.0, 1.0, 1.0},
            UnitTargetInActiveEnable = true,
            UnitTargetInActiveColor = {0.2, 1.0, 0.6},
            UnitTargetPadding = 3
         },
         PadActions = {
            FACER = {BIND="1", ACTION="CLEARTARGETING",   TRIGACTION="HOTBARBTN1",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGETWO",      SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVRIGHT",        PPADLTRIGACTION="HOTBARBTN5",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACEU = {BIND="2", ACTION="JUMP",             TRIGACTION="HOTBARBTN2",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGEONE",      SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVUP",           PPADLTRIGACTION="HOTBARBTN6",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            FACED = {BIND="3", ACTION="INTERACTTARGET",   TRIGACTION="HOTBARBTN3",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGETHREE",    SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVDOWN",         PPADLTRIGACTION="HOTBARBTN7",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            FACEL = {BIND="4" ,ACTION="TOGGLEWORLDMAP",   TRIGACTION="HOTBARBTN4",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="PAGEFOUR",     SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVLEFT",         PPADLTRIGACTION="HOTBARBTN8",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            DPADR = {BIND="5", ACTION="UNITNAVRIGHT",     TRIGACTION="HOTBARBTN5",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN9",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            DPADU = {BIND="6", ACTION="UNITNAVUP",        TRIGACTION="HOTBARBTN6",          SPADLACTION="ZOOMIN",        SPADLTRIGACTION="NONE",     SPADRACTION="NEXTPAGE",     SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN10",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            DPADD = {BIND="7", ACTION="UNITNAVDOWN",      TRIGACTION="HOTBARBTN7",          SPADLACTION="ZOOMOUT",       SPADLTRIGACTION="NONE",     SPADRACTION="PREVPAGE",     SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN11",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            DPADL = {BIND="8", ACTION="UNITNAVLEFT",      TRIGACTION="HOTBARBTN8",          SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN12",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            STCKL = {BIND="9", ACTION="MACRO CH_MACRO_1", TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            STCKR = {BIND="0", ACTION="TOGGLESHEATH",     TRIGACTION="EXTRAACTIONBUTTON1",  SPADLACTION="GAMEPADMOUSE",  SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            SPADL = {BIND="-", ACTION="LEFTSHOULDER",     TRIGACTION="TARGETPREVIOUSENEMY", SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="TARGETLASTHOSTILE",   PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            SPADR = {BIND="=", ACTION="RIGHTSHOULDER",    TRIGACTION="TARGETNEARESTENEMY",  SPADLACTION="TOGGLESHEATH",  SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="ASSISTTARGET",        PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            TRIGL = {BIND="[", ACTION="LEFTHOTBAR",       TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            TRIGR = {BIND="]", ACTION="RIGHTHOTBAR",      TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            PPADL = {BIND="\\",ACTION="LEFTPADDLE",       TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}, 
            PPADR = {BIND="'", ACTION="RIGHTPADDLE",      TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},             
            TPADL = {BIND=",", ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TPADR = {BIND=".", ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SOCIA = {BIND=";", ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            OPTIO = {BIND="/", ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SYSTM = {BIND="`", ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",          SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}
         }
      },
      [3] = {
         Mutable = true,
         Name = "Steam_Controller",
         Description = locale.PRESET_DESC_STEAM,
         Hotbar = {
            WXHBType = "SHOW",
            DCLKType = "ENABLE",
            DDAAType = "DDAA",
            HKEYType = "_LTR",
            CondLayoutType = "EXPANDED",
            LPagePrefix = "[overridebar][possessbar][shapeshift][bonusbar:5]possess;[bonusbar:3]9;[bonusbar:1,stealth:1]8;[bonusbar:1]7;[bonusbar:4]10;",
            RPagePrefix = "",
            LRPagePrefix = "",
            RLPagePrefix = "",
            LPageIndex = 2,
            RPageIndex = 1,
            LRPageIndex = 6,
            RLPageIndex = 5
         },
         GamePad = {
            CVSetup = true,
            MouseLook = true,
            GamePadLook = false,
            GPEnable = 1,
            GPAutoCursor = 0,
            GPAutoSticks = 0,
            GPAutoJump = 0,
            GPTargetCursor = 1,
            GPCenterCursor = 0,
            GPCenterEmu = 1,
            GPDeviceID = 1,
            GPYawSpeed = 3,
            GPPitchSpeed = 3,
            GPShift = "NONE",
            GPCtrl = "NONE",
            GPAlt = "NONE",
            GPLeftClick = "PADLTRIGGER",
            GPRightClick = "PADRTRIGGER",
            GPOverlapMouse = 2000
         },
         Interface = {
            ActionBarHide = "HIDEALL",
            VehicleBarHide = "HIDEALL",
            UnitRaidOrientation = "VERTICAL",
            UnitPartyOrientation = "VERTICAL",
            UnitTargetActiveEnable = true,
            UnitTargetActiveColor = {1.0, 1.0, 1.0},
            UnitTargetInActiveEnable = true,
            UnitTargetInActiveColor = {0.2, 1.0, 0.6},
            UnitTargetPadding = 3
         },
         PadActions = {
            FACER = {BIND="1",  ACTION="UNITNAVRIGHT",     TRIGACTION="HOTBARBTN1",          SPADLACTION="TARGETPARTYMEMBER2",     SPADLTRIGACTION="NONE",     SPADRACTION="PAGETWO",     SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="HOTBARBTN5",          PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACEU = {BIND="2",  ACTION="UNITNAVUP",        TRIGACTION="HOTBARBTN2",          SPADLACTION="TARGETPARTYMEMBER1",     SPADLTRIGACTION="NONE",     SPADRACTION="PAGEONE",     SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="HOTBARBTN6",          PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACED = {BIND="3",  ACTION="UNITNAVDOWN",      TRIGACTION="HOTBARBTN3",          SPADLACTION="TARGETPARTYMEMBER3",     SPADLTRIGACTION="NONE",     SPADRACTION="PAGETHREE",   SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="HOTBARBTN7",          PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACEL = {BIND="4" , ACTION="UNITNAVLEFT",      TRIGACTION="HOTBARBTN4",          SPADLACTION="TARGETPARTYMEMBER4",     SPADLTRIGACTION="NONE",     SPADRACTION="PAGEFOUR",    SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="HOTBARBTN8",          PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADR = {BIND="5",  ACTION="CLEARTARGETING",   TRIGACTION="HOTBARBTN9",          SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NEXTPAGE",    SPADRTRIGACTION="NONE",         PPADLACTION="UNITNAVRIGHT",       PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADU = {BIND="6",  ACTION="JUMP",             TRIGACTION="HOTBARBTN10",         SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="ZOOMIN",      SPADRTRIGACTION="NONE",         PPADLACTION="UNITNAVUP",          PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADD = {BIND="7",  ACTION="INTERACTTARGET",   TRIGACTION="HOTBARBTN11",         SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="ZOOMOUT",     SPADRTRIGACTION="NONE",         PPADLACTION="UNITNAVDOWN",        PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADL = {BIND="8",  ACTION="TOGGLEWORLDMAP",   TRIGACTION="HOTBARBTN12",         SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="PREVPAGE",    SPADRTRIGACTION="NONE",         PPADLACTION="UNITNAVLEFT",        PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            STCKL = {BIND="9",  ACTION="MACRO CH_MACRO_1", TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            STCKR = {BIND="0",  ACTION="TOGGLESHEATH",     TRIGACTION="EXTRAACTIONBUTTON1",  SPADLACTION="TARGETSELF",             SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SPADL = {BIND="-",  ACTION="LEFTSHOULDER",     TRIGACTION="TARGETPREVIOUSENEMY", SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="TARGETLASTHOSTILE",  PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SPADR = {BIND="=",  ACTION="RIGHTSHOULDER",    TRIGACTION="TARGETNEARESTENEMY",  SPADLACTION="TOGGLESHEATH",           SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="ASSISTTARGET",       PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TRIGL = {BIND="[",  ACTION="LEFTHOTBAR",       TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TRIGR = {BIND="]",  ACTION="RIGHTHOTBAR",      TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            PPADL = {BIND="\\", ACTION="LEFTPADDLE",       TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            PPADR = {BIND="'",  ACTION="CAMERALOOKHOLD",   TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TPADL = {BIND=",",  ACTION="CAMERALOOKON",     TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TPADR = {BIND=".",  ACTION="CAMERALOOKOFF",    TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SOCIA = {BIND=";",  ACTION="GAMEMENU",         TRIGACTION="EDITMODE",            SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            OPTIO = {BIND="/",  ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SYSTM = {BIND="`",  ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",                   SPADLTRIGACTION="NONE",     SPADRACTION="NONE",        SPADRTRIGACTION="NONE",         PPADLACTION="NONE",               PPADLTRIGACTION="NONE",                PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}
         }
      },
      [4] = {
         Mutable = true,
         Name = "Dualshock 5 Edge",
         Description = locale.PRESET_DESC_DS5_EDGE,
         Hotbar = {
            WXHBType = "SHOW",
            DCLKType = "ENABLE",
            DDAAType = "DDAA",
            HKEYType = "_SHP",
            CondLayoutType = "EXPANDED",
            LPagePrefix = "[overridebar][possessbar][shapeshift][bonusbar:5]possess;[bonusbar:3]9;[bonusbar:1,stealth:1]8;[bonusbar:1]7;[bonusbar:4]10;",
            RPagePrefix = "",
            LRPagePrefix = "",
            RLPagePrefix = "",
            LPageIndex = 2,
            RPageIndex = 1,
            LRPageIndex = 6,
            RLPageIndex = 5
         },
         GamePad = {
            CVSetup = true,
            MouseLook = false,
            GamePadLook = true,
            GPEnable = 1,
            GPAutoCursor = 0,
            GPAutoSticks = 0,
            GPAutoJump = 0,
            GPTargetCursor = 0,
            GPCenterCursor = 0,
            GPCenterEmu = 1,
            GPDeviceID = 1,
            GPYawSpeed = 3,
            GPPitchSpeed = 3,
            GPShift = "NONE",
            GPCtrl = "NONE",
            GPAlt = "NONE",
            GPLeftClick = "PADLTRIGGER",
            GPRightClick = "PADRTRIGGER",
            GPOverlapMouse = 2000
         },
         Interface = {
            ActionBarHide = "HIDEALL",
            VehicleBarHide = "HIDEALL",
            UnitRaidOrientation = "VERTICAL",
            UnitPartyOrientation = "VERTICAL",
            UnitTargetActiveEnable = true,
            UnitTargetActiveColor = {1.0, 1.0, 1.0},
            UnitTargetInActiveEnable = true,
            UnitTargetInActiveColor = {0.2, 1.0, 0.6},
            UnitTargetPadding = 3
         },
         PadActions = {
            FACER = {BIND="PAD2",         ACTION="CLEARTARGETING",   TRIGACTION="HOTBARBTN1",          SPADLACTION="TARGETPARTYMEMBER2",      SPADLTRIGACTION="NONE",     SPADRACTION="PAGETWO",      SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVRIGHT",        PPADLTRIGACTION="HOTBARBTN5",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACEU = {BIND="PAD4",         ACTION="JUMP",             TRIGACTION="HOTBARBTN2",          SPADLACTION="TARGETPARTYMEMBER1",      SPADLTRIGACTION="NONE",     SPADRACTION="PAGEONE",      SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVUP",           PPADLTRIGACTION="HOTBARBTN6",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACED = {BIND="PAD1",         ACTION="INTERACTTARGET",   TRIGACTION="HOTBARBTN3",          SPADLACTION="TARGETPARTYMEMBER3",      SPADLTRIGACTION="NONE",     SPADRACTION="PAGETHREE",    SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVDOWN",         PPADLTRIGACTION="HOTBARBTN7",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            FACEL = {BIND="PAD3" ,        ACTION="TOGGLEWORLDMAP",   TRIGACTION="HOTBARBTN4",          SPADLACTION="TARGETPARTYMEMBER4",      SPADLTRIGACTION="NONE",     SPADRACTION="PAGEFOUR",     SPADRTRIGACTION="NONE",     PPADLACTION="UNITNAVLEFT",         PPADLTRIGACTION="HOTBARBTN8",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADR = {BIND="PADDRIGHT",    ACTION="UNITNAVRIGHT",     TRIGACTION="HOTBARBTN5",          SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NEXTPAGE",     SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN9",      PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADU = {BIND="PADDUP",       ACTION="UNITNAVUP",        TRIGACTION="HOTBARBTN6",          SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="ZOOMIN",       SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN10",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADD = {BIND="PADDDOWN",     ACTION="UNITNAVDOWN",      TRIGACTION="HOTBARBTN7",          SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="ZOOMOUT",      SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN11",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            DPADL = {BIND="PADDLEFT",     ACTION="UNITNAVLEFT",      TRIGACTION="HOTBARBTN8",          SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="PREVPAGE",     SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="HOTBARBTN12",     PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            STCKL = {BIND="PADLSTICK",    ACTION="MACRO CH_MACRO_1", TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            STCKR = {BIND="PADRSTICK",    ACTION="TOGGLESHEATH",     TRIGACTION="EXTRAACTIONBUTTON1",  SPADLACTION="TARGETSELF",              SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SPADL = {BIND="PADLSHOULDER", ACTION="LEFTSHOULDER",     TRIGACTION="TARGETPREVIOUSENEMY", SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="TARGETLASTHOSTILE",   PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SPADR = {BIND="PADRSHOULDER", ACTION="RIGHTSHOULDER",    TRIGACTION="TARGETNEARESTENEMY",  SPADLACTION="TOGGLESHEATH",            SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="ASSISTTARGET",        PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TRIGL = {BIND="PADLTRIGGER",  ACTION="LEFTHOTBAR",       TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TRIGR = {BIND="PADRTRIGGER",  ACTION="RIGHTHOTBAR",      TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            PPADL = {BIND="PADPADDLE2",   ACTION="LEFTPADDLE",       TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            PPADR = {BIND="PADPADDLE1",   ACTION="CAMERALOOKHOLD",   TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TPADL = {BIND="PADBACK",      ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            TPADR = {BIND="PAD6",         ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SOCIA = {BIND="PADSOCIAL",    ACTION="TOGGLEGAMEMENU",   TRIGACTION="EDITMODE",            SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            OPTIO = {BIND="PADFORWARD",   ACTION="GAMEPADMOUSE",     TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"},
            SYSTM = {BIND="PADSYSTEM",    ACTION="NONE",             TRIGACTION="NONE",                SPADLACTION="NONE",                    SPADLTRIGACTION="NONE",     SPADRACTION="NONE",         SPADRTRIGACTION="NONE",     PPADLACTION="NONE",                PPADLTRIGACTION="NONE",            PPADRACTION="NONE",      PPADRTRIGACTION="NONE"}
         }
      }
   }
}

addon.Config = CopyTable(addon.Defaults_DB.Presets[1])
addon.Config.Mutable = true
addon.Config.Name = ""

function addon:ActionListAdd(listname, category, actionlist, defaultvalue)
   if addon[listname] == nil then
      addon[listname] = {{ cat = "", values = {defaultvalue} }}
   end

   local idx = 0
   for i,data in ipairs(addon[listname]) do
      if data.cat == category then
          idx = i
      end
   end
   if idx == 0 then
      table.insert(addon[listname], { cat = category, values = {} })
      idx = #addon[listname]
   end
   
   for _,action in ipairs(actionlist) do
      table.insert(addon[listname][idx].values, action[1])
   end
   
   table.sort(addon[listname], function (a, b)
      return(a.cat < b.cat)
   end)
end

function addon:ActionListToTable(actionlist)
   local actiontable = {}
   for _,action in ipairs(actionlist) do
      local key,value = unpack(action)
      actiontable[key] = value
   end
   return actiontable
end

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

function addon:StorePreset(to, from)
   if to.Mutable then
      if from.Mutable then
         to.Name = from.Name
      else
         to.Name = ""
      end
      to.Description = from.Description
      if to.Hotbar == nil then to.Hotbar = {} end
      if from.Hotbar then
         for key, value in pairs(from.Hotbar) do
            to.Hotbar[key] = value 
         end
      end
      
      if to.GamePad == nil then to.GamePad = {} end
      if from.GamePad then
         for key, value in pairs(from.GamePad) do
            to.GamePad[key] = value 
         end
      end

      if to.Interface == nil then to.Interface = {} end
      if from.Interface then
         for key, value in pairs(from.Interface) do
            to.Interface[key] = value 
         end
      end
      
      if to.PadActions == nil then to.PadActions = {} end
      if from.PadActions then
         for button, attributes in pairs(from.PadActions) do
            for key, value in pairs(attributes) do
               if to.PadActions[button] == nil then
                  to.PadActions[button] = {}
               end
               to.PadActions[button][key] = value 
            end
         end
      end
   end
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

function addon:ApplyConfig(updated)
   if updated then
      addon.ConfigUpdated = true
   end
   for key,button in pairs(addon.GamePadButtonHotKeys) do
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
   if addon.ConfigUpdated then
      if not InCombatLockdown() then 
         for i,callback in ipairs(addon.ApplyCallbacks) do
            callback()
         end
         addon.ConfigUpdated = false
      end
   end
end

function addon:LoadConfig(isInitialLogin, isReloadingUi)
   addon:ApplyConfig(isInitialLogin or isReloadingUi)
end

local function BackfillPresetDefaults(target, defaults)
   if not target or not defaults then return end
   local sections = { "Hotbar", "GamePad", "Interface" }
   for _, sec in ipairs(sections) do
      if defaults[sec] then
         if target[sec] == nil then
            target[sec] = {}
         end
         for key, value in pairs(defaults[sec]) do
            if target[sec][key] == nil then
               if type(value) == "table" then
                  target[sec][key] = CopyTable(value)
               else
                  target[sec][key] = value
               end
            end
         end
      end
   end
   if defaults.PadActions then
      if target.PadActions == nil then
         target.PadActions = {}
      end
      for button, attrs in pairs(defaults.PadActions) do
         if target.PadActions[button] == nil then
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

function addon:InitConfig(addonName)
   if addonName == ADDON then      
      EventRegistry:UnregisterFrameEventAndCallback("ADDON_LOADED", ADDON)
      
      if CrossHotbar_DB == nil then
         CrossHotbar_DB = {
            Version = "v1.0.0",
            ActivePreset = 1,
            ActiveSet = 1,
            Presets = {}
         }
      end
      
      local preset = CrossHotbar_DB.ActivePreset
      
      local hassaves = false
      for k,p in pairs(CrossHotbar_DB.Presets) do
         if p.Mutable then
            hassaves = true
         end
      end
      
      for k,default in pairs(addon.Defaults_DB) do
         if CrossHotbar_DB[k] == nil then
            if type(default) == "table" then
               CrossHotbar_DB[k] = CopyTable(default)
            else
               CrossHotbar_DB[k] = default
            end
         end
      end
      
      for k,default in pairs(addon.Defaults_DB.Presets) do
         if not default.Mutable or not hassaves then
            CrossHotbar_DB.Presets[k] = CopyTable(default)
         end
      end

      local defaultTemplate = addon.Defaults_DB.Presets[1]
      for _, p in pairs(CrossHotbar_DB.Presets) do
         BackfillPresetDefaults(p, defaultTemplate)
      end
      if CrossHotbar_DB.LastConfig then
         BackfillPresetDefaults(CrossHotbar_DB.LastConfig, defaultTemplate)
      end

      if CrossHotbar_DB.LastConfig then
         addon:StorePreset(addon.Config, CrossHotbar_DB.LastConfig)
      else
         addon:StorePreset(addon.Config, CrossHotbar_DB.Presets[preset])
      end

      addon.parentFrame = _G["Crosshotbar"]
      for i,callback in ipairs(addon.InitializeCallbacks) do
         callback()
      end
   end
end

function addon:StoreConfig()
   CrossHotbar_DB.LastConfig = CopyTable(addon.Defaults_DB.Presets[1])
   CrossHotbar_DB.LastConfig.Mutable = true
   CrossHotbar_DB.LastConfig.Name = ""
   addon:StorePreset(CrossHotbar_DB.LastConfig, addon.Config)
end

EventRegistry:RegisterFrameEventAndCallback("PLAYER_ENTERING_WORLD", addon.LoadConfig, ADDON)
EventRegistry:RegisterFrameEventAndCallback("PLAYER_REGEN_ENABLED", addon.LoadConfig, ADDON)
EventRegistry:RegisterFrameEventAndCallback("PLAYER_LOGOUT", addon.StoreConfig, ADDON)
EventRegistry:RegisterFrameEventAndCallback("ADDON_LOADED", addon.InitConfig, ADDON)

addon.UIHider = CreateFrame("Frame", nil, UIParent)
addon.UIHider:SetAllPoints(UIParent)
addon.UIHider:Hide()
