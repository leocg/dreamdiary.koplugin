local source = debug.getinfo(1, "S").source:sub(2)
dofile(source:match("^(.*)/[^/]+$") .. "/support.lua")

local Compose = require("ui/compose")
local DispatcherIntegration = require("integration/dispatcher")

local function widgetClass(kind)
    return {
        new = function(_, options)
            options.kind = kind
            return options
        end,
    }
end

local function harness(dreams, options)
    options = options or {}
    local shown = {}
    local closed = {}
    local ui_manager = {
        show = function(_, widget)
            table.insert(shown, widget)
        end,
        close = function(_, widget)
            table.insert(closed, widget)
        end,
    }
    local input_dialog = {
        new = function(_, options)
            local dialog = {
                kind = "input",
                options = options,
                text = options.input,
                keyboard_shown = false,
            }
            local buttons = {}
            for _, row in ipairs(options.buttons or {}) do
                for _, definition in ipairs(row) do
                    if definition.id then
                        buttons[definition.id] = {
                            text = definition.text,
                            width = 400,
                            setText = function(self, text, width)
                                self.text = text
                                self.set_width = width
                            end,
                            refresh = function(self) self.refreshed = true end,
                        }
                    end
                end
            end
            dialog.button_table = {
                getButtonById = function(_, id) return buttons[id] end,
            }
            function dialog:getInputText()
                return self.text
            end
            function dialog:onShowKeyboard()
                self.keyboard_shown = true
            end
            function dialog:reinit()
                self.reinitialized = true
            end
            return dialog
        end,
    }
    local compose = Compose:new({
        dreams = dreams,
        settings = options.settings,
        dream = options.dream,
        on_saved = options.on_saved,
        on_closed = options.on_closed,
        ui_manager = ui_manager,
        input_dialog = input_dialog,
        button_dialog = options.button_dialog or widgetClass("button"),
        date_time_widget = options.date_time_widget or widgetClass("date"),
        confirm_box = widgetClass("confirm"),
        info_message = widgetClass("info"),
        notification = widgetClass("notification"),
    })
    return compose, shown, closed
end

