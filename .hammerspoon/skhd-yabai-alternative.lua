local sy = {}
sy.hotkeys = {}

sy.clearKeyBinds = function()
  for _, hk in ipairs(sy.hotkeys) do
    hk:delete()
  end
  sy.hotkeys = {}
end

sy.bind = function(modifier, key, fn)
  local hk = hs.hotkey.bind(modifier, key, fn)
  table.insert(sy.hotkeys, hk)
end

local cac = { "cmd", "alt", "ctrl" }
local cacs = { "cmd", "alt", "ctrl", "shift" }
local s = { "shift" }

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

-- Move focused window to the first screen not matching
sy.moveToOtherScreen = function(fallback)
  local win = hs.window.focusedWindow()
  if not win then return end

  for _, screen in ipairs(hs.screen.allScreens()) do
    local name = screen:name() or ""
    if not name:find("U32") and not name:find("Smart") then
      win:setFrame(screen:frame())
      return
    end
  end

  sy.setFrame(fallback)
  return
end

-- for _, screen in ipairs(hs.screen.allScreens()) do
--   if screen ~= nil then
--     sy.logger.ef("screen uuid %s", screen:getUUID())
--     sy.logger.ef("screen name %s", screen:name())
--     sy.logger.e("found")
--   end
-- end

-- 23 columns wide for 1 screen
sy.cols = 23

-- 18 rows tall for veritcal screen
sy.rows = 18
sy.marginX, sy.marginY = 16, 8

-- Helper to trim only the menu bar from a screen
local function getUsableFrame(screen)
  local full = screen:fullFrame()
  local usable = screen:frame()
  local menuBarHeight = usable.y - full.y
  return hs.geometry.rect(full.x, full.y + menuBarHeight, full.w, full.h - menuBarHeight)
end

-- Combine specific screens into one bounding box, ignoring the Dock
sy.getMatchingScreensFrame = function()
  local totalFrame = nil
  local count = 0

  for _, screen in ipairs(hs.screen.allScreens()) do
    local name = screen:name() or ""
    sy.logger.ef("screen uuid %s", screen:getUUID())
    sy.logger.ef("screen name %s", screen:name())
    if name:find("U32") or name:find("Smart") then
      local f = getUsableFrame(screen)
      totalFrame = totalFrame and totalFrame:union(f) or f
      count = count + 1
    end
  end

  -- Fallback to primary screen if no matching displays are connected
  if not totalFrame then
    sy.logger.w("No matching screens found; falling back to primary screen")
    totalFrame = getUsableFrame(hs.screen.primaryScreen())
    count = 1
  end

  if count == 3 then
    -- 68 columns wide for 3 screens
    sy.cols = 68
  elseif count == 2 then
    -- 45 columns wide for 2 screens
    sy.cols = 45
  else
    sy.cols = 23
  end

  return totalFrame
end

sy.setKeyBind = function(modifier, key, grid)
  sy.bind(modifier, key, function()
    sy.setFrame(grid)
  end)
end

