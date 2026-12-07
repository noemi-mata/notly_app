<h3 style="color:red">Noemi Mata Ruiz GTID244</h3>

# 📒 Notly — Apuntes Compartidos

**Asignatura:** Desarrollo de Aplicaciones Móviles  
**Unidad:** IV. Publicación de aplicaciones móviles  
**Institución:** Universidad Tecnológica del Norte de Guanajuato (UTNG)  
**Versión distribuida:** `v1.0.0` (build 1)  
**Ruta de distribución:** GitHub Releases (APK para Android)

---

## 📌 ¿Qué es Notly?

Notly es una app para que los estudiantes **compartan sus apuntes por clase**. Cada clase tiene su propio espacio, y ahí sus integrantes suben, escanean, buscan y descargan apuntes organizados por materia o unidad.

### Funciones principales
- 📝 Registro e inicio de sesión con correo personal.
- 🏫 Crear clases **públicas** (se entra con código) o **privadas** (el ingreso se aprueba por solicitud).
- 📚 Organizar los apuntes por materia o unidad.
- 📷 Escanear un apunte con la cámara o subir un archivo.
- ⬇️ Descargar los apuntes al dispositivo.
- 🔎 Buscar apuntes por título o por nombre del alumno.
- 🙈 Ocultar clases y consultar las clases ocultas.
- 🚩 Reportar apuntes. Un apunte reportado se oculta mientras se revisa.
- 🔔 Notificaciones push cuando hay apuntes nuevos o solicitudes.
- 👥 Tres roles en una sola cuenta: **estudiante**, **docente** (creador de clase) y **administrador**. El rol se cambia desde el menú de la esquina.

### Tecnologías
| Capa | Tecnología |
|---|---|
| App | Flutter / Dart |
| Backend y base de datos | Supabase (Auth, Postgres, Storage) |
| Notificaciones | Firebase Cloud Messaging |
| Distribución | GitHub Releases |

---

## ⬇️ Descargar e instalar (usuarios)

1. Abre la página de versiones: **https://github.com/noemi-mata/notly/releases**
2. En la versión más reciente (`v1.0.0`), descarga **`notly-v1.0.0.apk`**.
3. Abre el archivo desde la carpeta de descargas del celular.
4. Si Android lo pide, permite la instalación **solo para el navegador o el gestor de archivos que usaste**. Esto se cambia en *Ajustes → Apps → Acceso especial → Instalar apps desconocidas*.
5. Toca **Instalar** y abre **Notly**.
6. Crea tu cuenta con tu correo personal.

> ⚠️ Instala el APK **únicamente** si lo descargaste desde este repositorio oficial. Si Play Protect muestra un aviso, lee lo que dice antes de continuar. Este APK no está publicado en Google Play porque es una versión de prueba académica.

**Requisitos:** Android 7.0 o superior y conexión a internet.

---

## 🔐 Permisos que usa la app

| Permiso | ¿Para qué? |
|---|---|
| Internet | Conectarse a Supabase para cuentas, clases y apuntes. |
| Cámara | Escanear apuntes. Solo se pide cuando tocas "Escanear apunte". |
| Notificaciones | Avisarte de apuntes nuevos y solicitudes de ingreso. |
| Almacenamiento / Descargas | Guardar en tu celular los apuntes que descargas. |

La app no pide ubicación, contactos, micrófono ni ningún otro permiso.

---

## 🛡️ Privacidad

- **Qué se guarda:** nombre de usuario, correo, las clases a las que perteneces y los apuntes que subes.
- **Para qué:** identificarte dentro de tus clases y mostrar tus apuntes a sus integrantes.
- **Dónde:** en Supabase, con acceso restringido por usuario mediante políticas RLS.
- **Quién lo ve:** solo los integrantes de cada clase ven sus apuntes. El nombre de quien subió un apunte se muestra dentro de la clase.
- **Qué no se hace:** no se venden datos ni se usan para publicidad.
- **Contacto:** puedes pedir que se borre tu cuenta escribiendo a `CORREO_DE_CONTACTO_DEL_PROYECTO`.

---

## 🛠️ Compilar el proyecto (desarrolladores)

### Requisitos
- Flutter SDK (canal estable)
- Android Studio o SDK de Android
- JDK 17

### 1. Clonar e instalar dependencias
```bash
git clone https://github.com/noemi-mata/notly.git
cd notly
flutter pub get
```

### 2. Configurar los servicios (archivos que NO están en el repo)
- `android/app/google-services.json`: se descarga desde la consola de Firebase del proyecto.
- `lib/config/secrets.dart`: guarda la URL de Supabase y la **anon key**.
  > La clave `service_role` **nunca** se pone en la app.

### 3. Firma de publicación
```bash
keytool -genkey -v -keystore C:/Users/TU_USUARIO/claves/notly-upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Copia `android/key.properties.example` como `android/key.properties` y escribe tus datos reales. Ese archivo **no se sube** porque está en `.gitignore`.

### 4. Generar el APK
```bash
flutter clean
flutter pub get
flutter build apk --release
```
El APK queda en `build/app/outputs/flutter-apk/app-release.apk`. Renómbralo a `notly-v1.0.0.apk` antes de subirlo.

---

## 🚀 Cómo se distribuyó (GitHub Releases)

1. Probé la app en un dispositivo físico y en un emulador.
2. Subí la versión en `pubspec.yaml`: `version: 1.0.0+1`.
3. Generé el APK firmado con `flutter build apk --release`.
4. Instalé el APK en un celular para comprobar que abre.
5. En GitHub entré a **Releases → Draft a new release**.
6. Creé la etiqueta `v1.0.0` con el título **Notly v1.0.0**.
7. Escribí las notas de versión, que se reproducen abajo.
8. Adjunté **solo** `notly-v1.0.0.apk`, sin keystore ni claves.
9. Publiqué y probé el enlace en una ventana de incógnito, sin sesión iniciada.

Para una actualización: subir el número (`1.0.1+2`), compilar con **la misma clave**, crear un Release nuevo y explicar qué cambió.

---

## 📝 Notas de versión

### v1.0.0 — Primera versión de prueba
**Incluye**
- Registro e inicio de sesión
- Crear clases y unirse a ellas (públicas y privadas)
- Subir, escanear, buscar y descargar apuntes
- Ocultar clases
- Reportar apuntes
- Notificaciones push
- Modo administrador

**Limitaciones conocidas**
- Solo hay versión para Android; no existe versión para iOS.
- Sin conexión a internet la app no muestra contenido.
- Los archivos grandes (más de 10 MB) pueden tardar en subir.

---

## 🔒 Seguridad del repositorio
- ✅ El keystore y `key.properties` están fuera del repositorio y en `.gitignore`.
- ✅ No hay contraseñas, tokens ni la clave `service_role` en el código ni en el historial.
- ✅ Las capturas no muestran datos personales reales.

---

## 📸 Capturas

| Inicio de sesión | Mis clases | Clase con apuntes | Subir apunte |
|---|---|---|---|
| ![](docs/capturas/login.png) | ![](docs/capturas/inicio.png) | ![](docs/capturas/clase.png) | ![](docs/capturas/subir.png) |

---

**Autora:** Noemi Mata Ruiz — GTID244 — UTNG
