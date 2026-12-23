-- CUBE OF KNOWLEDGE
local SET = {DETAIL = 1, MAX_BLOCKS = 450, MAX_NPCS = 14}   -- raise these when it runs well
local D = @DATA@
local N = @N@
local T = {
@INPUTS@
}
local F
local msg, tick, step, at, touched = "", 0, 0, 0
local function say(s) msg = s pcall(function() print("[cube] " .. s) end) end
local function try(f) local ok, v = pcall(f) if ok then return v end end
local A = "@ALPHABET@"
local V = {}
for i = 1, 85 do V[A:byte(i)] = i - 1 end
local floor, char = math.floor, string.char

local function decode(list)                      -- text to bytes
  local o, v, c = {}, 0, 0
  for _, s in ipairs(list) do
    for i = 1, #s do
      local d = V[s:byte(i)]
      if d then
        v, c = v * 85 + d, c + 1
        if c == 5 then
          o[#o + 1] = floor(v / 16777216) % 256
          o[#o + 1] = floor(v / 65536) % 256
          o[#o + 1] = floor(v / 256) % 256
          o[#o + 1] = v % 256
          v, c = 0, 0
        end
      end
    end
  end
  return o
end
local function unpackAll(b, rest)                -- LZMA (lc 3, lp 0, pb 0), a little per tick
  local p, range, code = 6, 4294967295, 0
  for i = 2, 5 do code = code * 256 + b[i] end
  local function norm()
    if range < 16777216 then range = range * 256 code = code * 256 + (b[p] or 0) p = p + 1 end
  end
  local function bit(t, i)
    local v = t[i] or 1024
    local bound = floor(range / 2048) * v
    if code < bound then
      range = bound
      t[i] = v + floor((2048 - v) / 32)
      norm()
      return 0
    end
    range, code = range - bound, code - bound
    t[i] = v - floor(v / 32)
    norm()
    return 1
  end
  local function tree(t, at, n)
    local m = 1
    for _ = 1, n do m = m * 2 + bit(t, at + m) end
    return m - 2 ^ n
  end
  local function back(t, at, n)
    local m, v = 1, 0
    for i = 0, n - 1 do
      local q = bit(t, at + m)
      m = m * 2 + q
      v = v + q * 2 ^ i
    end
    return v
  end
  local function len(t)
    if bit(t, 0) == 0 then return 2 + tree(t, 100, 3) end
    if bit(t, 1) == 0 then return 10 + tree(t, 200, 3) end
    return 18 + tree(t, 300, 8)
  end
  local lit, slot, spec, align, L1, L2, S = {}, {}, {}, {}, {}, {}, {}
  local st, r0, r1, r2, r3 = 0, 0, 0, 0, 0
  local o, n, mark, sum = {}, 0, 0, 0
  local function out(v)
    n = n + 1
    o[n] = v
    sum = (sum * 31 + v) % 1000003
  end
  while n < @SIZE@ do
    if bit(S, st) == 0 then
      local at, m = floor((o[n] or 0) / 32) * 768, 1
      if st >= 7 then
        local mb = o[n - r0]
        while m < 256 do
          mb = mb * 2
          local h = floor(mb / 256) % 2
          local q = bit(lit, at + (1 + h) * 256 + m)
          m = m * 2 + q
          if q ~= h then break end
        end
      end
      while m < 256 do m = m * 2 + bit(lit, at + m) end
      out(m - 256)
      st = st < 4 and 0 or st < 10 and st - 3 or st - 6
    else
      local l
      if bit(S, 20 + st) == 0 then
        r3, r2, r1 = r2, r1, r0
        l = len(L1)
        st = st < 7 and 7 or 10
        local sl = tree(slot, (l < 6 and l - 2 or 3) * 64, 6)
        if sl < 4 then r0 = sl
        else
          local e = floor(sl / 2) - 1
          r0 = (2 + sl % 2) * 2 ^ e
          if sl < 14 then r0 = r0 + back(spec, sl * 64, e)
          else
            local v = 0
            for _ = 1, e - 4 do
              range = floor(range / 2)
              if code >= range then code = code - range v = v * 2 + 1 else v = v * 2 end
              norm()
            end
            r0 = r0 + v * 16 + back(align, 0, 4)
          end
        end
      else
        if bit(S, 40 + st) == 0 then
          if bit(S, 60 + st) == 0 then l = 1 end
        else
          local d
          if bit(S, 80 + st) == 0 then d = r1
          else
            if bit(S, 100 + st) == 0 then d = r2 else d = r3 r3 = r2 end
            r2 = r1
          end
          r1, r0 = r0, d
        end
        if l then st = st < 7 and 9 or 11 else l = len(L2) st = st < 7 and 8 or 11 end
      end
      if r0 >= n then error("damaged") end
      for _ = 1, l do out(o[n - r0]) end
    end
    if n - mark > 3000 then mark = n rest(n) end
  end
  if sum ~= @SUM@ or n ~= @SIZE@ then error("damaged") end
  for i = 1, n do o[i] = char(o[i]) end
  return table.concat(o)
end
local function via(f)                            -- always the current table of the game
  return try(function() return setmetatable({}, {__index = function(_, k) return f()[k] end}) end) or f()
end
local function start(code)
  local ld = try(function() return loadstring end) or try(function() return load end)
  if not ld then error("this chip has no load function") end
  local f, e = ld(code)
  if not f then error(e) end
  local function g(q) return try(q) end
  F = f(via(function() return inputs end), via(function() return outputs end), g(function() return spawn end), g(function() return world end),
    g(function() return camera end), g(function() return env end), g(function() return chip end), g(function() return variables end),
    g(function() return entity end), g(function() return Entity end), g(function() return print end), g(function() return os end), SET)
end
local job
local function load1()
  local parts = {}
  if D then parts = {D} else for i = 1, N do
    local s = try(T[i])
    local k = type(s) == "string" and s:match("^#(%d+) ")
    if not k then say("waiting for part " .. i .. " of " .. N) return end
    if tonumber(k) ~= i then say("p" .. i .. " is wired to part " .. k) return end
    parts[i] = s:gsub("^#%d+ ", "", 1)
  end end
  say("unpacking")
  local function work(rest)
    local code = unpackAll(decode(parts), rest)
    say("starting")
    rest(#code)
    start(code)
    if F.OnInit then F.OnInit() end
    say("unpacked")
  end
  local cr = try(function() return coroutine end)
  if cr then
    local c = cr.create(function() work(function(n) msg = "unpacking " .. floor(n / @SIZE@ * 100) .. "%" cr.yield() end) end)
    job = function() local ok, e = cr.resume(c) if not ok then error(e) end return cr.status(c) == "dead" end
  else job = function() work(function() end) return true end end
end
function OnTick()
  tick = tick + 1
  if F and step == 2 then
    F.OnTick()
    if touched and tick > at + 12 then touched = nil F.OnActivated() end
    return
  end
  local ok, e = pcall(function()
    if step == 0 and tick % 20 == 5 then load1() if job then step = 1 end
    elseif step == 1 and job() then step, at = 2, tick end
  end)
  if not ok then
    step = 3
    e = tostring(e)
    say(e:find("damaged") and "ERROR: a piece is missing, cut off or in the wrong order. Paste them again, 1 to @PIECES@." or "ERROR " .. e)
  end
  outputs.string.status = msg
end
function OnActivated() if step == 2 and tick > at + 12 then F.OnActivated() elseif tick > 10 then touched = true end end        -- remembered while unpacking
function OnDeactivated() if step == 2 then F.OnDeactivated() end end
function OnSpawned(id, list) if F then F.OnSpawned(id, list) end end
function OnDestroy() if step == 2 then F.OnDestroy() end end
@SOCKETS@
