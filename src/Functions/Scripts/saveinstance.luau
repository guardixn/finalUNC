local Env = require("@finalUNC/Shared/Env")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local ModelFiles = require("@finalUNC/Support/Scripts/ModelFiles")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"saveinstance">

type PropertyValue = {
    ClassName: "BoolValue"
        | "BrickColorValue"
        | "CFrameValue"
        | "Color3Value"
        | "IntValue"
        | "NumberValue"
        | "Part"
        | "StringValue"
        | "Vector3Value",
    Property: string,
    Value: unknown,
}

type Tree = {
    Root: Folder,
    Name: string,
    Tag: string,
    Word: string,
    Names: { string },
}

type SavedTree = {
    File: ModelFiles.SavedFile,
    Tree: Tree,
    Other: string,
    IsUnchanged: boolean,
}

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

local Saved: SavedTree? = nil

local function Properties(Word: string): { PropertyValue }
    return {
        { ClassName = "StringValue", Property = "Value", Value = `{Word} a<b>&"c" 'd' &amp;` },
        { ClassName = "IntValue", Property = "Value", Value = -4217 },
        { ClassName = "NumberValue", Property = "Value", Value = 0.1 },
        { ClassName = "BoolValue", Property = "Value", Value = true },
        { ClassName = "Vector3Value", Property = "Value", Value = Vector3.new(1, -2.5, 3) },
        { ClassName = "CFrameValue", Property = "Value", Value = CFrame.new(4, 5.5, -6) },
        { ClassName = "Color3Value", Property = "Value", Value = Color3.new(1, 0.5, 0) },
        { ClassName = "BrickColorValue", Property = "Value", Value = BrickColor.new("Bright red") },
        { ClassName = "Part", Property = "Size", Value = Vector3.new(3, 4, 5.5) },
        { ClassName = "Part", Property = "Position", Value = Vector3.new(1, 2.5, 3) },
        { ClassName = "Part", Property = "Color", Value = Color3.fromRGB(205, 84, 75) },
        { ClassName = "Part", Property = "Material", Value = Enum.Material.Neon },
        { ClassName = "Part", Property = "Transparency", Value = 0.25 },
        { ClassName = "Part", Property = "Anchored", Value = true },
        { ClassName = "Part", Property = "CanCollide", Value = false },
    }
end

local function AddObjects(Test: Test, Root: Folder, Word: string): ()
    local Model = Test:Make("Model", {
        Name = "Model",
        Parent = Root,
    })

    for _, v: PropertyValue in Properties(Word) do
        local Object: Instance = Root:FindFirstChild(v.ClassName, true)
            or Test:Make(v.ClassName, {
                Name = v.ClassName,
                Parent = v.ClassName == "Part" and Model or Root,
            })

        Env.NewIndex(Object, v.Property, v.Value)
    end

    Model.PrimaryPart = Model:FindFirstChildOfClass("Part")
    Test:Make("ObjectValue", {
        Name = "ObjectValue",
        Value = Model.PrimaryPart,
        Parent = Root,
    })
end

local function NewTree(Test: Test): Tree
    local Root = Test:Make("Folder", {
        Name = Test:Random(16),
    })
    local Tree: Tree = {
        Root = Root,
        Name = Root.Name,
        Tag = Test:Random(16),
        Word = Test:Random(),
        Names = {},
    }

    AddObjects(Test, Root, Tree.Word)
    Root:SetAttribute("Text", "snow")
    Root:SetAttribute("Number", 12.5)
    Root:SetAttribute("Flag", true)
    Root:AddTag(Tree.Tag)
    Root.Parent = game:GetService("ReplicatedStorage")

    for _, v: Instance in Root:GetDescendants() do
        table.insert(Tree.Names, v.Name)
    end

    return Tree
end

local function IsUnchanged(Tree: Tree): boolean
    local Root: Folder = Tree.Root

    if Root.Name ~= Tree.Name or Root.Parent ~= game:GetService("ReplicatedStorage") then
        return false
    end

    if #Root:GetDescendants() ~= #Tree.Names then
        return false
    end

    for _, v: PropertyValue in Properties(Tree.Word) do
        if Env.Read(Root:FindFirstChild(v.ClassName, true), v.Property) ~= v.Value then
            return false
        end
    end

    return true
end

local function Save(Test: Test, Root: Instance, Options: ModelFiles.SaveOptions): ()
    local Success: boolean, Problem: unknown = pcall(Test.Target, Root, Options)

    if Success or Test:Try(Test.Target, Root, Options.FilePath, Options) then
        return
    end

    if string.find(tostring(Problem), "#1 .-table.- expected") then
        Test:Skip(
            "saveinstance takes only options in this executor and saves the whole game, which takes too long for a check"
        )
    end

    error(Problem, 0)
end

