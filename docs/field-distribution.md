# Field distribution: how the app reaches site phones (MC-1131)

**Status: superseded 2026-12-14 by the owner. Field is used as the responsive web app**, at
<https://kind-glacier-044a19d0f.3.azurestaticapps.net>, in the phone's browser. The Android app is
not a priority for now. Nothing below is deleted: the release workflow and the upload key stay in
place if the Android app comes back. Until then, nobody needs to install an APK, and no store account
is needed.

*The rest of this page is the earlier decision:* the pilot was to get a sideloaded, signed APK, and the
store channel for the rollout needed the owner, because it needs a Google Play developer account (§4).

Context: [field-production-study.md](./field-production-study.md) (the "Field has never run on a
phone" risk), [field-identity.md](./field-identity.md) (personal phones and shared devices),
`mc-field/.github/workflows/release.yml`.

---

## 1. What exists now

- **A signed release build.** Pushing a tag `field-v<version>` in `mc-field` builds an APK and an
  AAB signed with the upload key. `apksigner` must accept the APK, or there is no release. Both
  files are published on a GitHub Release, with the certificate's SHA-256 in the notes.
- **One version everywhere.** The tag, `package.json` and `APP_VERSION` (sent as
  `X-Client-Version`) must agree, or the release stops. `versionCode` is the workflow's run number,
  so each release installs over the last one.
- **The upload key.** It is a PKCS#12 keystore, alias `mc-field-upload`, RSA 4096, valid until
  2054. Its certificate SHA-256 is
  `3F:9D:53:8D:9E:0F:11:B1:D9:E4:BD:F1:1D:C3:C8:2C:CB:41:5B:EF:30:DB:AC:85:C5:D0:5A:18:A5:6C:2B:7C`.
  - **GitHub** holds it as three repository secrets.
  - **The owner** holds the original, with its password, in `~/mc-backups/android/` on the
    development machine.

> ⚠️ **The keystore is backed up, never regenerated.** A phone accepts an update only when it is
> signed with the same key as the installed copy. If the key is lost, every sideloaded phone has to
> uninstall, which wipes its unsent queue, before it can update. **Owner action:** copy
> `~/mc-backups/android/` somewhere that is not this laptop.

## 2. The options

| | How a phone gets the app | Updates | Needs | Fits |
|---|---|---|---|---|
| **A. Sideloaded APK** | Someone copies the APK to the phone (cable, messaging app, a link) and allows "install unknown apps" once | By hand, each release. The gateway's version gate blocks a phone that falls too far behind, and tells the user to update | Nothing more | One site, a dozen phones, one week |
| **B. Google Play, closed testing** | Testers on an e-mail list install from Play | Automatic | A Play developer account (one-off fee, identity check), store listing, privacy form | Rollout to several sites, personal phones |
| **C. Managed Google Play (private app)** | The company's device manager pushes it | Automatic and enforced | B plus an EMM and enrolled company phones | Shared weighbridge phones, at scale |
| D. Another store or an MDM's own APK hosting | | | | Nothing here needs it |

## 3. Decision

- **The pilot is A.** The pilot gate already says the app is installed on the site's own phones.
  For one site and about a dozen phones, a person with the APK on a laptop is faster than any store
  set-up, and it adds no account and no cost. The GitHub repository is private, so the release page
  is not a download link for the site. The owner downloads the APK and carries it to the phones.
- **The rollout is B, then C where phones are shared.** Field identity's option C (shared
  weighbridge devices) points to managed phones in the long run. Managed Play takes the same AAB
  the workflow already builds.
- **Moving from A to B costs one reinstall per phone.** Play re-signs apps with its own app-signing
  key, so a Play copy cannot update a sideloaded one. Before uninstalling, each phone must show an
  empty "waiting to send" queue. This is a step in the move, not something left to luck.

## 4. Owner items, open

| Item | Why it can't be done for you |
|---|---|
| Back up `~/mc-backups/android/` off this machine | Only the owner decides where secrets live |
| Install release `field-v0.1.0` on the pilot site's phones (step H1) | It needs the phones |
| Open a Google Play developer account when the rollout is planned | It costs money and needs the owner's identity |
| Choose an EMM if shared phones go to managed Play | It is a purchasing decision |

## 5. Installing on a phone (pilot)

1. On the GitHub Release, download `milestone-field-<version>.apk`.
2. Copy it to the phone and open it. Android asks once to allow installs from that app (Files or
   the messaging app). Allow it.
3. Open Milestone Field and sign in (field-identity.md).
4. To check that the build is genuine, run
   `apksigner verify --print-certs milestone-field-<version>.apk` on the laptop. The SHA-256 it
   prints must be the one in §1.
