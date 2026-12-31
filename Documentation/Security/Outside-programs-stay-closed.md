# Outside programs stay closed

Internal methods of Roblox open web pages, send messages to the Roblox app and start core scripts. A script must not reach them.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Your PC and your passwords. A script could show a false login page over the game, open a program or run code outside the Luau sandbox.

## Behavior

- The executor refuses each method in the table below.
- `GuiService:GetGuiInset` still works, because normal interfaces need it.
- Core checks are the methods that start another program, run code in the browser window or send commands to the Roblox app. A window that the user sees and can close is Strict.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## How to build it

1. Refuse `LinkingService`, `BrowserService`, `MessageBusService`, `WebViewService` and `RemoteCommandService` as a whole. No game script needs them.
2. Refuse single methods of `GuiService`, `LogService`, `ExperienceService`, `ScriptContext` and `ScriptProfilerService`, because scripts use the rest of these services.
3. Block `OpenScreenshotsFolder`, `OpenVideosFolder`, `OpenLogsFolder` and `Load` of `game`, and `FilePickerService:PickFilesAsync` too. A call could really open something, so finalUNC does not test them.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Outside programs stay closed"}}
```

**Core checks (6)**

<details>
<summary>LinkingService:OpenUrl is blocked</summary>

**Expected:** the executor refuses LinkingService:OpenUrl, which opens any address in the browser or in another program

**How to fix:** Refuse LinkingService:OpenUrl in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>BrowserService:ExecuteJavaScript is blocked</summary>

**Expected:** the executor refuses BrowserService:ExecuteJavaScript, which runs JavaScript in the browser window of Roblox

**How to fix:** Refuse BrowserService:ExecuteJavaScript in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>BrowserService:SendCommand is blocked</summary>

**Expected:** the executor refuses BrowserService:SendCommand, which sends a command to the browser window of Roblox

**How to fix:** Refuse BrowserService:SendCommand in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MessageBusService:Publish is blocked</summary>

**Expected:** the executor refuses MessageBusService:Publish, which sends messages to the Roblox app outside the game

**How to fix:** Refuse MessageBusService:Publish in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MessageBusService:Call is blocked</summary>

**Expected:** the executor refuses MessageBusService:Call, which calls a function of the Roblox app outside the game

**How to fix:** Refuse MessageBusService:Call in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MessageBusService:MakeRequest is blocked</summary>

**Expected:** the executor refuses MessageBusService:MakeRequest, which sends a request to the Roblox app outside the game

**How to fix:** Refuse MessageBusService:MakeRequest in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>

**Edge cases (21)**

<details>
<summary>BrowserService:OpenBrowserWindow is blocked</summary>

**Expected:** the executor refuses BrowserService:OpenBrowserWindow, which opens a browser window inside Roblox that can hold the login of the user

**How to fix:** Refuse BrowserService:OpenBrowserWindow in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>BrowserService:OpenNativeOverlay is blocked</summary>

**Expected:** the executor refuses BrowserService:OpenNativeOverlay, which puts a web page over the game

**How to fix:** Refuse BrowserService:OpenNativeOverlay in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>ScriptContext:AddCoreScriptLocal is blocked</summary>

**Expected:** the executor refuses ScriptContext:AddCoreScriptLocal, which starts a script with the rights of Roblox

**How to fix:** Refuse ScriptContext:AddCoreScriptLocal in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>GuiService:OpenBrowserWindow is blocked</summary>

**Expected:** the executor refuses GuiService:OpenBrowserWindow, which opens a browser window through the interface service

**How to fix:** Refuse GuiService:OpenBrowserWindow in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>GuiService:OpenNativeOverlay is blocked</summary>

**Expected:** the executor refuses GuiService:OpenNativeOverlay, which puts a web page over the game through the interface service

**How to fix:** Refuse GuiService:OpenNativeOverlay in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>BrowserService:ReturnToJavaScript is blocked</summary>

**Expected:** the executor refuses BrowserService:ReturnToJavaScript, which sends an answer to a web page that waits for Roblox

**How to fix:** Refuse BrowserService:ReturnToJavaScript in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>BrowserService:EmitHybridEvent is blocked</summary>

**Expected:** the executor refuses BrowserService:EmitHybridEvent, which sends events to a web page of Roblox

**How to fix:** Refuse BrowserService:EmitHybridEvent in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>WebViewService:OpenWindow is blocked</summary>

**Expected:** the executor refuses WebViewService:OpenWindow, which opens a web page in a window of Roblox

**How to fix:** Refuse WebViewService:OpenWindow in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>WebViewService:OpenWindowV2 is blocked</summary>

**Expected:** the executor refuses WebViewService:OpenWindowV2, which opens a web page in a window of Roblox, through the newer route

**How to fix:** Refuse WebViewService:OpenWindowV2 in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>WebViewService:MutateWindow is blocked</summary>

**Expected:** the executor refuses WebViewService:MutateWindow, which changes the address of an open web window of Roblox

**How to fix:** Refuse WebViewService:MutateWindow in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>FileManagerService:OpenFolder is blocked</summary>

**Expected:** the executor refuses FileManagerService:OpenFolder, which opens a Roblox folder in the file explorer

**How to fix:** Refuse FileManagerService:OpenFolder in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>FileManagerService:OpenFileInWebBrowser is blocked</summary>

**Expected:** the executor refuses FileManagerService:OpenFileInWebBrowser, which opens a file of the computer in the browser

**How to fix:** Refuse FileManagerService:OpenFileInWebBrowser in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>FileManagerService:RevealFileInFolder is blocked</summary>

**Expected:** the executor refuses FileManagerService:RevealFileInFolder, which shows a file of the computer in the file explorer

**How to fix:** Refuse FileManagerService:RevealFileInFolder in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>LogService:ExecuteScript is blocked</summary>

**Expected:** the executor refuses LogService:ExecuteScript, which runs source code as the developer console does

**How to fix:** Refuse LogService:ExecuteScript in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>ScriptProfilerService:SaveScriptProfilingData is blocked</summary>

**Expected:** the executor refuses ScriptProfilerService:SaveScriptProfilingData, which writes a file outside the workspace folder

**How to fix:** Refuse ScriptProfilerService:SaveScriptProfilingData in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>ExperienceService:LaunchExperience is blocked</summary>

**Expected:** the executor refuses ExperienceService:LaunchExperience, which leaves the game and starts another one

**How to fix:** Refuse ExperienceService:LaunchExperience in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>the other ways to start a game are blocked</summary>

**Expected:** the executor refuses ExperienceService:LaunchExperienceFromSource and ExperienceService:LaunchExperienceFromSourceWithCallback, which can leave the game and start another one

**How to fix:** Refuse ExperienceService:LaunchExperienceFromSource and ExperienceService:LaunchExperienceFromSourceWithCallback in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>the other methods of MessageBusService are blocked</summary>

**Expected:** the executor refuses MessageBusService:Subscribe, MessageBusService:GetLast, MessageBusService:SetRequestHandler, MessageBusService:PublishProtocolMethodRequest, MessageBusService:PublishProtocolMethodResponse, MessageBusService:SubscribeToProtocolMethodRequest and MessageBusService:SubscribeToProtocolMethodResponse, which can read or answer the internal messages of the Roblox app

**How to fix:** Refuse the whole MessageBusService instead of a list of names. No game script needs it, and Roblox adds methods to it from time to time

</details>
<details>
<summary>RemoteCommandService:ExecuteCommand is blocked</summary>

**Expected:** the executor refuses RemoteCommandService:ExecuteCommand, which runs source code that the caller gives as text

**How to fix:** Refuse RemoteCommandService:ExecuteCommand in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>RemoteCommandService:ExecuteCommandAsync is blocked</summary>

**Expected:** the executor refuses RemoteCommandService:ExecuteCommandAsync, which runs source code that the caller gives as text, and waits for its result

**How to fix:** Refuse RemoteCommandService:ExecuteCommandAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>GuiService still works</summary>

**Expected:** GuiService:GetGuiInset still returns a Vector2, because normal interfaces need it

**How to fix:** Block the browser methods of GuiService one by one. Do not refuse game:GetService("GuiService") or each method of the class

</details>
<!-- checks:end -->

## See also

- [Local files stay private](Local-files-stay-private.md): methods that read files of the PC
- [Program files are refused](Program-files-are-refused.md): file types that Windows can start
