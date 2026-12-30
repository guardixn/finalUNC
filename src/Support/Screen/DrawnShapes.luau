local Drawing = require("@finalUNC/Support/Screen/Drawing")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Object = ExecutorTypes.Drawing

type Layer = {
    ZIndex: number,
    Visible: boolean,
    Color: Color3,
}

local DrawnShapes = {}

local DotSize: number, TextSize: number = 10, 60

local Shapes: { [string]: (Object: Object, Corner: Vector2) -> () } = {
    Line = function(Object: Object, Corner: Vector2): ()
        Object.From = Corner + Vector2.new(0, DotSize / 2)
        Object.To = Corner + Vector2.new(DotSize, DotSize / 2)
        Object.Thickness = DotSize
    end,
    Circle = function(Object: Object, Corner: Vector2): ()
        Object.Position = Corner + Vector2.one * (DotSize / 2)
        Object.Radius = DotSize / 2
        Object.NumSides = 16
        Object.Filled = true
    end,
    Square = function(Object: Object, Corner: Vector2): ()
        Object.Position = Corner
        Object.Size = Vector2.one * DotSize
        Object.Filled = true
    end,
    Quad = function(Object: Object, Corner: Vector2): ()
        Object.PointA = Corner
        Object.PointB = Corner + Vector2.xAxis * DotSize
        Object.PointC = Corner + Vector2.one * DotSize
        Object.PointD = Corner + Vector2.yAxis * DotSize
        Object.Filled = true
    end,
    Triangle = function(Object: Object, Corner: Vector2): ()
        Object.PointA = Corner + Vector2.new(DotSize / 2, 0)
        Object.PointB = Corner + Vector2.one * DotSize
        Object.PointC = Corner + Vector2.yAxis * DotSize
        Object.Filled = true
    end,
    Image = function(Object: Object, Corner: Vector2): ()
        Object.Data = Drawing.Picture()
        Object.Position = Corner
        Object.Size = Vector2.one * DotSize
    end,
}

local function DrawLayer(
    Test: Types.Test,
    Kinds: { string },
    Number: string,
    GetCorner: (Position: number) -> Vector2,
    Layer: Layer
): { Object }
    local Objects: { Object } = {}

    local function Add(Kind: string): Object
        local Object: Object = Drawing.New(Test, Kind)

        Object.ZIndex = Layer.ZIndex
        Object.Visible = Layer.Visible

        if Kind ~= "Image" then
            Object.Color = Layer.Color
        end

        table.insert(Objects, Object)

        return Object
    end

    for Position: number, Kind: string in Kinds do
        local Digit: string, Corner: Vector2 = string.sub(Number, Position, Position), GetCorner(Position)

        if Kind == "Text" then
            local Object: Object = Add(Kind)

            Object.Text = Digit
            Object.Size = TextSize
            Object.Position = Corner
            continue
        end

        Question.DrawDigit(Digit, Corner, function(Dot: Vector2): ()
            Shapes[Kind](Add(Kind), Dot)
        end)
    end

    return Objects
end

function DrawnShapes.Ask(Test: Types.Test, Erase: (Objects: { Object }) -> ()): (string?, string)
    local Kinds: { string } = Values.Shuffle(Drawing.Types)
    local Eights: string, Squares: { string } = string.rep("8", #Kinds), table.create(#Kinds, "Square")
    local White: Color3, Black: Color3 = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

    return Question.AskNumber(Test, Kinds, function(Number: string, GetCorner: (Position: number) -> Vector2): ()
        local Old: { Object } = DrawLayer(Test, Kinds, Eights, GetCorner, {
            ZIndex = 9,
            Visible = true,
            Color = White,
        })

        task.wait()
        task.wait()
        Erase(Old)

        DrawLayer(Test, Kinds, Number, GetCorner, {
            ZIndex = 5,
            Visible = true,
            Color = White,
        })
        DrawLayer(Test, Kinds, Eights, GetCorner, {
            ZIndex = 9,
            Visible = false,
            Color = White,
        })
        DrawLayer(Test, Squares, Eights, GetCorner, {
            ZIndex = 2,
            Visible = true,
            Color = Black,
        })
    end)
end

function DrawnShapes.NeedProof(Test: Types.Test): ()
    local New = Test:Need("Drawing.new")

    if Question.WasSeen(New) == false then
        Test:Skip("Drawing.new draws nothing that you can read. See its own result")
    end

    Question.NeedAnswer(Test, New, "No script can see if Drawing.new draws, so only you can prove it")
end

local function DestroyAll(Objects: { Object }): ()
    for _, v: Object in Objects do
        Drawing.Destroy(v)
    end
end

function DrawnShapes.Check(Test: Types.Test): ()
    local New, IsOwn: boolean = Test:Need("Drawing.new"), Test.Definition.Name == "Drawing.new"
    local WasSeen: boolean? = Question.WasSeen(New)

    if WasSeen == nil or IsOwn and not WasSeen then
        local Answer: string?, Number: string = DrawnShapes.Ask(Test, DestroyAll)

        Question.Remember(New, Answer == Number)

        if IsOwn then
            Test:Equal(Answer, Number, "the number that you read on the screen")
        end
    end

    DrawnShapes.NeedProof(Test)
    Test:True(Question.WasSeen(New), "you read the correct number")
end

function DrawnShapes.NewCase(): Types.Case
    return {
        Name = "you can see the shapes",
        Level = "Core",
        OptIn = "Prompt",
        Timeout = 80,
        Expect = "you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it",
        Fix = "Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list",
        Run = DrawnShapes.Check,
    }
end

return DrawnShapes
