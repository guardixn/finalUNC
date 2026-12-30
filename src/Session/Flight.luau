local Env = require("@finalUNC/Shared/Env")
local Safe = require("@finalUNC/Shared/Safe")

type Entry = {
    Case: string,
    Order: number,
}

local Flight = {}

local Folder: string = "finalUNC"
local Path: string = "finalUNC/finalUNC-flight.txt"
local Active: { [string]: Entry } = {}
local Started: number = 0
local Write: any, Read: any = nil, nil

local function Save(): ()
    if not Write then
        return
    end

    local Lines: { string } = {}

    for Name: string in Active do
        table.insert(Lines, Name)
    end

    table.sort(Lines, function(a: string, b: string): boolean
        return Active[a].Order > Active[b].Order
    end)

    for Index: number, Name: string in Lines do
        Lines[Index] = `{Name}\t{Active[Name].Case}`
    end

    if not Safe.Call(Write, Path, table.concat(Lines, "\n")) then
        Write = nil
    end
end

local function ReadNames(): { string }
    local Names: { string } = {}
    local Success: boolean, Text: unknown = Safe.Call(Read, Path)

    if not Success or type(Text) ~= "string" then
        return Names
    end

    for _, Line: string in string.split(string.gsub(Text, "\r", ""), "\n") do
        local Tab: number? = string.find(Line, "\t", 1, true)

        if Tab and Tab > 1 then
            local Name: string, Case: string = string.sub(Line, 1, Tab - 1), string.sub(Line, Tab + 1)

            table.insert(Names, Case ~= "" and `{Name} ({Case})` or Name)
        end
    end

    return Names
end

function Flight.PrepareFolder(): boolean
    local Success: boolean, Found: unknown = Safe.Call(Env.Resolve("isfolder"), Folder)

    return Success and Found == true or (Safe.Call(Env.Resolve("makefolder"), Folder))
end

function Flight.Start(): { string }
    Write, Read = Env.Resolve("writefile"), Env.Resolve("readfile")

    if not Flight.PrepareFolder() then
        Write = nil
    end

    local Success: boolean, Found: unknown = Safe.Call(Env.Resolve("isfile"), Path)
    local Names: { string } = Success and Found == true and ReadNames() or {}

    Save()

    return Names
end

function Flight.Mark(Name: string, Case: string): ()
    local Last: Entry? = Active[Name]

    if not Last then
        Started += 1
    end

    Active[Name] = {
        Case = string.gsub(Case, "%c", " "),
        Order = Last and Last.Order or Started,
    }
    Save()
end

function Flight.Clear(Name: string): ()
    Active[Name] = nil
    Save()
end

function Flight.Stop(): ()
    table.clear(Active)
    Save()

    if Write and #ReadNames() > 0 then
        Safe.Call(Write, Path, "\n")
    end
end

return Flight
