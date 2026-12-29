--!strict
export type Results = {
    Score: number,
    Counts: {number}
}

local MostCount: number = 1e6
local MostScore: number = 100

local Results = {}

local function GetNumber(Source: any, Name: string): number?
    local Value: any = Source[Name]
    if type(Value) ~= "number" or Value ~= Value then
        return nil
    end

    return math.clamp(Value, 0, MostCount)
end

local function Read(Names: {string}): Results?
    local Summary: any = (shared :: any).finalUNCResults.Summary
    local Score: number? = GetNumber(Summary, "Score")
    if not Score then
        return nil
    end

    local Counts: {number} = {}
    for Index: number, v: string in Names do
        Counts[Index] = GetNumber(Summary.Counts, v) or 0
    end

    return {Score = math.min(Score, MostScore), Counts = Counts}
end

function Results.Read(Names: {string}): Results?
    if (shared :: any).finalUNCResults == nil then
        return nil
    end

    local Success: boolean, Result: Results? = pcall(Read, Names)

    return Success and Result or nil
end

return Results