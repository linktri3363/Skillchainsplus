--[[
    SkillchainsPlus setup window (//sc setup).

    Job Setup tab: pick weapon skills for each job with click-match editing.
      Click a weapon skill on the left, then click a list on the right to add it.
      Click a weapon skill in a list to remove it; right-click it to move it one place earlier.
      Hover a weapon skill to see the skillchains it makes with your other weapon skills.
    Session tab: every mode, the magic burst elements and the zone setting as on/off buttons.

    Built on LinkUI (linkui.lua), the shared window toolkit used by MacroBuilder, bluGuide and Forge.
]]

local ui  = require('linkui')
local res = require('resources')

local Setup = {}
local ctx            -- functions and data from SkillchainsPlus, set by Setup.init

--------------------------------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------------------------------
local W = 920
local PAD, GAP, ROW = 8, 4, 22
local Y_TABS = ROW + GAP
local Y_BODY = Y_TABS + ROW + GAP

local PAL_W = 300
local PAL_ROWS = 18
local ENTRY_H = 20
local LIST_X = PAD + PAL_W + 16
local LIST_W = W - LIST_X - PAD
local LABEL_W = 124
local LIST_ROW_H = 24
local COMBO_LINES = 7
local HELP_H = 62

local C = ui.palette({
    armed = {255, 150, 118, 36},
    chip  = {255, 44, 58, 82},
    on    = {255, 46, 104, 66},
    group = {255, 24, 30, 40},
})

local WHITE, DIM, GOLD, GREEN = ui.WHITE, ui.DIM, ui.GOLD, ui.GREEN

local JOB_ORDER = {'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG',
                   'SAM','NIN','DRG','SMN','BLU','COR','PUP','DNC','SCH','GEO','RUN'}

-- Weapon types (resources skill ids) in display order
local WEAPON_TYPES = {[1] = 'Hand-to-Hand', [2] = 'Dagger', [3] = 'Sword', [4] = 'Great Sword', [5] = 'Axe',
    [6] = 'Great Axe', [7] = 'Scythe', [8] = 'Polearm', [9] = 'Katana', [10] = 'Great Katana', [11] = 'Club',
    [12] = 'Staff', [25] = 'Archery', [26] = 'Marksmanship'}
local WT_ORDER = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 25, 26}

local SHORT = {Liquefaction = 'Liq', Impaction = 'Imp', Detonation = 'Det', Scission = 'Sci',
    Reverberation = 'Rev', Induration = 'Ind', Compression = 'Com', Transfixion = 'Tra',
    Fusion = 'Fus', Fragmentation = 'Frg', Gravitation = 'Grv', Distortion = 'Dst',
    Light = 'Lgt', Darkness = 'Drk', Radiance = 'Rad', Umbra = 'Umb'}

-- Lists shown on the right. kind = what the palette must be showing to add to it.
local LISTS = {
    {key = 'defaultws',  label = 'Opener',            kind = 'ws'},
    {key = 'tpws',       label = 'Opener 2000+ TP',   kind = 'ws'},
    {key = 'preferws',   label = 'Preferred closers', kind = 'ws'},
    {key = 'spamws',     label = 'Spam',              kind = 'ws'},
    {key = 'cleavews',   label = 'Cleave (AoE)',      kind = 'ws'},
    {key = 'starterws',  label = 'Starter',           kind = 'ws'},
    {key = 'amws',       label = 'Aftermath Lv.3',    kind = 'ws', single = true},
    {key = 'chainaffws', label = 'Chain Affinity',    kind = 'blu', jobs = {BLU = true}},
    {key = 'petws',      label = 'Pet moves',         kind = 'pet', jobs = {BST = true, SMN = true}},
}

