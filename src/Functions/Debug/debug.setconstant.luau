local Debug = require("@finalUNC/Support/Closures/Debug")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.setconstant">

local function Swap(Test: Test, Target: ExecutorTypes.Function, Index: number, Old: any, New: any): ()
    Test:Runs("a valid call", Test.Target, Target, Index, New)
    Test:Defer(function()
        Test.Target(Target, Index, Old)
    end)
end

local function CheckDefault(Test: Test): ()
    local Round = Judge.NeedDefault(Test, "CameraUtils", "CameraModule", "Round")
    local Half: number = Debug.Find(Test:Need("debug.getconstants")(Round), 0.5)
        or Test:Unproven("debug.getconstants does not find the constant 0.5 in the default function CameraUtils.Round")

    Test:Defer(function(): ()
        Test.Target(Round, Half, 0.5)
    end)
    Test.Target(Round, Half, 7.5)

    local Result: unknown = Round(1, 0)

    Test.Target(Round, Half, 0.5)
    Test:Equal(
        Result,
        8,
        "the result of the default function CameraUtils.Round for 1, with the constant 7.5 and not 0.5"
    )
end

local function CheckLobby(Test: Test): ()
    local Function, Old: string = Judge.Sealed(Test).Constant, "TestbedConstant"
    local Success: boolean, List: unknown = pcall(Env.Find("debug.getconstants"), Function)
    local Index: number = Success and Debug.Find(List, Old) or 1

    Judge.CheckEffect(Test, "SetConstant", function(Mark: string): ()
        Test.Target(Function, Index, Mark)
    end, function(): ()
        Test.Target(Function, Index, Old)
    end)
end

