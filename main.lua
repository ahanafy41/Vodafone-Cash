-- ===================================================================
--          Jieshuo Lua Script: Vodafone Cash - The Final Layout Fix
-- الوصف: إصلاح عرض قائمة جهات الاتصال لتملأ الشاشة بالكامل.
-- الإصدار: 21.2 (Final Layout Fix)
-- ===================================================================

-- استدعاء المكتبات الضرورية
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
import "android.graphics.PixelFormat"
import "android.view.Gravity"
import "android.provider.MediaStore"
import "android.content.ContentValues"
import "java.io.OutputStream"
import "android.os.Environment"
import "java.io.File"
import "java.io.FileOutputStream"
import "android.graphics.Rect"

-- ===================================================================
-- القسم الأول: المحرك الآلي ودوال الإعدادات (لا تغيير)
-- ===================================================================
function findNodeByViewId_Manual(s,v)if not s then return nil end;if tostring(s.getViewIdResourceName())==v then return s end;for i=0,s.getChildCount()-1 do local c=s.getChild(i)if c~=nil then local f=findNodeByViewId_Manual(c,v)if f then return f end end end;return nil end
function injectAndSendCommand(p,c)local s=false;local r=service.getRootInActiveWindow()if not r then return false end;local i=false;local m=findNodeByViewId_Manual(r,"com.android.phone:id/message")if m and m.getText()and string.find(tostring(m.getText()),"الرقم السري")then i=true end;if i then local n=findNodeByViewId_Manual(r,"com.android.phone:id/input_field")if n then local a=Bundle()a.putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,p)n.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT,a)if c then local b=findNodeByViewId_Manual(r,"android:id/button1")if b then b.performAction(AccessibilityNodeInfo.ACTION_CLICK)end end;s=true end end;if r then r.recycle()end;return s end
local h=Handler()local n,o=nil,0;function stopCheckLoop()if n then h.removeCallbacks(n)n=nil;o=0 end end
local P,K,A="VodaCashUltimatePrefs","user_pin","auto_click_send";function savePin(p)service.getSharedPreferences(P,Context.MODE_PRIVATE).edit().putString(K,p).commit()end;function loadPin()return service.getSharedPreferences(P,Context.MODE_PRIVATE).getString(K,"")end;function saveAutoClick(s)service.getSharedPreferences(P,Context.MODE_PRIVATE).edit().putBoolean(A,s).commit()end;function loadAutoClick()return service.getSharedPreferences(P,Context.MODE_PRIVATE).getBoolean(A,true)end

-- ===================================================================
-- القسم الثاني: دوال الخدمات المساعدة (مع التعديل النهائي)
-- ===================================================================
local theme={bgColor=Color.BLACK,textColor=Color.WHITE,hintColor=Color.GRAY,dividerColor=Color.DKGRAY}
function checkPermissions(p)for _,i in ipairs(p)do if service.checkSelfPermission(i)~=PackageManager.PERMISSION_GRANTED then service.showToast("الإذن غير موجود: "..i:match("[^.]+$"))return false end end;return true end
function cleanPhoneNumber(n)if not n then return""end;local c=tostring(n):gsub("[^%d]","")if c:sub(1,2)=="20"then return"0"..c:sub(3)end;return c end
function pasteFromClipboard(t)local c=service.getSystemService(Context.CLIPBOARD_SERVICE)if c and c.hasPrimaryClip()then local e=c.getPrimaryClip().getItemAt(0).getText()if e then t.setText(cleanPhoneNumber(e))else service.showToast("الحافظة فارغة")end end end

