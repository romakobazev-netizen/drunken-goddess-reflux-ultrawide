local dir = debug.getinfo(1, 'S').source:sub(2):match('^(.*[\\/])')
local ultrawide = dofile(dir .. 'ultrawide.lua')
local scheduled = false
local reported = {}

LoopAsync(80, function()
    if scheduled then return false end
    scheduled = true
    ExecuteInGameThread(function()
        local ok, err = pcall(ultrawide.update)
        scheduled = false
        if not ok and not reported[err] then
            reported[err] = true
            print('[Drunken Goddess Ultrawide] ' .. tostring(err) .. '\n')
        end
    end)
    return false
end)

print('[Drunken Goddess Ultrawide 1.0.5] loaded\n')
