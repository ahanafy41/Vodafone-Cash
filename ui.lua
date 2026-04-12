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
