local Drawing = require("@finalUNC/Support/Drawing")
local Proof = require("@finalUNC/Support/Proof")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"DrawingImmediate.GetPaint">

local Dot: number = 10
local Shapes: { [string]: (any, Vector2, Color3) -> () } = {
    Line = function(Draw: any, Corner: Vector2, Color: Color3): ()
        local Left: Vector2 = Corner + Vector2.yAxis * (Dot / 2)

        Draw(Left, Left + Vector2.xAxis * Dot, Color, 1, Dot)
    end,
    FilledRectangle = function(Draw: any, Corner: Vector2, Color: Color3): ()
        Draw(Corner, Vector2.one * Dot, Color, 1, 0)
    end,
    FilledTriangle = function(Draw: any, Corner: Vector2, Color: Color3): ()
        Draw(Corner + Vector2.xAxis * (Dot / 2), Corner + Vector2.one * Dot, Corner + Vector2.yAxis * Dot, Color, 1)
    end,
    FilledQuad = function(Draw: any, Corner: Vector2, Color: Color3): ()
        Draw(Corner, Corner + Vector2.xAxis * Dot, Corner + Vector2.one * Dot, Corner + Vector2.yAxis * Dot, Color, 1)
    end,
}

local function Paint(Test: Test, Layer: number, Action: () -> ()): any
    local Painted = Test:Runs(`DrawingImmediate.GetPaint({Layer})`, Test.Target, Layer):Connect(Action)

    Test:Defer(function()
        Painted:Disconnect()
    end)

    return Painted
end

local function AwaitPaint(Test: Test, Rendered: () -> number, HasPainted: () -> boolean): ()
    if not Test:Until(HasPainted, 3) and Rendered() < 3 then
        Test:Skip("Roblox does not draw frames now, so no paint function can run")
    end
end

local function TryDraw(Test: Test, What: string, Draw: () -> ()): ()
    local HasRun: boolean, Success: boolean, Problem: any = false, false, "the paint function did not run"

    Paint(Test, 0, function()
        if not HasRun then
            Success, Problem = pcall(Draw)
            HasRun = true
        end
    end)
    AwaitPaint(Test, Drawing.CountFrames(Test), function()
        return HasRun
    end)

    if not Success then
        Test:Fail(What, "no error inside a paint function", `the error {tostring(Problem)}`)
    end

    Test:True(Success, What)
end

local function FirstOf(Forms: { () -> () }): ()
    local Problem: any = nil

    for _, v: () -> () in Forms do
        local Success: boolean, Reason: any = pcall(v)

        if Success then
            return
        end

        Problem = Problem or Reason
    end

    error(Problem, 0)
end

local function NewCase(Name: string, Order: string, Fix: string, Run: (any, any, string) -> ()): any
    return {
        Name = `{Name} draws inside the function`,
        Level = Name == "Line" and "Core" or "Strict",
        Expect = `DrawingImmediate.{Name}({Order}) raises no error in a paint function`,
        Fix = Fix,
        Run = function(Test: Test)
            local Path: string = `DrawingImmediate.{Name}`

            Run(Test, Test:Type(Test:Has(Path), "function", Path), Path)
        end,
    }
end

local function ShapeCase(Name: string, Order: string, Fix: string, Draw: (any, { Vector2 }, Color3) -> ()): any
    return NewCase(Name, Order, Fix, function(Test: Test, Action: any, Path: string)
        TryDraw(Test, Path, function()
            Draw(Action, { Vector2.zero, Vector2.xAxis, Vector2.one, Vector2.yAxis }, Color3.new(1, 1, 1))
        end)
    end)
end

local function LoadFont(Test: Test): any
    local Success: boolean, Font: any = pcall(Test:Find("DrawFont.Register"), Drawing.Font(), {
        PixelSize = 18,
    })

    return Success and Font or nil
end

local function TextCase(Name: string, Order: string, Fix: string, Draw: (any, any, Color3) -> ()): any
    return NewCase(Name, Order, Fix, function(Test: Test, Action: any, Path: string)
        local Font = LoadFont(Test)

        TryDraw(Test, Path, function()
            FirstOf({
                function()
                    Draw(Action, 0, Color3.new(1, 1, 1))
                end,
                function()
                    Draw(Action, Font, Color3.new(1, 1, 1))
                end,
            })
        end)
    end)
end

