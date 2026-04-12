-- ===================================================================
-- ملف واجهة المستخدم: ui.lua
-- مخصص للواجهات وقوائم اختيار جهات الاتصال وسجل المكالمات
-- ===================================================================

-- دالة لإنشاء نافذة اختيار من القائمة (جهات الاتصال أو السجل)
function createPicker(title, data, targetEditText)
    local dialog = LuaDialog(this)
    dialog.setTitle(title)

    local pickerLayout = {
      LinearLayout,
      orientation="vertical",
      backgroundColor=theme.bgColor,
      {
          EditText,
          id="search_box",
          hint="ابحث هنا...",
          gravity="right",
          textColor=theme.textColor,
          hintTextColor=theme.hintColor,
          layout_width="fill_parent"
      },
      {
          ScrollView,
          layout_width="match_parent",
          layout_height="match_parent",
          {
              LinearLayout,
              id="contactListLayout",
              orientation="vertical",
              layout_width="match_parent",
          }
      }
    }

    dialog.setView(loadlayout(pickerLayout))

    local function populateList(currentData)
        contactListLayout.removeAllViews()
        for _, itemData in ipairs(currentData) do
            local itemLayout = {
                LinearLayout,
                orientation="vertical",
                padding="8dp",
                gravity="right",
                layout_width="match_parent",
                {
                    TextView,
                    text = itemData.name,
                    textSize="18sp",
                    textColor=theme.textColor,
                    gravity="right"
                },
                {
                    TextView,
                    text = itemData.number,
                    textSize="14sp",
                    textColor=theme.textColor,
                    gravity="right"
                },
                {
                    View,
                    layout_width="match_parent",
                    layout_height="1dp",
                    backgroundColor=theme.dividerColor,
                    layout_marginTop="4dp"
                }
            }

            local itemView = loadlayout(itemLayout)
            itemView.onClick = function()
                dialog.dismiss()
                targetEditText.setText(itemData.cleanNumber)
            end
            contactListLayout.addView(itemView)
        end
    end

    search_box.addTextChangedListener(TextWatcher{
        onTextChanged = function(s)
            local filteredData = {}
            local query = tostring(s):lower()

            for _, item in ipairs(data) do
                if tostring(item.name):lower():find(query) or tostring(item.number):find(query) then
                    table.insert(filteredData, item)
                end
            end

            populateList(filteredData)
        end
    })

    dialog.setButton("إلغاء", nil)

    local window = dialog.getWindow()
    local metrics = DisplayMetrics()
    local wm = service.getSystemService(Context.WINDOW_SERVICE)
    wm.getDefaultDisplay().getMetrics(metrics)

    local params = window.getAttributes()
    params.width = WindowManager.LayoutParams.MATCH_PARENT
    params.height = math.floor(metrics.heightPixels * 0.85)
    window.setAttributes(params)

    dialog.show()
    populateList(data)
end

-- دالة لاختيار رقم من جهات الاتصال
function pickContact(targetEditText)
    if not checkPermissions({"android.permission.READ_CONTACTS"}) then
        return
    end

    local contactsList = {}
    local resolver = service.getContentResolver()
    local cursor = resolver.query(
        ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
        {ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME, ContactsContract.CommonDataKinds.Phone.NUMBER},
        nil, nil, nil
    )

    if cursor and cursor.getCount() > 0 then
        while cursor.moveToNext() do
            local name = cursor.getString(0) or "اسم غير معروف"
            local num = cursor.getString(1) or ""
            contactsList[#contactsList + 1] = {
                name = name,
                number = num,
                cleanNumber = cleanPhoneNumber(num)
            }
        end
        cursor.close()
    end

    if #contactsList > 0 then
        createPicker("اختر جهة اتصال", contactsList, targetEditText)
    else
        service.showToast("لم يتم العثور على جهات اتصال.")
    end
end

-- دالة لاختيار رقم من سجل المكالمات
function pickFromCallLog(targetEditText)
    if not checkPermissions({"android.permission.READ_CALL_LOG"}) then
        return
    end

    local callLogList = {}
    local uniqueNumbers = {}
    local resolver = service.getContentResolver()
    local cursor = resolver.query(
        CallLog.Calls.CONTENT_URI,
        {CallLog.Calls.CACHED_NAME, CallLog.Calls.NUMBER},
        nil, nil, CallLog.Calls.DATE .. " DESC"
    )

    if cursor and cursor.getCount() > 0 then
        while cursor.moveToNext() and #callLogList < 200 do
            local num = cursor.getString(1)
            if num and not uniqueNumbers[num] then
                uniqueNumbers[num] = true
                local name = cursor.getString(0) or "رقم غير محفوظ"
                callLogList[#callLogList + 1] = {
                    name = name,
                    number = num,
                    cleanNumber = cleanPhoneNumber(num)
                }
            end
        end
        cursor.close()
    end

    if #callLogList > 0 then
        createPicker("اختر من سجل المكالمات", callLogList, targetEditText)
    else
        service.showToast("سجل المكالمات فارغ.")
    end
