# 🏆 ATMCHILE Competition Engine Architect - Skill Package

Esta skill profesional te permite trabajar con agentes de IA de manera estructurada para desarrollar el motor de competencia ATMCHILE.

## 📁 Estructura de la Skill

```
atmchile-competition-engine/
├── SKILL.md                    # 📖 Documentación principal y arquitectura
├── README.md                   # 📄 Este archivo
├── examples/
│   └── EXAMPLES.md            # 💡 Ejemplos de implementación
├── scripts/
│   └── setup.sh               # 🚀 Script de setup automático
└── resources/
    └── RESOURCES.md           # 🔗 Enlaces y recursos adicionales
```

## 🎯 ¿Qué incluye esta skill?

### 1. **Algoritmo Antigravity** 
El núcleo matemático de scoring basado en eficiencia de flujo:
```
S = (P × E) / (T + (C × 0.1))
```

### 2. **Arquitectura Google Stack**
- ✅ Firestore para state management en tiempo real
- ✅ Cloud Functions para validación anti-cheat
- ✅ Cloud Run para API stateless y escalable
- ✅ Cloud Monitoring para métricas y alertas

### 3. **Sistema Anti-Cheat**
Validación server-side de todas las acciones del jugador:
- Validación de timestamps
- Validación de recursos
- Detección de anomalías
- Sistema de penalizaciones

### 4. **Feedback System**
Captura automática del estado del juego cuando un tester reporta un bug:
- Indexación por timestamp
- Severidad clasificada
- Estado completo capturado

### 5. **Financial Audit**
Procesamiento del P&L de cada partida:
- Ingresos vs gastos
- ROI calculado
- Breakdown detallado

## 🚀 Quick Start

### Opción 1: Usar el script de setup

```bash
# Desde el directorio de tu proyecto
chmod +x .agent/skills/atmchile-competition-engine/scripts/setup.sh
./.agent/skills/atmchile-competition-engine/scripts/setup.sh my-competition-project
```

### Opción 2: Setup manual

1. **Lee la documentación completa:**
   ```bash
   cat .agent/skills/atmchile-competition-engine/SKILL.md
   ```

2. **Revisa los ejemplos:**
   ```bash
   cat .agent/skills/atmchile-competition-engine/examples/EXAMPLES.md
   ```

3. **Implementa siguiendo la arquitectura definida**

## 📚 Guía de Uso con Agentes IA

Cuando trabajes con un agente de IA (como Antigravity), menciona esta skill:

```
"Usa la skill ATMCHILE Competition Engine Architect para desarrollar 
el sistema de validación anti-cheat con Cloud Functions"
```

El agente automáticamente:
1. ✅ Leerá las instrucciones de `SKILL.md`
2. ✅ Aplicará las interfaces TypeScript definidas
3. ✅ Seguirá los principios de arquitectura
4. ✅ Implementará las mejores prácticas

## 🔑 Conceptos Clave

### Real-time First
Todo debe actualizarse en tiempo real usando Firestore snapshots.

### Server-side Validation
NUNCA confíes en el cliente. Toda lógica crítica en Cloud Functions.

### Stateless Architecture
Cloud Run debe escalar infinitamente sin estado compartido.

### Audit Trail
Cada acción registrada con timestamp para debugging.

### Zero Trust
Validar cada input como si fuera malicioso.

## 📊 Interfaces Principales

```typescript
// Las 4 interfaces core del sistema
interface Competitor { /* ... */ }
interface Session { /* ... */ }
interface Transaction { /* ... */ }
interface Feedback { /* ... */ }
```

Ver `SKILL.md` para definiciones completas.

## 🎮 Fases de la Competencia

1. **LOGIN** - Autenticación rápida (< 30s)
2. **EXECUTION** - Resolución de puzzles logísticos
3. **AUDIT** - Procesamiento P&L automático (< 5s)
4. **FEEDBACK** - Visualización y comentarios

## 🛠️ Stack Tecnológico

| Componente | Tecnología | Propósito |
|------------|------------|-----------|
| Database | Firestore | State management real-time |
| Backend Logic | Cloud Functions | Validación server-side |
| API | Cloud Run | Endpoints stateless |
| Auth | Firebase Auth | Autenticación de usuarios |
| Monitoring | Cloud Monitoring | Métricas y alertas |
| Language | TypeScript | Type safety |

## 📈 Métricas a Trackear

- **Performance**: Latencia de validación < 100ms
- **Competition**: Score promedio, tasa de completitud
- **Security**: Tasa de detección de cheating
- **Quality**: Bugs reportados por sesión

## 🔐 Seguridad

- ✅ Firestore Rules para control de acceso
- ✅ Cloud Functions como única fuente de escritura
- ✅ Validación de inputs en cada endpoint
- ✅ Rate limiting en API
- ✅ Logs de auditoría completos

## 🧪 Testing

```bash
# Unit tests
npm test

# Integration tests con emuladores
firebase emulators:start
npm run test:integration

# Load testing
artillery run load-test.yml
```

## 📦 Deployment

```bash
# Deploy everything
firebase deploy

# Deploy solo functions
firebase deploy --only functions

# Deploy Cloud Run
gcloud run deploy competition-api --source .
```

## 🆘 Troubleshooting

Ver `resources/RESOURCES.md` para guía completa de troubleshooting.

## 📞 Support

- **Documentación:** Ver `SKILL.md`
- **Ejemplos:** Ver `examples/EXAMPLES.md`
- **Resources:** Ver `resources/RESOURCES.md`

## 🔄 Versioning

- **v1.0.0** - Versión inicial con arquitectura completa

## 📝 License

Propietario de ATMCHILE

---

**¡Desarrolla el motor de competencia más profesional con esta skill!** 🚀

Para empezar, lee `SKILL.md` y luego ejecuta el script de setup o implementa manualmente siguiendo los ejemplos.
