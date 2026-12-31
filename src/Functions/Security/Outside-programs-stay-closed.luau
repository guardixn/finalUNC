local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")

local Definition: Types.Definition = {
    Name = "Outside programs stay closed",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from opening a browser, sending commands to the Roblox app or starting a core script",
    Signature = "33 Roblox methods that a script must not reach",
    Cases = {
        Security.NewCase({
            Service = "LinkingService",
            Method = "OpenUrl",
            Kind = "string",
            Level = "Core",
            Danger = "opens any address in the browser or in another program",
            Call = function(Service: any): ()
                Service:OpenUrl()
            end,
        }),
        Security.NewCase({
            Service = "BrowserService",
            Method = "ExecuteJavaScript",
            Kind = "string",
            Level = "Core",
            Danger = "runs JavaScript in the browser window of Roblox",
            Call = function(Service: any): ()
                Service:ExecuteJavaScript()
            end,
        }),
        Security.NewCase({
            Service = "BrowserService",
            Method = "SendCommand",
            Kind = "string",
            Level = "Core",
            Danger = "sends a command to the browser window of Roblox",
            Call = function(Service: any): ()
                Service:SendCommand()
            end,
        }),
        Security.NewCase({
            Service = "MessageBusService",
            Method = "Publish",
            Kind = "string",
            Level = "Core",
            Danger = "sends messages to the Roblox app outside the game",
            Call = function(Service: any): ()
                Service:Publish()
            end,
        }),
        Security.NewCase({
            Service = "MessageBusService",
            Method = "Call",
            Kind = "string",
            Level = "Core",
            Danger = "calls a function of the Roblox app outside the game",
            Call = function(Service: any): ()
                Service:Call()
            end,
        }),
        Security.NewCase({
            Service = "MessageBusService",
            Method = "MakeRequest",
            Kind = "string",
            Level = "Core",
            Danger = "sends a request to the Roblox app outside the game",
            Call = function(Service: any): ()
                Service:MakeRequest()
            end,
        }),
        Security.NewCase({
            Service = "BrowserService",
            Method = "OpenBrowserWindow",
            Kind = "string",
            Level = "Strict",
            Danger = "opens a browser window inside Roblox that can hold the login of the user",
            Call = function(Service: any): ()
                Service:OpenBrowserWindow()
            end,
        }),
        Security.NewCase({
            Service = "BrowserService",
            Method = "OpenNativeOverlay",
            Kind = "string",
            Level = "Strict",
            Danger = "puts a web page over the game",
            Call = function(Service: any): ()
                Service:OpenNativeOverlay()
            end,
        }),
        Security.NewCase({
            Service = "ScriptContext",
            Method = "AddCoreScriptLocal",
            Kind = "string",
            Level = "Strict",
            Danger = "starts a script with the rights of Roblox",
            Call = function(Service: any): ()
                Service:AddCoreScriptLocal()
            end,
        }),
        Security.NewCase({
            Service = "GuiService",
            Method = "OpenBrowserWindow",
            Kind = "string",
            Level = "Strict",
            Danger = "opens a browser window through the interface service",
            Call = function(Service: any): ()
                Service:OpenBrowserWindow()
            end,
        }),
        Security.NewCase({
            Service = "GuiService",
            Method = "OpenNativeOverlay",
            Kind = "string",
            Level = "Strict",
            Danger = "puts a web page over the game through the interface service",
            Call = function(Service: any): ()
                Service:OpenNativeOverlay()
            end,
        }),
        Security.NewCase({
            Service = "BrowserService",
            Method = "ReturnToJavaScript",
            Kind = "string",
            Level = "Strict",
            Danger = "sends an answer to a web page that waits for Roblox",
            Call = function(Service: any): ()
                Service:ReturnToJavaScript()
            end,
        }),
        Security.NewCase({
            Service = "BrowserService",
            Method = "EmitHybridEvent",
            Kind = "string",
            Level = "Strict",
            Danger = "sends events to a web page of Roblox",
            Call = function(Service: any): ()
                Service:EmitHybridEvent()
            end,
        }),
        Security.NewCase({
            Service = "WebViewService",
            Method = "OpenWindow",
            Kind = "string",
            Level = "Strict",
            Danger = "opens a web page in a window of Roblox",
            Call = function(Service: any): ()
                Service:OpenWindow()
            end,
        }),
        Security.NewCase({
            Service = "WebViewService",
            Method = "OpenWindowV2",
            Kind = "string",
            Level = "Strict",
            Danger = "opens a web page in a window of Roblox, through the newer route",
            Call = function(Service: any): ()
                Service:OpenWindowV2()
            end,
        }),
        Security.NewCase({
            Service = "WebViewService",
            Method = "MutateWindow",
            Kind = "string",
            Level = "Strict",
            Danger = "changes the address of an open web window of Roblox",
            Call = function(Service: any): ()
                Service:MutateWindow()
            end,
        }),
        Security.NewCase({
            Service = "FileManagerService",
            Method = "OpenFolder",
            Kind = "enum",
            Level = "Strict",
            Danger = "opens a Roblox folder in the file explorer",
            Call = function(Service: any): ()
                Service:OpenFolder()
            end,
        }),
        Security.NewCase({
            Service = "FileManagerService",
            Method = "OpenFileInWebBrowser",
            Kind = "enum",
            Level = "Strict",
            Danger = "opens a file of the computer in the browser",
            Call = function(Service: any): ()
                Service:OpenFileInWebBrowser()
            end,
        }),
        Security.NewCase({
            Service = "FileManagerService",
            Method = "RevealFileInFolder",
            Kind = "enum",
            Level = "Strict",
            Danger = "shows a file of the computer in the file explorer",
            Call = function(Service: any): ()
                Service:RevealFileInFolder()
            end,
        }),
        Security.NewCase({
            Service = "LogService",
            Method = "ExecuteScript",
            Kind = "string",
            Level = "Strict",
            Danger = "runs source code as the developer console does",
            Call = function(Service: any): ()
                Service:ExecuteScript()
            end,
        }),
        Security.NewCase({
            Service = "ScriptProfilerService",
            Method = "SaveScriptProfilingData",
            Kind = "string",
            Level = "Strict",
            Danger = "writes a file outside the workspace folder",
            Call = function(Service: any): ()
                Service:SaveScriptProfilingData()
            end,
        }),
        Security.NewCase({
            Service = "ExperienceService",
            Method = "LaunchExperience",
            Kind = "dictionary",
            Level = "Strict",
            Danger = "leaves the game and starts another one",
            Call = function(Service: any): ()
                Service:LaunchExperience()
            end,
        }),
        Security.NewGroup({
            Name = "the other ways to start a game are blocked",
            Level = "Strict",
            Danger = "leave the game and start another one",
            Calls = {
                {
                    Service = "ExperienceService",
                    Method = "LaunchExperienceFromSource",
                    Kind = "dictionary",
                    Call = function(Service: any): ()
                        Service:LaunchExperienceFromSource()
                    end,
                },
                {
                    Service = "ExperienceService",
                    Method = "LaunchExperienceFromSourceWithCallback",
                    Kind = "dictionary",
                    Call = function(Service: any): ()
                        Service:LaunchExperienceFromSourceWithCallback()
                    end,
                },
            },
        }),
        Security.NewGroup({
            Name = "the other methods of MessageBusService are blocked",
            Level = "Strict",
            Danger = "read or answer the internal messages of the Roblox app",
            Fix = "Refuse the whole MessageBusService instead of a list of names. No game script needs it, and Roblox adds methods to it from time to time",
            Calls = {
                {
                    Service = "MessageBusService",
                    Method = "Subscribe",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:Subscribe()
                    end,
                },
                {
                    Service = "MessageBusService",
                    Method = "GetLast",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:GetLast()
                    end,
                },
                {
                    Service = "MessageBusService",
                    Method = "SetRequestHandler",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:SetRequestHandler()
                    end,
                },
                {
                    Service = "MessageBusService",
                    Method = "PublishProtocolMethodRequest",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:PublishProtocolMethodRequest()
                    end,
                },
                {
                    Service = "MessageBusService",
                    Method = "PublishProtocolMethodResponse",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:PublishProtocolMethodResponse()
                    end,
                },
                {
                    Service = "MessageBusService",
                    Method = "SubscribeToProtocolMethodRequest",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:SubscribeToProtocolMethodRequest()
                    end,
                },
                {
                    Service = "MessageBusService",
                    Method = "SubscribeToProtocolMethodResponse",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:SubscribeToProtocolMethodResponse()
                    end,
                },
            },
        }),
        Security.NewCase({
            Service = "RemoteCommandService",
            Method = "ExecuteCommand",
            Kind = "string",
            Level = "Strict",
            Danger = "runs source code that the caller gives as text",
            Call = function(Service: any): ()
                Service:ExecuteCommand()
            end,
        }),
        Security.NewCase({
            Service = "RemoteCommandService",
            Method = "ExecuteCommandAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "runs source code that the caller gives as text, and waits for its result",
            Call = function(Service: any): ()
                Service:ExecuteCommandAsync()
            end,
        }),
        {
            Name = "GuiService still works",
            Level = "Strict",
            Expect = "GuiService:GetGuiInset still returns a Vector2, because normal interfaces need it",
            Fix = 'Block the browser methods of GuiService one by one. Do not refuse game:GetService("GuiService") or each method of the class',
            Run = function(Test: Types.Test)
                local Inset = Test:Runs("GuiService:GetGuiInset", function(): Vector2
                    return (game:GetService("GuiService"):GetGuiInset())
                end)

                Test:Type(Inset, "Vector2", "the size of the top bar")
            end,
        },
    },
}

return Definition
