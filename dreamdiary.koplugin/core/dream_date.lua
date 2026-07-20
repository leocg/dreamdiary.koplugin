local Validation = require("core/validation")

local DreamDate = {
    DEFAULT_MODE = "wake_date",
    DEFAULT_NIGHT_START_MINUTES = 18 * 60,
}

local VALID_MODES = {
    record_date = true,
    sleep_date = true,
    wake_date = true,
}

local function formatDate(parts)
    return string.format("%04d-%02d-%02d", parts.year, parts.month, parts.day)
end

local function shiftDate(parts, days)
    local shifted = os.time({
        year = parts.year,
        month = parts.month,
        day = parts.day + days,
        hour = 12,
        min = 0,
        sec = 0,
        isdst = parts.isdst,
    })
    return os.date("*t", shifted)
end

function DreamDate.parseNightStart(value)
    if value == nil then
        return DreamDate.DEFAULT_NIGHT_START_MINUTES
    end

    if type(value) == "number" then
        if value >= 0 and value < 24 * 60 and value % 1 == 0 then
            return value
        end
        return nil, "invalid_night_start"
    end

    if type(value) ~= "string" then
        return nil, "invalid_night_start"
    end

    local hour, minute = value:match("^(%d%d?):(%d%d)$")
    hour, minute = tonumber(hour), tonumber(minute)
    if not hour or not minute or hour > 23 or minute > 59 then
        return nil, "invalid_night_start"
    end
    return hour * 60 + minute
end

function DreamDate.calculate(recorded_at, mode, night_start)
    recorded_at = Validation.timestamp(recorded_at)
    if not recorded_at then
        return nil, "invalid_timestamp"
    end

    mode = mode or DreamDate.DEFAULT_MODE
    if not VALID_MODES[mode] then
        return nil, "invalid_date_mode"
    end

    local night_start_minutes, night_start_error = DreamDate.parseNightStart(night_start)
    if not night_start_minutes then
        return nil, night_start_error
    end

    local parts = os.date("*t", recorded_at)
    local minutes = parts.hour * 60 + parts.min

    if mode == "wake_date" and minutes >= night_start_minutes then
        parts = shiftDate(parts, 1)
    elseif mode == "sleep_date" and minutes < night_start_minutes then
        parts = shiftDate(parts, -1)
    end

    return formatDate(parts), mode
end

return DreamDate
