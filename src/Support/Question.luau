local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

export type Asked = {
    Gui: ScreenGui,
    Stage: Vector2,
    Answer: string?,
}

local Question = {
    None = "None of these",
    HowTo = "Set Prompt = true in shared.finalUNC, then you answer a question about what you see",
}

local AnswerLimit: number, ShortLimit: number = 60, 15
local IsAway: boolean = false
local CodesShown: number = 5
local Symbols: string = "ACDEFHJKMNPRTUVWXY3479"

local Top: number, Width: number, Margin: number = 90, 480, 16
local CaptionHeight: number, TextHeight: number = 22, 54
local Columns: number, ButtonHeight: number, Gap: number = 3, 38, 8
local DotStep: number, DigitWidth: number, DigitHeight: number = 12, 60, 72
local Patterns: { string } = {
    "111101101101111",
    "010110010010111",
    "111001111100111",
    "111001111001111",
    "101101111001001",
    "111100111001111",
    "111100111101111",
    "111001001001001",
    "111101111101111",
    "111101111001111",
}

local Answers: { [unknown]: boolean } = {}

local Parents: { () -> Instance? } = {
    function(): Instance?
        return (Env.Find("gethui"))()
    end,
    function(): Instance?
        return game:GetService("CoreGui")
    end,
    function(): Instance?
        local Player: Player? = game:GetService("Players").LocalPlayer

        return Player and Player:FindFirstChildOfClass("PlayerGui")
    end,
}

function Question.Show(Gui: ScreenGui, IsPrivate: boolean?): boolean
    for Position: number, GetParent: () -> Instance? in Parents do
        if IsPrivate and Position == #Parents then
            return false
        end

        pcall(function(): ()
            Gui.Parent = GetParent()
        end)

        if Gui.Parent then
            return true
        end
    end

    return false
end

function Question.NewCode(): string
    return Values.RandomText(5, Symbols)
end

local function AddLabel(Test: Types.TestBase, Panel: Frame, Text: string, Color: Color3, Y: number, Height: number): ()
    local Theme = require("@finalUNC/Core/Window/Theme")

    Test:Make("TextLabel", {
        Position = UDim2.fromOffset(Margin, Y),
        Size = UDim2.new(1, -Margin * 2, 0, Height),
        BackgroundTransparency = 1,
        FontFace = Theme.Fonts.Medium,
        Text = Text,
        TextColor3 = Color,
        TextSize = Theme.Body,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Parent = Panel,
    })
end

local function AddButton(Test: Types.TestBase, Panel: Frame, Text: string, Position: number, Y: number): TextButton
    local Theme, ButtonWidth: number = require("@finalUNC/Core/Window/Theme"), (Width - Margin * 2 + Gap) / Columns
    local Column: number, Row: number = (Position - 1) % Columns, (Position - 1) // Columns

    local Button = Test:Make("TextButton", {
        Position = UDim2.fromOffset(Margin + Column * ButtonWidth, Y + Row * (ButtonHeight + Gap)),
        Size = UDim2.fromOffset(ButtonWidth - Gap, ButtonHeight),
        BackgroundColor3 = Theme.Colors.Accent,
        BorderSizePixel = 0,
        FontFace = Theme.Fonts.Strong,
        Text = Text,
        TextColor3 = Theme.Colors.Text,
        TextSize = Theme.Body,
    })

    Test:Make("UICorner", {
        CornerRadius = UDim.new(0, 6),
        Parent = Button,
    })
    Button.Parent = Panel

    return Button
end

