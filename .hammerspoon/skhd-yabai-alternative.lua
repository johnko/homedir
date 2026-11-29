local sy = {}
sy.logger = hs.logger.new("sy")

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

sy.setKeyBind(cac,  "q", { x = 2,  y = 1, w = 32, h = 16 })
sy.setKeyBind(cac,  "e", { x = 34, y = 1, w = 32, h = 16 })

sy.setKeyBind(cacs, "q", { x = 2,  y = 1, w = 32, h = 8 })
sy.setKeyBind(cacs, "e", { x = 34, y = 1, w = 32, h = 8 })
sy.setKeyBind(cacs, "z", { x = 2,  y = 9, w = 32, h = 8 })
sy.setKeyBind(cacs, "x", { x = 34, y = 9, w = 32, h = 8 })

sy.setKeyBind(cacs, "j", { x = 2,  y = 1, w = 20, h = 12 })
sy.setKeyBind(cacs, "k", { x = 23, y = 1, w = 22, h = 12 })
sy.setKeyBind(cacs, "l", { x = 46, y = 1, w = 20, h = 12 })
sy.setKeyBind(cacs, "c", { x = 2,  y = 5, w = 20, h = 12 })
sy.setKeyBind(cacs, "v", { x = 23, y = 5, w = 22, h = 12 })
sy.setKeyBind(cacs, "b", { x = 46, y = 5, w = 20, h = 12 })

sy.setKeyBind(cac,  "h", { x = 23, y = 1, w = 22, h = 16 })
sy.setKeyBind(cacs, "h", { x = 2,  y = 1, w = 64, h = 16 })
