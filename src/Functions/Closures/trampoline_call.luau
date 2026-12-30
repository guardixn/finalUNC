local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"trampoline_call">
type Function = ExecutorTypes.Function

local function NewCaller(): Function
    local Runs: number = 0

    return function(): number
        Runs += 1

        return Runs
    end
end

local function Entry(Caller: Function, Line: number): { func: Function, currentline: number }
    return {
        func = Caller,
        currentline = Line,
    }
end

local Definition: Types.Definition = {
    Name = "trampoline_call",
    Category = "Closures",
    Tier = "Optional",
    Aliases = { "trampolinecall" },
    Purpose = "Calls a function with a fake call stack and a chosen thread context",
    Signature = "trampoline_call(Target: (...any) -> ...any, CallStack: {{func: (...any) -> ...any, currentline: number}}, ThreadOptions: {script: Instance?, identity: number?, env: {[any]: any}?, thread: thread?}, ...: any): (boolean, ...any)",
    Cases = {
        {
            Name = "returns true and all results",
            Level = "Core",
            Expect = "true and then each result, with nil in the middle and at the end",
            Fix = "Pass the extra arguments with their real count, call with LUA_MULTRET, and put true in front of the results",
            Run = function(Test: Test)
                local Silent: number = 0

                Closures.Gives(
                    Test,
                    "the results for the arguments (nil, 2, nil)",
                    table.pack(true, "value", nil, 2, nil),
                    Test.Target,
                    Closures.Echo("value"),
                    {},
                    {},
                    nil,
                    2,
                    nil
                )

                local function Stay(): ()
                    Silent += 1
                end

                Closures.Gives(
                    Test,
                    "the results for a function that returns nothing",
                    table.pack(true),
                    Test.Target,
                    Stay,
                    {},
                    {}
                )
                Test:Equal(Silent, 1, "how often the function ran")
            end,
        },
        {
            Name = "shows the fake caller",
            Level = "Core",
            Expect = 'in the function, debug.info(2, "nlf") of a game script gives the name, the line and the function of the first entry',
            Fix = "Push a CallInfo for the entry before you call the function, set its func to the closure of the entry, and make its savedpc give the line in currentline. A plain pcall shows the real caller, and a new function with the same name is not the function of the entry",
            Run = function(Test: Test)
                local Info, Line: number, Runs: number = Witness.Game(Test).debug.info, Values.RandomNumber(1, 9999), 0

                local function LightLantern(): ()
                    Runs += 1
                end

                local function ReadCaller(): ...any
                    return Info(2, "nlf")
                end

                Closures.Gives(
                    Test,
                    "the caller that the function sees",
                    table.pack(true, "LightLantern", Line, LightLantern),
                    Test.Target,
                    ReadCaller,
                    { Entry(LightLantern, Line) },
                    {}
                )
            end,
        },
        {
            Name = "returns false and the error",
            Level = "Core",
            Expect = "an error in the function gives false and the same error value, a table or a string",
            Fix = "Run the function with lua_pcall and return the error object from the stack. Do not raise it again and do not turn it into a string",
            Run = function(Test: Test)
                local Problems: { any } = { { "an object" }, "a string" }

                for _, v: any in Problems do
                    local function Raise(): never
                        error(v, 0)
                    end

                    local Success, Problem = Test:Runs(
                        `a call of a function that raises a {type(v)}`,
                        Test.Target,
                        Raise,
                        {},
                        {}
                    )

                    Test:False(Success, `the first result for a function that raises a {type(v)}`)
                    Test:Equal(Problem, v, `the error value for a function that raises a {type(v)}`)
                end
            end,
        },
        {
            Name = "keeps the order of the callers",
            Level = "Strict",
            Expect = "the first entry is at level 2 and the second entry is at level 3",
            Fix = "The first entry is the direct caller. Push the CallInfo entries from the last entry to the first",
            Run = function(Test: Test)
                local Runs: number = 0

                local function FinalFirst(): ()
                    Runs += 1
                end

                local function FinalSecond(): ()
                    Runs += 2
                end

                local function ReadCallers(): ...any
                    local Name: string?, Line: number? = debug.info(2, "nl")

                    return Name, Line, debug.info(3, "nl")
                end

                Closures.Gives(
                    Test,
                    "the two callers that the function sees",
                    table.pack(true, "FinalFirst", 11, "FinalSecond", 22),
                    Test.Target,
                    ReadCallers,
                    { Entry(FinalFirst, 11), Entry(FinalSecond, 22) },
                    {}
                )
            end,
        },
        {
            Name = "the fake caller is only shown",
            Level = "Strict",
            Expect = "the function of the entry never runs",
            Fix = "Set ci->func to the closure of the entry. Do not call it to get it on the stack",
            Run = function(Test: Test)
                local Caller = NewCaller()

                Closures.Gives(
                    Test,
                    "the results of the call",
                    table.pack(true, "value"),
                    Test.Target,
                    Closures.Echo("value"),
                    { Entry(Caller, 3) },
                    {}
                )
                Test:Equal(Caller(), 1, "the run count of the fake caller after its first real call")
            end,
        },
        {
            Name = "calls C functions",
            Level = "Strict",
            Expect = "math.abs with -5 gives true and 5",
            Fix = "Use the normal call path of the VM for the function. Code that reads l.p breaks with a C closure",
            Run = function(Test: Test)
                Closures.Gives(
                    Test,
                    "the results for math.abs",
                    table.pack(true, 5),
                    Test.Target,
                    Closures.Natives.Absolute,
                    {},
                    {},
                    -5
                )
            end,
        },
        {
            Name = "uses the identity only for the call",
            Level = "Strict",
            Expect = "the function sees the identity from the options, and the caller keeps its own, also after an error",
            Fix = "Set the identity on the thread of the call. If you use the current thread, save the old identity and write it back after lua_pcall, for both results",
            Run = function(Test: Test)
                local GetIdentity = Test:Need("getthreadidentity")
                local Before = GetIdentity()
                local Wanted: number = Before == 2 and 3 or 2

                local function ReadIdentity(): number
                    return (GetIdentity())
                end

                local Options = {
                    identity = Wanted,
                }

                Closures.Gives(
                    Test,
                    "the identity in the function",
                    table.pack(true, Wanted),
                    Test.Target,
                    ReadIdentity,
                    {},
                    Options
                )
                Test:Equal(GetIdentity(), Before, "the identity of the caller after the call")
                Test:False((Test.Target(error, {}, {
                    identity = Wanted,
                }, "a string")), "the first result for a function that raises an error")
                Test:Equal(GetIdentity(), Before, "the identity of the caller after an error")
            end,
        },
        {
            Name = "sets the thread environment",
            Level = "Strict",
            Expect = "getfenv(0) in the function gives the table from the env option",
            Fix = "Write the table to L->gt of the thread that runs the function. Do not change env of the function itself, because other callers use it too",
            Run = function(Test: Test)
                local Environment: Closures.Environment = {}

                local Success, Found = Test:Runs("a call with the env option", Test.Target, function(): unknown
                    return getfenv(0)
                end, {}, {
                    env = Environment,
                })

                Test:True(Success, "the first result of the call")
                Test:Equal(Found, Environment, "the thread environment in the function")
            end,
        },
        {
            Name = "sets the calling script",
            Level = "Strict",
            Expect = "getcallingscript in the function gives the script from the options",
            Fix = "Write the script to the extra space of the thread that runs the function, where getcallingscript reads it",
            Run = function(Test: Test)
                local GetScript = Test:Need("getcallingscript")
                local Script = Test:Make("LocalScript")

                local function ReadScript(): Instance?
                    return (GetScript())
                end

                local Options = {
                    script = Script,
                }

                Closures.Gives(
                    Test,
                    "the calling script in the function",
                    table.pack(true, Script),
                    Test.Target,
                    ReadScript,
                    {},
                    Options
                )
            end,
        },
        {
            Name = "uses the given thread",
            Level = "Strict",
            Expect = "coroutine.running() in the function gives the thread from the options, and the body of that thread does not run",
            Fix = "Call the function on the lua_State of the thread and put its stack and status back after the call. Do not resume it",
            Run = function(Test: Test)
                local HasRun: boolean = false
                local Thread: thread = coroutine.create(function()
                    HasRun = true
                end)

                local function ReadThread(): thread
                    return coroutine.running()
                end

                local Options = {
                    thread = Thread,
                }

                Closures.Gives(
                    Test,
                    "the running thread in the function",
                    table.pack(true, Thread),
                    Test.Target,
                    ReadThread,
                    {},
                    Options
                )
                Test:False(HasRun, "whether the body of the thread ran")
                Test:Equal(coroutine.status(Thread), "suspended", "the state of the thread after the call")
            end,
        },
        {
            Name = "rejects bad arguments",
            Level = "Strict",
            Expect = "a missing function, a missing call stack, a number as an entry and an identity that is a string raise an error",
            Fix = "Check the function, both tables and each field before you change the stack, and use luaL_error. Do not return false, because false means that the function itself failed",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                Test:Rejects("a call with nil as the function", Test.Target, nil, {}, {})
                Test:Rejects("a call without a call stack", Test.Target, Target)
                Test:Rejects("a call with a number as an entry", Test.Target, Target, { 5 }, {})
                Test:Rejects("a call with a string as the identity", Test.Target, Target, {}, {
                    identity = "x",
                })
            end,
        },
        {
            Name = "works after 50 bad calls",
            Level = "Strict",
            Expect = "a normal call still gives its results after 50 calls with a number as an entry",
            Fix = "Check all entries before you push the first fake CallInfo. An error in the middle leaves frames on the stack",
            Run = function(Test: Test)
                local Stack: { any } = { Entry(Closures.Natives.Absolute, 1), 5 }

                for _ = 1, 50 do
                    Test:Try(Test.Target, Closures.Echo("value"), Stack, {})
                end

                Closures.Gives(
                    Test,
                    "the results of a normal call",
                    table.pack(true, "value", 5),
                    Test.Target,
                    Closures.Echo("value"),
                    {},
                    {},
                    5
                )
            end,
        },
    },
}

return Definition
