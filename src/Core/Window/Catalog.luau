local Categories: {any} = Import("Core/Categories")
local Theme: {[string]: any} = Import("Core/Window/Theme")

local Catalog: {[string]: any} = {}
Catalog.__index = Catalog

local function CountChecks(Record: any): (number, number)
    local Passed: number, Total: number = 0, 0

    for _, v: any in Record.Cases do
        if v.State ~= "Skipped" then
            Total += 1
            Passed += v.State == "Passed" and 1 or 0
        end
    end

    return Passed, Total
end

function Catalog.IsSettled(Record: any): boolean
    return Record.Status ~= "Waiting" and Record.Status ~= "Running"
end

function Catalog.IsFailure(Record: any): boolean
    return Record.Status == "Broken" or Record.Status == "Partial" or Record.Status == "Missing"
end

function Catalog.StateOf(Record: any, Case: any): string
    if Catalog.IsSettled(Record) and (Case.State == "Waiting" or Case.State == "Running") then
        return "NotRun"
    end

    return Case.State
end

local function AddSection(self: any, Name: string, Names: {string}, Groups: {[string]: any}): ()
    local Section: any = {
        Name = Name,
        Groups = {}
    }

    for _, v: string in Names do
        if Groups[v] and not Groups[v].Section then
            Groups[v].Section = Name
            table.insert(Section.Groups, Groups[v])
            table.insert(self.Groups, Groups[v])
        end
    end

    if #Section.Groups > 0 then
        table.insert(self.Sections, Section)
    end
end

function Catalog.New(Records: {any}): any
    local self: any = setmetatable({
        Records = Records,
        Sections = {},
        Groups = {},
        GroupOf = {},
        PositionOf = {},
        Known = {},
        Shelf = {},
        Tallies = {},
        Counts = {}
    }, Catalog)

    local Groups: {[string]: any}, Names: {string} = {}, {}

    for Position: number, v: any in Records do
        if not Groups[v.Category] then
            Groups[v.Category] = {
                Name = v.Category,
                Sorted = {},
                Counts = {}
            }
            table.insert(Names, v.Category)
        end

        table.insert(Groups[v.Category].Sorted, v)
        self.GroupOf[v] = Groups[v.Category]
        self.PositionOf[v] = Position
    end

    for _, v: any in Categories do
        AddSection(self, v.Name, v.Categories, Groups)
    end

    AddSection(self, "Your checks", Names, Groups)

    for _, v: any in Records do
        self:Settle(v)
    end

    return self
end

function Catalog:Settle(Record: any, KeepsShelf: boolean?): boolean
    local Old: string?, New: string = self.Known[Record], Record.Status
    local Passed: number, Total: number = CountChecks(Record)

    self.Tallies[Record] = {Passed, Total}

    if Old == New then
        return false
    end

    self.Known[Record] = New

    if not KeepsShelf then
        self.Shelf[Record] = New
    end

    for _, Counts: {[string]: number} in {self.Counts, self.GroupOf[Record].Counts} do
        Counts[New] = (Counts[New] or 0) + 1

        if Old then
            Counts[Old] -= 1
        end
    end

    return true
end

function Catalog:Sort(): ()
    for _, v: any in self.Records do
        self.Shelf[v] = v.Status
    end

    for _, Group: any in self.Groups do
        table.sort(Group.Sorted, function(a: any, b: any): boolean
            local Left: number, Right: number = Theme.Ranks[a.Status] or 0, Theme.Ranks[b.Status] or 0

            return Left == Right and self.PositionOf[a] < self.PositionOf[b] or Left < Right
        end)
    end
end

function Catalog:IsPerfect(Group: any): boolean
    return (Group.Counts.Working or 0) == #Group.Sorted
end

function Catalog:Matches(Record: any, Filter: string, Query: string): boolean
    if Filter ~= "All" and not Theme.Filters[Filter][self.Shelf[Record]] then
        return false
    end

    return Query == "" or string.find(string.lower(Record.Name), Query, 1, true) ~= nil
end

function Catalog:Failures(Selected: any?): ({any}, number?)
    local List: {any}, Position: number? = {}, nil

    for _, Group: any in self.Groups do
        for _, v: any in Group.Sorted do
            if Catalog.IsFailure(v) then
                table.insert(List, v)
                Position = v == Selected and #List or Position
            end
        end
    end

    return List, Position
end

function Catalog:FirstFailure(): any
    local List: {any} = self:Failures()

    for _, v: any in List do
        if v.Status == "Broken" then
            return v
        end
    end

    return List[1]
end

return Catalog