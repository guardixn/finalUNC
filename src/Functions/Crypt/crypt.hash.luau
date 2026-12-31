local Bytes = require("@finalUNC/Support/Files/Bytes")
local Crypt = require("@finalUNC/Support/Files/Crypt")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"crypt.hash">

type Edge = {
    Algorithm: string,
    Length: number,
    Digest: string,
}

local Abc: { { string } } = {
    { "sha1", "a9993e364706816aba3e25717850c26c9cd0d89d" },
    { "sha256", "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" },
    { "sha384", "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7" },
    {
        "sha512",
        "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f",
    },
}

local Modern: { { string } } = {
    { "sha3-256", "3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532" },
    {
        "sha3-512",
        "b751850b1a57168a5693cd924b6b096e08f621827444f70d884f5d0240d2712e10e116e9192af3c91a7ec57647e3934057340b4cf408d5a56592f8274eec53f0",
    },
}

local Optional: { { string } } = {
    { "sha224", "23097d223405d8228642a477bda255b32aadbce4bda0b3f7e36c9da7" },
    { "sha3-224", "e642824c3f8cf24ad09234ee7d3c766fc9a3a5168d0c94ad73b46fdf" },
    { "sha3-384", "ec01498288516fc926459f58e2c6ad8df9b473cb0fc08c2596da7cf0e49be4b298d88cea927ac7f539f1edf228376d25" },
    {
        "blake2b",
        "ba80a53f981c4d0d6a2797b69f12f6e94c212f14685ac4b74b12bb6fdbffa2d17d87c5392aab792dc252d5de4533cc9518d38aa8dbf1925ab92386edd4009923",
    },
}

local Empty: { { string } } = {
    { "sha1", "da39a3ee5e6b4b0d3255bfef95601890afd80709" },
    { "sha256", "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855" },
    { "sha384", "38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b" },
    {
        "sha512",
        "cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e",
    },
}

local Official: { { string } } = {
    { "sha1", "44d91d3d465a4111462ba0c7ec223da6735f4f5200453cf132c3", "c2ff7ccde143c8f0601f6974b1903eb8d5741b6e" },
    {
        "sha256",
        "47991301156d1d977c0338efbcad41004133aefbca6bcf7e",
        "feeb4b2b59fec8fdb1e55194a493d8c871757b5723675e93d3ac034b380b7fc9",
    },
    {
        "sha384",
        "121835fe3700b7",
        "7bd06a94acba7beb3c5a9b9e8769c3da6691c482d78b1e5c7619b36630eba4e596d11c410a4c87006f4716b6f17bb9a0",
    },
    {
        "sha512",
        "da39fb86237f00303844e61fc6cfe779e42af53349839590bcd2f0e4cbbc279ec0b7e885d1",
        "ecb43de8c233a731b38e30c5696f8876761b7ea72efe283fd07bedf20029f47c6d2a4427823e100fb087abaf22d7eff42a951c97c3dd05f48a20163fa4367cba",
    },
}

local Every: { { string } } = {
    { "sha1", "4916d6bdb7f78e6803698cab32d1586ea457dfc8" },
    { "sha256", "40aff2e9d2d8922e47afd4648e6967497158785fbd1da870e7110266bf944880" },
    { "sha384", "ffdaebff65ed05cf400f0221c4ccfb4b2104fb6a51f87e40be6c4309386bfdec2892e9179b34632331a59592737db5c5" },
    {
        "sha512",
        "1e7b80bc8edc552c8feeb2780e111477e5bc70465fac1a77b29b35980c3f0ce4a036a6c9462036824bd56801e62af7e9feba5c22ed8a5af877bf7de117dcac6d",
    },
}

