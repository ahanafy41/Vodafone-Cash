-- ===================================================================
-- ملف القوائم: menu.lua
-- مخصص لعرض القائمة الرئيسية وقائمة الإعدادات
-- ===================================================================

-- دالة لإظهار قائمة الإعدادات
_G.showSettingsMenu = function()
    local dialog = LuaDialog(this)
    dialog.setTitle("الإعدادات")

    local layout = {
        LinearLayout,
        orientation="vertical",
        backgroundColor=theme.bgColor,
        padding="16dp",
        gravity="right",
        {
            TextView,
            text="الرقم السري للمحفظة:",
            textColor=theme.textColor,
            textSize="16sp",
            gravity="right"
        },
        {
            EditText,
            id="pin_field_settings",
            hint="أدخل الرقم السري هنا",
            textColor=theme.textColor,
            hintTextColor=theme.hintColor,
            inputType=InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD,
            layout_width="match_parent",
            gravity="right"
        },
        {
            LinearLayout,
            orientation="horizontal",
            layout_width="match_parent",
            layout_marginTop="24dp",
            gravity="center_vertical",
            {
                Switch,
                id="auto_click_switch"
            },
            {
                TextView,
                text="الضغط على إرسال تلقائياً",
                textColor=theme.textColor,
                layout_marginRight="8dp"
            }
        },
        {
            LinearLayout,
            orientation="horizontal",
            layout_width="match_parent",
            layout_marginTop="16dp",
            gravity="center_vertical",
            {
                Switch,
                id="require_auth_switch"
            },
            {
                TextView,
                text="طلب المصادقة عند الفتح (بصمة/نمط)",
                textColor=theme.textColor,
                layout_marginRight="8dp"
            }
        }
    }

    dialog.setView(loadlayout(layout))

    pin_field_settings.setText(loadPin())
    auto_click_switch.setChecked(loadAutoClick())
    require_auth_switch.setChecked(loadRequireAuth())

    pin_field_settings.addTextChangedListener(TextWatcher{
        onTextChanged = function(s)
            savePin(tostring(s))
        end
    })

    auto_click_switch.setOnCheckedChangeListener(CompoundButton.OnCheckedChangeListener{
        onCheckedChanged = function(buttonView, isChecked)
            saveAutoClick(isChecked)
        end
    })

    require_auth_switch.setOnCheckedChangeListener(CompoundButton.OnCheckedChangeListener{
        onCheckedChanged = function(buttonView, isChecked)
            if isChecked then
                import "android.app.KeyguardManager"
                import "android.content.Context"
                local keyguardManager = service.getSystemService(Context.KEYGUARD_SERVICE)
                if keyguardManager and keyguardManager.isKeyguardSecure() then
                    saveRequireAuth(true)
                else
                    service.showToast("عفواً، لا يوجد قفل شاشة مفعل في هاتفك. يرجى تفعيله من إعدادات الهاتف أولاً.")
                    buttonView.setChecked(false)
                    saveRequireAuth(false)
                end
            else
                saveRequireAuth(false)
            end
        end
    })

    dialog.setButton("عودة", function()
        dialog.dismiss()
        showMainMenu()
    end)

    dialog.show()
end

-- دالة لإظهار القائمة الرئيسية
_G.showMainMenu = function()
    local menuItems = {
        "التحقق من رصيد فودافون كاش",
        "السحب من الصراف الآلي",
        "شحن رصيد لنفسي",
        "تحويل أموال",
        "شحن رصيد لرقم آخر",
        "تجديد الباقة",
        "خدمة تأكيد الدفع",
        "الإعدادات"
    }

    local layout = {
        LinearLayout,
        orientation="vertical",
        backgroundColor=theme.bgColor,
        layout_width="fill_parent",
        layout_height="fill_parent",
        {
            ScrollView,
            layout_width="match_parent",
            layout_height="match_parent",
            {
                LinearLayout,
                id="mainMenuList",
                orientation="vertical",
                layout_width="match_parent"
            }
        }
    }

    local dialog = LuaDialog(this)
    dialog.setTitle("خدمات فودافون كاش")
    dialog.setView(loadlayout(layout))

    for _, serviceName in ipairs(menuItems) do
        local itemLayout = {
            LinearLayout,
            orientation="vertical",
            layout_width="match_parent",
            gravity="right",
            {
                TextView,
                text=serviceName,
                padding="16dp",
                textSize="18sp",
                textColor=theme.textColor,
                gravity="right"
            },
            {
                View,
                layout_width="match_parent",
                layout_height="1dp",
                backgroundColor=theme.dividerColor
            }
        }

        local itemView = loadlayout(itemLayout)
        itemView.onClick = function()
            dialog.dismiss()
            if serviceName == "التحقق من رصيد فودافون كاش" then
                executeUssdWithPinAutoFill("*9*13#")
            elseif serviceName == "السحب من الصراف الآلي" then
                executeUssdWithPinAutoFill("*9*22#")
            elseif serviceName == "شحن رصيد لنفسي" then
                startSelfRechargeFlow()
            elseif serviceName == "تحويل أموال" then
                startTransferFlow()
            elseif serviceName == "شحن رصيد لرقم آخر" then
                startRechargeFlow()
            elseif serviceName == "تجديد الباقة" then
                startRenewBundleFlow()
            elseif serviceName == "خدمة تأكيد الدفع" then
                executeUssdWithPinAutoFill("*9*55#")
            elseif serviceName == "الإعدادات" then
                showSettingsMenu()
            end
        end

        mainMenuList.addView(itemView)
    end

    dialog.setButton("إغلاق", function()
        stopCheckLoop()
    end)

    dialog.show()
end
-- End of file
