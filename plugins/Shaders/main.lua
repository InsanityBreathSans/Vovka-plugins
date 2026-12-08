-- ============================================================
--  Эффекты: шейдеры (экран / объект / один раз), сквош, дыхание
--  v2: вариации VHS, настраиваемая плавность (вход/выход),
--      плавный режим «параметры → ноль» (пиксели 6 → 1 и т.д.)
-- ============================================================
return {
    id = "fx_shaders",
    name = "Эффекты: шейдеры, сквош, дыхание",
    author = "",

    onInit = function(plugin)

        -- Движок целиком хранится строкой и встраивается в сгенерированный
        -- код блоков: в собранном APK плагин не запускается, а код блоков остаётся.
        local ENGINE_SRC = [=======[
local FX = {active = {}, shaders = {}, failed = {}, errCount = 0, fadeMode = 1}
_G._fxEngine = FX
local unpack = table.unpack or unpack
local NP = 6   -- максимум настроек у одного шейдера
local function clamp(v, a, b)
if v < a then return a elseif v > b then return b end
return v
end
local HEADER = [===[
extern float time;
extern vec2 res;
extern vec2 sres;
extern vec4 rc;
extern float obj;
extern float p1;
extern float p2;
extern float p3;
extern float p4;
extern float p5;
extern float p6;
float hash(vec2 p) {
vec3 p3 = fract(vec3(p.x, p.y, p.x) * 0.1031);
p3 += dot(p3, p3.yzx + 33.33);
return fract((p3.x + p3.y) * p3.z);
}
float sstep(float a, float b, float x) {
float t = clamp((x - a) / (b - a + 0.0001), 0.0, 1.0);
return t * t * (3.0 - 2.0 * t);
}
float len2(vec2 v) { return sqrt(dot(v, v)); }
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
vec2 toLoc(vec2 uv) { return (uv - rc.xy) / rc.zw + 0.5; }
vec2 toTex(vec2 l) { return (l - 0.5) * rc.zw + rc.xy; }
vec4 S(Image tex, vec2 l) { return Texel(tex, toTex(l)); }
vec4 TS(Image tex, vec2 l) {
vec4 c = Texel(tex, toTex(l));
if (obj > 0.5 && c.a > 0.001) { c.rgb /= c.a; }
return c;
}
vec4 UP(vec4 c) {
if (obj > 0.5 && c.a > 0.001) { c.rgb /= c.a; }
return c;
}
vec4 outp(vec3 col, float a) {
if (obj > 0.5) { return vec4(col * a, a); }
return vec4(col, 1.0);
}
]===]
local DEFS = {}
local DEF = {}
local function def(id, name, ps, code)
local d = {id = id, name = name, ps = ps, code = code}
table.insert(DEFS, d)
DEF[id] = d
end
def("fisheye", "Рыбий глаз",
{{"Сила", "0.6"}, {"Зум", "1"}, {"Центр X", "0.5"}, {"Центр Y", "0.5"},
{"Хроматика", "0"}, {"Края: 0 чёрные 1 растянуть", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 c = vec2(p3, p4);
vec2 p = (L - c) * 2.0;
float r2 = dot(p, p);
p *= (1.0 + p1 * r2) / (1.0 + p1);
p /= max(p2, 0.1);
vec2 q = p * 0.5 + c;
if (p6 > 0.5) {
q = clamp(q, 0.0, 1.0);
} else if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
return vec4(0.0, 0.0, 0.0, 1.0 - obj);
}
float ab = p5 * 0.03 * r2;
vec4 sr = S(tex, (q - c) * (1.0 + ab) + c);
vec4 sg = S(tex, q);
vec4 sb = S(tex, (q - c) * (1.0 - ab) + c);
return vec4(sr.r, sg.g, sb.b, max(sg.a, max(sr.a, sb.a)));
}
]===])
def("footage", "Found footage",
{{"Сила", "1"}, {"Зерно", "1"}, {"Тряска", "1"}, {"Полоса", "1"},
{"Цвет", "1"}, {"Виньетка", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float t = time;
vec2 L = toLoc(uv);
vec2 p = L * 2.0 - 1.0;
p *= 1.0 + 0.10 * I * dot(p, p);
vec2 q = p * 0.5 + 0.5;
q += vec2(sin(t * 1.7) * 0.0020 + sin(t * 9.0) * 0.0007,
sin(t * 1.3) * 0.0020 + sin(t * 11.0) * 0.0007) * I * p3;
float row = floor(q.y * res.y / 2.0);
q.x += (hash(vec2(row, floor(t * 20.0))) - 0.5) * 0.0020 * I * p3;
float bandPos = 1.0 - fract(t * 0.11);
float band = (1.0 - sstep(0.0, 0.07, abs(q.y - bandPos))) * p4;
q.x += band * 0.012 * I * sin(q.y * 120.0 + t * 25.0);
float ca = (0.0015 + band * 0.006) * I;
vec4 sr = TS(tex, vec2(q.x + ca, q.y));
vec4 sg = TS(tex, q);
vec4 sb = TS(tex, vec2(q.x - ca, q.y));
vec3 col = vec3(sr.r, sg.g, sb.b);
float a = max(sg.a, max(sr.a, sb.a));
float inside = step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0);
col = mix(col, vec3(luma(col)), 0.30 * I * p5);
col = mix(col, col * vec3(1.08, 1.0, 0.82), clamp(I * p5, 0.0, 1.0));
col = (col - 0.5) * (1.0 + 0.10 * I) + 0.5;
col += (hash(uv * sres + vec2(fract(t) * 91.7, fract(t * 1.7) * 53.1)) - 0.5) * 0.14 * I * p2;
float lines = clamp(res.y / 4.0, 24.0, 270.0);
col *= 1.0 - 0.07 * I * (0.5 + 0.5 * sin(L.y * lines * 6.28318));
col *= 1.0 + 0.04 * I * (hash(vec2(floor(t * 14.0), 3.0)) - 0.5);
vec2 vc = (L - 0.5) * vec2(res.x / res.y, 1.0);
col *= 1.0 - sstep(0.30, 0.95, len2(vc)) * 0.75 * min(I, 1.4) * p6;
return outp(col * inside, a * inside);
}
]===])
def("crt", "CRT-монитор",
{{"Изгиб", "0.6"}, {"Линии", "0.35"}, {"Маска RGB", "1"}, {"Яркость", "1.15"},
{"Виньетка", "0.35"}, {"Число линий", "240"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 p = L * 2.0 - 1.0;
p *= 1.0 + p1 * 0.25 * vec2(p.y * p.y, p.x * p.x);
vec2 q = p * 0.5 + 0.5;
if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
return vec4(0.0, 0.0, 0.0, 1.0 - obj);
}
vec4 c0 = TS(tex, q);
vec3 col = c0.rgb;
float lines = clamp(res.y / 4.0, 24.0, max(p6, 24.0));
float sl = 0.5 + 0.5 * sin(q.y * lines * 6.28318);
col *= 1.0 - p2 * sl;
float m = mod(floor(q.x * res.x), 3.0);
vec3 mask = vec3(0.7) + 0.3 * vec3(step(m, 0.5), step(0.5, m) * step(m, 1.5), step(1.5, m));
col *= mix(vec3(1.0), mask, clamp(p3, 0.0, 1.0)) * p4;
vec2 e = abs(p);
col *= 1.0 - p5 * pow(max(e.x, e.y), 6.0);
return outp(col, c0.a);
}
]===])
def("vhs", "VHS",
{{"Сила", "1"}, {"Шум", "1"}, {"Смещение цвета", "1"}, {"Полосы-помехи", "1"},
{"Волна", "1"}, {"Линии", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float t = time;
vec2 L = toLoc(uv);
vec2 q = L;
q.x += (sin(q.y * 35.0 + t * 2.0) * 0.0012 + sin(q.y * 220.0 + t * 12.0) * 0.0005) * I * p5;
float tick = floor(t * 3.0);
float on = step(0.65, hash(vec2(tick, 11.0)));
float gy = hash(vec2(tick, 3.0));
float gh = 0.02 + 0.06 * hash(vec2(tick, 7.0));
float inBand = on * step(gy, q.y) * step(q.y, gy + gh);
q.x += inBand * 0.035 * I * p4 * sin(t * 60.0 + q.y * 400.0);
float off = 0.004 * I * p3;
vec4 sr = TS(tex, q + vec2(off, 0.0));
vec4 sg = TS(tex, q);
vec4 sb = TS(tex, q - vec2(off, 0.0));
vec3 col = vec3(sr.r, sg.g, sb.b);
float a = max(sg.a, max(sr.a, sb.a));
float strip = sstep(0.93, 1.0, q.y);
float n = hash(floor(q * res / 2.0) + vec2(fract(t) * 97.0, 0.0));
col = mix(col, vec3(n), strip * 0.6 * min(I, 1.5) * clamp(p2, 0.0, 1.0));
col += (hash(uv * sres + vec2(fract(t) * 71.0, 5.0)) - 0.5) * 0.08 * I * p2;
col = mix(col, vec3(luma(col)), -0.2 * min(I, 1.5));
float lines = clamp(res.y / 4.0, 24.0, 240.0);
col *= 1.0 - 0.08 * I * p6 * (0.5 + 0.5 * sin(L.y * lines * 6.28318));
return outp(col, a);
}
]===])
def("vhs_track", "VHS: Трекинг",
{{"Сила", "1"}, {"Высота сбоя внизу", "0.12"}, {"Тряска сбоя", "1"}, {"Шум и выпадения", "1"},
{"Размазывание цвета", "1"}, {"Скорость", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float t = time * max(p6, 0.05);
vec2 L = toLoc(uv);
vec2 q = L;
float h = clamp(p2, 0.0, 0.5);
float b = sstep(1.0 - h, 1.0, L.y);
float jit = (hash(vec2(floor(L.y * res.y / 2.0), floor(t * 24.0))) - 0.5) * 2.0;
q.x += b * b * 0.05 * I * p3 * (jit + sin(L.y * 60.0 + t * 8.0));
float pos = fract(t * 0.13);
float tr = 1.0 - sstep(0.0, 0.03, abs(L.y - pos));
q.x += tr * 0.02 * I * p3 * sin(L.y * 300.0 + t * 30.0);
q.x += sin(L.y * 25.0 + t * 1.7) * 0.0012 * I * p3;
float sm = (1.5 + b * 6.0 + tr * 4.0) * I * p5 / res.x;
vec2 o = vec2(sm, 0.0);
vec4 s0 = S(tex, q);
vec4 avg = (s0 * 2.0 + S(tex, q + o) + S(tex, q - o) + S(tex, q + o * 2.0) + S(tex, q - o * 2.0)) / 6.0;
vec4 c0 = UP(s0);
vec4 ca = UP(avg);
vec3 col = ca.rgb - vec3(luma(ca.rgb)) + vec3(luma(c0.rgb));
vec2 sd = vec2(fract(t) * 97.0, fract(t * 1.7) * 41.0);
float n = hash(floor(uv * sres / 2.0) + sd);
col = mix(col, vec3(n), clamp(b * 0.75 * Ic * p4, 0.0, 1.0));
col = mix(col, vec3(n), clamp(tr * 0.25 * Ic * p4, 0.0, 1.0));
col += (hash(uv * sres + sd) - 0.5) * 0.06 * I * p4;
float tk = floor(t * 12.0);
float rw = floor(L.y * res.y / 2.0);
float dr = step(0.994, hash(vec2(rw, tk)));
float sx = hash(vec2(rw, tk + 9.0));
float ln = 0.04 + 0.2 * hash(vec2(rw, tk + 3.0));
float ins = step(sx, L.x) * step(L.x, sx + ln);
col = mix(col, vec3(1.0), clamp(dr * ins * 0.85 * Ic * p4, 0.0, 1.0));
col = mix(vec3(luma(col)), col, 1.0 + 0.15 * I);
return outp(col, c0.a);
}
]===])
def("vhs_home", "VHS: Домашнее видео",
{{"Сила", "1"}, {"Мягкость", "1"}, {"Тепло цвета", "1"}, {"Свечение светлого", "1"},
{"Цветной шум", "1"}, {"Дрожание камеры", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float t = time;
vec2 L = toLoc(uv);
vec2 q = L;
float tk = floor(t * 7.0);
q.y += (hash(vec2(tk, 2.0)) - 0.5) * 0.0025 * I * p6;
q.x += sin(L.y * 9.0 + t * 1.4) * 0.0012 * I * p6;
float hs = sstep(0.96, 1.0, L.y);
q.x += hs * 0.012 * I * sin(L.y * 500.0 + t * 20.0);
vec2 o = vec2(1.6 * I * p2 / res.x, 0.0);
vec4 s0 = S(tex, q);
vec4 sf = (s0 * 3.0 + (S(tex, q + o) + S(tex, q - o)) * 2.0 + S(tex, q + o * 2.0) + S(tex, q - o * 2.0)) / 9.0;
vec4 cs = UP(sf);
vec3 col = cs.rgb;
float Wm = min(I * p3, 1.5);
col = mix(vec3(luma(col)), col, 1.0 + 0.30 * I);
col *= mix(vec3(1.0), vec3(1.07, 1.0, 0.86), min(Wm, 1.0));
col += vec3(0.05, 0.02, -0.02) * Wm * 0.5;
float hl = sstep(0.55, 1.0, luma(col));
col += hl * 0.20 * I * p4 * vec3(1.0, 0.88, 0.7);
vec2 sd = vec2(fract(t) * 71.0, fract(t * 1.3) * 33.0);
vec2 cp = floor(uv * sres / 3.0) + sd;
vec3 cn = vec3(hash(cp), hash(cp + 13.0), hash(cp + 29.0)) - 0.5;
col += cn * 0.10 * I * p5;
col += (hash(uv * sres + sd) - 0.5) * 0.04 * I * p5;
col *= 1.0 - 0.06 * I * (0.5 + 0.5 * sin(L.y * clamp(res.y / 3.0, 24.0, 300.0) * 6.28318));
vec2 vc = (L - 0.5) * vec2(res.x / res.y, 1.0);
col *= 1.0 - sstep(0.35, 0.95, len2(vc)) * 0.35 * Ic;
return outp(col, cs.a);
}
]===])
def("vhs_rewind", "VHS: Перемотка",
{{"Сила", "1"}, {"Полос", "3"}, {"Скорость", "1"}, {"Дрожь кадра", "1"},
{"Шум в полосах", "1"}, {"Смещение цвета", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float t = time * max(p3, 0.05);
vec2 L = toLoc(uv);
vec2 q = L;
float nb = max(p2, 1.0);
float x = L.y * nb + t * 0.7;
float id = floor(x);
float f = fract(x);
float on = step(0.4, hash(vec2(id, 4.0)));
float w = 0.25 + 0.2 * hash(vec2(id, 8.0));
float band = on * sstep(0.0, 0.06, f) * (1.0 - sstep(w, w + 0.08, f));
float rowj = (hash(vec2(floor(L.y * res.y / 3.0), floor(t * 30.0))) - 0.5) * 2.0;
q.x += band * (0.05 * rowj + 0.015 * sin(L.y * 80.0 + t * 20.0)) * I;
q.y += (hash(vec2(floor(t * 25.0), 6.0)) - 0.5) * 0.012 * I * p4;
q.x += (hash(vec2(floor(L.y * res.y / 2.0), floor(t * 25.0))) - 0.5) * 0.004 * I * p4;
float ca = (0.003 + band * 0.008) * I * p6;
vec4 sr = TS(tex, q + vec2(ca, 0.0));
vec4 sg = TS(tex, q);
vec4 sb = TS(tex, q - vec2(ca, 0.0));
vec3 col = vec3(sr.r, sg.g, sb.b);
float a = max(sg.a, max(sr.a, sb.a));
vec2 sd = vec2(fract(t) * 91.0, id);
float n = hash(floor(uv * sres / 2.0) + sd);
col = mix(col, vec3(n), clamp(band * 0.6 * Ic * p5, 0.0, 1.0));
col *= 1.0 + band * 0.25 * I;
col += (hash(uv * sres + sd) - 0.5) * 0.07 * I * p5;
col = mix(vec3(luma(col)), col, 1.0 - 0.15 * Ic);
return outp(col, a);
}
]===])
def("vhs_worn", "VHS: Затёртая кассета",
{{"Сила", "1"}, {"Выпадения и вспышки", "1"}, {"Выцветание", "1"}, {"Складка ленты", "1"},
{"Дрожь", "1"}, {"Шум", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float t = time;
vec2 L = toLoc(uv);
vec2 q = L;
float rw = floor(L.y * res.y / 2.0);
q.x += (sin(L.y * 18.0 + t * 1.3) * 0.0018 + (hash(vec2(rw, floor(t * 18.0))) - 0.5) * 0.0025) * I * p5;
float cy = 0.15 + 0.7 * hash(vec2(floor(t / 3.0), 5.0));
float cr = 1.0 - sstep(0.0, 0.02, abs(L.y - cy));
q.x += cr * 0.03 * I * p4 * sin(L.y * 500.0 + t * 4.0);
float ca = 0.0035 * I;
vec4 sr = TS(tex, q + vec2(ca, 0.0));
vec4 sg = TS(tex, q);
vec4 sb = TS(tex, q - vec2(ca, 0.0));
vec3 col = vec3(sr.r, sg.g, sb.b);
float a = max(sg.a, max(sr.a, sb.a));
float W = min(I * p3, 1.5);
col = mix(col, vec3(luma(col)), 0.45 * min(W, 1.0));
col *= mix(vec3(1.0), vec3(0.86, 1.0, 1.06), min(W, 1.0));
col = col * (1.0 - 0.15 * W) + 0.07 * W;
vec2 sd = vec2(fract(t) * 83.0, fract(t * 1.9) * 37.0);
float n = hash(floor(uv * sres / 2.0) + sd);
col = mix(col, vec3(n), clamp(cr * 0.5 * Ic * p4, 0.0, 1.0));
col += (hash(uv * sres + sd) - 0.5) * 0.12 * I * p6;
float tk = floor(t * 15.0);
float dr = step(0.988, hash(vec2(rw, tk)));
float sx = hash(vec2(rw, tk + 9.0));
float ln = 0.05 + 0.25 * hash(vec2(rw, tk + 3.0));
float ins = step(sx, L.x) * step(L.x, sx + ln);
col = mix(col, vec3(0.95), clamp(dr * ins * 0.8 * Ic * p2, 0.0, 1.0));
float bt = floor(t * 4.0);
float bk = step(0.93, hash(vec2(bt, 12.0)));
float by = hash(vec2(bt, 13.0));
float bh = 0.01 + 0.03 * hash(vec2(bt, 14.0));
float bin = bk * step(by, L.y) * step(L.y, by + bh);
col = mix(col, vec3(n), clamp(bin * 0.8 * Ic * p2, 0.0, 1.0));
vec2 vc = (L - 0.5) * vec2(res.x / res.y, 1.0);
col *= 1.0 - sstep(0.35, 0.95, len2(vc)) * 0.4 * Ic;
return outp(col, a);
}
]===])
def("night", "Ночное видение",
{{"Яркость", "2"}, {"Шум", "0.2"}, {"Цвет R", "0.12"}, {"Цвет G", "1"},
{"Цвет B", "0.3"}, {"Виньетка", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = TS(tex, L);
float l = clamp(luma(c0.rgb) * p1, 0.0, 1.0);
l += (hash(uv * sres + vec2(fract(time) * 83.0, fract(time * 1.3) * 41.0)) - 0.5) * p2;
float lines = clamp(res.y / 4.0, 24.0, 270.0);
l *= 0.9 + 0.1 * sin(L.y * lines * 6.28318);
vec2 vc = (L - 0.5) * vec2(res.x / res.y, 1.0);
l *= 1.0 - sstep(0.40, 0.85, len2(vc)) * clamp(p6, 0.0, 1.0);
l = clamp(l, 0.0, 1.0);
return outp(vec3(p3, p4, p5) * l, c0.a);
}
]===])
def("glitch", "Глитч",
{{"Сила", "1"}, {"Частота", "1"}, {"Строк", "24"}, {"RGB-сдвиг", "1"},
{"Шанс вспышки", "0.3"}, {"Перенос по краям 0/1", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
float tk = floor(time * 8.0 * max(p2, 0.1));
float burst = step(1.0 - clamp(p5, 0.0, 1.0), hash(vec2(tk, 1.0)));
float rowId = floor(L.y * max(p3, 1.0));
float act = step(0.55, hash(vec2(rowId, tk + 5.0)));
float sh = (hash(vec2(rowId, tk)) - 0.5) * 0.14 * p1 * burst * act;
float sp = 0.012 * p1 * p4 * burst;
vec2 q = vec2(L.x + sh, L.y);
float xr = q.x + sp;
float xg = q.x;
float xb = q.x - sp;
if (obj < 0.5 && p6 > 0.5) { xr = fract(xr); xg = fract(xg); xb = fract(xb); }
vec4 sr = S(tex, vec2(xr, q.y));
vec4 sg = S(tex, vec2(xg, q.y));
vec4 sb = S(tex, vec2(xb, q.y));
return vec4(sr.r, sg.g, sb.b, max(sg.a, max(sr.a, sb.a)));
}
]===])
def("pixel", "Пикселизация",
{{"Размер", "6"}, {"Размер Y (0 = как X)", "0"}, {"Цветов (0 = без)", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 sz = vec2(max(p1, 1.0), max((p2 > 0.5) ? p2 : p1, 1.0));
vec2 cells = res / sz;
vec2 q = (floor(L * cells) + 0.5) / cells;
vec4 s = S(tex, q);
if (p3 > 1.5) { s = floor(s * p3 + 0.5) / p3; }
return s;
}
]===])
def("blur", "Размытие",
{{"Радиус X", "2"}, {"Радиус Y (0 = как X)", "0"}, {"Яркость", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 r = vec2(max(p1, 0.0), max((p2 > 0.05) ? p2 : p1, 0.0));
vec2 o = r / res;
vec4 s = S(tex, L) * 4.0;
s += (S(tex, L + vec2(o.x, 0.0)) + S(tex, L - vec2(o.x, 0.0))
+ S(tex, L + vec2(0.0, o.y)) + S(tex, L - vec2(0.0, o.y))) * 2.0;
s += S(tex, L + o) + S(tex, L - o)
+ S(tex, L + vec2(o.x, -o.y)) + S(tex, L + vec2(-o.x, o.y));
s /= 16.0;
s.rgb = min(s.rgb * p3, vec3(s.a));
return s;
}
]===])
def("vignette", "Виньетка",
{{"Сила", "0.7"}, {"Радиус", "0.35"}, {"Мягкость", "0.5"},
{"Цвет R", "0"}, {"Цвет G", "0"}, {"Цвет B", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = TS(tex, L);
float v = sstep(p2, p2 + max(p3, 0.05), len2((L - 0.5) * vec2(res.x / res.y, 1.0)));
vec3 col = mix(c0.rgb, vec3(p4, p5, p6), v * clamp(p1, 0.0, 1.0));
return outp(col, c0.a);
}
]===])
def("chroma", "Хроматика",
{{"Сила", "0.02"}, {"Режим: 0 радиально 1 гориз. 2 верт.", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 d = L - 0.5;
if (p2 > 0.5 && p2 < 1.5) { d = vec2(0.25, 0.0); }
if (p2 > 1.5) { d = vec2(0.0, 0.25); }
vec4 sr = S(tex, L + d * p1);
vec4 sg = S(tex, L);
vec4 sb = S(tex, L - d * p1);
return vec4(sr.r, sg.g, sb.b, max(sg.a, max(sr.a, sb.a)));
}
]===])
def("wave", "Волны",
{{"Амплитуда", "0.01"}, {"Частота", "20"}, {"Скорость", "1"},
{"Ось: 0 обе 1 X 2 Y", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
float t = time * p3;
vec2 w = vec2(sin(L.y * p2 + t * 3.0), cos(L.x * p2 + t * 2.5)) * p1;
if (p4 > 0.5 && p4 < 1.5) { w.y = 0.0; }
if (p4 > 1.5) { w.x = 0.0; }
return S(tex, L + w);
}
]===])
def("gray", "Чёрно-белый", {{"Сила", "1"}, {"Контраст", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
vec3 g = vec3((luma(c0.rgb) - 0.5) * p2 + 0.5);
return outp(mix(c0.rgb, g, clamp(p1, 0.0, 1.0)), c0.a);
}
]===])
def("sepia", "Сепия",
{{"Сила", "1"}, {"Тон R", "1.07"}, {"Тон G", "0.74"}, {"Тон B", "0.43"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
float l = luma(c0.rgb);
vec3 s = vec3(l * p2, l * p3, l * p4);
return outp(mix(c0.rgb, s, clamp(p1, 0.0, 1.0)), c0.a);
}
]===])
def("invert", "Негатив", {{"Сила", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
return outp(mix(c0.rgb, 1.0 - c0.rgb, clamp(p1, 0.0, 1.0)), c0.a);
}
]===])
def("poster", "Постеризация", {{"Уровней", "4"}, {"Серый 0/1", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
float n = max(p1, 2.0);
vec3 col = floor(c0.rgb * n + 0.5) / n;
if (p2 > 0.5) { col = vec3(luma(col)); }
return outp(col, c0.a);
}
]===])
def("grade", "Цветокор",
{{"Яркость", "0"}, {"Контраст", "1"}, {"Насыщ.", "1"}, {"Температура", "0"},
{"Гамма", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
vec3 col = c0.rgb + p1;
col = (col - 0.5) * p2 + 0.5;
col = mix(vec3(luma(col)), col, p3);
col += vec3(0.08, 0.0, -0.08) * p4;
col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / max(p5, 0.05)));
return outp(col, c0.a);
}
]===])
def("grain", "Зерно",
{{"Сила", "0.15"}, {"Размер", "1"}, {"Цветное 0/1", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
vec2 gp = floor(uv * sres / max(p2, 1.0));
vec2 sd = vec2(fract(time) * 91.7, fract(time * 1.7) * 53.1);
float n = hash(gp + sd) - 0.5;
vec3 nn = vec3(n);
if (p3 > 0.5) { nn = vec3(n, hash(gp + sd + 17.0) - 0.5, hash(gp + sd + 43.0) - 0.5); }
return outp(c0.rgb + nn * p1, c0.a);
}
]===])
def("thermal", "Тепловизор", {{"Усиление", "1.2"}, {"Смещение", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
float l = clamp(luma(c0.rgb) * p1 + p2, 0.0, 1.0);
vec3 col = mix(vec3(0.0, 0.0, 0.25), vec3(0.6, 0.0, 0.6), sstep(0.0, 0.33, l));
col = mix(col, vec3(1.0, 0.2, 0.0), sstep(0.33, 0.66, l));
col = mix(col, vec3(1.0, 1.0, 0.3), sstep(0.66, 0.9, l));
col = mix(col, vec3(1.0), sstep(0.9, 1.0, l));
return outp(col, c0.a);
}
]===])
def("outline", "Контур",
{{"Толщина", "1"}, {"Сила", "4"}, {"Цвет R", "0"}, {"Цвет G", "0"},
{"Цвет B", "0"}, {"Только контур 0/1", "0"}}, [===[
float ev(Image tex, vec2 l) {
vec4 s = S(tex, l);
return luma(s.rgb) + s.a;
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 o = vec2(max(p1, 0.5)) / res;
vec4 c0 = S(tex, L);
float tl = ev(tex, L + vec2(-o.x, -o.y));
float t0 = ev(tex, L + vec2(0.0, -o.y));
float tr = ev(tex, L + vec2(o.x, -o.y));
float l0 = ev(tex, L + vec2(-o.x, 0.0));
float r0 = ev(tex, L + vec2(o.x, 0.0));
float bl = ev(tex, L + vec2(-o.x, o.y));
float b0 = ev(tex, L + vec2(0.0, o.y));
float br = ev(tex, L + vec2(o.x, o.y));
float gx = -tl - 2.0 * l0 - bl + tr + 2.0 * r0 + br;
float gy = -tl - 2.0 * t0 - tr + bl + 2.0 * b0 + br;
float e = clamp(len2(vec2(gx, gy)) * p2 * 0.25, 0.0, 1.0);
vec3 lc = vec3(p3, p4, p5);
if (p6 > 0.5) {
if (obj > 0.5) { return vec4(lc * e, e); }
return vec4(mix(vec3(1.0), lc, e), 1.0);
}
return vec4(c0.rgb * (1.0 - e) + lc * e, max(c0.a, e));
}
]===])
def("anaglyph", "3D-очки (анаглиф)", {{"Смещение", "3"}, {"Вертикально 0/1", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 o = vec2(p1 / res.x, 0.0);
if (p2 > 0.5) { o = vec2(0.0, p1 / res.y); }
vec4 sl = S(tex, L - o);
vec4 sr = S(tex, L + o);
return vec4(sl.r, sr.g, sr.b, max(sl.a, sr.a));
}
]===])
def("shake", "Тряска", {{"Сила", "0.01"}, {"Частота", "30"}, {"Поворот °", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
float tk = floor(time * max(p2, 1.0));
vec2 j = vec2(hash(vec2(tk, 1.0)), hash(vec2(tk, 2.0))) - 0.5;
float a = radians(p3) * (hash(vec2(tk, 5.0)) - 0.5) * 2.0;
vec2 d = L - 0.5;
d = vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
return S(tex, d + 0.5 + j * p1 * 2.0);
}
]===])
def("flicker", "Мерцание света",
{{"Сила", "0.6"}, {"Частота", "14"}, {"Провалы", "0.1"}, {"Плавно 0/1", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
float x = time * max(p2, 1.0);
float tk = floor(x);
float th = 1.0 - clamp(p3, 0.0, 1.0);
float f = 0.5 * hash(vec2(tk, 7.0)) + 0.5 * step(th, hash(vec2(tk, 3.0)));
if (p4 > 0.5) {
float u = fract(x);
u = u * u * (3.0 - 2.0 * u);
float f1 = 0.5 * hash(vec2(tk + 1.0, 7.0)) + 0.5 * step(th, hash(vec2(tk + 1.0, 3.0)));
f = mix(f, f1, u);
}
return outp(c0.rgb * (1.0 - clamp(p1, 0.0, 1.0) * f), c0.a);
}
]===])
def("static", "ТВ-помехи",
{{"Сила", "0.35"}, {"Яркая полоса", "1"}, {"Скорость полосы", "1"},
{"Цветной шум 0/1", "0"}, {"Размер зерна", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = TS(tex, L);
vec2 gp = floor(uv * sres / max(p5, 1.0));
vec2 sd = vec2(fract(time) * 50.0, fract(time * 1.3) * 77.0);
float n = hash(gp + sd);
vec3 nn = vec3(n);
if (p4 > 0.5) { nn = vec3(n, hash(gp + sd + 11.0), hash(gp + sd + 29.0)); }
float ph = fract(L.y * 1.5 - time * 0.4 * p3);
float band = sstep(0.45, 0.5, ph) * (1.0 - sstep(0.5, 0.56, ph));
vec3 col = mix(c0.rgb, nn, clamp(p1, 0.0, 1.0)) + band * 0.15 * p2;
return outp(col, c0.a);
}
]===])
def("double", "Двоение",
{{"Смещение", "0.01"}, {"Скорость", "1"}, {"Режим: 0 качается 1 по X", "0"},
{"Баланс копий", "0.5"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 o = vec2(sin(time * 1.5 * p2), cos(time * 1.1 * p2) * 0.5) * p1;
if (p3 > 0.5) { o = vec2(p1, 0.0); }
return mix(S(tex, L + o), S(tex, L - o), clamp(p4, 0.0, 1.0));
}
]===])
def("bloom", "Свечение",
{{"Радиус, % высоты", "6"}, {"Сила", "2.6"}, {"Порог яркости", "0.35"},
{"Цвет R", "1"}, {"Цвет G", "1"}, {"Цвет B", "1"}}, [===[
vec4 bp(Image tex, vec2 l) {
vec4 s = S(tex, l);
return s * sstep(p3, p3 + 0.35, luma(s.rgb));
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = S(tex, L);
vec2 o = vec2(max(p1, 0.2) * 0.01) * vec2(res.y / res.x, 1.0);
float a0 = hash(uv * sres) * 6.28318;
vec4 g = bp(tex, L) * 2.0;
float w = 2.0;
for (int i = 0; i < 8; i++) {
float a = a0 + float(i) * 0.785398;
vec2 d = vec2(cos(a), sin(a)) * o;
g += bp(tex, L + d * 0.45) * 1.2;
g += bp(tex, L + d * 0.9) * 0.5;
w += 1.7;
}
g /= w;
vec4 r = c0 + vec4(g.rgb * vec3(p4, p5, p6), g.a) * p2 * 2.5;
r.a = min(r.a, 1.0);
r.rgb = min(r.rgb, vec3(r.a));
return r;
}
]===])
def("zoomblur", "Радиальный блюр",
{{"Сила", "0.08"}, {"Центр X", "0.5"}, {"Центр Y", "0.5"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 d = (L - vec2(p2, p3)) * p1;
vec4 s = vec4(0.0);
for (int k = 0; k < 8; k++) {
s += S(tex, L - d * (float(k) / 8.0));
}
return s / 8.0;
}
]===])
def("damage", "Урон (красный)",
{{"Сила", "0.7"}, {"Пульс", "1.5"}, {"Цвет R", "0.9"}, {"Цвет G", "0"},
{"Цвет B", "0"}, {"По краям 0..1", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = TS(tex, L);
float pulse = 0.5 + 0.5 * sin(time * 6.28318 * max(p2, 0.1));
float v = sstep(0.2, 0.9, len2((L - 0.5) * vec2(res.x / res.y, 1.0)));
float vm = mix(1.0, v, clamp(p6, 0.0, 1.0));
vec3 col = c0.rgb * (1.0 - 0.3 * clamp(p1, 0.0, 1.0));
col += vec3(p3, p4, p5) * p1 * (0.15 + 0.85 * vm) * (0.6 + 0.4 * pulse);
return outp(col, c0.a);
}
]===])
def("gameboy", "GameBoy",
{{"Контраст", "1.1"}, {"Дизер", "0.12"}, {"Палитра 0..3", "0"},
{"Размер пикселя (0 = нет)", "0"}}, [===[
vec3 gbpal(float i, float k) {
vec3 c0 = vec3(0.059, 0.220, 0.059);
vec3 c1 = vec3(0.188, 0.384, 0.188);
vec3 c2 = vec3(0.545, 0.675, 0.059);
vec3 c3 = vec3(0.608, 0.737, 0.059);
if (k > 2.5) {
c0 = vec3(0.02, 0.05, 0.12); c1 = vec3(0.10, 0.25, 0.45);
c2 = vec3(0.45, 0.70, 0.90); c3 = vec3(0.90, 0.97, 1.0);
} else if (k > 1.5) {
c0 = vec3(0.07, 0.02, 0.0); c1 = vec3(0.35, 0.15, 0.0);
c2 = vec3(0.80, 0.45, 0.05); c3 = vec3(1.0, 0.80, 0.30);
} else if (k > 0.5) {
c0 = vec3(0.0); c1 = vec3(0.33); c2 = vec3(0.66); c3 = vec3(1.0);
}
vec3 col = c0;
col = mix(col, c1, step(1.0, i));
col = mix(col, c2, step(2.0, i));
col = mix(col, c3, step(3.0, i));
return col;
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
if (p4 > 1.0) {
vec2 cells = res / p4;
L = (floor(L * cells) + 0.5) / cells;
}
vec4 c0 = TS(tex, L);
float l = (luma(c0.rgb) - 0.5) * p1 + 0.5;
float d = mod(floor(uv.x * sres.x) + floor(uv.y * sres.y), 2.0) - 0.5;
l += d * p2;
float idx = clamp(floor(l * 4.0), 0.0, 3.0);
return outp(gbpal(idx, p3), c0.a);
}
]===])
def("hue", "Сдвиг цвета", {{"Угол °", "90"}, {"Вращение °/сек", "0"}, {"Насыщ.", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
float a = radians(p1 + p2 * time);
float cs = cos(a);
float sn = sin(a);
vec3 c = c0.rgb;
float y = dot(c, vec3(0.299, 0.587, 0.114));
float i1 = dot(c, vec3(0.596, -0.274, -0.322));
float q1 = dot(c, vec3(0.211, -0.523, 0.312));
float i2 = i1 * cs - q1 * sn;
float q2 = i1 * sn + q1 * cs;
vec3 col = vec3(y + 0.956 * i2 + 0.621 * q2, y - 0.272 * i2 - 0.647 * q2, y - 1.106 * i2 + 1.703 * q2);
col = mix(vec3(luma(col)), col, p3);
return outp(clamp(col, 0.0, 1.0), c0.a);
}
]===])
def("oldfilm", "Старая плёнка",
{{"Сила", "1"}, {"Царапины", "1"}, {"Пыль", "1"}, {"Зерно", "1"},
{"Мерцание", "1"}, {"Виньетка", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
vec2 L = toLoc(uv);
vec4 c0 = TS(tex, L);
float l = luma(c0.rgb);
vec3 col = mix(c0.rgb, vec3(l * 1.07, l * 0.74, l * 0.43), 0.85 * min(I, 1.0));
float tk = floor(time * 14.0);
col *= 1.0 + 0.10 * I * p5 * (hash(vec2(tk, 2.0)) - 0.5);
float sx = hash(vec2(tk, 9.0));
float show = step(0.65, hash(vec2(tk, 4.0)));
col += show * (1.0 - sstep(0.0, 0.004, abs(L.x - sx))) * 0.45 * I * p2;
float dust = step(0.995, hash(floor(L * res / 3.0) + vec2(tk, 1.0)));
col -= dust * 0.5 * I * p3;
col += (hash(uv * sres + vec2(fract(time) * 61.0, 3.0)) - 0.5) * 0.10 * I * p4;
vec2 vc = (L - 0.5) * vec2(res.x / res.y, 1.0);
col *= 1.0 - sstep(0.30, 0.95, len2(vc)) * 0.6 * min(I, 1.4) * p6;
return outp(col, c0.a);
}
]===])
def("emboss", "Рельеф",
{{"Смещение", "1"}, {"Сила", "2"}, {"Смесь с цветом", "0.85"}, {"Угол °", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 dir = vec2(cos(radians(p4)), sin(radians(p4)));
vec2 o = dir * max(p1, 0.5) / res;
vec4 c0 = TS(tex, L);
float e = luma(S(tex, L + o).rgb) - luma(S(tex, L - o).rgb);
vec3 col = mix(c0.rgb, vec3(clamp(0.5 + e * p2, 0.0, 1.0)), clamp(p3, 0.0, 1.0));
return outp(col, c0.a);
}
]===])
def("duotone", "Дуотон",
{{"Сила", "1"}, {"Свет R", "1"}, {"Свет G", "0.8"}, {"Свет B", "0.4"},
{"Тень (фиолет.)", "1"}, {"Контраст", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec4 c0 = TS(tex, toLoc(uv));
float l = clamp((luma(c0.rgb) - 0.5) * p6 + 0.5, 0.0, 1.0);
vec3 d = mix(vec3(0.15, 0.0, 0.35) * p5, vec3(p2, p3, p4), l);
return outp(mix(c0.rgb, d, clamp(p1, 0.0, 1.0)), c0.a);
}
]===])
def("halftone", "Полутон (точки)",
{{"Сила", "1"}, {"Размер точек", "8"}, {"Угол °", "45"}, {"Цветные 0/1", "0"},
{"Мягкость", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = TS(tex, L);
float a = radians(p3);
vec2 pp = L * res;
vec2 r = vec2(pp.x * cos(a) + pp.y * sin(a), -pp.x * sin(a) + pp.y * cos(a));
float d = len2(fract(r / max(p2, 2.0)) - 0.5);
float rad = sqrt(clamp(1.0 - luma(c0.rgb), 0.0, 1.0)) * 0.7;
float w = 0.01 + 0.04 * p5;
float m = 1.0 - sstep(rad - w, rad + w, d);
vec3 ink = (p4 > 0.5) ? c0.rgb : vec3(0.0);
vec3 col = mix(vec3(1.0), ink, m);
return outp(mix(c0.rgb, col, clamp(p1, 0.0, 1.0)), c0.a);
}
]===])
def("ripple", "Рябь (круги)",
{{"Амплитуда", "0.01"}, {"Частота", "30"}, {"Скорость", "1"},
{"Центр X", "0.5"}, {"Центр Y", "0.5"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 d = (L - vec2(p4, p5)) * vec2(res.x / res.y, 1.0);
float r = len2(d);
vec2 dir = d / max(r, 0.001);
float w = sin(r * p2 - time * 3.0 * p3) * p1;
return S(tex, L + vec2(dir.x * res.y / res.x, dir.y) * w);
}
]===])
def("letterbox", "Кино-полосы",
{{"Размер полосы (доля высоты)", "0.12"}, {"Цвет R", "0"}, {"Цвет G", "0"},
{"Цвет B", "0"}, {"Смягчение", "0"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = TS(tex, L);
if (p1 < 0.0005) { return outp(c0.rgb, c0.a); }
float e = min(L.y, 1.0 - L.y);
float m = sstep(p1, p1 + max(p5, 0.001), e);
return outp(mix(vec3(p2, p3, p4), c0.rgb, m), max(c0.a, 1.0 - m));
}
]===])
def("dither", "Дизеринг Байера",
{{"Сила", "1"}, {"Уровней на канал", "4"}, {"Размер пикселя", "2"}, {"Серый 0/1", "0"},
{"Яркость", "0"}, {"Контраст", "1"}}, [===[
float b2(vec2 a) {
a = floor(a);
return fract(mod(a.x, 2.0) * 0.5 + mod(a.y, 2.0) * 0.75);
}
float b4(vec2 a) { return b2(a * 0.5) * 0.25 + b2(a); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
float ps = max(p3, 1.0);
vec2 cell = floor(L * res / ps);
vec2 Lq = (cell + 0.5) * ps / res;
vec4 c0 = TS(tex, Lq);
vec3 col = (c0.rgb - 0.5) * p6 + 0.5 + p5;
if (p4 > 0.5) { col = vec3(luma(col)); }
float n = max(p2, 2.0) - 1.0;
col = min(floor(clamp(col, 0.0, 1.0) * n + b4(cell)) / n, vec3(1.0));
vec4 o = TS(tex, L);
return outp(mix(o.rgb, col, clamp(p1, 0.0, 1.0)), o.a);
}
]===])
def("tiltshift", "Тилт-шифт (миниатюра)",
{{"Размытие, px", "6"}, {"Центр Y", "0.5"}, {"Резкая зона", "0.12"}, {"Переход", "0.3"},
{"Насыщенность", "1.25"}, {"Контраст", "1.1"}}, [===[
vec4 kb(Image tex, vec2 L, vec2 o) {
vec4 s = S(tex, L) * 4.0;
s += (S(tex, L + vec2(o.x, 0.0)) + S(tex, L - vec2(o.x, 0.0))
+ S(tex, L + vec2(0.0, o.y)) + S(tex, L - vec2(0.0, o.y))) * 2.0;
s += S(tex, L + o) + S(tex, L - o) + S(tex, L + vec2(o.x, -o.y)) + S(tex, L + vec2(-o.x, o.y));
return s / 16.0;
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
float m = sstep(p3, p3 + max(p4, 0.01), abs(L.y - p2));
vec2 o = p1 * m / res;
vec4 c = UP((kb(tex, L, o) + kb(tex, L, o * 2.3)) * 0.5);
vec3 col = mix(vec3(luma(c.rgb)), c.rgb, p5);
col = (col - 0.5) * p6 + 0.5;
return outp(clamp(col, 0.0, 1.0), c.a);
}
]===])
def("streak", "Анаморфные блики",
{{"Сила", "1"}, {"Длина, % ширины", "25"}, {"Порог яркости", "0.6"},
{"Цвет R", "0.4"}, {"Цвет G", "0.7"}, {"Цвет B", "1"}}, [===[
vec4 bp(Image tex, vec2 l) {
vec4 s = S(tex, l);
return s * sstep(p3, p3 + 0.3, luma(s.rgb));
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 c0 = S(tex, L);
float ln = max(p2, 0.1) * 0.01;
float j = hash(uv * sres) * 0.5;
vec4 g = bp(tex, L);
for (int k = 1; k <= 8; k++) {
float f = (float(k) - j) / 8.0;
vec2 d = vec2(f * ln, 0.0);
g += (bp(tex, L + d) + bp(tex, L - d)) * (1.0 - f);
}
g /= 8.0;
vec4 r = c0 + vec4(g.rgb * vec3(p4, p5, p6), g.a) * p1 * 3.0;
r.a = min(r.a, 1.0);
r.rgb = min(r.rgb, vec3(r.a));
return r;
}
]===])
def("datamosh", "Датамош (блоки сжатия)",
{{"Сила", "1"}, {"Размер блока, px", "32"}, {"Частота", "1"}, {"Сдвиг блоков", "1"},
{"Квантование цвета", "1"}, {"Блочность", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
vec2 L = toLoc(uv);
float bs = max(p2, 4.0);
vec2 cell = floor(L * res / bs);
float tk = floor(time * 6.0 * max(p3, 0.05));
float act = step(0.85, hash(cell + vec2(tk * 0.37, tk * 0.71)));
vec2 dsp = (vec2(hash(cell + vec2(tk, 3.0)), hash(cell + vec2(7.0, tk))) - 0.5) * 0.16 * I * p4 * act;
vec4 c = UP(S(tex, L + dsp));
float qn = mix(64.0, 5.0, clamp(I * p5, 0.0, 1.0));
vec3 qc = floor(c.rgb * qn + 0.5) / qn;
vec3 col = mix(c.rgb, qc, act * clamp(I, 0.0, 1.0));
col += (hash(cell + 11.0) - 0.5) * 0.05 * I * p6;
return outp(col, c.a);
}
]===])
def("heat", "Марево (жар)",
{{"Амплитуда", "0.006"}, {"Масштаб", "6"}, {"Скорость", "1"},
{"Нарастание книзу 0..1", "1"}, {"Хроматика", "0.5"}}, [===[
float vn(vec2 p) {
vec2 i = floor(p);
vec2 f = fract(p);
f = f * f * (3.0 - 2.0 * f);
float a = hash(i);
float b = hash(i + vec2(1.0, 0.0));
float c = hash(i + vec2(0.0, 1.0));
float d = hash(i + vec2(1.0, 1.0));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
float t = time * p3;
vec2 p = L * vec2(res.x / res.y, 1.0) * p2;
p.y -= t * 1.5;
vec2 w = vec2(vn(p + vec2(0.0, t * 0.3)), vn(p + vec2(5.2, 1.3 - t * 0.2))) - 0.5;
float fall = mix(1.0, L.y, clamp(p4, 0.0, 1.0));
w *= p1 * 2.0 * fall;
vec4 sr = S(tex, L + w * (1.0 + p5));
vec4 sg = S(tex, L + w);
vec4 sb = S(tex, L + w * (1.0 - p5));
return vec4(sr.r, sg.g, sb.b, max(sg.a, max(sr.a, sb.a)));
}
]===])
def("rain", "Дождь на стекле",
{{"Сила", "1"}, {"Плотность (клеток по высоте)", "8"}, {"Скорость", "1"},
{"Запотевание, px", "2"}, {"Размер капель", "1"}, {"Блеск", "1"}}, [===[
vec4 kb(Image tex, vec2 L, vec2 o) {
vec4 s = S(tex, L) * 4.0;
s += (S(tex, L + vec2(o.x, 0.0)) + S(tex, L - vec2(o.x, 0.0))
+ S(tex, L + vec2(0.0, o.y)) + S(tex, L - vec2(0.0, o.y))) * 2.0;
s += S(tex, L + o) + S(tex, L - o) + S(tex, L + vec2(o.x, -o.y)) + S(tex, L + vec2(-o.x, o.y));
return s / 16.0;
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
vec2 L = toLoc(uv);
float cells = max(p2, 2.0);
vec2 g = vec2(L.x * res.x / res.y, L.y) * cells;
vec2 id = floor(g);
vec2 f = fract(g) - 0.5;
float on = step(0.4, hash(id + 3.0));
float cyc = fract(time * p3 * 0.25 + hash(id) * 10.0);
float grow = sstep(0.0, 0.1, cyc) * (1.0 - sstep(0.9, 1.0, cyc));
float py = mix(-0.2, 0.2, sstep(0.6, 1.0, cyc));
float px = (hash(id + 7.0) - 0.5) * 0.3;
float R = min((0.12 + 0.1 * hash(id + 5.0)) * max(p5, 0.1), 0.25);
vec2 dp = f - vec2(px, py);
float d = len2(dp);
float dm = (1.0 - sstep(R * 0.7, R, d)) * on * grow;
vec2 off = dp * dm * (1.6 / cells) * I;
vec2 o = p4 * I * (1.0 - dm) / res;
vec4 c = UP(kb(tex, L - off, o));
float edge = sstep(R * 0.55, R, d) * dm;
float hl = (1.0 - sstep(0.0, R * 0.35, len2(dp - vec2(-R * 0.35, -R * 0.35)))) * dm;
vec3 col = c.rgb * (1.0 - edge * 0.3 * I * min(p6, 1.0)) + vec3(hl * 0.6 * I * p6);
return outp(clamp(col, 0.0, 1.0), c.a);
}
]===])
def("kaleido", "Калейдоскоп",
{{"Сегментов", "6"}, {"Угол °", "0"}, {"Вращение °/сек", "10"}, {"Зум", "1"},
{"Центр X", "0.5"}, {"Центр Y", "0.5"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 c = vec2(p5, p6);
vec2 d = (L - c) * vec2(res.x / res.y, 1.0);
float r = len2(d);
float a = atan(d.y, d.x + 0.00001) + radians(p2 + p3 * time);
float seg = 6.2831853 / max(floor(p1), 1.0);
a = mod(a, seg);
a = abs(a - seg * 0.5);
vec2 q = vec2(cos(a), sin(a)) * r / max(p4, 0.1);
q.x *= res.y / res.x;
vec2 Ls = q + c;
Ls = 1.0 - abs(mod(Ls, 2.0) - 1.0);
return S(tex, Ls);
}
]===])
def("cel", "Мультяшный (cel-shading)",
{{"Уровней света", "4"}, {"Контур", "1"}, {"Толщина", "1"}, {"Насыщенность", "1.3"},
{"Порог контура", "0.2"}, {"Сила", "1"}}, [===[
float ev(Image tex, vec2 l) {
vec4 s = S(tex, l);
return luma(s.rgb) + s.a;
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec2 o = vec2(max(p3, 0.5)) / res;
vec4 c0 = TS(tex, L);
float tl = ev(tex, L + vec2(-o.x, -o.y));
float t0 = ev(tex, L + vec2(0.0, -o.y));
float tr = ev(tex, L + vec2(o.x, -o.y));
float l0 = ev(tex, L + vec2(-o.x, 0.0));
float r0 = ev(tex, L + vec2(o.x, 0.0));
float bl = ev(tex, L + vec2(-o.x, o.y));
float b0 = ev(tex, L + vec2(0.0, o.y));
float br = ev(tex, L + vec2(o.x, o.y));
float gx = -tl - 2.0 * l0 - bl + tr + 2.0 * r0 + br;
float gy = -tl - 2.0 * t0 - tr + bl + 2.0 * b0 + br;
float g = len2(vec2(gx, gy)) * 0.25;
float e = sstep(p5, p5 + 0.25, g) * clamp(p2, 0.0, 1.0);
float n = max(p1, 2.0);
float lum = luma(c0.rgb);
float ql = floor(lum * n + 0.5) / n;
vec3 col = c0.rgb * (ql / max(lum, 0.03));
col = mix(vec3(luma(col)), col, p4);
col = clamp(col, 0.0, 1.0) * (1.0 - e);
float k = clamp(p6, 0.0, 1.0);
return outp(mix(c0.rgb, col, k), max(c0.a, e * k));
}
]===])
def("waterref", "Отражение в воде",
{{"Линия воды Y", "0.6"}, {"Амплитуда волн", "0.01"}, {"Частота волн", "40"},
{"Скорость", "1"}, {"Отражение 0..1", "0.8"}, {"Затемнение воды", "0.25"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
vec2 L = toLoc(uv);
vec4 base = S(tex, L);
if (L.y <= p1) { return base; }
float dy = L.y - p1;
float w = sin(dy * p3 + time * p4 * 2.0) * p2 * (0.3 + dy * 3.0);
vec2 Lm = vec2(L.x + w, p1 - dy);
vec4 r = S(tex, Lm);
if (Lm.y < 0.0) { r = vec4(0.0); }
r.rgb *= (1.0 - p6) * vec3(0.85, 0.95, 1.05);
return mix(base, r, clamp(p5, 0.0, 1.0));
}
]===])
def("cctv", "CCTV: Камера наблюдения",
{{"Сила", "1"}, {"Пикселизация", "2"}, {"Зелёно-серый тон", "1"}, {"Шум", "1"},
{"Строки", "1"}, {"Виньетка", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
vec2 L = toLoc(uv);
float ps = 1.0 + (max(p2, 1.0) - 1.0) * I;
vec2 Lq = (floor(L * res / ps) + 0.5) * ps / res;
Lq = mix(L, Lq, clamp(ps - 1.0, 0.0, 1.0));
Lq.x += (hash(vec2(floor(L.y * res.y / 2.0), floor(time * 12.0))) - 0.5) * 0.0015 * I;
vec4 c = TS(tex, Lq);
float l = luma(c.rgb);
vec3 col = mix(c.rgb, vec3(l) * vec3(0.85, 1.0, 0.88), clamp(0.8 * I * p3, 0.0, 1.0));
col = (col - 0.5) * (1.0 + 0.15 * I) + 0.5;
col *= 1.0 - 0.12 * I * p5 * (0.5 + 0.5 * sin(L.y * res.y * 3.14159));
vec2 sd = vec2(fract(time) * 71.0, fract(time * 1.3) * 29.0);
col += (hash(uv * sres + sd) - 0.5) * 0.10 * I * p4;
col *= 1.0 + (hash(vec2(floor(time * 20.0), 1.0)) - 0.5) * 0.06 * I;
vec2 vc = (L - 0.5) * vec2(res.x / res.y, 1.0);
col *= 1.0 - sstep(0.4, 1.0, len2(vc)) * 0.5 * Ic * p6;
return outp(col, c.a);
}
]===])
def("cctv_ir", "CCTV: Ночная ИК-камера",
{{"Сила", "1"}, {"ИК-пятно в центре", "1"}, {"Зерно", "1"}, {"Свечение светлого", "1"},
{"Контраст", "1.2"}, {"Зелёный оттенок", "0.5"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float k = clamp(I, 0.0, 1.0);
vec2 L = toLoc(uv);
vec4 c = TS(tex, L);
float l = luma(c.rgb);
float d = len2((L - 0.5) * vec2(res.x / res.y, 1.0));
float spot = mix(1.0, 1.5 - 1.1 * d, clamp(p2 * I, 0.0, 1.0));
float g = (l * spot - 0.5) * (1.0 + (p5 - 1.0) * I) + 0.5;
g += sstep(0.7, 1.0, l) * 0.2 * p4 * I;
g += (hash(uv * sres + vec2(fract(time) * 63.0, fract(time * 1.7) * 31.0)) - 0.5) * 0.18 * I * p3;
g *= 1.0 + (hash(vec2(floor(time * 15.0), 4.0)) - 0.5) * 0.05 * I;
vec3 ir = mix(vec3(g), vec3(g) * vec3(0.85, 1.0, 0.9), clamp(p6, 0.0, 1.0));
return outp(mix(c.rgb, clamp(ir, 0.0, 1.0), k), c.a);
}
]===])
def("cctv_lost", "CCTV: Потеря сигнала",
{{"Сила", "1"}, {"Разрывы строк", "1"}, {"Вертикальный ролл", "1"}, {"Снег", "1"},
{"Полоса помех", "1"}, {"Скорость", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float t = time * max(p6, 0.05);
vec2 L = toLoc(uv);
vec2 q = L;
float bu = step(0.6, hash(vec2(floor(t * 3.0), 1.0)));
float rw = floor(L.y * res.y / 4.0);
float ft = floor(t * 20.0);
float tear = step(0.9, hash(vec2(rw, ft)));
q.x += tear * (hash(vec2(rw, ft + 5.0)) - 0.5) * 0.3 * I * p2 * (0.3 + bu);
float roll = bu * fract(t * 2.0) * 0.3 * I * p3;
if (roll > 0.0) { q.y = fract(q.y + roll); }
float ca = (0.004 + 0.01 * bu) * I;
vec4 sr = TS(tex, q + vec2(ca, 0.0));
vec4 sg = TS(tex, q);
vec4 sb = TS(tex, q - vec2(ca, 0.0));
vec3 col = vec3(sr.r, sg.g, sb.b);
float a = max(sg.a, max(sr.a, sb.a));
col = mix(col, vec3(luma(col)), 0.2 * min(Ic, 1.0));
float n = hash(floor(uv * sres / 2.0) + vec2(fract(t) * 91.0, fract(t * 1.7) * 57.0));
float sn = clamp((0.15 + 0.7 * bu) * I * p4, 0.0, 1.0);
col = mix(col, vec3(n), sn * 0.7);
float by = fract(t * 0.3);
float b = 1.0 - sstep(0.0, 0.08, abs(L.y - by));
col = mix(col, vec3(n), clamp(b * 0.6 * Ic * p5, 0.0, 1.0));
col += b * 0.1 * I * p5;
return outp(col, a);
}
]===])
def("cctv_quad", "CCTV: Мультиэкран 2x2",
{{"Сила", "1"}, {"Разделитель", "0.006"}, {"Строки", "1"}, {"Шум", "1"},
{"Оттенки камер", "1"}, {"Мерцание", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float k = clamp(p1, 0.0, 1.0);
vec2 L = toLoc(uv);
vec2 g = L * 2.0;
vec2 id = floor(g);
vec2 f = fract(g);
vec2 q = mix(L, f, k);
vec4 c = TS(tex, q);
vec3 tint = vec3(1.0);
tint = mix(tint, vec3(0.85, 1.0, 0.88), step(0.5, id.x) * (1.0 - id.y));
tint = mix(tint, vec3(0.85, 0.92, 1.05), (1.0 - id.x) * id.y);
tint = mix(tint, vec3(1.05, 0.95, 0.8), id.x * id.y);
tint = mix(vec3(1.0), tint, p5);
float fl = 1.0 + (hash(vec2(id.x + id.y * 2.0, floor(time * 10.0))) - 0.5) * 0.15 * p6;
vec3 col = mix(c.rgb, c.rgb * tint * fl, k);
col *= 1.0 - 0.15 * k * p3 * (0.5 + 0.5 * sin(f.y * res.y * 3.14159));
col += (hash(uv * sres + vec2(fract(time) * 77.0, fract(time * 1.3) * 19.0)) - 0.5) * 0.08 * k * p4;
float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
float border = (1.0 - sstep(p2, p2 + 0.003, e * 0.5)) * k;
col = mix(col, vec3(0.05), border);
return outp(col, max(c.a, border));
}
]===])
def("bodycam", "Боди-камера",
{{"Сила", "1"}, {"Широкий угол", "1"}, {"Красная точка REC", "1"}, {"Контраст", "1"},
{"Виньетка", "1"}, {"Тряска", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float k = clamp(I, 0.0, 1.0);
float asp = res.x / res.y;
vec2 L = toLoc(uv);
vec2 p = (L - 0.5) * 2.0;
float kk = 0.3 * p2 * I;
p *= (1.0 + kk * dot(p, p)) / (1.0 + kk * 0.6);
vec2 q = p * 0.5 + 0.5;
float tk = floor(time * 8.0);
q += (vec2(sin(time * 11.0), cos(time * 13.0)) * 0.0012
+ vec2(hash(vec2(tk, 1.0)) - 0.5, hash(vec2(tk, 2.0)) - 0.5) * 0.003) * I * p6;
vec4 c = TS(tex, q);
vec3 col = mix(vec3(luma(c.rgb)), c.rgb, 1.0 - 0.25 * min(Ic, 1.0));
col = (col - 0.5) * (1.0 + 0.3 * I * p4) + 0.5;
col *= mix(vec3(1.0), vec3(0.96, 1.0, 1.04), k);
col *= 1.0 - sstep(0.5, 1.2, len2((L - 0.5) * vec2(asp, 1.0))) * 0.5 * Ic * p5;
float dd = len2((L - vec2(0.07, 0.09)) * vec2(asp, 1.0));
float rd = (1.0 - sstep(0.018, 0.022, dd)) * step(0.5, fract(time * 0.8)) * k * clamp(p3, 0.0, 1.0);
col = mix(col, vec3(0.9, 0.05, 0.05), rd);
return outp(col, max(c.a, rd));
}
]===])
def("viewfinder", "Видоискатель REC",
{{"Сила", "1"}, {"Отступ рамки", "0.06"}, {"Толщина, px", "2"}, {"Точка REC", "1"},
{"Перекрестие", "1"}, {"Виньетка", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float k = clamp(I, 0.0, 1.0);
vec2 L = toLoc(uv);
vec2 pp = L * res;
vec4 c = TS(tex, L);
vec2 a = min(pp, res - pp);
float mg = p2 * res.y;
float th = max(p3, 1.0);
float cl = 0.06 * res.y;
float bx = step(abs(a.x - mg), th) * step(mg - th, a.y) * step(a.y, mg + cl);
float by = step(abs(a.y - mg), th) * step(mg - th, a.x) * step(a.x, mg + cl);
vec2 cc = abs(pp - res * 0.5);
float cr = max(step(cc.x, th * 0.5) * step(cc.y, cl * 0.5), step(cc.y, th * 0.5) * step(cc.x, cl * 0.5));
float ov = max(max(bx, by), cr * clamp(p5, 0.0, 1.0)) * k;
float rd = (1.0 - sstep(0.010 * res.y, 0.013 * res.y, len2(pp - vec2(mg + cl * 0.8)))) * step(0.5, fract(time * 0.7)) * k * clamp(p4, 0.0, 1.0);
vec3 col = mix(c.rgb, vec3(luma(c.rgb)), 0.15 * k);
col *= 1.0 - sstep(0.5, 1.2, len2((L - 0.5) * vec2(res.x / res.y, 1.0))) * 0.35 * Ic * p6;
col = mix(col, vec3(0.95), ov);
col = mix(col, vec3(0.9, 0.05, 0.05), rd);
return outp(col, max(c.a, max(ov, rd)));
}
]===])
def("dashcam", "Видеорегистратор",
{{"Сила", "1"}, {"Широкий угол", "0.8"}, {"Контраст", "1.2"}, {"Обесцвечивание", "0.3"},
{"Нижняя панель", "1"}, {"Виньетка", "1"}}, [===[
float txt(vec2 L, float bh) {
float yy = (L.y - (1.0 - bh)) / bh;
float cwx = 0.38 * bh * res.y / res.x;
float gx = floor(L.x / cwx);
float f = fract(L.x / cwx);
float row = floor((yy - 0.2) / 0.6 * 5.0);
float sd = step(22.0, gx) * floor(time);
float on = step(0.5, hash(vec2(gx * 7.0 + row, sd + 3.0)));
float sp = step(0.2, hash(vec2(gx, 99.0)));
return step(0.15, f) * step(f, 0.8) * step(0.2, yy) * step(yy, 0.8) * on * sp * step(1.0, gx) * step(gx, 36.0);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float k = clamp(I, 0.0, 1.0);
vec2 L = toLoc(uv);
vec2 p = (L - 0.5) * 2.0;
float kk = 0.3 * p2 * I;
p *= (1.0 + kk * dot(p, p)) / (1.0 + kk * 0.6);
vec4 c = TS(tex, p * 0.5 + 0.5);
vec3 col = mix(c.rgb, vec3(luma(c.rgb)), clamp(p4 * I, 0.0, 1.0));
col = (col - 0.5) * (1.0 + (p3 - 1.0) * I) + 0.5;
col *= 1.0 - sstep(0.5, 1.2, len2((L - 0.5) * vec2(res.x / res.y, 1.0))) * 0.4 * Ic * p6;
float bh = 0.07;
float bar = step(1.0 - bh, L.y) * k * clamp(p5, 0.0, 1.0);
col = mix(col, vec3(0.05), bar * 0.65);
col = mix(col, vec3(0.95), bar * txt(L, bh));
return outp(clamp(col, 0.0, 1.0), max(c.a, bar * 0.65));
}
]===])
def("webcam", "Вебкамера 2000-х",
{{"Сила", "1"}, {"Размер пикселя", "2.5"}, {"JPEG-блоки, px", "8"}, {"Постеризация", "1"},
{"Насыщенность", "1.4"}, {"Цветной шум", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
vec2 L = toLoc(uv);
float ps = 1.0 + (max(p2, 1.0) - 1.0) * I;
vec2 Lq = (floor(L * res / ps) + 0.5) * ps / res;
Lq = mix(L, Lq, clamp(ps - 1.0, 0.0, 1.0));
vec2 o = vec2(1.0 * I, 0.0) / res;
vec4 c = UP((S(tex, Lq) * 2.0 + S(tex, Lq + o) + S(tex, Lq - o)) / 4.0);
vec3 col = c.rgb;
vec2 cell = floor(L * res / max(p3, 2.0));
col += (hash(cell) - 0.5) * 0.05 * I;
float n = mix(256.0, 24.0, clamp(I * p4, 0.0, 1.0));
col = floor(col * n + 0.5) / n;
col = mix(vec3(luma(col)), col, 1.0 + (p5 - 1.0) * I);
vec2 cp = floor(uv * sres / 2.0) + vec2(fract(time) * 59.0, fract(time * 1.9) * 23.0);
col += (vec3(hash(cp), hash(cp + 1.0), hash(cp + 2.0)) - 0.5) * 0.10 * I * p6;
return outp(clamp(col, 0.0, 1.0), c.a);
}
]===])
def("fpv", "Аналоговый FPV-дрон",
{{"Сила", "1"}, {"Снег", "1"}, {"Разрывы синхр.", "1"}, {"Сдвиг цвета", "1"},
{"Широкий угол", "1"}, {"Скачки яркости", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
vec2 L = toLoc(uv);
float sig = 0.3 + 0.7 * hash(vec2(floor(time * 1.5), 3.0));
vec2 p = (L - 0.5) * 2.0;
float kk = 0.25 * p5 * I;
p *= (1.0 + kk * dot(p, p)) / (1.0 + kk * 0.6);
vec2 q = p * 0.5 + 0.5;
float rw = floor(L.y * res.y / 3.0);
float ft = floor(time * 30.0);
float tr = step(0.985 - 0.03 * sig, hash(vec2(rw, ft)));
q.x += tr * (hash(vec2(rw, ft + 5.0)) - 0.5) * 0.1 * I * p3;
float ca = (0.002 + 0.006 * sig) * I * p4;
vec4 sr = TS(tex, q + vec2(ca, 0.0));
vec4 sg = TS(tex, q);
vec4 sb = TS(tex, q - vec2(ca, 0.0));
vec3 col = vec3(sr.r, sg.g, sb.b);
float a = max(sg.a, max(sr.a, sb.a));
vec2 cp = floor(uv * sres / 2.0) + vec2(fract(time) * 93.0, fract(time * 1.7) * 47.0);
col += (vec3(hash(cp), hash(cp + 1.0), hash(cp + 2.0)) - 0.5) * 0.25 * sig * I * p2;
col += step(0.996 - 0.01 * sig, hash(cp + 7.0)) * 0.6 * I * p2;
col *= 1.0 + (hash(vec2(floor(time * 14.0), 7.0)) - 0.5) * 0.2 * I * p6;
col *= 1.0 - sstep(0.5, 1.2, len2((L - 0.5) * vec2(res.x / res.y, 1.0))) * 0.35 * Ic;
return outp(col, a);
}
]===])
def("tvghost", "ТВ: призраки антенны",
{{"Сила", "1"}, {"Смещение призрака", "0.02"}, {"Яркость призрака", "0.5"}, {"Снег", "0.5"},
{"Рябь", "1"}, {"Мерцание", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
vec2 L = toLoc(uv);
vec2 q = L;
q.x += sin(L.y * 30.0 + time * 2.0) * 0.0015 * I * p5;
vec2 o = vec2(p2 * I, 0.0);
vec4 a = TS(tex, q);
vec4 g1 = TS(tex, q - o);
vec4 g2 = TS(tex, q - o * 2.1);
vec3 col = a.rgb + (g1.rgb * vec3(0.9, 0.95, 1.1) + g2.rgb * 0.5) * 0.6 * p3 * I;
col /= 1.0 + 0.6 * 1.5 * p3 * I * 0.5;
float n = hash(floor(uv * sres / 2.0) + vec2(fract(time) * 81.0, fract(time * 1.3) * 43.0));
col += (n - 0.5) * 0.15 * p4 * I;
col *= 1.0 + (hash(vec2(floor(time * 30.0), 2.0)) - 0.5) * 0.08 * I * p6;
float bb = exp(-pow((L.y - fract(time * 0.1)) * 12.0, 2.0)) * 0.08;
col += bb * I * p6;
return outp(clamp(col, 0.0, 1.0), max(a.a, g1.a * 0.5));
}
]===])
def("trailcam", "Фотоловушка",
{{"Сила", "1"}, {"День/ночь 0..1", "1"}, {"Цвет дня", "1"}, {"Зерно", "1"},
{"Вспышка в центре", "1"}, {"Нижняя панель", "1"}}, [===[
float txt(vec2 L, float bh) {
float yy = (L.y - (1.0 - bh)) / bh;
float cwx = 0.38 * bh * res.y / res.x;
float gx = floor(L.x / cwx);
float f = fract(L.x / cwx);
float row = floor((yy - 0.2) / 0.6 * 5.0);
float on = step(0.5, hash(vec2(gx * 7.0 + row, 3.0)));
float sp = step(0.2, hash(vec2(gx, 99.0)));
return step(0.15, f) * step(f, 0.8) * step(0.2, yy) * step(yy, 0.8) * on * sp * step(1.0, gx) * step(gx, 40.0);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
float k = clamp(I, 0.0, 1.0);
vec2 L = toLoc(uv);
vec4 c = TS(tex, L);
float l = luma(c.rgb);
vec3 day = mix(vec3(l), c.rgb, 1.3) * mix(vec3(1.0), vec3(1.05, 1.0, 0.8), clamp(p3, 0.0, 1.0));
day = (day - 0.5) * 1.15 + 0.5;
float d = len2((L - 0.5) * vec2(res.x / res.y, 1.0));
float g = l * mix(1.0, 1.5 - 1.1 * d, clamp(p5, 0.0, 1.0));
g = (g - 0.5) * 1.2 + 0.5;
vec3 night = vec3(g) * vec3(0.92, 1.0, 0.92);
vec3 col = mix(day, night, clamp(p2, 0.0, 1.0));
col += (hash(uv * sres + vec2(fract(time) * 67.0, fract(time * 1.5) * 29.0)) - 0.5) * 0.16 * I * p4;
col *= 1.0 - sstep(0.45, 1.1, d) * 0.45 * Ic;
col = mix(c.rgb, clamp(col, 0.0, 1.0), k);
float bh = 0.07;
float bar = step(1.0 - bh, L.y) * k * clamp(p6, 0.0, 1.0);
col = mix(col, vec3(0.04), bar * 0.75);
col = mix(col, vec3(0.9), bar * txt(L, bh));
return outp(col, max(c.a, bar * 0.75));
}
]===])
def("peephole", "Дверной глазок",
{{"Сила", "1"}, {"Радиус круга", "0.45"}, {"Искажение", "1.2"}, {"Затемнение края", "1"},
{"Хроматика", "1"}, {"Холодный оттенок", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float k = clamp(I, 0.0, 1.0);
float asp = res.x / res.y;
vec2 L = toLoc(uv);
vec2 d = (L - 0.5) * vec2(asp, 1.0);
float Rr = mix(1.5, max(p2, 0.05), k);
float r = len2(d) / Rr;
float kd = I * p3;
vec2 sd = d * (1.0 + kd * 1.2 * r * r) / (1.0 + kd * 0.5);
float ca = 0.012 * I * p5;
vec4 sr = S(tex, vec2(sd.x / asp, sd.y) * (1.0 + ca) + 0.5);
vec4 sg = S(tex, vec2(sd.x / asp, sd.y) + 0.5);
vec4 sb = S(tex, vec2(sd.x / asp, sd.y) * (1.0 - ca) + 0.5);
vec4 cc = vec4(sr.r, sg.g, sb.b, max(sg.a, max(sr.a, sb.a)));
vec4 c = UP(cc);
vec3 col = c.rgb * (1.0 - sstep(0.5, 1.0, r) * 0.5 * I * p4);
col *= mix(vec3(1.0), vec3(0.9, 0.97, 1.08), clamp(I * p6, 0.0, 1.0));
float m = 1.0 - sstep(Rr * 0.97, Rr, len2(d));
float outA = (1.0 - m) * k;
return outp(col * m, max(c.a, outA));
}
]===])
def("horror_light", "Хоррор: Фонарик 3D (нормали + тени)",
{{"Сила", "1"}, {"Свет X (0..1)", "0.5"}, {"Свет Y (0..1)", "0.5"}, {"Радиус света", "0.5"},
{"Темнота вокруг", "0.06"}, {"Рельеф и тени", "1"}}, [===[
float hh(Image tex, vec2 l) { return luma(S(tex, l).rgb); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float k = clamp(I, 0.0, 1.0);
float asp = res.x / res.y;
vec2 L = toLoc(uv);
vec4 c = TS(tex, L);
vec2 o = vec2(1.5) / res;
float gx = hh(tex, L + vec2(o.x, 0.0)) - hh(tex, L - vec2(o.x, 0.0));
float gy = hh(tex, L + vec2(0.0, o.y)) - hh(tex, L - vec2(0.0, o.y));
vec3 n = normalize(vec3(-gx * p6 * 3.0, -gy * p6 * 3.0, 1.0));
vec2 lp = vec2(p2, p3);
vec2 dv = (lp - L) * vec2(asp, 1.0);
float d = len2(dv);
float R = max(p4, 0.02);
float att = 1.0 - sstep(0.0, R, d);
att *= att;
float sh = 1.0;
if (att > 0.01) {
float h0 = hh(tex, L) * 0.15;
for (int i = 1; i <= 8; i++) {
float t = float(i) / 9.0;
float hs = hh(tex, mix(L, lp, t)) * 0.15;
float rz = mix(h0, 0.25, t) + 0.006;
sh -= step(rz, hs) * 0.12;
}
sh = mix(1.0, clamp(sh, 0.0, 1.0), clamp(p6, 0.0, 1.0));
}
vec3 ld = normalize(vec3(dv, 0.25));
float fl = 1.0 + 0.06 * sin(time * 31.0) + (hash(vec2(floor(time * 18.0), 5.0)) - 0.5) * 0.1;
float diff = max(dot(n, ld), 0.0);
float spec = pow(max(dot(n, normalize(ld + vec3(0.0, 0.0, 1.0))), 0.0), 24.0);
vec3 lc = vec3(1.0, 0.85, 0.6);
vec3 lit = c.rgb * (vec3(p5) + lc * diff * 1.4 * att * sh * fl) + lc * spec * 0.5 * att * sh * fl;
return outp(clamp(mix(c.rgb, lit, k), 0.0, 1.0), c.a);
}
]===])
def("horror_heart", "Хоррор: Сердцебиение и паника",
{{"Сила", "1"}, {"Пульс (уд/сек)", "1.2"}, {"Сужение зрения", "1"}, {"Красные края", "0.5"},
{"Обесцвечивание", "0.6"}, {"Дрожь", "0.5"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float Ic = clamp(I, 0.0, 1.5);
vec2 L = toLoc(uv);
float ph = fract(time * p2);
float b = exp(-ph * 9.0) + 0.7 * step(0.22, ph) * exp(-max(ph - 0.22, 0.0) * 9.0);
vec2 q = L + (L - 0.5) * b * 0.02 * I;
float tk = floor(time * 20.0);
q += (vec2(hash(vec2(tk, 1.0)), hash(vec2(tk, 2.0))) - 0.5) * 0.004 * I * p6 * (0.3 + b);
float ca = (0.002 + 0.006 * b) * I;
vec4 sr = TS(tex, q + vec2(ca, 0.0));
vec4 sg = TS(tex, q);
vec4 sb = TS(tex, q - vec2(ca, 0.0));
vec3 col = vec3(sr.r, sg.g, sb.b);
float a = max(sg.a, max(sr.a, sb.a));
col = mix(col, vec3(luma(col)), 0.6 * clamp(I * p5, 0.0, 1.0));
float d = len2((L - 0.5) * vec2(res.x / res.y, 1.0));
float edge = sstep(0.62 - 0.25 * clamp(I * p3, 0.0, 1.2) - 0.08 * b * I, 1.05, d);
col *= 1.0 - edge * 0.9 * min(Ic, 1.0);
col += vec3(0.5, 0.0, 0.0) * edge * p4 * I * (0.5 + b);
return outp(col, a);
}
]===])
def("horror_ghost", "Хоррор: Полтергейст",
{{"Сила", "1"}, {"Частота вспышек", "1"}, {"Призрак-двойник", "1"}, {"Инверсия кадров", "1"},
{"Холодный оттенок", "1"}, {"Зерно", "1"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
vec2 L = toLoc(uv);
float fs = floor(time * 10.0);
float flash = step(1.0 - 0.08 * p2, hash(vec2(fs, 1.0)));
float inv = step(1.0 - 0.04 * p2, hash(vec2(fs, 9.0))) * clamp(p4, 0.0, 1.0);
vec2 o = vec2(sin(time * 0.7) * 0.02, cos(time * 0.5) * 0.012) * p3 * I * (1.0 + flash * 2.0);
vec4 c = TS(tex, L);
vec4 g = TS(tex, L - o);
float gw = 0.35 * p3 * I;
vec3 col = (c.rgb + g.rgb * vec3(0.7, 0.9, 1.0) * gw) / (1.0 + gw);
col = mix(col, 1.0 - col, inv * clamp(I, 0.0, 1.0));
col *= mix(vec3(1.0), vec3(0.85, 0.95, 1.1), clamp(I * p5, 0.0, 1.0));
col *= 1.0 - flash * 0.5 * I;
col += flash * vec3(0.15, 0.2, 0.3) * I;
col += (hash(uv * sres + vec2(fract(time) * 57.0, fract(time * 1.4) * 31.0)) - 0.5) * 0.12 * I * p6;
return outp(clamp(col, 0.0, 1.0), max(c.a, g.a * gw));
}
]===])
def("horror_blood", "Хоррор: Кровь на экране",
{{"Сила", "1"}, {"Заливка по краям", "0.7"}, {"Потёки сверху", "1"}, {"Скорость", "1"},
{"Пульсация", "0.5"}, {"Затемнение", "0.4"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float k = clamp(I, 0.0, 1.0);
float asp = res.x / res.y;
vec2 L = toLoc(uv);
vec4 c = TS(tex, L);
float d = len2((L - 0.5) * vec2(asp, 1.0));
float e = sstep(0.45, 1.0, d) * clamp(p2, 0.0, 1.5) * (1.0 + 0.3 * p5 * sin(time * 6.0));
float cols = 18.0;
float gx = L.x * cols;
float id = floor(gx);
float fx = fract(gx) - 0.5;
float h1 = hash(vec2(id, 1.0));
float h2 = hash(vec2(id, 2.0));
float h3 = hash(vec2(id, 3.0));
float pres = step(0.3, hash(vec2(id, 4.0)));
float ph = fract(time * p4 * 0.05 + h1);
float ln = ph * (0.25 + 0.6 * h2);
float w = 0.07 + 0.07 * h3;
float off = (h3 - 0.5) * 0.3;
float body = (1.0 - sstep(w * 0.7, w, abs(fx - off))) * step(L.y, ln);
float cap = 1.0 - sstep(w * 0.7, w, len2(vec2(fx - off, (L.y - ln) * cols / asp)));
float drip = max(body, cap) * pres * clamp(p3, 0.0, 1.0) * (1.0 - sstep(0.85, 1.0, ph));
float m = clamp(max(e, drip), 0.0, 1.0) * k;
vec3 blood = vec3(0.45, 0.0, 0.02) * (0.55 + 0.45 * luma(c.rgb)) * (1.0 - 0.4 * d);
vec3 col = mix(c.rgb, blood, m * 0.9);
col *= 1.0 - sstep(0.3, 1.0, d) * p6 * 0.6 * I;
return outp(col, max(c.a, m * 0.9));
}
]===])
def("horror_fog", "Хоррор: Туман и пепел",
{{"Сила", "1"}, {"Густота", "0.6"}, {"Масштаб клочьев", "3"}, {"Скорость", "0.3"},
{"Серость", "0.8"}, {"Пепел", "0.5"}}, [===[
float vn(vec2 p) {
vec2 i = floor(p);
vec2 f = fract(p);
f = f * f * (3.0 - 2.0 * f);
float a = hash(i);
float b = hash(i + vec2(1.0, 0.0));
float c = hash(i + vec2(0.0, 1.0));
float d = hash(i + vec2(1.0, 1.0));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float k = clamp(I, 0.0, 1.0);
float asp = res.x / res.y;
vec2 L = toLoc(uv);
vec4 c = TS(tex, L);
vec2 p = L * vec2(asp, 1.0) * p3;
float t = time * p4;
float f = vn(p + vec2(t, t * 0.3)) * 0.6 + vn(p * 2.1 + vec2(3.7 - t, 1.9)) * 0.4;
float dens = p2 * (0.45 + 0.55 * (1.0 - L.y)) * (0.5 + f);
float fg = clamp(dens * I, 0.0, 0.95);
vec3 fogc = vec3(0.6, 0.62, 0.64) * (0.8 + 0.2 * f);
vec3 col = mix(c.rgb, vec3(luma(c.rgb)), p5 * k * 0.7);
col = mix(col, fogc, fg);
vec2 ag = vec2(L.x * asp * 70.0 + sin(time * 0.7 + L.y * 5.0) * 2.0, (L.y - time * 0.12) * 70.0);
vec2 af = fract(ag) - 0.5;
float ash = step(0.985, hash(floor(ag))) * (1.0 - sstep(0.12, 0.25, len2(af)));
col += ash * 0.5 * p6 * I;
return outp(col, max(c.a, fg * 0.9));
}
]===])
def("horror_blackout", "Хоррор: Моргающий свет",
{{"Сила", "1"}, {"Частота отключений", "1"}, {"Глубина темноты", "0.9"}, {"Аварийный красный", "0.5"},
{"Вспышки", "1"}, {"Шум", "0.5"}}, [===[
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
float I = p1;
float k = clamp(I, 0.0, 1.0);
vec2 L = toLoc(uv);
vec4 c = TS(tex, L);
float zone = step(1.0 - 0.35 * p2, hash(vec2(floor(time * 1.5), 3.0)));
float tk = floor(time * 22.0);
float fl = step(0.45, hash(vec2(tk, 7.0)));
float dark = zone * (1.0 - fl) * clamp(p3, 0.0, 1.0) * k;
vec3 col = c.rgb * (1.0 - dark);
float al = (0.5 + 0.5 * sin(time * 4.0)) * zone * clamp(p4, 0.0, 1.0) * k;
col = mix(col, col * vec3(1.5, 0.3, 0.25) + vec3(0.04, 0.0, 0.0), al);
float st = zone * fl * step(0.9, hash(vec2(tk, 13.0))) * p5 * k;
col += st * 0.25;
col += (hash(uv * sres + vec2(fract(time) * 61.0, fract(time * 1.6) * 27.0)) - 0.5) * 0.1 * p6 * k * (0.3 + dark);
return outp(clamp(col, 0.0, 1.0), c.a);
}
]===])
local NT = {
fisheye = {[1] = 0, [2] = 1, [5] = 0},
footage = {[1] = 0},
crt = {[1] = 0, [2] = 0, [3] = 0, [4] = 1, [5] = 0},
vhs = {[1] = 0},
vhs_track = {[1] = 0},
vhs_home = {[1] = 0},
vhs_rewind = {[1] = 0},
vhs_worn = {[1] = 0},
glitch = {[1] = 0},
vignette = {[1] = 0},
chroma = {[1] = 0},
wave = {[1] = 0},
gray = {[1] = 0, [2] = 1},
sepia = {[1] = 0},
invert = {[1] = 0},
grade = {[1] = 0, [2] = 1, [3] = 1, [4] = 0, [5] = 1},
grain = {[1] = 0},
anaglyph = {[1] = 0},
shake = {[1] = 0, [3] = 0},
flicker = {[1] = 0},
static = {[1] = 0, [2] = 0},
double = {[1] = 0},
bloom = {[2] = 0},
zoomblur = {[1] = 0},
damage = {[1] = 0},
oldfilm = {[1] = 0},
emboss = {[3] = 0},
duotone = {[1] = 0},
halftone = {[1] = 0},
ripple = {[1] = 0},
letterbox = {[1] = 0},
dither = {[1] = 0},
tiltshift = {[1] = 0, [5] = 1, [6] = 1},
streak = {[1] = 0},
datamosh = {[1] = 0},
heat = {[1] = 0},
rain = {[1] = 0},
cel = {[6] = 0},
waterref = {[5] = 0, [6] = 0},
cctv = {[1] = 0},
cctv_ir = {[1] = 0},
cctv_lost = {[1] = 0},
cctv_quad = {[1] = 0},
bodycam = {[1] = 0},
viewfinder = {[1] = 0},
dashcam = {[1] = 0},
webcam = {[1] = 0},
fpv = {[1] = 0},
tvghost = {[1] = 0},
trailcam = {[1] = 0},
peephole = {[1] = 0},
horror_light = {[1] = 0},
horror_heart = {[1] = 0},
horror_ghost = {[1] = 0},
horror_blood = {[1] = 0},
horror_fog = {[1] = 0},
horror_blackout = {[1] = 0},
}
for id, nt in pairs(NT) do DEF[id].nt = nt end
local function copyVals(v)
local o = {}
for i = 1, NP do o[i] = v[i] end
return o
end
DEF.pixel.fade = function(v, k)
local o = copyVals(v)
local sx = math.max(v[1], 1)
local sy = (v[2] > 0.5) and math.max(v[2], 1) or sx
o[1] = 1 + (sx - 1) * k
o[2] = 1 + (sy - 1) * k
if v[3] > 1.5 then o[3] = (64 ^ (1 - k)) * (v[3] ^ k) end
return o
end
DEF.blur.fade = function(v, k)
local o = copyVals(v)
local rx = math.max(v[1], 0)
local ry = (v[2] > 0.05) and v[2] or rx
o[1] = rx * k
o[2] = math.max(ry * k, 0.06)
o[3] = 1 + (v[3] - 1) * k
return o
end
DEF.poster.fade = function(v, k)
local o = copyVals(v)
o[1] = (64 ^ (1 - k)) * (math.max(v[1], 2) ^ k)
return o
end
DEF.outline.fade = function(v, k)
if v[6] > 0.5 then return nil end
local o = copyVals(v)
o[2] = v[2] * k
return o
end
local function effVals(d, v, k)
if d.fade then return d.fade(v, k) end
local nt = d.nt
if not nt then return nil end
local o = {}
for i = 1, NP do
local n = nt[i]
if n then o[i] = n + (v[i] - n) * k else o[i] = v[i] end
end
return o
end
local function put(sh, name, v)
pcall(function()
if sh:hasUniform(name) then sh:send(name, v) end
end)
end
local MIX_CODE = [===[
extern Image base;
extern float k;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
return mix(Texel(base, uv), Texel(tex, uv), k);
}
]===]
local function drawCam(g, w, h, cam)
local font = g.getFont()
local s = math.max(1, h / 360)
local m = h * 0.045
local L = h * 0.05
local x0, y0, x1, y1 = m, m, w - m, h - m
local now = love.timer.getTime()
g.setBlendMode("alpha")
g.setShader()
g.setColor(1, 1, 1, 0.9)
g.setLineWidth(math.max(2, h / 270))
g.line(x0, y0 + L, x0, y0, x0 + L, y0)
g.line(x1 - L, y0, x1, y0, x1, y0 + L)
g.line(x0, y1 - L, x0, y1, x0 + L, y1)
g.line(x1 - L, y1, x1, y1, x1, y1 - L)
local function text(str, x, y)
g.setColor(0, 0, 0, 0.7)
g.print(str, x + s, y + s, 0, s, s)
g.setColor(1, 1, 1, 0.95)
g.print(str, x, y, 0, s, s)
end
local fh = font and (font:getHeight() * s) or (12 * s)
if cam.label ~= "" then
local cx, cy = x0 + 16 * s, y0 + 14 * s + fh / 2
if math.floor((now - cam.t0) * 1.0) % 2 == 0 then
g.setColor(1, 0.1, 0.1, 1)
g.circle("fill", cx, cy, 5 * s)
end
text(cam.label, cx + 11 * s, cy - fh / 2)
end
local e = cam.start + (now - cam.t0)
local tc = string.format("%02d:%02d:%02d",
math.floor(e / 3600) % 100, math.floor(e / 60) % 60, math.floor(e) % 60)
local tw = font and (font:getWidth(tc) * s) or (60 * s)
text(tc, x1 - 12 * s - tw, y0 + 14 * s)
local bw, bh = 26 * s, 12 * s
local bx, by = x1 - 12 * s - bw, y1 - 12 * s - bh
g.setColor(1, 1, 1, 0.9)
g.setLineWidth(math.max(1, s))
g.rectangle("line", bx, by, bw, bh)
g.rectangle("fill", bx + bw, by + bh * 0.3, 3 * s, bh * 0.4)
for i = 0, 1 do
g.rectangle("fill", bx + 2 * s + i * 8 * s, by + 2 * s, 6 * s, bh - 4 * s)
end
g.setColor(1, 1, 1, 1)
end
local function canvasInfo(cv, w, h)
local dpi = 1
pcall(function() dpi = cv:getDPIScale() end)
local pw, ph = w * dpi, h * dpi
pcall(function() pw, ph = cv:getPixelDimensions() end)
return dpi, pw, ph
end
local function ensureBuffers(g, w, h, dpi)
if not FX.bufA or FX.bw ~= w or FX.bh ~= h or FX.bdpi ~= dpi then
FX.bufA = g.newCanvas(w, h, {dpiscale = dpi})
FX.bufB = g.newCanvas(w, h, {dpiscale = dpi})
FX.bufC = nil
FX.bw, FX.bh, FX.bdpi = w, h, dpi
end
end
local function pick(g, a, b)
if not FX.bufC then
FX.bufC = g.newCanvas(FX.bw, FX.bh, {dpiscale = FX.bdpi})
end
local pool = {FX.bufA, FX.bufB, FX.bufC}
for i = 1, 3 do
local c = pool[i]
if c ~= a and c ~= b then return c end
end
end
function FX.fail(msg)
msg = tostring(msg):gsub("[^\32-\126\n]", "?")
local lines = {}
for ln in msg:gmatch("[^\n]+") do
if #lines < 3 then lines[#lines + 1] = ln:sub(1, 110) end
end
FX.banner = {lines = lines, t0 = love.timer.getTime()}
print("[FX] " .. msg)
end
local function drawBanner(g, w, h)
local b = FX.banner
if not b then return end
if love.timer.getTime() - b.t0 > 15 then FX.banner = nil return end
local s = math.max(1, h / 480)
local lh = 13 * s
local bh = lh * #b.lines + 8 * s
g.setBlendMode("alpha")
g.setShader()
g.setColor(0.6, 0, 0, 0.85)
g.rectangle("fill", 0, h - bh, w, bh)
g.setColor(1, 1, 1, 1)
for i, ln in ipairs(b.lines) do
g.print(ln, 6 * s, h - bh + 4 * s + (i - 1) * lh, 0, s, s)
end
end
local function warnNoCanvas()
if not FX.warnedNoCanvas then
FX.warnedNoCanvas = true
print("[FX] нет активного canvas: шейдеры не применены")
end
end
local function noteError(err)
FX.errCount = FX.errCount + 1
FX.ok = false
if FX.errCount == 1 then FX.fail("runtime error: " .. tostring(err)) end
if FX.errCount >= 5 then
FX.active = {}
FX.cam = nil
FX.disabledAll = true
print("[FX] эффекты отключены после повторных ошибок")
end
end
local function strength(e, now)
local k = clamp(e.mix or 1, 0, 1)
if e.fadeIn and e.fadeIn > 0 then
k = k * clamp((now - e.t0) / e.fadeIn, 0, 1)
end
if e.once then
local u = now - e.t0
if u >= e.dur then return nil end
if e.fin and e.fin > 0 then
k = k * clamp(u / e.fin, 0, 1)
end
if e.fout and e.fout > 0 then
k = k * clamp((e.dur - u) / e.fout, 0, 1)
end
end
if e.fade then
local f = 1 - clamp((now - e.fade.t0) / math.max(e.fade.dur, 0.01), 0, 1)
if f <= 0 then return nil end
k = k * f
end
return k
end
function FX.eval(list)
local now = love.timer.getTime()
local alive, ks, any = {}, {}, false
for i = 1, #list do
local e = list[i]
local k = strength(e, now)
if k then
alive[#alive + 1] = e
ks[#alive] = k
if k > 0.002 then any = true end
end
end
for i = #list, 1, -1 do list[i] = nil end
for i = 1, #alive do list[i] = alive[i] end
return ks, any
end
local function chain(g, list, ks, src, rc, rpx, rpy, spx, spy, objFlag)
local t = love.timer.getTime() % 60
local applied = false
for i, fx in ipairs(list) do
local k = ks[i]
local sh = FX.shaders[fx.id]
if sh and k and k > 0.002 then
local dst = pick(g, src)
g.setCanvas(dst)
g.clear(0, 0, 0, 0)
g.setShader(sh)
put(sh, "time", t)
put(sh, "res", {rpx, rpy})
put(sh, "sres", {spx, spy})
put(sh, "rc", rc)
put(sh, "obj", objFlag)
local vals = fx.v
local useMix = k < 0.998
if useMix and FX.fadeMode ~= 0 then
local ev = effVals(DEF[fx.id], fx.v, k)
if ev then vals = ev; useMix = false end
end
for j = 1, NP do put(sh, "p" .. j, vals[j]) end
g.draw(src)
g.setShader()
if useMix and FX.mixSh then
local out = pick(g, src, dst)
g.setCanvas(out)
g.clear(0, 0, 0, 0)
g.setShader(FX.mixSh)
put(FX.mixSh, "base", src)
put(FX.mixSh, "k", k)
g.draw(dst)
g.setShader()
src = out
else
src = dst
end
applied = true
end
end
return src, applied
end
local function ensureMix()
if FX.mixSh or FX.mixFailed then return end
local ok, sh = pcall(love.graphics.newShader, MIX_CODE)
if ok then FX.mixSh = sh
else
FX.mixFailed = true
FX.fail("mix shader compile error: " .. tostring(sh))
end
end
function FX.screenPass(g, cv, w, h, ks)
local dpi, pw, ph = canvasInfo(cv, w, h)
ensureBuffers(g, w, h, dpi)
g.setBlendMode("replace")
g.setShader()
g.setCanvas(FX.bufA)
g.clear(0, 0, 0, 0)
g.draw(cv)
local res, applied = chain(g, FX.active, ks, FX.bufA, {0.5, 0.5, 1, 1}, pw, ph, pw, ph, 0)
g.setCanvas(cv)
g.setShader()
if applied then g.draw(res) end
g.setBlendMode("alpha")
end
function FX.run()
local cam = FX.cam
local ks, anyFx = FX.eval(FX.active)
local hasCam = cam and cam.on
local hasBanner = FX.banner ~= nil
if not anyFx and not hasCam and not hasBanner then return end
local g = love.graphics
local cv = g.getCanvas()
g.push("all")
local ok, err = pcall(function()
g.origin()
g.setScissor()
g.setColor(1, 1, 1, 1)
g.setShader()
local w, h
if cv then w, h = cv:getDimensions() else w, h = g.getDimensions() end
if anyFx then
if cv then
FX.screenPass(g, cv, w, h, ks)
FX.ok = true
else
FX.ok = false
warnNoCanvas()
end
end
if hasCam then drawCam(g, w, h, cam) end
if hasBanner then drawBanner(g, w, h) end
end)
g.pop()
if cv and g.getCanvas() ~= cv then pcall(g.setCanvas, cv) end
if not ok then noteError(err) end
end
local function objectRegion(self, cw, ch, dpi)
local g = love.graphics
local ox, oy = self.x or 0, self.y or 0
local w, h = tonumber(self.width) or 0, tonumber(self.height) or 0
if w <= 1 then w = 64 end
if h <= 1 then h = 64 end
local okp, cx, cy = pcall(g.transformPoint, ox, oy)
if not okp or not cx then
return {0.5, 0.5, 1, 1}, cw * dpi, ch * dpi
end
local ex, ey = g.transformPoint(ox + w / 2, oy + h / 2)
local hx, hy = math.abs(ex - cx), math.abs(ey - cy)
local rot = tonumber(self.rotate) or 0
local c, s = math.abs(math.cos(rot)), math.abs(math.sin(rot))
hx, hy = hx * c + hy * s, hx * s + hy * c
hx, hy = math.max(hx, 2), math.max(hy, 2)
return {cx / cw, cy / ch, 2 * hx / cw, 2 * hy / ch}, 2 * hx * dpi, 2 * hy * dpi
end
function FX.drawObject(self, oldDraw, ...)
local g = love.graphics
local cv = g.getCanvas()
local ks, any = FX.eval(self._fxList)
if not any then
if oldDraw then oldDraw(self, ...) end
return
end
if not cv or FX.objBusy then
if not cv then warnNoCanvas() end
if oldDraw then oldDraw(self, ...) end
return
end
local n = select("#", ...)
local args = {...}
FX.objBusy = true
local ok, err = pcall(function()
local w, h = cv:getDimensions()
local dpi, pw, ph = canvasInfo(cv, w, h)
ensureBuffers(g, w, h, dpi)
local rc, rpx, rpy = objectRegion(self, w, h, dpi)
g.push("all")
local ok1, e1 = pcall(function()
g.setCanvas(FX.bufA)
g.clear(0, 0, 0, 0)
if oldDraw then oldDraw(self, unpack(args, 1, n)) end
end)
g.pop()
if g.getCanvas() ~= cv then pcall(g.setCanvas, cv) end
if not ok1 then error(e1, 0) end
g.push("all")
local ok2, e2 = pcall(function()
g.origin()
g.setScissor()
g.setColor(1, 1, 1, 1)
g.setBlendMode("replace")
g.setShader()
local res = chain(g, self._fxList, ks, FX.bufA, rc, rpx, rpy, pw, ph, 1)
g.setCanvas(cv)
g.setShader()
g.setBlendMode("alpha", "premultiplied")
g.draw(res)
end)
g.pop()
if g.getCanvas() ~= cv then pcall(g.setCanvas, cv) end
if not ok2 then error(e2, 0) end
FX.ok = true
end)
FX.objBusy = false
if not ok then
noteError(err)
self._fxList = {}
if oldDraw then oldDraw(self, ...) end
end
end
function FX.hook(object, makeOwner)
if makeOwner then FX.owner = object end
if object._fxHooked then return end
object._fxHooked = true
local oldDraw = object.draw
object.draw = function(self, ...)
local list = self._fxList
if list and #list > 0 and not FX.disabledAll then
FX.drawObject(self, oldDraw, ...)
elseif oldDraw then
oldDraw(self, ...)
end
if FX.owner == self then FX.run() end
end
end
local function compile(id)
local d = DEF[id]
if not d or FX.failed[id] then return false end
if FX.shaders[id] then return true end
local ok, sh = pcall(love.graphics.newShader, HEADER .. d.code)
if not ok then
FX.failed[id] = true
FX.fail("shader '" .. id .. "' compile error: " .. tostring(sh))
return false
end
FX.shaders[id] = sh
ensureMix()
return true
end
local function fillVals(entry, d, vals)
vals = vals or {}
for i = 1, NP do
local dv = (d.ps[i] and tonumber(d.ps[i][2])) or 0
entry.v[i] = tonumber(vals[i]) or dv
end
end
local function findEntry(list, id, once)
for _, e in ipairs(list) do
if e.id == id and (e.once and true or false) == once then return e end
end
end
local function addPersistent(list, id, vals, fadeIn, mixv)
if not compile(id) then return false end
local now = love.timer.getTime()
local e = findEntry(list, id, false)
if not e then
e = {id = id, v = {}, t0 = now}
table.insert(list, e)
end
e.fade = nil
e.fadeIn = math.max(tonumber(fadeIn) or 0, 0)
e.mix = clamp(tonumber(mixv) or 1, 0, 1)
fillVals(e, DEF[id], vals)
return true
end
local function addOnce(list, id, vals, dur, fin, fout)
if not compile(id) then return false end
local e = findEntry(list, id, true)
if not e then
e = {id = id, v = {}, once = true}
table.insert(list, e)
end
e.t0 = love.timer.getTime()
e.dur = math.max(tonumber(dur) or 1, 0.05)
e.fin = math.max(tonumber(fin) or 0, 0)
e.fout = math.max(tonumber(fout) or 0, 0)
e.mix = 1
e.fade = nil
fillVals(e, DEF[id], vals)
return true
end
local function removeFrom(list, id, smooth, dur)
local now = love.timer.getTime()
local soft = (tonumber(smooth) or 0) ~= 0
dur = tonumber(dur) or 1
for i = #list, 1, -1 do
local e = list[i]
if not id or e.id == id then
if soft and dur > 0 then
if not e.fade then e.fade = {t0 = now, dur = dur} end
else
table.remove(list, i)
end
end
end
end
local function ownerHook(object, ok, asOwner)
if ok then FX.hook(object, asOwner)
elseif FX.banner then FX.hook(object, asOwner and true or FX.owner == nil) end
end
function FX.enable(object, id, vals, fadeIn, mixv)
ownerHook(object, addPersistent(FX.active, id, vals, fadeIn, mixv), true)
end
function FX.enableObj(object, id, vals, fadeIn, mixv)
object._fxList = object._fxList or {}
ownerHook(object, addPersistent(object._fxList, id, vals, fadeIn, mixv), false)
end
function FX.once(object, id, vals, dur, fin, fout, where)
if (tonumber(where) or 0) ~= 0 then
object._fxList = object._fxList or {}
ownerHook(object, addOnce(object._fxList, id, vals, dur, fin, fout), false)
else
ownerHook(object, addOnce(FX.active, id, vals, dur, fin, fout), true)
end
end
function FX.setFadeMode(m)
FX.fadeMode = ((tonumber(m) or 1) ~= 0) and 1 or 0
end
function FX.disable(object, id, smooth, dur)
removeFrom(FX.active, id, smooth, dur)
if object and object._fxList then removeFrom(object._fxList, id, smooth, dur) end
end
function FX.disableObj(object, smooth, dur)
if object and object._fxList then removeFrom(object._fxList, nil, smooth, dur) end
end
function FX.disableAll(object, smooth, dur)
removeFrom(FX.active, nil, smooth, dur)
if object and object._fxList then removeFrom(object._fxList, nil, smooth, dur) end
end
function FX.camOn(object, label, start)
FX.cam = {
on = true,
label = tostring(label or "REC"),
start = tonumber(start) or 0,
t0 = love.timer.getTime(),
}
FX.hook(object, true)
end
function FX.camOff()
FX.cam = nil
end
local TAU = 6.28318
local function getRig(object)
local r = object._rig
if r then return r end
local xs, ys, rot = object.xScale or 1, object.yScale or 1, object.rotate or 0
r = {
bx = xs, by = ys, br = rot,
lx = xs, ly = ys, lr = rot,
fx = 1, fy = 1, fr = 0,
sx = 1, sy = 1, wx = 0, wy = 0, tx = 1, ty = 1,
k = 12, z = 0.5, t = 0, settled = true,
prevX = object.x or 0, prevY = object.y or 0,
svx = 0, svy = 0, peak = 0,
}
object._rig = r
object.onComplete = object.onComplete or {}
local oldWhen = object.onComplete.whenTheTruth
object.onComplete.whenTheTruth = function(self)
if oldWhen then oldWhen(self) end
local ok, err = pcall(FX.rigStep, self)
if not ok and not FX.rigWarned then
FX.rigWarned = true
print("[FX] анимация тела: " .. tostring(err))
end
end
return r
end
local function wake(object, r)
if not r.settled then return end
r.bx, r.by = object.xScale or r.bx, object.yScale or r.by
r.br = object.rotate or r.br
r.lx, r.ly, r.lr = r.bx, r.by, r.br
r.fx, r.fy, r.fr = 1, 1, 0
r.sx, r.sy, r.wx, r.wy, r.tx, r.ty = 1, 1, 0, 0, 1, 1
r.prevX, r.prevY = object.x or 0, object.y or 0
r.svx, r.svy, r.peak = 0, 0, 0
r.settled = false
end
function FX.rigStep(self)
local r = self._rig
if not r or r.settled then return end
local u = rawget(_G, "up")
local dt = (type(u) == "table" and tonumber(u.delta)) or 0
if dt <= 0 then dt = love.timer.getDelta() end
dt = clamp(dt, 0.001, 0.05)
r.t = r.t + dt
local cx, cy, cr = self.xScale, self.yScale, self.rotate
if cx and math.abs(cx - r.lx) > math.abs(r.lx) * 0.002 + 1e-6 then r.bx = cx end
if cy and math.abs(cy - r.ly) > math.abs(r.ly) * 0.002 + 1e-6 then r.by = cy end
if cr and math.abs(cr - r.lr) > 1e-4 then r.br = cr end
local px, py = self.x or 0, self.y or 0
local vx, vy = (px - r.prevX) / dt, (py - r.prevY) / dt
r.prevX, r.prevY = px, py
local a = r.auto
if a then
local f = clamp(dt * 30, 0, 1)
r.svx = r.svx + (vx - r.svx) * f
r.svy = r.svy + (vy - r.svy) * f
local sy = clamp(math.abs(r.svy) / a.vref, 0, 1) * a.s
local sx = clamp(math.abs(r.svx) / a.vref, 0, 1) * a.s * 0.5
r.tx = 1 + sx - sy * 0.5
r.ty = 1 + sy - sx * 0.5
if r.svy > r.peak then
r.peak = r.svy
else
r.peak = math.max(r.svy, r.peak - dt * a.vref * 3)
end
if r.peak > a.vref * 0.3 and r.svy < r.peak * 0.35 then
local s = clamp(r.peak / a.vref, 0, 1) * a.s
r.sy, r.sx = 1 - s, 1 + s * 0.6
r.wx, r.wy = 0, 0
r.peak = r.svy
end
else
r.tx, r.ty = 1, 1
end
local f0 = r.k
local K, D = f0 * f0, 2 * r.z * f0
local n = clamp(math.ceil(dt * f0 / 0.4), 1, 24)
local h = dt / n
for _ = 1, n do
r.wx = r.wx + (-K * (r.sx - r.tx) - D * r.wx) * h
r.sx = r.sx + r.wx * h
r.wy = r.wy + (-K * (r.sy - r.ty) - D * r.wy) * h
r.sy = r.sy + r.wy * h
end
r.sx, r.sy = clamp(r.sx, 0.2, 3), clamp(r.sy, 0.2, 3)
local bx, by = 1, 1
if r.breath then
local s = math.sin(r.t * TAU * r.breath.speed)
bx = 1 - r.breath.amp * 0.4 * s
by = 1 + r.breath.amp * s
end
local exx, exy, exr = 1, 1, 0
local exl = r.ex
if exl and #exl > 0 then
for i = #exl, 1, -1 do
local e = exl[i]
e.t = e.t + dt
local p = e.t * e.sp
if e.reps > 0 and p >= e.reps then
table.remove(exl, i)
else
local u = p - math.floor(p)
local mx, my, mr = e.fn(e.a, u, p, e.t, e)
exx = exx * (mx or 1)
exy = exy * (my or 1)
exr = exr + (mr or 0)
end
end
end
local fx, fy = r.sx * bx * exx, r.sy * by * exy
self.xScale, self.yScale = r.bx * fx, r.by * fy
r.lx, r.ly, r.fx, r.fy = self.xScale, self.yScale, fx, fy
if r.sway or exr ~= 0 then
local ang = exr
if r.sway then ang = ang + math.rad(r.sway.deg) * math.sin(r.t * TAU * r.sway.speed) end
self.rotate = r.br + ang
r.fr, r.lr = ang, self.rotate
elseif r.fr ~= 0 then
self.rotate = r.br
r.fr, r.lr = 0, self.rotate
end
if not r.auto and not r.breath and not r.sway and r.fr == 0 and not (r.ex and #r.ex > 0)
and math.abs(r.sx - 1) < 0.002 and math.abs(r.sy - 1) < 0.002
and math.abs(r.wx) < 0.01 and math.abs(r.wy) < 0.01 then
self.xScale, self.yScale = r.bx, r.by
r.sx, r.sy, r.wx, r.wy, r.fx, r.fy = 1, 1, 0, 0, 1, 1
r.lx, r.ly = self.xScale, self.yScale
r.settled = true
end
end
function FX.squash(object, s, speed, bounce)
local r = getRig(object)
wake(object, r)
s = clamp((tonumber(s) or 30) / 100, -0.8, 0.8)
r.k = clamp(tonumber(speed) or 12, 2, 40)
r.z = 1 - 0.8 * clamp(tonumber(bounce) or 0.5, 0, 1)
r.sy, r.sx = 1 - s, 1 + s * 0.6
r.wx, r.wy = 0, 0
end
function FX.autoSquash(object, on, s, vref)
local r = getRig(object)
if on then
wake(object, r)
r.auto = {
s = clamp((tonumber(s) or 35) / 100, 0, 0.8),
vref = math.max(tonumber(vref) or 900, 1),
}
r.prevX, r.prevY = object.x or 0, object.y or 0
r.svx, r.svy, r.peak = 0, 0, 0
else
r.auto = nil
end
end
function FX.breath(object, on, amp, speed)
local r = getRig(object)
if on then
wake(object, r)
r.breath = {
amp = clamp((tonumber(amp) or 3) / 100, 0, 0.5),
speed = clamp(tonumber(speed) or 0.5, 0.05, 10),
}
else
r.breath = nil
end
end
function FX.sway(object, on, deg, speed)
local r = getRig(object)
if on then
wake(object, r)
r.sway = {
deg = clamp(tonumber(deg) or 5, -90, 90),
speed = clamp(tonumber(speed) or 0.7, 0.05, 10),
}
else
r.sway = nil
end
end
local ANIM = {
jelly = {name = "Желе", a = 30, fn = function(a, u)
local d = math.exp(-3 * u) * math.sin(TAU * 3 * u)
return 1 + a * d, 1 - a * d * 0.8
end},
heart = {name = "Сердцебиение", a = 15, fn = function(a, u)
local function b(c, w) return math.max(0, 1 - math.abs(u - c) / w) end
local s = 1 + a * (b(0.1, 0.1) + 0.6 * b(0.3, 0.1))
return s, s
end},
pop = {name = "Выскок (появление)", a = 70, fn = function(a, u)
local c = 1.70158 * (a / 0.7)
local v = u - 1
local s = 1 + (c + 1) * v * v * v + c * v * v
if s < 0.001 then s = 0.001 end
return s, s
end},
punch = {name = "Удар (пульс)", a = 35, fn = function(a, u)
local s = 1 + a * math.sin(math.pi * (u ^ 0.4))
return s, s
end},
hop = {name = "Прыжок-растяжка", a = 40, fn = function(a, u)
local v = math.sin(math.pi * u)
local e = (1 - v) ^ 6
return 1 - a * 0.5 * v + a * 0.4 * e, 1 + a * v - a * 0.6 * e
end},
shiver = {name = "Дрожь", a = 30, fn = function(a, u, p, t)
return 1 + a * 0.05 * math.sin(t * 53),
1 + a * 0.05 * math.sin(t * 41 + 2),
math.rad(a * 5) * (math.sin(t * 60) * 0.6 + math.sin(t * 37) * 0.4)
end},
wobble = {name = "Вихляние", a = 30, fn = function(a, u)
local c = math.cos(2 * TAU * u)
return 1 + a * 0.15 * c, 1 - a * 0.15 * c, math.rad(a * 20) * math.sin(TAU * u)
end},
flinch = {name = "Вздрагивание", a = 50, fn = function(a, u)
local k = math.exp(-7 * u)
return 1 - a * 0.3 * k, 1 + a * 0.2 * k, math.rad(a * 8) * k * math.sin(TAU * 3 * u)
end},
tumble = {name = "Кувырок", a = 30, fn = function(a, u)
local e = u * u * (3 - 2 * u)
return 1, 1 - a * 0.3 * math.sin(math.pi * u), TAU * e
end},
twitch = {name = "Нервный тик", a = 30, fn = function(a, u, p, t)
local st = math.floor(t * 8)
local function h(n)
local v = math.sin(n * 12.9898) * 43758.5453
return (v - math.floor(v)) * 2 - 1
end
return 1 + a * 0.08 * h(st + 1), 1 + a * 0.08 * h(st + 2), math.rad(a * 6) * h(st + 3)
end},
tic = {name = "Тик: форсированный (один раз)", a = 40, fn = function(a, u, p, t, e)
local dir = (e and e.seed or 0.5) > 0.5 and 1 or -1
local k = 1
if u > 0.15 then k = math.exp(-12 * (u - 0.15)) end
if u < 0.02 then k = u / 0.02 end
return 1 - a * 0.15 * k, 1 + a * 0.25 * k, math.rad(a * 12) * k * dir
end},
hiccup = {name = "Икота", a = 35, fn = function(a, u)
local k = math.exp(-10 * u)
return 1 - a * 0.4 * k, 1 + a * k, math.rad(a * 4) * k
end},
sneeze = {name = "Чих", a = 40, fn = function(a, u)
if u < 0.6 then
local w = u / 0.6
local s = 1 + a * 0.3 * w
return s, s, 0
end
local b = math.exp(-9 * (u - 0.6))
return 1 - a * 0.5 * b, 1 + a * 0.2 * b, math.rad(a * 10) * b
end},
blob = {name = "Блоб (желейное плавание)", a = 25, fn = function(a, u)
return 1 + a * 0.2 * math.sin(TAU * u), 1 + a * 0.2 * math.sin(2 * TAU * u + 1)
end},
shove = {name = "Толчок", a = 40, fn = function(a, u)
local k = math.exp(-4 * u)
return 1, 1, math.rad(a * 25) * k * math.sin(TAU * 2 * u)
end},
flop = {name = "Заваливание", a = 100, fn = function(a, u)
local tri = math.sin(math.pi * u)
return 1, 1 - 0.3 * tri * math.min(a, 1), math.rad(a * 90) * tri
end},
puff = {name = "Надуться и сдуться", a = 40, fn = function(a, u, p, t)
if u < 0.7 then
local w = u / 0.7
local s = 1 + a * w * w + a * 0.02 * w * math.sin(t * 50)
return s, s
end
local s = 1 + a * math.exp(-10 * (u - 0.7))
return s, s
end},
scare = {name = "Испуг", a = 40, fn = function(a, u)
local k = math.exp(-5 * u)
return 1 - a * 0.3 * k, 1 + a * 0.6 * k, math.rad(a * 6) * k * math.sin(TAU * 5 * u)
end},
nod = {name = "Кивок", a = 30, fn = function(a, u)
local sn = math.sin(TAU * 2 * u)
return 1, 1 - a * 0.08 * math.abs(sn), math.rad(a * 15) * sn * (1 - u)
end},
pendulum = {name = "Маятник", a = 60, fn = function(a, u)
return 1, 1, math.rad(a * 45) * math.sin(TAU * u)
end},
yawn = {name = "Потягивание", a = 40, fn = function(a, u)
local w = math.sin(math.pi * u) ^ 0.4
return 1 - a * 0.15 * w, 1 + a * 0.35 * w
end},
}
FX.ANIM = ANIM
function FX.anim(object, id, amp, speed, reps)
local d = ANIM[id]
if not d then return end
local r = getRig(object)
wake(object, r)
r.ex = r.ex or {}
for i = #r.ex, 1, -1 do
if r.ex[i].id == id then table.remove(r.ex, i) end
end
r.ex[#r.ex + 1] = {
id = id, fn = d.fn, t = 0, seed = math.random(),
a = clamp((tonumber(amp) or d.a) / 100, 0, 3),
sp = clamp(tonumber(speed) or 1, 0.05, 30),
reps = math.max(0, math.floor(tonumber(reps) or 1)),
}
end
function FX.animStop(object, id)
local r = object._rig
if not r or not r.ex then return end
if not id then r.ex = nil return end
for i = #r.ex, 1, -1 do
if r.ex[i].id == id then table.remove(r.ex, i) end
end
end
function FX.rigReset(object)
local r = object._rig
if not r then return end
r.auto, r.breath, r.sway, r.ex = nil, nil, nil, nil
if not r.settled then
object.xScale, object.yScale = r.bx, r.by
if r.fr ~= 0 then object.rotate = r.br end
end
r.sx, r.sy, r.wx, r.wy, r.tx, r.ty = 1, 1, 0, 0, 1, 1
r.fx, r.fy, r.fr = 1, 1, 0
r.lx, r.ly, r.lr = object.xScale or r.bx, object.yScale or r.by, object.rotate or r.br
r.settled = true
end
FX.DEFS = DEFS
return FX
]=======]

        local loadFn = loadstring or load
        local function BOOT()
            return "do if not _G._fxEngine then local f = (loadstring or load)([=======[\n"
                .. ENGINE_SRC .. "]=======]) if f then pcall(f) end end end "
        end

        -- в редакторе движок поднимаем сразу
        local FX
        do
            local f, err = loadFn(ENGINE_SRC)
            if not f then error("fx engine: " .. tostring(err)) end
            FX = f()
        end
        local DEFS = FX.DEFS
        -- ====================================================
        --  БЛОКИ
        -- ====================================================
        local cFx     = {0.55, 0.35, 0.85, 1}
        local cObj    = {0.25, 0.60, 0.90, 1}
        local cOnce   = {0.90, 0.35, 0.55, 1}
        local cOff    = {0.45, 0.45, 0.55, 1}
        local cBody   = {0.95, 0.55, 0.25, 1}
        local cBreath = {0.30, 0.70, 0.55, 1}

        local main    = newCategory("Эффекты", {color = cFx})
        local ctlSub  = main:addCategory("Управление", {color = cFx})
        local scrSub  = main:addCategory("Экран (весь кадр)", {color = cFx})
        local objSub  = main:addCategory("Объект (только он)", {color = cObj})
        local onceSub = main:addCategory("Проиграть один раз", {color = cOnce})
        local offSub  = main:addCategory("Выключить эффект", {color = cOff})
        local bodySub = main:addCategory("Сквош и стретч", {color = cBody})
        local lifeSub = main:addCategory("Дыхание и покачивание", {color = cBreath})

        local dummy = {{kind = "text", default = "", label = "#"}}
        local function row(label, default)
            return {{kind = "text", default = default, label = label}}
        end
        -- общие строки плавного выключения
        local function offParams()
            return {dummy, row("Плавный режим 0/1", "0"), row("Плав. время, сек", "1")}
        end

        -- ---------- управление ----------
        ctlSub:addBlock({
            id = "fx_cam_on",
            text = "Рамка камеры (REC)",
            type = "block", color = cFx,
            params = {row("Надпись", "REC"), row("Старт, сек", "0")},
            generateCode = function(ctx)
                local label = ctx.formula(1)
                local start = ctx.formula(2)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.camOn(object, " .. label .. ", " .. start .. ") end")
                return ctx.getCode()
            end
        })

        ctlSub:addBlock({
            id = "fx_cam_off",
            text = "Убрать рамку камеры",
            type = "block", color = cOff,
            params = {dummy},
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.camOff() end")
                return ctx.getCode()
            end
        })

        ctlSub:addBlock({
            id = "fx_off_all",
            text = "Выключить все эффекты",
            type = "block", color = cOff,
            params = offParams(),
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.disableAll(object, "
                    .. ctx.formula(2) .. ", " .. ctx.formula(3) .. ") end")
                return ctx.getCode()
            end
        })

        ctlSub:addBlock({
            id = "fx_off_obj",
            text = "Выключить эффекты этого объекта",
            type = "block", color = cOff,
            params = offParams(),
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.disableObj(object, "
                    .. ctx.formula(2) .. ", " .. ctx.formula(3) .. ") end")
                return ctx.getCode()
            end
        })

        ctlSub:addBlock({
            id = "fx_fade_mode",
            text = "Режим плавности эффектов",
            type = "block", color = cFx,
            params = {row("0 смесь, 1 параметры к нулю", "1")},
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.setFadeMode(" .. ctx.formula(1) .. ") end")
                return ctx.getCode()
            end
        })

        ctlSub:addBlock({
            id = "fx_ok",
            text = "Эффекты работают?",
            type = "value", color = cFx,
            params = {dummy},
            generateCode = function(ctx)
                return "((_G._fxEngine and _G._fxEngine.ok) and 1 or 0)"
            end
        })

        -- ---------- по четыре блока на шейдер ----------
        for _, d in ipairs(DEFS) do
            local n = #d.ps

            local function effectRows()
                local rows = {}
                for _, p in ipairs(d.ps) do table.insert(rows, row(p[1], p[2])) end
                return rows
            end

            -- "{a, b, c}" из первых n строк блока
            local function valsExpr(ctx)
                local parts = {}
                for i = 1, n do parts[i] = ctx.formula(i) end
                return "{" .. table.concat(parts, ", ") .. "}"
            end

            local function persistent(fn)
                return function(ctx)
                    ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine." .. fn .. "(object, "
                        .. string.format("%q", d.id) .. ", " .. valsExpr(ctx) .. ", "
                        .. ctx.formula(n + 1) .. ", " .. ctx.formula(n + 2) .. ") end")
                    return ctx.getCode()
                end
            end

            local scrRows = effectRows()
            table.insert(scrRows, row("Появление, сек", "0"))
            table.insert(scrRows, row("Смесь 0..1", "1"))
            scrSub:addBlock({
                id = "fx_on_" .. d.id,
                text = "Экран: " .. d.name,
                type = "block", color = cFx,
                params = scrRows,
                generateCode = persistent("enable"),
            })

            local objRows = effectRows()
            table.insert(objRows, row("Появление, сек", "0"))
            table.insert(objRows, row("Смесь 0..1", "1"))
            objSub:addBlock({
                id = "fx_obj_" .. d.id,
                text = "Объект: " .. d.name,
                type = "block", color = cObj,
                params = objRows,
                generateCode = persistent("enableObj"),
            })

            local onceRows = effectRows()
            table.insert(onceRows, row("Длительность, сек", "1"))
            table.insert(onceRows, row("Вход (плавно), сек: 0 = резко", "0.2"))
            table.insert(onceRows, row("Выход (плавно), сек: 0 = резко", "0.3"))
            table.insert(onceRows, row("Где: 0 экран 1 объект", "0"))
            onceSub:addBlock({
                id = "fx_once_" .. d.id,
                text = "Один раз: " .. d.name,
                type = "block", color = cOnce,
                params = onceRows,
                generateCode = function(ctx)
                    ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.once(object, "
                        .. string.format("%q", d.id) .. ", " .. valsExpr(ctx) .. ", "
                        .. ctx.formula(n + 1) .. ", " .. ctx.formula(n + 2) .. ", "
                        .. ctx.formula(n + 3) .. ", " .. ctx.formula(n + 4) .. ") end")
                    return ctx.getCode()
                end
            })

            offSub:addBlock({
                id = "fx_off_" .. d.id,
                text = "Выкл: " .. d.name,
                type = "block", color = cOff,
                params = offParams(),
                generateCode = function(ctx)
                    ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.disable(object, "
                        .. string.format("%q", d.id) .. ", "
                        .. ctx.formula(2) .. ", " .. ctx.formula(3) .. ") end")
                    return ctx.getCode()
                end
            })
        end

        -- Сквош и стретч
        bodySub:addBlock({
            id = "fx_squash",
            text = "Сквош (удар)",
            type = "block", color = cBody,
            params = {
                {{kind = "text", default = "30", label = "Сила %"}},
                {{kind = "text", default = "12", label = "Скорость"}},
                {{kind = "text", default = "0.5", label = "Упругость"}},
            },
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.squash(object, "
                    .. ctx.formula(1) .. ", " .. ctx.formula(2) .. ", " .. ctx.formula(3) .. ") end")
                return ctx.getCode()
            end
        })

        bodySub:addBlock({
            id = "fx_auto_on",
            text = "Авто-сквош: включить",
            type = "block", color = cBody,
            params = {
                {{kind = "text", default = "35", label = "Сила %"}},
                {{kind = "text", default = "900", label = "Опорная скорость"}},
            },
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.autoSquash(object, true, "
                    .. ctx.formula(1) .. ", " .. ctx.formula(2) .. ") end")
                return ctx.getCode()
            end
        })

        bodySub:addBlock({
            id = "fx_auto_off",
            text = "Авто-сквош: выключить",
            type = "block", color = cOff,
            params = {dummy},
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.autoSquash(object, false) end")
                return ctx.getCode()
            end
        })

        -- Анимации тела (разовые / повторяющиеся)
        local animOrder = {"jelly","heart","pop","punch","hop","shiver","wobble","flinch","tumble","twitch",
            "tic","hiccup","sneeze","blob","shove","flop","puff","scare","nod","pendulum","yawn"}
        for _, aid in ipairs(animOrder) do
            local ad = FX.ANIM[aid]
            bodySub:addBlock({
                id = "fx_anim_" .. aid,
                text = "Анимация: " .. ad.name,
                type = "block", color = cBody,
                params = {
                    row("Сила %", tostring(ad.a)),
                    row("Скорость (циклов/сек)", "1"),
                    row("Повторов (0 = бесконечно)", "1"),
                },
                generateCode = function(ctx)
                    ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.anim(object, "
                        .. string.format("%q", aid) .. ", " .. ctx.formula(1) .. ", "
                        .. ctx.formula(2) .. ", " .. ctx.formula(3) .. ") end")
                    return ctx.getCode()
                end
            })
        end

        bodySub:addBlock({
            id = "fx_anim_stop",
            text = "Остановить анимации тела",
            type = "block", color = cOff,
            params = {dummy},
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.animStop(object) end")
                return ctx.getCode()
            end
        })

        -- Дыхание и покачивание
        lifeSub:addBlock({
            id = "fx_breath_on",
            text = "Дыхание: включить",
            type = "block", color = cBreath,
            params = {
                {{kind = "text", default = "3", label = "Амплитуда %"}},
                {{kind = "text", default = "0.5", label = "Скорость"}},
            },
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.breath(object, true, "
                    .. ctx.formula(1) .. ", " .. ctx.formula(2) .. ") end")
                return ctx.getCode()
            end
        })

        lifeSub:addBlock({
            id = "fx_breath_off",
            text = "Дыхание: выключить",
            type = "block", color = cOff,
            params = {dummy},
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.breath(object, false) end")
                return ctx.getCode()
            end
        })

        lifeSub:addBlock({
            id = "fx_sway_on",
            text = "Покачивание: включить",
            type = "block", color = cBreath,
            params = {
                {{kind = "text", default = "5", label = "Угол °"}},
                {{kind = "text", default = "0.7", label = "Скорость"}},
            },
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.sway(object, true, "
                    .. ctx.formula(1) .. ", " .. ctx.formula(2) .. ") end")
                return ctx.getCode()
            end
        })

        lifeSub:addBlock({
            id = "fx_sway_off",
            text = "Покачивание: выключить",
            type = "block", color = cOff,
            params = {dummy},
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.sway(object, false) end")
                return ctx.getCode()
            end
        })

        lifeSub:addBlock({
            id = "fx_rig_reset",
            text = "Сбросить анимацию тела",
            type = "block", color = cOff,
            params = {dummy},
            generateCode = function(ctx)
                ctx.add(BOOT() .. "if _G._fxEngine then _G._fxEngine.rigReset(object) end")
                return ctx.getCode()
            end
        })
    end
}
