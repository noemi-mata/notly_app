# Guía: Notly con Supabase, notificaciones push y Play Store

Sigue los pasos **en orden**. Al terminar tendrás:
- Cuentas con **correo verificado** (código de 6 dígitos).
- **Recuperar contraseña** con un código que llega por correo.
- Datos, archivos y permisos en **Supabase** (seguridad por filas, RLS).
- **Notificaciones reales** en el celular (Firebase Cloud Messaging).
- La app firmada y lista para **Play Store**.

---

## 1. Crear el proyecto de Supabase

1. Entra a <https://supabase.com> e inicia sesión con GitHub.
2. **New project** → nombre `notly`, crea una contraseña de base de datos (guárdala) y elige la región más cercana (por ejemplo, *East US*).
3. Espera a que termine de crearse (1–2 minutos).

## 2. Crear las tablas, la seguridad y el almacenamiento

1. En el menú izquierdo: **SQL Editor** → **New query**.
2. Abre `supabase/schema.sql` de este proyecto, copia **todo** y pégalo.
3. Presiona **Run**. Debe decir *Success. No rows returned*.

Esto crea: tablas, reglas de seguridad (RLS), funciones, notificaciones automáticas, tiempo real y el bucket privado `apuntes` para los archivos.

> Si algún día necesitas empezar de cero, vuelve a correr el script: borra y crea todo otra vez (**se pierden los datos**).

## 3. Conectar la app con Supabase

1. En Supabase: **Project Settings → API** (o el botón **Connect**).
2. Copia **Project URL** y la **anon / publishable key**.
3. Pégalas en `lib/config.dart`:

```dart
static const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://abcdefgh.supabase.co',   // <- tu URL
);
static const supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'eyJhbGciOi...',                  // <- tu anon key
);
```

> ⚠️ Nunca pongas la **service_role key** en la app.

## 4. Correos: verificación y recuperación con código

### 4.1 Plantillas (para que llegue el código de 6 dígitos)

**Authentication → Emails → Templates**:

- **Confirm signup**. Asunto: `Tu código de Notly`. Cuerpo:
  ```html
  <h2>Bienvenido a Notly</h2>
  <p>Tu código para verificar tu correo es:</p>
  <h1 style="letter-spacing:6px">{{ .Token }}</h1>
  <p>Escríbelo en la app. Vence en 1 hora.</p>
  ```
- **Reset password**. Asunto: `Recupera tu acceso a Notly`. Cuerpo:
  ```html
  <h2>Recuperar acceso</h2>
  <p>Tu código para crear una nueva contraseña es:</p>
  <h1 style="letter-spacing:6px">{{ .Token }}</h1>
  <p>Si no lo pediste, ignora este correo.</p>
  ```
- **Change email address**: déjala como está (manda un enlace para confirmar el correo nuevo).

### 4.2 Ajustes de Auth

En **Authentication → Sign In / Providers → Email**:
- **Confirm email**: activado.
- **Email OTP Length**: 6.

### 4.3 Servidor de correo (OBLIGATORIO para usuarios reales)

El servicio de correo que trae Supabase **solo envía a los correos del equipo del proyecto** y tiene un límite muy bajo. Para que les llegue a todos:

