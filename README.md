# Android 17 for the Redmi Note 12 4G (tapas)

This repo holds the list of source code needed to build LineageOS 24.0 (Android 17) for the Redmi Note 12 4G, codename `tapas`. The NFC model, `topaz`, uses the same build.

**Status: nothing here has been built or booted yet.** The files were checked by reading and by scripts on a Windows PC. Expect to fix errors during the first build.

## Words used here

| Word | Meaning |
|---|---|
| ROM | The Android system you install on the phone. |
| Stock | The original Xiaomi system (HyperOS). |
| LineageOS | A free Android system. Ours is LineageOS plus files for this phone. |
| Repo | One folder of source code with its history, stored on GitHub. |
| `repo` | A command that downloads the 1,200 or so repos Android is made of. |
| Manifest | The XML list that tells `repo` what to download. Ours is `local_manifests/tapas.xml`. |
| Branch | A named version of a repo, for example `17`. |
| Fork | Your own copy of someone else's repo on GitHub. |
| Device tree | Settings that describe this phone to the build. |
| Vendor blobs | Closed files from Xiaomi and Qualcomm that have no source code. |
| Kernel | The core that talks to the hardware. We use one that is already compiled. |
| HAL | Code between Android and one piece of hardware, such as the speaker. |
| SELinux policy | Rules for what each program may access. |
| Bootloader | The first program that starts. It must be unlocked to install a ROM. |
| Fastboot | A phone mode that lets a PC write system files over USB. |
| Recovery | A small system on the phone used to install ROMs and wipe data. |
| Partition | A section of the phone's storage, such as `boot`. |

## Part 1. The repos on GitHub (done)

Every repo and branch the build needs is in <https://github.com/TapasKitchen>. You have nothing to do here. Start at Part 2.

## Part 2. Rent and prepare the server

