import os, re
p = "android/app/build.gradle.kts"
assert os.path.exists(p), "build.gradle.kts introuvable"
s = open(p, encoding="utf8").read()
s, n = re.subn(r"(compileOptions\s*\{)", r"\1\n        isCoreLibraryDesugaringEnabled = true", s, count=1)
assert n == 1, "compileOptions introuvable"
s += """
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
"""
open(p, "w", encoding="utf8").write(s)
print("gradle ok")
