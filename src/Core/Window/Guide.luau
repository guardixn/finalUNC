local Report = require("@finalUNC/Core/Report")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type View = WindowTypes.View

local Guide = {}

local Colors = Theme.Colors
local Small: number = Theme.Small
local FirstTip: number, FirstLink: number = 11, 20

local Tips: { { Name: string, Text: string } } = {
    {
        Name = "Copy",
        Text = "On a failed check. It copies the problem, the expected value, the error, the fix and a link to the code of the check.",
    },
    {
        Name = "Copy for AI",
        Text = "Copies all failures as one prompt. Paste it into your AI and let it fix your executor.",
    },
    {
        Name = "Share",
        Text = "Copies a link to a web page with your result, or the full report as text.",
    },
    {
        Name = "Run tests",
        Text = "Runs the failed functions, all functions, or every single test with nothing turned off.",
    },
    {
        Name = "Up and Down",
        Text = "Go to the next function while the mouse is over the window.",
    },
}

local function AddLink(View: View, Parent: Instance, Order: number, Name: string, Address: string): ()
    local Row: Frame = Widgets.Box(Parent, {
        LayoutOrder = Order,
        Size = UDim2.new(1, 0, 0, 30),
    })

    Widgets.StackAcross(Row, 12)
    Widgets.Text(Row, "Medium", Small, {
        Text = Name,
        Size = UDim2.fromOffset(60, Small),
    })
    Widgets.Text(Row, "Body", Small, {
        Text = Address,
        TextColor3 = Colors.Muted,
        LayoutOrder = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, Small),
    })
    Widgets.Action(View, Row, 2, "Copy link", false, function(): ()
        View:Copy(function(): string
            return `https://{Address}`
        end, `the {Name} link`)
    end)
end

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

    for Position: number, v in Tips do
        local Row: TextLabel = Widgets.Paragraph(Object, "Body", Small, FirstTip + Position, Colors.Muted)

        Row.Text = v.Text
        Widgets.Pad(Row, 104, 0, 5, 5)
        Widgets.Text(Row, "Medium", Small, {
            Text = v.Name,
            Position = UDim2.fromOffset(-104, 0),
            Size = UDim2.fromOffset(100, Small),
        })
    end

    local Buttons: TextLabel = Widgets.Paragraph(Object, "Strong", Theme.Large, FirstTip, Colors.Text)
    local Note: TextLabel = Widgets.Paragraph(Object, "Body", Small, FirstLink, Colors.Muted)

    Buttons.Text = "Useful buttons"
    Widgets.Pad(Buttons, 0, 0, 14, 6)

    Widgets.Pad(Note, 0, 0, 14, 14)

    for Position: number, v in Report.Links do
        AddLink(View, Object, FirstLink + Position, v.Name, v.Address)
    end

    View.Parts.Guide = {
        Object = Object,
        Note = Note,
    }
end

function Guide.Paint(View: View): ()
    local Parts = View.Parts.Guide
    local Lines: { string } = {
        "The score covers the Standard and Extended functions. Optional functions never change it. Security has its own score",
    }

    for _, v: string in View.Summary and Report.ProofLines(View.Summary) or {} do
        table.insert(Lines, v)
    end

    if View.SavedPath then
        table.insert(Lines, `The full report is saved in workspace/{Widgets.Line(View.SavedPath)}`)
    end

    if Parts then
        Parts.Note.Text = `{table.concat(Lines, ".\n")}.`
    end
end

return Guide
