<<<<<<< HEAD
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
=======
# Notly
## 1. Descripción breve

Notly es una app móvil hecha en Flutter para compartir apuntes entre compañeros de una area educativa. Cada clase tiene un código; quien se une puede ver, subir, descargar, marcar como favoritos y reportar apuntes. Los apuntes se organizan por materia o unidad.

### Funciones principales:

Registro e inicio de sesión con correo personal y contraseña.

Clases públicas (se entra al instante con el código) y privadas (quien tiene el código envía una solicitud que el docente o el administrador aprueba o rechaza).

Subir apuntes desde el dispositivo (PDF, JPG, PNG, DOCX) o tomando una foto con la cámara, con vista previa antes de publicar.

Visor de PDF e imágenes dentro de la app, y descarga real al dispositivo.

Favoritos, descargas, búsqueda por tema o por nombre del autor, clases ocultas.

Reportes de apuntes y moderación.

Datos guardados en el dispositivo (persisten al cerrar la app).


## 2. Los 3 tipos de usuario y sus dashboards

Una misma cuenta normal puede cambiar entre Alumno y Docente desde el menú de la esquina superior. La cuenta de Administrador es una cuenta aparte.

### Roles

Alumno (cliente)	Cualquier cuenta registrada, en modo Alumno	Inicio con sus clases, Descargas, Favoritos, Perfil	Unirse a clases con código (o solicitar entrada si es privada), ver y compartir el código de la clase, subir apuntes a materias o unidades que ya existen, descargar, marcar favoritos, reportar apuntes. No crea clases, materias ni unidades, y no ve la lista de alumnos inscritos.

Docente (operador)	Cualquier cuenta registrada, en modo Docente	Inicio con las clases que creó, panel Administrar con Mis clases, Solicitudes y Moderación	Crear clases (públicas o privadas), crear materias y unidades, ver alumnos inscritos y sacarlos de la clase, aprobar o rechazar solicitudes, cambiar la privacidad de la clase, borrar apuntes y moderar reportes de sus clases. No se une a clases de otros.

Administrador	Cuenta aparte con permiso de administrador (otro administrador puede otorgarlo o quitarlo)	Panel Administrar con Usuarios, Todas las clases, Solicitudes y Moderación	Gestionar todas las clases, ver todos los usuarios, hacer administrador a otro usuario o quitarle el rol, suspender o reactivar usuarios, resolver solicitudes y reportes de cualquier clase.


## 3. Manejo de estado elegido (y por qué)

Se eligió ChangeNotifier con un almacén único (AppStore) y ListenableBuilder, junto con shared_preferences para guardar los datos.

Un solo almacén central (lib/data/app_store.dart) con usuarios, clases, materias, apuntes, solicitudes, reportes, favoritos y descargas. Todas las pantallas leen del mismo lugar, así lo que sube un alumno aparece en el docente sin duplicar datos.
Reglas de rol en un solo sitio: qué ve y qué puede hacer cada modo (alumno, docente, administrador) se decide en AppStore, no repartido por las pantallas.
Sin dependencias extra: ChangeNotifier y ListenableBuilder vienen con Flutter. Para una app de este tamaño, Provider, Riverpod o Bloc añadirían estructura que no hace falta.
Persistencia simple: el estado se serializa a JSON y se guarda en cada cambio (notifyListeners). Al abrir la app, main() lo carga antes de mostrar la primera pantalla.


## 4. Cómo ejecutar la app

Requisitos: Flutter instalado (flutter doctor sin errores en Android), un emulador Android o un celular con depuración USB.

bash
### 1. Entrar al proyecto
cd notly_app

### 2. Instalar dependencias
flutter pub get
flutter pub add shared_preferences file_saver   # solo si faltan en pubspec.yaml

### 3. Ver dispositivos disponibles
flutter devices

### 4. Ejecutar
flutter run -d <id-del-dispositivo>

Si usas emulador de Android Studio: ábrelo primero (Device Manager) y luego ejecuta flutter run.

### Cuentas de ejemplo (datos de muestra):

Rol	  /    Correo	    /   Contraseña

Alumno - Docente	/noemi@gmail.com	/12345678

Alumno - Docente	/docente@gmail.com	/docente123

Administrador	/admin@gmail.com	/admin123

También puedes crear una cuenta nueva desde Registro; queda disponible como Alumno y Docente.

Dependencias principales: file_picker, image_picker, path_provider, open_filex, pdfrx, shared_preferences, file_saver.

## 5. Demostración al docente
Dispositivo/emulador usado: [Android · Pixel (medium_phone) · Android 36]
Fecha y modalidad de la demostración: [fecha] · [presencial / videollamada]
## 6. Screenshots

### Splashscreen

Splash


<img width="365" height="698" alt="Captura de pantalla 2026-10-24 205831" src="https://github.com/user-attachments/assets/1c89c730-684a-481d-8466-e173800c5938" />


### Autenticación

Login 

<img width="366" height="700" alt="Captura de pantalla 2026-10-24 203106" src="https://github.com/user-attachments/assets/7db11b51-4552-46a7-98a8-7face5eabae6" />

Registro

<img width="364" height="697" alt="Captura de pantalla 2026-10-24 203537" src="https://github.com/user-attachments/assets/087e2bff-c1c4-4300-89cb-a8bcabedbbe2" />


### Dashboards

Administrador: Dashboard Admin


<img width="370" height="700" alt="Captura de pantalla 2026-10-24 203641" src="https://github.com/user-attachments/assets/27086d18-bee3-4b83-9198-7f9870f84e5b" />

Alumno: Dashboard Cliente


<img width="368" height="698" alt="Captura de pantalla 2026-10-24 203751" src="https://github.com/user-attachments/assets/c76edb14-b14c-40b5-aae9-a6ee847eed3e" />

Docente: Dashboard Operador


<img width="365" height="699" alt="Captura de pantalla 2026-10-24 203849" src="https://github.com/user-attachments/assets/452b5794-18d6-4207-b094-014bfd97b63f" />


### Listas

Lista principal 


<img width="367" height="698" alt="Captura de pantalla 2026-10-24 203938" src="https://github.com/user-attachments/assets/242abc28-68e2-4a22-ae1c-16dccfc23fe6" />

Lista detalle 


<img width="364" height="698" alt="Captura de pantalla 2026-10-24 205659" src="https://github.com/user-attachments/assets/f9979bd8-eba6-4e4c-919d-55b9fd37703f" />


Estado vacío


<img width="364" height="698" alt="Captura de pantalla 2026-10-24 205721" src="https://github.com/user-attachments/assets/d724a480-f7b9-4d8b-84be-e295d75ce5b4" />


### Formularios

Formulario dominio


<img width="365" height="699" alt="image" src="https://github.com/user-attachments/assets/00fa6d74-9735-4d16-a524-3240bedf5312" />


### Evidencia funcional

Foto equipo 




Navegación

<img width="129" height="136" alt="Captura de pantalla 2026-10-24 204410" src="https://github.com/user-attachments/assets/77365c82-c75c-42a6-a766-fecdd8f72b32" />


<img width="368" height="53" alt="image" src="https://github.com/user-attachments/assets/cf565323-24e7-4adf-8a37-65b6d30e71a1" />
>>>>>>> 144bfa32d04b7b7609575258d6b948bbdce75a6f
