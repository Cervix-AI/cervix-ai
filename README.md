# Cérvix-AI

Cérvix-AI es una plataforma para explorar el análisis asistido por inteligencia
artificial de imágenes públicas y desidentificadas relacionadas con el cuello
uterino, como citología, colposcopia e histología.

## Objetivo

El proyecto busca apoyar la investigación y el desarrollo de herramientas de
visión artificial aplicadas a la salud cervicouterina. La plataforma permite
incorporar imágenes, validarlas, aplicar un preprocesamiento consistente y
obtener una clasificación generada por un modelo de aprendizaje automático,
acompañada de su nivel de confianza y de elementos visuales que faciliten la
interpretación del resultado.

La solución está pensada como una base extensible para experimentar con
modelos, comparar resultados, integrar nuevos conjuntos de datos y construir
flujos de apoyo para profesionales e investigadores. El resultado del modelo
debe interpretarse junto con la información clínica y la evaluación de
personal cualificado.

> ⚠️ Cérvix-AI no sustituye una evaluación médica, no entrega diagnósticos
> definitivos y no debe utilizarse como único criterio para tomar decisiones
> clínicas. Las imágenes utilizadas deben estar autorizadas y desidentificadas.

## Estructura del proyecto

- `src/`: API y código Python para inferencia, entrenamiento, evaluación y
  preprocesamiento.
- `models/vigente/`: paquete del modelo disponible (`model.pt` y sus metadatos).
- `frontend/`: aplicación web React + TypeScript + Vite.
- `notebook/`: notebook utilizado para el entrenamiento en Google Colab.
- `configs/`: configuraciones relacionadas con el entrenamiento.

## Requisitos

Instala previamente:

- Python 3.13 (se recomienda usar el lanzador `py` de Windows).
- Node.js y npm.
- Git, si vas a clonar el repositorio.

## Ejecutar el proyecto en local

El backend y el frontend se ejecutan en terminales separadas.

### 1. Crear y activar el entorno Python

Desde la carpeta raíz del repositorio:

```powershell
py -3.13 -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Si `py` no está disponible, utiliza:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Si PowerShell impide ejecutar el script de activación, habilítalo para tu
usuario:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

Después, vuelve a ejecutar:

```powershell
.\.venv\Scripts\Activate.ps1
```

### Configurar variables de entorno

Copia `.env.example` como `.env` y reemplaza los valores de ejemplo:

```powershell
Copy-Item .env.example .env
```

El archivo `.env` es ignorado por Git y contiene las credenciales locales de
PostgreSQL y SMTP. No lo subas al repositorio. La API lo carga automáticamente
al iniciar.

### 2. Instalar dependencias del backend

Con el entorno virtual activado:

```powershell
python -m pip install --upgrade pip
pip install -r requirements.txt
pip install -r requirements-ml.txt
```

### 3. Iniciar la API

Desde la raíz del repositorio y con el entorno virtual activo, verifica que
`.env` tenga los valores reales. La base de datos `cervix_ai` debe existir y
PostgreSQL debe estar iniciado.
Después, ejecuta:

```powershell
python -m uvicorn src.api.main:app --reload
```

Si la contraseña contiene caracteres especiales, debes codificarlos para una
URL. Por ejemplo, `@` se escribe como `%40`. Si no defines `DATABASE_URL`, la
API utiliza SQLite en `cervix_ai.db`.

La recuperación de contraseña requiere configurar las variables SMTP anteriores.
El enlace enviado dura 30 minutos por defecto; puedes cambiarlo con
`PASSWORD_RESET_MINUTES`. No uses credenciales SMTP reales en el código fuente.

La API estará disponible en:

- http://localhost:8000
- Documentación interactiva: http://localhost:8000/docs
- Comprobación de estado: http://localhost:8000/salud

### 4. Instalar y ejecutar el frontend

Abre una segunda terminal. Entra en la carpeta `frontend` e instala sus
dependencias:

```powershell
cd frontend
npm install
npm run dev
```

Vite mostrará la dirección local, normalmente:

```text
http://localhost:5173
```

### Autenticación y base de datos

La API usa SQLite en desarrollo (`cervix_ai.db`) y crea sus tablas al arrancar.
Para usar PostgreSQL, define `DATABASE_URL`, por ejemplo:

```powershell
$env:DATABASE_URL="postgresql+psycopg://postgres:TU_CONTRASEÑA@localhost/cervix_ai""
```

El frontend usa `POST /api/auth/register`, `POST /api/auth/login`,
`GET /api/auth/me`, `PATCH /api/auth/objective` y `POST /api/auth/logout`.
La sesión se mantiene en una cookie `HttpOnly`; la contraseña se almacena
mediante un hash scrypt y nunca se devuelve a la interfaz.

El frontend redirige automáticamente las rutas `/api` hacia
`http://localhost:8000`, según la configuración de
[`vite.config.ts`](frontend/vite.config.ts). Por eso el backend debe estar
ejecutándose en la primera terminal.

