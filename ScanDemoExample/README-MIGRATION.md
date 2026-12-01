# OpenCV 4 and Android 16 KB page-size build

This copy of AndroidScanner builds a self-contained AAR. OpenCV is required only
while building the library: consumers can add `scanlibrary-release.aar` directly
and do not need an OpenCV Maven dependency.

## Pinned build inputs

| Input | Version |
|---|---|
| Android Gradle Plugin | 8.9.3 |
| Gradle wrapper | 8.13 |
| Java | 17 or newer (Android Studio JBR is suitable) |
| compile/target SDK | 35 |
| minimum SDK | 21 |
| Android NDK | 26.1.10909125 |
| CMake | 3.31.8, downloaded locally under the ignored `tools/` directory |
| OpenCV | 4.14.0, commit `0654a42e19215ef25b1d367d822f3c630447e7c7` |

OpenCV source is downloaded to the ignored `scanlibrary/third_party/opencv`
directory. CMake builds only the `core` and `imgproc` module targets and statically links them into
`libScanner.so`. Java bindings, tests, examples, applications, OpenCL, IPP,
KleidiCV, TBB, and shared OpenCV libraries are disabled.

## Bootstrap OpenCV

The existing checkout can remain in place; the bootstrap scripts verify its
exact commit and leave it unchanged. On a fresh clone, run one of:

```powershell
.\scripts\bootstrap-opencv.ps1
```

```bash
./scripts/bootstrap-opencv.sh
```

Both scripts clone tag `4.14.0` with shallow history and require commit
`0654a42e19215ef25b1d367d822f3c630447e7c7`. They fail rather than modifying an
existing checkout at a different commit.

NDK r26 predates default flexible-page-size output, so the Scanner target sets
both `-z max-page-size=16384` and `-z common-page-size=16384` explicitly. The
verification script treats the resulting ELF layout—not the NDK version—as the
source of truth. Moving to NDK r28 or newer later is reasonable, but requires an
installed/licensed NDK and a corresponding `ndkVersion` update.

## Build

`local.properties` identifies the Android SDK and ignored project-local CMake
install on this workstation. Adjust those paths if the directory moves. CMake
3.31.8 must be installed or downloaded separately before building.

From PowerShell, using Android Studio's JBR when necessary:

```powershell
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
.\gradlew.bat :scanlibrary:assembleRelease :app:assembleRelease
```

The library artifact is:

```text
scanlibrary/build/outputs/aar/scanlibrary-release.aar
```

The active ABIs are `arm64-v8a`, `armeabi-v7a`, and `x86_64`. Historical
OpenCV 3 binaries remain under `scanlibrary/src/main/libs`, but that directory is
not an Android `jniLibs` source and is not packaged. Only CMake's newly built
`libScanner.so` outputs enter the AAR.

## Verify

Run from WSL/Linux after building:

```bash
./scripts/verify-16kb.sh
```

The script checks AAR contents, each ELF `LOAD` alignment, the end of each
`GNU_RELRO` region, and dynamic dependencies. It rejects separate OpenCV and
shared C++ runtime dependencies.

For an APK, also run Android Build Tools' ZIP check because uncompressed native
libraries need correct package alignment:

```powershell
& "$env:ANDROID_HOME\build-tools\35.0.1\zipalign.exe" -c -P 16 -v 4 app\build\outputs\apk\release\app-release-unsigned.apk
```

Runtime validation on a 16 KB Android emulator or physical device is still
recommended before shipping.

## Licensing

The AAR's `classes.jar` includes OpenCV's exact Apache 2.0 license, copyright,
and license-change notice, plus notices for statically linked `cpufeatures` and
NVIDIA Carotene code. See `scanlibrary/THIRD_PARTY_NOTICES.md`. This inventory is
for review and is not legal advice.
