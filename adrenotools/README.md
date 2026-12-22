# AdrenoTools Turnip runtime

Android arm64 `libadrenotools` and its hook libraries used by the host Vulkan
presenter.

The binaries are vendored from the pinned Turnip probe build so that ordinary
Gradle builds package them through `jniLibs`; they must not be injected into the
APK after the build.

```text
dist/android/arm64-v8a/
  libadrenotools.so
  libfile_redirect_hook.so
  libgsl_alloc_hook.so
  libhook_impl.so
  libmain_hook.so
```

## armeabi-v7a

Not supported. `libadrenotools` and `linkernsbypass` only build for
`arm64-v8a`, and Turnip targets Adreno 6xx+, which ship in 64-bit SoCs. The app
skips AdrenoTools on `armeabi-v7a` and leaves the Vulkan presenter unconfigured.
