# Same address at home and away

How to open the services at the phone's LAN address from anywhere, for example
`http://<phone-ip>:4533`: directly at home, through Tailscale elsewhere.

`<phone-ip>` is the phone's LAN address.

## How it works

The phone advertises a Tailscale subnet route to itself, `<phone-ip>/32`. A device with Tailscale
on then sends requests for `<phone-ip>` to the phone through the tailnet. At home the same address
also works with Tailscale off, so devices that never leave home don't need Tailscale.

`/32` means exactly one address:

- Only the phone is reachable this way, not the rest of the home network.
- It is more specific than the `/24` most Wi-Fi networks use, so the route should win even on
  someone else's Wi-Fi with the same address range.

To reach other home devices too, advertise the whole network instead (such as `192.168.1.0/24`).
That loses both properties above.

## Before you start

- `<phone-ip>` is reserved for the phone in the router. If the address changes, the route breaks.
- The Tailscale module is on in Homedroid, and the phone is in the tailnet.
- The client device is in the same tailnet.

## Setup

Do this from home, so that a Tailscale restart can't cut off your access.

1. In the Homedroid dashboard, open the Tailscale settings, enter `<phone-ip>/32` in
   **Subnet routes** and save. If it offers to restart Tailscale, agree.
2. In the [Tailscale admin console](https://login.tailscale.com/admin/machines), find the phone, open
   **⋯ → Edit route settings**, select `<phone-ip>/32` and save.
   The route doesn't work until it is approved.
3. On the client, turn Wi-Fi off and Tailscale on, then open `http://<phone-ip>:4533`.
4. Use `<phone-ip>` in all apps and bookmarks. Away from home, just turn Tailscale on.

## Troubleshooting

| Symptom | What to check |
|---|---|
| The route isn't in the admin console | Restart Tailscale in the Homedroid dashboard and reload the page |
| Works at home, but not away | Tailscale is on, the route is approved, and **Use Tailscale subnets** is on in the Android app |
| Stopped working everywhere away from home | The phone's node key may have expired: check the phone in the admin console |
| Stopped working after a router change | The phone's LAN address. If it is new, update **Subnet routes** and approve the new route |

To see which routes the phone advertises (`AdvertiseRoutes`):

```sh
ssh homedroid 'tailscale debug prefs'
```

## Undo

Clear **Subnet routes** in the Homedroid dashboard and save.
