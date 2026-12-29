local Compatibility = require("@finalUNC/Support/Compatibility")
local EchoServers = require("@finalUNC/Support/EchoServers")
local Threads = require("@finalUNC/Support/Threads")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

local function NeedRights(Test: Types.Test): any
    if not Compatibility.Rights().IsRoblox then
        pcall(Test:Has("setthreadidentity"), 8)
    end

    local Rights = Compatibility.Rights()

    if not Rights.Identity and not Rights.IsRoblox then
        Test:Skip(
            "this script has no identity function and no rights of a Roblox script, so there is nothing to compare"
        )
    end

    return Rights
end

local function KeepsRights(Rights: any, Result: any): boolean
    return Result.Identity == Rights.Identity and (Result.IsRoblox or not Rights.IsRoblox)
end

local function NeedStart(Test: Types.Test, Rights: any, Seen: { [string]: any }): ()
    Test:Until(function()
        return Seen.Start
    end)

    if not Seen.Start or not KeepsRights(Rights, Seen.Start) then
        Test:Skip(
            "a plain event function does not have the rights of the script, and another check of this entry reports that"
        )
    end
end

local function Compare(Test: Types.Test, Rights: any, Seen: { [string]: any }, Ways: { string }): ()
    Test:Until(function()
        for _, v: string in Ways do
            if not Seen[v] then
                return false
            end
        end

        return true
    end)

    local Lost: { string } = {}

    for _, v: string in Ways do
        local Result: any = Seen[v]

        if not Result then
            Test:Fail(`the function for {v}`, "a function that ran", "a function that never ran")
        end

        if not KeepsRights(Rights, Result) then
            table.insert(Lost, `{v} (identity {tostring(Result.Identity)})`)
        end
    end

    Test:Equal(
        table.concat(Lost, ", "),
        "",
        `the places without the rights of the script, which has identity {tostring(Rights.Identity)}`
    )
end

local function FindWait(Test: Types.Test): () -> ...any
    local Read, Request = Test:Find("readfileasync"), Test:Find("request")

    if not Read and not Request then
        Test:Skip("this executor has no function that waits, such as readfileasync or request")
    end

    if not Read then
        return function(): ...any
            return Request({
                Url = `{EchoServers.Hosts[1]}/get`,
                Method = "GET",
            })
        end
    end

    local Path: string = Test:Path(".txt")

    Test:Runs("writefile, which this check needs", Test:Need("writefile"), Path, Path)

    return function(): ...any
        return Read(Path)
    end
end

local Definition: Types.Definition = {
    Name = "Threads and signals keep their rights",
    Category = "Compatibility",
    Tier = "Extended",
    Virtual = true,
    Purpose = "Makes sure that code which starts later, in a thread or for an event, has the same rights as the script that made it",
    Signature = "Signal:Connect(Function), task.spawn(Function), Bindable.OnInvoke = Function",
    Cases = {
        {
            Name = "new threads have the rights of the script",
            Level = "Core",
            Expect = "the identity and the access to Roblox methods are the same in task.spawn, task.defer, task.delay and coroutine.wrap",
            Fix = "Copy the identity and the capabilities from the parent thread in the userthread callback of Luau. A new lua_State without them gets the rights of a game script",
            Run = function(Test: Types.Test)
                local Rights, Seen: { [string]: any } = NeedRights(Test), {}

                local function Save(Name: string): ()
                    Seen[Name] = Compatibility.Rights()
                end

                task.spawn(Save, "task.spawn")
                task.defer(Save, "task.defer")
                task.delay(0, Save, "task.delay")
                coroutine.wrap(Save)("coroutine.wrap")
                Compare(Test, Rights, Seen, { "task.spawn", "task.defer", "task.delay", "coroutine.wrap" })
            end,
        },
        {
            Name = "event functions have the rights of the script",
            Level = "Core",
            Expect = "the identity and the access to Roblox methods are the same in Connect, Once, after Wait and in a function that Roblox calls on each frame",
            Fix = "Roblox starts each event function in a new thread from the thread that connected it. Set the identity and the capabilities on your script thread before it runs its first line, not after it",
            Run = function(Test: Types.Test)
                local Rights, Seen: { [string]: any } = NeedRights(Test), {}
                local Event = Test:Make("BindableEvent")
                local Heartbeat: RBXScriptConnection = game:GetService("RunService").Heartbeat:Connect(function()
                    Seen.Heartbeat = Seen.Heartbeat or Compatibility.Rights()
                end)

                Test:Defer(function()
                    Heartbeat:Disconnect()
                end)
                Event.Event:Connect(function()
                    Seen.Connect = Compatibility.Rights()
                end)
                Event.Event:Once(function()
                    Seen.Once = Compatibility.Rights()
                end)
                task.spawn(function()
                    Event.Event:Wait()
                    Seen.Wait = Compatibility.Rights()
                end)
                Event:Fire()
                Compare(Test, Rights, Seen, { "Connect", "Once", "Wait", "Heartbeat" })
            end,
        },
        {
            Name = "an event function keeps its rights after a wait",
            Level = "Strict",
            Expect = "the identity and the access to Roblox methods are still the same after task.wait in an event function",
            Fix = "Keep the identity in the data of the thread and set the capabilities each time the thread continues. A global value belongs to the thread that ran last",
            Run = function(Test: Types.Test)
                local Rights, Seen: { [string]: any } = NeedRights(Test), {}
                local Event = Test:Make("BindableEvent")

                Event.Event:Connect(function()
                    Seen.Start = Compatibility.Rights()
                    task.wait()
                    Seen["the event function"] = Compatibility.Rights()
                end)
                Event:Fire()
                NeedStart(Test, Rights, Seen)
                Compare(Test, Rights, Seen, { "the event function" })
            end,
        },
        {
            Name = "a callback keeps its rights when a game script calls it",
            Level = "Strict",
            Expect = "OnInvoke and a connected function have the rights of the script that made them, also if the caller has only identity 2",
            Fix = "Take the rights from the thread that set the callback, not from the thread that calls Invoke or Fire. Remote spies call their own BindableFunction from the thread of the game and need this",
            Run = function(Test: Types.Test)
                local Rights, Seen: { [string]: any } = NeedRights(Test), {}
                local Event, Callback = Test:Make("BindableEvent"), Test:Make("BindableFunction")

                Event.Event:Connect(function()
                    Seen[Seen.Start and "Connect" or "Start"] = Compatibility.Rights()
                end)
                Event:Fire()
                NeedStart(Test, Rights, Seen)
                Callback.OnInvoke = function()
                    Seen.OnInvoke = Compatibility.Rights()
                end
                Witness.Run(Test, function()
                    Event:Fire()
                    Callback:Invoke()
                end)
                Compare(Test, Rights, Seen, { "Connect", "OnInvoke" })
            end,
        },
        {
            Name = "coroutine.finally works after a wait in an executor function",
            Level = "Strict",
            Timeout = 20,
            Expect = "the function from coroutine.finally gets finished and the result of a thread that waited in readfileasync or request",
            Fix = "Continue the thread with the task scheduler of Roblox, which calls the function by itself. If you call lua_resume yourself, ask lua_hasfinalizers when the thread ends, and run the function that lua_pushfinalizerfunction gives",
            Run = function(Test: Types.Test)
                Threads.CheckFinally(Test, FindWait(Test))
            end,
        },
    },
}

return Definition
