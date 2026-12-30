local Types = require("@finalUNC/Types")
local Wording = require("@finalUNC/Report/Wording")

local ConsoleText = {}

local Bad: { Types.Status } = { "Broken", "Partial", "Missing" }
local LineLimit: number = 110

local function AddWrapped(Lines: { string }, Start: string, Names: { string }): ()
    local Line: string = Start

    for Index: number, v: string in Names do
        local Piece: string = Index < #Names and `{v},` or v

        if #Line + #Piece >= LineLimit and Index > 1 then
            table.insert(Lines, Line)
            Line = "   "
        end

        Line = `{Line} {Piece}`
    end

    table.insert(Lines, Line)
end

local function AddNames(Lines: { string }, Status: Types.Status, Records: { Types.Record }): ()
    local All: { string }, Categories: { string }, ByCategory: { [string]: { string } } = {}, {}, {}

    for _, v: Types.Record in Records do
        if v.Status ~= Status then
            continue
        end

        local Ran: number = v.Passed + v.Failed
        local Name: string = Ran > 0 and `{v.Name} {v.Passed}/{Ran}` or v.Name

        if not ByCategory[v.Category] then
            ByCategory[v.Category] = {}
            table.insert(Categories, v.Category)
        end

        table.insert(All, Name)
        table.insert(ByCategory[v.Category], Name)
    end

    if #All == 0 then
        return
    end

    local Short: string = `{Status}: {table.concat(All, ", ")}`

    table.insert(Lines, "")

    if #Short <= LineLimit then
        table.insert(Lines, Short)
        return
    end

    table.insert(Lines, `{Status} ({#All}):`)

    for _, v: string in Categories do
        AddWrapped(Lines, `  {v}:`, ByCategory[v])
    end
end

function ConsoleText.Lines(Records: { Types.Record }, Summary: Types.Summary, Info: Types.Info): { string }
    local Lines: { string } = Wording.SummaryLines(Summary, Info)

    for _, v: Types.Status in Bad do
        AddNames(Lines, v, Records)
    end

    return Lines
end

return ConsoleText
