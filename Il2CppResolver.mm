#import "Il2CppResolver.h"

void* g_unityFrameworkHandle = NULL;

il2cpp_domain_get_t                     il2cpp_domain_get = NULL;
il2cpp_domain_get_assemblies_t          il2cpp_domain_get_assemblies = NULL;
il2cpp_assembly_get_image_t             il2cpp_assembly_get_image = NULL;
il2cpp_class_from_name_t                il2cpp_class_from_name = NULL;
il2cpp_class_get_method_from_name_t     il2cpp_class_get_method_from_name = NULL;
il2cpp_class_get_field_from_name_t      il2cpp_class_get_field_from_name = NULL;
il2cpp_field_get_offset_t               il2cpp_field_get_offset = NULL;
il2cpp_method_get_ptr_t                 il2cpp_method_get_ptr = NULL;
il2cpp_thread_attach_t                  il2cpp_thread_attach = NULL;
il2cpp_object_get_class_t               il2cpp_object_get_class = NULL;
il2cpp_class_get_name_t                 il2cpp_class_get_name = NULL;
il2cpp_image_get_name_t                 il2cpp_image_get_name = NULL;
il2cpp_runtime_invoke_t                 il2cpp_runtime_invoke = NULL;

static BOOL g_ready = NO;
static Il2CppDomain* g_domain = NULL;

@implementation Il2Cpp

+ (void)initialize {
    if (g_ready) return;

    g_unityFrameworkHandle = dlopen("@executable_path/Frameworks/UnityFramework.framework/UnityFramework", RTLD_NOW);
    if (!g_unityFrameworkHandle) {
        // fallback — might already be loaded, use RTLD_DEFAULT
        g_unityFrameworkHandle = RTLD_DEFAULT;
    }

    #define RESOLVE(sym) sym = (sym##_t)dlsym(g_unityFrameworkHandle, #sym); \
        if (!sym) sym = (sym##_t)dlsym(RTLD_DEFAULT, #sym)

    RESOLVE(il2cpp_domain_get);
    RESOLVE(il2cpp_domain_get_assemblies);
    RESOLVE(il2cpp_assembly_get_image);
    RESOLVE(il2cpp_class_from_name);
    RESOLVE(il2cpp_class_get_method_from_name);
    RESOLVE(il2cpp_class_get_field_from_name);
    RESOLVE(il2cpp_field_get_offset);
    RESOLVE(il2cpp_method_get_ptr);
    RESOLVE(il2cpp_thread_attach);
    RESOLVE(il2cpp_object_get_class);
    RESOLVE(il2cpp_class_get_name);
    RESOLVE(il2cpp_image_get_name);
    RESOLVE(il2cpp_runtime_invoke);

    #undef RESOLVE

    if (!il2cpp_domain_get || !il2cpp_class_from_name) {
        NSLog(@"[IMP] il2cpp resolver failed — critical syms missing");
        return;
    }

    // attach thread — mandatory before any il2cpp_* call from a non-unity thread
    g_domain = il2cpp_domain_get();
    if (g_domain && il2cpp_thread_attach) il2cpp_thread_attach(g_domain);

    g_ready = YES;
    NSLog(@"[IMP] il2cpp resolver ready, domain=%p", g_domain);
}

+ (BOOL)ready { return g_ready; }

+ (Il2CppClass*)classFromImage:(const char*)image ns:(const char*)ns name:(const char*)name {
    if (!g_ready) return NULL;
    size_t count = 0;
    const Il2CppAssembly** asms = il2cpp_domain_get_assemblies(g_domain, &count);
    for (size_t i = 0; i < count; i++) {
        const Il2CppImage* img = il2cpp_assembly_get_image(asms[i]);
        if (!img) continue;
        const char* imgName = il2cpp_image_get_name(img);
        if (imgName && strcmp(imgName, image) == 0) {
            return il2cpp_class_from_name(img, ns, name);
        }
    }
    return NULL;
}

+ (Il2CppClass*)classFromName:(const char*)ns name:(const char*)name {
    if (!g_ready) return NULL;
    size_t count = 0;
    const Il2CppAssembly** asms = il2cpp_domain_get_assemblies(g_domain, &count);
    for (size_t i = 0; i < count; i++) {
        const Il2CppImage* img = il2cpp_assembly_get_image(asms[i]);
        if (!img) continue;
        Il2CppClass* c = il2cpp_class_from_name(img, ns, name);
        if (c) return c;
    }
    return NULL;
}

+ (const void*)methodPtr:(Il2CppClass*)cls name:(const char*)name argc:(int)argc {
    if (!cls) return NULL;
    Il2CppMethod* m = il2cpp_class_get_method_from_name(cls, name, argc);
    if (!m) return NULL;
    return il2cpp_method_get_ptr(m);
}

+ (int32_t)fieldOffset:(Il2CppClass*)cls name:(const char*)name {
    if (!cls) return -1;
    Il2CppField* f = il2cpp_class_get_field_from_name(cls, name);
    if (!f) return -1;
    return il2cpp_field_get_offset(f);
}

+ (const char*)className:(Il2CppClass*)cls {
    if (!cls) return NULL;
    return il2cpp_class_get_name(cls);
}

+ (const char*)objectClassName:(Il2CppObject*)obj {
    if (!obj) return NULL;
    Il2CppClass* c = il2cpp_object_get_class(obj);
    return il2cpp_class_get_name(c);
}

+ (Il2CppObject*)invoke:(Il2CppMethod*)m on:(void*)inst args:(void**)args {
    if (!m) return NULL;
    void* exc = NULL;
    return il2cpp_runtime_invoke(m, inst, args, &exc);
}

@end
