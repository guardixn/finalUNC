local Drawing = require("@finalUNC/Support/Screen/Drawing")
local DrawnShapes = require("@finalUNC/Support/Screen/DrawnShapes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getrenderproperty">

local function ReadAll(Kind: string): (Test: Types.Test) -> ()
    return function(Test: Types.Test): ()
        Drawing.ReadAll(Test, Kind)
    end
end

local Definition: Types.Definition = {
    Name = "getrenderproperty",
    Category = "Drawing",
    Tier = "Standard",
    Aliases = { "get_render_property" },
    Purpose = "Reads a property of a drawing object by its name",
    Signature = "getrenderproperty(Object: Drawing, Property: string): any",
    Lane = "Drawing",
    Cases = Proof.AfterEach(DrawnShapes.NeedProof, {
        {
            Name = "reads the current value",
            Level = "Core",
            Expect = "Radius of a Circle gives 55, and gives 21 after the script writes 21",
            Fix = "Read the live state of the object on each call. A copy from the first call goes out of date",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Circle")

                for _, v: number in { 55, 21 } do
                    Object.Radius = v
                    Test:Equal(Test.Target(Object, "Radius"), v, `Radius after a write of {v}`)
                end
            end,
        },
        {
            Name = "reads each property of a Line",
            Level = "Core",
            Expect = "From, To and Thickness and the shared properties of a Line are the same as with a normal read",
            Fix = "Send the name to the same C function as __index. Raw memory instead of a typed push gives a number for From",
            Run = ReadAll("Line"),
        },
        {
            Name = "reads each property of a Text",
            Level = "Core",
            Expect = "Text, Font, Size, Position, Center, Outline and OutlineColor and the shared properties of a Text are the same as with a normal read",
            Fix = "Push each value with its own type: lua_pushlstring for Text, lua_pushboolean for Center and a Color3 for OutlineColor",
            Run = ReadAll("Text"),
        },
        {
            Name = "reads each property of an Image",
            Level = "Core",
            Expect = "Size, Position and Rounding and the shared properties of an Image are the same as with a normal read",
            Fix = "Push Size as a Vector2 of the drawn size. Do not give the pixel size of the texture",
            Run = ReadAll("Image"),
        },
        {
            Name = "reads each property of a Circle",
            Level = "Core",
            Expect = "NumSides, Radius, Position, Thickness and Filled and the shared properties of a Circle are the same as with a normal read",
            Fix = "Add NumSides and Radius to the property table that the getter uses, not only to the setter",
            Run = ReadAll("Circle"),
        },
        {
            Name = "reads each property of a Square",
            Level = "Core",
            Expect = "Size, Position, Thickness and Filled and the shared properties of a Square are the same as with a normal read",
            Fix = "Push Size as a Vector2 here. The getter of a Text pushes a number for the same name, so choose by the class of the object first",
            Run = ReadAll("Square"),
        },
        {
            Name = "reads each property of a Quad",
            Level = "Core",
            Expect = "PointA to PointD, Thickness and Filled and the shared properties of a Quad are the same as with a normal read",
            Fix = "Look up all four points by their full name. A lookup by a prefix such as Point gives PointA each time",
            Run = ReadAll("Quad"),
        },
        {
            Name = "reads each property of a Triangle",
            Level = "Core",
            Expect = "PointA to PointC, Thickness and Filled and the shared properties of a Triangle are the same as with a normal read",
            Fix = "Read the points at the offsets of the Triangle class. The offsets of a Quad give Thickness or Filled from the wrong place",
            Run = ReadAll("Triangle"),
        },
        {
            Name = "reads TextBounds",
            Level = "Strict",
            Expect = "TextBounds gives the same Vector2 as Text.TextBounds",
            Fix = "Compute read-only properties in the shared getter, so that TextBounds works in __index and in getrenderproperty",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Text")

                Object.Size = 16
                Object.Text = Values.RandomName()
                Test:Until(function()
                    return Object.TextBounds.X > 0 and Test.Target(Object, "TextBounds") == Object.TextBounds
                end, 1)

                Test:Type(Test.Target(Object, "TextBounds"), "Vector2", "TextBounds")
                Test:Equal(Test.Target(Object, "TextBounds"), Object.TextBounds, "TextBounds")
            end,
        },
        {
            Name = "reads __OBJECT_EXISTS",
            Level = "Strict",
            Expect = "__OBJECT_EXISTS gives true for a live object",
            Fix = "Handle __OBJECT_EXISTS in the shared getter. A special case that is only in __index is missing here",
            Run = function(Test: Test)
                Test:True(Test.Target(Drawing.New(Test, "Line"), "__OBJECT_EXISTS"), "__OBJECT_EXISTS of a live Line")
            end,
        },
        {
            Name = "an unknown property gives no value",
            Level = "Strict",
            Expect = "a name that a Line does not have gives nil or an error, also after a script writes to that name",
            Fix = "Use the same property table as __index. Return nil or raise an error for a name that is not in it, and never the last value on the stack",
            Run = function(Test: Test)
                Drawing.HasNoUnknown(Test, Test.Target)
            end,
        },
        {
            Name = "a destroyed object is safe to read",
            Level = "Strict",
            Expect = "each property of a destroyed object gives an error, nil or a value of its own type, and never a value of a new object",
            Fix = "Check the destroyed mark here too. A getter that takes the pointer from the userdata and skips __index reads freed memory",
            Run = function(Test: Test)
                Drawing.ReadsDestroyed(Test, Test.Target)
            end,
        },
        {
            Name = "nil as the object raises an error",
            Level = "Strict",
            Expect = 'getrenderproperty(nil, "Visible") raises an error',
            Fix = "Check the first argument before you use its pointer. A null pointer read crashes Roblox, and a silent nil hides the mistake of the script",
            Run = function(Test: Test)
                Test:Rejects("getrenderproperty with nil", Test.Target, nil, "Visible")
            end,
        },
        DrawnShapes.NewCase(),
    }),
}

return Definition
