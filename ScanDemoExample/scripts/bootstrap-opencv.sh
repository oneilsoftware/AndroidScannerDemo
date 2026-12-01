#!/usr/bin/env bash
set -euo pipefail

repository_url='https://github.com/opencv/opencv.git'
expected_tag='4.14.0'
expected_commit='0654a42e19215ef25b1d367d822f3c630447e7c7'
project_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
opencv_directory="${project_directory}/scanlibrary/third_party/opencv"

verify_checkout() {
    local actual_commit
    actual_commit="$(git -C "${opencv_directory}" rev-parse HEAD)"

    if [[ "${actual_commit}" == "${expected_commit}" ]]; then
        printf 'OpenCV %s is ready at %s (%s).\n' \
            "${expected_tag}" "${opencv_directory}" "${actual_commit}"
    else
        printf 'OpenCV at %s is %s; expected %s. Move or remove that checkout, then run this script again.\n' \
            "${opencv_directory}" "${actual_commit}" "${expected_commit}" >&2
        exit 1
    fi
}

if [[ -d "${opencv_directory}/.git" ]]; then
    verify_checkout
else
    if [[ -e "${opencv_directory}" ]]; then
        printf 'The destination exists but is not a Git checkout: %s. Move or remove it, then run this script again.\n' \
            "${opencv_directory}" >&2
        exit 1
    fi

    mkdir -p "$(dirname "${opencv_directory}")"
    git clone --branch "${expected_tag}" --depth 1 \
        "${repository_url}" "${opencv_directory}"
    verify_checkout
fi
