local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getproximitypromptduration">

local Definition: Types.Definition = {
    Name = "getproximitypromptduration",
    Category = "Instances",
    Tier = "Optional",
    Aliases = { "get_proximity_prompt_duration" },
    Purpose = "Reads the HoldDuration of a ProximityPrompt",
    Signature = "getproximitypromptduration(Prompt: ProximityPrompt): number",
    Cases = {
        {
            Name = "returns HoldDuration",
            Level = "Core",
            Expect = "the number that this check wrote to HoldDuration, a random one with a fraction such as 7.25",
            Fix = "Read the HoldDuration property of the prompt and push it as a number. Do not return the default of 0",
            Run = function(Test: Test)
                local Duration: number = Values.RandomNumber(1, 400) + 0.25
                local Prompt = Test:Make("ProximityPrompt", {
                    HoldDuration = Duration,
                })
                local Result = Test:Runs("getproximitypromptduration with a prompt", Test.Target, Prompt)

                Test:Equal(Result, Duration, "the return value")
            end,
        },
        {
            Name = "follows a change of HoldDuration",
            Level = "Strict",
            Expect = "0 for a new prompt, and 0.5 after HoldDuration = 0.5",
            Fix = "Read the property on each call. Do not keep the first value, and do not round it to a whole number",
            Run = function(Test: Test)
                local Prompt = Test:Make("ProximityPrompt")

                Test:Equal(Test.Target(Prompt), 0, "the value of a new prompt")
                Prompt.HoldDuration = 0.5
                Test:Equal(Test.Target(Prompt), 0.5, "the value after the change")
            end,
        },
        {
            Name = "rejects a value that is not a ProximityPrompt",
            Level = "Strict",
            Expect = "a Part, nil and a string each raise an error",
            Fix = 'Check the Instance tag and then IsA("ProximityPrompt") before you read the member',
            Run = function(Test: Test)
                Test:Rejects("getproximitypromptduration with nil", Test.Target, nil)
                Test:Rejects("getproximitypromptduration with a string", Test.Target, "ProximityPrompt")
                Test:Rejects("getproximitypromptduration with a Part", Test.Target, Test:Make("Part"))
            end,
        },
    },
}

return Definition
