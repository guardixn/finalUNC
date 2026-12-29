local Runner: {[string]: any} = Import("Core/Runner")
local Values: {[string]: any} = Import("Core/Values")

local Settings: {[string]: any} = {}

local Defaults: {[string]: any} = {
    Only = {},
    Skip = {},
    Extra = {},
    Debug = false,
    Crash = false,
    Prompt = false,
    Teleport = false,
    Seed = 0,
    Save = true,
    Window = true
}

function Settings.Read(): (any, {string})
    local Given: any = shared.finalUNC
    local Options: {[string]: any}, Problems: {string} = {}, {}

    for Key: string, Value: any in Defaults do
        Options[Key] = Value
    end

    if Given == nil then
        return Options, Problems
    end

    if type(Given) ~= "table" then
        return Options, {"shared.finalUNC must be a table, so the default settings are used"}
    end

    for Key: any, Value: any in next, Given do
        if Defaults[Key] == nil then
            table.insert(Problems, `there is no setting with the name {Values.Describe(Key)}`)
        elseif type(Value) ~= type(Defaults[Key]) then
            table.insert(Problems, `the setting {Key} must be a {type(Defaults[Key])}, not a {type(Value)}, so its default is used`)
        else
            Options[Key] = Value
        end
    end

    return Options, Problems
end

local function NewJob(Definition: any): any
    return {
        Definition = Definition,
        Record = Runner.NewRecord(Definition)
    }
end

local function NewExtra(Name: string, Run: any): any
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
                Run = function(Test: any)
                    Test:Type(Run, "function", "the value in Extra")
                    Run(Test)
                end
            }
        }
    }
end

local function IsListed(Definition: any, List: {any}): boolean
    return table.find(List, Definition.Name) ~= nil or table.find(List, Definition.Category) ~= nil
end

function Settings.Select(Options: any, Definitions: {any}, Problems: {string}): {any}
    local Jobs: {any}, Known: {[any]: boolean} = {}, {}

    for _, v: any in Definitions do
        Known[v.Name], Known[v.Category] = true, true

        if (next(Options.Only) == nil or IsListed(v, Options.Only)) and not IsListed(v, Options.Skip) then
            Jobs[#Jobs + 1] = NewJob(v)
        end
    end

    for _, List: {any} in {Options.Only, Options.Skip} do
        for _, v: any in next, List do
            if not Known[v] then
                table.insert(Problems, `there is no function or category with the name {Values.Describe(v)}`)
            end
        end
    end

    for Key: any, Run: any in next, Options.Extra do
        local Name: string = type(Key) == "string" and Key or `check {Values.Describe(Key)}`

        Jobs[#Jobs + 1] = NewJob(NewExtra(Known[Name] and `{Name} (your check)` or Name, Run))
    end

    if #Jobs == 0 then
        table.insert(Problems, "the settings Only and Skip leave no function to test")
    end

    return Jobs
end

return Settings