end

-- دالة لإظهار نافذة إدخال بيانات متقدمة
function promptForInputs(config, onSubmit)
    local layout = {
        LinearLayout,
        orientation="vertical",
        padding="16dp",
        backgroundColor=theme.bgColor,
        gravity="right"
    }

    for _, inputConfig in ipairs(config.inputs) do
        layout[#layout + 1] = {
            TextView,
            text=inputConfig.label,
            textSize="16sp",
            layout_marginTop="8dp",
            textColor=theme.textColor,
            gravity="right"
        }

        layout[#layout + 1] = {
            EditText,
            id=inputConfig.id,
            hint=inputConfig.hint,
            inputType=inputConfig.inputType or "text",
            textColor=theme.textColor,
            hintTextColor=theme.hintColor,
            layout_width="match_parent",
            gravity="right"
        }

        if inputConfig.inputType == "phone" then
            layout[#layout + 1] = {
                LinearLayout,
                orientation="horizontal",
                layout_width="match_parent",
                gravity="center",
                {Button, id="pasteBtn_" .. inputConfig.id, text="لصق"},
                {Button, id="contactBtn_" .. inputConfig.id, text="جهات الاتصال"},
                {Button, id="callLogBtn_" .. inputConfig.id, text="السجل"}
            }
        end
    end

    local dialog = LuaDialog(this)
    dialog.setTitle(config.title)
    dialog.setView(loadlayout(layout))

    for _, inputConfig in ipairs(config.inputs) do
        local editField = _G[inputConfig.id]

        if inputConfig.maxLength and editField then
            editField.setFilters({InputFilter.LengthFilter(inputConfig.maxLength)})
        end

        if inputConfig.inputType == "phone" then
            _G["pasteBtn_" .. inputConfig.id].onClick = function()
                pasteFromClipboard(editField)
            end

            _G["contactBtn_" .. inputConfig.id].onClick = function()
                pickContact(editField)
            end

            _G["callLogBtn_" .. inputConfig.id].onClick = function()
                pickFromCallLog(editField)
            end
        end
    end

    dialog.setButton("التالي", function()
        local results = {}
        for _, inputConfig in ipairs(config.inputs) do
            local val = _G[inputConfig.id].Text
            if #val == 0 then
                service.showToast("خطأ: يرجى ملء حقل " .. inputConfig.label)
                return
            end
            results[inputConfig.id] = val
        end
        dialog.dismiss()
        onSubmit(results)
    end)

    dialog.setButton2("إلغاء", nil)
    dialog.show()
end

-- دالة لإنشاء الزر العائم لإدخال الرقم السري
pinFloatingWindow = nil
pinFloatingView = nil

