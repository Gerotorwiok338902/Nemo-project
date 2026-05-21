-- Wklej do ~/.hammerspoon/init.lua żeby mieć Jarvisa pod hotkeyem ⌥⌘J (Option+Cmd+J)
-- Wymaga zainstalowanego Hammerspoon: brew install --cask hammerspoon

hs.hotkey.bind({"alt", "cmd"}, "J", function()
  hs.task.new("/bin/zsh", nil, {os.getenv("HOME") .. "/jarvis/jarvis.sh"}):start()
end)

hs.alert.show("Jarvis załadowany — ⌥⌘J")
