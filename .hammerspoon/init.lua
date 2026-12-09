logger = hs.logger.new("MyLocal")

hs.autoLaunch(true)
hs.automaticallyCheckForUpdates(false)
hs.consoleOnTop(false)
hs.dockIcon(true)
hs.menuIcon(false)
hs.uploadCrashData(false)
hs.window.animationDuration = 0

-- --------------------------------------------------

local useddisk = require 'useddisk'
useddisk.showUsedDiskMenuBar()

-- --------------------------------------------------

local usedmemory = require 'usedmemory'
usedmemory.showUsedMemoryMenuBar()

-- --------------------------------------------------

local mousehighlight = require 'mousehighlight'
-- local nowplaying = require 'nowplaying'
-- nowplaying.showNowPlayingMenuBar()
local mouseAndMusic = function()
  mousehighlight.mouseHighlight()
  -- nowplaying.toggleNowPlayingMenuBar()
end
hs.hotkey.bind( { "ctrl", "alt", "cmd" }, "`", false, mouseAndMusic)

-- --------------------------------------------------

local skhdYabaiAlt = require 'skhd-yabai-alternative'

-- --------------------------------------------------

local restart_windowmanager = require 'restart_windowmanager'

hs.urlevent.bind("restartwindowmanager", function(eventName, params)
  restart_windowmanager.restart(nil, nil)
end)

-- --------------------------------------------------

local windowpicker = require 'windowpicker'
 hs.hotkey.bind({ "ctrl", "alt", "cmd", "shift" }, "tab", "Window picker, All Screens" , function()windowpicker.switch(nil)end)

-- --------------------------------------------------
