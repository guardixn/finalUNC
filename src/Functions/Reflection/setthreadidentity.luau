local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"setthreadidentity">

type Member = {
    Object: Instance,
    Name: string,
}

local function NewProbe(Test: Test): () -> (string, string)
    local Surface, Folder = Test:Make("SurfaceAppearance"), Test:Make("Folder")
    local Members: { Member } = {
        { Object = Surface, Name = "ColorMap" },
        { Object = Surface, Name = "TexturePack" },
        { Object = Folder, Name = "DataCost" },
    }

    return function(): (string, string)
        local Open: { string }, Closed: { string } = {}, {}

        for _, v: Member in Members do
            local Success: boolean, Problem: unknown = pcall(Env.Index, v.Object, v.Name)
            local Text: string = tostring(Problem)

            if Success then
                table.insert(Open, v.Name)
            elseif not string.find(Text, "not a valid member") and not string.find(Text, "not scriptable") then
                table.insert(Closed, v.Name)
            end
        end

        return table.concat(Open, ", "), table.concat(Closed, ", ")
    end
end

local function CheckLow(Test: Test, Open: string, When: string): ()
    Test:Equal(Open, "", `the protected properties that the thread can read {When}`)
end

local function CheckHigh(Test: Test, Open: string, Closed: string, When: string): ()
    Test:Equal(Closed, "", `the protected properties that the thread cannot read {When}`)
    Test:Differs(Open, "", `the protected properties that the thread can read {When}`)
end

