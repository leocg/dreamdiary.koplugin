local _ = require("gettext")

local DispatcherIntegration = {
    ACTION_ID = "dreamdiary_record_dream",
    EVENT = "DreamDiaryRecordDream",
}

function DispatcherIntegration.register(dispatcher)
    dispatcher = dispatcher or require("dispatcher")
    dispatcher:registerAction(DispatcherIntegration.ACTION_ID, {
        category = "none",
        event = DispatcherIntegration.EVENT,
        title = _("Dream Diary: Record a dream"),
        general = true,
    })
end

return DispatcherIntegration
