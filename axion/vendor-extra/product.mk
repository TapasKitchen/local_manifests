# AxionOS-only additions for tapas. build.sh copies this folder to vendor/extra,
# which AxionOS includes by itself.

# Blur is off until the user turns it on in Settings. With blur, half of the launcher
# frames are late on the Adreno 610. On the first boot, LineageSettingsProvider stores
# def_disable_window_blurs from the overlay folder as the user's setting.
PRODUCT_PACKAGE_OVERLAYS += vendor/extra/overlay

# Our own update address, separate for Google apps and vanilla
PRODUCT_PACKAGES += \
    AxionUpdaterResTapas

# Google's setup screen has its own time zone list, without Dhaka
ifeq ($(WITH_GMS),true)
PRODUCT_PACKAGES += \
    SetupWizardResTapas
endif
