local Drawing = require("@finalUNC/Support/Drawing")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local DrawnShapes = {}

local DotSize: number, TextSize: number = 10, 60

local Shapes: { [string]: (any, Vector2) -> () } = {
    Line = function(Object: any, Corner: Vector2): ()
        Object.From = Corner + Vector2.new(0, DotSize / 2)
        Object.To = Corner + Vector2.new(DotSize, DotSize / 2)
        Object.Thickness = DotSize
    end,
    Circle = function(Object: any, Corner: Vector2): ()
        Object.Position = Corner + Vector2.one * (DotSize / 2)
        Object.Radius = DotSize / 2
        Object.NumSides = 16
        Object.Filled = true
    end,
    Square = function(Object: any, Corner: Vector2): ()
        Object.Position = Corner
        Object.Size = Vector2.one * DotSize
        Object.Filled = true
    end,
    Quad = function(Object: any, Corner: Vector2): ()
        Object.PointA = Corner
        Object.PointB = Corner + Vector2.xAxis * DotSize
        Object.PointC = Corner + Vector2.one * DotSize
        Object.PointD = Corner + Vector2.yAxis * DotSize
        Object.Filled = true
    end,
    Triangle = function(Object: any, Corner: Vector2): ()
        Object.PointA = Corner + Vector2.new(DotSize / 2, 0)
        Object.PointB = Corner + Vector2.one * DotSize
        Object.PointC = Corner + Vector2.yAxis * DotSize
        Object.Filled = true
    end,
    Image = function(Object: any, Corner: Vector2): ()
        Object.Data = Drawing.Picture()
        Object.Position = Corner
        Object.Size = Vector2.one * DotSize
    end,
}

local function DrawLayer(Test: Types.Test, Kinds: { string }, Number: string, GetCorner: any, Layer: any): { any }
    local Objects: { any } = {}

    local function Add(Kind: string): any
        local Object = Drawing.New(Test, Kind)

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
            local Object = Add(Kind)

            Object.Text = Digit
            Object.Size = TextSize
            Object.Position = Corner
            continue
        end

        Question.DrawDigit(Digit, Corner, function(Dot: Vector2)
            Shapes[Kind](Add(Kind), Dot)
        end)
    end

    return Objects
end

function DrawnShapes.Ask(Test: Types.Test, Erase: ({ any }) -> ()): (string?, string)
    local Kinds: { string } = Values.Shuffle(Drawing.Types)
    local White: Color3, Black: Color3 = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
    local Eights: string, Squares: { string } = string.rep("8", #Kinds), table.create(#Kinds, "Square")

    return Question.AskNumber(Test, Kinds, function(Number: string, GetCorner: any)
        local function Add(Text: string, Types: { string }, ZIndex: number, Visible: boolean, Color: Color3): { any }
            return DrawLayer(Test, Types, Text, GetCorner, {
                ZIndex = ZIndex,
                Visible = Visible,
                Color = Color,
            })
        end

        local Old: { any } = Add(Eights, Kinds, 9, true, White)

        task.wait()
        task.wait()
        Erase(Old)

        Add(Number, Kinds, 5, true, White)
        Add(Eights, Kinds, 9, false, White)
        Add(Eights, Squares, 2, true, Black)
    end)
end

function DrawnShapes.NeedProof(Test: Types.Test): ()
    local New = Test:Need("Drawing.new")
    local WasSeen: boolean? = Question.WasSeen(New)

    if WasSeen == false then
        Test:Skip("Drawing.new draws nothing that you can read. See its own result")
    elseif not WasSeen and not Question.IsNative(Test, New) then
        Test:Skip(`Drawing.new is a Luau function here, and no script can see if it draws. {Question.HowTo}`)
    end
end

local function DestroyAll(Objects: { any }): ()
    for _, v: any in Objects do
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

function DrawnShapes.NewCase(): any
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
