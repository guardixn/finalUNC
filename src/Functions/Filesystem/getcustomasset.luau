local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getcustomasset">

local function GetId(Test: Test, Path: string): string
    return Test:Runs("getcustomasset on a PNG file", Test.Target, Path)
end

local Definition: Types.Definition = {
    Name = "getcustomasset",
    Category = "Filesystem",
    Tier = "Standard",
    Aliases = { "getsynasset" },
    Purpose = "Gives a content ID for a file in the workspace, so that Roblox can load it",
    Signature = "getcustomasset(Path: string): string",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "returns a new string",
            Level = "Core",
            Expect = "a string that is not empty and is not the path of the file",
            Fix = "Copy the file to the content folder of Roblox and return its rbxasset:// address. Roblox cannot load a workspace path",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, Assets.Red, ".png")
                local Id = Test:Type(GetId(Test, Path), "string", "the return value")

                Test:Differs(Id, "", "the return value")
                Test:Differs(Id, Path, "the return value")
            end,
        },
        {
            Name = "Roblox loads the image",
            Level = "Core",
            Timeout = 20,
            Expect = "IsLoaded becomes true for an ImageLabel on the screen with the returned ID",
            Fix = "Copy the file before you return, in binary mode, to the content folder of the Roblox version that runs. A PNG file has the bytes 13 10 26 10 at its start, so text mode breaks it",
            Run = function(Test: Test)
                Assets.CheckImage(Test, GetId(Test, Filesystem.File(Test, Assets.Red, ".png")))
            end,
        },
        {
            Name = "Roblox reads the sound in the file",
            Level = "Core",
            Timeout = 20,
            Expect = "TimeLength of a Sound with the returned ID is the length of a sound that finalUNC made just now, with a random length",
            Fix = "Copy the bytes of this file and return the address of this copy. The ID of another file gives another length, and 0 means that Roblox found no sound",
            Run = function(Test: Test)
                Assets.CheckSound(Test, function(Data: string, Extension: string): string
                    return GetId(Test, Filesystem.File(Test, Data, Extension))
                end)
            end,
        },
        {
            Name = "source file stays",
            Level = "Core",
            Expect = "the file in the workspace still has the same bytes after the call",
            Fix = "Copy the file. Do not move it to the content folder",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, Assets.Red, ".png")

                GetId(Test, Path)
                Filesystem.Holds(Test, Path, Assets.Red, "the content of the source file")
            end,
        },
        {
            Name = "two images get two IDs",
            Level = "Core",
            Expect = "two files with different content give two different content IDs",
            Fix = "Make the name of the copy from a hash of the bytes or from the full path. With one fixed name, the second image replaces the first",
            Run = function(Test: Test)
                local First = GetId(Test, Filesystem.File(Test, Assets.Red, ".png"))
                local Second = GetId(Test, Filesystem.File(Test, Assets.Blue, ".png"))

                Test:Type(First, "string", "the first content ID")
                Test:Differs(Second, First, "the second content ID")
            end,
        },
        {
            Name = "files with the same name stay apart",
            Level = "Strict",
            Expect = "three different images with the same file name in three folders give three different IDs",
            Fix = "Do not name the copy after the file name alone, because the second image then replaces the first in each script that shows it. Use a hash of the bytes, or keep the folders in the name",
            Run = function(Test: Test)
                local Folder: string, Ids: { string } = Filesystem.Folder(Test), {}

                for Index: number, Data: string in { Assets.Red, Assets.Blue, `{Assets.Red}{Test:Random()}` } do
                    local Parent: string = Index == 1 and Folder or Filesystem.Inside(Folder, `Folder{Index}`)

                    if Index > 1 then
                        Filesystem.Call(Test, "makefolder", Parent)
                    end

                    Filesystem.Call(Test, "writefile", Filesystem.Inside(Parent, "image.png"), Data)

                    local Id = GetId(Test, Filesystem.Inside(Parent, "image.png"))

                    Test:Type(Id, "string", "the content ID")
                    Test:Lacks(Ids, Id, "the IDs of the other images with this name")
                    table.insert(Ids, Id)
                end
            end,
        },
        {
            Name = "ID has a scheme that Roblox knows",
            Level = "Strict",
            Expect = "the ID starts with rbxasset:// or rbxtemp:// and has more text after it",
            Fix = "Return rbxasset:// plus the path of the copy from the content folder, with / as the separator. Do not return file:// or a disk path",
            Run = function(Test: Test)
                local Id = GetId(Test, Filesystem.File(Test, Assets.Red, ".png"))

                Test:True(Assets.IsContent(Id), "the ID starts with rbxasset:// or rbxtemp://")
            end,
        },
        {
            Name = "file in a folder works",
            Level = "Strict",
            Expect = "Folder/image.png gives a content ID too",
            Fix = "If the name of the copy contains the path, replace the separators or make the folders in the content folder first",
            Run = function(Test: Test)
                local Path: string = Filesystem.Inside(Filesystem.Folder(Test), "image.png")

                Filesystem.Call(Test, "writefile", Path, Assets.Red)
                Test:True(Assets.IsContent(GetId(Test, Path)), "the ID starts with rbxasset:// or rbxtemp://")
            end,
        },
        {
            Name = "missing file gives no ID",
            Level = "Strict",
            Expect = "an error, or a result that is not a content ID, if the file does not exist",
            Fix = "Check that the file exists and that the copy worked, and raise an error if not. An ID for nothing shows an empty image, and the script cannot see why",
            Run = function(Test: Test)
                local Success: boolean, Id: unknown = pcall(Test.Target, Test:Path(".png"))
                local HasId: boolean = Success and Assets.IsContent(Id)

                Test:False(HasId, "the call returned a content ID for a file that does not exist")
            end,
        },
    }),
}

return Definition
