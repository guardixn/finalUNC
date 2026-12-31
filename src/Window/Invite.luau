local Frame = require("@finalUNC/Window/Frame")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Links = require("@finalUNC/Report/Links")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Mounting = require("@finalUNC/Window/Mounting")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Safe = require("@finalUNC/Shared/Safe")
local Teleport = require("@finalUNC/Support/Client/Teleport")
local Theme = require("@finalUNC/Window/Theme")

type Answer = "Join" | "Stay" | "Copy"

type Card = {
    Gui: ScreenGui,
    Root: Frame,
    Title: TextLabel,
    Text: TextLabel,
    Address: TextBox,
    Buttons: { [Answer]: TextButton },
    Answer: Answer?,
}

local Invite = {}

local Colors = Theme.Colors
local Width: number, Seconds: number = 420, 20
local Question: string = "Do you want to test in the official game?"
local Reason: string = "Other games don't have everything that the checks need, so some of them get skipped here."
local Refused: string = "your executor cannot teleport buddy."

function Invite.IsNeeded(): boolean
    return game.PlaceId ~= Links.Lobby.PlaceId and not Lobby.Exists() and shared.finalUNCStays ~= game.JobId
end

local function AddButton(Card: Card, Parent: Frame, Name: Answer, Order: number, IsPrimary: boolean): ()
    local Button: TextButton = Objects.Write(Instance.new("TextButton"), Parent, "Medium", Theme.Small, {
        Name = Name,
        LayoutOrder = Order,
        BackgroundColor3 = IsPrimary and Colors.Accent or Colors.Raise,
        TextXAlignment = Enum.TextXAlignment.Center,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 34),
    })

    Layout.Round(Button, 6)
    Layout.Pad(Button, 14, 14, 0, 0)
    Button.Activated:Connect(function(): ()
        Card.Answer = Name
    end)
    Card.Buttons[Name] = Button
end

local function NewCard(): Card
    local Gui: ScreenGui, Root: Frame = Frame.NewRoot()

    Objects.Make(Root, Gui, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(Width, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    })
    Layout.Pad(Root, 20, 20, 18, 18)
    Layout.StackDown(Root, 8)

    local Card: Card = {
        Gui = Gui,
        Root = Root,
        Title = Objects.Paragraph(Root, "Strong", Theme.Large, 1, Colors.Text),
        Text = Objects.Paragraph(Root, "Body", Theme.Body, 2, Colors.Muted),
        Address = Objects.Write(Instance.new("TextBox"), Root, "Code", Theme.Small, {
            LayoutOrder = 3,
            Text = (string.gsub(Links.Lobby.Address, "^https://www%.", "")),
            BackgroundColor3 = Colors.Card,
            ClearTextOnFocus = false,
            TextEditable = false,
            Size = UDim2.new(1, 0, 0, 34),
            Visible = false,
        }),
        Buttons = {},
        Answer = nil,
    }
    local Row: Frame = Objects.Box(Root, {
        LayoutOrder = 4,
        Size = UDim2.new(1, 0, 0, 38),
    })

    Layout.Round(Card.Address, 6)
    Layout.Pad(Card.Address, 12, 12, 0, 0)
    Layout.StackAcross(Row, 8)
    Layout.Pad(Row, 0, 0, 4, 0)
    AddButton(Card, Row, "Join", 1, true)
    AddButton(Card, Row, "Copy", 2, true)
    AddButton(Card, Row, "Stay", 3, false)

    Card.Title.Text, Card.Text.Text = Question, Reason
    Card.Buttons.Join.Text, Card.Buttons.Copy.Text = "Join the game", "Copy the link"
    Card.Buttons.Copy.Visible = false

    return Card
end

local function Wait(Card: Card, Limit: number): Answer
    local Started: number = os.clock()

    Card.Answer = nil

    while not Card.Answer and os.clock() - Started < Limit and Card.Gui:IsDescendantOf(game) do
        local Left: number = math.ceil(Limit - (os.clock() - Started))

        Card.Buttons.Stay.Text = Limit == math.huge and "Test here" or `Test here ({Left})`
        task.wait()
    end

    return Card.Answer or "Stay"
end

local function ShowRefusal(Card: Card, Copy: (Text: string) -> boolean): ()
    local function CopyLink(): ()
        local Success: boolean, IsCopied: boolean = pcall(Copy, Links.Lobby.Address)

        Card.Text.Text = Success
                and IsCopied
                and "The link to the game is on your clipboard. Paste it into your browser:"
            or "Open the game in your browser:"
    end

    Card.Title.Text = Refused
    Card.Address.Visible = true
    Card.Buttons.Join.Visible, Card.Buttons.Copy.Visible, Card.Buttons.Stay.Visible = false, true, true
    CopyLink()

    while Wait(Card, math.huge) == "Copy" do
        CopyLink()
    end
end

local function Ask(Card: Card, Copy: (Text: string) -> boolean): ()
    if Wait(Card, Seconds) ~= "Join" then
        return
    end

    Card.Title.Text, Card.Text.Text = "Joining the game", "This takes a few seconds."
    Card.Buttons.Join.Visible, Card.Buttons.Stay.Visible = false, false
    Teleport.Go(Links.Lobby.PlaceId, nil)
    ShowRefusal(Card, Copy)
end

-- Comes back when the user wants to test here. When the user joins the lobby, the game closes and nothing comes back
function Invite.Show(Copy: (Text: string) -> boolean): ()
    local Card: Card? = nil
    local Success: boolean, Problem: unknown = Safe.Try(function(): ()
        local New: Card = NewCard()

        Card = New

        if Mounting.Attach(New.Gui, Mounting.Find()) then
            New.Root.Size = UDim2.fromOffset(math.min(Width, New.Gui.AbsoluteSize.X - 32), 0)
            Ask(New, Copy)
        end
    end)

    shared.finalUNCStays = game.JobId

    if Card then
        pcall(function(): ()
            (Card :: Card).Gui:Destroy()
        end)
    end

    if not Success then
        warn(`finalUNC could not ask if you want to join its game: {tostring(Problem)}`)
    end
end

return Invite
