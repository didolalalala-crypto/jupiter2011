-- CUBE OF KNOWLEDGE - main chip. Wire part 1..@N@ to p1..p@N@, a square block to block.
local SET = {DETAIL = 1, MAX_BLOCKS = 450, MAX_NPCS = 14}   -- raise these when it runs well
local N = @N@
local T = {
@INPUTS@
}
local F
local msg, tick, step = "", 0, 0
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
local function unpackAll(b, rest)                -- inflate, a little per tick
  local p, bit, cnt, o, n = 1, 0, 0, {}, 0
  local function bits(k)
    while cnt < k do bit = bit + b[p] * 2 ^ cnt p = p + 1 cnt = cnt + 8 end
    local r = bit % 2 ^ k
    bit = floor(bit / 2 ^ k)
    cnt = cnt - k
    return r
  end
  local function tree(l, m)
    local cn, nx, t, c = {}, {}, {}, 0
    for i = 0, 15 do cn[i] = 0 end
    for i = 0, m - 1 do cn[l[i] or 0] = cn[l[i] or 0] + 1 end
    cn[0] = 0
    for i = 1, 15 do c = (c + cn[i - 1]) * 2 nx[i] = c end
    for i = 0, m - 1 do
      local q = l[i] or 0
      if q > 0 then t[q * 65536 + nx[q]] = i nx[q] = nx[q] + 1 end
    end
    return t
  end
  local function sym(t)
    local c, q = 0, 0
    while true do
      c = c * 2 + bits(1)
      q = q + 1
      local s = t[q * 65536 + c]
      if s then return s end
      if q > 15 then error("part damaged") end
    end
  end
  local ORD = {16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15}
  local last, mark = 0, 0
  while last == 0 do
    last = bits(1)
    if bits(2) ~= 2 then error("part damaged") end
    local hl, hd, hc = bits(5) + 257, bits(5) + 1, bits(4) + 4
    local cl, l, i = {}, {}, 0
    for q = 1, hc do cl[ORD[q]] = bits(3) end
    local ct = tree(cl, 19)
    while i < hl + hd do
      local s = sym(ct)
      if s < 16 then l[i] = s i = i + 1
      else
        local v, r = 0, 0
        if s == 16 then v, r = l[i - 1], bits(2) + 3 elseif s == 17 then r = bits(3) + 3 else r = bits(7) + 11 end
        for _ = 1, r do l[i] = v i = i + 1 end
      end
    end
    local d = {}
    for q = 0, hd - 1 do d[q] = l[hl + q] end
    local lt, dt = tree(l, hl), tree(d, hd)
    while true do
      local s = sym(lt)
      if s < 256 then n = n + 1 o[n] = char(s)
      elseif s == 256 then break
      else
        local len, dist
        s = s - 257
        if s < 8 then len = s + 3 elseif s == 28 then len = 258
        else local e = floor(s / 4) - 1 len = (4 + s % 4) * 2 ^ e + 3 + bits(e) end
        s = sym(dt)
        if s < 4 then dist = s + 1 else local e = floor(s / 2) - 1 dist = (2 + s % 2) * 2 ^ e + 1 + bits(e) end
        for _ = 1, len do n = n + 1 o[n] = o[n - dist] end
      end
      if n - mark > 6000 then mark = n rest(n) end
    end
  end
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
    g(function() return Entity end), g(function() return print end), g(function() return os end), SET)
end
local job
local function load1()
  local parts = {}
  for i = 1, N do
    local s = try(T[i])
    local k = type(s) == "string" and s:match("^#(%d+) ")
    if not k then say("waiting for part " .. i .. " of " .. N) return end
    if tonumber(k) ~= i then say("p" .. i .. " is wired to part " .. k) return end
    parts[i] = s:gsub("^#%d+ ", "", 1)
  end
  say("all parts found, unpacking")
  local function work(rest)
    local code = unpackAll(decode(parts), rest)
    if #code ~= @SIZE@ then error("wrong size " .. #code .. ", copy the parts again") end
    say("starting")
    rest(#code)
    start(code)
    if F.OnInit then F.OnInit() end
    say("ready: activate the chip or touch the cube")
  end
  local cr = try(function() return coroutine end)
  if cr then
    local c = cr.create(function() work(function(n) msg = "unpacking " .. floor(n / @SIZE@ * 100) .. "%" cr.yield() end) end)
    job = function() local ok, e = cr.resume(c) if not ok then error(e) end return cr.status(c) == "dead" end
  else job = function() work(function() end) return true end end
end
function OnTick()
  tick = tick + 1
  if F and step == 2 then F.OnTick() return end
  local ok, e = pcall(function()
    if step == 0 and tick % 20 == 5 then load1() if job then step = 1 end
    elseif step == 1 and job() then step = 2 end
  end)
  if not ok then step = 3 say("ERROR " .. tostring(e)) end
  outputs.string.status = msg
end
function OnActivated() if step == 2 then F.OnActivated() end end
function OnDeactivated() if step == 2 then F.OnDeactivated() end end
function OnSpawned(id, list) if F then F.OnSpawned(id, list) end end
function OnDestroy() if step == 2 then F.OnDestroy() end end
@SOCKETS@
