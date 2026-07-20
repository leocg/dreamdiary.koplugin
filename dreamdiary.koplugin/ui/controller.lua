local _ = require("i18n")

local Compose = require("ui/compose")
local Dashboard = require("ui/dashboard")
local DreamDetail = require("ui/dream_detail")
local DreamList = require("ui/dream_list")
local PinDialog = require("ui/pin_dialog")
local Presentation = require("ui/presentation")
local SettingsView = require("ui/settings")

local Controller = {}
Controller.__index = Controller

function Controller:new(options)
    options = options or {}
    assert(options.dreams, "dreams is required")
    assert(options.settings, "settings is required")
    assert(options.access, "access is required")
    assert(options.pin, "pin is required")

    local instance = setmetatable({
        dreams = options.dreams,
        settings = options.settings,
        access = options.access,
        pin = options.pin,
        i18n = options.i18n or require("i18n"),
        ui_manager = options.ui_manager or require("ui/uimanager"),
        info_message = options.info_message or require("ui/widget/infomessage"),
        notification = options.notification or require("ui/widget/notification"),
        confirm_box = options.confirm_box or require("ui/widget/confirmbox"),
        button_dialog = options.button_dialog or require("ui/widget/buttondialog"),
        compose_class = options.compose_class or Compose,
        dashboard_class = options.dashboard_class or Dashboard,
        detail_class = options.detail_class or DreamDetail,
        list_class = options.list_class or DreamList,
        settings_class = options.settings_class or SettingsView,
        pin_dialog_class = options.pin_dialog_class or PinDialog,
    }, self)
    instance.pin_dialog = options.pin_dialog or instance.pin_dialog_class:new {
        access = instance.access,
        ui_manager = instance.ui_manager,
        button_dialog = instance.button_dialog,
        info_message = instance.info_message,
    }
    return instance
end

function Controller:showError(text)
    self.ui_manager:show(self.info_message:new { text = text })
end

function Controller:withAccess(route, callback, on_cancel)
    if self.access:isUnlocked(route) then
        return callback()
    end
    self.pin_dialog:unlock {
        on_success = callback,
        on_cancel = on_cancel or function() self:maybeLock() end,
    }
    return nil
end

function Controller:hasOpenSurface()
    return (self.dashboard and self.dashboard.menu)
        or (self.list and self.list.menu)
        or (self.compose and self.compose.dialog)
        or (self.detail and self.detail.viewer)
        or (self.settings_view and self.settings_view.menu)
        or self.actions_dialog
end

function Controller:maybeLock()
    if not self:hasOpenSurface() then
        self.access:lock()
    end
end

function Controller:refresh()
    if self.dashboard then
        local ok = pcall(self.dashboard.refresh, self.dashboard)
        if not ok then self.dashboard = nil end
    end
    if self.list then
        local ok = pcall(self.list.refresh, self.list)
        if not ok then self.list = nil end
    end
    if self.settings_view then
        local ok = pcall(self.settings_view.refresh, self.settings_view)
        if not ok then self.settings_view = nil end
    end
end

function Controller:_showDashboard()
    if not self.dashboard then
        self.dashboard = self.dashboard_class:new {
            dreams = self.dreams,
            history_locked = function() return self.access:isHistoryLocked() end,
            on_record = function() self:showCompose() end,
            on_open = function(id) self:showDetail(id) end,
            on_hold = function(id) self:showDreamActions(id) end,
            on_all = function() self:showList() end,
            on_unlock = function() self:unlockHistory() end,
            on_settings = function() self:showSettings() end,
            on_closed = function()
                self.dashboard = nil
                self:maybeLock()
            end,
        }
    end

    local ok, menu = pcall(self.dashboard.show, self.dashboard)
    if not ok then
        self.dashboard = nil
        self:showError(_("Dream Diary could not load the dashboard."))
        return nil
    end
    return menu
end

function Controller:showDashboard()
    return self:withAccess("dashboard", function() return self:_showDashboard() end)
end

function Controller:unlockHistory()
    self.pin_dialog:unlock {
        on_success = function() self:refresh() end,
        on_cancel = function() self:maybeLock() end,
    }
end

function Controller:_showList()
    if not self.list then
        self.list = self.list_class:new {
            dreams = self.dreams,
            on_record = function() self:showCompose() end,
            on_open = function(id) self:showDetail(id) end,
            on_hold = function(id) self:showDreamActions(id) end,
            on_closed = function()
                self.list = nil
                self:maybeLock()
            end,
        }
    end

    local ok, menu = pcall(self.list.show, self.list)
    if not ok then
        self.list = nil
        self:showError(_("Dream Diary could not load the dream list."))
        return nil
    end
    return menu
end

function Controller:showList()
    return self:withAccess("history", function() return self:_showList() end)
end

function Controller:_showCompose(dream)
    if self.compose and self.compose.dialog then
        return self.compose.dialog
    end

    local editing = dream ~= nil
    self.compose = self.compose_class:new {
        dreams = self.dreams,
        settings = self.settings,
        dream = dream,
        on_closed = function()
            self.compose = nil
            self:maybeLock()
        end,
        on_saved = function(saved)
            self:refresh()
            if editing then self:showDetail(saved.id) end
        end,
    }
    return self.compose:show()
