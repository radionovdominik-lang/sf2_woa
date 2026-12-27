-- The music of the mod's screens ("A World of Assassination").
--
-- The game's API can start and stop a sound, but it cannot start one from the middle, cannot tell
-- how far it has played, and gives mods no clock outside a fight. So:
--   * the track ships as copies that start every GRID seconds (assets/audio/fl_theme_NN.ogg). Each one
--     plays to the end of the track, goes on from its beginning and so holds all of it.
--     Every copy already has a one-second fade in and a one-second fade out painted into it;
--   * how long the music has played is measured with silent sounds of known lengths: the ones that
--     are still playing and the ones that have ended show how much time went by since the last press;
--   * leaving the menu swaps the music for a one-second fading tail of the same moment
--     (assets/audio/fl_tail_NN.ogg).
-- The game's own music is silenced while the menu is open.

local Music = {}

-- Set to false for no menu music at all.
Music.ENABLED = true
Music.VOLUME = 0.85
-- Off while the player has set the volume to 0 on the Settings screen.
Music.on = true

-- Must match the files in assets/audio.
local GRID, STARTS = 10, 23            -- a copy of the track starts every GRID seconds
local TRACK = 226.25                   -- every copy is the whole track, turned to begin at its own second
local TAIL_GRID, TAILS = 5, 46

-- The silent stopwatch: file length / pitch = the moment the sound ends, in seconds.
local TICK_A, TICK_B = 1.5, 30
-- They end after 0.75, 2, 4.5, 9, 16, 26, 40, 58, 80, 106, 138, 176 and 220 seconds.
local MARKS = {
    { TICK_A, 2 }, { TICK_A, 0.75 }, { TICK_A, 0.3333 }, { TICK_A, 0.1667 },
    { TICK_B, 1.875 }, { TICK_B, 1.154 }, { TICK_B, 0.75 }, { TICK_B, 0.5172 }, { TICK_B, 0.375 },
    { TICK_B, 0.283 }, { TICK_B, 0.2174 }, { TICK_B, 0.1705 }, { TICK_B, 0.1364 },
}

local themes, tails = {}, {}
local tick_a, tick_b = nil, nil

local playing = nil        -- the instance of the music
local base = 0
local elapsed = 0          -- how long the current instance had played when the stopwatch was started
local since = 0            -- what the stopwatch showed when it was read last
local marks = {}
-- The music must never take the menu down with it. There is no pcall, so a call into the sounds that
-- did not come back leaves `busy` set; the next call sees it and the music stays off until restart.
local busy, broken = false, false
local last_second = nil    -- where the music stopped, once it has stopped in this session

local function two(n)
    return (n < 10 and "0" or "") .. tostring(n)
end

local function begin()
    if busy then
        broken = true
    end
    if broken then
        return false
    end
    busy = true
    return true
end

function Music.is_broken()
    return broken
end

function Music.preload(sf2)
    if not Music.ENABLED or type(sf2.audio) ~= "table" or type(sf2.audio.try_play) ~= "function"
        or type(sf2.audio.stop) ~= "function" or type(sf2.audio.is_playing) ~= "function" then
        Music.ENABLED = false
        return
    end
    for i = 0, STARTS - 1 do
        themes[i] = sf2.assets.audio("audio/fl_theme_" .. two(i))
    end
    for i = 0, TAILS - 1 do
        tails[i] = sf2.assets.audio("audio/fl_tail_" .. two(i))
    end
    tick_a = sf2.assets.audio("audio/fl_tick_a")
    tick_b = sf2.assets.audio("audio/fl_tick_b")
end

local owed = false         -- the game is still waiting for its own music

local function game_music(sf2, volume)
    if type(sf2.audio.set_game_volume) == "function" then
        sf2.audio.set_game_volume { music = volume }
    end
    owed = false
end

local function stop_marks(sf2)
    for i = 1, #marks do
        sf2.audio.stop(marks[i].sound)
    end
    marks = {}
end

