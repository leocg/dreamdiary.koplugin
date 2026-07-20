local _ = require("i18n")

local SettingsView = {}
SettingsView.__index = SettingsView

local function enabledLabel(value)
    return value and _("On") or _("Off")
end

local function dateModeLabel(mode)
    return ({
        wake_date = _("Wake-up date"),
        sleep_date = _("Sleep date"),
        record_date = _("Record date"),
    })[mode]
end

local function pinModeLabel(mode)
    return ({
        off = _("Off"),
        history_only = _("History only"),
        full = _("Full protection"),
    })[mode]
end

local function languageLabel(language)
    return ({
        automatic = _("Automatic"),
        en = _("English"),
        pt_BR = _("Português (Brasil)"),
    })[language]
end

function SettingsView:new(options)
    options = options or {}
    assert(options.settings, "settings is required")
    assert(options.access, "access is required")
    assert(options.pin, "pin is required")
    assert(options.pin_dialog, "pin dialog is required")
    return setmetatable({
        settings = options.settings,
        access = options.access,
        pin = options.pin,
        pin_dialog = options.pin_dialog,
        i18n = options.i18n or require("i18n"),
        on_changed = options.on_changed,
        on_closed = options.on_closed,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        menu_class = options.menu_class or require("ui/widget/menu"),
        button_dialog = options.button_dialog or require("ui/widget/buttondialog"),
        date_time_widget = options.date_time_widget or require("ui/widget/datetimewidget"),
        confirm_box = options.confirm_box or require("ui/widget/confirmbox"),
        info_message = options.info_message or require("ui/widget/infomessage"),
    }, self)
end

function SettingsView:changed()
    self:refresh()
    if self.on_changed then
        self.on_changed()
    end
end

function SettingsView:showMessage(text)
    self.ui_manager:show(self.info_message:new { text = text })
end

function SettingsView:closeChoice()
    if self.choice_dialog then
        self.ui_manager:close(self.choice_dialog)
        self.choice_dialog = nil
    end
end

function SettingsView:showChoices(title, choices)
    local rows = {}
    for choice_index = 1, #choices do
        local choice = choices[choice_index]
        table.insert(rows, { {
            text = choice.text,
            callback = function()
                self:closeChoice()
                choice.callback()
            end,
        } })
    end
    table.insert(rows, { { text = _("Cancel"), callback = function() self:closeChoice() end } })
    self.choice_dialog = self.button_dialog:new {
        title = title,
        buttons = rows,
        tap_close_callback = function() self.choice_dialog = nil end,
    }
    self.ui_manager:show(self.choice_dialog)
end

function SettingsView:chooseDateMode()
    local choices = {}
    local modes = { "wake_date", "sleep_date", "record_date" }
    for mode_index = 1, #modes do
        local mode = modes[mode_index]
        local selected = mode
        table.insert(choices, {
            text = dateModeLabel(mode),
            callback = function()
                self.settings:set("date_mode", selected)
                self:changed()
            end,
        })
    end
    self:showChoices(_("Dream date"), choices)
end

function SettingsView:chooseNightStart()
    local minutes = self.settings:get("night_start")
    self.ui_manager:show(self.date_time_widget:new {
        title_text = _("Night starts at"),
        info_text = _("This boundary is used to assign dreams to the sleep or wake-up date."),
        hour = math.floor(minutes / 60),
        min = minutes % 60,
        ok_text = _("Set time"),
        callback = function(value)
            self.settings:set("night_start", value.hour * 60 + value.min)
            self:changed()
        end,
    })
end

function SettingsView:applyNewPin(pin_value, mode)
    local record, error_code = self.pin:create(pin_value)
    if not record then
        self:showMessage(error_code == "secure_random_unavailable"
            and _("A secure PIN could not be created on this device.")
            or _("The PIN could not be saved."))
        return
    end
    self.settings:setPinRecord(record)
    self.settings:set("pin_mode", mode)
    self.settings:set("pin_failures", 0)
    self.settings:set("pin_blocked_until", 0)
    self.access:setUnlocked(true)
    self:changed()
end

function SettingsView:warnAndCreatePin(mode)
    self.ui_manager:show(self.confirm_box:new {
        text = _([[PIN protects access inside KOReader. It does not encrypt your dream database or backups.

Someone with direct access to the device files may still read your dreams.]]),
        cancel_text = _("Cancel"),
        ok_text = _("I understand"),
        dismissable = false,
        ok_callback = function()
            self.pin_dialog:setup {
                on_success = function(value) self:applyNewPin(value, mode) end,
            }
        end,
    })
end

