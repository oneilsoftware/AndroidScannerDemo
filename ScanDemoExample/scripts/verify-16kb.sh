#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
aar="${1:-${project_dir}/scanlibrary/build/outputs/aar/scanlibrary-release.aar}"

if [[ ! -f "${aar}" ]]; then
    printf 'AAR not found: %s\n' "${aar}" >&2
    exit 1
fi

work_dir="$(mktemp -d)"
trap 'rm -rf -- "${work_dir}"' EXIT

if command -v unzip >/dev/null 2>&1; then
    unzip -q "${aar}" -d "${work_dir}"
elif command -v busybox >/dev/null 2>&1; then
    busybox unzip -q "${aar}" -d "${work_dir}"
else
    printf 'Either unzip or busybox is required.\n' >&2
    exit 1
fi

mapfile -t native_files < <(find "${work_dir}/jni" -type f -name '*.so' | sort)
if [[ "${#native_files[@]}" -eq 0 ]]; then
    printf 'No native libraries were found in the AAR.\n' >&2
    exit 1
fi

for native_file in "${native_files[@]}"; do
    if [[ "$(basename "${native_file}")" != 'libScanner.so' ]]; then
        printf 'Unexpected native library: %s\n' "${native_file}" >&2
        exit 1
    fi

    while read -r alignment; do
        alignment_value=$((alignment))
        if (( alignment_value < 0x4000 || alignment_value % 0x4000 != 0 )); then
            printf 'Invalid LOAD alignment %s in %s\n' "${alignment}" "${native_file}" >&2
            exit 1
        fi
    done < <(readelf -lW "${native_file}" | awk '$1 == "LOAD" { print $NF }')

    while read -r virtual_address memory_size; do
        relro_end=$((virtual_address + memory_size))
        if (( relro_end % 0x4000 != 0 )); then
            printf 'GNU_RELRO end is not 16 KB aligned in %s\n' "${native_file}" >&2
            exit 1
        fi
    done < <(readelf -lW "${native_file}" | awk '$1 == "GNU_RELRO" { print $3, $6 }')

    if readelf -dW "${native_file}" | grep -Eq 'NEEDED.*(opencv|libc\+\+_shared)'; then
        printf 'Unexpected dynamic dependency in %s\n' "${native_file}" >&2
        exit 1
    fi

    printf 'PASS %s\n' "${native_file#"${work_dir}/"}"
done

if ! busybox unzip -l "${work_dir}/classes.jar" 2>/dev/null | grep -q 'META-INF/LICENSE-opencv.txt'; then
    if ! unzip -l "${work_dir}/classes.jar" 2>/dev/null | grep -q 'META-INF/LICENSE-opencv.txt'; then
        printf 'OpenCV license notice is missing from classes.jar.\n' >&2
        exit 1
    fi
fi

printf 'AAR verification passed: %s\n' "${aar}"