| Need | Amount | Source |
|---|---|---|
| Processor | 64-bit x86. Google quotes about 6 hours for a full build on 6 cores and 40 minutes on 72 cores. | [Android requirements](https://source.android.com/docs/setup/start/requirements) |
| Memory | 64 GB | Same page, and the [LineageOS build guide](https://wiki.lineageos.org/devices/marble/build/variant1/) |
| Free disk | At least 400 GB, SSD. Add 50 GB if you use `ccache` below. | Same two pages |
| System | Ubuntu, 64-bit. LineageOS tests its guide on Ubuntu 20.04. | Same two pages |

The steps below follow that LineageOS guide. It is written for another Xiaomi phone, `marble`; the server steps are the same.

**2.1 Install the tools**

```bash
sudo apt update
sudo apt install bc bison build-essential ccache curl erofs-utils flex g++-multilib gcc-multilib git git-lfs gnupg gperf imagemagick kmod protobuf-compiler python3-protobuf lib32readline-dev lib32z1-dev libdw-dev libelf-dev libgnutls28-dev lz4 libsdl1.2-dev libssl-dev libxml2 libxml2-utils lzop pngcrush rsync schedtool squashfs-tools xsltproc xxd zip zlib1g-dev python-is-python3 xz-utils tmux
```

On Ubuntu 26.04 or newer, replace `libxml2` with `libxml2-16`. Success: the command ends without a line starting with `E:`.

**2.2 Install `repo` and set your name**

```bash
mkdir -p ~/bin ~/android/lineage
curl https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod a+x ~/bin/repo
export PATH="$HOME/bin:$PATH"
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
git lfs install
repo version
```

Success: the last command prints `repo launcher version` and a number.

**2.3 Keep work running if your connection drops**

```bash
tmux
```

If you get disconnected, log in again and run `tmux attach`.

## Part 3. Download the source

**3.1 Choose the LineageOS version**

```bash
cd ~/android/lineage
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs --no-clone-bundle
```

Success: it says `repo has been initialized`.

**3.2 Add our phone's list**

```bash
mkdir -p .repo/local_manifests
curl -fL https://raw.githubusercontent.com/TapasKitchen/local_manifests/main/local_manifests/tapas.xml -o .repo/local_manifests/tapas.xml
```

Success: `ls .repo/local_manifests` prints `tapas.xml`.

**3.3 Download everything.** This takes a long time.

```bash
cd ~/android/lineage
repo sync
```

Success: it ends with `repo sync has finished successfully`. If it stops with a network error, run it again; it continues where it stopped. If an error names a `TapasKitchen` repo, check that the repo and branch in `tapas.xml` exist on GitHub.

**3.4 Add the tapas fixes.** Do this after every `repo sync`. One patch fixes silent calls after a crash of the sound service, the other five are for MiuiCamera.

```bash
git clone -b lineage https://github.com/TapasKitchen/local_manifests.git ~/tapas
cd ~/android/lineage
bash ~/tapas/lineage/apply.sh
```

Success: it ends with `All fixes are in.` Skip the `git clone` line if `~/tapas` already exists.

## Part 4. Build

**4.1 Optional: speed up later builds**

```bash
export USE_CCACHE=1
export CCACHE_EXEC=/usr/bin/ccache
ccache -M 50G
```

**4.2 Load the build commands.** Do this in every new terminal and after every `repo sync`.

```bash
cd ~/android/lineage
source build/envsetup.sh
ls device/xiaomi/tapas-kernel/modules/vendor_dlkm/qca_cld3_wlan.ko
```

Success: `ls` prints the file name. This step also unpacks the Wi-Fi driver. If the file is missing, Wi-Fi will not work.

**4.3 Check the phone settings load**

```bash
breakfast tapas
```

Success: it prints a list that includes `TARGET_PRODUCT=lineage_tapas`. An error here is about missing files or settings, and is quick to retry.

**4.4 Make your own signing keys.** Without this, the ROM uses public test keys that anyone can sign updates with. Do it once, and keep a private backup of `vendor/lineage-priv/keys`. From the [LineageOS signing guide](https://wiki.lineageos.org/signing_builds):

```bash
mkdir -p vendor/lineage-priv
cp -r lineage/scripts/lineage-priv-template vendor/lineage-priv/keys
cd vendor/lineage-priv/keys
./keys.sh
croot
```

**4.5 Build the ROM**

```bash
brunch tapas 2>&1 | tee build.log
```

Success: it prints `Package Complete:` and a path ending in `UNOFFICIAL-tapas.zip`. If it fails, look for the first line containing `error:` or `FAILED:` in `build.log`; later errors are often caused by the first.

**4.6 Find the files**

```bash
ls -lh $OUT/*.img $OUT/lineage-24.0-*-UNOFFICIAL-tapas.zip
```

## Part 5. Before you touch the phone

**5.1 Back up your data.** Unlocking the bootloader and installing a ROM both erase the phone. Copy photos, files, chat backups and two-factor login codes to another device, and open a few copies to check them. With USB debugging on and Google's [platform-tools](https://wiki.lineageos.org/adb_fastboot_guide.html) installed, this copies the shared storage:

```bash
adb pull /sdcard/ phone-backup
```

It does not copy app data, SMS or call history.

**5.2 Test stock first.** Make calls, send an SMS and use mobile data on stock. LineageOS warns that if these fail on stock they will also fail on the ROM, and that some phones need VoLTE used once on stock.

**5.3 Download the way back to stock now.** You need the *fastboot* package (`.tgz`) for your exact model and region. See your version in Settings > About phone.

| Phone and region | Version | Link on Xiaomi's server |
|---|---|---|
| tapas Global | OS2.0.210.0.VMTMIXM | [download](https://cdnorg.d.miui.com/OS2.0.210.0.VMTMIXM/tapas_global_images_OS2.0.210.0.VMTMIXM_20261022.0000.00_15.0_global_4652175f01.tgz) |
| tapas India | OS2.0.206.0.VMTINXM | [download](https://cdnorg.d.miui.com/OS2.0.206.0.VMTINXM/tapas_in_global_images_OS2.0.206.0.VMTINXM_20261104.0000.00_15.0_in_f02d31ea8a.tgz) |
| tapas Turkey | OS2.0.206.0.VMTTRXM | [download](https://cdnorg.d.miui.com/OS2.0.206.0.VMTTRXM/tapas_tr_global_images_OS2.0.206.0.VMTTRXM_20261104.0000.00_15.0_tr_a30645e1d0.tgz) |
| topaz Global | OS2.0.210.0.VMGMIXM | [download](https://cdnorg.d.miui.com/OS2.0.210.0.VMGMIXM/topaz_global_images_OS2.0.210.0.VMGMIXM_20260921.0000.00_15.0_global_386fb11787.tgz) |
| topaz Europe | OS2.0.216.0.VMGEUXM | [download](https://cdnorg.d.miui.com/OS2.0.216.0.VMGEUXM/topaz_eea_global_images_OS2.0.216.0.VMGEUXM_20261201.0000.00_15.0_eea_cd6a94d27c.tgz) |

The links were found through the [XiaomiFirmwareUpdater tracker](https://github.com/XiaomiFirmwareUpdater/miui-updates-tracker), which also lists other regions and newer versions.

**5.4 How to return to stock**

This comes from reading the scripts inside Xiaomi's packages. It erases the phone.

1. Extract the `.tgz` fully on Windows, to a short path such as `C:\stock`.
2. Power the phone off. Hold Volume Down + Power until `FASTBOOT` appears, then connect USB.
3. In the extracted folder, run `fastboot getvar product`. It must say `tapas`, or `topaz` if you have the NFC model and its package.
4. Run `fastboot getvar anti`. If it shows a number higher than the one in `images\anti_version.txt` (no file means 0), stop: that package is too old for the phone.
5. Run `flash_all.bat`. It writes every partition and restarts the phone.

**Do not run `flash_all_lock.bat`** unless you want to lock the bootloader again. It ends with `fastboot oem lock`. Locking a phone that has a custom ROM can leave it unusable, as the [LineageOS FAQ](https://wiki.lineageos.org/faq.html) warns.

**5.5 Unlock the bootloader.** This erases the phone. Follow "Unlocking the bootloader" in the [LineageOS guide for a Xiaomi phone](https://wiki.lineageos.org/devices/marble/install/variant1/), using Xiaomi's [Mi Unlock](https://en.miui.com/unlock/download_en.html) tool. Xiaomi may make you wait up to 30 days, so start early.

## Part 6. Install the ROM

**No one has verified these steps on tapas with this build.** They are the official LineageOS steps for `marble`, with `init_boot` added because our device tree builds it. Have someone who has flashed a tapas read them first. Do not continue after any step fails.

**Update stock first.** Install the newest stock HyperOS 2 (Android 15) from Settings > About phone. This is easiest before you unlock the bootloader (5.5):

| Phone | Stock version our files match |
|---|---|
| tapas Global | OS2.0.210.0.VMTMIXM |
| topaz Global | OS2.0.211.0.VMGMIXM |
| Other regions | The newest HyperOS 2 for your region. Nobody has checked these with our files. |

The ROM does not contain the modem, bootloader or other firmware. It uses what stock left on the phone. Never flash firmware made for the other model: the tapas and topaz files are different, and a wrong bootloader file can leave the phone unable to start.

1. Copy the `.zip`, `boot.img`, `init_boot.img`, `vendor_boot.img`, `dtbo.img` and `recovery.img` from the server to the PC.
2. Remove all Google accounts from the phone. Start fastboot mode as in 5.4.
3. Write the start-up partitions:

   ```bash
   fastboot flash boot boot.img
   fastboot flash init_boot init_boot.img
   fastboot flash vendor_boot vendor_boot.img
   fastboot flash dtbo dtbo.img
   fastboot reboot bootloader
   fastboot flash recovery recovery.img
   fastboot reboot recovery
   ```

   Success: each `flash` line ends with `OKAY`, and the phone shows a recovery with the LineageOS logo.
4. On the phone: **Factory reset** > **Format data / factory reset**.
5. On the phone: **Apply update** > **Apply from ADB**. On the PC:

   ```bash
   adb -d sideload lineage-24.0-DATE-UNOFFICIAL-tapas.zip
   ```

   Success: `Total xfer: 1.00x`. LineageOS says stopping at 47% with `Success` or `No error` is also fine.
6. Google apps are optional and must go in now, before the first start. See [LineageOS and Google apps](https://wiki.lineageos.org/gapps).
7. **Reboot system now.** The first start can take 15 minutes.

If it does not start, return to stock with 5.4.

## Part 7. Test calls, SMS and data

Nobody has tested these on a phone with this build. Do the tests in order and write down pass or fail. Use the same SIM cards that worked on stock (5.2). Do not call emergency numbers as a test.

| # | Test | How | Pass |
|---|---|---|---|
| 1 | SIM found | Settings > Network & internet > SIMs | Your operator's name and signal bars appear |
| 2 | SMS | Send one to another phone, then have it reply | Both messages arrive |
| 3 | Outgoing call | Call another phone and talk for a minute | Both people hear each other |
| 4 | Incoming call | Have the other phone call you, once with the screen off | It rings, and both people hear each other |
| 5 | 4G data | Turn Wi-Fi off and open a website | The status bar shows 4G or LTE and the page loads |
| 6 | VoLTE (calls over 4G) | In the SIM's settings, turn on **4G calling** or **VoLTE**. Dial `*#*#4636#*#*`, open **Phone information**, then the three-dot menu > **IMS Service Status**. Then make a call. | It shows `Registered` and `Voice over LTE: Available`. The phone stays on 4G during the call. |
| 7 | VoWiFi (calls over Wi-Fi) | In the SIM's settings, turn on **Wi-Fi calling**. Turn on airplane mode, then Wi-Fi, wait a minute, and make a call. | The call connects and has sound |
| 8 | Two SIMs | Repeat tests 2 to 6 with the second SIM. Switch mobile data from one SIM to the other. | Everything also works on SIM 2, and data returns after the switch |
| 9 | Airplane mode | Turn it on for 30 seconds, then off | Signal and data return within a minute, and a call works |

Tests 6 and 7 only work if your operator supports them on this phone. If they also failed on stock, that is not a ROM fault.

**If a test fails**, save the logs. Connect USB, turn on USB debugging, and run on the PC:

```bash
adb logcat -b all -G 16M
adb logcat -b all -c
```

Repeat the failed test now, then run:

```bash
adb logcat -b all -d -v threadtime > all-log.txt
adb logcat -b radio -d -v threadtime > radio-log.txt
adb logcat -b crash -d > crash-log.txt
adb shell dumpsys telephony.registry > registry.txt
adb shell dumpsys isub > sims.txt
adb shell dumpsys carrier_config > carrier.txt
adb shell dumpsys activity service org.codeaurora.ims > ims.txt
adb shell dumpsys package com.qti.phone > qti.txt
adb shell getprop > props.txt
```

These files contain phone numbers and SIM details. Send them only to someone you trust, and do not post them in public.

Look in `crash-log.txt` first. These names tell you which part failed:

| Name after `Process:` | Part |
|---|---|
| `com.android.phone` | Android's own phone code. All calls, SMS and data stop. |
| `org.codeaurora.ims` | VoLTE and VoWiFi |
| `com.qti.phone` | Qualcomm helper for SIM and radio settings |

**If normal calls fail but SMS and data work**, turn off **4G calling** in the SIM's settings and call again. If that helps, the fault is in VoLTE. The way to build without VoLTE is described under Known risks. Use it only if you must: operators that have closed 2G and 3G then cannot connect any call.

## What each repo is for

"Ready" means it is in TapasKitchen on GitHub today.

### Required to build

| Repo | Why | Source and branch | Android 17 status |
|---|---|---|---|
| android_device_xiaomi_tapas | Device tree | Ours, `17` | Ready |
| proprietary_vendor_xiaomi_tapas | Vendor blobs, including the Qualcomm calling apps | Ours, `17` | Ready. From official OS2.0.210.0.VMTMIXM (Android 15). Xiaomi has not released Android 16 or 17 for this phone. |
| android_device_xiaomi_tapas-kernel | Compiled 5.15.202 kernel and drivers | Ours, `17` | Ready. GPU driver from OS2.0.210.0.VMTMIXM. Xiaomi's other drivers are from OS2.0.205.0.VMTMIXM, and their code is the same in 210. |
| android_device_xiaomi_sepolicy | Xiaomi SELinux policy | Ours, `17` | Ready, with one Android 17 build fix, untested |
| hardware_qcom-caf_common | Picks the right Qualcomm code for this chip, and lets the calling apps start | LineageOS `lineage-24.0` + 3 commits, `17` | Ready, ported but untested |
| android_device_qcom_sepolicy_vndr_sm6225 | Qualcomm SELinux policy | SM6225-Android-Playground `17.0` + 3 commits, `17` | Ready, ported but untested |
| android_hardware_xiaomi | Fingerprint and sensors | LineageOS `lineage-24.0` + 2 commits, `17` | Ready, ported but untested |
| android_hardware_dolby | Dolby audio. The device tree and Xiaomi policy both need it. | Ours, `17` | Ready. `16.2` plus two Android 17 crash fixes, untested. Works without LineageOS's `hardware/lineage/compat`. |
| sm6225_audio_primary-hal, _audio_pal, _audio_agm | Sound | Ours, `17` | Ready. Same code as `16.2`, untested on 17. |
| sm6225_display | Screen | Ours, `17` | `16.2` plus one Qualcomm fix, untested |
| sm6225_media | Video support library | Ours, `17` | Same code as `16.2`, untested on 17 |
| sm6225_dataipa, _data-ipa-cfg-mgr | Fast path for tethering data | Ours, `17` | Same code as `16.2`, untested on 17 |

The seven `sm6225` repos have no Android 17 branch upstream. Another tapas developer (`belowzeroiq`) uses the `16.2` code, unchanged, next to an Android 17 device tree whose commit messages quote logs from a running phone. We have not confirmed that build ourselves. If the audio code fails to build, `halcyonproject/hardware_qcom-caf_sm6225_*` branch `17.0` is a newer version converted for Android 17. It is not known to have run on tapas.

### Needed for a feature

| Repo | Feature | Source and branch | Android 17 status |
|---|---|---|---|
| android_device_xiaomi_tapas-miuicamera and android_vendor_xiaomi_tapas-miuicamera | Xiaomi camera app, from OS2.0.210.0.VMTMIXM | Ours, `17` | Ready, off by default. Needs more work, see below. |

### Optional

| Repo | Use | Source and branch |
|---|---|---|
| kernel_common-android13-5.15-lts | Kernel source, 2.7 GB, only for building your own kernel | Ours, `r34` |

Turn an optional part on by running `repo init -g default,tapas-miuicamera` (or `tapas-kernel-source`), then `repo sync`.

Not needed: the `AnyKernel3`, `Updater` and `android_lineage` forks, `android_frameworks_opt_telephony` (the build uses LineageOS's own now), and the four 23.2 framework forks (`frameworks/base`, `frameworks/av`, `system/core`, `system/vold`).

## Known risks

- **Calls, SMS and mobile data.** We removed the Qualcomm file that replaced parts of Android's phone code, because it does not fit Android 17. The calling apps now come unmodified from Xiaomi's 210 package, set up the way official LineageOS does it on other Xiaomi phones. A script found nothing missing that these features use, but that does not prove calls work. Do Part 7 first.
  - *Last resort, no VoLTE or VoWiFi:* in `device/xiaomi/tapas/rros/Telephony/res/values/config.xml`, delete the text `org.codeaurora.ims` and `vendor.qti.imsrcs`, but keep the tags around them. Then build and install again.
- **MiuiCamera.** Leave it off for the first build. It also needs the five `frameworks/base` patches from step 3.4. The LineageOS camera app, Aperture, is included.
- **Bluetooth sound.** Another topaz developer (`Sype0`) found that Bluetooth headphones stayed silent until he turned off "A2DP offload" on his LineageOS build. If you get no sound, test that setting first.
- **Charging while switched off.** On the Android 16 ROM the charging screen shows 0%, but the phone charges. We have not fixed this.
- **Kernel.** It is a binary built by the upstream team, not by us, so we cannot confirm what source it came from. Updating 5.15.202 to 5.15.227 is a later job that needs a compile and a phone test.
- **SELinux.** Policy errors are the most likely build failure after an Android upgrade. The build names the rule and file.
- **Old Android.mk files.** The sm6225 audio and media code uses a build format Android is retiring. LineageOS 24.0 still accepts it.
- **Security.** Verified Boot checks are switched off (`--flags 3`), as is usual for unofficial ROMs. Banking apps may refuse to run.
