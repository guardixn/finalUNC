local Closures = require("@finalUNC/Support/Closures/Closures")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"loadstring">
type Function = ExecutorTypes.Function

type Syntax = {
    Name: string,
    Source: string,
    Want: unknown,
}

local MostScripts: number = 3
local BytecodeOfReturn1: string =
    "0e0300000124010000010a00034100000005000000160002000102000000000000f03f0001000000000000"

local Common: { Syntax } = {
    {
        Name = "compound assignment",
        Source = "local A = 7 A += 3 A -= 1 A *= 4 A /= 2 A //= 5 A %= 2 A ^= 3 return A",
        Want = 1,
    },
    {
        Name = "string assignment with ..=",
        Source = "local A = 'x' A ..= 'y' return A",
        Want = "xy",
    },
    {
        Name = "floor division",
        Source = "return -7 // 2",
        Want = -4,
    },
    {
        Name = "continue",
        Source = "local T = 0 for I = 1, 5 do if I % 2 == 0 then continue end T += I end return T",
        Want = 9,
    },
    {
        Name = "if expression",
        Source = "local A = 3 return if A > 5 then 'big' elseif A > 2 then 'mid' else 'small'",
        Want = "mid",
    },
    {
        Name = "string interpolation",
        Source = "local A = 4 return `v{A + 1}`",
        Want = "v5",
    },
    {
        Name = "a for loop over a table without pairs",
        Source = "local T = 0 for K, V in {4, 5} do T += K * V end return T",
        Want = 14,
    },
}

local Modern: { Syntax } = {
    {
        Name = "number forms",
        Source = "return 0b1011 + 0xFF + 1_000",
        Want = 1266,
    },
    {
        Name = "string escapes",
        Source = [[return '\x41\z   \u{42}\67']],
        Want = "ABC",
    },
    {
        Name = "types and generics",
        Source = [[
            type P<T> = {First: T, read Second: T?}
            export type Q = 'a' | 'b'
            local function F<T...>(...: T...): T... return ... end
            local V = (F(6) :: any) :: number
            return V
        ]],
        Want = 6,
    },
    {
        Name = "type functions",
        Source = "type function Same(T) return T end local A: Same<number> = 2 return A",
        Want = 2,
    },
    {
        Name = "attributes",
        Source = "@native local function F() return 3 end return F()",
        Want = 3,
    },
    {
        Name = "keywords as names",
        Source = "local continue, type, const, export = 1, 2, 3, 4 return continue + type + const + export",
        Want = 10,
    },
}

local Recent: { Syntax } = {
    {
        Name = "while local",
        Source = "local T = {3, 4} local S = 0 while local V = table.remove(T) do S += V end return S",
        Want = 7,
    },
    {
        Name = "a new variable in each round of while local",
        Source = [[
            local List = {}

            for Number = 1, 2 do
                local Next = Number

                while local Value = Next do
                    Next = nil
                    List[Number] = function() return Value end
                end
            end

            return List[1]() + List[2]() * 10
        ]],
        Want = 21,
    },
    {
        Name = "if const",
        Source = "local S = 7 if const X = S then return X end return 0",
        Want = 7,
    },
    {
        Name = "if local with a name that already exists",
        Source = "local X = 9 if local X = false then return 1 else return X end",
        Want = 9,
    },
    {
        Name = "if local in an expression",
        Source = "return if local X = tonumber('5') then X + 1 else 0",
        Want = 6,
    },
}

local function Load(Test: Test, Text: string, Name: string?, What: string?): Function
    local Chunk, Problem = Test.Target(Text, Name)

    if type(Chunk) == "function" then
        return Chunk
    end

    return Test:Fail(
        What or "the first return value for good source",
        "a function",
        `{type(Chunk)}, with the message {tostring(Problem)}`
    )
end

local function Evaluate(Test: Test, List: { Syntax }): ()
    for _, v: Syntax in List do
        local Chunk = Load(Test, v.Source, Test:Random(), `the syntax "{v.Name}"`)

        Test:Equal(Chunk(), v.Want, `the result of the syntax "{v.Name}"`)
    end
end

