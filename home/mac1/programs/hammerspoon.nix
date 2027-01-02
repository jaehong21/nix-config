{ ... }:

{
  home.file.".hammerspoon/init.lua".text = ''
    local english = "com.apple.keylayout.ABC"
    local araso = "com.nyttastudio.inputmethod.Araso"

    -- Keep a global reference so Lua's garbage collector cannot stop the tap.
    -- Switch to English on a plain Escape while letting the original key event
    -- reach the focused app. Re-posting Escape from a hotkey callback re-enters
    -- the same hotkey and loops forever.
    escapeTap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(event)
      if event:getKeyCode() ~= hs.keycodes.map.escape then return false end

      local flags = event:getFlags()
      if flags.cmd or flags.ctrl or flags.alt or flags.shift then return false end

      if hs.keycodes.currentSourceID() ~= english then
        hs.keycodes.currentSourceID(english)
      end
      return false
    end):start()

    local arasoBind = hs.hotkey.new({ "shift" }, "escape", function()
      hs.keycodes.currentSourceID(araso)
    end)

    local function updateArasoBind()
      -- Let Araso receive Shift+Esc directly while it is active.
      if hs.keycodes.currentSourceID() == araso then
        arasoBind:disable()
      else
        arasoBind:enable()
      end
    end

    hs.keycodes.inputSourceChanged(updateArasoBind)
    updateArasoBind()

  '';
}
