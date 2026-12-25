cmake_minimum_required(VERSION 3.24)

# Extract semantic version from toolbox/+ipsart/version.m.
set(version_source "${CMAKE_CURRENT_SOURCE_DIR}/toolbox/+ipsart/version.m")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${version_source}")
file(STRINGS "${version_source}" version_line REGEX "^[ \t]*value = ")
string(REGEX MATCH "[0-9]+[.][0-9]+[.][0-9]+" release_version "${version_line}")
if(NOT release_version)
    message(FATAL_ERROR "Failed to parse semantic version from ${version_source}")
endif()

project(IPSART VERSION "${release_version}" LANGUAGES CXX)

option(IPSART_VULKAN "Build experimental Vulkan compute backend" OFF)
option(IPSART_OPENMP "Enable CPU parallelism when available" ON)
option(IPSART_MEX "Build MATLAB MEX adapters" OFF)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

include(CTest)

find_package(Eigen3 REQUIRED NO_MODULE)
if(Eigen3_VERSION VERSION_LESS 3.3)
    message(FATAL_ERROR "Eigen3 >= 3.3 is required (found ${Eigen3_VERSION})")
endif()

# Header-only core interface and portable CPU backend.
add_library(ipsart_core INTERFACE)
target_include_directories(ipsart_core INTERFACE native)

add_library(cpu STATIC native/cpu/compute.cpp native/cpu/decompose.cpp)
if(MSVC)
    target_compile_options(cpu PRIVATE /fp:strict /bigobj /W4)
else()
    target_compile_options(cpu PRIVATE -ffp-contract=off -Wall -Wextra)
endif()
target_link_libraries(cpu PUBLIC ipsart_core PRIVATE Eigen3::Eigen)

if(IPSART_OPENMP)
    find_package(OpenMP)
    if(OpenMP_CXX_FOUND)
        target_link_libraries(cpu PRIVATE OpenMP::OpenMP_CXX)
    endif()
endif()

set(backends cpu)

# Optional experimental Vulkan compute backend (FP32 + FP64 SPIR-V).
if(IPSART_VULKAN)
    find_package(Vulkan REQUIRED COMPONENTS glslangValidator)

    add_library(vulkan STATIC native/vulkan/compute.cpp)
    foreach(bits 32 64)
        set(header "${CMAKE_CURRENT_BINARY_DIR}/shader${bits}.h")
        add_custom_command(
            OUTPUT "${header}"
            COMMAND
                Vulkan::glslangValidator -V -DFP${bits} --vn shader${bits} -o "${header}"
                "${CMAKE_CURRENT_SOURCE_DIR}/native/vulkan/filter.comp"
            DEPENDS native/vulkan/filter.comp
            VERBATIM
        )
        target_sources(vulkan PRIVATE "${header}")
    endforeach()

    target_include_directories(vulkan PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
    if(MSVC)
        target_compile_options(vulkan PRIVATE /W4)
    else()
        target_compile_options(vulkan PRIVATE -Wall -Wextra)
    endif()
    target_link_libraries(vulkan PUBLIC ipsart_core PRIVATE Vulkan::Vulkan)
    list(APPEND backends vulkan)
endif()

# Optional MATLAB MEX adapters (interleaved complex API, R2018a+).
if(IPSART_MEX)
    find_package(Matlab REQUIRED)
    foreach(backend IN LISTS backends)
        matlab_add_mex(NAME ipsart_${backend} SRC native/mex/entry.cpp LINK_TO ${backend} R2018a)
        if(backend STREQUAL "vulkan")
            target_compile_definitions(ipsart_vulkan PRIVATE IPSART_VULKAN)
        endif()
        install(TARGETS ipsart_${backend} DESTINATION bin)
    endforeach()
endif()

# Standalone C++20 regression suite (no MATLAB headers required).
if(BUILD_TESTING)
    add_executable(ipsart_tests native/tests/check.cpp)
    if(MSVC)
        target_compile_options(ipsart_tests PRIVATE /W4)
    else()
        target_compile_options(ipsart_tests PRIVATE -Wall -Wextra)
    endif()
    target_link_libraries(ipsart_tests PRIVATE ${backends})

    add_test(NAME cpu COMMAND ipsart_tests)
    if(IPSART_VULKAN)
        target_compile_definitions(ipsart_tests PRIVATE IPSART_VULKAN)
        add_test(NAME vulkan COMMAND ipsart_tests vulkan)
    endif()
endif()
