local Env = require("@finalUNC/Core/Env")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

local Protos = {}

function Protos.Call(Action: (...any) -> ...any, ...: any): ...any
    return Action(...)
end

function Protos.GetProto(Test: Types.Test, Outer: (...any) -> ...any, Index: number): any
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

function Protos.GameSample(Test: Types.Test): any
    if Lobby.Exists() then
        local Outer = Judge.Sealed(Test).Outer

        return {
            Outer = Outer,
            Read = function(): any
                return Outer()()
            end,
        }
    end

    local GetFlag = Judge.NeedDefault(Test, "FlagUtil", "CommonUtils", "getUserFlag")

    if not CanUndoHook() then
        Test:Unproven("restoreproto does not undo a hook here, so finalUNC changes no function of this game")
    end

    return {
        Outer = GetFlag,
        Read = function(): any
            return GetFlag("UserFinalFlag")
        end,
    }
end

function Protos.Prove(Test: Types.Test): ()
    if Lobby.Exists() then
        Protos.GetProto(Test, Judge.Sealed(Test).Outer, 1)
    end
end

local function HookAndRead(Test: Types.Test, Outer: (...any) -> ...any, Index: number, Read: () -> any): any
    local Proto = Protos.GetProto(Test, Outer, Index)
    local Success: boolean = pcall(Test:Need("hookproto"), Proto, function(): any
        return "Hooked"
    end)

    if not Success or Read() ~= "Hooked" then
        Test:Skip("this check also needs a hookproto that works")
    end

    return Proto
end

function Protos.HookInner(Test: Types.Test, Outer: (...any) -> ...any, Index: number): any
    return HookAndRead(Test, Outer, Index, function(): any
        local Inner: any = select(Index, Outer(5))

        return Inner()
    end)
end

function Protos.HookSample(Test: Types.Test, Sample: any): any
    return HookAndRead(Test, Sample.Outer, 1, Sample.Read)
end

return Protos