-- !!! الدالة النهائية والمحسنة بالكامل !!!
function createPicker(title, data, targetEditText)
    local dialog = LuaDialog(this)
    dialog.setTitle(title)
    
    local pickerLayout = {
      LinearLayout, orientation="vertical", backgroundColor=theme.bgColor,
      { EditText, id="search_box", hint="ابحث هنا...", gravity="right", textColor=theme.textColor, hintTextColor=theme.hintColor, layout_width="fill_parent" },
      { ScrollView, layout_width="match_parent", layout_height="match_parent",
        {
          LinearLayout,
          id="contactListLayout",
          orientation="vertical",
          -- !!! هذا هو السطر الذي تم إضافته لحل المشكلة !!!
          layout_width="match_parent",
        }
      }
    }
    dialog.setView(loadlayout(pickerLayout))

    local function populateList(currentData)
      contactListLayout.removeAllViews()
      for _, itemData in ipairs(currentData) do
        local itemLayout = {
          LinearLayout, orientation="vertical", padding="8dp", gravity="right", layout_width="match_parent",
          { TextView, text = itemData.name, textSize="18sp", textColor=theme.textColor, gravity="right" },
          { TextView, text = itemData.number, textSize="14sp", textColor=theme.textColor, gravity="right" },
          { View, layout_width="match_parent", layout_height="1dp", backgroundColor=theme.dividerColor, layout_marginTop="4dp" }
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
        local filteredData, query = {}, tostring(s):lower()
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

function pickContact(t)if not checkPermissions({"android.permission.READ_CONTACTS"})then return end;local c,r={},service.getContentResolver()local u=r.query(ContactsContract.CommonDataKinds.Phone.CONTENT_URI,{ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME, ContactsContract.CommonDataKinds.Phone.NUMBER},nil,nil,nil)if u and u.getCount()>0 then while u.moveToNext()do local name=u.getString(0)or"اسم غير معروف";local num=u.getString(1)or"";c[#c+1]={name=name,number=num,cleanNumber=cleanPhoneNumber(num)}end;u.close()end;if #c>0 then createPicker("اختر جهة اتصال",c,t)else service.showToast("لم يتم العثور على جهات اتصال.")end end
function pickFromCallLog(t)if not checkPermissions({"android.permission.READ_CALL_LOG"})then return end;local c,n,r={},{},service.getContentResolver()local u=r.query(CallLog.Calls.CONTENT_URI,{CallLog.Calls.CACHED_NAME,CallLog.Calls.NUMBER},nil,nil,CallLog.Calls.DATE.." DESC")if u and u.getCount()>0 then while u.moveToNext()and #c<200 do local m=u.getString(1)if m and not n[m]then n[m]=true;local name=u.getString(0)or"رقم غير محفوظ";c[#c+1]={name=name,number=m,cleanNumber=cleanPhoneNumber(m)}end end;u.close()end;if #c>0 then createPicker("اختر من سجل المكالمات",c,t)else service.showToast("سجل المكالمات فارغ.")end end

-- ===================================================================
-- القسم الثالث: دالة الإدخال المتقدمة (لا تغيير)
-- ===================================================================
function promptForInputs(c,o)local l={LinearLayout,orientation="vertical",padding="16dp",backgroundColor=theme.bgColor,gravity="right"}for _,i in ipairs(c.inputs)do l[#l+1]={TextView,text=i.label,textSize="16sp",layout_marginTop="8dp",textColor=theme.textColor,gravity="right"}l[#l+1]={EditText,id=i.id,hint=i.hint,inputType=i.inputType or"text",textColor=theme.textColor,hintTextColor=theme.hintColor,layout_width="match_parent",gravity="right"}if i.inputType=="phone"then l[#l+1]={LinearLayout,orientation="horizontal",layout_width="match_parent",gravity="center",{Button,id="pasteBtn_"..i.id,text="لصق"},{Button,id="contactBtn_"..i.id,text="جهات الاتصال"},{Button,id="callLogBtn_"..i.id,text="السجل"}}end end;local d=LuaDialog(this)d.setTitle(c.title)d.setView(loadlayout(l))for _,i in ipairs(c.inputs)do local e=_G[i.id]if i.maxLength and e then e.setFilters({InputFilter.LengthFilter(i.maxLength)})end;if i.inputType=="phone"then _G["pasteBtn_"..i.id].onClick=function()pasteFromClipboard(e)end;_G["contactBtn_"..i.id].onClick=function()pickContact(e)end;_G["callLogBtn_"..i.id].onClick=function()pickFromCallLog(e)end end end;d.setButton("التالي",function()local r={}for _,i in ipairs(c.inputs)do local v=_G[i.id].Text;if #v==0 then service.showToast("خطأ: يرجى ملء حقل "..i.label)return end;r[i.id]=v end;d.dismiss()o(r)end)d.setButton2("إلغاء",nil)d.show()end

-- ===================================================================
-- القسم الرابع: التقاط الشاشة ومشاركة الإيصال (الميزة الجديدة)
-- ===================================================================
local floatBtnView = nil

function hideReceiptFloatButton()
    if floatBtnView then
        local wm = service.getSystemService(Context.WINDOW_SERVICE)
        pcall(function() wm.removeView(floatBtnView) end)
        floatBtnView = nil
    end
end

-- دالة لجمع إحداثيات كل العناصر المهمة في رسالة النظام (النص والأزرار)
function findDialogContentBounds(s, boundsRect)
    if not s then return end

    local text = s.getText()
    local className = tostring(s.getClassName())

    if text then
        local str = tostring(text)
        -- إذا كان العنصر يحتوي على كلام الرسالة أو أحد أزرار النظام
        if string.find(str, "تم") or string.find(str, "رصيد") or string.find(str, "تحويل") or str == "إلغاء" or str == "إرسال" or str == "موافق" or #str > 15 then
            local nodeRect = Rect()
            s.getBoundsInScreen(nodeRect)
            -- تحديث الإطار ليشمل هذا العنصر
            if boundsRect.left == 0 and boundsRect.top == 0 and boundsRect.right == 0 and boundsRect.bottom == 0 then
                boundsRect.set(nodeRect)
            else
                boundsRect.union(nodeRect)
            end
        end
    end

    for i=0, s.getChildCount()-1 do
        local c = s.getChild(i)
        if c ~= nil then
            findDialogContentBounds(c, boundsRect)
        end
    end
end

function captureAndShareReceipt()
    local rootNode = service.getRootInActiveWindow()
    local targetRect = Rect() -- سيمثل المربع الذي يحيط بالنص والأزرار فقط

    if rootNode then
        findDialogContentBounds(rootNode, targetRect)
        rootNode.recycle()
    end

    local options = {
        onScreenCaptureDone = function(bmp)
            if bmp then
                local success, err = pcall(function()
                    local width = bmp.getWidth()
                    local height = bmp.getHeight()
                    local croppedBmp = nil

                    if targetRect and targetRect.width() > 0 and targetRect.height() > 0 then
                        -- الإطار الآن يحتوي على النص وأزرار (إلغاء/إرسال) بالضبط.
                        -- نضيف هامش (Padding) 40 بيكسل من كل الجهات لتغطية الحواف البيضاء/السوداء للنافذة
                        local padding = 40
                        local x = math.max(0, targetRect.left - padding)
                        local y = math.max(0, targetRect.top - padding)
                        local w = math.min(width - x, targetRect.width() + (padding * 2))
                        local h = math.min(height - y, targetRect.height() + (padding * 2))
                        croppedBmp = Bitmap.createBitmap(bmp, x, y, w, h)
                    else
                        -- بديل احتياطي جداً: قص المنتصف بنسبة 60% لإخفاء الأطراف
                        local xOffset = math.floor(width * 0.1)
                        local yOffset = math.floor(height * 0.2)
                        local newWidth = width - (xOffset * 2)
                        local newHeight = height - (yOffset * 2)
                        croppedBmp = Bitmap.createBitmap(bmp, xOffset, yOffset, newWidth, newHeight)
                    end

                    -- حفظ الصورة في المعرض (MediaStore) لتكون قابلة للمشاركة
                    local contentValues = ContentValues()
                    contentValues.put(MediaStore.Images.Media.DISPLAY_NAME, "vodafone_receipt_" .. os.time() .. ".png")
                    contentValues.put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    pcall(function() contentValues.put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES) end)

                    local resolver = service.getContentResolver()
                    local uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, contentValues)
                    if uri then
                        local out = resolver.openOutputStream(uri)
                        croppedBmp.compress(Bitmap.CompressFormat.PNG, 100, out)
                        out.flush()
                        out.close()

                        -- إنشاء نية المشاركة (Intent)
                        local shareIntent = Intent(Intent.ACTION_SEND)
                        shareIntent.setType("image/png")
                        shareIntent.putExtra(Intent.EXTRA_STREAM, uri)
                        shareIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)

                        local chooser = Intent.createChooser(shareIntent, "مشاركة الإيصال عبر...")
                        chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        service.startActivity(chooser)
                    else
                        service.showToast("حدث خطأ أثناء حفظ الإيصال للمشاركة.")
                    end

                    pcall(bmp.recycle, bmp)
                    pcall(croppedBmp.recycle, croppedBmp)
                end)

                if not success then
                    service.showToast("فشل معالجة لقطة الشاشة: " .. tostring(err))
                end
            else
                service.showToast("تعذر التقاط الشاشة.")
            end

            -- إخفاء الزر بعد الالتقاط
            hideReceiptFloatButton()
        end
    }
    pcall(function() service.getScreenShot(options) end)
