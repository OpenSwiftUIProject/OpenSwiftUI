#pragma once

#if defined(__ANDROID__)

#if defined(__cplusplus)
extern "C" {
#endif

/// Calls the `main` function of the app's shared library.
///
/// Swift Bundler relinks the app's executable as a shared library and keeps
/// its `main` symbol. Returns -1 when the library has no `main` function.
int OpenSwiftUIAndroidCallMain(void);

#if defined(__cplusplus)
}
#endif

#endif
