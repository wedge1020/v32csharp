# ----------------------------------------------------------------------------
#   CMake build for v32csharp, the C# to C translator for v32cc
#
#   Laid out after the CMake builds of the other v32 tools (v32lua, v32as,
#   MEDIAtoVIRCON). It is an ALTERNATIVE to the base Makefile, which keeps
#   working as before (`make`, `make check`, `make sysinstall`, ...); the two
#   never share build products. Build out of tree, and NOT in ./build (the
#   Makefile's objects are there and its `make clean` removes it).
#
#       cmake -S . -B build-cmake   (MSYS2/MinGW: add -G "MSYS Makefiles")
#       cmake --build build-cmake
#       ctest --test-dir build-cmake        (see the tests below)
#       cmake --install build-cmake         (may need sudo / an elevated shell)
#       cmake --build build-cmake --target uninstall
#       cpack --config build-cmake/CPackConfig.cmake
#                                           (.tar.gz and .deb, or .zip on Windows)
#
#   Default install locations (as for `make sysinstall`):
#
#       Linux / macOS: /usr/local/bin/v32csharp
#                      /usr/local/Vircon32/v32tools/include/v32csharp/  csrt.h, csrt.c, System.cs, ... (the run time)
#                      /usr/local/Vircon32/v32tools/docs/v32csharp/     README.md, CHANGELOG.md, LICENSE, docs/USAGE.md, docs/SUBSET.md
#                      /usr/local/share/man/man1/v32csharp.1
#       Windows      : <Program Files>/Vircon32/v32tools/v32csharp.exe
#                      <Program Files>/Vircon32/v32tools/include/v32csharp/
#                      <Program Files>/Vircon32/v32tools/docs/v32csharp/  (documents, man/man1/v32csharp.1)
#
#   Change the root with -DCMAKE_INSTALL_PREFIX=<dir> (or `cmake --install
#   ... --prefix <dir>`; DESTDIR works). v32csharp finds its run time beside
#   itself in either layout (include/v32csharp, ../Vircon32/v32tools/include/
#   v32csharp), so a moved tree keeps working; the configured folder is also
#   compiled in (V32CSHARP_LIBDIR) as the last place to look.
#
#   Tests: `version`, `translate` (a sample to C) and `mancheck` always; the
#   full suite (tests/run.sh: every test and sample compiled, assembled and
#   run in v32sim) only when v32cc, v32as, v32sim and python3 are found
#   (PATH, or -DV32CC=... -DV32AS=... -DV32SIM=...; the environment
#   variables of the same names work too; inside v32tools the sibling
#   tools' builds are found as well).
# ----------------------------------------------------------------------------

cmake_minimum_required(VERSION 3.13...3.31)

if(CMAKE_SOURCE_DIR STREQUAL CMAKE_BINARY_DIR)
    message(FATAL_ERROR "v32csharp: in-source CMake builds are not supported "
        "(they would overwrite the Makefile): cmake -S . -B build-cmake")
endif()
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

# version: the single source is V32CSHARP_VERSION in inc/v32csharp.h
file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/inc/v32csharp.h" V32CSHARP_LINE
     REGEX "^#define[ \t]+V32CSHARP_VERSION[ \t]+\"[^\"]*\"")
string(REGEX REPLACE "^#define[ \t]+V32CSHARP_VERSION[ \t]+\"([^\"]*)\".*" "\\1" V32CSHARP_VERSION "${V32CSHARP_LINE}")
if(NOT V32CSHARP_VERSION)
    message(FATAL_ERROR "v32csharp: could not read V32CSHARP_VERSION from inc/v32csharp.h")
endif()
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
             "${CMAKE_CURRENT_SOURCE_DIR}/inc/v32csharp.h")
if(V32CSHARP_VERSION MATCHES "^([0-9][0-9][0-9][0-9])([0-9][0-9])([0-9][0-9])")
    set(V32CSHARP_NUMERIC "${CMAKE_MATCH_1}.${CMAKE_MATCH_2}.${CMAKE_MATCH_3}")
else()
    set(V32CSHARP_NUMERIC "0.0.0")
endif()

project(v32csharp VERSION ${V32CSHARP_NUMERIC}
        DESCRIPTION "A subset of C# for the Vircon32 console, translated to C for v32cc"
        HOMEPAGE_URL "https://github.com/wedge1020/v32csharp"
        LANGUAGES C)