sy.setAllKeyBinds = function()
  sy.clearKeyBinds()

  local yBuffer = 1
  local xBuffer = 2
  local xHalf = (sy.cols / 2)
  local wFull = (sy.cols - 4)
  local wHalf = (wFull / 2)
  local yHalf = (sy.rows / 2)
  local hFull = (sy.rows - (yBuffer * 2))
  local hHalf = (hFull / 2)
  local yBottomThird = (hFull * 0.75)
  local hBottomThird = (hFull - yBottomThird + yBuffer)
  local hBottom2Thirds = (yBottomThird - yBuffer)
  local wThirdSide = (math.floor(wFull / 3) - 1)
  local wThirdMiddle = (math.floor(wFull / 3) + 1)
  local yTopTwoThird = (yBuffer + hBottomThird)
  local xMiddleThird = (math.floor(wFull / 3) + 2)
  local x2Thirds = (xMiddleThird * 2)

  sy.bind(cacs, "r", function()
    sy.movetotopofscreen()
  end)
  sy.bind(s, "f14", function()
    sy.movetotopofscreen()
  end)
  sy.bind(cacs, "`", function()
    sy.moveToOtherScreen()
  end)

  -- fullscreen
  sy.setKeyBind(cac,  "8", { x = 0, y = 0, w = sy.cols, h = sy.rows })

  -- bordered fullscreen
  sy.setKeyBind(cacs, "8", { x = xBuffer, y = yBuffer, w = wFull, h = hFull })

  sy.setKeyBind(cac,  "q", { x = xBuffer, y = yBuffer, w = wHalf, h = hFull })
  sy.setKeyBind(cac,  "e", { x = xHalf,   y = yBuffer, w = wHalf, h = hFull })

  sy.setKeyBind(cacs, "q", { x = xBuffer, y = yBuffer, w = wHalf, h = hHalf })
  sy.setKeyBind(cacs, "e", { x = xHalf,   y = yBuffer, w = wHalf, h = hHalf })
  sy.setKeyBind(cacs, "z", { x = xBuffer, y = yHalf,   w = wHalf, h = hHalf })
  sy.setKeyBind(cacs, "x", { x = xHalf,   y = yHalf,   w = wHalf, h = hHalf })

  sy.setKeyBind(cacs, "up",    { x = xBuffer, y = yBuffer, w = wFull, h = hHalf })
  sy.setKeyBind(cacs, "g",     { x = xBuffer, y = yBuffer, w = wFull, h = hHalf })
  sy.setKeyBind(cacs, "down",  { x = xBuffer, y = yHalf,   w = wFull, h = hHalf })
  sy.setKeyBind(cacs, "n",     { x = xBuffer, y = yHalf,   w = wFull, h = hHalf })
  sy.setKeyBind(cacs, "left",  { x = xBuffer, y = yBuffer, w = wHalf, h = hFull })
  sy.setKeyBind(cacs, "right", { x = xHalf,   y = yBuffer, w = wHalf, h = hFull })

  if sy.cols == 23 then
    sy.setKeyBind(cac,  "5", { x = xBuffer, y = yBuffer, w = wFull, h = hFull })
    sy.setKeyBind(cac,  "6", { x = xBuffer, y = yBuffer, w = wFull, h = hFull })
    sy.setKeyBind(cac,  "h", { x = xBuffer, y = yBuffer, w = wFull, h = hFull })
    sy.setKeyBind(cac,  "7", { x = xBuffer, y = yBuffer, w = wFull, h = hFull })

    sy.setKeyBind(cacs, "5", { x = xBuffer, y = yBuffer, w = wFull, h = hHalf })
    sy.setKeyBind(cacs, "6", { x = xBuffer, y = yBuffer, w = wFull, h = hHalf })
    sy.setKeyBind(cacs, "7", { x = xBuffer, y = yBuffer, w = wFull, h = hHalf })

    sy.bind(cacs, "t", function()
      sy.moveToOtherScreen({ x = xBuffer, y = yHalf, w = wFull, h = hHalf })
    end)
    sy.bind(s, "f15", function()
      sy.moveToOtherScreen({ x = xBuffer, y = yHalf, w = wFull, h = hHalf })
    end)
    sy.setKeyBind(cacs, "y", { x = xBuffer, y = yHalf, w = wFull, h = hHalf })
    sy.setKeyBind(s,  "f16", { x = xBuffer, y = yHalf, w = wFull, h = hHalf })
    sy.setKeyBind(cacs, "u", { x = xBuffer, y = yHalf, w = wFull, h = hHalf })
    sy.setKeyBind(s,  "f17", { x = xBuffer, y = yHalf, w = wFull, h = hHalf })
    sy.setKeyBind(cac,  "r", { x = xBuffer, y = yHalf, w = wFull, h = hHalf })
    sy.setKeyBind({}, "f14", { x = xBuffer, y = yHalf, w = wFull, h = hHalf })

    sy.setKeyBind(cacs, "j", { x = xBuffer, y = yBuffer,   w = wFull, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "k", { x = xBuffer, y = yBuffer,   w = wFull, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "l", { x = xBuffer, y = yBuffer,   w = wFull, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "c", { x = xBuffer, y = yTopTwoThird, w = wFull, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "v", { x = xBuffer, y = yTopTwoThird, w = wFull, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "b", { x = xBuffer, y = yTopTwoThird, w = wFull, h = hBottom2Thirds })

    sy.setKeyBind(cacs, "f", { x = xBuffer, y = yBuffer, w = wFull, h = hBottomThird })
    sy.setKeyBind(cacs, "m", { x = xBuffer, y = yBuffer, w = wFull, h = hBottomThird })
    sy.setKeyBind(cacs, "p", { x = xBuffer, y = yBuffer, w = wFull, h = hBottomThird })

    -- 1/1 x 2/3
    sy.setKeyBind(cacs, "h", { x = xBuffer, y = yTopTwoThird, w = wFull, h = hBottom2Thirds })
  end

  if sy.cols == 45 then
    sy.setKeyBind(cac,  "5", { x = xBuffer, y = yBuffer, w = wHalf, h = hFull })
    sy.setKeyBind(cac,  "6", { x = xBuffer, y = yBuffer, w = wHalf, h = hFull })
    sy.setKeyBind(cac,  "h", { x = xBuffer, y = yBuffer, w = wHalf, h = hFull })
    sy.setKeyBind(cac,  "7", { x = xHalf,   y = yBuffer, w = wHalf, h = hFull })

    sy.setKeyBind(cacs, "5", { x = xBuffer, y = yBuffer, w = wHalf, h = hHalf })
    sy.setKeyBind(cacs, "6", { x = xBuffer, y = yBuffer, w = wHalf, h = hHalf })
    sy.setKeyBind(cacs, "7", { x = xHalf,   y = yBuffer, w = wHalf, h = hHalf })

    sy.bind(cacs, "t", function()
      sy.moveToOtherScreen({ x = xBuffer, y = yHalf, w = wHalf, h = hHalf })
    end)
    sy.bind(s, "f15", function()
      sy.moveToOtherScreen({ x = xBuffer, y = yHalf, w = wHalf, h = hHalf })
    end)
    sy.setKeyBind(cacs, "y", { x = xBuffer, y = yHalf, w = wHalf, h = hHalf })
    sy.setKeyBind(s,  "f16", { x = xBuffer, y = yHalf, w = wHalf, h = hHalf })
    sy.setKeyBind(cacs, "u", { x = xHalf,   y = yHalf, w = wHalf, h = hHalf })
    sy.setKeyBind(s,  "f17", { x = xHalf,   y = yHalf, w = wHalf, h = hHalf })
    sy.setKeyBind(cac,  "r", { x = xHalf,   y = yHalf, w = wHalf, h = hHalf })
    sy.setKeyBind({}, "f14", { x = xHalf,   y = yHalf, w = wHalf, h = hHalf })

    sy.setKeyBind(cacs, "j", { x = xBuffer, y = yBuffer,   w = wHalf, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "k", { x = xBuffer, y = yBuffer,   w = wHalf, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "l", { x = xHalf,   y = yBuffer,   w = wHalf, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "c", { x = xBuffer, y = yTopTwoThird, w = wHalf, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "v", { x = xBuffer, y = yTopTwoThird, w = wHalf, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "b", { x = xHalf,   y = yTopTwoThird, w = wHalf, h = hBottom2Thirds })

    sy.setKeyBind(cacs, "f", { x = xBuffer, y = yBuffer, w = wHalf, h = hBottomThird })
    sy.setKeyBind(cacs, "m", { x = xBuffer, y = yBuffer, w = wHalf, h = hBottomThird })
    sy.setKeyBind(cacs, "p", { x = xHalf,   y = yBuffer, w = wHalf, h = hBottomThird })

    -- 2/2 x 2/3
    sy.setKeyBind(cacs, "h", { x = xBuffer, y = yTopTwoThird, w = wFull, h = hBottom2Thirds })
  end

  if sy.cols == 68 then
    sy.setKeyBind(cac,  "5", { x = xBuffer,      y = yBuffer, w = wThirdSide,   h = hFull })
    sy.setKeyBind(cac,  "6", { x = xMiddleThird, y = yBuffer, w = wThirdMiddle, h = hFull })
    sy.setKeyBind(cac,  "h", { x = xMiddleThird, y = yBuffer, w = wThirdMiddle, h = hFull })
    sy.setKeyBind(cac,  "7", { x = x2Thirds,     y = yBuffer, w = wThirdSide,   h = hFull })

    sy.setKeyBind(cacs, "5", { x = xBuffer,      y = yBuffer, w = wThirdSide,   h = hHalf })
    sy.setKeyBind(cacs, "6", { x = xMiddleThird, y = yBuffer, w = wThirdMiddle, h = hHalf })
    sy.setKeyBind(cacs, "7", { x = x2Thirds,     y = yBuffer, w = wThirdSide,   h = hHalf })

    sy.bind(cacs, "t", function()
      sy.moveToOtherScreen({ x = xBuffer,      y = yHalf, w = wThirdSide,   h = hHalf })
    end)
    sy.bind(s, "f15", function()
      sy.moveToOtherScreen({ x = xBuffer,      y = yHalf, w = wThirdSide,   h = hHalf })
    end)
    sy.setKeyBind(cacs, "y", { x = xMiddleThird, y = yHalf, w = wThirdMiddle, h = hHalf })
    sy.setKeyBind(s,  "f16", { x = xMiddleThird, y = yHalf, w = wThirdMiddle, h = hHalf })
    sy.setKeyBind(cacs, "u", { x = x2Thirds,     y = yHalf, w = wThirdSide,   h = hHalf })
    sy.setKeyBind(s,  "f17", { x = x2Thirds,     y = yHalf, w = wThirdSide,   h = hHalf })
    sy.setKeyBind(cac,  "r", { x = x2Thirds,     y = yHalf, w = wThirdSide,   h = hHalf })
    sy.setKeyBind({}, "f14", { x = x2Thirds,     y = yHalf, w = wThirdSide,   h = hHalf })

    sy.setKeyBind(cacs, "j", { x = xBuffer,      y = yBuffer,   w = wThirdSide,   h = hBottom2Thirds })
    sy.setKeyBind(cacs, "k", { x = xMiddleThird, y = yBuffer,   w = wThirdMiddle, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "l", { x = x2Thirds,     y = yBuffer,   w = wThirdSide,   h = hBottom2Thirds })
    sy.setKeyBind(cacs, "c", { x = xBuffer,      y = yTopTwoThird, w = wThirdSide,   h = hBottom2Thirds })
    sy.setKeyBind(cacs, "v", { x = xMiddleThird, y = yTopTwoThird, w = wThirdMiddle, h = hBottom2Thirds })
    sy.setKeyBind(cacs, "b", { x = x2Thirds,     y = yTopTwoThird, w = wThirdSide,   h = hBottom2Thirds })

    sy.setKeyBind(cacs, "f", { x = xBuffer,      y = yBuffer, w = wThirdSide,   h = hBottomThird })
    sy.setKeyBind(cacs, "m", { x = xMiddleThird, y = yBuffer, w = wThirdMiddle, h = hBottomThird })
    sy.setKeyBind(cacs, "p", { x = x2Thirds,     y = yBuffer, w = wThirdSide,   h = hBottomThird })

    -- 2/3 x 2/3
    -- sy.setKeyBind(cacs, "h", { x = xMiddleThird, y = yTopTwoThird, w = (wThirdSide + wThirdMiddle), h = hBottom2Thirds })
    sy.setKeyBind(cacs, "h", { x = xMiddleThird, y = yTopTwoThird, w = (wThirdSide + ( wThirdMiddle / 3 ) ), h = ( hBottom2Thirds * 2 / 3) })
  end
end

sy.totalFrame = sy.getMatchingScreensFrame()
sy.logger.ef("cols: %d" , sy.cols)

sy.cellW = sy.totalFrame.w / sy.cols
sy.cellH = sy.totalFrame.h / sy.rows

sy.updateGrid = function()
  sy.totalFrame = sy.getMatchingScreensFrame()
  sy.cellW = sy.totalFrame.w / sy.cols
  sy.cellH = sy.totalFrame.h / sy.rows
  sy.logger.ef("Grid updated -> cols: %d, frame: %s", sy.cols, tostring(sy.totalFrame))
  sy.setAllKeyBinds()
end

-- Initialize on load
sy.updateGrid()

-- Automatically recalculate when monitors are plugged in or unplugged
sy.screenWatcher = hs.screen.watcher.new(function()
  sy.updateGrid()
end):start()

sy.setFrame = function(cell)
  local win = hs.window.focusedWindow()
  if not win or not sy.totalFrame then return end

  win:setFrame({
    x = sy.totalFrame.x + (cell.x * sy.cellW) + (sy.marginX / 2),
    y = sy.totalFrame.y + (cell.y * sy.cellH) + (sy.marginY / 2),
    w = (cell.w * sy.cellW) - sy.marginX,
    h = (cell.h * sy.cellH) - sy.marginY,
  })
end
