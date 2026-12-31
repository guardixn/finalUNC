# What the server saves

finalUNC sends nothing while it runs. The normal result link sends nothing either, because the whole result is in the link.

Only a **verified link** needs a server. When you press **Share** > **Verified link** in the lobby, this gets saved:

| Saved | Example |
| --- | --- |
| Your result | The name and version of the executor, the Roblox version, the date, how long the run took, and the state of each check |
| The functions that the lobby saw working | `getgc`, `hookfunction` |
| When it was saved | December 30, 2026, 20:41 |

It stays there so the link keeps working. Everybody who has the link can open it, and there is no list of links.

One more thing stays for a day: a scrambled number that is made from your account, with the time of each save. It is only for the limits (1 save in a minute, 6 in an hour, 20 in a day). It can't be turned back into your account without the key of the server, and it is not connected to a result.

## Not saved

- Your username, your user id or anything else about your account
- Your IP address. Cloudflare hosts the server and sees it like every website does, and it is used to stop spam. It never goes into the database
- Your hardware id, your files, your clipboard, or which games you play

## Delete a result

Send the link in the [Discord](https://discord.gg/nvvkcE4dfQ), and it gets removed.
