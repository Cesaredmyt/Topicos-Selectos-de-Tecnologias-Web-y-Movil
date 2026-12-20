# Tópicos Selectos de Tecnologías Web y Móvil

Instituto Tecnológico de Morelia · Ingeniería en Sistemas Computacionales · 2026
Cesar Enrique Díaz Maldonado

Trabajos de la materia: una plataforma de veterinaria con microservicios y una app de Flutter para web y Android, además de las actividades y guías del semestre.

## Proyecto principal: Mascotas / veterinaria

Recomienda el nivel de atención de una mascota (leve, normal, prioritaria o urgente), con catálogo, solicitudes con folio y un asistente de chat. Es una orientación, no un diagnóstico.

```
Flutter ──► gateway (nginx :8080) ──► pedidos (Django): catálogo y solicitudes con folio
                                  ├─► recomendar (Flask): modelos .joblib + reglas
                                  └─► asistente (Flask): intención + documentos de la clínica
```

- Proyectos 1 y 2: [`proyectoMascotasVeterinaria/`](proyectoMascotasVeterinaria/)
- Proyecto 3 (integración, web y móvil, con GitHub Actions): [proyectoEntregaTopicos](https://github.com/Cesaredmyt/proyectoEntregaTopicos/tree/main/proyecto3-mascotas)

Última auditoría (Mascotas, Proyecto 1): 2026-11-24, con `gemma3:4b`, `gemma4:e4b` y `qwen2.5-coder:7b` (Ollama, local). 2 hallazgos confirmados: permiso de internet del APK y datos del formulario repetidos.

## Contenido

| Carpeta o archivo | Qué hay |
| --- | --- |
| `proyectoMascotasVeterinaria/` | Mascotas, Proyectos 1 y 2 (Flutter, Django, Flask, nginx, Docker) |
| `proyectoEntregaTopicos/` | Submódulo con el repositorio del equipo (Proyecto 3) |
| `actividades/` | Actividades: análisis de datasets, arquitectura, implementación y microservicios con Docker |
| `proyectossE/` | Auditorías de proyectos de otros equipos |
| `Flutter - fundamentos, instalación y widgets.md` | Guía de Flutter |
| `Guía de GitHub Actions (fundamentos, archivos y posibilidades).md` | Guía de CI/CD con GitHub Actions |
| `Servicios de repositorios y plataformas de CI-CD.md` | Comparación de plataformas |
| `Auditar el proyecto con IA libre (sin costo).md`, `Auditoria_Proyecto_Universidad.md` | Auditoría de código con IA local |
| `examen_microservicios_gateway.md` | Examen de microservicios y gateway |
| `Examen_diagnostico.md` | Examen diagnóstico de Ingeniería de Software |
| `Trabajo_*.md` | Trabajos de clase |
