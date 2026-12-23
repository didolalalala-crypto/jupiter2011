-- CUBE TEST: shows what this chip can do. Wire any block to block (optional).
local done, t = false, 0
local function get(f) local ok, v = pcall(f) if ok then return v end end
local function keys(v)
  local s, c = "", 0
  get(function() for k in pairs(v) do s = s .. " " .. tostring(k) c = c + 1 end end)
  return c > 0 and s or " (" .. type(v) .. ")"
end
function OnTick()
  t = t + 1
  if done or t < 20 then return end
  done = true
  local ld = get(function() return loadstring end) or get(function() return load end)
  local ok = ld and get(function() return ld("return 6 * 7")() end) == 42
  local s = "CUBE TEST 1\nload: " .. (ok and "YES" or "NO")
  local list = {{"spawn", get(function() return spawn end)}, {"world", get(function() return world end)}, {"camera", get(function() return camera end)},
    {"entity", get(function() return entity end)}, {"env", get(function() return env end)}, {"chip", get(function() return chip end)}, {"variables", get(function() return variables end)}}
  for _, m in ipairs(list) do s = s .. "\n" .. m[1] .. ":" .. keys(m[2]) end
  local e = get(function() return Entity(inputs.entity.block) end)
  local mt = e and get(function() return getmetatable(e) end)
  s = s .. "\nentity:" .. keys(e) .. " /" .. keys(mt and mt.__index)
  -- what a body looks like, what can be spawned
  local all = get(function() return entity.all() end)
  s = s .. "\nobjects: " .. (type(all) == "table" and "list of " .. #all or tostring(all))
  for _, nm in ipairs({"Human", "Melon", "human", "melon"}) do
    local id = get(function() return entity.find(nm) end)
    if id then
      local b = get(function() return Entity(id) end)
      local r = b and get(function() return b:getRoot() end)
      local top = r and (type(r) == "number" and get(function() return Entity(r) end) or r) or b
      local l = {}
      for _, c in ipairs(top and get(function() return top:getChildren() end) or {}) do
        l[#l + 1] = tostring(get(function() return (type(c) == "number" and Entity(c) or c):getName() end))
      end
      s = s .. "\n" .. nm .. ": id " .. tostring(id) .. ", root " .. tostring(r) .. ", parts " .. table.concat(l, " ")
      break
    end
  end
  local it = get(function() return spawn.getItems() end)
  local n = {}
  if type(it) == "table" then for i = 1, #it do n[i] = tostring(it[i]) end end
  s = s .. "\nitems " .. #n .. ": " .. table.concat(n, " ")
  outputs.string.info = s
  for l in s:gmatch("[^\n]+") do print(l) end
end
