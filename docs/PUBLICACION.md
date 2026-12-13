# Publicación de Scanner Animal

Versión preparada: **1.0.39+39** (`versionCode 39`).

## Cambios de esta versión

- Se corrigió `useMock = False` por `useMock = false` en
  `lib/openai/openai_config.dart`, de modo que el escaneo real queda activo.
- Se unificó la versión entre `pubspec.yaml` y `android/app/build.gradle`.
- Se añadió validación automática en GitHub Actions: dependencias, análisis
  de Flutter y compilación del Android App Bundle.

## Antes de subir a Google Play

1. Confirmar que GitHub Actions termina en verde.
2. Retirar cualquier archivo `.jks` o `.keystore` del historial del
   repositorio público y valorar rotar la clave de subida en Play Console.
3. Mover claves privadas o de API fuera del código fuente y restringirlas en
   el proveedor correspondiente. Nunca subir `key.properties` al repositorio.
4. Configurar la firma de producción con `android/key.properties` local o con
   secretos de CI, sin guardar contraseñas en Git.
5. Generar el paquete firmado:

   ```bash
   flutter pub get
   flutter analyze
   flutter build appbundle --release
   ```

6. Subir `build/app/outputs/bundle/release/app-release.aab` primero a una
   pista de prueba interna de Google Play.
7. Probar en un teléfono real: inicio de sesión, permisos de cámara,
   escaneo de un animal, resultado, historial y compras/suscripciones si
   están activas.
8. Revisar en Play Console la ficha, política de privacidad, seguridad de
   datos, clasificación de contenido y notas de la versión antes de pasar a
   producción.

## Notas de la versión sugeridas

Corrección del modo de escaneo real y mejoras de estabilidad para identificar
animales con la cámara.
