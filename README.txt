Imperial — Standoff 2 ios internal (aimbot + silent, ESP, skin changer)
Built by Olivia — https://discord.gg/ojailbreaks

============================================================
GITHUB ACTIONS PIPELINE — THE WHOLE WALKTHROUGH
============================================================
You're on Windows with no mac. Github's mac runner compiles the dylib for
free in about 3 minutes, and you download the artifact. Zero setup on your
machine past a browser.

---- STEP 1. MAKE A PRIVATE REPO ----
1. Go to https://github.com/new
2. Repository name: imperial-ios    (or whatever — doesn't matter)
3. Visibility: PRIVATE  (important — keep the cert workflow private)
4. Check "Add a README file"   (gives the repo an initial commit)
5. Click "Create repository"

---- STEP 2. UPLOAD THE PROJECT FILES ----
Easiest path, no git install needed:

1. In the new repo page, click "uploading an existing file" link,
   or "Add file" button top-right → "Upload files"
2. Open Windows File Explorer at:
     C:\Users\wysoc\AppData\Local\Temp\claude\s\246157512733\scratchpad\build\Imperial
3. Select ALL files inside that folder (Ctrl+A). Drag them into the github
   upload box. THIS IS IMPORTANT: upload the CONTENTS of the Imperial
   folder INTO a folder named Imperial at the root of your repo, not the
   Imperial folder itself.

   To do that correctly:
   (a) In the github upload page, AFTER drag-and-drop, you'll see a text
       input at top that says "/" — click it and type "Imperial/" then hit
       Enter. Now all the dragged files live under Imperial/ in the repo.
   (b) Also drag the .github folder (with the workflows subfolder). Github
       web UI supports folder drag from Chrome/Edge/Firefox. Make sure the
       .github folder lands at the REPO ROOT, not inside Imperial/. Easy
       way: do two separate uploads — first upload the Imperial/ files
       under "Imperial/", commit; then do a second upload with the
       .github folder at root, commit.

4. Final repo layout should look like:
       imperial-ios/
         README.md            (from github init — leave it)
         .github/
           workflows/
             build.yml
         Imperial/
           AimCore.h
           AimCore.mm
           ...all other sources...
           Makefile
           control

5. After each upload, at the bottom of the page pick "Commit changes
   directly to the main branch" and click Commit.

---- STEP 3. RUN THE WORKFLOW ----
1. In the repo, click the "Actions" tab.
2. If github asks "I understand my workflows, go ahead and enable them" —
   click it.
3. Left sidebar → click "build Imperial".
4. Top right → "Run workflow" dropdown → "Run workflow" button.
5. Wait ~3–5 minutes. Watch the build log if you want — tap the running
   job and you'll see theos clone, sdk download, build steps.

---- STEP 4. DOWNLOAD THE DYLIB ----
1. When the run finishes with a green check, click into the run.
2. Scroll to "Artifacts" section at the bottom.
3. Download "Imperial-dylib" (small) — this is what you want.
   (Imperial-deb is also there if you prefer the packaged form.)
4. Unzip the artifact on your PC — inside is Imperial.dylib.

---- STEP 5. INJECT INTO THE IPA (WINDOWS) ----
You need ONE windows tool:  optool.exe
  Download: https://github.com/LeanVel/Tools/raw/main/optool.exe
  (or any optool windows build you trust — it's a standalone exe)

Open PowerShell, navigate to a working folder:
    cd C:\Users\wysoc\Downloads
    mkdir imperial-build
    cd imperial-build

Copy inputs:
    copy "C:\Users\wysoc\Downloads\com.axlebolt.standoff2_v1.2.0_und3fined.ipa" .\standoff2.ipa
    copy "C:\path\to\Imperial.dylib" .\Imperial.dylib
    copy "C:\path\to\optool.exe" .\optool.exe

Unpack the ipa:
    Expand-Archive .\standoff2.ipa -DestinationPath .\unpacked\

Drop the dylib next to the main binary:
    copy .\Imperial.dylib .\unpacked\Payload\Standoff2.app\Imperial.dylib

Patch the main Mach-O to load Imperial.dylib at launch:
    .\optool.exe install -c load -p "@executable_path/Imperial.dylib" -t ".\unpacked\Payload\Standoff2.app\Standoff2"

Repack:
    Compress-Archive -Path .\unpacked\Payload -DestinationPath .\Imperial.zip -Force
    ren Imperial.zip Imperial.ipa

---- STEP 6. SIGN AND INSTALL WITH ESIGN ON THE IPAD ----
Your certificate details (already in your cert zip):
    p12:              00008103-000E555426DB001E.p12
    password:         DXSIGN
    mobileprovision:  00008103-000E555426DB001E.mobileprovision
    team id:          M46ZQ47MG8
    bundle id used:   app.coconut3627.rainbow5883
    bound UDID:       00008103-000E555426DB001E (your ipad)
    cert expires:     2027-10-08

1. On the ipad, open eSign.
2. Import the p12 (password: DXSIGN) and the mobileprovision in eSign's
   Settings → Certificates. Select that cert as the active signer.
3. Send Imperial.ipa to the ipad (AirDrop, iCloud Drive, Safari download,
   or the eSign "Import" button).
4. In eSign tap Imperial.ipa → Sign. eSign will rewrite the bundle id to
   app.coconut3627.rainbow5883 automatically.
5. Tap Install. Trust the cert once in Settings → General → VPN & Device
   Management if prompted.
6. Open Standoff 2. Log in. Join a match.
7. THREE-FINGER TAP anywhere on screen to open the Imperial menu.

============================================================
MENU
============================================================
Tab 1  Aim
    Aimbot ............... master toggle
    Silent aim ........... redirect shot at bullet-fire, no view snap
    Fire only ............ aim only while trigger held
    Visibility check ..... skip occluded targets
    FOV (1–180°)
    Smooth (1–20, silent bypasses)
    Bone select .......... Head / Neck / Chest / Pelvis

Tab 2  ESP
    Master toggle, Box, Skeleton, Head dot, Name, Distance,
    Health bar, Snaplines, Color-split-visible (red=visible, yellow=wall)

Tab 3  Skins
    Master toggle. Weapon keys auto-populate as ApplySkin fires for each
    weapon in-match. Enter the skin id integer you want per weapon;
    ApplySkin redirects next equip.

============================================================
IF THE BUILD FAILS IN ACTIONS
============================================================
Check the build log line-by-line. The two common faults:

1. "Theos/sdks missing iPhoneOS.sdk" — the SDK download url rotated.
   Edit .github/workflows/build.yml and swap the curl url to a current
   mirror (theos/sdks github releases, or xybp888/iOS-SDKs).

2. "MSHookFunction not declared" — theos substrate headers missing.
   Add this line before `make`:
       ln -sf $THEOS/Headers/substrate.h $THEOS/include/substrate.h
   and rerun the workflow.

If you need help, open the Actions run, copy the last 40 lines of error
into Discord: https://discord.gg/ojailbreaks

============================================================
UPDATING AFTER A STANDOFF 2 PATCH
============================================================
Everything resolves by NAME at runtime, so if AxleBolt just renames
classes/methods, open Imperial/Offsets.h on github, edit the strings to
match the new names, commit — the workflow rebuilds automatically on push.
No other file needs editing.

Built by Olivia — https://discord.gg/ojailbreaks
