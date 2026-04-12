-- ===================================================================
-- ملف الأدوات المساعدة: utils.lua
-- يحتوي على دوال التحقق من الصلاحيات، تنسيق الأرقام، والتعامل مع الحافظة
-- ===================================================================

theme = {
    bgColor = Color.BLACK,
    textColor = Color.WHITE,
    hintColor = Color.GRAY,
    dividerColor = Color.DKGRAY
}

-- دالة للتحقق من صلاحيات التطبيق
function checkPermissions(permissionsList)
    for _, permission in ipairs(permissionsList) do
        if service.checkSelfPermission(permission) ~= PackageManager.PERMISSION_GRANTED then
            service.showToast("الإذن غير موجود: " .. permission:match("[^.]+$"))
            return false
        end
    end
    return true
end

-- دالة لتنظيف وتنسيق رقم الهاتف (إزالة المسافات وتعديل كود الدولة)
function cleanPhoneNumber(numberStr)
    if not numberStr then
        return ""
    end

    local cleanStr = tostring(numberStr):gsub("[^%d]", "")

    if cleanStr:sub(1, 2) == "20" then
        return "0" .. cleanStr:sub(3)
    end

    return cleanStr
end

-- دالة للصق النص من الحافظة (Clipboard) إلى حقل النص
function pasteFromClipboard(targetEditText)
    local clipboardManager = service.getSystemService(Context.CLIPBOARD_SERVICE)

    if clipboardManager and clipboardManager.hasPrimaryClip() then
        local clipboardText = clipboardManager.getPrimaryClip().getItemAt(0).getText()
        if clipboardText then
            targetEditText.setText(cleanPhoneNumber(clipboardText))
        else
            service.showToast("الحافظة فارغة")
        end
    end
end
