# SonarQube con Docker · IaC Lab

Entorno de análisis de calidad de código con **SonarQube Community + PostgreSQL**, levantado como Infraestructura como Código.

---

## Estructura del proyecto

```
sonarqube-lab/
├── docker-compose.yml          # Infraestructura: SonarQube + PostgreSQL
├── .env                        # Variables de entorno (NO subir al repo)
├── .env.example                # Plantilla de variables (sí subir al repo)
├── .gitignore
├── scripts/
│   ├── manage.sh               # Gestión del entorno (start/stop/logs…)
│   └── analyze.sh              # Ejecuta el scanner sobre tu proyecto
├── config/
│   ├── sonar-project.properties.example   # Plantilla de configuración del análisis
│   └── sonar-github-actions.yml.example   # Pipeline CI para GitHub Actions
└── README.md
```

---

## Requisitos previos

| Requisito | Versión mínima |
|---|---|
| Docker Engine | 20.10 |
| Docker Compose (plugin) | 2.x |
| RAM disponible | 4 GB |

```bash
docker --version
docker compose version
```

---

## Puesta en marcha

### 1. Configurar variables de entorno

```bash
cp .env.example .env
# Edita .env y cambia POSTGRES_PASSWORD por un valor seguro
```

### 2. Iniciar el entorno

```bash
chmod +x scripts/manage.sh scripts/analyze.sh

./scripts/manage.sh start   # Levanta los contenedores
./scripts/manage.sh wait    # Espera hasta que SonarQube esté operativo
```

> **Linux únicamente:** el script aplica automáticamente `vm.max_map_count=524288`
> (requerido por Elasticsearch interno). En macOS/Windows con Docker Desktop no es necesario.

### 3. Primer acceso

1. Abre <http://localhost:9000>
2. Credenciales por defecto: `admin` / `admin`
3. SonarQube te pedirá cambiar la contraseña — hazlo.

### 4. Generar un token de análisis

`Avatar (arriba derecha)` → `My Account` → `Security` → `Generate Tokens`

- Tipo: **Global Analysis Token**
- Guarda el token: solo se muestra una vez.
- **Nunca lo escribas en código ni lo subas al repositorio.**

---

## Analizar tu proyecto

### Preparar el proyecto

Copia la plantilla a la raíz de tu proyecto y ajústala:

```bash
cp config/sonar-project.properties.example /ruta/a/tu-proyecto/sonar-project.properties
```

Edita como mínimo:
- `sonar.projectKey` → debe coincidir con el Project key creado en la web
- `sonar.sources` → carpeta con tu código fuente

### Ejecutar el análisis

```bash
./scripts/analyze.sh \
  --token <TU_TOKEN> \
  --project-dir /ruta/a/tu-proyecto
```

En **Windows (PowerShell)** usa el comando Docker directamente:

```powershell
docker run --rm `
  -e SONAR_HOST_URL="http://host.docker.internal:9000" `
  -e SONAR_TOKEN="TU_TOKEN" `
  -v "${PWD}:/usr/src" `
  sonarsource/sonar-scanner-cli
```

---

## Variantes por tecnología

### Maven

```bash
mvn clean verify sonar:sonar \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.token=TU_TOKEN \
  -Dsonar.projectKey=mi-proyecto
```

### Gradle

```bash
./gradlew sonar \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.token=TU_TOKEN \
  -Dsonar.projectKey=mi-proyecto
```

### .NET

```bash
dotnet sonarscanner begin /k:"mi-proyecto" \
  /d:sonar.host.url="http://localhost:9000" \
  /d:sonar.token="TU_TOKEN"

dotnet build
dotnet sonarscanner end /d:sonar.token="TU_TOKEN"
```

---

## Comandos de gestión

```bash
./scripts/manage.sh start    # Inicia el entorno
./scripts/manage.sh stop     # Detiene los contenedores (datos se conservan)
./scripts/manage.sh down     # Elimina contenedores (volúmenes se conservan)
./scripts/manage.sh reset    # ⚠️  Borra TODO, incluidos los datos
./scripts/manage.sh logs     # Logs en tiempo real
./scripts/manage.sh status   # Estado de los contenedores
./scripts/manage.sh wait     # Espera hasta que el servidor esté listo
```

---

## Integración CI/CD (GitHub Actions)

Copia el ejemplo y colócalo en tu repositorio:

```bash
mkdir -p .github/workflows
cp config/sonar-github-actions.yml.example .github/workflows/sonar.yml
```

Añade estos secretos en tu repo (`Settings → Secrets`):
- `SONAR_TOKEN` — el token generado en SonarQube
- `SONAR_HOST_URL` — URL pública de tu servidor SonarQube

---

## Métricas principales del panel

| Métrica | Qué indica |
|---|---|
| **Quality Gate** | Veredicto general: Passed / Failed |
| **Bugs** | Errores que causan comportamiento incorrecto |
| **Vulnerabilities** | Debilidades de seguridad explotables |
| **Security Hotspots** | Zonas sensibles a revisar manualmente |
| **Code Smells** | Deuda técnica / malas prácticas |
| **Coverage** | Porcentaje de código cubierto por tests |
| **Duplications** | Código duplicado |

---

## Solución de problemas

| Síntoma | Causa y solución |
|---|---|
| Contenedor se reinicia (Linux) | `vm.max_map_count` insuficiente → el script `start` lo aplica automáticamente |
| Web no carga | Aún arrancando → ejecuta `./scripts/manage.sh wait` |
| Scanner no conecta | En Docker Desktop usa `host.docker.internal` en lugar de `localhost` |
| Error 401 / Unauthorized | Token inválido → regenera en `My Account → Security` |
| Sin datos de cobertura | Genera el informe con tu herramienta de tests y apunta a él en `sonar-project.properties` |
| Olvidé la contraseña de admin | `./scripts/manage.sh reset` (borra todo) y empieza de cero |

---

## Referencias

- [Documentación oficial SonarQube Community](https://docs.sonarsource.com/sonarqube-community-build/)
- [sonarqube en Docker Hub](https://hub.docker.com/_/sonarqube)
- [SonarSource GitHub Actions](https://github.com/SonarSource/sonarqube-scan-action)