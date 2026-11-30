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

# Android arm64: variantes de CPU (armv8.0 … armv9.2 con dotprod, i8mm, SVE…)
# como librerías cargadas en ejecución; vierordt_llm.cpp elige la mejor que
# admite el procesador. Exige librerías compartidas. Resto: todo en estático.
if (ANDROID AND CMAKE_ANDROID_ARCH_ABI STREQUAL "arm64-v8a")
  set(VLLM_CPU_VARIANTS ON)
  set(BUILD_SHARED_LIBS ON CACHE BOOL "" FORCE)
  set(GGML_BACKEND_DL ON CACHE BOOL "" FORCE)
  set(GGML_CPU_ALL_VARIANTS ON CACHE BOOL "" FORCE)
elseif (WIN32)
  # Windows x64: igual, variantes x86 (x64 genérica, SSE4.2, AVX, AVX2, AVX-512,
  # AVX-VNNI). Compilado en estático con AVX2 la app se cerraba con
  # 0xc000001d (instrucción ilegal) en un PC cuya CPU no la tiene. ggml carga
  # la mejor del directorio del exe (ggml_backend_load_all).
  set(VLLM_CPU_VARIANTS OFF)
  set(VLLM_CPU_VARIANTS_DIR ON)
  set(BUILD_SHARED_LIBS ON CACHE BOOL "" FORCE)
  set(GGML_BACKEND_DL ON CACHE BOOL "" FORCE)
  set(GGML_CPU_ALL_VARIANTS ON CACHE BOOL "" FORCE)
else()
  set(VLLM_CPU_VARIANTS OFF)
  set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
endif()
# llama.cpp sin herramientas, tests ni servidor.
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
if (VLLM_CPU_VARIANTS)
  target_compile_definitions(vierordt_llm PRIVATE VLLM_CPU_VARIANTS=1)
  target_link_libraries(vierordt_llm PRIVATE ggml dl)
  # Las variantes se cargan con dlopen: nadie las enlaza, así que hay que
  # pedir que se compilen (llama.cpp está con EXCLUDE_FROM_ALL).
  # Solo ARMv8: las ARMv9 (SVE/SME) no se cargan (ver vierordt_llm.cpp).
  foreach(v android_armv8.0_1 android_armv8.2_1 android_armv8.2_2 android_armv8.6_1)
    add_dependencies(vierordt_llm ggml-cpu-${v})
  endforeach()
endif()
if (VLLM_CPU_VARIANTS_DIR)
  target_compile_definitions(vierordt_llm PRIVATE VLLM_CPU_VARIANTS_DIR=1)
  target_link_libraries(vierordt_llm PRIVATE ggml)
  set(VLLM_X86_VARIANTS x64 sse42 sandybridge haswell skylakex cannonlake
      cascadelake icelake alderlake)
  set(VLLM_X86_VARIANTS ${VLLM_X86_VARIANTS} PARENT_SCOPE)
  foreach(v ${VLLM_X86_VARIANTS})
    add_dependencies(vierordt_llm ggml-cpu-${v})
  endforeach()
endif()
target_compile_definitions(vierordt_llm PRIVATE VLLM_LLAMA_TAG="${VLLM_LLAMA_TAG}")
set_target_properties(vierordt_llm PROPERTIES
  PUBLIC_HEADER vierordt_llm.h
  OUTPUT_NAME "vierordt_llm"
  CXX_VISIBILITY_PRESET hidden)

if (ANDROID)
  # Páginas de 16 KB (Android 15).
  target_link_options(vierordt_llm PRIVATE "-Wl,-z,max-page-size=16384")
endif()
