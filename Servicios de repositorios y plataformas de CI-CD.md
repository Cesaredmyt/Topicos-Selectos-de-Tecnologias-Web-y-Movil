## Servicios de repositorios y plataformas de CI/CD

Cesar Enrique Díaz Maldonado — 22121331

GitHub Actions no es la única forma de automatizar. Aquí se revisa qué otros servicios guardan repositorios y tienen algo parecido, y qué se hace cuando no lo tienen.

## ¿Qué es cada cosa?

| Término             | Qué es                                                                         |
| ------------------- | ------------------------------------------------------------------------------ |
| Repositorio remoto  | El servidor donde vive el código con Git (GitHub, GitLab, etc.)                |
| CI                  | Cada vez que se sube código, una máquina lo descarga, lo construye y lo prueba |
| CD                  | Tomar lo que salió de la CI (apk, imagen Docker, carpeta web) y publicarlo     |
| Pipeline o workflow | El archivo que dice los pasos                                                  |
| Runner              | La computadora que ejecuta esos pasos                                          |
| Artefacto           | Lo que sale del build: un `.apk`, una imagen, la carpeta `build/web`           |

Es la misma cadena de la clase: subir cambios → construir → guardar el artefacto → actualizar el cliente.

## Servicios que guardan repositorios y ya traen CI/CD

| Servicio                                            | Su CI/CD                        | Archivo                                     | Formato                     |
| --------------------------------------------------- | ------------------------------- | ------------------------------------------- | --------------------------- |
| GitHub                                              | GitHub Actions                  | `.github/workflows/*.yml`                   | YAML                        |
| GitLab                                              | GitLab CI/CD                    | `.gitlab-ci.yml`                            | YAML                        |
| Bitbucket                                           | Bitbucket Pipelines             | `bitbucket-pipelines.yml`                   | YAML                        |
| Azure DevOps                                        | Azure Pipelines                 | `azure-pipelines.yml`                       | YAML                        |
| Gitea / Forgejo (se instalan en un servidor propio) | Gitea Actions / Forgejo Actions | `.gitea/workflows/` o `.forgejo/workflows/` | YAML, parecido al de GitHub |

Lo que cambia entre ellos es el nombre de las cosas, no la idea. Con el mismo trabajo de mi proyecto (construir la web de Flutter y guardarla):

| Idea                 | GitHub                    | GitLab                                          |
| -------------------- | ------------------------- | ----------------------------------------------- |
| Cuándo corre         | `on: push`                | automático en cada push (se limita con `rules`) |
| Una tarea            | `jobs:`                   | cada tarea es una clave de primer nivel         |
| En qué corre         | `runs-on: ubuntu-latest`  | `image:` (un contenedor)                        |
| Los comandos         | `steps:` con `run:`       | `script:`                                       |
| Guardar el resultado | `actions/upload-artifact` | `artifacts: paths:`                             |

En GitLab sería algo así (no lo corrí, es para comparar):

```yaml
construir_web:
  image: ghcr.io/cirruslabs/flutter:stable
  script:
    - cd proyectoMascotasVeterinaria/app
    - flutter pub get
    - flutter build web --release
  artifacts:
    paths:
      - proyectoMascotasVeterinaria/app/build/web
```

## Plataformas de CI/CD que no guardan repositorios

Se conectan a un repositorio de otro lado y corren los pasos.

| Plataforma                  | Archivo                | Formato | Notas                                                                                                   |
| --------------------------- | ---------------------- | ------- | ------------------------------------------------------------------------------------------------------- |
| Jenkins                     | `Jenkinsfile`          | Groovy  | Gratis, pero hay que instalarlo y mantenerlo en un servidor propio. Es lo que se usaba antes de Actions |
| CircleCI                    | `.circleci/config.yml` | YAML    | En la nube; trae un plan gratis con créditos                                                            |
| TeamCity                    | interfaz web o Kotlin  | Kotlin  | De JetBrains, muy usado con Java y .NET                                                                 |
| Travis CI, Drone, Buildkite | YAML                   | YAML    | Otras opciones                                                                                          |

## Lo gratis (cambia seguido, hay que revisar la página de precios)

| Servicio        | Plan gratis, según su documentación                                                                                                                                                 |
| --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| GitHub          | Repositorios públicos: runners estándar sin costo. Privados: una cuota mensual incluida (2,000 minutos en la documentación que revisé; GitHub anunció cambios de precios para 2026) |
| GitLab          | 400 minutos de cómputo al mes en sus runners; los runners propios no cuentan                                                                                                        |
| Bitbucket       | 50 minutos de build al mes                                                                                                                                                          |
| Azure Pipelines | 1 trabajo en paralelo con 1,800 minutos al mes en máquinas de Microsoft                                                                                                             |
| CircleCI        | Créditos mensuales (cerca de 6,000 minutos en la máquina más chica, según su página; hay que confirmarlo)                                                                           |

Lo que más pesa para un proyecto de la escuela es cuántos minutos alcanzan. Construir el apk de Flutter tarda varios minutos por corrida, y en Bitbucket 50 minutos se acaban rápido.

## ¿Y si el servicio no tiene CI/CD, o ya no alcanzan los minutos?

1. **Runner propio:** instalar el runner del servicio en una computadora. El archivo sigue en el repo, pero corre en mi máquina.
2. **Servidor de CI aparte** (Jenkins, CircleCI): el repositorio avisa en cada push y ese servidor construye.
3. **Un servicio que construye solo:** Vercel o Netlify se conectan al repo y publican la web en cada push. Sirven para la web, no para el apk.
4. **Webhook y un script en el servidor:** al recibir el aviso hace `git pull`, construye y reinicia. Es lo más simple, pero lo más frágil.
5. **Tags y releases:** solo se construye cuando se sube un tag como `v1.0.0`, y el resultado se publica como release. Gasta menos minutos y deja cada versión guardada.

## Lo que usé en mi proyecto

Usé GitHub Actions porque el repositorio ya estaba en GitHub y los repositorios públicos no gastan cuota. El archivo está en `.github/workflows/mascotas.yml`: levanta el backend con Docker y lo prueba, y construye la web y el apk. Si el proyecto estuviera en GitLab, la idea sería la misma y solo cambiaría el archivo.

## Fuentes

- [Uso y cobro de GitHub Actions](https://docs.github.com/en/billing/concepts/product-billing/github-actions)
- [Cambios de precios de GitHub Actions](https://github.blog/changelog/2025-12-16-coming-soon-simpler-pricing-and-a-better-experience-for-github-actions/)
- [Minutos de cómputo en GitLab](https://docs.gitlab.com/ci/pipelines/compute_minutes/)
- [Minutos de build en Bitbucket Pipelines](https://www.atlassian.com/bitbucket/blog/everything-you-need-to-know-about-build-minutes-in-bitbucket-pipelines)
- [Precios de Azure Pipelines](https://azure.microsoft.com/en-us/pricing/details/devops/azure-pipelines/)
- [Planes de CircleCI](https://circleci.com/docs/plan-overview/)
