local Ticie = {
    signature = "ticie",
    mode = "put_mag",
    running = false,
    hideDialogs = true,
    interactTool = 32,
    hubIconID = 15956,
    magIconID = 5638,

    put_mag = {
        itemID = 0,
        tileX = 0,
        tileY = 0,
        amount = 200,
        delay = 500,
    },

    ie_to_mag = {
        itemID = 0,
        iePos = 0,
        tileX = 0,
        tileY = 0,
        amount = 200,
        withdrawDelay = 25,
        putDelay = 25,
        loopDelay = 40,
    },

    mag_to_ie = {
        itemID = 0,
        tileX = 0,
        tileY = 0,
        amount = 200,
        delay = 100,
    },

    mag_drop = {
        itemID = 0,
        tileX = 0,
        tileY = 0,
        amount = 200,
        delay = 250,
    },
}

local function item_count(id)
    if type(GetItemCount) == "function" then
        local ok, val = pcall(GetItemCount, id)
        if ok and tonumber(val) then
            return tonumber(val)
        end
    end
    return 0
end

local function interact_block(x, y)
    local me = GetLocal and GetLocal() or nil
    SendPacketRaw({
        type = 3,
        flags = 0,
        int_data = Ticie.interactTool,
        int_x = x,
        int_y = y,
        pos_x = (me and me.pos_x) or (x * 32 + 16),
        pos_y = (me and me.pos_y) or (y * 32 + 16),
        netid = (me and me.netid) or -1,
    })
end

local function put_into_mag(item_id, x, y, amount)
    interact_block(x, y)
    Sleep(150)
    SendPacket(2,
        "action|dialog_return\n" ..
        "dialog_name|itemaddedtosucker\n" ..
        "tilex|" .. tostring(x) .. "\n" ..
        "tiley|" .. tostring(y) .. "\n" ..
        "buttonClicked|Add\n" ..
        "itemtoadd|" .. tostring(amount)
    )
end

local function retrieve_from_mag(x, y, amount)
    interact_block(x, y)
    Sleep(150)
    SendPacket(2,
        "action|dialog_return\n" ..
        "dialog_name|itemremovedfromsucker\n" ..
        "tilex|" .. tostring(x) .. "\n" ..
        "tiley|" .. tostring(y) .. "\n" ..
        "buttonClicked|Retrieve\n" ..
        "itemtoremove|" .. tostring(amount)
    )
end

local function withdraw_from_ie(item_id, ie_pos, amount)
    SendPacket(2,
        "action|dialog_return\n" ..
        "dialog_name|extra_inventory_player\n" ..
        "buttonClicked|Add It!\n" ..
        "item_id|" .. tostring(item_id) .. "\n" ..
        "pos|" .. tostring(ie_pos) .. "\n" ..
        "amount_remove|" .. tostring(amount)
    )
end

local function deposit_to_ie(item_id, amount)
    SendPacket(2,
        "action|dialog_return\n" ..
        "dialog_name|extra_inventory_player\n" ..
        "buttonClicked|Add It!\n" ..
        "item_id|" .. tostring(item_id) .. "\n" ..
        "amount_add|" .. tostring(amount)
    )
end

local function drop_item_stack(item_id, amount)
    SendPacket(2, "action|drop\n|itemID|" .. tostring(item_id))
    Sleep(120)
    SendPacket(2,
        "action|dialog_return\n" ..
        "dialog_name|drop_item\n" ..
        "itemID|" .. tostring(item_id) .. "|\n" ..
        "count|" .. tostring(amount)
    )
end

local function ticie_thread()
    while Ticie.running do
        if Ticie.mode == "put_mag" then
            local cfg = Ticie.put_mag
            local count = item_count(cfg.itemID)
            if count >= cfg.amount then
                put_into_mag(cfg.itemID, cfg.tileX, cfg.tileY, cfg.amount)
                Sleep(300)
            end
            Sleep(cfg.delay)

        elseif Ticie.mode == "ie_to_mag" then
            local cfg = Ticie.ie_to_mag
            local count = item_count(cfg.itemID)
            if count <= 0 then
                withdraw_from_ie(cfg.itemID, cfg.iePos, cfg.amount)
                Sleep(cfg.withdrawDelay)
                count = item_count(cfg.itemID)
            end
            if not Ticie.running then break end
            if count > 0 then
                local to_add = math.min(count, cfg.amount)
                put_into_mag(cfg.itemID, cfg.tileX, cfg.tileY, to_add)
                Sleep(cfg.putDelay)
            end
            if cfg.loopDelay > 0 then
                Sleep(cfg.loopDelay)
            end

        elseif Ticie.mode == "mag_to_ie" then
            local cfg = Ticie.mag_to_ie
            local count = item_count(cfg.itemID)
            if count < cfg.amount then
                retrieve_from_mag(cfg.tileX, cfg.tileY, cfg.amount)
                Sleep(300)
            end
            if not Ticie.running then break end
            count = item_count(cfg.itemID)
            if count >= cfg.amount then
                deposit_to_ie(cfg.itemID, cfg.amount)
                Sleep(300)
            end
            Sleep(cfg.delay)

        elseif Ticie.mode == "mag_drop" then
            local cfg = Ticie.mag_drop
            local count = item_count(cfg.itemID)
            if count < cfg.amount then
                retrieve_from_mag(cfg.tileX, cfg.tileY, cfg.amount)
                Sleep(250)
            end
            if not Ticie.running then break end
            count = item_count(cfg.itemID)
            if count > 0 then
                drop_item_stack(cfg.itemID, count)
                Sleep(200)
            end
            Sleep(cfg.delay)
        end
    end