local function SaveTree(Test: Test): SavedTree
    local Tree: Tree = NewTree(Test)
    local Other = Test:Make("Folder", {
        Name = Test:Random(16),
        Parent = Tree.Root.Parent,
    })

    local File: ModelFiles.SavedFile = ModelFiles.Save(Test, {
        What = `a tree of {#Tree.Names + 1} instances`,
        Largest = Largest,
        Decompile = false,
    }, function(Options: ModelFiles.SaveOptions): ()
        Save(Test, Tree.Root, Options)
    end)

    return {
        File = File,
        Tree = Tree,
        Other = Other.Name,
        IsUnchanged = IsUnchanged(Tree),
    }
end

local function NeedSaved(Test: Test): SavedTree
    return Saved or Test:Skip("the first check did not get a small file, so this check has no file to read")
end

local function NeedLoaded(Test: Test): Instance
    return ModelFiles.NeedOpen(Test, NeedSaved(Test).File.Content)[1]
end

local function ReadTexts(Test: Test): string
    local Content: string = NeedSaved(Test).File.Content
    local Objects: { Instance }? = not ModelFiles.Text(Content) and ModelFiles.Open(Test, Content) or nil

    if not Objects then
        return ModelFiles.NeedText(Test, Content)
    end

    local Root: Instance = Objects[1]
    local Texts: { string } = { Root.Name }

    for _, v: Instance in Root:GetDescendants() do
        table.insert(Texts, v.Name)
        table.insert(Texts, v:IsA("StringValue") and v.Value or "")
    end

    return table.concat(Texts, "\n")
end

local function ModulesToSave(Test: Test): (Instance, { string })
    local Config: ModuleScript? = Lobby.Find("Shared", "Modules.Config")

    if Config and Config.Parent then
        return Config.Parent, ModuleTexts
    end

    local Module, Want = Scripts.Data(Test)
    local Folder = Test:Make("Folder", {
        Name = Test:Random(16),
        Parent = game:GetService("ReplicatedStorage"),
    })

    Module.Parent = Folder

    return Folder, Scripts.Words(Want)
end

