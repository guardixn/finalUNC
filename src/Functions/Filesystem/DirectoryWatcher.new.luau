local Assets = require("@finalUNC/Support/Files/Assets")
local FileWatcher = require("@finalUNC/Support/Files/FileWatcher")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"DirectoryWatcher.new">

local Definition: Types.Definition = {
    Name = "DirectoryWatcher.new",
    Category = "Filesystem",
    Tier = "Optional",
    OptIn = "Crash",
    Timeout = 20,
    Purpose = "Watches a folder in the workspace and fires a signal when a file in it changes",
    Signature = "DirectoryWatcher.new(Path: string, Recursive: boolean?): DirectoryWatcher",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "OnChanged fires for new content",
            Level = "Core",
            Expect = "OnChanged fires in less than 4 seconds after a file in the folder gets new content",
            Fix = "Pass FILE_NOTIFY_CHANGE_LAST_WRITE and FILE_NOTIFY_CHANGE_SIZE to ReadDirectoryChangesW. Put each event in a queue and fire the signal from the Luau thread, not from the watcher thread",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)
                local Seen = FileWatcher.Watch(Test, Folder)

                FileWatcher.WaitForQuiet(Test, Seen)

                local Result = FileWatcher.Poke(Test, Seen, FileWatcher.Grow(Test, Filesystem.Inside(Folder, "a.txt")))

                Test:True(Result, "the signal fired after the change")
            end,
        },
        {
            Name = "other folder does not fire",
            Level = "Core",
            Expect = "a change in another folder fires only the watcher of that folder",
            Fix = "Open the exact folder with CreateFileW and FILE_FLAG_BACKUP_SEMANTICS. If you watch the whole workspace, compare the folder of each event first",
            Run = function(Test: Test)
                local Folder: string, Other: string = Filesystem.Tree(Test), Filesystem.Tree(Test)
                local Seen, SeenOther = FileWatcher.Watch(Test, Folder), FileWatcher.Watch(Test, Other)

                FileWatcher.WaitForQuiet(Test, SeenOther)

                local Before: number = FileWatcher.WaitForQuiet(Test, Seen)
                local Result =
                    FileWatcher.Poke(Test, SeenOther, FileWatcher.Grow(Test, Filesystem.Inside(Other, "a.txt")))

                Test:True(Result, "the watcher of the other folder fired")
                FileWatcher.WaitForQuiet(Test, SeenOther)
                Test:Equal(Seen.Count, Before, "the number of events in the folder without a change")
            end,
        },
        {
            Name = "fires again for a second change",
            Level = "Strict",
            Expect = "a change after the first event fires the signal again",
            Fix = "Call ReadDirectoryChangesW again after each result. One call gives only one group of events",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)
                local Seen = FileWatcher.Watch(Test, Folder)
                local Grow: (Turn: number) -> () = FileWatcher.Grow(Test, Filesystem.Inside(Folder, "a.txt"))

                FileWatcher.WaitForQuiet(Test, Seen)
                Test:True(FileWatcher.Poke(Test, Seen, Grow), "the signal fired after the first change")
                FileWatcher.WaitForQuiet(Test, Seen)
                Test:True(FileWatcher.Poke(Test, Seen, Grow), "the signal fired after the second change")
            end,
        },
        {
            Name = "new file fires",
            Level = "Strict",
            Expect = "OnChanged or OnCreated fires after a new file appears in the folder",
            Fix = "Pass FILE_NOTIFY_CHANGE_FILE_NAME too, and fire OnCreated (or OnChanged, if there is no OnCreated) for FILE_ACTION_ADDED",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)
                local Seen = FileWatcher.Watch(Test, Folder)

                FileWatcher.WaitForQuiet(Test, Seen)
                Test:True(
                    FileWatcher.Poke(Test, Seen, function(Turn: number): ()
                        Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, `new-{Turn}.txt`), "content")
                    end),
                    "a signal fired after the new file"
                )
            end,
        },
        {
            Name = "true as argument 2 watches the inner folders",
            Level = "Strict",
            Expect = "with true, a change two levels down fires the signal, if the watcher has the member Recursive",
            Fix = "Give the argument to ReadDirectoryChangesW as bWatchSubtree",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)
                local Seen = FileWatcher.Watch(Test, Folder, nil, true)
                local Path: string = Filesystem.Inside(Filesystem.Inside(Folder, "Inner"), "deep.txt")

                if not Seen.HasDepth then
                    Test:Skip(
                        "the watchers of this executor have no member Recursive, and not every executor watches inner folders"
                    )
                end

                FileWatcher.WaitForQuiet(Test, Seen)
                Test:True(
                    FileWatcher.Poke(Test, Seen, FileWatcher.Grow(Test, Path)),
                    "the signal fired after the change in the inner folder"
                )
            end,
        },
        {
            Name = "event names the changed file",
            Level = "Strict",
            Expect = "if the event has a string as its first argument, it is the path of the changed file",
            Fix = "FileNameLength is the size in bytes and the name has no zero at its end. Make the text from FileNameLength / 2 UTF-16 units, change it to UTF-8, and put the watched folder before it",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)
                local Seen = FileWatcher.Watch(Test, Folder)

                FileWatcher.WaitForQuiet(Test, Seen)
                table.clear(Seen.Names)

                local Result = FileWatcher.Poke(Test, Seen, FileWatcher.Grow(Test, Filesystem.Inside(Folder, "a.txt")))

                Test:True(Result, "the signal fired after the change")

                if #Seen.Names == 0 then
                    Test:Note("the event gives no path, and that is allowed")
                    return
                end

                local Value = string.match(Filesystem.Clean(Seen.Names[1]), "[^/]+$")

                Test:Equal(Value, `{Folder}-a.txt`, "the file name in the first argument of the event")
            end,
        },
        {
            Name = "old files do not fire",
            Level = "Strict",
            Expect = "a new watcher fires nothing for the files that were already in the folder",
            Fix = "If you compare two lists of the folder, make the first list inside of DirectoryWatcher.new. Do not start with an empty list",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)

                task.wait(0.5)
                Test:Equal(
                    FileWatcher.WaitForQuiet(Test, FileWatcher.Watch(Test, Folder)),
                    0,
                    "the number of events without a change"
                )
            end,
        },
        {
            Name = "callback has the rights of the script",
            Level = "Strict",
            Expect = "in the callback checkcaller gives true, and Instance:GetDebugId() works if the script can call it",
            Fix = "Resume the callback on an executor thread with the identity of the script that connected it. A thread from the pool of the game has the rights of a game script",
            Run = function(Test: Test)
                local CheckCaller, Folder: string = Test:Need("checkcaller"), Filesystem.Tree(Test)
                local IsOurs: boolean, HasRight: boolean, Object = false, false, Test:Make("Folder")
                local Seen = FileWatcher.Watch(Test, Folder, function(): ()
                    IsOurs, HasRight = CheckCaller(), Identity.CanReadId(Object)
                end)

                FileWatcher.WaitForQuiet(Test, Seen)

                local Result = FileWatcher.Poke(Test, Seen, FileWatcher.Grow(Test, Filesystem.Inside(Folder, "a.txt")))

                Test:True(Result, "the signal fired after the change")
                Test:True(IsOurs, "checkcaller in the callback")
                Identity.CheckRights(Test, HasRight, "the callback of OnChanged")
            end,
        },
        {
            Name = "Destroy stops one watcher only",
            Level = "Strict",
            Expect = "after Destroy the watcher is silent, and a second watcher on the same folder still fires",
            Fix = "Cancel the read with CancelIoEx, close the handle, and drop the events in the queue that belong to this watcher. Do not share one handle between watchers without a count",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)
                local First, Second = FileWatcher.Watch(Test, Folder), FileWatcher.Watch(Test, Folder)

                if not First.CanStop then
                    Test:Skip("the watchers of this executor have no Destroy method, and no standard requires it")
                end

                FileWatcher.WaitForQuiet(Test, First)
                Test:Runs("Destroy on the first watcher", First.Stop)

                local Before: number = First.Count

                FileWatcher.WaitForQuiet(Test, Second)

                local Result =
                    FileWatcher.Poke(Test, Second, FileWatcher.Grow(Test, Filesystem.Inside(Folder, "a.txt")))

                Test:True(Result, "the second watcher fired after the change")
                FileWatcher.WaitForQuiet(Test, Second)
                Test:Equal(First.Count, Before, "the number of events of the destroyed watcher")
            end,
        },
    }),
}

return Definition