local Edges: { Edge } = {
    { Algorithm = "sha1", Length = 55, Digest = "c1c8bbdc22796e28c0e15163d20899b65621d65a" },
    { Algorithm = "sha1", Length = 56, Digest = "c2db330f6083854c99d4b5bfb6e8f29f201be699" },
    { Algorithm = "sha1", Length = 64, Digest = "0098ba824b5c16427bd7a1122a5a442a25ec644d" },
    { Algorithm = "sha256", Length = 55, Digest = "9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318" },
    { Algorithm = "sha256", Length = 56, Digest = "b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a" },
    { Algorithm = "sha256", Length = 64, Digest = "ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb" },
    {
        Algorithm = "sha384",
        Length = 111,
        Digest = "3c37955051cb5c3026f94d551d5b5e2ac38d572ae4e07172085fed81f8466b8f90dc23a8ffcdea0b8d8e58e8fdacc80a",
    },
    {
        Algorithm = "sha384",
        Length = 112,
        Digest = "187d4e07cb306103c69967bf544d0dfbe9042577599c73c330abc0cb64c61236d5ed565ee19119d8c31779a38f791fcd",
    },
    {
        Algorithm = "sha384",
        Length = 128,
        Digest = "edb12730a366098b3b2beac75a3bef1b0969b15c48e2163c23d96994f8d1bef760c7e27f3c464d3829f56c0d53808b0b",
    },
    {
        Algorithm = "sha512",
        Length = 111,
        Digest = "fa9121c7b32b9e01733d034cfc78cbf67f926c7ed83e82200ef86818196921760b4beff48404df811b953828274461673c68d04e297b0eb7b2b4d60fc6b566a2",
    },
    {
        Algorithm = "sha512",
        Length = 112,
        Digest = "c01d080efd492776a1c43bd23dd99d0a2e626d481e16782e75d54c2503b5dc32bd05f0f1ba33e568b88fd2d970929b719ecbb152f58f130a407c8830604b70ca",
    },
    {
        Algorithm = "sha512",
        Length = 128,
        Digest = "b73d1929aa615934e61a871596b3f3b33359f42b8175602e89f7e06e5f658a243667807ed300314b95cacdd579f3e33abdfbe351909519a846d465c59582f321",
    },
}

local MessageDigests: { { string } } = {
    { "abc", "900150983cd24fb0d6963f7d28e17f72" },
    { "", "d41d8cd98f00b204e9800998ecf8427e" },
    { Bytes.All, "e2c865db4162bed963bfaa9ef6ac18f0" },
    { string.rep("a", 55), "ef1772b6dff9a122358552954ad0df65" },
    { string.rep("a", 56), "3b0c8ac703f828b04c6c197006d17218" },
    { string.rep("a", 64), "014842d480b571495a4a0363793f7367" },
}

local Causes: { [string]: string } = {
    ["ca978112ca1bbdcafac231b39a23dc4da786eff8147c4e72b9807785afee48bb"] = "this is the digest of the text before the zero byte, so the length came from strlen",
    ["ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd"] = "this is a cut SHA-512 digest, but SHA-384 has its own initial values",
    ["4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45"] = "this is Keccak-256 with the old padding byte 0x01, not SHA3-256 with 0x06",
    ["18587dc2ea106b9a1563e32b3312421ca164c7f1f07bc922a9c83d77cea3a1e5d0c69910739025372dc14ac9642629379540c17e2a65b19d77aa511a9d00bb96"] = "this is Keccak-512 with the old padding byte 0x01, not SHA3-512 with 0x06",
}

local function Name(Test: Test, Algorithm: string): string
    return Crypt.Spell(Algorithm, function(Spelling: string): string
        return Test.Target("abc", Spelling)
    end)
end

local function Check(Test: Test, Algorithm: string, Text: string, Want: string, What: string): ()
    local Digest = Test:Runs(`crypt.hash with {Algorithm}`, Test.Target, Text, Name(Test, Algorithm))

    Bytes.Equal(Test, string.lower(Test:Type(Digest, "string", What)), Want, What, Causes)
end