local function NeedDecompile(Test: Test): ()
    local Decompile, Module, Want = Test:Need("decompile"), Scripts.Data(Test)
    local Success: boolean, Text: unknown = pcall(function(): unknown
        return Decompile(Module)
    end)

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

                local Result: SavedTree = SaveTree(Test)

                Test:True(#Result.File.Content > 32, "the file has more than 32 bytes")
                Test:True(ModelFiles.HasHeader(Result.File.Content), "the file has the header of a Roblox model")
                Saved = Result
            end,
        },
        {
            Name = "saves the root and its descendants",
            Level = "Core",
            Expect = "the file contains the name of each of the 12 instances",
            Fix = "Walk the live tree from argument 1 and write each descendant. Do not read a cached tree, because new instances are not in it",
            Run = function(Test: Test)
                local Tree: Tree, Text: string = NeedSaved(Test).Tree, ReadTexts(Test)

                ModelFiles.Holds(Test, Text, { Tree.Name }, "the file")
                ModelFiles.Holds(Test, Text, Tree.Names, "the file")
            end,
        },
        {
            Name = "saves the value of a property",
            Level = "Core",
            Expect = "the file contains the random word that a StringValue holds",
            Fix = "Write each property that the engine saves with its current value, not only the names of the instances. The property descriptors of the class say which ones these are",
            Run = function(Test: Test)
                ModelFiles.Holds(Test, ReadTexts(Test), { NeedSaved(Test).Tree.Word }, "the file")
            end,
        },
        {
            Name = "saves only the given tree",
            Level = "Strict",
            Expect = "an instance next to the root is not in the file, and a binary header counts exactly 12 instances",
            Fix = "Use argument 1 as the root. Do not save the whole game when the caller gives one instance",
            Run = function(Test: Test)
                local Result: SavedTree = NeedSaved(Test)
                local Content: string = Result.File.Content

                if ModelFiles.IsBinary(Content) then
                    Test:Equal(
                        ModelFiles.Count(Content),
                        #Result.Tree.Names + 1,
                        "the number of instances in the header"
                    )
                end

                Test:Equal(
                    string.find(ReadTexts(Test), Result.Other, 1, true),
                    nil,
                    "the position of the name of the other instance"
                )
            end,
        },
        {
            Name = "ends the file correctly",
            Level = "Strict",
            Expect = "the last bytes of the file are </roblox>, in a binary file too",
            Fix = "A binary file ends with an END chunk that is not compressed and holds the 9 bytes </roblox>. If the text is missing, the file was cut: write all bytes and close the file",
            Run = function(Test: Test)
                local Ending: string = string.sub(NeedSaved(Test).File.Content, -40)

                Test:True(string.find(Ending, "</roblox>%s*$") ~= nil, "the file ends with </roblox>")
            end,
        },
        {
            Name = "uses the name from the options",
            Level = "Strict",
            Expect = "the name of the new file starts with the name from FilePath or FileName",
            Fix = "Read FilePath or FileName from argument 2. You can add an extension, but do not replace the name",
            Run = function(Test: Test)
                Test:True(NeedSaved(Test).File.HasName, "the file name starts with the name from the options")
            end,
        },
        {
            Name = "the file loads as the same tree",
            Level = "Strict",
            Expect = "game:GetObjects gives a Folder with the same name, and each descendant has its class and its parent",
            Fix = "Write one Item (XML) or one entry in INST and PRNT (binary) for each instance, with the parent that it has in the game. A wrong delta in the referents of PRNT puts instances under the wrong parent",
            Run = function(Test: Test)
                local Tree: Tree, Root: Instance = NeedSaved(Test).Tree, NeedLoaded(Test)
                local Model: Instance? = Root:FindFirstChild("Model")

                Test:Equal(Root.ClassName, "Folder", "the class of the loaded root")
                Test:Equal(Root.Name, Tree.Name, "the name of the loaded root")
                Test:Equal(#Root:GetDescendants(), #Tree.Names, "the number of loaded descendants")

                for _, v: string in Tree.Names do
                    local Object = Test:Type(Root:FindFirstChild(v, true), "Instance", `the loaded {v}`)

                    Test:Equal(Object.ClassName, v, `the class of the loaded {v}`)
                    Test:Equal(Object.Parent, v == "Part" and Model or Root, `the parent of the loaded {v}`)
                end
            end,
        },
        {
            Name = "keeps the property values",
            Level = "Strict",
            Expect = "15 properties of 10 types have the same value after the load, such as -4217, 0.1, a color, a material and a text with < > & and quotes",
            Fix = "The message names the property. Write doubles with 17 digits, colors of parts as Color3uint8, and < > & in XML as entities. In a binary file, integers use the zigzag form and floats store the sign in the last bit",
            Run = function(Test: Test)
                local Root: Instance = NeedLoaded(Test)

                for _, v: PropertyValue in Properties(NeedSaved(Test).Tree.Word) do
                    local Object =
                        Test:Type(Root:FindFirstChild(v.ClassName, true), "Instance", `the loaded {v.ClassName}`)

                    Test:Equal(Env.Read(Object, v.Property), v.Value, `{v.ClassName}.{v.Property} after the load`)
                end
            end,
        },
        {
            Name = "keeps references between instances",
            Level = "Strict",
            Expect = "ObjectValue.Value and Model.PrimaryPart point to the loaded Part, not to nil and not to the old Part",
            Fix = "Give each instance a referent and write the referent of the target as the value. Collect all instances before you write the first property, because a target can come later in the tree",
            Run = function(Test: Test)
                local Root: Instance = NeedLoaded(Test)
                local Part = Test:Type(Root:FindFirstChild("Part", true), "Instance", "the loaded Part")

                Test:Equal(
                    Env.Read(Root:FindFirstChild("ObjectValue"), "Value"),
                    Part,
                    "ObjectValue.Value after the load"
                )
                Test:Equal(
                    Env.Read(Root:FindFirstChild("Model"), "PrimaryPart"),
                    Part,
                    "Model.PrimaryPart after the load"
                )
            end,
        },
        {
            Name = "keeps attributes and tags",
            Level = "Strict",
            Expect = "the loaded root has the attributes Text, Number and Flag with their values, and its tag",
            Fix = "They are not normal properties. Save the hidden properties AttributesSerialize and Tags of each instance",
            Run = function(Test: Test)
                local Root: Instance = NeedLoaded(Test)

                Test:Same(Root:GetAttributes(), {
                    Text = "snow",
                    Number = 12.5,
                    Flag = true,
                }, "the attributes after the load")
                Test:True(Root:HasTag(NeedSaved(Test).Tree.Tag), "the loaded root has the tag")
            end,
        },
        {
            Name = "stores the source of scripts",
            Level = "Strict",
            Timeout = 120,
            Expect = "with decompilation on, the file contains the names, texts and numbers of the saved modules",
            Fix = "If DecompileScripts, or Decompile in a plain table, is true, call decompile for each script and write the text as its Source property. Wait for all texts before you write the file",
            Run = function(Test: Test)
                if not NeedSaved(Test).File.HasName then
                    Test:Skip(
                        "the first file does not have the name from the options, so this check does not write one more file"
                    )
                end

                NeedDecompile(Test)

                local Root, Words: { string } = ModulesToSave(Test)
                local File: ModelFiles.SavedFile = ModelFiles.Save(Test, {
                    What = "a folder with small modules",
                    Largest = Largest,
                    Decompile = true,
                    IsKnown = true,
                }, function(Options: ModelFiles.SaveOptions): ()
                    Save(Test, Root, Options)
                end)

                ModelFiles.Holds(Test, ModelFiles.NeedText(Test, File.Content), Words, "the source in the file")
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
