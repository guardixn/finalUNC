local Categories = require("@finalUNC/Core/Categories")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type Self = WindowTypes.Catalog

local Catalog = {}
Catalog.__index = Catalog

local function CountChecks(Record: Types.Record): (number, number)
    local Passed: number, Total: number = 0, 0

    for _, v: Types.CaseResult in Record.Cases do
        if v.State ~= "Skipped" then
            Total += 1
            Passed += v.State == "Passed" and 1 or 0
        end
    end

    return Passed, Total
end

function Catalog.IsSettled(Record: Types.Record): boolean
    return Record.Status ~= "Waiting" and Record.Status ~= "Running"
end

function Catalog.IsFailure(Record: Types.Record): boolean
    return Record.Status == "Broken" or Record.Status == "Partial" or Record.Status == "Missing"
end

function Catalog.StateOf(Record: Types.Record, Case: Types.CaseResult): Types.State
    if Catalog.IsSettled(Record) and (Case.State == "Waiting" or Case.State == "Running") then
        return "NotRun"
    end

    return Case.State
end

local function AddSection(
    self: Self,
    Name: string,
    Names: { Types.Category },
    Groups: { [Types.Category]: WindowTypes.Group }
): ()
    local Section: WindowTypes.Section = {
        Name = Name,
        Groups = {},
    }

    for _, v: Types.Category in Names do
        local Group: WindowTypes.Group? = Groups[v]

        if Group and not Group.Section then
            Group.Section = Name
            table.insert(Section.Groups, Group)
            table.insert(self.Groups, Group)
        end
    end

    if #Section.Groups > 0 then
        table.insert(self.Sections, Section)
    end
end

function Catalog.New(Records: { Types.Record }): Self
    local self: Self = setmetatable({
        Records = Records,
        Sections = {},
        Groups = {},
        GroupOf = {},
        PositionOf = {},
        Known = {},
        Shelf = {},
        Tallies = {},
        Counts = {},
    }, Catalog)

    local Groups: { [Types.Category]: WindowTypes.Group }, Names: { Types.Category } = {}, {}

    for Position: number, v: Types.Record in Records do
        if not Groups[v.Category] then
            Groups[v.Category] = {
                Name = v.Category,
                Sorted = {},
                Counts = {},
            }
            table.insert(Names, v.Category)
        end

        table.insert(Groups[v.Category].Sorted, v)
        self.GroupOf[v] = Groups[v.Category]
        self.PositionOf[v] = Position
    end

    for _, v: Categories.Group in Categories do
        AddSection(self, v.Name, v.Categories, Groups)
    end

    AddSection(self, "Your checks", Names, Groups)

    for _, v: Types.Record in Records do
        self:Settle(v)
    end

    return self
end

function Catalog.Settle(self: Self, Record: Types.Record, KeepsShelf: boolean?): boolean
    local Old: Types.Status?, New: Types.Status = self.Known[Record], Record.Status
    local Passed: number, Total: number = CountChecks(Record)

    self.Tallies[Record] = {
        Passed = Passed,
        Total = Total,
    }

    if Old == New then
        return false
    end

    self.Known[Record] = New

    if not KeepsShelf then
        self.Shelf[Record] = New
    end

    for _, Counts: Types.Counts in { self.Counts, self.GroupOf[Record].Counts } do
        Counts[New] = (Counts[New] or 0) + 1

        if Old then
            Counts[Old] -= 1
        end
    end

    return true
end

function Catalog.Sort(self: Self): ()
    for _, v: Types.Record in self.Records do
        self.Shelf[v] = v.Status
    end

    for _, Group: WindowTypes.Group in self.Groups do
        table.sort(Group.Sorted, function(a: Types.Record, b: Types.Record): boolean
            local Left: number, Right: number = Theme.Ranks[a.Status] or 0, Theme.Ranks[b.Status] or 0

            return Left == Right and self.PositionOf[a] < self.PositionOf[b] or Left < Right
        end)
    end
end

function Catalog.IsPerfect(self: Self, Group: WindowTypes.Group): boolean
    return (Group.Counts.Working or 0) == #Group.Sorted
end

function Catalog.Matches(self: Self, Record: Types.Record, Filter: WindowTypes.Filter, Query: string): boolean
    if Filter ~= "All" and not Theme.Filters[Filter][self.Shelf[Record]] then
        return false
    end

    return Query == "" or string.find(string.lower(Record.Name), Query, 1, true) ~= nil
end

function Catalog.Failures(self: Self, Selected: Types.Record?): ({ Types.Record }, number?)
    local List: { Types.Record }, Position: number? = {}, nil

    for _, Group: WindowTypes.Group in self.Groups do
        for _, v: Types.Record in Group.Sorted do
            if Catalog.IsFailure(v) then
                table.insert(List, v)
                Position = v == Selected and #List or Position
            end
        end
    end

    return List, Position
end

function Catalog.FirstFailure(self: Self): Types.Record?
    local List: { Types.Record } = self:Failures()

    for _, v: Types.Record in List do
        if v.Status == "Broken" then
            return v
        end
    end

    return List[1]
end

return Catalog
