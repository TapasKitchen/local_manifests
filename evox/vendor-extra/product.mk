# Evolution X-only additions for tapas. build.sh copies this folder to vendor/extra,
# which Evolution X includes by itself.

# Blur is off until the user turns it on in Settings. With blur, half of the launcher
# frames are late on the Adreno 610. On the first boot, LineageSettingsProvider stores
# def_disable_window_blurs from the overlay folder as the user's setting.
PRODUCT_PACKAGE_OVERLAYS += vendor/extra/overlay

ifeq ($(WITH_GMS),true)
# Our own update address. The official list has no tapas.
PRODUCT_PACKAGES += \
    EvoUpdaterResTapas

# Google's setup screen has its own time zone list, without Dhaka
PRODUCT_PACKAGES += \
    SetupWizardResTapas
endif
