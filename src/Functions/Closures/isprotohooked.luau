local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Protos = require("@finalUNC/Support/Closures/Protos")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isprotohooked">
type Function = ExecutorTypes.Function

local Definition: Types.Definition = {
    Name = "isprotohooked",
    Category = "Closures",
    Tier = "Optional",
    Aliases = { "is_proto_hooked" },
    Lane = "Hooks",
    Purpose = "Tells if the code of a nested function is replaced by hookproto",
    Signature = "isprotohooked(Proto: ProtoProxy | (...any) -> ...any): boolean",
    Cases = Proof.BeforeEach(Protos.Prove, {
        {
            Name = "is false without a hook",
            Level = "Core",
            Expect = "exactly false for a nested function that nobody hooked",
            Fix = "Push a boolean with lua_pushboolean. Look the proto up in your hook list and return false if it is not there",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                Test:False(Test.Target(Protos.GetProto(Test, Outer, 1)), "the result without a hook")
            end,
        },
        {
            Name = "is true while the hook is active",
            Level = "Core",
            Expect = "exactly true after hookproto",
            Fix = "Let hookproto write to the list that isprotohooked reads",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                Test:True(Test.Target(Protos.HookInner(Test, Outer, 1)), "the result with a hook")
            end,
        },
        {
            Name = "knows a hook in a function of the game",
            Level = "Core",
            Expect = "exactly false before hookproto and exactly true after it, for a nested function of a game script",
            Fix = "Use the Proto pointer behind the handle as the key. Do not keep a list of the functions that you compiled",
            Run = function(Test: Test)
                local Sample = Protos.GameSample(Test)

                Test:False(Test.Target(Protos.GetProto(Test, Sample.Outer, 1)), "the result before the hook")
                Test:True(Test.Target(Protos.HookSample(Test, Sample)), "the result with a hook")
            end,
        },
        {
            Name = "is false after the restore",
            Level = "Core",
            Expect = "exactly false after restoreproto",
            Fix = "Let restoreproto remove the entry of the proto from the hook list",
            Run = function(Test: Test)
                local Restore = Test:Need("restoreproto")

                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                local Proto = Protos.HookInner(Test, Outer, 1)

                Test:True(Test.Target(Proto), "the result with a hook")

                if not pcall(Restore, Proto) or Protos.Call(Outer, 5)() ~= 5 then
                    Test:Skip("this check also needs a restoreproto that works")
                end

                Test:False(Test.Target(Proto), "the result after restoreproto")
            end,
        },
        {
            Name = "tells two nested functions apart",
            Level = "Core",
            Expect = "false for the second nested function while the first is hooked",
            Fix = "Use the Proto pointer of the nested function as the key, not the outer function",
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

                Test:True(Test.Target(Protos.HookInner(Test, Outer, 1)), "the result for the hooked function")
                Test:False(Test.Target(Protos.GetProto(Test, Outer, 2)), "the result for the other function")
            end,
        },
        {
            Name = "knows the hook from a new handle",
            Level = "Strict",
            Expect = "a second result of debug.getproto for the same nested function also gives true",
            Fix = "Each debug.getproto call can make a new handle. Keep the state by the Proto pointer and not by the handle",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                Protos.HookInner(Test, Outer, 1)
                Test:True(Test.Target(Protos.GetProto(Test, Outer, 1)), "the result for a new handle")
            end,
        },
        {
            Name = "is never true for another type",
            Level = "Strict",
            Expect = "a number gives an error or false",
            Fix = "Check the type of the argument first. Raise an argument error if it is not a proto",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = pcall(Test.Target, 1)

                Test:False(Success and Result == true, "isprotohooked(1) gives true")
            end,
        },
    }),
}

return Definition