El análisis real se solicita con `POST /api/analysis` y requiere la cookie de
sesión. El formulario multipart envía `image` (JPG o PNG, hasta 10 MB) y
`modality` (`Citología` o `Colposcopia`). La API ejecuta el modelo de
`models/vigente` y registra en `resultado_prueba` el usuario, la versión del
modelo, la categoría predicha, la confianza y el tiempo de respuesta. La
modalidad y el nombre del archivo se registran en `muestra_analisis`. La
imagen y su vista previa no se guardan en la base de datos en esta versión; el
frontend conserva la vista previa en el almacenamiento local del navegador.
Cuando se usa el modelo real, la respuesta también incluye un mapa de saliencia
con las zonas de interés estimadas por el modelo para apoyar la revisión
profesional. El mapa se genera en `utils/interpretability.py` y se entrega como
una imagen embebida en la respuesta; no constituye una segmentación clínica.

## Comandos útiles

Desde `frontend/`:

```powershell
npm run build
npm run lint
npm run preview
```

`npm run build` comprueba los tipos de TypeScript y genera la versión de
producción. `npm run preview` permite revisar localmente esa versión generada.

## Modelo de inferencia

El código de inferencia busca por defecto el modelo en `models/vigente`. Esta
ubicación puede cambiarse mediante la variable de entorno `MODEL_DIR`:

```powershell
$env:MODEL_DIR="C:\ruta\al\paquete-del-modelo"
python -m uvicorn src.api.main:app --reload
```

El paquete del modelo debe incluir sus metadatos (`package.json`) y los pesos
(`model.pt`). La configuración actual contiene un modelo con clases
`ANORMAL` y `NORMAL`.

## Desplegar en Railway

El despliegue usa dos servicios en el mismo proyecto Railway: la API (Dockerfile
de la raíz) y el frontend (Dockerfile de `frontend/`). El frontend sirve la
aplicación estática y reenvía `/api` a la API mediante la red privada de Railway;
así el navegador usa el mismo dominio para la aplicación y las cookies de sesión.

1. Sube el repositorio a GitHub y crea un proyecto Railway desde ese repositorio.
2. Añade un servicio PostgreSQL al proyecto.
3. Configura el servicio de la API con la raíz del repositorio como directorio
   raíz y `Dockerfile` como Dockerfile. Configura estas variables:

   ```text
   DATABASE_URL=${{Postgres.DATABASE_URL}}
   COOKIE_SECURE=true
   FRONTEND_URL=https://<dominio-publico-del-frontend>
   CORS_ORIGINS=https://<dominio-publico-del-frontend>
   ```

   Reemplaza `Postgres` por el nombre exacto de tu servicio de base de datos.
   El backend adapta automáticamente los prefijos `postgres://` y
   `postgresql://` de Railway al controlador `psycopg` instalado. Railway asigna
   `PORT` automáticamente; no lo definas manualmente. El servicio responde en
   `/salud`, que puedes usar como ruta de health check.
4. Añade otro servicio desde el mismo repositorio para el frontend. Configura
   `frontend/` como directorio raíz y `Dockerfile` como Dockerfile. Así se
   construye React y Nginx sirve `dist`, incluyendo el fallback necesario para
   las rutas del cliente.
5. En las variables del servicio frontend define:

   ```text
   API_UPSTREAM=http://${{api.RAILWAY_PRIVATE_DOMAIN}}:${{api.PORT}}
   ```

   Reemplaza `api` por el nombre exacto del servicio backend. `API_UPSTREAM` es
   una URL interna sin ruta y sin `/` al final. Railway debe desplegar ambos
   servicios en el mismo proyecto para que la red privada los conecte.
6. Despliega y abre el dominio público asignado al frontend. Verifica el
   registro/inicio de sesión y el análisis de una imagen; revisa los logs de
   ambos servicios si algo falla.

El modelo real requiere PyTorch y las dependencias de `requirements-ml.txt`; el
Dockerfile instala versiones CPU para evitar depender de una GPU. Si quieres
habilitar la recuperación de contraseñas, agrega también las variables SMTP
(`SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` y `SMTP_FROM`) al
servicio backend. No guardes secretos en Git ni uses imágenes clínicas
identificables sin la autorización y protección correspondientes.
