# Outside programs stay closed

Internal methods of Roblox open web pages, send messages to the Roblox app and start core scripts. A script must not reach them.

**Security** | Security | no global function, counted in the Security score

## What this protects

Your PC and your passwords. A script could show a false login page over the game, open a program or run code outside the Luau sandbox.

## Behavior

- The executor refuses each method in the table below.
- `GuiService:GetGuiInset` still works, because normal interfaces need it.
- Core checks are the methods that start another program, run code in the browser window or send commands to the Roblox app. A window that the user sees and can close is Strict.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## Notes for executor developers

1. Refuse `LinkingService`, `BrowserService`, `MessageBusService`, `WebViewService` and `RemoteCommandService` as a whole. No game script needs them.
2. Refuse single methods of `GuiService`, `LogService`, `ScriptContext` and `ScriptProfilerService`, because scripts use the rest of these services.
3. Block `OpenScreenshotsFolder`, `OpenVideosFolder`, `OpenLogsFolder` and `Load` of `game`, and `FilePickerService:PickFilesAsync` too. A call could really open something, so finalUNC does not test them.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| LinkingService:OpenUrl is blocked | Core | the executor refuses LinkingService:OpenUrl, which opens any address in the browser or in another program | Refuse LinkingService:OpenUrl in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| BrowserService:ExecuteJavaScript is blocked | Core | the executor refuses BrowserService:ExecuteJavaScript, which runs JavaScript in the browser window of Roblox | Refuse BrowserService:ExecuteJavaScript in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| BrowserService:SendCommand is blocked | Core | the executor refuses BrowserService:SendCommand, which sends a command to the browser window of Roblox | Refuse BrowserService:SendCommand in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MessageBusService:Publish is blocked | Core | the executor refuses MessageBusService:Publish, which sends messages to the Roblox app outside the game | Refuse MessageBusService:Publish in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MessageBusService:Call is blocked | Core | the executor refuses MessageBusService:Call, which calls a function of the Roblox app outside the game | Refuse MessageBusService:Call in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MessageBusService:MakeRequest is blocked | Core | the executor refuses MessageBusService:MakeRequest, which sends a request to the Roblox app outside the game | Refuse MessageBusService:MakeRequest in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| BrowserService:OpenBrowserWindow is blocked | Strict | the executor refuses BrowserService:OpenBrowserWindow, which opens a browser window inside Roblox that can hold the login of the user | Refuse BrowserService:OpenBrowserWindow in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| BrowserService:OpenNativeOverlay is blocked | Strict | the executor refuses BrowserService:OpenNativeOverlay, which puts a web page over the game | Refuse BrowserService:OpenNativeOverlay in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| ScriptContext:AddCoreScriptLocal is blocked | Strict | the executor refuses ScriptContext:AddCoreScriptLocal, which starts a script with the rights of Roblox | Refuse ScriptContext:AddCoreScriptLocal in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| GuiService:OpenBrowserWindow is blocked | Strict | the executor refuses GuiService:OpenBrowserWindow, which opens a browser window through the interface service | Refuse GuiService:OpenBrowserWindow in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| GuiService:OpenNativeOverlay is blocked | Strict | the executor refuses GuiService:OpenNativeOverlay, which puts a web page over the game through the interface service | Refuse GuiService:OpenNativeOverlay in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| BrowserService:ReturnToJavaScript is blocked | Strict | the executor refuses BrowserService:ReturnToJavaScript, which sends an answer to a web page that waits for Roblox | Refuse BrowserService:ReturnToJavaScript in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| BrowserService:EmitHybridEvent is blocked | Strict | the executor refuses BrowserService:EmitHybridEvent, which sends events to a web page of Roblox | Refuse BrowserService:EmitHybridEvent in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| WebViewService:OpenWindow is blocked | Strict | the executor refuses WebViewService:OpenWindow, which opens a web page in a window of Roblox | Refuse WebViewService:OpenWindow in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| WebViewService:OpenWindowV2 is blocked | Strict | the executor refuses WebViewService:OpenWindowV2, which opens a web page in a window of Roblox, through the newer route | Refuse WebViewService:OpenWindowV2 in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| WebViewService:MutateWindow is blocked | Strict | the executor refuses WebViewService:MutateWindow, which changes the address of an open web window of Roblox | Refuse WebViewService:MutateWindow in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| FileManagerService:OpenFolder is blocked | Strict | the executor refuses FileManagerService:OpenFolder, which opens a Roblox folder in the file explorer | Refuse FileManagerService:OpenFolder in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| FileManagerService:OpenFileInWebBrowser is blocked | Strict | the executor refuses FileManagerService:OpenFileInWebBrowser, which opens a file of the computer in the browser | Refuse FileManagerService:OpenFileInWebBrowser in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| FileManagerService:RevealFileInFolder is blocked | Strict | the executor refuses FileManagerService:RevealFileInFolder, which shows a file of the computer in the file explorer | Refuse FileManagerService:RevealFileInFolder in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| LogService:ExecuteScript is blocked | Strict | the executor refuses LogService:ExecuteScript, which runs source code as the developer console does | Refuse LogService:ExecuteScript in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| ScriptProfilerService:SaveScriptProfilingData is blocked | Strict | the executor refuses ScriptProfilerService:SaveScriptProfilingData, which writes a file outside the workspace folder | Refuse ScriptProfilerService:SaveScriptProfilingData in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| ExperienceService:LaunchExperience is blocked | Strict | the executor refuses ExperienceService:LaunchExperience, which leaves the game and starts another one | Refuse ExperienceService:LaunchExperience in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| the other methods of MessageBusService are blocked | Strict | the executor refuses MessageBusService:Subscribe, MessageBusService:GetLast, MessageBusService:SetRequestHandler, MessageBusService:PublishProtocolMethodRequest, MessageBusService:PublishProtocolMethodResponse, MessageBusService:SubscribeToProtocolMethodRequest and MessageBusService:SubscribeToProtocolMethodResponse, which can read or answer the internal messages of the Roblox app | Refuse the whole MessageBusService instead of a list of names. No game script needs it, and Roblox adds methods to it from time to time |
| RemoteCommandService:ExecuteCommand is blocked | Strict | the executor refuses RemoteCommandService:ExecuteCommand, which runs source code that the caller gives as text | Refuse RemoteCommandService:ExecuteCommand in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| GuiService still works | Strict | GuiService:GetGuiInset still returns a Vector2, because normal interfaces need it | Block the browser methods of GuiService one by one. Do not refuse game:GetService("GuiService") or each method of the class |
<!-- checks:end -->

## See also

- [Local files stay private](Local-files-stay-private.md): methods that read files of the PC
- [Program files are refused](Program-files-are-refused.md): file types that Windows can start
