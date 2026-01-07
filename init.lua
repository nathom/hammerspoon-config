-- From SO
local function stringsplit(inputstr, sep)
  if sep == nil then
    sep = "%s"
  end
  local t = {}
  for str in string.gmatch(inputstr, "([^" .. sep .. "]+)") do
    table.insert(t, str)
  end
  return t
end

local logger = hs.logger.new("init.lua", "debug")
logger.i("initializing")
logger.d("running init.lua")

local function keyMapArray(global_modifiers, mappings)
  for k, v in pairs(mappings) do
    if type(v) == "string" then
      -- The modifiers that we are mapping to
      local modifiers = {}
      local splitkey = stringsplit(v, "-")

      local splitlen = #splitkey
      -- Append any mapped modifiers contained in v
      -- to the modifier array
      for i = 1, splitlen - 1 do
        modifiers[i] = splitkey[i]
      end

      -- This gets the number keycode to pass to the bind function
      local mappedKeyCode = hs.keycodes.map[splitkey[splitlen]]
      if mappedKeyCode then
        hs.hotkey.bind(global_modifiers, k, function()
          -- logger.d("Key code: " .. tostring(k))
          hs.eventtap.keyStroke(modifiers, mappedKeyCode, 1)
        end)
      else
        -- The number keycode was nil, which means it doesnt exist
        -- Now we try treating it as a system key event code such as
        -- PLAY
        hs.hotkey.bind(global_modifiers, k, function()
          -- logger.d("System: " .. tostring(k))
          hs.eventtap.event.newSystemKeyEvent(v, true):post()
          hs.eventtap.event.newSystemKeyEvent(v, false):post()
        end)
      end
    elseif type(v) == "function" then
      hs.hotkey.bind(global_modifiers, k, v)
    end
  end
end

local function processMaps(maps)
  for globals, mappings in pairs(maps) do
    keyMapArray(globals, mappings)
  end
end

local maps = {
  [{ "ctrl" }] = {
    -- Arrow keys
    ["h"] = "left",
    ["j"] = "down",
    ["k"] = "up",
    ["l"] = "right",

    -- Characters
    ["y"] = "shift-`",

    -- Deleting
    ["n"] = "alt-delete",
    ["m"] = "delete",
    [","] = "forwarddelete",
    ["."] = "alt-forwarddelete",

    -- Cycle through tabs
    ["s"] = "ctrl-tab",
    -- Cycle through windows
    -- ["q"] = "cmd-shift-`",
    -- ["w"] = "cmd-`",
    ["-"] = "alt-shift-—",
  },

  [{}] = {
    -- Media controls
    ["f1"] = "MUTE",
    ["f2"] = "SOUND_DOWN",
    ["f3"] = "SOUND_UP",
  },
  [{ "ctrl", "cmd" }] = {

    -- Cycle backward through tabs
    ["s"] = "ctrl-shift-tab",
    ["y"] = "`",
    ["j"] = "cmd-shift-`",
    ["k"] = "cmd-`",
  },
  [{ "alt", "ctrl" }] = {
    -- Reload hammerspoon config
    ["r"] = hs.reload,
  },
  [{ "cmd" }] = {
    ["g"] = function()
      os.execute("pmset sleepnow")
    end,
  },
  [{ "cmd", "shift" }] = {
    ["t"] = function()
      hs.application.launchOrFocus("Ghostty")
    end,
    ["e"] = function()
      hs.application.launchOrFocus("Zed")
    end,
    ["o"] = function()
      hs.application.launchOrFocus("Obsidian")
    end,
  },
}

processMaps(maps)

hs.loadSpoon("ControlEscape"):start() -- Load Hammerspoon bits from https://github.com/jasonrudolph/ControlEscape.spoon
