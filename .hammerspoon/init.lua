logger = hs.logger.new("MyLocal")

hs.autoLaunch(true)
hs.automaticallyCheckForUpdates(false)
hs.consoleOnTop(false)
hs.dockIcon(false)
hs.menuIcon(true)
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

local skhd_yabai_alt = require 'skhd-yabai-alternative'

-- --------------------------------------------------

local sounddevices = require 'sounddevices'
hs.hotkey.bind( { "ctrl", "alt", "cmd" }, "up", sounddevices.cycleAudioOutput)
hs.hotkey.bind( { "ctrl", "alt", "cmd" }, "left", function()
  sounddevices.setAudioVolume(25)
end)
hs.hotkey.bind( { "ctrl", "alt", "cmd" }, "down", function()
  sounddevices.setAudioVolume(50)
end)
hs.hotkey.bind( { "ctrl", "alt", "cmd" }, "right", function()
  sounddevices.setAudioVolume(75)
end)

-- --------------------------------------------------

local restart_windowmanager = require 'restart_windowmanager'

hs.urlevent.bind("restartwindowmanager", function(eventName, params)
  restart_windowmanager.restart(nil, nil)
end)

-- --------------------------------------------------

local windowpicker = require 'windowpicker'
hs.hotkey.bind({ "ctrl", "alt", "cmd", "shift" }, "tab", "Window picker, All Screens" , function()windowpicker.switch(nil)end)

-- --------------------------------------------------
