local Env = require("@finalUNC/Shared/Env")
local ModelFiles = require("@finalUNC/Support/Scripts/ModelFiles")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"game.GetObjects">

local function Load(Test: Test): ({ Instance }, string?)
    local Name: string = Test:Random(16)
    local Objects: { Instance }?, Problem: string = ModelFiles.Open(Test, ModelFiles.Sample(Name, "text"))

    if Objects then
        return Objects, Name
    end

    local Public: { Instance } = ModelFiles.Public(Test)
        or Test:Fail(
            "the result for a model file and for a public hat",
            "a table whose first entry is the loaded Instance",
            Problem
        )

    Test:Note(`a model file from the workspace did not load ({Problem}), so this check used a public hat of Roblox`)

    return Public, nil
end

local function LoadSample(Test: Test, Load: (Test: Types.TestBase, Id: string) -> ({ Instance }?, string)): Instance
    local Id: string? = ModelFiles.Asset(Test, ModelFiles.Sample("Root", "snow"))

    if not Id or not ModelFiles.Read(Test, Id) then
        return Test:Skip(
            "this executor does not load a model file from its workspace, and this check needs a model with known content"
        )
    end

    local Objects: { Instance }?, Problem: string = Load(Test, Id)

    return Objects and Objects[1] or Test:Fail("the load of a model", "a table with the loaded Instance", Problem)
end

local Definition: Types.Definition = {
    Name = "game.GetObjects",
    Category = "Scripts",
    Tier = "Standard",
    Aliases = { "getobjects", "GetObjects", "getobjectsasync", "get_objects" },
    Timeout = 30,
    Purpose = "Loads a model from a content ID and returns its instances in a table",
    Signature = "game:GetObjects(Asset: string): {Instance}",
    Cases = {
        {
            Name = "loads a model into a table",
            Level = "Core",
            Expect = "entry 1 of the table is the root of the model when the call returns, and each entry is an Instance",
            Fix = "Load the asset with the identity of a plugin or higher, and wait until it is complete. Return a table, not the Instance itself. Scripts read [1] directly after the call",
            Run = function(Test: Test)
                local Objects: { Instance }, Name: string? = Load(Test)

                for Index: number, v: Instance in Objects do
                    Test:Type(v, "Instance", `entry {Index} of the table`)
                end

                if Name then
                    Test:Equal(Objects[1].Name, Name, "the name of the loaded root")
                    Test:Equal(Objects[1].ClassName, "Folder", "the class of the loaded root")
                end
            end,
        },
        {
            Name = "the root has no parent",
            Level = "Core",
            Expect = "Parent of the first entry is nil",
            Fix = "Give the loaded instances to the script and do not put them into the game. The script decides where they go, and its LocalScripts must not start before that",
            Run = function(Test: Test)
                Test:Equal(Load(Test)[1].Parent, nil, "Parent of the first entry")
            end,
        },
        {
            Name = "loads children and their properties",
            Level = "Strict",
            Expect = "a Folder with one StringValue comes back with the StringValue and its text",
            Fix = "Load the complete file. If you read the file yourself, apply the properties of each Item and set the parents after all instances exist",
            Run = function(Test: Test)
                local Child = Test:Type(
                    LoadSample(Test, ModelFiles.Read):FindFirstChild("Child"),
                    "Instance",
                    "the child of the root"
                )

                Test:Equal(Child.ClassName, "StringValue", "the class of the child")
                Test:Equal(Env.Read(Child, "Value"), "snow", "the text of the child")
            end,
        },
        {
            Name = "makes new instances for each call",
            Level = "Strict",
            Expect = "two calls with the same address give two different roots with the same name",
            Fix = "Build the instances again in each call, or clone them. If you keep the first result in a cache, a script that destroys its copy breaks the next script",
            Run = function(Test: Test)
                local First: Instance? = nil
                local Second: Instance = LoadSample(
                    Test,
                    function(_: Types.TestBase, Id: string): ({ Instance }?, string)
                        local Objects: { Instance }? = ModelFiles.Read(Test, Id)

                        First = Objects and Objects[1]

                        return ModelFiles.Read(Test, Id)
                    end
                )

                Test:Differs(Second, First, "the second root")
                Test:Equal(Second.Name, "Root", "the name of the second root")
            end,
        },
        {
            Name = "works as a method of game",
            Level = "Strict",
            Expect = "game:GetObjects(Asset) gives the table, not only a global function",
            Fix = "Answer the name GetObjects in __index and in __namecall of game, or let the method of the engine run with the identity of a plugin. Most interface libraries use this form",
            Run = function(Test: Test)
                Test:Equal(LoadSample(Test, ModelFiles.Method).Name, "Root", "the name of the loaded root")
            end,
        },
        {
            Name = "getobjects gives the same model",
            Level = "Strict",
            Expect = "if the global getobjects exists, getobjects(Asset) loads the same model as the method",
            Fix = "The global has no self argument, so the address is argument 1. Accept game as an extra first argument for old scripts",
            Run = function(Test: Test)
                local GetObjects = Test:Has("getobjects") or Test:Skip("this executor has no global getobjects")
                local Root: Instance = LoadSample(Test, function(_: Types.TestBase, Id: string): ({ Instance }?, string)
                    return ModelFiles.Try(Test, GetObjects, Id)
                end)

                Test:Equal(Root.Name, "Root", "the name of the loaded root")
            end,
        },
    },
}

return Definition