end

function showReceiptFloatButton()
    hideReceiptFloatButton() -- إخفاء أي زر سابق

    local wm = service.getSystemService(Context.WINDOW_SERVICE)

    local layout = {
        LinearLayout,
        orientation="vertical",
        gravity="center",
        backgroundColor=0xCC000000, -- أسود نصف شفاف
        padding="10dp",
        {
            Button,
            text="التقاط ومشاركة الإيصال",
            textColor=0xFFFFFFFF,
            backgroundColor=0xFFE60000, -- أحمر فودافون
            padding="12dp",
            textSize="16sp",
            contentDescription="زر التقاط الشاشة ومشاركة الإيصال للعملية الحالية",
            id="share_btn"
        },
        {
            Button,
            text="إغلاق",
            textColor=0xFFFFFFFF,
            backgroundColor=0xFF333333,
            padding="8dp",
            textSize="14sp",
            layout_marginTop="5dp",
            contentDescription="إغلاق زر مشاركة الإيصال",
            id="close_btn"
        }
    }

    floatBtnView = loadlayout(layout)

    share_btn.onClick = function()
        service.showToast("جاري التقاط الشاشة...")
        captureAndShareReceipt()
    end

    close_btn.onClick = function()
        hideReceiptFloatButton()
    end

    local params = WindowManager.LayoutParams()
    params.width = WindowManager.LayoutParams.WRAP_CONTENT
    params.height = WindowManager.LayoutParams.WRAP_CONTENT
    params.type = WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY -- متوافق مع خدمات الوصول
    params.flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL
    params.format = PixelFormat.TRANSLUCENT
    params.gravity = Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL
    params.y = 150 -- رفعه عن أسفل الشاشة قليلاً

    pcall(function() wm.addView(floatBtnView, params) end)
