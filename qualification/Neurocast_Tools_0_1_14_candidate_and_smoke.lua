-- Owner-run helper for the local Windows candidate, outside the package.
local r = assert(reaper, "Run this action in the disposable REAPER.")
local title = "Neurocast Tools 0.1.14 candidate"
local portable = [[C:\extra_Reapers\Reaper_Empty_01]]
local feed = "http://127.0.0.1:42784/index.xml"

local function normalize(path)
  return tostring(path or ""):gsub("/", "\\"):gsub("\\+$", ""):lower()
end

local function show(text)
  r.ShowMessageBox(text, title, 0)
end

if normalize(r.GetResourcePath()) ~= normalize(portable)
    or normalize(r.GetExePath()) ~= normalize(portable) then
  show("Open this helper in " .. portable .. "\\reaper.exe.")
  return
end

if type(r.ReaPack_AddSetRepository) ~= "function"
    or type(r.ReaPack_ProcessQueue) ~= "function"
    or type(r.ReaPack_BrowsePackages) ~= "function"
    or type(r.ImGui_CreateContext) ~= "function" then
  show("This check needs ReaPack and ReaImGui. Report this message if either is missing.")
  return
end

local smoke = "From Main actions run the installed Neurocast Tools mvsep_tool.lua. " ..
  "Check v0.3.4, production, Free on startup, the shared quota and Russian Help. " ..
  "Preview a Paid selection and cancel before submission. Reopen to check Free again."
local script_path = portable .. [[\Scripts\Neurocast Tools\Neurocast_Tools\mvsep_tool.lua]]
local file = io.open(script_path, "rb")
if file then
  local script = file:read("*a")
  file:close()
  if script:find('local SCRIPT_VERSION = "v0.3.4"', 1, true) then
    show(smoke)
    return
  end
end

local ok, err = r.ReaPack_AddSetRepository("Neurocast Tools", feed, true, 0)
if not ok then
  show("ReaPack could not open the local candidate feed. " .. tostring(err))
  return
end
r.ReaPack_ProcessQueue(true)
r.ReaPack_BrowsePackages("Neurocast Tools")
show("Select Neurocast Tools 0.1.14 in the package browser and apply the update.\n\n" .. smoke)
