local _ = require("gettext")

local Compose = require("ui/compose")
local Dashboard = require("ui/dashboard")
local DreamDetail = require("ui/dream_detail")
local DreamList = require("ui/dream_list")
local Presentation = require("ui/presentation")

local Controller = {}
Controller.__index = Controller

function Controller:new(options)
    options = options or {}
    assert(options.dreams, "dreams is required")

    return setmetatable({
        dreams = options.dreams,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        info_message = options.info_message or require("ui/widget/infomessage"),
        notification = options.notification or require("ui/widget/notification"),
        confirm_box = options.confirm_box or require("ui/widget/confirmbox"),
        button_dialog = options.button_dialog or require("ui/widget/buttondialog"),
        compose_class = options.compose_class or Compose,
        dashboard_class = options.dashboard_class or Dashboard,
        detail_class = options.detail_class or DreamDetail,
        list_class = options.list_class or DreamList,
    }, self)
end

function Controller:showError(text)
    self.ui_manager:show(self.info_message:new { text = text })
end

function Controller:refresh()
    if self.dashboard then
        local ok = pcall(self.dashboard.refresh, self.dashboard)
        if not ok then
            self.dashboard = nil
        end
    end
    if self.list then
        local ok = pcall(self.list.refresh, self.list)
        if not ok then
            self.list = nil
        end
    end
end

function Controller:showDashboard()
    if not self.dashboard then
        self.dashboard = self.dashboard_class:new {
            dreams = self.dreams,
            on_record = function() self:showCompose() end,
            on_open = function(id) self:showDetail(id) end,
            on_hold = function(id) self:showDreamActions(id) end,
            on_all = function() self:showList() end,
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

function Controller:showList()
    if not self.list then
        self.list = self.list_class:new {
            dreams = self.dreams,
            on_record = function() self:showCompose() end,
            on_open = function(id) self:showDetail(id) end,
            on_hold = function(id) self:showDreamActions(id) end,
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

function Controller:showCompose(dream)
    if self.compose and self.compose.dialog then
        return self.compose.dialog
    end

    local editing = dream ~= nil
    self.compose = self.compose_class:new {
        dreams = self.dreams,
        dream = dream,
        on_closed = function()
            self.compose = nil
        end,
        on_saved = function(saved)
            self:refresh()
            if editing then
                self:showDetail(saved.id)
            end
        end,
    }
    return self.compose:show()
end

function Controller:editDream(id)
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
    self:showCompose(dream)
end

function Controller:showDetail(id)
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
        end,
    }
    return self.detail:show()
end

function Controller:closeActions()
    if self.actions_dialog then
        self.ui_manager:close(self.actions_dialog)
        self.actions_dialog = nil
    end
end

function Controller:showDreamActions(id)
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
            {
                {
                    text = _("Edit"),
                    callback = function()
                        self:closeActions()
                        self:editDream(id)
                    end,
                },
            },
            {
                {
                    text = _("Delete"),
                    callback = function()
                        self:closeActions()
                        self:confirmDelete(id)
                    end,
                },
            },
        },
        tap_close_callback = function()
            self.actions_dialog = nil
        end,
    }
    self.actions_dialog = dialog
    self.ui_manager:show(dialog)
end

function Controller:confirmDelete(id)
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
            self.ui_manager:show(self.notification:new {
                text = _("Dream deleted."),
            })
        end,
    })
end

return Controller
