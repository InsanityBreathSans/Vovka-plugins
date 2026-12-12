local ENGINE = [==[
if not _G.TF then
local TF = {}
_G.TF = TF
TF.fields = {}
TF.fonts = {}
TF.focus = nil
TF.frameNo = 0
TF.dbg = {ti = 0, hi = 0, oc = 0, kp = 0, hk = 0, ock = 0}

local function F(name) return TF.fields[tostring(name)] end
local function num(v, d) v = tonumber(v) if v == nil then return d end return v end
local function hex(s, d)
  s = tostring(s or ''):gsub('[#%s]', '')
  if #s == 6 or #s == 8 then
    local r = tonumber(s:sub(1, 2), 16)
    local g = tonumber(s:sub(3, 4), 16)
    local b = tonumber(s:sub(5, 6), 16)
    local a = (#s == 8) and tonumber(s:sub(7, 8), 16) or 255
    if r and g and b and a then return {r / 255, g / 255, b / 255, a / 255} end
  end
  return d
end
local function chars(s)
  local n = 0
  for i = 1, #s do
    local b = s:byte(i)
    if b < 128 or b >= 192 then n = n + 1 end
  end
  return n
end
local function dropLast(s)
  local i = #s
  while i > 1 do
    local b = s:byte(i)
    if b >= 128 and b <= 191 then i = i - 1 else break end
  end
  return s:sub(1, i - 1)
end
local function dropFirst(s)
  local i = 2
  while i <= #s do
    local b = s:byte(i)
    if b >= 128 and b <= 191 then i = i + 1 else break end
  end
  return s:sub(i)
end
local function canWait()
  local co, ismain = coroutine.running()
  return co ~= nil and not ismain
end

function TF.font(size)
  size = math.max(6, math.floor(size + 0.5))
  local f = TF.fonts[size]
  if not f then
    f = love.graphics.newFont(size)
    TF.fonts[size] = f
  end
  return f
end

function TF.setFocus(f)
  if TF.focus and TF.focus ~= f then TF.focus.focused = false end
  local had = TF.focus ~= nil
  TF.focus = f
  if f then
    f.focused = true
    f.blink = love.timer.getTime()
    if not had then
      pcall(function()
        TF.prevRepeat = love.keyboard.hasKeyRepeat()
        love.keyboard.setKeyRepeat(true)
      end)
    end
  elseif had and TF.prevRepeat ~= nil then
    pcall(love.keyboard.setKeyRepeat, TF.prevRepeat)
  end
  pcall(love.keyboard.setTextInput, f ~= nil)
end

function TF.sync(f)
  if f and f.setter then pcall(f.setter, f.text) end
end

function TF.submit(f)
  TF.sync(f)
  f.submitted = true
  if TF.focus == f then f.focused = false TF.setFocus(nil) end
end

function TF.onText(t)
  local f = TF.focus
  if not f or not f.focused then return end
  t = tostring(t):gsub('[\r\n]', '')
  if t ~= '' and t == TF.lastT and TF.lastF == TF.frameNo then return end
  TF.lastT = t TF.lastF = TF.frameNo
  if f.mode == 1 then
    t = t:gsub(',', '.'):gsub('[^%d%.%-]', '')
  end
  if t == '' then return end
  if f.maxlen > 0 and chars(f.text) + chars(t) > f.maxlen then return end
  f.text = f.text .. t
  TF.sync(f)
  f.submitted = false
  f.blink = love.timer.getTime()
end

function TF.onKey(k)
  local f = TF.focus
  if not f or not f.focused then return end
  if k == 'backspace' or k == 'return' or k == 'kpenter' or k == 'escape' then
    if k == TF.lastK and TF.lastKF == TF.frameNo then return end
    TF.lastK = k TF.lastKF = TF.frameNo
  end
  if k == 'backspace' then
    f.text = dropLast(f.text)
    TF.sync(f)
    f.submitted = false
    f.blink = love.timer.getTime()
  elseif k == 'return' or k == 'kpenter' then
    TF.submit(f)
  elseif k == 'escape' then
    TF.setFocus(nil)
  end
end

function TF.install()
  pcall(function()
    if (not TF.wText or love.textinput ~= TF.wText) then
      local old = love.textinput
      TF.wText = function(t, ...)
        TF.dbg.ti = TF.dbg.ti + 1
        pcall(TF.onText, t)
        if old then return old(t, ...) end
      end
      love.textinput = TF.wText
    end
    if (not TF.wKey or love.keypressed ~= TF.wKey) then
      local old = love.keypressed
      TF.wKey = function(k, ...)
        TF.dbg.kp = TF.dbg.kp + 1
        pcall(TF.onKey, k)
        if old then return old(k, ...) end
      end
      love.keypressed = TF.wKey
    end
  end)
  pcall(function()
    local h = love.handlers
    if not h then return end
    if (not TF.hText or h.textinput ~= TF.hText) then
      local old = h.textinput
      TF.hText = function(t, ...)
        TF.dbg.hi = TF.dbg.hi + 1
        pcall(TF.onText, t)
        if old then return old(t, ...) end
      end
      h.textinput = TF.hText
    end
    if (not TF.hKey or h.keypressed ~= TF.hKey) then
      local old = h.keypressed
      TF.hKey = function(k, ...)
        TF.dbg.hk = TF.dbg.hk + 1
        pcall(TF.onKey, k)
        if old then return old(k, ...) end
      end
      h.keypressed = TF.hKey
    end
  end)
end

function TF.hook(o)
  if o._tfHook then return end
  o._tfHook = true
  pcall(function()
    local oc = o.onComplete
    if type(oc) ~= 'table' then return end
    local oldT = oc.textInput
    if oldT == nil or type(oldT) == 'function' then
      oc.textInput = function(...)
        TF.dbg.oc = TF.dbg.oc + 1
        for i = 1, select('#', ...) do
          local a = select(i, ...)
          if type(a) == 'string' then pcall(TF.onText, a) break end
        end
        if oldT then return oldT(...) end
      end
    end
    local oldK = oc.keypressed
    if oldK == nil or type(oldK) == 'function' then
      oc.keypressed = function(...)
        TF.dbg.ock = TF.dbg.ock + 1
        for i = 1, select('#', ...) do
          local a = select(i, ...)
          if type(a) == 'string' then pcall(TF.onKey, a) break end
        end
        if oldK then return oldK(...) end
      end
    end
  end)
  local old = o.draw
  o.draw = function(self, ...)
    if old then old(self, ...) end
    pcall(TF.frame, o)
  end
end

function TF.create(o, name, x, y, w, h, hint, setter)
  name = tostring(name)
  w = num(w, 300) if w <= 0 then w = 300 end
  h = num(h, 56) if h <= 0 then h = 56 end
  local f = TF.fields[name]
  if f and f.owner == o then
    f.x = num(x, 0) f.y = -num(y, 0) f.w = w f.h = h
    f.hint = tostring(hint or '')
    if setter then f.setter = setter end
  else
    if f and TF.focus == f then TF.setFocus(nil) end
    f = {
      name = name, owner = o, x = num(x, 0), y = -num(y, 0), w = w, h = h,
      text = '', hint = tostring(hint or ''), label = '',
      tc = {0.13, 0.13, 0.13, 1}, bg = {1, 1, 1, 1}, transparent = false,
      bc = {0.53, 0.53, 0.53, 1}, bcf = {0.2, 0.6, 1, 1}, bw = 2, radius = 12,
      hc = {0.6, 0.6, 0.6, 1}, lc = nil, size = 0, alpha = 1,
      mode = 0, maxlen = 0, visible = true, focused = false,
      submitted = false, okBtn = false, blink = 0,
    }
    f.setter = setter
    TF.fields[name] = f
    TF.sync(f)
  end
  TF.install()
  TF.hook(o)
end

function TF.input(o)
  local down, mx, my = false, 0, 0
  local ok, d = pcall(love.mouse.isDown, 1)
  if ok and d then
    down = true
    mx, my = love.mouse.getPosition()
  elseif love.touch and love.touch.getTouches then
    local ts = love.touch.getTouches()
    if ts and ts[1] then
      down = true
      mx, my = love.touch.getPosition(ts[1])
    end
  end
  local was = o._tfDown
  o._tfDown = down
  if not (down and not was) then return end
  local wx, wy = love.graphics.inverseTransformPoint(mx, my)
  local hit
  for _, f in pairs(TF.fields) do
    if f.owner == o and f.visible then
      if wx >= f.x - f.w / 2 and wx <= f.x + f.w / 2
        and wy >= f.y - f.h / 2 and wy <= f.y + f.h / 2 then
        hit = f
      end
    end
  end
  if hit then
    if hit.okBtn and wx > hit.x + hit.w / 2 - hit.h then
      TF.submit(hit)
    else
      TF.setFocus(hit)
    end
  elseif TF.focus and TF.focus.owner == o then
    TF.setFocus(nil)
  end
end

function TF.drawOne(f)
  local g = love.graphics
  local a = f.alpha
  local x0, y0 = f.x - f.w / 2, f.y - f.h / 2
  local rr = math.min(f.radius, f.h / 2)
  if not f.transparent then
    g.setColor(f.bg[1], f.bg[2], f.bg[3], f.bg[4] * a)
    g.rectangle('fill', x0, y0, f.w, f.h, rr, rr)
  end
  if f.bw > 0 then
    local c = f.focused and f.bcf or f.bc
    g.setColor(c[1], c[2], c[3], c[4] * a)
    g.setLineWidth(f.bw)
    g.rectangle('line', x0, y0, f.w, f.h, rr, rr)
  end
  local size = f.size > 0 and f.size or f.h * 0.45
  local font = TF.font(size)
  g.setFont(font)
  local pad = math.max(6, f.h * 0.2)
  local avail = f.w - pad * 2 - (f.okBtn and f.h or 0) - 2
  local shown = f.mode == 2 and string.rep('*', chars(f.text)) or f.text
  local isHint = false
  if shown == '' and not f.focused then shown = f.hint isHint = true end
  if f.name == '?debug' then
    shown = TF.debug() .. (TF.lastError and (' err:' .. TF.lastError) or '')
    isHint = false
  end
  while shown ~= '' and font:getWidth(shown) > avail do
    if isHint then shown = dropLast(shown) else shown = dropFirst(shown) end
  end
  local th = font:getHeight()
  local tx, ty = math.floor(x0 + pad), math.floor(y0 + (f.h - th) / 2)
  local c = isHint and f.hc or f.tc
  g.setColor(c[1], c[2], c[3], c[4] * a)
  g.print(shown, tx, ty)
  if f.focused and math.floor((love.timer.getTime() - f.blink) * 2) % 2 == 0 then
    local cx = tx + font:getWidth(shown) + 1
    g.setLineWidth(2)
    g.line(cx, ty, cx, ty + th)
  end
  if f.label ~= '' then
    local lf = TF.font(math.max(10, size * 0.8))
    g.setFont(lf)
    local _, lines = lf:getWrap(f.label, f.w)
    local lh = lf:getHeight() * math.max(1, #lines)
    local lc = f.lc or f.tc
    g.setColor(lc[1], lc[2], lc[3], lc[4] * a)
    g.printf(f.label, x0, y0 - lh - 4, f.w, 'left')
  end
  if f.okBtn then
    local bs = f.h - 8
    local bx, by = x0 + f.w - f.h + 4, y0 + 4
    local bc = f.bcf
    g.setColor(bc[1], bc[2], bc[3], a)
    g.rectangle('fill', bx, by, bs, bs, rr / 2, rr / 2)
    g.setFont(font)
    g.setColor(1, 1, 1, a)
    g.printf('OK', bx, by + (bs - font:getHeight()) / 2, bs, 'center')
  end
end

function TF.frame(o)
  TF.frameNo = TF.frameNo + 1
  if TF.frameNo % 30 == 1 then TF.install() end
  pcall(TF.input, o)
  local g = love.graphics
  local pf = g.getFont()
  for _, f in pairs(TF.fields) do
    if f.owner == o and f.visible then
      local ok, err = pcall(TF.drawOne, f)
      if not ok then TF.lastError = tostring(err) end
    end
  end
  g.setColor(1, 1, 1, 1)
  g.setLineWidth(1)
  if pf then g.setFont(pf) end
end

function TF.ask(o, q, name, x, y)
  name = tostring(name)
  if name == '' then name = 'ask' end
  local f = TF.fields[name]
  local created = false
  if not f or f.owner ~= o then
    TF.create(o, name, x, y, 0, 0, '')
    f = TF.fields[name]
    created = true
  end
  local pv, pl, po = f.visible, f.label, f.okBtn
  f.label = tostring(q) f.okBtn = true f.visible = true
  f.text = '' f.submitted = false
  TF.sync(f)
  TF.setFocus(f)
  if canWait() then
    while not f.submitted and TF.fields[name] == f do coroutine.yield() end
  end
  local res = f.text
  if created then TF.remove(name)
  else f.visible = pv f.label = pl f.okBtn = po end
  return res
end

function TF.wait(name)
  local f = F(name)
  if not f then return '' end
  f.submitted = false
  if canWait() then
    while not f.submitted and TF.fields[tostring(name)] == f do coroutine.yield() end
  end
  return f.text
end

function TF.remove(name)
  local f = F(name)
  if not f then return end
  if TF.focus == f then TF.setFocus(nil) end
  TF.fields[tostring(name)] = nil
end
function TF.set(name, t)
  local f = F(name) if not f then return end
  t = tostring(t)
  while f.maxlen > 0 and chars(t) > f.maxlen do t = dropLast(t) end
  f.text = t f.submitted = false
  TF.sync(f)
end
function TF.clear(name) TF.set(name, '') end
function TF.text(name) local f = F(name) return f and f.text or '' end
function TF.num(name)
  local f = F(name) if not f then return 0 end
  return tonumber((f.text:gsub(',', '.'))) or 0
end
function TF.len(name) local f = F(name) return f and chars(f.text) or 0 end
function TF.isFocus(name) local f = F(name) return (f and f.focused) and 1 or 0 end
function TF.entered(name) local f = F(name) return (f and f.submitted) and 1 or 0 end
function TF.debug()
  local d = TF.dbg
  return 'ti:' .. d.ti .. ' hi:' .. d.hi .. ' oc:' .. d.oc .. ' kp:' .. d.kp .. ' hk:' .. d.hk .. ' ock:' .. d.ock
end
function TF.exists(name) return F(name) and 1 or 0 end
function TF.focusSet(name, v)
  local f = F(name) if not f then return end
  if num(v, 0) ~= 0 then TF.setFocus(f) elseif TF.focus == f then TF.setFocus(nil) end
end
function TF.show(name, v)
  local f = F(name) if not f then return end
  f.visible = num(v, 1) ~= 0
  if not f.visible and TF.focus == f then TF.setFocus(nil) end
end
function TF.move(name, x, y)
  local f = F(name) if not f then return end
  f.x = num(x, 0) f.y = -num(y, 0)
end
function TF.style(name, tc, bg, tr)
  local f = F(name) if not f then return end
  f.tc = hex(tc, f.tc) f.bg = hex(bg, f.bg)
  local t = tonumber(tr)
  if t ~= nil then f.transparent = t ~= 0 end
end
function TF.border(name, bc, bcf, bw, r)
  local f = F(name) if not f then return end
  f.bc = hex(bc, f.bc) f.bcf = hex(bcf, f.bcf)
  f.bw = math.max(0, num(bw, f.bw)) f.radius = math.max(0, num(r, f.radius))
end
function TF.fontSize(name, s)
  local f = F(name) if not f then return end
  f.size = math.max(0, num(s, 0))
end
function TF.hintSet(name, h, c)
  local f = F(name) if not f then return end
  f.hint = tostring(h) f.hc = hex(c, f.hc)
end
function TF.labelSet(name, t, c)
  local f = F(name) if not f then return end
  f.label = tostring(t) f.lc = hex(c, nil)
end
function TF.alphaSet(name, a)
  local f = F(name) if not f then return end
  f.alpha = math.max(0, math.min(1, num(a, 1)))
end
function TF.modeSet(name, m, n)
  local f = F(name) if not f then return end
  f.mode = math.floor(num(m, 0)) f.maxlen = math.max(0, math.floor(num(n, 0)))
end
end
]==]

return {
  id = 'text_fields_kit',
  name = 'Текстовые поля',
  author = 'Claude',
  icon = 'icon.png',
  version = '1.0',
  onInit = function(plugin)
    local COL = {0.1, 0.6, 0.7, 1}
    local cat = newCategory('Текстовые поля', { color = COL })
    local sField = cat:addCategory('Поле', { color = COL })
    local sDesign = cat:addCategory('Дизайн', { color = COL })

    local function T(label, default) return { kind = 'text', label = label, default = default } end
    local function V(label) return { kind = 'variables', name = label, label = label } end

    local function add(sub, id, text, fields, build, kind)
      local rows = {}
      for i, fld in ipairs(fields) do rows[i] = { fld } end
      sub:addBlock({ id = id, text = text, type = kind or 'block', color = COL, params = rows,
        generateCode = function(ctx)
          local f = {}
          for i = 1, #fields do f[i] = ctx.formula(i) end
          if kind == 'value' then return build(f) end
          ctx.add(ENGINE)
          ctx.add(build(f))
          return ctx.getCode()
        end })
    end
    local function call(fn, n)
      return function(f)
        local a = {}
        for i = 1, n do a[i] = f[i] end
        return '_G.TF.' .. fn .. '(' .. table.concat(a, ', ') .. ')'
      end
    end

    -- Поле
    add(sField, 'tf_create', 'Создать текстовое поле',
      { T('имя поля', 'поле'), T('X', '0'), T('Y', '0'), T('ширина', '300'), T('высота', '56'), T('подсказка', 'Введите текст'), V('ответ в переменную') },
      function(f)
        return '_G.TF.create(object, ' .. table.concat(f, ', ', 1, 6) .. ', function(v) ' .. f[7] .. ' = v end)'
      end)
    add(sField, 'tf_ask', 'Спросить и сохранить ответ',
      { T('вопрос', 'Как тебя зовут?'), V('ответ в переменную'), T('имя поля', 'ask'), T('X (если поля нет)', '0'), T('Y (если поля нет)', '0') },
      function(f) return f[2] .. ' = _G.TF.ask(object, ' .. f[1] .. ', ' .. f[3] .. ', ' .. f[4] .. ', ' .. f[5] .. ')' end)
    add(sField, 'tf_wait', 'Ждать Enter и сохранить',
      { T('имя поля', 'поле'), V('в переменную') },
      function(f) return f[2] .. ' = _G.TF.wait(' .. f[1] .. ')' end)
    add(sField, 'tf_save', 'Сохранить текст в переменную',
      { T('имя поля', 'поле'), V('в переменную') },
      function(f) return f[2] .. ' = _G.TF.text(' .. f[1] .. ')' end)
    add(sField, 'tf_set', 'Поставить текст в поле',
      { T('имя поля', 'поле'), T('текст', '') }, call('set', 2))
    add(sField, 'tf_clear', 'Очистить поле', { T('имя поля', 'поле') }, call('clear', 1))
    add(sField, 'tf_focus', 'Фокус (1 = клавиатура, 0 = убрать)',
      { T('имя поля', 'поле'), T('1/0', '1') }, call('focusSet', 2))
    add(sField, 'tf_show', 'Показать (1) / скрыть (0)',
      { T('имя поля', 'поле'), T('1/0', '1') }, call('show', 2))
    add(sField, 'tf_move', 'Переместить поле',
      { T('имя поля', 'поле'), T('X', '0'), T('Y', '0') }, call('move', 3))
    add(sField, 'tf_remove', 'Удалить поле', { T('имя поля', 'поле') }, call('remove', 1))

    -- Дизайн
    add(sDesign, 'tf_style', 'Цвета поля',
      { T('имя поля', 'поле'), T('цвет текста', '#222222'), T('цвет фона', '#ffffff'), T('прозрачный фон 1/0', '0') },
      call('style', 4))
    add(sDesign, 'tf_border', 'Рамка поля',
      { T('имя поля', 'поле'), T('цвет рамки', '#888888'), T('цвет в фокусе', '#3399ff'), T('толщина', '2'), T('скругление', '12') },
      call('border', 5))
    add(sDesign, 'tf_font', 'Размер текста',
      { T('имя поля', 'поле'), T('размер (0 = авто)', '0') }, call('fontSize', 2))
    add(sDesign, 'tf_hint', 'Подсказка в пустом поле',
      { T('имя поля', 'поле'), T('подсказка', 'Введите текст'), T('цвет подсказки', '#999999') }, call('hintSet', 3))
    add(sDesign, 'tf_label', 'Подпись над полем',
      { T('имя поля', 'поле'), T('подпись', 'Имя'), T('цвет (пусто = как текст)', '') }, call('labelSet', 3))
    add(sDesign, 'tf_alpha', 'Прозрачность поля',
      { T('имя поля', 'поле'), T('0..1', '1') }, call('alphaSet', 2))
    add(sDesign, 'tf_mode', 'Режим ввода',
      { T('имя поля', 'поле'), T('0 текст, 1 числа, 2 пароль', '0'), T('макс. длина (0 = любая)', '0') }, call('modeSet', 3))
  end
}
