local SQ3 = require("lua-ljsqlite3/init")

local Migrations = require("storage/migrations")

local Database = {}
Database.__index = Database

local DETAIL_COLUMNS = [[
    id, dream_date, date_basis, recorded_at, created_at, updated_at, title, body, mood
]]

local function asNumber(value)
    return value ~= nil and tonumber(value) or nil
end

local function detailFromRow(row)
    if not row then
        return nil
    end
    return {
        id = asNumber(row[1]),
        dream_date = row[2],
        date_basis = row[3],
        recorded_at = asNumber(row[4]),
        created_at = asNumber(row[5]),
        updated_at = asNumber(row[6]),
        title = row[7],
        body = row[8],
        mood = row[9],
    }
end

local function listItemFromRow(row)
    return {
        id = asNumber(row[1]),
        dream_date = row[2],
        date_basis = row[3],
        recorded_at = asNumber(row[4]),
        created_at = asNumber(row[5]),
        updated_at = asNumber(row[6]),
        title = row[7],
        mood = row[8],
        body_preview = row[9],
    }
end

local function withTransaction(conn, callback)
    conn:exec("BEGIN IMMEDIATE")
    local ok, value, extra = xpcall(callback, debug.traceback)
    if not ok then
        pcall(conn.exec, conn, "ROLLBACK")
        error(value, 0)
    end

    local committed, commit_error = pcall(conn.exec, conn, "COMMIT")
    if not committed then
        pcall(conn.exec, conn, "ROLLBACK")
        error(commit_error, 0)
    end
    return value, extra
end

function Database:new(options)
    options = options or {}
    assert(type(options.path) == "string" and options.path ~= "", "database path is required")

    local instance = setmetatable({
        path = options.path,
        busy_timeout = options.busy_timeout or 3000,
    }, self)
    instance:migrate()
    return instance
end

function Database:_withConnection(callback)
    local conn = SQ3.open(self.path)
    conn:set_busy_timeout(self.busy_timeout)
    conn:exec("PRAGMA foreign_keys = ON")

    local ok, value, extra = xpcall(function()
        return callback(conn)
    end, debug.traceback)

    local close_ok, close_error = pcall(conn.close, conn)
    if not ok then
        error(value, 0)
    end
    if not close_ok then
        error(close_error, 0)
    end
    return value, extra
end

function Database:migrate()
    return self:_withConnection(function(conn)
        return Migrations.apply(conn)
    end)
end

function Database:schemaVersion()
    return self:_withConnection(function(conn)
        return tonumber(conn:rowexec("PRAGMA user_version")) or 0
    end)
end

function Database:create(dream)
    local id = self:_withConnection(function(conn)
        return withTransaction(conn, function()
            local stmt = conn:prepare([[
                INSERT INTO dreams (
                    dream_date, date_basis, recorded_at, created_at, updated_at, title, body, mood
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ]])
            stmt:bind(
                dream.dream_date,
                dream.date_basis,
                dream.recorded_at,
                dream.created_at,
                dream.updated_at,
                dream.title,
                dream.body,
                dream.mood
            ):step()
            stmt:close()
            return tonumber(conn:rowexec("SELECT last_insert_rowid()"))
        end)
    end)
    return self:get(id)
end

function Database:list(options)
    options = options or {}
    local limit = tonumber(options.limit) or 20
    local offset = tonumber(options.offset) or 0
    local preview_length = tonumber(options.preview_length) or 160

    limit = math.max(1, math.min(100, math.floor(limit)))
    offset = math.max(0, math.floor(offset))
    preview_length = math.max(1, math.min(500, math.floor(preview_length)))

    return self:_withConnection(function(conn)
        local stmt = conn:prepare([[
            SELECT
                id, dream_date, date_basis, recorded_at, created_at, updated_at, title, mood,
                substr(replace(replace(body, char(13), ' '), char(10), ' '), 1, ?)
            FROM dreams
            ORDER BY dream_date DESC, recorded_at DESC, id DESC
            LIMIT ? OFFSET ?
        ]])
        stmt:bind(preview_length, limit, offset)

        local dreams = {}
        for row in stmt:rows() do
            table.insert(dreams, listItemFromRow(row))
        end
        stmt:close()
        return dreams
    end)
end

function Database:count()
    return self:_withConnection(function(conn)
        return tonumber(conn:rowexec("SELECT COUNT(*) FROM dreams")) or 0
    end)
end

function Database:get(id)
    return self:_withConnection(function(conn)
        local stmt = conn:prepare("SELECT " .. DETAIL_COLUMNS .. " FROM dreams WHERE id = ?")
        local row = stmt:bind(id):step()
        local dream = detailFromRow(row)
        stmt:close()
        return dream
    end)
end

function Database:update(id, dream)
    local updated = self:_withConnection(function(conn)
        return withTransaction(conn, function()
            local stmt = conn:prepare([[
                UPDATE dreams
                SET dream_date = ?, date_basis = ?, recorded_at = ?, created_at = ?,
                    updated_at = ?, title = ?, body = ?, mood = ?
                WHERE id = ?
            ]])
            stmt:bind(
                dream.dream_date,
                dream.date_basis,
                dream.recorded_at,
                dream.created_at,
                dream.updated_at,
                dream.title,
                dream.body,
                dream.mood,
                id
            ):step()
            stmt:close()
            return tonumber(conn:rowexec("SELECT changes()")) == 1
        end)
    end)

    if not updated then
        return nil
    end
    return self:get(id)
end

function Database:delete(id)
    return self:_withConnection(function(conn)
        return withTransaction(conn, function()
            local stmt = conn:prepare("DELETE FROM dreams WHERE id = ?")
            stmt:bind(id):step()
            stmt:close()
            return tonumber(conn:rowexec("SELECT changes()")) == 1
        end)
    end)
end

return Database
