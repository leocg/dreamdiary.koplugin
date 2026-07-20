local _ = require("gettext")

local DispatcherIntegration = {
    DASHBOARD_ACTION_ID = "dreamdiary_open_dashboard",
    DASHBOARD_EVENT = "DreamDiaryOpenDashboard",
    ADD_NEW_ACTION_ID = "dreamdiary_record_dream",
    ADD_NEW_EVENT = "DreamDiaryRecordDream",
}

function DispatcherIntegration.register(dispatcher)
    dispatcher = dispatcher or require("dispatcher")

    dispatcher:registerAction(DispatcherIntegration.DASHBOARD_ACTION_ID, {
        category = "none",
        event = DispatcherIntegration.DASHBOARD_EVENT,
        title = _("Dream Diary: Dashboard"),
        general = true,
    })
    dispatcher:registerAction(DispatcherIntegration.ADD_NEW_ACTION_ID, {
        category = "none",
        event = DispatcherIntegration.ADD_NEW_EVENT,
        title = _("Dream Diary: Add new"),
        general = true,
    })
end

return DispatcherIntegration
