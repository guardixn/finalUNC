local Drawing = require("@finalUNC/Support/Screen/Drawing")
local DrawnShapes = require("@finalUNC/Support/Screen/DrawnShapes")
local Env = require("@finalUNC/Shared/Env")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"setrenderproperty">

local function RoundTrip(Kind: string): (Test: Types.Test) -> ()
    return function(Test: Types.Test): ()
        Drawing.RoundTrip(Test, Kind, Test.Target, Env.Index)
    end
end

local Definition: Types.Definition = {
    Name = "setrenderproperty",
    Category = "Drawing",
    Tier = "Standard",
    Aliases = { "set_render_property" },
    Purpose = "Writes a property of a drawing object by its name",
    Signature = "setrenderproperty(Object: Drawing, Property: string, Value: any): ()",
    Lane = "Drawing",
    Cases = Proof.AfterEach(DrawnShapes.NeedProof, {
        {
            Name = "writes each property of a Line",
            Level = "Core",
            Expect = "From, To and Thickness and the shared properties of a Line give back what was written",
            Fix = "Send the name and the value to the same C function as __newindex. Do not write to a second table that the renderer never reads",
            Run = RoundTrip("Line"),
        },
        {
            Name = "writes each property of a Text",
            Level = "Core",
            Expect = "Text, Font, Size, Position, Center, Outline and OutlineColor and the shared properties of a Text give back what was written",
            Fix = "Choose the reader by the property: luaL_checklstring for Text, luaL_checknumber for Font and Size, luaL_checkboolean for Center and Outline",
            Run = RoundTrip("Text"),
        },
        {
            Name = "writes each property of an Image",
            Level = "Core",
            Expect = "Size, Position and Rounding and the shared properties of an Image give back what was written",
            Fix = "Read Size and Position as Vector2. A setter that supports only Data leaves the picture at size 0",
            Run = RoundTrip("Image"),
        },
        {
            Name = "writes each property of a Circle",
            Level = "Core",
            Expect = "NumSides, Radius, Position, Thickness and Filled and the shared properties of a Circle give back what was written",
            Fix = "Read NumSides and Radius as numbers and Filled as a boolean. lua_toboolean on the wrong stack index makes Filled always true",
            Run = RoundTrip("Circle"),
        },
        {
            Name = "writes each property of a Square",
            Level = "Core",
            Expect = "Size, Position, Thickness and Filled and the shared properties of a Square give back what was written",
            Fix = "Read Size as a Vector2 for a Square. Do not share the number reader that Size of a Text uses",
            Run = RoundTrip("Square"),
        },
        {
            Name = "writes each property of a Quad",
            Level = "Core",
            Expect = "PointA to PointD, Thickness and Filled and the shared properties of a Quad give back what was written",
            Fix = "Write each point to its own field. Check the index of the value on the stack, which is 3 here and not 2",
            Run = RoundTrip("Quad"),
        },
        {
            Name = "writes each property of a Triangle",
            Level = "Core",
            Expect = "PointA to PointC, Thickness and Filled and the shared properties of a Triangle give back what was written",
            Fix = "Write each point to its own field, and use the offsets of the Triangle class",
            Run = RoundTrip("Triangle"),
        },
        {
            Name = "changes only the given object",
            Level = "Core",
            Expect = "a write to Thickness of one Line leaves Thickness of another Line at 9",
            Fix = "Take the state from the userdata in argument 1. A pointer to the last created object changes the wrong shape",
            Run = function(Test: Test)
                local First, Second = Drawing.New(Test, "Line"), Drawing.New(Test, "Line")

                Second.Thickness = 9
                Test.Target(First, "Thickness", 3)

                Test:Equal(First.Thickness, 3, "Thickness of the first Line")
                Test:Equal(Second.Thickness, 9, "Thickness of the second Line")
            end,
        },
        {
            Name = "the renderer sees the new value",
            Level = "Strict",
            Timeout = 15,
            Expect = "TextBounds becomes wider after setrenderproperty writes a longer Text",
            Fix = "Write to the native state that the renderer and TextBounds use. rawset on the handle changes only what the script reads back",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Text")

                Object.Size = 16
                Object.Text = "i"

                Test:True(
                    Drawing.Measure(Test, Object, function()
                        return Object.TextBounds.X > 0
                    end),
                    "TextBounds.X > 0 for one letter"
                )

                local Small: Vector2 = Object.TextBounds

                Test.Target(Object, "Text", string.rep("W", 20))

                Test:True(
                    Drawing.Measure(Test, Object, function()
                        return Object.TextBounds.X > Small.X
                    end),
                    "TextBounds.X grows after setrenderproperty wrote 20 letters"
                )
            end,
        },
        {
            Name = "read-only properties do not change",
            Level = "Strict",
            Expect = "a write to TextBounds or __OBJECT_EXISTS raises an error or does nothing, and the old value stays",
            Fix = "Use the same read-only list as __newindex. A direct write to __OBJECT_EXISTS makes a live shape that no script can remove",
            Run = function(Test: Test)
                Drawing.KeepsReadOnly(Test, Test.Target)
            end,
        },
        {
            Name = "values of the wrong type do not get in",
            Level = "Strict",
            Expect = "a table, a text or a CFrame in the wrong property raises an error or does nothing. This is true for each property of each type",
            Fix = "Run the same type check as __newindex before the write. Without it, the renderer reads a string pointer as a number",
            Run = function(Test: Test)
                Drawing.RefusesWrongTypes(Test, Test.Target)
            end,
        },
        {
            Name = "a destroyed object is safe to write",
            Level = "Strict",
            Expect = "a write to a destroyed Line raises an error or does nothing, and 50 newer Lines keep their Thickness",
            Fix = "Check the destroyed mark before the write. The memory of the old Line can belong to a new shape",
            Run = function(Test: Test)
                Drawing.WritesDestroyed(Test, Test.Target)
            end,
        },
        {
            Name = "nil as the object raises an error",
            Level = "Strict",
            Expect = 'setrenderproperty(nil, "Visible", false) raises an error',
            Fix = "Check the first argument before you use its pointer. A null pointer write crashes Roblox",
            Run = function(Test: Test)
                Test:Rejects("setrenderproperty with nil", Test.Target, nil, "Visible", false)
            end,
        },
        {
            Name = "returns nothing",
            Level = "Strict",
            Expect = "the call gives no value back",
            Fix = "Return 0 from the C function. A higher number gives the script the arguments that are still on the stack",
            Run = function(Test: Test)
                Test:Equal(Test.Target(Drawing.New(Test, "Line"), "Thickness", 3), nil, "the return value")
            end,
        },
        DrawnShapes.NewCase(),
    }),
}

return Definition
