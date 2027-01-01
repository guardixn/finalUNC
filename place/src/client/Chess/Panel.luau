--!strict
local Players: Players = game:GetService("Players")

local Hint = require(script.Parent.Parent.Core.Hint)
local Make = require(script.Parent.Parent.Core.Make)

export type Panel = {
    Hint: Hint.Hint,
    Choice: Frame,
    Choose: ((Letter: string) -> ())?,
    Sign: TextLabel
}

local ReadDistance: number = 22
local Names: {{string}} = {{"Q", "Queen"}, {"R", "Rook"}, {"B", "Bishop"}, {"N", "Knight"}}

local Panel = {}

local function AddSign(Field: BasePart): TextLabel
    local Gui: BillboardGui = Make(Instance.new("BillboardGui"), nil, {
        Name = "ChessSign",
        Adornee = Field,
        Size = UDim2.new(5.4, 0, 0.62, 0),
        StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0),
        MaxDistance = ReadDistance,
        LightInfluence = 0,
        ResetOnSpawn = false
    })
    local Label: TextLabel = Hint.Text(Gui, {
        AutomaticSize = Enum.AutomaticSize.None,
        Size = UDim2.fromScale(1, 1),
        TextScaled = true,
        TextStrokeTransparency = 0.5,
        Text = ""
    })
    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

    return Label
end

function Panel.New(Field: BasePart, Look: () -> ()): Panel
    local Self: Panel = {} :: any
    Self.Hint = Hint.New("Chess", "Look around", Look)
    Self.Sign = AddSign(Field)
    Self.Choice = Make(Instance.new("Frame"), Self.Hint.Bar, {
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        LayoutOrder = 5,
        Visible = false
    })
    Make(Instance.new("UIListLayout"), Self.Choice, {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 6)
    })
    for _, v: {string} in Names do
        local Button: TextButton = Hint.Text(Self.Choice, {Text = v[2]}, "TextButton")
        Button.Activated:Connect(function()
            local Choose: ((Letter: string) -> ())? = Self.Choose
            Panel.Ask(Self, nil)
            if Choose then
                Choose(v[1])
            end
        end)
    end

    return Self
end

-- Asks which piece the pawn becomes. nil closes the question
function Panel.Ask(Self: Panel, Choose: ((Letter: string) -> ())?): ()
    Self.Choose = Choose
    Self.Choice.Visible = Choose ~= nil
end

return Panel
