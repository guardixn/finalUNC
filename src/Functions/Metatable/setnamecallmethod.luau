local Metatable: {[string]: any} = Import("Support/Metatable")
local Values: {[string]: any} = Import("Core/Values")

return {
    Name = "setnamecallmethod",
    Category = "Metatable",
    Tier = "Extended",
    Aliases = {"set_namecall_method"},
    Lane = "Hooks",
    Purpose = "Changes the method name of the current __namecall call",
    Signature = "setnamecallmethod(Method: string): ()",
    Cases = {
        {
            Name = "changes the current method name",
            Level = "Core",
            Expect = "getnamecallmethod returns the new name inside the same metamethod call",
            Fix = "Write the string to L->namecall. The field needs a TString, so take the string from the Luau stack or from luaS_new, and not a char pointer",
            Run = function(Test: any)
                local Get: any, New: string = Test:Need("getnamecallmethod"), Values.RandomName()
                local Proxy: any = Metatable.NewProxy(function()
                    Test.Target(New)

                    return Get()
                end)

                Test:Equal(Proxy:Merlin(), New, "the result of getnamecallmethod after the change")
            end
        },
        {
            Name = "the engine runs the new method",
            Level = "Core",
            Expect = "after setnamecallmethod(\"GetFullName\"), the __namecall function that Luau itself calls for an Instance runs GetFullName",
            Fix = "Write to L->namecall. The engine reads this field with lua_namecallatom, so a name that only your own getnamecallmethod or a wrapper of __namecall knows does not change the method",
            Run = function(Test: any)
                local Folder: any = Test:Make("Folder", {Name = Values.RandomName()})
                local Call: any = Metatable.EngineNamecall(Test)
                local Proxy: any = Metatable.NewProxy(function()
                    Test.Target("GetFullName")

                    return Call(Folder)
                end)
                local Result: any = Test:Runs("the call of the engine function", function()
                    return Proxy:Merlin()
                end)

                Test:Equal(Result, Folder:GetFullName(), "the result of the method that the engine ran")
            end
        },
        {
            Name = "the metamethod of game uses the new name",
            Level = "Core",
            Expect = "the __namecall metamethod of game runs GetFullName after setnamecallmethod(\"GetFullName\")",
            Fix = "Change L->namecall itself. A saved name that only getnamecallmethod reads does not reach the engine, because the engine calls lua_namecallatom",
            Run = function(Test: any)
                local Folder: any = Test:Make("Folder", {Name = Values.RandomName()})
                local Call: any = Metatable.GameMeta(Test).__namecall
                local Want: string = Folder:GetFullName()

                local Proxy: any = Metatable.NewProxy(function()
                    Test.Target("GetFullName")

                    return Call(Folder)
                end)
                local Result: any = Test:Runs("the call of the original __namecall", function()
                    return Proxy:Merlin()
                end)

                Test:Equal(Result, Want, "the result of the method that the engine ran")
            end
        },
        {
            Name = "changes only the current call",
            Level = "Strict",
            Expect = "the next colon call has its own method name again",
            Fix = "Do not keep the new name in a variable that has priority over L->namecall. The VM writes that field at each colon call",
            Run = function(Test: any)
                local Get: any = Test:Need("getnamecallmethod")
                local Old: string = Values.RandomName()
                local First: any = Metatable.NewProxy(function()
                    Test.Target(Old)

                    return Get()
                end)
                local Second: any = Metatable.NewProxy(function()
                    return Get()
                end)

                Test:Equal(First:Kestrel(), Old, "the name inside the changed call")
                Test:Equal(Second:Merlin(), "Merlin", "the name inside the next call")
            end
        },
        {
            Name = "changes only the calling thread",
            Level = "Strict",
            Expect = "a thread that changed the name and then yielded still has that name after another thread made a colon call",
            Fix = "Write to the lua_State that calls you, and call luaC_threadbarrier(L) before the write, so the collector keeps the string while the thread waits",
            Run = function(Test: any)
                local Get: any = Test:Need("getnamecallmethod")
                local Kept: string = Values.RandomName()
                local First: any = Metatable.NewProxy(function()
                    Test.Target(Kept)
                    coroutine.yield()

                    return Get()
                end)
                local Second: any = Metatable.NewProxy(function()
                    return Get()
                end)
                local Thread: thread = coroutine.create(function()
                    return First:Kestrel()
                end)

                coroutine.resume(Thread)

                Test:Equal(Second:Merlin(), "Merlin", "the name in the other thread")
                Test:Equal(
                    select(2, coroutine.resume(Thread)),
                    Kept,
                    "the name in the thread that made the change"
                )
            end
        },
        {
            Name = "wrong argument does no damage",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a call with a table raises an error or does nothing, and the method name stays",
            Fix = "Start with luaL_checktype(L, 1, LUA_TSTRING). Without it, the pointer of another object goes into L->namecall",
            Run = function(Test: any)
                local Get: any = Test:Need("getnamecallmethod")
                local Proxy: any = Metatable.NewProxy(function()
                    pcall(Test.Target, {})

                    return Get()
                end)

                Test:Equal(Proxy:Merlin(), "Merlin", "the method name after a call with a table")
            end
        }
    }
}