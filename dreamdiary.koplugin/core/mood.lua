local _ = require("i18n")

local Mood = {
    KEYS = { "pleasant", "calm", "neutral", "uneasy", "disturbing" },
}

function Mood.label(key)
    local labels = {
        pleasant = _("Pleasant"),
        calm = _("Calm"),
        neutral = _("Neutral"),
        uneasy = _("Uneasy"),
        disturbing = _("Disturbing"),
    }
    return labels[key] or key
end

function Mood.isValid(key)
    if key == nil then
        return true
    end
    for _, valid in ipairs(Mood.KEYS) do
        if key == valid then
            return true
        end
    end
    return false
end

return Mood
