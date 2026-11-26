# Discover the host kernel independently from the target LibraryLink SDK.
# Headers are supplied by a Wolfram installation and are not redistributed.
set(WOLFRAM_INSTALL_DIR "" CACHE PATH "Target Wolfram installation directory")
set(WOLFRAM_LIBRARY_INCLUDE_DIR "" CACHE PATH "Directory containing target WolframLibrary.h")
set(WOLFRAM_SYSTEM_ID "" CACHE STRING "Target Wolfram $SystemID; required when cross compiling")
find_program(WOLFRAM_KERNEL_EXECUTABLE NAMES WolframKernel math wolfram
  HINTS "${WOLFRAM_INSTALL_DIR}" "$ENV{WOLFRAM_INSTALL_DIR}" "$ENV{MATHEMATICA_HOME}"
  PATH_SUFFIXES Executables Contents/MacOS MacOS
  NO_CMAKE_FIND_ROOT_PATH DOC "Licensed host kernel for paclet packaging and tests")

if(NOT WOLFRAM_INSTALL_DIR AND WOLFRAM_KERNEL_EXECUTABLE AND NOT CMAKE_CROSSCOMPILING)
  get_filename_component(_kernel_real "${WOLFRAM_KERNEL_EXECUTABLE}" REALPATH)
  get_filename_component(_kernel_dir "${_kernel_real}" DIRECTORY)
  # Executables/WolframKernel, Contents/MacOS/WolframKernel, or Kernel/Binaries.
  find_path(_wolfram_root SystemFiles/IncludeFiles/C/WolframLibrary.h
    HINTS "${_kernel_dir}/.." "${_kernel_dir}/../.."
          "${_kernel_dir}/../../.." "${_kernel_dir}/../../../.."
    NO_DEFAULT_PATH)
  if(_wolfram_root)
    set(WOLFRAM_INSTALL_DIR "${_wolfram_root}" CACHE PATH "Target Wolfram installation directory" FORCE)
  endif()
endif()
if(NOT WOLFRAM_LIBRARY_INCLUDE_DIR)
  find_path(_wolfram_headers WolframLibrary.h
    HINTS "${WOLFRAM_INSTALL_DIR}/SystemFiles/IncludeFiles/C"
          "${WOLFRAM_INSTALL_DIR}/Contents/SystemFiles/IncludeFiles/C"
          "$ENV{WOLFRAM_LIBRARY_INCLUDE_DIR}"
    NO_DEFAULT_PATH)
  if(_wolfram_headers)
    set(WOLFRAM_LIBRARY_INCLUDE_DIR "${_wolfram_headers}" CACHE PATH
      "Directory containing target WolframLibrary.h" FORCE)
  endif()
endif()
if(NOT EXISTS "${WOLFRAM_LIBRARY_INCLUDE_DIR}/WolframLibrary.h")
  message(FATAL_ERROR "LibraryLink headers not found. Set WOLFRAM_INSTALL_DIR or WOLFRAM_LIBRARY_INCLUDE_DIR, or use BUILD_LIBRARYLINK=OFF for native tests only.")
endif()

if(CMAKE_CROSSCOMPILING AND NOT WOLFRAM_SYSTEM_ID)
  message(FATAL_ERROR "Cross compilation requires the target WOLFRAM_SYSTEM_ID.")
endif()
if(NOT WOLFRAM_SYSTEM_ID)
  string(TOLOWER "${CMAKE_SYSTEM_PROCESSOR}" _processor)
  if(CMAKE_GENERATOR_PLATFORM)
    string(TOLOWER "${CMAKE_GENERATOR_PLATFORM}" _processor)
  endif()
  if(APPLE AND CMAKE_OSX_ARCHITECTURES)
    list(LENGTH CMAKE_OSX_ARCHITECTURES _arch_count)
    if(NOT _arch_count EQUAL 1)
      message(FATAL_ERROR "Build a separate paclet for each macOS architecture.")
    endif()
    string(TOLOWER "${CMAKE_OSX_ARCHITECTURES}" _processor)
  endif()
  if(_processor MATCHES "^(x86_64|amd64|x64)$" AND CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(_architecture "x86-64")
  elseif(_processor MATCHES "^(arm64|aarch64)$" AND CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(_architecture "ARM64")
  else()
    message(FATAL_ERROR "Cannot infer Wolfram architecture; set WOLFRAM_SYSTEM_ID explicitly.")
  endif()
  if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    set(WOLFRAM_SYSTEM_ID "Linux-${_architecture}")
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    set(WOLFRAM_SYSTEM_ID "MacOSX-${_architecture}")
  elseif(CMAKE_SYSTEM_NAME STREQUAL "Windows")
    set(WOLFRAM_SYSTEM_ID "Windows-${_architecture}")
  else()
    message(FATAL_ERROR "Cannot infer Wolfram platform; set WOLFRAM_SYSTEM_ID explicitly.")
  endif()
endif()
if(NOT WOLFRAM_SYSTEM_ID MATCHES "^[A-Za-z0-9]+(-[A-Za-z0-9]+)*$")
  message(FATAL_ERROR "Invalid WOLFRAM_SYSTEM_ID: ${WOLFRAM_SYSTEM_ID}")
endif()
message(STATUS "LibraryLink SDK: ${WOLFRAM_LIBRARY_INCLUDE_DIR}")
message(STATUS "Paclet target system: ${WOLFRAM_SYSTEM_ID}")
