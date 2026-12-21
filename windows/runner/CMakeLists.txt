cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME} WIN32
  "flutter_window.cpp"
  "main.cpp"
  "utils.cpp"
  "win32_window.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
  "Runner.rc"
  "runner.exe.manifest"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib")

# Static-link ytf-core (Rust). The staticlib is built from the ytf-rocket submodule:
#   cargo build -p ytf-core --release --manifest-path submodules/ytf-rocket/Cargo.toml
# Defaults to the release-built lib (matches submodules/ytf-rocket/target/release).
# Override with -DYTF_CORE_LIB=<path-to-ytf_core.lib> if needed.
# Note: the Rust staticlib is built with the release CRT; linking it into a Debug
# runner may require building ytf-core with a matching CRT/config.
if(NOT DEFINED YTF_CORE_LIB)
  set(_YTF_CORE_DEBUG "${CMAKE_SOURCE_DIR}/../submodules/ytf-rocket/target/debug/ytf_core.lib")
  set(_YTF_CORE_RELEASE "${CMAKE_SOURCE_DIR}/../submodules/ytf-rocket/target/release/ytf_core.lib")
  if(EXISTS "${_YTF_CORE_DEBUG}")
    set(YTF_CORE_LIB "$<$<CONFIG:Debug>:${_YTF_CORE_DEBUG}>$<$<NOT:$<CONFIG:Debug>>:${_YTF_CORE_RELEASE}>")
  else()
    # Fallback: release lib only (may cause CRT mismatch in Debug builds).
    set(YTF_CORE_LIB "${_YTF_CORE_RELEASE}")
  endif()
endif()
target_link_libraries(${BINARY_NAME} PRIVATE "${YTF_CORE_LIB}")
# Export the C API symbols so Dart's @Native (process/default lookup) can resolve
# them via GetProcAddress(GetModuleHandle(NULL)). /EXPORT also forces inclusion.
target_link_options(${BINARY_NAME} PRIVATE
  "/EXPORT:ytfBytesFree"
  "/EXPORT:ytfChannelMetadata"
  "/EXPORT:ytfContextFree"
  "/EXPORT:ytfContextNew"
  "/EXPORT:ytfCorsTokenNew"
  "/EXPORT:ytfCorsTokenVerify"
  "/EXPORT:ytfDefaultChannelAvatarUrl"
  "/EXPORT:ytfGenerateCorsUrl"
  "/EXPORT:ytfGetM3u8"
  "/EXPORT:ytfGetM3u8Playlist"
  "/EXPORT:ytfRewriteUrls"
  "/EXPORT:ytfSearch"
  "/EXPORT:ytfStatusCodeFromName"
  "/EXPORT:ytfStringFree"
)
# System libraries required by the Rust staticlib (std + tokio/reqwest/ring/aws-lc stack).
target_link_libraries(${BINARY_NAME} PRIVATE
  ws2_32
  bcrypt
  advapi32
  userenv
  ntdll
  secur32
  crypt32
  ncrypt
  iphlpapi
  psapi
  runtimeobject
  propsys
  ole32
  oleaut32
  user32
  kernel32
)
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)
