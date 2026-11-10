-- Monitors ------------------------------------------------------------------
-- Win+P writes ~/.config/win11-hypr/projection (pc | duplicate | extend | second)
-- and reloads; this file turns that mode into monitor rules.
-- Output names come from /sys/class/drm, so no hyprctl is needed at config time.

local cfg = (os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")) .. "/win11-hypr"

local function read_mode()
  local f = io.open(cfg .. "/projection", "r")
  if not f then return "extend" end
  local m = (f:read("*l") or ""):gsub("%s+", "")
  f:close()
  if m == "pc" or m == "duplicate" or m == "second" then return m end
  return "extend"
end

local function connected_outputs()
  local list = {}
  local p = io.popen([[for d in /sys/class/drm/card*-*; do
    [ "$(cat "$d/status" 2>/dev/null)" = connected ] && basename "$d"
  done]])
  if not p then return list end
  for line in p:lines() do
    local name = line:match("^card%d+%-(.+)$")
    if name then list[#list + 1] = name end
  end
  p:close()
  return list
end

local function is_internal(n)
  return n:match("^eDP") or n:match("^LVDS") or n:match("^DSI")
end

-- A wrong field name must never take the whole config down.
local function mon(t)
  local ok, err = pcall(hl.monitor, t)
  if not ok then print("win11-hypr monitors: skipped (" .. tostring(err) .. ")") end
end

local internal, external = nil, {}
for _, n in ipairs(connected_outputs()) do
  if is_internal(n) then internal = internal or n else external[#external + 1] = n end
end

local mode = read_mode()
-- Safety net: with no second display attached, always light up the laptop panel.
if #external == 0 or not internal then mode = "extend" end

if mode == "pc" then
  -- PC screen only
  mon({ output = internal, mode = "preferred", position = "0x0", scale = "1" })
  for _, n in ipairs(external) do mon({ output = n, disabled = true }) end

elseif mode == "second" then
  -- Second screen only
  mon({ output = internal, disabled = true })
  mon({ output = external[1], mode = "preferred", position = "0x0", scale = "1" })
  for i = 2, #external do
    mon({ output = external[i], mode = "preferred", position = "auto", scale = "1" })
  end

elseif mode == "duplicate" then
  mon({ output = internal, mode = "preferred", position = "0x0", scale = "1" })
  for _, n in ipairs(external) do
    mon({ output = n, mode = "preferred", position = "auto", scale = "1", mirror = internal })
  end

else
  -- Extend (default). Put your own per-display layout here if you want one.
  mon({ output = "", mode = "preferred", position = "auto", scale = "1" })
  -- mon({ output = "DP-1",     mode = "2560x1440@144", position = "0x0",    scale = 1 })
  -- mon({ output = "HDMI-A-1", mode = "1920x1080@60",  position = "2560x0", scale = 1 })
end
