#include <stdint.h>

#include "OpenSwiftUIAndroidRuntimeShims.h"

#if defined(__ANDROID__)

// A shared library built without an executable target has no `main` function.
extern int main(int argc, char **argv) __attribute__((weak));

int OpenSwiftUIAndroidCallMain(void) {
    if (!main) {
        return -1;
    }
    char *arguments[] = { "main", 0 };
    return main(1, arguments);
}

#define EXPORT_SWIFT_DESCRIPTOR(storage_name, symbol_name) \
    __attribute__((visibility("default"), used, aligned(8))) \
    uintptr_t storage_name[8] __asm__(symbol_name) = { 0 }

EXPORT_SWIFT_DESCRIPTOR(
    OpenSwiftUIAndroidShimNSCFBoolean,
    "$s10Foundation13__NSCFBooleanCN"
);

EXPORT_SWIFT_DESCRIPTOR(
    OpenSwiftUIAndroidShimBigStringIndex,
    "$s22_FoundationCollections9BigStringV5IndexVMn"
);

#endif
