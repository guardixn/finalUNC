local Drawing = require("@finalUNC/Support/Screen/Drawing")
local DrawnShapes = require("@finalUNC/Support/Screen/DrawnShapes")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"cleardrawcache">
type Objects = { [string]: ExecutorTypes.Drawing }

local Visible: { string } = { "Line", "Square", "Circle", "Quad" }

local function MakeAll(Test: Test, Kinds: { string }): Objects
    local Objects: Objects = {}

    for _, Kind: string in Kinds do
        Objects[Kind] = Drawing.New(Test, Kind)
    end

    return Objects
end

local function AreGone(Test: Test, Objects: Objects): boolean
    return Test:Until(function(): boolean
        for _, v: ExecutorTypes.Drawing in Objects do
            if v.__OBJECT_EXISTS ~= false then
                return false
            end
        end

        return true
    end, 1)
end

local Definition: Types.Definition = {
    Name = "cleardrawcache",
    Category = "Drawing",
    Tier = "Standard",
    Aliases = { "Drawing.clear", "Drawing.Clear", "clear_draw_cache", "cleardrawingcache", "clear_drawing_cache" },
    Purpose = "Destroys every object that Drawing.new made",
    Signature = "cleardrawcache(): ()",
    Lane = "Drawing",
    Cases = Proof.AfterEach(DrawnShapes.NeedProof, {
        {
            Name = "destroys hidden and visible objects",
            Level = "Core",
            Expect = "__OBJECT_EXISTS is false within one second for a hidden object of each type and for a visible Line, Square, Circle and Quad",
            Fix = "Take the lock of the render thread, mark each state in the list as destroyed, then empty the list. The handles must read this mark, not a flag of their own",
            Run = function(Test: Test)
                local Hidden: Objects, Shown: Objects = MakeAll(Test, Drawing.Types), MakeAll(Test, Visible)

                Shown.Line.To = Vector2.new(1, 1)
                Shown.Square.Size = Vector2.new(1, 1)
                Shown.Circle.Radius = 1
                Shown.Quad.PointC = Vector2.new(1, 1)

                for _, v: ExecutorTypes.Drawing in Shown do
                    v.Visible = true
                end

                task.wait()
                Test:Runs("cleardrawcache", Test.Target)
                Test:Note("the drawings of your other scripts are gone too. Run those scripts again to get them back")
                AreGone(Test, Hidden)
                AreGone(Test, Shown)

                for Kind: string, Object: ExecutorTypes.Drawing in Hidden do
                    Drawing.Exists(Test, Object, false, `a hidden {Kind} after cleardrawcache`)
                end

                for Kind: string, Object: ExecutorTypes.Drawing in Shown do
                    Drawing.Exists(Test, Object, false, `a visible {Kind} after cleardrawcache`)
                end
            end,
        },
        {
            Name = "the shapes leave the screen",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 160,
            Expect = "you read a number that was drawn after the call. The old shapes at the same place do not cover it",
            Fix = "Empty the list that the renderer reads. If only the handles get the destroyed mark, the shapes stay on the screen until the game ends",
            Run = function(Test: Test)
                DrawnShapes.Check(Test)

                local Answer: string?, Number: string = DrawnShapes.Ask(Test, function()
                    Test:Runs("cleardrawcache", Test.Target)
                end)

                Test:Equal(Answer, Number, "the number that you read after cleardrawcache")
            end,
        },
        {
            Name = "Drawing.new works after it",
            Level = "Core",
            Expect = "a Line that is made after the call exists in the next frame and keeps its Thickness",
            Fix = "Empty the list but keep the renderer. If you release the renderer or run the clear later, new objects are lost too",
            Run = function(Test: Test)
                local Old: Objects = MakeAll(Test, { "Line" })

                Test.Target()
                AreGone(Test, Old)
                Drawing.Exists(Test, Old.Line, false, "the old Line")

                local Object = Drawing.New(Test, "Line")

                Object.Thickness = 3
                task.wait()

                Drawing.Exists(Test, Object, true, "the new Line in the next frame")
                Test:Equal(Object.Thickness, 3, "Thickness of the new Line")
            end,
        },
        {
            Name = "old handles stay dead",
            Level = "Strict",
            Expect = "a cleared Line still has __OBJECT_EXISTS false after 20 new Lines are made",
            Fix = "Do not start the object numbers at 0 again after the clear. An old handle with number 0 then controls the first new object",
            Run = function(Test: Test)
                local Old: Objects = MakeAll(Test, { "Line" })

                Test.Target()
                AreGone(Test, Old)

                for _ = 1, 20 do
                    Drawing.New(Test, "Line")
                end

                Drawing.Exists(Test, Old.Line, false, "the cleared Line")
            end,
        },
        {
            Name = "a second call does nothing",
            Level = "Strict",
            Expect = "cleardrawcache raises no error when there is no object, and returns nothing",
            Fix = "Check for an empty list. Set each texture and font pointer to null after you release it, so the second call does not release it again",
            Run = function(Test: Test)
                Drawing.New(Test, "Text")
                Test:Runs("the first call", Test.Target)
                task.wait()

                Test:Equal(Test:Runs("the second call", Test.Target), nil, "the return value of the second call")
            end,
        },
        DrawnShapes.NewCase(),
    }),
}

return Definition
