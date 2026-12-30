local Compile = require("@finalUNC/Support/Closures/Compile")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Function = ExecutorTypes.Function
type Table = ExecutorTypes.Table

local Metatable = {}

function Metatable.GameMeta(Test: Types.TestBase): Table
    local Success: boolean, Meta: any = pcall(Test:Need("getrawmetatable"), game)

    if not Success or type(Meta) ~= "table" or type(rawget(Meta, "__index")) ~= "function" then
        Test:Skip("getrawmetatable does not return the metatable of game, so fix getrawmetatable first")
    end

    return Meta
end

function Metatable.OldTable(Test: Types.TestBase): Table
    local What: string = "a table whose metatable was locked before the executor started"
    local Module = Lobby.NeedFixture(Test, "Shared", "Modules.Tables", What)

    return GameModules.Need(Test, Module).Locked
end

function Metatable.NewProxy(Handler: Function): any
    local Proxy: any = newproxy(true)

    getmetatable(Proxy).__namecall = Handler

    return Proxy
end

function Metatable.NewCall(): ((Object: any, ...any) -> ...any, string)
    local Name: string = Values.RandomName()
    local Chunk = Compile.Try(`local Object = ... return Object:{Name}(select(2, ...))`)

    if Chunk then
        return Chunk, Name
    end

    return function(Object: any, ...: any): ...any
        return Object:Kestrel(...)
    end, "Kestrel"
end

function Metatable.EngineNamecall(Test: Types.TestBase): Function
    local Game, Folder: any = Witness.Game(Test), Test:Make("Folder")
    local Before: Function? = nil

    local function Call(): ()
        Folder:Kestrel()
    end

    Game.xpcall(Call, function(): ()
        local Level: number, Current: Function? = 2, Game.debug.info(2, "f")

        while Current and Current ~= Call do
            Level += 1
            Before, Current = Current, Game.debug.info(Level, "f")
        end
    end)

    return Before or Test:Skip("the error of an unknown method does not show the __namecall function of the engine")
end

return Metatable
