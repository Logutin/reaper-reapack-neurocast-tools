-- Owner-run candidate helper, excluded from the package.
-- Uses the previously qualified ReaPack setup flow; never starts processing.
local r = assert(reaper, "Run inside the authorized disposable REAPER.")
local TITLE = "Neurocast Tools 0.1.12 candidate"
local EXPECTED = [[C:\extra_Reapers\Reaper_Empty_01]]
local FEED = "https://raw.githubusercontent.com/Logutin/reaper-reapack-neurocast-tools/main/qualification/Neurocast_Tools_0.1.12_candidate.xml"
local function normalize(path)
  return tostring(path or ""):gsub("/", "\\"):gsub("\\+$", ""):lower()
end
local function message(text) r.ShowMessageBox(text, TITLE, 0) end
if normalize(r.GetResourcePath()) ~= normalize(EXPECTED)
  or normalize(r.GetExePath()) ~= normalize(EXPECTED) then
  message("STOP: run only in:\n" .. EXPECTED .. "\\reaper.exe\n\nNo settings changed.")
  return
end
if type(r.ReaPack_AddSetRepository) ~= "function"
  or type(r.ReaPack_ProcessQueue) ~= "function"
  or type(r.ReaPack_BrowsePackages) ~= "function"
  or type(r.ImGui_CreateContext) ~= "function" then
  message("ReaPack or ReaImGui is unavailable. Report this message to Codex.")
  return
end
local root = EXPECTED .. [[\Scripts\Neurocast Tools\Neurocast_Tools\]]
local function read(path)
  local file = io.open(root .. path, "rb")
  if not file then return "" end
  local body = file:read("*a"); file:close(); return body
end
local function has_version(entrypoint, version)
  return read(entrypoint):find('local SCRIPT_VERSION = "' .. version .. '"', 1, true) ~= nil
end
if has_version("mvsep_tool.lua", "v0.2.3") then
  message("From the Main action list run mvsep_tool.lua. Confirm the title shows v0.2.3 and the personal balance appears above Output format.\n\n" ..
    "With a current Studio session, compare the amount to your own MVSep wallet in Manager. Open Help and check the Russian balance instructions.\n\n" ..
    "Report the installed version, balance match and Help result. You can perform these checks without submitting audio.")
  return
end
local ok, err = r.ReaPack_AddSetRepository("Neurocast Tools", FEED, true, 0)
if not ok then message("Cannot set candidate feed:\n" .. tostring(err)); return end
r.ReaPack_ProcessQueue(true)
r.ReaPack_BrowsePackages("Neurocast Tools")
message("Select Neurocast Tools 0.1.12 in the package browser and apply the update. Then run this helper again to see the smoke check.")
