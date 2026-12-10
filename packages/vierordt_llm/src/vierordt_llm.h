// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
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

#define VLLM_ABI_VERSION 4

typedef struct vllm_model vllm_model;

// Recibe cada fragmento de texto generado (UTF-8 completo, ya filtrado de
// secuencias de parada). Se invoca en el MISMO hilo que vllm_generate.
// Devolver != 0 pide detener la generación.
typedef int32_t (*vllm_token_cb)(const char *piece, void *user);

// Tipos de la caché KV (ABI 4). Con K o V cuantizados hace falta flash
// attention: si el dispositivo no la admite, vllm_load reintenta en F16 y lo
// refleja en vllm_model_info ("kv_respaldo": true).
#define VLLM_KV_F16 0
#define VLLM_KV_Q8_0 1
#define VLLM_KV_Q4_0 2

typedef struct vllm_params {
  int32_t n_ctx;          // tokens de contexto (0 = 4096, acotado al del modelo)
  int32_t n_threads;      // 0 = automático
  int32_t n_gpu_layers;   // capas a GPU (-1 = todas las posibles, 0 = solo CPU)
  int32_t use_mmap;       // 1 recomendado
  // ── ABI 4 ──
  int32_t use_mlock;      // 1 = mantener el modelo en RAM (sin swap)
  int32_t n_batch;        // tokens por lote lógico (0 = 512)
  int32_t n_ubatch;       // lote físico (0 = 512, acotado a n_batch)
  int32_t type_k;         // VLLM_KV_*
  int32_t type_v;         // VLLM_KV_*
  int32_t flash_attn;     // -1 automático · 0 no · 1 sí
  int32_t gpu_device;     // -1 = todas las GPU (reparto por capas); >= 0 =
                          // SOLO ese dispositivo (índice de vllm_devices)
  int32_t n_threads_batch;// hilos del prefill (0 = como n_threads)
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
  // ── ABI 4 ──
  const char *grammar;    // GBNF (raíz «root») o NULL: la salida la cumple
  float presence_penalty; // 0 = desactivada
  float frequency_penalty;// 0 = desactivada
} vllm_sampling;

// Llamar ANTES que cualquier otra función. allow_gpu = 0 (por defecto): el
// módulo de GPU (Vulkan) ni se carga. Solo surte efecto la primera vez que se
// inicializan los backends (es decir, cambiarlo exige reiniciar el proceso).
VLLM_API void vllm_configure(int32_t allow_gpu);

// Dispositivos GPU que ve ggml (Vulkan, Metal…), separados por «; ». Cadena
// vacía si no hay ninguno (solo CPU). Válida mientras viva el proceso.
VLLM_API const char *vllm_gpu_info(void);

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

// ── Información para elegir hardware y parámetros (ABI 4) ─────────────────
// JSON con todos los dispositivos de ggml (CPU y GPU), en el orden de los
// índices que acepta vllm_params.gpu_device:
//   [{"indice":0,"nombre":"CPU","descripcion":"…","tipo":"cpu"|"gpu"|"igpu"|
//     "accel","libre_mb":…,"total_mb":…}, …]
// Inicializa los backends (respeta vllm_configure). Válida hasta la siguiente
// llamada.
VLLM_API const char *vllm_devices(void);

// JSON con la forma del modelo leída de la CABECERA del GGUF, sin cargar los
// pesos (para calcular la memoria de la caché KV antes de elegir contexto):
//   {"arquitectura","n_layer","n_head","n_head_kv","n_embd","key_length",
//    "value_length","n_ctx_train","tamano_bytes"}
// Campos ausentes valen 0. Devuelve NULL si el fichero no es un GGUF legible.
// Válida hasta la siguiente llamada en el mismo hilo.
VLLM_API const char *vllm_gguf_info(const char *path);

// JSON con los datos del modelo y de cómo se cargó:
//   {"descripcion","n_params","tamano_bytes","n_ctx_train","n_layer","n_head",
//    "n_head_kv","n_embd","n_ctx","n_batch","n_ubatch","type_k","type_v",
//    "flash_attn","kv_respaldo","n_gpu_layers","gpu_device","mlock"}
// Válida hasta vllm_free.
VLLM_API const char *vllm_model_info(vllm_model *m);

// Genera a partir de `prompt` (ya formateado con su plantilla). Bloquea hasta
// terminar. Devuelve el nº de tokens generados (>= 0) o un código < 0:
//   -1 modelo nulo · -2 fallo al tokenizar · -3 el prompt no cabe en el
//   contexto · -4 fallo de evaluación · -5 gramática inválida (ABI 4). Una
//   parada pedida (vllm_stop o el callback) NO es un error: devuelve los
//   tokens generados hasta entonces.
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

// ── Embeddings (ABI 3) ─────────────────────────────────────────────────────
// Modelo de EMBEDDINGS (p. ej. multilingual-e5-small): contexto aparte con
// `embeddings = true` y el pooling que declara el GGUF. Sustituye a ONNX: el
// mismo llama.cpp genera los vectores de la búsqueda por significado.
typedef struct vllm_embedder vllm_embedder;

VLLM_API vllm_embedder *vllm_embed_load(const char *path, int32_t n_threads,
                                        char *err, int32_t err_len);
// Dimensión del vector.
VLLM_API int32_t vllm_embed_dim(vllm_embedder *e);
// Escribe en `out` (capacidad `cap` floats) el vector normalizado L2 de
// `text` (se trunca al contexto del modelo). Devuelve la dimensión o < 0:
//   -1 nulo · -2 tokenizar · -3 cap insuficiente · -4 evaluación.
VLLM_API int32_t vllm_embed(vllm_embedder *e, const char *text, float *out,
                            int32_t cap);
VLLM_API void vllm_embed_free(vllm_embedder *e);

#ifdef __cplusplus
}
#endif

#endif  // VIERORDT_LLM_H