-- Session tab
local SESSION = {
    {title = 'Main',            keys = {'auto', 'spam', 'cleave', 'autonuke'}},
    {title = 'Auto options',    keys = {'mb', 'am', 'buddy', 'prefer', 'strict', 'endless', 'ultimate', 'open',
                                        'close', 'starter', 'melee', 'ranged', 'light', 'dark', 'chaff'}},
    {title = 'Spam options',    keys = {'whilecasting', 'whilereadies'}},
    {title = 'Other',           keys = {'ongo', 'innin', 'yonin', '#keepmodes'}},
}
local ELEMENTS = {
    {cmd = 'fire', var = 'Fire', label = 'Fire'}, {cmd = 'ice', var = 'Ice', label = 'Ice'},
    {cmd = 'wind', var = 'Wind', label = 'Wind'}, {cmd = 'earth', var = 'Earth', label = 'Earth'},
    {cmd = 'thunder', var = 'Thunder', label = 'Thunder'}, {cmd = 'water', var = 'Water', label = 'Water'},
    {cmd = 'lightness', var = 'Lightness', label = 'Light'}, {cmd = 'darkness', var = 'Darkness', label = 'Dark'},
}
local SESSION_COLS = 4

--------------------------------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------------------------------
local state = {
    tab = 'job',        -- 'job' | 'session'
    job = nil,          -- job being edited
    pal = 'ws',         -- palette: 'ws' | 'blu' | 'pet'
    scroll = 0,
    armed = nil,        -- palette entry picked up: {kind, name, props}
    entries = {},       -- palette rows for the current job/palette
}

local win, build, render

local function cfg() return ctx.settings.ui end

local function help_on() return cfg().help end

--------------------------------------------------------------------------------------------------
-- Colours and text
--------------------------------------------------------------------------------------------------
local function cs(rgb, s) return ('\\cs(%d,%d,%d)%s\\cr'):format(rgb[1], rgb[2], rgb[3], s) end

local function prop_text(name, short)
    local rgb = ctx.prop_color(name) or {235, 235, 235}
    return cs(rgb, short and (SHORT[name] or name) or name)
end

local function props_text(props, short)
    local out = {}
    for i, p in ipairs(props or {}) do out[i] = prop_text(p, short) end
    return table.concat(out, short and ' ' or DIM .. ' / \\cr')
end

