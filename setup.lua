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
local DESC_H = 54

-- What each Session button does (shown at the bottom of the Session tab on hover)
local MODE_HELP = {
    auto = 'Opens and closes skillchains for you. When a window is open it closes with the best weapon skill that continues the chain; otherwise it opens a new one with your Opener.',
    spam = 'Uses your Spam weapon skill every time you reach 1000 TP, timed to land inside the skillchain window. No opening or closing logic. Turns off Auto.',
    cleave = 'Spam mode using your Cleave (AoE) weapon skill instead. Turning Spam off also turns this off.',
    autonuke = 'Casts a magic burst of the right element, at your best tier off recast, during the burst window after each skillchain.',
    mb = 'From step 2 on, holds the close until the last moment of the window so mages have time to burst. Does not open a new chain during the burst window.',
    am = 'Keeps Aftermath Lv.3 up: while it is missing, saves TP and only uses your Aftermath weapon skill at 3000 TP.',
    buddy = 'Takes turns with the party: waits while an engaged party member has more TP than you (and at least 1000). Your own characters on this PC share Aftermath and debuff status.',
    prefer = 'Closes with your Preferred closers whenever one of them works; otherwise picks the best closer as normal.',
    strict = 'Closes only with your Preferred closers. If none of them would close, it does not close at all.',
    endless = 'Prefers Lv.1 and Lv.2 closers so the chain keeps going instead of ending on Light or Darkness.',
    ultimate = 'Only closes when the result is a Lv.4 skillchain (Radiance or Umbra).',
    open = 'Only opens skillchains and never closes them. Turns off Close.',
    close = 'Only closes skillchains and never opens them. Use it when someone else always opens. Turns off Open.',
    starter = 'Uses your Starter weapon skill as the first weapon skill on each new target, then carries on as normal.',
    melee = 'Only uses melee weapon skills. Turns off Ranged.',
    ranged = 'Only uses ranged weapon skills (Last Stand, Jishnu\'s Radiance, Leaden Salute...), with ranged reach. Turns off Melee.',
    light = 'Only builds Light-side skillchains (Fusion, Fragmentation, Light...). Turns off Dark.',
    dark = 'Only builds Darkness-side skillchains (Gravitation, Distortion, Darkness...). Turns off Light.',
    chaff = 'Blue Mage: uses Chain Affinity with whichever of your Chain Affinity spells makes the highest-level skillchain.',
    whilecasting = 'Spam mode that only weapon skills when the mob starts casting, to interrupt it.',
    whilereadies = 'Spam mode that only weapon skills when the mob readies a TP move.',
    ongo = 'Autonuke only bursts Earth-side skillchains (Scission, Gravitation, Darkness, Umbra), with earth spells.',
    innin = 'Keeps turning you to stay behind the mob while you are engaged and in range.',
    yonin = 'Keeps turning you to stay in front of the mob while you are engaged and in range.',
    keepmodes = 'On: your modes stay on when you change zones. Off: zoning turns every mode off.',
}
local function element_help(label)
    return ('Autonuke may cast %s spells (green). Turn it off when the mob absorbs or resists %s.'):format(label, label)
end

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
local plan_body_h, build_plan, plan_wheel -- Planner tab, defined further down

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
local function session_h() return session_rows() * (ROW + GAP) + DESC_H + GAP end

local function body_h()
    if state.tab == 'session' then return session_h() end
    if state.tab == 'plan' then return plan_body_h() end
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
    add('tab:plan', PAD + 124, Y_TABS, 120, ROW, {text = 'Planner', on_click = function() state.tab = 'plan'; build() end})
    add('tab:session', PAD + 248, Y_TABS, 120, ROW, {text = 'Session', on_click = function() state.tab = 'session'; build() end})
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
        add('el:' .. el.var, x, yy, bw, ROW, {text = el.label, data = el, on_click = function()
            windower.send_command('sc ' .. el.cmd)
            coroutine.schedule(function() if win:is_open() then render() end end, 0.3)
        end})
    end)
    add('sdesc', PAD, y + GAP, W - 2 * PAD, DESC_H, {color = C.group, label = false})
    win:add_text('sdesc:text', PAD + 6, y + GAP + 5, {text = ''})
end

