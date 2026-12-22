// The player as a Godot extension: BakeMusic, an AudioStream whose playback is what the player mixes, with three methods (player.h):
//   ask(op, a, b) -> float     give(op, bytes) -> int     take(op, a) -> bytes
#include "gdextension_interface.h"
#include "player.h"
#include <string.h>

#ifdef _WIN32
#define EXPORT __declspec(dllexport)
#else
#define EXPORT __attribute__((visibility("default")))
#endif
typedef struct { _Alignas(8) uint8_t b[8]; } Name;
typedef struct { _Alignas(8) uint8_t b[16]; } Bytes;

static GDExtensionClassLibraryPtr lib;
#define API(X) X(StringNameNewWithLatin1Chars, name_new, "string_name_new_with_latin1_chars") X(ClassdbConstructObject2, construct, "classdb_construct_object2") X(ObjectSetInstance, set_instance, "object_set_instance") \
	X(ClassdbRegisterExtensionClass4, reg_class, "classdb_register_extension_class4") X(ClassdbRegisterExtensionClassMethod, reg_method, "classdb_register_extension_class_method") X(ClassdbUnregisterExtensionClass, unreg_class, "classdb_unregister_extension_class") \
	X(ClassdbGetMethodBind, method_bind, "classdb_get_method_bind") X(ObjectMethodBindPtrcall, bind_call, "object_method_bind_ptrcall") X(GetVariantToTypeConstructor, var_to, "get_variant_to_type_constructor") X(GetVariantFromTypeConstructor, var_from, "get_variant_from_type_constructor") \
	X(VariantGetPtrBuiltinMethod, builtin, "variant_get_ptr_builtin_method") X(VariantGetPtrDestructor, destructor, "variant_get_ptr_destructor") X(VariantGetPtrConstructor, constructor, "variant_get_ptr_constructor") X(PackedByteArrayOperatorIndex, byte_at, "packed_byte_array_operator_index") X(PackedByteArrayOperatorIndexConst, byte_of, "packed_byte_array_operator_index_const")
#define DECL(t, n, s) static GDExtensionInterface##t n;
API(DECL)
static GDExtensionVariantFromTypeConstructorFunc from_f, from_i, from_b; static GDExtensionTypeFromVariantConstructorFunc to_f, to_i, to_b;
static GDExtensionPtrBuiltInMethod b_size, b_resize; static GDExtensionPtrDestructor b_free, name_free; static GDExtensionPtrConstructor b_new; static GDExtensionMethodBindPtr m_begin, m_initref, m_notify;

static Name nm(const char *s) { Name n; name_new(&n, s, 1); return n; }        // (static: never freed)
static Name N_music, N_play, N_stream, N_resampled;
#define VIRTUALS(X) X(_instantiate_playback) X(_get_length) X(_is_monophonic) X(_mix_resampled) X(_get_stream_sampling_rate) X(_start) X(_stop) X(_seek) X(_is_playing) X(_get_playback_position) X(_get_loop_count) X(_get_stream_name)
#define VNAME(n) static Name V##n;
VIRTUALS(VNAME)
static int same(GDExtensionConstStringNamePtr a, const Name *b) { return !memcmp(a, b->b, sizeof(void *)); }

typedef struct { GDExtensionObjectPtr o; int on; } Playback;
static void v_mix(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { Playback *q = p; float *d = *(float *const *)a[0]; int n = (int)*(const int64_t *)a[1]; if (q->on) player_mix(d, n); else memset(d, 0, sizeof(float) * 2 * (size_t)n); *(int64_t *)r = n; }
static void v_rate(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)p; (void)a; *(double *)r = 48000; }
static void v_start(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)a; (void)r; Playback *q = p; q->on = 1; bind_call(m_begin, q->o, 0, 0); }
static void v_stop(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)a; (void)r; ((Playback *)p)->on = 0; }
static void v_seek(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)p; (void)a; (void)r; }
static void v_playing(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)a; *(GDExtensionBool *)r = (GDExtensionBool)((Playback *)p)->on; }
static void v_pos(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)p; (void)a; *(double *)r = 0; }
static void v_loops(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)p; (void)a; *(int64_t *)r = 0; }
static void v_len(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)p; (void)a; *(double *)r = 0; }
static void v_no(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)p; (void)a; *(GDExtensionBool *)r = 0; }

