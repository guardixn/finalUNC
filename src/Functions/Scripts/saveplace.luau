local ModelFiles = require("@finalUNC/Support/ModelFiles")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"saveplace">

local MostInstances: number = 20000
local Largest: number = 100000000
local Services: { string } = { "Workspace", "Lighting", "ReplicatedStorage", "StarterGui", "StarterPlayer" }
local Saved: any = nil

local function NeedSmallPlace(Test: Test): ()
    local Count: number = #game:GetDescendants()

    if Count > MostInstances then
        Test:Skip(
            `this place has {Count} instances. The check saves only places with {MostInstances} or less, such as the finalUNC lobby`
        )
    end
end

local function NeedSaved(Test: Test): any
    if not Saved then
        Test:Skip("the first check did not get a file, so this check has no file to read")
    end

    return Saved
end

local Definition: Types.Definition = {
    Name = "saveplace",
    Category = "Scripts",
    Tier = "Extended",
    Lane = "Solo",
    Ordered = true,
    Timeout = 180,
    OptIn = "Crash",
    Purpose = "Writes the complete place to a Roblox place file in the workspace folder",
    Signature = "saveplace(Options: any?): ()",
    Cases = {
        {
            Name = "writes a Roblox file",
            Level = "Core",
            Expect = "after the call there is a new file that starts with the header of a Roblox place",
            Fix = "Do the same as saveinstance with game as the root, and write the file under the name from FilePath or FileName",
            Run = function(Test: Test)
                Saved = nil
                NeedSmallPlace(Test)

                local Marker = Test:Make("Folder", {
                    Name = Test:Random(16),
                    Parent = game:GetService("ReplicatedStorage"),
                })

                local Result = ModelFiles.Save(Test, {
                    What = "a place",
                    Largest = Largest,
                    Decompile = false,
                }, Test.Target)

                Test:True(ModelFiles.HasHeader(Result.Content), "the file has the header of a Roblox place")
                Result.Marker = Marker.Name
                Saved = Result
            end,
        },
        {
            Name = "saves the services",
            Level = "Core",
            Expect = "the file contains Workspace, Lighting, ReplicatedStorage, StarterGui and StarterPlayer",
            Fix = "Write each service of the DataModel as a root of the file. Do not write the DataModel itself, and do not save only Workspace",
            Run = function(Test: Test)
                ModelFiles.Holds(Test, ModelFiles.NeedText(Test, NeedSaved(Test).Content), Services, "the file")
            end,
        },
        {
            Name = "saves the live place",
            Level = "Strict",
            Expect = "a Folder that a script made in ReplicatedStorage is in the file",
            Fix = "Read the tree of the running game at the time of the call. Do not download the place, because objects of the client are not in that file",
            Run = function(Test: Test)
                local Result = NeedSaved(Test)

                ModelFiles.Holds(Test, ModelFiles.NeedText(Test, Result.Content), { Result.Marker }, "the file")
            end,
        },
        {
            Name = "uses the name from the options",
            Level = "Strict",
            Expect = "the name of the new file starts with the name from FilePath or FileName",
            Fix = "Read the options from argument 1, because saveplace has no root argument. You can add .rbxl or .rbxlx, but do not replace the name",
            Run = function(Test: Test)
                Test:True(NeedSaved(Test).HasName, "the file name starts with the name from the options")
            end,
        },
    },
}

return Definition
