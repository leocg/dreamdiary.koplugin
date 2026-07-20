local DreamDate = require("core/dream_date")
local Validation = require("core/validation")

local Dream = {}
Dream.__index = Dream

function Dream:new(options)
    options = options or {}
    assert(options.repository, "repository is required")

    local instance = {
        repository = options.repository,
        settings = options.settings,
        clock = options.clock or os.time,
        date_mode = options.date_mode or DreamDate.DEFAULT_MODE,
        night_start = options.night_start or DreamDate.DEFAULT_NIGHT_START_MINUTES,
    }
    return setmetatable(instance, self)
end

function Dream:dateMode()
    return self.settings and self.settings:get("date_mode") or self.date_mode
end

function Dream:nightStart()
    return self.settings and self.settings:get("night_start") or self.night_start
end

local function normalizeOptionalFields(input)
    local title, title_error = Validation.optionalText(input.title)
    if title_error then
        return nil, title_error
    end

    local mood, mood_error = Validation.mood(input.mood)
    if mood_error then
        return nil, mood_error
    end

    return {
        title = title,
        mood = mood,
    }
end

function Dream:create(input)
    input = input or {}

    local body, body_error = Validation.body(input.body)
    if not body then
        return nil, body_error
    end

    local optional, optional_error = normalizeOptionalFields(input)
    if not optional then
        return nil, optional_error
    end

    local now, now_error = Validation.timestamp(self.clock())
    if not now then
        return nil, now_error
    end

    local recorded_at, recorded_error = Validation.timestamp(input.recorded_at or now)
    if not recorded_at then
        return nil, recorded_error
    end

    local dream_date, date_basis
    if input.dream_date ~= nil then
        dream_date = Validation.dreamDate(input.dream_date)
        if not dream_date then
            return nil, "invalid_dream_date"
        end
        date_basis = "manual"
    else
        dream_date, date_basis = DreamDate.calculate(
            recorded_at,
            input.date_mode or self:dateMode(),
            input.night_start or self:nightStart()
        )
        if not dream_date then
            return nil, date_basis
        end
    end

    return self.repository:create({
        dream_date = dream_date,
        date_basis = date_basis,
        recorded_at = recorded_at,
        created_at = now,
        updated_at = now,
        title = optional.title,
        body = body,
        mood = optional.mood,
    })
end

function Dream:defaultDate(recorded_at)
    local timestamp, timestamp_error = Validation.timestamp(recorded_at or self.clock())
    if not timestamp then
        return nil, timestamp_error
    end
    return DreamDate.calculate(timestamp, self:dateMode(), self:nightStart())
end

function Dream:list(options)
    return self.repository:list(options)
end

function Dream:count()
    return self.repository:count()
end

function Dream:get(id)
    id = Validation.id(id)
    if not id then
        return nil, "invalid_id"
    end
    return self.repository:get(id)
end

function Dream:update(id, changes)
    id = Validation.id(id)
    if not id then
        return nil, "invalid_id"
    end

    local current = self.repository:get(id)
    if not current then
        return nil, "not_found"
    end

    changes = changes or {}
    local body, body_error = Validation.body(changes.body ~= nil and changes.body or current.body)
    if not body then
        return nil, body_error
    end

    local optional, optional_error = normalizeOptionalFields({
        title = changes.title ~= nil and changes.title or current.title,
        mood = changes.mood ~= nil and changes.mood or current.mood,
    })
    if not optional then
        return nil, optional_error
    end

    local dream_date = current.dream_date
    local date_basis = current.date_basis
    if changes.dream_date ~= nil then
        dream_date = Validation.dreamDate(changes.dream_date)
        if not dream_date then
            return nil, "invalid_dream_date"
        end
        if dream_date ~= current.dream_date then
            date_basis = "manual"
        end
    end

    local updated_at, timestamp_error = Validation.timestamp(self.clock())
    if not updated_at then
        return nil, timestamp_error
    end

    return self.repository:update(id, {
        dream_date = dream_date,
        date_basis = date_basis,
        recorded_at = current.recorded_at,
        created_at = current.created_at,
        updated_at = updated_at,
        title = optional.title,
        body = body,
        mood = optional.mood,
    })
end

function Dream:delete(id)
    id = Validation.id(id)
    if not id then
        return nil, "invalid_id"
    end
    return self.repository:delete(id)
end

return Dream
