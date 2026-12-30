local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"debug.setproto">
type Function = ExecutorTypes.Function

local function NewPair(Test: Test): (Function, Function, Debug.Words)
    local Outer, Words = Debug.Build(
        Test,
        [[
        return function(Seed, ...)
            local function First(...)
                return Seed, "$First"
            end

            local function Second(...)
                return Seed, "$Second"
            end

            return First, Second
        end
    ]]
    )
    local Make, Other =
        Debug.Build(Test, [[return function(Seed, ...) return function(...) return Seed, "$New" end end]])

    Words.New = Other.New

    return Outer, Make(5), Words
end

local function CanUndo(Test: Test, GetProto: Function): boolean
    local Outer, New, Words = NewPair(Test)
    local _, Old: any = pcall(GetProto, Outer, 1)

    pcall(Test.Target, Outer, 1, New)
    pcall(Test.Target, Outer, 1, Old)

    local _, First: any = pcall(Outer, 5)
    local _, _, Text: unknown = pcall(First)

    return Text == Words.First
end

local function CheckDefault(Test: Test, New: Function): ()
    local GetFlag: Function = Judge.NeedDefault(Test, "FlagUtil", "CommonUtils", "getUserFlag")
    local GetProto: Function, Word: string = Test:Need("debug.getproto"), Values.RandomName()

    if not CanUndo(Test, GetProto) then
        Test:Unproven(
            "debug.setproto does not take the value of debug.getproto back, so finalUNC changes no function of this game"
        )
    end

    local Inner = GetProto(GetFlag, 1)

    Test:Defer(function(): ()
        Test.Target(GetFlag, 1, Inner)
    end)
    Test.Target(GetFlag, 1, New)

    local Result: unknown = GetFlag(Word)

    Test.Target(GetFlag, 1, Inner)
    Test:Equal(
        Result,
        Word,
        "the result of the default function FlagUtil.getUserFlag with the new inner function, which gives its captured value"
    )
end

local function CheckLobby(Test: Test, New: Function, Words: Debug.Words): ()
    local Outer = Debug.GameFunction(Test, "Outer")
    local Old: Function = Outer(5)

    Test:Defer(function(): ()
        Test.Target(Outer, 1, Old)
    end)
    Test.Target(Outer, 1, New)

    local First: Function = Witness.Run(Test, Outer, 7)
    local _, Text: unknown = First()

    Test:Equal(Text, Words.New, "the text from the inner function that the game made")
end

local Definition: Types.Definition = {
    Name = "debug.setproto",
    Category = "Debug",
    Tier = "Optional",
    Lane = "Hooks",
    Purpose = "Replaces a function that is defined inside another function",
    Signature = "debug.setproto(Target: (...any) -> ...any | number, Index: number, New: (...any) -> ...any): ()",
    Cases = {
        {
            Name = "outer function makes the new function",
            Level = "Core",
            Expect = "the next call of the outer function gives the new inner function",
            Fix = "Write the Proto of the replacement to p[index - 1] of the outer Proto and call luaC_objbarrier. NEWCLOSURE reads the Proto from this array",
            Run = function(Test: Test)
                local Number: number = Values.RandomNumber()

                local function Outer(Seed: number, ...: any): Function
                    local function Inner(...: any): number
                        return Seed
                    end

                    return Inner
                end

                local function Make(Seed: number, ...: any): Function
                    local function New(...: any): number
                        return -Seed
                    end

                    return New
                end

                local Old, New = Outer(Number), Make(Number)

                Test:Defer(function()
                    Test.Target(Outer, 1, Old)
                end)
                Test.Target(Outer, 1, New)
                Test:Equal(Outer(Number)(), -Number, "the result of the new inner function")
            end,
        },
        {
            Name = "changes a function of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, a game function makes the new inner function when a game script calls it. In other games, a default function of Roblox does the same",
            Fix = "Write to the array p of the Proto that Roblox loaded. A change that only your own compiled functions know has no effect here",
            Run = function(Test: Test)
                local _, New, Words = NewPair(Test)

                if Lobby.Exists() then
                    CheckLobby(Test, New, Words)
                else
                    CheckDefault(Test, New)
                end
            end,
        },
        {
            Name = "replaces an inner function that captures nothing",
            Level = "Strict",
            Expect = "after the outer function ran one time, its inner function without captured variables is replaced too",
            Fix = "Luau saves the closure of such a function in k, and DUPCLOSURE does not read the array p. Replace this constant too",
            Run = function(Test: Test)
                local Outer = Debug.New(Test, "Shell")
                local New, Words = Debug.New(Test, "Reply")

                Outer()
                Test.Target(Outer, 1, New)
                Test:Equal(Outer()(), Words.Text, "the text from the new inner function")
            end,
        },
        {
            Name = "other inner functions stay",
            Level = "Strict",
            Expect = "a change of index 2 replaces the second inner function and not the first one",
            Fix = "Subtract 1 from the index exactly one time before you use it in the array p",
            Run = function(Test: Test)
                local Outer, New, Words = NewPair(Test)

                Test.Target(Outer, 2, New)

                local First, Second = Outer(7)
                local _, Text: unknown = Second()

                Test:Equal(Text, Words.New, "the text from inner function 2")
                Test:Same(table.pack(First()), table.pack(7, Words.First), "the results of inner function 1")
            end,
        },
        {
            Name = "debug.getproto gives the replacement",
            Level = "Strict",
            Expect = "getconstants of proto 1 has the new text and not the old text",
            Fix = "Change the same array p that debug.getproto reads. A hook on the outer function is not enough",
            Run = function(Test: Test)
                local Read = Test:Need("debug.getproto")
                local Constants = Test:Need("debug.getconstants")
                local Outer, New, Words = NewPair(Test)

                Test.Target(Outer, 1, New)

                local List = Constants(Read(Outer, 1))

                Test:Contains(List, Words.New, "the constants of proto 1")
                Test:Lacks(List, Words.First, "the constants of proto 1")
            end,
        },
    },
}

return Definition
