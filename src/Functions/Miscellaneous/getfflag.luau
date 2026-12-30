local FastFlags = require("@finalUNC/Support/Client/FastFlags")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getfflag">

local function NeedFlag(Test: Test, Kind: FastFlags.Kind, Want: string): FastFlags.Flag
    local Names: { string } = FastFlags.Changeable[Kind]

    return FastFlags.Find(Test.Target, Kind, Names)
        or Test:Fail(
            `the value of {table.concat(Names, " or ")}, also without the prefix`,
            Want,
            "another value, nil or an error for each name"
        )
end

local Definition: Types.Definition = {
    Name = "getfflag",
    Category = "Miscellaneous",
    Tier = "Extended",
    Aliases = { "getfastflag" },
    Lane = "FastFlags",
    Purpose = "Reads the value of a Roblox fast flag",
    Signature = "getfflag(Name: string): string",
    Cases = Proof.AfterEach(FastFlags.NeedEngine, {
        {
            Name = "gives the value that Roblox uses",
            Level = "Core",
            Expect = "true or false for a flag of this type and a number for an integer flag, and both values are the same as in settings():GetFVariable",
            Fix = "Find the flag by its name in the FastVar registry of the client, read its memory at each call, and convert it by the type of the entry. Accept the short name or the name with its prefix, such as FFlag, and say in your docs which one is correct",
            Run = function(Test: Test)
                local Flags: { FastFlags.Flag } = {
                    NeedFlag(Test, "boolean", "true or false, as a text or as a boolean"),
                    NeedFlag(Test, "number", "a number or a number as text"),
                }

                for _, v: FastFlags.Flag in Flags do
                    Test:Equal(v.Value, FastFlags.ReadFromEngine(Test, v.Full), `the value of {v.Name}`)
                end
            end,
        },
        {
            Name = "does not invent a value for an unknown flag",
            Level = "Core",
            Expect = "an error, nil, false or an empty text for a random name, with and without FFlag in front",
            Fix = "When the registry has no entry with this name, raise an error or return nil. A text such as nil, False or 0 looks like a real value",
            Run = function(Test: Test)
                local Short: string = Values.RandomName()

                for _, Name: string in { Short, `FFlag{Short}` } do
                    local Success: boolean, Value: unknown = pcall(Test.Target, Name)

                    if not Success or Value == nil or Value == false then
                        Value = ""
                    end

                    Test:Equal(Value, "", "the value of an unknown flag")
                end
            end,
        },
        {
            Name = "rejects a missing name",
            Level = "Strict",
            Expect = "getfflag(nil) raises an error",
            Fix = "Read the name with luaL_checkstring. A null pointer in the lookup can crash the game",
            Run = function(Test: Test)
                Test:Rejects("getfflag(nil)", Test.Target, nil)
            end,
        },
    }),
}

return Definition
