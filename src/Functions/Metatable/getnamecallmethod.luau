local Judge = require("@finalUNC/Support/Proof/Judge")
local Metatable = require("@finalUNC/Support/Closures/Metatable")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getnamecallmethod">

local Definition: Types.Definition = {
    Name = "getnamecallmethod",
    Category = "Metatable",
    Tier = "Standard",
    Lane = "Hooks",
    Aliases = { "get_namecall_method" },
    Purpose = "Returns the name of the method that called the __namecall metamethod",
    Signature = "getnamecallmethod(): string?",
    Cases = {
        {
            Name = "returns the method name",
            Level = "Core",
            Expect = "inside a __namecall metamethod the result is the name after the colon, and no hook is needed",
            Fix = "Push the text from lua_namecallatom(L, nullptr), which reads L->namecall. A name that only your own hook of game's __namecall saves is missing for other userdata",
            Run = function(Test: Test)
                local Proxy = Metatable.NewProxy(function()
                    return Test.Target()
                end)

                local Call, Name: string = Metatable.NewCall()

                Test:Equal(Call(Proxy), Name, "the return value inside __namecall")
            end,
        },
        {
            Name = "follows each call",
            Level = "Core",
            Expect = "two calls with different method names give two different results",
            Fix = "Read L->namecall at each call. Do not save the first name",
            Run = function(Test: Test)
                local Proxy = Metatable.NewProxy(function()
                    return Test.Target()
                end)

                local Call, Name: string = Metatable.NewCall()

                Test:Equal(Call(Proxy), Name, "the return value for the first method")
                Test:Equal(Proxy:Merlin(), "Merlin", "the return value for the second method")
                Test:Equal(Call(Proxy), Name, "the return value for the first method again")
            end,
        },
        {
            Name = "leaves the arguments alone",
            Level = "Strict",
            Expect = "the metamethod receives the object and each argument, and a text argument is not taken as the method name",
            Fix = "Read the name from L->namecall, not from the stack, and leave the stack of the caller as it is",
            Run = function(Test: Test)
                local Proxy = Metatable.NewProxy(function(...: any)
                    local Name = Test.Target()

                    return Name, ...
                end)
                local Call, Method: string = Metatable.NewCall()
                local Results = table.pack(Call(Proxy, "WrongName", nil, 3))

                Test:Equal(Results[1], Method, "the return value inside __namecall")
                Test:Equal(Results.n, 5, "the number of values, which are the name, the object and three arguments")
                Test:True(rawequal(Results[2], Proxy), "whether the first argument is the object")
                Test:Equal(Results[3], "WrongName", "the text argument")
                Test:Equal(Results[4], nil, "the nil argument")
                Test:Equal(Results[5], 3, "the number argument")
            end,
        },
        {
            Name = "returns nil without a method",
            Level = "Strict",
            Expect = "a new thread that never used a colon call gets nil, and there is no error",
            Fix = "lua_namecallatom returns NULL when L->namecall is empty. Test for NULL and push nil, because luaS_new and strlen crash on NULL",
            Run = function(Test: Test)
                local Thread: thread = coroutine.create(function()
                    return pcall(Test.Target)
                end)
                local _: boolean, Success: boolean, Result = coroutine.resume(Thread)

                Test:Equal(Success or Result, true, "whether the call finished without an error")
                Test:Equal(Result, nil, "the return value in a new thread")
            end,
        },
        {
            Name = "keeps one name for each thread",
            Level = "Strict",
            Expect = "a metamethod that yields still gets its own method name after another thread made a different colon call",
            Fix = "Use the namecall field of the lua_State that calls you. One C++ global for all threads holds the name of the last call",
            Run = function(Test: Test)
                local Proxy = Metatable.NewProxy(function()
                    coroutine.yield()

                    return Test.Target()
                end)
                local Call, Name: string = Metatable.NewCall()
                local First: thread, Second: thread =
                    coroutine.create(Call), coroutine.create(function()
                        return Proxy:Merlin()
                    end)

                coroutine.resume(First, Proxy)
                coroutine.resume(Second)

                Test:Equal(select(2, coroutine.resume(First)), Name, "the return value in the first thread")
                Test:Equal(select(2, coroutine.resume(Second)), "Merlin", "the return value in the second thread")
            end,
        },
        {
            Name = "works in a function that the metamethod calls",
            Level = "Strict",
            Expect = "a helper function and pcall inside the metamethod get the same method name",
            Fix = "Read the field of the running lua_State. Do not search a fixed stack level for the __namecall function",
            Run = function(Test: Test)
                local function Helper(): (boolean, string?)
                    return pcall(Test.Target)
                end

                local Proxy = Metatable.NewProxy(function()
                    local Success: boolean, Name = Helper()

                    return Success and Name
                end)

                local Call, Method: string = Metatable.NewCall()

                Test:Equal(Call(Proxy), Method, "the return value in a nested call")
            end,
        },
        {
            Name = "works inside newcclosure",
            Level = "Strict",
            Expect = "a __namecall metamethod that newcclosure wrapped gets the method name",
            Fix = "If the wrapper runs the Luau function in another lua_State, copy the field first with Inner->namecall = L->namecall. Hooks are usually wrapped in this way",
            Run = function(Test: Test)
                local Wrap = Test:Need("newcclosure")
                local Proxy = Metatable.NewProxy(Wrap(function()
                    return (Test.Target())
                end))

                local Call, Name: string = Metatable.NewCall()

                Test:Equal(Call(Proxy), Name, "the return value inside a wrapped metamethod")
            end,
        },
        {
            Name = "names the method that a game script calls",
            Level = "Core",
            Expect = "in a __namecall hook, the name is GetAttribute while a game script calls this method, and the game script gets the text of the hook",
            Fix = "Read the method name of the thread that runs the hook. In a call of the game, this is the thread of the game script",
            Run = function(Test: Test)
                local Text: string = Judge.Mark(Test, "HookNamecall")
                local Hook, Original: any = Test:Need("hookmetamethod"), nil

                Test:Defer(function(): ()
                    if type(Original) == "function" then
                        Hook(game, "__namecall", Original)
                    end
                end)
                Original = Hook(game, "__namecall", function(Self: Instance, ...: any): ...any
                    local Method: unknown = Test.Target()

                    if (...) == "Secret" and Method == "GetAttribute" and Self.Name == "TestbedPrivate" then
                        return Text
                    end

                    return Original(Self, ...)
                end)

                if type(Original) ~= "function" then
                    Test:Skip(
                        "this check needs hookmetamethod, which does not return the original here. See its own result"
                    )
                end

                Test:True(Judge.Seen(Test, "HookNamecall"), "whether the game script got the text of the hook")
            end,
        },
        {
            Name = "keeps the casing of the script",
            Level = "Strict",
            Expect = "for findFirstChild and FindFirstChild, the result has exactly the letters that the script wrote",
            Fix = "Push the text of L->namecall as it is. A lookup in the list of the real methods gives the official casing, and a hook that compares names then works in another way",
            Run = function(Test: Test)
                local Proxy: any = Metatable.NewProxy(function()
                    return Test.Target()
                end)

                Test:Equal(Proxy:FindFirstChild("a"), "FindFirstChild", "the name for FindFirstChild")
                Test:Equal(Proxy:findFirstChild("a"), "findFirstChild", "the name for findFirstChild")
            end,
        },
    },
}

return Definition
