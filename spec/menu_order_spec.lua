local source = debug.getinfo(1, "S").source:sub(2)
dofile(source:match("^(.*)/[^/]+$") .. "/support.lua")

local MenuOrder = require("integration/menu_order")

describe("Dream Diary menu order", function()
    it("pins Dream Diary after BookOrbit when available", function()
        local tools = { "read_timer", "calibre", "bookorbit", "statistics", "more_tools" }
        MenuOrder.pin(tools)
        assert.are.same(
            { "read_timer", "calibre", "bookorbit", "dreamdiary", "statistics", "more_tools" },
            tools
        )
    end)

    it("pins Dream Diary after Calibre without BookOrbit", function()
        local tools = { "read_timer", "calibre", "statistics", "more_tools" }
        MenuOrder.pin(tools)
        assert.are.same(
            { "read_timer", "calibre", "dreamdiary", "statistics", "more_tools" },
            tools
        )
    end)

    it("keeps a single Dream Diary entry across repeated installs", function()
        local tools = { "calibre", "dreamdiary", "bookorbit", "dreamdiary", "more_tools" }
        MenuOrder.pin(tools)
        MenuOrder.pin(tools)
        assert.are.same({ "calibre", "bookorbit", "dreamdiary", "more_tools" }, tools)
    end)

    it("stays directly above More tools when no preferred anchor exists", function()
        local tools = { "statistics", "more_tools" }
        MenuOrder.pin(tools)
        assert.are.same({ "statistics", "dreamdiary", "more_tools" }, tools)
    end)
end)
