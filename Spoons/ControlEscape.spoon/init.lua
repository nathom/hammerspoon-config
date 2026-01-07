--- === ControlEscape ===
---
--- Make the `control` key more useful: If the `control` key is tapped, treat it
--- as the `escape` key. If the `control` key is held down and used in
--- combination with another key, then provide the normal `control` key
--- behavior.
---
--- Also remaps Caps Lock to Control/Escape directly, bypassing System Settings.

local obj={}
obj.__index = obj

-- Metadata
obj.name = 'ControlEscape'
obj.version = '0.2'
obj.author = 'Jason Rudolph <jason@jasonrudolph.com>'
obj.homepage = 'https://github.com/jasonrudolph/ControlEscape.spoon'
obj.license = 'MIT - https://opensource.org/licenses/MIT'

local CAPS_LOCK_KEYCODE = 57
local logger = hs.logger.new('ControlEscape', 'debug')

function obj:init()
  self.sendEscape = false
  self.lastModifiers = {}
  self.capsLockDown = false

  -- If `control` is held for this long, don't send `escape`
  local CANCEL_DELAY_SECONDS = 0.150
  self.controlKeyTimer = hs.timer.delayed.new(CANCEL_DELAY_SECONDS, function()
    self.sendEscape = false
  end)

  -- Debug tap to log ALL key events
  self.debugKeyTap = hs.eventtap.new({hs.eventtap.event.types.keyDown, hs.eventtap.event.types.keyUp},
    function(event)
      local keyCode = event:getKeyCode()
      local eventType = event:getType() == hs.eventtap.event.types.keyDown and "keyDown" or "keyUp"
      logger.d("KEY EVENT: type=" .. eventType .. " keyCode=" .. keyCode)
      return false
    end
  )

  -- Intercept Caps Lock via flagsChanged (keyCode 57) and remap to Control/Escape
  self.capsLockFlagsTap = hs.eventtap.new({hs.eventtap.event.types.flagsChanged},
    function(event)
      local keyCode = event:getKeyCode()

      if keyCode ~= CAPS_LOCK_KEYCODE then
        return false
      end

      -- Toggle caps lock state on each event
      if not self.capsLockDown then
        -- Caps Lock pressed
        logger.d("Caps Lock DOWN - sending ctrl down")
        self.capsLockDown = true
        self.sendEscape = true
        self.controlKeyTimer:start()
        hs.eventtap.event.newKeyEvent({'ctrl'}, 'ctrl', true):post()
      else
        -- Caps Lock released
        logger.d("Caps Lock UP - sending ctrl up, sendEscape=" .. tostring(self.sendEscape))
        self.capsLockDown = false
        self.controlKeyTimer:stop()
        hs.eventtap.event.newKeyEvent({'ctrl'}, 'ctrl', false):post()
        if self.sendEscape then
          hs.eventtap.keyStroke({}, 'escape', 1)
        end
        self.sendEscape = false
      end
      return true -- suppress original caps lock event
    end
  )

  -- Intercept Caps Lock key directly and remap to Control
  self.capsLockTap = hs.eventtap.new({hs.eventtap.event.types.keyDown, hs.eventtap.event.types.keyUp},
    function(event)
      local keyCode = event:getKeyCode()
      if keyCode ~= CAPS_LOCK_KEYCODE then
        -- For non-caps-lock keys, cancel escape if caps lock is being used as control
        if self.capsLockDown and event:getType() == hs.eventtap.event.types.keyDown then
          self.sendEscape = false
        end
        return false
      end

      if event:getType() == hs.eventtap.event.types.keyDown then
        self.capsLockDown = true
        self.sendEscape = true
        self.controlKeyTimer:start()
        -- Post control key down
        hs.eventtap.event.newKeyEvent({'ctrl'}, 'ctrl', true):post()
        return true -- suppress original caps lock event
      else
        self.capsLockDown = false
        self.controlKeyTimer:stop()
        -- Post control key up
        hs.eventtap.event.newKeyEvent({'ctrl'}, 'ctrl', false):post()
        if self.sendEscape then
          hs.eventtap.keyStroke({}, 'escape', 1)
        end
        self.sendEscape = false
        return true -- suppress original caps lock event
      end
    end
  )

  -- Create an eventtap to run each time the modifier keys change (i.e., each
  -- time a key like control, shift, option, or command is pressed or released)
  -- This handles the actual Control key (not Caps Lock)
  self.controlTap = hs.eventtap.new({hs.eventtap.event.types.flagsChanged},
    function(event)
      local newModifiers = event:getFlags()

      -- If this change to the modifier keys does not invole a *change* to the
      -- up/down state of the `control` key (i.e., it was up before and it's
      -- still up, or it was down before and it's still down), then don't take
      -- any action.
      if self.lastModifiers['ctrl'] == newModifiers['ctrl'] then
        return false
      end

      -- Skip if caps lock is handling control behavior
      if self.capsLockDown then
        self.lastModifiers = newModifiers
        return false
      end

      -- If the `control` key has changed to the down state, then start the
      -- timer. If the `control` key changes to the up state before the timer
      -- expires, then send `escape`.
      if not self.lastModifiers['ctrl'] then
        self.lastModifiers = newModifiers
        self.sendEscape = true
        self.controlKeyTimer:start()
      else
        if self.sendEscape then
          hs.eventtap.keyStroke({}, 'escape', 1)
        end
        self.lastModifiers = newModifiers
        self.controlKeyTimer:stop()
      end
      return false
    end
  )

  -- Create an eventtap to run each time a normal key (i.e., a non-modifier key)
  -- enters the down state. We only want to send `escape` if `control` is
  -- pressed and released in isolation. If `control` is pressed in combination
  -- with any other key, we don't want to send `escape`.
  self.keyDownEventTap = hs.eventtap.new({hs.eventtap.event.types.keyDown},
    function(event)
      -- Don't cancel escape for caps lock key itself
      if event:getKeyCode() ~= CAPS_LOCK_KEYCODE then
        self.sendEscape = false
      end
      return false
    end
  )
end

--- ControlEscape:start()
--- Method
--- Start sending `escape` when `control` is pressed and released in isolation
function obj:start()
  self.debugKeyTap:start()
  self.capsLockFlagsTap:start()
  self.capsLockTap:start()
  self.controlTap:start()
  self.keyDownEventTap:start()
  logger.i("ControlEscape started - debug logging enabled")
end

--- ControlEscape:stop()
--- Method
--- Stop sending `escape` when `control` is pressed and released in isolation
function obj:stop()
  -- Stop monitoring keystrokes
  self.debugKeyTap:stop()
  self.capsLockFlagsTap:stop()
  self.capsLockTap:stop()
  self.controlTap:stop()
  self.keyDownEventTap:stop()

  -- Reset state
  self.controlKeyTimer:stop()
  self.sendEscape = false
  self.lastModifiers = {}
  self.capsLockDown = false
end

return obj
