local Throttle = {}
Throttle.__index = Throttle

local DELAYS = { [3] = 5, [4] = 15, [5] = 30, [6] = 60 }

function Throttle:new(options)
    options = options or {}
    assert(options.settings, "settings is required")
    return setmetatable({
        settings = options.settings,
        clock = options.clock or os.time,
    }, self)
end

function Throttle:remaining()
    local remaining = self.settings:get("pin_blocked_until") - self.clock()
    return math.max(0, math.ceil(remaining))
end

function Throttle:recordFailure()
    local failures = self.settings:get("pin_failures") + 1
    local delay = DELAYS[failures] or (failures > 6 and 300 or 0)
    self.settings:set("pin_failures", failures)
    self.settings:set("pin_blocked_until", delay > 0 and self.clock() + delay or 0)
    return delay, failures
end

function Throttle:reset()
    self.settings:set("pin_failures", 0)
    self.settings:set("pin_blocked_until", 0)
end

return Throttle