if(MSVC)
    message(FATAL_ERROR "v32csharp: build with GCC or Clang (on Windows: MSYS2 + MinGW-w64)")
endif()

if(WIN32 AND CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
    get_filename_component(V32CSHARP_PF "${CMAKE_INSTALL_PREFIX}" DIRECTORY)
    set(CMAKE_INSTALL_PREFIX "${V32CSHARP_PF}/Vircon32" CACHE PATH "Install prefix" FORCE)
endif()
include(GNUInstallDirs)
if(WIN32)
    set(V32CSHARP_TOOLS_ROOT "v32tools")
    set(V32CSHARP_BINDIR "v32tools")
    set(V32CSHARP_MANDIR "v32tools/docs/v32csharp/man")
else()
    set(V32CSHARP_TOOLS_ROOT "Vircon32/v32tools")
    set(V32CSHARP_BINDIR "${CMAKE_INSTALL_BINDIR}")
    set(V32CSHARP_MANDIR "${CMAKE_INSTALL_MANDIR}")
endif()
set(V32CSHARP_LIBDIR "${V32CSHARP_TOOLS_ROOT}/include/v32csharp")
set(V32CSHARP_DOCDIR "${V32CSHARP_TOOLS_ROOT}/docs/v32csharp")

add_executable(v32csharp
    src/util.c src/tmx.c src/lex.c src/parse.c src/sema.c src/expr.c src/emit.c src/scripts.c src/main.c)
set_target_properties(v32csharp PROPERTIES
    C_STANDARD 99 C_STANDARD_REQUIRED ON C_EXTENSIONS ON)
target_include_directories(v32csharp PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/inc")
target_compile_options(v32csharp PRIVATE -Wall -Wextra -Wno-unused-parameter -Wno-sign-compare -Wno-missing-field-initializers)
target_compile_definitions(v32csharp PRIVATE
    "V32CSHARP_LIBDIR=\"${CMAKE_INSTALL_PREFIX}/${V32CSHARP_LIBDIR}\"")
if(UNIX)
    target_link_libraries(v32csharp PRIVATE m)
endif()

message(STATUS "******** v32csharp ********")
message(STATUS "Version: ${V32CSHARP_VERSION}")
message(STATUS "Install prefix: ${CMAKE_INSTALL_PREFIX} (translator in ${V32CSHARP_BINDIR}, run time in ${V32CSHARP_LIBDIR})")

# On Windows the DLLs the programs load from the toolchain (none when they are
# linked -static) are installed beside them: cmake/V32WindowsRuntime.cmake.
# CMake does not do this when cross-compiling (from Linux, say).
if(WIN32 AND NOT CMAKE_CROSSCOMPILING)
    include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/V32WindowsRuntime.cmake")
    install(TARGETS v32csharp
            RUNTIME_DEPENDENCIES ${V32_WINDOWS_RUNTIME_OPTIONS}
            RUNTIME DESTINATION "${V32CSHARP_BINDIR}")
else()
    install(TARGETS v32csharp RUNTIME DESTINATION "${V32CSHARP_BINDIR}")
endif()
install(FILES lib/v32csharp/csrt.h lib/v32csharp/csrt.c lib/v32csharp/System.cs lib/v32csharp/Collections.cs lib/v32csharp/Vircon32.cs DESTINATION "${V32CSHARP_LIBDIR}")
install(FILES man/man1/v32csharp.1 DESTINATION "${V32CSHARP_MANDIR}/man1")
install(FILES man/es/man1/v32csharp.1 DESTINATION "${V32CSHARP_MANDIR}/es/man1")
install(FILES man/fr/man1/v32csharp.1 DESTINATION "${V32CSHARP_MANDIR}/fr/man1")
install(FILES README.md README.es.md README.fr.md CHANGELOG.md LICENSE DESTINATION "${V32CSHARP_DOCDIR}")
install(FILES docs/USAGE.md docs/USAGE.es.md docs/USAGE.fr.md docs/SUBSET.md docs/SUBSET.es.md docs/SUBSET.fr.md
        DESTINATION "${V32CSHARP_DOCDIR}/docs")

if(NOT TARGET uninstall)
    configure_file(cmake/cmake_uninstall.cmake.in
                   "${CMAKE_CURRENT_BINARY_DIR}/cmake_uninstall.cmake" @ONLY)
    add_custom_target(uninstall
        COMMAND "${CMAKE_COMMAND}" -P "${CMAKE_CURRENT_BINARY_DIR}/cmake_uninstall.cmake")
endif()

option(BUILD_TESTING "Define the ctest tests" ON)
if(BUILD_TESTING)
    enable_testing()
    add_test(NAME version COMMAND v32csharp --version)
    set_tests_properties(version PROPERTIES PASS_REGULAR_EXPRESSION "^v32csharp ${V32CSHARP_VERSION}")
    # the run time it finds from the build tree: the source tree's (V32CSHARP_LIB names it)
    add_test(NAME translate
             COMMAND v32csharp "${CMAKE_CURRENT_SOURCE_DIR}/samples/hello.cs"
                     -o "${CMAKE_CURRENT_BINARY_DIR}/hello.c")
    find_program(V32CSHARP_SH NAMES sh bash)
    if(V32CSHARP_SH)
        add_test(NAME mancheck COMMAND "${V32CSHARP_SH}"
                 "${CMAKE_CURRENT_SOURCE_DIR}/tests/mancheck.sh"
                 "${CMAKE_CURRENT_SOURCE_DIR}/man/man1/v32csharp.1")
    endif()
    # the full suite needs the Vircon32 toolchain: v32cc, v32as, v32sim (and python3)
    foreach(tool V32CC V32AS V32SIM)
        string(TOLOWER "${tool}" name)
        if(NOT ${tool} AND DEFINED ENV{${tool}})
            set(${tool} "$ENV{${tool}}")
        endif()
        if(NOT ${tool})
            # the sibling tools as v32tools lays them out, then PATH: tools/<name> built with
            # make (bin/), or with v32tools' CMake backend (build/cmake/<name>, beside this tree)
            find_program(${tool} NAMES ${name}
                         HINTS "${CMAKE_CURRENT_SOURCE_DIR}/../${name}/bin"
                               "${CMAKE_CURRENT_BINARY_DIR}/../${name}"
                               "${CMAKE_CURRENT_BINARY_DIR}/../${name}/bin")
        endif()
    endforeach()
    find_program(V32CSHARP_PYTHON NAMES python3)
    if(V32CSHARP_SH AND V32CC AND V32AS AND V32SIM AND V32CSHARP_PYTHON)
        add_test(NAME regression COMMAND "${V32CSHARP_SH}"
                 "${CMAKE_CURRENT_SOURCE_DIR}/tests/run.sh" "$<TARGET_FILE:v32csharp>")
        set_tests_properties(regression PROPERTIES
            ENVIRONMENT "V32CC=${V32CC};V32AS=${V32AS};V32SIM=${V32SIM};V32CSHARP_LIB=${CMAKE_CURRENT_SOURCE_DIR}/lib/v32csharp")
        message(STATUS "Full test suite: v32cc ${V32CC}, v32as ${V32AS}, v32sim ${V32SIM}")
    else()
        message(STATUS "Full test suite: off (it needs v32cc, v32as, v32sim and python3)")
    endif()
    set_tests_properties(translate PROPERTIES
        ENVIRONMENT "V32CSHARP_LIB=${CMAKE_CURRENT_SOURCE_DIR}/lib/v32csharp")
endif()

set(CPACK_PACKAGE_NAME "v32csharp")
set(CPACK_PACKAGE_VENDOR "Matthew Haas")
set(CPACK_PACKAGE_CONTACT "Matthew Haas")
set(CPACK_PACKAGE_VERSION "${PROJECT_VERSION}")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "${PROJECT_DESCRIPTION}")
set(CPACK_PACKAGE_HOMEPAGE_URL "https://github.com/wedge1020/v32csharp")
set(CPACK_RESOURCE_FILE_LICENSE "${CMAKE_CURRENT_SOURCE_DIR}/LICENSE")
string(TOLOWER "${CMAKE_SYSTEM_NAME}" V32CSHARP_OS)
set(CPACK_PACKAGE_FILE_NAME "v32csharp-${V32CSHARP_VERSION}-${V32CSHARP_OS}-${CMAKE_SYSTEM_PROCESSOR}")
if(WIN32)
    set(CPACK_GENERATOR "ZIP")
elseif(V32CSHARP_OS STREQUAL "linux")
    set(CPACK_GENERATOR "TGZ;DEB")
    set(CPACK_DEBIAN_PACKAGE_NAME "v32csharp")   # Debian package names are lower case
    set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS ON)
else()
    set(CPACK_GENERATOR "TGZ")
endif()
include(CPack)
