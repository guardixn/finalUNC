local LiveScripts = require("@finalUNC/Support/LiveScripts")
local Scripts = require("@finalUNC/Support/Scripts")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

type Test = Types.TestOf<"getcallingscript">

local Definition: Types.Definition = {
    Name = "getcallingscript",
    Category = "Scripts",
    Tier = "Standard",
    Purpose = "Returns the game script whose code runs now, for use inside hooks",
    Signature = "getcallingscript(): (BaseScript | ModuleScript)?",
    Cases = {
        {
            Name = "finds the game script that calls",
            Level = "Core",
            Expect = "in a function that a game script calls, the result is this game script",
            Fix = "Read the script reference in the data behind lua_State.userdata of the running thread. Do not use the environment of the function that calls, because in a hook that is your own function",
            Run = function(Test: Test)
                local Result = Test:Type(Witness.Run(Test, Test.Target), "Instance", "the calling script")

                Test:True(Scripts.Owns(Result), "the result is the game script that called")
            end,
        },
        {
            Name = "gives nil on an executor thread",
            Level = "Core",
            Expect = "a call from this check gives nil",
            Fix = "If the running thread belongs to the executor, return nil. If your executor uses a hidden LocalScript, do not return it",
            Run = function(Test: Test)
                Test:Equal(Test:Runs("getcallingscript", Test.Target), nil, "the calling script on the executor thread")
                Scripts.NeedGameCall(Test)
            end,
        },
        {
            Name = "gives nil on new executor threads",
            Level = "Strict",
            Expect = "a coroutine and a task.defer thread of the executor give nil",
            Fix = "A new thread copies the script reference of its parent. Make sure that the parent thread of the executor has none",
            Run = function(Test: Test)
                local Results: { any } = {}

                local function Call(): ()
                    table.insert(Results, table.pack(pcall(Test.Target)))
                end

                coroutine.resume(coroutine.create(Call))
                task.defer(Call)
                Test:True(
                    Test:Until(function(): boolean
                        return #Results == 2
                    end),
                    "both calls returned"
                )

                for _, v: any in Results do
                    Test:True(v[1], "getcallingscript returned without an error")
                    Test:Equal(v[2], nil, "the calling script on a new thread")
                end

                Scripts.NeedGameCall(Test)
            end,
        },
        {
            Name = "ignores a false script global",
            Level = "Strict",
            Expect = "executor code whose global script is a LocalScript still gets nil",
            Fix = "Do not read the global script from lua_State.gt or from the environment of the caller. Any code can write that global",
            Run = function(Test: Test)
                local Results = LiveScripts.RunAs(Test, function(): any
                    return Test.Target()
                end)

                Test:True(Results ~= nil and Results[1], "getcallingscript returned without an error")
                Test:Equal(Results[2], nil, "the calling script on the executor thread")
                Scripts.NeedGameCall(Test)
            end,
        },
        {
            Name = "works when the script global is nil",
            Level = "Strict",
            Expect = "a game script that has no script global is still found",
            Fix = "The global script is a normal value that game code can remove to hide itself. Use the reference that the engine stores for each thread",
            Run = function(Test: Test)
                local HasHidden: boolean, Success: boolean, Result = Witness.Run(
                    Test,
                    function(): (boolean, boolean, any)
                        local Show = Scripts.HideScript(Test)
                        local Success: boolean, Result: any = pcall(Test.Target)

                        if Show then
                            Show()
                        end

                        return Show ~= nil, Success, Result
                    end
                )

                if not HasHidden then
                    Test:Unproven(
                        "the script global of the game script that calls the check cannot be changed in this game"
                    )
                end

                Test:True(Success, "getcallingscript returned without an error")
                Test:Type(Result, "Instance", "the calling script while the script global is nil")
                Test:True(Scripts.Owns(Result), "the result is the game script that called")
            end,
        },
    },
}

return Definition
