--!strict
local News = require(script.Parent.News)
local Stations = require(script.Parent.Stations)

local Schedule = {}

function Schedule.Now(): number
    return workspace:GetServerTimeNow() - ((workspace:GetAttribute("StartedAt") :: number?) or workspace:GetServerTimeNow())
end

function Schedule.Shot(Time: number): (News.Shot, number)
    return News.Find(Time)
end

function Schedule.NextShot(Time: number): News.Shot
    local Shot: News.Shot, Elapsed: number = News.Find(Time)
    local Next: News.Shot = News.Find(Time - Elapsed + Shot.Length + 0.01)

    return Next
end

function Schedule.Song(Station: number, Time: number): (Stations.Item, number, Stations.Item)
    return Stations.Find(Station, Time)
end

return Schedule