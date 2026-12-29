local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"bit">

type Row = {
    Name: string,
    Arguments: { number },
    Want: number,
}

local Size: number = 2 ^ 32

local Rows: { [string]: { Row } } = {
    Logic = {
        { Name = "band", Arguments = { 0xF0, 0xCC }, Want = 192 },
        { Name = "bor", Arguments = { 0xF0, 0x0F }, Want = 255 },
        { Name = "bxor", Arguments = { 0xAA, 0xFF }, Want = 85 },
        { Name = "bnot", Arguments = { 0 }, Want = 0xFFFFFFFF },
        { Name = "bnot", Arguments = { 0xF0F0F0F0 }, Want = 0x0F0F0F0F },
    },
    Shift = {
        { Name = "lshift", Arguments = { 1, 8 }, Want = 256 },
        { Name = "lshift", Arguments = { 1, 31 }, Want = 0x80000000 },
        { Name = "rshift", Arguments = { 0x80000000, 31 }, Want = 1 },
        { Name = "arshift", Arguments = { 0x80000000, 31 }, Want = 0xFFFFFFFF },
        { Name = "arshift", Arguments = { 64, 2 }, Want = 16 },
    },
    Rotate = {
        { Name = "rol", Arguments = { 0x80000001, 1 }, Want = 3 },
        { Name = "ror", Arguments = { 1, 1 }, Want = 0x80000000 },
        { Name = "bswap", Arguments = { 0x12345678 }, Want = 0x78563412 },
    },
    Arithmetic = {
        { Name = "badd", Arguments = { 0xFFFFFFFF, 1 }, Want = 0 },
        { Name = "bsub", Arguments = { 0, 1 }, Want = 0xFFFFFFFF },
        { Name = "bmul", Arguments = { 65536, 65536 }, Want = 0 },
        { Name = "bmul", Arguments = { 0xFFFF, 0xFFFF }, Want = 0xFFFE0001 },
        { Name = "bmul", Arguments = { 0xFFFFFFFF, 0xFFFFFFFF }, Want = 1 },
        { Name = "bdiv", Arguments = { 7, 2 }, Want = 3 },
    },
    Many = {
        { Name = "band", Arguments = { 0xFF, 0x3C, 0x0F }, Want = 12 },
        { Name = "bor", Arguments = { 1, 2, 4 }, Want = 7 },
        { Name = "bxor", Arguments = { 1, 3, 7 }, Want = 5 },
        { Name = "badd", Arguments = { 1, 2, 3 }, Want = 6 },
    },
}

local function Call(Test: Test, Name: string, Arguments: { number }): unknown
    return Test:Runs(`bit.{Name}`, Test.Target[Name], table.unpack(Arguments))
end

local function Check(Test: Test, Group: string): ()
    local Missing: { string }, Checked: number = {}, 0

    for _, v: Row in Rows[Group] do
        if Test.Target[v.Name] == nil then
            table.insert(Missing, v.Name)
            continue
        end

        local Result: number = Test:Type(Call(Test, v.Name, v.Arguments), "number", `the result of bit.{v.Name}`)

        Checked += 1
        Test:Equal(Result % Size, v.Want, `bit.{v.Name}({table.concat(v.Arguments, ", ")}) as an unsigned number`)
    end

    if #Missing > 0 then
        Test:Note(`this bit library does not have {table.concat(Missing, ", ")}`)
    end

    if Checked == 0 then
        Test:Skip("this bit library has none of the functions of this check, and executors do not agree on the list")
    end
end

local function CheckLibrary(Test: Test): ()
    local Known: { [string]: boolean }, Count: number = { tobit = true, tohex = true }, 0

    Test:Type(Test.Target, "table", "bit")

    for _, Group: { Row } in Rows do
        for _, v: Row in Group do
            Known[v.Name] = true
        end
    end

    for Name: string in Known do
        if Test.Target[Name] ~= nil then
            Test:Type(Test.Target[Name], "function", `bit.{Name}`)
            Count += 1
        end
    end

    if Count == 0 then
        Test:Fail(
            "the functions of bit",
            "some of the functions band, bxor, lshift, badd and the others",
            "none of them"
        )
    end

    if not Test.Target.bxor then
        Test:Note(
            "this library has no bxor. Scripts for LuaJIT and Synapse X call it, so add band, bor, bxor and bnot too"
        )
    end