local Definition: Types.Definition = {
    Name = "crypt.hash",
    Category = "Crypt",
    Tier = "Standard",
    Purpose = "Calculates a cryptographic digest of a string and returns it as hexadecimal text",
    Signature = "crypt.hash(Data: string, Algorithm: string): string",
    Cases = {
        {
            Name = "matches the digests of abc in NIST FIPS 180-4",
            Level = "Core",
            Expect = 'sha1, sha256, sha384 and sha512 of "abc" are the published values',
            Fix = "Select the algorithm from argument 2 and give the raw bytes of argument 1 to it. A digest that is short has a byte below 0x10 that was printed with %x, so use %02x on an unsigned char",
            Run = function(Test: Test)
                for _, v: { string } in Abc do
                    Check(Test, v[1], "abc", v[2], `the {v[1]} digest of "abc"`)
                end
            end,
        },
        {
            Name = "returns hexadecimal text",
            Level = "Core",
            Expect = "a sha256 digest is 64 hexadecimal digits, in upper or lower case",
            Fix = "Write each of the 32 digest bytes as two digits. Do not return the raw bytes (32 characters) or Base64 (44 characters)",
            Run = function(Test: Test)
                local Digest = Test:Runs("crypt.hash with sha256", Test.Target, Test:Random(), Name(Test, "sha256"))

                Test:Type(Digest, "string", "the digest")
                Test:Equal(#Digest, 64, "the length of the digest")
                Test:Equal(string.match(Digest, "^%x+$"), Digest, "the hexadecimal digits in the digest")
            end,
        },
        {
            Name = "hashes the bytes after a zero byte (computed SHA-256 vector)",
            Level = "Core",
            Expect = "sha256 of the three bytes a, 0, b covers all three bytes",
            Fix = "Read the data with luaL_checklstring and use its length. strlen and a std::string made from a char pointer stop at the first zero byte",
            Run = function(Test: Test)
                Check(
                    Test,
                    "sha256",
                    "a\0b",
                    "59b271ae1bbcb1d31d41929817f4b16fb439eb4f31520b5ad1d5ce98920a7138",
                    "the sha256 digest of a, 0, b"
                )
            end,
        },
        {
            Name = "hashes random data like Roblox (EncodingService)",
            Level = "Core",
            Expect = "sha256 of random bytes, of other random bytes and of the first bytes again gives the digests of EncodingService:ComputeBufferHash",
            Fix = "Calculate each digest from the data of this call, and reset the hash state first. A shared context that keeps the last data gives a new digest each time, and a cached result gives an old one",
            Run = function(Test: Test)
                local Service, First: string, Second: string =
                    Bytes.NeedEncodingService(Test), Bytes.Noise(100), Bytes.Noise(24)

                for _, Text: string in { First, Second, First } do
                    local Digest: buffer = Service:ComputeBufferHash(buffer.fromstring(Text), Enum.HashAlgorithm.Sha256)

                    Check(
                        Test,
                        "sha256",
                        Text,
                        Bytes.ToHex(buffer.tostring(Digest)),
                        `the sha256 digest of {#Text} random bytes`
                    )
                end
            end,
        },
        {
            Name = "accepts the lower-case names of the UNC standard",
            Level = "Strict",
            Expect = "the names sha1, sha256, sha384, sha512, sha3-256 and sha3-512 work as they are written here. MD5 has its own check",
            Fix = "Compare the algorithm name without case, and treat _ as -. Scripts that follow UNC write the names in lower case with a dash",
            Run = function(Test: Test)
                for _, v: string in { "sha1", "sha256", "sha384", "sha512", "sha3-256", "sha3-512" } do
                    Test:Type(
                        Test:Runs(`crypt.hash with the name {v}`, Test.Target, "abc", v),
                        "string",
                        `the result for the name {v}`
                    )
                end
            end,
        },
        {
            Name = "hashes an empty string (NIST CAVP)",
            Level = "Strict",
            Expect = "the empty string has the published digest of each algorithm",
            Fix = "Do not return early or raise an error when the length is 0. Run the final step of the hash with no data",
            Run = function(Test: Test)
                for _, v: { string } in Empty do
                    Check(Test, v[1], "", v[2], `the {v[1]} digest of the empty string`)
                end
            end,
        },
        {
            Name = "hashes binary messages (NIST CAVP short messages)",
            Level = "Strict",
            Expect = "four binary messages from the NIST test files, each with a zero byte, have the listed digests",
            Fix = "Pass the bytes without a text conversion. UTF-8 conversion, trimming and strlen all change binary data",
            Run = function(Test: Test)
                for _, v: { string } in Official do
                    Check(Test, v[1], Bytes.FromHex(v[2]), v[3], `the {v[1]} digest of the CAVP message {v[2]}`)
                end
            end,
        },
        {
            Name = "hashes all 256 byte values (computed vectors)",
            Level = "Strict",
            Expect = "the 256 bytes from 0 to 255 give the correct digest of each algorithm",
            Fix = "Load the message bytes as unsigned char. A signed char changes each byte above 127 when it is shifted into a word",
            Run = function(Test: Test)
                for _, v: { string } in Every do
                    Check(Test, v[1], Bytes.All, v[2], `the {v[1]} digest of all byte values`)
                end
            end,
        },
        {
            Name = "pads correctly at the block edge (computed vectors)",
            Level = "Strict",
            Expect = "messages of 55, 56 and 64 bytes (111, 112 and 128 for sha384 and sha512) have the correct digests",
            Fix = "Add one more block when less than 8 bytes remain for the length field, or less than 16 bytes in SHA-384 and SHA-512",
            Run = function(Test: Test)
                for _, v: Edge in Edges do
                    local What: string = `the {v.Algorithm} digest of {v.Length} bytes`

                    Check(Test, v.Algorithm, string.rep("a", v.Length), v.Digest, What)
                end
            end,
        },
        {
            Name = "supports MD5 (RFC 1321, then computed vectors)",
            Level = "Strict",
            Expect = 'md5 of "abc", of an empty string, of all 256 byte values and of 55, 56 and 64 bytes gives the correct digests',
            Fix = "Add MD5, because UNC names it in its list. It is only for old scripts and for checksums of files, not for security",
            Run = function(Test: Test)
                for _, v: { string } in MessageDigests do
                    Check(Test, "md5", v[1], v[2], `the md5 digest of {Bytes.Label(Test, v[1])}`)
                end
            end,
        },
        {
            Name = "implements SHA-3 and not Keccak (computed FIPS 202 vectors)",
            Level = "Strict",
            Expect = 'sha3-256 and sha3-512 of "abc" use the padding of the final FIPS 202 standard',
            Fix = "Use the domain byte 0x06. In Crypto++ use SHA3_256 and SHA3_512, not Keccak_256 and Keccak_512",
            Run = function(Test: Test)
                for _, v: { string } in Modern do
                    if not Test:Try(Test.Target, "abc", Name(Test, v[1])) then
                        Test:Skip(`{v[1]} is not supported. The check for the names of UNC counts this`)
                    end

                    Check(Test, v[1], "abc", v[2], `the {v[1]} digest of "abc"`)
                end
            end,
        },
        {
            Name = "gives a correct digest or no digest for optional names (FIPS 180-4, FIPS 202 and RFC 7693)",
            Level = "Strict",
            Expect = 'sha224, sha3-224, sha3-384 and blake2b (64 bytes, no key) give the correct digest of "abc", or raise an error if they are not supported',
            Fix = "Do not map a name that you do not support to a similar algorithm. Raise an error, or add the real algorithm",
            Run = function(Test: Test)
                for _, v: { string } in Optional do
                    local Success: boolean, Digest = Test:Try(Test.Target, "abc", Name(Test, v[1]))

                    if not Success or Digest == nil then
                        Test:Note(`{v[1]} is not supported, which is allowed`)
                        continue
                    end

                    Test:Equal(
                        string.lower(Test:Type(Digest, "string", `the {v[1]} digest`)),
                        v[2],
                        `the {v[1]} digest of "abc"`
                    )
                end
            end,
        },
        {
            Name = "refuses an unknown algorithm",
            Level = "Strict",
            Expect = 'the name "not-a-hash" raises an error or gives nil, and never a digest',
            Fix = "Remove the default branch of the algorithm lookup. A silent fallback to another hash gives digests that no other program can check",
            Run = function(Test: Test)
                Test:GivesNone("crypt.hash with an unknown algorithm", Test.Target, "abc", "not-a-hash")
            end,
        },
        {
            Name = "refuses data that is not text",
            Level = "Strict",
            Expect = "nil and a table as the data raise an error",
            Fix = "Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the result is a crash or the digest of an empty string",
            Run = function(Test: Test)
                local Algorithm: string = Name(Test, "sha256")

                Test:Rejects("crypt.hash of nil", Test.Target, nil, Algorithm)
                Test:Rejects("crypt.hash of a table", Test.Target, {}, Algorithm)
            end,
        },
        {
            Name = "hashes one million bytes (RFC 6234 test 3)",
            Level = "Strict",
            Expect = "sha256 of one million letters a is the published value",
            Fix = "Count the message length in a 64-bit value and in bits. Do not copy the data to a buffer of a fixed size on the stack",
            Run = function(Test: Test)
                Check(
                    Test,
                    "sha256",
                    string.rep("a", 1000000),
                    "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0",
                    "the sha256 digest of one million bytes"
                )
            end,
        },
        {
            Name = "gives the right result for new random data",
            Level = "Core",
            Expect = "the sha256 digest of data that nobody has seen before is right",
            Fix = "Hash the bytes of this call. A table of known digests does not have new data",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "crypt.hash", function(Input: string): unknown
                    return Test.Target(Input, "sha256")
                end)
            end,
        },
    },
}

return Definition
