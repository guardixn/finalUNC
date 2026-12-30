local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Filters = require("@finalUNC/Support/Closures/Filters")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Metamethods = require("@finalUNC/Support/Closures/Metamethods")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"hookmetamethod">
type Function = ExecutorTypes.Function

type Operator = {
    Name: string,
    Label: string,
    Operands: { any },
    Replies: { any },
    Result: unknown,
    Run: (A: any, B: any) -> unknown,
}

local WarmCalls: number = 200
local PrivateName: string = "TestbedPrivate"

local Operators: { Operator } = {
    {
        Name = "__newindex",
        Label = "A.New = 5",
        Operands = { "A", "New", 5 },
        Replies = {},
        Run = function(A: any): unknown
            A.New = 5

            return rawget(A, "New")
        end,
    },
    {
        Name = "__add",
        Label = "A + 1",
        Operands = { "A", 1 },
        Replies = { "Hooked" },
        Result = "Hooked",
        Run = function(A: any): unknown
            return A + 1
        end,
    },
    {
        Name = "__sub",
        Label = "1 - A",
        Operands = { 1, "A" },
        Replies = { "Hooked" },
        Result = "Hooked",
        Run = function(A: any): unknown
            return 1 - A
        end,
    },
    {
        Name = "__idiv",
        Label = "A // 2",
        Operands = { "A", 2 },
        Replies = { "Hooked" },
        Result = "Hooked",
        Run = function(A: any): unknown
            return A // 2
        end,
    },
    {
        Name = "__concat",
        Label = "A .. 'x'",
        Operands = { "A", "x" },
        Replies = { "Hooked" },
        Result = "Hooked",
        Run = function(A: any): unknown
            return A .. "x"
        end,
    },
    {
        Name = "__unm",
        Label = "-A",
        Operands = { "A" },
        Replies = { "Hooked" },
        Result = "Hooked",
        Run = function(A: any): unknown
            return -A
        end,
    },
    {
        Name = "__len",
        Label = "#A",
        Operands = { "A" },
        Replies = { 7 },
        Result = 7,
        Run = function(A: any): unknown
            return #A
        end,
    },
    {
        Name = "__eq",
        Label = "A == B",
        Operands = { "A", "B" },
        Replies = { 5 },
        Result = true,
        Run = function(A: any, B: any): unknown
            return A == B
        end,
    },
    {
        Name = "__lt",
        Label = "A > B",
        Operands = { "B", "A" },
        Replies = { 5 },
        Result = true,
        Run = function(A: any, B: any): unknown
            return A > B
        end,
    },
    {
        Name = "__le",
        Label = "A <= B",
        Operands = { "A", "B" },
        Replies = { 5 },
        Result = true,
        Run = function(A: any, B: any): unknown
            return A <= B
        end,
    },
    {
        Name = "__iter",
        Label = "a for loop over A",
        Operands = { "A" },
        Replies = { next, {
            Key = 1,
        } },
        Result = "Key=1;",
        Run = function(A: any): unknown
            local Text: string = ""

            for Key: unknown, Value: unknown in A do
                Text = `{Text}{Key}={Value};`
            end

            return Text
        end,
    },
    {
        Name = "__tostring",
        Label = "tostring(A)",
        Operands = { "A" },
        Replies = { "Hooked" },
        Result = "Hooked",
        Run = function(A: any): unknown
            return tostring(A)
        end,
    },
}

local function ProveByReads(Test: Test): ()
    local Mark, WasHeard = Witness.Listen(Test)
    local Restore: () -> () = Metamethods.HookGame(Test, "__index", nil, function(Original: Function, ...: any): ...any
        Mark()

        return Original(...)
    end)
    local IsHeard: boolean = WasHeard()

    Restore()

    if not IsHeard then
        Test:Unproven("no script of this game read a property of an Instance through the hook in one second")
    end

    Test:True(IsHeard, "whether a game script ran the hook")
end