function Question.Open(Test: Types.TestBase, Text: string, Choices: { string }, StageHeight: number?): Asked
    local Theme, Stage: number = require("@finalUNC/Core/Window/Theme"), StageHeight or 0
    local Camera: Camera? = workspace.CurrentCamera
    local Left: number = math.floor(((Camera and Camera.ViewportSize.X or Width) - Width) / 2)
    local ButtonsAt: number = Margin * 2 + Stage + CaptionHeight + TextHeight
    local Rows: number = math.ceil(#Choices / Columns)

    local Gui = Test:Make("ScreenGui", {
        Name = Test:Random(),
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 2147483647,
    })

    local Panel = Test:Make("Frame", {
        Position = UDim2.fromOffset(Left, Top),
        Size = UDim2.fromOffset(Width, ButtonsAt + Rows * (ButtonHeight + Gap) + Margin - Gap),
        BackgroundColor3 = Theme.Colors.Base,
        BorderSizePixel = 0,
        Active = true,
        Parent = Gui,
    })

    local Asked: Asked = {
        Gui = Gui,
        Stage = Vector2.new(Left + Margin, Top + Margin),
        Answer = nil,
    }

    AddLabel(Test, Panel, "finalUNC has a question for you", Theme.Colors.Muted, Margin + Stage, CaptionHeight)
    AddLabel(Test, Panel, Text, Theme.Colors.Text, Margin + Stage + CaptionHeight, TextHeight)

    for Position: number, v: string in Choices do
        AddButton(Test, Panel, v, Position, ButtonsAt).Activated:Connect(function(): ()
            Asked.Answer = Asked.Answer or v
        end)
    end

    if not Question.Show(Gui) then
        Test:Skip("finalUNC cannot show its question, because gethui, CoreGui and PlayerGui do not accept it")
    end

    return Asked
end

function Question.Wait(Test: Types.TestBase, Asked: Asked, IsDone: (() -> unknown)?): string?
    local Limit: number = IsAway and ShortLimit or AnswerLimit

    IsAway = not Test:Until(function(): unknown
        return Asked.Answer or IsDone and IsDone()
    end, Limit)
    Asked.Gui:Destroy()

    if IsAway then
        Test:Skip(`nobody answered the question within {Limit} seconds`)
    end

    return Asked.Answer
end

function Question.Ask(Test: Types.TestBase, Text: string, Choices: { string }): string?
    return Question.Wait(Test, Question.Open(Test, Text, Choices))
end

function Question.Read(Test: Types.TestBase, Text: string, Code: string, What: string): ()
    local Choices: { string } = { Code }

    for Position: number = 2, CodesShown do
        Choices[Position] = Question.NewCode()
    end

    Choices = Values.Shuffle(Choices)
    Choices[CodesShown + 1] = Question.None

    Test:Equal(Question.Ask(Test, Text, Choices), Code, What)
end

function Question.DrawDigit(Digit: string, Corner: Vector2, DrawDot: (Vector2) -> ()): ()
    local Dots: string = Patterns[(tonumber(Digit) or 0) + 1]

    for Index: number = 0, #Dots - 1 do
        if string.sub(Dots, Index + 1, Index + 1) == "1" then
            DrawDot(Corner + Vector2.new(Index % 3, Index // 3) * DotStep)
        end
    end
end

local function ChangeDigit(Number: string, Position: number): string
    local Digit: number = tonumber(string.sub(Number, Position, Position)) or 0
    local Other: number = (Digit + Values.RandomNumber(1, 9)) % 10

    return `{string.sub(Number, 1, Position - 1)}{Other}{string.sub(Number, Position + 1)}`
end

function Question.AskNumber(
    Test: Types.TestBase,
    Kinds: { string },
    Draw: (string, (number) -> Vector2) -> ()
): (string?, string)
    local Number: string, Choices: { string } = "", {}

    for Position: number in Kinds do
        Number = `{Number}{Values.RandomNumber(Position == 1 and 1 or 0, 9)}`
    end

    for Position: number in Kinds do
        Choices[Position] = ChangeDigit(Number, Position)
    end

    Choices = Values.Shuffle({ Number, table.unpack(Choices) })
    table.insert(Choices, Question.None)

    local Text: string =
        "Which number do you see above this text? Look at each digit, because the other numbers are almost the same."
    local Asked: Asked = Question.Open(Test, Text, Choices, DigitHeight)

    Test:Note(`the digits from left to right are made with {table.concat(Kinds, ", ")}`)
    Draw(Number, function(Position: number): Vector2
        return Asked.Stage + Vector2.new((Position - 1) * DigitWidth, 0)
    end)

    return Question.Wait(Test, Asked), Number
end

function Question.Remember(Function: unknown, WasSeen: boolean): ()
    Answers[Function] = WasSeen
end

function Question.WasSeen(Function: unknown): boolean?
    return Answers[Function]
end

function Question.NeedAnswer(Test: Types.TestBase, Function: unknown, Reason: string): ()
    if not Answers[Function] then
        local HowTo: string = Question.HowTo

        if IsAway then
            HowTo = "A question was on the screen, and nobody answered it. Run this function again and answer it"
        end

        Test.NeedsUser = true
        Test:Skip(`{Reason}. {HowTo}`)
    end
end

function Question.NeedUser(Reason: string): (Test: Types.Test) -> ()
    return function(Test: Types.Test): ()
        Question.NeedAnswer(Test, Test.Target, Reason)
    end
end

return Question
