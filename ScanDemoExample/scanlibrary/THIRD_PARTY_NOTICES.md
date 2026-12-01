# Native dependency and license inventory

This inventory covers the native code statically linked into `libScanner.so`.
It is provided for license review and is not legal advice.

| Component | Version/source | How used | License material |
|---|---|---|---|
| OpenCV `core` and `imgproc` | 4.14.0, commit `0654a42e19215ef25b1d367d822f3c630447e7c7` | Statically linked | `LICENSE-opencv.txt`, `COPYRIGHT-opencv.txt`, and `LICENSE_CHANGE_NOTICE-opencv.txt` |
| Android `cpufeatures` | Source vendored by OpenCV 4.14.0 | Statically linked internal dependency | `LICENSE-android-cpufeatures.txt` |
| NVIDIA Carotene / OpenCV Tegra HAL | Source vendored by OpenCV 4.14.0 under `hal/carotene` | Statically linked for ARM SIMD support | 3-clause BSD notice below |
| Android platform libraries | Device platform (`jnigraphics`, `android`, `log`, `m`, `z`, `dl`, and `c`) | Dynamically linked system libraries; not distributed in the AAR | Supplied by Android |

The final AAR contains no separate OpenCV shared library and no shared C++
runtime. Its OpenCV and C++ code are part of `libScanner.so`.

## NVIDIA Carotene notice

Copyright (C) 2012-2014, NVIDIA Corporation, all rights reserved.
Third party copyrights are property of their respective owners.

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:

- Redistributions of source code must retain the above copyright notice, this
  list of conditions and the following disclaimer.
- Redistributions in binary form must reproduce the above copyright notice,
  this list of conditions and the following disclaimer in the documentation
  and/or other materials provided with the distribution.
- Neither the names of the copyright holders nor the names of the contributors
  may be used to endorse or promote products derived from this software without
  specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
