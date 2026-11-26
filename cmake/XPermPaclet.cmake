# Stage authoring sources and the native library, then let PacletBuild compile
# documentation, generate search indexes and create the archive in one operation.
set(XPERM_PACLET_INSTALL_DIR "${CMAKE_INSTALL_DATADIR}/Wolfram/Paclets/xPerm-${PROJECT_VERSION}"
  CACHE STRING "Prefix-relative location for the built paclet tree")
set(XPERM_PACLET_BASE_DIRECTORY "" CACHE PATH "Optional separate repository used only by paclet-install")
if(IS_ABSOLUTE "${XPERM_PACLET_INSTALL_DIR}")
  message(FATAL_ERROR "XPERM_PACLET_INSTALL_DIR must be relative to CMAKE_INSTALL_PREFIX.")
endif()
set(XPERM_PACLET_INPUT "${CMAKE_CURRENT_BINARY_DIR}/paclet-source")
set(XPERM_PACLET_PARENT "${CMAKE_CURRENT_BINARY_DIR}/paclet")
if(CMAKE_CONFIGURATION_TYPES)
  string(APPEND XPERM_PACLET_INPUT "/$<CONFIG>")
  string(APPEND XPERM_PACLET_PARENT "/$<CONFIG>")
endif()
string(APPEND XPERM_PACLET_INPUT "/xPerm")
set(XPERM_PACLET_ROOT "${XPERM_PACLET_PARENT}/xPerm")
set(XPERM_ARCHIVE "${XPERM_PACLET_PARENT}/xPerm-${PROJECT_VERSION}.paclet")

add_custom_target(stage-paclet ALL
  COMMAND "${CMAKE_COMMAND}"
    "-DXPERM_SOURCE=${PROJECT_SOURCE_DIR}"
    "-DXPERM_STAGE=${XPERM_PACLET_INPUT}"
    "-DXPERM_LIBRARY=$<TARGET_FILE:xpermLL>"
    "-DXPERM_SYSTEM_ID=${WOLFRAM_SYSTEM_ID}"
    -P "${PROJECT_SOURCE_DIR}/cmake/StagePaclet.cmake"
  DEPENDS xpermLL
  COMMENT "Staging xPerm authoring sources and ${WOLFRAM_SYSTEM_ID} library"
  VERBATIM)

set(_package_default OFF)
if(WOLFRAM_KERNEL_EXECUTABLE)
  set(_package_default ON)
endif()
option(XPERM_BUILD_PACLET "Run PacletBuild as part of the default build" ${_package_default})
set(_package_all)
if(XPERM_BUILD_PACLET)
  list(APPEND _package_all ALL)
endif()
add_custom_target(paclet ${_package_all}
  COMMAND "${CMAKE_COMMAND}"
    "-DWOLFRAM_KERNEL_EXECUTABLE=${WOLFRAM_KERNEL_EXECUTABLE}"
    "-DXPERM_SOURCE=${XPERM_PACLET_INPUT}"
    "-DXPERM_OUTPUT=${XPERM_PACLET_PARENT}"
    "-DXPERM_ARCHIVE=${XPERM_ARCHIVE}"
    "-DXPERM_BUILD_BASE=${CMAKE_CURRENT_BINARY_DIR}/paclet-build-base"
    "-DXPERM_OPERATION=build"
    -P "${PROJECT_SOURCE_DIR}/cmake/RunPaclet.cmake"
  BYPRODUCTS "${XPERM_ARCHIVE}" "${XPERM_PACLET_ROOT}/PacletManifest.wl"
  DEPENDS stage-paclet
  COMMENT "Compiling documentation and building xPerm with Wolfram PacletBuild"
  USES_TERMINAL VERBATIM)

add_custom_target(paclet-install
  COMMAND "${CMAKE_COMMAND}"
    "-DWOLFRAM_KERNEL_EXECUTABLE=${WOLFRAM_KERNEL_EXECUTABLE}"
    "-DXPERM_ARCHIVE=${XPERM_ARCHIVE}"
    "-DXPERM_SYSTEM_ID=${WOLFRAM_SYSTEM_ID}"
    "-DXPERM_PACLET_BASE_DIRECTORY=${XPERM_PACLET_BASE_DIRECTORY}"
    "-DXPERM_OPERATION=install"
    -P "${PROJECT_SOURCE_DIR}/cmake/RunPaclet.cmake"
  DEPENDS paclet
  COMMENT "Registering xPerm in the selected Wolfram paclet repository"
  USES_TERMINAL VERBATIM)