local function session_desc()
    local h = win.hovered
    local text, title
    if h and h:sub(1, 5) == 'mode:' then
        local key = h:sub(6)
        text = MODE_HELP[key]
        title = key == 'keepmodes' and 'Keep modes on zone' or (ctx.mode_def(key) or {}).desc
    elseif h and h:sub(1, 3) == 'el:' then
        local w = win:get(h)
        local label = w and w.data and w.data.label or h:sub(4)
        title, text = label .. ' (magic burst element)', element_help(label)
    end
    if not text then
        return DIM .. 'Hover a button to see what it does.' .. '\\cr'
    end
    local n = ui.chars(W - 2 * PAD - 12, cfg().font_size)
    return GOLD .. title .. '\\cr\n' .. DIM .. ui.wrap(text, n, 2) .. '\\cr'
end

--------------------------------------------------------------------------------------------------
-- Planner tab: build a chain from weapon types, or find the weapon skills that make a skillchain
--------------------------------------------------------------------------------------------------
local WT_SHORT = {[1] = 'H2H', [2] = 'Dagger', [3] = 'Sword', [4] = 'GSword', [5] = 'Axe', [6] = 'GAxe',
    [7] = 'Scythe', [8] = 'Polearm', [9] = 'Katana', [10] = 'GKatana', [11] = 'Club', [12] = 'Staff',
    [25] = 'Archery', [26] = 'Marksman'}
local TARGETS = {'Light', 'Darkness', 'Fusion', 'Fragmentation', 'Gravitation', 'Distortion',
    'Liquefaction', 'Impaction', 'Detonation', 'Scission', 'Reverberation', 'Induration', 'Compression', 'Transfixion'}
local PLAN_ROWS = 14
local FIND_ROWS = 15
local COL_W = math.floor((W - 2 * PAD - 2 * GAP) / 3)

local plan = {
    mode = 'build',
    wt = {3, 3, 3},           -- index into WT_ORDER for each column (build) / weapon (find)
    pick = {},                -- picked weapon skill per column: {name, props}
    scroll = {0, 0, 0},
    target = 'Light',
    third = false,            -- find mode: include a third weapon
    fscroll = 0,
}

local ws_by_type      -- [skill id] = {{name, props}, ...}, every weapon skill in the game
local function all_ws()
    if ws_by_type then return ws_by_type end
    ws_by_type = {}
    for id, s in pairs(ctx.skills.weapon_skills) do
        local w = res.weapon_skills[id]
        if w and w.en and w.skill then
            ws_by_type[w.skill] = ws_by_type[w.skill] or {}
            table.insert(ws_by_type[w.skill], {name = w.en, props = s.skillchain or {}})
        end
    end
    for _, list in pairs(ws_by_type) do table.sort(list, function(a, b) return a.name < b.name end) end
    return ws_by_type
end

-- Weapon skills you have on your current job (shown brighter)
local function owned()
    local set = {}
    local job = ctx.current_job()
    if job then
        for _, id in ipairs(learned_ids(job)) do local w = res.weapon_skills[id]; if w then set[w.en] = true end end
    end
    for _, id in ipairs((windower.ffxi.get_abilities() or {}).weapon_skills or {}) do
        local w = res.weapon_skills[id]; if w then set[w.en] = true end
    end
    return set
end

local function type_list(col) return all_ws()[WT_ORDER[plan.wt[col]]] or {} end

-- Properties left on the mob after column `col` (nil if the chain is broken there)
local function after(col)
    local p1 = plan.pick[1]
    if not p1 then return nil end
    if col == 1 then return p1.props end
    local prev = after(col - 1)
    local cur = plan.pick[col]
    if not prev or not cur then return nil end
    local lv, prop = ctx.check_props(prev, cur.props)
    return prop and {prop} or nil, lv
end

