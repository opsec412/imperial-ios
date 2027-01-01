// Standoff2 il2cpp runtime resolver — resolves classes/methods/fields by NAME
// No hardcoded offsets. Survives version bumps.
#pragma once
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#include <stdint.h>

typedef void* Il2CppClass;
typedef void* Il2CppObject;
typedef void* Il2CppMethod;
typedef void* Il2CppField;
typedef void* Il2CppImage;
typedef void* Il2CppAssembly;
typedef void* Il2CppDomain;
typedef void* Il2CppArray;
typedef void* Il2CppString;
typedef void* Il2CppType;

typedef Il2CppDomain*   (*il2cpp_domain_get_t)(void);
typedef const Il2CppAssembly** (*il2cpp_domain_get_assemblies_t)(const Il2CppDomain*, size_t*);
typedef const Il2CppImage* (*il2cpp_assembly_get_image_t)(const Il2CppAssembly*);
typedef Il2CppClass* (*il2cpp_class_from_name_t)(const Il2CppImage*, const char*, const char*);
typedef Il2CppMethod* (*il2cpp_class_get_method_from_name_t)(Il2CppClass*, const char*, int);
typedef Il2CppField* (*il2cpp_class_get_field_from_name_t)(Il2CppClass*, const char*);
typedef int32_t (*il2cpp_field_get_offset_t)(Il2CppField*);
typedef const void* (*il2cpp_method_get_ptr_t)(const Il2CppMethod*);
typedef void (*il2cpp_thread_attach_t)(Il2CppDomain*);
typedef Il2CppClass* (*il2cpp_object_get_class_t)(Il2CppObject*);
typedef const char* (*il2cpp_class_get_name_t)(Il2CppClass*);
typedef Il2CppClass* (*il2cpp_type_get_class_or_element_class_t)(const Il2CppType*);
typedef Il2CppMethod* (*il2cpp_class_get_methods_t)(Il2CppClass*, void**);
typedef const char* (*il2cpp_method_get_name_t)(const Il2CppMethod*);
typedef int (*il2cpp_method_get_param_count_t)(const Il2CppMethod*);
typedef const char* (*il2cpp_image_get_name_t)(const Il2CppImage*);
typedef Il2CppObject* (*il2cpp_runtime_invoke_t)(const Il2CppMethod*, void*, void**, void**);

@interface Il2Cpp : NSObject
+ (void)initialize;
+ (BOOL)ready;
+ (Il2CppClass*)classFromImage:(const char*)image ns:(const char*)ns name:(const char*)name;
+ (Il2CppClass*)classFromName:(const char*)ns name:(const char*)name;   // scans all images
+ (const void*)methodPtr:(Il2CppClass*)cls name:(const char*)name argc:(int)argc;
+ (int32_t)fieldOffset:(Il2CppClass*)cls name:(const char*)name;
+ (const char*)className:(Il2CppClass*)cls;
+ (const char*)objectClassName:(Il2CppObject*)obj;
+ (Il2CppObject*)invoke:(Il2CppMethod*)m on:(void*)inst args:(void**)args;
@end

// handle to UnityFramework — global so hooks can reach it
extern void* g_unityFrameworkHandle;

// resolver function pointers — populated in +[Il2Cpp initialize]
extern il2cpp_domain_get_t                     il2cpp_domain_get;
extern il2cpp_domain_get_assemblies_t          il2cpp_domain_get_assemblies;
extern il2cpp_assembly_get_image_t             il2cpp_assembly_get_image;
extern il2cpp_class_from_name_t                il2cpp_class_from_name;
extern il2cpp_class_get_method_from_name_t     il2cpp_class_get_method_from_name;
extern il2cpp_class_get_field_from_name_t      il2cpp_class_get_field_from_name;
extern il2cpp_field_get_offset_t               il2cpp_field_get_offset;
extern il2cpp_method_get_ptr_t                 il2cpp_method_get_ptr;
extern il2cpp_thread_attach_t                  il2cpp_thread_attach;
extern il2cpp_object_get_class_t               il2cpp_object_get_class;
extern il2cpp_class_get_name_t                 il2cpp_class_get_name;
extern il2cpp_image_get_name_t                 il2cpp_image_get_name;
extern il2cpp_runtime_invoke_t                 il2cpp_runtime_invoke;
