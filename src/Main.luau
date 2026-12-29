local Env: {[string]: any} = Import("Core/Env")
local Flight: {[string]: any} = Import("Core/Flight")
local Session: {[string]: any} = Import("Core/Session")
local Settings: {[string]: any} = Import("Core/Settings")
local TestFiles: {[string]: any} = Import("Core/TestFiles")
local Values: {[string]: any} = Import("Core/Values")
local Definitions: {any} = Import("Definitions")

local Print: (...any) -> (), Warn: (...any) -> () = print, warn

local function DescribeCrash(Names: {string}): string
    if #Names == 1 then
        return `the last run stopped during {Names[1]}. That function can crash Roblox, unless you closed the game yourself`
    end

    return `the last run stopped while these functions ran: {table.concat(Names, ", ")}. One of them can crash Roblox, unless you closed the game yourself. Set Debug = true to run them one at a time`
end

local function Teleport(): ()
    local IsLoaded: boolean, Module: any = pcall(Import, "Support/Teleport")

    if not IsLoaded then
        return
    end

    local Success: boolean, Started: any, Reason: any = pcall(Module.Launch)

    if not Success then
        Warn(`finalUNC could not start the teleport check: {tostring(Started)}`)
    elseif not Started then
        Print(`finalUNC did not teleport: {tostring(Reason)}`)
    end
end

local function Run(): ()
    Env.LearnAliases(Definitions)

    local Options: any, Problems: {string} = Settings.Read()
    local Jobs: {any} = Settings.Select(Options, Definitions, Problems)

    if Options.Seed == 0 then
        Options.Seed = Values.RandomNumber(1, 999999)
    end

    Values.Reseed(Options.Seed)

    local Current: any = Session.New(Options, Jobs)

    if Options.Window then
        Current:OpenWindow()
    end

    local Crashed: {string} = Flight.Start()

    if #Crashed > 0 then
        table.insert(Problems, DescribeCrash(Crashed))
    end

    TestFiles.ClearAll()

    for _, v: string in Problems do
        Current:Notice(v)
    end

    Current:Run(Jobs)

    if Options.Teleport then
        Teleport()
    end
end

return function(): ()
    if Session.IsRunning() then
        Warn("finalUNC is already running. Wait until it finishes.")
        return
    end

    shared.finalUNCRunning = os.clock()

    local Success: boolean, Problem: any, Stack: string = Env.Try(Run)

    shared.finalUNCRunning = nil

    if not Success then
        Warn(`finalUNC stopped with an internal error: {tostring(Problem or "xpcall does not call the function that it gets")}\n{Stack}`)
    end
end