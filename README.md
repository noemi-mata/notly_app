<h3 style="color:red">Noemi Mata Ruiz Angel de Jesus Nolasco Rivera GTID244</h3>

# 📒 Notly — Cartas Firmadas

<img width="1200" height="1600" alt="WhatsApp Image 2026-12-09 at 6 04 59 PM" src="https://github.com/user-attachments/assets/ea7ffaca-a1d2-4180-bce1-cc39293fe3c0" />
<img width="1200" height="1600" alt="WhatsApp Image 2026-12-09 at 6 04 59 PM (1)" src="https://github.com/user-attachments/assets/1304fef5-5f00-4ce3-a2f5-c85c5bbd46f7" />


# 📒 Notly — Apuntes Compartidos

**Asignatura:** Desarrollo de Aplicaciones Móviles  
**Unidad:** IV. Publicación de aplicaciones móviles  
**Institución:** Universidad Tecnológica del Norte de Guanajuato (UTNG)  
**Versión distribuida:** `v1.0.0` (build 1)  
**Ruta de distribución:** GitHub Releases (APK para Android) y página del proyecto en GitHub Pages

🌐 **Página del proyecto:** https://noemi-mata.github.io/notly_app/  
⬇️ **Descargas (Releases):** https://github.com/noemi-mata/notly_app/releases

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
| Página del proyecto | GitHub Pages (carpeta `docs/`) |

---

## ⬇️ Descargar e instalar (usuarios)

1. Abre la página de versiones: **https://github.com/noemi-mata/notly_app/releases** (o el botón de descarga de la [página del proyecto](https://noemi-mata.github.io/notly_app/)).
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
- **Contacto:** puedes pedir que se borre tu cuenta escribiendo a 1225100341.nmr@gmail.com

---

## 🛠️ Compilar el proyecto (desarrolladores)

### Requisitos
- Flutter SDK (canal estable)
- Android Studio o SDK de Android
- JDK 17

### 1. Clonar e instalar dependencias
```bash
git clone https://github.com/noemi-mata/notly_app.git
cd notly_app
flutter pub get
```

### 2. Configuración de los servicios
- `android/app/google-services.json`: configuración de cliente de Firebase para las notificaciones push.
- `lib/config.dart`: URL de Supabase y la **anon key** (clave pública de cliente).
  > La clave `service_role` **nunca** se pone en la app ni en el repositorio.

### 3. Firma de publicación (opcional)
Si no existe `android/key.properties`, Flutter firma el APK con la clave de depuración, que sirve para instalar y probar. Para una firma propia:
```bash
keytool -genkey -v -keystore C:/Users/TU_USUARIO/claves/notly-upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Crea `android/key.properties` con tus datos reales. Ese archivo y el `.jks` **no se suben** al repositorio.

### 4. Generar el APK
```bash
flutter clean
flutter pub get
flutter build apk --release
```
El APK queda en `build/app/outputs/flutter-apk/app-release.apk`. Renómbralo a `notly-v1.0.0.apk` antes de subirlo.

---

## 🚀 Cómo se distribuyó (GitHub Releases y GitHub Pages)

1. Probé la app en un dispositivo físico y en un emulador.
2. Subí la versión en `pubspec.yaml`: `version: 1.0.0+1`.
3. Generé el APK con `flutter build apk --release`.
4. Instalé el APK en un celular para comprobar que abre.
5. En GitHub entré a **Releases → Draft a new release**.
6. Creé la etiqueta `v1.0.0` con el título **Notly v1.0.0**.
7. Escribí las notas de versión, que se reproducen abajo.
8. Adjunté **solo** `notly-v1.0.0.apk`, sin claves ni archivos privados.
9. Publiqué y probé el enlace en una ventana de incógnito, sin sesión iniciada.
10. Publiqué la página del proyecto con **GitHub Pages** (rama `main`, carpeta `/docs`) y puse su enlace en las notas del Release.

Para una actualización: subir el número (`1.0.1+2`), compilar, crear un Release nuevo y explicar qué cambió.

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
- ✅ El keystore (`.jks`) y `key.properties` no están en el repositorio.
- ✅ No hay contraseñas, tokens ni la clave `service_role` en el código.
- ✅ Las capturas no muestran datos personales reales.

---

## 📸 Capturas

| Inicio de sesión | Mis clases | Clase con apuntes |
|---|---|---|
| ![Inicio de sesión](docs/capturas/login.png) | ![Mis clases](docs/capturas/inicio.png) | ![Clase con apuntes](docs/capturas/clase.png) |

---

**Autora:** Noemi Mata Ruiz y Angel de Jesus Nolasco Rivera— GTID244 — UTNG
