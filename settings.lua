-- ===================================================================
-- ملف الإعدادات: settings.lua
-- مخصص للتعامل مع حفظ وقراءة الرقم السري وإعدادات النقر التلقائي
-- ===================================================================

local PREFS_NAME = "VodaCashUltimatePrefs"
local PIN_KEY = "user_pin"
local AUTO_CLICK_KEY = "auto_click_send"
local REQUIRE_AUTH_KEY = "require_auth_on_open"

-- دالة لحفظ الرقم السري
_G.savePin = function(pin)
    service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .edit()
        .putString(PIN_KEY, pin)
        .commit()
end

-- دالة لقراءة الرقم السري
_G.loadPin = function()
    return service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .getString(PIN_KEY, "")
end

-- دالة لحفظ إعداد النقر التلقائي
_G.saveAutoClick = function(autoClick)
    service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .edit()
        .putBoolean(AUTO_CLICK_KEY, autoClick)
        .commit()
end

-- دالة لقراءة إعداد النقر التلقائي
_G.loadAutoClick = function()
    return service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .getBoolean(AUTO_CLICK_KEY, true)
end

-- دالة لحفظ إعداد المصادقة عند الفتح
_G.saveRequireAuth = function(requireAuth)
    service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .edit()
        .putBoolean(REQUIRE_AUTH_KEY, requireAuth)
        .commit()
end

-- دالة لقراءة إعداد المصادقة عند الفتح
_G.loadRequireAuth = function()
    return service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .getBoolean(REQUIRE_AUTH_KEY, false)
end
-- End of file
