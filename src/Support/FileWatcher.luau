local Env = require("@finalUNC/Core/Env")
local Filesystem = require("@finalUNC/Support/Filesystem")
local Types = require("@finalUNC/Types")

local FileWatcher = {}

function FileWatcher.Watch(Test: Types.Test, Folder: string, OnEvent: (() -> ())?, IsRecursive: boolean?): any
    local Watcher = Test:Runs("DirectoryWatcher.new on an existing folder", Test.Target, Folder, IsRecursive)
    local Seen: { [string]: any } = {
        Count = 0,
        Names = {},
        Connections = {},
    }

    Test:Differs(Watcher, nil, "the return value of DirectoryWatcher.new")

    local function Listen(...: any): ()
        Seen.Count += 1

        if OnEvent then
            OnEvent()
        end

        if type((...)) == "string" then
            table.insert(Seen.Names, (...))
        end
    end

    Seen.Destroy, Seen.IsRecursive = Env.Read(Watcher, "Destroy"), Env.Read(Watcher, "Recursive")

    function Seen.Stop(): ()
        if Seen.Stopped then
            return
        end

        Seen.Stopped = true

        if Seen.Destroy then
            Seen.Destroy(Watcher)
            return
        end

        for _, v: any in Seen.Connections do
            v:Disconnect()
        end
    end

    Test:Defer(Seen.Stop)

    for _, Name: string in { "OnChanged", "OnCreated" } do
        local Signal: any = Env.Read(Watcher, Name)

        if Name == "OnChanged" then
            Test:Differs(Signal, nil, "the OnChanged member of the watcher")
        elseif not Signal then
            continue
        end

        table.insert(
            Seen.Connections,
            Test:Runs(`{Name}:Connect`, function()
                return Signal:Connect(Listen)
            end)
        )
    end

    return Seen
end

function FileWatcher.WaitForQuiet(Test: Types.Test, Seen: any): number
    local Last: number, Since: number = Seen.Count, os.clock()

    Test:Until(function()
        if Seen.Count ~= Last then
            Last, Since = Seen.Count, os.clock()
        end

        return os.clock() - Since > 0.5
    end, 3)

    return Seen.Count
end

function FileWatcher.Poke(Test: Types.Test, Seen: any, Action: (number) -> ()): boolean
    local Start: number, Turn: number, Next: number = Seen.Count, 0, 0

    return Test:Until(function()
        if Seen.Count == Start and os.clock() >= Next then
            Turn += 1
            Next = os.clock() + 0.7
            Action(Turn)
        end

        return Seen.Count > Start
    end, 4)
end

function FileWatcher.Grow(Test: Types.Test, Path: string): () -> ()
    local Size: number = 1

    return function(): ()
        Size += 1
        Filesystem.Call(Test, "writefile", Path, string.rep("more ", Size))
    end
end

return FileWatcher
