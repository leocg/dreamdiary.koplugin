local _ = require("i18n")
local T = require("ffi/util").template

local PinDialog = {}
PinDialog.__index = PinDialog

function PinDialog:new(options)
    options = options or {}
    return setmetatable({
        access = options.access,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        button_dialog = options.button_dialog or require("ui/widget/buttondialog"),
        info_message = options.info_message or require("ui/widget/infomessage"),
    }, self)
end

function PinDialog:showMessage(text)
    self.ui_manager:show(self.info_message:new { text = text })
end

function PinDialog:close(dialog)
    if dialog then
        self.ui_manager:close(dialog)
    end
    if self.dialog == dialog then
        self.dialog = nil
    end
end

function PinDialog:collect(options)
    options = options or {}
    local value = ""
    local dialog

    local function displayTitle(message)
        local masked = #value > 0 and string.rep("●", #value) or _("No digits entered")
        return (message or options.title or _("Enter PIN")) .. "\n\n" .. masked
    end

    local function updateTitle(message)
        if dialog.setTitle then
            dialog:setTitle(displayTitle(message))
        else
            dialog.title = displayTitle(message)
        end
    end

    local function addDigit(digit)
        if #value < 12 then
            value = value .. digit
            updateTitle()
        end
    end

    local function digit(text)
        return { text = text, callback = function() addDigit(text) end }
    end

    local function cancel()
        value = ""
        self:close(dialog)
        if options.on_cancel then
            options.on_cancel()
        end
    end

    local function submit()
        if #value < 4 then
            self:showMessage(_("PIN must contain 4 to 12 digits."))
            return
        end
        local submitted = value
        value = ""
        if options.on_submit then
            options.on_submit(submitted, dialog, updateTitle)
        end
    end

    dialog = self.button_dialog:new {
        title = displayTitle(),
        title_align = "center",
        dismissable = false,
        buttons = {
            { digit("1"), digit("2"), digit("3") },
            { digit("4"), digit("5"), digit("6") },
            { digit("7"), digit("8"), digit("9") },
            {
                {
                    text = _("Clear"),
                    callback = function()
                        value = ""
                        updateTitle()
                    end,
                },
                digit("0"),
                { text = options.submit_text or _("Continue"), callback = submit },
            },
            { { text = _("Cancel"), callback = cancel } },
        },
    }
    self.dialog = dialog
    self.ui_manager:show(dialog)
    return dialog
end

function PinDialog:unlock(options)
    options = options or {}
    return self:collect {
        title = options.title or _("Enter PIN"),
        submit_text = _("Unlock"),
        on_cancel = options.on_cancel,
        on_submit = function(value, dialog, update_title)
            local ok, error_code, wait_seconds = self.access:unlock(value)
            if ok then
                self:close(dialog)
                if options.on_success then
                    options.on_success()
                end
                return
            end

            if error_code == "throttled" or (error_code == "invalid_pin" and wait_seconds > 0) then
                self:showMessage(T(_("Too many attempts. Try again in %1 seconds."), wait_seconds))
                update_title(_("Enter PIN"))
            else
                self:showMessage(_("Incorrect PIN."))
                update_title(_("Enter PIN"))
            end
        end,
    }
end

function PinDialog:setup(options)
    options = options or {}
    return self:collect {
        title = _("Create PIN"),
        submit_text = _("Continue"),
        on_cancel = options.on_cancel,
        on_submit = function(first, first_dialog)
            self:close(first_dialog)
            self:collect {
                title = _("Confirm PIN"),
                submit_text = _("Save PIN"),
                on_cancel = options.on_cancel,
                on_submit = function(second, second_dialog, update_title)
                    if first ~= second then
                        self:showMessage(_("PINs do not match. Try again."))
                        update_title(_("Confirm PIN"))
                        return
                    end
                    self:close(second_dialog)
                    if options.on_success then
                        options.on_success(second)
                    end
                end,
            }
        end,
    }
end

return PinDialog
