# Ofrendas de la Radio

Control de ofrendas de radiomaratones: efectivo, ofrendas en especie (animales, granos y otros), sus ventas y el Grupo Gary.

```
/                  Plataforma central (reportes, subir informes, bazar, Grupo Gary)
/app/              App para el celular de cada unidad móvil (funciona sin internet)
/supabase/         Script de la base de datos
/vendor/           Librería de Supabase (incluida para no depender de internet externo)
config.js          Dirección y llave pública de Supabase
```

## Cómo funciona

1. Cada unidad móvil registra las ofrendas en la app del celular, aunque no tenga señal. Cada registro lleva el **usuario** y el **número de unidad móvil**.
2. Si en el camino alguien compra animales o productos, la venta se anota en la app, en la pestaña **Especie**.
3. Al final del día, la unidad descarga su **informe del día** (archivo `.json`) o lo envía por WhatsApp.
4. En la plataforma, alguien con usuario y contraseña sube los informes. Si un informe se sube dos veces, no se duplica nada.
5. Las ventas que se hagan en el bazar de la radio se anotan directo en la plataforma.

---

## Instalación (una sola vez)

### 1. Crear la base de datos en Supabase

1. Cree una cuenta en https://supabase.com y un proyecto nuevo (plan gratuito). Guarde la contraseña de la base de datos.
2. Abra **SQL Editor → New query**, pegue todo el contenido de `supabase/schema.sql` y presione **Run**. Luego haga lo mismo con `supabase/02_lugares.sql` y con `supabase/03_gary.sql`, en ese orden.
3. Abra **Authentication → Sign In / Providers** y **desactive “Allow new users to sign up”**. Así solo entran las personas que usted cree.
4. Abra **Authentication → Users → Add user** y cree el correo y la contraseña de cada persona que va a usar la plataforma. Marque “Auto Confirm User”.
5. Abra **Project Settings → API** y copie dos datos:
   - **Project URL**
   - **anon public key**

### 2. Configurar `config.js`

Abra `config.js` y reemplace los dos valores con los datos del paso anterior. La llave *anon* es pública por diseño: lo que protege los datos es el inicio de sesión y las reglas (RLS) del script.

### 3. Subir a GitHub y publicar

1. En https://github.com cree un repositorio nuevo, por ejemplo `ofrendas-radio`. Puede ser privado si tiene GitHub Pro; en una cuenta gratuita, Pages requiere un repositorio público. Los datos no quedan en GitHub, quedan en Supabase.
2. Presione **Add file → Upload files**, arrastre todo el contenido de esta carpeta y presione **Commit changes**.
3. Abra **Settings → Pages**. En “Branch” elija `main` y la carpeta `/ (root)`, y presione **Save**.
4. En uno o dos minutos quedan publicadas dos direcciones:
   - Plataforma: `https://SU-USUARIO.github.io/ofrendas-radio/`
   - App del celular: `https://SU-USUARIO.github.io/ofrendas-radio/app/`

### 4. Instalar la app en cada teléfono

- **Android (Chrome):** abra la dirección de la app → menú ⋮ → **Instalar app** o **Agregar a pantalla principal**.
- **iPhone (Safari):** abra la dirección de la app → botón **Compartir** → **Agregar a inicio**.

Ábrala una vez con internet. Después funciona sin señal. La primera vez pide el usuario y el número de unidad móvil.

---

## Departamentos, municipios y aldeas

- Los 22 departamentos y sus 340 municipios vienen fijos en `catalogo.js`. Chimaltenango es el departamento por defecto.
- Las aldeas, cantones y caseríos se administran en la plataforma, en la pestaña **Lugares**. Se pueden agregar una por una o pegar un listado completo copiado de Excel con 4 columnas: departamento, municipio, lugar y tipo.
- La app del celular descarga el catálogo cada vez que se abre con internet y lo guarda para usarlo sin señal. También hay un botón en **Historial** para actualizarlo.
- Si un lugar no está en la lista, la unidad elige **Otro lugar** y lo escribe. En la plataforma aparece en **Lugares → Escritos a mano**, con un botón para agregarlo al catálogo.

## Hermanos del Grupo Gary

- Se registran en la plataforma, en la pestaña **Grupo Gary**: código, nombre, teléfono, lugar, cuota mensual y si está activo. Se pueden agregar uno por uno o pegar un listado copiado de Excel.
- Para cada mes se ve quién ya dio y quién está pendiente, cuántos meses ha aportado cada hermano y su total.
- La lista de hermanos tiene datos personales, así que solo la puede ver quien inicia sesión. Cree en Supabase (**Authentication → Users**) una cuenta para cada unidad móvil.
- En la app, la unidad inicia sesión una sola vez en **Historial → Cuenta de la unidad**. Después baja la lista y la usa sin internet. Al elegir al hermano se llenan solos su lugar y su cuota.
- Si un hermano no está en la lista, la unidad escribe el nombre. En la plataforma aparece en **Nombres nuevos**, donde se registra como hermano o se asigna a uno que ya existe.

## Respaldos y control de los datos

- **Table Editor** en Supabase muestra las tablas `registros`, `ventas` y `cargas`.
- Las vistas `v_registros_con_venta`, `v_resumen_municipio` y `v_resumen_unidad` dan los totales directo en Supabase.
- Para descargar una tabla, use **Table Editor → Export → CSV**. La plataforma también tiene el botón **Descargar CSV**.
- Para un respaldo completo, use **Database → Backups** o `pg_dump` con la cadena de conexión del proyecto.
- En el plan gratuito, Supabase pausa el proyecto si pasa una semana sin uso. Se reactiva con un clic desde el panel.

## Actualizar la app

Si cambia algo en `/app/`, aumente el número de `const C='ofrendas-v2'` en `app/sw.js` (por ejemplo, a `v3`). Así los teléfonos descargan la versión nueva.

## Importante

Los datos de la app viven en cada teléfono hasta que se sube el informe. No hay que borrar los datos del navegador ni desinstalar la app antes de subir los informes.
