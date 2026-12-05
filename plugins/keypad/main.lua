-- Keypad для Up!: клавиатура и геймпад -> сигналы, клавиши, переменные.

local ENGINE = [==[
if not _G._pad then
local P = {}
_G._pad = P
local abs, max, min = math.abs, math.max, math.min
local function num(v, d) return tonumber(v) or d or 0 end

local function norm(s)
    return (tostring(s or ""):lower():gsub("[%s_%-]", ""))
end

local BTN = {
    a = "a", cross = "a", b = "b", circle = "b", x = "x", square = "x", y = "y", triangle = "y",
    back = "back", select = "back", share = "back", start = "start", options = "start", guide = "guide", home = "guide",
    l3 = "leftstick", leftstick = "leftstick", r3 = "rightstick", rightstick = "rightstick",
    lb = "leftshoulder", l1 = "leftshoulder", leftshoulder = "leftshoulder",
    rb = "rightshoulder", r1 = "rightshoulder", rightshoulder = "rightshoulder",
    up = "dpup", dpup = "dpup", down = "dpdown", dpdown = "dpdown", left = "dpleft", dpleft = "dpleft",
    right = "dpright", dpright = "dpright",
}
-- оси: имя -> {ось, знак}; Y левого/правого стика: вверх = плюс
local AX = {
    leftx = {"leftx", 1}, lefty = {"lefty", -1}, rightx = {"rightx", 1}, righty = {"righty", -1},
    lt = {"triggerleft", 1}, l2 = {"triggerleft", 1}, triggerleft = {"triggerleft", 1},
    rt = {"triggerright", 1}, r2 = {"triggerright", 1}, triggerright = {"triggerright", 1},
}
local DIR = {
    lsup = {"lefty", -1}, lsdown = {"lefty", 1}, lsleft = {"leftx", -1}, lsright = {"leftx", 1},
    rsup = {"righty", -1}, rsdown = {"righty", 1}, rsleft = {"rightx", -1}, rsright = {"rightx", 1},
}
local ALL = {"a", "b", "x", "y", "back", "start", "guide", "leftstick", "rightstick", "leftshoulder", "rightshoulder",
    "dpup", "dpdown", "dpleft", "dpright"}

function P.reset()
    P.binds, P.kbinds, P.sig, P.watch, P.vk = {}, {}, {}, {}, {}
    P.dz = 0.2
    P.last = ""
    P.prevAll = {}
    P.t = nil
end

local function pad(n)
    local list = {}
    if love.joystick and love.joystick.getJoysticks then
        for _, j in ipairs(love.joystick.getJoysticks()) do
            if j.isGamepad and j:isGamepad() then list[#list + 1] = j end
        end
    end
    return list[n]
end

-- возвращает held(bool), value(-1..1)
local function read(src, js)
    if src.key then
        local d = (P.rawDown or love.keyboard.isDown)(src.key)
        return d and true or false, d and 1 or 0
    end
    if src.keys then
        local d = P.rawDown or love.keyboard.isDown
        local v = (d(src.keys[2]) and 1 or 0) - (d(src.keys[1]) and 1 or 0)
        return v ~= 0, v
    end
    if not js then return false, 0 end
    if src.btn then
        local d = js:isGamepadDown(src.btn)
        return d, d and 1 or 0
    end
    local v = js:getGamepadAxis(src.axis) * src.sign
    if src.dir then
        local on = v > 0.5
        return on, on and 1 or 0
    end
    if src.trig then
        return v > 0.5, v
    end
    if abs(v) < P.dz then v = 0 end
    return abs(v) > 0.5, v
end

local function parse(name, digital)
    local k = norm(name)
    if BTN[k] then return {btn = BTN[k]} end
    if DIR[k] then return {axis = DIR[k][1], sign = DIR[k][2], dir = true} end
    if AX[k] then
        local a = AX[k]
        return {axis = a[1], sign = a[2], trig = (a[1] == "triggerleft" or a[1] == "triggerright"), dir = digital and not (a[1] == "triggerleft" or a[1] == "triggerright")}
    end
end

local function sigOf(name)
    name = tostring(name)
    if not P.sig[name] then P.sig[name] = {held = false, val = 0, press = false, release = false, label = ""} end
    return P.sig[name]
end

function P.bind(button, sigName, n)
    local src = parse(button, true)
    if not src then print("Геймпад: неизвестная кнопка " .. tostring(button)) return end
    P.binds[#P.binds + 1] = {src = src, sig = tostring(sigName), n = math.max(1, math.floor(n))}
    local s = sigOf(sigName)
    if s.label == "" then s.label = tostring(button):upper() else s.label = s.label .. " / " .. tostring(button):upper() end
end

function P.axis(axisName, sigName, n)
    local src = parse(axisName, false)
    if not src then print("Геймпад: неизвестная ось " .. tostring(axisName)) return end
    P.binds[#P.binds + 1] = {src = src, sig = tostring(sigName), n = math.max(1, math.floor(n))}
    sigOf(sigName).label = tostring(axisName):upper()
end

function P.keybind(key, sigName)
    key = tostring(key):lower()
    P.binds[#P.binds + 1] = {src = {key = key}, sig = tostring(sigName), n = 1}
    local s = sigOf(sigName)
    s.label = (s.label == "" and "" or s.label .. " / ") .. key:upper()
end

function P.keyaxis(neg, pos, sigName)
    neg, pos = tostring(neg):lower(), tostring(pos):lower()
    P.binds[#P.binds + 1] = {src = {keys = {neg, pos}}, sig = tostring(sigName), n = 1}
    sigOf(sigName).label = neg:upper() .. " / " .. pos:upper()
end

function P.key(button, key, n)
    local src = parse(button, true)
    if not src then print("Геймпад: неизвестная кнопка " .. tostring(button)) return end
    P.kbinds[#P.kbinds + 1] = {src = src, key = tostring(key), n = math.max(1, math.floor(n)), on = false}
end

function P.unbind(sigName)
    sigName = tostring(sigName)
    if sigName == "" or sigName == "*" then
        P.binds, P.kbinds, P.sig = {}, {}, {}
        for _, k in pairs(P.vk) do end
        P.vk = {}
        return
    end
    for i = #P.binds, 1, -1 do if P.binds[i].sig == sigName then table.remove(P.binds, i) end end
    P.sig[sigName] = nil
end

function P.watchVar(sigName, setter)
    P.watch[#P.watch + 1] = {sig = tostring(sigName), set = setter}
end

function P.rumble(n, power, secs)
    local js = pad(math.max(1, math.floor(n)))
    if js and js.setVibration then pcall(js.setVibration, js, min(1, max(0, power)), min(1, max(0, power)), max(0.05, secs)) end
end

function P.poll()
    local now = love.timer.getTime()
    if P.t == now then return end
    P.t = now
    for _, s in pairs(P.sig) do s.nheld, s.nval = false, 0 end
    for _, b in ipairs(P.binds) do
        local held, v = read(b.src, pad(b.n))
        local s = P.sig[b.sig]
        if s then
            if held then s.nheld = true end
            if abs(v) > abs(s.nval) then s.nval = v end
        end
    end
    for _, s in pairs(P.sig) do
        s.press = s.nheld and not s.held
        s.release = s.held and not s.nheld
        s.held, s.val = s.nheld, s.nval
    end
    for _, w in ipairs(P.watch) do
        local s = P.sig[w.sig]
        if s then pcall(w.set, s.val) end
    end
    for _, kb in ipairs(P.kbinds) do
        local held = read(kb.src, pad(kb.n))
        if held and not kb.on then
            kb.on = true
            P.vk[kb.key] = (P.vk[kb.key] or 0) + 1
            if love.keypressed then pcall(love.keypressed, kb.key, kb.key, false) end
        elseif not held and kb.on then
            kb.on = false
            P.vk[kb.key] = max(0, (P.vk[kb.key] or 1) - 1)
            if love.keyreleased then pcall(love.keyreleased, kb.key, kb.key) end
        end
    end
    local js = pad(1)
    for i = 1, 4 do
        local j = pad(i)
        if j then
            for _, bn in ipairs(ALL) do
                local id = i .. bn
                local d = j:isGamepadDown(bn)
                if d and not P.prevAll[id] then P.last = bn end
                P.prevAll[id] = d
            end
        end
    end
end

function P.install(object)
    if not P.hooked then
        P.hooked = true
        local oldUpd = love.update
        love.update = function(...)
            if oldUpd then oldUpd(...) end
            local ok, err = pcall(P.poll)
            if not ok and P.lastErr ~= err then P.lastErr = err print("Gamepad error: " .. tostring(err)) end
        end
        local oldDown = love.keyboard.isDown
        P.rawDown = oldDown
        love.keyboard.isDown = function(...)
            for _, k in ipairs({...}) do
                if (P.vk[k] or 0) > 0 then return true end
            end
            return oldDown(...)
        end
    end
    if object and not object._padHook then
        object._padHook = true
        local old = object.draw
        object.draw = function(self, ...)
            if old then old(self, ...) end
            pcall(P.poll)
        end
    end
end

function P.get(raw)
    local k = tostring(raw)
    local kind, name = k:match("^(%a+):(.*)$")
    kind = kind and kind:lower() or k:lower()
    if kind == "held" then local s = P.sig[name] return s and s.held and 1 or 0
    elseif kind == "press" then local s = P.sig[name] return s and s.press and 1 or 0
    elseif kind == "release" then local s = P.sig[name] return s and s.release and 1 or 0
    elseif kind == "axis" then local s = P.sig[name] return s and s.val or 0
    elseif kind == "label" then local s = P.sig[name] return s and s.label or ""
    elseif kind == "connected" then return pad(math.max(1, math.floor(num(name, 1)))) and 1 or 0
    elseif kind == "name" then local j = pad(math.max(1, math.floor(num(name, 1)))) return j and j:getName() or ""
    elseif kind == "last" then return P.last
    elseif kind == "count" then local n = 0 while pad(n + 1) do n = n + 1 end return n end
    return 0
end

P.reset()
end
]==]

return {
    id = "keypad_ctrl",
    name = "Keypad",
    author = "Claude",

    onInit = function(plugin)
        local cB = {0.4, 0.5, 0.95, 1}
        local cK = {0.3, 0.75, 0.55, 1}
        local cV = {0.6, 0.4, 0.9, 1}
        local cD = {0.95, 0.29, 0.33, 1}

        local cat = newCategory("Keypad", {color = cB})

        local function T(default, label)
            return {{kind = "text", default = default, label = label}}
        end

        local vn = 0
        local function mk(id, text, color, params, body, withEngine)
            cat:addBlock({
                id = id, text = text, type = "block", color = color, params = params,
                generateCode = function(ctx)
                    local f = {}
                    for i = 1, #params do f[i] = ctx.formula(i) end
                    local function N(i) return "(tonumber(" .. f[i] .. ") or 0)" end
                    local function S(i) return "tostring(" .. f[i] .. ")" end
                    local code = (withEngine and (ENGINE .. "\n") or "") ..
                        "if _G._pad then local G = _G._pad " .. body(N, S, f) .. " end"
                    ctx.add(code)
                    return ctx.getCode()
                end
            })
        end

        mk("pad_start", "Keypad: включить (1 раз)", cB, {T("0.2", "Мёртвая зона стика")},
            function(N) return "G.reset() G.dz = math.max(0, math.min(0.9, " .. N(1) .. ")) G.install(object)" end, true)

        mk("pad_bind", "Кнопка → сигнал", cB,
            {T("A", "Кнопка"), T("jump", "Сигнал"), T("1", "Игрок №")},
            function(N, S) return "G.bind(" .. S(1) .. ", " .. S(2) .. ", " .. N(3) .. ")" end)

        mk("pad_keysig", "Клавиша → сигнал", cK,
            {T("space", "Клавиша"), T("jump", "Сигнал")},
            function(N, S) return "G.keybind(" .. S(1) .. ", " .. S(2) .. ")" end)

        mk("pad_keyaxis", "Две клавиши → ось (число)", cK,
            {T("a", "Минус (влево)"), T("d", "Плюс (вправо)"), T("moveX", "Сигнал")},
            function(N, S) return "G.keyaxis(" .. S(1) .. ", " .. S(2) .. ", " .. S(3) .. ")" end)

        mk("pad_axis", "Стик/курок → сигнал (число)", cB,
            {T("leftx", "Ось"), T("moveX", "Сигнал"), T("1", "Игрок №")},
            function(N, S) return "G.axis(" .. S(1) .. ", " .. S(2) .. ", " .. N(3) .. ")" end)

        mk("pad_key", "Кнопка → клавиша клавиатуры", cK,
            {T("A", "Кнопка"), T("space", "Клавиша"), T("1", "Игрок №")},
            function(N, S) return "G.key(" .. S(1) .. ", " .. S(2) .. ", " .. N(3) .. ")" end)

        cat:addBlock({
            id = "pad_watch", text = "Сигнал → переменная", type = "block", color = cK,
            params = {T("jump", "Сигнал"), {{kind = "variables", name = "padvar", label = "Переменная"}}},
            generateCode = function(ctx)
                ctx.add("if _G._pad then _G._pad.watchVar(tostring(" .. ctx.formula(1) .. "), function(v) " ..
                    ctx.formula(2) .. " = v end) end")
                return ctx.getCode()
            end
        })

        mk("pad_rumble", "Вибрация", cK, {T("1", "Игрок №"), T("0.8", "Сила 0-1"), T("0.3", "Секунды")},
            function(N) return "G.rumble(" .. N(1) .. ", " .. N(2) .. ", " .. N(3) .. ")" end)

        mk("pad_unbind", "Сбросить привязки (пусто = все)", cD, {T("", "Сигнал")},
            function(N, S) return "G.unbind(" .. S(1) .. ")" end)

        cat:addBlock({
            id = "pad_get", text = "Keypad значение", type = "value", color = cV,
            params = {T("held:jump", "held:/press:/release:/axis:/label:СИГНАЛ, connected:1, name:1, last:, count:")},
            generateCode = function(ctx)
                return "(_G._pad and _G._pad.get(" .. ctx.formula(1) .. ") or 0)"
            end
        })
    end
}
