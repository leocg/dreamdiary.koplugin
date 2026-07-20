local source = debug.getinfo(1, "S").source:sub(2)
local Support = dofile(source:match("^(.*)/[^/]+$") .. "/support.lua")

local Access = require("security/access")
local Dashboard = require("ui/dashboard")
local Dream = require("core/dream")
local I18n = require("i18n")
local Pin = require("security/pin")
local Settings = require("storage/settings")
local SettingsView = require("ui/settings")
local Throttle = require("security/throttle")

local function backend(initial)
    local store = { data = initial or {}, flush_count = 0 }
    function store:readSetting(key) return self.data[key] end
    function store:saveSetting(key, value) self.data[key] = value return self end
    function store:delSetting(key) self.data[key] = nil return self end
    function store:flush() self.flush_count = self.flush_count + 1 return self end
    return store
end

local function fakeDerive(pass, salt, iterations, length)
    local source_value = pass .. ":" .. salt .. ":" .. tostring(iterations)
    return source_value:rep(math.ceil(length / #source_value)):sub(1, length)
end

local function makeSecurity(initial, clock)
    local settings = Settings:new { backend = backend(initial) }
    local pin = Pin:new {
        derive = fakeDerive,
        random_bytes = function(length) return string.rep("s", length) end,
        iterations = 10,
    }
    local throttle = Throttle:new { settings = settings, clock = clock }
    local access = Access:new { settings = settings, pin = pin, throttle = throttle }
    return settings, pin, throttle, access
end

describe("Dream Diary settings", function()
    it("persists safe defaults and normalizes corrupted choices", function()
        local raw = backend {
            title_enabled = "yes",
            date_mode = "tomorrow",
            night_start = 99999,
            language = "unknown",
            pin_mode = "full",
        }
        local settings = Settings:new { backend = raw }

        assert.is_false(settings:get("title_enabled"))
        assert.are.equal("wake_date", settings:get("date_mode"))
        assert.are.equal(18 * 60, settings:get("night_start"))
        assert.are.equal("automatic", settings:get("language"))
        assert.are.equal("off", settings:get("pin_mode"))
        assert.is_true(raw.flush_count > 0)
    end)

    it("stores capture and date choices separately from dreams", function()
        local raw = backend()
        local settings = Settings:new { backend = raw }
        settings:set("title_enabled", true)
        settings:set("mood_enabled", true)
        settings:set("date_mode", "sleep_date")
        settings:set("night_start", 20 * 60 + 30)

        assert.is_true(raw.data.title_enabled)
        assert.is_true(raw.data.mood_enabled)
        assert.are.equal("sleep_date", raw.data.date_mode)
        assert.are.equal(1230, raw.data.night_start)
    end)

    it("applies changed date preferences only to new records", function()
        local values = { date_mode = "wake_date", night_start = 18 * 60 }
        local settings = { get = function(_, key) return values[key] end }
        local dream = Dream:new {
            repository = { create = function(_, record) return record end },
            settings = settings,
            clock = function() return Support.timestamp(2026, 7, 20, 23, 0) end,
        }

        local first = assert(dream:create { body = "Primeiro" })
        assert.are.equal("2026-07-21", first.dream_date)
        values.date_mode = "record_date"
        local second = assert(dream:create { body = "Segundo" })
        assert.are.equal("2026-07-20", second.dream_date)
    end)
end)

describe("Dream Diary PIN", function()
    it("accepts only 4 to 12 numeric digits and never stores plaintext", function()
        local _, pin = makeSecurity({}, function() return 100 end)
        assert.is_nil(Pin.validate("123"))
        assert.is_nil(Pin.validate("1234x"))
        assert.is_nil(Pin.validate("1234567890123"))
        assert.are.equal("1234", Pin.validate("1234"))

        local record = assert(pin:create("2468"))
        assert.is_nil(record.pin)
        assert.is_nil(record.plaintext)
        assert.are.equal("pbkdf2_hmac_sha1", record.algorithm)
        assert.is_true(pin:verify("2468", record))
        assert.is_false(pin:verify("1357", record))
        for _, value in pairs(record) do
            assert.are_not.equal("2468", tostring(value))
        end
    end)

    it("derives and verifies a PIN with KOReader's crypto wrapper", function()
        local pin = Pin:new { iterations = 10 }
        local record = assert(pin:create("8642"))
        assert.is_true(pin:verify("8642", record))
        assert.is_false(pin:verify("2468", record))
    end)

    it("persists progressive throttling and resets it after a valid PIN", function()
        local now = 100
        local settings, pin, throttle, access = makeSecurity({}, function() return now end)
        settings:setPinRecord(assert(pin:create("2468")))
        settings:set("pin_mode", "history_only")

        assert.is_false(access:unlock("0000"))
        assert.is_false(access:unlock("0000"))
        local ok, error_code, delay = access:unlock("0000")
        assert.is_false(ok)
        assert.are.equal("invalid_pin", error_code)
        assert.are.equal(5, delay)
        assert.are.equal(5, throttle:remaining())

        ok, error_code, delay = access:unlock("2468")
        assert.is_false(ok)
        assert.are.equal("throttled", error_code)
        assert.are.equal(5, delay)

        now = 105
        assert.is_true(access:unlock("2468"))
        assert.are.equal(0, settings:get("pin_failures"))
        assert.are.equal(0, throttle:remaining())
    end)
end)

describe("Dream Diary translations", function()
    after_each(function()
        I18n.reader_settings = nil
        I18n:setLanguage("en")
    end)

    it("loads the isolated Brazilian Portuguese catalog and falls back to English", function()
        local spec_dir = source:match("^(.*)/[^/]+$")
        local project_dir = spec_dir:match("^(.*)/spec$")
        local settings = { get = function() return "pt_BR" end }
        I18n:init { path = project_dir .. "/dreamdiary.koplugin", settings = settings }
        assert.are.equal("Registrar um sonho", I18n("Record a dream"))
        assert.are.equal("Proteção completa", I18n("Full protection"))

        I18n:setLanguage("en")
        assert.are.equal("Record a dream", I18n("Record a dream"))
        assert.are.equal("Full protection", I18n("Full protection"))
    end)

    it("detects KOReader Portuguese in Automatic mode and reloads immediately", function()
        local spec_dir = source:match("^(.*)/[^/]+$")
        local project_dir = spec_dir:match("^(.*)/spec$")
        local reader_settings = {
            readSetting = function(_, key)
                assert.are.equal("language", key)
                return "pt_BR"
            end,
        }
        I18n:init {
            path = project_dir .. "/dreamdiary.koplugin",
            settings = { get = function() return "automatic" end },
            reader_settings = reader_settings,
        }
        assert.are.equal("Configurações", I18n("Settings"))
        I18n:setLanguage("en")
        assert.are.equal("Settings", I18n("Settings"))
        I18n:setLanguage("pt_BR")
        assert.are.equal("Configurações", I18n("Settings"))
    end)
end)

describe("Dream Diary settings UI", function()
    it("builds all PIN choices without shadowing the translator", function()
        local shown
        local view = SettingsView:new {
            settings = { get = function(_, key) return key == "pin_mode" and "off" or false end },
            access = { isConfigured = function() return false end },
            pin = {},
            pin_dialog = {},
            ui_manager = { show = function(_, widget) shown = widget end },
            menu_class = {},
            button_dialog = { new = function(_, options) return options end },
            date_time_widget = {},
            confirm_box = {},
            info_message = {},
        }

        view:choosePinMode()
        assert.is_table(shown)
        assert.matches("No PIN gate", shown.buttons[1][1].text)
        assert.matches("saved dreams are protected", shown.buttons[2][1].text)
        assert.matches("required before recording", shown.buttons[3][1].text)
    end)
end)

describe("Dream Diary access routes", function()
    it("implements Off, History only, and Full protection", function()
        local settings, pin, _, access = makeSecurity({}, function() return 100 end)
        settings:setPinRecord(assert(pin:create("2468")))

        settings:set("pin_mode", "off")
        assert.is_false(access:requires("capture"))
        assert.is_false(access:requires("history"))

        settings:set("pin_mode", "history_only")
        assert.is_false(access:requires("capture"))
        assert.is_false(access:requires("dashboard"))
        assert.is_true(access:requires("history"))
        assert.is_true(access:requires("edit"))
        assert.is_true(access:requires("delete"))

        settings:set("pin_mode", "full")
        assert.is_true(access:requires("capture"))
        assert.is_true(access:requires("dashboard"))
        assert.is_true(access:requires("history"))
    end)

    it("does not query dream content while History only is locked", function()
        local queried = false
        local dashboard = Dashboard:new {
            dreams = {
                list = function() queried = true error("must not query") end,
                count = function() queried = true error("must not query") end,
            },
            history_locked = function() return true end,
            ui_manager = {},
            menu_class = {},
        }
        local items = dashboard:buildItems()

        assert.is_false(queried)
        assert.are.equal(3, #items)
        assert.matches("Record a dream", items[1].text)
        assert.matches("Unlock dream history", items[2].text)
        assert.matches("Settings", items[3].text)
    end)
end)