end

function Controller:showCompose(dream)
    local route = dream and "edit" or "capture"
    return self:withAccess(route, function() return self:_showCompose(dream) end)
end

function Controller:_editDream(id)
    local ok, dream = pcall(self.dreams.get, self.dreams, id)
    if not ok or not dream then
        self:showError(_("This dream could not be opened for editing."))
        self:refresh()
        return
    end

    if self.detail then
        self.detail:close()
        self.detail = nil
        self.detail_id = nil
    end
    self:closeActions()
    self:_showCompose(dream)
end

function Controller:editDream(id)
    return self:withAccess("edit", function() return self:_editDream(id) end)
end

function Controller:_showDetail(id)
    local ok, dream = pcall(self.dreams.get, self.dreams, id)
    if not ok or not dream then
        self:showError(_("This dream could not be found."))
        self:refresh()
        return nil
    end

    self.detail_id = id
    self.detail = self.detail_class:new {
        dream = dream,
        on_edit = function(dream_id) self:editDream(dream_id) end,
        on_delete = function(dream_id) self:confirmDelete(dream_id) end,
        on_close = function()
            self.detail = nil
            self.detail_id = nil
            self:maybeLock()
        end,
    }
    return self.detail:show()
end

function Controller:showDetail(id)
    return self:withAccess("detail", function() return self:_showDetail(id) end)
end

function Controller:closeActions()
    if self.actions_dialog then
        self.ui_manager:close(self.actions_dialog)
        self.actions_dialog = nil
        self:maybeLock()
    end
end

function Controller:_showDreamActions(id)
    local ok, dream = pcall(self.dreams.get, self.dreams, id)
    if not ok or not dream then
        self:showError(_("This dream could not be found."))
        self:refresh()
        return
    end

    local dialog
    dialog = self.button_dialog:new {
        title = dream.dream_date .. " — " .. Presentation.summary(dream),
        buttons = {
            { { text = _("Edit"), callback = function() self:closeActions() self:editDream(id) end } },
            { { text = _("Delete"), callback = function() self:closeActions() self:confirmDelete(id) end } },
        },
        tap_close_callback = function()
            self.actions_dialog = nil
            self:maybeLock()
        end,
    }
    self.actions_dialog = dialog
    self.ui_manager:show(dialog)
end

function Controller:showDreamActions(id)
    return self:withAccess("history", function() return self:_showDreamActions(id) end)
end

function Controller:_confirmDelete(id)
    local ok, dream = pcall(self.dreams.get, self.dreams, id)
    if not ok or not dream then
        self:showError(_("This dream could not be found."))
        self:refresh()
        return
    end

    self.ui_manager:show(self.confirm_box:new {
        text = Presentation.deletePrompt(dream),
        cancel_text = _("Keep dream"),
        ok_text = _("Delete dream"),
        dismissable = false,
        ok_callback = function()
            local deleted_ok, deleted = pcall(self.dreams.delete, self.dreams, id)
            if not deleted_ok or not deleted then
                self:showError(_("The dream was not deleted. Try again."))
                return
            end
            if self.detail and self.detail_id == id then
                self.detail:close()
                self.detail = nil
                self.detail_id = nil
            end
            self:refresh()
            self.ui_manager:show(self.notification:new { text = _("Dream deleted.") })
        end,
    })
end

function Controller:confirmDelete(id)
    return self:withAccess("delete", function() return self:_confirmDelete(id) end)
end

function Controller:showSettings()
    if not self.settings_view then
        self.settings_view = self.settings_class:new {
            settings = self.settings,
            access = self.access,
            pin = self.pin,
            pin_dialog = self.pin_dialog,
            i18n = self.i18n,
            on_changed = function() self:refresh() end,
            on_closed = function()
                self.settings_view = nil
                self:maybeLock()
            end,
        }
    end
    return self.settings_view:show()
end

function Controller:onSuspend()
    self.access:lock()
    self:refresh()
end

function Controller:protectedRoute()
    if self.compose and self.compose.dialog then
        return self.compose.dream and "edit" or "capture"
    elseif (self.detail and self.detail.viewer) or (self.list and self.list.menu) or self.actions_dialog then
        return "history"
    elseif self.dashboard and self.dashboard.menu then
        return "dashboard"
    end
end

function Controller:closeProtectedSurfaces()
    if self.actions_dialog then self:closeActions() end
    if self.detail then self.detail:close() end
    if self.list and self.list.menu and self.list.menu.onClose then self.list.menu.onClose() end
    if self.compose and self.compose.dialog then self.compose:close() end
    if self.access:requires("dashboard") and self.dashboard and self.dashboard.menu and self.dashboard.menu.onClose then
        self.dashboard.menu.onClose()
    end
    self:refresh()
end

function Controller:onResume()
    local route = self:protectedRoute()
    if route and not self.access:isUnlocked(route) then
        self.pin_dialog:unlock {
            on_success = function() self:refresh() end,
            on_cancel = function() self:closeProtectedSurfaces() end,
        }
    end
end

return Controller
