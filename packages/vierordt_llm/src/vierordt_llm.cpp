// vierordt_llm.cpp — implementación de la interfaz estable sobre llama.cpp.
//
// ÚNICO fichero que toca la API C de llama.cpp. Al subir el submódulo
// `src/llama.cpp`, adapta aquí lo que cambie (ver README del paquete).

#include "vierordt_llm.h"

#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include "llama.h"

#ifdef VLLM_CPU_VARIANTS
#include <dlfcn.h>
#endif
#if defined(VLLM_CPU_VARIANTS) || defined(VLLM_CPU_VARIANTS_DIR)
#include "ggml-backend.h"
#endif

struct vllm_model {
  llama_model *model = nullptr;
  llama_context *ctx = nullptr;
  const llama_vocab *vocab = nullptr;
  std::string chat_template;
  bool has_template = false;
  int32_t n_batch = 512;
  std::atomic<bool> stop{false};
  // Tokens que hay AHORA en la caché KV (secuencia 0), en orden de posición.
  // Permite reutilizar el prefijo común entre peticiones: el prompt de sistema
  // y los turnos previos no se vuelven a evaluar.
  std::vector<llama_token> kv_tokens;
  int32_t last_reused = 0;
};

static std::once_flag g_backend_once;
static std::string g_build_info;

#ifdef VLLM_CPU_VARIANTS
// Variantes de la CPU de ggml para Android arm64, de más a menos exigente.
// SOLO ARMv8 (hasta armv8.6: dotprod + fp16 + i8mm). Las ARMv9 (SVE/SVE2/SME)
// se excluyen: en un Samsung S22 la app se cerraba al responder el primer
// mensaje con ellas disponibles (la de mayor puntuación en esa CPU es la SVE2).
// Se cargan POR NOMBRE: en Android las .so no se extraen del APK, así que
// ggml_backend_load_all() (que recorre un directorio) no las encontraría; el
// enlazador del sistema sí las resuelve por nombre.
static const char *const kCpuVariants[] = {
    "libggml-cpu-android_armv8.6_1.so",
    "libggml-cpu-android_armv8.2_2.so", "libggml-cpu-android_armv8.2_1.so",
    "libggml-cpu-android_armv8.0_1.so",
};

// Elige la variante con mayor puntuación (ggml_backend_score: 0 = la CPU no
// admite sus instrucciones) y la registra. Devuelve su nombre o "ninguna".
static std::string load_best_cpu_variant() {
  const char *best = nullptr;
  int best_score = 0;
  for (const char *name : kCpuVariants) {
    void *h = dlopen(name, RTLD_NOW | RTLD_LOCAL);
    if (!h) continue;
    using score_fn = int (*)(void);
    auto fn = reinterpret_cast<score_fn>(dlsym(h, "ggml_backend_score"));
    const int sc = fn ? fn() : 0;
    dlclose(h);
    if (sc > best_score) {
      best_score = sc;
      best = name;
    }
  }
  if (best && ggml_backend_load(best)) return best;
  return "ninguna";
}
#endif

static void quiet_log(enum ggml_log_level level, const char *text, void *) {
  // Solo errores: el resto del log de llama.cpp es ruido en la app.
  if (level == GGML_LOG_LEVEL_ERROR) fputs(text, stderr);
}

static bool abort_cb(void *data) {
  return static_cast<vllm_model *>(data)->stop.load();
}

static void set_err(char *err, int32_t len, const char *msg) {
  if (err && len > 0) snprintf(err, (size_t)len, "%s", msg);
}

static void init_backends() {
  std::call_once(g_backend_once, [] {
    llama_log_set(quiet_log, nullptr);
#ifdef VLLM_LLAMA_TAG
    g_build_info = VLLM_LLAMA_TAG;
#endif
#ifdef VLLM_CPU_VARIANTS
    g_build_info += " cpu=" + load_best_cpu_variant();
#endif
#ifdef VLLM_CPU_VARIANTS_DIR
    // Windows: las ggml-cpu-*.dll van junto al exe; ggml elige la de mayor
    // puntuación que admite esta CPU (0xc000001d si se usa una que no).
    ggml_backend_load_all();
    g_build_info += " backends=" + std::to_string(ggml_backend_reg_count());
#endif
    llama_backend_init();
  });

}

