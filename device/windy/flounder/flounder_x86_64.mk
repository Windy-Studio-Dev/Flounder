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
# open Berberis backend.
#
# The translation layer is built *from source*: local_manifests/flounder.xml
# replaces the AOSP project with DigitalisX64's fork
# (frameworks/libs/binary_translation, android17 branch), and Teto's patches
# are applied on top (see patches/teto/ and scripts/sync.sh). The product
# inherits Digitalis's own enable_arm64_to_x86_64.mk, which adds the native
# bridge packages and overrides the ro.dalvik.vm.native.bridge?=0 default from
# runtime_libart.mk. The inherit must stay at the end of this file so the
# property override wins.
# ---------------------------------------------------------------------------
ifneq ($(wildcard frameworks/libs/binary_translation/enable_arm64_to_x86_64.mk),)
  $(call inherit-product, frameworks/libs/binary_translation/enable_arm64_to_x86_64.mk)
else
  $(info [flounder] frameworks/libs/binary_translation not synced: Digitalis \
    is skipped; run scripts/sync.sh (docs/DIGITALIS.md) and re-build)
endif
