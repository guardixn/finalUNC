local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

local Compile = {}

function Compile.Try(Source: string, Name: string?): (ExecutorTypes.Function?, unknown)
    local Success: boolean, Chunk: any, Problem: unknown = pcall(Env.Find("loadstring"), Source, Name)

    if not Success then
        return nil, Chunk
    end

    return type(Chunk) == "function" and Chunk or nil, Problem
end

function Compile.Need(Test: Types.TestBase, Source: string, Name: string?): ExecutorTypes.Function
    Test:Need("loadstring")

    local Chunk, Problem = Compile.Try(Source, Name)

    return Chunk or Test:Skip(`loadstring did not compile the code that this check needs: {tostring(Problem)}`)
end

return Compile
