--!strict
local News = require(script.Parent.News)
local Program = require(script.Parent.Program)
local Stations = require(script.Parent.Stations)

type Insert = {
    Kind: string,
    Name: string,
    Seed: number,
    At: number,
    Shift: number,
    Shots: {News.Shot},
    Length: number
}
export type Event = {
    Name: string,
    Seed: number,
    Start: number,
    Length: number
}
export type Past = {
    Name: string,
    End: number
}

local Cycles: {[number]: Program.Cycle} = {}
local Text: string, Current: Insert?, Live: Event? = "", nil, nil
local Seed: number, CycleLength: number = 0, 0
local LogText: string, Events: {Past} = "", {}

local Schedule = {}

function Schedule.Now(): number
    return workspace:GetServerTimeNow()
        - ((workspace:GetAttribute("StartedAt") :: number?) or workspace:GetServerTimeNow())
end

function Schedule.Write(Kind: string, Name: string, Number: number, At: number, Shift: number): string
    return `{Kind} {Name} {Number} {At} {Shift}`
end

local function ReadInsert(): Insert?
    local Found: string = (workspace:GetAttribute("Program") :: string?) or ""
    if Found == Text then
        return Current
    end

    Text, Current, Live = Found, nil, nil

    local Parts: {string} = string.split(Found, " ")
    local Number: number?, At: number?, Shift: number? = tonumber(Parts[3]), tonumber(Parts[4]), tonumber(Parts[5])
    if not Number or not At or not Shift or not News.Events[Parts[2]] then
        return nil
    end

    local Shots: {News.Shot} = News.GetInsert(Parts[1], Parts[2], Number)
    Current = {
        Kind = Parts[1],
        Name = Parts[2],
        Seed = Number,
        At = At,
        Shift = Shift,
        Shots = Shots,
        Length = News.GetLength(Shots)
    }
    if Parts[1] == "Live" then
        Live = {Name = Parts[2], Seed = Number, Start = At + Shots[1].Length, Length = News.Events[Parts[2]].Length}
    end

    return Current
end

local function GetCycle(Number: number): Program.Cycle
    local Known: Program.Cycle? = Cycles[Number]
    if Known then
        return Known
    end

    local Cycle: Program.Cycle = Program.New(Seed, Number)
    Cycles[Number] = Cycle
    Cycles[Number - 2] = nil :: any

    return Cycle
end

local function FindProgram(Time: number): (News.Shot, number)
    local Found: number = (workspace:GetAttribute("ProgramSeed") :: number?) or 1
    if Seed ~= Found then
        Seed = Found
        table.clear(Cycles)
        CycleLength = GetCycle(0).Length
    end

    local Number: number = math.max(Time // CycleLength, 0)
    local Cycle: Program.Cycle = GetCycle(Number)
    local Position: number = math.max(Time - Number * CycleLength, 0)
    local Slot: Program.Slot = Cycle.Slots[Program.Find(Cycle, Position)]

    return Slot.Shot, Position - Slot.Start
end

function Schedule.Shot(Time: number): (News.Shot, number)
    local Insert: Insert? = ReadInsert()
    if not Insert or Time < Insert.At then
        return FindProgram(Time - (Insert and Insert.Shift or 0))
    end

    local Elapsed: number = Time - Insert.At
    if Elapsed >= Insert.Length then
        return FindProgram(Time - Insert.Shift - Insert.Length)
    end

    for _, v: News.Shot in Insert.Shots do
        if Elapsed < v.Length then
            return v, Elapsed
        end

        Elapsed -= v.Length
    end

    return Insert.Shots[#Insert.Shots], Elapsed
end

function Schedule.NextShot(Time: number): News.Shot
    local Shot: News.Shot, Elapsed: number = Schedule.Shot(Time)
    local Insert: Insert?, End: number = Current, Time - Elapsed + Shot.Length + 0.01
    if Insert and Insert.At > Time and Insert.At <= End then
        return Insert.Shots[1]
    end

    local Next: News.Shot = Schedule.Shot(End)

    return Next
end

function Schedule.Event(): Event?
    ReadInsert()

    return Live
end

function Schedule.Log(): {Past}
    local Found: string = (workspace:GetAttribute("EventLog") :: string?) or ""
    if Found == LogText then
        return Events
    end

    LogText, Events = Found, {}
    for _, v: string in string.split(Found, ",") do
        local Parts: {string} = string.split(v, " ")
        local End: number? = tonumber(Parts[2])
        if End and News.Events[Parts[1]] then
            table.insert(Events, {Name = Parts[1], End = End})
        end
    end

    return Events
end

function Schedule.Song(Station: number, Time: number): (Stations.Item, number, Stations.Item)
    return Stations.Find(Station, Time)
end

return Schedule