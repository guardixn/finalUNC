local Environment: {[string]: any} = Import("Support/Environment")

return {
    Name = "getmenv",
    Category = "Environment",
    Tier = "Extended",
    Purpose = "Returns the global table of one loaded ModuleScript",
    Signature = "getmenv(Module: ModuleScript): {[any]: any}?",
    Cases = {
        {
            Name = "gives the environment of a loaded module",
            Level = "Core",
            Expect = "the result is the environment of the functions of the module, and its script global is the module. In the finalUNC lobby it has a global that the code of the module set",
            Fix = "Return the env field of the closures of the module, or the gt field of the thread that ran it. Do not build a new table and do not return the globals of the caller",
            Run = function(Test: any)
                Environment.CheckModule(Test)
            end
        },
        {
            Name = "gives each module its own environment",
            Level = "Strict",
            Expect = "two modules give two tables, and each table has its own script global",
            Fix = "Use the Instance pointer of the module as the key of the search. A cached last result or the first module that is found gives the wrong table",
            Run = function(Test: any)
                local Found: {any} = Environment.Modules(Test, 2)
                local First: any = Test:Type(
                    Test.Target(Found[1].Module),
                    "table",
                    "the environment of the first module"
                )
                local Second: any = Test:Type(
                    Test.Target(Found[2].Module),
                    "table",
                    "the environment of the second module"
                )

                Test:Equal(First.script, Found[1].Module, "the script global of the first module")
                Test:Equal(Second.script, Found[2].Module, "the script global of the second module")
            end
        },
        {
            Name = "agrees with getsenv",
            Level = "Strict",
            Expect = "getsenv gives the same table for the same module",
            Fix = "Let both functions use the same search. A module has exactly one environment",
            Run = function(Test: any)
                local GetEnvironment: any = Test:Need("getsenv")
                local Loaded: any = Environment.Modules(Test, 1)[1]
                local Success: boolean, Result: any = pcall(GetEnvironment, Loaded.Module)

                if not Success or type(Result) ~= "table" then
                    Test:Skip("getsenv gives no environment for a loaded ModuleScript")
                end

                Test:Equal(Test.Target(Loaded.Module), Result, "the table that getsenv gives")
            end
        },
        {
            Name = "gives nothing for a module that was never required",
            Level = "Strict",
            Expect = "a new ModuleScript has no environment, so the call raises an error or returns nil",
            Fix = "Only look for an existing environment. Do not make a table for a module that did not run",
            Run = function(Test: any)
                Test:GivesNone("a ModuleScript that was never required", Test.Target, Test:Make("ModuleScript"))
                Environment.NeedAnswer(Test)
            end
        },
        {
            Name = "runs no foreign code while it searches",
            Level = "Strict",
            Expect = "the search does not call metamethods of environments that it passes",
            Fix = "Read the script field of each candidate with lua_rawgetfield, and compare it only if it is an Instance. lua_getfield calls the __index function of a custom environment",
            Run = function(Test: any)
                Environment.CheckRawSearch(Test)
            end
        }
    }
}