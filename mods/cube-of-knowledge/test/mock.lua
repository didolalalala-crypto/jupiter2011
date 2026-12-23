-- A small test scene that stands in for the game. It is NOT the real game: it only
-- checks the mod's logic. Profiles imitate how much of the API exists.
local Mock = {}
local unpack = unpack or table.unpack

function Mock.new(opt)
  local M = {ents = {}, n = 0, time = 0, dt = opt.dt or 1 / 20, log = {}, spawnq = {}, vars = opt.vars or {}, errs = {}, calls = 0, invalid = 0}
  local full = opt.profile == "full"
  local function ground(x) return opt.hills and math.sin(x / 9) * 0.8 or 0 end
  M.ground = ground
  local meta = {}
  local function obj(id) return setmetatable({__id = id}, meta) end
  local function raw(o) local r = M.ents[o.__id] if not r then M.invalid = M.invalid + 1 error("entity destroyed") end return r end
  local E = {}
  function E:isValid() return M.ents[self.__id] ~= nil end
  function E:getPosition() local r = raw(self) return r.x, r.y end
  function E:setPosition(x, y) assert(x == x and y == y and type(x) == "number" and type(y) == "number", "NaN pos") local r = raw(self) r.x, r.y = x, y end
  function E:setVelocity(x, y) assert(x == x and y == y, "NaN vel") local r = raw(self) r.vx, r.vy = x, y end
  function E:addForce(x, y) local r = raw(self) r.vx, r.vy = r.vx + x * M.dt, r.vy + y * M.dt end
  function E:setColor(r, g, b, a) assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "color") raw(self).c = {r, g, b, a or 1} end
  function E:freeze(b) raw(self).frozen = b end
  function E:freezeRotation(b) end
  function E:setCollisionEnabled(b) raw(self).col = b end
  function E:getName() return raw(self).name end
  function E:getRoot() return raw(self).root and obj(raw(self).root) or self end
  function E:getParent() return raw(self).root and obj(raw(self).root) or nil end
  function E:getChildren() local t = {} for _, k in ipairs(raw(self).kids or {}) do t[#t + 1] = obj(k) end return t end
  if full then
    function E:getId() return self.__id end
    function E:getVelocity() local r = raw(self) return r.vx, r.vy end
    function E:setRotation(a) raw(self).rot = a end
    function E:setSortingOrder(z) raw(self).z = z end
    function E:setScale(x, y) local r = raw(self) r.sx, r.sy = x, y end
    function E:getHealth() return raw(self).hp end
    function E:setHealth(h) raw(self).hp = h end
    function E:isAlive() local h = raw(self).hp return h ~= nil and h > 0 end
    function E:destroy() local r = raw(self) for _, k in ipairs(r.kids or {}) do M.ents[k] = nil end M.ents[self.__id] = nil end
  end
  for _, k in ipairs(opt.without or {}) do E[k] = nil end      -- imitate a missing function
  meta.__index = E
  meta.__eq = function(a, b) return a.__id == b.__id end

  local function add(t) M.n = M.n + 1 t.id = M.n t.vx, t.vy = 0, 0 t.c = t.c or {1, 1, 1, 1} t.col = true M.ents[M.n] = t return M.n end
  local LIMBS = {{"head", 0, 0.75}, {"arm", -0.25, 0.2}, {"arm", 0.25, 0.2}, {"leg", -0.12, -0.6}, {"leg", 0.12, -0.6}}
  function M.make(name, x, y)
    if name == "human" then
      local id = add({name = "human_body", x = x, y = y, rest = 0.95, hp = 100, human = true, kids = {}})
      for _, l in ipairs(LIMBS) do
        local k = add({name = "human_" .. l[1], x = x + l[2], y = y + l[3], rest = 0.95 + l[3], root = id, ox = l[2], oy = l[3], limb = l[1]})
        table.insert(M.ents[id].kids, k)
      end
      return id
    end
    return add({name = name, x = x, y = y, rest = 0.5})
  end
  local valid = {human = true}
  if full then valid.brick = true valid.sword = true valid.hammer = true end
  for _, k in ipairs(opt.names or {}) do valid[k] = true end
  local rid = 0
  local function request(f) rid = rid + 1 M.spawnq[#M.spawnq + 1] = {rid, f, M.time + 0.1} return rid end
  local spawn = {
    create = function(name, x, y)
      assert(type(name) == "string" and type(x) == "number" and type(y) == "number")
      return request(function() if valid[name] then M.spawned = (M.spawned or 0) + 1 return {obj(M.make(name, x, y))} end end)
    end,
    clone = function(src, x, y)
      local id = type(src) == "number" and src or src.__id
      return request(function() local s = M.ents[id] if s then return {obj(M.make(s.name, x, y))} end end)
    end,
  }
  local env = {
    Entity = function(id) return obj(id) end, spawn = spawn,
    print = function(s) M.log[#M.log + 1] = {M.time, tostring(s)} if tostring(s):find("cube error", 1, true) then M.errs[#M.errs + 1] = s end if opt.echo then print(("%6.0f "):format(M.time) .. tostring(s)) end end,
    inputs = {num = {}, int = {}, string = {}, vec = {}, color = {}, entity = {}, array_entity = {}},
    outputs = {num = {}, string = {}},
    math = math, string = string, table = table, pairs = pairs, ipairs = ipairs, type = type, tostring = tostring,
    tonumber = tonumber, pcall = pcall, error = error, select = select, next = next,
  }
  if full then
    env.os = {time = function() return math.floor(M.time) + 1000 + (opt.seed or 0) * 7919 end}
    env.world = {getEntities = function() local t = {} for id in pairs(M.ents) do t[#t + 1] = id end return t end}
    env.variables = {set = function(k, v) M.vars[k] = v end, get = function(k) return M.vars[k] end}
    env.camera = {getPosition = function() return M.camx or 0, 5 end, getOrthographicSize = function() return 9 end}
    env.env = {getDeltaTime = function() return M.dt end}
  end
  M.env, M.obj = env, obj
  function M.load(path)
    local f
    if setfenv then f = assert(loadfile(path)) setfenv(f, env) else f = assert(loadfile(path, "t", env)) end
    f()
    if env.OnInit then env.OnInit() end
  end
  function M.tick()
    M.time = M.time + M.dt
    for i = #M.spawnq, 1, -1 do
      local q = M.spawnq[i]
      if q[3] <= M.time then table.remove(M.spawnq, i) env.OnSpawned(q[1], q[2]()) end
    end
    env.OnTick()
    for _, e in pairs(M.ents) do
      if not e.frozen then
        local g = ground(e.x) + e.rest
        e.vy = e.vy - 9.8 * M.dt
        e.x, e.y = e.x + e.vx * M.dt, e.y + e.vy * M.dt
        if e.col ~= false or e.human or e.root then
          if e.y <= g then e.y = g if e.vy < 0 then e.vy = 0 end e.vx = e.vx * 0.8 end
        end
        local r = e.root and M.ents[e.root]
        if r then e.x = e.x + (r.x + e.ox - e.x) * 0.5 e.y = e.y + (r.y + e.oy - e.y) * 0.5 end
      end
    end
  end
  function M.run(sec) for _ = 1, math.floor(sec / M.dt) do M.tick() end end
  function M.count() local c = 0 for _ in pairs(M.ents) do c = c + 1 end return c end
  return M
end
return Mock