end

-- ===================================================================
-- القسم الخامس: مسارات عمل الخدمات والقوائم والمشغّل (لا تغيير)
-- ===================================================================
function executeUSSD(u)if not checkPermissions({"android.permission.CALL_PHONE"})then return end;local e=u:gsub("#","%%23")local i=Uri.parse("tel:"..e)local t=Intent(Intent.ACTION_CALL,i)t.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)pcall(function()service.startActivity(t)end)end
function executeUssdWithPinAutoFill(u)
    local s=loadPin()
    if #s==0 then service.showToast("خطأ: يرجى الذهاب إلى الإعدادات وحفظ الرقم السري أولاً.")return end
    local c=loadAutoClick()
    executeUSSD(u)
    -- إظهار زر مشاركة الإيصال ليكون جاهزاً عندما تظهر رسالة النجاح
    showReceiptFloatButton()
    n=Runnable{run=function()
        o=o+1
        if injectAndSendCommand(s,c) then
            stopCheckLoop()
        elseif o>=45 then
            service.showToast("انتهى الوقت ولم يتم العثور على شاشة إدخال الرقم السري.")
            stopCheckLoop()
        else
            h.postDelayed(n,1000)
        end
    end}
    h.postDelayed(n,1500)
end
function startTransferFlow()promptForInputs({title="تحويل أموال",inputs={{id="phone",label="رقم هاتف المستلم:",hint="11 رقمًا",inputType="phone"},{id="amount",label="المبلغ:",hint="مثال: 50",inputType="number"}}},function(r)executeUssdWithPinAutoFill(string.format("*9*7*%s*%s#",r.phone,r.amount))end)end
function startSelfRechargeFlow()promptForInputs({title="شحن رصيد لنفسي",inputs={{id="amount",label="المبلغ:",hint="مثال: 10",inputType="number"}}},function(r)executeUSSD(string.format("*9*0*%s#",r.amount))end)end
function startRechargeFlow()promptForInputs({title="شحن رصيد لرقم آخر",inputs={{id="phone",label="رقم الهاتف:",hint="11 رقمًا",inputType="phone"},{id="amount",label="المبلغ:",hint="مثال: 10",inputType="number"}}},function(r)executeUssdWithPinAutoFill(string.format("*9*3*%s*%s#",r.phone,r.amount))end)end
function startRenewBundleFlow()promptForInputs({title="تجديد الباقة",inputs={{id="amount",label="قيمة الباقة (فليكس):",hint="مثال: 30",inputType="number"}}},function(r)executeUssdWithPinAutoFill(string.format("*9*28*%s#",r.amount))end)end
function showSettingsMenu()local d=LuaDialog(this)d.setTitle("الإعدادات")local l={LinearLayout,orientation="vertical",backgroundColor=theme.bgColor,padding="16dp",gravity="right",{TextView,text="الرقم السري للمحفظة:",textColor=theme.textColor,textSize="16sp",gravity="right"},{EditText,id="pin_field_settings",hint="أدخل الرقم السري هنا",textColor=theme.textColor,hintTextColor=theme.hintColor,inputType=InputType.TYPE_CLASS_NUMBER|InputType.TYPE_NUMBER_VARIATION_PASSWORD,layout_width="match_parent",gravity="right"},{LinearLayout,orientation="horizontal",layout_width="match_parent",layout_marginTop="24dp",gravity="center_vertical",{Switch,id="auto_click_switch"},{TextView,text="الضغط على إرسال تلقائياً",textColor=theme.textColor,layout_marginRight="8dp"}}}d.setView(loadlayout(l))pin_field_settings.setText(loadPin())auto_click_switch.setChecked(loadAutoClick())pin_field_settings.addTextChangedListener(TextWatcher{onTextChanged=function(s)savePin(tostring(s))end})auto_click_switch.setOnCheckedChangeListener(CompoundButton.OnCheckedChangeListener{onCheckedChanged=function(b,i)saveAutoClick(i)end})d.setButton("عودة",function()d.dismiss()showMainMenu()end)d.show()end

