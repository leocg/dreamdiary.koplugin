local source = debug.getinfo(1, "S").source
local spec_dir = source:sub(1, 1) == "@" and source:sub(2):match("^(.*)/[^/]+$") or "spec"
local project_dir = spec_dir:match("^(.*)/spec$")

package.path = table.concat({
    project_dir .. "/dreamdiary.koplugin/?.lua",
    project_dir .. "/dreamdiary.koplugin/?/init.lua",
    package.path,
}, ";")

local Support = {}

function Support.timestamp(year, month, day, hour, minute)
    return os.time({
        year = year,
        month = month,
        day = day,
        hour = hour,
        min = minute or 0,
        sec = 0,
    })
end

function Support.tempDatabasePath()
    local path = os.tmpname()
    os.remove(path)
    return path .. "-dreamdiary.sqlite3"
end

function Support.removeDatabase(path)
    os.remove(path)
    os.remove(path .. "-journal")
    os.remove(path .. "-shm")
    os.remove(path .. "-wal")
end

return Support
