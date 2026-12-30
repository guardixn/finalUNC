local Records = require("@finalUNC/Runner/Records")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Selection = {}

local function NewJob(Definition: Types.Definition): Types.Job
    return {
        Definition = Definition,
        Record = Records.New(Definition),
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
                    Test:Type(Run, "function", "the value in Custom")(Test)
                end,
            },
        },
    }
end

local function IsWanted(Definition: Types.Definition, Options: Types.Options): boolean
    return not Options.Standard or Definition.Tier == "Standard" or Definition.Tier == "Security"
end

local function IsListed(Definition: Types.Definition, List: { string }): boolean
    return table.find(List, Definition.Name) ~= nil or table.find(List, Definition.Category) ~= nil
end

function Selection.Pick(Options: Types.Options, Definitions: { Types.Definition }, Problems: { string }): { Types.Job }
    local Jobs: { Types.Job }, Known: { [string]: boolean } = {}, {}

    for _, v: Types.Definition in Definitions do
        Known[v.Name], Known[v.Category] = true, true

        local IsChosen: boolean = next(Options.Only) == nil or IsListed(v, Options.Only)

        if IsChosen and IsWanted(v, Options) and not IsListed(v, Options.Skip) then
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

    for Key: unknown, Run: unknown in next, Options.Custom do
        local Name: string = type(Key) == "string" and Key or `check {Values.Describe(Key)}`

        Jobs[#Jobs + 1] = NewJob(NewExtra(Known[Name] and `{Name} (your check)` or Name, Run))
    end

    if #Jobs == 0 then
        table.insert(Problems, "the settings Standard, Only and Skip leave no function to test")
    end

    return Jobs
end

return Selection
