-- ===================================================================
-- ملف التشغيل الآلي: automation.lua
-- مخصص للبحث عن الحقول وإدخال البيانات تلقائياً (مثل الرقم السري)
-- ===================================================================

local handler = Handler()
local checkRunnable = nil
local checkCount = 0

-- دالة لإيقاف حلقة البحث عن حقل الإدخال
function stopCheckLoop()
    if checkRunnable then
        handler.removeCallbacks(checkRunnable)
        checkRunnable = nil
        checkCount = 0
    end
end

-- دالة للبحث اليدوي عن العناصر في الشاشة باستخدام ViewId
function findNodeByViewId_Manual(rootNode, viewId)
    if not rootNode then
        return nil
    end

    if tostring(rootNode.getViewIdResourceName()) == viewId then
        return rootNode
    end

    for i = 0, rootNode.getChildCount() - 1 do
        local childNode = rootNode.getChild(i)
        if childNode ~= nil then
            local foundNode = findNodeByViewId_Manual(childNode, viewId)
            if foundNode then
                return foundNode
            end
        end
    end

    return nil
end

-- دالة لإدخال الرقم السري وإرسال الأمر
function injectAndSendCommand(pin, autoClick)
    local success = false
    local rootNode = service.getRootInActiveWindow()

    if not rootNode then
        return false
    end

    local isPinScreen = false
    local messageNode = findNodeByViewId_Manual(rootNode, "com.android.phone:id/message")

    -- التحقق من النصوص المسموحة باستخدام الأنماط (Regular Expressions)
    if messageNode and messageNode.getText() then
        local msgText = tostring(messageNode.getText())

        -- الأنماط المسموح بها بناءً على المهام
        local validPatterns = {
            "لمعرفة فلوسك على المحفظة برجاء ادخال الرقم السري باللغة الانجليزية", -- 1. رصيد
            "ادخل الرقم السرى للتاكيد", -- 2. سحب من الصراف الآلي
            "ادخل الرقم السري باللغة الانجليزية لتأكيد خصم.*ج.*و شحن.*ج.*لرقم", -- 3. و 5. شحن لنفسي أو لرقم آخر
            "لتحويل.*ج بالإضافة ل.*ج رسوم لرقم.*بإسم", -- 4. تحويل أموال
            "لتأكيد دفع مبلغ.*جنيه ل.*ادخل الرقم السرى" -- 7. تأكيد الدفع
        }

        for _, pattern in ipairs(validPatterns) do
            if string.match(msgText, pattern) then
                isPinScreen = true
                break
            end
        end
    end

    if isPinScreen then
        local inputFieldNode = findNodeByViewId_Manual(rootNode, "com.android.phone:id/input_field")
        if inputFieldNode then
            -- إدخال الرقم السري
            local arguments = Bundle()
            arguments.putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, pin)
            inputFieldNode.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, arguments)

            -- النقر على زر الإرسال تلقائياً إذا كان الإعداد مفعلاً
            if autoClick then
                local buttonNode = findNodeByViewId_Manual(rootNode, "android:id/button1")
                if buttonNode then
                    buttonNode.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                end
            end
            success = true
        end
    end

    if rootNode then
        rootNode.recycle()
    end

    return success
end

-- دالة لتنفيذ أكواد USSD (مثل نجمة شباك)
function executeUSSD(ussdCode)
    if not checkPermissions({"android.permission.CALL_PHONE"}) then
        return
    end

    local encodedUssd = ussdCode:gsub("#", "%%23")
    local uri = Uri.parse("tel:" .. encodedUssd)
    local intent = Intent(Intent.ACTION_CALL, uri)
    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

    pcall(function()
        service.startActivity(intent)
    end)
end

-- دالة لتنفيذ USSD مع كتابة الرقم السري تلقائياً
function executeUssdWithPinAutoFill(ussdCode)
    local pin = loadPin()
    if #pin == 0 then
        service.showToast("خطأ: يرجى الذهاب إلى الإعدادات وحفظ الرقم السري أولاً.")
        return
    end

    local autoClick = loadAutoClick()
    executeUSSD(ussdCode)

    checkRunnable = Runnable{
        run = function()
            checkCount = checkCount + 1
            if injectAndSendCommand(pin, autoClick) then
                stopCheckLoop()
            elseif checkCount >= 45 then
                stopCheckLoop()
            else
                handler.postDelayed(checkRunnable, 1000)
            end
        end
    }

    handler.postDelayed(checkRunnable, 1500)
end
-- End of file
