// Fishhook — vendored (Facebook, BSD). Used only to rebind lazy/non-lazy
// symbols in the main image for edge cases; il2cpp hooks use MSHookFunction.
#pragma once
#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

struct rebinding { const char *name; void *replacement; void **replaced; };

int rebind_symbols(struct rebinding rebindings[], size_t rebindings_nel);
int rebind_symbols_image(void *header, intptr_t slide, struct rebinding rebindings[], size_t rebindings_nel);

#ifdef __cplusplus
}
#endif
