local _ = require("gettext")

local Compose = {}
Compose.__index = Compose

local function hasContent(text)
    return type(text) == "string" and text:find("%S") ~= nil
end

function Compose:new(options)
    options = options or {}
    assert(options.dreams, "dreams is required")

    local dream = options.dream
    local recorded_at = options.recorded_at or os.time()
    local dream_date
    if dream then
        dream_date = dream.dream_date
    elseif options.dream_date then
        dream_date = options.dream_date
    elseif options.dreams.defaultDate then
        dream_date = options.dreams:defaultDate(recorded_at)
    end

    local instance = {
        dreams = options.dreams,
        dream = dream,
        recorded_at = recorded_at,
        dream_date = dream_date or os.date("%Y-%m-%d"),
        date_changed = false,
        on_saved = options.on_saved,
        on_closed = options.on_closed,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        input_dialog = options.input_dialog or require("ui/widget/inputdialog"),
        date_time_widget = options.date_time_widget or require("ui/widget/datetimewidget"),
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
    if self.on_closed then
        self.on_closed()
    end
end

function Compose:dateLabel()
    return _("Dream date:") .. " " .. self.dream_date
end

function Compose:showDatePicker()
    local year, month, day = self.dream_date:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    if not year then
        return
    end

    local current_year = tonumber(os.date("%Y"))
    self.ui_manager:show(self.date_time_widget:new {
        year = tonumber(year),
        month = tonumber(month),
        day = tonumber(day),
        year_min = 1900,
        year_max = current_year + 1,
        title_text = _("Dream date"),
        ok_text = _("Set date"),
        callback = function(value)
            self.dream_date = string.format("%04d-%02d-%02d", value.year, value.month, value.day)
            self.date_changed = true
            if self.dialog then
                local function refreshDialog()
                    if self.dialog then
                        self.dialog.description = self:dateLabel()
                        self.dialog:reinit()
                    end
                end
                if self.ui_manager.nextTick then
                    self.ui_manager:nextTick(refreshDialog)
                else
                    refreshDialog()
                end
            end
        end,
    })
end

function Compose:save()
    if not self.dialog then
        return false
    end

    local input = { body = self.dialog:getInputText() }
    local ok, saved, error_code
    if self.dream then
        input.dream_date = self.dream_date
        ok, saved, error_code = pcall(self.dreams.update, self.dreams, self.dream.id, input)
    else
        input.recorded_at = self.recorded_at
        if self.date_changed then
            input.dream_date = self.dream_date
        end
        ok, saved, error_code = pcall(self.dreams.create, self.dreams, input)
    end

    if not ok then
        self:showMessage(self.dream and _([[Your changes were not saved.

Your text is still here. Try again.]]) or _([[Your dream was not saved.

Your text is still here. Try again.]]))
        return false
    end

    if not saved then
        if error_code == "body_required" then
            self:showMessage(_("Write something you remember before saving."))
        else
            self:showMessage(self.dream and _([[Your changes were not saved.

Your text is still here. Check the fields and try again.]]) or _([[Your dream was not saved.

Your text is still here. Check the fields and try again.]]))
        end
        return false
    end

    self:close()
    self.ui_manager:show(self.notification:new {
        text = self.dream and _("Dream updated.") or _("Dream saved."),
    })
    if self.on_saved then
        self.on_saved(saved)
    end
    return true
end

function Compose:cancel()
    if not self.dialog then
        return
    end

    local current_body = self.dialog:getInputText()
    local has_changes
    if self.dream then
        has_changes = current_body ~= self.dream.body or self.dream_date ~= self.dream.dream_date
    else
        has_changes = hasContent(current_body) or self.date_changed
    end

    if not has_changes then
        self:close()
        return
    end

    self.ui_manager:show(self.confirm_box:new {
        text = self.dream and _([[Discard your changes?

Your edits will not be saved.]]) or _([[Discard this dream?

Your text will not be saved.]]),
        cancel_text = _("Keep writing"),
        ok_text = self.dream and _("Discard changes") or _("Discard dream"),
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
        title = self.dream and _("Edit dream") or _("Record a dream"),
        input = self.dream and self.dream.body or "",
        input_hint = _("Write whatever you remember…"),
        description = self:dateLabel(),
        fullscreen = true,
        condensed = true,
        allow_newline = true,
        cursor_at_end = true,
        buttons = {
            {
                {
                    text = _("Change date"),
                    id = "dream_date",
                    callback = function()
                        self:showDatePicker()
                    end,
                },
            },
            {
                {
                    text = _("Cancel"),
                    id = "close",
                    callback = function()
                        self:cancel()
                    end,
                },
                {
                    text = self.dream and _("Save changes") or _("Save dream"),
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
