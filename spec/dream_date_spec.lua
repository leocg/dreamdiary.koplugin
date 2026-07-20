local source = debug.getinfo(1, "S").source:sub(2)
local Support = dofile(source:match("^(.*)/[^/]+$") .. "/support.lua")

local DreamDate = require("core/dream_date")
local Validation = require("core/validation")

describe("DreamDate", function()
    it("uses 18:00 as the default night boundary", function()
        assert.are.equal(1080, DreamDate.parseNightStart())
        assert.are.equal(1080, DreamDate.parseNightStart("18:00"))
    end)

    it("assigns evening wake-date records to the following day", function()
        local date, basis = DreamDate.calculate(
            Support.timestamp(2026, 7, 10, 23, 15),
            "wake_date"
        )
        assert.are.equal("2026-07-11", date)
        assert.are.equal("wake_date", basis)
    end)

    it("keeps morning wake-date records on the current day", function()
        local date = DreamDate.calculate(
            Support.timestamp(2026, 7, 11, 6, 0),
            "wake_date"
        )
        assert.are.equal("2026-07-11", date)
    end)

    it("assigns after-midnight sleep-date records to the previous day", function()
        local date = DreamDate.calculate(
            Support.timestamp(2026, 7, 11, 2, 30),
            "sleep_date"
        )
        assert.are.equal("2026-07-10", date)
    end)

    it("keeps evening sleep-date records on the current day", function()
        local date = DreamDate.calculate(
            Support.timestamp(2026, 7, 10, 22, 0),
            "sleep_date"
        )
        assert.are.equal("2026-07-10", date)
    end)

    it("uses the civil date in record-date mode", function()
        local date = DreamDate.calculate(
            Support.timestamp(2026, 7, 10, 23, 59),
            "record_date"
        )
        assert.are.equal("2026-07-10", date)
    end)

    it("supports a custom night boundary", function()
        local before = DreamDate.calculate(
            Support.timestamp(2026, 7, 10, 19, 59),
            "wake_date",
            "20:00"
        )
        local at_boundary = DreamDate.calculate(
            Support.timestamp(2026, 7, 10, 20, 0),
            "wake_date",
            "20:00"
        )
        assert.are.equal("2026-07-10", before)
        assert.are.equal("2026-07-11", at_boundary)
    end)

    it("rejects invalid modes and night boundaries", function()
        local _, mode_error = DreamDate.calculate(0, "unknown")
        local _, boundary_error = DreamDate.calculate(0, "wake_date", "25:00")
        assert.are.equal("invalid_date_mode", mode_error)
        assert.are.equal("invalid_night_start", boundary_error)
    end)
end)

describe("Validation", function()
    it("accepts Unicode bodies without stripping their content", function()
        local body = "Eu voava sobre o Pelourinho. 🌙\nLembro do céu azul."
        assert.are.equal(body, Validation.body(body))
    end)

    it("rejects an empty dream body", function()
        local _, error_code = Validation.body("  \n\t")
        assert.are.equal("body_required", error_code)
    end)

    it("validates real calendar dates", function()
        assert.are.equal("2028-02-29", Validation.dreamDate("2028-02-29"))
        local _, error_code = Validation.dreamDate("2026-02-30")
        assert.are.equal("invalid_dream_date", error_code)
    end)
end)
