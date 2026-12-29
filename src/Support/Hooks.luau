local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Hooks = {
    Method = ("").reverse,
}

local Proven: { [any]: boolean } = {}

function Hooks.Restore(Target: any): ()
    pcall(Env.Find("restorefunction"), Target)
end

function Hooks.NewTrap(): any
    local Question: string, Answer: string = Values.RandomName(), Values.RandomName()
    local Trap: any = {
        Answer = Answer,
    }

    function Trap.Hook(Text: any, ...: any): ...any
        if Text == Question or type(Trap.Original) ~= "function" then
            return Answer
        end

        return Trap.Original(Text, ...)
    end

    function Trap.Read(): any
        local _, Result: any = pcall(function(): any
            local Called, Saved = Question:reverse(), Hooks.Method(Question)

            return Called == Saved and Called or nil
        end)

        return Result
    end

    Trap.Plain = Trap.Read()

    return Trap
end

local function RemoveTrap(Hook: any, Trap: any): ()
    if Trap.Read() ~= Trap.Answer then
        return
    end

    Hooks.Restore(Hooks.Method)

    if Trap.Read() == Trap.Answer then
        pcall(Hook, Hooks.Method, Trap.Original)
    end
end

function Hooks.SetTrap(Test: Types.Test): any
    local Hook, Trap = Test:Need("hookfunction"), Hooks.NewTrap()
    local Success: boolean, Original: any = pcall(Hook, Hooks.Method, Trap.Hook)

    Trap.Original = Success and Original

    function Trap.Remove(): ()
        RemoveTrap(Hook, Trap)
    end

    Test:Defer(Trap.Remove)

    if Trap.Read() ~= Trap.Answer then
        Test:Skip(
            "hookfunction does not change string.reverse for the VM, so this check proves nothing. See its own result"
        )
    end

    return Trap
end

function Hooks.Need(Test: Types.Test): any
    local Hook = Test:Need("hookfunction")

    if not Proven[Hook] then
        Hooks.SetTrap(Test).Remove()
        Proven[Hook] = true
    end

    return Hook
end

function Hooks.Replace(Test: Types.Test, Target: any, Hook: any, What: string?): any
    if Test.Definition.Name == "hookfunction" then
        Test:Defer(function(): ()
            Hooks.Restore(Target)
        end)

        local Original = Test:Runs(`the hookfunction call for {What or "the target"}`, Test.Target, Target, Hook)

        return Test:Type(Original, "function", `the return value of hookfunction for {What or "the target"}`)
    end

    local Success: boolean, Original: any = pcall(Hooks.Need(Test), Target, Hook)

    if not Success or type(Original) ~= "function" then
        Test:Skip("this check also needs a hookfunction that works")
    end

    Test:Defer(function(): ()
        Hooks.Restore(Target)
    end)

    return Original
end

function Hooks.NeedResult(Test: Types.Test, Target: any, Argument: any, Want: any): ()
    local Success: boolean, Result: any = pcall(Target, Argument)

    if not Success or Result ~= Want then
        Test:Skip("this check also needs a hookfunction that works")
    end
end

return Hooks