local function PaintNumber(
    Test: Test,
    Kinds: { string },
    Number: string,
    GetCorner: any,
    Layer: number,
    Color: Color3
): any
    return Paint(Test, Layer, function()
        for Position: number, Kind: string in Kinds do
            local Digit: string, Draw = string.sub(Number, Position, Position), Test:Has(`DrawingImmediate.{Kind}`)

            Question.DrawDigit(Digit, GetCorner(Position), function(Corner: Vector2)
                Shapes[Kind](Draw, Corner, Color)
            end)
        end
    end)
end

local Definition: Types.Definition = {
    Name = "DrawingImmediate.GetPaint",
    Category = "Drawing",
    Tier = "Extended",
    Purpose = "Gives a signal that fires in each drawn frame, where the DrawingImmediate functions can draw",
    Signature = "DrawingImmediate.GetPaint(ZIndex: number?): RBXScriptSignal",
    Lane = "Drawing",
    Cases = Proof.AfterEach(Question.NeedUserOrNative("no script can see if a shape appears"), {
        {
            Name = "runs the function in each frame",
            Level = "Core",
            Expect = "a connected function runs at least 3 times within 3 seconds, and at least 3 more times in the next 10 frames",
            Fix = "Fire the signal from the render step of each frame, for as long as the connection exists. One fire after Connect draws for one frame only",
            Run = function(Test: Test)
                local Calls: number, Rendered: () -> number = 0, Drawing.CountFrames(Test)

                Paint(Test, 0, function()
                    Calls += 1
                end)
                AwaitPaint(Test, Rendered, function()
                    return Calls >= 3
                end)
                Test:True(Calls >= 3, "at least 3 calls of the paint function")

                local Before: number, Start: number = Calls, Rendered()

                if
                    not Test:Until(function()
                        return Rendered() - Start >= 10
                    end, 3)
                then
                    Test:Skip("Roblox draws too few frames now to count the calls")
                end

                Test:True(Calls - Before >= 3, "at least 3 more calls in the next 10 frames")
            end,
        },
        {
            Name = "Disconnect stops the function",
            Level = "Core",
            Expect = "the function does not run in later frames after Disconnect",
            Fix = "Remove the function from the paint list in Disconnect. If it stays, the shape never leaves the screen",
            Run = function(Test: Test)
                local Calls: number, Rendered: () -> number = 0, Drawing.CountFrames(Test)

                local Painted = Paint(Test, 0, function()
                    Calls += 1
                end)

                AwaitPaint(Test, Rendered, function()
                    return Calls >= 3
                end)
                Test:True(Calls >= 3, "at least 3 calls before Disconnect")

                Painted:Disconnect()
                task.wait()
                task.wait()

                local Before: number, Passed: number = Calls, 0

                Test:Until(function()
                    Passed += 1

                    return Passed > 10
                end, 2)

                Test:Equal(Calls, Before, "the number of calls, 10 frames after Disconnect")
            end,
        },
        {
            Name = "you can see the shapes",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 80,
            Expect = "you read a number that Line, FilledRectangle, FilledTriangle and FilledQuad form. No shape of a lower layer and no shape of a disconnected function covers it",
            Fix = "Draw the shapes of all layers after the frame of the game, the lowest ZIndex first, and forget them when the frame ends",
            Run = function(Test: Test)
                local Kinds: { string } = Values.Shuffle({ "Line", "FilledRectangle", "FilledTriangle", "FilledQuad" })
                local Eights: string, White: Color3 = string.rep("8", #Kinds), Color3.new(1, 1, 1)

                for _, v: string in Kinds do
                    Test:Need(`DrawingImmediate.{v}`)
                end

                local Answer: string?, Number: string = Question.AskNumber(
                    Test,
                    Kinds,
                    function(Number: string, GetCorner: any)
                        local Old = PaintNumber(Test, Kinds, Eights, GetCorner, 9, White)

                        task.wait()
                        task.wait()
                        Old:Disconnect()

                        PaintNumber(Test, Kinds, Number, GetCorner, 5, White)
                        PaintNumber(Test, Kinds, Eights, GetCorner, 2, Color3.new(0, 0, 0))
                    end
                )

                Test:Equal(Answer, Number, "the number that you read on the screen")
                Question.Remember(Test.Target, true)
            end,
        },
        {
            Name = "a lower layer runs first",
            Level = "Strict",
            Expect = "three functions are connected to layers in mixed order. In each frame the function of the lowest layer runs first, so the highest layer is on top",
            Fix = "Keep one signal for each ZIndex and fire them in rising order. A single signal runs the functions in the order of Connect",
            Run = function(Test: Test)
                local Order: { number }, Low: number = {}, Values.RandomNumber(1, 50)

                for _, Layer: number in { Low + 2, Low + 5, Low } do
                    Paint(Test, Layer, function()
                        table.insert(Order, Layer)
                    end)
                end

                AwaitPaint(Test, Drawing.CountFrames(Test), function()
                    return #Order >= 6
                end)

                local Turn: string = `{Low}, {Low + 2}, {Low + 5}`

                Test:Equal(
                    table.concat(Order, ", ", 1, math.min(#Order, 6)),
                    `{Turn}, {Turn}`,
                    "the layers of the first 6 calls"
                )
            end,
        },
        ShapeCase(
            "Line",
            "From, To, Color, Opacity, Thickness",
            "Set the current draw list before you fire the signal, so that Line finds it. Take Color before Opacity",
            function(Line: any, Points: { Vector2 }, White: Color3)
                Line(Points[1], Points[3], White, 1, 1)
            end
        ),
        ShapeCase(
            "Circle",
            "Center, Radius, Color, Opacity, NumSides, Thickness",
            "Take NumSides after Opacity and pass it to AddCircle as num_segments",
            function(Circle: any, Points: { Vector2 }, White: Color3)
                Circle(Points[3], 1, White, 1, 8, 1)
            end
        ),
        ShapeCase(
            "FilledCircle",
            "Center, Radius, Color, then Opacity and NumSides in one of the two orders",
            "Take five arguments. This function has no Thickness, so do not share the argument reader of Circle",
            function(FilledCircle: any, Points: { Vector2 }, White: Color3)
                FirstOf({
                    function()
                        FilledCircle(Points[3], 1, White, 1, 8)
                    end,
                    function()
                        FilledCircle(Points[3], 1, White, 8, 1)
                    end,
                })
            end
        ),
        ShapeCase(
            "Triangle",
            "A, B, C, Color, Opacity, Thickness",
            "Read three points, then Color, Opacity and Thickness, and call AddTriangle",
            function(Triangle: any, Points: { Vector2 }, White: Color3)
                Triangle(Points[1], Points[2], Points[3], White, 1, 1)
            end
        ),
        ShapeCase(
            "FilledTriangle",
            "A, B, C, Color, Opacity",
            "Do not ask for a sixth argument. A filled triangle has no Thickness",
            function(FilledTriangle: any, Points: { Vector2 }, White: Color3)
                FilledTriangle(Points[1], Points[2], Points[3], White, 1)
            end
        ),
        ShapeCase(
            "Rectangle",
            "Position, Size, Color, Opacity, Rounding, Thickness",
            "Add Size to Position before AddRect, because ImGui takes two corners. Rounding comes before Thickness",
            function(Rectangle: any, Points: { Vector2 }, White: Color3)
                Rectangle(Points[1], Points[3], White, 1, 0, 1)
            end
        ),
        ShapeCase(
            "FilledRectangle",
            "Position, Size, Color, Opacity, Rounding",
            "Accept a Rounding of 0 and call AddRectFilled with Position and Position + Size",
            function(FilledRectangle: any, Points: { Vector2 }, White: Color3)
                FilledRectangle(Points[1], Points[3], White, 1, 0)
            end
        ),
        ShapeCase(
            "Quad",
            "A, B, C, D, Color, Opacity, Thickness",
            "Read four points before Color, and join them in this order with AddQuad",
            function(Quad: any, Points: { Vector2 }, White: Color3)
                Quad(Points[1], Points[2], Points[3], Points[4], White, 1, 1)
            end
        ),
        ShapeCase(
            "FilledQuad",
            "A, B, C, D, Color, Opacity",
            "Call AddQuadFilled. If you use two triangles, they are A, B, C and A, C, D",
            function(FilledQuad: any, Points: { Vector2 }, White: Color3)
                FilledQuad(Points[1], Points[2], Points[3], Points[4], White, 1)
            end
        ),
        TextCase(
            "Text",
            "Position, Font, FontSize, Color, Opacity, Text, Center",
            "Take a number or a font object as argument 2, and the text as argument 6",
            function(Text: any, Font: any, White: Color3)
                Text(Vector2.zero, Font, 16, White, 1, Values.RandomName(), false)
            end
        ),
        TextCase(
            "OutlinedText",
            "Position, Font, FontSize, Color, Opacity, OutlineColor, OutlineOpacity, Text, Center",
            "Read OutlineColor and OutlineOpacity before the text. Draw the outline first and the text on top",
            function(OutlinedText: any, Font: any, White: Color3)
                OutlinedText(Vector2.zero, Font, 16, White, 1, Color3.new(), 1, Values.RandomName(), false)
            end
        ),
    }),
}

return Definition
