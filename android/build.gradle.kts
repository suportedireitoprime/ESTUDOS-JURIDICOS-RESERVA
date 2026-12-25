allprojects {
    repositories {
        google()
        mavenCentral()
    }
    // OCR latino leve: o plugin declara o modelo embarcado, que soma
    // varios MB por arquitetura. A variante oficial do Google Play
    // Services mantem a mesma API e baixa o modelo no aparelho, com
    // download declarado no AndroidManifest. Traducao nao muda.
    configurations.configureEach {
        resolutionStrategy.dependencySubstitution {
            substitute(module("com.google.mlkit:text-recognition"))
                .using(
                    module(
                        "com.google.android.gms:play-services-mlkit-text-recognition:19.0.2"
                    )
                )
                .because("OCR latino via Google Play Services, sem modelo embarcado")
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// file_picker compila Java 11 e Kotlin 1.8, o Gradle reprova a
// mistura. Alinha o alvo Kotlin dos plugins em 11.
subprojects {
    if (name != "file_picker") return@subprojects
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>()
        .configureEach {
            compilerOptions.jvmTarget.set(
                org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11
            )
        }
}

// file_picker compila contra android-34, mas as dependencias dele
// exigem 36. Alinha o compileSdk do plugin com o do app.
subprojects {
    if (name != "file_picker") return@subprojects
    plugins.withId("com.android.library") {
        val androidExt = extensions.getByName("android")
        androidExt.javaClass.methods
            .firstOrNull { it.name == "setCompileSdk" && it.parameterCount == 1 }
            ?.invoke(androidExt, 37)
    }
}
