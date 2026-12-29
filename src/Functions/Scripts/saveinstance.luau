local Lobby = require("@finalUNC/Support/Lobby")
local ModelFiles = require("@finalUNC/Support/ModelFiles")
local Scripts = require("@finalUNC/Support/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"saveinstance">

local Largest: number = 1000000
local ModuleTexts: { string } = {
    "SnowflakeCount",
    "MarshmallowSettings",
    "cinnamon",
    "TestbedModule",
    "second proto",
    "frost",
    "987654321",
    "1200",
    "1201",
}

local Saved: any = nil

local function Properties(): { any }
    return {
        { "StringValue", "Value", "a<b>&\"c\" 'd' &amp;" },
        { "IntValue", "Value", -4217 },
        { "NumberValue", "Value", 0.1 },
        { "BoolValue", "Value", true },
        { "Vector3Value", "Value", Vector3.new(1, -2.5, 3) },
        { "CFrameValue", "Value", CFrame.new(4, 5.5, -6) },
        { "Color3Value", "Value", Color3.new(1, 0.5, 0) },
        { "BrickColorValue", "Value", BrickColor.new("Bright red") },
        { "Part", "Size", Vector3.new(3, 4, 5.5) },
        { "Part", "Position", Vector3.new(1, 2.5, 3) },
        { "Part", "Color", Color3.fromRGB(205, 84, 75) },
        { "Part", "Material", Enum.Material.Neon },
        { "Part", "Transparency", 0.25 },
        { "Part", "Anchored", true },
        { "Part", "CanCollide", false },
    }
end

local function NewTree(Test: Test): any
    local Tree: any = {
        Tag = Test:Random(16),
        Names = {},
        Root = Test:Make("Folder", {
            Name = Test:Random(16),
        }),
    }

    local Model = Test:Make("Model", {
        Name = "Model",
        Parent = Tree.Root,
    })

    for _, v: { any } in Properties() do
        local Object = Tree.Root:FindFirstChild(v[1], true)
            or Test:Make(v[1], {
                Name = v[1],
                Parent = v[1] == "Part" and Model or Tree.Root,
            })

        Object[v[2]] = v[3]
    end

    Model.PrimaryPart = Model.Part
    Test:Make("ObjectValue", {
        Name = "ObjectValue",
        Value = Model.Part,
        Parent = Tree.Root,
    })
    Tree.Root:SetAttribute("Text", "snow")
    Tree.Root:SetAttribute("Number", 12.5)
    Tree.Root:SetAttribute("Flag", true)
    Tree.Root:AddTag(Tree.Tag)
    Tree.Root.Parent = game:GetService("ReplicatedStorage")

    for _, v: any in Tree.Root:GetDescendants() do
        table.insert(Tree.Names, v.Name)
    end

    return Tree
end

local function IsUnchanged(Tree: any, Name: string): boolean
    local Root: any = Tree.Root

    if Root.Name ~= Name or Root.Parent ~= game:GetService("ReplicatedStorage") then
        return false
    end

    if #Root:GetDescendants() ~= #Tree.Names then
        return false
    end

    for _, v: { any } in Properties() do
        if Root:FindFirstChild(v[1], true)[v[2]] ~= v[3] then
            return false
        end
    end

    return true
end

local function Save(Test: Test, Root: any, Options: any): ()
    local Success: boolean, Problem: any = pcall(Test.Target, Root, Options)

    if Success or pcall(Test.Target, Root, Options.FilePath, Options) then
        return
    end

    if string.find(tostring(Problem), "#1 .-table.- expected") then
        Test:Skip(
            "saveinstance takes only options in this executor and saves the whole game, which takes too long for a check"
        )
    end

    error(Problem, 0)
end

local function SaveTree(Test: Test): any
    local Tree = NewTree(Test)
    local Name: string = Tree.Root.Name
    local Other = Test:Make("Folder", {
        Name = Test:Random(16),
        Parent = Tree.Root.Parent,
    })

    local Result = ModelFiles.Save(Test, {
        What = `a tree of {#Tree.Names + 1} instances`,
        Largest = Largest,
        Decompile = false,
    }, function(Options: any)
        Save(Test, Tree.Root, Options)
    end)

    Result.Root, Result.Names, Result.Tag, Result.Other = Name, Tree.Names, Tree.Tag, Other.Name
    Result.IsUnchanged = IsUnchanged(Tree, Name)

    return Result
end

local function NeedSaved(Test: Test): any
    if not Saved then
        Test:Skip("the first check did not get a small file, so this check has no file to read")
    end

    return Saved
end

local function NeedLoaded(Test: Test): any
    return ModelFiles.NeedOpen(Test, NeedSaved(Test).Content)[1]
end

local function ModulesToSave(Test: Test): (any, { string })
    local Folder = Lobby.Find("Shared", "Modules")

    if Folder then
        return Folder, ModuleTexts
    end

    local Module, Want = Scripts.Data(Test)

    Module.Parent = Test:Make("Folder", {
        Name = Test:Random(16),
        Parent = game:GetService("ReplicatedStorage"),
    })

    return Module.Parent, Scripts.Words(Want)
end

local function NeedDecompile(Test: Test): ()
    local Module, Want = Scripts.Data(Test)
    local Success: boolean, Text: any = pcall(Test:Need("decompile"), Module)

    if not Success or type(Text) ~= "string" or not string.find(Text, Scripts.Words(Want)[1], 1, true) then
        Test:Skip("decompile does not give the source of a module in this executor, see its own result")
    end
end

local Definition: Types.Definition = {
    Name = "saveinstance",
    Category = "Scripts",
    Tier = "Extended",
    Aliases = { "SaveInstance", "save_instance", "synsaveinstance" },
    Lane = "Solo",
    Ordered = true,
    Timeout = 60,
    Purpose = "Writes an instance and its descendants to a Roblox model file in the workspace folder",
    Signature = "saveinstance(Root: Instance, Options: any?): string?",
    Cases = {
        {
            Name = "writes a Roblox file",
            Level = "Core",
            Expect = "after the call there is a new, small file that starts with the header of a Roblox model",
            Fix = "Write the instance from argument 1 to the workspace folder, under the name from FilePath or FileName. A binary file starts with <roblox! and an XML file starts with <roblox and a space. Create the file before the call returns, or a short time after it",
            Run = function(Test: Test)
                Saved = nil

                local Result = SaveTree(Test)

                Test:True(#Result.Content > 32, "the file has more than 32 bytes")
                Test:True(ModelFiles.HasHeader(Result.Content), "the file has the header of a Roblox model")
                Saved = Result
            end,
        },
        {
            Name = "saves the root and its descendants",
            Level = "Core",
            Expect = "the file contains the name of each of the 12 instances. If its data cannot be read, its header counts 12 or more",
            Fix = "Walk the live tree from argument 1 and write each descendant. Do not read a cached tree, because new instances are not in it",
            Run = function(Test: Test)
                local Result = NeedSaved(Test)
                local Text: string? = ModelFiles.Text(Test, Result.Content)

                if not Text then
                    local Count: number = ModelFiles.Count(Result.Content)

                    Test:True(Count > #Result.Names, `the header counts all instances (it counts {Count})`)
                    return
                end

                ModelFiles.Holds(Test, Text, { Result.Root }, "the file")
                ModelFiles.Holds(Test, Text, Result.Names, "the file")
            end,
        },
        {
            Name = "saves only the given tree",
            Level = "Strict",
            Expect = "an instance next to the root is not in the file, and a binary header counts exactly 12 instances",
            Fix = "Use argument 1 as the root. Do not save the whole game when the caller gives one instance",
            Run = function(Test: Test)
                local Result = NeedSaved(Test)

                if ModelFiles.IsBinary(Result.Content) then
                    Test:Equal(
                        ModelFiles.Count(Result.Content),
                        #Result.Names + 1,
                        "the number of instances in the header"
                    )
                end

                local Text: string = ModelFiles.NeedText(Test, Result.Content)

                local Position: number? = string.find(Text, Result.Other, 1, true)

                Test:Equal(Position, nil, "the position of the name of the other instance")
            end,
        },
        {
            Name = "ends the file correctly",
            Level = "Strict",
            Expect = "the last bytes of the file are </roblox>, in a binary file too",
            Fix = "A binary file ends with an END chunk that is not compressed and holds the 9 bytes </roblox>. If the text is missing, the file was cut: write all bytes and close the file",
            Run = function(Test: Test)
                local Ending: string = string.sub(NeedSaved(Test).Content, -40)

                Test:True(string.find(Ending, "</roblox>%s*$") ~= nil, "the file ends with </roblox>")
            end,
        },
        {
            Name = "uses the name from the options",
            Level = "Strict",
            Expect = "the name of the new file starts with the name from FilePath or FileName",
            Fix = "Read FilePath or FileName from argument 2. You can add an extension, but do not replace the name",
            Run = function(Test: Test)
                Test:True(NeedSaved(Test).HasName, "the file name starts with the name from the options")
            end,
        },
        {
            Name = "the file loads as the same tree",
            Level = "Strict",
            Expect = "game:GetObjects gives a Folder with the same name, and each descendant has its class and its parent",
            Fix = "Write one Item (XML) or one entry in INST and PRNT (binary) for each instance, with the parent that it has in the game. A wrong delta in the referents of PRNT puts instances under the wrong parent",
            Run = function(Test: Test)
                local Result, Root = NeedSaved(Test), NeedLoaded(Test)

                Test:Equal(Root.ClassName, "Folder", "the class of the loaded root")
                Test:Equal(Root.Name, Result.Root, "the name of the loaded root")
                Test:Equal(#Root:GetDescendants(), #Result.Names, "the number of loaded descendants")

                for _, v: string in Result.Names do
                    local Object = Test:Type(Root:FindFirstChild(v, true), "Instance", `the loaded {v}`)

                    Test:Equal(Object.ClassName, v, `the class of the loaded {v}`)
                    Test:Equal(Object.Parent, v == "Part" and Root.Model or Root, `the parent of the loaded {v}`)
                end
            end,
        },
        {
            Name = "keeps the property values",
            Level = "Strict",
            Expect = "15 properties of 10 types have the same value after the load, such as -4217, 0.1, a color, a material and a text with < > & and quotes",
            Fix = "The message names the property. Write doubles with 17 digits, colors of parts as Color3uint8, and < > & in XML as entities. In a binary file, integers use the zigzag form and floats store the sign in the last bit",
            Run = function(Test: Test)
                local Root = NeedLoaded(Test)

                for _, v: { any } in Properties() do
                    local Object = Test:Type(Root:FindFirstChild(v[1], true), "Instance", `the loaded {v[1]}`)

                    Test:Equal(Object[v[2]], v[3], `{v[1]}.{v[2]} after the load`)
                end
            end,
        },
        {
            Name = "keeps references between instances",
            Level = "Strict",
            Expect = "ObjectValue.Value and Model.PrimaryPart point to the loaded Part, not to nil and not to the old Part",
            Fix = "Give each instance a referent and write the referent of the target as the value. Collect all instances before you write the first property, because a target can come later in the tree",
            Run = function(Test: Test)
                local Root = NeedLoaded(Test)
                local Part = Test:Type(Root:FindFirstChild("Part", true), "Instance", "the loaded Part")

                Test:Equal(Root:FindFirstChild("ObjectValue").Value, Part, "ObjectValue.Value after the load")
                Test:Equal(Root:FindFirstChild("Model").PrimaryPart, Part, "Model.PrimaryPart after the load")
            end,
        },
        {
            Name = "keeps attributes and tags",
            Level = "Strict",
            Expect = "the loaded root has the attributes Text, Number and Flag with their values, and its tag",
            Fix = "They are not normal properties. Save the hidden properties AttributesSerialize and Tags of each instance",
            Run = function(Test: Test)
                local Result, Root = NeedSaved(Test), NeedLoaded(Test)

                Test:Same(Root:GetAttributes(), {
                    Text = "snow",
                    Number = 12.5,
                    Flag = true,
                }, "the attributes after the load")
                Test:True(Root:HasTag(Result.Tag), "the loaded root has the tag")
            end,
        },
        {
            Name = "stores the source of scripts",
            Level = "Strict",
            Timeout = 120,
            Expect = "with decompilation on, the file contains the names, texts and numbers of the saved modules",
            Fix = "If DecompileScripts, or Decompile in a plain table, is true, call decompile for each script and write the text as its Source property. Wait for all texts before you write the file",
            Run = function(Test: Test)
                if not NeedSaved(Test).HasName then
                    Test:Skip(
                        "the first file does not have the name from the options, so this check does not write one more file"
                    )
                end

                NeedDecompile(Test)

                local Root, Words: { string } = ModulesToSave(Test)
                local Result = ModelFiles.Save(Test, {
                    What = "a folder with small modules",
                    Largest = Largest,
                    Decompile = true,
                    IsKnown = true,
                }, function(Options: any)
                    Save(Test, Root, Options)
                end)

                ModelFiles.Holds(Test, ModelFiles.NeedText(Test, Result.Content), Words, "the source in the file")
            end,
        },
        {
            Name = "does not change the instances",
            Level = "Strict",
            Expect = "the saved tree keeps its parent, its names, its number of descendants and its property values",
            Fix = "Only read the tree. If you move or rename instances to save them, work on a clone",
            Run = function(Test: Test)
                Test:True(NeedSaved(Test).IsUnchanged, "the tree is the same as before the call")
            end,
        },
    },
}

return Definition
