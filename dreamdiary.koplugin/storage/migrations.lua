local Migrations = {
    CURRENT_VERSION = 1,
}

local function rollback(conn)
    pcall(conn.exec, conn, "ROLLBACK")
end

local function migrateToVersion1(conn)
    conn:exec([[
        CREATE TABLE dreams (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            dream_date  TEXT NOT NULL,
            date_basis  TEXT NOT NULL CHECK(date_basis IN ('wake_date', 'sleep_date', 'record_date', 'manual')),
            recorded_at INTEGER NOT NULL,
            created_at  INTEGER NOT NULL,
            updated_at  INTEGER NOT NULL,
            title       TEXT,
            body        TEXT NOT NULL CHECK(length(trim(body)) > 0),
            mood        TEXT
        );
        CREATE INDEX dreams_by_date ON dreams(dream_date DESC, recorded_at DESC, id DESC);
    ]])
end

function Migrations.apply(conn)
    local version = tonumber(conn:rowexec("PRAGMA user_version")) or 0
    if version > Migrations.CURRENT_VERSION then
        error(string.format(
            "Dream Diary database schema %d is newer than supported schema %d",
            version,
            Migrations.CURRENT_VERSION
        ))
    end
    if version == Migrations.CURRENT_VERSION then
        return version
    end

    conn:exec("BEGIN IMMEDIATE")
    local ok, migration_error = xpcall(function()
        if version < 1 then
            migrateToVersion1(conn)
            version = 1
        end
        conn:exec(string.format("PRAGMA user_version = %d", version))
        conn:exec("COMMIT")
    end, debug.traceback)

    if not ok then
        rollback(conn)
        error(migration_error, 0)
    end

    return version
end

return Migrations