--------------------------------------------------------------------------------------------------
-- Weapon skills you have, remembered per job (the game only lists the ones for the weapon in hand)
--------------------------------------------------------------------------------------------------
local function learned_ids(job)
    local ids = {}
    local raw = type(ctx.settings.learned_ws) == 'table' and ctx.settings.learned_ws[job]
    if type(raw) == 'number' then raw = tostring(raw) end -- settings.xml turns a lone id into a number
    if type(raw) == 'string' then
        for n in raw:gmatch('%d+') do ids[#ids + 1] = tonumber(n) end
    end
    return ids
end

-- Records the weapon skills the current weapon gives. Returns how many were new.
function Setup.learn()
    if not ctx then return 0 end
    local p = windower.ffxi.get_player()
    local abil = windower.ffxi.get_abilities()
    if not p or not p.main_job or not abil then return 0 end
    local job = p.main_job
    local have, new = {}, 0
    for _, id in ipairs(learned_ids(job)) do have[id] = true end
    for _, id in ipairs(abil.weapon_skills or {}) do
        if not have[id] and res.weapon_skills[id] then
            have[id] = true
            new = new + 1
        end
    end
    if new > 0 then
        local list = {}
        for id in pairs(have) do list[#list + 1] = id end
        table.sort(list)
        if type(ctx.settings.learned_ws) ~= 'table' then ctx.settings.learned_ws = {} end
        ctx.settings.learned_ws[job] = table.concat(list, ',')
        config.save(ctx.settings)
        if win and win:is_open() and state.job == job then build() end
    end
    return new
end

--------------------------------------------------------------------------------------------------
-- Palette contents
--------------------------------------------------------------------------------------------------
local function job_entry(job) return ctx.jobdata().jobs[job] or {} end

local function ws_props(id)
    local s = ctx.skills.weapon_skills[id]
    return s and s.skillchain
end

local function palette_ws(job)
    local ids, seen = {}, {}
    local function add(id) if id and not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
    for _, id in ipairs(learned_ids(job)) do add(id) end
    if job == ctx.current_job() then
        for _, id in ipairs((windower.ffxi.get_abilities() or {}).weapon_skills or {}) do add(id) end
    end
    -- Anything already in this job's lists, even if not seen on this character yet
    local j = job_entry(job)
    for _, l in ipairs(LISTS) do
        if l.kind == 'ws' then
            local v = j[l.key]
            for _, name in ipairs(type(v) == 'table' and v or {v}) do
                local ws = res.weapon_skills:with('en', name)
                add(ws and ws.id)
            end
        end
    end
    local by = {}
    for _, id in ipairs(ids) do
        local w = res.weapon_skills[id]
        if w and w.en then
            by[w.skill] = by[w.skill] or {}
            table.insert(by[w.skill], {kind = 'ws', name = w.en, props = ws_props(id) or {}})
        end
    end
    local out = {}
    for _, skill in ipairs(WT_ORDER) do
        if by[skill] then
            table.sort(by[skill], function(a, b) return a.name < b.name end)
            out[#out + 1] = {header = WEAPON_TYPES[skill]}
            for _, e in ipairs(by[skill]) do out[#out + 1] = e end
        end
    end
    return out
end

local function palette_blu()
    local out = {}
    for id, s in pairs(ctx.skills.spells) do
        local sp = res.spells[id]
        if sp and sp.type == 'BlueMagic' then
            out[#out + 1] = {kind = 'blu', name = sp.en, props = s.skillchain or {}}
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

local function palette_pet(job)
    local want = job == 'SMN' and 'BloodPactRage' or 'Monster'
    local out = {}
    for id, s in pairs(ctx.skills.job_abilities) do
        local ja = res.job_abilities[id]
        if ja and ja.type == want then
            out[#out + 1] = {kind = 'pet', name = ja.en, props = s.skillchain or {}}
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

local function refresh_palette()
    if state.pal == 'blu' and state.job ~= 'BLU' then state.pal = 'ws' end
    if state.pal == 'pet' and state.job ~= 'BST' and state.job ~= 'SMN' then state.pal = 'ws' end
    if state.pal == 'blu' then state.entries = palette_blu()
    elseif state.pal == 'pet' then state.entries = palette_pet(state.job)
    else state.entries = palette_ws(state.job) end
    state.scroll = math.max(0, math.min(state.scroll, #state.entries - PAL_ROWS))
end

--------------------------------------------------------------------------------------------------
-- Editing
--------------------------------------------------------------------------------------------------
local function list_def(key) for _, l in ipairs(LISTS) do if l.key == key then return l end end end

local function get_list(key)
    local v = job_entry(state.job)[key]
    if type(v) == 'table' then return v end
    if type(v) == 'string' and v ~= '' then return {v} end
    return {}
end

local function commit()
    ctx.save_jobs(state.job)
    build()
end

local function add_armed(key)
    local l = list_def(key)
    local a = state.armed
    if not a then return end
    if a.kind ~= l.kind then
        ctx.say(('%s takes %s.'):format(l.label, l.kind == 'blu' and 'Blue Magic' or l.kind == 'pet' and 'pet moves' or 'weapon skills'))
        return
    end
    local jobs = ctx.jobdata().jobs
    jobs[state.job] = jobs[state.job] or {}
    local j = jobs[state.job]
    if l.single then
        j[key] = a.name
    else
        local list = get_list(key)
        for _, n in ipairs(list) do if n == a.name then return end end
        list[#list + 1] = a.name
        j[key] = list
    end
    commit()
end

local function remove_item(key, i)
    local j = ctx.jobdata().jobs[state.job]
    if not j then return end
    if list_def(key).single then
        j[key] = nil
    else
        local list = get_list(key)
        table.remove(list, i)
        j[key] = list
    end
    commit()
end

local function move_earlier(key, i)
    if i <= 1 or list_def(key).single then return end
    local list = get_list(key)
    list[i - 1], list[i] = list[i], list[i - 1]
    ctx.jobdata().jobs[state.job][key] = list
    commit()
end

local function set_job(job)
    state.job, state.armed, state.scroll = job, nil, 0
    refresh_palette()
    build()
end

local function step_job(d)
    local idx = 1
    for i, j in ipairs(JOB_ORDER) do if j == state.job then idx = i end end
    set_job(JOB_ORDER[(idx - 1 + d) % #JOB_ORDER + 1])
end

--------------------------------------------------------------------------------------------------
-- Skillchain combos for the hovered (or picked-up) palette entry
--------------------------------------------------------------------------------------------------
local function combos(entry)
    local first, second = {}, {}
    for _, other in ipairs(state.entries) do
        if other.name and other.props then
            local lv, prop = ctx.check_props(entry.props, other.props)
            if prop then first[#first + 1] = {name = other.name, lv = lv, prop = prop} end
            lv, prop = ctx.check_props(other.props, entry.props)
            if prop then second[#second + 1] = {name = other.name, lv = lv, prop = prop} end
        end
    end
    local function order(a, b) if a.lv ~= b.lv then return a.lv > b.lv end return a.name < b.name end
    table.sort(first, order)
    table.sort(second, order)
    return first, second
end

local function combo_lines(list, arrow_first)
    local half = math.floor((LIST_W - GAP) / 2)
    local n = ui.chars(half, cfg().font_size) - 20
    local lines = {}
    for i = 1, math.min(#list, COMBO_LINES) do
        local c = list[i]
        lines[i] = ('%s%s  %sLv.%d \\cr%s'):format(WHITE, ui.pad(c.name, n), DIM, c.lv, prop_text(c.prop))
    end
    if #list > COMBO_LINES then lines[#lines + 1] = DIM .. ('  +%d more'):format(#list - COMBO_LINES) .. '\\cr' end
    if #list == 0 then lines[1] = DIM .. '  none of yours' .. '\\cr' end
    return table.concat(lines, '\n')
end

local function combo_entry()
    local h = win.hovered
    if h and h:sub(1, 4) == 'pal:' then
        local e = state.entries[tonumber(h:sub(5))]
        if e and e.name then return e end
    end
    return state.armed
end

--------------------------------------------------------------------------------------------------
-- Window size
--------------------------------------------------------------------------------------------------
local function visible_lists()
    local out = {}
    for _, l in ipairs(LISTS) do
        if not l.jobs or l.jobs[state.job] then out[#out + 1] = l end
    end
    return out
end

local function job_body_h()
    local lists_h = #visible_lists() * LIST_ROW_H
    local combo_h = ROW + (COMBO_LINES + 1) * 15 + GAP
    local right = ROW + GAP + lists_h + GAP + combo_h
    local left = ROW + GAP + ROW + GAP + PAL_ROWS * (ENTRY_H + 2)
    return math.max(left, right)
end

local function session_rows()
    local rows = 0
    for _, g in ipairs(SESSION) do rows = rows + 1 + math.ceil(#g.keys / SESSION_COLS) end
    return rows + 1 + math.ceil(#ELEMENTS / SESSION_COLS)
end

local function body_h()
    if state.tab == 'session' then return session_rows() * (ROW + GAP) end
    return job_body_h()
end

local function window_h()
    return Y_BODY + body_h() + PAD + (help_on() and (HELP_H + GAP) or 0)
end

--------------------------------------------------------------------------------------------------
-- Building widgets
--------------------------------------------------------------------------------------------------
local function add(id, x, y, w, h, opts) return win:add(id, x, y, w, h, opts) end

local function build_frame()
    add('bg', 0, 0, W, window_h(), {color = ui.C.window, label = false})
    add('title', 0, 0, W, ROW, {color = ui.C.bar, text = GOLD .. 'SkillchainsPlus' .. '\\cr' .. DIM .. '  setup' .. '\\cr'})
    add('help', W - 2 * (ROW + 2) - 2, 2, ROW, ROW - 4, {text = '?', text_dy = 1,
        on_click = function() cfg().help = not cfg().help; config.save(ctx.settings); build() end})
    add('close', W - ROW - 4, 2, ROW, ROW - 4, {text = 'X', text_dy = 1, on_click = function() Setup.close() end})
    add('tab:job', PAD, Y_TABS, 120, ROW, {text = 'Job Setup', on_click = function() state.tab = 'job'; build() end})
    add('tab:session', PAD + 124, Y_TABS, 120, ROW, {text = 'Session', on_click = function() state.tab = 'session'; build() end})
end

local function build_job()
    -- Job selector
    local y = Y_BODY
    add('job:prev', PAD, y, 24, ROW, {text = '<', on_click = function() step_job(-1) end})
    add('job:name', PAD + 28, y, 60, ROW, {color = C.group, text = GOLD .. state.job .. '\\cr'})
    add('job:next', PAD + 92, y, 24, ROW, {text = '>', on_click = function() step_job(1) end})
    add('job:cur', PAD + 120, y, 90, ROW, {text = 'My job', on_click = function() set_job(ctx.current_job() or state.job) end})

    -- Palette tabs
    y = y + ROW + GAP
    local px = PAD
    local function ptab(id, label, w)
        add('ptab:' .. id, px, y, w, ROW, {text = label, on_click = function()
            state.pal, state.scroll = id, 0
            refresh_palette()
            build()
        end})
        px = px + w + GAP
    end
    ptab('ws', 'Weapon skills', 120)
    if state.job == 'BLU' then ptab('blu', 'Blue Magic', 100) end
    if state.job == 'BST' or state.job == 'SMN' then ptab('pet', 'Pet moves', 100) end

    -- Palette rows
    y = y + ROW + GAP
    local n = ui.chars(PAL_W - 14, cfg().font_size)
    for row = 1, PAL_ROWS do
        local i = state.scroll + row
        local e = state.entries[i]
        local ry = y + (row - 1) * (ENTRY_H + 2)
        if e and e.header then
            add('hdr:' .. i, PAD, ry, PAL_W - 10, ENTRY_H, {color = C.group, text = DIM .. e.header .. '\\cr', text_dy = 2})
        elseif e then
            local name = ui.pad(e.name, math.max(8, n - 12))
            add('pal:' .. i, PAD, ry, PAL_W - 10, ENTRY_H, {color = C.entry, text_dy = 2,
                text = WHITE .. name .. '\\cr ' .. props_text(e.props, true),
                data = e,
                on_click = function()
                    if state.armed and state.armed.name == e.name and state.armed.kind == e.kind then
                        state.armed = nil
                    else
                        state.armed = e
                    end
                    render()
                end})
        end
    end
    if #state.entries == 0 then
        win:add_text('pal:empty', PAD + 4, y + 4, {text = DIM .. ui.wrap(
            'No weapon skills recorded for ' .. state.job .. ' yet. Change to ' .. state.job ..
            ' and equip each weapon once; SkillchainsPlus remembers what each one gives.', n, 6) .. '\\cr'})
    end
    -- Scroll bar
    local track_h = PAL_ROWS * (ENTRY_H + 2) - 2
    add('track', PAD + PAL_W - 6, y, 6, track_h, {color = ui.C.track, label = false})
    local total = #state.entries
    local th, ty = track_h, 0
    if total > PAL_ROWS then
        th = math.max(10, math.floor(track_h * PAL_ROWS / total))
        ty = math.floor((track_h - th) * state.scroll / (total - PAL_ROWS))
    end
    add('thumb', PAD + PAL_W - 6, y + ty, 6, th, {color = ui.C.thumb, label = false})

    -- Lists
    y = Y_BODY
    add('lists:title', LIST_X, y, LIST_W, ROW, {color = C.group,
        text = DIM .. 'Weapon skills for ' .. '\\cr' .. GOLD .. state.job .. '\\cr' .. DIM .. '  (checked left to right; first usable one wins)' .. '\\cr'})
    y = y + ROW + GAP
    local fs = cfg().font_size
    for _, l in ipairs(visible_lists()) do
        local key = l.key
        add('row:' .. key, LIST_X, y, LIST_W, LIST_ROW_H - 2, {color = ui.C.slot, label = false,
            on_click = function() add_armed(key) end})
        add('lbl:' .. key, LIST_X, y, LABEL_W, LIST_ROW_H - 2, {color = ui.C.header, text = l.label,
            on_click = function() add_armed(key) end})
        local x = LIST_X + LABEL_W + GAP
        local items = get_list(key)
        for i, name in ipairs(items) do
            local w = math.floor(#name * 0.75 * fs) + 12
            if x + w > LIST_X + LIST_W - 40 then
                add('more:' .. key, x, y + 1, 36, LIST_ROW_H - 4, {color = C.group, text = DIM .. '+' .. (#items - i + 1) .. '\\cr', text_dy = 2})
                break
            end
            add(('chip:%s:%d'):format(key, i), x, y + 1, w, LIST_ROW_H - 4, {color = C.chip, text = name, text_dy = 2,
                on_click = function() if state.armed then add_armed(key) else remove_item(key, i) end end,
                on_right = function() move_earlier(key, i) end})
            x = x + w + GAP
        end
        y = y + LIST_ROW_H
    end

    -- Combos
    y = y + GAP
    add('combo:title', LIST_X, y, LIST_W, ROW, {color = C.group, text = ''})
    y = y + ROW + 2
    local half = math.floor((LIST_W - GAP) / 2)
    win:add_text('combo:first', LIST_X + 4, y, {text = ''})
    win:add_text('combo:second', LIST_X + half + GAP + 4, y, {text = ''})
end

local function build_session()
    local y = Y_BODY
    local bw = math.floor((W - 2 * PAD - (SESSION_COLS - 1) * GAP) / SESSION_COLS)
    local function grid(items, make)
        for i, item in ipairs(items) do
            local col = (i - 1) % SESSION_COLS
            local row = math.floor((i - 1) / SESSION_COLS)
            make(item, PAD + col * (bw + GAP), y + row * (ROW + GAP))
        end
        y = y + math.ceil(#items / SESSION_COLS) * (ROW + GAP)
    end
    for gi, g in ipairs(SESSION) do
        win:add_text('sh:' .. gi, PAD, y + 4, {text = DIM .. g.title .. '\\cr'})
        y = y + ROW + GAP
        grid(g.keys, function(key, x, yy)
            if key == '#keepmodes' then
                add('mode:keepmodes', x, yy, bw, ROW, {text = 'Keep modes on zone', on_click = function()
                    ctx.toggle_keepmodes(); render()
                end})
            else
                local def = ctx.mode_def(key)
                add('mode:' .. key, x, yy, bw, ROW, {text = def.desc, on_click = function()
                    ctx.toggle_mode(key); render()
                end})
            end
        end)
    end
    win:add_text('sh:mb', PAD, y + 4, {text = DIM .. 'Magic burst elements (autonuke)' .. '\\cr'})
    y = y + ROW + GAP
    grid(ELEMENTS, function(el, x, yy)
        add('el:' .. el.var, x, yy, bw, ROW, {text = el.label, on_click = function()
            windower.send_command('sc ' .. el.cmd)
            coroutine.schedule(function() if win:is_open() then render() end end, 0.3)
        end})
    end)
end

local HELP = {
    job = 'Click a weapon skill on the left, then click a list on the right to add it. Click a weapon skill ' ..
          'in a list to remove it; right-click it to move it one place earlier. Hover a weapon skill to see ' ..
          'the skillchains it makes with your others. Changes save straight away.',
    session = 'Click a button to turn that mode on or off (green = on). Same as the //sc commands. ' ..
              'Magic burst elements turned off are never cast by autonuke.',
}

local function build_help()
    if not help_on() then return end
    local y = Y_BODY + body_h() + GAP
    add('helpbox', PAD, y, W - 2 * PAD, HELP_H, {color = ui.C.help, label = false})
    win:add_text('helptext', PAD + 6, y + 5, {text = DIM .. ui.wrap(HELP[state.tab], ui.chars(W - 2 * PAD - 12, cfg().font_size), 4) .. '\\cr'})
end

build = function()
    if not win then return end
    win:clear()
    build_frame()
    if state.tab == 'job' then build_job() else build_session() end
    build_help()
    win:place()
    render()
end

--------------------------------------------------------------------------------------------------
-- Rendering (colours, hover, combos)
--------------------------------------------------------------------------------------------------
local function hover_or(id, base) return win.hovered == id and ui.C.hover or base end

render = function()
    if not win or not win:is_open() then return end
    for _, wdg in ipairs(win:widgets()) do
        local id = wdg.id
        if id:sub(1, 4) == 'tab:' then
            ui.set_color(wdg, id == 'tab:' .. state.tab and ui.C.active or hover_or(id, ui.C.button))
        elseif id:sub(1, 5) == 'ptab:' then
            ui.set_color(wdg, id == 'ptab:' .. state.pal and ui.C.active or hover_or(id, ui.C.button))
        elseif id:sub(1, 4) == 'pal:' and wdg.data then
            local armed = state.armed and state.armed.name == wdg.data.name and state.armed.kind == wdg.data.kind
            ui.set_color(wdg, armed and C.armed or hover_or(id, C.entry))
        elseif id:sub(1, 5) == 'chip:' then
            ui.set_color(wdg, hover_or(id, C.chip))
        elseif id:sub(1, 4) == 'row:' or id:sub(1, 4) == 'lbl:' then
            local key = id:sub(5)
            local hot = state.armed and (win.hovered == 'row:' .. key or win.hovered == 'lbl:' .. key)
            ui.set_color(wdg, hot and C.armed or (id:sub(1, 4) == 'lbl:' and ui.C.header or ui.C.slot))
        elseif id:sub(1, 5) == 'mode:' then
            local key = id:sub(6)
            local on
            if key == 'keepmodes' then on = ctx.settings.keep_modes else on = ctx.m[key] end
            ui.set_color(wdg, on and C.on or hover_or(id, ui.C.button))
        elseif id:sub(1, 3) == 'el:' then
            local on = ctx.element_on(id:sub(4))
            ui.set_color(wdg, on and C.on or hover_or(id, ui.C.button))
        elseif id == 'job:prev' or id == 'job:next' or id == 'job:cur' or id == 'help' or id == 'close' then
            ui.set_color(wdg, hover_or(id, ui.C.button))
        end
    end

    if state.tab == 'job' and win:get('combo:title') then
        local e = combo_entry()
        if e then
            local first, second = combos(e)
            win:set_text('combo:title', WHITE .. e.name .. '\\cr  ' .. props_text(e.props))
            win:set_text('combo:first', DIM .. e.name .. ' then ...' .. '\\cr\n' .. combo_lines(first))
            win:set_text('combo:second', DIM .. '... then ' .. e.name .. '\\cr\n' .. combo_lines(second))
        else
            win:set_text('combo:title', DIM .. 'Hover a weapon skill to see the skillchains it makes' .. '\\cr')
            win:set_text('combo:first', '')
            win:set_text('combo:second', '')
        end
    end
    win:apply_visibility()
end

--------------------------------------------------------------------------------------------------
-- Public
--------------------------------------------------------------------------------------------------
function Setup.init(c)
    ctx = c
    win = ui.window{
        pos = function() return cfg().pos end,
        save = function() config.save(ctx.settings) end,
        width = W,
        height = function() return window_h() end,
        font = function() return cfg().font, cfg().font_size end,
        title_h = ROW,
        render = function() render() end,
        on_right = function() if state.armed then state.armed = nil; render() end end,
        on_wheel = function(x, y, delta)
            if state.tab ~= 'job' then return false end
            local ox = cfg().pos.x
            if x > ox + PAD + PAL_W then return false end
            local max = math.max(0, #state.entries - PAL_ROWS)
            local new = math.max(0, math.min(max, state.scroll + (delta > 0 and -3 or 3)))
            if new ~= state.scroll then state.scroll = new; build() end
            return true
        end,
    }
end

function Setup.is_open() return win and win:is_open() end
function Setup._win() return win end -- for tests

function Setup.open()
    if not win then return end
    state.job = state.job or ctx.current_job() or 'WAR'
    Setup.learn()
    refresh_palette()
    win:open()
    build()
end

function Setup.close()
    if not win then return end
    state.armed = nil
    win:close()
    win:clear()
end

function Setup.toggle()
    if Setup.is_open() then Setup.close() else Setup.open() end
end

-- Refresh after something changed outside the window (a //sc command, job change...)
function Setup.refresh()
    if Setup.is_open() then
        refresh_palette()
        build()
    end
end

function Setup.mouse(kind, x, y, delta)
    if not Setup.is_open() then return false end
    return win:mouse(kind, x, y, delta)
end

return Setup
