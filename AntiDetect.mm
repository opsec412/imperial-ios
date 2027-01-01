#import "AntiDetect.h"
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import <sys/sysctl.h>
#import <Security/SecCode.h>
#import <Security/SecStaticCode.h>
#import <Security/SecRequirement.h>
#import <dlfcn.h>
#import <string.h>
#include <stdint.h>
#include <sys/types.h>
#import "dobby.h"

// NSBundle bundleIdentifier swizzle — always returns real bundle ID
static IMP g_orig_bundleId = NULL;
static NSString* hook_bundleIdentifier(id self, SEL _cmd) {
    return @"com.axlebolt.standoff2";
}

// Hide Imperial.dylib from dyld enumeration
static uint32_t (*orig_image_count)(void) = NULL;
static const char* (*orig_image_name)(uint32_t) = NULL;
static const struct mach_header* (*orig_image_header)(uint32_t) = NULL;
static intptr_t (*orig_image_slide)(uint32_t) = NULL;

static int find_imp_index(void) {
    uint32_t count = orig_image_count ? orig_image_count() : 0;
    for (uint32_t i = 0; i < count; i++) {
        const char* n = orig_image_name(i);
        if (n && strstr(n, "Imperial.dylib")) return (int)i;
    }
    return -1;
}

static uint32_t hook_image_count(void) {
    int idx = find_imp_index();
    uint32_t r = orig_image_count();
    return idx >= 0 ? r - 1 : r;
}

static const char* hook_image_name(uint32_t i) {
    int h = find_imp_index();
    if (h >= 0 && i >= (uint32_t)h) i += 1;
    return orig_image_name(i);
}

static const struct mach_header* hook_image_header(uint32_t i) {
    int h = find_imp_index();
    if (h >= 0 && i >= (uint32_t)h) i += 1;
    return orig_image_header(i);
}

static intptr_t hook_image_slide(uint32_t i) {
    int h = find_imp_index();
    if (h >= 0 && i >= (uint32_t)h) i += 1;
    return orig_image_slide(i);
}

// Security framework codesign validity check — always pass
static OSStatus (*orig_SecCheck)(SecStaticCodeRef, SecCSFlags, SecRequirementRef) = NULL;
static OSStatus hook_SecCheck(SecStaticCodeRef sc, SecCSFlags f, SecRequirementRef r) {
    return errSecSuccess;
}

static OSStatus (*orig_SecCheckErr)(SecStaticCodeRef, SecCSFlags, SecRequirementRef, CFErrorRef*) = NULL;
static OSStatus hook_SecCheckErr(SecStaticCodeRef sc, SecCSFlags f, SecRequirementRef r, CFErrorRef *e) {
    if (e) *e = NULL;
    return errSecSuccess;
}

// sysctl anti-debug — strip P_TRACED flag
static int (*orig_sysctl)(int*, u_int, void*, size_t*, void*, size_t) = NULL;
static int hook_sysctl(int *name, u_int nl, void *op, size_t *ol, void *np, size_t nlen) {
    int ret = orig_sysctl(name, nl, op, ol, np, nlen);
    if (ret == 0 && op && nl >= 4 && name[0] == CTL_KERN && name[1] == KERN_PROC && name[2] == KERN_PROC_PID) {
        struct kinfo_proc *ki = (struct kinfo_proc*)op;
        ki->kp_proc.p_flag &= ~P_TRACED;
    }
    return ret;
}

@implementation AntiDetect

+ (void)install {
    Method m = class_getInstanceMethod([NSBundle class], @selector(bundleIdentifier));
    if (m) {
        g_orig_bundleId = method_getImplementation(m);
        method_setImplementation(m, (IMP)hook_bundleIdentifier);
    }
    DobbyHook((void*)_dyld_image_count, (void*)hook_image_count, (void**)&orig_image_count);
    DobbyHook((void*)_dyld_get_image_name, (void*)hook_image_name, (void**)&orig_image_name);
    DobbyHook((void*)_dyld_get_image_header, (void*)hook_image_header, (void**)&orig_image_header);
    DobbyHook((void*)_dyld_get_image_vmaddr_slide, (void*)hook_image_slide, (void**)&orig_image_slide);
    DobbyHook((void*)SecStaticCodeCheckValidity, (void*)hook_SecCheck, (void**)&orig_SecCheck);
    DobbyHook((void*)SecStaticCodeCheckValidityWithErrors, (void*)hook_SecCheckErr, (void**)&orig_SecCheckErr);
    DobbyHook((void*)sysctl, (void*)hook_sysctl, (void**)&orig_sysctl);
    NSLog(@"[IMP/antidetect] installed");
}

@end
