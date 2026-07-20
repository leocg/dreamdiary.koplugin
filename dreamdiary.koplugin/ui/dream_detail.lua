local _ = require("gettext")

local Presentation = require("ui/presentation")

local DreamDetail = {}
DreamDetail.__index = DreamDetail

function DreamDetail:new(options)
    options = options or {}
    assert(options.dream, "dream is required")

    return setmetatable({
        dream = options.dream,
        on_edit = options.on_edit,
        on_delete = options.on_delete,
        on_close = options.on_close,
        ui_manager = options.ui_manager or require("ui/uimanager"),
        text_viewer = options.text_viewer or require("ui/widget/textviewer"),
    }, self)
end

function DreamDetail:show()
    local viewer
    viewer = self.text_viewer:new {
        title = Presentation.detailTitle(self.dream),
        title_multilines = true,
        text = Presentation.detailText(self.dream),
        text_type = "general",
        show_menu = false,
        buttons_table = {
            {
                {
                    text = _("Edit"),
                    callback = function()
                        if self.on_edit then
                            self.on_edit(self.dream.id)
                        end
                    end,
                },
                {
                    text = _("Delete"),
                    callback = function()
                        if self.on_delete then
                            self.on_delete(self.dream.id)
                        end
                    end,
                },
            },
        },
        close_callback = function()
            self.viewer = nil
            if self.on_close then
                self.on_close()
            end
        end,
    }
    self.viewer = viewer
    self.ui_manager:show(viewer)
    return viewer
end

function DreamDetail:close()
    if self.viewer then
        self.viewer:onClose()
    end
end

return DreamDetail
