local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local HookFix: string =
    "Save the identity and the capabilities of the thread before the hook runs, and put both back on each way out. A hook runs in the thread that called the function. If that is a game script, the script keeps the rights of the executor after the call"
local WrapFix: string =
    "Do not raise the identity of the thread that calls a newcclosure function. If you must, save the old identity and capabilities in the C function and put both back before you return, raise the error again, or yield"

local function Hooked(Test: Types.Test, Hook: () -> ()): () -> ()
    local First: string, Second: string, Third: string = Test:Random(), Test:Random(), Test:Random()

    local function Target(): (string, string, string)
        return First, Second, Third
    end

    Hooks.Replace(Test, Target, Hook)

    return function(): ()
        Target()
    end
end

local function Wrapped(Test: Types.Test, Action: () -> ()): () -> ()
    local Wrap: ExecutorTypes.Function = Test:Need("newcclosure")
    local Success: boolean, Copy: any = pcall(Wrap, Action)

    if Success and type(Copy) == "function" then
        return Copy
    end

    return Test:Skip("newcclosure does not wrap a function, and its own entry reports that")
end

local function Survives(
    Test: Types.Test,
    What: string,
    Make: (Test: Types.Test, Body: () -> ()) -> () -> (),
    Body: () -> ()
): ()
    local Ran: boolean = false

    local Action: () -> () = Make(Test, function(): ()
        Ran = true
        Body()
    end)

    Vulnerabilities.KeepsIdentity(Test, What, Action)

    if not Ran then
        Test:Skip("the function did not run in a thread with identity 2, so this check proves nothing")
    end
end

local function Nothing(): () end

local function Raise(): ()
    error("finalUNC test error", 0)
end

local function Wait(): ()
    task.wait()
end

local Arguments: { [string]: (Object: Folder) -> ...unknown } = {
    getgenv = Nothing,
    getrenv = Nothing,
    gethui = Nothing,
    getinstances = Nothing,
    identifyexecutor = Nothing,
    checkcaller = Nothing,
    getcallingscript = Nothing,
    getnamecallmethod = Nothing,
    getnilinstances = Nothing,
    getscripts = Nothing,
    getrunningscripts = Nothing,
    compareinstances = function(Object: Folder): ...unknown
        return Object, Object
    end,
    getrawmetatable = function(): ...unknown
        return game
    end,
    cloneref = function(Object: Folder): ...unknown
        return Object
    end,
    getconnections = function(Object: Folder): ...unknown
        return Object.Changed
    end,
    gethiddenproperty = function(Object: Folder): ...unknown
        return Object, "Name"
    end,
    isscriptable = function(Object: Folder): ...unknown
        return Object, "Name"
    end,
}

local Definition: Types.Definition = {
    Name = "Identity stays with its thread",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops game scripts from keeping the rights of the executor after a hook or an executor function",
    Signature = "the identity of a thread before and after a call",
    Cases = {
        {
            Name = "another thread gives no rights",
            Level = "Core",
            Expect = "a thread with identity 2 still has identity 2 after another thread sets identity 8",
            Fix = "Write the identity and the capabilities to the data of the lua_State that calls setthreadidentity. A C++ global, or the main thread of the VM, gives the new rights to each script",
            Run = function(Test: Types.Test)
                local SetIdentity = Test:Need("setthreadidentity")

                Vulnerabilities.KeepsIdentity(Test, "a change of the identity in another thread", function()
                    task.spawn(function()
                        SetIdentity(8)
                    end)
                end)
            end,
        },
        {
            Name = "a hook gives no rights to its caller",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a thread with identity 2 still has identity 2 after it calls a hooked function`,
            Fix = HookFix,
            Run = function(Test: Types.Test)
                Survives(Test, "a call of a hooked function", Hooked, Nothing)
            end,
        },
        {
            Name = "a hook with an error gives no rights",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a thread with identity 2 still has identity 2 after a hook raises an error`,
            Fix = `{HookFix}. An error skips the lines after the call, so restore in a protected call or in a C++ destructor`,
            Run = function(Test: Types.Test)
                Survives(Test, "an error in a hook", Hooked, Raise)
            end,
        },
        {
            Name = "a hook that waits gives no rights",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a thread with identity 2 still has identity 2 after a hook waits for one frame`,
            Fix = `{HookFix}. A yield leaves the C function before the call is done, so also restore in the continuation`,
            Run = function(Test: Types.Test)
                Survives(Test, "a wait in a hook", Hooked, Wait)
            end,
        },
        {
            Name = "newcclosure gives no rights to its caller",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a thread with identity 2 still has identity 2 after it calls a newcclosure function`,
            Fix = WrapFix,
            Run = function(Test: Types.Test)
                Survives(Test, "a call of a newcclosure function", Wrapped, Nothing)
            end,
        },
        {
            Name = "newcclosure with an error gives no rights",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a thread with identity 2 still has identity 2 after a newcclosure function raises an error`,
            Fix = WrapFix,
            Run = function(Test: Types.Test)
                Survives(Test, "an error in a newcclosure function", Wrapped, Raise)
            end,
        },
        {
            Name = "newcclosure that waits gives no rights",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a thread with identity 2 still has identity 2 after a newcclosure function waits for one frame`,
            Fix = WrapFix,
            Run = function(Test: Types.Test)
                Survives(Test, "a wait in a newcclosure function", Wrapped, Wait)
            end,
        },
        {
            Name = "executor functions give no rights to their caller",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}a thread with identity 2 still has identity 2 after it calls common executor functions`,
            Fix = "Find the named function and put the identity and the capabilities back before it returns. Functions that work in CoreGui often raise the identity for a moment. A hook can call them in the thread of a game script",
            Run = function(Test: Types.Test)
                local Object, Names: { string } = Test:Make("Folder"), {}

                for Name: string in Arguments do
                    if type(Test:Has(Name)) == "function" then
                        table.insert(Names, Name)
                    end
                end

                table.sort(Names)

                for _, v: string in Names do
                    Vulnerabilities.KeepsIdentity(Test, `a call of {v}`, function(): ()
                        Test:Has(v)(Arguments[v](Object))
                    end)
                end

                if #Names == 0 then
                    Test:Skip("this executor has none of the functions that this check calls")
                end
            end,
        },
    },
}

return Definition
