-- ===================================================================
-- ملف الخدمات: services.lua
-- مخصص للتعامل مع خدمات فودافون كاش المختلفة (شحن، تحويل، إلخ)
-- ===================================================================

-- خدمة تحويل الأموال
function startTransferFlow()
    promptForInputs(
        {
            title = "تحويل أموال",
            inputs = {
                {id = "phone", label = "رقم هاتف المستلم:", hint = "11 رقمًا", inputType = "phone"},
                {id = "amount", label = "المبلغ:", hint = "مثال: 50", inputType = "number"}
            }
        },
        function(results)
            local ussd = string.format("*9*7*%s*%s#", results.phone, results.amount)
            executeUssdWithPinAutoFill(ussd)
        end
    )
end

-- خدمة شحن رصيد لنفسي
function startSelfRechargeFlow()
    promptForInputs(
        {
            title = "شحن رصيد لنفسي",
            inputs = {
                {id = "amount", label = "المبلغ:", hint = "مثال: 10", inputType = "number"}
            }
        },
        function(results)
            local ussd = string.format("*9*0*%s#", results.amount)
            executeUSSD(ussd)
        end
    )
end

-- خدمة شحن رصيد لرقم آخر
function startRechargeFlow()
    promptForInputs(
        {
            title = "شحن رصيد لرقم آخر",
            inputs = {
                {id = "phone", label = "رقم الهاتف:", hint = "11 رقمًا", inputType = "phone"},
                {id = "amount", label = "المبلغ:", hint = "مثال: 10", inputType = "number"}
            }
        },
        function(results)
            local ussd = string.format("*9*3*%s*%s#", results.phone, results.amount)
            executeUssdWithPinAutoFill(ussd)
        end
    )
end

-- خدمة تجديد الباقة
function startRenewBundleFlow()
    promptForInputs(
        {
            title = "تجديد الباقة",
            inputs = {
                {id = "amount", label = "قيمة الباقة (فليكس):", hint = "مثال: 30", inputType = "number"}
            }
        },
        function(results)
            local ussd = string.format("*9*28*%s#", results.amount)
            executeUssdWithPinAutoFill(ussd)
        end
    )
end
-- End of file
