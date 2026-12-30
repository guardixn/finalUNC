local Actors = require("@finalUNC/Support/Actors/Actors")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"runonactor">

local WatchGameCall: string = [[if not checkcaller or not hookmetamethod or not getnamecallmethod then
        return
    end
    local Actor, Caller, Old = Report.Actor.Value, nil, nil
    Old = hookmetamethod(game, "__namecall", function(Self, ...)
        if Self == Actor and getnamecallmethod() == "SetAttribute" then
            Caller = checkcaller()
        end
        return Old(Self, ...)
    end)
    Report:SetAttribute("Hooked", true)
    repeat
        task.wait()
    until Caller ~= nil or os.clock() - Begin > 4
    hookmetamethod(game, "__namecall", Old)
    Report:SetAttribute("Caller", Caller)]]

local Definition: Types.Definition = {
    Name = "runonactor",
    Category = "Actors",
    Tier = "Standard",
    Aliases = { "run_on_actor", "actor.runonactor", "syn.run_on_actor" },
    Purpose = "Runs Luau source in the Luau state of an Actor, with extra values as its arguments",
    Signature = "runonactor(Target: Actor, Source: string, ...: any): ()",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "runs the source",
            Level = "Core",
            Expect = "the source starts in a few seconds and can write an attribute to an Instance",
            Fix = "Compile the source for the VM of the Actor, load it on a thread of that VM, and resume it through the scheduler of that VM. If only an active Actor works, get its state from ScriptContext first, because the engine makes that state on demand",
            Run = function(Test: Test)
                local Token: string = Test:Random()
                local Session = Actors.Launch(Test, {
                    Body = [[Report:SetAttribute("Value", Report:GetAttribute("Token"))]],
                    Values = {
                        Token = Token,
                    },
                })

                if Session.Source == "Lobby" then
                    Test:Note("The checks used an active Actor of the finalUNC lobby")
                elseif Session.Source == "Script" then
                    Test:Note("A new Actor worked only after it contained a LocalScript")
                elseif Session.Source == "Game" then
                    Test:Note("Only an active Actor of the game worked. A new Actor with a LocalScript did not work")
                end

                Actors.Finish(Test, Session.Report)
                Test:Equal(Session.Report:GetAttribute("Value"), Token, "the attribute that the source wrote")
            end,
        },
        {
            Name = "runs in a VM that is not the main VM",
            Level = "Core",
            Expect = "the source does not see a key that the main state put in shared and in _G",
            Fix = "Do not call loadstring on the current state. Each Actor VM has its own global_State, so get the lua_State of the Actor from ScriptContext and make the new thread there with lua_newthread",
            Run = function(Test: Test)
                local Key: string = Actors.MarkShared(Test)
                local Report = Actors.Run(Test, {
                    Body = [[local Key = Report:GetAttribute("Key")
    Report:SetAttribute("InShared", shared[Key] ~= nil)
    Report:SetAttribute("InGlobals", _G[Key] ~= nil)]],
                    Values = {
                        Key = Key,
                    },
                })

                Test:False(Report:GetAttribute("InShared"), "the source sees the shared table of the main state")
                Test:False(Report:GetAttribute("InGlobals"), "the source sees the _G table of the main state")
            end,
        },
        {
            Name = "the thread belongs to the Actor",
            Level = "Core",
            Expect = "task.desynchronize works in the source, and then Roblox refuses to write a property, because that is not safe in parallel",
            Fix = "Copy the script and Actor references of a thread of the Actor into the extra space of your new thread. The engine reads them there, and task.desynchronize raises an error when the Actor reference is empty",
            Run = Actors.CheckPhase,
        },
        {
            Name = "reaches the scripts of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, the source reads the value that a script of the same Actor put in shared, and the server confirms it",
            Fix = "Run the source in the global_State where the scripts of this Actor run. A new state of your own has none of their values, so a script cannot hook or read anything there",
            Run = Actors.CheckSecret,
        },
        {
            Name = "passes a string, a number and a boolean",
            Level = "Core",
            Expect = "the extra arguments arrive in ... in the same order and are equal to the same literals in the Actor",
            Fix = "Push each value again on the target state, with lua_pushlstring, lua_pushnumber and lua_pushboolean. A TString pointer that you copy from the main VM prints correctly but is never equal to a string of the Actor VM, and the collector can crash on it later",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[local A, B, C = ...
    Report:SetAttribute("Text", A == "snow")
    Report:SetAttribute("Number", B == 42.5)
    Report:SetAttribute("Boolean", C == true)]],
                }, "snow", 42.5, true)

                Test:True(Report:GetAttribute("Text"), 'argument 1 is equal to the literal "snow" in the Actor')
                Test:True(Report:GetAttribute("Number"), "argument 2 is equal to 42.5 in the Actor")
                Test:True(Report:GetAttribute("Boolean"), "argument 3 is equal to true in the Actor")
            end,
        },
        {
            Name = "passes the same Instance",
            Level = "Core",
            Expect = "the Actor gets the exact Instance, even when another one has the same name, and a change that it makes is visible outside",
            Fix = "Push the engine object with the pushInstance function of the engine on the target state. Do not search it again by GetFullName, and do not make a new userdata by hand, because the VM has a cache that gives one userdata for each Instance",
            Run = function(Test: Test)
                local Name: string, Token: string = Values.RandomName(16), Test:Random()

                Test:Make("Folder", {
                    Name = Name,
                    Parent = workspace,
                })

                local Folder = Test:Make("Folder", {
                    Name = Name,
                    Parent = workspace,
                })

                Folder:SetAttribute("Token", Token)

                local Report = Actors.Run(Test, {
                    Body = [[local Folder, World = ...
    Report:SetAttribute("Known", table.find(World:GetChildren(), Folder) ~= nil)
    Report:SetAttribute("Workspace", World == workspace)
    Report:SetAttribute("Token", Folder:GetAttribute("Token"))
    Folder:SetAttribute("Touched", 7)]],
                }, Folder, workspace)

                Test:True(Report:GetAttribute("Workspace"), "the passed workspace is equal to workspace in the Actor")
                Test:True(Report:GetAttribute("Known"), "the passed Folder is a child of workspace in the Actor")
                Test:Equal(Report:GetAttribute("Token"), Token, "the attribute of the Folder that the Actor got")
                Test:Equal(Folder:GetAttribute("Touched"), 7, "the attribute that the Actor wrote to the Folder")
            end,
        },
        {
            Name = "passes a copy of a table",
            Level = "Strict",
            Expect = "the Actor gets all fields, also in nested tables, and a change to its copy does not change the original",
            Fix = "Make a new table on the target state with lua_newtable and copy each key and value with the same function that copies arguments, so nested tables work. A shared table pointer belongs to the collector of one VM and crashes the other one",
            Run = function(Test: Test)
                local Original = {
                    Name = "outer",
                    Inner = {
                        Name = "inner",
                        Object = workspace,
                        List = { 10, 20, 30 },
                    },
                }

                local Report = Actors.Run(Test, {
                    Body = [[local Copy = ...
    Report:SetAttribute("Type", type(Copy))
    Report:SetAttribute("Name", Copy.Name == "outer")
    Report:SetAttribute("InnerType", type(Copy.Inner))
    Report:SetAttribute("InnerName", Copy.Inner.Name == "inner")
    Report:SetAttribute("Object", Copy.Inner.Object == workspace)
    local List = Copy.Inner.List
    Report:SetAttribute("List", #List == 3 and List[1] == 10 and List[2] == 20 and List[3] == 30)
    Copy.Name = "changed"
    Copy.Inner.Name = "changed"]],
                }, Original)

                Test:Equal(Report:GetAttribute("Type"), "table", "the type of the argument in the Actor")
                Test:True(Report:GetAttribute("Name"), "the string field is correct")
                Test:Equal(Report:GetAttribute("InnerType"), "table", "the type of the nested table in the Actor")
                Test:True(Report:GetAttribute("InnerName"), "the string field of the nested table is correct")
                Test:True(Report:GetAttribute("Object"), "the Instance in the nested table is workspace")
                Test:True(Report:GetAttribute("List"), "the array in the nested table is correct")
                Test:Equal(Original.Name, "outer", "the field of the original after the Actor changed its copy")
                Test:Equal(Original.Inner.Name, "inner", "the nested field of the original after the change")
            end,
        },
        {
            Name = "executor functions exist in the Actor",
            Level = "Core",
            Expect = "the source can use at least one function of the executor, such as getcommchannel, getgenv or hookfunction",
            Fix = "Register your library in each Actor global_State the first time you use it, or give your thread an environment that has it. A C function of the main VM cannot be pushed into another VM, so make a new closure there",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[local Names = {
        "getcommchannel", "get_comm_channel", "actor.getcommchannel", "syn.get_comm_channel", "getcurrentactor",
        "get_current_actor", "actor.getcurrentactor", "isparallel", "is_parallel", "getgenv", "hookfunction",
        "checkcaller"
    }
    local HasFunction, Function = pcall(Find, table.unpack(Names))
    Report:SetAttribute("Type", HasFunction and type(Function) or "nil")]],
                })

                Test:Equal(Report:GetAttribute("Type"), "function", "the type of the first executor function")
            end,
        },
        {
            Name = "keeps every byte of a string",
            Level = "Strict",
            Expect = "an empty string, a string with a zero byte and a string of 1 MB arrive with the same length and bytes",
            Fix = "Read the length with lua_tolstring and give it to lua_pushlstring. strlen and lua_pushstring stop at the first zero byte",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[local A, B, C = ...
    Report:SetAttribute("EmptySize", type(A) == "string" and #A or -1)
    Report:SetAttribute("BytesSize", type(B) == "string" and #B or -1)
    Report:SetAttribute("Bytes", B == "a\0b\255\128")
    Report:SetAttribute("LongSize", type(C) == "string" and #C or -1)
    Report:SetAttribute("Long", C == string.rep("x", 1048576))]],
                }, "", "a\0b\255\128", string.rep("x", 1048576))

                Test:Equal(Report:GetAttribute("EmptySize"), 0, "the length of the empty string in the Actor")
                Test:Equal(Report:GetAttribute("BytesSize"), 5, 'the length of "a\\0b\\255\\128" in the Actor')
                Test:True(Report:GetAttribute("Bytes"), "the string with a zero byte is equal in the Actor")
                Test:Equal(Report:GetAttribute("LongSize"), 1048576, "the length of the 1 MB string in the Actor")
                Test:True(Report:GetAttribute("Long"), "the 1 MB string is equal in the Actor")
            end,
        },
        {
            Name = "keeps the exact number",
            Level = "Strict",
            Expect = "NaN, infinity, negative zero, 2^53 and 0.1 do not change",
            Fix = "Push the double with lua_pushnumber. Do not write arguments into the source with tostring or JSON, and do not convert them to an integer or a float",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[local A, B, C, D, E, F = ...
    Report:SetAttribute("NaN", type(A) == "number" and A ~= A)
    Report:SetAttribute("Infinity", B == math.huge and C == -math.huge)
    Report:SetAttribute("Zero", D == 0 and 1 / D == -math.huge)
    Report:SetAttribute("Large", E == 9007199254740992)
    Report:SetAttribute("Fraction", F == 0.1)]],
                }, 0 / 0, math.huge, -math.huge, -0, 9007199254740992, 0.1)

                Test:True(Report:GetAttribute("NaN"), "NaN is still NaN in the Actor")
                Test:True(Report:GetAttribute("Infinity"), "both infinities are equal in the Actor")
                Test:True(Report:GetAttribute("Zero"), "negative zero keeps its sign in the Actor")
                Test:True(Report:GetAttribute("Large"), "2^53 is equal in the Actor")
                Test:True(Report:GetAttribute("Fraction"), "0.1 is equal in the Actor")
            end,
        },
        {
            Name = "keeps a nil between two arguments",
            Level = "Strict",
            Expect = 'with ("first", nil, "third"), argument 2 is nil and argument 3 is "third"',
            Fix = "Take the number of arguments from lua_gettop and push a nil for each nil. A loop that stops at the first nil, or a table with the # operator, loses the values after it",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[local A, B, C = ...
    Report:SetAttribute("First", A == "first")
    Report:SetAttribute("Second", B == nil)
    Report:SetAttribute("Third", C == "third")]],
                }, "first", nil, "third")

                Test:True(Report:GetAttribute("First"), 'argument 1 is "first"')
                Test:True(Report:GetAttribute("Second"), "argument 2 is nil")
                Test:True(Report:GetAttribute("Third"), 'argument 3 is "third"')
            end,
        },
        {
            Name = "the source can yield",
            Level = "Strict",
            Expect = "the code after two calls of task.wait still runs",
            Fix = "Keep a reference to the new thread with lua_ref until it ends, and resume it only through the scheduler of the Actor VM. A thread without a reference is collected while it waits",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[task.wait(0.1)
    task.wait(0.1)
    Report:SetAttribute("After", true)]],
                })

                Test:True(Report:GetAttribute("After"), "the code after task.wait ran")
            end,
        },
        {
            Name = "checkcaller is true in the source",
            Level = "Strict",
            Expect = "checkcaller is true at the start of the source and after task.wait",
            Fix = "Set the same executor flag and identity on the new thread as on a thread that your main loader makes. Store the flag on the thread, because the scheduler of the Actor resumes it after a wait",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[Report:SetAttribute("Exists", type(checkcaller) == "function")
    if checkcaller then
        Report:SetAttribute("Caller", checkcaller())
        task.wait()
        Report:SetAttribute("Later", checkcaller())
    end]],
                })

                if not Report:GetAttribute("Exists") then
                    Test:Skip("this check also needs checkcaller in the Actor, which this executor does not have there")
                end

                Test:True(Report:GetAttribute("Caller"), "the result of checkcaller in the source")
                Test:True(Report:GetAttribute("Later"), "the result of checkcaller after task.wait")
            end,
        },
        {
            Name = "checkcaller is false for the game in the Actor",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a hook in the Actor sees false when the script of the Actor sets an attribute",
            Fix = "Decide by the thread that calls. If you treat each thread of an Actor VM as your own, a hook in the Actor ignores the calls of the game",
            Run = function(Test: Test)
                local Actor = Actors.NeedInLobby(Test, "Messages")

                Actors.Hold(Test)

                local Report = Actors.Again(Test, Actor, {
                    Body = WatchGameCall,
                })

                Test:Until(function()
                    return Report:GetAttribute("Hooked") or Report:GetAttribute("Done")
                end)
                Actor:SendMessage("Ping", 1)

                local Result = Actors.Finish(Test, Report):GetAttribute("Caller")

                if Result == nil then
                    Test:Skip("this check also needs checkcaller and a hookmetamethod that works in the Actor")
                end

                Test:False(Result, "the result of checkcaller in the hook")
            end,
        },
        {
            Name = "a failed source does not stop the next call",
            Level = "Strict",
            Expect = "after a source with a syntax error and a source that raises an error, a new call on the same Actor works",
            Fix = "Load and resume each source on its own thread, and drop that thread when it ends with an error. An error that you leave on the main thread of the Actor VM makes each later resume fail",
            Run = function(Test: Test)
                local Session = Actors.Hold(Test)

                pcall(Test.Target, Session.Actor, "local = =")
                pcall(Test.Target, Session.Actor, 'error("finalUNC made this error on purpose", 0)')
                task.wait()

                local Report = Actors.Finish(
                    Test,
                    Actors.Again(Test, Session.Actor, {
                        Body = [[Report:SetAttribute("Works", true)]],
                    })
                )

                Test:True(Report:GetAttribute("Works"), "the next source ran")
            end,
        },
        {
            Name = "hookfunction works in the source",
            Level = "Strict",
            Expect = "in the Actor, a function runs the hook, and its original still gives the old result",
            Fix = "Keep one hook table for each Luau state, or use the lua_State of the call to find it. A table that belongs to the main state has no entry for a function of the Actor",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[Report:SetAttribute("Exists", type(hookfunction) == "function")
        if hookfunction then
            local function Target() return "old" end
            local Original = hookfunction(Target, function() return "new" end)
            Report:SetAttribute("Hooked", Target())
            Report:SetAttribute("Original", Original())
        end]],
                })

                if not Report:GetAttribute("Exists") then
                    Test:Skip(
                        "this check also needs hookfunction in the Actor, which this executor does not have there"
                    )
                end

                Test:Equal(Report:GetAttribute("Hooked"), "new", "the result of the function with the hook")
                Test:Equal(Report:GetAttribute("Original"), "old", "the result of the original")
            end,
        },
        {
            Name = "hookmetamethod works in the source",
            Level = "Strict",
            Expect = "in the Actor, a __namecall hook on game sees a method call, and after the original is back it does not",
            Fix = "Each Luau state has its own metatable for Instances. Read it from the state of the caller, and not from the main state",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Body = [[Report:SetAttribute("Exists", type(hookmetamethod) == "function")
        if hookmetamethod then
            local Count, Original = 0, nil
            Original = hookmetamethod(game, "__namecall", function(Self, ...)
                if rawequal(Self, Report) and checkcaller() then
                    Count += 1
                end

                return Original(Self, ...)
            end)
            Report:GetFullName()
            local Seen = Count
            hookmetamethod(game, "__namecall", Original)
            Report:GetFullName()
            Report:SetAttribute("Seen", Seen)
            Report:SetAttribute("After", Count)
        end]],
                })

                if not Report:GetAttribute("Exists") then
                    Test:Skip(
                        "this check also needs hookmetamethod in the Actor, which this executor does not have there"
                    )
                end

                Test:Equal(Report:GetAttribute("Seen"), 1, "the number of calls that the hook saw")
                Test:Equal(Report:GetAttribute("After"), 1, "the number of calls after the original was back")
            end,
        },
        {
            Name = "refuses a wrong target or source",
            Level = "Strict",
            Expect = "an error for nil or a Folder as the Actor, and for nil or a table as the source",
            Fix = "Check that argument 1 is an Instance whose class is Actor before you read its state, and check argument 2 with luaL_checklstring. An object of another class has different data at the offsets that you read",
            Run = function(Test: Test)
                local Folder, Actor = Test:Make("Folder"), Test:Make("Actor")

                Test:Rejects("nil as the Actor", Test.Target, nil, "return")
                Test:Rejects("a Folder as the Actor", Test.Target, Folder, "return")
                Test:Rejects("nil as the source", Test.Target, Actor, nil)
                Test:Rejects("a table as the source", Test.Target, Actor, {})
            end,
        },
        {
            Name = "passes 60 arguments",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "all 60 numbers arrive in the same order",
            Fix = "Call lua_checkstack on the target thread before you push the arguments. A new thread has room for only 20 values (LUA_MINSTACK), and more pushes write outside the stack",
            Run = function(Test: Test)
                local Numbers: { number } = {}

                for Position = 1, 60 do
                    table.insert(Numbers, Position)
                end

                local Report = Actors.Run(Test, {
                    Body = [[local Good = 0
    for Position, Value in {...} do
        if Position == Value then
            Good += 1
        end
    end
    Report:SetAttribute("Count", (select("#", ...)))
    Report:SetAttribute("Good", Good)]],
                }, table.unpack(Numbers))

                Test:Equal(Report:GetAttribute("Count"), 60, "the number of arguments in the Actor")
                Test:Equal(Report:GetAttribute("Good"), 60, "the number of arguments at the correct position")
            end,
        },
    }),
}

return Definition
