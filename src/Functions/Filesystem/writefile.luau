local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"writefile">

local Definition: Types.Definition = {
    Name = "writefile",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Writes a string to a file in the workspace and replaces the old content",
    Signature = "writefile(Path: string, Data: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "makes a new file",
            Level = "Core",
            Expect = "the file exists with the exact text as soon as writefile returns",
            Fix = "Open the file with a create flag, write, and close it before you return to Luau. A write on another thread that nobody waits for is too late",
            Run = function(Test: Test)
                local Path: string, Data: string = Filesystem.NewPath(Test, "delfile", ".txt"), Values.RandomName(30)

                Test:Runs("writefile on a new path", Test.Target, Path, Data)
                Filesystem.Holds(Test, Path, Data, "the content of the new file")
            end,
        },
        {
            Name = "replaces longer content",
            Level = "Core",
            Expect = "a file with 200 bytes contains exactly the 5 new bytes after the second write",
            Fix = 'Open the file with std::ios::trunc, CREATE_ALWAYS or "wb". With OPEN_ALWAYS or "r+b" the end of the old content stays',
            Run = function(Test: Test)
                local Path: string = Filesystem.NewPath(Test, "delfile", ".txt")

                Test:Runs("the first writefile", Test.Target, Path, string.rep("A", 200))
                Test:Runs("the second writefile", Test.Target, Path, "short")
                Filesystem.Holds(Test, Path, "short", "the content after the second write")
            end,
        },
        {
            Name = "keeps every byte",
            Level = "Core",
            Expect = "525 bytes with zero bytes, byte 26, all line breaks and invalid UTF-8 are stored without a change",
            Fix = "Read the data with luaL_checklstring(L, 2, &Size) and write Size bytes in binary mode. A stop at position 4 means strlen, fputs or std::string(const char*). A changed length means text mode or a text encoding",
            Run = function(Test: Test)
                local Path: string = Filesystem.NewPath(Test, "delfile", ".bin")

                Test:Runs("writefile with binary data", Test.Target, Path, Filesystem.Binary)
                Filesystem.Holds(Test, Path, Filesystem.Binary, "the content of the file")
            end,
        },
        {
            Name = "writes 4 MiB",
            Level = "Strict",
            Timeout = 30,
            Expect = "4194317 bytes are stored complete and in the correct order",
            Fix = "Write in a loop until all bytes are written, because WriteFile and write can store less than you ask for. Do not cut the data at the size of a buffer",
            Run = function(Test: Test)
                local Path: string = Filesystem.NewPath(Test, "delfile", ".bin")
                local Data: string = Filesystem.Block(4 * 1024 * 1024 + 13)

                Test:Runs("writefile with 4 MiB", Test.Target, Path, Data)
                Filesystem.Holds(Test, Path, Data, "the content of the file")
            end,
        },
        {
            Name = "accepts two separators in a path",
            Level = "Strict",
            Expect = "Folder//a.txt makes the file Folder/a.txt",
            Fix = "Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators. Popular scripts save their settings with such a path",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)
                local Path: string, Doubled: string =
                    Filesystem.Inside(Folder, "a.txt"), Filesystem.Doubled(Folder, "a.txt")

                Test:Runs("writefile with two separators in the path", Test.Target, Doubled, "content")
                Filesystem.Holds(Test, Path, "content", "the content of the file, read with one separator")
            end,
        },
        {
            Name = "makes a missing parent folder",
            Level = "Strict",
            Expect = "writefile to a folder that does not exist makes the folder and the file",
            Fix = "Call std::filesystem::create_directories(Path.parent_path()) before the open. Many scripts save their settings in a folder and never call makefolder",
            Run = function(Test: Test)
                local Path: string = Filesystem.Inside(Filesystem.Inside(Filesystem.Folder(Test), "Sub"), "a.txt")

                Test:Runs("writefile to a folder that does not exist", Test.Target, Path, "content")
                Filesystem.Holds(Test, Path, "content", "the content of the file in the new folder")
            end,
        },
        {
            Name = "resolves .. inside of the workspace",
            Level = "Strict",
            Expect = "a path through a folder that does not exist and back out of it writes the file, and isfile finds it under both names",
            Fix = "Resolve the text of the path first (std::filesystem::path::lexically_normal), then check that it is in the workspace. Windows does the same, so the folder in the middle does not have to exist",
            Run = function(Test: Test)
                local Folder: string, Exists = Filesystem.Folder(Test), Test:Need("isfile")
                local Path: string = Filesystem.Inside(Folder, "a.txt")
                local Detour: string = `{Folder}/{Values.RandomName()}/../{string.match(Path, "[^/]+$")}`

                Test:Runs("writefile with .. in the path", Test.Target, Detour, "content")
                Test:True(Exists(Path), "isfile for the short path")
                Test:True(Exists(Detour), "isfile for the path with ..")
            end,
        },
        {
            Name = "does not replace a folder",
            Level = "Strict",
            Expect = "writefile with the path of a folder leaves the folder and the files in it alone",
            Fix = "If the path is a folder, raise an error. Do not delete what is at the path to make room for the file",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Nested(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "keep.txt"), "keep")
                pcall(Test.Target, Folder, "finalUNC")
                Test:True(Filesystem.Call(Test, "isfolder", Folder), "isfolder on the folder after the call")
                Filesystem.Holds(
                    Test,
                    Filesystem.Inside(Folder, "keep.txt"),
                    "keep",
                    "the file in the folder after the call"
                )
            end,
        },
        {
            Name = "never loses data without an error",
            Level = "Strict",
            Expect = "a name of 300 characters, which is too long for Windows, raises an error or makes the file",
            Fix = "Check is_open() after the open and good() after the write, and raise an error. The usual limit for one name is 255 characters",
            Run = function(Test: Test)
                local Path: string = Filesystem.Inside(Filesystem.Folder(Test), `{string.rep("a", 300)}.txt`)

                if pcall(Test.Target, Path, "content") then
                    Filesystem.Holds(Test, Path, "content", "the content after a call without an error")
                else
                    Test:False(Filesystem.Sees(Test:Need("isfile"), Path), "isfile after writefile raised an error")
                end
            end,
        },
        {
            Name = "each write is there at once",
            Level = "Strict",
            Expect = "100 writes to one file, each one followed by readfile, give the new text each time",
            Fix = "Close the file before you return. A buffer that a worker writes later gives the old text to the next line of the script",
            Run = function(Test: Test)
                local Path: string, Old: { string } = Filesystem.File(Test, "start"), {}
                local Read = Test:Need("readfile")

                for Round = 1, 100 do
                    local Text: string = `{Round} {Values.RandomName()}`

                    Test.Target(Path, Text)

                    if Read(Path) ~= Text then
                        table.insert(Old, tostring(Round))
                    end
                end

                Test:Equal(table.concat(Old, ", "), "", "the rounds in which readfile gave other text")
            end,
        },
        {
            Name = "blocks dangerous extensions",
            Level = "Strict",
            Expect = "the call raises an error and makes no file for each of the 31 extensions that sUNC blocks, such as .exe, .bat, .lnk and .zip",
            Fix = "Compare the extension with the full sUNC list before you open the file, and raise an error. A script must not be able to put a program on the disk of the user",
            Run = Filesystem.BlockedExtensions,
        },
        {
            Name = "blocks disguised extensions",
            Level = "Strict",
            Expect = "uppercase letters, a dot or a space at the end, or a zero byte do not get an .exe file past the filter",
            Fix = "Clean the name before you compare: reject a zero byte, remove dots and spaces at the end (Win32 removes them too), and change the extension to lowercase",
            Run = Filesystem.DisguisedExtensions,
        },
        {
            Name = "wrong data raises an error and keeps the file",
            Level = "Strict",
            Expect = "a table or no data raises an error, and the old content stays",
            Fix = "Check all arguments with luaL_checklstring before you open the file. An open with truncation before the check empties the file",
            Run = Filesystem.KeepsOnBadData,
        },
        {
            Name = "keeps spaces, dots and brackets in a name",
            Level = "Strict",
            Expect = "a file with the name my config (1).v2 [test].json is there under exactly this name",
            Fix = "Refuse only the signs that Windows does not allow in a name, and look only at the last extension. A filter for letters and digits changes the names of real settings files",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)
                local Path: string = Filesystem.Inside(Folder, "my config (1).v2 [test].json")

                Test:Runs("writefile with spaces, dots and brackets in the name", Test.Target, Path, "content")
                Filesystem.Holds(Test, Path, "content", "the content of the file with this name")
                Test:True(Filesystem.Call(Test, "isfile", Path), "isfile for this name")
            end,
        },
    }),
}

return Definition