static Playback pool[16];
static GDExtensionObjectPtr make_play(void *u, GDExtensionBool post) {
	(void)u; Playback *q = 0; for (int i = 0; i < 16; i++) if (!pool[i].o) { q = &pool[i]; break; } if (!q) q = &pool[15];
	GDExtensionObjectPtr o = construct(&N_resampled); q->o = o; q->on = 0; set_instance(o, &N_play, q); if (post) { int64_t w = 0; GDExtensionBool rev = 0; const void *a[] = {&w, &rev}; bind_call(m_notify, o, a, 0); } return o;
}
static void free_play(void *u, GDExtensionClassInstancePtr p) { (void)u; if (p) memset(p, 0, sizeof(Playback)); }
static int dummy;
static GDExtensionObjectPtr make_music(void *u, GDExtensionBool post) { (void)u; GDExtensionObjectPtr o = construct(&N_stream); set_instance(o, &N_music, &dummy); if (post) { int64_t w = 0; GDExtensionBool rev = 0; const void *a[] = {&w, &rev}; bind_call(m_notify, o, a, 0); } return o; }
static void free_music(void *u, GDExtensionClassInstancePtr p) { (void)u; (void)p; }
static void v_instance(GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) { (void)p; (void)a; GDExtensionObjectPtr o = make_play(0, 1); GDExtensionBool ok = 0; bind_call(m_initref, o, 0, &ok); *(GDExtensionObjectPtr *)r = o; }

static GDExtensionClassCallVirtual virt_music(void *u, GDExtensionConstStringNamePtr n, uint32_t h) { (void)u; (void)h; return same(n, &V_instantiate_playback) ? v_instance : same(n, &V_get_length) ? v_len : same(n, &V_is_monophonic) ? v_no : 0; }
static GDExtensionClassCallVirtual virt_play(void *u, GDExtensionConstStringNamePtr n, uint32_t h) {
	(void)u; (void)h; return same(n, &V_mix_resampled) ? v_mix : same(n, &V_get_stream_sampling_rate) ? v_rate : same(n, &V_start) ? v_start : same(n, &V_stop) ? v_stop : same(n, &V_seek) ? v_seek : same(n, &V_is_playing) ? v_playing : same(n, &V_get_playback_position) ? v_pos : same(n, &V_get_loop_count) ? v_loops : 0;
}

// -- the three methods
static double do_ask(int64_t op, double a, double b) { return player_do((int)op, a, b); }
static int64_t do_give(int64_t op, const Bytes *b) { int64_t n = 0; b_size((void *)b, 0, &n, 0); return player_put((int)op, n > 0 ? byte_of(b, 0) : (const uint8_t *)"", (int)n); }
static void do_take(int64_t op, int64_t a, Bytes *out) {     // out: made already
	static uint8_t small[2048]; int n = op == P_NEW_LEVELS ? player_get((int)op, (int)a, 0, 0) : player_get((int)op, (int)a, small, sizeof small); if (n <= 0) return;
	int64_t sz = n, r = 0; const void *args[] = {&sz}; b_resize(out, args, &r, 1); uint8_t *d = byte_at(out, 0); if (op == P_NEW_LEVELS) player_get((int)op, (int)a, d, n); else memcpy(d, small, (size_t)n);
}
static int bad(GDExtensionCallError *e, GDExtensionInt n, int want) { if (n == want) return 0; if (e) { e->error = n < want ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS; e->expected = want; } return 1; }
static void c_ask(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstVariantPtr *v, GDExtensionInt n, GDExtensionVariantPtr r, GDExtensionCallError *e) { (void)u; (void)p; if (bad(e, n, 3)) return; int64_t op; double a, b; to_i(&op, (void *)v[0]); to_f(&a, (void *)v[1]); to_f(&b, (void *)v[2]); double q = do_ask(op, a, b); from_f(r, &q); }
static void p_ask(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *v, GDExtensionTypePtr r) { (void)u; (void)p; *(double *)r = do_ask(*(const int64_t *)v[0], *(const double *)v[1], *(const double *)v[2]); }
static void c_give(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstVariantPtr *v, GDExtensionInt n, GDExtensionVariantPtr r, GDExtensionCallError *e) { (void)u; (void)p; if (bad(e, n, 2)) return; int64_t op; to_i(&op, (void *)v[0]); Bytes b; to_b(&b, (void *)v[1]); int64_t q = do_give(op, &b); b_free(&b); from_i(r, &q); }
static void p_give(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *v, GDExtensionTypePtr r) { (void)u; (void)p; *(int64_t *)r = do_give(*(const int64_t *)v[0], v[1]); }
static void c_take(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstVariantPtr *v, GDExtensionInt n, GDExtensionVariantPtr r, GDExtensionCallError *e) { (void)u; (void)p; if (bad(e, n, 2)) return; int64_t op, a; to_i(&op, (void *)v[0]); to_i(&a, (void *)v[1]); Bytes b; b_new(&b, 0); do_take(op, a, &b); from_b(r, &b); b_free(&b); }
static void p_take(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstTypePtr *v, GDExtensionTypePtr r) { (void)u; (void)p; do_take(*(const int64_t *)v[0], *(const int64_t *)v[1], r); }

