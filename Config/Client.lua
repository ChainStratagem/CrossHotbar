local _, addon = ...

-------------------------------------------------------------------------------
-- Client Flavor Detection
-------------------------------------------------------------------------------

function addon:IsForever()
   return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end
