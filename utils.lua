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
local function getStatusBarHeight()
    local resourceId = service.getResources().getIdentifier("status_bar_height", "dimen", "android")
    if resourceId > 0 then
        return service.getResources().getDimensionPixelSize(resourceId)
    end
    return 0 -- افتراضي إذا لم يتم العثور عليه
end

-- دالة لالتقاط الشاشة وقص الشريط العلوي ومشاركتها
_G.takeAndShareScreenshot = function()
    local processBitmap = function(bmp)
        if bmp then
            local success, errorMsg = pcall(function()
                local statusBarHeight = getStatusBarHeight()
                local width = bmp.getWidth()
                local height = bmp.getHeight()

                -- التأكد من أن الارتفاع أكبر من الشريط العلوي
                if height <= statusBarHeight then
                    service.showToast("خطأ: حجم الصورة صغير جداً لقص الشريط العلوي.")
                    return
                end

                -- قص الشريط العلوي
                local croppedBmp = Bitmap.createBitmap(bmp, 0, statusBarHeight, width, height - statusBarHeight)

                -- حفظ الصورة في ملف مؤقت
                local cacheDir = service.getExternalCacheDir()
                if not cacheDir then
                    cacheDir = service.getCacheDir()
                end

                local file = File(cacheDir, "screenshot_shared.png")
                local fos = java.io.FileOutputStream(file)
                croppedBmp.compress(Bitmap.CompressFormat.PNG, 100, fos)
                fos.flush()
                fos.close()

                -- الحصول على مسار URI للملف
                -- نستخدم FileProvider إذا كنا نستهدف API 24+، ولكن في بيئة AndroLua غالباً URI من الملف يكفي إذا كان بالـ Cache
                local uri
                local Build = import "android.os.Build"
                if Build.VERSION.SDK_INT >= 24 then
                    local FileProvider = import "android.support.v4.content.FileProvider"
                    if not pcall(function()
                        uri = FileProvider.getUriForFile(service, service.getPackageName() .. ".fileprovider", file)
                    end) then
                        local androidxFileProvider = import "androidx.core.content.FileProvider"
                        pcall(function()
                            uri = androidxFileProvider.getUriForFile(service, service.getPackageName() .. ".fileprovider", file)
                        end)
                    end
                end

                -- كحل بديل عام إذا فشل الـ FileProvider
                if not uri then
                    uri = Uri.fromFile(file)
                end

                -- إنشاء نافذة المشاركة (Share Intent)
                local shareIntent = Intent(Intent.ACTION_SEND)
                shareIntent.setType("image/png")
                shareIntent.putExtra(Intent.EXTRA_STREAM, uri)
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
