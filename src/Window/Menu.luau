local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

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

local Run: { Entry } = {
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

local Share: { Entry } = {
    {
        Title = "Result link",
        Text = "A web page with your result. Post it anywhere.",
        Action = function(View: View): ()
            View:CopyLink()
        end,
    },
    {
        Title = "Full report",
        Text = "Every check as text, with the reasons and the fixes.",
        Action = function(View: View): ()
            View:Copy(View.Settings.FullText, "the full report")
        end,
    },
}

local function HeightOf(Entry: Entry): number
    return #Entry.Text > 60 and TallHeight or ShortHeight
end

function Menu.Close(View: View): ()
    if View.Parts.Menus then
        View.Parts.Menus.Cover.Visible = false
        View.Parts.Menus.Run.Object.Visible = false
        View.Parts.Menus.Share.Object.Visible = false
    end
end

local function NewMenu(View: View, Entries: { Entry }): WindowTypes.Menu
    local Object: Frame = Objects.Box(View.Root, {
        BackgroundColor3 = Colors.Raise,
        ZIndex = 8,
        Visible = false,
    })
    local Texts: { TextLabel }, Top: number = {}, Edge

    Layout.Round(Object, 8)
    Layout.Outline(Object, Colors.Scroll, 1)

    for Order: number, v: Entry in Entries do
        local Item: TextButton = Buttons.New(View, Object, {
            Name = v.Title,
            BackgroundColor3 = Colors.Raise,
            Position = UDim2.fromOffset(Edge, Top),
            Size = UDim2.new(1, -Edge * 2, 0, HeightOf(v)),
        }, function(): ()
            Menu.Close(View)
            v.Action(View)
        end)

        Layout.Round(Item, 6)
        Buttons.Hover(View, Item, Colors.Raise, Colors.Border)
        Objects.Text(Item, "Medium", Theme.Body, {
            Text = v.Title,
            Position = UDim2.fromOffset(10, 8),
            Size = UDim2.new(1, -20, 0, 20),
        })
        Texts[Order] = Objects.Text(Item, "Body", Theme.Small, {
            Text = v.Text,
            TextColor3 = Colors.Muted,
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
            Position = UDim2.fromOffset(10, 29),
            Size = UDim2.new(1, -20, 1, -33),
        })
        Top += HeightOf(v)
    end

    return {
        Object = Object,
        Texts = Texts,
        Height = Top + Edge,
    }
end

function Menu.Build(View: View): ()
    View.Parts.Menus = {
        Cover = Buttons.New(View, View.Root, {
            Name = "Menu cover",
            Size = UDim2.fromScale(1, 1),
            Selectable = false,
            ZIndex = 7,
            Visible = false,
        }, function(): ()
            Menu.Close(View)
        end),
        Run = NewMenu(View, Run),
        Share = NewMenu(View, Share),
    }
end

function Menu.Toggle(View: View, Name: "Run" | "Share"): ()
    local Menus, Actions = View.Parts.Menus, View.Parts.Actions

    if not Menus or not Actions then
        return
    end

    local Current: WindowTypes.Menu = Name == "Share" and Menus.Share or Menus.Run
    local WasOpen: boolean = Current.Object.Visible

    Menu.Close(View)

    if WasOpen then
        return
    end

    local Place: UDim2, Size: UDim2 = Actions.Object.Position, Actions.Object.Size
    local Count: number = #View.Catalog:Failures()
    local Wide: number = math.min(Width, View.Width - 16)
    local Left: number = math.max(Place.X.Offset + Size.X.Offset - Wide, 8)
    local Top: number = Place.Y.Offset + Size.Y.Offset + 6

    Menus.Run.Texts[1].Text = Count == 0 and "No function failed." or `Only the {Count} that failed or are missing.`
    Menus.Cover.Visible, Current.Object.Visible = true, true
    Layout.Place(Current.Object, Left, Top - 8, Wide, Current.Height)
    View:Animate(Current.Object, 0.14, {
        Position = UDim2.fromOffset(Left, Top),
    })
end

return Menu
