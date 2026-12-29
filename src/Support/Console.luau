local Env = require("@finalUNC/Core/Env")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Console = {}

Console.__index = Console

local IsReadable: boolean = false
local CodeQuestion: string = "Which code is the last one in the console window of your executor?"
local WindowQuestion: string = "Is the console window of your executor on the screen now?"

function Console.New(Test: Types.Test): any
    local self: any = setmetatable({
        Test = Test,
    }, Console)

    self.WasHidden = self:IsHidden()
    Test:Defer(function()
        if self.WasHidden == false then
            self:Use("rconsolecreate")
        else
            self:Close()
        end
    end)

    return self
end

function Console.NeedClose(Test: Types.Test): any
    return Test:Find("rconsoledestroy") or Test:Need("rconsolehide")
end

function Console:Use(Name: string, ...: any): ()
    pcall(Env.Find(Name), ...)
end

function Console:IsHidden(): boolean?
    local Success: boolean, Value: any = pcall((Env.Find("rconsolehidden")))

    if Success and type(Value) == "boolean" then
        return Value
    end

    return nil
end

function Console:Becomes(Hidden: boolean): boolean
    return self.Test:Until(function()
        return self:IsHidden() == Hidden
    end, 3)
end

function Console:ExpectHidden(Hidden: boolean, After: string): ()
    if self.WasHidden ~= nil then
        self.Test:True(self:Becomes(Hidden), `rconsolehidden() == {Hidden} within 3 seconds after {After}`)
    end
end

function Console:Open(): ()
    self:Use("rconsolecreate")

    if self.WasHidden ~= nil then
        self:Becomes(false)
    end
end

function Console:Close(): ()
    self:Use(Env.Find("rconsoledestroy") and "rconsoledestroy" or "rconsolehide")

    if self.WasHidden ~= nil then
        self:Becomes(true)
    end
end

function Console:StaysOpen(After: string): ()
    if self.WasHidden ~= nil then
        self.Test:False(self:IsHidden(), `rconsolehidden after {After}`)
    end
end

function Console:Prepare(): ()
    self:Close()
    self:Open()
    self:Use("rconsolesettitle", Values.RandomName())
    self:Use("rconsoleclear")
end

function Console:Print(Text: string): ()
    self:Use("rconsoleprint", Text)
end

function Console:ReadCode(Code: string, What: string): ()
    Question.Read(self.Test, CodeQuestion, Code, What)
end

function Console:NeedReadable(): ()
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

function Console:SeesWindow(Want: boolean, After: string): ()
    local Answer: string? = Question.Ask(self.Test, WindowQuestion, { "Yes", "No" })

    self.Test:Equal(Answer, Want and "Yes" or "No", `your answer, is the console window on the screen after {After}`)
end

function Console:NeedGone(): ()
    self:Close()

    if Question.Ask(self.Test, WindowQuestion, { "Yes", "No" }) ~= "No" then
        self.Test:Skip(
            "the console window is still open after rconsoledestroy, so nobody can see if the function opens it"
        )
    end
end

function Console.NeedWindow(Test: Types.Test): ()
    if Question.WasSeen(Test.Target) then
        return
    end

    local Hidden: any = Env.Find("rconsolehidden")

    if not Hidden then
        Test:Skip(
            `this executor has no rconsolehidden, so no script can see if the console window is open. {Question.HowTo}`
        )
    elseif not Question.IsNative(Test, Test.Target) or not Question.IsNative(Test, Hidden) then
        Test:Skip(
            `{Test.TargetName} or rconsolehidden is a Luau function here, and a script can imitate both. {Question.HowTo}`
        )
    end
end

Console.NeedText = Question.NeedUser("No script can read the console, so only you can prove that this function works")

function Console.GameContinues(Test: Types.Test): ()
    local Started: number, Frames: number = os.clock(), 0

    Test:Until(function()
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

    Test:Connect(game:GetService("LogService").MessageOut, function(Message: string)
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
