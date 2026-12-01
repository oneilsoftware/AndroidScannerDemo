cmake_minimum_required(VERSION 3.22.1)

# NDK r26's toolchain still declares compatibility with very old CMake
# versions. Suppress that upstream warning when configuring with modern CMake.
set(CMAKE_WARN_DEPRECATED OFF CACHE BOOL "Suppress upstream deprecation warnings" FORCE)
set(CMAKE_SUPPRESS_DEVELOPER_WARNINGS ON CACHE BOOL "Suppress upstream developer warnings" FORCE)

project(Scanner LANGUAGES CXX)

set(BUILD_LIST core,imgproc CACHE STRING "OpenCV modules required by Scanner" FORCE)
set(BUILD_SHARED_LIBS OFF CACHE BOOL "Build OpenCV statically" FORCE)
set(BUILD_JAVA OFF CACHE BOOL "Disable OpenCV Java bindings" FORCE)
set(BUILD_opencv_java OFF CACHE BOOL "Disable OpenCV Java bindings" FORCE)
set(BUILD_ANDROID_PROJECTS OFF CACHE BOOL "Disable OpenCV Android projects" FORCE)
set(BUILD_ANDROID_EXAMPLES OFF CACHE BOOL "Disable OpenCV Android examples" FORCE)
set(BUILD_DOCS OFF CACHE BOOL "Disable OpenCV documentation" FORCE)
set(BUILD_EXAMPLES OFF CACHE BOOL "Disable OpenCV examples" FORCE)
set(BUILD_PERF_TESTS OFF CACHE BOOL "Disable OpenCV performance tests" FORCE)
set(BUILD_TESTS OFF CACHE BOOL "Disable OpenCV tests" FORCE)
set(BUILD_opencv_apps OFF CACHE BOOL "Disable OpenCV applications" FORCE)
set(BUILD_opencv_python_bindings_generator OFF CACHE BOOL "Disable Python bindings" FORCE)
set(BUILD_opencv_python_tests OFF CACHE BOOL "Disable Python tests" FORCE)
set(ENABLE_PIC ON CACHE BOOL "Build position-independent static libraries" FORCE)
set(WITH_OPENCL OFF CACHE BOOL "Disable unused OpenCL support" FORCE)
set(WITH_ADE OFF CACHE BOOL "Disable unused ADE support" FORCE)
set(WITH_IPP OFF CACHE BOOL "Disable unused IPP support" FORCE)
set(WITH_ITT OFF CACHE BOOL "Disable unused ITT instrumentation" FORCE)
set(WITH_KLEIDICV OFF CACHE BOOL "Disable optional KleidiCV download" FORCE)
set(WITH_TBB OFF CACHE BOOL "Disable unused TBB support" FORCE)

set(OPENCV_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../../../third_party/opencv")

if(EXISTS "${OPENCV_SOURCE_DIR}/CMakeLists.txt")
    add_subdirectory("${OPENCV_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/opencv")
else()
    message(FATAL_ERROR
        "OpenCV source is missing at ${OPENCV_SOURCE_DIR}. "
        "Run scripts/bootstrap-opencv.sh before building.")
endif()

add_library(Scanner SHARED scan.cpp)

target_compile_features(Scanner PRIVATE cxx_std_17)
target_compile_options(Scanner PRIVATE -Wall -Wextra)
target_include_directories(Scanner PRIVATE
    "${OPENCV_SOURCE_DIR}/modules/core/include"
    "${OPENCV_SOURCE_DIR}/modules/imgproc/include"
    "${CMAKE_CURRENT_BINARY_DIR}"
)

target_link_libraries(Scanner PRIVATE
    opencv_imgproc
    opencv_core
    jnigraphics
    android
    log
    m
)

target_link_options(Scanner PRIVATE
    "-Wl,-z,max-page-size=16384"
    "-Wl,-z,common-page-size=16384"
)
