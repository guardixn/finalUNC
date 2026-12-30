local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Object = ExecutorTypes.Regex
type New = ExecutorTypes.Of<"Regex.new">

export type Match = {
    Text: unknown,
    Group: (Number: number) -> unknown,
}

local Regex = {}

local function ReadList(List: unknown, Base: number): Match
    return {
        Text = Env.Read(List, Base),
        Group = function(Number: number): unknown
            return Env.Read(List, Base + Number) or ""
        end,
    }
end

local function ReadItem(Item: unknown): Match?
    if type(Item) == "string" then
        return ReadList({ Item }, 1)
    end

    local Captures: unknown = Env.Read(Item, "Captures")

    if Captures == nil then
        return nil
    end

    return ReadList(Captures, Env.Read(Captures, 0) ~= nil and 0 or 1)
end

function Regex.Replace(Test: Types.TestBase, Object: Object, Text: string, Replacement: string): string
    local Result = Test:Runs(`Regex:Replace on {Test.Describe(Text)}`, function(): string
        return Object:Replace(Text, Replacement)
    end)

    return Test:Type(Result, "string", "the result of Regex:Replace")
end

local function ReadByReplace(Test: Types.TestBase, Object: Object, Text: string, Item: unknown): Match
    local Marked: string = Regex.Replace(Test, Object, Text, "\1")
    local Start: number? = string.find(Marked, "\1", 1, true)
    local Full: string = tostring(Item)

    if Start and not string.find(Marked, "\1", Start + 1, true) then
        Full = string.sub(Text, Start, #Text - #Marked + Start)
    end

    Test:Note("the match object has no Captures field, so this check read the match with Regex:Replace")

    return {
        Text = Full,
        Group = function(Number: number): unknown
            return string.match(Regex.Replace(Test, Object, Text, `\1${Number}\2`), "\1(.-)\2") or ""
        end,
    }
end

function Regex.Compile(Test: Types.TestBase, New: New, Pattern: string): Object
    local Object: Object = Test:Runs(`Regex.new with the pattern {Pattern}`, New, Pattern)

    if type(Object) ~= "table" and type(Object) ~= "userdata" then
        Test:Fail("the result of Regex.new", "a Regex object", Test.Describe(Object))
    end

    return Object
end

function Regex.Match(Test: Types.TestBase, Object: Object, Text: string): Match?
    local Results: { n: number, [number]: unknown } =
        table.pack(Test:Runs(`Regex:Match on {Test.Describe(Text)}`, function(): ...unknown
            return Object:Match(Text)
        end))
    local Item: unknown = Results[1]

    if Item == nil then
        return nil
    elseif type(Item) == "string" then
        return ReadList(Results, 1)
    elseif type(Item) ~= "table" and type(Item) ~= "userdata" then
        Test:Fail("the result of Regex:Match", "the matched text, a match object, or nil", Test.Describe(Item))
    end

    return ReadItem(Item) or ReadByReplace(Test, Object, Text, Item)
end

function Regex.Finds(Test: Types.TestBase, New: New, Pattern: string, Text: string, Want: string): Match
    local What: string = `the match of {Pattern} in {Test.Describe(Text)}`
    local Found: Match = Regex.Match(Test, Regex.Compile(Test, New, Pattern), Text)
        or Test:Fail(What, Test.Describe(Want), "nil, so there was no match")

    Test:Equal(Found.Text, Want, What)

    return Found
end

function Regex.Misses(Test: Types.TestBase, New: New, Pattern: string, Text: string): ()
    local Found: Match? = Regex.Match(Test, Regex.Compile(Test, New, Pattern), Text)

    if Found then
        local What: string = `the match of {Pattern} in {Test.Describe(Text)}`

        Test:Fail(What, "nil, because nothing matches", `a match with the text {Test.Describe(Found.Text)}`)
    end
end

function Regex.FindsAll(Test: Types.TestBase, New: New, Pattern: string, Text: string, Want: { string }): ()
    local Object: Object = Regex.Compile(Test, New, Pattern)
    local List = Test:Type(
        Test:Runs(`Regex:MatchMany on {Test.Describe(Text)}`, function(): { unknown }
            return Object:MatchMany(Text)
        end),
        "table",
        "the result of Regex:MatchMany"
    )

    Test:Equal(#List, #Want, `the number of matches of {Pattern} in {Test.Describe(Text)}`)

    for Position: number, v: string in Want do
        local Found: Match? = ReadItem(List[Position])

        if not Found then
            Test:Note("the items of Regex:MatchMany have no Captures field, so this check counted them only")
            return
        end

        Test:Equal(Found.Text, v, `match {Position} of {Pattern} in {Test.Describe(Text)}`)
    end
end

return Regex