describe("Dream capture", function()
    it("opens a fullscreen multiline editor with the keyboard ready", function()
        local compose, shown = harness({ create = function() end })
        local dialog = compose:show()

        assert.are.equal(dialog, shown[1])
        assert.is_true(dialog.keyboard_shown)
        assert.is_true(dialog.options.fullscreen)
        assert.is_true(dialog.options.condensed)
        assert.is_true(dialog.options.allow_newline)
        assert.are.equal("dream_date", dialog.options.buttons[1][1].id)
        assert.are.equal("close", dialog.options.buttons[2][1].id)
        assert.are.equal("save", dialog.options.buttons[2][2].id)
    end)

    it("adds Title and Mood only when their preferences are enabled", function()
        local received
        local settings = {
            get = function(_, key)
                return key == "title_enabled" or key == "mood_enabled"
            end,
        }
        local compose = harness({
            create = function(_, input)
                received = input
                return { id = 12, body = input.body, title = input.title, mood = input.mood }
            end,
        }, { settings = settings })
        compose.title = "Casa azul"
        compose.mood = "calm"
        local dialog = compose:show()
        dialog.text = "Eu caminhava pela casa."

        assert.are.equal("dream_title", dialog.options.buttons[1][1].id)
        assert.are.equal("dream_mood", dialog.options.buttons[2][1].id)
        assert.are.equal("dream_date", dialog.options.buttons[3][1].id)
        assert.is_true(dialog.keyboard_shown)
        assert.is_true(compose:save())
        assert.are.equal("Casa azul", received.title)
        assert.are.equal("calm", received.mood)
    end)

    it("updates Title and Mood labels immediately after their pickers close", function()
        local settings = {
            get = function(_, key)
                return key == "title_enabled" or key == "mood_enabled"
            end,
        }
        local compose, shown = harness({ create = function() end }, { settings = settings })
        local dialog = compose:show()

        dialog.options.buttons[1][1].callback()
        local title_dialog = shown[2]
        title_dialog.text = "Casa azul"
        title_dialog.options.buttons[1][2].callback()
        local title_button = dialog.button_table:getButtonById("dream_title")
        assert.matches("Casa azul", title_button.text)
        assert.are.equal(400, title_button.set_width)
        assert.is_true(title_button.refreshed)

        dialog.options.buttons[2][1].callback()
        local mood_dialog = shown[3]
        mood_dialog.buttons[3][1].callback()
        local mood_button = dialog.button_table:getButtonById("dream_mood")
        assert.matches("Calm", mood_button.text)
        assert.are.equal(400, mood_button.set_width)
        assert.is_true(mood_button.refreshed)
    end)

    it("saves Unicode text, closes the editor, and gives short feedback", function()
        local received
        local compose, shown, closed = harness({
            create = function(_, input)
                received = input
                return { id = 7, body = input.body }
            end,
        })
        local dialog = compose:show()
        dialog.text = "Eu voava sobre o Pelourinho. 🌙\nDepois acordei."

        assert.is_true(compose:save())
        assert.are.equal(dialog.text, received.body)
        assert.are.equal(dialog, closed[1])
        assert.are.equal("notification", shown[2].kind)
        assert.are.equal("Dream saved.", shown[2].text)
        assert.is_nil(compose.dialog)
    end)

    it("keeps the editor and draft open after body validation fails", function()
        local compose, shown, closed = harness({
            create = function()
                return nil, "body_required"
            end,
        })
        local dialog = compose:show()
        dialog.text = "  \n"

        assert.is_false(compose:save())
        assert.are.equal(dialog, compose.dialog)
        assert.are.equal("  \n", dialog.text)
        assert.are.equal(0, #closed)
        assert.are.equal("info", shown[2].kind)
        assert.matches("before saving", shown[2].text)
    end)

    it("keeps the editor and draft open after an unexpected storage failure", function()
        local compose, shown, closed = harness({
            create = function()
                error("simulated disk failure")
            end,
        })
        local dialog = compose:show()
        dialog.text = "Não perder este rascunho"

        assert.is_false(compose:save())
        assert.are.equal(dialog, compose.dialog)
        assert.are.equal("Não perder este rascunho", dialog.text)
        assert.are.equal(0, #closed)
        assert.are.equal("info", shown[2].kind)
        assert.matches("text is still here", shown[2].text)
    end)

    it("closes an empty editor without asking for confirmation", function()
        local compose, shown, closed = harness({ create = function() end })
        local dialog = compose:show()
        dialog.text = " \n\t"

        compose:cancel()
        assert.are.equal(dialog, closed[1])
        assert.are.equal(1, #shown)
        assert.is_nil(compose.dialog)
    end)

    it("protects a non-empty draft from accidental discard", function()
        local compose, shown, closed = harness({ create = function() end })
        local dialog = compose:show()
        dialog.text = "Ainda estou lembrando"

        compose:cancel()
        local confirm = shown[2]
        assert.are.equal("confirm", confirm.kind)
        assert.is_false(confirm.dismissable)
        assert.are.equal(0, #closed)
        assert.are.equal(dialog, compose.dialog)

        confirm.ok_callback()
        assert.are.equal(dialog, closed[1])
        assert.is_nil(compose.dialog)
    end)

    it("updates an existing dream and reopens its detail through the callback", function()
        local received_id
        local received_changes
        local callback_dream
        local compose, shown, closed = harness({
            update = function(_, id, changes)
                received_id = id
                received_changes = changes
                return { id = id, dream_date = changes.dream_date, body = changes.body }
            end,
        }, {
            dream = { id = 9, dream_date = "2026-07-20", body = "Original" },
            on_saved = function(dream) callback_dream = dream end,
        })
        local dialog = compose:show()
        dialog.text = "Revisto"

        assert.is_true(compose:save())
        assert.are.equal(9, received_id)
        assert.are.equal("Revisto", received_changes.body)
        assert.are.equal("2026-07-20", received_changes.dream_date)
        assert.are.equal(9, callback_dream.id)
        assert.are.equal(dialog, closed[1])
        assert.are.equal("Dream updated.", shown[2].text)
    end)

    it("closes an unchanged edit directly but confirms modified edits", function()
        local dream = { id = 9, dream_date = "2026-07-20", body = "Original" }
        local compose, shown, closed = harness({ update = function() end }, { dream = dream })
        local dialog = compose:show()

        compose:cancel()
        assert.are.equal(dialog, closed[1])
        assert.are.equal(1, #shown)

        compose, shown, closed = harness({ update = function() end }, { dream = dream })
        dialog = compose:show()
        dialog.text = "Alterado"
        compose:cancel()
        assert.are.equal("confirm", shown[2].kind)
        assert.are.equal("Discard changes", shown[2].ok_text)
        assert.are.equal(0, #closed)
    end)

    it("changes the effective date with KOReader's native date picker", function()
        local date_options
        local date_time_widget = {
            new = function(_, options)
                date_options = options
                return options
            end,
        }
        local compose, shown = harness({ create = function() end }, {
            date_time_widget = date_time_widget,
        })
        local dialog = compose:show()
        compose.dream_date = "2026-07-20"

        compose:showDatePicker()
        assert.are.equal(date_options, shown[2])
        date_options.callback({ year = 2026, month = 7, day = 18 })

        assert.are.equal("2026-07-18", compose.dream_date)
        assert.is_true(compose.date_changed)
        assert.matches("2026%-07%-18", dialog.description)
        assert.is_true(dialog.reinitialized)
    end)
end)

describe("Dream capture Dispatcher action", function()
    it("registers distinct dashboard and add-new actions for gestures and launchers", function()
        local registered = {}
        local dispatcher = {
            registerAction = function(_, action_id, options)
                registered[action_id] = options
            end,
        }

        DispatcherIntegration.register(dispatcher)

        local dashboard = registered.dreamdiary_open_dashboard
        assert.are.equal("DreamDiaryOpenDashboard", dashboard.event)
        assert.are.equal("none", dashboard.category)
        assert.is_true(dashboard.general)
        assert.are.equal("Dream Diary: Dashboard", dashboard.title)

        local add_new = registered.dreamdiary_record_dream
        assert.are.equal("DreamDiaryRecordDream", add_new.event)
        assert.are.equal("none", add_new.category)
        assert.is_true(add_new.general)
        assert.are.equal("Dream Diary: Add new", add_new.title)
    end)
end)