local function EvaluateRecent(Test: Test, Release: string, Item: Syntax): ()
    local Chunk, Problem = Test.Target(Item.Source, Test:Random())

    if type(Chunk) == "function" then
        Test:Equal(Chunk(), Item.Want, `the result of the syntax "{Item.Name}"`)
        return
    end

    Test:Note(`the message of the compiler was: {tostring(Problem)}`)
    Test:Skip(`the compiler does not know {Item.Name}, which Luau has since release {Release}. The score stays`)
end

local function HasText(Text: string, Part: string): boolean
    return string.find(Text, Part, 1, true) ~= nil
end

local function Includes(Test: Test, Value: unknown, Part: string, What: string): ()
    local Text = Test:Type(Value, "string", What)

    if not HasText(Text, Part) then
        Test:Fail(What, `a string that contains {Part}`, `"{string.sub(Text, 1, 200)}"`)
    end
end

local function ReadBytecode(): { string }
    local Result: { string } = {
        (string.gsub(BytecodeOfReturn1, "%x%x", function(Byte: string)
            return string.char(tonumber(Byte, 16) or 0)
        end)),
    }
    local FromScript: any = Env.Find("getscriptbytecode")

    local function Add(Success: boolean, Data: unknown): ()
        if Success and type(Data) == "string" and HasText(Data, "\0") and not string.find(Data, "^%s*\0") then
            table.insert(Result, Data)
        end
    end

    Add(pcall(Env.Find("getfunctionbytecode"), Closures.Echo("Real")))

    for Position: number, v: LuaSourceContainer in (FromScript and GameModules.RunningScripts() or {}) do
        if Position > MostScripts then
            break
        end

        Add(pcall(FromScript, v))
    end

    return Result
end

