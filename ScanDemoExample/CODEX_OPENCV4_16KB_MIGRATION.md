# Codex handoff: modernize AndroidScanner and make the AAR 16 KB compatible

## Objective

Create a new working copy of the AndroidScanner project and modernize it so that it produces a self-contained Android AAR whose native libraries are compatible with Android devices using 16 KB memory pages.

The deliverable must not require consumers of the resulting `.aar` to add an OpenCV Maven dependency. OpenCV is a build-time dependency only and must be statically linked into `libScanner.so`.

Do not modify the original project unless explicitly instructed. Work in the new copied directory supplied by the user.

## Original project

The original project examined for this handoff is:

```text
/mnt/c/users/twoog/documents/AndroidScanner/ScanDemoExample
```

Important original files:

```text
build.gradle
gradle/wrapper/gradle-wrapper.properties
scanlibrary/build.gradle
scanlibrary/src/main/java/com/scanlibrary/ScanActivity.java
scanlibrary/src/main/jni/scan.cpp
scanlibrary/src/main/jni/Android.mk
scanlibrary/src/main/jni/Application.mk
scanlibrary/src/main/libs/<abi>/libScanner.so
scanlibrary/src/main/libs/<abi>/libopencv_java3.so
```

Before making changes, inspect the new working copy, all applicable `AGENTS.md` files, repository status, existing user changes, and available Android SDK/NDK/JDK installations. Preserve unrelated changes.

## Existing build and native-library findings

The original build uses:

- Android Gradle Plugin 4.0.1
- Gradle 6.1.1
- `compileSdkVersion 30`
- `targetSdkVersion 30`
- prebuilt OpenCV 3 native libraries
- an old `ndk-build` configuration
- obsolete ABIs including `armeabi`, `mips`, and `mips64`

The existing AAR contains `libScanner.so` and `libopencv_java3.so`.

The existing 64-bit native binaries are not fully compatible with 16 KB pages:

| ABI and file | LOAD alignment | GNU_RELRO result | Status |
|---|---:|---:|---|
| arm64-v8a/libScanner.so | 0x10000 | RELRO end modulo 0x4000 = 0x3000 | incompatible |
| arm64-v8a/libopencv_java3.so | 0x10000 | RELRO end modulo 0x4000 = 0x3000 | incompatible |
| x86_64/libScanner.so | 0x1000 | also not properly aligned | incompatible |
| x86_64/libopencv_java3.so | 0x1000 | LOAD failure | incompatible |

The arm64 files pass a basic LOAD-segment check but fail the newer RELRO-end check and therefore must not be treated as compliant.

The current AAR/APK stores native libraries compressed. This avoids the separate ZIP alignment problem in those particular artifacts, but it cannot repair ELF or RELRO incompatibility.

Android guidance:

```text
https://developer.android.com/guide/practices/page-sizes
```

## Required end state

Produce a release AAR containing only the scanner's native library for each supported ABI, for example:

```text
jni/arm64-v8a/libScanner.so
jni/armeabi-v7a/libScanner.so   (optional)
jni/x86_64/libScanner.so        (optional)
```

The AAR must not contain:

```text
libopencv_java3.so
libopencv_java4.so
libc++_shared.so
armeabi libraries
mips libraries
mips64 libraries
```

At minimum, support `arm64-v8a`. Confirm with the user before omitting any other currently required ABI. A reasonable modern set is `arm64-v8a`, optionally `armeabi-v7a`, and optionally `x86_64` for emulators.

The consumer must be able to use the AAR as a local file without Maven metadata and without separately adding OpenCV.

## Recommended technology choices

- Use a recent OpenCV 4.x release rather than OpenCV 5 for the first migration. OpenCV 4.14 was the suggested baseline when this handoff was written, but verify the selected version and Android support before implementation.
- Build OpenCV with Android NDK r28 or newer.
- Build only OpenCV `core` and `imgproc`, including their automatically required internal dependencies.
- Build OpenCV static libraries with position-independent code.
- Link OpenCV statically into `libScanner.so`.
- Use `c++_static`, because no C++ objects cross the JNI boundary. This keeps the AAR self-contained and avoids packaging `libc++_shared.so`.
- Replace `ndk-build` with CMake unless inspection reveals a compelling reason not to.
- Use Android Gradle Plugin 8.5.1 or newer, a compatible Gradle wrapper, and JDK 17. Choose mutually supported versions from official Android documentation rather than guessing.
- Use a current compile SDK and a target SDK that satisfies current Google Play requirements. Do not unnecessarily raise `minSdkVersion` without discussing it with the user.

## OpenCV build requirements

OpenCV must be built from a pinned source release or another reproducible, verified source. Do not depend on OpenCV dynamically at AAR runtime.

The important OpenCV CMake settings are conceptually:

