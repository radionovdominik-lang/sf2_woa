-- Milestone log.  Every line goes to Eclipse's Player.log through sf2.log and
-- is mirrored to ModData/sf2_preface/evidence.log for the acceptance report.
local sf2 = require("sf2")

local M = { prefix = "[SF2P]" }
local cache = nil

local function load_cache()
    if cache == nil then
        local ok, text = nil, nil
        -- sf2.files.read returns nil for a fresh install; it does not raise.
        cache = sf2.files.read("evidence.log") or ""
    end
    return cache
end

function M.log(message)
    local line = M.prefix .. " " .. tostring(message)
    sf2.log.info(line)
    local old = load_cache()
    if #old > 900000 then old = "" end
    cache = old .. line .. "\n"
    sf2.files.write("evidence.log", cache)
end

function M.warn(message)
    local line = M.prefix .. " WARN " .. tostring(message)
    sf2.log.warn(line)
    local old = load_cache()
    cache = old .. line .. "\n"
    sf2.files.write("evidence.log", cache)
end

function M.reset()
    cache = ""
    sf2.files.write("evidence.log", "")
end

return M
