local Drawing = require("@finalUNC/Support/Screen/Drawing")
local DrawnShapes = require("@finalUNC/Support/Screen/DrawnShapes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isrenderobj">

local Definition: Types.Definition = {
    Name = "isrenderobj",
    Category = "Drawing",
    Tier = "Standard",
    Aliases = { "is_render_obj" },
    Purpose = "Tells whether a value is an object from Drawing.new",
    Signature = "isrenderobj(Object: any): boolean",
    Lane = "Drawing",
    Cases = Proof.AfterEach(DrawnShapes.NeedProof, {
        {
            Name = "true for each drawing type",
            Level = "Core",
            Expect = "a Line, Text, Image, Circle, Square, Quad and Triangle each give true",
            Fix = "Compare the metatable or the userdata tag with the one that Drawing.new sets, and register it for all seven classes",
            Run = function(Test: Test)
                for _, Kind: string in Drawing.Types do
                    Test:True(Test.Target(Drawing.New(Test, Kind)), `isrenderobj with a {Kind}`)
                end
            end,
        },
        {
            Name = "false for common other values",
            Level = "Core",
            Expect = "a table, an Instance, text, a number and nil give false and raise no error",
            Fix = "Use lua_touserdata and compare the metatable. luaL_checkudata raises an error, and a test for type userdata alone accepts each Instance",
            Run = function(Test: Test)
                local Values: { [string]: unknown } = {
                    ["an empty table"] = {},
                    ["workspace"] = workspace,
                    ["a string"] = "Line",
                    ["a number"] = 5,
                }

                for Name: string, Value: unknown in Values do
                    Test:False(Test:Runs(`isrenderobj with {Name}`, Test.Target, Value), `isrenderobj with {Name}`)
                end

                Test:False(Test:Runs("isrenderobj with nil", Test.Target, nil), "isrenderobj with nil")
            end,
        },
        {
            Name = "false for each other kind of value",
            Level = "Strict",
            Expect = "a boolean, function, thread, buffer, Vector2, Color3, EnumItem and an empty proxy give false",
            Fix = "Return false for each value that is not your own object. The parameter accepts any type, so no type may raise an error",
            Run = function(Test: Test)
                local Values: { [string]: unknown } = {
                    ["true"] = true,
                    ["a function"] = print,
                    ["a thread"] = coroutine.running(),
                    ["a buffer"] = buffer.create(4),
                    ["a Vector2"] = Vector2.new(1, 2),
                    ["a Color3"] = Color3.new(1, 0, 0),
                    ["an EnumItem"] = Enum.Font.Code,
                    ["a proxy from newproxy"] = newproxy(true),
                }

                for Name: string, Value: unknown in Values do
                    Test:False(Test:Runs(`isrenderobj with {Name}`, Test.Target, Value), `isrenderobj with {Name}`)
                end
            end,
        },
        {
            Name = "false for a table that looks like a drawing",
            Level = "Strict",
            Expect = "a table with __OBJECT_EXISTS, Visible, Destroy and the __type Drawing gives false",
            Fix = "Do not look at field names. Compare the identity of the metatable, or keep a weak table of the objects that Drawing.new made",
            Run = function(Test: Test)
                local Fake = setmetatable({
                    __OBJECT_EXISTS = true,
                    Visible = false,
                    ZIndex = 0,
                    Destroy = function(): () end,
                }, {
                    __type = "Drawing",
                })

                Test:False(
                    Test:Runs("isrenderobj with a fake table", Test.Target, Fake),
                    "isrenderobj with a fake table"
                )
            end,
        },
        {
            Name = "false for a proxy that looks like a drawing",
            Level = "Strict",
            Expect = "a proxy from newproxy with the __type Drawing and matching fields gives false",
            Fix = "Do not compare the text of __type, because any script can write it. Compare the metatable pointer or a userdata tag of your own",
            Run = function(Test: Test)
                local Fake = newproxy(true)
                local Meta = getmetatable(Fake)

                Meta.__type = "Drawing"
                Meta.__index = {
                    __OBJECT_EXISTS = true,
                    Visible = false,
                }

                Test:False(
                    Test:Runs("isrenderobj with a fake proxy", Test.Target, Fake),
                    "isrenderobj with a fake proxy"
                )
            end,
        },
        {
            Name = "gives a boolean for a destroyed object",
            Level = "Strict",
            Expect = "the result for a destroyed Line is true or false, and there is no error. Executors do not agree which one is correct",
            Fix = "Compare only the metatable or the tag of the userdata. Do not follow the pointer to a state that Destroy released",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Line")

                Drawing.Destroy(Object)
                Test:Type(
                    Test:Runs("isrenderobj with a destroyed Line", Test.Target, Object),
                    "boolean",
                    "the return value"
                )
            end,
        },
        DrawnShapes.NewCase(),
    }),
}

return Definition
