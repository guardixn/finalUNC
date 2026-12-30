local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getinfo">

local Absolute: ExecutorTypes.Function = math.abs

local function GameFunction(Test: Test): (ExecutorTypes.Function, number)
    if Lobby.Exists() then
        return Judge.Sealed(Test).Upvalues, 2
    end

    return Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "new"), 1
end

local Definition: Types.Definition = {
    Name = "debug.getinfo",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getinfo" },
    Purpose = "Returns a table of facts about a function or about a level of the call stack",
    Signature = "debug.getinfo(Target: (...any) -> ...any | number, Fields: string?): {[string]: any}",
    Cases = {
        {
            Name = "describes a Luau function",
            Level = "Core",
            Expect = 'what is "Lua", name is the name that debug.info gives and func is the same function',
            Fix = 'Call lua_getinfo with "slnauf" and copy what, name and func. The "f" option pushes the function on the stack',
            Run = function(Test: Test)
                local function Sample(First: unknown, Second: unknown, ...: any): (unknown, unknown)
                    return First, Second
                end

                local Info = Test:Type(Test.Target(Sample), "table", "the return value")

                Test:Equal(Info.what, "Lua", "the field what")
                Test:Equal(Info.name, debug.info(Sample, "n"), "the field name")
                Test:Equal(Info.func, Sample, "the field func")
            end,
        },
        {
            Name = "describes a C function",
            Level = "Core",
            Expect = 'what is "C", short_src is "[C]" and func is the same function',
            Fix = "Accept C closures here. Unlike getconstants, this function does not need a proto",
            Run = function(Test: Test)
                local Info = Test:Type(Test.Target(Absolute), "table", "the return value")

                Test:Equal(Info.what, "C", "the field what")
                Test:Equal(Info.short_src, "[C]", "the field short_src")
                Test:Equal(Info.func, Absolute, "the field func")
            end,
        },
        {
            Name = "level 1 is the caller",
            Level = "Core",
            Expect = "debug.getinfo(1).func is the function that runs now",
            Fix = "If the argument is a number, call lua_getinfo(L, level, ...). A Luau wrapper adds one frame, so it must add 1 to the level",
            Run = function(Test: Test)
                local function Current(...: any): ExecutorTypes.FunctionInfo
                    local Info = Test.Target(1)

                    return Info
                end

                local Info = Test:Type(Current(), "table", "the return value for level 1")

                Test:Equal(Info.func, Current, "the field func")
                Test:Equal(Info.name, debug.info(Current, "n"), "the field name")
            end,
        },
        {
            Name = "short_src is the source that debug.info gives",
            Level = "Core",
            Expect = 'short_src is the same text as debug.info(Function, "s")',
            Fix = "Copy ar.short_src. Do not return the full source or the script name",
            Run = function(Test: Test)
                local function Sample(...: any): string
                    return "sample"
                end

                local Info = Test:Type(Test.Target(Sample), "table", "the return value")

                Test:Equal(Info.short_src, debug.info(Sample, "s"), "the field short_src")
            end,
        },
        {
            Name = "level 2 is the caller of the caller",
            Level = "Strict",
            Expect = "debug.getinfo(2).func is the function that called the current function",
            Fix = "Pass the level to lua_getinfo without a change. Level 0 is the C function, level 1 is its caller",
            Run = function(Test: Test)
                local function Leaf(...: any): ExecutorTypes.FunctionInfo
                    local Info = Test.Target(2)

                    return Info
                end

                local function Middle(...: any): ExecutorTypes.FunctionInfo
                    local Info = Leaf()

                    return Info
                end

                local Info = Test:Type(Middle(), "table", "the return value for level 2")

                Test:Equal(Info.func, Middle, "the field func")
            end,
        },
        {
            Name = "currentline of a level is the running line",
            Level = "Strict",
            Expect = 'currentline is the line of the call, the same as debug.info(1, "l") on that line',
            Fix = "Copy ar.currentline after lua_getinfo with the level. Do not return linedefined for a level",
            Run = function(Test: Test)
                local function Current(...: any): (ExecutorTypes.FunctionInfo, number)
                    local Info, Line: number = Test.Target(1), debug.info(1, "l")

                    return Info, Line
                end

                local Info, Line = Current()

                Test:Type(Info, "table", "the return value for level 1")
                Test:Equal(Info.currentline, Line, "the field currentline")
            end,
        },
        {
            Name = "currentline of a function has a known value",
            Level = "Strict",
            Expect = "for a function argument, currentline is -1 (UNC) or the line of the definition",
            Fix = "A function that does not run has no current line. Return -1, or the linedefined that lua_getinfo gives",
            Run = function(Test: Test)
                local function Sample(...: any): string
                    return "sample"
                end

                local Info = Test:Type(Test.Target(Sample), "table", "the return value")

                Test:OneOf(Info.currentline, { -1, debug.info(Sample, "l") }, "the field currentline")
            end,
        },
        {
            Name = "counts the parameters",
            Level = "Strict",
            Expect = "numparams counts the fixed parameters, and is_vararg is 1 or 0 (UNC), or true or false",
            Fix = "Copy ar.nparams to numparams and ar.isvararg to is_vararg. Prefer the number: a script that compares is_vararg with 1 fails with a boolean",
            Run = function(Test: Test)
                local function Variadic(First: unknown, Second: unknown, ...: any): (unknown, unknown)
                    return First, Second
                end

                local function Fixed(First: unknown): unknown
                    return First
                end

                local Open = Test:Type(Test.Target(Variadic), "table", "the return value for the variadic function")
                local Closed = Test:Type(Test.Target(Fixed), "table", "the return value for the fixed function")

                Test:Equal(Open.numparams, 2, "numparams of the variadic function")
                Test:OneOf(Open.is_vararg, { 1, true }, "is_vararg of the variadic function")
                Test:Equal(Closed.numparams, 1, "numparams of the fixed function")
                Test:OneOf(Closed.is_vararg, { 0, false }, "is_vararg of the fixed function")
            end,
        },
        {
            Name = "counts the upvalues",
            Level = "Strict",
            Expect = "nups is the number of captured variables, 4 for one function and 1 for another",
            Fix = "The Luau field is ar.nupvals, but the key in the table is nups",
            Run = function(Test: Test)
                local Read, _, Peek = Debug.Capture(Values.RandomNumber())
                local Many = Test:Type(Test.Target(Read), "table", "the return value for the first function")
                local Single = Test:Type(Test.Target(Peek), "table", "the return value for the second function")

                Test:Equal(Many.nups, 4, "nups of a function with 4 upvalues")
                Test:Equal(Single.nups, 1, "nups of a function with 1 upvalue")
            end,
        },
        {
            Name = "source holds the full chunk name",
            Level = "Strict",
            Expect = "source is a string, and it contains the chunk name that loadstring got",
            Fix = "Copy ar.source, the chunk name with its = or @ mark. It is not the text of the script",
            Run = function(Test: Test)
                local Sample: ExecutorTypes.Function = Debug.Compile(Test, "return function(...) return 1 end")
                local Name: string = debug.info(Sample, "s")
                local Info = Test:Type(Test.Target(Sample), "table", "the return value")

                local Source = Test:Type(Info.source, "string", "the field source")

                Test:True(
                    string.find(Source, Name, 1, true) ~= nil,
                    `source contains {Name}, the short source from debug.info`
                )
            end,
        },
        {
            Name = "accepts letters for the fields",
            Level = "Strict",
            Expect = 'debug.getinfo(Function, "nf") has the same name and func as the call without letters',
            Fix = "Pass argument 2 to lua_getinfo as the list of options, or ignore it. An error stops scripts that ask for a few fields only",
            Run = function(Test: Test)
                local function Sample(...: any): string
                    return "sample"
                end

                local Info =
                    Test:Type(Test:Runs('the call with "nf"', Test.Target, Sample, "nf"), "table", "the return value")

                Test:Equal(Info.name, debug.info(Sample, "n"), "the field name")
                Test:Equal(Info.func, Sample, "the field func")
            end,
        },
        {
            Name = "describes a function of the game",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a game function with 2 captured variables has nups 2 and the source that debug.info gives. In other games, the default function BaseOcclusion.new has nups 1",
            Fix = "Read the same Proto fields for game functions. If only this check fails, you use an encoding that fits the scripts of the executor and not the ones that Roblox loaded",
            Run = function(Test: Test)
                local Function: ExecutorTypes.Function, Captured: number = GameFunction(Test)

                local Info = Test:Type(Test.Target(Function), "table", "the return value")

                Test:Equal(Info.nups, Captured, "the field nups")
                Test:Equal(Info.short_src, debug.info(Function, "s"), "the field short_src")
            end,
        },
        {
            Name = "level past the end has no result",
            Level = "Strict",
            Expect = "level 10000 gives nil or an error, and never a table",
            Fix = "Check that lua_getinfo returns 1 before you build the table. Without the check the fields hold old memory",
            Run = function(Test: Test)
                Test:GivesNone("level 10000", Test.Target, 10000)
            end,
        },
        {
            Name = "table as target gives no result",
            Level = "Strict",
            Expect = "a value that is not a function and not a level gives an error or nil",
            Fix = "Check the type of argument 1 and call luaL_typeerror for all other types",
            Run = function(Test: Test)
                Test:GivesNone("a table as target", Test.Target, {})
            end,
        },
    },
}

return Definition
