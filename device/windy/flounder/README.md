# Flounder x86_64 device tree

Copied into an AOSP 17 checkout as `device/windy/flounder` by `scripts/sync.sh`
(via the repo local manifest `local_manifests/flounder.xml`).

## Files

| Path | Purpose |
| --- | --- |
| `AndroidProducts.mk` | registers `flounder_x86_64`; `lunch flounder_x86_64-trunk_staging-userdebug` |
| `flounder_x86_64.mk` | the product: inherits `aosp_cf_x86_64_phone`, overrides identity |
| `BoardConfig.mk` | the board: `include device/google/cuttlefish/vsoc_x86_64/BoardConfig.mk` + minimal overrides |

## Why inherit `aosp_cf_x86_64_phone`

AOSP 17's Cuttlefish product
(`device/google/cuttlefish/vsoc_x86_64/phone/aosp_cf.mk`) already wires:

- `core_64_bit.mk` + `generic_system.mk` (system)
- `handheld_system_ext.mk` + `telephony_system_ext.mk` (system_ext)
- `aosp_product.mk` (product)
- `device/google/cuttlefish/shared/phone/device_vendor.mk` (vendor)
- `vsoc_x86_64/bootloader.mk` + `vsoc_x86_64/kernel.mk` (boot images)

Flounder adds only identity + the Digitalis translation layer, inherited from
source via `frameworks/libs/binary_translation/enable_arm64_to_x86_64.mk`
(DigitalisX64's `android17` fork, with Teto patches in `patches/teto/`).

## Naming

The device *directory* stays `vsoc_x86_64` (`PRODUCT_DEVICE`) because the whole
Cuttlefish board config, fstab and sepolicy key off it. The **product name** is
`flounder_x86_64`; images land in `out/target/product/vsoc_x86_64/`.
