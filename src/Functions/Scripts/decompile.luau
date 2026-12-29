local Scripts = require("@finalUNC/Support/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"decompile">

local Texts: { [number]: string } = {}

local function Decompile(Test: Test, Module: any): string
    return Test:Type(Test:Runs("decompile on a module", Test.Target, Module), "string", "the source text")
end

local function Read(Test: Test, Position: number): string
    if not Texts[Position] then
        local Module = Scripts.Fresh(Test, Position)

        Module.Name = "Module"
        Texts[Position] = Decompile(Test, Module)
    end

    return Texts[Position]
end

local function Run(Test: Test, Text: string): any
    local Action, Problem = Test:Need("loadstring")(Text)

    if type(Action) ~= "function" then
        Test:Fail("the text from decompile", "text that compiles", tostring(Problem))
    end

    setfenv(
        Action,
        setmetatable({}, {
            __index = getfenv(),
        })
    )

    return Test:Runs("the compiled text", Action)
end

local function CompareFunctions(Test: Test, Got: any): ()
    Test:Type(Got, "table", "the value of the text")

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
                local _, Want: any = Scripts.Data(Test)
                local Text: string = Read(Test, 1)

                for _, v: string in Scripts.Words(Want) do
                    Test:True(string.find(Text, v, 1, true) ~= nil, `the source contains {v}`)
                end
            end,
        },
        {
            Name = "shows a text that only the code has",
            Level = "Core",
            Timeout = 120,
            Expect = "a text from a function of the module is in the source, although the value of the module does not show it. In the finalUNC lobby these are ten words in an order that only the server knows",
            Fix = "Decode the constants of each inner function, not only those of the main function. A text that you write from the result of require has the fields but not the code",
            Run = function(Test: Test)
                Scripts.CheckCode(Test, function(Module: any): string
                    return Decompile(Test, Module)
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
                local _, Want: any = Scripts.Data(Test)

                Test:Same(Run(Test, Read(Test, 1)), Want, "the value of the text")
            end,
        },
        {
            Name = "functions in the text do the same as in the module",
            Level = "Strict",
            Expect = "the functions of a module give the same results when they come from the text, with upvalues, extra arguments and inner functions",
            Fix = "Rebuild each Proto with its parameters, its upvalues and its varargs. The message names the function that differs. CAPTURE instructions after NEWCLOSURE say which local or upvalue an inner function uses",
            Run = function(Test: Test)
                local Module = Scripts.Module("Loaded")

                if not Module then
                    Test:Skip("only the finalUNC lobby has a module whose functions have known results")
                end

                CompareFunctions(Test, Run(Test, Decompile(Test, Module)))
            end,
        },
        {
            Name = "shows a small change of the code",
            Level = "Strict",
            Expect = "two modules that differ in one number give texts with 1200 and with 1201",
            Fix = "If you cache results, use a hash of the complete bytecode as the key. The name of the script or the size of the bytecode is the same for both modules",
            Run = function(Test: Test)
                for Name: string, Number: string in
                    {
                        TwinOne = "1200",
                        TwinChanged = "1201",
                    }
                do
                    local Module = Scripts.Module(Name)

                    if not Module then
                        Test:Skip("only the finalUNC lobby has two modules that differ in one number")
                    end

                    local Result = Test:Runs(`decompile on {Name}`, Test.Target, Module)
                    local Text = Test:Type(Result, "string", `the text of {Name}`)

                    Test:True(string.find(Text, Number, 1, true) ~= nil, `the text of {Name} contains {Number}`)
                end
            end,
        },
        {
            Name = "does not stop the game",
            Level = "Strict",
            Expect = "if the call needs more than one second, other threads get frames during that time",
            Fix = "Do the work on another thread and yield the Luau thread that called. Resume it on the game thread when the text is ready",
            Run = function(Test: Test)
                local Module, Frames: number, Active: boolean = Scripts.Fresh(Test), 0, true

                task.spawn(function()
                    while Active do
                        task.wait()
                        Frames += 1
                    end
                end)
                Test:Defer(function()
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
