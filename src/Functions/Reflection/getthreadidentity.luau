local Identity = require("@finalUNC/Support/Instances/Identity")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getthreadidentity">

local Definition: Types.Definition = {
    Name = "getthreadidentity",
    Category = "Reflection",
    Tier = "Standard",
    Aliases = { "getidentity", "getthreadcontext", "get_thread_identity", "get_thread_context", "getthreadcaps" },
    Lane = "Solo",
    Purpose = "Returns the identity number of the running thread",
    Signature = "getthreadidentity(): number",
    Cases = {
        {
            Name = "returns a whole number",
            Level = "Core",
            Expect = "the result is a number without a fraction, and it is not negative",
            Fix = "Push the identity from the engine data of the running lua_State with lua_pushinteger. A huge or strange number is a sign of a wrong offset",
            Run = function(Test: Test)
                local Value = Test:Type(Test:Runs("the call", Test.Target), "number", "the return value")

                Test:Equal(Value, math.floor(Value), "the return value, compared with its whole part")
                Test:True(Value >= 0, "whether the number is not negative")
            end,
        },
        {
            Name = "returns the identity that was set",
            Level = "Core",
            Expect = "the result is the number that setthreadidentity got, for 2, 3 and 8 in a random order",
            Fix = "Read the same field that setthreadidentity writes, at each call. A constant such as 8 fails here",
            Run = function(Test: Test)
                local Set = Test:Need("setthreadidentity")
                local Order: { number } = Values.Shuffle({ 2, 3, 8 })
                local Numbers: { number } = Identity.Apart(Test, function(): { number }
                    local List: { number } = {}

                    for Position: number, v: number in Order do
                        Set(v)
                        List[Position] = Test.Target()
                    end

                    return List
                end)

                Test:Same(Numbers, Order, `the return values after identity {table.concat(Order, ", ")} were set`)
            end,
        },
        {
            Name = "agrees with printidentity of the game",
            Level = "Core",
            Expect = "printidentity of a game script prints the same number in the same thread, after each of 2, 3 and 8 was set",
            Fix = "Read the identity that the engine uses. printidentity is a function of Roblox that reads it from the running thread. If it prints another number, you return a value that only your own code writes",
            Run = function(Test: Test)
                Reflection.ComparePrinted(Test, Test.Target)
            end,
        },
        {
            Name = "belongs to the running thread",
            Level = "Core",
            Expect = "the number of this thread stays the same when another thread sets a different one",
            Fix = "Read the data of the lua_State that calls you. Do not use one C++ global or the main thread of the VM",
            Run = function(Test: Test)
                local Set = Test:Need("setthreadidentity")
                local Before = Test:Type(Test.Target(), "number", "the return value before the other thread starts")
                local Other: number = Before == 2 and 3 or 2
                local After: number? = nil

                Identity.Apart(Test, function(): ()
                    Set(Other)
                end, function(): ()
                    After = Test.Target()
                end)

                Test:Equal(After, Before, `the return value after another thread set identity {Other}`)
            end,
        },
        {
            Name = "stays the same after a wait",
            Level = "Strict",
            Expect = "a thread that set identity 2 still gets 2 after task.wait()",
            Fix = "Keep the identity in the data of the thread, because the scheduler loads it again each time that it resumes the thread",
            Run = function(Test: Test)
                local Set = Test:Need("setthreadidentity")
                local Before: number, After: number = Identity.Apart(Test, function(): (number, number)
                    Set(2)

                    local First = Test.Target()

                    task.wait()

                    return First, Test.Target()
                end)

                Test:Equal(Before, 2, "the return value before the wait")
                Test:Equal(After, 2, "the return value after the wait")
            end,
        },
    },
}

return Definition
