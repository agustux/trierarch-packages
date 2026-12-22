val trierarchAbi = (findProperty("trierarchAbi") as String?) ?: "arm64-v8a"

plugins {
    id("com.android.library") version "9.3.1"
}

android {
    namespace = "app.trierarch.x11host"
    compileSdk = 34
    ndkVersion = "29.0.14206865"

    defaultConfig {
        minSdk = 26

        ndk {
            abiFilters += trierarchAbi
        }

        externalNativeBuild {
            cmake {
                targets += "Xlorie"
            }
        }
    }

    externalNativeBuild {
        cmake {
            path = file("src/lorie/CMakeLists.txt")
        }
    }
}
