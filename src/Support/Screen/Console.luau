local Env = require("@finalUNC/Shared/Env")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Console = {}

Console.__index = Console

type Fields = {
    Test: Types.Test,
    WasHidden: boolean?,
    RobloxHasFocus: boolean,
}

export type Window = typeof(setmetatable({} :: Fields, Console))

export type Call = {
    IsDone: boolean,
    Success: boolean,
    Result: unknown,
}

local Current: Window? = nil
local IsReadable: boolean, FocusSeconds: number = false, 2
local CodeQuestion: string = "Which code is the last one in the console window of your executor?"
local WindowQuestion: string = "Is the console window of your executor on the screen now?"
local NoWindow: string =
    "No script can see the console window, and Roblox did not report that it took and gave back the focus. So only you can prove that this function works"

local function ReadHidden(): boolean?
    local Success: boolean, Value: unknown = pcall((Env.Find("rconsolehidden")))

    if Success and type(Value) == "boolean" then
        return Value
    end

    return nil
end

local function WatchFocus(Window: Window): ()
    local Input = game:GetService("UserInputService")

    Window.Test:Type(Input, "Instance", "the UserInputService of game")
    Window.Test:Connect(Input.WindowFocusReleased, function(): ()
        Window.RobloxHasFocus = false
    end)
    Window.Test:Connect(Input.WindowFocused, function(): ()
        Window.RobloxHasFocus = true
    end)
end

function Console.New(Test: Types.Test): Window
    if Current and Current.Test == Test then
        return Current
    end

    local Window: Window = setmetatable({
        Test = Test,
        WasHidden = ReadHidden(),
        RobloxHasFocus = true,
    }, Console)

    Current = Window
    WatchFocus(Window)
    Test:Defer(function(): ()
        if Window.WasHidden == false then
            Window:Use("rconsolecreate")
        else
            Window:Close()
        end
    end)

    return Window
end

function Console.NeedClose(Test: Types.Test): () -> ()
    return Test:Find("rconsoledestroy") or Test:Need("rconsolehide")
end

function Console.Use(self: Window, Name: string, ...: unknown): ()
    pcall(Env.Find(Name), ...)
end

function Console.Becomes(self: Window, Hidden: boolean): boolean
    return self.Test:Until(function(): boolean
        return ReadHidden() == Hidden
    end)
end

function Console.ExpectHidden(self: Window, Hidden: boolean, After: string): ()
    if self.WasHidden ~= nil then
        self.Test:True(self:Becomes(Hidden), `rconsolehidden() == {Hidden} within 3 seconds after {After}`)
    end
end

function Console.Open(self: Window): ()
    self:Use("rconsolecreate")

    if self.WasHidden ~= nil then
        self:Becomes(false)
    end
end

function Console.Close(self: Window): ()
    self:Use(Env.Find("rconsoledestroy") and "rconsoledestroy" or "rconsolehide")

    if self.WasHidden ~= nil then
        self:Becomes(true)
    end
end

function Console.StaysOpen(self: Window, After: string): ()
    if self.WasHidden ~= nil then
        self.Test:False(ReadHidden(), `rconsolehidden after {After}`)
    end
end

local function WaitForFocus(Window: Window, RobloxHasFocus: boolean): boolean
    local HasMoved: boolean = Window.Test:Until(function(): boolean
        return Window.RobloxHasFocus == RobloxHasFocus
    end, FocusSeconds)

    FocusSeconds = HasMoved and 2 or 0.3

    return HasMoved
end

function Console.TookFocus(self: Window): boolean
    return WaitForFocus(self, false)
end

function Console.GaveFocusBack(self: Window): boolean
    return WaitForFocus(self, true)
end

function Console.Prepare(self: Window): ()
    self:Close()
    self:Open()
    self:Use("rconsolesettitle", Values.RandomName())
    self:Use("rconsoleclear")
end

function Console.Print(self: Window, Text: string): ()
    self:Use("rconsoleprint", Text)
end

function Console.ReadCode(self: Window, Code: string, What: string): ()
    Question.Read(self.Test, CodeQuestion, Code, What)
end

