local bit = require("bit")

local Pin = {}
Pin.__index = Pin

Pin.VERSION = 1
Pin.ITERATIONS = 50000
Pin.KEY_LENGTH = 32
Pin.SALT_LENGTH = 16

local function defaultRandomBytes(length)
    local file = io.open("/dev/urandom", "rb")
    if not file then
        return nil, "secure_random_unavailable"
    end
    local bytes = file:read(length)
    file:close()
    if type(bytes) ~= "string" or #bytes ~= length then
        return nil, "secure_random_unavailable"
    end
    return bytes
end

local function constantTimeEqual(left, right)
    if type(left) ~= "string" or type(right) ~= "string" or #left ~= #right then
        return false
    end
    local different = 0
    for index = 1, #left do
        different = bit.bor(different, bit.bxor(left:byte(index), right:byte(index)))
    end
    return different == 0
end

function Pin:new(options)
    options = options or {}
    local sha2 = options.sha2 or require("ffi/sha2")
    return setmetatable({
        derive = options.derive or (options.crypto or require("ffi/crypto")).pbkdf2_hmac_sha1,
        bin_to_hex = options.bin_to_hex or sha2.bin_to_hex,
        hex_to_bin = options.hex_to_bin or sha2.hex_to_bin,
        random_bytes = options.random_bytes or defaultRandomBytes,
        iterations = options.iterations or Pin.ITERATIONS,
        key_length = options.key_length or Pin.KEY_LENGTH,
        salt_length = options.salt_length or Pin.SALT_LENGTH,
    }, self)
end

function Pin.validate(value)
    if type(value) ~= "string" or not value:match("^%d+$") or #value < 4 or #value > 12 then
        return nil, "invalid_pin"
    end
    return value
end

function Pin:create(value)
    local valid, validation_error = Pin.validate(value)
    if not valid then
        return nil, validation_error
    end
    local salt, random_error = self.random_bytes(self.salt_length)
    if not salt then
        return nil, random_error
    end
    local digest = self.derive(valid, salt, self.iterations, self.key_length)
    return {
        version = Pin.VERSION,
        algorithm = "pbkdf2_hmac_sha1",
        iterations = self.iterations,
        key_length = self.key_length,
        salt = self.bin_to_hex(salt),
        digest = self.bin_to_hex(digest),
    }
end

function Pin:verify(value, record)
    if not Pin.validate(value) or type(record) ~= "table"
        or record.version ~= Pin.VERSION
        or record.algorithm ~= "pbkdf2_hmac_sha1"
        or type(record.salt) ~= "string"
        or type(record.digest) ~= "string" then
        return false
    end
    local iterations = tonumber(record.iterations)
    local key_length = tonumber(record.key_length)
    if not iterations or iterations < 1 or not key_length or key_length < 1 or key_length > 128 then
        return false
    end
    if #record.salt == 0 or #record.salt % 2 ~= 0 or record.salt:find("[^0-9a-fA-F]")
        or #record.digest ~= key_length * 2 or record.digest:find("[^0-9a-fA-F]") then
        return false
    end
    local salt = self.hex_to_bin(record.salt)
    local expected = self.hex_to_bin(record.digest)
    local actual = self.derive(value, salt, iterations, key_length)
    return constantTimeEqual(actual, expected)
end

return Pin
