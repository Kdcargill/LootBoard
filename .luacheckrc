-- luacheck settings for RollCall (WoW addon, Lua 5.1).
-- The WoW API is huge, so reading unknown globals (113) is allowed; writing a global
-- by accident (111, 112) is not: everything lives in the addon's private table.
std = "lua51"
max_line_length = false
codes = true
exclude_files = { "tests", ".luarocks", ".install" }
ignore = {
    "113",      -- reading a global: the WoW API
    "211/_.*",  -- unused variables named _something
    "212",      -- unused arguments (event handlers)
    "213",      -- unused loop variables
    "432/self", -- a handler's own self inside another handler
}
globals = {
    "RollCallDB",
    "SLASH_ROLLCALL1", "SLASH_ROLLCALL2",
    "SlashCmdList",
    "RollCall_OnAddonCompartmentClick",
}
