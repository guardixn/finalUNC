local Compile = require("@finalUNC/Support/Closures/Compile")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Protos = require("@finalUNC/Support/Closures/Protos")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"hookproto">
type Function = ExecutorTypes.Function

local Definition: Types.Definition = {
    Name = "hookproto",
    Category = "Closures",
    Tier = "Optional",
    Aliases = { "hook_proto" },
    Lane = "Hooks",
    Purpose = "Replaces the code of a nested Luau function, for every closure that is made from it",
    Signature = "hookproto(Proto: ProtoProxy | (...any) -> ...any, Hook: (...any) -> ...any): ()",
    Cases = Proof.BeforeEach(Protos.Prove, {
        {
            Name = "new closures run the hook",
            Level = "Core",
            Expect = "a closure that is made after the hook runs the code of the hook with the arguments of the call",
            Fix = "Copy code, codeentry, k, p, sizecode, sizek, sizep, numparams, is_vararg, maxstacksize and the line data from the proto of the hook into the target proto. New Luau versions also need feedbackvec and feedbackvecsize, because the instruction CALLFB uses them",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(A: unknown, _: unknown): (string, unknown, unknown)
                        return "Original", Value, A
                    end
                end

                local Proto = Protos.GetProto(Test, Outer, 1)

                Test:Same(
                    table.pack(Protos.Call(Outer, 5)(7, 8)),
                    table.pack("Original", 5, 7),
                    "the results before the hook"
                )
                Test:Runs("hookproto", Test.Target, Proto, function(A: unknown, B: unknown): (string, unknown, unknown)
                    return "Hooked", B, A
                end)
                Test:Same(
                    table.pack(Protos.Call(Outer, 5)(7, 8)),
                    table.pack("Hooked", 8, 7),
                    "the results after the hook"
                )
            end,
        },
        {
            Name = "changes a function of the game",
            Level = "Core",
            Expect = "a script of the lobby calls its own nested function and tells the server which text it got: the text of the hook, and the old text after restoreproto. In other games, a default function of Roblox gives the text of the hook",
            Fix = "Read and write the Proto object that all closures share. A copy of the proto, or code that you add when a script is compiled, does not reach the scripts of the game",
            Run = function(Test: Test)
                local Sample, Restore: any = Protos.GameSample(Test), Env.Find("restoreproto")
                local Proto, IsLobby: boolean = Protos.GetProto(Test, Sample.Outer, 1), Lobby.Exists()
                local Mark: string = IsLobby and Judge.Mark(Test, "HookInner") or Values.RandomName()

                Test:Runs("hookproto", Test.Target, Proto, Compile.Need(Test, `return "{Mark}"`))

                if not IsLobby then
                    Test:Equal(
                        Sample.Read(),
                        Mark,
                        "the result of the default function FlagUtil.getUserFlag, whose nested function has the hook"
                    )
                    return
                end

                Test:True(Judge.Seen(Test, "HookInner"), "whether the game script got the text of the hook")

                if Restore and pcall(Restore, Proto) then
                    Test:False(Judge.Seen(Test, "HookInner"), "whether the game script still gets the text of the hook")
                end
            end,
        },
        {
            Name = "leaves the other nested functions alone",
            Level = "Core",
            Expect = "a second nested function of the same outer function still runs its own code",
            Fix = "Change only the proto that the handle stands for. Do not change the child list or the code of the outer proto",
            Run = function(Test: Test)
                local function Outer(Value: unknown): (Function, Function)
                    local function First(): (string, unknown)
                        return "First", Value
                    end

                    local function Second(): (string, unknown)
                        return "Second", Value
                    end

                    return First, Second
                end

                Test:Runs("hookproto", Test.Target, Protos.GetProto(Test, Outer, 1), function(): string
                    return "Hooked"
                end)

                local First, Second = Protos.Call(Outer, 5)

                Test:Equal(First(), "Hooked", "the result of the hooked function")
                Test:Same(table.pack(Second()), table.pack("Second", 5), "the results of the other function")
            end,
        },
        {
            Name = "existing closures run the hook",
            Level = "Strict",
            Expect = "a closure from before the hook also runs the code of the hook",
            Fix = "Patch the fields inside the Proto object. A new pointer in the p array of the outer proto changes only the closures that are made later",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(A: unknown, _: unknown): (string, unknown, unknown)
                        return "Original", Value, A
                    end
                end

                local Proto, Existing = Protos.GetProto(Test, Outer, 1), Protos.Call(Outer, 5)

                Test:Equal(Existing(7, 8), "Original", "the first result before the hook")
                Test:Runs("hookproto", Test.Target, Proto, function(A: unknown, B: unknown): (string, unknown, unknown)
                    return "Hooked", B, A
                end)
                Test:Same(table.pack(Existing(7, 8)), table.pack("Hooked", 8, 7), "the results after the hook")
            end,
        },
        {
            Name = "the hook can have other parameters",
            Level = "Strict",
            Expect = "a hook with ... gets every argument of the call, also when the original has two parameters",
            Fix = "Move numparams and is_vararg together with the code. The VM reads them from the proto when it makes the call frame",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(_: unknown, _: unknown): unknown
                        return Value
                    end
                end

                Test:Runs("hookproto", Test.Target, Protos.GetProto(Test, Outer, 1), function(...: any): ...any
                    return select("#", ...), ...
                end)
                Test:Same(
                    table.pack(Protos.Call(Outer, 5)(1, nil, 3, nil)),
                    table.pack(4, 1, nil, 3, nil),
                    "the results of the hook"
                )
            end,
        },
        {
            Name = "the hook keeps its constants and nested functions",
            Level = "Strict",
            Expect = "a hook that makes its own nested function and uses text works in the target",
            Fix = "Replace k and p together with code. Instructions such as LOADK and NEWCLOSURE hold indexes into these arrays",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                Test:Runs("hookproto", Test.Target, Protos.GetProto(Test, Outer, 1), function(A: string): string
                    local function Join(B: string): string
                        return `{A}-{B}`
                    end

                    return Join("nested")
                end)
                Test:Equal(Protos.Call(Outer, 5)("text"), "text-nested", "the result of the hook")
            end,
        },
        {
            Name = "a second hook is active or refused",
            Level = "Strict",
            Expect = "the second hook replaces the first, or the call raises an error and the first hook stays",
            Fix = "Save the original fields only on the first hook. For a second hook, write the new fields or raise an error, but do not change half of them",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                local Proto = Protos.GetProto(Test, Outer, 1)

                Test:Runs("the first hookproto", Test.Target, Proto, function(): string
                    return "First hook"
                end)

                local Success: boolean = pcall(Test.Target, Proto, function(): string
                    return "Second hook"
                end)

                Test:Equal(
                    Protos.Call(Outer, 5)(),
                    Success and "Second hook" or "First hook",
                    "the result after the second hookproto"
                )
            end,
        },
        {
            Name = "refuses a C function as the hook",
            Level = "Strict",
            Expect = "string.rep as the hook raises an error, and the nested function still works",
            Fix = "A C closure has no proto to copy from. Check isC on the hook and raise an error before you read l.p",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                Test:Rejects(
                    "hookproto with string.rep as the hook",
                    Test.Target,
                    Protos.GetProto(Test, Outer, 1),
                    string.rep
                )
                Test:Equal(Protos.Call(Outer, 5)(), 5, "the result after the refused hook")
            end,
        },
        {
            Name = "refuses a value that is not a proto",
            Level = "Strict",
            Expect = "a number in place of the proto raises an error",
            Fix = "Check the type of the first argument before you read a proto pointer from it",
            Run = function(Test: Test)
                Test:Rejects("hookproto with a number", Test.Target, 1, function(): string
                    return "Hooked"
                end)
            end,
        },
        {
            Name = "an existing closure can run a larger hook",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a closure from before the hook gives all 60 results of a hook that needs more registers",
            Fix = "Each Closure has its own copy of maxstacksize in stacksize. Set it on every living closure of the proto, or the hook writes outside its stack frame",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                local Proto, Existing = Protos.GetProto(Test, Outer, 1), Protos.Call(Outer, 5)
                local Numbers: { number } = {}

                for Position = 1, 60 do
                    table.insert(Numbers, Position)
                end

                local Hook = Compile.Need(Test, `return {table.concat(Numbers, ", ")}`)

                Test:Runs("hookproto", Test.Target, Proto, Hook)
                Test:Same({ Existing() }, Numbers, "the results of the hook")
            end,
        },
        {
            Name = "the hook stays alive",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a hook from loadstring still works after a garbage collection, although no script holds it",
            Fix = "The target proto now uses arrays that belong to the proto of the hook. Keep the hook in the registry until restoreproto swaps the arrays back",
            Run = function(Test: Test)
                local function Outer(Value: unknown): Function
                    return function(): unknown
                        return Value
                    end
                end

                local Proto = Protos.GetProto(Test, Outer, 1)

                coroutine.wrap(function(): ()
                    local Hook = Compile.Need(Test, "local Text = 'text' return `Hooked-{#Text}`")

                    Test:Runs("hookproto", Test.Target, Proto, Hook)
                end)()
                Memory.Collect(Test)
                Test:Equal(Protos.Call(Outer, 5)(), "Hooked-4", "the result after the garbage collection")
            end,
        },
    }),
}

return Definition
