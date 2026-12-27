# Lunaris-only additions for tapas. build.sh copies this folder to vendor/extra,
# which Lunaris includes by itself.

# Settings > About phone > Android version. No spaces allowed here.
PRODUCT_PRODUCT_PROPERTIES += \
    ro.lunaris.maintainer=rjriajul

# Blur is off until the user turns it on in Settings. With blur, half of the launcher
# frames are late on the Adreno 610. On the first boot, LineageSettingsProvider stores
# def_disable_window_blurs from the overlay folder as the user's setting.
PRODUCT_PACKAGE_OVERLAYS += vendor/extra/overlay

# What apps assume while nothing is stored. Lunaris sets this to true in the system
# partition, and the product partition is read last.
PRODUCT_PRODUCT_PROPERTIES += \
    ro.custom.blur.enable=false

# Phone details on the About phone page, and our own update address
PRODUCT_PACKAGES += \
    LunarisSettingsResTapas \
    LunarisUpdaterResTapas

# Google's Wallpaper & style crashes on the vector thumbnail of the bundled
# Atmosphere Effect app. This gives it the same picture as a PNG.
PRODUCT_PACKAGES += \
    AtmosphereEffectResTapas

# Google's setup screen has its own time zone list, without Dhaka
ifeq ($(WITH_GMS),true)
PRODUCT_PACKAGES += \
    SetupWizardResTapas
endif

# Point Android to the Lunaris launcher, and leave out the overlays that are only
# for the Pixel launcher
ifneq ($(WITH_PIXEL_LAUNCHER),true)
PRODUCT_PACKAGES += \
    FrameworkLauncherResTapas
endif
