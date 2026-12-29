local FastFlags = require("@finalUNC/Support/FastFlags")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"getfflagtype">

local function TypeOf(Test: Test, Full: string): string?
    for _, Name: string in { FastFlags.ShortName(Full), Full } do
        local Success: boolean, Value: any = pcall(Test.Target, Name)

        if Success and type(Value) == "string" and Value ~= "" and string.lower(Value) ~= "unknown" then
            return Value
        end
    end

    return nil
end

local function Known(Test: Test, Kind: string): (string, { string })
    local Names: { string } = {}

    for _, v: string in FastFlags.Names[Kind] do
        if TypeOf(Test, v) then
            table.insert(Names, v)
        end
    end

    if #Names == 0 then
        Test:Fail(
            `the type of {table.concat(FastFlags.Names[Kind], " or ")}, also without the prefix`,
            "a text that is not empty and not unknown",
            "another value or an error for each name"
        )
    end

    return TypeOf(Test, Names[1]) or "", Names
end

local Definition: Types.Definition = {
    Name = "getfflagtype",
    Category = "Miscellaneous",
    Tier = "Extended",
    Aliases = { "getfastflagtype" },
    Lane = "FastFlags",
    Purpose = "Returns the type of a Roblox fast flag as a text",
    Signature = "getfflagtype(Name: string): string",
    Cases = {
        {
            Name = "flags of one type give the same text",
            Level = "Core",
            Expect = "all true or false flags give the same type, and a second call gives it again",
            Fix = "Return a fixed text for each type of the FastVar registry, such as bool, int or string. Do not return the name or the value of the flag",
            Run = function(Test: Test)
                local One: string, Names: { string } = Known(Test, "boolean")

                for _, v: string in Names do
                    Test:Equal(TypeOf(Test, v), One, `the type of {v}`)
                end
            end,
        },
        {
            Name = "different types give different texts",
            Level = "Core",
            Expect = "a true or false flag, a number flag and a text flag give three different types",
            Fix = "Read the type field of the registry entry. Do not guess the type from the current value, because an empty text flag and a number flag can look alike",
            Run = function(Test: Test)
                local Boolean: string = Known(Test, "boolean")
                local Number: string = Known(Test, "number")
                local Text: string = Known(Test, "string")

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
                local Real: string = Known(Test, "boolean")

                Test:Differs(TypeOf(Test, `FFlag{Values.RandomName()}`), Real, "the type of a flag that does not exist")
            end,
        },
    },
}

return Definition
