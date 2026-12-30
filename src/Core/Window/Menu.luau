local Theme = require("@finalUNC/Core/Window/Theme")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type View = WindowTypes.View

type Entry = {
    Title: string,
    Text: string,
    Action: (View) -> (),
}

local Menu = {}

local Colors = Theme.Colors
local Width: number, Edge: number = 372, 6
local ShortHeight: number, TallHeight: number = 54, 90

local Entries: { Entry } = {
    {
        Title = "Failed functions",
        Text = "",
        Action = function(View: View): ()
            View:RunFailures()
        end,
    },
    {
        Title = "All functions",
        Text = "The same settings as your first run.",
        Action = function(View: View): ()
            View:Rerun(View.Settings.Records, "Usual")
        end,
    },
    {
        Title = "Every single test",
        Text = "No setting skips a check. A weak executor can crash, some checks ask you a question, and the last ones rejoin the game.",
        Action = function(View: View): ()
            View:Rerun(View.Settings.Records, "Everything")
        end,
    },
}

local function HeightOf(Entry: Entry): number
    return #Entry.Text > 60 and TallHeight or ShortHeight
end

function Menu.Close(View: View): ()
    if View.Parts.Menu then
        View.Parts.Menu.Object.Visible, View.Parts.Menu.Cover.Visible = false, false
    end
end

function Menu.Build(View: View): ()
    local Cover: TextButton = Widgets.Button(View, View.Root, {
        Name = "Menu cover",
        Size = UDim2.fromScale(1, 1),
        Selectable = false,
        ZIndex = 7,
        Visible = false,
    }, function(): ()
        Menu.Close(View)
    end)
    local Object: Frame = Widgets.Box(View.Root, {
        BackgroundColor3 = Colors.Raise,
        ZIndex = 8,
        Visible = false,
    })
    local Texts: { TextLabel }, Top: number = {}, Edge

    Widgets.Round(Object, 8)
    Widgets.Outline(Object, Colors.Scroll, 1)

    for Order: number, v: Entry in Entries do
        local Item: TextButton = Widgets.Button(View, Object, {
            Name = v.Title,
            BackgroundColor3 = Colors.Raise,
            Position = UDim2.fromOffset(Edge, Top),
            Size = UDim2.new(1, -Edge * 2, 0, HeightOf(v)),
        }, function(): ()
            Menu.Close(View)
            v.Action(View)
        end)

        Widgets.Round(Item, 6)
        Widgets.Hover(View, Item, Colors.Raise, Colors.Border)
        Widgets.Text(Item, "Medium", Theme.Body, {
            Text = v.Title,
            Position = UDim2.fromOffset(10, 8),
            Size = UDim2.new(1, -20, 0, 20),
        })
        Texts[Order] = Widgets.Text(Item, "Body", Theme.Small, {
            Text = v.Text,
            TextColor3 = Colors.Muted,
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
            Position = UDim2.fromOffset(10, 29),
            Size = UDim2.new(1, -20, 1, -33),
        })
        Top += HeightOf(v)
    end

    View.Parts.Menu = {
        Object = Object,
        Cover = Cover,
        Texts = Texts,
        Height = Top + Edge,
    }
end

function Menu.Toggle(View: View): ()
    local Parts, Actions = View.Parts.Menu, View.Parts.Actions

    if not Parts or not Actions or Parts.Object.Visible then
        Menu.Close(View)
        return
    end

    local Place: UDim2, Size: UDim2 = Actions.Object.Position, Actions.Object.Size
    local Count: number = #View.Catalog:Failures()
    local Wide: number = math.min(Width, View.Width - 16)
    local Left: number = math.max(Place.X.Offset + Size.X.Offset - Wide, 8)
    local Top: number = Place.Y.Offset + Size.Y.Offset + 6

    Parts.Texts[1].Text = Count == 0 and "No function failed." or `Only the {Count} that failed or are missing.`
    Parts.Cover.Visible, Parts.Object.Visible = true, true
    Widgets.Place(Parts.Object, Left, Top - 8, Wide, Parts.Height)
    View:Animate(Parts.Object, 0.14, {
        Position = UDim2.fromOffset(Left, Top),
    })
end

return Menu
