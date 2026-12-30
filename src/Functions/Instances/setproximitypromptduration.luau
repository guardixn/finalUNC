local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"setproximitypromptduration">

local Definition: Types.Definition = {
    Name = "setproximitypromptduration",
    Category = "Instances",
    Tier = "Optional",
    Aliases = { "set_proximity_prompt_duration" },
    Purpose = "Writes the HoldDuration of a ProximityPrompt",
    Signature = "setproximitypromptduration(Prompt: ProximityPrompt, Duration: number): ()",
    Cases = {
        {
            Name = "changes HoldDuration",
            Level = "Core",
            Expect = "HoldDuration is the number of the call, a random one with a fraction such as 3.5",
            Fix = "Write the HoldDuration property of the prompt. Do not keep the number in a table of your own",
            Run = function(Test: Test)
                local Prompt, Duration: number = Test:Make("ProximityPrompt"), Values.RandomNumber(1, 400) + 0.5

                Test:Runs(`setproximitypromptduration with {Duration}`, Test.Target, Prompt, Duration)
                Test:Equal(Prompt.HoldDuration, Duration, "HoldDuration after the call")
            end,
        },
        {
            Name = "accepts 0",
            Level = "Strict",
            Expect = "HoldDuration goes from 5 to 0, so the prompt needs no hold",
            Fix = "Do not read 0 as a missing argument. Use luaL_checknumber for argument 2",
            Run = function(Test: Test)
                local Prompt = Test:Make("ProximityPrompt", {
                    HoldDuration = 5,
                })

                Test:Runs("setproximitypromptduration with 0", Test.Target, Prompt, 0)
                Test:Equal(Prompt.HoldDuration, 0, "HoldDuration after the call")
            end,
        },
        {
            Name = "changes only the prompt that you give",
            Level = "Strict",
            Expect = "HoldDuration of a second prompt stays 5",
            Fix = "Write the member of the given object. Do not change the default value of the class",
            Run = function(Test: Test)
                local First, Second =
                    Test:Make("ProximityPrompt"), Test:Make("ProximityPrompt", {
                        HoldDuration = 5,
                    })

                Test:Runs("setproximitypromptduration with 2", Test.Target, First, 2)
                Test:Equal(First.HoldDuration, 2, "HoldDuration of the first prompt")
                Test:Equal(Second.HoldDuration, 5, "HoldDuration of the second prompt")
            end,
        },
        {
            Name = "rejects a value that is not a ProximityPrompt",
            Level = "Strict",
            Expect = "nil, a string and a table each raise an error",
            Fix = "Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror",
            Run = function(Test: Test)
                Test:Rejects("setproximitypromptduration with nil", Test.Target, nil, 1)
                Test:Rejects("setproximitypromptduration with a string", Test.Target, "ProximityPrompt", 1)
                Test:Rejects("setproximitypromptduration with a table", Test.Target, {}, 1)
            end,
        },
        {
            Name = "rejects an Instance of a wrong class",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a Part in place of the ProximityPrompt raises an error",
            Fix = 'Check IsA("ProximityPrompt") before you write the member. A write to a wrong class corrupts memory',
            Run = function(Test: Test)
                Test:Rejects("setproximitypromptduration with a Part", Test.Target, Test:Make("Part"), 1)
            end,
        },
    },
}

return Definition