extern "C" {

int32_t vllm_abi_version(void) { return VLLM_ABI_VERSION; }

const char *vllm_llama_build(void) {
  if (!g_build_info.empty()) return g_build_info.c_str();
#ifdef VLLM_LLAMA_TAG
  return VLLM_LLAMA_TAG;
#else
  return "desconocida";
#endif
}

vllm_model *vllm_load(const char *path, vllm_params p, char *err,
                      int32_t err_len) {
  init_backends();

  auto mp = llama_model_default_params();
  mp.n_gpu_layers = p.n_gpu_layers;
  mp.load_mode = p.use_mmap ? LLAMA_LOAD_MODE_MMAP : LLAMA_LOAD_MODE_NONE;

  llama_model *model = llama_model_load_from_file(path, mp);
  if (!model) {
    set_err(err, err_len, "no se pudo cargar el modelo (¿GGUF válido y arquitectura soportada?)");
    return nullptr;
  }

  auto *m = new vllm_model();
  m->model = model;
  m->vocab = llama_model_get_vocab(model);

  auto cp = llama_context_default_params();
  const int32_t train = llama_model_n_ctx_train(model);
  int32_t n_ctx = p.n_ctx > 0 ? p.n_ctx : 4096;
  if (train > 0 && n_ctx > train) n_ctx = train;
  cp.n_ctx = (uint32_t)n_ctx;
  cp.n_batch = (uint32_t)m->n_batch;
  int32_t threads = p.n_threads;
  if (threads <= 0) {
    const unsigned hw = std::thread::hardware_concurrency();
    threads = hw > 1 ? (int32_t)(hw / 2 > 0 ? hw / 2 : 1) : 1;
  }
  cp.n_threads = threads;
  cp.n_threads_batch = threads;

  m->ctx = llama_init_from_model(model, cp);
  if (!m->ctx) {
    set_err(err, err_len, "no se pudo crear el contexto (¿memoria insuficiente?)");
    llama_model_free(model);
    delete m;
    return nullptr;
  }
  llama_set_abort_callback(m->ctx, abort_cb, m);

  const char *tmpl = llama_model_chat_template(model, nullptr);
  if (tmpl) {
    m->chat_template = tmpl;
    m->has_template = true;
  }
  return m;
}

const char *vllm_chat_template(vllm_model *m) {
  return (m && m->has_template) ? m->chat_template.c_str() : nullptr;
}

int32_t vllm_n_ctx(vllm_model *m) {
  return m ? (int32_t)llama_n_ctx(m->ctx) : 0;
}

// Longitud del prefijo de `text` que se puede emitir sin riesgo: retiene el
// final si podría ser el comienzo de una secuencia de parada.
static size_t safe_emit_len(const std::string &text,
                            const std::vector<std::string> &stops) {
  size_t hold = 0;
  for (const auto &s : stops) {
    const size_t max = std::min(s.size() - 1, text.size());
    for (size_t k = max; k > hold; --k) {
      if (text.compare(text.size() - k, k, s, 0, k) == 0) {
        hold = k;
        break;
      }
    }
  }
  return text.size() - hold;
}

// Recorta un posible carácter UTF-8 incompleto al final.
static size_t utf8_complete_len(const std::string &s, size_t len) {
  size_t i = len;
  int back = 0;
  while (i > 0 && back < 4) {
    const unsigned char c = (unsigned char)s[i - 1];
    if ((c & 0xC0) != 0x80) {
      const int need = (c & 0x80) == 0 ? 1 : (c & 0xE0) == 0xC0 ? 2
                       : (c & 0xF0) == 0xE0 ? 3 : (c & 0xF8) == 0xF0 ? 4 : 1;
      return (back + 1 >= need) ? len : i - 1;
    }
    --i;
    ++back;
  }
  return len;
}

static int32_t eval(vllm_model *m, llama_batch_ext *batch,
                    const llama_token *toks, int32_t n, llama_pos pos0) {
  for (int32_t off = 0; off < n; off += m->n_batch) {
    const int32_t cnt = std::min(m->n_batch, n - off);
    llama_batch_ext_clear(batch);
    for (int32_t i = 0; i < cnt; ++i) {
      const int32_t idx = llama_batch_ext_add_token(batch, 0, toks[off + i]);
      const llama_pos pos = pos0 + off + i;
      llama_batch_ext_set_pos(batch, idx, &pos);
    }
    if (off + cnt == n) llama_batch_ext_set_output_logits(batch, cnt - 1, true);
    const int32_t rc = llama_process(m->ctx, LLAMA_PROCESS_TYPE_DECODE, batch);
    if (rc != 0) return rc;
  }
  return 0;
}

int32_t vllm_last_reused(vllm_model *m) { return m ? m->last_reused : 0; }

int32_t vllm_generate(vllm_model *m, const char *prompt, vllm_sampling s,
                      const char *const *stops_c, int32_t n_stops,
                      vllm_token_cb cb, void *user) {
  if (!m || !prompt) return -1;
  m->stop.store(false);

  const int32_t plen = (int32_t)strlen(prompt);
  const int32_t n_prompt =
      -llama_tokenize(m->vocab, prompt, plen, nullptr, 0, true, true);
  if (n_prompt <= 0) return -2;
  std::vector<llama_token> toks((size_t)n_prompt);
  if (llama_tokenize(m->vocab, prompt, plen, toks.data(), n_prompt, true,
                     true) < 0) {
    return -2;
  }
  const int32_t n_ctx = (int32_t)llama_n_ctx(m->ctx);
  if (n_prompt >= n_ctx) return -3;
  int32_t n_predict = s.n_predict > 0 ? s.n_predict : 512;
  if (n_prompt + n_predict > n_ctx) n_predict = n_ctx - n_prompt;

  // Reutilización del prefijo: cada petición trae el historial completo, pero
  // casi todo ya está en la caché KV de la petición anterior. Solo se evalúa lo
  // nuevo. Se deja al menos 1 token por evaluar para obtener logits.
  llama_memory_t mem = llama_get_memory(m->ctx);
  int32_t n_reuse = 0;
  {
    const size_t lim = std::min(m->kv_tokens.size(), (size_t)n_prompt - 1);
    while ((size_t)n_reuse < lim && m->kv_tokens[(size_t)n_reuse] == toks[(size_t)n_reuse]) {
      ++n_reuse;
    }
  }
  if (n_reuse > 0 && !llama_memory_seq_rm(mem, 0, n_reuse, -1)) {
    n_reuse = 0;  // el modelo no admite recortar la caché (p. ej. recurrente)
  }
  if (n_reuse == 0) llama_memory_clear(mem, true);
  m->kv_tokens.assign(toks.begin(), toks.begin() + n_reuse);
  m->last_reused = n_reuse;

  std::vector<std::string> stops;
  for (int32_t i = 0; i < n_stops; ++i) {
    if (stops_c[i] && *stops_c[i]) stops.emplace_back(stops_c[i]);
  }

  auto sp = llama_sampler_chain_default_params();
  llama_sampler *smpl = llama_sampler_chain_init(sp);
  if (s.repeat_penalty > 0.f && s.repeat_penalty != 1.f) {
    llama_sampler_chain_add(
        smpl, llama_sampler_init_penalties(llama_vocab_n_tokens(m->vocab),
                                           s.repeat_last_n, s.repeat_penalty,
                                           0.f, 0.f));
  }
  if (s.temperature <= 0.f) {
    llama_sampler_chain_add(smpl, llama_sampler_init_greedy());
  } else {
    if (s.top_k > 0) llama_sampler_chain_add(smpl, llama_sampler_init_top_k(s.top_k));
    if (s.top_p > 0.f && s.top_p < 1.f)
      llama_sampler_chain_add(smpl, llama_sampler_init_top_p(s.top_p, 1));
    if (s.min_p > 0.f) llama_sampler_chain_add(smpl, llama_sampler_init_min_p(s.min_p, 1));
    llama_sampler_chain_add(smpl, llama_sampler_init_temp(s.temperature));
    llama_sampler_chain_add(smpl, llama_sampler_init_dist(s.seed));
  }

  llama_batch_ext *batch = llama_batch_ext_init(m->ctx);
  int32_t result = 0;
  int32_t generated = 0;
  std::string pending;  // texto aún no emitido (posible inicio de parada)

  if (eval(m, batch, toks.data() + n_reuse, n_prompt - n_reuse, n_reuse) != 0) {
    // Tras un fallo o aborto la caché queda en estado incierto: no reutilizar.
    m->kv_tokens.clear();
    llama_memory_clear(mem, true);
    result = m->stop.load() ? 0 : -4;
  } else {
    m->kv_tokens.insert(m->kv_tokens.end(), toks.begin() + n_reuse, toks.end());
    llama_pos pos = n_prompt;
    char buf[512];
    while (generated < n_predict && !m->stop.load()) {
      const llama_token id = llama_sampler_sample(smpl, m->ctx, -1);
      if (llama_vocab_is_eog(m->vocab, id)) break;
      const int32_t n = llama_token_to_piece(m->vocab, id, buf, sizeof(buf), 0, false);
      if (n > 0) pending.append(buf, (size_t)n);
      ++generated;

      bool hit = false;
      for (const auto &st : stops) {
        const size_t at = pending.find(st);
        if (at != std::string::npos) {
          pending.resize(at);
          hit = true;
        }
      }
      size_t emit = hit ? pending.size() : safe_emit_len(pending, stops);
      if (!hit) emit = utf8_complete_len(pending, emit);
      if (emit > 0 && cb) {
        const std::string out = pending.substr(0, emit);
        pending.erase(0, emit);
        if (cb(out.c_str(), user) != 0) m->stop.store(true);
      }
      if (hit) break;

      if (eval(m, batch, &id, 1, pos) != 0) {
        m->kv_tokens.clear();
        llama_memory_clear(mem, true);
        if (!m->stop.load()) result = -4;
        break;
      }
      m->kv_tokens.push_back(id);
      ++pos;
    }
    if (result == 0 && !pending.empty() && cb && !m->stop.load()) {
      cb(pending.c_str(), user);
    }
  }

  llama_batch_ext_free(batch);
  llama_sampler_free(smpl);
  m->stop.store(false);
  return result < 0 ? result : generated;
}

void vllm_stop(vllm_model *m) {
  if (m) m->stop.store(true);
}

void vllm_free(vllm_model *m) {
  if (!m) return;
  if (m->ctx) llama_free(m->ctx);
  if (m->model) llama_model_free(m->model);
  delete m;
}

// ── Embeddings ─────────────────────────────────────────────────────────────

struct vllm_embedder {
  llama_model *model = nullptr;
  llama_context *ctx = nullptr;
  const llama_vocab *vocab = nullptr;
  int32_t dim = 0;
  int32_t n_ctx = 512;
};

vllm_embedder *vllm_embed_load(const char *path, int32_t n_threads, char *err,
                               int32_t err_len) {
  init_backends();
  auto mp = llama_model_default_params();
  mp.n_gpu_layers = 0;  // modelo pequeño: la CPU basta y evita sorpresas
  llama_model *model = llama_model_load_from_file(path, mp);
  if (!model) {
    set_err(err, err_len, "no se pudo cargar el modelo de embeddings");
    return nullptr;
  }
  auto *e = new vllm_embedder();
  e->model = model;
  e->vocab = llama_model_get_vocab(model);
  e->dim = llama_model_n_embd_out(model);
  if (e->dim <= 0) e->dim = llama_model_n_embd(model);
  const int32_t train = llama_model_n_ctx_train(model);
  e->n_ctx = train > 0 && train < 512 ? train : 512;

  auto cp = llama_context_default_params();
  cp.embeddings = true;
  cp.n_ctx = (uint32_t)e->n_ctx;
  // Sin atención causal la secuencia entera va en un único ubatch.
  cp.n_batch = (uint32_t)e->n_ctx;
  cp.n_ubatch = (uint32_t)e->n_ctx;
  int32_t threads = n_threads;
  if (threads <= 0) {
    const unsigned hw = std::thread::hardware_concurrency();
    threads = hw > 1 ? (int32_t)(hw / 2) : 1;
  }
  cp.n_threads = threads;
  cp.n_threads_batch = threads;
  e->ctx = llama_init_from_model(model, cp);
  if (!e->ctx) {
    set_err(err, err_len, "no se pudo crear el contexto de embeddings");
    llama_model_free(model);
    delete e;
    return nullptr;
  }
  if (llama_pooling_type(e->ctx) == LLAMA_POOLING_TYPE_NONE) {
    set_err(err, err_len, "el modelo no declara pooling: no es de embeddings");
    llama_free(e->ctx);
    llama_model_free(model);
    delete e;
    return nullptr;
  }
  return e;
}

int32_t vllm_embed_dim(vllm_embedder *e) { return e ? e->dim : 0; }

int32_t vllm_embed(vllm_embedder *e, const char *text, float *out,
                   int32_t cap) {
  if (!e || !text) return -1;
  if (cap < e->dim) return -3;
  const int32_t len = (int32_t)strlen(text);
  int32_t n = -llama_tokenize(e->vocab, text, len, nullptr, 0, true, true);
  if (n <= 0) return -2;
  std::vector<llama_token> toks(n);
  if (llama_tokenize(e->vocab, text, len, toks.data(), n, true, true) < 0) {
    return -2;
  }
  if (n > e->n_ctx) n = e->n_ctx;  // truncar (el fragmento ya es corto)

  llama_memory_clear(llama_get_memory(e->ctx), true);
  llama_batch_ext *batch = llama_batch_ext_init(e->ctx);
  for (int32_t i = 0; i < n; ++i) {
    const int32_t idx = llama_batch_ext_add_token(batch, 0, toks[i]);
    const llama_pos pos = i;
    llama_batch_ext_set_pos(batch, idx, &pos);
    llama_batch_ext_set_output_embd(batch, idx, true);
  }
  const int32_t rc = llama_process(e->ctx, LLAMA_PROCESS_TYPE_DECODE, batch);
  llama_batch_ext_free(batch);
  if (rc < 0) return -4;

  const float *v = llama_get_embeddings_seq(e->ctx, 0);
  if (!v) return -4;
  double norm = 0;
  for (int32_t i = 0; i < e->dim; ++i) norm += (double)v[i] * v[i];
  const float inv = norm > 0 ? (float)(1.0 / std::sqrt(norm)) : 0.f;
  for (int32_t i = 0; i < e->dim; ++i) out[i] = v[i] * inv;
  return e->dim;
}

void vllm_embed_free(vllm_embedder *e) {
  if (!e) return;
  if (e->ctx) llama_free(e->ctx);
  if (e->model) llama_model_free(e->model);
  delete e;
}

}  // extern "C"