function Console.NeedReadable(self: Window): ()
    local Code: string = Question.NewCode()

    self:Prepare()

    if IsReadable then
        return
    end

    self:Print(`{Code}\n`)

    local Answer: string? = Question.Ask(self.Test, CodeQuestion, { Code, Question.None })

    if Answer ~= Code then
        self.Test:Skip(
            "you cannot read the console, so this check proves nothing. See the results of rconsolecreate and rconsoleprint"
        )
    end

    IsReadable = true
end

function Console.SeesWindow(self: Window, Want: boolean, After: string): ()
    local Answer: string? = Question.Ask(self.Test, WindowQuestion, { "Yes", "No" })

    self.Test:Equal(Answer, Want and "Yes" or "No", `your answer, is the console window on the screen after {After}`)
end

function Console.NeedGone(self: Window): ()
    self:Close()

    if Question.Ask(self.Test, WindowQuestion, { "Yes", "No" }) ~= "No" then
        self.Test:Skip(
            "the console window is still open after rconsoledestroy, so nobody can see if the function opens it"
        )
    end
end

function Console.NeedWindow(MovesFocus: (Window: Window, Target: any) -> boolean): (Test: Types.Test) -> ()
    local Watch = Proof.Shared(function(Test: Types.Test): { HasMoved: boolean }
        return {
            HasMoved = MovesFocus(Console.New(Test), Test.Target),
        }
    end)

    return function(Test: Types.Test): ()
        if not Question.WasSeen(Test.Target) and not Watch(Test).HasMoved then
            Question.NeedAnswer(Test, Test.Target, NoWindow)
        end
    end
end

Console.NeedText = Question.NeedUser("No script can read the console, so only you can prove that this function works")

function Console.StartCall(Test: Types.Test, ...: unknown): Call
    local Call: Call = {
        IsDone = false,
        Success = false,
        Result = nil,
    }

    local Thread: thread = task.spawn(function(...: unknown): ()
        Call.Success, Call.Result = pcall(Test.Target, ...)
        Call.IsDone = true
    end, ...)

    Test:Defer(function(): ()
        pcall(task.cancel, Thread)
    end)

    return Call
end

function Console.GameContinues(Test: Types.Test): ()
    local Started: number, Frames: number = os.clock(), 0

    Test:Until(function(): boolean
        Frames += 1

        return os.clock() - Started >= 1
    end, 1)

    Test:True(Frames >= 5, "at least 5 frames in one second")
    Test:True(os.clock() - Started < 3, "one second of waiting takes less than 3 seconds")
end

function Console.PrintClosed(Test: Types.Test): ()
    Console.New(Test):Close()

    local Got = Test:Runs(`{Test.TargetName} with a closed console`, Test.Target, `{Values.RandomName()}\n`)

    Test:Equal(Got, nil, "the return value")
end

function Console.PrintOpen(Test: Types.Test): ()
    local Window, Word: string = Console.New(Test), Values.RandomName()
    local IsPublic: boolean = false

    Window:Open()
    Test:Connect(game:GetService("LogService").MessageOut, function(Message: string): ()
        IsPublic = IsPublic or string.find(Message, Word, 1, true) ~= nil
    end)

    local Got = Test:Runs(`{Test.TargetName} with an open console`, Test.Target, `{Word}\n`)

    Test:Equal(Got, nil, "the return value")

    for _ = 1, 3 do
        task.wait()
    end

    if IsPublic then
        Test:Note("the text also appears in the developer console of Roblox, where the game can read it")
    end

    Window:StaysOpen("the text")
end

function Console.PrintEmpty(Test: Types.Test): ()
    Console.New(Test)
    Test:Equal(Test:Runs(`{Test.TargetName} with an empty string`, Test.Target, ""), nil, "the return value")
end

function Console.PrintAsk(Test: Types.Test): ()
    local Window, Code: string = Console.New(Test), Question.NewCode()

    Window:Prepare()
    Test:Runs(`{Test.TargetName} with a code`, Test.Target, `{Code}\n`)
    Window:ReadCode(Code, "the code that you read in the console")

    Question.Remember(Test.Target, true)
end

return Console
