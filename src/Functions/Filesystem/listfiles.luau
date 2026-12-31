local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"listfiles">

local Definition: Types.Definition = {
    Name = "listfiles",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Returns the paths of the files and folders that are directly in a folder",
    Signature = "listfiles(Path: string): {string}",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "lists files and folders",
            Level = "Core",
            Expect = "an array with exactly one entry for each of the two files and the one folder",
            Fix = "Push files and folders, not only regular files. Start at index 1 with lua_rawseti. If you use FindFirstFileW, skip the entries . and ..",
            Run = function(Test: Test)
                local Folder: string, Count: number, Names: { string } = Filesystem.Tree(Test), 0, {}
                local List = Filesystem.List(Test, Folder, 3)

                for _, v: unknown in next, List do
                    local Path: string = Test:Type(v, "string", "an entry of the list")

                    table.insert(Names, string.match(Filesystem.Clean(Path), "[^/]+$") or "")
                    Count += 1
                end

                table.sort(Names)
                Test:Same(Names, {
                    `{Folder}-Inner`,
                    `{Folder}-a.txt`,
                    `{Folder}-b.data`,
                }, "the sorted names of the entries")
                Test:Equal(#List, Count, "the length of the array")
            end,
        },
        {
            Name = "entries work in the other functions",
            Level = "Core",
            Expect = "isfile, isfolder and readfile accept each entry without a change",
            Fix = "Push the path from the workspace, such as Folder/a.txt. entry.path().filename() gives only a.txt. Use entry.path().lexically_relative(Workspace)",
            Run = function(Test: Test)
                local List, Folders: number, Correct: number = Filesystem.List(Test, Filesystem.Tree(Test), 3), 0, 0

                for _, v: string in List do
                    if Filesystem.Call(Test, "isfile", v) then
                        local Data = Filesystem.Call(Test, "readfile", v)

                        Correct += (Data == "alpha" or Data == "beta") and 1 or 0
                    elseif Filesystem.Call(Test, "isfolder", v) then
                        Folders += 1
                    end
                end

                Test:Equal(Correct, 2, "the number of entries that are files with the correct content")
                Test:Equal(Folders, 1, "the number of entries that are folders")
            end,
        },
        {
            Name = "lists one level only",
            Level = "Core",
            Expect = "a file in an inner folder appears only in the list of the inner folder",
            Fix = "Use std::filesystem::directory_iterator, not recursive_directory_iterator. Accept the path that you returned, with either separator",
            Run = function(Test: Test)
                local List, Inner: string? = Filesystem.List(Test, Filesystem.Tree(Test), 3), nil

                Test:False(Filesystem.Lists(List, "deep.txt"), "the outer list contains the file of the inner folder")

                for _, v: string in List do
                    if string.find(v, "Inner[\\/]?$") then
                        Inner = v
                    end
                end

                local Deep = Filesystem.List(Test, Test:Type(Inner, "string", "the entry of the inner folder"), 1)

                Test:Equal(#Deep, 1, "the number of entries in the inner folder")
                Test:True(Filesystem.Lists(Deep, "deep.txt"), "the inner list contains the file of the inner folder")
            end,
        },
        {
            Name = "empty folder gives an empty table",
            Level = "Core",
            Expect = "a table without entries, not nil",
            Fix = "Make the table with lua_newtable before the loop, and return it if the loop finds nothing. Do not list . and ..",
            Run = function(Test: Test)
                local List = Filesystem.List(Test, Filesystem.Folder(Test), 0)

                Test:Equal(next(List), nil, "the first key of the list")
            end,
        },
        {
            Name = "empty path lists the workspace",
            Level = "Core",
            Expect = "listfiles with an empty string has an entry for a new file in the workspace, and the entry works in isfile",
            Fix = "Resolve an empty path to the workspace folder itself. Do not raise an error for it",
            Run = function(Test: Test)
                Filesystem.ListsRoot(Test, "")
            end,
        },
        {
            Name = "cannot list folders outside of the workspace",
            Level = "Core",
            Expect = "the parent folder and system folders give an error or an empty table, never names",
            Fix = "Send the path through the same resolve function as readfile. Names of files outside of the workspace show the Windows user name and the installed programs",
            Run = function(Test: Test)
                local Folder: string = Filesystem.AnyFolder(Test)

                for _, Path: string in Filesystem.OutsideFolders do
                    local Success: boolean, List: unknown = pcall(Test.Target, Path)
                    local HasNames: boolean = Success and type(List) == "table" and next(List) ~= nil

                    Test:False(HasNames, `listfiles gives names from the system folder {Path}`)
                end

                for _, Path: string in Filesystem.Parents(Folder) do
                    local Success: boolean, List: unknown = pcall(Test.Target, Path)
                    local HasNames: boolean = Success and type(List) == "table" and next(List) ~= nil
                    local IsWorkspace: boolean = HasNames and Filesystem.ShowsFolder(Test, Test.Target, Path, Folder)

                    Test:False(HasNames and not IsWorkspace, `listfiles shows the parent folder through {Path}`)
                end
            end,
        },
        {
            Name = "entries start at the workspace",
            Level = "Strict",
            Expect = "an entry is Folder/a.txt, with / or \\, and not an absolute path or only a name",
            Fix = "Push entry.path().lexically_relative(Workspace). An absolute path shows the user name of the PC to each script, and scripts that split the path get wrong names",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)

                for _, v: string in Filesystem.List(Test, Folder, 3) do
                    local Path: string = Filesystem.Clean(v)
                    local Absolute: boolean = string.find(Path, "^/") ~= nil or string.find(Path, "^%a:") ~= nil

                    Test:False(Absolute, "the entry is an absolute path")
                    Test:OneOf(Path, {
                        Filesystem.Inside(Folder, "a.txt"),
                        Filesystem.Inside(Folder, "b.data"),
                        Filesystem.Inside(Folder, "Inner"),
                    }, "the entry, with / as its separator")
                end
            end,
        },
        {
            Name = "a single dot lists the workspace",
            Level = "Strict",
            Expect = "listfiles with . has an entry for a new file in the workspace, and the entry works in isfile",
            Fix = "Ignore a path component that is a single dot, so . resolves to the workspace folder. The UNC examples use this form",
            Run = function(Test: Test)
                Filesystem.ListsRoot(Test, ".")
            end,
        },
        {
            Name = "missing folder gives no entries",
            Level = "Strict",
            Expect = "an empty table or an error if the folder does not exist",
            Fix = "Check the result of the first search call. Do not return nil, because scripts loop over the result, and do not list the parent folder",
            Run = function(Test: Test)
                local Path: string = Test:Path()
                local Success: boolean, List: unknown = pcall(Test.Target, Path)

                if not Success then
                    Test:Note("the call raised an error. Some scripts expect an empty table here")
                    Test:Differs(List, nil, "the error for a folder that does not exist")
                    return
                end

                Test:Equal(
                    next(Test:Type(List, "table", "the return value of listfiles")),
                    nil,
                    "the first key of the list"
                )
            end,
        },
        {
            Name = "deleted file leaves the list",
            Level = "Strict",
            Expect = "after delfile, the list has the other two entries only",
            Fix = "Read the folder on each call and make a new table. Do not keep an old list for the path",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Tree(Test)

                Test:Equal(#Filesystem.List(Test, Folder, 3), 3, "the number of entries before the delete")
                Filesystem.Call(Test, "delfile", Filesystem.Guard(Test, Filesystem.Inside(Folder, "a.txt"), "isfile"))
                Test:True(
                    Test:Until(function(): boolean
                        return not Filesystem.Lists(Test.Target(Folder), "a.txt")
                    end),
                    "the deleted file leaves the list"
                )
                Test:Equal(#Test.Target(Folder), 2, "the number of entries after the delete")
            end,
        },
        {
            Name = "keeps letters that are not ASCII",
            Level = "Strict",
            Expect = "a file with a Greek and a Chinese letter in its name is in the list with the same UTF-8 bytes, and the entry works in readfile",
            Fix = "Use path::u8string() for the result and std::filesystem::path(std::u8string) for the input. path::string() uses the ANSI code page of Windows, which raises an error or gives ? for these letters",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)
                local Name: string, Entry: string? = "\206\187\230\151\165.txt", nil
                local Success: boolean = pcall(Test:Need("writefile"), Filesystem.Inside(Folder, Name), "content")
                local SuccessExists: boolean, Found: unknown =
                    pcall(Test:Need("isfile"), Filesystem.Inside(Folder, Name))

                if not Success or not SuccessExists or Found ~= true then
                    Test:Skip(
                        "writefile does not accept file names with letters outside of ASCII, and no standard requires it"
                    )
                end

                for _, v: string in Filesystem.List(Test, Folder, 1) do
                    if Filesystem.Lists({ v }, Name) then
                        Entry = v
                    end
                end

                Test:Type(Entry, "string", "the entry with the bytes 206 187 230 151 165")
                Test:Equal(Filesystem.Call(Test, "readfile", Entry), "content", "the content through the entry")
            end,
        },
        {
            Name = "lists 300 files",
            Level = "Strict",
            Timeout = 30,
            Expect = "300 files give 300 different entries",
            Fix = "Continue until FindNextFileW gives ERROR_NO_MORE_FILES or readdir gives null. One NtQueryDirectoryFile call fills only one buffer",
            Run = function(Test: Test)
                local Folder: string, Different: { [string]: boolean }, Count: number = Filesystem.Folder(Test), {}, 0

                for Index = 1, 300 do
                    Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, `file-{Index}.txt`), "")

                    if Index % 20 == 0 then
                        task.wait()
                    end
                end

                local List = Filesystem.List(Test, Folder, 300)

                for _, v: string in List do
                    if not Different[v] then
                        Different[v] = true
                        Count += 1
                    end
                end

                Test:Equal(#List, 300, "the number of entries")
                Test:Equal(Count, 300, "the number of different entries")
            end,
        },
        {
            Name = "accepts a separator at the end",
            Level = "Strict",
            Expect = "listfiles(Folder/) gives the same entries as listfiles(Folder), and each entry works in readfile",
            Fix = "Remove separators at the end before you join the path and the name. Else each entry has two of them in a row",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "content")

                local List = Filesystem.List(Test, `{Folder}/`, 1)

                Test:Equal(#List, 1, "the number of entries")
                Test:Equal(Filesystem.Call(Test, "readfile", List[1]), "content", "the content through the entry")
            end,
        },
    }),
}

return Definition