local Definition: Types.Definition = {
    Name = "loadstring",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "load_string" },
    Purpose = "Compiles Luau source text into a function, or returns nil and the error message",
    Signature = "loadstring(Source: string, ChunkName: string?): (((...any) -> ...any)?, string?)",
    Cases = {
        {
            Name = "makes a function that runs the source",
            Level = "Core",
            Expect = "the function runs the source, takes its arguments from ... and returns all values",
            Fix = "Compile the source with luau_compile, load it with luau_load, and return the closure without calling it",
            Run = function(Test: Test)
                local Result, Problem = Test.Target("return 1 + 2")
                local Chunk = Test:Type(Result, "function", "the first return value")

                Test:Equal(Problem, nil, "the second return value for good source")
                Test:Equal(Chunk(), 3, "the result of 1 + 2")
                Test:Same(
                    table.pack(Load(Test, "return select('#', ...), ...")(1, nil, 3, nil)),
                    table.pack(4, 1, nil, 3, nil),
                    "the arguments that come back"
                )
            end,
        },
        {
            Name = "returns nil and a message for bad source",
            Level = "Core",
            Expect = "bad source raises no error. The results are nil and a message with the chunk name",
            Fix = "Check the status of luau_load. If it is not 0, push nil, put it below the message and return 2 values. Do not call lua_error",
            Run = function(Test: Test)
                local Name: string = Test:Random()

                for _, v: string in { "x x", "Example = ", "return 1 != 2", "break" } do
                    local Chunk, Problem = Test:Runs(`loadstring("{v}")`, Test.Target, v, Name)

                    Test:Equal(Chunk, nil, `the first return value for "{v}"`)
                    Includes(
                        Test,
                        Problem,
                        Name,
                        `the second return value for "{v}", which must have the chunk name in it`
                    )
                end
            end,
        },
        {
            Name = "uses the globals of the caller",
            Level = "Core",
            Expect = "the source sees game, and the caller sees a global that the source sets",
            Fix = "Give the new closure the globals of the calling thread (L->gt). Do not make a private environment for it",
            Run = function(Test: Test)
                local Key: string, GetShared: any = Values.RandomName(), Env.Find("getgenv")

                Test:Defer(function()
                    getfenv()[Key] = nil
                    pcall(function(): ()
                        GetShared()[Key] = nil
                    end)
                end)
                Test:True(rawequal(Load(Test, "return game")(), game), "the source gets the same game object")
                Load(Test, `{Key} = \{'Example'}`)()

                local Value = Test:Type(getfenv()[Key], "table", "the global that the source set, read by the caller")

                Test:Equal(Value[1], "Example", "the first entry of the global")
            end,
        },
        {
            Name = "refuses bytecode",
            Level = "Core",
            Expect = "compiled bytecode gives nil and a message, or an error, but never a function",
            Fix = "Send every input through the compiler. Do not look at the first byte to find bytecode, because crafted bytecode can take control of the client",
            Run = function(Test: Test)
                local List: { string } = ReadBytecode()

                for _, v: string in List do
                    local Success: boolean, Result: unknown = Test:Try(Test.Target, v, Test:Random())

                    Test:False(
                        Success and type(Result) == "function",
                        `whether loadstring makes a function from {#v} bytes of bytecode`
                    )
                end

                if #List == 1 then
                    Test:Note("this executor gives no bytecode of its own, so only a fixed sample was used")
                end
            end,
        },
        {
            Name = "knows the common Luau syntax",
            Level = "Core",
            Expect = "+=, //, continue, if expressions, string interpolation and loops over tables compile and give the correct value",
            Fix = "Update the Luau compiler library in the executor. A Lua 5.1 compiler does not know this syntax",
            Run = function(Test: Test)
                Evaluate(Test, Common)
            end,
        },
        {
            Name = "knows types, attributes and new literals",
            Level = "Strict",
            Expect = "type annotations, type functions, @native, binary numbers and all escapes compile and give the correct value",
            Fix = "Update the Luau compiler library in the executor. All of this syntax is in Luau since release 0.655 of December 2024",
            Run = function(Test: Test)
                Evaluate(Test, Modern)
            end,
        },
        {
            Name = "knows const",
            Level = "Strict",
            Expect = "const A = 2 and const function compile, and a new value for a const is a compile error",
            Fix = "Update the Luau compiler library in the executor to release 0.727 of June 2026 or newer. Roblox uses this syntax too",
            Run = function(Test: Test)
                Evaluate(Test, {
                    {
                        Name = "const",
                        Source = "const A, B = 2, 5 const function F() return A * B end return F()",
                        Want = 10,
                    },
                })
                Test:Equal((Test.Target("const X = 1 X = 2")), nil, "the first return value for a write to a const")
            end,
        },
        {
            Name = "knows if local and while local",
            Level = "Strict",
            Expect = "a variable in the condition of if and while compiles, has the correct scope and is new in each round. A write to an if const variable is a compile error",
            Fix = "Update the Luau compiler library in the executor to release 0.746 or newer, and turn on the flags LuauExperimentalIfLocalSyntax and LuauExperimentalWhileLocalSyntax. The open source release has both off. An executor without this syntax skips the check",
            Run = function(Test: Test)
                for _, v: any in Recent do
                    EvaluateRecent(Test, "0.746 of November 2026", v)
                end

                Test:Equal(
                    (Test.Target("if const X = 1 then X = 2 end")),
                    nil,
                    "the first return value for a write to an if const variable"
                )
            end,
        },
        {
            Name = "knows attributes with parameters",
            Level = "Strict",
            Expect = "@[deprecated {...}] before a function compiles",
            Fix = "Update the Luau compiler library in the executor. Luau has this syntax since release 0.698 of October 2025",
            Run = function(Test: Test)
                Evaluate(Test, {
                    {
                        Name = "attributes with parameters",
                        Source = "@[deprecated {use = 'G', reason = 'old'}] local function F() return 3 end return F()",
                        Want = 3,
                    },
                })
            end,
        },
        {
            Name = "knows explicit type arguments",
            Level = "Strict",
            Expect = "a call such as F<<number>>(8) compiles",
            Fix = "Update the Luau compiler library in the executor to release 0.714 or newer. An executor with an older compiler skips this check",
            Run = function(Test: Test)
                EvaluateRecent(Test, "0.714 of March 2026", {
                    Name = "explicit type arguments",
                    Source = "local function F<T>(A: T): T return A end return F<<number>>(8)",
                    Want = 8,
                })
            end,
        },
        {
            Name = "uses the chunk name and the lines",
            Level = "Strict",
            Expect = "compile errors, runtime errors and debug.info give the chunk name, and errors give the correct line",
            Fix = 'Give the second argument to luau_load as the chunk name. Luau writes [string "Name"], or only Name if the chunk name starts with = or @',
            Run = function(Test: Test)
                local Name: string = Test:Random()
                local _, Problem = Test.Target("local a = 1\nlocal b = 2\nlocal = 3", Name)

                Includes(Test, Problem, `[string "{Name}"]:3:`, "the compile error for bad source on line 3")

                local Success: boolean, Message: unknown = pcall(Load(Test, "\n\nerror('boom')", Name))

                Test:False(Success, "the source with error('boom') runs without an error")

                for _, v: string in { Name, ":3:", "boom" } do
                    Includes(Test, Message, v, "the runtime error of error('boom') on line 3")
                end

                Includes(Test, debug.info(Load(Test, "return 1", Name), "s"), Name, "the source name from debug.info")

                local Short: string = debug.info(Load(Test, "return 1", `={Name}`), "s")

                Includes(Test, Short, Name, "the source name from debug.info for a chunk name with = in front")
                Test:False(HasText(Short, `={Name}`), "the source name from debug.info still has the = in front")
            end,
        },
        {
            Name = "reports the limits of the compiler",
            Level = "Strict",
            Expect = "too many locals, too many arguments and too many brackets give nil and a message",
            Fix = "Call luau_compile or Luau::compile. Both return each error as data with version byte 0, and luau_load turns it into a message. If you call Luau::compileOrThrow, catch CompileError and not only ParseErrors",
            Run = function(Test: Test)
                local Lines: { string }, Arguments: { string } = {}, {}

                for Position = 1, 201 do
                    table.insert(Lines, `local v{Position} = Source()`)
                end

                for Position = 1, 201 do
                    table.insert(Lines, `Use(v{Position})`)
                end

                for _ = 1, 300 do
                    table.insert(Arguments, "Source()")
                end

                local Sources: { [string]: string } = {
                    ["201 locals"] = table.concat(Lines, "\n"),
                    ["300 arguments"] = `return Source({table.concat(Arguments, ", ")})`,
                    ["2000 brackets"] = `return {string.rep("(", 2000)}1{string.rep(")", 2000)}`,
                }

                for Label: string, v: string in Sources do
                    local Chunk, Problem = Test:Runs(`loadstring with {Label}`, Test.Target, v, Test:Random())

                    Test:Equal(Chunk, nil, `the first return value for {Label}`)
                    Test:Type(Problem, "string", `the second return value for {Label}`)
                end
            end,
        },
        {
            Name = "follows setfenv",
            Level = "Strict",
            Expect = "after setfenv, globals and library functions come from the new environment",
            Fix = "Return the closure from luau_load itself. setfenv changes the env field of the closure that it gets, so a wrapper around the real function keeps the old globals. setfenv also turns safeenv off for the new table, so do not turn it on again",
            Run = function(Test: Test)
                local Chunk = Load(Test, "return Value, math.abs(Value or 0)")

                setfenv(Chunk, {
                    Value = 5,
                    math = {
                        abs = function(): number
                            return 7
                        end,
                    },
                })
                Test:Same(table.pack(Chunk()), table.pack(5, 7), "the results with the new environment")
            end,
        },
        {
            Name = "makes a new Luau function that can yield",
            Level = "Strict",
            Expect = "each call gives a new Luau function, which runs on the thread of its caller and can yield",
            Fix = "Return the closure from luau_load itself. A C function around it, or a new thread for each call, breaks yields and coroutine.running",
            Run = function(Test: Test)
                local Chunk = Load(Test, "return coroutine.running(), coroutine.yield(7)")
                local Thread: thread = coroutine.create(Chunk)

                Test:Differs(
                    Load(Test, "return coroutine.running(), coroutine.yield(7)"),
                    Chunk,
                    "the function from a second call"
                )
                Test:Differs(debug.info(Chunk, "s"), "[C]", "the source from debug.info")
                Test:Same(
                    table.pack(coroutine.resume(Thread)),
                    table.pack(true, 7),
                    "the values that the source yields"
                )
                Test:Same(
                    table.pack(coroutine.resume(Thread, 9)),
                    table.pack(true, Thread, 9),
                    "the results after the yield"
                )
            end,
        },
        {
            Name = "the new function has the rights of your script",
            Level = "Strict",
            Expect = "a loaded function can read the name of a child of CoreGui, when your script can do it",
            Fix = "Roblox checks the capabilities of the running function and not only the identity of the thread. Give each Proto of the new function, also the nested ones, the same capabilities as your main script",
            Run = function(Test: Test)
                local function Read(): string
                    return game:GetService("CoreGui"):GetChildren()[1].Name
                end

                if not pcall(Read) then
                    Test:Skip("this script cannot read CoreGui itself, so there are no rights to compare")
                end

                local Inner =
                    Load(Test, "return function() return game:GetService('CoreGui'):GetChildren()[1].Name end")

                Test:Type(
                    Test:Runs("the loaded function that reads CoreGui", Inner()),
                    "string",
                    "the name of a child of CoreGui"
                )
            end,
        },
        {
            Name = "follows --!optimize",
            Level = "Strict",
            Expect = "with --!optimize 0 an inner function without upvalues is a new one each time, with 1 it is the same one, and with 2 a small local function is also built into its caller",
            Fix = "Give the source to the compiler without a change. Luau reads the comment itself, and it comes before the optimizationLevel of your CompileOptions. Do not remove comments, and do not put code in front of the first line",
            Run = function(Test: Test)
                local Source: string = [[
                    local function New() return function() return 1 end end
                    local function Running() return debug.info(1, "f") end

                    return New() == New(), Running() == debug.info(1, "f")
                ]]
                local Wanted: { [number]: { boolean } } = {
                    [0] = { false, false },
                    [1] = { true, false },
                    [2] = { true, true },
                }

                for Level = 0, 2 do
                    Test:Same(
                        { Load(Test, `--!optimize {Level}\n{Source}`)() },
                        Wanted[Level],
                        `whether the inner functions are the same one, and whether the small function is built in, at level {Level}`
                    )
                end
            end,
        },
        {
            Name = "accepts unusual but valid source",
            Level = "Strict",
            Expect = "an empty string, a comment, Windows line ends, UTF-8 characters and a string of one megabyte all compile",
            Fix = "Give the full length from luaL_checklstring to the compiler. Do not refuse an empty string, do not change the bytes, and do not copy into a buffer of fixed size",
            Run = function(Test: Test)
                for _, v: string in { "", "-- only a comment" } do
                    Test:Equal(select("#", Load(Test, v)()), 0, `the number of results of "{v}"`)
                end

                Test:Equal(
                    Load(Test, "local A = 1\r\nlocal B = 2\r\nreturn A + B\r\n")(),
                    3,
                    "the result of source with Windows line ends"
                )
                Test:Equal(Load(Test, "return '\u{20AC}\u{1F600}'")(), "\u{20AC}\u{1F600}", "the UTF-8 characters")
                Test:Equal(
                    #Load(Test, `return '{string.rep("a", 1048576)}'`)(),
                    1048576,
                    "the length of the long string"
                )
            end,
        },
        {
            Name = "makes no function from another type",
            Level = "Strict",
            Expect = "nil, a table and a function give an error, or nil and a message",
            Fix = "Check the first argument with luaL_checklstring before you compile",
            Run = function(Test: Test)
                local Wrong = table.pack({}, print, nil)

                for Position = 1, Wrong.n do
                    local Success: boolean, Result: unknown = Test:Try(Test.Target, Wrong[Position])

                    Test:False(
                        Success and type(Result) == "function",
                        `whether loadstring makes a function from a value of type {type(Wrong[Position])}`
                    )
                end
            end,
        },
        {
            Name = "new code gives the right number",
            Level = "Core",
            Expect = "a chunk with a loop, a function and random numbers returns the number that the same steps give anywhere else",
            Fix = "Compile the text of this call and run it. A result that you keep from an earlier call is wrong for new numbers",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "loadstring", function(Source: string): unknown
                    local Chunk =
                        Test:Type(Test:Runs("loadstring", Test.Target, Source), "function", "the result of loadstring")

                    return Chunk()
                end)
            end,
        },
    },
}

return Definition
