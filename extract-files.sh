#!/bin/bash
#
# Copyright (C) 2016 The CyanogenMod Project
# Copyright (C) 2017-2020 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

set -e

DEVICE=oneplus3
VENDOR=oneplus

# Load extract_utils and do some sanity checks
MY_DIR="${BASH_SOURCE%/*}"
if [[ ! -d "${MY_DIR}" ]]; then MY_DIR="${PWD}"; fi

ANDROID_ROOT="${MY_DIR}/../../.."

HELPER="${ANDROID_ROOT}/tools/extract-utils/extract_utils.sh"
if [ ! -f "${HELPER}" ]; then
    echo "Unable to find helper script at ${HELPER}"
    exit 1
fi
source "${HELPER}"

# Default to sanitizing the vendor folder before extraction
CLEAN_VENDOR=true

KANG=
SECTION=

while [ "${#}" -gt 0 ]; do
    case "${1}" in
        -n | --no-cleanup )
                CLEAN_VENDOR=false
                ;;
        -k | --kang )
                KANG="--kang"
                ;;
        -s | --section )
                SECTION="${2}"; shift
                CLEAN_VENDOR=false
                ;;
        * )
                SRC="${1}"
                ;;
    esac
    shift
done

if [ -z "${SRC}" ]; then
    SRC="adb"
fi

function blob_fixup() {
    case "${1}" in
        system/lib64/libantradio.so)
            grep -q "libnativehelper_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libnativehelper_shim.so" "${2}"
            ;;
        system_ext/etc/init/dpmd.rc|\
        system_ext/etc/permissions/com.qti.dpmframework.xml|\
        system_ext/etc/permissions/dpmapi.xml)
            sed -i "s#/system/product/#/system/system_ext/#g" "${2}"
            ;;
        system_ext/etc/permissions/qcrilhook.xml)
            sed -i "s/\/product\/framework\//\/system\/system_ext\/framework\//g" "${2}"
            ;;
        system_ext/etc/permissions/qti_libpermissions.xml)
            sed -i "s/name=\"android.hidl.manager-V1.0-java/name=\"android.hidl.manager@1.0-java/g" "${2}"
            ;;
        system_ext/lib64/lib-imscamera.so)
            grep -q "libgui_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libgui_shim.so" "${2}"
            ;;
        system_ext/lib64/lib-imsvideocodec.so)
            grep -q "libgui_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libgui_shim.so" "${2}"
            grep -q "libui_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libui_shim.so" "${2}"
            ;;
        system_ext/lib64/libdpmframework.so)
            grep -q "libcutils_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libcutils_shim.so" "${2}"
            ;;
        vendor/bin/pm-service)
            grep -q libutils-v33.so "${2}" || "${PATCHELF_0_18}" --add-needed "libutils-v33.so" "${2}"
            ;;
        vendor/lib/libFNVfbEngineHAL.so)
            "${PATCHELF_0_18}" --replace-needed "libstdc++.so" "libstdc++_vendor.so" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "AHardwareBuffer_allocate" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "AHardwareBuffer_describe" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "AHardwareBuffer_lock" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "AHardwareBuffer_release" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "AHardwareBuffer_unlock" "${2}"
            ;;
        vendor/lib/libmmcamera2_sensor_modules.so)
            sed -i "s/\/system\/etc\/camera\//\/vendor\/etc\/camera\//g" "${2}"
            ;;
        vendor/lib/libmms_hal_vstab.so|\
        vendor/lib/libmms_warper_vstab.so)
            grep -q "libui_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libui_shim.so" "${2}"
            "${PATCHELF_0_18}" --replace-needed "libstdc++.so" "libstdc++_vendor.so" "${2}"
            ;;
        vendor/lib/libmmcamera_hdr_gb_lib.so|\
        vendor/lib/libSonyIMX298PdafLibrary.so|\
        vendor/lib64/libremosaiclib.so)
            "${PATCHELF_0_18}" --replace-needed "libstdc++.so" "libstdc++_vendor.so" "${2}"
            ;;
        vendor/lib/libmorpho_image_stab4.so)
            "${PATCHELF_0_18}" --replace-needed "libstdc++.so" "libstdc++_vendor.so" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "remote_handle_close" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "remote_handle_invoke" "${2}"
            "${PATCHELF_0_18}" --clear-symbol-version "remote_handle_open" "${2}"
            ;;
        vendor/lib64/libril-qc-hal-qmi.so|\
        vendor/lib64/libsettings.so)
            "${PATCHELF_0_18}" --replace-needed "libprotobuf-cpp-full.so" "libprotobuf-cpp-full-v29.so" "${2}"
            ;;
        system/lib64/com.qualcomm.qti.ant@1.0.so|\
        vendor/bin/hw/android.hardware.bluetooth@1.0-service-qti|\
        vendor/bin/hw/vendor.display.color@1.0-service|\
        vendor/lib64/com.qualcomm.qti.ant@1.0_vendor.so|\
        vendor/lib64/vendor.oneplus.hardware.ifaa@2.0.so|\
        vendor/lib64/vendor.oneplus.hardware.param@1.0.so|\
        vendor/lib64/vendor.qti.hardware.soter@1.0.so)
            "${PATCHELF_0_18}" --replace-needed "libhidlbase.so" "libhidlbase-v32.so" "${2}"
            ;;
        vendor/lib64/libwvhidl.so|\
        vendor/lib64/mediadrm/libwvdrmengine.so)
            "${PATCHELF_0_18}" --replace-needed "libprotobuf-cpp-lite.so" "libprotobuf-cpp-lite-v29.so" "${2}"
            ;;
        vendor/lib64/libwvhidl.soa|\
        vendor/lib64/mediadrm/libwvdrmengine.soa)
            "${PATCHELF_0_18}" --replace-needed "libprotobuf-cpp-lite.so" "libprotobuf-cpp-lite-v29.so" "${2}"
            grep -q "libcrypto_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libcrypto_shim.so" "${2}"
            ;;
        system/lib64/vulkan.msm8996.so)
            "${PATCHELF_0_18}" --set-soname "vulkan.msm8996.so" "${2}"
            ;;
    esac
}

# vendor/lib64/libwvhidl.so|\
#         vendor/lib64/mediadrm/libwvdrmengine.so)
#             "${PATCHELF_0_18}" --replace-needed "libprotobuf-cpp-lite.so" "libprotobuf-cpp-lite-v29.so" "${2}"
#             grep -q "libcrypto_shim.so" "${2}" || "${PATCHELF_0_18}" --add-needed "libcrypto_shim.so" "${2}"
#             ;;
        

# Initialize the helper
setup_vendor "${DEVICE}" "${VENDOR}" "${ANDROID_ROOT}" false "${CLEAN_VENDOR}"

extract "${MY_DIR}/proprietary-files.txt" "${SRC}" "${KANG}" --section "${SECTION}"

"${MY_DIR}/setup-makefiles.sh"
