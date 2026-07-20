local DataStorage = require("datastorage")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("i18n")

local Database = require("storage/database")
local Dream = require("core/dream")
local Access = require("security/access")
local DispatcherIntegration = require("integration/dispatcher")
local MenuOrder = require("integration/menu_order")
local Pin = require("security/pin")
local Settings = require("storage/settings")
local Throttle = require("security/throttle")
local Controller = require("ui/controller")

local DreamDiary = WidgetContainer:extend {
    name = "dreamdiary",
    is_doc_only = false,
}

function DreamDiary:init()
    MenuOrder.install()

    local ok, initialization_error = pcall(function()
        self.repository = Database:new {
            path = DataStorage:getDataDir() .. "/dreamdiary.sqlite3",
        }
        self.settings = Settings:new {
            path = DataStorage:getDataDir() .. "/dreamdiary_settings.lua",
        }
        _:init { path = self.path, settings = self.settings }

        self.pin = Pin:new()
        self.throttle = Throttle:new { settings = self.settings }
        self.access = Access:new {
            settings = self.settings,
            pin = self.pin,
            throttle = self.throttle,
        }
        self.dreams = Dream:new({
            repository = self.repository,
            settings = self.settings,
        })
        self.controller = Controller:new({
            dreams = self.dreams,
            settings = self.settings,
            access = self.access,
            pin = self.pin,
            i18n = _,
        })
    end)
    if not ok then
        self.storage_error = initialization_error
        logger.err("DreamDiary: failed to initialize:", initialization_error)
    end

    self:onDispatcherRegisterActions()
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

function DreamDiary:onSuspend()
    if self.controller then
        self.controller:onSuspend()
    end
end

function DreamDiary:onResume()
    if self.controller then
        self.controller:onResume()
    end
end

function DreamDiary:onCloseWidget()
    if self.access then
        self.access:lock()
    end
    if self.settings then
        self.settings:close()
    end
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
