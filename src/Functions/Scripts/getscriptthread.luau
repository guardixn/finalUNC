local Judge = require("@finalUNC/Support/Proof/Judge")
local LiveScripts = require("@finalUNC/Support/Scripts/LiveScripts")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getscriptthread">

local function NeedLobby(Test: Test): ()
    Lobby.Need(Test, "a thread with a value that only the server knows")
end

local function WaitFor(Test: Test, Fixture: LiveScripts.Fixture, Script: LocalScript | Script): thread
    local Found: unknown = nil

    LiveScripts.Expect(Test, Fixture, function(): (boolean, string)
        local Thread: any = Test:Runs("getscriptthread on a running script", Test.Target, Script)

        if type(Thread) ~= "thread" then
            return false, Test.Describe(Thread)
        end

        local Status: string = coroutine.status(Thread)

        Found = Thread

        return Status == "suspended", `a thread with the status {Status}`
    end, "the thread of a script that waits", "a thread with the status suspended")

    return Test:Type(Found, "thread", "the thread of a script that waits")
end

local function FindGlobal(Test: Test, Thread: thread, Name: string): unknown
    local Game, Level: number = Witness.Game(Test), 0

    while true do
        local Function = Game.debug.info(Thread, Level, "f")

        if not Function then
            return nil
        end

        local Value: unknown = not Witness.IsNative(Game, Function) and rawget(Game.getfenv(Function), Name) or nil

        if Value ~= nil then
            return Value
        end

        Level += 1
    end
end

local Definition: Types.Definition = {
    Name = "getscriptthread",
    Category = "Scripts",
    Tier = "Extended",
    Timeout = 20,
    Purpose = "Returns the live thread that a running script uses",
    Signature = "getscriptthread(Script: BaseScript | ModuleScript): thread?",
    Cases = Proof.AfterEach(NeedLobby, {
        {
            Name = "returns the thread of a script that waits",
            Level = "Core",
            Expect = "a LocalScript that waits gives a thread with the status suspended",
            Fix = "Walk the threads of the global state and compare the script reference of each one with argument 1. Do not return the thread of the caller, which has the status running",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)

                WaitFor(Test, Fixture, Fixture.Script)
            end,
        },
        {
            Name = "the thread runs the code of the script",
            Level = "Core",
            Expect = "a function on the stack of the thread has the script as its script global. In the finalUNC lobby it also has a global that only this script and the server know",
            Fix = "Push the lua_State that the engine made for the script. A new thread that you make has the right type and status, but it runs other code",
            Run = function(Test: Test)
                local Vault = Lobby.Find("Scripts", "Vault")

                if Vault then
                    Judge.NeedSession(Test)

                    local Thread = Test:Runs("getscriptthread on the script Vault", Test.Target, Vault)
                    local Secret = FindGlobal(Test, Test:Type(Thread, "thread", "the thread"), "TestbedSecret")

                    Judge.CheckAnswer(Test, "Environment", Secret, "the text of the global TestbedSecret")
                    return
                end

                local Fixture = LiveScripts.New(Test)
                local Thread = WaitFor(Test, Fixture, Fixture.Script)

                Test:Equal(
                    FindGlobal(Test, Thread, "script"),
                    Fixture.Script,
                    "the script global of the code that the thread runs"
                )
            end,
        },
        {
            Name = "the thread belongs to the script",
            Level = "Core",
            Expect = "getscriptfromthread on the result gives the same script",
            Fix = "Push the lua_State of the script itself. A new thread that you make for the script has no script reference",
            Run = function(Test: Test)
                local GetScript = Test:Need("getscriptfromthread")
                local Fixture = LiveScripts.New(Test)
                local Thread = WaitFor(Test, Fixture, Fixture.Script)
                local Result = Test:Runs("getscriptfromthread", GetScript, Thread)

                Test:Equal(Result, Fixture.Script, "the script of the thread")
            end,
        },
        {
            Name = "gives the same thread again",
            Level = "Strict",
            Expect = "two calls on one script give the same thread",
            Fix = "Push the existing thread. Do not call lua_newthread, because the caller then gets a thread that runs nothing",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local First = WaitFor(Test, Fixture, Fixture.Script)

                Test:Equal(Test.Target(Fixture.Script), First, "the second thread")
            end,
        },
        {
            Name = "keeps two scripts apart",
            Level = "Strict",
            Expect = "two running scripts give two different threads",
            Fix = "Compare the script pointer of each thread. Two scripts can have the same name and the same code",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local Result = WaitFor(Test, Fixture, Fixture.GetSecond())

                Test:Differs(Result, WaitFor(Test, Fixture, Fixture.Script), "the thread of the second script")
            end,
        },
        {
            Name = "does not read the script global",
            Level = "Strict",
            Expect = "the result does not change after the script sets its script global to nil",
            Fix = "Read the script reference in the data behind lua_State.userdata. Do not search for an environment whose script field matches",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local First = WaitFor(Test, Fixture, Fixture.Script)

                Test:Equal(
                    LiveScripts.WithScript(Test, Fixture, nil, function()
                        return Test.Target(Fixture.Script)
                    end),
                    First,
                    "the thread while the script global is nil"
                )
            end,
        },
        {
            Name = "a script that never ran has no thread",
            Level = "Strict",
            Expect = "a LocalScript without code gives nil",
            Fix = "If no thread belongs to the script, return nil. Do not make a new thread and do not return the thread of the caller",
            Run = function(Test: Test)
                local Script = Test:Make("LocalScript")
                local Result = Test:Runs("getscriptthread on a script that never ran", Test.Target, Script)

                Test:Equal(Result, nil, "the thread of a script that never ran")
                LiveScripts.New(Test)
            end,
        },
        {
            Name = "rejects values that are not scripts",
            Level = "Strict",
            Expect = "nil raises an error, and a Folder gives an error or nil",
            Fix = "Check that argument 1 is an Instance of a script class before you compare its pointer",
            Run = function(Test: Test)
                Test:Rejects("getscriptthread(nil)", Test.Target, nil)
                Scripts.GivesNone(Test, "a Folder", Test:Make("Folder"))
            end,
        },
    }),
}

return Definition
