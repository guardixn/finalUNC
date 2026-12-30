local Teleport = require("@finalUNC/Support/Client/Teleport")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"queueonteleport">

local function CheckTime(Test: Test, When: string?, What: string): ()
    if When == "early" then
        Test:Fail(What, "after the teleport", "before the teleport, in the old game session")
    end

    if When ~= "late" then
        Test:Fail(What, "after the teleport", "never")
    end

    Test:Equal(When, "late", What)
end

local Definition: Types.Definition = {
    Name = "queueonteleport",
    Category = "Miscellaneous",
    Tier = "Standard",
    Aliases = { "queue_on_teleport", "queueteleport", "syn.queue_on_teleport", "queue_on_tp", "queueontp" },
    Lane = "Teleport",
    Timeout = 30,
    Purpose = "Stores Luau code that runs after the next teleport",
    Signature = "queueonteleport(Code: string): ()",
    Blind = "Without the Teleport setting, the checks cannot prove that the code runs after a teleport",
    Cases = {
        {
            Name = "adds the code to the queue",
            Level = "Core",
            Expect = "a call with a text raises no error and does not give the text back. If getteleportqueue exists, it has the code after the call",
            Fix = "Read the text with luaL_checklstring, append a copy to a list in the native part of the executor, and return 0 from the C function. getteleportqueue must return the same list",
            Run = function(Test: Test)
                Teleport.Keep(Test)

                local Code: string = Teleport.NewCode()

                Test:Differs(Test:Runs("the call with a comment as code", Test.Target, Code), Code, "the return value")

                if Test:Find("getteleportqueue") then
                    Test:Differs(Teleport.Find(Test, Code), nil, "the position of the code in the queue")
                end

                Teleport.NeedProof(Test)
            end,
        },
        {
            Name = "does not run the code before the teleport",
            Level = "Strict",
            Expect = "code that sets a value in shared does not run in the first quarter of a second after the call",
            Fix = "Only store the text. Compile and run it after the teleport, when the new DataModel is ready",
            Run = function(Test: Test)
                local Name: string = Values.RandomName()

                Teleport.Keep(Test)
                Test:Defer(function(): ()
                    shared[Name] = nil
                end)
                Test.Target(`shared.{Name} = true`)
                Test:False(
                    Test:Until(function(): unknown
                        return shared[Name]
                    end, 0.25),
                    "the code ran before the teleport"
                )
            end,
        },
        {
            Name = "keeps each queued code in order",
            Level = "Strict",
            Expect = "two calls give two entries, and the first one stays first",
            Fix = "Store the codes in a list and append each new one at the end. One text variable keeps only the last code",
            Run = function(Test: Test)
                Test:Need("getteleportqueue")
                Teleport.Keep(Test)

                local One: string, Two: string = Teleport.NewCode(), Teleport.NewCode()

                Test.Target(One)
                Test.Target(Two)

                local First: number = Test:Type(Teleport.Find(Test, One), "number", "the position of the first code")
                local Second: number = Test:Type(Teleport.Find(Test, Two), "number", "the position of the second code")

                Test:True(First < Second, "the first code is before the second code")
            end,
        },
        {
            Name = "rejects a missing code",
            Level = "Strict",
            Expect = "queueonteleport(nil) raises an error",
            Fix = "Read the argument with luaL_checklstring. Without the check, the text nil can enter the queue and raise a syntax error after the teleport",
            Run = function(Test: Test)
                Teleport.Protect(Test)
                Test:Rejects("queueonteleport(nil)", Test.Target, nil)
            end,
        },
        {
            Name = "runs the code after a teleport",
            Level = "Core",
            OptIn = "Teleport",
            Expect = "the queued code runs in the new game session and can write a file",
            Fix = "Keep the queue outside the Lua state, because the teleport destroys that state. After the new DataModel is ready, compile each code and run it in a new thread with the globals of the executor",
            Run = function(Test: Test)
                CheckTime(Test, Teleport.Results(Test).First, "the time when the queued code ran")
            end,
        },
        {
            Name = "runs each queued code",
            Level = "Strict",
            OptIn = "Teleport",
            Expect = "two codes that were queued before one teleport both run",
            Fix = "Store the codes in a list and run each entry in its own thread. One text variable keeps only the last code",
            Run = function(Test: Test)
                local Results = Teleport.Results(Test)

                CheckTime(Test, Results.First, "the time when the first code ran")
                CheckTime(Test, Results.Second, "the time when the second code ran")
            end,
        },
    },
}

return Definition