function SettingsView:changePinMode(mode)
    local current = self.settings:get("pin_mode")
    if mode == current then
        return
    end
    if not self.access:isConfigured() then
        if mode ~= "off" then
            self:warnAndCreatePin(mode)
        end
        return
    end

    self.pin_dialog:unlock {
        title = _("Enter current PIN"),
        on_success = function()
            if mode == "off" then
                self.settings:clearPin()
                self.access:lock()
            else
                self.settings:set("pin_mode", mode)
            end
            self:changed()
        end,
    }
end

function SettingsView:choosePinMode()
    local choices = {}
    local modes = { "off", "history_only", "full" }
    for mode_index = 1, #modes do
        local mode = modes[mode_index]
        local selected = mode
        local help = ({
            off = _("No PIN gate"),
            history_only = _("Recording stays instant; saved dreams are protected"),
            full = _("The PIN is also required before recording"),
        })[mode]
        table.insert(choices, {
            text = pinModeLabel(mode) .. "\n" .. help,
            callback = function() self:changePinMode(selected) end,
        })
    end
    self:showChoices(_("PIN protection"), choices)
end

function SettingsView:changePin()
    if not self.access:isConfigured() then
        self:warnAndCreatePin("history_only")
        return
    end
    local mode = self.settings:get("pin_mode")
    self.pin_dialog:unlock {
        title = _("Enter current PIN"),
        on_success = function()
            self.pin_dialog:setup {
                on_success = function(value) self:applyNewPin(value, mode) end,
            }
        end,
    }
end

function SettingsView:chooseLanguage()
    local choices = {}
    local languages = { "automatic", "en", "pt_BR" }
    for language_index = 1, #languages do
        local language = languages[language_index]
        local selected = language
        table.insert(choices, {
            text = languageLabel(language),
            callback = function()
                self.settings:set("language", selected)
                self.i18n:setLanguage(selected)
                self:changed()
            end,
        })
    end
    self:showChoices(_("Language"), choices)
end

function SettingsView:buildItems()
    local night_start = self.settings:get("night_start")
    return {
        { text = _("Capture fields"), bold = true, dim = true, select_enabled = false },
        {
            text = _("Show Title"), mandatory = enabledLabel(self.settings:get("title_enabled")),
            callback = function() self.settings:toggle("title_enabled") self:changed() end,
        },
        {
            text = _("Show Mood"), mandatory = enabledLabel(self.settings:get("mood_enabled")),
            callback = function() self.settings:toggle("mood_enabled") self:changed() end,
        },
        { text = _("Dream date"), bold = true, dim = true, select_enabled = false },
        {
            text = _("Date assignment"), mandatory = dateModeLabel(self.settings:get("date_mode")),
            callback = function() self:chooseDateMode() end,
        },
        {
            text = _("Night starts at"), mandatory = string.format("%02d:%02d", math.floor(night_start / 60), night_start % 60),
            callback = function() self:chooseNightStart() end,
        },
        { text = _("Privacy"), bold = true, dim = true, select_enabled = false },
        {
            text = _("PIN protection"), mandatory = pinModeLabel(self.settings:get("pin_mode")),
            callback = function() self:choosePinMode() end,
        },
        {
            text = self.access:isConfigured() and _("Change PIN") or _("Set PIN"),
            callback = function() self:changePin() end,
        },
        {
            text = _("About PIN protection"),
            callback = function()
                self:showMessage(_([[The PIN is a privacy barrier inside KOReader. It does not encrypt the SQLite database or backups.

History only keeps recording instant and protects saved dreams. Full protection also asks for the PIN before recording.]]))
            end,
        },
        { text = _("Language"), bold = true, dim = true, select_enabled = false },
        {
            text = _("Interface language"), mandatory = languageLabel(self.settings:get("language")),
            callback = function() self:chooseLanguage() end,
        },
    }
end

function SettingsView:show()
    if self.menu then
        self:refresh()
        return self.menu
    end
    local menu
    local function close()
        self.ui_manager:close(menu)
        self.menu = nil
        if self.on_closed then self.on_closed() end
        return true
    end
    menu = self.menu_class:new {
        title = _("Dream Diary settings"),
        covers_fullscreen = true,
        is_borderless = true,
        is_popout = false,
        item_table = self:buildItems(),
        onClose = close,
        onCloseAllMenus = close,
    }
    self.menu = menu
    self.ui_manager:show(menu)
    return menu
end

function SettingsView:refresh()
    if self.menu then
        self.menu:switchItemTable(_("Dream Diary settings"), self:buildItems())
    end
end

return SettingsView
