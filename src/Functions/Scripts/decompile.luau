local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"decompile">

local Texts: { [number]: string } = {}

local function Decompile(Test: Test, Script: LuaSourceContainer): string
    return Test:Type(Test:Runs(`decompile on {Script.Name}`, Test.Target, Script), "string", "the source text")
end

local function Read(Test: Test, Position: number): string
    if not Texts[Position] then
        local Module = Scripts.Fresh(Test, Position)

        Module.Name = "Module"
        Texts[Position] = Decompile(Test, Module)
    end

    return Texts[Position]
end

local function Run(Test: Test, Text: string): unknown
    local Chunk, Problem = Test:Need("loadstring")(Text)
    local Action = Chunk or Test:Fail("the text from decompile", "text that compiles", tostring(Problem))

    setfenv(
        Action,
        setmetatable({}, {
            __index = getfenv(),
        })
    )

    return Test:Runs("the compiled text", Action)
end

local function CompareFunctions(Test: Test, Value: unknown): ()
    local Got = Test:Type(Value, "table", "the value of the text")

    for _, v: string in { "Read", "Write", "Constants", "Outer", "Count", "Call" } do
        Test:Type(Got[v], "function", `the function {v} of the text`)
    end

    Test:Same({ Got.Constants() }, { "frost", 1234.5, 987654321 }, "the results of Constants")
    Test:Same({ Got.Count(2, 3, nil, nil) }, { 5, 2 }, "the results of Count(2, 3, nil, nil)")
    Test:Same({ Got.Call(math.max, 4, 9) }, { 9 }, "the results of Call(math.max, 4, 9)")

    local First, Second = Got.Outer(4)

    First()
    Test:Equal(First(), 6, "the second result of the counter from Outer(4)")
    Test:Equal(Second(), "second proto", "the result of the second function from Outer(4)")
    Got.Write(1, "ice")

    local Number, Word = Got.Read()

    Test:Equal(Number, 1, 'the number from Read after Write(1, "ice")')
    Test:Equal(Word, "ice", 'the word from Read after Write(1, "ice")')
end

local Definition: Types.Definition = {
    Name = "decompile",
    Category = "Scripts",
    Tier = "Extended",
    Timeout = 60,
    Purpose = "Rebuilds readable Luau source from the bytecode of a script",
    Signature = "decompile(Script: LuaSourceContainer): string",
    Cases = {
        {
            Name = "returns source text",
            Level = "Core",
            Expect = "a module gives a string that is not empty and has no zero bytes",
            Fix = "Return source text. A zero byte means that the result is bytecode or that a buffer has the wrong length",
            Run = function(Test: Test)
                table.clear(Texts)

                local Text: string = Read(Test, 1)

                Test:True(#Text > 0, "the text is not empty")
                Test:Equal(string.find(Text, "\0", 1, true), nil, "the position of the first zero byte")
            end,
        },
        {
            Name = "keeps names and texts",
            Level = "Core",
            Expect = "each field name and each text of the table that the module returns is in the source",
            Fix = "Decode the string table and the table constants of the bytecode. If the text is an error message, look at the bytecode version and at the service that you use",
            Run = function(Test: Test)
                local _, Want = Scripts.Data(Test)
                local Text: string = Read(Test, 1)

                for _, v: string in Scripts.Words(Want) do
                    Test:True(string.find(Text, v, 1, true) ~= nil, `the source contains {v}`)
                end
            end,
        },
        {
            Name = "accepts a Script that runs on the client",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a Script with the RunContext Client gives source text",
            Fix = "Do not refuse the class Script. With the RunContext Client it is on the client with its bytecode, and many games use it in place of a LocalScript",
            Run = function(Test: Test)
                local Script =
                    Lobby.NeedFixture(Test, "Shared", "Scripts.ClientContext", "a Script that runs on the client")

                Test:Differs(Decompile(Test, Script), "", "the source text")
            end,
        },
        {
            Name = "shows a text that only the code has",
            Level = "Core",
            Timeout = 120,
            Expect = "copies of the default LocalScripts, all without a parent and with random names, give the text that only their own code has. In the finalUNC lobby these are ten modules, whose words are in an order that only the server knows",
            Fix = "Decode the constants of the main function and of each inner function. A text that you write from the result of require, or from the name of the script, has nothing from the code",
            Run = function(Test: Test)
                Scripts.CheckCode(Test, function(Script: Scripts.CodeScript): string
                    return Decompile(Test, Script)
                end)
            end,
        },
        {
            Name = "different modules give different text",
            Level = "Core",
            Expect = "two modules with different code do not give the same text",
            Fix = "Decompile the script from argument 1. A fixed text, such as a message that says not supported, is not a result",
            Run = function(Test: Test)
                Test:False(Read(Test, 1) == Read(Test, 2), "the two texts are equal")
            end,
        },
        {
            Name = "the text does the same as the module",
            Level = "Strict",
            Expect = "the text compiles, and it returns the same table as the module, with each number, text and boolean",
            Fix = "Write number constants with full precision, and decode table constants that have values. The compile error or the field name shows what is wrong",
            Run = function(Test: Test)
                local _, Want = Scripts.Data(Test)

                Test:Same(Run(Test, Read(Test, 1)), Want, "the value of the text")
            end,
        },
        {
            Name = "functions in the text do the same as in the module",
            Level = "Strict",
            Expect = "the functions of a module give the same results when they come from the text, with upvalues, extra arguments and inner functions",
            Fix = "Rebuild each Proto with its parameters, its upvalues and its varargs. The message names the function that differs. CAPTURE instructions after NEWCLOSURE say which local or upvalue an inner function uses",
            Run = function(Test: Test)
                local Module =
                    Lobby.NeedFixture(Test, "Shared", "Modules.Loaded", "a module whose functions have known results")

                CompareFunctions(Test, Run(Test, Decompile(Test, Module)))
            end,
        },
        {
            Name = "shows a small change of the code",
            Level = "Strict",
            Expect = "two modules that differ in one number give texts with 1200 and with 1201",
            Fix = "If you cache results, use a hash of the complete bytecode as the key. The name of the script or the size of the bytecode is the same for both modules",
            Run = function(Test: Test)
                local One, _, Changed = Scripts.Twins(Test)

                Test:True(
                    string.find(Decompile(Test, One), "1200", 1, true) ~= nil,
                    "the text of TwinOne contains 1200"
                )
                Test:True(
                    string.find(Decompile(Test, Changed), "1201", 1, true) ~= nil,
                    "the text of TwinChanged contains 1201"
                )
            end,
        },
        {
            Name = "does not stop the game",
            Level = "Strict",
            Expect = "if the call needs more than one second, other threads get frames during that time",
            Fix = "Do the work on another thread and yield the Luau thread that called. Resume it on the game thread when the text is ready",
            Run = function(Test: Test)
                local Module, Frames: number, Active: boolean = Scripts.Fresh(Test), 0, true

                task.spawn(function(): ()
                    while Active do
                        task.wait()
                        Frames += 1
                    end
                end)
                Test:Defer(function(): ()
                    Active = false
                end)

                local Started: number = os.clock()

                Test:Runs("decompile on a module", Test.Target, Module)
                Test:True(os.clock() - Started < 1 or Frames > 1, "the call was short, or other threads could run")
            end,
        },
    },
}

return Definition
