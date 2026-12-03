"""Flutter 3.24 ile derlenen bazı eklentiler 'flutter.compileSdkVersion' gibi yeni
Gradle özelliklerini bekliyor. pub get'ten sonra bunları sabit değerlerle değiştirir."""
import pathlib
import os

cache = pathlib.Path(os.environ.get("PUB_CACHE", pathlib.Path.home() / ".pub-cache")) / "hosted" / "pub.dev"
repl = {
    "flutter.compileSdkVersion": "35",
    "flutter.minSdkVersion": "21",
    "flutter.targetSdkVersion": "35",
    "flutter.ndkVersion": '"26.3.11579264"',
}
n = 0
for g in cache.glob("*/android/build.gradle*"):
    s = g.read_text()
    t = s
    for k, v in repl.items():
        t = t.replace(k, v)
    if t != s:
        g.write_text(t)
        n += 1
        print("düzenlendi:", g)
print(n, "eklenti dosyası düzenlendi")