-- Rows for a build column: every weapon skill of that type, with what it makes after the column before
local function build_rows(col)
    local rows = {}
    local prev = col > 1 and after(col - 1) or nil
    for _, ws in ipairs(type_list(col)) do
        local lv, prop
        if prev then lv, prop = ctx.check_props(prev, ws.props) end
        rows[#rows + 1] = {name = ws.name, props = ws.props, lv = lv, prop = prop}
    end
    if prev then
        table.sort(rows, function(a, b)
            if (a.lv or 0) ~= (b.lv or 0) then return (a.lv or 0) > (b.lv or 0) end
            return a.name < b.name
        end)
    end
    return rows
end

-- Find mode: every combination of the chosen weapon types that ends in the target skillchain
local function find_rows()
    local w1 = all_ws()[WT_ORDER[plan.wt[1]]] or {}
    local w2 = all_ws()[WT_ORDER[plan.wt[2]]] or {}
    local w3 = plan.third and (all_ws()[WT_ORDER[plan.wt[3]]] or {}) or nil
    local mine = owned()
    local out = {}
    for _, a in ipairs(w1) do
        for _, b in ipairs(w2) do
            local lv, prop = ctx.check_props(a.props, b.props)
            if prop then
                if not w3 then
                    if prop == plan.target then
                        out[#out + 1] = {a = a.name, b = b.name, lv = lv, mine = (mine[a.name] and 1 or 0) + (mine[b.name] and 1 or 0)}
                    end
                else
                    for _, c in ipairs(w3) do
                        local lv3, prop3 = ctx.check_props({prop}, c.props)
                        if prop3 == plan.target then
                            out[#out + 1] = {a = a.name, b = b.name, mid = prop, c = c.name, lv = lv3,
                                mine = (mine[a.name] and 1 or 0) + (mine[b.name] and 1 or 0) + (mine[c.name] and 1 or 0)}
                        end
                    end
                end
            end
        end
    end
    table.sort(out, function(x, y)
        if x.mine ~= y.mine then return x.mine > y.mine end
        if x.a ~= y.a then return x.a < y.a end
        if x.b ~= y.b then return x.b < y.b end
        return (x.c or '') < (y.c or '')
    end)
    return out
end

local function plan_rows_h() return PLAN_ROWS * (ENTRY_H + 2) end

plan_body_h = function()
    if plan.mode == 'build' then
        return (ROW + GAP) * 3 + plan_rows_h() + GAP + ROW
    end
    return (ROW + GAP) * 5 + ROW + GAP + FIND_ROWS * (ENTRY_H + 2)
end

local function step_wt(col, d)
    plan.wt[col] = (plan.wt[col] - 1 + d) % #WT_ORDER + 1
    plan.scroll[col] = 0
    plan.fscroll = 0
    if plan.mode == 'build' then
        for c = col, 3 do plan.pick[c] = nil end
    end
    build()
end

local function wt_selector(prefix, col, x, y, w)
    add(prefix .. ':prev:' .. col, x, y, 24, ROW, {text = '<', on_click = function() step_wt(col, -1) end})
    add(prefix .. ':wt:' .. col, x + 28, y, w - 56, ROW, {color = C.group,
        text = GOLD .. WEAPON_TYPES[WT_ORDER[plan.wt[col]]] .. '\\cr'})
    add(prefix .. ':next:' .. col, x + w - 24, y, 24, ROW, {text = '>', on_click = function() step_wt(col, 1) end})
end

local function chain_summary()
    local parts = {}
    for col = 1, 3 do
        local p = plan.pick[col]
        if not p then break end
        if col == 1 then
            parts[#parts + 1] = WHITE .. p.name .. '\\cr'
        else
            local props, lv = after(col)
            parts[#parts + 1] = DIM .. ' > ' .. '\\cr' .. WHITE .. p.name .. '\\cr'
            if props then
                parts[#parts + 1] = DIM .. (' = Lv.%d '):format(lv) .. '\\cr' .. prop_text(props[1])
            else
                parts[#parts + 1] = ui.RED .. ' = no skillchain' .. '\\cr'
                break
            end
        end
    end
    if #parts == 0 then return DIM .. 'Pick a weapon skill in column 1, then 2 (and 3) to build a chain.' .. '\\cr' end
    return table.concat(parts)
end

build_plan = function()
    local y = Y_BODY
    add('pmode:build', PAD, y, 150, ROW, {text = 'Build a chain', on_click = function() plan.mode = 'build'; build() end})
    add('pmode:find', PAD + 154, y, 180, ROW, {text = 'Find weapon skills', on_click = function() plan.mode = 'find'; build() end})
    y = y + ROW + GAP
    local mine = owned()

    if plan.mode == 'build' then
        for col = 1, 3 do
            local x = PAD + (col - 1) * (COL_W + GAP)
            add('pcol:' .. col, x, y, COL_W, ROW, {color = C.group,
                text = DIM .. (col == 3 and 'Weapon skill 3 (optional)' or ('Weapon skill ' .. col)) .. '\\cr'})
            wt_selector('pb', col, x, y + ROW + GAP, COL_W)
            local ry = y + 2 * (ROW + GAP)
            local rows = build_rows(col)
            local need_prev = col > 1 and not after(col - 1)
            if need_prev then
                win:add_text('pneed:' .. col, x + 4, ry + 4, {text = DIM .. ui.wrap(col == 2 and 'Pick weapon skill 1 first.'
                    or 'Pick weapon skills 1 and 2 (and make a skillchain) first.', ui.chars(COL_W, cfg().font_size), 3) .. '\\cr'})
            else
                local n = math.floor((COL_W - 16) / (0.76 * cfg().font_size)) -- the measured width, so full names fit
                local name_w = n - 19
                plan.scroll[col] = math.max(0, math.min(plan.scroll[col], #rows - PLAN_ROWS))
                for r = 1, PLAN_ROWS do
                    local e = rows[plan.scroll[col] + r]
                    if not e then break end
                    local right
                    if col == 1 then right = props_text(e.props, true)
                    elseif e.prop then right = DIM .. ('Lv.%d '):format(e.lv) .. '\\cr' .. prop_text(e.prop)
                    else right = DIM .. '-' .. '\\cr' end
                    local name_col = (mine[e.name] and WHITE or DIM) .. ui.pad(e.name, name_w) .. '\\cr '
                    add(('pws:%d:%d'):format(col, r), x, ry + (r - 1) * (ENTRY_H + 2), COL_W - 8, ENTRY_H, {
                        color = C.entry, text_dy = 2, text = name_col .. right, data = e,
                        on_click = function()
                            local p = plan.pick[col]
                            if p and p.name == e.name then plan.pick[col] = nil else plan.pick[col] = e end
                            for c = col + 1, 3 do plan.pick[c] = nil end
                            build()
                        end})
                end
                local track_h = plan_rows_h() - 2
                add('ptrack:' .. col, x + COL_W - 6, ry, 6, track_h, {color = ui.C.track, label = false})
                local th, ty = track_h, 0
                if #rows > PLAN_ROWS then
                    th = math.max(10, math.floor(track_h * PLAN_ROWS / #rows))
                    ty = math.floor((track_h - th) * plan.scroll[col] / (#rows - PLAN_ROWS))
                end
                add('pthumb:' .. col, x + COL_W - 6, ry + ty, 6, th, {color = ui.C.thumb, label = false})
            end
        end
        local sy = y + 2 * (ROW + GAP) + plan_rows_h() + GAP
        add('psum', PAD, sy, W - 2 * PAD, ROW, {color = C.group, text = chain_summary()})
        return
    end

    -- Find mode: skillchain to make
    local tw = math.floor((W - 2 * PAD - 6 * GAP) / 7)
    for i, t in ipairs(TARGETS) do
        local col = (i - 1) % 7
        local row = math.floor((i - 1) / 7)
        add('ptgt:' .. t, PAD + col * (tw + GAP), y + row * (ROW + GAP), tw, ROW, {text = prop_text(t),
            on_click = function() plan.target = t; plan.fscroll = 0; build() end})
    end
    y = y + 2 * (ROW + GAP)
    -- Weapons
    local ww = math.floor((W - 2 * PAD - 2 * GAP) / 3)
    for col = 1, 3 do
        local x = PAD + (col - 1) * (ww + GAP)
        if col < 3 or plan.third then
            wt_selector('pf', col, x, y, ww)
        end
    end
    add('pf:third', PAD + 2 * (ww + GAP), y + ROW + GAP, ww, ROW, {
        text = plan.third and 'Remove weapon 3' or 'Add weapon 3',
        on_click = function() plan.third = not plan.third; plan.fscroll = 0; build() end})
    y = y + 2 * (ROW + GAP)
    local results = find_rows()
    plan.fscroll = math.max(0, math.min(plan.fscroll, #results - FIND_ROWS))
    add('pf:count', PAD, y, W - 2 * PAD, ROW, {color = C.group, text = ('%s%d way%s to make %s\\cr%s'):format(
        DIM, #results, #results == 1 and '' or 's', '\\cr' .. prop_text(plan.target),
        DIM .. '   (weapon skills you have on this job are listed first, in white)' .. '\\cr')})
    y = y + ROW + GAP
    local mine2 = mine
    for r = 1, FIND_ROWS do
        local e = results[plan.fscroll + r]
        if not e then break end
        local function nm(s) return (mine2[s] and WHITE or DIM) .. s .. '\\cr' end
        local line = nm(e.a) .. DIM .. '  >  ' .. '\\cr' .. nm(e.b)
        if e.c then
            line = line .. DIM .. '  = ' .. '\\cr' .. prop_text(e.mid) .. DIM .. '  >  ' .. '\\cr' .. nm(e.c)
        end
        add('pfr:' .. r, PAD, y + (r - 1) * (ENTRY_H + 2), W - 2 * PAD - 10, ENTRY_H, {color = C.entry, text_dy = 2, text = line})
    end
    if #results == 0 then
        win:add_text('pf:none', PAD + 4, y + 4, {text = DIM .. 'No combination of these weapon types makes ' .. '\\cr' ..
            prop_text(plan.target) .. DIM .. '. Try other weapons, or add a third.' .. '\\cr'})
    end
    local track_h = FIND_ROWS * (ENTRY_H + 2) - 2
    add('pftrack', W - PAD - 6, y, 6, track_h, {color = ui.C.track, label = false})
    local th, ty = track_h, 0
    if #results > FIND_ROWS then
        th = math.max(10, math.floor(track_h * FIND_ROWS / #results))
        ty = math.floor((track_h - th) * plan.fscroll / (#results - FIND_ROWS))
    end
    add('pfthumb', W - PAD - 6, y + ty, 6, th, {color = ui.C.thumb, label = false})
end

-- Mouse wheel over a planner list
plan_wheel = function(x, y, delta)
    local ox = cfg().pos.x
    local step = delta > 0 and -3 or 3
    if plan.mode == 'build' then
        local col = math.floor((x - ox - PAD) / (COL_W + GAP)) + 1
        if col < 1 or col > 3 then return false end
        local max = math.max(0, #build_rows(col) - PLAN_ROWS)
        local new = math.max(0, math.min(max, plan.scroll[col] + step))
        if new ~= plan.scroll[col] then plan.scroll[col] = new; build() end
        return true
    end
    local max = math.max(0, #find_rows() - FIND_ROWS)
    local new = math.max(0, math.min(max, plan.fscroll + step))
    if new ~= plan.fscroll then plan.fscroll = new; build() end
    return true
end

local HELP = {
    job = 'Click a weapon skill on the left, then click a list on the right to add it. Click a weapon skill ' ..
          'in a list to remove it; right-click it to move it one place earlier. Hover a weapon skill to see ' ..
          'the skillchains it makes with your others. Changes save straight away.',
    plan = 'Build a chain: pick a weapon type and weapon skill in each column; columns 2 and 3 show what each ' ..
           'weapon skill makes after the one before, best first. Find weapon skills: pick a skillchain and ' ..
           'weapon types to list every combination that makes it. Scroll lists with the mouse wheel.',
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
    if state.tab == 'job' then build_job() elseif state.tab == 'plan' then build_plan() else build_session() end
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
        elseif id:sub(1, 6) == 'pmode:' then
            ui.set_color(wdg, id == 'pmode:' .. plan.mode and ui.C.active or hover_or(id, ui.C.button))
        elseif id:sub(1, 5) == 'ptgt:' then
            ui.set_color(wdg, id == 'ptgt:' .. plan.target and ui.C.active or hover_or(id, ui.C.button))
        elseif id:sub(1, 4) == 'pws:' and wdg.data then
            local col = tonumber(id:match('^pws:(%d+)'))
            local p = plan.pick[col]
            ui.set_color(wdg, p and p.name == wdg.data.name and C.armed or hover_or(id, C.entry))
        elseif id:match(':prev:') or id:match(':next:') or id == 'pf:third' then
            ui.set_color(wdg, hover_or(id, ui.C.button))
        elseif id == 'job:prev' or id == 'job:next' or id == 'job:cur' or id == 'help' or id == 'close' then
            ui.set_color(wdg, hover_or(id, ui.C.button))
        end
    end

    if state.tab == 'session' and win:get('sdesc:text') then
        win:set_text('sdesc:text', session_desc())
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
            if state.tab == 'plan' then return plan_wheel(x, y, delta) end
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
