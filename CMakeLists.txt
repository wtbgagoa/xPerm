cmake_minimum_required(VERSION 3.20)
project(xPerm VERSION 2.0.4 LANGUAGES CXX)

include(GNUInstallDirs)
include(CTest)
list(PREPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

if(NOT CMAKE_CONFIGURATION_TYPES AND NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build configuration" FORCE)
endif()
option(BUILD_LIBRARYLINK "Build the Wolfram LibraryLink shared library and paclet targets" ON)
option(XPERM_ENABLE_IPO "Enable interprocedural optimization" OFF)
set(XPERM_UPSTREAM "${CMAKE_CURRENT_SOURCE_DIR}/Native/upstream")
include(XPermDoxygen)

if(XPERM_ENABLE_IPO)
  include(CheckIPOSupported)
  check_ipo_supported(RESULT _ipo_supported OUTPUT _ipo_error)
  if(NOT _ipo_supported)
    message(FATAL_ERROR "IPO is unavailable: ${_ipo_error}")
  endif()
endif()

function(xperm_configure_target target)
  target_compile_features(${target} PUBLIC cxx_std_17)
  target_include_directories(${target} PUBLIC
    "$<BUILD_INTERFACE:${XPERM_UPSTREAM}/include>"
    "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}/xPerm>")
  if(XPERM_ENABLE_IPO)
    set_property(TARGET ${target} PROPERTY INTERPROCEDURAL_OPTIMIZATION TRUE)
  endif()
endfunction()

add_library(xperm STATIC "${XPERM_UPSTREAM}/src/xperm.cpp")
add_library(NiehoffCanonicalizer STATIC
  "${XPERM_UPSTREAM}/src/NiehoffCanonicalizer.cpp"
  "${XPERM_UPSTREAM}/src/TotalSymmetry.cpp")
target_link_libraries(NiehoffCanonicalizer PUBLIC xperm)
xperm_configure_target(xperm)
xperm_configure_target(NiehoffCanonicalizer)
set_target_properties(xperm NiehoffCanonicalizer PROPERTIES POSITION_INDEPENDENT_CODE ON)

if(BUILD_LIBRARYLINK)
  include(FindXPermWolfram)
  add_library(xpermLL SHARED "${XPERM_UPSTREAM}/src/LLInterface.cpp")
  xperm_configure_target(xpermLL)
  target_include_directories(xpermLL PRIVATE "${WOLFRAM_LIBRARY_INCLUDE_DIR}")
  target_link_libraries(xpermLL PRIVATE NiehoffCanonicalizer)
  if(MINGW)
    target_link_options(xpermLL PRIVATE -static-libgcc -static-libstdc++)
  endif()
  include(XPermPaclet)
endif()

if(BUILD_TESTING)
  foreach(_test IN ITEMS total_symmetry_tests acceleration_tests canonicalizer_tests notebook_performance)
    add_executable(${_test} "${XPERM_UPSTREAM}/tests/${_test}.cpp")
    xperm_configure_target(${_test})
    target_link_libraries(${_test} PRIVATE NiehoffCanonicalizer)
    add_test(NAME ${_test} COMMAND ${_test})
    set_tests_properties(${_test} PROPERTIES TIMEOUT 180)
  endforeach()
  if(BUILD_LIBRARYLINK)
    add_executable(interface_regression "${XPERM_UPSTREAM}/tests/interface_regression.cpp"
      "${XPERM_UPSTREAM}/src/LLInterface.cpp")
    xperm_configure_target(interface_regression)
    target_include_directories(interface_regression PRIVATE "${WOLFRAM_LIBRARY_INCLUDE_DIR}")
    target_link_libraries(interface_regression PRIVATE NiehoffCanonicalizer)
    add_test(NAME interface_regression COMMAND interface_regression)
    set_tests_properties(interface_regression PROPERTIES TIMEOUT 180)
  endif()
endif()

install(TARGETS xperm NiehoffCanonicalizer EXPORT xPermNativeTargets
  ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}" COMPONENT Native)
install(DIRECTORY "${XPERM_UPSTREAM}/include/" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/xPerm"
  COMPONENT Native PATTERN "LLInterface.hpp" EXCLUDE)
if(TARGET xpermLL)
  install(TARGETS xpermLL
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}" COMPONENT Native
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}" COMPONENT Native)
endif()
install(EXPORT xPermNativeTargets NAMESPACE xPerm::
  DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/xPerm" COMPONENT Native)
include(CMakePackageConfigHelpers)
configure_package_config_file("${CMAKE_CURRENT_SOURCE_DIR}/cmake/xPermConfig.cmake.in"
  "${CMAKE_CURRENT_BINARY_DIR}/xPermConfig.cmake"
  INSTALL_DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/xPerm")
write_basic_package_version_file("${CMAKE_CURRENT_BINARY_DIR}/xPermConfigVersion.cmake"
  VERSION ${PROJECT_VERSION} COMPATIBILITY SameMajorVersion)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/xPermConfig.cmake"
              "${CMAKE_CURRENT_BINARY_DIR}/xPermConfigVersion.cmake"
  DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/xPerm" COMPONENT Native)
install(FILES "${XPERM_UPSTREAM}/LICENSE" "${XPERM_UPSTREAM}/PROVENANCE.md"
  DESTINATION "${CMAKE_INSTALL_DATADIR}/xPerm" COMPONENT Native)
