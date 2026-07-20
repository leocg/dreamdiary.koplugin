local _ = require("i18n")

local Presentation = require("ui/presentation")

local Dashboard = {}
Dashboard.__index = Dashboard

function Dashboard:new(options)
    options = options or {}
    assert(options.dreams, "dreams is required")

    return setmetatable({
        dreams = options.dreams,
        on_record = options.on_record,
        on_open = options.on_open,
        on_hold = options.on_hold,
        on_all = options.on_all,
        on_unlock = options.on_unlock,
        on_settings = options.on_settings,
        on_closed = options.on_closed,
        history_locked = options.history_locked,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        menu_class = options.menu_class or require("ui/widget/menu"),
    }, self)
end

function Dashboard:buildItems()
    local items = {
        {
            text = "+ " .. _("Record a dream"),
            bold = true,
            separator = true,
            callback = self.on_record,
        },
    }

    if self.history_locked and self.history_locked() then
        table.insert(items, {
            text = _("Unlock dream history"),
            separator = true,
            callback = self.on_unlock,
        })
        table.insert(items, {
            text = _("Settings"),
            callback = self.on_settings,
        })
        return items
    end

    local recent = self.dreams:list({ limit = 5, offset = 0, preview_length = 120 })
    local total = self.dreams:count()

    if #recent == 0 then
        table.insert(items, {
            text = _("No dreams recorded yet. Write down whatever you remember."),
            dim = true,
            select_enabled = false,
        })
        table.insert(items, {
            text = _("Settings"),
            separator = true,
            callback = self.on_settings,
        })
        return items
    end

    table.insert(items, {
        text = _("Recent dreams"),
        bold = true,
        dim = true,
        select_enabled = false,
    })
    for _, dream in ipairs(recent) do
        local dream_id = dream.id
        table.insert(items, {
            text = Presentation.summary(dream),
            mandatory = Presentation.dateTime(dream),
            dream_id = dream_id,
            callback = function()
                if self.on_open then
                    self.on_open(dream_id)
                end
            end,
            hold_callback = function()
                if self.on_hold then
                    self.on_hold(dream_id)
                end
            end,
        })
    end
    table.insert(items, {
        text = _("All dreams"),
        mandatory = tostring(total),
        separator = true,
        callback = self.on_all,
    })
    table.insert(items, {
        text = _("Settings"),
        callback = self.on_settings,
    })
    return items
end

function Dashboard:show()
    if self.menu then
        self:refresh()
        return self.menu
    end

    local menu
    menu = self.menu_class:new {
        title = _("Dream Diary"),
        covers_fullscreen = true,
        is_borderless = true,
        is_popout = false,
        item_table = self:buildItems(),
        onMenuHold = function(_, item)
            if item and item.hold_callback then
                item.hold_callback()
            end
            return true
        end,
        onClose = function()
            self.ui_manager:close(menu)
            self.menu = nil
            if self.on_closed then self.on_closed() end
            return true
        end,
        onCloseAllMenus = function()
            self.ui_manager:close(menu)
            self.menu = nil
            if self.on_closed then self.on_closed() end
            return true
        end,
    }
    self.menu = menu
    self.ui_manager:show(menu)
    return menu
end

function Dashboard:refresh()
    if self.menu then
        self.menu:switchItemTable(_("Dream Diary"), self:buildItems())
    end
end

return Dashboard
