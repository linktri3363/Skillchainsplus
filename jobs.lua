--[[
    SkillchainsPlus job setup storage.

    Each character's weapon skill lists live in data/<Character>_jobs.lua, a plain Lua table the
    addon reads and writes (and the setup UI will edit). Older versions used a hand-written
    <Character>.lua with a jobvar() function; SkillchainsPlus converts that automatically the
    first time it loads, and leaves the old file untouched.
]]

local jobs = {}

jobs.VERSION = 1

jobs.JOBS = {'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG',
             'SAM','NIN','DRG','SMN','BLU','COR','PUP','DNC','SCH','GEO','RUN'}

-- Per-job lists, in the order they're written to the file
jobs.LISTS = {'defaultws','tpws','spamws','cleavews','starterws','preferws','chainaffws','petws'}

-- Per-job single values
jobs.SINGLES = {'amws','fastcast','nukeswap'}

-- Shared settings, with defaults
jobs.GENERAL = {
    {key = 'bursttime', default = 1.5},
    {key = 'tagdelay',  default = 0.5},
    {key = 'interval',  default = 0.1},
    {key = 'bstrecast', default = 10},
    {key = 'smnrecast', default = 30},
}

function jobs.path(char_name)
    return windower.addon_path .. 'data/' .. char_name .. '_jobs.lua'
end

function jobs.legacy_path(char_name)
    return windower.addon_path .. char_name .. '.lua'
end

function jobs.template_path()
    return windower.addon_path .. 'data/auto.lua'
end

local function exists(path)
    local f = io.open(path, 'r')
    if f then f:close() return true end
    return false
end
jobs.exists = exists

-- Returns the data table, or nil and an error message
function jobs.load(char_name)
    local path = jobs.path(char_name)
    if not exists(path) then return nil, 'missing' end
    local chunk, err = loadfile(path)
    if not chunk then return nil, err end
    local ok, data = pcall(chunk)
    if not ok or type(data) ~= 'table' then return nil, ok and 'file does not return a table' or data end
    data.jobs = data.jobs or {}
    data.general = data.general or {}
    return data
end

local function copy_list(t)
    local out = {}
    for _, v in ipairs(type(t) == 'table' and t or {}) do
        if type(v) == 'string' and v ~= '' then out[#out + 1] = v end
    end
    return out
end
jobs.copy_list = copy_list

-- ---------------------------------------------------------------------------
-- Writing
-- ---------------------------------------------------------------------------
local function q(v)
    if type(v) == 'string' then return ('%q'):format(v) end
    return tostring(v)
end

local function list_str(t)
    local parts = {}
    for i, v in ipairs(t or {}) do parts[i] = q(v) end
    return '{' .. table.concat(parts, ', ') .. '}'
end

function jobs.serialize(data, char_name)
    local out = {}
    local function w(s) out[#out + 1] = s end
    w('-- SkillchainsPlus job setup for ' .. (char_name or '?') .. '.')
    w('-- Written by SkillchainsPlus. You can edit it by hand: save, then //sc reload in game.')
    w('-- Lists are checked in order; the first weapon skill you can use right now is picked.')
    w('return {')
    w('    version = ' .. jobs.VERSION .. ',')
    w('')
    w('    general = {')
    for _, g in ipairs(jobs.GENERAL) do
        local v = data.general[g.key]
        if v == nil then v = g.default end
        w(('        %s = %s,'):format(g.key, q(v)))
    end
    w('    },')
    w('')
    w('    jobs = {')
    for _, job in ipairs(jobs.JOBS) do
        local j = data.jobs[job] or {}
        w(('        %s = {'):format(job))
        for _, key in ipairs(jobs.LISTS) do
            w(('            %-10s = %s,'):format(key, list_str(j[key])))
        end
        for _, key in ipairs(jobs.SINGLES) do
            if j[key] ~= nil then
                w(('            %-10s = %s,'):format(key, q(j[key])))
            end
        end
        w('        },')
    end
    w('    },')
    w('}')
    return table.concat(out, '\n') .. '\n'
end

function jobs.save(data, char_name)
    local f, err = io.open(jobs.path(char_name), 'w')
    if not f then return false, err end
    f:write(jobs.serialize(data, char_name))
    f:close()
    return true
end

-- Copies the current file aside before it's replaced (data/<Character>_jobs.backup.lua)
function jobs.backup(char_name)
    local src = io.open(jobs.path(char_name), 'r')
    if not src then return false end
    local text = src:read('*a')
    src:close()
    local dst = io.open(windower.addon_path .. 'data/' .. char_name .. '_jobs.backup.lua', 'w')
    if not dst then return false end
    dst:write(text)
    dst:close()
    return true
end

-- ---------------------------------------------------------------------------
-- Converting an old jobvar() config
-- ---------------------------------------------------------------------------
--[[
    Loads an old-style config file and runs its jobvar() once per job, recording what it sets.
    `io` is a table of three functions supplied by SkillchainsPlus, because the addon's job
    settings are globals in its own environment:
        clear()        - reset every job global to empty
        read()         - return {defaultws = ..., amws = ..., fastcast = ..., ...}
        read_general() - return {bursttime = ..., ...}
        set_job(job)   - make jobvar() see `job` as the current main job
]]
function jobs.convert(path, io_fns)
    local chunk, err = loadfile(path)
    if not chunk then return nil, err end

    local previous = jobvar
    local ok, load_err = pcall(chunk)
    if not ok then jobvar = previous return nil, load_err end
    local legacy = jobvar
    jobvar = previous
    if type(legacy) ~= 'function' then return nil, 'no jobvar() function in ' .. path end

    local data = {version = jobs.VERSION, general = {}, jobs = {}}
    for _, job in ipairs(jobs.JOBS) do
        io_fns.clear()
        io_fns.set_job(job)
        local run_ok, run_err = pcall(legacy)
        if not run_ok then return nil, ('%s section: %s'):format(job, tostring(run_err)) end
        local got = io_fns.read()
        local entry = {}
        for _, key in ipairs(jobs.LISTS) do entry[key] = copy_list(got[key]) end
        for _, key in ipairs(jobs.SINGLES) do
            local v = got[key]
            if v ~= nil and v ~= '' then entry[key] = v end
        end
        data.jobs[job] = entry
    end
    local general = io_fns.read_general()
    for _, g in ipairs(jobs.GENERAL) do
        if general[g.key] ~= nil then data.general[g.key] = general[g.key] end
    end
    return data
end

return jobs
