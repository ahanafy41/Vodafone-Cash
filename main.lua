-- ===================================================================
-- Jieshuo Lua Script: Vodafone Cash - Organized
-- الملف الرئيسي (الزعيم) الذي يجمع باقي الملفات ويقوم بتشغيل الإضافة
-- ===================================================================

-- استدعاء المكتبات الضرورية (Imports)
require "import"
import "android.widget.*"
import "android.text.InputFilter"
import "com.androlua.*"
import "android.content.Intent"
import "android.net.Uri"
import "android.content.pm.PackageManager"
import "android.content.Context"
import "android.graphics.Color"
import "android.graphics.drawable.ColorDrawable"
import "android.text.TextWatcher"
import "android.text.InputType"
import "android.os.Bundle"
import "android.os.Handler"
import "android.R"
import "android.view.View"
import "android.widget.CompoundButton"
import "android.provider.ContactsContract"
import "android.provider.CallLog"
import "android.content.ClipboardManager"
import "android.view.accessibility.AccessibilityNodeInfo"
import "android.view.WindowManager"
import "android.util.DisplayMetrics"
import "android.graphics.Bitmap"
import "java.io.File"
import "java.io.FileOutputStream"
import "android.provider.MediaStore"
import "android.content.ContentValues"

-- تحميل باقي الملفات (المقسّمة)
require "settings"
require "utils"
require "automation"
require "ui"
require "services"
require "menu"

-- إظهار زر الرقم السري العائم
showPinFloatingButton()

-- إظهار زر التقاط الشاشة العائم
showScreenshotFloatingButton()

-- بدء تشغيل الإضافة بعرض القائمة الرئيسية
showMainMenu()