end

local function send_dialog(dialog)
    SendVarlist({ [0] = "OnDialogRequest", [1] = dialog, netid = -1 })
end

local function open_main_menu()
    local status = Ticie.running and "`pRUNNING``" or "`!STOPPED``"
    local icon = Ticie.hubIconID
    local dialog = string.format([[
set_default_color|`p
add_label_with_icon|big|`!ticie`w Hub``|left|%d|
add_spacer|small|
add_textbox|`wStatus: %s `7| `pMode: `w%s``|
add_spacer|small|
add_button|menu_put_mag|`pPut Item in Mag``|noflags|0|0|
add_button|menu_ie_to_mag|`!ie to Mag``|noflags|0|0|
add_button|menu_mag_to_ie|`pMag to ie``|noflags|0|0|
add_button|menu_mag_drop|`!Mag Drop``|noflags|0|0|
add_spacer|small|
add_quick_exit|
end_dialog|ticie_main|Close||
]], icon, status, Ticie.mode)
    send_dialog(dialog)
end

local function open_sub_menu(mode)
    local icon = Ticie.magIconID
    local dialog = ""
    if mode == "put_mag" then
        local c = Ticie.put_mag
        dialog = string.format([[
set_default_color|`p
add_label_with_icon|big|`!ticie`w — Put Item in Mag``|left|%d|
add_text_input|itemID|`pItem ID:`w |%d|10|
add_text_input|tileX|`!Mag X:`w  |%d|10|
add_text_input|tileY|`!Mag Y:`w  |%d|10|
add_text_input|amount|`pAmount:`w  |%d|10|
add_text_input|delay|`!Delay:`w   |%d|10|
add_spacer|small|
add_button|start_bot|`pStart``|noflags|0|0|
add_button|stop_bot|`!Stop``|noflags|0|0|
add_button|save_only|`wSave``|noflags|0|0|
add_button|back_main|`pBack``|noflags|0|0|
end_dialog|ticie_put_mag|Close||
]], icon, c.itemID, c.tileX, c.tileY, c.amount, c.delay)

    elseif mode == "ie_to_mag" then
        local c = Ticie.ie_to_mag
        dialog = string.format([[
set_default_color|`p
add_label_with_icon|big|`!ticie`w — ie to Mag``|left|%d|
add_text_input|itemID|`pItem ID:        `w|%d|10|
add_text_input|iePos|`!ie Pos:         `w|%d|10|
add_text_input|tileX|`pMag X:          `w|%d|10|
add_text_input|tileY|`pMag Y:          `w|%d|10|
add_text_input|amount|`!Amount:         `w|%d|10|
add_text_input|withdrawDelay|`pWithdraw Delay: `w|%d|10|
add_text_input|putDelay|`!Put Delay:      `w|%d|10|
add_text_input|loopDelay|`pLoop Delay:     `w|%d|10|
add_spacer|small|
add_button|start_bot|`pStart``|noflags|0|0|
add_button|stop_bot|`!Stop``|noflags|0|0|
add_button|save_only|`wSave``|noflags|0|0|
add_button|back_main|`pBack``|noflags|0|0|
end_dialog|ticie_ie_to_mag|Close||
]], icon, c.itemID, c.iePos, c.tileX, c.tileY, c.amount, c.withdrawDelay, c.putDelay, c.loopDelay)

    elseif mode == "mag_to_ie" then
        local c = Ticie.mag_to_ie
        dialog = string.format([[
set_default_color|`p
add_label_with_icon|big|`!ticie`w — Mag to ie``|left|%d|
add_text_input|itemID|`pItem ID:`w |%d|10|
add_text_input|tileX|`!Mag X:`w  |%d|10|
add_text_input|tileY|`!Mag Y:`w  |%d|10|
add_text_input|amount|`pAmount:`w  |%d|10|
add_text_input|delay|`!Delay:`w   |%d|10|
add_spacer|small|
add_button|start_bot|`pStart``|noflags|0|0|
add_button|stop_bot|`!Stop``|noflags|0|0|
add_button|save_only|`wSave``|noflags|0|0|
add_button|back_main|`pBack``|noflags|0|0|
end_dialog|ticie_mag_to_ie|Close||
]], icon, c.itemID, c.tileX, c.tileY, c.amount, c.delay)

    elseif mode == "mag_drop" then
        local c = Ticie.mag_drop
        dialog = string.format([[
set_default_color|`p
add_label_with_icon|big|`!ticie`w — Mag Drop``|left|%d|
add_text_input|itemID|`pItem ID:`w |%d|10|
add_text_input|tileX|`!Mag X:`w  |%d|10|
add_text_input|tileY|`!Mag Y:`w  |%d|10|
add_text_input|amount|`pAmount:`w  |%d|10|
add_text_input|delay|`!Delay:`w   |%d|10|
add_spacer|small|
add_button|start_bot|`pStart``|noflags|0|0|
add_button|stop_bot|`!Stop``|noflags|0|0|
add_button|save_only|`wSave``|noflags|0|0|
add_button|back_main|`pBack``|noflags|0|0|
end_dialog|ticie_mag_drop|Close||
]], icon, c.itemID, c.tileX, c.tileY, c.amount, c.delay)
    end
    send_dialog(dialog)
end

local function start_ticie()
    if not Ticie.running then
        Ticie.running = true
        RunThread(ticie_thread)
        log("`p[ticie] `wON `7(`!mode: `w" .. Ticie.mode .. "``)")
    else
        log("`![ticie] `wAlready running.")
    end
end

local function stop_ticie()
    Ticie.running = false
    log("`![ticie] `wOFF")
end

local function is_transfer_dialog(dlg)
    if not dlg or dlg == "" then return false end
    local lower = dlg:lower()
    return dlg:find("itemaddedtosucker", 1, true)
        or dlg:find("itemremovedfromsucker", 1, true)
        or dlg:find("extra_inventory_player", 1, true)
        or dlg:find("add_on_inv_extra", 1, true)
        or dlg:find("drop_item", 1, true)
        or dlg:find("additem", 1, true)
        or dlg:find("retrieveitem", 1, true)
        or dlg:find("itemtoremove", 1, true)
        or dlg:find("itemtoadd", 1, true)
        or dlg:find("amount_remove", 1, true)
        or dlg:find("amount_add", 1, true)
        or lower:find("extra inventory", 1, true)
        or lower:find("put into", 1, true)
        or lower:find("take out", 1, true)
        or lower:find("retrieve", 1, true)
        or lower:find("contains", 1, true)
end

AddCallback("ticie_hide_dialogs", "OnVarlist", function(varlist)
    if not Ticie.hideDialogs or not Ticie.running then
        return false
    end
    if varlist[0] == "OnDialogRequest" then
        if is_transfer_dialog(varlist[1] or "") then
            return true
        end
    end
    return false
end)

local function read_num(packet, key, fallback)
    local v = packet:match(key .. "|([^|\r\n]+)")
    return tonumber(v) or fallback
end

local function handle_sub_submit(mode, cfg, keys, packet)
    for _, k in ipairs(keys) do
        cfg[k] = read_num(packet, k, cfg[k])
    end
    Ticie.mode = mode
    if packet:find("buttonClicked|start_bot", 1, true) then
        start_ticie()
        open_sub_menu(mode)
    elseif packet:find("buttonClicked|stop_bot", 1, true) then
        stop_ticie()
        open_sub_menu(mode)
    elseif packet:find("buttonClicked|back_main", 1, true) then
        open_main_menu()
    end
end

AddCallback("ticie_packets", "OnPacket", function(pkt_type, packet)
    if pkt_type ~= 2 then return false end

    if packet:find("action|input", 1, true) and packet:match("text|/config%s*$") then
        open_main_menu()
        return true
    end

    if packet:find("dialog_name|ticie_main", 1, true) then
        if packet:find("buttonClicked|menu_put_mag", 1, true) then
            Ticie.mode = "put_mag"
            open_sub_menu("put_mag")
        elseif packet:find("buttonClicked|menu_ie_to_mag", 1, true) then
            Ticie.mode = "ie_to_mag"
            open_sub_menu("ie_to_mag")
        elseif packet:find("buttonClicked|menu_mag_to_ie", 1, true) then
            Ticie.mode = "mag_to_ie"
            open_sub_menu("mag_to_ie")
        elseif packet:find("buttonClicked|menu_mag_drop", 1, true) then
            Ticie.mode = "mag_drop"
            open_sub_menu("mag_drop")
        end
        return true
    end

    if packet:find("dialog_name|ticie_put_mag", 1, true) then
        handle_sub_submit("put_mag", Ticie.put_mag, { "itemID", "tileX", "tileY", "amount", "delay" }, packet)
        return true
    end

    if packet:find("dialog_name|ticie_ie_to_mag", 1, true) then
        handle_sub_submit("ie_to_mag", Ticie.ie_to_mag, { "itemID", "iePos", "tileX", "tileY", "amount", "withdrawDelay", "putDelay", "loopDelay" }, packet)
        return true
    end

    if packet:find("dialog_name|ticie_mag_to_ie", 1, true) then
        handle_sub_submit("mag_to_ie", Ticie.mag_to_ie, { "itemID", "tileX", "tileY", "amount", "delay" }, packet)
        return true
    end

    if packet:find("dialog_name|ticie_mag_drop", 1, true) then
        handle_sub_submit("mag_drop", Ticie.mag_drop, { "itemID", "tileX", "tileY", "amount", "delay" }, packet)
        return true
    end

    return false
end)

log("`p[ticie] `p/config `wto open the `!ticie `wHub.")
