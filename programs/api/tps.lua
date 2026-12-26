local json = require("/programs/api/json")

local function bind(func, arg)
    return function (...)
        return func(arg, ...)
    end
end

local function read_meter(meter)
    local gt = os.epoch("ingame")
    local rt = os.epoch("utc")
    local delta_gt = (gt - meter.start_gt) / 72000
    local delta_rt = (rt - meter.start_rt) / 1000
    return 20 * delta_gt / delta_rt, delta_rt
end

local function reset_meter(meter)
    meter.start_gt = os.epoch("ingame")
    meter.start_rt = os.epoch("utc")
end

local function start()
    local meter = {
        start_gt = os.epoch("ingame"),
        start_rt = os.epoch("utc")
    }
    meter.read = bind(read_meter, meter)
    meter.reset = bind(reset_meter, meter)
    return meter
end

local function tps_track_live()
    local meter = start()
    sleep(0.05)
    return meter.read()
end

local function load_meter(file)
    if not type(file) == "string" then
        return nil
    end
    if fs.exists(file) and not fs.isDir(file) then
        local m = json.load(file)
        if type(m) == "table" and type(m["start"]) == "table" and type(m["start"]["rt"]) == "number" and type(m["start"]["gt"]) == "number" then
            local meter = {
                start_gt = m["start"]["gt"],
                start_rt = m["start"]["rt"]
            }
            meter.read = bind(read_meter, meter)
            meter.reset = bind(reset_meter, meter)
            return meter
        end
    end
    return nil
end

local function save_meter(meter, file)
    if not type(file) == "string" then
        return nil
    end
    if not fs.isDir(file) then
        local m = {
            start = {
                gt = meter.start_gt,
                rt = meter.start_rt
            }
        }
        json.save(m, file)
    end
end

return {
    live = tps_track_live,
    start = start,
    load_meter = load_meter,
    save_meter = save_meter
}