static void method(const char *name, GDExtensionClassMethodCall c, GDExtensionClassMethodPtrCall p, GDExtensionVariantType ret, int n, const GDExtensionVariantType *t) {
	static const char *AN[] = {"op", "a", "b"}; Name me = nm(name), none = nm(""), an[3]; GDExtensionPropertyInfo a[3], r = {ret, &none, &none, 0, &none, 6}; GDExtensionClassMethodArgumentMetadata md[3] = {0}; Name empty; memset(&empty, 0, sizeof empty);     // (an empty String is a null pointer)
	r.hint_string = &empty; for (int i = 0; i < n; i++) { an[i] = nm(AN[i]); a[i] = (GDExtensionPropertyInfo){t[i], &an[i], &none, 0, &empty, 6}; }
	GDExtensionClassMethodInfo m = {&me, 0, c, p, GDEXTENSION_METHOD_FLAGS_DEFAULT, 1, &r, 0, (uint32_t)n, a, md, 0, 0}; reg_method(lib, &N_music, &m);
}
static void init(void *u, GDExtensionInitializationLevel l) {
	(void)u; if (l != GDEXTENSION_INITIALIZATION_SCENE) return;
	N_music = nm("BakeMusic"); N_play = nm("BakeMusicPlayback"); N_stream = nm("AudioStream"); N_resampled = nm("AudioStreamPlaybackResampled");
#define VSET(n) V##n = nm(#n);
	VIRTUALS(VSET)
	from_f = var_from(GDEXTENSION_VARIANT_TYPE_FLOAT); from_i = var_from(GDEXTENSION_VARIANT_TYPE_INT); from_b = var_from(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY); to_f = var_to(GDEXTENSION_VARIANT_TYPE_FLOAT); to_i = var_to(GDEXTENSION_VARIANT_TYPE_INT); to_b = var_to(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	Name a = nm("size"), b = nm("resize"), c = nm("begin_resample"), d = nm("RefCounted"), e = nm("init_ref"), o = nm("Object"), t = nm("notification");
	b_size = builtin(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, &a, 3173160232); b_resize = builtin(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, &b, 848867239); b_free = destructor(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY); b_new = constructor(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, 0); name_free = destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
	m_begin = method_bind(&N_resampled, &c, 3218959716); m_initref = method_bind(&d, &e, 2240911060); m_notify = method_bind(&o, &t, 4023243586);
	GDExtensionClassCreationInfo4 k; memset(&k, 0, sizeof k); k.is_exposed = 1; k.create_instance_func = make_music; k.free_instance_func = free_music; k.get_virtual_func = virt_music; reg_class(lib, &N_music, &N_stream, &k);
	memset(&k, 0, sizeof k); k.is_exposed = 0; k.create_instance_func = make_play; k.free_instance_func = free_play; k.get_virtual_func = virt_play; reg_class(lib, &N_play, &N_resampled, &k);
	const GDExtensionVariantType I = GDEXTENSION_VARIANT_TYPE_INT, F = GDEXTENSION_VARIANT_TYPE_FLOAT, B = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY;
	method("ask", c_ask, p_ask, F, 3, (GDExtensionVariantType[]){I, F, F}); method("give", c_give, p_give, I, 2, (GDExtensionVariantType[]){I, B}); method("take", c_take, p_take, B, 2, (GDExtensionVariantType[]){I, I});
	player_start(1);
}
static void done(void *u, GDExtensionInitializationLevel l) { (void)u; if (l != GDEXTENSION_INITIALIZATION_SCENE) return; unreg_class(lib, &N_play); unreg_class(lib, &N_music); player_end(); }

EXPORT GDExtensionBool bake_music_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr l, GDExtensionInitialization *r) {
	lib = l;
#define LOAD(t, n, s) if (!(n = (GDExtensionInterface##t)get(s))) return 0;
	API(LOAD)
	r->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE; r->initialize = init; r->deinitialize = done; r->userdata = 0; return 1;
}
