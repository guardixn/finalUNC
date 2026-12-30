local Runner = require("@finalUNC/Core/Runner")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Settings = {}

function Settings.WithEverything(Options: Types.Options): Types.Options
    return {
        All = true,
        Only = Options.Only,
        Skip = Options.Skip,
        Extra = Options.Extra,
        Debug = Options.Debug,
        Crash = true,
        Prompt = true,
        Teleport = true,
        Seed = Options.Seed,
        Save = Options.Save,
        Window = Options.Window,
    }
end

function Settings.Read(): (Types.Options, { string })
    local Given: any = shared.finalUNC
    local Problems: { string }, Known: { [unknown]: boolean } = {}, {}

    if type(Given) ~= "table" then
        if Given ~= nil then
            table.insert(Problems, "shared.finalUNC must be a table, so the default settings are used")
        end

        Given = {}
    end

    local function Read<T>(Name: string, Default: T): T
        local Value: any = rawget(Given, Name)

        Known[Name] = true

        if Value == nil then
            return Default
        elseif type(Value) ~= type(Default) then
            table.insert(
                Problems,
                `the setting {Name} must be a {type(Default)}, not a {type(Value)}, so its default is used`
            )
            return Default
        end

        return Value
    end

    local Options: Types.Options = {
        All = Read("All", false),
        Only = Read("Only", {}),
        Skip = Read("Skip", {}),
        Extra = Read("Extra", {}),
        Debug = Read("Debug", false),
        Crash = Read("Crash", false),
        Prompt = Read("Prompt", false),
        Teleport = Read("Teleport", false),
        Seed = Read("Seed", 0),
        Save = Read("Save", true),
        Window = Read("Window", true),
    }

    if Options.All then
        Options = Settings.WithEverything(Options)
    end

    for Key: unknown in next, Given do
        if not Known[Key] then
            table.insert(Problems, `there is no setting with the name {Values.Describe(Key)}`)
        end
    end

    return Options, Problems
end

local function NewJob(Definition: Types.Definition): Types.Job
    return {
        Definition = Definition,
        Record = Runner.NewRecord(Definition),
    }
end

local function NewExtra(Name: string, Run: unknown): Types.Definition
    return {
        Name = Name,
        Category = "Custom",
        Tier = "Custom",
        Purpose = "Your own check",
        Signature = "custom check",
        Virtual = true,
        Cases = {
            {
                Name = "your check passes",
                Expect = "your function finishes without an error",
                Fix = "Read the error and correct the function that your check calls",
                Run = function(Test: Types.Test)
                    Test:Type(Run, "function", "the value in Extra")(Test)
                end,
            },
        },
    }
end

local function IsListed(Definition: Types.Definition, List: { string }): boolean
    return table.find(List, Definition.Name) ~= nil or table.find(List, Definition.Category) ~= nil
end

function Settings.Select(Options: Types.Options, Definitions: { Types.Definition }, Problems: { string }): { Types.Job }
    local Jobs: { Types.Job }, Known: { [string]: boolean } = {}, {}

    for _, v: Types.Definition in Definitions do
        Known[v.Name], Known[v.Category] = true, true

        if (next(Options.Only) == nil or IsListed(v, Options.Only)) and not IsListed(v, Options.Skip) then
            Jobs[#Jobs + 1] = NewJob(v)
        end
    end

    for _, List: { string } in { Options.Only, Options.Skip } do
        for _, v: string in next, List do
            if not Known[v] then
                table.insert(Problems, `there is no function or category with the name {Values.Describe(v)}`)
            end
        end
    end

    for Key: unknown, Run: unknown in next, Options.Extra do
        local Name: string = type(Key) == "string" and Key or `check {Values.Describe(Key)}`

        Jobs[#Jobs + 1] = NewJob(NewExtra(Known[Name] and `{Name} (your check)` or Name, Run))
    end

    if #Jobs == 0 then
        table.insert(Problems, "the settings Only and Skip leave no function to test")
    end

    return Jobs
end

return Settings