local Definition: Types.Definition = {
    Name = "setthreadidentity",
    Category = "Reflection",
    Tier = "Standard",
    Aliases = {
        "setidentity",
        "setthreadcontext",
        "set_thread_identity",
        "set_thread_context",
        "setthreadcaps",
        "syn_context_set",
    },
    Lane = "Solo",
    Purpose = "Sets the identity of the running thread and the capabilities that belong to it",
    Signature = "setthreadidentity(Identity: number): ()",
    Cases = {
        {
            Name = "changes the identity number",
            Level = "Core",
            Expect = "getthreadidentity returns the number that was set, for 2, 3 and 8 in a random order",
            Fix = "Write the number to the identity field in the engine data of the running lua_State, which getthreadidentity reads",
            Run = function(Test: Test)
                local Get = Test:Need("getthreadidentity")
                local Order: { number } = Values.Shuffle({ 2, 3, 8 })
                local Numbers: { number } = Identity.Apart(Test, function(): { number }
                    local List: { number } = {}

                    for Position: number, v: number in Order do
                        Test:Runs(`setthreadidentity({v})`, Test.Target, v)
                        List[Position] = Get()
                    end

                    return List
                end)

                Test:Same(Numbers, Order, `the results of getthreadidentity after {table.concat(Order, ", ")} were set`)
            end,
        },
        {
            Name = "identity 2 removes access",
            Level = "Core",
            Expect = "ColorMap, TexturePack and DataCost cannot be read at identity 2, on the line after the call",
            Fix = "Also write the capability mask that belongs to the identity, for the thread and for the security context that is active now. The number alone changes nothing in the engine",
            Run = function(Test: Test)
                local Probe = NewProbe(Test)
                local Open: string = Identity.Apart(Test, function()
                    Test:Runs("setthreadidentity(2)", Test.Target, 2)

                    return Probe()
                end)

                CheckLow(Test, Open, "at identity 2")
            end,
        },
        {
            Name = "identity 8 gives access",
            Level = "Core",
            Expect = "ColorMap, TexturePack and DataCost can be read at identity 8, on the line after the call",
            Fix = "Take the capability mask for identity 8 from the engine's own table of identities, and write it to the thread and to the active security context",
            Run = function(Test: Test)
                local Probe = NewProbe(Test)
                local Open: string, Closed: string = Identity.Apart(Test, function()
                    Test:Runs("setthreadidentity(8)", Test.Target, 8)

                    return Probe()
                end)

                CheckHigh(Test, Open, Closed, "at identity 8")
            end,
        },
        {
            Name = "a new thread starts with the identity of its maker",
            Level = "Strict",
            Expect = "after setthreadidentity(5), threads from task.spawn, task.defer and coroutine.create have identity 5",
            Fix = "The engine copies the data of the parent thread in its userthread callback. Write the identity where this callback reads it, and not into a map of your own",
            Run = function(Test: Test)
                local Get = Test:Need("getthreadidentity")
                local Seen: { [string]: number } = {}

                Identity.Apart(Test, function(): ()
                    Test:Runs("setthreadidentity(5)", Test.Target, 5)
                    task.spawn(function(): ()
                        Seen.spawn = Get()
                    end)
                    task.defer(function(): ()
                        Seen.defer = Get()
                    end)
                    coroutine.resume(coroutine.create(function(): ()
                        Seen.create = Get()
                    end))
                end)
                Test:Until(function(): boolean
                    return Seen.defer ~= nil
                end)
                Test:Same(Seen, { spawn = 5, defer = 5, create = 5 }, "the identity of each new thread")
            end,
        },
        {
            Name = "identity 6 has fewer rights than identity 8",
            Level = "Strict",
            Expect = "Instance.new makes a Player at identity 8, and raises an error at identity 6",
            Fix = "Take the capability mask of each number from the table of the engine. If each number above 2 gets the mask of 8, a script cannot give up only a part of its rights",
            Run = function(Test: Test)
                local function CanMake(): boolean
                    local Success: boolean, Player: unknown = pcall(Instance.new :: any, "Player")

                    if Success and typeof(Player) == "Instance" then
                        (Player :: Instance):Destroy()
                    end

                    return Success
                end

                local High: boolean, Low: boolean = Identity.Apart(Test, function(): (boolean, boolean)
                    Test:Runs("setthreadidentity(8)", Test.Target, 8)

                    local AtEight: boolean = CanMake()

                    Test:Runs("setthreadidentity(6)", Test.Target, 6)

                    return AtEight, CanMake()
                end)

                if not High then
                    Test:Skip(
                        "this Roblox version makes no Player at identity 8 either, so the comparison proves nothing"
                    )
                end

                Test:False(Low, "whether Instance.new makes a Player at identity 6")
            end,
        },
        {
            Name = "goes down and up again",
            Level = "Core",
            Expect = "one thread loses access at 2, gets it back at 8 and loses it again at 2",
            Fix = "Replace the whole capability mask at each call. A mask that is only combined with OR never loses access, and one that is only combined with AND never gets it back",
            Run = function(Test: Test)
                local Probe = NewProbe(Test)
                local First: string, Second: string, Closed: string, Third: string = Identity.Apart(Test, function()
                    Test.Target(2)

                    local Before: string = Probe()

                    Test.Target(8)

                    local Open: string, Missing: string = Probe()

                    Test.Target(2)

                    return Before, Open, Missing, (Probe())
                end)

                CheckLow(Test, First, "after the first call with 2")
                CheckHigh(Test, Second, Closed, "after the call with 8")
                CheckLow(Test, Third, "after the second call with 2")
            end,
        },
        {
            Name = "changes only the running thread",
            Level = "Core",
            Expect = "the number of this thread stays the same when another thread sets a different one",
            Fix = "Write to the data of the lua_State that calls you. A C++ global, or the main thread of the VM, changes every script",
            Run = function(Test: Test)
                local Get = Test:Need("getthreadidentity")
                local Before = Get()
                local Other: number = Before == 2 and 3 or 2
                local Inside: number?, After: number? = nil, nil

                Identity.Apart(Test, function(): ()
                    Test.Target(Other)
                    Inside = Get()
                end, function(): ()
                    After = Get()
                end)

                Test:Equal(Inside, Other, "the number inside the other thread")
                Test:Equal(After, Before, "the number of this thread after the other thread finished")
            end,
        },
        {
            Name = "a finished thread does not take access away",
            Level = "Strict",
            Expect = "a thread at identity 8 keeps its access after it started a thread that set identity 2",
            Fix = "Change the active security context only for the current resume. The scheduler must restore the context of the parent when the child stops",
            Run = function(Test: Test)
                local Probe = NewProbe(Test)
                local Open: string, Closed: string = Identity.Apart(Test, function()
                    Test.Target(8)
                    task.spawn(pcall, Test.Target, 2)

                    return Probe()
                end)

                CheckHigh(Test, Open, Closed, "after another thread set identity 2")
            end,
        },
        {
            Name = "a deferred thread does not change its parent",
            Level = "Strict",
            Expect = "a thread at identity 3 still has 3 after a thread from its task.defer set 2",
            Fix = "Give each new thread its own copy of the identity. task.defer runs the child later, when the parent waits, so a shared record changes the parent at a moment that no script expects",
            Run = function(Test: Test)
                local Get = Test:Need("getthreadidentity")
                local Child: number?, Parent: number? = nil, nil

                Identity.Apart(Test, function(): ()
                    Test.Target(3)
                    task.defer(function()
                        pcall(Test.Target, 2)
                        Child = Identity.Read()
                    end)
                    Test:Until(function()
                        return Child
                    end)
                    Parent = Get()
                end)

                Test:Equal(Child, 2, "the number in the deferred thread")
                Test:Equal(Parent, 3, "the number of the parent after the deferred thread finished")
            end,
        },
        {
            Name = "keeps the access after a wait",
            Level = "Strict",
            Expect = "a thread at identity 2 still has no access after task.wait(), and a thread at identity 8 still has it",
            Fix = "Write the mask to the data of the thread too. The scheduler loads it at each resume, so a change of the active context alone is lost after a yield",
            Run = function(Test: Test)
                local Probe = NewProbe(Test)
                local Low: string = Identity.Apart(Test, function()
                    Test.Target(2)
                    task.wait()

                    return Probe()
                end)
                local Open: string, Closed: string = Identity.Apart(Test, function()
                    Test.Target(8)
                    task.wait()

                    return Probe()
                end)

                CheckLow(Test, Low, "at identity 2 after a wait")
                CheckHigh(Test, Open, Closed, "at identity 8 after a wait")
            end,
        },
        {
            Name = "two waiting threads do not mix",
            Level = "Strict",
            Expect = "a thread at 2 and a thread at 8 wait at the same time, and each one has its own access after the wait",
            Fix = "Keep one mask for each thread. A shared mask gives the thread that runs first the access of the thread that called last",
            Run = function(Test: Test)
                local Probe = NewProbe(Test)
                local Low: string?, Open: string?, Closed: string? = nil, nil, nil

                Identity.Apart(Test, function()
                    task.spawn(function()
                        pcall(Test.Target, 2)
                        task.wait()

                        Low = Probe()
                    end)
                    task.spawn(function()
                        pcall(Test.Target, 8)
                        task.wait()

                        Open, Closed = Probe()
                    end)

                    Test:Until(function()
                        return Low and Open
                    end)
                end)

                CheckLow(Test, Low or "no result", "at identity 2 while another thread is at 8")
                CheckHigh(Test, Open or "", Closed or "no result", "at identity 8 while another thread is at 2")
            end,
        },
        {
            Name = "keeps each number from 0 to 8",
            Level = "Strict",
            Expect = "getthreadidentity returns exactly the number that was set, for 0 to 8",
            Fix = "Store the number that you received. Do not replace it with the nearest number that has the same access",
            Run = function(Test: Test)
                local Get = Test:Need("getthreadidentity")
                local Numbers: { number } = Identity.Apart(Test, function(): { number }
                    local List: { number } = {}

                    for Number = 0, 8 do
                        Test.Target(Number)
                        table.insert(List, Get())
                    end

                    return List
                end)

                Test:Same(Numbers, { 0, 1, 2, 3, 4, 5, 6, 7, 8 }, "the results of getthreadidentity")
            end,
        },
        {
            Name = "a wrong argument changes nothing",
            Level = "Strict",
            Expect = "a call with a table raises an error or does nothing, and the identity stays 3",
            Fix = "Read the argument with luaL_checkinteger. lua_tointeger gives 0 for a table, and identity 0 removes the access of the thread",
            Run = function(Test: Test)
                local Get = Test:Need("getthreadidentity")
                local Number = Identity.Apart(Test, function()
                    Test.Target(3)
                    Test:Try(Test.Target, {})

                    return Get()
                end)

                Test:Equal(Number, 3, "the result of getthreadidentity after a call with a table")
            end,
        },
    },
}

return Definition
