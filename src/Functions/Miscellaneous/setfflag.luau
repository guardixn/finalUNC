local FastFlags = require("@finalUNC/Support/Client/FastFlags")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"setfflag">

local function TryValue(Test: Test, Kind: FastFlags.Kind, Flag: FastFlags.Flag, Value: string): string?
    Test:Defer(function(): ()
        FastFlags.Write(Test.Target, Kind, Flag.Name, Flag.Value)
    end)

    return FastFlags.Write(Test.Target, Kind, Flag.Name, Value)
end

local function ExplainRefusals(Test: Test, Kind: FastFlags.Kind, Refusals: { string }): never
    if #Refusals == 0 then
        Test:Skip("getfflag could not read one of the flags that this check knows, so nothing was changed")
    elseif Kind == "string" then
        Test:Skip("setfflag refused the only text flag that this check knows, and an executor may refuse a flag")
    end

    return Test:Fail(
        "setfflag on flags that Roblox lets each user change",
        "at least one flag that changes",
        table.concat(Refusals, ", ")
    )
end

local function Change(Test: Test, Kind: FastFlags.Kind, Want: (Old: string) -> string): FastFlags.Flag
    local GetFlag, Refusals: { string } = Test:Need("getfflag"), {}

    for _, Full: string in FastFlags.Changeable[Kind] do
        local Flag: FastFlags.Flag? = FastFlags.Find(GetFlag, Kind, { Full })

        if not Flag then
            continue
        end

        local Value: string = Want(Flag.Value)
        local Refusal: string? = TryValue(Test, Kind, Flag, Value)

        if not Refusal then
            Test:Equal(FastFlags.Read(GetFlag, Kind, Flag.Name), Value, `the value of {Flag.Name} after setfflag`)

            return Flag
        end

        table.insert(Refusals, `{Refusal} for {Flag.Name}`)
    end

    return ExplainRefusals(Test, Kind, Refusals)
end

local function Opposite(Old: string): string
    return Old == "true" and "false" or "true"
end

local Definition: Types.Definition = {
    Name = "setfflag",
    Category = "Miscellaneous",
    Tier = "Extended",
    Aliases = { "setfastflag" },
    Lane = "FastFlags",
    Purpose = "Changes the value of a Roblox fast flag until the game closes",
    Signature = "setfflag(Name: string, Value: string): boolean?",
    Cases = {
        {
            Name = "changes the value that Roblox uses",
            Level = "Core",
            Expect = "getfflag and settings():GetFVariable both give the opposite value after setfflag, and getfflag gives the old value after a second setfflag",
            Fix = "Find the flag in the FastVar registry of the client and write the new value into its memory. A private table in the executor agrees with getfflag, but the engine never sees the change. Accept the value as text and convert it to the type of the flag. The checks try the text first, and then a boolean or a number, which Real needs",
            Run = function(Test: Test)
                local Flag: FastFlags.Flag = Change(Test, "boolean", Opposite)
                local Refusal: string? = FastFlags.Write(Test.Target, "boolean", Flag.Name, Flag.Value)

                Test:Equal(Refusal, nil, "the refusal of the second setfflag")
                Test:Equal(
                    FastFlags.Read(Test:Need("getfflag"), "boolean", Flag.Name),
                    Flag.Value,
                    `the value of {Flag.Name} after the second setfflag`
                )
                FastFlags.Write(Test.Target, "boolean", Flag.Name, Opposite(Flag.Value))
                Test:Equal(
                    FastFlags.ReadFromEngine(Test, Flag.Full),
                    Opposite(Flag.Value),
                    `the value of {Flag.Full} that Roblox uses`
                )
            end,
        },
        {
            Name = "changes a number flag",
            Level = "Strict",
            Expect = "getfflag gives the old number plus 1 after setfflag",
            Fix = "Convert the text to a 32-bit integer for an integer flag, and write 4 bytes. A pointer to the text in this place gives a random number",
            Run = function(Test: Test)
                Change(Test, "number", function(Old: string): string
                    return tostring((tonumber(Old) or 0) + 1)
                end)
            end,
        },
        {
            Name = "keeps a text flag exactly",
            Level = "Strict",
            Expect = "getfflag gives the same text, with the same upper and lower case letters",
            Fix = "Assign to the std::string of the flag, so that its length and its buffer agree. Do not copy the characters over the old buffer, and do not change the case",
            Run = function(Test: Test)
                local Text: string = `{Values.RandomName(20)} {Values.RandomName(20)}`

                Change(Test, "string", function(): string
                    return Text
                end)
            end,
        },
        {
            Name = "rejects a missing name",
            Level = "Strict",
            Expect = "setfflag(nil, Value) raises an error",
            Fix = "Read both arguments with luaL_checkstring before the lookup. A null pointer in the lookup can crash the game",
            Run = function(Test: Test)
                Test:Rejects("setfflag(nil, Value)", Test.Target, nil, "true")
            end,
        },
    },
}

return Definition
