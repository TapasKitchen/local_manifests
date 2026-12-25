# Lunaris-only additions for tapas. build.sh copies this folder to vendor/extra,
# which Lunaris includes by itself.

# Settings > About phone > Android version. No spaces allowed here.
PRODUCT_PRODUCT_PROPERTIES += \
    ro.lunaris.maintainer=rjriajul

# Phone details on the About phone page, and our own update address
PRODUCT_PACKAGES += \
    LunarisSettingsResTapas \
    LunarisUpdaterResTapas
