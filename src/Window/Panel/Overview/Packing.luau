local Strings = require("@finalUNC/Window/Widgets/Strings")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Group = WindowTypes.Group
type Place = WindowTypes.Place
type View = WindowTypes.View

export type Card = {
    Group: Group,
    Records: { Types.Record },
    NameSpan: number,
    Span: number,
    Lanes: number,
    X: number,
    Y: number,
    Width: number,
    Height: number,
}
local Edge: number, Gap: number, Inset: number = 12, 8, 8
local CardHead: number, CardFoot: number = 46, 8
local RowExtra: number = 22

local Packing = {}

function Packing.Collect(View: View, Section: WindowTypes.Section, ColumnWidth: number, Columns: number): { Card }
    local Cards: { Card } = {}

    for _, Group: Group in Section.Groups do
        local Records: { Types.Record }, Longest: number = {}, 0

        for _, v: Types.Record in Group.Sorted do
            if View:Matches(v) then
                Longest = math.max(Longest, Strings.Measure(v.Name))
                table.insert(Records, v)
            end
        end

        if #Records > 0 then
            table.insert(Cards, {
                Group = Group,
                Records = Records,
                NameSpan = math.clamp(math.ceil((Longest + RowExtra + Inset + Gap) / (ColumnWidth + Gap)), 1, Columns),
                Span = 1,
                Lanes = 1,
                X = 0,
                Y = 0,
                Width = 0,
                Height = 0,
            })
        end
    end

    return Cards
end

local function StackCards(Cards: { Card }, Columns: number, ColumnWidth: number, RowHeight: number): number
    local Bottoms: { number } = table.create(Columns, 0)

    for _, v: Card in Cards do
        local Column: number, Top: number = 1, math.huge

        for First: number = 1, Columns - v.Span + 1 do
            local Lowest: number = math.max(table.unpack(Bottoms, First, First + v.Span - 1))

            if Lowest < Top then
                Column, Top = First, Lowest
            end
        end

        v.X, v.Y = Edge + (Column - 1) * (ColumnWidth + Gap), Top
        v.Width = v.Span * (ColumnWidth + Gap) - Gap
        v.Height = CardHead + math.ceil(#v.Records / v.Lanes) * RowHeight + CardFoot

        for Position: number = Column, Column + v.Span - 1 do
            Bottoms[Position] = Top + v.Height + Gap
        end
    end

    return math.max(table.unpack(Bottoms))
end

function Packing.Pack(Cards: { Card }, Columns: number, ColumnWidth: number, RowHeight: number): number
    local BySize: { Card } = { table.unpack(Cards) }
    local Best: number, BestHeight: number = 0, math.huge

    local function Try(Wide: number): number
        for Index: number, v: Card in BySize do
            v.Lanes = Index <= Wide and v.NameSpan * 2 <= Columns and 2 or 1
            v.Span = v.NameSpan * v.Lanes
        end

        return StackCards(Cards, Columns, ColumnWidth, RowHeight)
    end

    table.sort(BySize, function(a: Card, b: Card): boolean
        return #a.Records > #b.Records
    end)

    for Wide: number = 0, #Cards do
        local Height: number = Try(Wide)

        if Height < BestHeight then
            Best, BestHeight = Wide, Height
        end
    end

    return Try(Best)
end

function Packing.AddRows(Rows: { Place }, Card: Card, RowHeight: number): ()
    local Width: number = math.floor((Card.Width - Inset - (Card.Lanes - 1) * Gap) / Card.Lanes)
    local Count: number = math.ceil(#Card.Records / Card.Lanes)

    for Index: number, v: Types.Record in Card.Records do
        table.insert(Rows, {
            Record = v,
            X = Card.X + Inset + math.floor((Index - 1) / Count) * (Width + Gap),
            Y = Card.Y + CardHead + (Index - 1) % Count * RowHeight,
            Width = Width,
            Height = RowHeight,
        })
    end
end

return Packing