end

local Definition: Types.Definition = {
    Name = "bit",
    Category = "Miscellaneous",
    Tier = "Extended",
    IsValue = true,
    Purpose = "A table of functions for 32-bit integers, for scripts from LuaJIT and Synapse X",
    Signature = "bit: {band: (...number) -> number, bor: (...number) -> number, bxor: (...number) -> number, bnot: (number) -> number, ...}",
    Cases = {
        {
            Name = "is a table of functions",
            Level = "Core",
            Expect = "bit is a table with some of the known functions, such as band, bxor or badd. No list is the same in all executors",
            Fix = "Add a table with the name bit to the global environment. The functions of bit32 can do the work of band, bor, bxor and bnot",
            Run = CheckLibrary,
        },
        {
            Name = "combines bits",
            Level = "Core",
            Expect = "band, bor, bxor and bnot give the correct 32 bits. A signed result is also correct, so -1 counts as 4294967295",
            Fix = "Convert each argument to uint32_t, calculate, and push the result as a number. Convert a negative double through int64_t first",
            Run = function(Test: Test)
                Check(Test, "Logic")
            end,
        },
        {
            Name = "shifts bits",
            Level = "Strict",
            Expect = "lshift and rshift fill with zero bits, and arshift repeats the highest bit",
            Fix = "Use uint32_t for lshift and rshift, and int32_t for arshift. Use only the low 5 bits of the count",
            Run = function(Test: Test)
                Check(Test, "Shift")
            end,
        },
        {
            Name = "rotates bits and swaps bytes",
            Level = "Strict",
            Expect = "bits that leave rol or ror on one side come back on the other side, and bswap turns 12345678 into 78563412",
            Fix = "Use std::rotl, std::rotr and _byteswap_ulong on a uint32_t",
            Run = function(Test: Test)
                Check(Test, "Rotate")
            end,
        },
        {
            Name = "calculates in 32 bits",
            Level = "Strict",
            Expect = "badd, bsub and bmul continue at 0 after 4294967295, also for a product above 2^53, and bdiv(7, 2) gives 3",
            Fix = "Calculate with uint32_t and not with double. A double cannot hold the product of two large 32-bit numbers",
            Run = function(Test: Test)
                Check(Test, "Arithmetic")
            end,
        },
        {
            Name = "accepts more than two values",
            Level = "Strict",
            Expect = "band, bor, bxor and badd use all three arguments",
            Fix = "Loop from 1 to lua_gettop(L) and combine each argument with the result so far",
            Run = function(Test: Test)
                Check(Test, "Many")
            end,
        },
        {
            Name = "tohex and tobit convert a number",
            Level = "Strict",
            Expect = "tohex(255) gives ff or 000000ff, and tobit(0xFFFFFFFF) gives -1 or 4294967295",
            Fix = "Print the uint32_t with %x or %08x. The result is a text for tohex and a number for tobit",
            Run = function(Test: Test)
                local HasHex: boolean, HasBit: boolean = Test.Target.tohex ~= nil, Test.Target.tobit ~= nil

                if not HasHex and not HasBit then
                    Test:Skip("this bit library has no tohex and no tobit")
                end

                if HasHex then
                    local Text = Test:Type(Call(Test, "tohex", { 255 }), "string", "the result of bit.tohex(255)")

                    Test:OneOf(string.lower(Text), { "ff", "000000ff" }, "bit.tohex(255) in lower case")
                end

                if HasBit then
                    Test:OneOf(Call(Test, "tobit", { 0xFFFFFFFF }), { -1, 0xFFFFFFFF }, "bit.tobit(0xFFFFFFFF)")
                end
            end,
        },
        {
            Name = "survives a division by zero",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "bdiv(1, 0) raises an error or gives a number, and the game continues",
            Fix = "Check the divisor before the division. An integer division by zero is a processor exception, and it closes the client",
            Run = function(Test: Test)
                if Test.Target.bdiv == nil then
                    Test:Skip("this bit library has no bdiv")
                end

                local Success: boolean, Result: unknown = pcall(Test.Target.bdiv, 1, 0)

                Test:OneOf(Success and type(Result) or "error", { "error", "number" }, "the outcome of bit.bdiv(1, 0)")
            end,
        },
    },
}

return Definition