add_custom_target(install-paclet DEPENDS paclet-install)

# Prefix installs never register a paclet or edit startup files. Development
# builds with automatic packaging disabled install only the native component.
if(XPERM_BUILD_PACLET)
  install(DIRECTORY "${XPERM_PACLET_ROOT}/" DESTINATION "${XPERM_PACLET_INSTALL_DIR}"
    COMPONENT Paclet)
  install(FILES "${XPERM_ARCHIVE}" DESTINATION "${CMAKE_INSTALL_DATADIR}/Wolfram/PacletArchives"
    COMPONENT Archive)
endif()

if(BUILD_TESTING AND WOLFRAM_KERNEL_EXECUTABLE)
  set(_test_paclet "${XPERM_PACLET_INPUT}")
  if(XPERM_BUILD_PACLET)
    set(_test_paclet "${XPERM_PACLET_ROOT}")
  endif()
  foreach(_verify IN ITEMS VerifyDocumentation VerifySourceProvenance)
    if(EXISTS "${PROJECT_SOURCE_DIR}/tests/${_verify}.wl")
      set(_verify_args)
      if(_verify STREQUAL "VerifyDocumentation" AND XPERM_BUILD_PACLET)
        list(APPEND _verify_args "${XPERM_PACLET_ROOT}")
      endif()
      add_test(NAME ${_verify}
        COMMAND "${WOLFRAM_KERNEL_EXECUTABLE}" -noinit -noprompt -script
          "${PROJECT_SOURCE_DIR}/tests/${_verify}.wl" ${_verify_args})
      set_tests_properties(${_verify} PROPERTIES TIMEOUT 180)
    endif()
  endforeach()
  foreach(_wltest IN ITEMS double_coset_oracle kernel tensor_reduce)
    if(EXISTS "${PROJECT_SOURCE_DIR}/tests/${_wltest}.wl")
      add_test(NAME ${_wltest}
        COMMAND "${WOLFRAM_KERNEL_EXECUTABLE}" -noinit -noprompt -script
          "${PROJECT_SOURCE_DIR}/tests/${_wltest}.wl" "${_test_paclet}")
      set_tests_properties(${_wltest} PROPERTIES TIMEOUT 300)
    endif()
  endforeach()
  if(EXISTS "${PROJECT_SOURCE_DIR}/tests/tutorial_sections.wl")
    set(_tutorial_args)
    if(NOT XPERM_BUILD_PACLET)
      list(APPEND _tutorial_args "${PROJECT_SOURCE_DIR}/Documentation/English/Tutorials/xPermTutorial.nb")
    endif()
    add_test(NAME tutorial_sections
      COMMAND "${WOLFRAM_KERNEL_EXECUTABLE}" -noinit -noprompt -script
        "${PROJECT_SOURCE_DIR}/tests/tutorial_sections.wl"
        "${PROJECT_SOURCE_DIR}" "${_test_paclet}" ${_tutorial_args})
    set_tests_properties(tutorial_sections PROPERTIES TIMEOUT 300)
  endif()
  if(XPERM_BUILD_PACLET AND EXISTS "${PROJECT_SOURCE_DIR}/tests/installed_paclet.wl")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/test-installed-pacletbase")
    add_test(NAME installed_paclet
      COMMAND "${WOLFRAM_KERNEL_EXECUTABLE}" -noinit -noprompt
        -pacletbase "${CMAKE_CURRENT_BINARY_DIR}/test-installed-pacletbase" -script
        "${PROJECT_SOURCE_DIR}/tests/installed_paclet.wl"
        "${XPERM_ARCHIVE}" "${CMAKE_CURRENT_BINARY_DIR}/test-installed-pacletbase")
    set_tests_properties(installed_paclet PROPERTIES TIMEOUT 180)
  endif()
  option(XPERM_TEST_XTENSOR "Test compatibility with an existing xAct/xTensor installation" OFF)
  if(XPERM_TEST_XTENSOR AND EXISTS "${PROJECT_SOURCE_DIR}/tests/xtensor_integration.wl")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/test-pacletbase")
    add_test(NAME xtensor_integration
      COMMAND "${WOLFRAM_KERNEL_EXECUTABLE}" -noinit -noprompt
        -pacletbase "${CMAKE_CURRENT_BINARY_DIR}/test-pacletbase" -script
        "${PROJECT_SOURCE_DIR}/tests/xtensor_integration.wl" "${_test_paclet}")
    set_tests_properties(xtensor_integration PROPERTIES TIMEOUT 180 SKIP_RETURN_CODE 77)
  endif()
endif()
