local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

export type Session = {
    Options: Types.Options,
    Usual: Types.Options,
    Definitions: { Types.Definition },
    JobOf: { [Types.Record]: Types.Job },
    Records: { Types.Record },
    Done: number,
    Total: number,
    Info: Types.Info,
    View: WindowTypes.View?,
    Summary: Types.Summary?,
    Problem: string?,

    read OpenWindow: (self: Session) -> (),
    read Show: (self: Session, Name: string, Action: (WindowTypes.View) -> ()) -> (),
    read Notice: (self: Session, Text: string) -> (),
    read Started: (self: Session, Record: Types.Record) -> (),
    read CaseStarted: (self: Session, Record: Types.Record, Case: Types.CaseResult) -> (),
    read CaseFinished: (self: Session, Record: Types.Record) -> (),
    read Finished: (self: Session, Record: Types.Record) -> (),
    read FullText: (self: Session) -> string,
    read FixText: (self: Session) -> string?,
    read Link: (self: Session) -> string?,
    read Publish: (self: Session) -> (),
    read Save: (self: Session) -> string?,
    read SaveFixPrompt: (self: Session) -> string?,
    read Conclude: (self: Session, Seconds: number) -> (),
    read Run: (self: Session, Jobs: { Types.Job }) -> (),
    read Rerun: (self: Session, Records: { Types.Record }, Choice: Types.Choice) -> boolean,
    read Teleport: (self: Session) -> (),
}

local SessionTypes = {}

return SessionTypes