```text
BUILD_LIST=core,imgproc
BUILD_SHARED_LIBS=OFF
ENABLE_PIC=ON
BUILD_JAVA=OFF
BUILD_opencv_java=OFF
BUILD_TESTS=OFF
BUILD_PERF_TESTS=OFF
BUILD_EXAMPLES=OFF
BUILD_ANDROID_EXAMPLES=OFF
BUILD_ANDROID_PROJECTS=OFF
ANDROID_STL=c++_static
```

Build once for each selected ABI using the same NDK and compatible Android API level used by the scanner.

Decide with the user whether the pinned OpenCV source/static output should be:

1. checked into the new repository,
2. obtained by a documented bootstrap script, or
3. produced and cached by CI.

Do not leave the build dependent on an undocumented absolute path on one developer's machine. A local Gradle property or environment variable may locate the OpenCV build input, but document it and provide validation with a clear error message.

## Scanner native build

Create a CMake build for `scan.cpp` that:

- builds `Scanner` as a shared library,
- uses C++17 if supported by the chosen OpenCV version,
- resolves only OpenCV `core` and `imgproc`,
- links Android system libraries `jnigraphics`, `android`, `log`, and `m` as required,
- links the C++ runtime statically,
- and explicitly requests 16 KB linker alignment as a defense in depth measure:

```cmake
target_link_options(Scanner PRIVATE
    "-Wl,-z,max-page-size=16384"
    "-Wl,-z,common-page-size=16384"
)
```

NDK r28+ should generate 16 KB-compatible binaries by default, but keep verification as the source of truth.

Prefer imported CMake targets or a correct generated OpenCV CMake package. If the static OpenCV package does not propagate all required internal/third-party libraries, add narrowly scoped imported targets rather than linking every OpenCV module.

## Expected C++ source migration

`scan.cpp` uses a relatively small OpenCV API surface:

- `cv::Mat`
- `medianBlur`
- `mixChannels`
- `Canny`
- `dilate`
- `findContours`
- `approxPolyDP`
- `arcLength`
- `contourArea`
- `isContourConvex`
- `getPerspectiveTransform`
- `warpPerspective`
- `cvtColor`

It manually reads and creates Android bitmaps, so it should not need OpenCV `imgcodecs`, Java bindings, camera modules, DNN, video, or other large modules.

Update legacy constants to their OpenCV 4 equivalents, including as applicable:

```cpp
CV_RETR_LIST            -> cv::RETR_LIST
CV_CHAIN_APPROX_SIMPLE  -> cv::CHAIN_APPROX_SIMPLE
CV_GRAY2RGBA            -> cv::COLOR_GRAY2RGBA
CV_RGB2RGBA             -> cv::COLOR_RGB2RGBA
CV_RGBA2mRGBA           -> cv::COLOR_RGBA2mRGBA
CV_GRAY2BGR565          -> cv::COLOR_GRAY2BGR565
CV_RGB2BGR565           -> cv::COLOR_RGB2BGR565
CV_RGBA2BGR565          -> cv::COLOR_RGBA2BGR565
```

Reduce includes where practical to:

```cpp
#include <opencv2/core.hpp>
#include <opencv2/imgproc.hpp>
```

Compile and use compiler errors to identify any additional source-level compatibility changes. Preserve scanning behavior.

Follow the repository code-style instruction: prefer positive branching when readable instead of newly introducing negative guard clauses followed by the main body.

## Java/JNI changes

Remove the OpenCV dynamic-library load from `ScanActivity`:

```java
System.loadLibrary("opencv_java3");
```

Keep only:

```java
System.loadLibrary("Scanner");
```

`scan.cpp` currently tries to throw `org/opencv/core/CvException`. The self-contained AAR will not ship OpenCV Java classes. Replace that behavior with a standard Java exception such as `java/lang/RuntimeException`, and correctly handle any pending JNI exception. Do not leave a failed `FindClass` call with a pending exception.

Inspect JNI methods for resource-safety issues while making the required migration, especially locked bitmap pixels. Do not broaden the task into an unrelated rewrite, but correct issues necessary for reliable behavior with the new native build.

## Gradle packaging changes

Configure `externalNativeBuild.cmake` for the `scanlibrary` module and selected ABI filters.

Stop packaging the old prebuilt directory. Remove or replace this original behavior:

```groovy
jniLibs.srcDir 'src/main/libs'
```

Ensure stale `.so` files under `scanlibrary/src/main/libs` cannot accidentally enter the new AAR. Preserve them outside active packaging only if useful as historical reference and clearly document that they are not build inputs.

Do not add a normal Maven OpenCV `implementation` or `api` dependency to the published library. An AAR consumed directly does not carry its transitive Maven dependency metadata, and a normal AAR does not embed dependency AAR contents.

