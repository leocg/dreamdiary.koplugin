local _ = require("gettext")

local Compose = {}
Compose.__index = Compose

local function hasContent(text)
    return type(text) == "string" and text:find("%S") ~= nil
end

function Compose:new(options)
    options = options or {}
    assert(options.dreams, "dreams is required")

    local instance = {
        dreams = options.dreams,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        input_dialog = options.input_dialog or require("ui/widget/inputdialog"),
        confirm_box = options.confirm_box or require("ui/widget/confirmbox"),
        info_message = options.info_message or require("ui/widget/infomessage"),
        notification = options.notification or require("ui/widget/notification"),
    }
    return setmetatable(instance, self)
end

function Compose:showMessage(text)
    self.ui_manager:show(self.info_message:new {
        text = text,
    })
end

function Compose:close()
    if not self.dialog then
        return
    end

    local dialog = self.dialog
    self.dialog = nil
    self.ui_manager:close(dialog)
end

function Compose:save()
    if not self.dialog then
        return false
    end

    local body = self.dialog:getInputText()
    local ok, created, error_code = pcall(self.dreams.create, self.dreams, {
        body = body,
    })

    if not ok then
        self:showMessage(_([[Your dream was not saved.

Your text is still here. Try again.]]))
        return false
    end

    if not created then
        if error_code == "body_required" then
            self:showMessage(_("Write something you remember before saving."))
        else
            self:showMessage(_([[Your dream was not saved.

Your text is still here. Check the fields and try again.]]))
        end
        return false
    end

    self:close()
    self.ui_manager:show(self.notification:new {
        text = _("Dream saved."),
    })
    return true
end

function Compose:cancel()
    if not self.dialog then
        return
    end

    if not hasContent(self.dialog:getInputText()) then
        self:close()
        return
    end

    self.ui_manager:show(self.confirm_box:new {
        text = _([[Discard this dream?

Your text will not be saved.]]),
        cancel_text = _("Keep writing"),
        ok_text = _("Discard dream"),
        dismissable = false,
        ok_callback = function()
            self:close()
        end,
    })
end

function Compose:show()
    if self.dialog then
        return self.dialog
    end

    local dialog
    dialog = self.input_dialog:new {
        title = _("Record a dream"),
        input = "",
        input_hint = _("Write whatever you remember…"),
        fullscreen = true,
        condensed = true,
        allow_newline = true,
        cursor_at_end = true,
        buttons = {
            {
                {
                    text = _("Cancel"),
                    id = "close",
                    callback = function()
                        self:cancel()
                    end,
                },
                {
                    text = _("Save dream"),
                    id = "save",
                    callback = function()
                        self:save()
                    end,
                },
            },
        },
    }

    self.dialog = dialog
    self.ui_manager:show(dialog)
    dialog:onShowKeyboard()
    return dialog
end

return Compose
