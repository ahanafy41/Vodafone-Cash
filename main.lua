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
import "android.hardware.biometrics.BiometricPrompt"
import "android.os.CancellationSignal"
import "android.content.DialogInterface"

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
        -- محاولة استخدام BiometricPrompt (مدعوم في أندرويد 9 والأحدث)
        local success, err = pcall(function()
            local builder = BiometricPrompt.Builder(service)
            builder.setTitle("إثبات الهوية")
            builder.setDescription("يرجى إثبات هويتك لفتح إضافة فودافون كاش")
            builder.setDeviceCredentialAllowed(true) -- السماح باستخدام النمط/الرقم السري كبديل للبصمة

            local biometricPrompt = builder.build()
            local cancellationSignal = CancellationSignal()

            -- إعداد الـ Callbacks للتعامل مع النتيجة
            local authenticationCallback = BiometricPrompt.AuthenticationCallback{
                onAuthenticationSucceeded = function(result)
                    startPlugin()
                end,
                onAuthenticationError = function(errorCode, errString)
                    -- رمز الخطأ 10 و 13 تعني أن المستخدم ألغى العملية
                    if errorCode ~= 10 and errorCode ~= 13 then
                        service.showToast("فشلت المصادقة: " .. tostring(errString))
                    end
                end,
                onAuthenticationFailed = function()
                    service.showToast("البصمة غير متطابقة.")
                end
            }

            biometricPrompt.authenticate(cancellationSignal, service.getMainExecutor(), authenticationCallback)
        end)

        -- إذا فشل BiometricPrompt (مثلا نظام قديم)، نفتح الإضافة مباشرة
        if not success then
            service.showToast("عفواً، نظام هاتفك لا يدعم المصادقة المباشرة من الإضافة.")
            startPlugin()
        end
    else
        -- إذا كان قفل الشاشة غير آمن حالياً
        startPlugin()
    end
else
    -- إذا كان الإعداد غير مفعل
    startPlugin()
end
-- End of file
