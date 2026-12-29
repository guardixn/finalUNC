local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")

local Regex = {}

local function ReadItem(Item: any, Values: { any }): any
    local Base: number = 1

    if type(Item) ~= "string" then
        Values = Env.Read(Item, "Captures")

        if Values == nil then
            return nil
        end

        Base = Env.Read(Values, 0) ~= nil and 0 or 1
    end

    return {
        Text = Env.Read(Values, Base),
        Group = function(Number: number): any
            return Env.Read(Values, Base + Number) or ""
        end,
    }
end

function Regex.Replace(Test: Types.Test, Object: any, Text: string, Replacement: string): string
    local Result = Test:Runs(`Regex:Replace on {Test.Describe(Text)}`, function()
        return Object:Replace(Text, Replacement)
    end)

    return Test:Type(Result, "string", "the result of Regex:Replace")
end

local function ReadByReplace(Test: Types.Test, Object: any, Text: string, Item: any): any
    local Marked: string = Regex.Replace(Test, Object, Text, "\1")
    local Start: number? = string.find(Marked, "\1", 1, true)
    local Full: string = tostring(Item)

    if Start and not string.find(Marked, "\1", Start + 1, true) then
        Full = string.sub(Text, Start, #Text - #Marked + Start)
    end

    Test:Note("the match object has no Captures field, so this check read the match with Regex:Replace")

    return {
        Text = Full,
        Group = function(Number: number): any
            return string.match(Regex.Replace(Test, Object, Text, `\1${Number}\2`), "\1(.-)\2") or ""
        end,
    }
end

function Regex.Compile(Test: Types.Test, New: any, Pattern: string): any
    local Object = Test:Runs(`Regex.new with the pattern {Pattern}`, New, Pattern)

    if type(Object) ~= "table" and type(Object) ~= "userdata" then
        Test:Fail("the result of Regex.new", "a Regex object", Test.Describe(Object))
    end

    return Object
end

function Regex.Match(Test: Types.Test, Object: any, Text: string): any
    local Results = table.pack(Test:Runs(`Regex:Match on {Test.Describe(Text)}`, function()
        return Object:Match(Text)
    end))

    local Item: any = Results[1]

    if Item == nil then
        return nil
    end

    if type(Item) ~= "string" and type(Item) ~= "table" and type(Item) ~= "userdata" then
        Test:Fail("the result of Regex:Match", "the matched text, a match object, or nil", Test.Describe(Item))
    end

    return ReadItem(Item, Results) or ReadByReplace(Test, Object, Text, Item)
end

function Regex.Finds(Test: Types.Test, New: any, Pattern: string, Text: string, Want: string): any
    local What: string = `the match of {Pattern} in {Test.Describe(Text)}`
    local Found = Regex.Match(Test, Regex.Compile(Test, New, Pattern), Text)

    if not Found then
        Test:Fail(What, Test.Describe(Want), "nil, so there was no match")
    end

    Test:Equal(Found.Text, Want, What)

    return Found
end

function Regex.Misses(Test: Types.Test, New: any, Pattern: string, Text: string): ()
    local Found = Regex.Match(Test, Regex.Compile(Test, New, Pattern), Text)

    if Found then
        local What: string = `the match of {Pattern} in {Test.Describe(Text)}`

        Test:Fail(What, "nil, because nothing matches", `a match with the text {Test.Describe(Found.Text)}`)
    end
end

function Regex.FindsAll(Test: Types.Test, New: any, Pattern: string, Text: string, Want: { string }): ()
    local Object = Regex.Compile(Test, New, Pattern)
    local List = Test:Runs(`Regex:MatchMany on {Test.Describe(Text)}`, function()
        return Object:MatchMany(Text)
    end)

    Test:Type(List, "table", "the result of Regex:MatchMany")
    Test:Equal(#List, #Want, `the number of matches of {Pattern} in {Test.Describe(Text)}`)

    for Position: number, v: any in List do
        local Found = ReadItem(v, { v })

        if not Found then
            Test:Note("the items of Regex:MatchMany have no Captures field, so this check counted them only")
            return
        end

        Test:Equal(Found.Text, Want[Position], `match {Position} of {Pattern} in {Test.Describe(Text)}`)
    end
end

return Regex
