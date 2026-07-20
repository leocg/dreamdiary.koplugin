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

local function harness(dreams)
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
            function dialog:getInputText()
                return self.text
            end
            function dialog:onShowKeyboard()
                self.keyboard_shown = true
            end
            return dialog
        end,
    }
    local compose = Compose:new({
        dreams = dreams,
        ui_manager = ui_manager,
        input_dialog = input_dialog,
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
        assert.are.equal("close", dialog.options.buttons[1][1].id)
        assert.are.equal("save", dialog.options.buttons[1][2].id)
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
end)

describe("Dream capture Dispatcher action", function()
    it("registers a stable general action for gestures and launchers", function()
        local registered
        local dispatcher = {
            registerAction = function(_, action_id, options)
                registered = { action_id = action_id, options = options }
            end,
        }

        DispatcherIntegration.register(dispatcher)

        assert.are.equal("dreamdiary_record_dream", registered.action_id)
        assert.are.equal("DreamDiaryRecordDream", registered.options.event)
        assert.are.equal("none", registered.options.category)
        assert.is_true(registered.options.general)
        assert.matches("Record a dream", registered.options.title)
    end)
end)
