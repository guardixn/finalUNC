local Types = require("@finalUNC/Types")

export type Listener = {
    Started: (Record: Types.Record) -> (),
    CaseStarted: (Record: Types.Record, Result: Types.CaseResult) -> (),
    CaseFinished: (Record: Types.Record) -> (),
    Finished: (Record: Types.Record) -> (),
}

export type Switches = {
    Lenient: boolean,
    All: boolean,
    Debug: boolean,
    Crash: boolean,
    Prompt: boolean,
    Teleport: boolean,
}

local RunnerTypes = {}

return RunnerTypes
