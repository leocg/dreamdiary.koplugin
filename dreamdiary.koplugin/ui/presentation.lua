local _ = require("i18n")
local util = require("util")
local Mood = require("core/mood")

local Presentation = {}

local function cleanText(text)
    if type(text) ~= "string" then
        return ""
    end
    return (text:gsub("%s+", " "):match("^%s*(.-)%s*$"))
end

local function truncate(text, max_chars)
    local chars = util.splitToChars(text)
    if #chars <= max_chars then
        return text
    end
    local result = {}
    for index = 1, max_chars do
        result[index] = chars[index]
    end
    return table.concat(result) .. "..."
end

function Presentation.summary(dream)
    local title = cleanText(dream and dream.title)
    if title ~= "" then
        return truncate(title, 120)
    end

    local preview = cleanText(dream and (dream.body_preview or dream.body))
    if preview ~= "" then
        return truncate(preview, 120)
    end
    return _("Untitled dream")
end

function Presentation.dateTime(dream)
    local dream_date = dream and dream.dream_date or "????-??-??"
    local timestamp = dream and tonumber(dream.recorded_at)
    if not timestamp then
        return dream_date
    end
    return dream_date .. " · " .. os.date("%H:%M", timestamp)
end

function Presentation.detailTitle(dream)
    local title = cleanText(dream and dream.title)
    if title ~= "" then
        return title
    end
    return _("Dream") .. " — " .. (dream and dream.dream_date or "????-??-??")
end

function Presentation.detailText(dream)
    local lines = {
        _("Dream date:") .. " " .. dream.dream_date,
        _("Recorded:") .. " " .. os.date("%Y-%m-%d %H:%M", dream.recorded_at),
    }
    if cleanText(dream.mood) ~= "" then
        table.insert(lines, _("Mood:") .. " " .. Mood.label(dream.mood))
    end
    table.insert(lines, "")
    table.insert(lines, dream.body)
    return table.concat(lines, "\n")
end

function Presentation.deletePrompt(dream)
    return table.concat({
        _("Delete this dream?"),
        "",
        dream.dream_date .. " — " .. Presentation.summary(dream),
        "",
        _("This cannot be undone."),
    }, "\n")
end

return Presentation
