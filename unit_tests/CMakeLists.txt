cmake_minimum_required(VERSION 3.16)

project(cs5442Final LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/../catch2 ${CMAKE_CURRENT_BINARY_DIR}/catch2_build)

# These tests can use the Catch2-provided main
add_executable(run_tests
        test_fileparse.cpp
        ../FileParser.cpp)

target_include_directories(run_tests PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/..)
target_link_libraries(run_tests PRIVATE Catch2::Catch2WithMain)

configure_file(${CMAKE_CURRENT_SOURCE_DIR}/CustomerData.csv ${CMAKE_CURRENT_BINARY_DIR}/CustomerData.csv COPYONLY)
configure_file(${CMAKE_CURRENT_SOURCE_DIR}/OrderData.csv ${CMAKE_CURRENT_BINARY_DIR}/OrderData.csv COPYONLY)