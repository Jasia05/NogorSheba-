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
subprojects {
    project.evaluationDependsOn(":app")
}

// কিছু plugin (যেমন tflite_flutter) Java 11 সেট করে কিন্তু Kotlin-কে JDK ডিফল্টে রাখে,
// যা নতুন Kotlin Gradle plugin error হিসেবে ধরে। প্রতিটি plugin-এর Kotlin target তার Java target-এ মেলানো।
subprojects {
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinJvmCompile>().configureEach {
        // targetCompatibility দেরিতে finalize হয়, তাই provider দিয়ে lazy পড়া
        compilerOptions.jvmTarget.set(project.provider {
            val javaTarget = project.extensions
                .getByType(com.android.build.api.dsl.CommonExtension::class.java)
                .compileOptions.targetCompatibility
            org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(javaTarget.toString())
        })
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// JDK 25-এর javac camera_android_camerax কম্পাইলে CallbackToFutureAdapter না পেয়ে error দেয়;
// শুধু compile-time classpath-এ যোগ করা (APK-তে আলাদা কিছু যায় না)।
subprojects {
    if (name == "camera_android_camerax") {
        plugins.withId("com.android.library") {
            dependencies.add("compileOnly", "androidx.concurrent:concurrent-futures:1.2.0")
        }
    }
}