1. Crea una cuenta gratis en **Resend** (<https://resend.com>) o **Brevo**. Otra opción es Gmail con una *contraseña de aplicación*.
2. En Supabase: **Authentication → Emails → SMTP Settings → Enable custom SMTP** y llena:
   - Para Resend: host `smtp.resend.com`, puerto `465`, usuario `resend`, contraseña = tu API key.
   - Sender email: un correo de tu dominio (o el de prueba que te dé el servicio).
3. Guarda y prueba registrándote desde la app.

## 5. Primer administrador

1. Corre la app y **regístrate** con tu correo. Verifícalo con el código.
2. En **SQL Editor** corre (con tu correo):
   ```sql
   update public.perfiles set rol = 'administrador' where correo = 'tucorreo@gmail.com';
   ```
3. Cierra sesión y vuelve a entrar: ya verás el **Panel** de administración.

Desde ahí, en **Usuarios**, el administrador:
- Cambia el rol global de alguien a **Moderador**.
- Le **asigna las clases** que va a moderar (también se puede desde *Clases → la clase → Asignar moderadores*).

El administrador **no puede eliminar su cuenta**.

## 6. Notificaciones push con Firebase

### 6.1 Crear el proyecto de Firebase y conectar Android

1. Entra a <https://console.firebase.google.com> → **Agregar proyecto** → `notly` (puedes desactivar Analytics).
2. Dentro del proyecto: ícono de **Android** → *Nombre del paquete*: `mx.edu.utng.notly`.
   - Es el `applicationId` de `android/app/build.gradle.kts`. Si lo cambias ahí, usa el mismo aquí.
3. Descarga **google-services.json** y ponlo en `android/app/google-services.json`.
4. Los pasos de "Agregar SDK" de la consola **sáltalos**: el proyecto ya trae el plugin de Google Services en Gradle.

> Sin `google-services.json` la app **no compila** para Android. Haz este paso antes de `flutter run`.

### 6.2 Cuenta de servicio (para que Supabase pueda mandar los avisos)

1. En Firebase: ⚙️ **Configuración del proyecto → Cuentas de servicio** → **Generar nueva clave privada**. Se descarga un `.json`.
2. En Supabase: **Edge Functions → Secrets → Add new secret**:
   - Name: `FCM_SERVICE_ACCOUNT`
   - Value: pega **todo el contenido** del `.json`.

### 6.3 Subir la función que envía las notificaciones

**Opción A, desde el navegador (más fácil):**
1. En Supabase: **Edge Functions → Deploy a new function → Via Editor**.
2. Nombre: `enviar-push`.
3. Borra el código de ejemplo y pega `supabase/functions/enviar-push/index.ts`.
4. **Deploy function**.

**Opción B, con la terminal:**
```bash
npm i -g supabase
supabase login
supabase link --project-ref TU_REF   # el texto antes de .supabase.co
supabase functions deploy enviar-push
```

### 6.4 Webhook: cada notificación nueva → push

1. En Supabase: **Database → Webhooks → Create a new hook**.
2. Llénalo así:
   - Name: `push_notificaciones`
   - Table: `notificaciones`
   - Events: solo **Insert**
   - Type: **Supabase Edge Functions** → `enviar-push`, Method `POST`
   - En HTTP Headers, presiona **Add auth header with service key**.
3. **Create webhook**.

### 6.5 ¿Qué avisos llegan?

| Evento | Le llega a |
|---|---|
| Apunte nuevo publicado | Miembros de la clase |
| Apunte pendiente de revisión | Administración de la clase |
| Tu apunte fue publicado, rechazado, ocultado o retirado | El autor |
| Solicitud para entrar a una clase privada | Administración de la clase |
| Te aceptaron o rechazaron en una clase | Quien solicitó |
| Nuevo reporte | Administradores y moderadores asignados a esa clase |
| Tu reporte fue revisado | Quien reportó |
| Te asignaron una clase para moderar | El moderador |

Con la app abierta, el aviso sale abajo en la pantalla. Con la app cerrada, Android lo muestra en la barra de notificaciones; al tocarlo se abre directo el apunte, la clase o el reporte. También quedan en la campana 🔔 de la app.

**Probar:** instala la app en un celular real (el emulador necesita Google Play Services), entra con dos cuentas en dos teléfonos y sube un apunte en una clase compartida.

## 7. Correr la app

```bash
flutter pub get
flutter run                 # celular Android conectado
flutter run -d edge         # web (sin notificaciones push)
```

## 8. Publicar en Play Store

### 8.1 Llave de firma (una sola vez, ¡no la pierdas!)

```bash
keytool -genkey -v -keystore ~/notly-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias notly
```

Crea `android/key.properties` (ya está en `.gitignore`, **no lo subas a GitHub**):
```properties
storePassword=la_contraseña_que_pusiste
keyPassword=la_contraseña_que_pusiste
keyAlias=notly
storeFile=/Users/tu_usuario/notly-upload.jks
```
En Windows, `storeFile` lleva diagonales normales, por ejemplo `C:/Users/Noemi/notly-upload.jks`.

### 8.2 Versión y paquete

- `pubspec.yaml` → `version: 1.0.0+1`. Sube el número después del `+` en cada actualización.
- `applicationId`: `mx.edu.utng.notly` (debe ser único en toda la Play Store y no se puede cambiar después de publicar).

### 8.3 Generar el archivo para la tienda

```bash
flutter build appbundle --release
```
Se genera `build/app/outputs/bundle/release/app-release.aab`.

### 8.4 Google Play Console

1. Cuenta de desarrollador: <https://play.google.com/console> (pago único de 25 USD).
2. **Crear app** → nombre *Notly*, idioma español, app gratuita.
3. Completa lo que pide el panel:
   - **Política de privacidad**: una URL pública. Puedes publicar el texto de *Políticas de uso* de la app en GitHub Pages o Google Sites.
   - **Seguridad de los datos**: recopila nombre, correo, archivos subidos por el usuario e identificadores del dispositivo (token de notificaciones). Se cifran en tránsito y el usuario puede eliminar su cuenta desde la app.
   - **Clasificación de contenido**, **público objetivo** (mayores de 13) y **anuncios**: No.
   - Ficha de la tienda: ícono 512×512, gráfico 1024×500 y al menos 2 capturas del celular.
4. **Pruebas → Prueba cerrada**: sube el `.aab`. Las cuentas personales nuevas deben tener **12 testers durante 14 días** antes de poder pedir producción.
5. Después: **Producción → Crear versión** → sube el `.aab` → enviar a revisión.

---

### Problemas comunes

| Problema | Solución |
|---|---|
| "Falta conectar Supabase" | Revisa `lib/config.dart` (paso 3). |
| No llega el código al correo | Configura SMTP propio (paso 4.3) y revisa spam. |
| "No se encontró tu perfil" | No corriste `schema.sql`, o te registraste antes de correrlo: borra el usuario en **Authentication → Users** y regístrate otra vez. |
| `File google-services.json is missing` | Falta el paso 6.1. |
| No llegan notificaciones | Revisa el secreto `FCM_SERVICE_ACCOUNT`, el webhook y los logs en **Edge Functions → enviar-push → Logs**. Acepta el permiso de notificaciones en el celular. |
| "new row violates row-level security" | Es la seguridad funcionando: esa cuenta no tiene permiso para esa acción. |
