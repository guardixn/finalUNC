"""Talk to the Roblox Studio that has the lobby open (finalUNC.rbxl, or the published place).

python studio.py push                         copy the changed scripts from src to Studio
python studio.py save                         save the place file
python studio.py run file.luau                run a Luau file in the edit view and print its result
python studio.py shot out.png 18,9,0 -30,9,0  take a picture from the first point to the second

Studio needs Assistant > Settings > MCP Servers > "Enable Studio as MCP server".
Set STUDIO_MCP to the path of StudioMCP if this script does not find it.
Set STUDIO_PLACE to a part of the window name if two windows have the lobby open.
"""
import base64
import json
import os
import queue
import subprocess
import sys
import threading
import time
from pathlib import Path

PLACE = Path(__file__).resolve().parent
PLACE_NAMES = os.environ.get("STUDIO_PLACE", "finalunc.rbxl,snow cold simulator").lower().split(",")

# The first folder in src tells where a script goes. In src/testbed, the second folder has the full path.
TARGETS = {
    "server": ["ServerScriptService", "Server"],
    "client": ["StarterPlayer", "StarterPlayerScripts", "Client"],
    "shared": ["ReplicatedStorage", "Shared"],
}
SCRIPT_CLASSES = {".server": "Script", ".client": "LocalScript"}

PUSH = """
local Files = game:GetService("HttpService"):JSONDecode([==[%s]==])
local Changed = {}

local function FindOrMake(Parent, Name, ClassName)
    local Found = Parent == game and game:GetService(Name) or Parent:FindFirstChild(Name)

    if not Found then
        Found = Instance.new(ClassName)
        Found.Name = Name
        Found.Parent = Parent
    end

    return Found
end

for _, File in Files do
    local Node = game

    for Index, Name in File.Path do
        Node = FindOrMake(Node, Name, Index == #File.Path and File.ClassName or "Folder")
    end

    if Node.ClassName ~= File.ClassName then
        error(`{Node:GetFullName()} is a {Node.ClassName}, but the file is a {File.ClassName}`, 0)
    end

    if Node.Source ~= File.Source then
        Node.Source = File.Source
        table.insert(Changed, Node.Name)
    end
end

return `{#Files} scripts, changed: {#Changed > 0 and table.concat(Changed, ", ") or "none"}`
"""


def find_server():
    """Return the command that starts the MCP server of Studio."""
    if "STUDIO_MCP" in os.environ:
        return [os.environ["STUDIO_MCP"]]
    if sys.platform == "win32":
        return ["cmd", "/c", str(Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "mcp.bat")]
    return ["/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"]


def read_scripts():
    """List the scripts in src with their path, class and source, parents first."""
    scripts = []
    for file in sorted((PLACE / "src").rglob("*.luau")):
        area, *folders, _ = file.relative_to(PLACE / "src").parts
        target = TARGETS.get(area) or folders.pop(0).split(".")
        name, kind = os.path.splitext(file.stem)
        if kind not in SCRIPT_CLASSES:
            name, kind = file.stem, ""
        path = target + folders + ([] if name == "init" else [name])
        scripts.append({
            "Path": path,
            "ClassName": SCRIPT_CLASSES.get(kind, "ModuleScript"),
            "Source": file.read_text(encoding="utf-8"),
        })
    return sorted(scripts, key=lambda script: len(script["Path"]))


class Studio:
    """A connection to the MCP server of Studio. It speaks JSON-RPC, one message on each line."""

    def __init__(self):
        self.process = subprocess.Popen(find_server(), stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                        stderr=subprocess.DEVNULL)
        self.messages = queue.Queue()
        self.last_id = 0
        threading.Thread(target=self._read, daemon=True).start()
        self._ask("initialize", {
            "protocolVersion": "2025-03-26",
            "capabilities": {},
            "clientInfo": {"name": "finalUNC", "version": "1"},
        })
        self._send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        self.id = self._find_place()

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.process.stdin.close()
        try:
            self.process.wait(3)
        except subprocess.TimeoutExpired:
            self.process.terminate()

    def _read(self):
        for line in self.process.stdout:
            try:
                self.messages.put(json.loads(line))
            except ValueError:
                continue
        self.messages.put(None)

    def _send(self, message):
        self.process.stdin.write((json.dumps(message) + "\n").encode())
        self.process.stdin.flush()

    def _ask(self, method, params, timeout=120):
        self.last_id += 1
        self._send({"jsonrpc": "2.0", "id": self.last_id, "method": method, "params": params})
        deadline = time.time() + timeout
        while True:
            message = self.messages.get(timeout=max(0.1, deadline - time.time()))
            if message is None:
                raise SystemExit("Studio closed the connection. Is it open, and is its MCP server on?")
            if message.get("id") == self.last_id and "method" not in message:
                if "error" in message:
                    raise SystemExit(f"Studio: {message['error'].get('message')}")
                return message["result"]
            if "id" in message and "method" in message:
                self._send({"jsonrpc": "2.0", "id": message["id"], "result": {}})

    def _find_place(self, seconds=30):
        deadline = time.time() + seconds
        while time.time() < deadline:
            for place in json.loads(self.call("list_roblox_studios"))["studios"]:
                title = f"{place.get('file')} {place.get('name')}".lower()
                if any(name in title for name in PLACE_NAMES):
                    return place["id"]
            time.sleep(1)
        raise SystemExit("No Studio has the lobby open")

    def call(self, tool, image_path=None, wait=120, **arguments):
        """Call one tool of Studio and return its text. An image goes to image_path."""
        if hasattr(self, "id"):
            arguments["studio_id"] = self.id
        result = self._ask("tools/call", {"name": tool, "arguments": arguments}, wait)
        texts = []
        for item in result.get("content", []):
            if item["type"] == "image" and image_path:
                Path(image_path).write_bytes(base64.b64decode(item["data"]))
            elif item["type"] == "text":
                texts.append(item["text"])
        text = "\n".join(texts)
        if result.get("isError"):
            raise SystemExit(f"Studio: {text}")
        return text

    def run(self, code, timeout=600):
        return self.call("execute_luau", wait=timeout + 10, code=code, datamodel_type="Edit", timeout=timeout)

    def push(self):
        return self.run(PUSH % json.dumps(read_scripts()))

    def save(self):
        return self.call("save_place")

    def shot(self, path, position, target):
        return self.call("screen_capture", image_path=path, capture_id=Path(path).stem, datamodel_type="Edit",
                         camera_position=position, look_at_position=target)


def main(arguments):
    command, *rest = arguments or [""]
    if (command, len(rest)) not in {("push", 0), ("save", 0), ("run", 1), ("shot", 3)}:
        raise SystemExit(__doc__)

    with Studio() as studio:
        if command == "run":
            print(studio.run(Path(rest[0]).read_text(encoding="utf-8")))
        elif command == "shot":
            print(studio.shot(rest[0], *([float(number) for number in point.split(",")] for point in rest[1:])))
        else:
            print(getattr(studio, command)())


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main(sys.argv[1:])
