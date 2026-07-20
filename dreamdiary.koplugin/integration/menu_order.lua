local MenuOrder = {
    MENU_ID = "dreamdiary",
}

local function removeMenuId(tools)
    for index = #tools, 1, -1 do
        if tools[index] == MenuOrder.MENU_ID then
            table.remove(tools, index)
        end
    end
end

function MenuOrder.pin(tools)
    if type(tools) ~= "table" then
        return tools
    end

    removeMenuId(tools)

    local calibre_index
    local bookorbit_index
    local more_tools_index
    for index, id in ipairs(tools) do
        if id == "calibre" then
            calibre_index = index
        elseif id == "bookorbit" then
            bookorbit_index = index
        elseif id == "more_tools" then
            more_tools_index = index
        end
    end

    local insert_after = bookorbit_index or calibre_index
    if insert_after then
        table.insert(tools, insert_after + 1, MenuOrder.MENU_ID)
    elseif more_tools_index then
        table.insert(tools, more_tools_index, MenuOrder.MENU_ID)
    else
        table.insert(tools, MenuOrder.MENU_ID)
    end
    return tools
end

local function copyTools(order)
    local tools = {}
    if order and type(order.tools) == "table" then
        for _, id in ipairs(order.tools) do
            table.insert(tools, id)
        end
    end
    return tools
end

function MenuOrder.install()
    local MenuSorter = require("ui/menusorter")
    if MenuSorter._dreamdiary_read_menu_settings then
        return
    end

    local original = MenuSorter.readMSSettings
    MenuSorter._dreamdiary_read_menu_settings = original
    MenuSorter.readMSSettings = function(sorter, prefix)
        local settings = original(sorter, prefix) or {}
        if prefix == "reader" or prefix == "filemanager" then
            if type(settings.tools) ~= "table" then
                local order_module = prefix == "reader"
                    and "ui/elements/reader_menu_order"
                    or "ui/elements/filemanager_menu_order"
                settings.tools = copyTools(require(order_module))
            end
            MenuOrder.pin(settings.tools)
        end
        return settings
    end
end

return MenuOrder