local Definition: Types.Definition = {
    Name = "debug.setconstant",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "setconstant" },
    Purpose = "Replaces one constant of a Luau function",
    Signature = "debug.setconstant(Target: (...any) -> ...any | number, Index: number, Value: any): ()",
    Cases = {
        {
            Name = "function uses the new constant",
            Level = "Core",
            Expect = "after the change, the function returns the new string and not the old one",
            Fix = "Write the new TValue to k[index - 1] of the Proto that the closure runs, not to a copy of the list",
            Run = function(Test: Test)
                local Reply, Words = Debug.New(Test, "Reply")
                local Word: string = Values.RandomName()

                Swap(Test, Reply, 1, Words.Text, Word)
                Test:Equal(Reply(), Word, "the return value of the changed function")
            end,
        },
        {
            Name = "changes a function of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, a game script gets the new text when it calls its own function. In other games, a default function of Roblox uses the new number",
            Fix = "Write to the Proto that Roblox loaded. All closures of the function and all threads of the game share it, so a changed copy of the function is not enough",
            Run = function(Test: Test)
                if Lobby.Exists() then
                    CheckLobby(Test)
                else
                    CheckDefault(Test)
                end
            end,
        },
        {
            Name = "other functions keep the same text",
            Level = "Core",
            Expect = "a second function with an equal string still returns the old string",
            Fix = "Replace the TValue in k. Do not write into the bytes of the TString, because Luau uses one TString for all equal strings",
            Run = function(Test: Test)
                local Reply, Words = Debug.New(Test, "Reply")
                local Twin = Debug.Compile(Test, `return function(...) return "{Words.Text}" end`)
                local Word: string = Values.RandomName(#Words.Text)

                Swap(Test, Reply, 1, Words.Text, Word)
                Test:Equal(Reply(), Word, "the return value of the changed function")
                Test:Equal(Twin(), Words.Text, "the return value of the other function")
            end,
        },
        {
            Name = "changes a function through its inactive proto",
            Level = "Strict",
            Expect = "a new constant in the result of debug.getproto changes each inner function that runs later",
            Fix = "The inactive closure must share the Proto with the real function. If you copy the Proto to make it, a script changes only the copy",
            Run = function(Test: Test)
                local Shell, Words = Debug.New(Test, "Shell")
                local Proto: any = Test:Need("debug.getproto")(Shell, 1)
                local Text: string = Values.RandomName()

                for Index: number, v: unknown in Test:Need("debug.getconstants")(Proto) do
                    if v == Words.Text then
                        Test:Runs("debug.setconstant with an inactive proto", Test.Target, Proto, Index, Text)
                    end
                end

                Test:Equal(Shell()(), Text, "the result of the inner function that was made later")
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = 'debug.setconstant(math.abs, 1, "text") raises an error',
            Fix = "Check isC first and raise an error. A C closure has no Proto, so a write goes to wrong memory",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs, 1, "text")
            end,
        },
        {
            Name = "debug.getconstant gives the new constant",
            Level = "Strict",
            Expect = "debug.getconstant reads back the string that was written",
            Fix = "Read and write the same Proto and use the same 1-based index in both functions",
            Run = function(Test: Test)
                local Reply, Words = Debug.New(Test, "Reply")
                local Read, Word: string = Test:Need("debug.getconstant"), Values.RandomName()

                Swap(Test, Reply, 1, Words.Text, Word)
                Test:Equal(Read(Reply, 1), Word, "constant 1")
            end,
        },
        {
            Name = "changes each use and nothing else",
            Level = "Strict",
            Expect = "both uses of the first string change, and the second string stays",
            Fix = "Luau stores equal constants of a function one time. Write one slot of k, and subtract 1 from the index only one time",
            Run = function(Test: Test)
                local Sample, Words = Debug.New(Test, "Words")
                local Word: string = Values.RandomName()

                Swap(Test, Sample, 1, Words.First, Word)

                local First, Second, Third = Sample("2")

                Test:Equal(First, `2{Word}`, "the first use of the changed string")
                Test:Equal(Second, `2{Words.Second}`, "the other string")
                Test:Equal(Third, `2{Word}`, "the second use of the changed string")
            end,
        },
        {
            Name = "changes a number",
            Level = "Strict",
            Expect = "a function that multiplies by the constant uses the new number",
            Fix = "Copy the value and the type tag of the TValue. Do not convert the value to a string",
            Run = function(Test: Test)
                local Scale, Words = Debug.Build(Test, "return function(Value, ...) return Value * $Number end")

                Swap(Test, Scale, 1, Words.Number, 0.5)
                Test:Equal(Scale(4), 2, "4 multiplied by the new constant 0.5")
            end,
        },
        {
            Name = "keeps zero bytes",
            Level = "Strict",
            Expect = "a new string with a zero byte in the middle keeps its full length",
            Fix = "Copy the TValue of argument 3. Do not read it as a C string",
            Run = function(Test: Test)
                local Reply, Words = Debug.New(Test, "Reply")
                local Bytes: string = `{Values.RandomName()}\0{Values.RandomName()}`

                Swap(Test, Reply, 1, Words.Text, Bytes)
                Test:Equal(Reply(), Bytes, "the return value of the changed function")
            end,
        },
        {
            Name = "changes all closures of the function",
            Level = "Strict",
            Expect = "a second closure of the same source function also returns the new string",
            Fix = "All closures of one source function share a Proto. Write to that Proto, and do not make a private copy for one closure",
            Run = function(Test: Test)
                local Make, Words =
                    Debug.Build(Test, [[return function(Seed, ...) return function(...) return "$Text", Seed end end]])
                local First, Second, Word: string = Make(1), Make(2), Values.RandomName()

                Swap(Test, First, 1, Words.Text, Word)
                Test:Equal((Second()), Word, "the return value of the second closure")
                Test:Equal((Make(3)()), Word, "the return value of a closure that was made later")
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 changes a constant of the running function, and its next use has the new value",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local Constants = Test:Need("debug.getconstants")

                local Current, Words = Debug.Build(
                    Test,
                    [[
                    return function(FindIndex, Write, Word)
                        local Index = FindIndex()

                        if Index then
                            Write(1, Index, Word)
                        end

                        return Index, "$Text"
                    end
                ]]
                )

                local function FindIndex(): number?
                    local Success: boolean, List: unknown = pcall(Constants, 3)

                    return Success and Debug.Find(List, Words.Text) or nil
                end

                local Word: string = Values.RandomName()
                local Index, Result = Current(FindIndex, Test.Target, Word)

                if not Index then
                    Test:Skip("debug.getconstants does not accept a stack level, so there is no index to use")
                end

                Test:Defer(function()
                    Test.Target(Current, Index, Words.Text)
                end)
                Test:Equal(Result, Word, "the string that the running function loads after the change")
            end,
        },
        {
            Name = "type change is clean",
            Level = "Strict",
            Expect = "a number in place of a string raises an error and changes nothing (UNC), or getconstant gives the number",
            Fix = "Compare the type tags and raise an error before you write. Instructions such as GETTABLEKS read a constant without a type check",
            Run = function(Test: Test)
                local Reply, Words = Debug.New(Test, "Reply")
                local Read = Test:Need("debug.getconstant")
                local Success: boolean = pcall(Test.Target, Reply, 1, 5.5)

                Test:Defer(function()
                    Test.Target(Reply, 1, Words.Text)
                end)
                Test:Equal(Read(Reply, 1), Success and 5.5 or Words.Text, "constant 1")
            end,
        },
        {
            Name = "table as value raises an error",
            Level = "Strict",
            Expect = "a table raises an error, and the constant does not change",
            Fix = "Accept only a number, string, boolean or nil as argument 3. No other type is a documented constant",
            Run = function(Test: Test)
                local Reply, Words = Debug.New(Test, "Reply")
                local Read = Test:Need("debug.getconstant")

                Test:Defer(function()
                    Test.Target(Reply, 1, Words.Text)
                end)
                Test:Rejects("a table as value", Test.Target, Reply, 1, {})
                Test:Equal(Read(Reply, 1), Words.Text, "constant 1")
            end,
        },
        {
            Name = "index out of range raises an error",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "the index after the last constant, 0 and -1 each raise an error, and the constants stay the same",
            Fix = "Compare index - 1 with sizek as unsigned numbers before you write, and call luaL_argerror. A write after the array damages the heap, and a call that does nothing hides the mistake of the script",
            Run = function(Test: Test)
                local Reply, Words = Debug.New(Test, "Reply")

                for _, Index: number in { 2, 0, -1 } do
                    Test:Rejects(
                        `index {Index} of a function with 1 constant`,
                        Test.Target,
                        Reply,
                        Index,
                        Values.RandomName()
                    )
                end

                Test:Equal(Reply(), Words.Text, "the return value of the function")
            end,
        },
        {
            Name = "new constant survives a garbage collection",
            Level = "Strict",
            OptIn = "Crash",
            Timeout = 60,
            Expect = "strings that only the constant tables hold are still correct after three collections",
            Fix = "Call luaC_barrier(L, proto, value) after the write. Without it the collector can free the string while the Proto still points to it",
            Run = function(Test: Test)
                local Base: string = Values.RandomName(30)
                local Items: string = string.rep(`function(...) return "{Values.RandomName()}" end, `, 400)
                local List = Debug.Compile(Test, `return \{{Items}}`)

                local Turns: number = Memory.RepeatWhileCollecting(Test, function(Turn: number)
                    if List[Turn] then
                        Test.Target(List[Turn], 1, `{Base}-{Turn}`)
                    end
                end)

                for Position = 1, math.min(Turns, #List) do
                    Test:Equal(List[Position](), `{Base}-{Position}`, `the return value of function {Position}`)
                end
            end,
        },
    },
}

return Definition
