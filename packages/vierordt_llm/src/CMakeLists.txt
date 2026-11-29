# Librería nativa de Vierordt: interfaz estable (vierordt_llm.h) + llama.cpp
# (submódulo `src/llama.cpp`, fijado a una versión) enlazado en ESTÁTICO, para
# distribuir un único binario por plataforma.
cmake_minimum_required(VERSION 3.14)
project(vierordt_llm_library VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

if (NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/llama.cpp/CMakeLists.txt")
  message(FATAL_ERROR
    "Falta llama.cpp. Ejecuta: git submodule update --init --recursive")
endif()

# llama.cpp como librería estática, sin herramientas, tests ni servidor.
set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_COMMON OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_TOOLS OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_SERVER OFF CACHE BOOL "" FORCE)
set(LLAMA_CURL OFF CACHE BOOL "" FORCE)
# Binario portable: sin optimizar para la CPU de la máquina de compilación.
set(GGML_NATIVE OFF CACHE BOOL "" FORCE)
# Aceleración por GPU: Metal se activa solo en Apple. En Linux/Windows,
# activa Vulkan al compilar con -DGGML_VULKAN=ON (requiere el SDK de Vulkan).
add_subdirectory(llama.cpp llama_build EXCLUDE_FROM_ALL)

execute_process(
  COMMAND git -C "${CMAKE_CURRENT_SOURCE_DIR}/llama.cpp" describe --tags --always
  OUTPUT_VARIABLE VLLM_LLAMA_TAG OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
if (NOT VLLM_LLAMA_TAG)
  set(VLLM_LLAMA_TAG "desconocida")
endif()

add_library(vierordt_llm SHARED "vierordt_llm.cpp")
target_link_libraries(vierordt_llm PRIVATE llama)
target_compile_definitions(vierordt_llm PRIVATE VLLM_LLAMA_TAG="${VLLM_LLAMA_TAG}")
set_target_properties(vierordt_llm PROPERTIES
  PUBLIC_HEADER vierordt_llm.h
  OUTPUT_NAME "vierordt_llm"
  CXX_VISIBILITY_PRESET hidden)

if (ANDROID)
  # Páginas de 16 KB (Android 15).
  target_link_options(vierordt_llm PRIVATE "-Wl,-z,max-page-size=16384")
endif()
