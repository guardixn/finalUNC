local Report = require("@finalUNC/Core/Report")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type View = WindowTypes.View

local Guide = {}

local Colors = Theme.Colors
local Small: number = Theme.Small

function Guide.Build(View: View, Parent: Frame): ()
    local Object: ScrollingFrame = Widgets.Page(Parent)
    local Title: TextLabel = Widgets.Paragraph(Object, "Strong", Theme.Large, 1, Colors.Text)
    local Text: TextLabel = Widgets.Paragraph(Object, "Body", Theme.Body, 2, Colors.Muted)

    Title.Text = "How to read the results"
    Text.Text = "Select a function to see what it does, which checks failed, and how to fix it."
    Widgets.Pad(Text, 0, 0, 0, 12)

    for Order: number, v: Types.Status in Theme.Statuses do
        local Row: TextLabel = Widgets.Paragraph(Object, "Body", Small, Order + 2, Colors.Muted)

        Row.Text = Theme.Meanings[v]
        Widgets.Pad(Row, 104, 0, 5, 5)
        Widgets.DrawIcon(Widgets.NewIcon(Row), v, -104, 2)
        Widgets.Text(Row, "Medium", Small, {
            Text = v,
            Position = UDim2.fromOffset(-80, 0),
            Size = UDim2.fromOffset(76, Small),
        })
    end

    local Note: TextLabel = Widgets.Paragraph(Object, "Body", Small, 10, Colors.Muted)

    Widgets.Pad(Note, 0, 0, 14, 0)
    View.Parts.Guide = {
        Object = Object,
        Note = Note,
    }
end

function Guide.Paint(View: View): ()
    local Parts = View.Parts.Guide
    local Proof: string = View.Summary and Report.DescribeProof(View.Summary) or ""
    local Saved: string = View.SavedPath and `\nThe full report is saved in workspace/{Widgets.Line(View.SavedPath)}.`
        or ""

    if Proof ~= "" then
        Proof = `\n{Proof}.`
    end

    if Parts then
        Parts.Note.Text =
            `The score covers the Standard and Extended functions. Security has its own score.{Proof}{Saved}`
    end
end

return Guide