function showMainMenu()
  local menuItems={"التحقق من رصيد فودافون كاش","السحب من الصراف الآلي","شحن رصيد لنفسي","تحويل أموال","شحن رصيد لرقم آخر","تجديد الباقة","الإعدادات"}
  local layout={LinearLayout,orientation="vertical",backgroundColor=theme.bgColor,layout_width="fill_parent",layout_height="fill_parent",{ScrollView,layout_width="match_parent",layout_height="match_parent",{LinearLayout,id="mainMenuList",orientation="vertical",layout_width="match_parent"}}}
  local dialog=LuaDialog(this)
  dialog.setTitle("خدمات فودافون كاش")
  dialog.setView(loadlayout(layout))
  for _,serviceName in ipairs(menuItems)do
    local itemLayout={LinearLayout,orientation="vertical",layout_width="match_parent",gravity="right",{TextView,text=serviceName,padding="16dp",textSize="18sp",textColor=theme.textColor,gravity="right"},{View,layout_width="match_parent",layout_height="1dp",backgroundColor=theme.dividerColor}}
    local itemView=loadlayout(itemLayout)
    itemView.onClick=function()
      dialog.dismiss()
      if serviceName=="التحقق من رصيد فودافون كاش"then executeUssdWithPinAutoFill("*9*13#")
      elseif serviceName=="السحب من الصراف الآلي"then executeUssdWithPinAutoFill("*9*22#")
      elseif serviceName=="شحن رصيد لنفسي"then startSelfRechargeFlow()
      elseif serviceName=="تحويل أموال"then startTransferFlow()
      elseif serviceName=="شحن رصيد لرقم آخر"then startRechargeFlow()
      elseif serviceName=="تجديد الباقة"then startRenewBundleFlow()
      elseif serviceName=="الإعدادات"then showSettingsMenu()
      end
    end
    mainMenuList.addView(itemView)
  end
  dialog.setButton("إغلاق",function()stopCheckLoop()end)
  dialog.show()
end

-- بدء السكربت
showMainMenu()