local _ = require("i18n")

local Presentation = require("ui/presentation")

local DreamList = {}
DreamList.__index = DreamList

function DreamList:new(options)
    options = options or {}
    assert(options.dreams, "dreams is required")

    return setmetatable({
        dreams = options.dreams,
        on_record = options.on_record,
        on_open = options.on_open,
        on_hold = options.on_hold,
        on_closed = options.on_closed,
        batch_size = options.batch_size or 100,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        menu_class = options.menu_class or require("ui/widget/menu"),
    }, self)
end

function DreamList:loadSummaries()
    local total = self.dreams:count()
    local summaries = {}
    local offset = 0
    while offset < total do
        local batch = self.dreams:list({
            limit = self.batch_size,
            offset = offset,
            preview_length = 160,
        })
        for _, dream in ipairs(batch) do
            table.insert(summaries, dream)
        end
        if #batch == 0 then
            break
        end
        offset = offset + #batch
    end
    return summaries, total
end

function DreamList:buildItems()
    local summaries, total = self:loadSummaries()
    local items = {
        {
            text = "+ " .. _("Record a dream"),
            bold = true,
            separator = true,
            callback = self.on_record,
        },
    }

    if total == 0 then
        table.insert(items, {
            text = _("No dreams recorded yet. Write down whatever you remember."),
            dim = true,
            select_enabled = false,
        })
        return items
    end

    for _, dream in ipairs(summaries) do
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
    return items
end

function DreamList:show()
    if self.menu then
        self:refresh()
        return self.menu
    end

    local menu
    menu = self.menu_class:new {
        title = _("All dreams"),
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

function DreamList:refresh()
    if not self.menu then
        return
    end

    local page = self.menu.page or 1
    self.menu:switchItemTable(_("All dreams"), self:buildItems())
    if page > 1 then
        self.menu:onGotoPage(math.min(page, self.menu.page_num))
    end
end

return DreamList
