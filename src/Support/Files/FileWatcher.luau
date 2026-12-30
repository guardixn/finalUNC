local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"DirectoryWatcher.new">

export type Watch = {
    Count: number,
    Names: { string },
    Connections: { ExecutorTypes.SignalConnection },
    CanStop: boolean,
    HasDepth: boolean,
    Stop: () -> (),
}

local FileWatcher = {}

local QuietSeconds: number, PokeSeconds: number = 0.5, 0.7

local function NewWatch(Watcher: any): Watch
    local Destroy: ((Watcher: ExecutorTypes.DirectoryWatcher) -> ())? = Env.Read(Watcher, "Destroy")
    local HasStopped: boolean = false

    local Seen: Watch = {
        Count = 0,
        Names = {},
        Connections = {},
        CanStop = Destroy ~= nil,
        HasDepth = type(Env.Read(Watcher, "Recursive")) == "boolean",
        Stop = function(): () end,
    }

    function Seen.Stop(): ()
        if HasStopped then
            return
        end

        HasStopped = true

        if Destroy then
            Destroy(Watcher)
            return
        end

        for _, v: ExecutorTypes.SignalConnection in Seen.Connections do
            v:Disconnect()
        end
    end

    return Seen
end

local function Listen(Test: Test, Seen: Watch, Signal: any, Name: string, OnEvent: (() -> ())?): ()
    local Connection = Test:Runs(`{Name}:Connect`, function(): ExecutorTypes.SignalConnection
        return Signal:Connect(function(Path: unknown): ()
            Seen.Count += 1

            if OnEvent then
                pcall(OnEvent)
            end

            if type(Path) == "string" then
                table.insert(Seen.Names, Path)
            end
        end)
    end)

    table.insert(Seen.Connections, Connection)
end

function FileWatcher.Watch(Test: Test, Folder: string, OnEvent: (() -> ())?, IsRecursive: boolean?): Watch
    local Watcher = Test:Runs("DirectoryWatcher.new on an existing folder", Test.Target, Folder, IsRecursive)
    local Seen: Watch = NewWatch(Watcher)

    Test:Defer(Seen.Stop)
    Test:Differs(Watcher, nil, "the return value of DirectoryWatcher.new")

    local OnChanged: any, OnCreated: any = Env.Read(Watcher, "OnChanged"), Env.Read(Watcher, "OnCreated")

    Test:Differs(OnChanged, nil, "the OnChanged member of the watcher")
    Listen(Test, Seen, OnChanged, "OnChanged", OnEvent)

    if OnCreated then
        Listen(Test, Seen, OnCreated, "OnCreated", OnEvent)
    end

    return Seen
end

function FileWatcher.WaitForQuiet(Test: Test, Seen: Watch): number
    local Last: number, Since: number = Seen.Count, os.clock()

    Test:Until(function(): boolean
        if Seen.Count ~= Last then
            Last, Since = Seen.Count, os.clock()
        end

        return os.clock() - Since > QuietSeconds
    end, 3)

    return Seen.Count
end

function FileWatcher.Poke(Test: Test, Seen: Watch, Action: (Turn: number) -> ()): boolean
    local Start: number, Turn: number, Next: number = Seen.Count, 0, 0

    return Test:Until(function(): boolean
        if Seen.Count == Start and os.clock() >= Next then
            Turn += 1
            Next = os.clock() + PokeSeconds
            Action(Turn)
        end

        return Seen.Count > Start
    end, 4)
end

function FileWatcher.Grow(Test: Test, Path: string): (Turn: number) -> ()
    local Size: number = 1

    return function(_: number): ()
        Size += 1
        Filesystem.Call(Test, "writefile", Path, string.rep("more ", Size))
    end
end

return FileWatcher
