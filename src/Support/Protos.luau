local Env: {[string]: any} = Import("Core/Env")
local Judge: {[string]: any} = Import("Support/Judge")
local Lobby: {[string]: any} = Import("Support/Lobby")

local Protos: {[string]: any} = {}

function Protos.Call(Action: (...any) -> ...any, ...: any): ...any
    return Action(...)
end

function Protos.GetProto(Test: any, Outer: (...any) -> ...any, Index: number): any
    local Success: boolean, Proto: any = pcall(Test:Need("debug.getproto"), Outer, Index)

    if not Success or Proto == nil then
        Test:Skip("this check also needs a debug.getproto that works, also for the functions of the game")
    end

    Test:Defer(function()
        pcall(Env.Find("restoreproto"), Proto)
    end)

    return Proto
end

local function CanUndoHook(): boolean
    local function Outer(Value: any): any
        return function(): any
            return Value
        end
    end

    local _, Proto: any = pcall(Env.Find("debug.getproto"), Outer, 1)

    pcall(Env.Find("hookproto"), Proto, function(): any
        return "Hooked"
    end)
    pcall(Env.Find("restoreproto"), Proto)

    return Protos.Call(Outer, 5)() == 5
end

function Protos.GameSample(Test: any): any
    if Lobby.Exists() then
        local Outer: any = Judge.Sealed(Test).Outer

        return {
            Outer = Outer,
            Read = function(): any
                return Outer()()
            end
        }
    end

    local GetFlag: any = Judge.NeedDefault(Test, "FlagUtil", "CommonUtils", "getUserFlag")

    if not CanUndoHook() then
        Test:Unproven("restoreproto does not undo a hook here, so finalUNC changes no function of this game")
    end

    return {
        Outer = GetFlag,
        Read = function(): any
            return GetFlag("UserFinalFlag")
        end
    }
end

function Protos.Prove(Test: any): ()
    if Lobby.Exists() then
        Protos.GetProto(Test, Judge.Sealed(Test).Outer, 1)
    end
end

local function HookAndRead(Test: any, Outer: (...any) -> ...any, Index: number, Read: () -> any): any
    local Proto: any = Protos.GetProto(Test, Outer, Index)
    local Success: boolean = pcall(Test:Need("hookproto"), Proto, function(): any
        return "Hooked"
    end)

    if not Success or Read() ~= "Hooked" then
        Test:Skip("this check also needs a hookproto that works")
    end

    return Proto
end

function Protos.HookInner(Test: any, Outer: (...any) -> ...any, Index: number): any
    return HookAndRead(Test, Outer, Index, function(): any
        local Inner: any = select(Index, Outer(5))

        return Inner()
    end)
end

function Protos.HookSample(Test: any, Sample: any): any
    return HookAndRead(Test, Sample.Outer, 1, Sample.Read)
end

return Protos