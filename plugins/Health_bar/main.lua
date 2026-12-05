-- ============================================================
--  Health Bar для Up! (Pocket Up)  v5
--  Категории: Основа / Стили / Эффекты / Бой / Значения
--  * 21 стиль ФОНА (в т.ч. рамки-материалы) и 15 стилей ПОЛОСКИ
--  * 15 пресетов, плавность (вкл/выкл + %), освещение (угол, сила, яркость, цвет)
--  * Эффекты и эффекты УДАРА, щит с поглощением, броня, регенерация, статусы, смерть
--  * Блоки-значения (HP, %, щит, "мёртв?", "ниже %?" ...)
--  Только примитивы love.graphics (без текстур) -> нет readbackTexture.
-- ============================================================

local LIB = [==[
if not _G._hbLib or _G._hbLib.ver ~= 5 then
local L = {ver = 5}

local named = {
    red = {0.9, 0.2, 0.2}, green = {0.2, 0.8, 0.3}, blue = {0.2, 0.5, 0.95},
    yellow = {0.95, 0.85, 0.2}, orange = {0.95, 0.55, 0.15}, white = {1, 1, 1},
    black = {0, 0, 0}, gray = {0.5, 0.5, 0.5}, purple = {0.6, 0.3, 0.85},
    pink = {0.95, 0.45, 0.7}, cyan = {0.2, 0.85, 0.9}
}

local function clamp01(x)
    if x ~= x then return 0 end
    if x < 0 then return 0 end
    if x > 1 then return 1 end
    return x
end

-- Цвет: "#RRGGBB", "#RRGGBBAA", "#RGB", "255,0,0", "1,0,0,0.5" или имя (red, green...)
function L.parse(s, def)
    if s == nil then return def end
    if type(s) == "table" then
        return {s[1] or 0, s[2] or 0, s[3] or 0, s[4] or 1}
    end
    s = tostring(s)
    s = s:gsub("%s", "")
    if s == "" then return def end

    local n = named[s:lower()]
    if n then return {n[1], n[2], n[3], 1} end

    local hasHash = (s:sub(1, 1) == "#")
    local hex = s:match("^#?(%x+)$")
    if hex and ((hasHash and (#hex == 3 or #hex == 6 or #hex == 8)) or (not hasHash and (#hex == 6 or #hex == 8))) then
        if #hex == 3 then
            hex = hex:gsub(".", "%0%0")
        end
        local r = tonumber(hex:sub(1, 2), 16) / 255
        local g = tonumber(hex:sub(3, 4), 16) / 255
        local b = tonumber(hex:sub(5, 6), 16) / 255
        local a = 1
        if #hex == 8 then a = tonumber(hex:sub(7, 8), 16) / 255 end
        return {r, g, b, a}
    end

    local t = {}
    for v in s:gmatch("[^,;]+") do t[#t + 1] = tonumber(v) end
    if #t >= 3 and t[1] and t[2] and t[3] then
        local k = 1
        if t[1] > 1 or t[2] > 1 or t[3] > 1 then k = 255 end
        local a = t[4] or 1
        if a > 1 then a = a / 255 end
        return {clamp01(t[1] / k), clamp01(t[2] / k), clamp01(t[3] / k), clamp01(a)}
    end
    return def
end

-- ---------------- СТИЛИ ФОНА (14) ----------------
-- kind: rect (прямоугольник) / round (скругление) / cut (скошенные углы)
local BG = {
    {kind = "rect",  bt = 2,   back = {0.10, 0.10, 0.13, 0.88}, border = {0, 0, 0, 0.95}},                                   -- 1 Классика
    {kind = "round", bt = 2,   back = {0.10, 0.10, 0.13, 0.88}, border = {0, 0, 0, 0.95}},                                   -- 2 Капсула
    {kind = "round", bt = 1.5, back = {0.08, 0.10, 0.16, 0.60}, border = {1, 1, 1, 0.55}, gloss = true},                     -- 3 Стекло
    {kind = "round", bt = 3,   back = {0.07, 0.06, 0.05, 0.96}, border = {0.80, 0.65, 0.28, 1}, inner = true, small = true}, -- 4 Золотая рамка
    {kind = "cut",   bt = 2,   back = {0.08, 0.09, 0.14, 0.90}, border = {0.80, 0.86, 0.95, 0.95}},                         -- 5 Скошенный
    {kind = "rect",  bt = 0,   back = {0, 0, 0, 0.45}, underline = true},                                                    -- 6 Минимал
    {kind = "rect",  bt = 3,   back = {0.17, 0.12, 0.20, 1}, border = {0, 0, 0, 1}, pixel = true},                          -- 7 Пиксель
    {kind = "rect",  bt = 3,   back = {0.09, 0.09, 0.11, 1}, border = {0.48, 0.50, 0.56, 1}, bevel = true},                  -- 8 Металл
    {kind = "rect",  bt = 3,   back = {0.80, 0.70, 0.50, 1}, border = {0.36, 0.22, 0.10, 1}, inner = true},                  -- 9 Пергамент
    {kind = "round", bt = 2,   back = {0.03, 0.03, 0.07, 0.95}, border = {0.20, 0.90, 1.00, 1}, glow = true},                -- 10 Неоновая рамка
    {kind = "cut",   bt = 4,   btK = 0.26, back = {0.06, 0.12, 0.20, 0.90}, border = {0.60, 0.90, 1.00, 1}, gloss = true, cutK = 0.28, crystal = true}, -- 11 Кристалл (рамка из граней)
    {kind = "rect",  bt = 5,   btK = 0.28, back = {0.22, 0.13, 0.07, 1}, border = {0.48, 0.30, 0.13, 1}, inner = true, wood = true},         -- 12 Дерево (рамка из дерева)
    {kind = "cut",   bt = 2,   back = {0.08, 0.08, 0.10, 0.92}, border = {1.00, 0.62, 0.15, 1}, full = true},                -- 13 Гекс
    {kind = "round", bt = 2,   back = {0, 0, 0, 0.12}, border = {1, 1, 1, 0.90}},                                            -- 14 Контур
    {kind = "rect",  bt = 4,   btK = 0.26, back = {0.07, 0.07, 0.09, 0.95}, border = {0.42, 0.44, 0.50, 1}, frame = "spikes"},   -- 15 Шипы
    {kind = "rect",  bt = 4,   btK = 0.28, back = {0.06, 0.03, 0.03, 0.97}, border = {0.16, 0.07, 0.05, 1}, frame = "lava"},     -- 16 Лава
    {kind = "rect",  bt = 5,   btK = 0.30, back = {0.08, 0.08, 0.10, 0.95}, border = {0.30, 0.32, 0.36, 1}, frame = "chain"},    -- 17 Цепь
    {kind = "rect",  bt = 4,   btK = 0.28, back = {0.10, 0.06, 0.03, 0.97}, border = {0.72, 0.52, 0.20, 1}, frame = "brass"},    -- 18 Латунь
    {kind = "rect",  bt = 4,   btK = 0.28, back = {0.05, 0.10, 0.05, 0.95}, border = {0.14, 0.34, 0.14, 1}, frame = "vine"},     -- 19 Лоза
    {kind = "rect",  bt = 4,   btK = 0.26, back = {0.02, 0.03, 0.09, 0.97}, border = {0.06, 0.08, 0.18, 1}, frame = "volt"},     -- 20 Электро
    {kind = "rect",  bt = 3,   btK = 0.24, back = {0.05, 0.05, 0.07, 0.95}, border = {1, 1, 1, 1}, frame = "rainbow"},           -- 21 Радуга
}

local FILL_COUNT = 15
local DEF_FILL = {0.25, 0.80, 0.30, 1}

local function col(b, k, def)
    local raw = b.raw[k]
    local r = b.res[k]
    if not r or r.src ~= raw or r.def ~= def then
        r = {src = raw, def = def, c = L.parse(raw, def)}
        b.res[k] = r
    end
    return r.c
end

local function setc(c, oa, mul)
    love.graphics.setColor(c[1], c[2], c[3], (c[4] or 1) * oa * (mul or 1))
end

local function lerpc(a, b, t)
    local a4, b4 = a[4] or 1, b[4] or 1
    return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a4 + (b4 - a4) * t}
end

local function mulc(c, k)
    return {math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), c[4] or 1}
end

-- значение и максимум ВСЕГДА читаются заново (никакой копии внутри бара)
local function getv(b)
    local ok, r = pcall(b.getVal)
    local v = (ok and tonumber(r)) or 0
    ok, r = pcall(b.getMax)
    local m = (ok and tonumber(r)) or 100
    if v ~= v then v = 0 end
    if m ~= m then m = 0 end
    return v, m
end

L.getv = getv

local function hash(n)
    local v = math.sin(n * 12.9898) * 43758.5453
    return v - math.floor(v)
end

local function hsv(h, s2, v)
    h = (h % 1) * 6
    local i = math.floor(h)
    local f = h - i
    local p0, q, t = v * (1 - s2), v * (1 - s2 * f), v * (1 - s2 * (1 - f))
    i = i % 6
    if i == 0 then return v, t, p0
    elseif i == 1 then return q, v, p0
    elseif i == 2 then return p0, v, t
    elseif i == 3 then return p0, q, v
    elseif i == 4 then return t, p0, v
    else return v, p0, q end
end

-- цвета статусов: 1 яд, 2 огонь, 3 кровотечение, 4 заморозка, 5 исцеление
local STAT_COL = {
    {0.40, 1.00, 0.30}, {1.00, 0.50, 0.10}, {0.75, 0.05, 0.10}, {0.60, 0.85, 1.00}, {0.40, 1.00, 0.60}
}

-- универсальная фигура: прямоугольник / скруглённый / со скошенными углами
local function shape(mode, x, y, w, h, kind, r)
    local g = love.graphics
    if w <= 0 or h <= 0 then return end
    if kind == "round" and r and r > 0 then
        g.rectangle(mode, x, y, w, h, r, r)
    elseif kind == "cut" and r and r > 0.5 then
        r = math.min(r, w / 2, h / 2)
        g.polygon(mode,
            x + r, y,  x + w - r, y,  x + w, y + r,  x + w, y + h - r,
            x + w - r, y + h,  x + r, y + h,  x, y + h - r,  x, y + r)
    else
        g.rectangle(mode, x, y, w, h)
    end
end

-- на сколько граница фигуры отступает от края на глубине d (чтобы блики не вылезали)
local function edgeOff(kind, r, d)
    if r <= 0 then return 0 end
    if kind == "round" then
        if d >= r then return 0 end
        local dy = r - d
        return r - math.sqrt(math.max(0, r * r - dy * dy))
    elseif kind == "cut" then
        return math.max(0, r - d)
    end
    return 0
end

-- многоугольник фигуры (выпуклый) - для точной обрезки узоров по форме
local function shapePoly(x, y, w, h, kind, r)
    if w <= 0 or h <= 0 then return {} end
    r = math.min(r or 0, w / 2, h / 2)
    local pts = {}
    if kind == "round" and r > 0 then
        local seg = 8
        local function arc(cx, cy, a0, a1)
            for i = 0, seg do
                local a = a0 + (a1 - a0) * i / seg
                pts[#pts + 1] = cx + r * math.cos(a)
                pts[#pts + 1] = cy + r * math.sin(a)
            end
        end
        arc(x + r, y + r, math.pi, 1.5 * math.pi)
        arc(x + w - r, y + r, 1.5 * math.pi, 2 * math.pi)
        arc(x + w - r, y + h - r, 0, 0.5 * math.pi)
        arc(x + r, y + h - r, 0.5 * math.pi, math.pi)
    elseif kind == "cut" and r > 0.5 then
        pts = {x + r, y,  x + w - r, y,  x + w, y + r,  x + w, y + h - r,
               x + w - r, y + h,  x + r, y + h,  x, y + h - r,  x, y + r}
    else
        pts = {x, y,  x + w, y,  x + w, y + h,  x, y + h}
    end
    return pts
end

-- обрезка любого многоугольника выпуклым (Sutherland-Hodgman)
local function clipConvex(subject, clip)
    local n = #clip / 2
    if n < 3 then return {} end
    local area = 0
    for i = 1, n do
        local j = (i % n) + 1
        area = area + clip[2 * i - 1] * clip[2 * j] - clip[2 * j - 1] * clip[2 * i]
    end
    local sgn = (area >= 0) and 1 or -1
    local out = subject
    for i = 1, n do
        if #out < 6 then return {} end
        local j = (i % n) + 1
        local ax, ay, bx, by = clip[2 * i - 1], clip[2 * i], clip[2 * j - 1], clip[2 * j]
        local inp = out
        out = {}
        local m = #inp / 2
        for k = 1, m do
            local l = (k % m) + 1
            local px, py = inp[2 * k - 1], inp[2 * k]
            local qx, qy = inp[2 * l - 1], inp[2 * l]
            local dp = ((bx - ax) * (py - ay) - (by - ay) * (px - ax)) * sgn
            local dq = ((bx - ax) * (qy - ay) - (by - ay) * (qx - ax)) * sgn
            local pin, qin = (dp >= 0), (dq >= 0)
            if pin ~= qin then
                local t = dp / (dp - dq)
                out[#out + 1] = px + (qx - px) * t
                out[#out + 1] = py + (qy - py) * t
            end
            if qin then
                out[#out + 1] = qx
                out[#out + 1] = qy
            end
        end
    end
    return out
end

-- полоса (блик/тень): обрезается ТОЧНО по форме, доходит до самых краёв
local function band(clip, ix, iy, fw, ih, f0, f1, cr, cg, cb, a, oa)
    local y0, y1 = iy + ih * f0, iy + ih * f1
    local p = clipConvex({ix, y0, ix + fw, y0, ix + fw, y1, ix, y1}, clip)
    if #p >= 6 then
        love.graphics.setColor(cr, cg, cb, a * oa)
        love.graphics.polygon("fill", p)
    end
end

-- прямоугольник узора: в безопасной зоне рисуем как есть, у краёв - обрезаем по форме
local function rectC(clip, a0, a1, x, y, w, h, cr, cg, cb, a, oa)
    if w <= 0 or h <= 0 then return end
    love.graphics.setColor(cr, cg, cb, a * oa)
    if x >= a0 and x + w <= a1 then
        love.graphics.rectangle("fill", x, y, w, h)
    else
        local p = clipConvex({x, y, x + w, y, x + w, y + h, x, y + h}, clip)
        if #p >= 6 then love.graphics.polygon("fill", p) end
    end
end

-- 8 вершин скошенного прямоугольника (для рамки-кристалла)
local function cutPts(x, y, w, h, r)
    r = math.max(0.01, math.min(r, w / 2, h / 2))
    return {x + r, y,  x + w - r, y,  x + w, y + r,  x + w, y + h - r,
            x + w - r, y + h,  x + r, y + h,  x, y + h - r,  x, y + r}
end

-- РАМКА-КРИСТАЛЛ: сама рамка из граней с разной яркостью + блёстки
local FACET = {1.30, 1.12, 0.78, 0.58, 0.52, 0.72, 1.00, 1.38}
local function crystalFrame(cbr, oa, x, y, w, h, R, bt, now)
    local g = love.graphics
    local O = cutPts(x, y, w, h, R)
    local I = cutPts(x + bt, y + bt, w - 2 * bt, h - 2 * bt, math.max(0, R - bt * 0.41))
    for i = 1, 8 do
        local j = (i % 8) + 1
        local m = FACET[i]
        g.setColor(math.min(1, cbr[1] * m), math.min(1, cbr[2] * m), math.min(1, cbr[3] * m), (cbr[4] or 1) * oa)
        g.polygon("fill", O[2 * i - 1], O[2 * i], O[2 * j - 1], O[2 * j], I[2 * j - 1], I[2 * j], I[2 * i - 1], I[2 * i])
    end
    g.setLineWidth(1)
    -- швы граней
    g.setColor(1, 1, 1, 0.35 * oa)
    for i = 1, 8 do
        g.line(O[2 * i - 1], O[2 * i], I[2 * i - 1], I[2 * i])
    end
    -- светлый внешний и тёмный внутренний контур
    g.setColor(1, 1, 1, 0.65 * oa)
    g.polygon("line", cutPts(x + 0.5, y + 0.5, w - 1, h - 1, math.max(0, R - 0.3)))
    g.setColor(0, 0.08, 0.2, 0.55 * oa)
    g.polygon("line", I)
    -- мерцающие блёстки на рамке
    local tw = 0.5 + 0.5 * math.sin(now * 3)
    local sr = bt * 0.45
    if w > 40 then
        local cx, cy = x + w * 0.2, y + bt / 2
        g.setColor(1, 1, 1, (0.5 + 0.5 * tw) * oa)
        g.line(cx - sr, cy, cx + sr, cy)
        g.line(cx, cy - sr, cx, cy + sr)
        cx, cy = x + w * 0.78, y + h - bt / 2
        g.setColor(1, 1, 1, (0.5 + 0.5 * (1 - tw)) * oa)
        g.line(cx - sr, cy, cx + sr, cy)
        g.line(cx, cy - sr, cx, cy + sr)
    end
end

-- РАМКА-ДЕРЕВО: сама рамка из дерева: волокна, сучки, стыки под 45 градусов
local function woodFrame(cbr, oa, x, y, w, h, bt)
    local g = love.graphics
    g.setColor(cbr[1], cbr[2], cbr[3], (cbr[4] or 1) * oa)
    g.setLineWidth(bt)
    g.rectangle("line", x + bt / 2, y + bt / 2, w - bt, h - bt)

    local dk = mulc(cbr, 0.60)
    local lt = mulc(cbr, 1.35)
    g.setLineWidth(1)
    -- тёмные волокна
    g.setColor(dk[1], dk[2], dk[3], 0.75 * oa)
    for _, f in ipairs({0.30, 0.68}) do
        local t = bt * f
        g.line(x + bt, y + t, x + w - bt, y + t)
        g.line(x + bt, y + h - t, x + w - bt, y + h - t)
        g.line(x + t, y + bt, x + t, y + h - bt)
        g.line(x + w - t, y + bt, x + w - t, y + h - bt)
    end
    -- светлое волокно
    g.setColor(lt[1], lt[2], lt[3], 0.45 * oa)
    local t = bt * 0.50
    g.line(x + bt, y + t, x + w - bt, y + t)
    g.line(x + bt, y + h - t, x + w - bt, y + h - t)
    g.line(x + t, y + bt, x + t, y + h - bt)
    g.line(x + w - t, y + bt, x + w - t, y + h - bt)
    -- стыки рамки в углах
    g.setColor(dk[1], dk[2], dk[3], 0.95 * oa)
    g.line(x, y, x + bt, y + bt)
    g.line(x + w, y, x + w - bt, y + bt)
    g.line(x, y + h, x + bt, y + h - bt)
    g.line(x + w, y + h, x + w - bt, y + h - bt)
    -- сучки
    if w > 50 then
        g.setColor(dk[1], dk[2], dk[3], 0.85 * oa)
        g.ellipse("fill", x + w * 0.27, y + bt * 0.5, bt * 0.8, bt * 0.26)
        g.ellipse("fill", x + w * 0.72, y + h - bt * 0.5, bt * 0.8, bt * 0.26)
    end
    -- свет сверху / тень снизу
    g.setColor(1, 1, 1, 0.18 * oa)
    g.rectangle("fill", x, y, w, 1)
    g.setColor(0, 0, 0, 0.30 * oa)
    g.rectangle("fill", x, y + h - 1, w, 1)
end

-- ---------------- РАМКИ-МАТЕРИАЛЫ (15-21) ----------------
local function ringBase(c, oa, x, y, w, h, bt)
    love.graphics.setColor(c[1], c[2], c[3], (c[4] or 1) * oa)
    love.graphics.setLineWidth(bt)
    love.graphics.rectangle("line", x + bt / 2, y + bt / 2, w - bt, h - bt)
end

-- ШИПЫ: стальная рамка с зубьями и болтами
local function spikesFrame(cbr, oa, x, y, w, h, bt, now)
    local g = love.graphics
    ringBase(cbr, oa, x, y, w, h, bt)
    local lt, dk = mulc(cbr, 1.55), mulc(cbr, 0.55)
    local n = math.max(1, math.floor((w - 2 * bt) / math.max(4, bt * 1.7)))
    local st = (w - 2 * bt) / n
    for i = 0, n - 1 do
        local tx = x + bt + i * st
        g.setColor(lt[1], lt[2], lt[3], oa)
        g.polygon("fill", tx, y, tx + st / 2, y, tx + st / 2, y + bt)
        g.setColor(dk[1], dk[2], dk[3], oa)
        g.polygon("fill", tx + st / 2, y, tx + st, y, tx + st / 2, y + bt)
        g.setColor(dk[1], dk[2], dk[3], oa)
        g.polygon("fill", tx, y + h, tx + st / 2, y + h, tx + st / 2, y + h - bt)
        g.setColor(lt[1], lt[2], lt[3], oa)
        g.polygon("fill", tx + st / 2, y + h, tx + st, y + h, tx + st / 2, y + h - bt)
    end
    local r = bt * 0.40
    g.setColor(lt[1], lt[2], lt[3], oa)
    g.circle("fill", x + bt / 2, y + bt / 2, r)
    g.circle("fill", x + w - bt / 2, y + bt / 2, r)
    g.circle("fill", x + bt / 2, y + h - bt / 2, r)
    g.circle("fill", x + w - bt / 2, y + h - bt / 2, r)
    g.setColor(0, 0, 0, 0.6 * oa)
    g.circle("fill", x + bt / 2, y + bt / 2, r * 0.35)
    g.circle("fill", x + w - bt / 2, y + bt / 2, r * 0.35)
    g.circle("fill", x + bt / 2, y + h - bt / 2, r * 0.35)
    g.circle("fill", x + w - bt / 2, y + h - bt / 2, r * 0.35)
end

-- ЛАВА: тёмный камень с пульсирующими светящимися трещинами
local function lavaFrame(cbr, oa, x, y, w, h, bt, now)
    local g = love.graphics
    ringBase(cbr, oa, x, y, w, h, bt)
    local pulse = 0.65 + 0.35 * math.sin(now * 2.2)
    local function crack(x1, y1, x2, y2, horiz, seed)
        local len = horiz and (x2 - x1) or (y2 - y1)
        local n = math.max(2, math.floor(len / 6))
        local pts = {}
        for i = 0, n do
            local t = i / n
            local j = (hash(seed + i) - 0.5) * bt * 0.4
            if horiz then
                pts[#pts + 1] = x1 + (x2 - x1) * t
                pts[#pts + 1] = y1 + j
            else
                pts[#pts + 1] = x1 + j
                pts[#pts + 1] = y1 + (y2 - y1) * t
            end
        end
        g.setLineWidth(2)
        g.setColor(1, 0.35, 0.05, 0.40 * pulse * oa)
        g.line(pts)
        g.setLineWidth(1)
        g.setColor(1, 0.80, 0.25, 0.95 * pulse * oa)
        g.line(pts)
    end
    local mid = bt / 2
    crack(x + bt, y + mid, x + w - bt, y + mid, true, 11)
    crack(x + bt, y + h - mid, x + w - bt, y + h - mid, true, 37)
    crack(x + mid, y + bt, x + mid, y + h - bt, false, 53)
    crack(x + w - mid, y + bt, x + w - mid, y + h - bt, false, 71)
    g.setColor(1, 0.55, 0.1, (0.5 + 0.5 * pulse) * oa)
    g.circle("fill", x + mid, y + mid, bt * 0.22)
    g.circle("fill", x + w - mid, y + h - mid, bt * 0.22)
end

-- ЦЕПЬ: звенья цепи по всему периметру
local function chainFrame(cbr, oa, x, y, w, h, bt, now)
    local g = love.graphics
    ringBase(mulc(cbr, 0.55), oa, x, y, w, h, bt)
    local lt, dk = mulc(cbr, 2.0), mulc(cbr, 0.75)
    local function strip(horiz, fixed, from, to)
        local len = to - from
        if len < 4 then return end
        local n = math.max(1, math.floor(len / (bt * 1.5)))
        local st = len / n
        for i = 0, n - 1 do
            local c = from + st * (i + 0.5)
            if i % 2 == 0 then
                g.setLineWidth(1)
                g.setColor(lt[1], lt[2], lt[3], oa)
                if horiz then g.ellipse("line", c, fixed, st * 0.62, bt * 0.36)
                else g.ellipse("line", fixed, c, bt * 0.36, st * 0.62) end
            else
                g.setColor(dk[1], dk[2], dk[3], oa)
                if horiz then g.ellipse("fill", c, fixed, st * 0.2, bt * 0.36)
                else g.ellipse("fill", fixed, c, bt * 0.36, st * 0.2) end
            end
        end
    end
    strip(true, y + bt / 2, x + bt, x + w - bt)
    strip(true, y + h - bt / 2, x + bt, x + w - bt)
    strip(false, x + bt / 2, y + bt, y + h - bt)
    strip(false, x + w - bt / 2, y + bt, y + h - bt)
    g.setColor(lt[1], lt[2], lt[3], oa)
    local r = bt * 0.38
    g.circle("fill", x + bt / 2, y + bt / 2, r)
    g.circle("fill", x + w - bt / 2, y + bt / 2, r)
    g.circle("fill", x + bt / 2, y + h - bt / 2, r)
    g.circle("fill", x + w - bt / 2, y + h - bt / 2, r)
end

-- ЛАТУНЬ: стимпанк-рамка с фасками и заклёпками
local function brassFrame(cbr, oa, x, y, w, h, bt, now)
    local g = love.graphics
    ringBase(cbr, oa, x, y, w, h, bt)
    local lt, dk = mulc(cbr, 1.4), mulc(cbr, 0.5)
    g.setLineWidth(1)
    g.setColor(lt[1], lt[2], lt[3], 0.85 * oa)
    g.line(x + 0.5, y + 0.5, x + w - 0.5, y + 0.5)
    g.line(x + 0.5, y + 0.5, x + 0.5, y + h - 0.5)
    g.setColor(dk[1], dk[2], dk[3], 0.9 * oa)
    g.line(x + 0.5, y + h - 0.5, x + w - 0.5, y + h - 0.5)
    g.line(x + w - 0.5, y + 0.5, x + w - 0.5, y + h - 0.5)
    g.setColor(dk[1], dk[2], dk[3], 0.7 * oa)
    g.rectangle("line", x + bt - 0.5, y + bt - 0.5, w - 2 * bt + 1, h - 2 * bt + 1)
    local rr = math.max(1, bt * 0.2)
    local n = math.max(1, math.floor((w - 2 * bt) / math.max(8, bt * 3.2)))
    local st = (w - 2 * bt) / n
    for i = 0, n do
        local xx = x + bt + st * i
        for _, yy in ipairs({y + bt / 2, y + h - bt / 2}) do
            g.setColor(dk[1], dk[2], dk[3], oa)
            g.circle("fill", xx + 0.4, yy + 0.4, rr)
            g.setColor(lt[1], lt[2], lt[3], oa)
            g.circle("fill", xx, yy, rr)
            g.setColor(1, 1, 1, 0.6 * oa)
            g.circle("fill", xx - rr * 0.3, yy - rr * 0.3, rr * 0.35)
        end
    end
    local cr = bt * 0.32
    for _, c in ipairs({{x + bt / 2, y + bt / 2}, {x + w - bt / 2, y + bt / 2}, {x + bt / 2, y + h - bt / 2}, {x + w - bt / 2, y + h - bt / 2}}) do
        g.setColor(dk[1], dk[2], dk[3], oa)
        g.circle("fill", c[1], c[2], cr)
        g.setColor(lt[1], lt[2], lt[3], oa)
        g.circle("fill", c[1], c[2], cr * 0.7)
    end
end

-- ЛОЗА: живая лоза с листьями, слегка колышется
local function vineFrame(cbr, oa, x, y, w, h, bt, now)
    local g = love.graphics
    ringBase(cbr, oa, x, y, w, h, bt)
    local lt = mulc(cbr, 1.9)
    local sway = math.sin(now * 1.5) * 0.3
    local amp = bt * 0.20
    local function vine(horiz, fixed, from, to, ph)
        local len = to - from
        if len < 4 then return end
        local n = math.max(4, math.floor(len / 3))
        local pts = {}
        for i = 0, n do
            local c = from + len * i / n
            local off = math.sin(c * 0.45 + ph + sway) * amp
            if horiz then pts[#pts + 1] = c; pts[#pts + 1] = fixed + off
            else pts[#pts + 1] = fixed + off; pts[#pts + 1] = c end
        end
        g.setLineWidth(1.5)
        g.setColor(lt[1], lt[2], lt[3], oa)
        g.line(pts)
        local ls = math.max(5, bt * 2.4)
        local m = math.max(1, math.floor(len / ls))
        for i = 0, m - 1 do
            local c = from + ls * (i + 0.5)
            local side = (i % 2 == 0) and -1 or 1
            local off = math.sin(c * 0.45 + ph + sway) * amp
            g.setColor(0.40, 0.85, 0.35, oa)
            if horiz then
                g.polygon("fill", c, fixed + off, c + bt * 0.8, fixed + off + side * bt * 0.24, c + bt * 0.6, fixed + off)
            else
                g.polygon("fill", fixed + off, c, fixed + off + side * bt * 0.24, c + bt * 0.8, fixed + off, c + bt * 0.6)
            end
        end
    end
    vine(true, y + bt / 2, x + bt, x + w - bt, 0)
    vine(true, y + h - bt / 2, x + bt, x + w - bt, 2)
    vine(false, x + bt / 2, y + bt, y + h - bt, 4)
    vine(false, x + w - bt / 2, y + bt, y + h - bt, 6)
end

-- ЭЛЕКТРО: по рамке бегут живые молнии
local function voltFrame(cbr, oa, x, y, w, h, bt, now)
    local g = love.graphics
    ringBase(cbr, oa, x, y, w, h, bt)
    local seed = math.floor(now * 16)
    local function bolt(horiz, fixed, from, to, sd)
        local len = to - from
        if len < 4 then return end
        local n = math.max(3, math.min(60, math.floor(len / 4)))
        local pts = {}
        for i = 0, n do
            local j = (hash(sd + i * 7.31 + seed * 3.17) - 0.5) * bt * 0.4
            local c = from + len * i / n
            if horiz then pts[#pts + 1] = c; pts[#pts + 1] = fixed + j
            else pts[#pts + 1] = fixed + j; pts[#pts + 1] = c end
        end
        g.setLineWidth(2)
        g.setColor(0.2, 0.8, 1, 0.32 * oa)
        g.line(pts)
        g.setLineWidth(1)
        g.setColor(0.85, 0.97, 1, 0.95 * oa)
        g.line(pts)
    end
    bolt(true, y + bt / 2, x + bt, x + w - bt, 3)
    bolt(true, y + h - bt / 2, x + bt, x + w - bt, 19)
    bolt(false, x + bt / 2, y + bt, y + h - bt, 41)
    bolt(false, x + w - bt / 2, y + bt, y + h - bt, 67)
    local sp = hash(seed * 1.7)
    g.setColor(1, 1, 1, 0.9 * oa)
    g.circle("fill", x + bt + sp * math.max(1, w - 2 * bt), y + bt / 2, bt * 0.2)
end

-- РАДУГА: переливающаяся рамка
local function rainbowFrame(cbr, oa, x, y, w, h, bt, now)
    local g = love.graphics
    local per = 2 * (w + h)
    local t0 = now * 0.25
    local step = 3
    local function seg(px, py, pw, ph, pos)
        local r, gg, b = hsv(pos / per + t0, 0.85, 1)
        g.setColor(r, gg, b, 0.95 * oa)
        g.rectangle("fill", px, py, pw, ph)
    end
    local xs = 0
    while xs < w do
        local sw = math.min(step + 0.5, w - xs)
        seg(x + xs, y, sw, bt, xs)
        seg(x + xs, y + h - bt, sw, bt, w + h + (w - xs))
        xs = xs + step
    end
    local ys = bt
    while ys < h - bt do
        local sh = math.min(step + 0.5, h - bt - ys)
        seg(x + w - bt, y + ys, bt, sh, w + ys)
        seg(x, y + ys, bt, sh, 2 * w + h + (h - ys))
        ys = ys + step
    end
end

local FRAMES = {
    spikes = spikesFrame, lava = lavaFrame, chain = chainFrame, brass = brassFrame,
    vine = vineFrame, volt = voltFrame, rainbow = rainbowFrame
}

local function vband(clip, ix, iy, fw, ih, top, f0, f1, cr, cg, cb, a, oa)
    if top then
        band(clip, ix, iy, fw, ih, f0, f1, cr, cg, cb, a, oa)
    else
        band(clip, ix, iy, fw, ih, 1 - f1, 1 - f0, cr, cg, cb, a, oa)
    end
end

local function styleIdx(v, maxv)
    v = math.floor(tonumber(v) or 1)
    if v < 1 or v > maxv then v = 1 end
    return v
end

-- обрезка многоугольника вертикальной линией x = ex
local function clipEdge(pts, ex, keepGreater)
    local out = {}
    local n = #pts / 2
    for i = 1, n do
        local j = (i % n) + 1
        local x1, y1 = pts[2 * i - 1], pts[2 * i]
        local x2, y2 = pts[2 * j - 1], pts[2 * j]
        local in1, in2
        if keepGreater then in1 = (x1 >= ex); in2 = (x2 >= ex)
        else in1 = (x1 <= ex); in2 = (x2 <= ex) end
        if in1 ~= in2 then
            local t = (ex - x1) / (x2 - x1)
            out[#out + 1] = ex
            out[#out + 1] = y1 + (y2 - y1) * t
        end
        if in2 then
            out[#out + 1] = x2
            out[#out + 1] = y2
        end
    end
    return out
end

local function fmtNum(a)
    a = math.abs(a)
    if a == math.floor(a) then return tostring(math.floor(a)) end
    return string.format("%.1f", a)
end

local function drawBar(self, b)
    if not b.visible then return end
    local g = love.graphics
    local oa = (tonumber(self.alpha) or 1) * (tonumber(b.opacity) or 1)
    local now = love.timer.getTime()
    local dt = math.min(love.timer.getDelta(), 0.1)

    local w = math.max(6, b.w)
    local h = math.max(3, b.h)
    local cur, mx = L.sync(b)

    -- целевая доля 0..1 (всегда зажата, за границы не выйдет)
    local target = 0
    if mx > 0 then target = clamp01(cur / mx) end

    -- ПЛАВНОСТЬ: выкл -> мгновенно; вкл -> проценты (0% почти сразу, 100% очень медленно)
    if b.shown == nil or not b.smoothOn then
        b.shown = target
    else
        local pct = clamp01((b.smoothPct or 50) / 100)
        local speed = 1.5 + (1 - pct) * 30
        local k = 1 - math.exp(-speed * dt)
        b.shown = b.shown + (target - b.shown) * k
        if math.abs(target - b.shown) < 0.0005 then b.shown = target end
    end
    local ratio = clamp01(b.shown)

    -- отслеживаем изменение значения (урон / лечение)
    if b.prevCur ~= nil then
        local d = cur - b.prevCur
        if math.abs(d) > 0.0001 then
            if d < 0 then
                L.hitFx(b, b.prevTarget or target, target, d)
            else
                b.healT = 0.35
                b._pend = {d = d, oldT = b.prevTarget or target, newT = target}
            end
            if b.fxPop then
                b.pops = b.pops or {}
                if #b.pops >= 6 then table.remove(b.pops, 1) end
                b.pops[#b.pops + 1] = {txt = (d > 0 and "+" or "-") .. fmtNum(d), good = d > 0, t = 0, off = ((#b.pops % 3) - 1) * 10}
            end
        end
    end
    b.prevCur = cur
    b.prevTarget = target
    b.hitT = math.max(0, (b.hitT or 0) - dt)
    b.healT = math.max(0, (b.healT or 0) - dt)
    b.shakeT = math.max(0, (b.shakeT or 0) - dt)
    b.hitBT = math.max(0, (b.hitBT or 0) - dt)
    b.punchT = math.max(0, (b.punchT or 0) - dt)
    b.glitchT = math.max(0, (b.glitchT or 0) - dt)
    b.waveT = math.max(0, (b.waveT or 0) - dt)
    b.flickerT = math.max(0, (b.flickerT or 0) - dt)
    b.wobT = math.max(0, (b.wobT or 0) - dt)
    b.invulnT = math.max(0, (b.invulnT or 0) - dt)
    b.shieldHitT = math.max(0, (b.shieldHitT or 0) - dt)
    b.lastHitT = (b.lastHitT or 999) + dt

    -- затухание щита
    if (b.shield or 0) > 0 and (b.shieldDecay or 0) > 0 then
        b.shield = math.max(0, b.shield - b.shieldDecay * dt)
    end
    -- статусы (яд, огонь, кровотечение, заморозка, исцеление)
    L.tickStatus(b, dt)
    -- регенерация (пишет в переменную, не ломая привязку)
    if (b.regenRate or 0) > 0 and cur > 0.0001 and cur < mx
       and b.lastHitT >= (b.regenDelay or 0) and not (b.stat and b.stat[4]) then
        local nv = math.min(mx, cur + b.regenRate * dt)
        local real = L.write(b, nv)
        b.prevCur = b.prevCur + (real - cur)
    end

    -- "мало HP" (для тревоги и мигания)
    local lowThr = ((b.lowPct or 0) > 0) and b.lowPct or 25
    local isLow = target > 0 and target * 100 <= lowThr
    b._isLow = isLow

    -- авто-скрытие: при полном HP через 2 сек плавно исчезает
    if b.fxHide then
        if target >= 0.999 then b.fullT = (b.fullT or 0) + dt else b.fullT = 0 end
        oa = oa * (1 - clamp01(((b.fullT or 0) - 2) / 0.5))
        if oa <= 0.01 then return end
    else
        b.fullT = 0
    end

    -- мигание при малом HP
    if b.fxBlink and isLow then
        oa = oa * (0.45 + 0.55 * (0.5 + 0.5 * math.sin(now * 9)))
    end

    -- мигание во время неуязвимости
    if (b.invulnT or 0) > 0 and (b.invulnDur or 0) > 0 then
        oa = oa * (0.55 + 0.45 * (math.floor(now * 14) % 2))
    end

    -- смерть: взрыв и плавное скрытие
    local dead = (mx > 0 and cur <= 0.0001)
    if dead then
        if not b._dead then
            b._dead = true
            b.deadT = 0
            if b._init and b.deathBurst then b._pendDeath = true end
        end
        b.deadT = (b.deadT or 0) + dt
        local hd = b.deathHide or 0
        if hd > 0 then
            oa = oa * (1 - clamp01((b.deadT - hd) / 0.6))
            if oa <= 0.01 then
                b._init = true
                return
            end
        end
    else
        b._dead = false
        b.deadT = 0
    end
    b._init = true

    -- шлейф урона: отстаёт от полоски и догоняет с задержкой
    if b.trail == nil or ratio >= b.trail then
        b.trail = ratio
    else
        b.trailDelay = (b.trailDelay or 0) - dt
        if b.trailDelay <= 0 then b.trail = math.max(ratio, b.trail - dt * 0.6) end
    end

    local bgs = styleIdx(b.bgStyle, #BG)
    local fs = styleIdx(b.fillStyle, FILL_COUNT)
    local S = BG[bgs]
    local kind = S.kind

    local cb = col(b, "back", S.back)
    local cbr = nil
    if S.border and S.bt > 0 then cbr = col(b, "border", S.border) end
    local cf = col(b, "fill", DEF_FILL)
    local cl = col(b, "low", nil)
    if cl and fs ~= 6 and (b.lowPct or 0) > 0 and target * 100 <= b.lowPct then cf = cl end
    if b.fxBreathe then cf = lerpc(mulc(cf, 0.72), cf, 0.5 + 0.5 * math.sin(now * 2)) end
    local chit = col(b, "hit", {1.0, 0.15, 0.15, 1})

    -- геометрия (Y инвертирован: плюс = вверх)
    local shake = 0
    if b.fxShake and b.shakeT > 0 then shake = math.sin(now * 70) * 2.5 * (b.hitPower or 1) * (b.shakeT / 0.30) end
    local x = b.ox - w / 2 + shake
    local bob = 0
    if b.fxBob then bob = math.sin(now * 2.2) * h * 0.12 end
    local y = -b.oy - h / 2 + bob

    local R = 0
    if kind == "round" then
        R = S.small and math.min(4, h / 2) or h / 2
    elseif kind == "cut" then
        if S.full then R = h / 2 else R = math.min(h * (S.cutK or 0.32), 7) end
    end
    local bt = math.min(S.bt, h * (S.btK or 0.3333))
    local fi = math.min(bt + (S.inner and 1 or 0), h / 3)

    -- внутренняя область: полоска рисуется ТОЛЬКО в ней
    local ix, iy, iw, ih = x + fi, y + fi, w - 2 * fi, h - 2 * fi
    local rin
    if kind == "cut" then rin = math.max(0, R - fi * 0.41) else rin = math.max(0, R - fi) end
    local fw = iw * ratio
    local rr = math.min(rin, fw / 2)

    -- события: осколки, трещины, волна, искры лечения
    local pend = b._pend
    if pend then
        b._pend = nil
        local pw = b.hitPower or 1
        b.parts = b.parts or {}
        local xa = ix + iw * math.min(pend.oldT, pend.newT)
        local xb = ix + iw * math.max(pend.oldT, pend.newT)
        if xb - xa < 2 then xb = xa + 2 end
        if pend.d < 0 then
            if b.fxShards then
                local n = math.floor((6 + 10 * math.min(1, math.abs(pend.d) / math.max(mx, 1) * 4)) * pw)
                for i = 1, n do
                    if #b.parts >= 60 then table.remove(b.parts, 1) end
                    b.parts[#b.parts + 1] = {
                        k = "shard",
                        x = xa + math.random() * (xb - xa),
                        y = iy + math.random() * ih,
                        vx = (math.random() * 1.6 - 0.4) * h * 6 * pw,
                        vy = (math.random() - 0.75) * h * 8 * pw,
                        t = 0, life = 0.5 + math.random() * 0.4,
                        sz = math.max(1.5, h * 0.10) * (0.6 + math.random() * 0.8),
                        c = {cf[1], cf[2], cf[3]}
                    }
                end
            end
            if b.fxCracks then
                local lo, hi = ix + rin + 2, ix + iw - rin - 2
                if hi > lo then
                    local cx = math.min(math.max((xa + xb) / 2, lo), hi)
                    local lines = {}
                    for k = 1, 2 do
                        local pts = {}
                        local px = math.min(math.max(cx + (k - 1.5) * ih * 0.7, lo), hi)
                        for st = 0, 4 do
                            local jx = 0
                            if st > 0 and st < 4 then jx = (math.random() * 2 - 1) * ih * 0.45 end
                            pts[#pts + 1] = math.min(math.max(px + jx, lo), hi)
                            pts[#pts + 1] = iy + ih * st / 4
                        end
                        lines[#lines + 1] = pts
                    end
                    b.cracks = {t = 0, lines = lines}
                end
            end
            b.waveX = ix + iw * pend.newT
            if b.fxSparks then
                for i = 1, math.floor(10 * pw) do
                    if #b.parts >= 60 then table.remove(b.parts, 1) end
                    local ang = math.random() * math.pi * 2
                    local spd = h * (4 + math.random() * 6)
                    b.parts[#b.parts + 1] = {k = "spark2", x = b.waveX, y = iy + ih / 2,
                        vx = math.cos(ang) * spd, vy = math.sin(ang) * spd, t = 0, life = 0.25 + math.random() * 0.2}
                end
            end
            if b.fxDrops then
                for i = 1, math.floor(5 * pw) do
                    if #b.parts >= 60 then table.remove(b.parts, 1) end
                    b.parts[#b.parts + 1] = {k = "drop", x = xa + math.random() * (xb - xa), y = iy + ih,
                        vx = (math.random() - 0.5) * h * 1.5, vy = h * math.random() * 2, t = 0,
                        life = 0.6 + math.random() * 0.4, sz = math.max(1, h * (0.06 + 0.06 * math.random())),
                        c = {chit[1], chit[2], chit[3]}}
                end
            end
        elseif b.fxHeal then
            for i = 1, 7 do
                if #b.parts >= 60 then table.remove(b.parts, 1) end
                b.parts[#b.parts + 1] = {
                    k = "spark",
                    x = xa + math.random() * (xb - xa),
                    y = iy + math.random() * ih,
                    vx = (math.random() - 0.5) * h * 2,
                    vy = -(0.5 + math.random()) * h * 3,
                    t = 0, life = 0.6 + math.random() * 0.3,
                    sz = math.max(2, h * 0.18)
                }
            end
        end
    end

    -- доп. события: поломка щита, взрыв при смерти
    if b._shieldBroke then
        b._shieldBroke = nil
        local sc0 = col(b, "shield", {0.35, 0.80, 1.0, 1})
        b.parts = b.parts or {}
        for i = 1, 12 do
            if #b.parts >= 60 then table.remove(b.parts, 1) end
            b.parts[#b.parts + 1] = {k = "shard", x = ix + math.random() * iw * math.max(0.1, ratio), y = iy + math.random() * ih,
                vx = (math.random() * 2 - 1) * h * 5, vy = (math.random() - 0.8) * h * 7, t = 0,
                life = 0.5 + math.random() * 0.4, sz = math.max(1.5, h * 0.1) * (0.6 + math.random() * 0.8),
                c = {sc0[1], sc0[2], sc0[3]}}
        end
    end
    if b._pendDeath then
        b._pendDeath = nil
        b.parts = b.parts or {}
        for i = 1, 28 do
            if #b.parts >= 60 then table.remove(b.parts, 1) end
            b.parts[#b.parts + 1] = {k = "shard", x = ix + math.random() * iw, y = iy + math.random() * ih,
                vx = (math.random() * 2 - 1) * h * 7, vy = (math.random() - 0.8) * h * 9, t = 0,
                life = 0.6 + math.random() * 0.5, sz = math.max(1.5, h * 0.12) * (0.6 + math.random() * 0.8),
                c = {cf[1], cf[2], cf[3]}}
        end
    end

    -- 0) тень и свечение под баром
    if b.fxShadow then
        g.setColor(0, 0, 0, 0.30 * oa)
        shape("fill", x + 1.5, y + 2.5, w, h, kind, R)
    end
    if b.fxGlow then
        local gp = 0.8 + 0.2 * math.sin(now * 3)
        for i = 1, 3 do
            setc(cf, oa, 0.14 * (4 - i) / 3 * gp)
            shape("fill", x - i, y - i, w + 2 * i, h + 2 * i, kind, R + i)
        end
    end

    -- 1) фон
    setc(cb, oa)
    shape("fill", x, y, w, h, kind, R)

    -- 1b) освещение: параметры (угол, сила, яркость, цвет) + тень на "дорожке"
    local light = math.floor(tonumber(b.light) or 0)
    local lAng = math.rad(tonumber(b.lightAng) or 90)
    local lv, lh = math.sin(lAng), math.cos(lAng)
    local lStr = math.max(0, math.min(300, tonumber(b.lightStr) or 100)) / 100
    local lBri = math.max(0, math.min(300, tonumber(b.lightBri) or 100)) / 100
    local lc = col(b, "lightc", {1, 1, 1, 1})
    local ltop = lv >= 0
    local lav = 0.25 + 0.75 * math.abs(lv)
    local lah = math.abs(lh)
    if light == 2 then
        local gclip = shapePoly(ix, iy, iw, ih, kind, rin)
        vband(gclip, ix, iy, iw, ih, ltop, 0.00, 0.30, 0, 0, 0, 0.16 * lStr * lav, oa)
        vband(gclip, ix, iy, iw, ih, ltop, 0.00, 0.14, 0, 0, 0, 0.10 * lStr * lav, oa)
        if lah > 0.2 then
            local ww = math.min(ih * 0.5, iw / 3)
            rectC(gclip, ix + rin, ix + iw - rin, (lh < 0) and ix or (ix + iw - ww), iy, ww, ih, 0, 0, 0, 0.12 * lStr * lah, oa)
        end
        if fw < iw - 1 and lh < 0.5 then
            for i = 1, 4 do
                local sw2 = math.min(ih * 0.6 * (5 - i) / 4, iw - fw)
                rectC(gclip, ix + rin, ix + iw - rin, ix + fw, iy, sw2, ih, 0, 0, 0, 0.06 * lStr, oa)
            end
        end
    end

    -- 2) шлейф урона (под полоской)
    if b.fxTrail and fs ~= 4 and b.trail > ratio + 0.002 then
        local tw = iw * b.trail
        setc(col(b, "trail", {1.0, 0.82, 0.35, 0.95}), oa)
        shape("fill", ix, iy, tw, ih, kind, math.min(rin, tw / 2))
    end

    -- 3) полоска
    if fs == 4 then
        -- сегменты
        local n = 10
        if mx >= 1 and mx <= 20 and mx == math.floor(mx) then n = mx end
        local gap = math.min(3, iw / (n * 5))
        local sw = (iw - gap * (n - 1)) / n
        for i = 1, n do
            local sx = ix + (i - 1) * (sw + gap)
            local edge = (i == 1 or i == n) and kind ~= "rect"
            local sk = edge and kind or "rect"
            local srr = edge and math.min(rin, sw / 2) or 0
            g.setColor(1, 1, 1, 0.08 * oa)
            shape("fill", sx, iy, sw, ih, sk, srr)
            local f = clamp01(ratio * n - (i - 1))
            if f > 0 then
                local sfw = sw * f
                setc(cf, oa)
                shape("fill", sx, iy, sfw, ih, sk, math.min(srr, sfw / 2))
                if not edge then
                    g.setColor(1, 1, 1, 0.20 * oa)
                    g.rectangle("fill", sx, iy, sfw, ih * 0.38)
                    g.setColor(0, 0, 0, 0.16 * oa)
                    g.rectangle("fill", sx, iy + ih * 0.78, sfw, ih * 0.22)
                end
            end
        end
    elseif fw > 0.5 then
        local c = cf
        if fs == 6 then
            -- светофор: красный -> жёлтый -> цвет заливки
            local lowc = cl or {0.90, 0.22, 0.20, 1}
            local midc = {0.97, 0.82, 0.20, 1}
            if ratio < 0.5 then c = lerpc(lowc, midc, ratio * 2)
            else c = lerpc(midc, cf, (ratio - 0.5) * 2) end
        end

        local a0 = ix + rin            -- безопасная зона по X для узоров
        local a1 = ix + fw - rr
        local fclip = shapePoly(ix, iy, fw, ih, kind, rr)

        if fs == 1 then                      -- плоская
            setc(c, oa)
            shape("fill", ix, iy, fw, ih, kind, rr)

        elseif fs == 2 or fs == 6 then       -- градиент / светофор
            setc(mulc(c, 0.78), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            band(fclip, ix, iy, fw, ih, 0.00, 0.55, 1, 1, 1, 0.16, oa)
            band(fclip, ix, iy, fw, ih, 0.00, 0.28, 1, 1, 1, 0.16, oa)
            band(fclip, ix, iy, fw, ih, 0.78, 1.00, 0, 0, 0, 0.20, oa)

        elseif fs == 3 then                  -- глянец
            setc(c, oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            band(fclip, ix, iy, fw, ih, 0.10, 0.38, 1, 1, 1, 0.32, oa)
            band(fclip, ix, iy, fw, ih, 0.78, 1.00, 0, 0, 0, 0.14, oa)

        elseif fs == 5 then                  -- деления
            setc(c, oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            band(fclip, ix, iy, fw, ih, 0.00, 0.40, 1, 1, 1, 0.14, oa)
            local n = 10
            if mx >= 1 and mx <= 20 and mx == math.floor(mx) then n = mx end
            for i = 1, n - 1 do
                local tx = ix + iw * i / n
                if tx < ix + fw - 0.5 then
                    rectC(fclip, a0, a1, tx - 0.5, iy, 1, ih, 0, 0, 0, 0.35, oa)
                end
            end

        elseif fs == 7 then                  -- неон
            setc(mulc(c, 0.50), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            local i1 = ih * 0.16
            if fw - 2 * i1 > 1 then
                setc(mulc(c, 0.85), oa)
                shape("fill", ix + i1, iy + i1, fw - 2 * i1, ih - 2 * i1, kind,
                    math.min(math.max(0, rin - i1), (fw - 2 * i1) / 2))
            end
            local i2 = ih * 0.30
            if fw - 2 * i2 > 1 and ih - 2 * i2 > 0.5 then
                g.setColor(math.min(1, c[1] + 0.35), math.min(1, c[2] + 0.35), math.min(1, c[3] + 0.35), (c[4] or 1) * oa)
                shape("fill", ix + i2, iy + i2, fw - 2 * i2, ih - 2 * i2, kind,
                    math.min(math.max(0, rin - i2), (fw - 2 * i2) / 2))
            end

        elseif fs == 8 then                  -- блик (бегущий)
            setc(mulc(c, 0.78), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            band(fclip, ix, iy, fw, ih, 0.00, 0.50, 1, 1, 1, 0.16, oa)
            band(fclip, ix, iy, fw, ih, 0.78, 1.00, 0, 0, 0, 0.18, oa)
            local bx = ix + fw * (((now * 0.45) % 1.5) - 0.25)
            local hw = ih * 0.9
            local x0 = math.max(bx - hw, ix)
            local x1 = math.min(bx + hw, ix + fw)
            if x1 - x0 > 1 then
                rectC(fclip, a0, a1, x0, iy + ih * 0.12, x1 - x0, ih * 0.34, 1, 1, 1, 0.32, oa)
            end

        elseif fs == 9 then                  -- пульс (чем меньше HP, тем быстрее)
            local sp = 2 + (1 - target) * 8
            local k = 0.5 + 0.5 * math.sin(now * sp)
            setc(lerpc(mulc(c, 0.62), c, k), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            band(fclip, ix, iy, fw, ih, 0.00, 0.45, 1, 1, 1, 0.10 + 0.12 * k, oa)
            band(fclip, ix, iy, fw, ih, 0.78, 1.00, 0, 0, 0, 0.18, oa)

        elseif fs == 10 then                 -- бегущие полоски (до самых краёв)
            setc(mulc(c, 0.80), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            local P = math.max(6, ih * 1.2)
            local sw = P * 0.5
            local sl = ih * 0.8
            local off = (now * 16) % P
            local xs = ix - (sw + sl) - P + off
            while xs < ix + fw + sl do
                local p = clipConvex({xs, iy + ih, xs + sw, iy + ih, xs + sw + sl, iy, xs + sl, iy}, fclip)
                if #p >= 6 then
                    g.setColor(1, 1, 1, 0.22 * oa)
                    g.polygon("fill", p)
                end
                xs = xs + P
            end
            band(fclip, ix, iy, fw, ih, 0.78, 1.00, 0, 0, 0, 0.16, oa)

        elseif fs == 11 then                 -- два цвета (градиент слева направо)
            local c2 = col(b, "fill2", nil) or lerpc(c, {1, 1, 0.6, 1}, 0.55)
            setc(lerpc(c, c2, ratio), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            local N = math.max(4, math.min(40, math.floor(fw / 3)))
            for k = 0, N - 1 do
                local x0 = ix + fw * k / N
                local x1 = ix + fw * (k + 1) / N
                local p = clamp01(((x0 + x1) / 2 - ix) / iw)
                local cc = lerpc(c, c2, p)
                rectC(fclip, a0, a1, x0, iy, x1 - x0 + 0.6, ih, cc[1], cc[2], cc[3], cc[4] or 1, oa)
            end
            band(fclip, ix, iy, fw, ih, 0.00, 0.45, 1, 1, 1, 0.16, oa)
            band(fclip, ix, iy, fw, ih, 0.78, 1.00, 0, 0, 0, 0.18, oa)

        elseif fs == 12 then                 -- мозаика (до самых краёв)
            setc(mulc(c, 0.80), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            local q = ih / 2
            if q > 1 then
                local colI = 0
                local sx = ix
                while sx < ix + fw - 0.5 do
                    local sw = math.min(q, ix + fw - sx)
                    for row = 0, 1 do
                        if (row + colI) % 2 == 0 then
                            rectC(fclip, a0, a1, sx, iy + row * q, sw, q, 1, 1, 1, 0.16, oa)
                        end
                    end
                    sx = sx + q
                    colI = colI + 1
                end
            end

        elseif fs == 14 then                 -- огонь (языки пламени)
            setc(mulc(c, 0.55), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            local n = math.max(3, math.floor(fw / (ih * 0.9)))
            local sw = fw / n
            local core = lerpc(c, {1, 0.95, 0.5, 1}, 0.6)
            for i = 0, n - 1 do
                local x0 = ix + i * sw
                local hgt = ih * (0.55 + 0.40 * math.sin(now * 6 + i * 2.1))
                hgt = math.max(ih * 0.2, math.min(ih, hgt))
                local sway = math.sin(now * 4 + i) * sw * 0.15
                local p1 = clipConvex({x0, iy + ih, x0 + sw, iy + ih, x0 + sw / 2 + sway, iy + ih - hgt}, fclip)
                if #p1 >= 6 then
                    g.setColor(c[1], c[2], c[3], (c[4] or 1) * oa)
                    g.polygon("fill", p1)
                end
                local p2 = clipConvex({x0 + sw * 0.2, iy + ih, x0 + sw * 0.8, iy + ih, x0 + sw / 2 + sway, iy + ih - hgt * 0.6}, fclip)
                if #p2 >= 6 then
                    g.setColor(core[1], core[2], core[3], oa)
                    g.polygon("fill", p2)
                end
            end

        elseif fs == 15 then                 -- радуга (переливается)
            local hue0 = now * 0.2
            local br, bg2, bb = hsv(hue0 + ratio * 0.7, 0.75, 1)
            g.setColor(br, bg2, bb, oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            local N = math.max(6, math.min(40, math.floor(fw / 3)))
            for k = 0, N - 1 do
                local x0 = ix + fw * k / N
                local x1 = ix + fw * (k + 1) / N
                local pos = ((x0 + x1) / 2 - ix) / iw
                local r2, g2, b2 = hsv(hue0 + pos * 0.7, 0.75, 1)
                rectC(fclip, a0, a1, x0, iy, x1 - x0 + 0.6, ih, r2, g2, b2, 1, oa)
            end
            band(fclip, ix, iy, fw, ih, 0.00, 0.45, 1, 1, 1, 0.16, oa)
            band(fclip, ix, iy, fw, ih, 0.78, 1.00, 0, 0, 0, 0.18, oa)

        elseif fs == 13 then                 -- зелье с пузырьками
            setc(mulc(c, 0.85), oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
            band(fclip, ix, iy, fw, ih, 0.00, 0.30, 1, 1, 1, 0.18, oa)
            for i = 1, 7 do
                local r = math.max(1, ih * (0.07 + 0.03 * (i % 3)))
                if ih - 2 * r > 0 then
                    local phase = (now * 0.35 + i * 0.137) % 1
                    local by = iy + ih - r - phase * (ih - 2 * r)
                    local hin = math.max(edgeOff(kind, rr, by - r - iy), edgeOff(kind, rr, iy + ih - (by + r)))
                    if hin > 0 then hin = hin + 0.5 end
                    local span = fw - 2 * hin - 2 * r
                    if span > 0 then
                        local bx = ix + hin + r + span * ((i * 0.618034) % 1)
                        g.setColor(1, 1, 1, 0.38 * oa)
                        g.circle("fill", bx, by, r)
                    end
                end
            end
        end

        -- 3b) ОСВЕЩЕНИЕ полоски (0 - нет, 1 - Cartoon, 2 - Реалистичное)
        if light == 1 then
            -- мультяшное: жёсткие ступени света/тени, блик-чёрточка, чёрный контур
            vband(fclip, ix, iy, fw, ih, ltop, 0.10, 0.36, lc[1], lc[2], lc[3], 0.34 * lStr * lav, oa)
            vband(fclip, ix, iy, fw, ih, not ltop, 0.00, 0.30, 0, 0, 0, 0.24 * lStr * lav, oa)
            local sw3 = math.min(ih * 0.9, fw * 0.3)
            if lah > 0.2 and sw3 > 1 then
                local litRight = lh > 0
                rectC(fclip, a0, a1, litRight and (ix + fw - sw3) or ix, iy, sw3, ih, lc[1], lc[2], lc[3], 0.22 * lStr * lah, oa)
                rectC(fclip, a0, a1, litRight and ix or (ix + fw - sw3), iy, sw3, ih, 0, 0, 0, 0.18 * lStr * lah, oa)
            end
            local dl = math.min(fw * 0.30, ih * 1.5, fw - ih * 0.45 - 1)
            if dl > 2 then
                local dx = (lh > 0.3) and (ix + fw - ih * 0.45 - dl) or (ix + ih * 0.45)
                local dy = ltop and (iy + ih * 0.15) or (iy + ih * 0.72)
                rectC(fclip, a0, a1, dx, dy, dl, math.max(1, ih * 0.13), lc[1], lc[2], lc[3], math.min(1, 0.75 * lStr), oa)
            end
            if fw > 3 and ih > 3 then
                g.setColor(0, 0, 0, math.min(1, 0.55 * lStr) * oa)
                g.setLineWidth(1)
                shape("line", ix + 0.5, iy + 0.5, fw - 1, ih - 1, kind, math.max(0, rr - 0.5))
            end
        elseif light == 2 then
            -- реалистичное (лёгкое): плавный градиент, мягкий блик, отражённый свет, затемнение краёв
            local hs = {0.60, 0.48, 0.36, 0.24, 0.12}
            for i = 1, 5 do
                vband(fclip, ix, iy, fw, ih, ltop, 0, hs[i], lc[1], lc[2], lc[3], 0.04 * lStr * lav, oa)
                vband(fclip, ix, iy, fw, ih, not ltop, 0, hs[i], 0, 0, 0, 0.055 * lStr * lav, oa)
            end
            vband(fclip, ix, iy, fw, ih, ltop, 0.08, 0.20, lc[1], lc[2], lc[3], 0.16 * lStr * lav, oa)
            vband(fclip, ix, iy, fw, ih, not ltop, 0.08, 0.16, lc[1], lc[2], lc[3], 0.07 * lStr * lav, oa)
            local ew = math.min(ih * 0.6, fw / 3)
            if ew > 1 then
                local darkRight = lh <= 0
                for i = 1, 4 do
                    local sw2 = ew * i / 4
                    local xd = darkRight and (ix + fw - sw2) or ix
                    local xl = darkRight and ix or (ix + fw - sw2)
                    rectC(fclip, a0, a1, xd, iy, sw2, ih, 0, 0, 0, 0.05 * lStr * (0.6 + 0.8 * lah), oa)
                    rectC(fclip, a0, a1, xl, iy, sw2, ih, lc[1], lc[2], lc[3], 0.035 * lStr * (0.5 + lah), oa)
                end
            end
        end
        if light > 0 then
            if lBri > 1.001 then
                g.setColor(lc[1], lc[2], lc[3], math.min(1, (lBri - 1) * 0.30) * oa)
                shape("fill", ix, iy, fw, ih, kind, rr)
            elseif lBri < 0.999 then
                g.setColor(0, 0, 0, (1 - lBri) * 0.55 * oa)
                shape("fill", ix, iy, fw, ih, kind, rr)
            end
        end

        -- статусы: цветная накладка на полоску
        if b.stat then
            for k, st in pairs(b.stat) do
                local sc2 = STAT_COL[k]
                if sc2 then
                    g.setColor(sc2[1], sc2[2], sc2[3], (0.16 + 0.10 * math.sin(now * 4 + k)) * oa)
                    shape("fill", ix, iy, fw, ih, kind, rr)
                end
            end
        end

        -- звёзды (мерцающие искорки внутри полоски)
        local smar = ih * 0.25 + 2
        if b.fxStars and (a1 - a0) > 2 * smar + 2 then
            for i = 1, 4 do
                local cyc = now * 0.8 + i * 0.37
                local ph = cyc % 1
                local sd = math.floor(cyc) * 13.1 + i * 7.7
                local sx = a0 + smar + hash(sd) * ((a1 - a0) - 2 * smar)
                local sy = iy + ih * (0.2 + 0.6 * hash(sd + 3.3))
                local sa = math.sin(ph * math.pi)
                local sr2 = math.max(1, ih * 0.22 * sa)
                g.setColor(1, 1, 1, 0.9 * sa * oa)
                g.setLineWidth(1)
                g.line(sx - sr2, sy, sx + sr2, sy)
                g.line(sx, sy - sr2, sx, sy + sr2)
            end
        end

        -- мерцание после удара
        if b.fxFlicker and b.flickerT > 0 and math.floor(b.flickerT * 16) % 2 == 0 then
            g.setColor(1, 1, 1, 0.55 * oa)
            shape("fill", ix, iy, fw, ih, kind, rr)
        end

        -- 4) вспышка при уроне / лечении
        if b.fxFlash then
            if b.hitT > 0 then
                g.setColor(1, 1, 1, (b.hitT / 0.35) * 0.55 * oa)
                shape("fill", ix, iy, fw, ih, kind, rr)
            elseif b.healT > 0 then
                g.setColor(0.6, 1, 0.7, (b.healT / 0.35) * 0.45 * oa)
                shape("fill", ix, iy, fw, ih, kind, rr)
            end
        end
    end

    -- 5) щит / броня
    local sv = b.shield or 0
    local smx = b.shieldMax or mx
    if sv > 0 and smx > 0 then
        local sw = iw * clamp01(sv / smx)
        if sw > 1 then
            local srr = math.min(rin, sw / 2)
            local sc = col(b, "shield", {0.35, 0.80, 1.0, 1})
            local sclip = shapePoly(ix, iy, sw, ih, kind, srr)
            local sst = math.floor(tonumber(b.shieldStyle) or 1)
            if sst == 2 then
                band(sclip, ix, iy, sw, ih, 0.00, 1.00, sc[1], sc[2], sc[3], 0.38 * (sc[4] or 1), oa)
                band(sclip, ix, iy, sw, ih, 0.00, 0.20, 1, 1, 1, 0.30, oa)
            elseif sst == 3 then
                band(sclip, ix, iy, sw, ih, 0.58, 1.00, sc[1], sc[2], sc[3], 0.95 * (sc[4] or 1), oa)
                band(sclip, ix, iy, sw, ih, 0.58, 0.72, 1, 1, 1, 0.40, oa)
            else
                band(sclip, ix, iy, sw, ih, 0.00, 0.42, sc[1], sc[2], sc[3], 0.95 * (sc[4] or 1), oa)
                band(sclip, ix, iy, sw, ih, 0.00, 0.14, 1, 1, 1, 0.45, oa)
            end
            if (b.shieldHitT or 0) > 0 then
                band(sclip, ix, iy, sw, ih, 0.00, 1.00, 1, 1, 1, (b.shieldHitT / 0.25) * 0.6, oa)
            end
        end
    end

    -- 5b) эффекты удара: трещины, волна, глитч
    if b.cracks and b.fxCracks then
        local ck = b.cracks
        ck.t = ck.t + dt
        if ck.t > 0.7 then
            b.cracks = nil
        else
            local a = (1 - ck.t / 0.7) * oa
            for _, pts in ipairs(ck.lines) do
                g.setLineWidth(2)
                g.setColor(0, 0, 0, 0.75 * a)
                g.line(pts)
                g.setLineWidth(1)
                g.setColor(1, 1, 1, 0.55 * a)
                g.line(pts)
            end
        end
    end

    if b.fxWave and b.waveT > 0 and b.waveX then
        local pr = 1 - b.waveT / 0.35
        local wclip = shapePoly(ix, iy, iw, ih, kind, rin)
        local spd = iw * 1.2
        for dir = -1, 1, 2 do
            for k = 0, 2 do
                local wx = b.waveX + dir * pr * spd - dir * k * ih * 0.25
                if wx >= ix and wx <= ix + iw then
                    rectC(wclip, ix + rin, ix + iw - rin, wx - 1, iy, 2, ih, 1, 1, 1, (0.55 - k * 0.15) * (1 - pr), oa)
                end
            end
        end
    end

    if b.fxGlitch and b.glitchT > 0 then
        local seed = math.floor(now * 25)
        local function rnd(n)
            local v = math.sin(n * 12.9898 + seed * 78.233) * 43758.5453
            return v - math.floor(v)
        end
        local lo, hi = ix + rin, ix + iw - rin
        if hi - lo > 6 then
            for i = 1, 3 do
                local gy = iy + rnd(i) * (ih * 0.8)
                local gh = math.min(math.max(1, ih * (0.12 + 0.10 * rnd(i + 5))), iy + ih - gy)
                local gw = (hi - lo) * (0.2 + 0.5 * rnd(i + 9))
                local gx = lo + rnd(i + 3) * ((hi - lo) - gw)
                if i % 2 == 0 then g.setColor(0, 1, 1, 0.5 * (b.glitchT / 0.30) * oa)
                else g.setColor(1, 0, 0.8, 0.5 * (b.glitchT / 0.30) * oa) end
                g.rectangle("fill", gx, gy, gw, gh)
            end
        end
    end

    -- 6) украшения фона поверх полоски
    if S.gloss then
        band(shapePoly(ix, iy, iw, ih, kind, rin), ix, iy, iw, ih, 0.06, 0.45, 1, 1, 1, 0.16, oa)
    end
    if S.pixel then
        g.setColor(1, 1, 1, 0.18 * oa)
        g.rectangle("fill", ix, iy, iw, math.min(1, ih))
    end
    if S.underline then
        g.setColor(1, 1, 1, 0.30 * oa)
        g.rectangle("fill", x, y + h - 1, w, 1)
    end

    -- 7) рамка (рисуется внутрь, наружу не выступает)
    if cbr then
        if S.crystal then
            crystalFrame(cbr, oa, x, y, w, h, R, bt, now)
        elseif S.wood then
            woodFrame(cbr, oa, x, y, w, h, bt)
        elseif S.frame and FRAMES[S.frame] then
            FRAMES[S.frame](cbr, oa, x, y, w, h, bt, now)
        else
            if S.glow then
                local gw = math.min(bt + 3, h / 3)
                setc(cbr, oa, 0.22)
                g.setLineWidth(gw)
                shape("line", x + gw / 2, y + gw / 2, w - gw, h - gw, kind, math.max(0, R - gw / 2))
            end
            setc(cbr, oa)
            g.setLineWidth(bt)
            shape("line", x + bt / 2, y + bt / 2, w - bt, h - bt, kind, math.max(0, R - bt / 2))
        end
        if S.inner then
            g.setColor(0, 0, 0, 0.65 * oa)
            g.setLineWidth(1)
            shape("line", x + bt + 0.5, y + bt + 0.5, w - 2 * bt - 1, h - 2 * bt - 1, kind, math.max(0, R - bt - 0.5))
        end
        if S.bevel then
            g.setColor(1, 1, 1, 0.35 * oa)
            g.rectangle("fill", x, y, w, 1)
            g.rectangle("fill", x, y, 1, h)
            g.setColor(0, 0, 0, 0.55 * oa)
            g.rectangle("fill", x, y + h - 1, w, 1)
            g.rectangle("fill", x + w - 1, y, 1, h)
        end
    end

    -- 7b) красная рамка при ударе / тревога при малом HP
    if (b.fxHitBorder and b.hitBT > 0) or (b.fxAlarm and isLow) then
        local bw = math.min(math.max(bt, 2), h / 3)
        local al = 0
        if b.fxHitBorder and b.hitBT > 0 then al = (b.hitBT / 0.40) * 0.9 end
        if b.fxAlarm and isLow then al = math.max(al, 0.30 + 0.35 * math.sin(now * 6)) end
        if al > 0 then
            g.setColor(chit[1], chit[2], chit[3], al * oa)
            g.setLineWidth(bw)
            shape("line", x + bw / 2, y + bw / 2, w - bw, h - bw, kind, math.max(0, R - bw / 2))
        end
    end

    -- 8) текст "текущее/макс"
    local font = g.getFont()
    local fh = font:getHeight()
    if b.showText then
        local shownV = math.max(0, math.min(cur, math.max(mx, 0)))
        local tm = math.floor(tonumber(b.textMode) or 1)
        local str
        if tm == 2 then
            str = math.floor((mx > 0 and shownV / mx * 100 or 0) + 0.5) .. "%"
        elseif tm == 3 then
            str = tostring(math.floor(shownV + 0.5))
        else
            str = math.floor(shownV + 0.5) .. "/" .. math.floor(math.max(mx, 0) + 0.5)
        end
        local fwid = font:getWidth(str)
        if fh > 0 and fwid > 0 then
            local sc = math.min((h * 0.85) / fh, (w - 4) / fwid, 2)
            if sc > 0.2 then
                local tx = x + w / 2 - fwid * sc / 2
                local ty = y + h / 2 - fh * sc / 2
                g.setColor(0, 0, 0, 0.8 * oa)
                g.print(str, tx + 1, ty + 1, 0, sc, sc)
                g.setColor(1, 1, 1, oa)
                g.print(str, tx, ty, 0, sc, sc)
            end
        end
    end

    -- 9) всплывающие числа (-5 / +3)
    if b.pops and #b.pops > 0 and fh > 0 then
        for i = #b.pops, 1, -1 do
            local p = b.pops[i]
            p.t = p.t + dt
            if p.t > 0.9 then
                table.remove(b.pops, i)
            else
                local f = p.t / 0.9
                local sc = math.max(0.8, math.min(1.6, (h * 0.9) / fh))
                local fwid = font:getWidth(p.txt)
                local tx = x + w / 2 - fwid * sc / 2 + p.off
                local ty = y - fh * sc - 4 - f * h * 2
                local al = (1 - f * f) * oa
                g.setColor(0, 0, 0, 0.8 * al)
                g.print(p.txt, tx + 1, ty + 1, 0, sc, sc)
                if p.good then g.setColor(0.4, 1, 0.5, al) else g.setColor(1, 0.3, 0.3, al) end
                g.print(p.txt, tx, ty, 0, sc, sc)
            end
        end
    end

    -- 10) частицы: осколки, искры, капли, угольки
    if b.parts and #b.parts > 0 then
        for i = #b.parts, 1, -1 do
            local p = b.parts[i]
            p.t = p.t + dt
            if p.t >= p.life then
                table.remove(b.parts, i)
            else
                local f = 1 - p.t / p.life
                local k = p.k
                if k == "shard" then
                    p.vy = p.vy + h * 30 * dt
                    p.x = p.x + p.vx * dt
                    p.y = p.y + p.vy * dt
                    g.setColor(p.c[1], p.c[2], p.c[3], f * oa)
                    g.rectangle("fill", p.x - p.sz / 2, p.y - p.sz / 2, p.sz, p.sz)
                elseif k == "spark" then
                    p.x = p.x + p.vx * dt
                    p.y = p.y + p.vy * dt
                    local r = p.sz * (0.6 + 0.4 * f)
                    g.setColor(0.55, 1, 0.65, f * oa)
                    g.setLineWidth(1)
                    g.line(p.x - r, p.y, p.x + r, p.y)
                    g.line(p.x, p.y - r, p.x, p.y + r)
                elseif k == "spark2" then
                    p.x = p.x + p.vx * dt
                    p.y = p.y + p.vy * dt
                    g.setLineWidth(1.5)
                    g.setColor(1, 0.55 + 0.4 * f, 0.2, f * oa)
                    g.line(p.x, p.y, p.x - p.vx * 0.04, p.y - p.vy * 0.04)
                elseif k == "drop" then
                    p.vy = p.vy + h * 25 * dt
                    p.x = p.x + p.vx * dt
                    p.y = p.y + p.vy * dt
                    g.setColor(p.c[1], p.c[2], p.c[3], f * oa)
                    g.circle("fill", p.x, p.y, p.sz)
                elseif k == "ember" then
                    p.x = p.x + p.vx * dt
                    p.y = p.y + p.vy * dt
                    g.setColor(p.c[1], p.c[2], p.c[3], f * 0.9 * oa)
                    g.circle("fill", p.x, p.y, p.sz)
                end
            end
        end
    end

    -- 11) угольки статусов
    if b.stat then
        b._embT = (b._embT or 0) + dt
        if b._embT > 0.12 then
            b._embT = 0
            b.parts = b.parts or {}
            for k, st in pairs(b.stat) do
                local sc2 = STAT_COL[k]
                if sc2 and iw > 8 and #b.parts < 60 then
                    b.parts[#b.parts + 1] = {k = "ember", x = ix + rin + math.random() * math.max(1, iw - 2 * rin),
                        y = iy + ih * math.random(), vx = (math.random() - 0.5) * h * 0.8,
                        vy = -h * (1.5 + math.random()), t = 0, life = 0.5 + math.random() * 0.3,
                        sz = math.max(1, h * 0.07), c = {sc2[1], sc2[2], sc2[3]}}
                end
            end
        end
    end
end

-- обёртка: отдача, сердцебиение, качка (общее преобразование бара)
function L.draw(self, b)
    if not b.visible then
        L.sync(b)   -- даже скрытый бар принимает удары по щиту/броне
        return
    end
    local now = love.timer.getTime()
    local sc, rot = 1, 0
    local pw = b.hitPower or 1
    local pt = b.punchT or 0
    if b.fxPunch and pt > 0 then
        sc = sc * (1 + 0.20 * pw * math.sin(math.pi * (1 - pt / 0.22)))
    end
    if b.fxHeart and b._isLow then
        local s1 = math.max(0, math.sin(now * 7))
        local s2 = math.max(0, math.sin(now * 7 - 1.1))
        sc = sc * (1 + 0.06 * (s1 ^ 6 + 0.6 * s2 ^ 6))
    end
    local wt = b.wobT or 0
    if b.fxWobble and wt > 0 then
        rot = math.sin(wt * 40) * 0.10 * pw * (wt / 0.5)
    end
    if sc ~= 1 or rot ~= 0 then
        local g = love.graphics
        local cx, cy = b.ox, -b.oy
        g.push()
        g.translate(cx, cy)
        g.rotate(rot)
        g.scale(sc, sc)
        g.translate(-cx, -cy)
        local ok, err = pcall(drawBar, self, b)
        g.pop()
        if not ok then error(err, 0) end
    else
        drawBar(self, b)
    end
end

function L.drawAll(self)
    local g = love.graphics
    local cr, cg, cb, ca = g.getColor()
    local lw = g.getLineWidth()
    g.push()
    g.translate(self.x, self.y)
    for _, b in pairs(self._hb) do
        g.push()
        if b.rot then g.rotate(tonumber(self.rotate) or 0) end
        local ok, err = pcall(L.draw, self, b)
        if not ok and not b._err then
            b._err = true
            print("HealthBar error: " .. tostring(err))
        end
        g.pop()
    end
    g.pop()
    g.setColor(cr, cg, cb, ca)
    g.setLineWidth(lw)
end

-- Общая обёртка object.draw (одна функция на всех -> нет двойной отрисовки)
function L.wrapper(self, ...)
    if self._hbIn then return end
    self._hbIn = true
    local o = self._hbOld
    local ok, err = true, nil
    if o then ok, err = pcall(o, self, ...) end
    if self._hb and not self.isHide then pcall(L.drawAll, self) end
    self._hbIn = false
    if not ok then error(err, 0) end
end

function L.install(object)
    if object._hbOwner ~= object then
        object._hb = {}
        object._hbOwner = object
    end
    if object.draw ~= L.wrapper and object._hbInstalledFor ~= object then
        object._hbOld = object.draw
        object.draw = L.wrapper
    end
    object._hbInstalledFor = object
end

-- ПРЕСЕТЫ: готовые комбинации фона + полоски + цветов
local PRESETS = {
    {bg = 2,  fill = 2,  c = "#3FCF4F", c2 = "",        low = "#E03030"},  -- 1 Классика
    {bg = 16, fill = 14, c = "#FF5A14", c2 = "",        low = ""},         -- 2 Огонь
    {bg = 11, fill = 3,  c = "#4CC3FF", c2 = "",        low = ""},         -- 3 Лёд
    {bg = 7,  fill = 10, c = "#6BE02F", c2 = "",        low = ""},         -- 4 Яд
    {bg = 4,  fill = 2,  c = "#FFC93C", c2 = "",        low = ""},         -- 5 Золото
    {bg = 10, fill = 7,  c = "#00F0FF", c2 = "",        low = ""},         -- 6 Неон
    {bg = 15, fill = 9,  c = "#D41F3A", c2 = "",        low = ""},         -- 7 Кровь (шипы)
    {bg = 3,  fill = 13, c = "#4D7BFF", c2 = "",        low = ""},         -- 8 Мана
    {bg = 20, fill = 7,  c = "#33CCFF", c2 = "",        low = ""},         -- 9 Электро
    {bg = 21, fill = 15, c = "#FFFFFF", c2 = "",        low = ""},         -- 10 Радуга
    {bg = 19, fill = 13, c = "#4CD964", c2 = "",        low = ""},         -- 11 Природа
    {bg = 18, fill = 5,  c = "#E0A030", c2 = "",        low = ""},         -- 12 Стимпанк
    {bg = 17, fill = 8,  c = "#B8BEC8", c2 = "",        low = ""},         -- 13 Цепи
    {bg = 12, fill = 2,  c = "#6FCF3F", c2 = "",        low = ""},         -- 14 Дерево
    {bg = 13, fill = 11, c = "#FF9A1F", c2 = "#FFE066", low = ""},         -- 15 Гекс
}

function L.preset(b, n)
    n = math.floor(tonumber(n) or 1)
    local p = PRESETS[n] or PRESETS[1]
    b.bgStyle = p.bg
    b.fillStyle = p.fill
    b.raw.fill = p.c
    b.raw.fill2 = p.c2
    b.raw.back = ""
    b.raw.border = ""
    b.raw.low = p.low
end

-- ---------------- ИГРОВАЯ ЛОГИКА ----------------
-- запись значения ТОЛЬКО в привязанную переменную.
-- Запомненное значение берётся из самой переменной, поэтому бар не может от неё "отвязаться".
local function writeVal(b, v)
    if b.setVal then pcall(b.setVal, v) end
    local now = getv(b)
    b.lastVal = now
    return now
end
L.write = writeVal

-- событие удара (общее для автоматического и ручного запуска)
function L.hitFx(b, oldT, newT, d)
    b.hitT = 0.35
    b.shakeT = 0.30
    b.trailDelay = 0.45
    b.hitBT = 0.40
    b.punchT = 0.22
    b.glitchT = 0.30
    b.waveT = 0.35
    b.flickerT = 0.5
    b.wobT = 0.5
    b._pend = {d = d, oldT = oldT, newT = newT}
end

-- ручной запуск эффекта: 1 удар, 2 лечение, 3 вспышка, 4 тряска, 5 отдача, 6 глитч
function L.fire(b, k)
    k = math.floor(tonumber(k) or 1)
    local t = b.prevTarget or 1
    if k == 1 then
        L.hitFx(b, t, math.max(0, t - 0.15), -1)
    elseif k == 2 then
        b.healT = 0.35
        b._pend = {d = 1, oldT = math.max(0, t - 0.15), newT = t}
    elseif k == 3 then
        b.hitT = 0.35
    elseif k == 4 then
        b.shakeT = 0.30
    elseif k == 5 then
        b.punchT = 0.22
    elseif k == 6 then
        b.glitchT = 0.30
    end
end

-- удар по здоровью: неуязвимость -> сопротивление и броня -> лимит -> щит.
-- Возвращает, сколько урона дошло до здоровья.
local function absorb(b, amt, pierce, noInv)
    amt = tonumber(amt) or 0
    if amt <= 0 then return 0 end
    b.lastHitT = 0
    if not noInv and (b.invulnT or 0) > 0 then return 0 end
    local dmg = amt
    if not pierce then
        dmg = dmg * (1 - math.max(0, math.min(1, (b.resist or 0) / 100)))
        dmg = math.max(0, dmg - (b.armor or 0))
    end
    if (b.dmgCap or 0) > 0 then dmg = math.min(dmg, b.dmgCap) end
    if not pierce and (b.shield or 0) > 0 and dmg > 0 then
        local ab = math.max(0, math.min(1, (b.shieldAbs or 100) / 100))
        local taken = math.min(b.shield, dmg * ab)
        b.shield = b.shield - taken
        dmg = dmg - taken
        b.shieldHitT = 0.25
        if b.shield <= 0.0001 then
            b.shield = 0
            b._shieldBroke = true
        end
    end
    if not noInv then b.invulnT = b.invulnDur or 0 end
    return dmg
end

-- ГЛАВНОЕ: читаем переменную; если она упала - это удар. Прогоняем его через
-- щит/броню и записываем в переменную реальное HP.
function L.sync(b)
    local v, m = getv(b)
    if b.lastVal == nil then
        b.lastVal = v
    elseif v < b.lastVal - 0.000001 then
        local hp = absorb(b, b.lastVal - v, false, false)
        local want = math.max(0, b.lastVal - hp)
        if math.abs(want - v) > 0.000001 then v = writeVal(b, want) end
    end
    if b.overheal and m > 0 and v > m then
        b.shield = math.min(b.shieldMax or m, (b.shield or 0) + (v - m))
        v = writeVal(b, m)
    end
    b.lastVal = v
    return v, m
end

-- урон / лечение от статусов (тоже через переменную)
function L.damage(b, amt, pierce, noInv)
    local v = getv(b)
    local hp = absorb(b, amt, pierce, noInv)
    writeVal(b, math.max(0, v - hp))
    return hp
end

local function healBy(b, amt)
    local v, m = getv(b)
    local nv = v + amt
    if nv > m then
        if b.overheal then
            b.shield = math.min(b.shieldMax or m, (b.shield or 0) + (nv - m))
        end
        nv = m
    end
    writeVal(b, nv)
end

function L.setValue(b, v, m)
    v = tonumber(v)
    if v then writeVal(b, v) end
    m = tonumber(m)
    if m then b.getMax = function() return m end end
end

function L.setPct(b, pct)
    local _, m = getv(b)
    writeVal(b, m * math.max(0, math.min(100, tonumber(pct) or 0)) / 100)
end

function L.revive(b, pct)
    local _, m = getv(b)
    writeVal(b, m * math.max(1, math.min(100, tonumber(pct) or 50)) / 100)
    b._dead = false
    b.deadT = 0
    b.invulnT = 0
end

-- статусы: 1 яд, 2 огонь, 3 кровотечение, 4 заморозка, 5 исцеление
function L.addStatus(b, kind, rate, dur)
    kind = math.floor(tonumber(kind) or 1)
    if kind < 1 or kind > 5 then return end
    b.stat = b.stat or {}
    b.stat[kind] = {rate = tonumber(rate) or 0, left = math.max(0, tonumber(dur) or 0), acc = 0}
end

function L.clearStatus(b, kind)
    kind = math.floor(tonumber(kind) or 0)
    if kind <= 0 then
        b.stat = nil
    elseif b.stat then
        b.stat[kind] = nil
    end
end

function L.tickStatus(b, dt)
    if not b.stat then return end
    for k, st in pairs(b.stat) do
        st.left = st.left - dt
        if st.left <= 0 then
            b.stat[k] = nil
        elseif k == 1 or k == 2 or k == 3 or k == 5 then
            st.acc = st.acc + dt
            while st.acc >= 0.5 do
                st.acc = st.acc - 0.5
                local before = getv(b)
                if k == 5 then
                    healBy(b, st.rate * 0.5)
                else
                    L.damage(b, st.rate * 0.5, k ~= 2, true)
                end
                local after = getv(b)
                if b.prevCur then b.prevCur = b.prevCur + (after - before) end
            end
        end
    end
end

-- значения для блоков-значений
function L.stat(object, name, what, arg)
    local b = object._hb and object._hb[tostring(name)]
    local isBool = (what == "dead" or what == "low" or what == "invuln" or what == "status")
    if not b then
        if isBool then return false end
        return 0
    end
    local v, m = getv(b)
    if what == "hp" then return v
    elseif what == "max" then return m
    elseif what == "pct" then
        if m > 0 then return v / m * 100 end
        return 0
    elseif what == "shield" then return b.shield or 0
    elseif what == "dead" then return v <= 0.0001
    elseif what == "low" then
        return m > 0 and v > 0.0001 and (v / m * 100) <= (tonumber(arg) or 25)
    elseif what == "invuln" then return (b.invulnT or 0) > 0
    elseif what == "status" then
        return b.stat ~= nil and b.stat[math.floor(tonumber(arg) or 1)] ~= nil
    end
    return 0
end

_G._hbLib = L
end
]==]

return {
    id = "healthbar_plugin",
    name = "Health Bar",
    author = "Health Bar",

    onInit = function(plugin)
        local red    = {0.85, 0.25, 0.30, 1}
        local purple = {0.60, 0.35, 0.85, 1}
        local orange = {0.95, 0.55, 0.20, 1}
        local blue   = {0.25, 0.55, 0.90, 1}
        local green  = {0.30, 0.75, 0.40, 1}

        local main   = newCategory("Health Bar", {color = red})
        local cBase  = main:addCategory("Основа", {color = red})
        local cStyle = main:addCategory("Стили", {color = purple})
        local cFx    = main:addCategory("Эффекты", {color = orange})
        local cFight = main:addCategory("Бой", {color = blue})
        local cVals  = main:addCategory("Значения", {color = green})

        local TF = "  local function tf(v) v = tostring(v):lower() return v == '1' or v == 'true' or v == 't' end\n"

        local function T(label, default) return {kind = "text", default = default, label = label} end
        local function F(ctx, i) return tostring(ctx.formula(i)) end
        local function NAME() return {T("Имя", "hp")} end

        -- обёртка: находит бар по имени (параметр 1) и выполняет body, если он есть
        local function withBar(ctx, body)
            ctx.add("do\n" .. TF ..
                "  local b = object._hb and object._hb[tostring(" .. F(ctx, 1) .. ")]\n" ..
                "  if b then\n" .. body .. "  end\nend\n")
            return ctx.getCode()
        end

        -- необязательное число: пустое поле = оставить как было
        local function setNum(field, expr, lo, hi)
            local val = "v"
            if lo then val = "math.max(" .. lo .. ", " .. val .. ")" end
            if hi then val = "math.min(" .. hi .. ", " .. val .. ")" end
            return "    do local v = tonumber(" .. expr .. ") if v then b." .. field .. " = " .. val .. " end end\n"
        end
        local function setBool(field, expr)
            return "    b." .. field .. " = tf(" .. expr .. ")\n"
        end

        local function add(cat, color, id, text, params, gen, typ)
            cat:addBlock({id = id, text = text, type = typ or "block", color = color, params = params, generateCode = gen})
        end

        -- ============================================================
        --  ОСНОВА
        -- ============================================================
        add(cBase, red, "hb_create", "Создать Health Bar", {
            {T("Имя", "hp")},
            {{kind = "variables", name = "var", label = "Перем."}},
            {T("Макс", "100")},
            {T("Ширина", "120"), T("Высота", "14")},
            {T("Смещ. X", "0"), T("Смещ. Y", "90")},
            {T("Фон 1-21", "2"), T("Полоска 1-15", "2")},
        }, function(ctx)
            -- запись в переменную: обычная функция прямо в коде проекта (без loadstring)
            local expr = F(ctx, 2)
            local target = expr:match("up%.vars%b[]") or expr:match("object%.vars%b[]")
                or expr:match("^%s*([%a_][%w_%.]*%b[])%s*$")
            local setter = ""
            if target then setter = "  b.setVal = function(v) " .. target .. " = v end\n" end
            local body = "do\n" ..
                "  _G._hbLib.install(object)\n" ..
                "  local nm = tostring(" .. F(ctx, 1) .. ")\n" ..
                "  local b = object._hb[nm]\n" ..
                "  if not b then\n" ..
                "    b = {bgStyle = 1, fillStyle = 1, smoothOn = false, smoothPct = 60, lowPct = 0, visible = true, showText = false, rot = false, raw = {}, res = {}}\n" ..
                "    object._hb[nm] = b\n" ..
                "  end\n" ..
                "  b.lastVal = nil\n" ..
                "  b.setVal = nil\n" ..
                setter ..
                "  b.getVal = function() return tonumber(" .. F(ctx, 2) .. ") or 0 end\n" ..
                "  b.getMax = function() return tonumber(" .. F(ctx, 3) .. ") or 100 end\n" ..
                "  b.w = tonumber(" .. F(ctx, 4) .. ") or 120\n" ..
                "  b.h = tonumber(" .. F(ctx, 5) .. ") or 14\n" ..
                "  b.ox = tonumber(" .. F(ctx, 6) .. ") or 0\n" ..
                "  b.oy = tonumber(" .. F(ctx, 7) .. ") or 0\n" ..
                "  b.bgStyle = math.floor(tonumber(" .. F(ctx, 8) .. ") or 1)\n" ..
                "  b.fillStyle = math.floor(tonumber(" .. F(ctx, 9) .. ") or 1)\n" ..
                "end\n"
            ctx.add(LIB .. "\n" .. body)
            return ctx.getCode()
        end)

        add(cBase, red, "hb_delete", "Удалить Health Bar", {NAME()}, function(ctx)
            ctx.add("do\n  if object._hb then object._hb[tostring(" .. F(ctx, 1) .. ")] = nil end\nend\n")
            return ctx.getCode()
        end)

        add(cBase, red, "hb_preset", "Пресет Health Bar (1-15)", {
            {T("Имя", "hp")}, {T("Пресет 1-15", "2")},
        }, function(ctx)
            return withBar(ctx, "    if _G._hbLib then _G._hbLib.preset(b, " .. F(ctx, 2) .. ") end\n")
        end)

        add(cBase, red, "hb_size", "Размер и позиция Health Bar", {
            {T("Имя", "hp")},
            {T("Ширина", "120"), T("Высота", "14")},
            {T("Смещ. X", "0"), T("Смещ. Y", "90")},
        }, function(ctx)
            return withBar(ctx,
                setNum("w", F(ctx, 2), "6") .. setNum("h", F(ctx, 3), "3") ..
                setNum("ox", F(ctx, 4)) .. setNum("oy", F(ctx, 5)))
        end)

        add(cBase, red, "hb_options", "Настройки Health Bar", {
            {T("Имя", "hp")},
            {T("Текст 0/1", "1"), T("Видим 0/1", "1")},
            {T("Мало %", "25"), T("Поворот 0/1", "0")},
            {T("Прозрачн. %", "100"), T("Текст 1-3", "1")},
        }, function(ctx)
            return withBar(ctx,
                setBool("showText", F(ctx, 2)) .. setBool("visible", F(ctx, 3)) ..
                setNum("lowPct", F(ctx, 4), "0") .. setBool("rot", F(ctx, 5)) ..
                "    do local v = tonumber(" .. F(ctx, 6) .. ") if v then b.opacity = math.max(0, math.min(1, v / 100)) end end\n" ..
                "    do local v = tonumber(" .. F(ctx, 7) .. ") if v then b.textMode = math.max(1, math.min(3, math.floor(v))) end end\n")
        end)

        add(cBase, red, "hb_setvalue", "Значение Health Bar", {
            {T("Имя", "hp")}, {T("Значение", "50")}, {T("Макс (необяз.)", "")},
        }, function(ctx)
            return withBar(ctx, "    _G._hbLib.setValue(b, " .. F(ctx, 2) .. ", " .. F(ctx, 3) .. ")\n")
        end)

        add(cBase, red, "hb_setpct", "Заполнить Health Bar на %", {
            {T("Имя", "hp")}, {T("Процент", "100")},
        }, function(ctx)
            return withBar(ctx, "    _G._hbLib.setPct(b, " .. F(ctx, 2) .. ")\n")
        end)

        -- ============================================================
        --  СТИЛИ
        -- ============================================================
        add(cStyle, purple, "hb_bgstyle", "Стиль фона (1-21)", {
            {T("Имя", "hp")}, {T("Фон 1-21", "3")},
        }, function(ctx)
            return withBar(ctx, "    b.bgStyle = math.floor(tonumber(" .. F(ctx, 2) .. ") or 1)\n")
        end)

        add(cStyle, purple, "hb_fillstyle", "Стиль полоски (1-15)", {
            {T("Имя", "hp")}, {T("Полоска 1-15", "3")},
        }, function(ctx)
            return withBar(ctx, "    b.fillStyle = math.floor(tonumber(" .. F(ctx, 2) .. ") or 1)\n")
        end)

        add(cStyle, purple, "hb_colors", "Цвета Health Bar", {
            {T("Имя", "hp")},
            {T("Полоска", "#3FCF4F")},
            {T("Цвет 2", "")},
            {T("Фон", "")},
            {T("Рамка", "")},
            {T("Мало HP", "#E03030")},
            {T("Шлейф", "")},
        }, function(ctx)
            return withBar(ctx,
                "    b.raw.fill = " .. F(ctx, 2) .. "\n" ..
                "    b.raw.fill2 = " .. F(ctx, 3) .. "\n" ..
                "    b.raw.back = " .. F(ctx, 4) .. "\n" ..
                "    b.raw.border = " .. F(ctx, 5) .. "\n" ..
                "    b.raw.low = " .. F(ctx, 6) .. "\n" ..
                "    b.raw.trail = " .. F(ctx, 7) .. "\n")
        end)

        add(cStyle, purple, "hb_light", "Освещение Health Bar", {
            {T("Имя", "hp")},
            {T("Стиль 0-2", "1"), T("Угол °", "90")},
            {T("Сила %", "100"), T("Яркость %", "100")},
            {T("Цвет света", "")},
        }, function(ctx)
            return withBar(ctx,
                "    b.light = math.max(0, math.min(2, math.floor(tonumber(" .. F(ctx, 2) .. ") or 0)))\n" ..
                setNum("lightAng", F(ctx, 3)) ..
                setNum("lightStr", F(ctx, 4), "0", "300") ..
                setNum("lightBri", F(ctx, 5), "0", "300") ..
                "    b.raw.lightc = " .. F(ctx, 6) .. "\n")
        end)

        add(cStyle, purple, "hb_smooth", "Плавность Health Bar", {
            {T("Имя", "hp")},
            {T("Вкл 0/1", "1"), T("Проценты %", "60")},
        }, function(ctx)
            return withBar(ctx,
                setBool("smoothOn", F(ctx, 2)) ..
                "    b.smoothPct = math.max(0, math.min(100, tonumber(" .. F(ctx, 3) .. ") or 0))\n")
        end)

        -- ============================================================
        --  ЭФФЕКТЫ
        -- ============================================================
        add(cFx, orange, "hb_effects", "Эффекты Health Bar", {
            {T("Имя", "hp")},
            {T("Шлейф 0/1", "1"), T("Вспышка 0/1", "1")},
            {T("Тряска 0/1", "0"), T("Числа 0/1", "1")},
            {T("Тревога 0/1", "0"), T("Мигание 0/1", "0")},
            {T("Автоскрыт 0/1", "0"), T("Покачив. 0/1", "0")},
            {T("Искры лечен. 0/1", "1"), T("Тень 0/1", "0")},
            {T("Свечение 0/1", "0"), T("Дыхание 0/1", "0")},
            {T("Звёзды 0/1", "0"), T("Сердцебиен. 0/1", "0")},
        }, function(ctx)
            return withBar(ctx,
                setBool("fxTrail", F(ctx, 2)) .. setBool("fxFlash", F(ctx, 3)) ..
                setBool("fxShake", F(ctx, 4)) .. setBool("fxPop", F(ctx, 5)) ..
                setBool("fxAlarm", F(ctx, 6)) .. setBool("fxBlink", F(ctx, 7)) ..
                setBool("fxHide", F(ctx, 8)) .. setBool("fxBob", F(ctx, 9)) ..
                setBool("fxHeal", F(ctx, 10)) .. setBool("fxShadow", F(ctx, 11)) ..
                setBool("fxGlow", F(ctx, 12)) .. setBool("fxBreathe", F(ctx, 13)) ..
                setBool("fxStars", F(ctx, 14)) .. setBool("fxHeart", F(ctx, 15)))
        end)

        add(cFx, orange, "hb_hit", "Эффекты удара Health Bar", {
            {T("Имя", "hp")},
            {T("Осколки 0/1", "1"), T("Трещины 0/1", "1")},
            {T("Отдача 0/1", "1"), T("Крас. рамка 0/1", "1")},
            {T("Глитч 0/1", "0"), T("Волна 0/1", "0")},
            {T("Искры 0/1", "0"), T("Капли 0/1", "0")},
            {T("Мерцание 0/1", "0"), T("Качка 0/1", "0")},
            {T("Цвет удара", "")},
            {T("Сила %", "100")},
        }, function(ctx)
            return withBar(ctx,
                setBool("fxShards", F(ctx, 2)) .. setBool("fxCracks", F(ctx, 3)) ..
                setBool("fxPunch", F(ctx, 4)) .. setBool("fxHitBorder", F(ctx, 5)) ..
                setBool("fxGlitch", F(ctx, 6)) .. setBool("fxWave", F(ctx, 7)) ..
                setBool("fxSparks", F(ctx, 8)) .. setBool("fxDrops", F(ctx, 9)) ..
                setBool("fxFlicker", F(ctx, 10)) .. setBool("fxWobble", F(ctx, 11)) ..
                "    b.raw.hit = " .. F(ctx, 12) .. "\n" ..
                "    b.hitPower = math.max(0, math.min(3, (tonumber(" .. F(ctx, 13) .. ") or 100) / 100))\n")
        end)

        add(cFx, orange, "hb_fire", "Запустить эффект Health Bar", {
            {T("Имя", "hp")}, {T("1 удар 2 лечен. 3 вспышка 4 тряска 5 отдача 6 глитч", "1")},
        }, function(ctx)
            return withBar(ctx, "    _G._hbLib.fire(b, " .. F(ctx, 2) .. ")\n")
        end)

        -- ============================================================
        --  БОЙ
        -- ============================================================
        add(cFight, blue, "hb_revive", "Воскресить Health Bar", {
            {T("Имя", "hp")}, {T("HP %", "50")},
        }, function(ctx)
            return withBar(ctx, "    _G._hbLib.revive(b, " .. F(ctx, 2) .. ")\n")
        end)

        add(cFight, blue, "hb_shield", "Щит Health Bar", {
            {T("Имя", "hp")},
            {T("Щит", "20")},
            {T("Макс. щит (0 = как HP)", "0")},
            {T("Поглощает %", "100")},
            {T("Затухание/сек", "0")},
            {T("Цвет щита", "")},
            {T("Вид щита 1-3", "1")},
            {T("Излишек HP в щит 0/1", "0")},
        }, function(ctx)
            return withBar(ctx,
                setNum("shield", F(ctx, 2), "0") ..
                "    do local v = tonumber(" .. F(ctx, 3) .. ") if v then b.shieldMax = (v > 0) and v or nil end end\n" ..
                setNum("shieldAbs", F(ctx, 4), "0", "100") ..
                setNum("shieldDecay", F(ctx, 5), "0") ..
                "    b.raw.shield = " .. F(ctx, 6) .. "\n" ..
                "    do local v = tonumber(" .. F(ctx, 7) .. ") if v then b.shieldStyle = math.max(1, math.min(3, math.floor(v))) end end\n" ..
                setBool("overheal", F(ctx, 8)))
        end)

        add(cFight, blue, "hb_shieldadd", "Добавить щит Health Bar", {
            {T("Имя", "hp")}, {T("Количество", "10")},
        }, function(ctx)
            return withBar(ctx,
                "    local _, m = _G._hbLib.getv(b)\n" ..
                "    b.shield = math.min(b.shieldMax or m, (b.shield or 0) + math.max(0, tonumber(" .. F(ctx, 2) .. ") or 0))\n")
        end)

        add(cFight, blue, "hb_shieldbreak", "Сломать щит Health Bar", {NAME()}, function(ctx)
            return withBar(ctx, "    if (b.shield or 0) > 0 then\n      b.shield = 0\n      b._shieldBroke = true\n    end\n")
        end)

        add(cFight, blue, "hb_armor", "Броня и защита Health Bar", {
            {T("Имя", "hp")},
            {T("Броня (минус от удара)", "0"), T("Сопротивление %", "0")},
            {T("Лимит урона (0 = нет)", "0"), T("Неуязвимость сек", "0")},
        }, function(ctx)
            return withBar(ctx,
                setNum("armor", F(ctx, 2), "0") .. setNum("resist", F(ctx, 3), "0", "100") ..
                setNum("dmgCap", F(ctx, 4), "0") .. setNum("invulnDur", F(ctx, 5), "0"))
        end)

        add(cFight, blue, "hb_regen", "Регенерация Health Bar", {
            {T("Имя", "hp")},
            {T("Скорость/сек", "2"), T("Задержка после урона сек", "3")},
        }, function(ctx)
            return withBar(ctx, setNum("regenRate", F(ctx, 2), "0") .. setNum("regenDelay", F(ctx, 3), "0"))
        end)

        add(cFight, blue, "hb_status", "Наложить статус Health Bar", {
            {T("Имя", "hp")},
            {T("1 яд 2 огонь 3 кровь 4 лёд 5 лечение", "1")},
            {T("Сила/сек", "2"), T("Длительность сек", "5")},
        }, function(ctx)
            return withBar(ctx, "    _G._hbLib.addStatus(b, " .. F(ctx, 2) .. ", " .. F(ctx, 3) .. ", " .. F(ctx, 4) .. ")\n")
        end)

        add(cFight, blue, "hb_clearstatus", "Снять статусы Health Bar", {
            {T("Имя", "hp")}, {T("Тип (0 = все)", "0")},
        }, function(ctx)
            return withBar(ctx, "    _G._hbLib.clearStatus(b, " .. F(ctx, 2) .. ")\n")
        end)

        add(cFight, blue, "hb_death", "Смерть Health Bar", {
            {T("Имя", "hp")},
            {T("Взрыв 0/1", "1"), T("Скрыть через сек (0 = нет)", "0")},
        }, function(ctx)
            return withBar(ctx, setBool("deathBurst", F(ctx, 2)) .. setNum("deathHide", F(ctx, 3), "0"))
        end)

        -- ============================================================
        --  ЗНАЧЕНИЯ (блоки-значения)
        -- ============================================================
        local function valueBlock(id, text, params, what, numeric, argIdx)
            add(cVals, green, id, text, params, function(ctx)
                local arg = argIdx and F(ctx, argIdx) or "nil"
                local call = "_G._hbLib.stat(object, " .. F(ctx, 1) .. ", '" .. what .. "', " .. arg .. ")"
                if numeric then
                    return "(_G._hbLib and " .. call .. " or 0)"
                end
                return "(_G._hbLib ~= nil and " .. call .. ")"
            end, "value")
        end

        valueBlock("hb_v_hp",     "HP бара",          {NAME()}, "hp",     true)
        valueBlock("hb_v_max",    "Макс. HP бара",    {NAME()}, "max",    true)
        valueBlock("hb_v_pct",    "HP бара в %",      {NAME()}, "pct",    true)
        valueBlock("hb_v_shield", "Щит бара",         {NAME()}, "shield", true)
        valueBlock("hb_v_dead",   "Бар мёртв?",       {NAME()}, "dead",   false)
        valueBlock("hb_v_low",    "HP бара ниже % ?", {{T("Имя", "hp")}, {T("Порог %", "25")}}, "low", false, 2)
        valueBlock("hb_v_invuln", "Бар неуязвим?",    {NAME()}, "invuln", false)
        valueBlock("hb_v_status", "На баре статус?",  {{T("Имя", "hp")}, {T("Тип 1-5", "1")}}, "status", false, 2)
    end
}
