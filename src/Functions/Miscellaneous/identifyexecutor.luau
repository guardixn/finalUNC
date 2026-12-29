local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"identifyexecutor">

local Definition: Types.Definition = {
    Name = "identifyexecutor",
    Category = "Miscellaneous",
    Tier = "Standard",
    Aliases = { "getexecutorname" },
    Purpose = "Returns the name and the version of the executor",
    Signature = "identifyexecutor(): (string, string)",
    Cases = {
        {
            Name = "returns a name and a version",
            Level = "Core",
            Expect = "two strings, and the name is not empty",
            Fix = "Push two values with lua_pushstring and return 2 from the C function. Push the version as text, not as a number",
            Run = function(Test: Test)
                local Name, Version = Test:Runs("the call", Test.Target)

                Test:Type(Name, "string", "the first result, the name")
                Test:Differs(Name, "", "the name")

                if Test.TargetName == "getexecutorname" and Version == nil then
                    Test:Note(
                        "this executor has only getexecutorname, which gives no version. Add identifyexecutor with both results"
                    )
                    return
                end

                Test:Type(Version, "string", "the second result, the version")
            end,
        },
        {
            Name = "gives the same result on each call",
            Level = "Strict",
            Expect = "ten calls return the same name and the same version",
            Fix = "Store both strings one time when the executor starts. Do not make them from a random value or from the clock",
            Run = function(Test: Test)
                local Name, Version = Test.Target()

                Test:Type(Name, "string", "the name")

                for _ = 1, 9 do
                    local NextName, NextVersion = Test.Target()

                    Test:Equal(NextName, Name, "the name in a later call")
                    Test:Equal(NextVersion, Version, "the version in a later call")
                end
            end,
        },
        {
            Name = "ignores arguments",
            Level = "Strict",
            Expect = "a call with an argument returns the same name",
            Fix = "Push the stored name. Do not return the value at stack index 1, which is the argument of the script",
            Run = function(Test: Test)
                local Name = Test.Target()

                Test:Equal(
                    (Test:Runs("the call with an argument", Test.Target, Test:Random())),
                    Name,
                    "the name from a call with an argument"
                )
            end,
        },
        {
            Name = "both names agree",
            Level = "Strict",
            Expect = "identifyexecutor and getexecutorname return the same name",
            Fix = "Register one C function under both names, so a new version cannot change only one of them",
            Run = function(Test: Test)
                local Missing: string = "this executor has only one of the two names"
                local One = Test:Find("identifyexecutor") or Test:Skip(Missing)
                local Two: () -> ...unknown = Test:Has("getexecutorname") or Test:Skip(Missing)

                Test:Equal((Two()), (One()), "the name from getexecutorname")
            end,
        },
    },
}

return Definition
