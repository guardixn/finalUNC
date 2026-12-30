local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Group = WindowTypes.Group
type View = WindowTypes.View

local Updates = {}

function Updates.Update(self: View, Record: Types.Record): ()
    self.Dirty[Record] = true
end

function Updates.Testing(self: View, Record: Types.Record, Case: Types.CaseResult): ()
    self.Dirty[Record], self.Tests[Record], self.Newest = true, Case, Record
end

function Updates.DescribeTest(self: View): (string?, string?)
    local Newest: Types.Record? = self.Newest

    if Newest and self.Tests[Newest] then
        return Newest.Name, self.Tests[Newest].Name
    end

    for Record: Types.Record, Case: Types.CaseResult in self.Tests do
        return Record.Name, Case.Name
    end

    return nil, nil
end

function Updates.Progress(self: View, Done: number, Total: number): ()
    if not self.IsRunning then
        self.IsRunning, self.Started, self.IsPanelStale = true, os.clock(), true

        for _, v: Types.Record in self.Settings.Records do
            self.Dirty[v] = true
        end
    end

    self.Done, self.Total, self.IsHeadStale = Done, Total, true
end

function Updates.CloseFinishedGroups(self: View): ()
    local Kept: Group? = self.Selected and self.Catalog.GroupOf[self.Selected]

    for _, v: Group in self.Catalog.Groups do
        self.Closed[v] = self.Catalog:IsPerfect(v) and v ~= Kept
    end
end

function Updates.Finish(self: View, Summary: Types.Summary, SavedPath: string?): ()
    if self.IsDead then
        return
    end

    local IsFirst: boolean = self.Summary == nil

    self.IsRunning, self.Summary, self.SavedPath = false, Summary, SavedPath
    self.Finished = os.clock()
    table.clear(self.Tests)

    for _, v: Types.Record in self.Settings.Records do
        self.Catalog:Settle(v)
        self.Dirty[v] = true
    end

    self.Catalog:Sort()

    if self.IsCompact and self.Page == "List" and not self.Selected then
        local First: Types.Record? = self.Catalog:FirstFailure()

        self.Selected, self.Mode = First, "Overview"

        if First then
            self.Mode = "Details"
        end
    end

    if IsFirst then
        self:CloseFinishedGroups()
    end

    self.IsHeadStale, self.IsListStale, self.IsPanelStale = true, true, true
    self.WantsReveal = true
end

return Updates
