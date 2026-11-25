allprojects {
    repositories {
        google()
        mavenCentral()
        // 小米账号 SDK 仓库；这是官方文档公开的 SDK 下载凭证，不是 AppSecret。
        maven {
            url = uri("https://repos.xiaomi.com/maven")
            credentials {
                username = "mi-gamesdk"
                password = "AKCp8mYeLuhuaGj6bK1XK7t2w4CsPuGwg6GpQdZ9cat7K59y5sD7Tx3dHjJcFrBGj3TQ4vi7g"
            }
        }
        // 个推 SDK；凭证走 GETUI_* 环境变量 / gradle 属性，不进仓库。
        maven { url = uri("https://mvn.getui.com/nexus/content/repositories/releases/") }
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
