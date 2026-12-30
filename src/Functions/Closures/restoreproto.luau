local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Protos = require("@finalUNC/Support/Closures/Protos")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"restoreproto">
type Function = ExecutorTypes.Function

local Definition: Types.Definition = {
    Name = "restoreproto",
    Category = "Closures",
    Tier = "Optional",
    Aliases = { "restore_proto" },
    Lane = "Hooks",
    Purpose = "Puts back the original code of a nested function that hookproto changed",
    Signature = "restoreproto(Proto: ProtoProxy | (...any) -> ...any): ()",
    Cases = Proof.BeforeEach(Protos.Prove, {
        {
            Name = "new closures run the original again",
            Level = "Core",
            Expect = "a closure that is made after the restore gives the original results",
            Fix = "Save every proto field that hookproto changes, and write all of them back",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(A: unknown): (string, unknown, unknown)
                        return "Original", Value, A
                    end
                end

                Test:Runs("restoreproto", Test.Target, Protos.HookInner(Test, Outer, 1))
                Test:Same(
                    table.pack(Protos.Call(Outer, 5)(7)),
                    table.pack("Original", 5, 7),
                    "the results after the restore"
                )
            end,
        },
        {
            Name = "restores a function of the game",
            Level = "Core",
            Expect = "a nested function of a game script gives its old result again after hookproto and a restore",
            Fix = "Write the saved fields back into the same Proto object. The game made its closures long before the hook, so a new proto does not reach them",
            Run = function(Test: Test)
                local Sample = Protos.GameSample(Test)
                local Before = Sample.Read()

                Test:Runs("restoreproto", Test.Target, Protos.HookSample(Test, Sample))
                Test:Equal(Sample.Read(), Before, "the result of the nested function after the restore")
            end,
        },
        {
            Name = "existing closures keep their captured values",
            Level = "Strict",
            Expect = "a closure from before the hook gives its own captured value after the restore",
            Fix = "Do not touch the upvalue references or nups of a closure. Only the proto fields change",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(A: unknown): (string, unknown, unknown)
                        return "Original", Value, A
                    end
                end

                local Existing = Protos.Call(Outer, 9)

                Test:Runs("restoreproto", Test.Target, Protos.HookInner(Test, Outer, 1))
                Test:Same(table.pack(Existing(7)), table.pack("Original", 9, 7), "the results of the existing closure")
            end,
        },
        {
            Name = "removes only the hook of this proto",
            Level = "Strict",
            Expect = "a second hooked function of the same outer function stays hooked",
            Fix = "Remove one entry from the hook list. Do not clear the whole list",
            Run = function(Test: Test)
                local function Outer(Value: unknown): (Function, Function)
                    local function First(): unknown
                        return Value
                    end

                    local function Second(): (unknown, unknown)
                        return Value, Value
                    end

                    return First, Second
                end

                local FirstProto = Protos.HookInner(Test, Outer, 1)

                Protos.HookInner(Test, Outer, 2)
                Test:Runs("restoreproto", Test.Target, FirstProto)

                local First, Second = Protos.Call(Outer, 5)

                Test:Equal(First(), 5, "the result of the restored function")
                Test:Equal(Second(), "Hooked", "the result of the function that is still hooked")
            end,
        },
        {
            Name = "goes back to the original after two hooks",
            Level = "Strict",
            Expect = "one restore gives the original function and not the first hook",
            Fix = "Save the original fields only when the proto has no hook yet. A second hook must not overwrite the saved fields",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                local Proto = Protos.HookInner(Test, Outer, 1)

                pcall(Test:Need("hookproto"), Proto, function(): string
                    return "Second hook"
                end)
                Test:Runs("restoreproto", Test.Target, Proto)
                Test:Equal(Protos.Call(Outer, 5)(), 5, "the result after one restore")
            end,
        },
        {
            Name = "refuses a proto without a hook",
            Level = "Strict",
            Expect = "a restore of a function that is not hooked raises an error",
            Fix = "Raise an error if the proto is not in the hook list. Never write fields back that you did not save",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                Test:Rejects("restoreproto without a hook", Test.Target, Protos.GetProto(Test, Outer, 1))
                Test:Equal(Protos.Call(Outer, 5)(), 5, "the result of the function")
            end,
        },
    }),
}

return Definition
