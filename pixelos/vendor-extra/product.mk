# PixelOS-only additions for tapas. apply.sh copies this folder to vendor/extra,
# which PixelOS includes by itself.

# Blur is off until the user turns it on in Settings. With blur, half of the launcher
# frames are late on the Adreno 610.
PRODUCT_PRODUCT_PROPERTIES += \
    ro.surface_flinger.blur_disabled_by_default=true

# An app for TV remotes. It needs device/lineage/atv, which PixelOS does not have.
PRODUCT_SOURCE_ROOT_DIRS += -hardware/xiaomi/packages/RemoteButtons

# Google's setup screen has its own time zone list, without Dhaka
PRODUCT_PACKAGES += \
    SetupWizardResTapas
