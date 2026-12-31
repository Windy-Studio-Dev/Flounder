#
# Copyright (C) 2026 WindyStudio contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

#
# Flounder x86_64 product.
#
# The clean way to "move goldfish onto Cuttlefish" is not to re-create the
# Cuttlefish product by hand, but to *inherit* AOSP's own Cuttlefish x86_64
# phone product and only change what identifies Flounder. That keeps every
# virtio device, the graphics stack and the sepolicy in sync with AOSP.
#
$(call inherit-product, device/google/cuttlefish/vsoc_x86_64/phone/aosp_cf.mk)

# ---------------------------------------------------------------------------
# Identity
# ---------------------------------------------------------------------------
PRODUCT_NAME := flounder_x86_64
PRODUCT_DEVICE := vsoc_x86_64
PRODUCT_BRAND := WindyStudio
PRODUCT_MANUFACTURER := WindyStudio
PRODUCT_MODEL := Flounder

PRODUCT_VENDOR_PROPERTIES += \
    ro.product.flounder=1

# ---------------------------------------------------------------------------
# DigitalisX64 (open-source ARM64 -> x86_64 translation)
#
# The Cuttlefish board already declares the ARM64 native-bridge ABIs
# (TARGET_NATIVE_BRIDGE_ARCH := arm64, TARGET_NATIVE_BRIDGE_ABI := arm64-v8a, ...).
# Flounder replaces the *closed* libndk_translation/houdini with Digitalis's
# open Berberis backend, shipped as a binary-only prebuilt bundle on GitHub
# Releases (digitalis_prebuilts, branch android17).
#
# Bundle: drop `vendor/digitalis/prebuilts/` into the AOSP tree and inherit it
# from this product (see docs/DIGITALIS.md for the fetch step). The inherit must
# come after runtime_libart.mk so the native-bridge property override wins.
# ---------------------------------------------------------------------------
ifneq ($(wildcard vendor/digitalis/prebuilts/digitalis-prebuilts.mk),)
  $(call inherit-product, vendor/digitalis/prebuilts/digitalis-prebuilts.mk)
else
  $(info [flounder] vendor/digitalis/prebuilts not found: skipping Digitalis; \
    run scripts/fetch-digitalis.sh (docs/DIGITALIS.md) and re-build)
endif
