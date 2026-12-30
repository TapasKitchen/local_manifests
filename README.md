# PixelOS (Android 17 QPR2) for the Redmi Note 12 4G (tapas)

## 1. Prepare

```bash
mkdir -p ~/bin ~/pixelos
curl https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod a+x ~/bin/repo
export PATH="$HOME/bin:$PATH"
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
git lfs install
```

## 2. Download

```bash
git clone -b pixelos https://github.com/TapasKitchen/local_manifests.git ~/tapas
cd ~/pixelos
repo init -u https://github.com/PixelOS-AOSP/android_manifest.git -b seventeen-qpr2 --depth=1 --git-lfs --no-clone-bundle -g default,tapas-miuicamera
mkdir -p .repo/local_manifests
cp ~/tapas/local_manifests/tapas.xml .repo/local_manifests/
repo sync -c -j8 --no-tags --no-clone-bundle --force-sync
```

## 3. Add the tapas fixes

```bash
bash ~/tapas/pixelos/apply.sh
```

## 4. Build

```bash
source build/envsetup.sh
breakfast tapas user
m pixelos
```

The ROM is `out/target/product/tapas/PixelOS_*.zip`.
