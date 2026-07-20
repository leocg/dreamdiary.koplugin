local DreamDate = require("core/dream_date")

local Settings = {}
Settings.__index = Settings

Settings.DEFAULTS = {
    version = 1,
    title_enabled = false,
    mood_enabled = false,
    date_mode = DreamDate.DEFAULT_MODE,
    night_start = DreamDate.DEFAULT_NIGHT_START_MINUTES,
    language = "automatic",
    pin_mode = "off",
    pin_failures = 0,
    pin_blocked_until = 0,
}

local VALID_DATE_MODES = {
    wake_date = true,
    sleep_date = true,
    record_date = true,
}

local VALID_LANGUAGES = {
    automatic = true,
    en = true,
    pt_BR = true,
}

local VALID_PIN_MODES = {
    off = true,
    history_only = true,
    full = true,
}

local function copyDefaults()
    local result = {}
    for key, value in pairs(Settings.DEFAULTS) do
        result[key] = value
    end
    return result
end

local function normalizedValue(key, value)
    if key == "title_enabled" or key == "mood_enabled" then
        return value == true
    elseif key == "date_mode" then
        return VALID_DATE_MODES[value] and value or Settings.DEFAULTS.date_mode
    elseif key == "night_start" then
        return DreamDate.parseNightStart(value) or Settings.DEFAULTS.night_start
    elseif key == "language" then
        return VALID_LANGUAGES[value] and value or Settings.DEFAULTS.language
    elseif key == "pin_mode" then
        return VALID_PIN_MODES[value] and value or Settings.DEFAULTS.pin_mode
    elseif key == "pin_failures" then
        value = tonumber(value)
        return value and value >= 0 and math.floor(value) or 0
    elseif key == "pin_blocked_until" then
        value = tonumber(value)
        return value and value >= 0 and math.floor(value) or 0
    elseif key == "version" then
        return Settings.DEFAULTS.version
    end
    return value
end

local function validPinRecord(record)
    return type(record) == "table"
        and record.version == 1
        and record.algorithm == "pbkdf2_hmac_sha1"
        and type(record.iterations) == "number"
        and type(record.key_length) == "number"
        and type(record.salt) == "string"
        and type(record.digest) == "string"
end

function Settings:new(options)
    options = options or {}
    local backend = options.backend
    if not backend then
        assert(type(options.path) == "string" and options.path ~= "", "settings path is required")
        backend = (options.lua_settings or require("luasettings")):open(options.path)
    end

    local instance = setmetatable({ backend = backend }, self)
    instance:normalize()
    return instance
end

function Settings:normalize()
    local changed = false
    for key, default in pairs(copyDefaults()) do
        local current = self.backend:readSetting(key)
        local normalized = normalizedValue(key, current == nil and default or current)
        if current ~= normalized then
            self.backend:saveSetting(key, normalized)
            changed = true
        end
    end

    local record = self.backend:readSetting("pin_record")
    if record ~= nil and not validPinRecord(record) then
        self.backend:delSetting("pin_record")
        self.backend:saveSetting("pin_mode", "off")
        changed = true
    end
    if not self.backend:readSetting("pin_record")
        and self.backend:readSetting("pin_mode") ~= "off" then
        self.backend:saveSetting("pin_mode", "off")
        changed = true
    end

    if changed then
        self:flush()
    end
end

function Settings:get(key)
    local value = self.backend:readSetting(key)
    if value == nil then
        return Settings.DEFAULTS[key]
    end
    return normalizedValue(key, value)
end

function Settings:set(key, value)
    assert(Settings.DEFAULTS[key] ~= nil, "unknown setting: " .. tostring(key))
    value = normalizedValue(key, value)
    self.backend:saveSetting(key, value)
    self:flush()
    return value
end

function Settings:toggle(key)
    assert(key == "title_enabled" or key == "mood_enabled", "setting is not toggleable")
    return self:set(key, not self:get(key))
end

function Settings:getPinRecord()
    return self.backend:readSetting("pin_record")
end

function Settings:setPinRecord(record)
    assert(type(record) == "table", "PIN record is required")
    self.backend:saveSetting("pin_record", record)
    self:flush()
end

function Settings:clearPin()
    self.backend:delSetting("pin_record")
    self.backend:saveSetting("pin_mode", "off")
    self.backend:saveSetting("pin_failures", 0)
    self.backend:saveSetting("pin_blocked_until", 0)
    self:flush()
end

function Settings:flush()
    if self.backend.flush then
        self.backend:flush()
    end
end

function Settings:close()
    if self.backend.close then
        self.backend:close()
    else
        self:flush()
    end
end

return Settings
