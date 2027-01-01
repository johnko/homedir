local sd = {}

sd.cycleAudioOutput = function()
  local allDevices = hs.audiodevice.allOutputDevices()
  local devices = {}

  -- Filter out devices containing "U32" or "Smart"
  for _, device in ipairs(allDevices) do
    local name = device:name() or ""
    if not name:find("U32", 1, true) and not name:find("Smart", 1, true) and not name:find("LG", 1, true) then
      table.insert(devices, device)
    end
  end

  if #devices == 0 then
    hs.alert.show("No eligible audio output devices found")
    return
  end

  local current = hs.audiodevice.defaultOutputDevice()
  local nextIndex = 1

  if current then
    for i, device in ipairs(devices) do
      if device:uid() == current:uid() then
        nextIndex = (i % #devices) + 1
        break
      end
    end
  end

  local nextDevice = devices[nextIndex]
  if nextDevice:setDefaultOutputDevice() then
    hs.alert.show("Sound Output: " .. nextDevice:name())
  else
    hs.alert.show("Failed to switch to " .. nextDevice:name())
  end
  if nextDevice:setDefaultEffectDevice() then
    hs.alert.show("FX Output: " .. nextDevice:name())
  else
    hs.alert.show("Failed to switch to " .. nextDevice:name())
  end
end

sd.setAudioVolume = function(level)
  local current = hs.audiodevice.defaultOutputDevice()
  current:setMuted(false)
  current:setVolume(level)
  hs.alert.show("Sound Volume: " .. level .. "%")
end

return sd