_G.showPinFloatingButton = function()
    if pinFloatingWindow then
        return -- الزر موجود بالفعل
    end

    local wm = service.getSystemService(Context.WINDOW_SERVICE)

    local layout = {
        Button,
        text="🔑 السري",
        textSize="14sp",
        textColor=theme.textColor,
        backgroundColor=theme.buttonColor,
        padding="8dp",
        layout_width="wrap_content",
        layout_height="wrap_content",
        onClick=function(v)
            local pin = loadPin()
            if #pin == 0 then
                service.showToast("لم يتم حفظ الرقم السري في الإعدادات.")
                return
            end

            local rootNode = service.getRootInActiveWindow()
            if rootNode then
                -- البحث عن أي حقل نصي نشط (EditText)
                local inputFields = rootNode.findAccessibilityNodeInfosByViewId("com.android.phone:id/input_field")

                -- إذا لم يجده عبر الـ id (ربما التطبيق مختلف)، نجرب طريقة أخرى بالبحث عن حقول الإدخال عموما
                local targetNode = nil
                if inputFields and inputFields.size() > 0 then
                    targetNode = inputFields.get(0)
                else
                    -- البحث عن أي حقل نصي قابل للتعديل
                    local function findEditText(node)
                        if not node then return nil end
                        if string.find(tostring(node.getClassName()), "EditText") then
                            return node
                        end
                        for i = 0, node.getChildCount() - 1 do
                            local child = node.getChild(i)
                            local found = findEditText(child)
                            if found then return found end
                        end
                        return nil
                    end
                    targetNode = findEditText(rootNode)
                end

                if targetNode then
                    local arguments = Bundle()
                    arguments.putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, pin)
                    targetNode.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, arguments)
                    service.showToast("تم إدخال الرقم السري.")
                else
                    service.showToast("لم يتم العثور على حقل نصي لإدخال الرقم السري.")
                end
                rootNode.recycle()
            end
        end
    }

    pinFloatingView = loadlayout(layout)

    -- تعريف الضغطة المطولة بعد التحميل
    pinFloatingView.setOnLongClickListener(View.OnLongClickListener{
        onLongClick = function(v)
            hidePinFloatingButton()
            service.showToast("تم إخفاء زر الرقم السري.")
            return true
        end
    })

    local params = WindowManager.LayoutParams()
    params.type = WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY
    params.format = 1 -- PixelFormat.RGBA_8888
    params.flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL
    params.width = WindowManager.LayoutParams.WRAP_CONTENT
    params.height = WindowManager.LayoutParams.WRAP_CONTENT
    -- وضع الزر في أعلى يمين الشاشة
    params.gravity = 51 -- Gravity.TOP | Gravity.LEFT (In Arabic layout, left is right, but usually 51 is Top-Left, 53 is Top-Right)
    params.gravity = 53 -- 53 is Gravity.TOP | Gravity.RIGHT
    params.x = 0
    params.y = 100 -- إزاحة بسيطة من الأعلى

    pcall(function()
        wm.addView(pinFloatingView, params)
        pinFloatingWindow = true
    end)
end

_G.hidePinFloatingButton = function()
    if pinFloatingWindow and pinFloatingView then
        local wm = service.getSystemService(Context.WINDOW_SERVICE)
        pcall(function()
            wm.removeView(pinFloatingView)
        end)
        pinFloatingWindow = nil
        pinFloatingView = nil
    end
end

-- دالة لإنشاء الزر العائم لالتقاط ومشاركة الشاشة
screenshotFloatingWindow = nil
screenshotFloatingView = nil

_G.showScreenshotFloatingButton = function()
    if screenshotFloatingWindow then
        return -- الزر موجود بالفعل
    end

    local wm = service.getSystemService(Context.WINDOW_SERVICE)

    local layout = {
        Button,
        text="📸 لقطة",
        textSize="14sp",
        textColor=theme.textColor,
        backgroundColor=theme.buttonColor,
        padding="8dp",
        layout_width="wrap_content",
        layout_height="wrap_content",
        onClick=function(v)
            service.showToast("جاري التقاط الشاشة...")
            if _G.takeAndShareScreenshot then
                _G.takeAndShareScreenshot()
            else
                service.showToast("خطأ: دالة التقاط الشاشة غير موجودة.")
            end
        end
    }

    screenshotFloatingView = loadlayout(layout)

    -- تعريف الضغطة المطولة بعد التحميل لإخفاء الزر
    screenshotFloatingView.setOnLongClickListener(View.OnLongClickListener{
        onLongClick = function(v)
            hideScreenshotFloatingButton()
            service.showToast("تم إخفاء زر لقطة الشاشة.")
            return true
        end
    })

    local params = WindowManager.LayoutParams()
    params.type = WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY
    params.format = 1 -- PixelFormat.RGBA_8888
    params.flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL
    params.width = WindowManager.LayoutParams.WRAP_CONTENT
    params.height = WindowManager.LayoutParams.WRAP_CONTENT

    -- وضع الزر في أعلى يمين الشاشة (تحت زر الرقم السري)
    params.gravity = 53 -- 53 is Gravity.TOP | Gravity.RIGHT
    params.x = 0
    params.y = 300 -- إزاحة أكبر من الأعلى ليكون أسفل زر الرقم السري

    pcall(function()
        wm.addView(screenshotFloatingView, params)
        screenshotFloatingWindow = true
    end)
end

_G.hideScreenshotFloatingButton = function()
    if screenshotFloatingWindow and screenshotFloatingView then
        local wm = service.getSystemService(Context.WINDOW_SERVICE)
        pcall(function()
            wm.removeView(screenshotFloatingView)
        end)
        screenshotFloatingWindow = nil
        screenshotFloatingView = nil
    end
end
