allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    if (project.name != "app") {
        afterEvaluate {
            project.plugins.withId("com.android.library") {
                project.extensions.configure<com.android.build.api.dsl.LibraryExtension> {
                    if ((compileSdk ?: 0) < 35) {
                        compileSdk = 36
                    }
                }
            }
        }
    }
    project.evaluationDependsOn(":app")
}

gradle.projectsEvaluated {
    subprojects {
        if (project.name != "app") {
            val javaTask = project.tasks.findByName("compileReleaseJavaWithJavac") as? JavaCompile
                ?: project.tasks.findByName("compileDebugJavaWithJavac") as? JavaCompile
            val target = javaTask?.targetCompatibility
            if (target != null) {
                val normalizedTarget = if (target == "8") "1.8" else target
                project.tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                    compilerOptions {
                        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(normalizedTarget))
                    }
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
