allprojects {
    repositories {
        google()
        mavenCentral()
        // NewPipeExtractor is only published on JitPack. Nothing else may come from there.
        maven("https://jitpack.io") {
            content { includeGroupByRegex("com\\.github\\.(?i)TeamNewPipe") }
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
