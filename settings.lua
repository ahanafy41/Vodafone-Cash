-- ===================================================================
-- ملف الإعدادات: settings.lua
-- مخصص للتعامل مع حفظ وقراءة الرقم السري وإعدادات النقر التلقائي
-- ===================================================================

local PREFS_NAME = "VodaCashUltimatePrefs"
local PIN_KEY = "user_pin"
local AUTO_CLICK_KEY = "auto_click_send"

-- دالة لحفظ الرقم السري
function savePin(pin)
    service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .edit()
        .putString(PIN_KEY, pin)
        .commit()
end

-- دالة لقراءة الرقم السري
function loadPin()
    return service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .getString(PIN_KEY, "")
end

-- دالة لحفظ إعداد النقر التلقائي
function saveAutoClick(autoClick)
    service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .edit()
        .putBoolean(AUTO_CLICK_KEY, autoClick)
        .commit()
end

-- دالة لقراءة إعداد النقر التلقائي
function loadAutoClick()
    return service.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .getBoolean(AUTO_CLICK_KEY, true)
end
