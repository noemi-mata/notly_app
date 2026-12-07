allprojects {
    repositories {
        google()
        mavenCentral()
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

// Algunos plugins (por ejemplo file_picker) se compilan con un Android SDK
// viejo (34), pero sus dependencias ya piden 36 o más. Aquí obligamos a
// todos los plugins a compilar con el SDK 36.
// Debe ir ANTES del bloque evaluationDependsOn(":app").
subprojects {
    if (project.name != "app") {
        val fijarSdk: () -> Unit = {
            val android = project.extensions.findByName("android")
            if (android != null) {
                android.withGroovyBuilder {
                    "compileSdkVersion"(36)
                }
            }
        }
        if (project.state.executed) {
            fijarSdk()
        } else {
            project.afterEvaluate { fijarSdk() }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}