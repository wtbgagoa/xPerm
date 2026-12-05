if(NOT WOLFRAM_KERNEL_EXECUTABLE OR NOT EXISTS "${WOLFRAM_KERNEL_EXECUTABLE}")
  message(FATAL_ERROR "This target requires a licensed host Wolfram kernel. Set WOLFRAM_KERNEL_EXECUTABLE; stage-paclet does not need a kernel.")
endif()
set(_kernel_options -noinit -noprompt)
if(XPERM_OPERATION STREQUAL "build")
  # PacletBuild keeps compiled documentation between builds, even for deleted
  # or renamed source pages. Rebuild the pages and their indexes in that case.
  set(_built_docs "${XPERM_OUTPUT}/xPerm/Documentation")
  file(GLOB_RECURSE _built_pages RELATIVE "${_built_docs}" "${_built_docs}/*.nb")
  foreach(_page IN LISTS _built_pages)
    if(NOT EXISTS "${XPERM_SOURCE}/Documentation/${_page}")
      message(STATUS "Rebuilding documentation after removal of ${_page}")
      file(REMOVE_RECURSE "${XPERM_OUTPUT}/incremental/xPerm" "${_built_docs}")
      break()
    endif()
  endforeach()
  file(MAKE_DIRECTORY "${XPERM_BUILD_BASE}")
  list(APPEND _kernel_options -pacletbase "${XPERM_BUILD_BASE}")
endif()
if(XPERM_OPERATION STREQUAL "install" AND XPERM_PACLET_BASE_DIRECTORY)
  file(MAKE_DIRECTORY "${XPERM_PACLET_BASE_DIRECTORY}")
  list(APPEND _kernel_options -pacletbase "${XPERM_PACLET_BASE_DIRECTORY}")
endif()
execute_process(COMMAND "${CMAKE_COMMAND}" -E env
  "XPERM_PACLET_SOURCE=${XPERM_SOURCE}" "XPERM_PACLET_OUTPUT=${XPERM_OUTPUT}"
  "XPERM_PACLET_ARCHIVE=${XPERM_ARCHIVE}" "XPERM_PACLET_OPERATION=${XPERM_OPERATION}"
  "XPERM_SYSTEM_ID=${XPERM_SYSTEM_ID}"
  "${WOLFRAM_KERNEL_EXECUTABLE}" ${_kernel_options} -script "${CMAKE_CURRENT_LIST_DIR}/BuildPaclet.wl"
  RESULT_VARIABLE _status)
if(NOT _status STREQUAL "0")
  message(FATAL_ERROR "Wolfram paclet ${XPERM_OPERATION} failed (${_status}).")
endif()
