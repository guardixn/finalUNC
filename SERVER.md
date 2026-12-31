# What the server saves

A normal result link saves nothing, because the whole result is in the link.

A **verified link** does need a server. When you press **Share** > **Verified link** in the lobby, it saves this:

- Your result: the name and version of the executor, the Roblox version, the date, how long the run took, and which checks passed.
- Which functions the lobby saw working, for example `getgc` and `hookfunction`.
- When it was saved.

It stays there so your link keeps working. Everybody who has the link can open it, but there is no list of links anywhere.

There are limits against spam: 1 save in a minute, 6 in an hour and 20 in a day. To count them, the server turns your user id into a scrambled number and keeps it for one day. That number is not stored with your result, and nobody can turn it back into your account without the key of the server.

## What it doesn't save

- Your username, your user id or anything else about your account.
- Your IP address. Cloudflare hosts the server and sees it like on every website, and it is used to stop spam, but it never goes into the database.
- Your hardware id, files, clipboard or the games you play.

In the lobby, the web checks also call `finalunc.cloud` to see if functions like `request` really reach the internet. They send a random code and get it back signed. The server saves nothing from those calls.

## Delete a result

Send the link in the [Discord](https://discord.gg/nvvkcE4dfQ) and it gets removed.
