local Flight = require("@finalUNC/Session/Flight")
local RunnerTypes = require("@finalUNC/Runner/Types")
local SessionTypes = require("@finalUNC/Session/Types")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

local Progress = {}

local StaleAfter: number = 180

function Progress.IsRunning(): boolean
    local Last: unknown = shared.finalUNCRunning

    return type(Last) == "number" and os.clock() - Last < StaleAfter
end

function Progress.KeepRunning(): ()
    shared.finalUNCRunning = os.clock()
end

function Progress.Started(self: SessionTypes.Session, Record: Types.Record): ()
    Progress.KeepRunning()
    Flight.Mark(Record.Name, "")
    self:Show("Update", function(View: WindowTypes.View): ()
        View:Update(Record)
        View:Progress(self.Done, self.Total)
    end)
end

function Progress.CaseStarted(self: SessionTypes.Session, Record: Types.Record, Case: Types.CaseResult): ()
    self:Show("Testing", function(View: WindowTypes.View): ()
        View:Testing(Record, Case)
    end)

    if self.Options.Debug or self.Options.Crash then
        Flight.Mark(Record.Name, Case.Name)
    end
end

function Progress.CaseFinished(self: SessionTypes.Session, Record: Types.Record): ()
    Progress.KeepRunning()
    self:Show("Update", function(View: WindowTypes.View): ()
        View:Update(Record)
    end)
end

function Progress.Finished(self: SessionTypes.Session, Record: Types.Record): ()
    self.Done += 1
    Flight.Clear(Record.Name)
    self:Show("Update", function(View: WindowTypes.View): ()
        View:Update(Record)
        View:Progress(self.Done, self.Total)
    end)
end

function Progress.NewListener(self: SessionTypes.Session): RunnerTypes.Listener
    return {
        Started = function(Record: Types.Record): ()
            self:Started(Record)
        end,
        CaseStarted = function(Record: Types.Record, Case: Types.CaseResult): ()
            self:CaseStarted(Record, Case)
        end,
        CaseFinished = function(Record: Types.Record): ()
            self:CaseFinished(Record)
        end,
        Finished = function(Record: Types.Record): ()
            self:Finished(Record)
        end,
    }
end

return Progress
