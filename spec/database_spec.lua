local source = debug.getinfo(1, "S").source:sub(2)
local Support = dofile(source:match("^(.*)/[^/]+$") .. "/support.lua")

local SQ3 = require("lua-ljsqlite3/init")

local Database = require("storage/database")
local Dream = require("core/dream")

local function dream(attributes)
    attributes = attributes or {}
    local recorded_at = attributes.recorded_at or Support.timestamp(2026, 7, 11, 6, 0)
    return {
        dream_date = attributes.dream_date or "2026-07-11",
        date_basis = attributes.date_basis or "wake_date",
        recorded_at = recorded_at,
        created_at = attributes.created_at or recorded_at,
        updated_at = attributes.updated_at or recorded_at,
        title = attributes.title,
        body = attributes.body or "Um sonho memorável",
        mood = attributes.mood,
    }
end

describe("Dream Diary database", function()
    local path
    local database

    before_each(function()
        path = Support.tempDatabasePath()
        database = Database:new({ path = path })
    end)

    after_each(function()
        Support.removeDatabase(path)
    end)

    it("creates schema version 1 idempotently and reopens it", function()
        assert.are.equal(1, database:schemaVersion())
        local reopened = Database:new({ path = path })
        assert.are.equal(1, reopened:schemaVersion())
    end)

    it("creates and retrieves Unicode dreams", function()
        local created = database:create(dream({
            title = "A praça",
            body = "Eu estava no Pelourinho. 🌙\nDepois acordei.",
            mood = "curious",
        }))

        assert.is_number(created.id)
        assert.are.equal("A praça", created.title)
        assert.are.equal("Eu estava no Pelourinho. 🌙\nDepois acordei.", created.body)
        assert.are.equal("curious", created.mood)
        assert.are.same(created, database:get(created.id))
    end)

    it("lists newest dreams first without loading full bodies", function()
        local first = database:create(dream({
            recorded_at = Support.timestamp(2026, 7, 11, 5, 0),
            body = "Primeira linha\nSegunda linha",
        }))
        local second = database:create(dream({
            recorded_at = Support.timestamp(2026, 7, 11, 6, 0),
            body = "Sonho mais recente",
        }))

        local listed = database:list({ limit = 10 })
        assert.are.equal(2, #listed)
        assert.are.equal(second.id, listed[1].id)
        assert.are.equal(first.id, listed[2].id)
        assert.is_nil(listed[1].body)
        assert.are.equal("Primeira linha Segunda linha", listed[2].body_preview)
    end)

    it("counts dreams without loading their contents", function()
        assert.are.equal(0, database:count())
        database:create(dream({ body = "Um" }))
        database:create(dream({ body = "Dois" }))
        assert.are.equal(2, database:count())
    end)

    it("paginates multiple dreams from the same day and minute", function()
        local timestamp = Support.timestamp(2026, 7, 11, 6, 30)
        local ids = {}
        for index = 1, 3 do
            ids[index] = database:create(dream({
                recorded_at = timestamp,
                body = "Sonho " .. index,
            })).id
        end

        local first_page = database:list({ limit = 2 })
        local second_page = database:list({ limit = 2, offset = 2 })
        assert.are.same({ ids[3], ids[2] }, { first_page[1].id, first_page[2].id })
        assert.are.same({ ids[1] }, { second_page[1].id })
    end)

    it("updates and deletes a dream transactionally", function()
        local created = database:create(dream())
        local updated = database:update(created.id, dream({
            dream_date = "2026-07-12",
            date_basis = "manual",
            recorded_at = created.recorded_at,
            created_at = created.created_at,
            updated_at = created.updated_at + 60,
            title = "Corrigido",
            body = "Conteúdo corrigido",
            mood = "calm",
        }))

        assert.are.equal("2026-07-12", updated.dream_date)
        assert.are.equal("manual", updated.date_basis)
        assert.are.equal(created.created_at, updated.created_at)
        assert.is_true(database:delete(created.id))
        assert.is_nil(database:get(created.id))
        assert.is_false(database:delete(created.id))
    end)

    it("rolls back a write that violates the schema", function()
        local ok = pcall(function()
            database:create(dream({ date_basis = "unsupported" }))
        end)
        assert.is_false(ok)
        assert.are.equal(0, #database:list())
    end)

    it("refuses a database created by a newer schema", function()
        local future_path = Support.tempDatabasePath()
        local conn = SQ3.open(future_path)
        conn:exec("PRAGMA user_version = 99")
        conn:close()

        local ok, error_message = pcall(Database.new, Database, { path = future_path })
        Support.removeDatabase(future_path)
        assert.is_false(ok)
        assert.matches("newer than supported", error_message)
    end)
end)

describe("Dream service", function()
    local path
    local database
    local clock
    local service

    before_each(function()
        path = Support.tempDatabasePath()
        database = Database:new({ path = path })
        clock = Support.timestamp(2026, 7, 11, 6, 0)
        service = Dream:new({
            repository = database,
            clock = function() return clock end,
        })
    end)

    after_each(function()
        Support.removeDatabase(path)
    end)

    it("calculates the default wake date and preserves the raw timestamp", function()
        local recorded_at = Support.timestamp(2026, 7, 10, 23, 30)
        local created = service:create({
            body = "Acordei lembrando do mar",
            recorded_at = recorded_at,
        })

        assert.are.equal("2026-07-11", created.dream_date)
        assert.are.equal("wake_date", created.date_basis)
        assert.are.equal(recorded_at, created.recorded_at)
    end)

    it("supports all three date modes for new records", function()
        local recorded_at = Support.timestamp(2026, 7, 11, 2, 0)
        local wake = service:create({ body = "Wake", recorded_at = recorded_at })
        local sleep = service:create({
            body = "Sleep",
            recorded_at = recorded_at,
            date_mode = "sleep_date",
        })
        local record = service:create({
            body = "Record",
            recorded_at = recorded_at,
            date_mode = "record_date",
        })

        assert.are.equal("2026-07-11", wake.dream_date)
        assert.are.equal("2026-07-10", sleep.dream_date)
        assert.are.equal("2026-07-11", record.dream_date)
    end)

    it("previews the effective date before capture", function()
        local date, basis = service:defaultDate(Support.timestamp(2026, 7, 10, 23, 30))
        assert.are.equal("2026-07-11", date)
        assert.are.equal("wake_date", basis)
    end)

    it("does not recalculate historical records when preferences change", function()
        local recorded_at = Support.timestamp(2026, 7, 11, 2, 0)
        local created = service:create({ body = "Original", recorded_at = recorded_at })
        local sleep_date_service = Dream:new({
            repository = database,
            clock = function() return clock end,
            date_mode = "sleep_date",
        })

        local historical = sleep_date_service:get(created.id)
        local new_dream = sleep_date_service:create({ body = "Novo", recorded_at = recorded_at })
        assert.are.equal("2026-07-11", historical.dream_date)
        assert.are.equal("2026-07-10", new_dream.dream_date)
    end)

    it("marks an edited effective date as manual without changing creation data", function()
        local created = service:create({ body = "Original" })
        clock = clock + 120
        local updated = service:update(created.id, {
            body = "Revisto",
            dream_date = "2026-07-10",
        })

        assert.are.equal("manual", updated.date_basis)
        assert.are.equal("2026-07-10", updated.dream_date)
        assert.are.equal(created.created_at, updated.created_at)
        assert.are.equal(created.recorded_at, updated.recorded_at)
        assert.are.equal(clock, updated.updated_at)
    end)

    it("returns stable validation errors", function()
        local _, body_error = service:create({ body = "  " })
        local _, mood_error = service:create({ body = "Sonho", mood = "Muito Feliz" })
        local _, id_error = service:get("abc")
        assert.are.equal("body_required", body_error)
        assert.are.equal("invalid_mood", mood_error)
        assert.are.equal("invalid_id", id_error)
    end)
end)
