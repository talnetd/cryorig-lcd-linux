# cryorig-lcd-linux

Bring the LCD on a **Cryorig AIO cooler** back to life on Linux.

On Windows the screen is driven by Cryorig's **C-FX** app. On Linux nothing talks
to it, so it stays blank or shows the Cryorig logo. `cryorig-lcd` is a small
Python script (standard library only) that speaks the screen's protocol and feeds
it CPU, GPU, memory, disk and network stats every second, so the dashboard theme
stored on the screen works again.

Tested with a screen that reports itself as USB `1d6b:0132` "Cryorig USB Device",
480x480, firmware `V1.0.5`, on Arch Linux.

## Install

```bash
git clone https://github.com/talnetd/cryorig-lcd-linux
cd cryorig-lcd-linux
./install.sh
```

This copies the script to `~/.local/bin`, adds a udev rule so your user can open
the screen without root, and starts a systemd user service. Logs:
`journalctl --user -u cryorig-lcd -f`.

Try it by hand first:

```bash
cryorig-lcd --info          # say hello, print firmware/serial/rotation
cryorig-lcd --stats         # print the stats it would send
cryorig-lcd --seconds 30    # feed the screen for 30 seconds
```

## What is sent

| Group  | Source on Linux                                   |
|--------|---------------------------------------------------|
| CPU    | load from `/proc/stat`, temperature from `k10temp` (Tctl), average clock |
| GPU    | `nvidia-smi` (load, temperature, fan %, clock, power) |
| Memory | `/proc/meminfo`, DDR5 temperature from `spd5118`  |
| Disk   | usage of `/`, NVMe temperature                    |
| Network| upload/download KB/s from `/proc/net/dev`         |

Board fan speeds, motherboard temperature and CPU power are sent as 0 for now.
Pull requests for AMD GPUs, Intel CPUs and fan sensors are welcome.

## Protocol

Worked out from the C-FX app's own debug logs. The screen runs its own Linux and
draws the theme itself; the PC only sends small HTTP-like text messages over USB HID.

**Frame**

```
5A | escape( LEN_hi LEN_lo | payload | CHECKSUM ) | 5A
```

- `LEN` is the whole unescaped frame length: `len(payload) + 5`, big-endian.
- `CHECKSUM` is `sum(LEN bytes + payload) & 0xFF`.
- Inside the frame, `5A` is escaped as `5B 01` and `5B` as `5B 02`.
- Each frame is written as one 1024-byte HID output report (report id `0`),
  zero-padded. Replies come back the same way.

**Payload**

```
POST conn 1\r\n
SeqNumber=0\r\n
Date=<unix ms>\r\n
ContentType=json\r\n        (only with a body)
ContentLength=<n>\r\n       (only with a body)
\r\n
<json body>
```

Replies look like `1 200\r\nAckNumber=<seq+1>\r\n...\r\n\r\n<json>`.

**Messages used**

| Request                     | Body                             | Notes |
|-----------------------------|----------------------------------|-------|
| `POST conn`                 | none                             | Handshake. Reply has firmware versions, serial, `brightness`, `degree` (rotation), `timeout` |
| `POST power`                | `{"event":"resume"}`             | Wake the screen |
| `POST realtimeDisplay`      | `{"enable":true}`                | Show the live dashboard instead of the logo |
| `STATE all`                 | stats JSON (see `--stats`)       | Sent every second |
| `POST transport` / `transported` | `{"type":"media","fileSize":n,"fileName":"x.osd"}` | Theme upload, block format not decoded yet |

Other command names seen in the app: `brightness`, `rotate`, `config`, `reset`,
`displayInSleep`, `sysinfoDisplay`, `fanLCDSet`, `mediaDelete`, `recovery`.

## Not affiliated

This project is not affiliated with or endorsed by Cryorig. Use it at your own risk.
