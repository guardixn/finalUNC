--!strict
local Types = require(script.Parent.Types)

local MostLetters: number = 112

local Pages = {}

local function Split(Text: string): {string}
    local Parts: {string} = {}
    local Current: string = ""

    local function Close(): ()
        if Current ~= "" then
            table.insert(Parts, Current)
        end

        Current = ""
    end

    for Sentence: string in string.gmatch(Text, "[^%.%?!]+[%.%?!]*") do
        local Clean: string = string.match(Sentence, "^%s*(.-)%s*$") or ""
        if Current ~= "" and #Current + #Clean >= MostLetters then
            Close()
        end

        for Word: string in string.gmatch(Clean, "%S+") do
            if #Current + #Word >= MostLetters then
                Close()
            end

            Current = Current == "" and Word or `{Current} {Word}`
        end
    end

    Close()

    return Parts
end

function Pages.Get(Line: Types.Line): {Types.Page}
    if Line.Pages then
        return Line.Pages
    end

    local Parts: {string}, Letters: number = Split(Line.Text), 0
    for _, v: string in Parts do
        Letters += #v
    end

    local List: {Types.Page}, Start: number = {}, 0
    for Index: number, v: string in Parts do
        local Length: number = Line.Length * #v / Letters
        List[Index] = {Text = v, Start = Start, Length = Length}
        Start += Length
    end

    Line.Pages = List

    return List
end

return Pages