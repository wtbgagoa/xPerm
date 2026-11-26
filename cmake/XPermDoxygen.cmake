# Native API documentation is optional and independent of Wolfram/PacletBuild.
# Function scope keeps the upstream template's source-root convention local.
function(xperm_add_doxygen_target)
  find_package(Doxygen 1.9.1 QUIET COMPONENTS doxygen OPTIONAL_COMPONENTS dot)
  if(NOT DOXYGEN_FOUND)
    message(STATUS "Doxygen 1.9.1 or newer not found; the doxygen target is unavailable")
    return()
  endif()

  # Preserve the vendored template, including its upstream name and credits.
  set(PROJECT_SOURCE_DIR "${XPERM_UPSTREAM}")
  set(XPERM_DOC_OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/docs")
  set(XPERM_DOC_GENERATE_LATEX NO)
  set(XPERM_DOC_WARN_AS_ERROR NO)
  set(XPERM_DOC_HAVE_DOT NO)
  set(XPERM_DOC_DOT_PATH "")
  if(TARGET Doxygen::dot)
    set(XPERM_DOC_HAVE_DOT YES)
    get_target_property(_dot_executable Doxygen::dot IMPORTED_LOCATION)
    get_filename_component(XPERM_DOC_DOT_PATH "${_dot_executable}" DIRECTORY)
  endif()
  file(MAKE_DIRECTORY "${XPERM_DOC_OUTPUT}")
  configure_file("${XPERM_UPSTREAM}/docs/Doxyfile.in"
    "${XPERM_DOC_OUTPUT}/Doxyfile" @ONLY)

  # Run on each explicit request so changes to any source comment or guide
  # page are picked up, without making documentation part of the default build.
  add_custom_target(doxygen
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${XPERM_DOC_OUTPUT}"
    COMMAND Doxygen::doxygen "${XPERM_DOC_OUTPUT}/Doxyfile"
    WORKING_DIRECTORY "${XPERM_UPSTREAM}"
    COMMENT "Generating native xPerm API and algorithm documentation with Doxygen"
    VERBATIM)
endfunction()

xperm_add_doxygen_target()