local function ProveByJudge(Test: Test): ()
    local Text: string = Judge.Mark(Test, "HookIndex")
    local WasSeen: boolean = Metamethods.SeenInGame(
        Test,
        "HookIndex",
        "__index",
        function(Original: Function, Self: Instance, Key: string): unknown
            if Key == "Value" and Original(Self, "Name") == PrivateName then
                return Text
            end

            return Original(Self, Key)
        end
    )

    Test:True(WasSeen, "whether the game script read the value of the hook")
    Test:False(
        Judge.Seen(Test, "HookIndex"),
        "whether the game script still reads the value of the hook after the restore"
    )
end

local function NewObject(Index: Function): (any, { [string]: unknown })
    local Metatable: { [string]: unknown } = {
        __index = Index,
    }

    return setmetatable({}, Metatable), Metatable
end

local Definition: Types.Definition = {
    Name = "hookmetamethod",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "hook_meta_method" },
    Lane = "Hooks",
    Purpose = "Replaces a metamethod of an object, and returns a function that still runs the original metamethod",
    Signature = "hookmetamethod(Object: {[any]: any} | Instance | userdata, Metamethod: string, Hook: (...any) -> ...any, ArgumentGuard: boolean?, Filter: Filter?): (...any) -> ...any",
    Cases = {
        {
            Name = "runs the hook of a table",
            Level = "Core",
            Expect = "a read of a missing field calls the hook, and the read gives the result of the hook",
            Fix = "Find the closure in the raw metatable under the full name, such as __index, and run hookfunction on that closure",
            Run = function(Test: Test)
                local Object = NewObject(Metamethods.NewMetamethod("Original"))

                Test:Equal(Object.Missing, "Original:Missing", "the field before the hook")
                Metamethods.Hook(Test, Object, "__index", function(_: unknown, Key: string): string
                    return `Hooked:{Key}`
                end)
                Test:Equal(Object.Missing, "Hooked:Missing", "the field after the hook")
            end,
        },
        {
            Name = "returns the original metamethod",
            Level = "Core",
            Expect = "the returned function gives the result of the old metamethod while the hook is active",
            Fix = "Clone the closure before you patch it, and return the clone. The patched closure itself runs the hook, so a call of it from the hook never ends",
            Run = function(Test: Test)
                local Object = NewObject(Metamethods.NewMetamethod("Original"))
                local Original = Metamethods.Hook(Test, Object, "__index", function(): string
                    return "Hooked"
                end)

                Test:Equal(Object.Missing, "Hooked", "the field after the hook")
                Test:Equal(Original(Object, "Missing"), "Original:Missing", "the result of the returned function")
            end,
        },
        {
            Name = "restores with the returned function",
            Level = "Core",
            Expect = "a second hookmetamethod call with the returned function brings the old behavior back",
            Fix = "Accept your own clone of the original as a hook. Check that the clone does not lead back to the patched closure",
            Run = function(Test: Test)
                local Object = NewObject(Metamethods.NewMetamethod("Original"))
                local Original = Metamethods.Hook(Test, Object, "__index", function(): string
                    return "Hooked"
                end)

                Test:Equal(Object.Missing, "Hooked", "the field after the hook")
                Test:Runs("hookmetamethod with the returned function", Test.Target, Object, "__index", Original)
                Test:Equal(Object.Missing, "Original:Missing", "the field after the restore")
            end,
        },
        {
            Name = "works on a locked metatable",
            Level = "Core",
            Expect = "a __metatable field does not stop the hook, also if a game script made the object. getmetatable still gives that field",
            Fix = "Read the metatable pointer of the object with lua_getmetatable or getrawmetatable. The getmetatable function of the script gives the __metatable field and not the real table",
            Run = function(Test: Test)
                local Object = Witness.Game(Test).setmetatable({}, {
                    __index = Metamethods.NewMetamethod("Original"),
                    __metatable = "Locked",
                })

                Metamethods.Hook(Test, Object, "__index", function(): string
                    return "Hooked"
                end)
                Test:Equal(Object.Missing, "Hooked", "the field after the hook")
                Test:Equal(getmetatable(Object), "Locked", "the result of getmetatable")
            end,
        },
        {
            Name = "hooks __index of all Instances through game",
            Level = "Core",
            Expect = "a hook on game sees the property read of another Instance, and all other reads give the real value",
            Fix = "All Instances share one metatable. Hook the C closure in its __index field, and keep the C function, the continuation and the upvalues of that closure in the clone",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder", {
                    Name = "Real",
                })
                local Other = Test:Make("Folder", {
                    Name = "Other",
                })

                local function Hook(Original: Function, Self: Instance, Key: string): unknown
                    if Key == "Name" then
                        return "Hooked"
                    end

                    return Original(Self, Key)
                end

                local Restore: () -> () = Metamethods.HookGame(Test, "__index", Folder, Hook)

                local Name: string, Class: string, Second: string = Folder.Name, Folder.ClassName, Other.Name

                Restore()
                Test:Equal(Name, "Hooked", "the Name of the filtered Folder during the hook")
                Test:Equal(Class, "Folder", "the ClassName of the filtered Folder during the hook")
                Test:Equal(Second, "Other", "the Name of another Folder during the hook")
                Test:Equal(Folder.Name, "Real", "the Name of the filtered Folder after the restore")
            end,
        },
        {
            Name = "hooks __namecall of all Instances through game",
            Level = "Core",
            Expect = "a method call on the filtered Instance gives the result of the hook, and another Instance gives the real result",
            Fix = "The colon syntax uses __namecall and not __index. Hook the closure in the __namecall field in the same way as for __index",
            Run = function(Test: Test)
                local Folder, Other = Test:Make("Folder"), Test:Make("Folder")
                local Restore: () -> () = Metamethods.HookGame(Test, "__namecall", Folder, function(): string
                    return "Hooked"
                end)

                local First, Second = Folder:IsA("Folder"), Other:IsA("Folder")

                Restore()
                Test:Equal(First, "Hooked", "the result of the method call during the hook")
                Test:Equal(Second, true, "the result for another Folder during the hook")
                Test:Equal(Folder:IsA("Folder"), true, "the result of the method call after the restore")
            end,
        },
        {
            Name = "keeps the method name for the hook and the original",
            Level = "Strict",
            Expect = "getnamecallmethod gives the method name in the hook, and the original runs the same method",
            Fix = "The method name is in L->namecall. Do not make a namecall before the hook or before the original, and copy the field if you run the hook on another thread",
            Run = function(Test: Test)
                local Method = Test:Need("getnamecallmethod")
                local Folder = Test:Make("Folder")
                local Seen: string? = nil

                Folder:SetAttribute("Key", 25)

                local function Hook(Original: Function, ...: any): ...any
                    Seen = Method()

                    return Original(...)
                end

                local Restore: () -> () = Metamethods.HookGame(Test, "__namecall", Folder, Hook)

                local _, Result: unknown = pcall(function(): unknown
                    return Folder:GetAttribute("Key")
                end)

                Restore()
                Test:Equal(Seen, "GetAttribute", "the result of getnamecallmethod in the hook")
                Test:Equal(Result, 25, "the result of the original method")
            end,
        },
        {
            Name = "hooks a call site that is already in use",
            Level = "Strict",
            Expect = "code that already read the property and called the method many times also sees the hook",
            Fix = "luau_load can turn property reads and method calls into GETUDATAKS, SETUDATAKS and NAMECALLUDATA. They call the functions in global_State.udatadirect of the userdata tag and never enter the metamethod. Clear these pointers while a hook is active",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder", {
                    Name = "Real",
                })

                local function ReadName(Object: Instance): string
                    return Object.Name
                end

                local function CallIsA(Object: Instance): boolean
                    return Object:IsA("Folder")
                end

                for _ = 1, WarmCalls do
                    ReadName(Folder)
                    CallIsA(Folder)
                end

                local function Hooked(): string
                    return "Hooked"
                end

                local Restore: () -> () = Metamethods.HookGame(Test, "__index", Folder, Hooked)
                local Name: string = ReadName(Folder)

                Restore()
                Restore = Metamethods.HookGame(Test, "__namecall", Folder, Hooked)

                local Result: boolean = CallIsA(Folder)

                Restore()
                Test:Equal(Name, "Hooked", "the property read during the hook")
                Test:Equal(Result, "Hooked", "the method call during the hook")
                Test:Equal(ReadName(Folder), "Real", "the property read after the restore")
                Test:Equal(CallIsA(Folder), true, "the method call after the restore")
            end,
        },
        {
            Name = "keeps all arguments and results",
            Level = "Strict",
            Expect = "nil values and the exact number of values stay the same for __call and for __namecall",
            Fix = "Forward lua_gettop values to the hook and return LUA_MULTRET results. Do not stop at the first nil and do not remove nil values at the end",
            Run = function(Test: Test)
                local Seen: { n: number, [number]: any }? = nil

                local function Record(_: unknown, ...: any): (number, nil, number, nil)
                    Seen = table.pack(...)

                    return 1, nil, 3, nil
                end

                local Object: any, Proxy: any =
                    setmetatable({}, {
                        __call = Metamethods.NewMetamethod("Original"),
                    }), newproxy(true)

                getmetatable(Proxy).__namecall = Metamethods.NewMetamethod("Original")
                Metamethods.Hook(Test, Object, "__call", Record)

                local Results = table.pack(Object(1, nil, 3, nil))

                Test:Same(Seen, table.pack(1, nil, 3, nil), "the arguments of the __call hook")
                Test:Same(Results, table.pack(1, nil, 3, nil), "the results of the call")
                Seen = nil
                Metamethods.Hook(Test, Proxy, "__namecall", Record)
                Results = table.pack(Proxy:Anything(nil, 2, nil))
                Test:Same(Seen, table.pack(nil, 2, nil), "the arguments of the __namecall hook")
                Test:Same(Results, table.pack(1, nil, 3, nil), "the results of the method call")
            end,
        },
        {
            Name = "works for every other metamethod",
            Level = "Strict",
            Expect = "operators, comparisons, loops, tostring and field writes give their operands to the hook and use its result",
            Fix = "Accept each metamethod name, not only __index and __namecall. The metatable field with that name holds a normal closure",
            Run = function(Test: Test)
                for _, v: Operator in Operators do
                    local Metatable: { [string]: Function } = {
                        [v.Name] = Metamethods.NewMetamethod("Original"),
                    }
                    local Objects: { [string]: any } = {
                        A = setmetatable({}, Metatable),
                        B = setmetatable({}, Metatable),
                    }
                    local Seen: { n: number, [number]: any }? = nil

                    Metamethods.Hook(Test, Objects.A, v.Name, function(...: any): ...any
                        Seen = table.pack(...)

                        return table.unpack(v.Replies)
                    end)

                    local Result = Test:Runs(v.Label, v.Run, Objects.A, Objects.B)

                    local Given =
                        Test:Type(Seen, "table", `the arguments of the {v.Name} hook, which must run for {v.Label}`)

                    for Position: number, Operand: any in v.Operands do
                        Test:True(
                            rawequal(Given[Position], Objects[Operand] or Operand),
                            `operand {Position} of {v.Label} is correct in the {v.Name} hook`
                        )
                    end

                    Test:Equal(Result, v.Result, `the result of {v.Label}`)
                end
            end,
        },
        {
            Name = "changes the function and not the metatable",
            Level = "Strict",
            Expect = "a frozen metatable works and keeps the same function, and an older reference to that function also runs the hook",
            Fix = "Do not write the hook into the metatable with lua_setfield. Patch the closure in place, as hookfunction does. A new function in the field also breaks == between objects of two metatables",
            Run = function(Test: Test)
                local Before = Metamethods.NewMetamethod("Original")
                local Object, Metatable = NewObject(Before)

                table.freeze(Metatable)
                Metamethods.Hook(Test, Object, "__index", function(): string
                    return "Hooked"
                end)
                Test:Equal(Object.Missing, "Hooked", "the field after the hook")
                Test:True(
                    rawequal(rawget(Metatable, "__index"), Before),
                    "the metatable still holds the first function"
                )
                Test:Equal(Before(Object, "Missing"), "Hooked", "the result of a reference from before the hook")
                Test:True(table.isfrozen(Metatable), "the metatable is still frozen")
            end,
        },
        {
            Name = "stacks two hooks",
            Level = "Strict",
            Expect = "the second hook gets the first hook as its original, and each restore removes one layer",
            Fix = "Clone the present behavior for each new hook. Do not keep one original for each function, because the second hook then skips the first",
            Run = function(Test: Test)
                local Object = NewObject(Metamethods.NewMetamethod("Original"))
                local First: Function, Second: Function

                First = Metamethods.Hook(Test, Object, "__index", function(...: any): string
                    return `{First(...)}+1`
                end)
                Second = Metamethods.Hook(Test, Object, "__index", function(...: any): string
                    return `{Second(...)}+2`
                end)
                Test:Equal(Object.Key, "Original:Key+1+2", "the field with two hooks")
                Test.Target(Object, "__index", Second)
                Test:Equal(Object.Key, "Original:Key+1", "the field after the first restore")
                Test.Target(Object, "__index", First)
                Test:Equal(Object.Key, "Original:Key", "the field after the second restore")
            end,
        },
        {
            Name = "accepts Luau and C functions on both sides",
            Level = "Strict",
            Expect = "a newcclosure result works as the metamethod and as the hook",
            Fix = "For a C target, replace c.f and c.cont. For a Luau target with a C hook, make a small Luau closure that calls the hook. Never copy fields between the l and c parts of a Closure",
            Run = function(Test: Test)
                local Pairs: { { Closures.Kind } } = {
                    { Closures.Wrapped, Closures.Luau },
                    { Closures.Wrapped, Closures.Wrapped },
                    { Closures.Luau, Closures.Wrapped },
                }

                for _, v: { Closures.Kind } in Pairs do
                    local Label: string = `{v[1].Name} as the metamethod and {v[2].Name} as the hook`
                    local Object = NewObject(v[1].Make(Test, Metamethods.NewMetamethod("Original")))
                    local Original = Metamethods.Hook(Test, Object, "__index", v[2].Make(Test, Closures.Echo("Hooked")))

                    Test:Equal(Object.Key, "Hooked", `the field for {Label}`)
                    Test:Equal(Original(Object, "Key"), "Original:Key", `the returned function for {Label}`)
                end
            end,
        },
        {
            Name = "lets the original yield",
            Level = "Core",
            Expect = "a method that waits for a frame returns all its results through a hook that only calls the original",
            Fix = "Give the C function that you install a continuation (cont), and return the yield status of the call. Without it, methods such as Invoke and WaitForChild fail or return too early",
            Run = function(Test: Test)
                local Proxy: any = newproxy(true)
                local Original: Function

                local function Wait(_: unknown, Value: number): (number, nil, string)
                    task.wait()

                    return Value + 1, nil, "End"
                end

                getmetatable(Proxy).__namecall = Closures.Wrap(Test, Wait)

                local Success: boolean, Result: unknown = pcall(function(): unknown
                    return (Proxy:Anything(4))
                end)

                if not Success or Result ~= 5 then
                    Test:Skip("a function from newcclosure cannot yield here, so this check has no method that waits")
                end

                Original = Metamethods.Hook(Test, Proxy, "__namecall", function(...: any): ...any
                    return Original(...)
                end)
                Test:Same(
                    table.pack(Test:Runs("the method that waits", function(): ...any
                        return Proxy:Anything(4)
                    end)),
                    table.pack(5, nil, "End"),
                    "the results of the method that waits"
                )
            end,
        },
        {
            Name = "a copied hook goes on and off",
            Level = "Strict",
            Expect = "three rounds with a clone of one newcclosure hook, and then with the original, run the hook three times",
            Fix = "Remote spies turn their hook on and off like this. Do not keep a layer when a script puts the original back, and let the clone find the wrapped function",
            Run = function(Test: Test)
                local Object = NewObject(Metamethods.NewMetamethod("Original"))
                local Runs: number = 0
                local Hook = Closures.Wrap(Test, function(): string
                    Runs += 1

                    return "Hooked"
                end)

                for Round = 1, 3 do
                    local Original = Metamethods.Hook(Test, Object, "__index", Closures.Copy(Test, Hook))

                    Test:Equal(Object.Key, "Hooked", `the field with the hook of round {Round}`)
                    Test:Runs(`the restore of round {Round}`, Test.Target, Object, "__index", Original)
                    Test:Equal(Object.Key, "Original:Key", `the field after round {Round}`)
                end

                Test:Equal(Runs, 3, "the runs of the hook")
            end,
        },
        {
            Name = "a game script runs the hook",
            Level = "Core",
            Expect = "a property that a game script reads enters the hook. In the lobby, the script tells the server which value it got: the one of the hook, and the real one after the restore",
            Fix = "Hook the closure in the metatable that the game uses. If your scripts have their own copy of the metatable, the game never runs the hook",
            Run = function(Test: Test)
                if Lobby.Exists() then
                    ProveByJudge(Test)
                else
                    ProveByReads(Test)
                end
            end,
        },
        {
            Name = "a game script runs hooks for writes and methods",
            Level = "Strict",
            Expect = "a script of the lobby writes a property and calls GetAttribute, and the server confirms that both went through the hook",
            Fix = "Treat __newindex and __namecall like __index. All three are C closures in the one metatable of all Instances",
            Run = function(Test: Test)
                local Written: string = Judge.Mark(Test, "HookNewIndex")
                local Given: string = Judge.Mark(Test, "HookNamecall")

                Test:True(
                    Metamethods.SeenInGame(
                        Test,
                        "HookNewIndex",
                        "__newindex",
                        function(Original: Function, Self: Instance, Key: string, Value: unknown): ()
                            Original(Self, Key, Key == "Value" and Self.Name == PrivateName and Written or Value)
                        end
                    ),
                    "whether the value of the hook is in the property that the game script wrote"
                )
                Test:True(
                    Metamethods.SeenInGame(
                        Test,
                        "HookNamecall",
                        "__namecall",
                        function(Original: Function, Self: Instance, ...: any): ...any
                            if (...) == "Secret" and Self.Name == PrivateName then
                                return Given
                            end

                            return Original(Self, ...)
                        end
                    ),
                    "whether the game script got the result of the hook for GetAttribute"
                )
            end,
        },
        {
            Name = "a call filter limits the hook",
            Level = "Strict",
            Expect = "with a filter as the fifth argument, only Folder:IsA() runs the hook, and Folder:GetChildren() does not. An executor without filters skips the check",
            Fix = "Install the function that getfilter would make from the filter, the original and the hook. The filter then answers in native code for the thousands of method calls that do not match",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")
                local Filter = Filters.Make(Test, "AllFilter.new", {
                    Filters.Make(Test, "NamecallFilter.new", "IsA"),
                    Filters.Make(Test, "ArgumentFilter.new", 1, Folder),
                })
                local Restore: () -> () = Metamethods.HookGame(Test, "__namecall", Folder, function(): string
                    return "Hooked"
                end, Filter)
                local Matched, Other = Folder:IsA("Folder"), Folder:GetChildren()

                Restore()
                Test:Equal(Matched, "Hooked", "the result of the method that the filter names")
                Test:Type(Other, "table", "the result of a method that the filter does not name")
            end,
        },
        {
            Name = "the hook can wait before it calls the original",
            Level = "Strict",
            Expect = "a __namecall hook that calls task.wait first still runs the right method, and the caller gets its result",
            Fix = "Give the C handler a continuation, and return -1 when lua_call comes back with a yield. The method name is a field of the thread, so do not overwrite it while the hook waits",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")

                Folder:SetAttribute("Key", 25)

                local Restore: () -> () = Metamethods.HookGame(
                    Test,
                    "__namecall",
                    Folder,
                    function(Original: Function, ...: any): ...any
                        task.wait()

                        return Original(...)
                    end
                )
                local Success: boolean, Result: unknown = pcall(function(): unknown
                    return Folder:GetAttribute("Key")
                end)

                Restore()
                Test:True(Success, "the method call finishes without an error")
                Test:Equal(Result, 25, "the result of the method after the wait")
            end,
        },
        {
            Name = "the hook can remove itself while it runs",
            Level = "Strict",
            Expect = "a hook that puts the original back in the middle of a call finishes this call, and the next call does not run the hook",
            Fix = "The running call still needs the old handler and the original. Keep both alive until the call returns, and change only what new calls find",
            Run = function(Test: Test)
                local Folder, Calls: number = Test:Make("Folder"), 0
                local Restore: () -> () = function(): () end

                Folder:SetAttribute("Key", 25)
                Restore = Metamethods.HookGame(
                    Test,
                    "__namecall",
                    Folder,
                    function(Original: Function, ...: any): ...any
                        Calls += 1
                        Restore()

                        return Original(...)
                    end
                )

                local First: unknown = Test:Runs("the call that removes the hook", function(): unknown
                    return Folder:GetAttribute("Key")
                end)
                local Second: unknown = Test:Runs("the next call", function(): unknown
                    return Folder:GetAttribute("Key")
                end)

                Test:Equal(First, 25, "the result of the call that removes the hook")
                Test:Equal(Second, 25, "the result of the next call")
                Test:Equal(Calls, 1, "how often the hook ran")
            end,
        },
        {
            Name = "changes what the server gets",
            Level = "Strict",
            Expect = "in the finalUNC lobby, a hook that changes the text of one FireServer call makes the server get only the new text, one time",
            Fix = "Run the original one time with the arguments that the hook gives it. If the handler also continues the old call, the server gets both texts",
            Run = function(Test: Test)
                Judge.CheckServerText(
                    Test,
                    function(Echo: RemoteEvent, Swap: (Text: unknown) -> unknown, Old: string): ()
                        local Restore: () -> () = Metamethods.HookGame(
                            Test,
                            "__namecall",
                            Echo,
                            function(Original: Function, Self: Instance, Text: unknown, ...: any): ...any
                                return Original(Self, Swap(Text), ...)
                            end
                        )

                        Echo:FireServer(Old)
                        Restore()
                    end
                )
            end,
        },
        {
            Name = "pcall works in the hook",
            Level = "Strict",
            Expect = "a __namecall hook catches its own error with pcall, and the method call still gives its result",
            Fix = "Run the hook with lua_call on the thread of the caller. If the handler enters the hook with its own error guard, or without a C call in the VM, the error jumps over the pcall in the hook",
            Run = function(Test: Test)
                local Folder, Caught: unknown = Test:Make("Folder"), nil

                Folder:SetAttribute("Key", 25)

                local Restore: () -> () = Metamethods.HookGame(
                    Test,
                    "__namecall",
                    Folder,
                    function(Original: Function, ...: any): ...any
                        local _, Problem: unknown = pcall(error, "caught", 0)

                        Caught = Problem

                        return Original(...)
                    end
                )
                local Success: boolean, Result: unknown = pcall(function(): unknown
                    return Folder:GetAttribute("Key")
                end)

                Restore()
                Test:Equal(Caught, "caught", "the error that pcall caught in the hook")
                Test:True(Success, "the method call finishes without an error")
                Test:Equal(Result, 25, "the result of the method")
            end,
        },
        {
            Name = "refuses a hook that it cannot install",
            Level = "Strict",
            Expect = "an object without a metatable or a hook that is not a function gives an error or nil, never a function",
            Fix = "Check with luaL_checktype that the hook is a function, and raise an error if lua_getmetatable finds nothing",
            Run = function(Test: Test)
                local Object = NewObject(Metamethods.NewMetamethod("Original"))
                local Success: boolean, Result: unknown = Test:Try(Test.Target, {}, "__index", Closures.Echo("Hooked"))

                Test:False(Success and type(Result) == "function", "a table without a metatable gives a function")
                Success, Result = Test:Try(Test.Target, Object, "__index", 5)
                Test:False(Success and type(Result) == "function", "a number as the hook gives a function")
                Test:Equal(Object.Key, "Original:Key", "the field after the refused hook")
            end,
        },
    },
}

return Definition
