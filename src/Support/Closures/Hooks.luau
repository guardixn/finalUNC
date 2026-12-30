local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Function = ExecutorTypes.Function

export type Trap = {
    Answer: string,
    Plain: unknown,
    Hook: Function,
    SetOriginal: (Original: Function?) -> (),
    Read: () -> unknown,
}

local Hooks = {
    Method = ("").reverse,
}

local Proven: { [Function]: boolean } = {}

function Hooks.Restore(Target: Function): ()
    pcall(Env.Find("restorefunction"), Target)
end

function Hooks.NewTrap(): Trap
    local Question: string, Answer: string = Values.RandomName(), Values.RandomName()
    local Next: Function? = nil

    local function Read(): unknown
        local _, Result: unknown = pcall(function(): string?
            local Called, Saved = Question:reverse(), Hooks.Method(Question)

            return Called == Saved and Called or nil
        end)

        return Result
    end

    return {
        Answer = Answer,
        Plain = Read(),
        Hook = function(Text: unknown, ...: any): ...any
            local Original: Function? = Next

            if Text == Question or not Original then
                return Answer
            end

            return Original(Text, ...)
        end,
        SetOriginal = function(Original: Function?): ()
            Next = Original
        end,
        Read = Read,
    }
end

function Hooks.SetTrap(Test: Types.Test): (Trap, () -> ())
    local Hook: Function, Trap = Test:Need("hookfunction"), Hooks.NewTrap()
    local Success: boolean, Original: any = pcall(Hook, Hooks.Method, Trap.Hook)

    local function Remove(): ()
        if Trap.Read() == Trap.Answer then
            Hooks.Restore(Hooks.Method)
        end

        if Trap.Read() == Trap.Answer then
            pcall(Hook, Hooks.Method, Original)
        end
    end

    Trap.SetOriginal(Success and type(Original) == "function" and Original or nil)
    Test:Defer(Remove)

    if Trap.Read() ~= Trap.Answer then
        Test:Skip(
            "hookfunction does not change string.reverse for the VM, so this check proves nothing. See its own result"
        )
    end

    return Trap, Remove
end

function Hooks.Need(Test: Types.Test): Function
    local Hook: Function = Test:Need("hookfunction")

    if not Proven[Hook] then
        local _, Remove = Hooks.SetTrap(Test)

        Remove()
        Proven[Hook] = true
    end

    return Hook
end

function Hooks.Prove(Test: Types.Test): ()
    Hooks.Need(Test)
end

function Hooks.Replace(Test: Types.Test, Target: Function, Hook: Function, What: string?): Function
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

function Hooks.NeedResult(Test: Types.Test, Target: Function, Argument: unknown, Want: unknown): ()
    local Success: boolean, Result: unknown = pcall(Target, Argument)

    if not Success or Result ~= Want then
        Test:Skip("this check also needs a hookfunction that works")
    end
end

return Hooks
