# iOS Toolbox

**Full-featured iOS system toolkit built on [lara-f2](https://github.com/Ping-2o/lara-f2)'s ANE F2 kernel R/W.**

iOS 27.0 – 27.2.1 · No code signing required (runs with kernel R/W)

---

## What's Inside

### From lara-f2 (exploit core + all original features)
- **ANE F2 kernel R/W** — profile-driven KASLR slide pin, kread/kwrite, signed offset profiles
- **Sandbox escape** — SBX relink + VFS overwrite
- **RemoteCall** — SpringBoard injection via socket carrier
- **File Manager** — VFS namecache, recursive search, file edit
- **SpringBoard Customizer** — home screen, dock, icons
- **Liquid Glass** — blur & glass tweaks
- **Passcode Themes** — import .passthm/.zip
- **Cylinder** — 62 page-turn animation effects (embedded Lua 5.5.1)
- **dirtyZero** — tweak collection
- **Font Overwrite** — system-wide font replacement
- **MobileGestalt Editor** — device feature flags
- **System Color Patcher** — accent/tint colors
- **App Decrypt** — vm_map_copy rewrite
- **JIT Enabler** — for sideloaded apps
- **3 App Bypass / Unblacklist**
- **OTA Blocker / Screen Time bypass**
- **Card Overwrite / Custom Overwrite**
- **Show Hidden Icons / VarClean**
- **Tweak Loader** — recipes, SnowBoard Lite, Gravity, Snow, IconBounce
- **Cyanide ports** — full set of home/status/tools tweaks
- **Fluidity** — animation speed control

### New features (this fork)

#### 🎨 Customization
- **Status Bar Editor** — reorder items, show seconds, custom clock format
- **Carrier Text** — custom carrier name
- **Lock Screen Shortcuts** — replace flashlight/camera buttons
- **Charging Animation** — custom charge screen
- **Animation Speed** — global animation multiplier with presets
- **System Colors** — accent & tint color picker
- **Dark Mode Override** — force dark on all apps
- **Corner Radius** — adjustable screen corners
- **Resolution Scaling** — display scale factor via MobileGestalt

#### 🔧 System Tools
- **System Info** — full device/kernel/memory/storage overview
- **Process Manager** — view running processes via sysctl
- **System Log** — live syslog/os_log stream with color-coded output
- **Plist Browser** — browse and edit any plist on the device
- **App Manager** — browse all app containers and bundle data
- **Cache Cleaner** — clear system and app caches
- **Crash Log Viewer** — browse crash reports on-device

#### 🌐 Network
- **Port Scanner** — scan hosts for open ports with service detection
- **mDNS/Bonjour Browser** — discover local network services
- **Hosts Editor / Ad Blocker** — system-wide ad blocking via /etc/hosts with preset block lists
- **DNS Override** — custom DNS with presets (Cloudflare, Google, Quad9, AdGuard)
- **Wi-Fi Passwords** — view saved network passwords
- **Proxy Manager** — quick-switch proxy configs
- **APN Editor** — hidden cellular APN settings
- **Hotspot Tweaks** — max clients, throttle flags
- **Local Web Server** — serve files on LAN

#### 📡 NFC
- **Tag Reader** — read any NFC tag (NDEF, MIFARE, ISO 14443/15693)
- **Tag Writer** — write NDEF records (text, URL, vCard, Wi-Fi)
- **Tag Cloner** — full memory dump & restore
- **NFC Triggers** — tap tag → run custom action
- **Wi-Fi Provisioning** — write Wi-Fi config to NFC tags
- **Asset Tags** — IT inventory NFC stickers
- **Amiibo Manager** — read & manage Amiibo data

#### 🔒 Privacy
- **App Lock** — lock apps with Face ID / passcode
- **Stealth Apps** — hide apps from home screen & Spotlight
- **Photo Vault** — hidden encrypted photo storage
- **Sensor Firewall** — block camera/mic/GPS per-app
- **Force PiP** — picture-in-picture for any app
- **Per-App VPN** — route specific apps through VPN
- **Location Spoof** — override GPS coordinates with presets

#### ⚡ Automation
- **Scheduled Tasks** — time-based actions
- **Auto Profiles** — settings by Wi-Fi / location (home vs work)
- **Background Keep-Alive** — prevent apps from being killed
- **Per-App Volume** — individual volume per app
- **Split Screen** — iPad-style multitasking on iPhone
- **Custom Haptics** — vibration patterns per contact/app
- **Keyboard Height** — resize system keyboard
- **NFC Triggers** — NFC tag → custom action

---

## Project Structure

```
ios-toolbox/
├── App/                        SwiftUI app entry, tabs, main views
├── Bridge/                     ObjC bridging headers
├── Config/                     Entitlements
├── Core/                       Exploit manager, sandbox escape, helpers
│   └── Exploit/                ExploitManager, SandboxEscape, RemoteProfileUpdater
├── Features/
│   ├── AdminTools/             System info, processes, plist editor, MobileGestalt, app manager
│   ├── Automation/             Scheduled tasks, auto profiles, split screen, per-app volume
│   ├── Customization/          SpringBoard, status bar, fonts, colors, animations
│   ├── FileManager/            New root file browser with hex view
│   ├── LaraFileManager/        Original lara file manager (SantanderView)
│   ├── LaraTweaks/             All lara-f2 original tweaks + Cyanide + Cylinder + etc.
│   ├── NFCTools/               Reader, writer, cloner, triggers, Wi-Fi provisioning, asset tags
│   ├── NetworkTools/           Port scanner, mDNS, hosts editor, DNS, Wi-Fi passwords
│   └── Privacy/                App lock, stealth, sensor firewall, PiP, location spoof
├── kexploit/                   lara-f2 exploit core (libkrw, offsets, ANE templates)
│   ├── pe/                     Post-exploit: SBX, VFS, vnode, APFS
│   ├── TaskRop/                RemoteCall
│   ├── terminus_runtime/       Terminus ANE-direct backend
│   └── terminus_templates/     Sealed template families (.hwx)
├── Licenses/                   AGPL-3.0, GPL-3.0, Terminus notices
├── PartyUI/                    Reusable UI components from lara
├── Resources/                  Localizations (en, zh-Hans, zh-Hant)
├── UI/Themes/                  Theme manager
└── tweaks/                     TweakABI header
```

## Stats

- **212 Swift files** + 31 ObjC + 33 headers
- **~69,000 lines** of code
- **30 ANE model templates**
- **3 localizations** (English, Simplified Chinese, Traditional Chinese)

---

## Build

Open in Xcode, set the bridging header to `Bridge/Toolbox-Bridging-Header.h`, add CoreNFC framework, build & sideload. With kernel R/W active, no developer certificate is required — the trust cache can be patched to accept unsigned binaries.

---

## Credits & Licenses

- **lara-f2** — [Ping-2o](https://github.com/Ping-2o/lara-f2) (AGPL-3.0)
- **Upstream lara** — rooootdev & contributors
- **Terminus** — 0xjohnny, ecc521, forcequit, htrowii (GPL-3.0)
- **Cyanide** — kolbicz (AGPL-3.0)
- **Cylinder-Reborn** — ryannair05 (MIT)
- **Fluidity** — RomashkaTea (GPL-3.0)

This project is distributed under **AGPL-3.0**. See `Licenses/` for all license texts.
