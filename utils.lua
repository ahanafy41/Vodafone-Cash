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

-- دالة للحصول على ارتفاع الشريط العلوي (Status Bar)
local function getStatusBarHeight(screenHeight)
    local height = 0
    pcall(function()
        local resourceId = service.getResources().getIdentifier("status_bar_height", "dimen", "android")
        if resourceId > 0 then
            height = service.getResources().getDimensionPixelSize(resourceId)
        end
    end)

    -- لو مقدرش يجيب الارتفاع أو جاب قيمة صغيرة جدا، نستخدم نسبة مئوية (حوالي 6% من الشاشة)
    if height == 0 or height < 30 then
        height = math.floor(screenHeight * 0.06)
    end

    -- لضمان قص جزء كافي من الشاشة يشمل الإشعارات والبطارية
    if height < 80 then
        height = 90
    end

    return height
end

-- دالة لالتقاط الشاشة وقص الشريط العلوي ومشاركتها
_G.takeAndShareScreenshot = function()
    local processBitmap = function(bmp)
        if bmp then
            local success, errorMsg = pcall(function()
                local width = bmp.getWidth()
                local height = bmp.getHeight()
                local statusBarHeight = getStatusBarHeight(height)

                -- التأكد من أن الارتفاع أكبر من الشريط العلوي
                if height <= statusBarHeight then
                    service.showToast("خطأ: حجم الصورة صغير جداً لقص الشريط العلوي.")
                    return
                end

                -- قص الشريط العلوي
                local croppedBmp = Bitmap.createBitmap(bmp, 0, statusBarHeight, width, height - statusBarHeight)

                -- حفظ الصورة في مسار محدد في الذاكرة الخارجية
                local file = File("/sdcard/", "screenshot_shared_vc.jpg")
                local fos = FileOutputStream(file)
                croppedBmp.compress(Bitmap.CompressFormat.PNG, 90, fos)
                fos.flush()
                fos.close()

                -- استخدام دالة getUriForFile المدمجة في البيئة للحصول على مسار آمن
                local safeUri = service.getUriForFile(file)
                if not safeUri then
                    -- بديل في حال استدعاء الدالة من بيئة this
                    safeUri = _G.this.getUriForFile(file)
                end

                -- إنشاء نافذة المشاركة (Share Intent)
                local shareIntent = Intent(Intent.ACTION_SEND)
                shareIntent.setType("image/*")
                shareIntent.putExtra(Intent.EXTRA_STREAM, safeUri)
                shareIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)

                local chooserIntent = Intent.createChooser(shareIntent, "مشاركة لقطة الشاشة عبر:")
                chooserIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                service.startActivity(chooserIntent)

                -- تحرير الذاكرة
                pcall(croppedBmp.recycle, croppedBmp)
            end)

            if not success then
                service.showToast("حدث خطأ أثناء مشاركة الصورة: " .. tostring(errorMsg))
            end
            pcall(bmp.recycle, bmp)
        else
            service.showToast("فشل التقاط الشاشة.")
        end
    end

    local options = { onScreenCaptureDone = processBitmap }

    pcall(function()
        service.getScreenShot(options)
    end)
end
-- End of file
