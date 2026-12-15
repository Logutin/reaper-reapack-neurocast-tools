-- Persistence-neutral helpers for MVSEP dynamic model fields.
-- The caller owns file I/O; this module keeps reconciliation testable without
-- a REAPER or ReaImGui runtime.

local M = {}

M.SCHEMA_VERSION = 1

local function copy_values(source)
  local out = {}
  for key, value in pairs(source or {}) do
    if type(key) == "string" and key ~= "" and value ~= nil then
      out[key] = tostring(value)
    end
  end
  return out
end

local function copy_persisted_values(source)
  local out = {}
  for key, value in pairs(source or {}) do
    if type(key) == "string" and key ~= "" and type(value) == "string" then
      out[key] = value
    end
  end
  return out
end

local function sorted_option_keys(options)
  local keys = {}
  for key in pairs(options or {}) do
    keys[#keys + 1] = tostring(key)
  end
  table.sort(keys, function(a, b)
    local an = tonumber(a)
    local bn = tonumber(b)
    if an and bn and an ~= bn then return an < bn end
    if an and not bn then return true end
    if bn and not an then return false end
    return a < b
  end)
  return keys
end

local function select_value(field, remembered)
  local options = type(field.options) == "table" and field.options or {}
  if remembered ~= nil and options[tostring(remembered)] ~= nil then
    return tostring(remembered)
  end

  local default_key = field.default_key
  if default_key ~= nil and options[tostring(default_key)] ~= nil then
    return tostring(default_key)
  end

  local keys = sorted_option_keys(options)
  return keys[1] or ""
end

function M.empty_settings()
  return {
    schema_version = M.SCHEMA_VERSION,
    models = {}
  }
end

function M.decode_settings(decoded)
  if type(decoded) ~= "table" then
    return M.empty_settings(), "settings root must be an object"
  end
  if decoded.schema_version ~= M.SCHEMA_VERSION then
    return M.empty_settings(), "unsupported settings schema_version: " .. tostring(decoded.schema_version)
  end
  if type(decoded.models) ~= "table" then
    return M.empty_settings(), "settings models must be an object"
  end

  local settings = M.empty_settings()
  for sep_type, values in pairs(decoded.models) do
    if type(sep_type) == "string" and sep_type ~= "" and type(values) == "table" then
      settings.models[sep_type] = copy_persisted_values(values)
    end
  end
  return settings, nil
end

function M.decode_json(json, text)
  local ok, decoded = pcall(json.decode, tostring(text or ""))
  if not ok then
    return M.empty_settings(), "settings JSON decode failed: " .. tostring(decoded)
  end
  return M.decode_settings(decoded)
end

function M.reconcile_model(model, remembered_values)
  local active = {}
  local remembered = {}
  local source = type(remembered_values) == "table" and remembered_values or {}

  if type(model) ~= "table" then
    return active, remembered
  end

  for _, field in ipairs(model.fields or {}) do
    local form_key = type(field.form_key) == "string" and field.form_key or ""
    if form_key ~= "" then
      local prior = source[form_key]
      local value
      if field.input_type == "select" then
        value = select_value(field, prior)
      elseif prior ~= nil then
        value = tostring(prior)
      elseif field.default_key ~= nil then
        value = tostring(field.default_key)
      else
        value = ""
      end
      active[form_key] = value
      remembered[form_key] = value
    end
  end

  return active, remembered
end

-- A hidden option may still be remembered for a later selection. The Free
-- endpoint rejects controls disabled by the selected model's dependencies.
function M.free_visible(model, field, values)
  for _, condition in ipairs(field.conditions or {}) do
    for _, parent in ipairs(model.fields) do
      if parent.id and parent.id == condition.depends_on_field_id then
        local value = values[parent.form_key] or parent.default_key
        local matches = false
        if type(condition.value_json) == "table" then
          for _, item in ipairs(condition.value_json) do
            if tostring(item) == tostring(value) then matches = true end
          end
          if matches ~= (condition.action == "show") then return false end
        end
      end
    end
  end
  return true
end

function M.paid_option(field, value)
  for _, rule in ipairs(field.price_rules or {}) do
    if tostring(rule.option_key) == tostring(value) and rule.free_daily == 0 then return true end
  end
  return false
end

function M.free_values(model, values)
  local result = {}
  for _,field in ipairs(model.fields or {}) do
    if M.free_visible(model, field, values) then
      local value = values[field.form_key]
      if value and tostring(value):find("%S") then result[field.form_key] = value end
    end
  end
  return result
end

local function positive_number(raw)
  local n = tonumber(raw)
  if n and n > 0 and n < math.huge then return n end
end

-- Display only. https://de.mvsep.com/en/credits gives 25 credits for
-- 6:20 at 4x, so retain fractional minutes until all multipliers apply.
-- The current catalog supplies multiplier rules. Never guess a new rule.
function M.estimated_paid_credits(model, values, duration)
  local seconds = positive_number(duration)
  local coefficient = positive_number(model and model.price_coefficient)
  if not seconds or not coefficient then return nil end
  local weighted_seconds = (seconds + 0.0) * coefficient
  for _,field in ipairs(model.fields or {}) do
    local key = tostring(values[field.form_key] or ""):match("^%s*(.-)%s*$")
    if key ~= "" then
      local applied = false
      for _,rule in ipairs(field.price_rules or {}) do
        if type(rule) ~= "table" or rule.option_key == nil then return nil end
        if tostring(rule.option_key) == key then
          local factor = positive_number(rule.value)
          if applied or rule.mode ~= "multiplier" or not factor then return nil end
          weighted_seconds = weighted_seconds * factor
          applied = true
        end
      end
    end
  end
  -- Subtracting two timeline offsets can put an exact minute a few
  -- nanoseconds below the boundary. Keep this well below one sample.
  local credits = math.tointeger(math.floor((weighted_seconds + 1e-8) / 60))
  return credits and math.max(1, credits)
end

function M.copy_values(source)
  return copy_values(source)
end

return M
