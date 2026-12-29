local Compile: {[string]: any} = Import("Support/Compile")
local Values: {[string]: any} = Import("Core/Values")
local Witness: {[string]: any} = Import("Support/Witness")

local Metatable: {[string]: any} = {}

function Metatable.GameMeta(Test: any): any
    local Get: any = Test:Need("getrawmetatable")
    local Success: boolean, Meta: any = pcall(Get, game)

    if not Success or type(Meta) ~= "table" or type(rawget(Meta, "__index")) ~= "function" then
        Test:Skip("getrawmetatable does not return the metatable of game, so fix getrawmetatable first")
    end

    return Meta
end

function Metatable.NewProxy(Handler: (...any) -> ...any): any
    local Proxy: any = newproxy(true)

    getmetatable(Proxy).__namecall = Handler

    return Proxy
end

function Metatable.NewCall(): ((any, ...any) -> ...any, string)
    local Name: string = Values.RandomName()
    local Chunk: any = Compile.Try(`local Object = ... return Object:{Name}(select(2, ...))`)

    if Chunk then
        return Chunk, Name
    end

    return function(Object: any, ...: any): ...any
        return Object:Kestrel(...)
    end, "Kestrel"
end

function Metatable.EngineNamecall(Test: any): any
    local Game: any, Folder: any = Witness.Game(Test), Test:Make("Folder")
    local Before: any = nil

    local function Call(): ()
        Folder:Kestrel()
    end

    Game.xpcall(Call, function(): ()
        local Level: number, Current: any = 2, Game.debug.info(2, "f")

        while Current and Current ~= Call do
            Level += 1
            Before, Current = Current, Game.debug.info(Level, "f")
        end
    end)

    if type(Before) ~= "function" then
        Test:Skip("the error of an unknown method does not show the __namecall function of the engine")
    end

    return Before
end

return Metatable