local Checks = require("@finalUNC/Runner/Checks")
local Env = require("@finalUNC/Shared/Env")
local Grading = require("@finalUNC/Runner/Grading")
local Records = require("@finalUNC/Runner/Records")
local RunnerTypes = require("@finalUNC/Runner/Types")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Functions = {}

function Functions.Run(
    Definition: Types.Definition,
    Record: Types.Record,
    Options: Types.Options,
    Listener: RunnerTypes.Listener
): ()
    local Started: number, Target: any, FoundAs: string? = os.clock(), nil, nil

    Record.Status = "Running"
    Listener.Started(Record)

    if not Definition.Virtual then
        Target, FoundAs = Env.Find(Definition.Name)
    end

    if not Definition.Virtual and Target == nil then
        Records.SettleMissing(Record, Options.All)
    elseif Definition.OptIn and not Checks.IsOn(Options, Definition.OptIn) then
        Records.SettleAll(
            Record,
            "Skipped",
            "Skipped",
            Checks.DescribeSwitch(Definition.OptIn),
            Definition.OptIn == "Prompt"
        )
        Record.Skipped = #Record.Cases
    elseif not Definition.Virtual and not Definition.IsValue and not Env.IsCallable(Target) then
        Records.SettleAll(Record, "Broken", "NotRun", `expected a function, got {Values.Describe(Target)}`)
    else
        Record.FoundAs = FoundAs
        Checks.Run(Definition, Record, Target, Options, Listener)
        Grading.Grade(Record)
    end

    Record.Seconds = os.clock() - Started
    Listener.Finished(Record)
end

return Functions
