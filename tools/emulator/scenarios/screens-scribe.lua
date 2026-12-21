-- screen: 1860 2480 300
-- The layout at the Kindle Scribe's screen, the largest supported (10.2")
-- (tools/emulator/lib/screens.lua).
return dofile(debug.getinfo(1, "S").source:sub(2):match("^(.*)/scenarios/") .. "/lib/screens.lua")
