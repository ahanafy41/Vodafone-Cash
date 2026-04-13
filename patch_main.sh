#!/bin/bash
cat << 'LUA' > main.lua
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
import "android.hardware.fingerprint.FingerprintManager"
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

-- دالة لإظهار شاشة المصادقة المخصصة للإضافة (بصمة + رقم سري)
local function showCustomAuthDialog()
    local dialog = LuaDialog(service)
    dialog.setTitle("إثبات الهوية")

    local layout = {
        LinearLayout,
        orientation="vertical",
        backgroundColor=theme.bgColor,
        padding="16dp",
        gravity="center_horizontal",
        {
            TextView,
            text="يرجى استخدام البصمة أو إدخال الرقم السري الخاص بالمحفظة لفتح الإضافة:",
            textColor=theme.textColor,
            textSize="16sp",
            gravity="right",
            layout_marginBottom="16dp"
        },
        {
            EditText,
            id="auth_pin_field",
            hint="الرقم السري",
            textColor=theme.textColor,
            hintTextColor=theme.hintColor,
            inputType=InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD,
            layout_width="match_parent",
            gravity="center",
            layout_marginBottom="16dp"
        },
        {
            TextView,
            id="auth_status_text",
            text="في انتظار البصمة...",
            textColor="#009688", -- Teal color for normal status
            textSize="14sp",
            gravity="center"
        }
    }

    dialog.setView(loadlayout(layout))

    local cancellationSignal = CancellationSignal()

    dialog.setButton("تأكيد", function()
        local enteredPin = auth_pin_field.getText().toString()
        local savedPin = loadPin()
        if savedPin == "" then
            service.showToast("لم يتم تعيين رقم سري في الإعدادات بعد، تم الفتح.")
            cancellationSignal.cancel()
            startPlugin()
        elseif enteredPin == savedPin then
            cancellationSignal.cancel()
            startPlugin()
        else
            service.showToast("الرقم السري غير صحيح!")
            cancellationSignal.cancel() -- Cancel previous fingerprint listener before opening a new dialog
            -- Re-open dialog to allow another try since setButton auto-dismisses
            showCustomAuthDialog()
        end
    end)

    dialog.setButton2("إلغاء", function()
        cancellationSignal.cancel()
        dialog.dismiss()
    end)

    -- Prevent dialog from closing when touching outside to force authentication
    dialog.setCancelable(false)
    dialog.show()

    -- إعداد البصمة
    local fingerprintManager = service.getSystemService(Context.FINGERPRINT_SERVICE)

    if fingerprintManager and fingerprintManager.isHardwareDetected() and fingerprintManager.hasEnrolledFingerprints() then
        local success, err = pcall(function()
            local callback = FingerprintManager.AuthenticationCallback{
                onAuthenticationError = function(errorCode, errString)
                    -- Ignore cancellation error
                    if errorCode ~= 5 then
                        auth_status_text.setText("خطأ: " .. tostring(errString))
                        auth_status_text.setTextColor(Color.RED)
                    end
                end,
                onAuthenticationHelp = function(helpCode, helpString)
                    auth_status_text.setText(tostring(helpString))
                    auth_status_text.setTextColor(Color.parseColor("#FF9800")) -- Orange
                end,
                onAuthenticationSucceeded = function(result)
                    auth_status_text.setText("تمت المصادقة بنجاح!")
                    auth_status_text.setTextColor(Color.parseColor("#4CAF50")) -- Green
                    dialog.dismiss()
                    startPlugin()
                end,
                onAuthenticationFailed = function()
                    auth_status_text.setText("البصمة غير متطابقة، حاول مرة أخرى.")
                    auth_status_text.setTextColor(Color.RED)
                end
            }
            fingerprintManager.authenticate(nil, cancellationSignal, 0, callback, nil)
        end)

        if not success then
            auth_status_text.setText("مستشعر البصمة غير متاح حالياً.")
            auth_status_text.setTextColor(Color.RED)
        end
    else
        auth_status_text.setText("لا يوجد بصمة مسجلة في الهاتف.")
        auth_status_text.setTextColor(Color.RED)
    end
end

-- التحقق من إعداد المصادقة عند الفتح
if loadRequireAuth() then
    showCustomAuthDialog()
else
    -- إذا كان الإعداد غير مفعل
    startPlugin()
end
-- End of file
LUA
