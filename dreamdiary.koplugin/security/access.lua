local Access = {}
Access.__index = Access

local HISTORY_ROUTES = {
    history = true,
    detail = true,
    edit = true,
    delete = true,
}

function Access:new(options)
    options = options or {}
    assert(options.settings, "settings is required")
    assert(options.pin, "pin is required")
    assert(options.throttle, "throttle is required")
    return setmetatable({
        settings = options.settings,
        pin = options.pin,
        throttle = options.throttle,
        unlocked = false,
    }, self)
end

function Access:mode()
    return self.settings:get("pin_mode")
end

function Access:isConfigured()
    return type(self.settings:getPinRecord()) == "table"
end

function Access:requires(route)
    local mode = self:mode()
    if mode == "off" then
        return false
    elseif mode == "full" then
        return route ~= "settings"
    end
    return HISTORY_ROUTES[route] == true
end

function Access:isHistoryLocked()
    return self:mode() == "history_only" and not self.unlocked
end

function Access:isUnlocked(route)
    return not self:requires(route) or self.unlocked
end

function Access:unlock(value)
    local remaining = self.throttle:remaining()
    if remaining > 0 then
        return false, "throttled", remaining
    end
    if not self.pin:verify(value, self.settings:getPinRecord()) then
        local delay = self.throttle:recordFailure()
        return false, "invalid_pin", delay
    end
    self.throttle:reset()
    self.unlocked = true
    return true
end

function Access:lock()
    self.unlocked = false
end

function Access:setUnlocked(value)
    self.unlocked = value == true
end

return Access
