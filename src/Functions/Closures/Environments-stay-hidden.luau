local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

type Entry = {
    Name: string,
    Function: (...any) -> ...any,
}

local function ExecutorFunctions(Test: Types.Test): { Entry }
    local List: { Entry } = {}

    Test:Need("getgenv")

    for _, v: string in Env.FunctionNames() do
        local Found: any, Name: string? = Env.Find(v)

        if type(Found) == "function" and Name then
            table.insert(List, {
                Name = Name,
                Function = Found,
            })
        end
    end

    return List
end

local function IsNative(Target: (...any) -> ...any): boolean
    return debug.info(Target, "s") == "[C]"
end

local function PrivateKey(Environment: any, Public: { any }): string?
    for Key: any in next, Environment do
        local IsKnown: boolean = false

        for _, v: any in Public do
            IsKnown = IsKnown or v[Key] ~= nil
        end

        if not IsKnown then
            return tostring(Key)
        end
    end

    return nil
end

local Definition: Types.Definition = {
    Name = "Environments stay hidden",
    Category = "Closures",
    Tier = "Extended",
    Virtual = true,
    Purpose = "Checks that getfenv and setfenv do not open the private environment of the executor",
    Signature = "getfenv(ExecutorFunction): {[string]: any}",
    Cases = {
        {
            Name = "has native functions",
            Level = "Core",
            Expect = "for debug.info of a game script, at least one function of the executor is a C function",
            Fix = "Register the functions of the executor with lua_pushcclosurek. getfenv shows the environment of each Luau function, and only a C function has nothing to show. A list of Luau wrappers around the functions of Roblox is not an executor",
            Run = function(Test: Types.Test)
                local Game, Natives: number = Witness.Game(Test), 0

                for _, v: Entry in ExecutorFunctions(Test) do
                    Natives += Witness.IsNative(Game, v.Function) and 1 or 0
                end

                Test:True(Natives > 0, "whether a function of the executor is a C function for a game script")
            end,
        },
        {
            Name = "getfenv shows no private values",
            Level = "Core",
            Expect = "getfenv of an executor function gives a table without any key that the script does not already know",
            Fix = "A script that gets your private environment can read and replace your internal functions. Register native C functions, or set the environment of each Luau function to the table that getgenv returns",
            Run = function(Test: Types.Test)
                local GetGame = Test:Find("getrenv")
                local Public: { any } = { getfenv(), getfenv(0), Test:Need("getgenv")(), GetGame and GetGame() or {} }
                local Luau: number = 0

                for _, v: Entry in ExecutorFunctions(Test) do
                    local Environment: any = getfenv(v.Function)

                    Luau += IsNative(v.Function) and 0 or 1
                    Test:Equal(PrivateKey(Environment, Public), nil, `the first unknown key in getfenv({v.Name})`)
                end

                if Luau > 0 then
                    Test:Note(`{Luau} executor functions are Luau functions. No standard forbids this`)
                end
            end,
        },
        {
            Name = "native functions have the environment of the caller",
            Level = "Strict",
            Expect = "getfenv of a C function gives the same table as getfenv(0)",
            Fix = "In Luau, getfenv gives L->gt for each C function. If you replace getfenv, keep this rule and do not return the env field of the closure",
            Run = function(Test: Types.Test)
                for _, v: Entry in ExecutorFunctions(Test) do
                    if IsNative(v.Function) then
                        Test:True(rawequal(getfenv(v.Function), getfenv(0)), `whether getfenv({v.Name}) is getfenv(0)`)
                    end
                end

                if Test.Asserts == 0 then
                    Test:Skip("this executor has no native function")
                end
            end,
        },
        {
            Name = "setfenv refuses native functions",
            Level = "Strict",
            Expect = "setfenv with a C function of the executor raises an error, as in Luau",
            Fix = "Do not replace setfenv with a version that writes the env field of a C closure. The error is in luaB_setfenv",
            Run = function(Test: Types.Test)
                for _, v: Entry in ExecutorFunctions(Test) do
                    if IsNative(v.Function) then
                        Test:Rejects(`setfenv with {v.Name}`, setfenv, v.Function, getfenv(0))
                    end
                end

                if Test.Asserts == 0 then
                    Test:Skip("this executor has no native function")
                end
            end,
        },
    },
}

return Definition
