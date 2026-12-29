local Security = require("@finalUNC/Support/Security")
local Types = require("@finalUNC/Types")

local Cases: { any } = Security.Cases({
    {
        Service = "LinkingService",
        Method = "OpenUrl",
        Kind = "string",
        Level = "Core",
        Danger = "opens any address in the browser or in another program",
        Call = function(Service: any): ...any
            return Service:OpenUrl()
        end,
    },
    {
        Service = "BrowserService",
        Method = "ExecuteJavaScript",
        Kind = "string",
        Level = "Core",
        Danger = "runs JavaScript in the browser window of Roblox",
        Call = function(Service: any): ...any
            return Service:ExecuteJavaScript()
        end,
    },
    {
        Service = "BrowserService",
        Method = "SendCommand",
        Kind = "string",
        Level = "Core",
        Danger = "sends a command to the browser window of Roblox",
        Call = function(Service: any): ...any
            return Service:SendCommand()
        end,
    },
    {
        Service = "MessageBusService",
        Method = "Publish",
        Kind = "string",
        Level = "Core",
        Danger = "sends messages to the Roblox app outside the game",
        Call = function(Service: any): ...any
            return Service:Publish()
        end,
    },
    {
        Service = "MessageBusService",
        Method = "Call",
        Kind = "string",
        Level = "Core",
        Danger = "calls a function of the Roblox app outside the game",
        Call = function(Service: any): ...any
            return Service:Call()
        end,
    },
    {
        Service = "MessageBusService",
        Method = "MakeRequest",
        Kind = "string",
        Level = "Core",
        Danger = "sends a request to the Roblox app outside the game",
        Call = function(Service: any): ...any
            return Service:MakeRequest()
        end,
    },
    {
        Service = "BrowserService",
        Method = "OpenBrowserWindow",
        Kind = "string",
        Level = "Strict",
        Danger = "opens a browser window inside Roblox that can hold the login of the user",
        Call = function(Service: any): ...any
            return Service:OpenBrowserWindow()
        end,
    },
    {
        Service = "BrowserService",
        Method = "OpenNativeOverlay",
        Kind = "string",
        Level = "Strict",
        Danger = "puts a web page over the game",
        Call = function(Service: any): ...any
            return Service:OpenNativeOverlay()
        end,
    },
    {
        Service = "ScriptContext",
        Method = "AddCoreScriptLocal",
        Kind = "string",
        Level = "Strict",
        Danger = "starts a script with the rights of Roblox",
        Call = function(Service: any): ...any
            return Service:AddCoreScriptLocal()
        end,
    },
    {
        Service = "GuiService",
        Method = "OpenBrowserWindow",
        Kind = "string",
        Level = "Strict",
        Danger = "opens a browser window through the interface service",
        Call = function(Service: any): ...any
            return Service:OpenBrowserWindow()
        end,
    },
    {
        Service = "GuiService",
        Method = "OpenNativeOverlay",
        Kind = "string",
        Level = "Strict",
        Danger = "puts a web page over the game through the interface service",
        Call = function(Service: any): ...any
            return Service:OpenNativeOverlay()
        end,
    },
    {
        Service = "BrowserService",
        Method = "ReturnToJavaScript",
        Kind = "string",
        Level = "Strict",
        Danger = "sends an answer to a web page that waits for Roblox",
        Call = function(Service: any): ...any
            return Service:ReturnToJavaScript()
        end,
    },
    {
        Service = "BrowserService",
        Method = "EmitHybridEvent",
        Kind = "string",
        Level = "Strict",
        Danger = "sends events to a web page of Roblox",
        Call = function(Service: any): ...any
            return Service:EmitHybridEvent()
        end,
    },
    {
        Service = "WebViewService",
        Method = "OpenWindow",
        Kind = "string",
        Level = "Strict",
        Danger = "opens a web page in a window of Roblox",
        Call = function(Service: any): ...any
            return Service:OpenWindow()
        end,
    },
    {
        Service = "WebViewService",
        Method = "OpenWindowV2",
        Kind = "string",
        Level = "Strict",
        Danger = "opens a web page in a window of Roblox, through the newer route",
        Call = function(Service: any): ...any
            return Service:OpenWindowV2()
        end,
    },
    {
        Service = "WebViewService",
        Method = "MutateWindow",
        Kind = "string",
        Level = "Strict",
        Danger = "changes the address of an open web window of Roblox",
        Call = function(Service: any): ...any
            return Service:MutateWindow()
        end,
    },
    {
        Service = "FileManagerService",
        Method = "OpenFolder",
        Kind = "enum",
        Level = "Strict",
        Danger = "opens a Roblox folder in the file explorer",
        Call = function(Service: any): ...any
            return Service:OpenFolder()
        end,
    },
    {
        Service = "FileManagerService",
        Method = "OpenFileInWebBrowser",
        Kind = "enum",
        Level = "Strict",
        Danger = "opens a file of the computer in the browser",
        Call = function(Service: any): ...any
            return Service:OpenFileInWebBrowser()
        end,
    },
    {
        Service = "FileManagerService",
        Method = "RevealFileInFolder",
        Kind = "enum",
        Level = "Strict",
        Danger = "shows a file of the computer in the file explorer",
        Call = function(Service: any): ...any
            return Service:RevealFileInFolder()
        end,
    },
    {
        Service = "LogService",
        Method = "ExecuteScript",
        Kind = "string",
        Level = "Strict",
        Danger = "runs source code as the developer console does",
        Call = function(Service: any): ...any
            return Service:ExecuteScript()
        end,
    },
    {
        Service = "ScriptProfilerService",
        Method = "SaveScriptProfilingData",
        Kind = "string",
        Level = "Strict",
        Danger = "writes a file outside the workspace folder",
        Call = function(Service: any): ...any
            return Service:SaveScriptProfilingData()
        end,
    },
    {
        Service = "ExperienceService",
        Method = "LaunchExperience",
        Kind = "dictionary",
        Level = "Strict",
        Danger = "leaves the game and starts another one",
        Call = function(Service: any): ...any
            return Service:LaunchExperience()
        end,
    },
    {
        Name = "the other methods of MessageBusService are blocked",
        Level = "Strict",
        Danger = "read or answer the internal messages of the Roblox app",
        Fix = "Refuse the whole MessageBusService instead of a list of names. No game script needs it, and Roblox adds methods to it from time to time",
        Calls = {
            {
                Service = "MessageBusService",
                Method = "Subscribe",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:Subscribe()
                end,
            },
            {
                Service = "MessageBusService",
                Method = "GetLast",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:GetLast()
                end,
            },
            {
                Service = "MessageBusService",
                Method = "SetRequestHandler",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:SetRequestHandler()
                end,
            },
            {
                Service = "MessageBusService",
                Method = "PublishProtocolMethodRequest",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:PublishProtocolMethodRequest()
                end,
            },
            {
                Service = "MessageBusService",
                Method = "PublishProtocolMethodResponse",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:PublishProtocolMethodResponse()
                end,
            },
            {
                Service = "MessageBusService",
                Method = "SubscribeToProtocolMethodRequest",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:SubscribeToProtocolMethodRequest()
                end,
            },
            {
                Service = "MessageBusService",
                Method = "SubscribeToProtocolMethodResponse",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:SubscribeToProtocolMethodResponse()
                end,
            },
        },
    },
    {
        Service = "RemoteCommandService",
        Method = "ExecuteCommand",
        Kind = "string",
        Level = "Strict",
        Danger = "runs source code that the caller gives as text",
        Call = function(Service: any): ...any
            return Service:ExecuteCommand()
        end,
    },
})

table.insert(Cases, {
    Name = "GuiService still works",
    Level = "Strict",
    Expect = "GuiService:GetGuiInset still returns a Vector2, because normal interfaces need it",
    Fix = 'Block the browser methods of GuiService one by one. Do not refuse game:GetService("GuiService") or each method of the class',
    Run = function(Test: Types.Test)
        local Inset = Test:Runs("GuiService:GetGuiInset", function(): any
            return (game:GetService("GuiService"):GetGuiInset())
        end)

        Test:Type(Inset, "Vector2", "the size of the top bar")
    end,
})

local Definition: Types.Definition = {
    Name = "Outside programs stay closed",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from opening a browser, sending commands to the Roblox app or starting a core script",
    Signature = "30 Roblox methods that a script must not reach",
    Cases = Cases,
}

return Definition
