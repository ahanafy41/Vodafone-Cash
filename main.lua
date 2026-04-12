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
import "android.app.KeyguardManager"
import "android.app.Activity"

-- تحميل باقي الملفات (المقسّمة)
require "settings"
require "utils"
require "automation"
require "ui"
require "services"
require "menu"

-- دالة لبدء تشغيل الإضافة (القائمة والأزرار العائمة)
local function startPlugin()
    showPinFloatingButton()
    showScreenshotFloatingButton()
    showMainMenu()
end

-- التحقق من إعداد المصادقة عند الفتح
if loadRequireAuth() then
    local keyguardManager = service.getSystemService(Context.KEYGUARD_SERVICE)
    if keyguardManager and keyguardManager.isKeyguardSecure() then
        -- إنشاء الـ Intent لطلب قفل الشاشة
        local intent = keyguardManager.createConfirmDeviceCredentialIntent("فتح إضافة فودافون كاش", "يرجى إثبات هويتك للمتابعة")
        if intent then
            -- تسجيل callback لاستقبال النتيجة من this.startActivityForResult
            -- رمز الطلب (Request Code) يمكن أن يكون أي رقم، مثلاً 1001
            local REQUEST_CODE_AUTH = 1001

            -- حفظ onActivityResult الأصلي إن وجد
            local old_onActivityResult = this.onActivityResult

            this.onActivityResult = function(requestCode, resultCode, data)
                if requestCode == REQUEST_CODE_AUTH then
                    if resultCode == Activity.RESULT_OK then
                        -- نجاح المصادقة
                        startPlugin()
                    else
                        -- فشل المصادقة أو إلغاؤها من المستخدم
                        service.showToast("تم إلغاء فتح الإضافة أو فشلت المصادقة.")
                    end
                    -- إرجاع onActivityResult إلى حالته الأصلية
                    this.onActivityResult = old_onActivityResult
                elseif old_onActivityResult then
                    old_onActivityResult(requestCode, resultCode, data)
                end
            end

            this.startActivityForResult(intent, REQUEST_CODE_AUTH)
        else
            -- في حال فشل إنشاء Intent
            startPlugin()
        end
    else
        -- إذا كان قفل الشاشة غير آمن حالياً (مثلاً المستخدم ألغى القفل من الإعدادات)
        startPlugin()
    end
else
    -- إذا كان الإعداد غير مفعل، يتم التشغيل مباشرة
    startPlugin()
end
