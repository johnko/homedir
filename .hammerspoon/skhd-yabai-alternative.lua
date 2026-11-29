local sy = {}
sy.logger = hs.logger.new("sy")

sy.movetotopofscreen = function()
  local focusedWindow = hs.window.focusedWindow()
  local screen = focusedWindow:screen()
  local screenFrame = screen:frame()
  local windowFrame = focusedWindow:frame()
  local topY = (10 + screenFrame.y - windowFrame.y)
  -- sy.logger.ef("windowFrame y %d", topY)
  if topY < -190 then
    -- to top of screen
    focusedWindow:move(windowFrame:move(0, 186 + screenFrame.y - windowFrame.y), screen, true, 0)
  else
    -- to top of yabai obeying padding
    focusedWindow:move(windowFrame:move(0, 1893 + screenFrame.y - windowFrame.y), screen, true, 0)
  end
end

-- for _, screen in ipairs(hs.screen.allScreens()) do
--   if screen ~= nil then
--     sy.logger.ef("screen uuid %s", screen:getUUID())
--     sy.logger.ef("screen name %s", screen:name())
--     sy.logger.e("found")
--   end
-- end

-- Combine specific screens into one bounding box
sy.getMatchingScreensFrame = function()
  local totalFrame = nil
  for _, screen in ipairs(hs.screen.allScreens()) do
    local name = screen:name() or ""
    sy.logger.ef("screen uuid %s", screen:getUUID())
    sy.logger.ef("screen name %s", screen:name())
    if name:find("U32") or name:find("Smart") then
      sy.logger.e("found")
      local f = screen:frame()
      totalFrame = totalFrame and totalFrame:union(f) or f
    end
  end
  return totalFrame
end
sy.totalFrame = sy.getMatchingScreensFrame()

-- 68 columns wide, 18 rows tall for veritcal screen
sy.cols, sy.rows = 68, 18
sy.marginX, sy.marginY = 8, 8

sy.cellW = sy.totalFrame.w / sy.cols
sy.cellH = sy.totalFrame.h / sy.rows

sy.setFrame = function(cell)
  local win = hs.window.focusedWindow()
  if not win then return end
  if win then
    win:setFrame({
      x = sy.totalFrame.x + (cell.x * sy.cellW) + (sy.marginX / 2),
      y = sy.totalFrame.y + (cell.y * sy.cellH) + (sy.marginY / 2),
      w = (cell.w * sy.cellW) - sy.marginX,
      h = (cell.h * sy.cellH) - sy.marginY,
    })
  end
end

sy.setKeyBind = function(modifier, key, grid)
  hs.hotkey.bind(modifier, key, function()
    sy.setFrame(grid)
  end)
end

local cac = { "cmd", "alt", "ctrl" }
local cacs = { "cmd", "alt", "ctrl", "shift" }
local s = { "shift" }

hs.hotkey.bind({}, "f14", function()
  sy.movetotopofscreen()
end)
hs.hotkey.bind(cac, "r", function()
  sy.movetotopofscreen()
end)

sy.setKeyBind(cac,  "q", { x = 2,  y = 1, w = 32, h = 16 })
sy.setKeyBind(cac,  "e", { x = 34, y = 1, w = 32, h = 16 })

sy.setKeyBind(cacs, "q", { x = 2,  y = 1, w = 32, h = 8 })
sy.setKeyBind(cacs, "e", { x = 34, y = 1, w = 32, h = 8 })
sy.setKeyBind(cacs, "z", { x = 2,  y = 9, w = 32, h = 8 })
sy.setKeyBind(cacs, "x", { x = 34, y = 9, w = 32, h = 8 })

sy.setKeyBind(cacs, "up",    { x = 2,  y = 1, w = 64, h = 8 })
sy.setKeyBind(cacs, "g",     { x = 2,  y = 1, w = 64, h = 8 })
sy.setKeyBind(cacs, "down",  { x = 2,  y = 9, w = 64, h = 8 })
sy.setKeyBind(cacs, "n",     { x = 2,  y = 9, w = 64, h = 8 })
sy.setKeyBind(cacs, "left",  { x = 2,  y = 1, w = 32, h = 16 })
sy.setKeyBind(cacs, "right", { x = 34, y = 1, w = 32, h = 16 })

sy.setKeyBind(cac,  "5", { x = 2,  y = 1, w = 20, h = 16 })
sy.setKeyBind(cac,  "6", { x = 23, y = 1, w = 22, h = 16 })
sy.setKeyBind(cac,  "7", { x = 46, y = 1, w = 20, h = 16 })

sy.setKeyBind(cacs, "5", { x = 2,  y = 1, w = 20, h = 8 })
sy.setKeyBind(cacs, "6", { x = 23, y = 1, w = 22, h = 8 })
sy.setKeyBind(cacs, "7", { x = 46, y = 1, w = 20, h = 8 })

sy.setKeyBind(cacs, "t", { x = 2,  y = 9, w = 20, h = 8 })
sy.setKeyBind(s,  "f15", { x = 2,  y = 9, w = 20, h = 8 })
sy.setKeyBind(cacs, "u", { x = 23, y = 9, w = 22, h = 8 })
sy.setKeyBind(s,  "f17", { x = 23, y = 9, w = 22, h = 8 })
sy.setKeyBind(cacs, "i", { x = 46, y = 9, w = 20, h = 8 })
sy.setKeyBind(s,  "f18", { x = 46, y = 9, w = 20, h = 8 })

sy.setKeyBind(cacs, "j", { x = 2,  y = 1, w = 20, h = 11 })
sy.setKeyBind(cacs, "k", { x = 23, y = 1, w = 22, h = 11 })
sy.setKeyBind(cacs, "l", { x = 46, y = 1, w = 20, h = 11 })
sy.setKeyBind(cacs, "c", { x = 2,  y = 6, w = 20, h = 11 })
sy.setKeyBind(cacs, "v", { x = 23, y = 6, w = 22, h = 11 })
sy.setKeyBind(cacs, "b", { x = 46, y = 6, w = 20, h = 11 })

sy.setKeyBind(cac,  "h", { x = 23, y = 1, w = 22, h = 16 })
sy.setKeyBind(cacs, "h", { x = 2,  y = 1, w = 64, h = 16 })

sy.setKeyBind(cacs, "f", { x = 2,  y = 12, w = 20, h = 5 })
sy.setKeyBind(cacs, "m", { x = 23, y = 12, w = 22, h = 5 })
sy.setKeyBind(cacs, "p", { x = 46, y = 12, w = 20, h = 5 })
