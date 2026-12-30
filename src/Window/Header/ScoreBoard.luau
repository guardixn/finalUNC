local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

type Fact = {
    Caption: string,
    Value: string,
}

local ScoreBoard = {}

local Colors = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body
local FactCount: number = 6
local CountSeconds: number = 0.7
local FactRoom: { number } = { 0, 0, 0, 1130, 0, 950 }

function ScoreBoard.Build(View: View, Parent: Frame): ()
    local Object: Frame = Objects.Box(Parent, {
        ClipsDescendants = true,
    })

    Layout.StackAcross(Object, 14)

    local Score = {
        Object = Object,
        Value = Objects.Text(Object, "Strong", Theme.Huge, {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 44),
        }),
        Note = Objects.Text(Object, "Body", Small, {
            TextColor3 = Colors.Muted,
            TextYAlignment = Enum.TextYAlignment.Bottom,
            LayoutOrder = 1,
            Size = UDim2.fromOffset(52, 34),
        }),
        Facts = {},
    }

    for Order: number = 1, FactCount do
        local Caption: TextLabel = Objects.Text(Object, "Body", Small, {
            LayoutOrder = Order + 1,
            TextColor3 = Colors.Muted,
            TextYAlignment = Enum.TextYAlignment.Top,
            Size = UDim2.fromOffset(78, 40),
        })

        Score.Facts[Order] = {
            Caption = Caption,
            Value = Objects.Text(Caption, "Strong", Body, {
                TextYAlignment = Enum.TextYAlignment.Bottom,
                Size = UDim2.fromScale(1, 1),
            }),
        }
    end

    View.Parts.Score = Score
end

function ScoreBoard.Arrange(View: View): ()
    local Score, IsWide: boolean = View.Parts.Score, View.Width >= 900

    if not Score then
        return
    end

    Score.Object.Visible = View:Shows("List") and not View.IsCompact

    if View.IsCompact then
        return
    end

    Layout.Place(Score.Object, 20, 40, View.Width - 380, 48)
    Score.Note.Visible = IsWide

    for Order: number, v in Score.Facts do
        v.Caption.Visible = View.Width >= FactRoom[Order]
        v.Caption.Size = UDim2.fromOffset((IsWide and 78 or 62) + (Order == 5 and 18 or 0), 40)
    end
end

local function NewFact(Caption: string, Value: string): Fact
    return {
        Caption = Caption,
        Value = Value,
    }
end

local function ReadFacts(View: View): { Fact }
    local Summary: Types.Summary? = View.Summary

    if not Summary or not View:IsReady() then
        return {
            NewFact("Done", `{View.Done}/{View.Total}`),
            NewFact("Time", string.format("%.1f s", os.clock() - View.Started)),
        }
    end

    return {
        NewFact("Standard", Summary.HasStandard and `{Summary.StandardScore}%` or "-"),
        NewFact("Extended", Summary.HasExtended and `{Summary.ExtendedScore}%` or "-"),
        NewFact("Security", Summary.HasSecurity and `{Summary.SecurityScore}%` or "-"),
        NewFact("Optional", Summary.OptionalFound > 0 and `{Summary.OptionalWorking}/{Summary.OptionalFound}` or "-"),
        NewFact("Checks", `{Summary.ChecksPassed}/{Summary.ChecksRun}`),
        NewFact("Time", string.format("%.1f s", Summary.Seconds)),
    }
end

local function CountUp(View: View, Score: number): number
    local Share: number = (os.clock() - View.Finished) / CountSeconds

    if View.IsStill or Share >= 1 or Share < 0 then
        return Score
    end

    View.IsHeadStale = true

    return math.floor(Score * (1 - (1 - Share) ^ 3) * 10) / 10
end

local function ReadScore(View: View): string
    local Summary: Types.Summary? = View.Summary

    if not Summary or not View:IsReady() then
        return `{math.floor(View.Done / math.max(View.Total, 1) * 100)}%`
    end

    return Summary.HasScore and `{CountUp(View, Summary.Score)}%` or "-"
end

function ScoreBoard.Paint(View: View): ()
    local Parts: WindowTypes.Parts, IsReady: boolean = View.Parts, View:IsReady()
    local Text: string, Facts: { Fact }, Brief: { string } = ReadScore(View), ReadFacts(View), {}

    for _, v: Fact in Facts do
        table.insert(Brief, `{v.Caption} {v.Value}`)
    end

    if not IsReady then
        table.insert(Brief, Strings.Line(View:DescribeTest() or ""))
    end

    if Parts.Bar then
        Parts.Bar.Brief.Text = Text
    end

    if Parts.Progress then
        Parts.Progress.Brief.Text = table.concat(Brief, "    ")
    end

    if not Parts.Score then
        return
    end

    Parts.Score.Value.Text = Text
    Parts.Score.Note.Text = IsReady and "score" or "tested"

    for Order: number, v in Parts.Score.Facts do
        local Fact: Fact = Facts[Order] or NewFact("", "")

        v.Caption.Text, v.Value.Text = Fact.Caption, Fact.Value
    end
end

return ScoreBoard
