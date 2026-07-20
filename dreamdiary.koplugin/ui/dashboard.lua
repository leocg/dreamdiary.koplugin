local _ = require("gettext")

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
        ui_manager = options.ui_manager or require("ui/uimanager"),
        menu_class = options.menu_class or require("ui/widget/menu"),
    }, self)
end

function Dashboard:buildItems()
    local recent = self.dreams:list({ limit = 5, offset = 0, preview_length = 120 })
    local total = self.dreams:count()
    local items = {
        {
            text = "+ " .. _("Record a dream"),
            bold = true,
            separator = true,
            callback = self.on_record,
        },
    }

    if #recent == 0 then
        table.insert(items, {
            text = _("No dreams recorded yet. Write down whatever you remember."),
            dim = true,
            select_enabled = false,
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
            return true
        end,
        onCloseAllMenus = function()
            self.ui_manager:close(menu)
            self.menu = nil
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
