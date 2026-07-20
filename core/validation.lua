local Validation = {}
local Mood = require("core/mood")

local VALID_DATE_BASIS = {
    manual = true,
    record_date = true,
    sleep_date = true,
    wake_date = true,
}

local function trim(value)
    return value:match("^%s*(.-)%s*$")
end

function Validation.optionalText(value)
    if value == nil then
        return nil
    end
    if type(value) ~= "string" then
        return nil, "invalid_optional_text"
    end
    value = trim(value)
    if value == "" then
        return nil
    end
    return value
end

function Validation.body(value)
    if type(value) ~= "string" or trim(value) == "" then
        return nil, "body_required"
    end
    return value
end

function Validation.id(value)
    value = tonumber(value)
    if not value or value < 1 or value % 1 ~= 0 then
        return nil, "invalid_id"
    end
    return value
end

function Validation.timestamp(value)
    value = tonumber(value)
    if not value or value < 0 or value % 1 ~= 0 then
        return nil, "invalid_timestamp"
    end
    return value
end

function Validation.dateBasis(value)
    if not VALID_DATE_BASIS[value] then
        return nil, "invalid_date_basis"
    end
    return value
end

function Validation.dreamDate(value)
    if type(value) ~= "string" then
        return nil, "invalid_dream_date"
    end

    local year, month, day = value:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    year, month, day = tonumber(year), tonumber(month), tonumber(day)
    if not year or not month or not day then
        return nil, "invalid_dream_date"
    end

    local timestamp = os.time({
        year = year,
        month = month,
        day = day,
        hour = 12,
        min = 0,
        sec = 0,
        isdst = false,
    })
    if not timestamp then
        return nil, "invalid_dream_date"
    end

    local normalized = os.date("*t", timestamp)
    if normalized.year ~= year or normalized.month ~= month or normalized.day ~= day then
        return nil, "invalid_dream_date"
    end

    return value
end

function Validation.mood(value)
    local error_code
    value, error_code = Validation.optionalText(value)
    if error_code then
        return nil, error_code
    end
    if value == nil then
        return nil
    end
    if not Mood.isValid(value) then
        return nil, "invalid_mood"
    end
    return value
end

return Validation
