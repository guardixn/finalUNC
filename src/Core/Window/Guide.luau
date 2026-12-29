local Report: {[string]: any} = Import("Core/Report")
local Theme: {[string]: any} = Import("Core/Window/Theme")
local Widgets: {[string]: any} = Import("Core/Window/Widgets")

local Guide: {[string]: any} = {}

local Colors: {[string]: Color3} = Theme.Colors
local Small: number = Theme.Small

function Guide.Build(View: any): ()
    local Page: any = Widgets.Page(View.Parts.Panel)
    local Title: any = Widgets.Paragraph(Page, "Strong", Theme.Large, 1, Colors.Text)
    local Text: any = Widgets.Paragraph(Page, "Body", Theme.Body, 2, Colors.Muted)

    View.Parts.Guide = Page
    Title.Text = "How to read the results"
    Text.Text = "Select a function to see what it does, which checks failed, and how to fix it."
    Widgets.Pad(Text, 0, 0, 0, 12)

    for Order: number, v: string in Theme.Statuses do
        local Row: any = Widgets.Paragraph(Page, "Body", Small, Order + 2, Colors.Muted)

        Row.Text = Theme.Meanings[v]
        Widgets.Pad(Row, 104, 0, 5, 5)
        Widgets.DrawIcon(Widgets.NewIcon(Row), v, -104, 2)
        Widgets.Text(Row, "Medium", Small, {
            Text = v,
            Position = UDim2.fromOffset(-80, 0),
            Size = UDim2.fromOffset(76, Small)
        })
    end

    View.Parts.GuideNote = Widgets.Paragraph(Page, "Body", Small, 10, Colors.Muted)
    Widgets.Pad(View.Parts.GuideNote, 0, 0, 14, 0)
end

function Guide.Paint(View: any): ()
    local Proof: string = View.Summary and Report.DescribeProof(View.Summary) or ""
    local Saved: string = View.SavedPath and `\nThe full report is saved in workspace/{Widgets.Line(View.SavedPath)}.` or ""

    if Proof ~= "" then
        Proof = `\n{Proof}.`
    end

    View.Parts.GuideNote.Text = `The score covers the Standard and Extended functions. Security has its own score.{Proof}{Saved}`
end

return Guide