local logger = require("logger")

local I18n = {
    language = "en",
    translations = nil,
}

local mt = {
    __call = function(self, text)
        return self.translations and self.translations[text] or text
    end,
}

local function unescape(value)
    return value:gsub("\\n", "\n")
        :gsub("\\t", "\t")
        :gsub('\\"', '"')
        :gsub("\\\\", "\\")
end

local function parsePO(path)
    local file = io.open(path, "r")
    if not file then return nil end

    local translations = {}
    local msgid, msgstr
    local current_field
    local fuzzy = false
    local pending_fuzzy = false

    local function flush()
        if msgid and msgid ~= "" and msgstr and msgstr ~= "" and not fuzzy then
            translations[msgid] = msgstr
        end
        msgid, msgstr, current_field = nil, nil, nil
        fuzzy = false
    end

    for raw_line in file:lines() do
        local line = raw_line:match("^%s*(.-)%s*$")
        if line == "" then
            flush()
            pending_fuzzy = false
        elseif line:match("^#") then
            if line:match("^#,") and line:find("fuzzy", 1, true) then
                pending_fuzzy = true
            end
        elseif line:match('^msgid%s+"') then
            flush()
            fuzzy = pending_fuzzy
            pending_fuzzy = false
            msgid = unescape(line:match('^msgid%s+"(.*)"') or "")
            current_field = "msgid"
        elseif line:match('^msgstr%s+"') then
            msgstr = unescape(line:match('^msgstr%s+"(.*)"') or "")
            current_field = "msgstr"
        elseif line:match('^"') and current_field then
            local continuation = unescape(line:match('^"(.*)"') or "")
            if current_field == "msgid" then
                msgid = (msgid or "") .. continuation
            else
                msgstr = (msgstr or "") .. continuation
            end
        end
    end
    flush()
    file:close()
    return next(translations) and translations or nil
end

local function detectedLanguage(reader_settings)
    reader_settings = reader_settings or rawget(_G, "G_reader_settings")
    if reader_settings and reader_settings.readSetting then
        local ok, language = pcall(reader_settings.readSetting, reader_settings, "language")
        if ok and type(language) == "string" and language ~= "" then
            return language
        end
    end
    local language = os.getenv("LANGUAGE") or os.getenv("LC_ALL")
        or os.getenv("LC_MESSAGES") or os.getenv("LANG") or "en"
    return language:match("^([a-zA-Z_%-]+)") or "en"
end

function I18n:resolveLanguage(selection)
    if selection == "pt_BR" then return "pt_BR" end
    if selection == "en" then return "en" end

    local detected = detectedLanguage(self.reader_settings):lower()
    return detected:match("^pt") and "pt_BR" or "en"
end

function I18n:loadCatalog(language)
    if language ~= "pt_BR" or not self.path then return nil end
    local candidates = {
        self.path .. "/locale/pt_BR/dreamdiary.po",
        self.path .. "/locale/pt/dreamdiary.po",
    }
    for _, path in ipairs(candidates) do
        local translations = parsePO(path)
        if translations then
            logger.info("DreamDiary i18n: loaded", path)
            return translations
        end
    end
    logger.warn("DreamDiary i18n: Portuguese catalog not found; using English")
end

function I18n:init(options)
    options = options or {}
    self.path = options.path or self.path
    self.settings = options.settings or self.settings
    self.reader_settings = options.reader_settings or self.reader_settings
    return self:setLanguage(self.settings and self.settings:get("language") or "automatic")
end

function I18n:setLanguage(selection)
    local resolved = self:resolveLanguage(selection)
    self.translations = self:loadCatalog(resolved)
    if resolved == "pt_BR" and not self.translations then
        resolved = "en"
    end
    self.language = resolved
    return resolved
end

function I18n:getLanguage()
    return self.language
end

I18n._parsePO = parsePO

return setmetatable(I18n, mt)
