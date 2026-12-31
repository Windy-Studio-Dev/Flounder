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
# Flounder x86_64 board: reuse the AOSP Cuttlefish vsoc_x86_64 board config
# verbatim, then apply only the overrides EasyDroid actually needs.
#
# Cuttlefish's board config already sets:
#   TARGET_ARCH / TARGET_2ND_ARCH, the native-bridge (arm64/arm) ABIs,
#   BOARD_KERNEL_CMDLINE += ia32_emulation=true, and all the virtio pieces.
#
include device/google/cuttlefish/vsoc_x86_64/BoardConfig.mk

# ---------------------------------------------------------------------------
# Flounder-specific overrides (kept minimal on purpose).
# ---------------------------------------------------------------------------

# Cuttlefish leaves AVB/verity to the product; Flounder runs as a plain
# crosvm guest with a read-only system image, so keep the boot chain simple.
# (Revisit before shipping: decide vbmeta/AVB policy explicitly.)
