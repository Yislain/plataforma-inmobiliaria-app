# Changelog

## [1.0.0] - 2026-12-01 (Sprint 10 — Release Final)

### Calidad y Pruebas
- 35 pruebas automatizadas (unitarias y de widgets) pasando al 100 %.
- Cobertura del 80.42 % en capas críticas (Dominio, Modelos y BLoCs) y 64.71 % global.
- Prueba de integración E2E (`integration_test/app_test.dart`) cubriendo flujo completo: Login -> Home -> Filtro -> Detalle -> Solicitud de Renta -> Logout.
- Análisis estático (`flutter analyze`) limpio con 0 advertencias/errores.

### CI/CD y Despliegue
- Pipeline automatizado en GitHub Actions (`.github/workflows/ci_release.yml`) con análisis estático, pruebas con cobertura y compilación Release.
- Artefactos de producción compilados y verificados: Android APK (`app-release.apk`) y Android App Bundle (`app-release.aab`).