local function start_marks(sf2)
    for i = 1, #MARKS do
        local file, pitch = MARKS[i][1], MARKS[i][2]
        local sound = sf2.audio.try_play(file == TICK_A and tick_a or tick_b, { volume = 0, pitch = pitch, clock = "real" })
        if sound then
            marks[#marks + 1] = { sound = sound, at = file / pitch }
        end
    end
end

-- Seconds since the stopwatch was started: between the last mark that ended and the first still playing.
local function read_marks(sf2)
    local low, high = 0, nil
    for i = 1, #marks do
        if sf2.audio.is_playing(marks[i].sound) then
            if high == nil or marks[i].at < high then high = marks[i].at end
        elseif marks[i].at > low then
            low = marks[i].at
        end
    end
    if high == nil then
        return low, low
    end
    return (low + high) * 0.5, low
end

-- Called on every press and every new screen. The stopwatch is started anew only once it has run
-- for a while: a dozen sounds stopped and started on every quick press would cost frames.
local function do_tick(sf2)
    if playing == nil then
        return
    end
    local low
    since, low = read_marks(sf2)
    if low >= 4.5 then
        elapsed, since = elapsed + since, 0
        stop_marks(sf2)
        start_marks(sf2)
    end
end

-- The second of the track that is heard now.
function Music.second()
    return (base + elapsed + since) % TRACK
end

-- A screen of the mod is open. saved: the second kept in the save.
local function do_enter(sf2, saved)
    if not Music.ENABLED or themes[0] == nil then
        return
    end
    if playing ~= nil and sf2.audio.is_playing(playing) then
        do_tick(sf2)
        return
    end
    local from = last_second or tonumber(saved) or 0
    local k = math.floor(from / GRID + 0.5)
    if k < 0 or k >= STARTS then
        k = 0
    end
    stop_marks(sf2)
    playing = sf2.audio.try_play(themes[k], { volume = Music.VOLUME, loop = true, clock = "real" })
    if playing == nil then
        return
    end
    base, elapsed, since = k * GRID, 0, 0
    start_marks(sf2)
    game_music(sf2, 0)
end

-- The menu is being left: the music fades and its place is remembered. Returns that second, or nil.
local function do_leave(sf2)
    if playing == nil then
        return nil
    end
    local second = nil
    if sf2.audio.is_playing(playing) then
        since = read_marks(sf2)
        second = math.floor(Music.second())
        last_second = second
        sf2.audio.stop(playing)
        stop_marks(sf2)
        local k = math.floor(second / TAIL_GRID + 0.5)
        if k >= TAILS then k = TAILS - 1 end
        sf2.audio.try_play(tails[k], { volume = Music.VOLUME, clock = "real" })
    end
    marks = {}
    playing = nil
    game_music(sf2, 1)
    return second
end

-- The screens were taken away by the game: a new scene, or an error in a screen. The API does not let
-- a closing screen start sounds, so nothing is played here: the place is remembered, and the game
-- gets its music back at once (settle) or at the next event of the game.
local function do_lost(sf2, scene_gone)
    if playing == nil then
        return
    end
    last_second = math.floor(Music.second())
    local left, old = playing, marks
    playing, marks = nil, {}
    owed = true
    if not scene_gone then
        sf2.audio.stop(left)
        for i = 1, #old do
            sf2.audio.stop(old[i].sound)
        end
    end
end

function Music.tick(sf2)
    if Music.ENABLED and begin() then
        do_tick(sf2)
        busy = false
    end
end

function Music.enter(sf2, saved)
    if Music.ENABLED and Music.on and begin() then
        do_enter(sf2, saved)
        busy = false
    end
    if playing == nil then
        Music.settle(sf2)
    end
end

function Music.leave(sf2)
    if not Music.ENABLED then
        return nil
    end
    if begin() then
        local second = do_leave(sf2)
        busy = false
        return second
    end
    -- Switched off after a failure: only make sure that nothing goes on playing.
    local left = playing
    playing = nil
    if left ~= nil then
        sf2.audio.stop(left)
        game_music(sf2, 1)
    end
    return nil
end

function Music.lost(sf2, scene_gone)
    if Music.ENABLED and begin() then
        do_lost(sf2, scene_gone)
        busy = false
    end
end

-- Gives the game its music back if a screen went away without doing it.
function Music.settle(sf2)
    if owed then
        game_music(sf2, 1)
    end
end

-- The game's music is kept silent while a fight loads: a loading game stutters, and its music would
-- start over and repeat itself. Whoever hushes it brings it back with settle or come_in.
function Music.hush(sf2)
    game_music(sf2, 0)
    owed = true
end

-- share: 0 to 1, how loud the game's hushed music is by now.
function Music.come_in(sf2, share)
    if owed then
        game_music(sf2, share)
        owed = share < 1
    end
end

-- percent: 0 (off) to 100.
function Music.set_volume(sf2, percent)
    Music.on = percent > 0
    Music.VOLUME = percent / 100
    if playing ~= nil and Music.on and type(sf2.audio.set_volume) == "function" then
        sf2.audio.set_volume(playing, Music.VOLUME)
    end
end

return Music
