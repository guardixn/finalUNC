local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local LiveScripts = require("@finalUNC/Support/Scripts/LiveScripts")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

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
            Name = "knows a new coroutine of the game script",
            Level = "Core",
            Expect = "a game script makes a coroutine that runs getcallingscript itself. This thread has no Luau function on its stack, and the result is still the game script",
            Fix = "Read the script reference in the data behind lua_State.userdata. A new thread copies it from its parent. A search for a game function on the stack finds nothing here",
            Run = function(Test: Test)
                local Wrap = Witness.Game(Test).coroutine.wrap
                local Result = Witness.Run(Test, function(): unknown
                    return Wrap(Test.Target)()
                end)

                Test:Type(Result, "Instance", "the calling script in a new coroutine")
                Test:True(Scripts.Owns(Result), "the result is the game script that made the coroutine")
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
                local Results: { ExecutorTypes.Table } = {}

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

                for _, v: ExecutorTypes.Table in Results do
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
                local Result = LiveScripts.CallWithFalseScript(Test, Test.Target)

                Test:Equal(Result, nil, "the calling script on the executor thread")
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
                    function(): (boolean, boolean, unknown)
                        local Show = Scripts.HideScript(Test)
                        local Success: boolean, Result: unknown = pcall(Test.Target)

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
