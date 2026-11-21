# Reglas de R8 para la compilacion de release de AdoptaPet.

# El motor de Flutter se referencia por JNI, no desde codigo Java/Kotlin,
# asi que R8 no puede ver esas llamadas y las eliminaria.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# geolocator y los servicios de Google Play.
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# El paquete printing usa reflexion para los backends de impresion.
-keep class net.nfet.flutter.printing.** { *; }

# image_picker delega en los Activity de soporte de AndroidX.
-keep class androidx.lifecycle.** { *; }

# Deja los nombres de las excepciones legibles en los informes de error.
-keepattributes Signature,InnerClasses,EnclosingMethod
-keepattributes SourceFile,LineNumberTable
