local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")

local DreamDiary = WidgetContainer:extend {
    name = "dreamdiary",
    is_doc_only = false,
}

function DreamDiary:init()
    self.ui.menu:registerToMainMenu(self)
end

function DreamDiary:showDevelopmentNotice()
    UIManager:show(InfoMessage:new {
        text = _([[Dream Diary is installed.

Dream capture will be added in the next development phase.]]),
    })
end

function DreamDiary:addToMainMenu(menu_items)
    menu_items.dream_diary = {
        text = _("Dream Diary"),
        sorting_hint = "more_tools",
        callback = function()
            self:showDevelopmentNotice()
        end,
    }
end

return DreamDiary
