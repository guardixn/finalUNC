local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"writecustomasset">

local function NewPath(Test: Test): string
    return Filesystem.NewPath(Test, "delfile", ".png")
end

local Definition: Types.Definition = {
    Name = "writecustomasset",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Writes data to a file and returns a content ID for it in one step",
    Signature = "writecustomasset(Path: string, Data: string): string",
    Cases = {
        {
            Name = "returns a content ID",
            Level = "Core",
            Expect = "a string that starts with rbxasset:// or rbxtemp:// and has more text after it",
            Fix = "After the write, do the same as getcustomasset: copy the bytes to the content folder and return the rbxasset:// address",
            Run = function(Test: Test)
                local Id = Test:Runs("writecustomasset with a PNG image", Test.Target, NewPath(Test), Assets.Red)

                Test:True(Assets.IsContent(Id), "the return value starts with rbxasset:// or rbxtemp://")
            end,
        },
        {
            Name = "Roblox loads the image",
            Level = "Core",
            Timeout = 20,
            Expect = "IsLoaded becomes true for an ImageLabel on the screen with the returned ID",
            Fix = "Write all bytes in binary mode and close the file before you return the ID. The data has zero bytes, so use its size and not strlen",
            Run = function(Test: Test)
                Assets.CheckImage(
                    Test,
                    Test:Runs("writecustomasset with a PNG image", Test.Target, NewPath(Test), Assets.Red)
                )
            end,
        },
        {
            Name = "Roblox reads the sound in the file",
            Level = "Core",
            Timeout = 20,
            Expect = "TimeLength of a Sound with the returned ID is the length of a sound that finalUNC made just now, with a random length",
            Fix = "Return the address of the file that you wrote just now. The ID of another file gives another length, and 0 means that Roblox found no sound",
            Run = function(Test: Test)
                Assets.CheckSound(Test, function(Data: string, Extension: string): string
                    local Path: string = Filesystem.NewPath(Test, "delfile", Extension)

                    return Test:Runs("writecustomasset with a sound", Test.Target, Path, Data)
                end)
            end,
        },
        {
            Name = "two images get two IDs",
            Level = "Core",
            Expect = "two paths with different content give two different content IDs",
            Fix = "Make the name of the asset from a hash of the bytes or from the full path. With one fixed name, the second image replaces the first",
            Run = function(Test: Test)
                local First = Test:Runs("the first writecustomasset", Test.Target, NewPath(Test), Assets.Red)
                local Second = Test:Runs("the second writecustomasset", Test.Target, NewPath(Test), Assets.Blue)

                Test:Type(First, "string", "the first content ID")
                Test:Differs(Second, First, "the second content ID")
            end,
        },
        {
            Name = "file in the workspace has the newest bytes",
            Level = "Strict",
            Expect = "if the file is in the workspace, it has exactly the data of the last call",
            Fix = "Use the code of writefile: truncate the file, write the data in binary mode, then make the copy for Roblox",
            Run = function(Test: Test)
                local Path: string = NewPath(Test)

                Test:Runs("the first writecustomasset", Test.Target, Path, Assets.Red)

                if not Filesystem.Call(Test, "isfile", Path) then
                    Test:Skip(
                        "this executor keeps the asset outside of the workspace, so a script cannot read the file"
                    )
                end

                Filesystem.Holds(Test, Path, Assets.Red, "the content after the first call")
                Test:Runs("the second writecustomasset", Test.Target, Path, Assets.Blue)
                Filesystem.Holds(Test, Path, Assets.Blue, "the content after the second call")
            end,
        },
        {
            Name = "missing data raises an error",
            Level = "Strict",
            Expect = "a call with only a path raises an error",
            Fix = "Check the second argument with luaL_checklstring(L, 2, &Size) before you make the file",
            Run = function(Test: Test)
                Test:Rejects("writecustomasset without data", Test.Target, NewPath(Test))
            end,
        },
    },
}

return Definition
