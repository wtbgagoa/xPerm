if(NOT WOLFRAM_KERNEL_EXECUTABLE OR NOT EXISTS "${WOLFRAM_KERNEL_EXECUTABLE}")
  message(FATAL_ERROR "This target requires a licensed host Wolfram kernel. Set WOLFRAM_KERNEL_EXECUTABLE; stage-paclet does not need a kernel.")
endif()
set(_kernel_options -noinit -noprompt)
if(XPERM_OPERATION STREQUAL "build")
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
