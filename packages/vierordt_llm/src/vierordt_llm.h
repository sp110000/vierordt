// vierordt_llm.h — interfaz C ESTABLE entre Vierordt (Dart FFI) y llama.cpp.
//
// Por qué existe: la API C de llama.cpp cambia con frecuencia (p. ej.
// `llama_decode` → `llama_process`). Dart solo se enlaza a ESTAS funciones;
// al actualizar llama.cpp solo se adapta `vierordt_llm.cpp`. Si cambias esta
// interfaz, sube VLLM_ABI_VERSION y actualiza `lib/src/bindings.dart`.

#ifndef VIERORDT_LLM_H
#define VIERORDT_LLM_H

#include <stdint.h>

#if defined(_WIN32)
#define VLLM_API __declspec(dllexport)
#else
#define VLLM_API __attribute__((visibility("default")))
#endif

#ifdef __cplusplus
extern "C" {
#endif

#define VLLM_ABI_VERSION 2

typedef struct vllm_model vllm_model;

// Recibe cada fragmento de texto generado (UTF-8 completo, ya filtrado de
// secuencias de parada). Se invoca en el MISMO hilo que vllm_generate.
// Devolver != 0 pide detener la generación.
typedef int32_t (*vllm_token_cb)(const char *piece, void *user);

typedef struct vllm_params {
  int32_t n_ctx;          // tokens de contexto (0 = el del modelo, acotado)
  int32_t n_threads;      // 0 = automático
  int32_t n_gpu_layers;   // capas a GPU (-1 = todas las posibles)
  int32_t use_mmap;       // 1 recomendado
} vllm_params;

typedef struct vllm_sampling {
  int32_t n_predict;      // tope de tokens de respuesta
  float temperature;      // 0 = voraz (greedy)
  int32_t top_k;
  float top_p;
  float min_p;
  float repeat_penalty;   // 1.0 = desactivada
  int32_t repeat_last_n;
  uint32_t seed;
} vllm_sampling;

// Versión de la ABI de este fichero y de llama.cpp con la que se compiló.
VLLM_API int32_t vllm_abi_version(void);
VLLM_API const char *vllm_llama_build(void);

// Carga un GGUF. Devuelve NULL si falla y escribe el motivo en err.
VLLM_API vllm_model *vllm_load(const char *path, vllm_params params,
                               char *err, int32_t err_len);

// Plantilla Jinja incrustada en el GGUF (o NULL). Válida hasta vllm_free.
VLLM_API const char *vllm_chat_template(vllm_model *m);

// Tamaño de contexto efectivo.
VLLM_API int32_t vllm_n_ctx(vllm_model *m);

// Genera a partir de `prompt` (ya formateado con su plantilla). Bloquea hasta
// terminar. Devuelve el nº de tokens generados (>= 0) o un código < 0:
//   -1 modelo nulo · -2 fallo al tokenizar · -3 el prompt no cabe en el
//   contexto · -4 fallo de evaluación. Una parada pedida (vllm_stop o el
//   callback) NO es un error: devuelve los tokens generados hasta entonces.
VLLM_API int32_t vllm_generate(vllm_model *m, const char *prompt,
                               vllm_sampling s, const char *const *stops,
                               int32_t n_stops, vllm_token_cb cb, void *user);

// Tokens del prompt reutilizados de la caché KV en la última vllm_generate
// (diagnóstico). La caché se conserva entre peticiones: solo se evalúa lo que
// difiere del prompt anterior (prompt de sistema e historial ya están).
VLLM_API int32_t vllm_last_reused(vllm_model *m);

// Pide detener la generación en curso. Seguro desde CUALQUIER hilo: corta
// también el prefill (callback de aborto de llama.cpp).
VLLM_API void vllm_stop(vllm_model *m);

VLLM_API void vllm_free(vllm_model *m);

#ifdef __cplusplus
}
#endif

#endif  // VIERORDT_LLM_H
