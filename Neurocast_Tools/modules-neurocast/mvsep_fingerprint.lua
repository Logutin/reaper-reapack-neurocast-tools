-- SHA-256 of the exact local export. Work in bounded slices on the defer loop.
-- No shell, external interpreter, or second copy of the audio is needed.
local M = { MAX_BYTES = 100000000 }
local K = {
  0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
  0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
  0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
  0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
  0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
  0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
  0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
  0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2
}
local function compress(state, block)
  local H, w, unpack = state.words, state.schedule, string.unpack
  local mask = 0xffffffff
  for pos = 1, #block, 64 do
    for i = 1, 16 do w[i] = unpack(">I4", block, pos + 4*(i-1)) end
    for i = 17, 64 do
      local x, y = w[i-15], w[i-2]
      local s0 = (x >> 7) ~ (x << 25) ~ (x >> 18) ~ (x << 14) ~ (x >> 3)
      local s1 = (y >> 17) ~ (y << 15) ~ (y >> 19) ~ (y << 13) ~ (y >> 10)
      w[i] = (w[i-16] + s0 + w[i-7] + s1) & mask
    end
    local a,b,c,d,e,f,g,h = table.unpack(H)
    for i = 1, 64 do
      local s1 = (e >> 6) ~ (e << 26) ~ (e >> 11) ~ (e << 21) ~ (e >> 25) ~ (e << 7)
      local t1 = h + s1 + ((e & f) ~ (~e & g)) + K[i] + w[i]
      local s0 = (a >> 2) ~ (a << 30) ~ (a >> 13) ~ (a << 19) ~ (a >> 22) ~ (a << 10)
      local t2 = s0 + ((a & b) ~ (a & c) ~ (b & c))
      a,b,c,d,e,f,g,h = (t1+t2)&mask,a,b,c,(d+t1)&mask,e,f,g
    end
    H[1],H[2],H[3],H[4] = (H[1]+a)&mask,(H[2]+b)&mask,(H[3]+c)&mask,(H[4]+d)&mask
    H[5],H[6],H[7],H[8] = (H[5]+e)&mask,(H[6]+f)&mask,(H[7]+g)&mask,(H[8]+h)&mask
  end
end

function M.close(state)
  if state and state.file then state.file:close(); state.file = nil end
end

-- A render can wait behind another reservation before the first SHA slice.
-- Detect local edits in that gap with a compact checksum per 8 KiB block.
-- This is only a change detector. SHA-256 remains the ticket identity and
-- is recomputed separately before upload and before removal.
local function block_checksum(data)
  local hash, prime = 0xcbf29ce484222325, 0x100000001b3
  local unpack = string.unpack
  local pos = 1
  while pos + 31 <= #data do
    local a,b,c,d = unpack("<i8i8i8i8", data, pos)
    hash = (hash ~ a) * prime
    hash = (hash ~ b) * prime
    hash = (hash ~ c) * prime
    hash = (hash ~ d) * prime
    pos = pos + 32
  end
  for i = pos, #data do hash = (hash ~ data:byte(i)) * prime end
  return hash
end

local function scan_blocks(file, size, expected)
  local checks = expected or {}
  for offset = 0, size - 1, 8192 do
    local count = math.min(8192, size - offset)
    local data, why = file:read(count)
    if not data or #data ~= count then return nil, why or "read" end
    local index = offset // 8192 + 1
    local value = block_checksum(data)
    if expected and expected[index] ~= value then return nil, "changed" end
    checks[index] = value
  end
  if file:seek("end") ~= size then return nil, "changed" end
  return checks
end

-- SHA work spans frames. Reopen the current path to catch renames and
-- edits to earlier blocks before handing it to curl or os.remove.
function M.matches_render(path, size, checks)
  if not checks then return false end
  local file = io.open(path, "rb")
  if not file then return false end
  local valid = scan_blocks(file, size, checks)
  file:close()
  return valid ~= nil
end

function M.open(path, capture_render)
  local file, err = io.open(path, "rb")
  if not file then return nil, err end
  local size = file:seek("end")
  if not size or size < 1 or size > M.MAX_BYTES or not file:seek("set") then
    file:close()
    return nil, "size"
  end
  local checks
  if capture_render then
    checks, err = scan_blocks(file, size)
    if not checks or not file:seek("set") then file:close(); return nil, err or "changed" end
  end
  return { file = file, size = size, offset = 0, schedule = {}, checks = checks,
    words = {0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19} }
end

-- The native track export is FLAC. STREAMINFO gives an exact integer duration
-- check even if the selection rounds up by a sample at the render boundary.
function M.check_duration(state)
  local head = state.file:read(42)
  if not state.file:seek("set") or not head or #head ~= 42 or head:sub(1,4) ~= "fLaC"
      or (head:byte(5) & 127) ~= 0 or string.unpack(">I3", head, 6) ~= 34 then return false, "format" end
  local info = string.unpack(">I8", head, 19)
  local rate, samples = info >> 44, info & 0xfffffffff
  if rate == 0 or samples == 0 then return false, "format" end
  if samples >= rate * 600 then return false, "duration" end
  return true
end

-- Return false while working, nil on error, or the final lowercase digest.
function M.step(state, now, budget)
  local deadline = now() + (budget or 0.006)
  repeat
    local count = math.min(8192, state.size - state.offset)
    local data, err = state.file:read(count)
    if not data or #data ~= count then M.close(state); return nil, err or "size" end
    if state.checks and state.checks[state.offset // 8192 + 1] ~= block_checksum(data) then
      M.close(state)
      return nil, "changed"
    end
    state.offset = state.offset + count
    if state.offset == state.size then
      local stable = state.file:seek("end") == state.size
      M.close(state)
      if not stable then return nil, "size" end
      compress(state, data .. "\128" .. string.rep("\0", (55 - state.size) % 64) .. string.pack(">I8", state.size*8))
      return string.format(("%08x"):rep(8), table.unpack(state.words))
    end
    compress(state, data)
  until now() >= deadline
  return false
end

return M
