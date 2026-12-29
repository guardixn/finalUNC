--!strict
local News = require(script.Parent.News)

type Block = {
    Show: string,
    Place: number,
    Shots: {News.Shot}
}
export type Slot = {
    Shot: News.Shot,
    Start: number
}
export type Cycle = {
    Slots: {Slot},
    Length: number
}

local BlocksPerBreak: number = 5
local Step: number = 7919

local Program = {}

local function Shuffle<Item>(List: {Item}, Dice: Random): {Item}
    local Copy: {Item} = table.clone(List)
    for Index = #Copy, 2, -1 do
        local Other: number = Dice:NextInteger(1, Index)
        Copy[Index], Copy[Other] = Copy[Other], Copy[Index]
    end

    return Copy
end

local function GetBlocks(Dice: Random): {Block}
    local Blocks: {Block}, Names: {string} = {}, {}
    for Name: string in News.Shows do
        table.insert(Names, Name)
    end

    table.sort(Names)
    for _, Name: string in Names do
        local Show: News.Show = News.Shows[Name]
        local Shots: {News.Shot} = Show.InOrder and Show.Shots or Shuffle(Show.Shots, Dice)
        local Count: number = math.ceil(#Shots / Show.Block)
        for Index = 1, Count do
            local First: number = (Index - 1) * Show.Block + 1
            table.insert(Blocks, {
                Show = Name,
                Place = (Index - 1 + Dice:NextNumber(0.15, 0.85)) / Count,
                Shots = table.move(Shots, First, math.min(First + Show.Block - 1, #Shots), 1, {})
            })
        end
    end

    return Blocks
end

local function Spread(Blocks: {Block}): ()
    table.sort(Blocks, function(a: Block, b: Block)
        return a.Place < b.Place
    end)

    for Index: number, v: Block in Blocks do
        if v.Show == "News" then
            table.insert(Blocks, 1, table.remove(Blocks, Index) :: Block)
            break
        end
    end

    for Index = 2, #Blocks do
        local Other: number = Index
        while Blocks[Other] and Blocks[Other].Show == Blocks[Index - 1].Show do
            Other += 1
        end

        if Other > Index and Blocks[Other] then
            table.insert(Blocks, Index, table.remove(Blocks, Other) :: Block)
        end
    end
end

function Program.New(Seed: number, Number: number): Cycle
    local Dice: Random = Random.new(Seed + Number * Step)
    local Blocks: {Block}, Breaks: {News.Shot} = GetBlocks(Dice), Shuffle(News.Breaks, Dice)
    local Cycle: Cycle = {Slots = {}, Length = 0}

    local function Add(Shot: News.Shot): ()
        table.insert(Cycle.Slots, {Shot = Shot, Start = Cycle.Length})
        Cycle.Length += Shot.Length
    end

    Spread(Blocks)
    for Index: number, v: Block in Blocks do
        Add(News.Openings[v.Show])
        for _, Shot: News.Shot in v.Shots do
            Add(Shot)
        end

        if Index % BlocksPerBreak == 0 then
            Add(Breaks[(Index // BlocksPerBreak - 1) % #Breaks + 1])
        end
    end

    return Cycle
end

function Program.Find(Cycle: Cycle, Time: number): number
    local Low: number, High: number = 1, #Cycle.Slots
    while Low < High do
        local Middle: number = math.ceil((Low + High) / 2)
        if Cycle.Slots[Middle].Start <= Time then
            Low = Middle
        else
            High = Middle - 1
        end
    end

    return Low
end

return Program