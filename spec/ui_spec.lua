local source = debug.getinfo(1, "S").source:sub(2)
dofile(source:match("^(.*)/[^/]+$") .. "/support.lua")

local Controller = require("ui/controller")
local Dashboard = require("ui/dashboard")
local DreamDetail = require("ui/dream_detail")
local DreamList = require("ui/dream_list")
local Presentation = require("ui/presentation")

local function widgetClass(kind)
    return {
        new = function(_, options)
            options.kind = kind
            return options
        end,
    }
end

local function fakeMenuClass()
    return {
        new = function(_, options)
            options.page = 1
            options.page_num = 1
            function options:switchItemTable(title, items)
                self.title = title
                self.item_table = items
                self.page = 1
                self.page_num = math.max(1, math.ceil(#items / 10))
            end
            function options:onGotoPage(page)
                self.page = page
            end
            return options
        end,
    }
end

local function fakeUIManager()
    local shown = {}
    local closed = {}
    return {
        show = function(_, widget) table.insert(shown, widget) end,
        close = function(_, widget) table.insert(closed, widget) end,
    }, shown, closed
end

local function summary(id, body, attributes)
    attributes = attributes or {}
    return {
        id = id,
        dream_date = attributes.dream_date or "2026-07-20",
        recorded_at = attributes.recorded_at or os.time({
            year = 2026, month = 7, day = 20, hour = 6, min = id % 60, sec = 0,
        }),
        title = attributes.title,
        body = body,
        body_preview = body,
        mood = attributes.mood,
    }
end

describe("Dream presentation", function()
    it("uses title first and body preview as the untitled fallback", function()
        assert.are.equal("A casa", Presentation.summary(summary(1, "Corpo", { title = "  A casa  " })))
        assert.are.equal("Primeira linha Segunda", Presentation.summary(summary(2, "Primeira\nlinha  Segunda")))
    end)

    it("builds an identifiable detail and delete prompt", function()
        local dream = summary(3, "Eu caminhava pela praia", { mood = "calm" })
        assert.matches("Dream date:", Presentation.detailText(dream))
        assert.matches("Mood: Calm", Presentation.detailText(dream))
        assert.matches("Eu caminhava pela praia", Presentation.detailText(dream))
        assert.matches("2026%-07%-20", Presentation.deletePrompt(dream))
        assert.matches("Eu caminhava", Presentation.deletePrompt(dream))
    end)
end)

describe("Dream Diary dashboard", function()
    it("makes capture dominant and teaches the empty state", function()
        local dashboard = Dashboard:new({
            dreams = {
                list = function() return {} end,
                count = function() return 0 end,
            },
            ui_manager = fakeUIManager(),
            menu_class = fakeMenuClass(),
        })
        local items = dashboard:buildItems()

        assert.matches("Record a dream", items[1].text)
        assert.is_true(items[1].bold)
        assert.matches("No dreams recorded yet", items[2].text)
        assert.is_false(items[2].select_enabled)
        assert.matches("Settings", items[3].text)
        assert.are.equal(3, #items)
    end)

    it("shows the five most recent dreams and opens the correct record", function()
        local opened
        local held
        local recent = {
            summary(5, "Cinco"), summary(4, "Quatro"), summary(3, "Três"),
            summary(2, "Dois"), summary(1, "Um"),
        }
        local dashboard = Dashboard:new({
            dreams = {
                list = function(_, options)
                    assert.are.equal(5, options.limit)
                    return recent
                end,
                count = function() return 12 end,
            },
            on_open = function(id) opened = id end,
            on_hold = function(id) held = id end,
            ui_manager = fakeUIManager(),
            menu_class = fakeMenuClass(),
        })
        local menu = dashboard:show()
        local items = menu.item_table

        items[3].callback()
        assert.are.equal(5, opened)
        menu.onMenuHold(menu, items[3])
        assert.are.equal(5, held)
        items[7].callback()
        assert.are.equal(1, opened)
        assert.are.equal("12", items[8].mandatory)
    end)
end)

describe("Dream list", function()
    it("loads only summaries in bounded batches and preserves callback ids", function()
        local all = {}
        for id = 205, 1, -1 do
            table.insert(all, summary(id, "Sonho " .. id))
        end
        local calls = {}
        local opened
        local dreams = {
            count = function() return #all end,
            list = function(_, options)
                table.insert(calls, options)
                local batch = {}
                for index = options.offset + 1, math.min(options.offset + options.limit, #all) do
                    table.insert(batch, all[index])
                end
                return batch
            end,
        }
        local list = DreamList:new({
            dreams = dreams,
            batch_size = 100,
            on_open = function(id) opened = id end,
            ui_manager = fakeUIManager(),
            menu_class = fakeMenuClass(),
        })
        local items = list:buildItems()

        assert.are.same({ 0, 100, 200 }, { calls[1].offset, calls[2].offset, calls[3].offset })
        assert.are.equal(206, #items)
        items[2].callback()
        assert.are.equal(205, opened)
        items[#items].callback()
        assert.are.equal(1, opened)
        assert.are.equal(160, calls[1].preview_length)
    end)

    it("routes long press to edit and delete actions", function()
        local held
        local ui_manager = fakeUIManager()
        local list = DreamList:new({
            dreams = {
                count = function() return 1 end,
                list = function() return { summary(8, "Oito") } end,
            },
            on_hold = function(id) held = id end,
            ui_manager = ui_manager,
            menu_class = fakeMenuClass(),
        })
        local menu = list:show()
        menu.onMenuHold(menu, menu.item_table[2])
        assert.are.equal(8, held)
        assert.is_function(menu.item_table[2].hold_callback)
    end)
end)

describe("Dream detail", function()
    it("shows the complete body with large text actions", function()
        local edited
        local deleted
        local ui_manager, shown = fakeUIManager()
        local detail = DreamDetail:new({
            dream = summary(6, "Um relato completo"),
            on_edit = function(id) edited = id end,
            on_delete = function(id) deleted = id end,
            ui_manager = ui_manager,
            text_viewer = widgetClass("detail"),
        })
        local viewer = detail:show()

        assert.are.equal(viewer, shown[1])
        assert.matches("Um relato completo", viewer.text)
        viewer.buttons_table[1][1].callback()
        viewer.buttons_table[1][2].callback()
        assert.are.equal(6, edited)
        assert.are.equal(6, deleted)
    end)
end)

describe("Dream Diary UI controller", function()
    it("deletes only after confirmation and refreshes active surfaces", function()
        local dream = summary(11, "Apagar depois de confirmar")
        local deleted_id
        local dashboard_instance
        local detail_instance
        local dashboard_class = {
            new = function(_, options)
                dashboard_instance = options
                dashboard_instance.refresh_count = 0
                function dashboard_instance:show() return self end
                function dashboard_instance:refresh() self.refresh_count = self.refresh_count + 1 end
                return dashboard_instance
            end,
        }
        local detail_class = {
            new = function(_, options)
                detail_instance = options
                function detail_instance:show() return self end
                function detail_instance:close()
                    self.closed = true
                    self.on_close()
                end
                return detail_instance
            end,
        }
        local ui_manager, shown = fakeUIManager()
        local controller = Controller:new({
            dreams = {
                get = function() return dream end,
                delete = function(_, id) deleted_id = id return true end,
            },
            ui_manager = ui_manager,
            info_message = widgetClass("info"),
            notification = widgetClass("notification"),
            confirm_box = widgetClass("confirm"),
            button_dialog = widgetClass("actions"),
            settings = {
                get = function(_, key)
                    if key == "pin_mode" then return "off" end
                    return false
                end,
            },
            access = {
                isUnlocked = function() return true end,
                isHistoryLocked = function() return false end,
                lock = function() end,
                requires = function() return false end,
            },
            pin = {},
            pin_dialog = { unlock = function() end },
            dashboard_class = dashboard_class,
            detail_class = detail_class,
            list_class = {},
            compose_class = {},
        })

        controller:showDashboard()
        controller:showDetail(11)
        controller:confirmDelete(11)
        local confirm = shown[#shown]
        assert.are.equal("confirm", confirm.kind)
        assert.is_nil(deleted_id)

        confirm.ok_callback()
        assert.are.equal(11, deleted_id)
        assert.is_true(detail_instance.closed)
        assert.are.equal(1, dashboard_instance.refresh_count)
        assert.are.equal("notification", shown[#shown].kind)
    end)
end)
