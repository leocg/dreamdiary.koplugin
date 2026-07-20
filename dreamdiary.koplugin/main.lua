local DataStorage = require("datastorage")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("gettext")

local Database = require("storage/database")
local Dream = require("core/dream")
local MenuOrder = require("integration/menu_order")

local DreamDiary = WidgetContainer:extend {
    name = "dreamdiary",
    is_doc_only = false,
}

function DreamDiary:init()
    MenuOrder.install()

    local ok, repository_or_error = pcall(Database.new, Database, {
        path = DataStorage:getDataDir() .. "/dreamdiary.sqlite3",
    })
    if ok then
        self.repository = repository_or_error
        self.dreams = Dream:new({ repository = self.repository })
    else
        self.storage_error = repository_or_error
        logger.err("DreamDiary: failed to initialize storage:", repository_or_error)
    end

    self.ui.menu:registerToMainMenu(self)
end

function DreamDiary:showDevelopmentNotice()
    UIManager:show(InfoMessage:new {
        text = self.storage_error and _([[Dream Diary could not initialize local storage.

Restart KOReader and check the log for details.]]) or _([[Dream storage is ready.

Dream capture will be added in DD-P03.]]),
    })
end

function DreamDiary:addToMainMenu(menu_items)
    menu_items.dreamdiary = {
        text = _("Dream Diary"),
        sorting_hint = "tools",
        callback = function()
            self:showDevelopmentNotice()
        end,
    }
end

return DreamDiary
