local Console = require("@finalUNC/Support/Console")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"rconsoleinput">

local CannotType: string = "I cannot type there"

local function Listen(Test: Test): any
    local State: { [string]: any } = {}

    local Thread: thread = task.spawn(function()
        State.Results = table.pack(pcall(Test.Target))
    end)

    Test:Defer(function()
        pcall(task.cancel, Thread)
    end)

    return State
end

local function ReadLine(Test: Test, State: any, Task: string): string
    local Asked =
        Question.Open(Test, `{Task} in the console window of your executor, then press Enter.`, { CannotType })

    local Answer: string? = Question.Wait(Test, Asked, function(): any
        return State.Results
    end)

    if Answer then
        Test:Fail("rconsoleinput", "a console window where you can type a line", "you said that you cannot type there")
    elseif not State.Results[1] then
        Test:Fail("rconsoleinput", "the line that you typed", `the error {tostring(State.Results[2])}`)
    end

    return Test:Type(State.Results[2], "string", "the result of rconsoleinput")
end

local function ReadCode(Test: Test, Code: string, What: string): ()
    Test:Equal(string.upper((string.gsub(ReadLine(Test, Listen(Test), `Type {Code}`), "%c+$", ""))), Code, What)
end

local Definition: Types.Definition = {
    Name = "rconsoleinput",
    Category = "Console",
    Tier = "Standard",
    Aliases = { "consoleinput", "rconsoleinputasync" },
    Purpose = "Waits until the user types a line in the console window, and returns the line",
    Signature = "rconsoleinput(): string",
    Lane = "Solo",
    Timeout = 80,
    OptIn = "Prompt",
    Cases = {
        {
            Name = "returns the line that you typed",
            Level = "Core",
            Expect = "the result is the two codes that you typed, with the space between them",
            Fix = "Read the whole line with ReadConsoleW on CONIN$ and push it with lua_pushlstring. scanf with %s stops at the first space",
            Run = function(Test: Test)
                Console.New(Test):Prepare()
                ReadCode(Test, `{Question.NewCode()} {Question.NewCode()}`, "the line that you typed")
            end,
        },
        {
            Name = "waits until you press Enter",
            Level = "Core",
            Expect = "the calling thread still waits half a second after the call, the game continues, and a string comes after Enter",
            Fix = "Return lua_yield from the C function, read the line on a worker thread, and resume the thread of the script when the line is complete",
            Run = function(Test: Test)
                Console.New(Test):Prepare()

                local State, Frames: number = Listen(Test), 0

                Test:Until(function()
                    Frames += 1

                    return State.Results
                end, 0.5)

                Test:Equal(State.Results, nil, "the result half a second after the call")
                Test:True(Frames >= 5, "at least 5 frames while rconsoleinput waits")
                ReadLine(Test, State, "Type nothing")
            end,
        },
        {
            Name = "leaves out the line break",
            Level = "Strict",
            Expect = "the result has no line break at the end",
            Fix = 'Remove \\r\\n from the end of the text that ReadConsoleW gives. With it, a comparison such as Answer == "yes" is never true',
            Run = function(Test: Test)
                Console.New(Test):Prepare()

                local Line: string = ReadLine(Test, Listen(Test), `Type {Question.NewCode()}`)

                Test:Equal(string.match(Line, "[\r\n]"), nil, "the line break in the result")
            end,
        },
        {
            Name = "the second call waits for a new line",
            Level = "Strict",
            Timeout = 150,
            Expect = "two calls give the two lines in the order in which you typed them",
            Fix = "Remove the line break of the first line from the input buffer. If it stays, the second call returns an empty line at once",
            Run = function(Test: Test)
                Console.New(Test):Prepare()

                for _, v: string in { "first", "second" } do
                    ReadCode(Test, Question.NewCode(), `the {v} line`)
                end
            end,
        },
    },
}

return Definition
