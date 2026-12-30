local Env = require("@finalUNC/Shared/Env")
local Types = require("@finalUNC/Types")

type Names = { [string]: { string } }

local Popular: Names = {
    getthreadidentity = { "getidentity", "getthreadcontext" },
    identifyexecutor = { "getexecutorname" },
    queueonteleport = { "queue_on_teleport" },
    request = { "http_request", "http.request" },
    setclipboard = { "toclipboard" },
    setthreadidentity = { "setidentity", "setthreadcontext" },
}

local Closures: Names = {
    getscriptclosure = { "getscriptfunction" },
    hookfunction = { "hookfunc", "replaceclosure" },
    isexecutorclosure = { "checkclosure", "isourclosure" },
    restorefunction = { "restorefunc" },
}

local Debug: Names = {
    ["debug.getconstant"] = { "getconstant" },
    ["debug.getconstants"] = { "getconstants" },
    ["debug.getinfo"] = { "getinfo" },
    ["debug.getproto"] = { "getproto" },
    ["debug.getprotos"] = { "getprotos" },
    ["debug.getstack"] = { "getstack" },
    ["debug.getupvalue"] = { "getupvalue" },
    ["debug.getupvalues"] = { "getupvalues" },
    ["debug.setconstant"] = { "setconstant" },
    ["debug.setstack"] = { "setstack" },
    ["debug.setupvalue"] = { "setupvalue" },
}

local Data: Names = {
    base64decode = {
        "base64.decode",
        "base64_decode",
        "crypt.base64.decode",
        "crypt.base64_decode",
        "crypt.base64decode",
    },
    base64encode = {
        "base64.encode",
        "base64_encode",
        "crypt.base64.encode",
        "crypt.base64_encode",
        "crypt.base64encode",
    },
    lz4compress = { "crypt.lz4compress" },
    lz4decompress = { "crypt.lz4decompress" },
}

local Rest: Names = {
    ["WebSocket.connect"] = { "websocket.connect" },
    clearqueueonteleport = { "clearteleportqueue", "clear_teleport_queue" },
    cloneref = { "clonereference" },
    getcallbackvalue = { "getcallbackmember" },
    gethui = { "get_hidden_gui" },
    getscriptbytecode = { "dumpstring" },
    isrbxactive = { "isgameactive", "iswindowactive" },
    keyclick = { "keytap" },
}

local function NewCase(What: string, Level: Types.Level, List: Names): Types.Case
    return {
        Name = `other names for {What}`,
        Level = Level,
        Expect = `each function for {What} that the executor has is also there under its common other names`,
        Fix = "Register the same C function a second time under each missing name. Old scripts know only the old name and stop with an error without it",
        Run = function(Test: Types.Test): ()
            local Known: number, Missing: { string } = 0, {}

            for Name: string, Others: { string } in List do
                if Env.Find(Name) == nil then
                    continue
                end

                Known += 1

                for _, v: string in Others do
                    if not Env.IsCallable(Env.Resolve(v)) then
                        table.insert(Missing, v)
                    end
                end
            end

            if Known == 0 then
                Test:Skip(`the executor has no function for {What}`)
            end

            table.sort(Missing)
            Test:Equal(table.concat(Missing, ", "), "", "the names that do not exist")
        end,
    }
end

local Definition: Types.Definition = {
    Name = "Common other names exist",
    Category = "Compatibility",
    Tier = "Standard",
    Virtual = true,
    Purpose = "Makes sure that a script finds a function under the other names that UNC and older executors gave it",
    Signature = "hookfunc == hookfunction",
    Cases = {
        NewCase("requests, identity and the clipboard", "Core", Popular),
        NewCase("closures", "Strict", Closures),
        NewCase("the debug library", "Strict", Debug),
        NewCase("Base64 and LZ4", "Strict", Data),
        NewCase("everything else", "Strict", Rest),
    },
}

return Definition
