local DataStorage = require("datastorage")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("gettext")

local Database = require("storage/database")
local Dream = require("core/dream")
local DispatcherIntegration = require("integration/dispatcher")
local MenuOrder = require("integration/menu_order")
local Controller = require("ui/controller")

local DreamDiary = WidgetContainer:extend {
    name = "dreamdiary",
    is_doc_only = false,
}

function DreamDiary:init()
    MenuOrder.install()
    self:onDispatcherRegisterActions()

    local ok, repository_or_error = pcall(Database.new, Database, {
        path = DataStorage:getDataDir() .. "/dreamdiary.sqlite3",
    })
    if ok then
        self.repository = repository_or_error
        self.dreams = Dream:new({ repository = self.repository })
        self.controller = Controller:new({ dreams = self.dreams })
    else
        self.storage_error = repository_or_error
        logger.err("DreamDiary: failed to initialize storage:", repository_or_error)
    end

    self.ui.menu:registerToMainMenu(self)
end

function DreamDiary:showDevelopmentNotice()
    UIManager:show(InfoMessage:new {
        text = _([[Dream Diary could not initialize local storage.

Restart KOReader and check the log for details.]]),
    })
end

function DreamDiary:onDispatcherRegisterActions()
    DispatcherIntegration.register()
end

function DreamDiary:showCompose()
    if self.storage_error or not self.controller then
        self:showDevelopmentNotice()
        return false
    end
    self.controller:showCompose()
    return true
end

function DreamDiary:showDashboard()
    if self.storage_error or not self.controller then
        self:showDevelopmentNotice()
        return false
    end
    self.controller:showDashboard()
    return true
end

function DreamDiary:onDreamDiaryRecordDream()
    self:showCompose()
    return true
end

function DreamDiary:onDreamDiaryOpenDashboard()
    self:showDashboard()
    return true
end

function DreamDiary:addToMainMenu(menu_items)
    menu_items.dreamdiary = {
        text = _("Dream Diary"),
        sorting_hint = "tools",
        callback = function()
            self:showDashboard()
        end,
    }
end

return DreamDiary
