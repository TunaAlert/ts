local tps = require("/programs/api/tps")

local function usage()
    print("Usage:")
    print("  tps now      or")
    print("  tps track    or")
    print("  tps start    or")
    print("  tps stop     ")
end

local function track()
    local stop = false
    local meter = tps.start()
    local lines = 0
    lines = lines + print("--.--")
    lines = lines + print("Press any key to stop tracking")
    local pos = {term.getCursorPos()}
    term.setCursorPos(1, pos[2] - lines)
    while not stop do
        local timer = os.startTimer(0.5)
        local event
        repeat
            event = {os.pullEvent()}
        until (event[1] == "timer" and event[2] == timer) or event[1] == "key"
        os.cancelTimer(timer)
        stop = event[1] == "key"
        if not stop then
            local tps = meter.read()
            meter.reset()
            term.setCursorPos(1, pos[2] - lines)
            term.clearLine()
            term.write(("%.2f"):format(tps))
        end
    end
    for i = lines-1, 0, -1 do
        term.setCursorPos(1, pos[2]-i)
        term.clearLine()
    end
    term.setCursorPos(1, pos[2]-lines+1)
end

local function start_measurement()
    local meter = tps.start()
    tps.save_meter(meter, "/tmp/tps.json")
end

local function stop_measurement()
    local meter = tps.load_meter("/tmp/tps.json")
    if meter == nil then
        print("No meter running")
    else
        local tps, time = meter.read()
        print(("tps: %.2f over %.1f seconds"):format(tps, time))
        fs.delete("/tmp/tps.json")
    end
end

if #arg == 1 then
    if arg[1] == "now" then
        print(("%.2f"):format(tps.live()))
    elseif arg[1] == "track" then
        track()
    elseif arg[1] == "start" then
        start_measurement()
    elseif arg[1] == "stop" then
        stop_measurement()
    end
elseif #arg == 2 then
    --TMP
    usage()
else
    usage()
end