Avoid fat-AAR repackaging unless the user explicitly chooses it. Static native linkage is the preferred design here.

## Licensing

OpenCV 3.x used the 3-clause BSD license. OpenCV 4.5 and newer use Apache License 2.0.

Include the exact license and attribution material from the selected OpenCV release in the library/application distribution. Also inventory licenses for any third-party static components pulled into `libScanner.so`. Do not assume Gradle creates a user-visible license notice automatically.

OpenCV licensing references:

```text
https://opencv.org/LICENSE/
https://raw.githubusercontent.com/opencv/opencv/4.14.0/LICENSE
```

Do not represent this handoff as legal advice. Produce a dependency/license inventory suitable for review.

## Required verification

Do not report completion based only on a successful compile.

### AAR contents

Inspect the release AAR and confirm that each selected ABI contains only `libScanner.so`, with no dynamic OpenCV library and no shared C++ runtime.

### Dynamic dependencies

For every packaged `libScanner.so`, run an equivalent of:

```bash
readelf -d libScanner.so
```

Confirm there is no `NEEDED` entry for:

```text
libopencv_java3.so
libopencv_java4.so
libc++_shared.so
```

Only expected Android system libraries should remain.

### ELF LOAD alignment

For every 64-bit `libScanner.so`, inspect program headers. Every LOAD segment must have alignment of at least `0x4000` and compatible offset/virtual-address alignment.

### GNU_RELRO alignment

For every `GNU_RELRO` segment, verify:

```text
(VirtAddr + MemSiz) % 0x4000 == 0
```

Do not consider the binary compliant if LOAD alignment passes but this calculation fails.

### APK/AAB packaging

Build a small consuming application with the produced local AAR. Verify the final APK with Android SDK Build Tools 35 or newer:

```text
zipalign -c -P 16 -v 4 <apk>
```

If producing an app bundle, inspect bundletool configuration and confirm it requests `PAGE_ALIGNMENT_16K` when native libraries are uncompressed.

### Runtime testing

Run the consuming application on an Android 15 or newer 16 KB environment. Confirm:

```bash
adb shell getconf PAGE_SIZE
```

returns:

```text
16384
```

Exercise at least:

- loading an image,
- automatic corner detection,
- manually adjusting corners,
- perspective crop,
- grayscale conversion,
- black-and-white conversion,
- color enhancement,
- saving/returning the result,
- repeated scans to expose native resource or memory problems.

Also run on a conventional 4 KB device/emulator to check backward compatibility.

## Acceptance criteria

The task is complete only when all of the following are true:

1. The project builds reproducibly with documented JDK, Gradle, AGP, SDK, CMake, NDK, and OpenCV versions.
2. The release AAR can be consumed as a local file without Maven OpenCV dependencies.
3. The AAR packages no `libopencv_java*.so` and no `libc++_shared.so`.
4. `libScanner.so` statically contains the required OpenCV functionality.
5. All packaged 64-bit libraries pass both LOAD and GNU_RELRO 16 KB checks.
6. A final consuming APK passes 16 KB ZIP-alignment verification.
7. Core scanning behavior works on both 16 KB and 4 KB Android environments.
8. Obsolete ABIs are removed from active packaging.
9. OpenCV and incorporated third-party license notices are documented and included appropriately.
10. The original project remains untouched if the user requested work only in a new copy.

## Suggested implementation order

1. Copy the project to the user-selected destination and establish a clean baseline.
2. Record existing build/test behavior and inspect working-tree changes.
3. Select and document supported ABIs and `minSdkVersion` expectations with the user.
4. Upgrade JDK/Gradle/AGP/SDK configuration without changing scanner behavior.
5. Build a pinned minimal static OpenCV (`core,imgproc`) with NDK r28+.
6. Introduce CMake for `libScanner.so` and statically link OpenCV.
7. Port `scan.cpp` to OpenCV 4 APIs and fix the JNI exception dependency.
8. Remove old prebuilt native libraries from packaging and remove `opencv_java3` loading.
9. Build and inspect the AAR.
10. Build a consuming test APK from the local AAR.
11. Perform ELF, RELRO, ZIP, and runtime validation.
12. Document build instructions, license inventory, verification commands, and remaining limitations.

## Questions to resolve before or during implementation

Ask only when the answer materially changes the result:

- What is the exact destination directory for the new copy?
- Must `armeabi-v7a` remain supported, or is `arm64-v8a` sufficient for physical devices?
- Is `x86_64` required for emulator/testing distribution?
- Must `minSdkVersion 19` remain, or can it be raised to 21?
- Should OpenCV build inputs be checked into the repository, bootstrapped, or produced by CI?
- What application or integration test is the authoritative functional test for scanning behavior?

Where safe, inspect first and make reasonable, documented assumptions rather than blocking unnecessarily.
