local FastFlags = require("@finalUNC/Support/Client/FastFlags")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getfflagtype">

local SampleSize: number = 5

local function TypeOf(Test: Test, Full: string): string?
    for _, Name: string in { FastFlags.ShortName(Full), Full } do
        local Success: boolean, Value: unknown = pcall(Test.Target, Name)

        if Success and type(Value) == "string" and Value ~= "" and string.lower(Value) ~= "unknown" then
            return Value
        end
    end

    return nil
end

local function SharedType(Test: Test, Kind: FastFlags.Kind): string
    local Shared: string?, Missing: { string } = nil, {}

    for _, v: string in FastFlags.Choose(Test, Kind, SampleSize) do
        local Type: string? = TypeOf(Test, v)

        if Type then
            Shared = Test:Equal(Type, Shared or Type, `the type of {v}`)
        else
            table.insert(Missing, v)
        end
    end

    if not Shared or #Missing > SampleSize / 2 then
        return Test:Fail(
            `the types of {SampleSize} flags that Roblox has now, also without FFlag, FInt or FString`,
            "a text for each of them that is not empty and not unknown",
            `none for {table.concat(Missing, ", ")}`
        )
    end

    return Shared
end

local Definition: Types.Definition = {
    Name = "getfflagtype",
    Category = "Miscellaneous",
    Tier = "Optional",
    Aliases = { "getfastflagtype" },
    Lane = "FastFlags",
    Purpose = "Returns the type of a Roblox fast flag as a text",
    Signature = "getfflagtype(Name: string): string",
    Cases = {
        {
            Name = "flags of one type give the same text",
            Level = "Core",
            Expect = "five random flags of each type (true or false, number, text) that Roblox has now give one text for each type",
            Fix = "Return a fixed text for each type of the FastVar registry, such as bool, int or string. Do not return the name or the value of the flag, and do not keep your own list of flags",
            Run = function(Test: Test)
                SharedType(Test, "boolean")
                SharedType(Test, "number")
                SharedType(Test, "string")
            end,
        },
        {
            Name = "different types give different texts",
            Level = "Core",
            Expect = "a true or false flag, a number flag and a text flag give three different types",
            Fix = "Read the type field of the registry entry. Do not guess the type from the current value, because an empty text flag and a number flag can look alike",
            Run = function(Test: Test)
                local Boolean: string, Number: string, Text: string =
                    SharedType(Test, "boolean"), SharedType(Test, "number"), SharedType(Test, "string")

                Test:Differs(Number, Boolean, "the type of a number flag")
                Test:Differs(Text, Boolean, "the type of a text flag")
                Test:Differs(Text, Number, "the type of a text flag")
            end,
        },
        {
            Name = "gives no type for an unknown flag",
            Level = "Core",
            Expect = "a random name that starts with FFlag raises an error, or gives nil or the text unknown, but not the type of a real flag",
            Fix = "Look the name up in the FastVar registry, and raise an error when it has no entry. The start of a name, such as FFlag or FInt, does not prove that the flag exists",
            Run = function(Test: Test)
                local Real: string = SharedType(Test, "boolean")

                Test:Differs(TypeOf(Test, `FFlag{Values.RandomName()}`), Real, "the type of a flag that does not exist")
            end,
        },
    },
}

return Definition
